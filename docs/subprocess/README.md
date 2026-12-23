# ycSubProcess

[返回首页](../../README.md)

Cadence SKILL++ 的子进程封装库：启动进程、实时读写输出、按回调槽处理输出与生命周期，同步与异步双接口。

## 概要

+ 同步接口 `Run()` 执行并等待；异步接口 `CreateJob()` 返回 `AsyncJob` 对象，控制进程生命周期。
+ 进程状态以小写符号表示：`'none`（未启动）/ `'active`（运行中）/ `'dead`（已结束）/ `'stopped`（已暂停）。
+ 输出按条收进 `Stream` 对象：`text()` 全量拼接，`last()`/`peek()`/`read()` 读取原始数据块，`readLine()`/`peekLine()` 按行读取，`lines()` 统计行数；耗时由 `Elapsed` 记录。
+ `read()` 与 `readLine()` 默认用 `?timeout nil` 一直等待到有数据或数据源结束；`?timeout 0` 只看当前数据，正数则最多等待指定秒数（约 20 ms 轮询，实际返回可能多出一个轮询周期）。
+ 回调通过 `AsyncJob->callback` 的七个槽设置：`stdout`/`stderr` 接收原始数据块，`stdoutLine`/`stderrLine` 接收完整行，`beforeBegin`/`afterBegin`/`post` 处理生命周期；所有回调签名均为 `callback(g_job, g_data)`。
+ `AsyncJob->retainOutput` 默认 `t`，控制是否把 stdout/stderr 原始数据块保留到 `Stream`；设为 `nil` 后流保持为空，`stdout`/`stderr` 回调、行回调与实时打印照常工作。
+ 单参数形式的命令串交给 shell 解释（引号、`$` 展开、管道、重定向照常生效）；多参数形式按参数列表拼接，每个参数自动加引号保护，空格与元字符不再被解释。
+ 输出缓冲依赖 `ycQueue`；未加载时构造任务会抛出类型化的 `ycException` 错误并提示 `ycQueue is not loaded`。
+ `lines()` 与 `peekLine()` 额外依赖 `ycString`；未加载时抛出类型化的 `ycException` 错误并提示 `ycString is not loaded`。
+ `send()` 写入的数据直接送达子进程标准输入、不经 shell。
+ 例程中 `; =>` 表示返回值，括注「示例值」者为示意。

## 快速上手

```lisp
; 同步执行：执行并等待，输出实时打印
ycSubProcess::Run("whoami")
; => t

; 异步执行：启动后取标准输出
aj = ycSubProcess::CreateJob("date")
aj->await()
; => "Tue Sep 15 22:50:10 CST 2026\n"

; 链式调用：向子进程标准输入写入
aj = ycSubProcess::CreateJob("cat")->start()
aj->send("hello")->send("world")
aj->close()
aj->await()
; => "hello\nworld\n"
```

## API 参考

### ycSubProcess::Run <sub>`function`</sub>

```text
ycSubProcess::Run(
    g_arg
    [ ?timeout x_timeout ]
    [ ?interval x_interval ]
    [ l_args ... ]
)
=> t | nil
```

**描述**

执行给定命令并等待任务完成，子进程输出内容将实时打印。`?timeout` 指定等待上限：超时后终止子进程、回收句柄并以 `ycSubProcess::TimeoutError` 抛出，不会返回 `nil`，也不会把超时与退出码非零混为一谈。超时错误不附带已捕获的部分输出；需要读取部分输出或自行收尾时改用 `CreateJob` 与 `wait`。

只终止直接子进程。经 shell 启动的命令如需连同孙进程一起结束，写成 `sh -c 'exec ...'`，让 shell 自己被执行目标替换。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_arg | any | | 命令，非字符串按 `%A` 转换 |
| ?timeout x_timeout | int / nil | nil | 等待上限（秒）；nil 表示不限；须为正整数 |
| ?interval x_interval | int / nil | nil | 等待提示打印间隔（秒）；nil 取 30；须为正整数 |
| l_args | any | | 命令的其余部分；多个参数以空格拼接 |

命令参数中形如 `?xxx` 的裸符号会被当作关键字参数解析；需要原样传给命令时写成字符串 `"?xxx"`。

非字符串参数按 `%A` 转换；过程字面量不要直接写在实参位置：SKILL 会先以 0 个参数求值它，需要传递过程对象时先赋给变量。

多参数调用按「参数列表」处理：每个参数单独加单引号保护，参数里的空格与 `;` `|` `&` `>` `*` 等字符原样交给命令，不再由 shell 解释。需要管道、重定向、变量展开或 `sh -c` 时，改用单参数形式写完整命令串。

**返回值**

`t | nil` — `t` 表示任务进程正常结束；`nil` 表示执行失败，即进程返回状态码非零；超时以 `ycSubProcess::TimeoutError` 抛出。

**例程**

```lisp
ycSubProcess::Run("whoami")
; user（示例值）
; => t
```

```lisp
ycSubProcess::Run("date")
; Tue Sep 15 22:50:10 CST 2026
; => t
```

```lisp
ycSubProcess::Run("bad cmd")
; sh: bad: command not found
; => nil
```

```lisp
ycSubProcess::Run("sleep" 5 ?timeout 2)
; *Error* ycSubProcess::Run: command timed out after 2s: sleep 5
```

### ycSubProcess::RunWithRead <sub>`function`</sub>

```text
ycSubProcess::RunWithRead(
    g_arg
    [ ?timeout x_timeout ]
    [ ?interval x_interval ]
    [ l_args ... ]
)
=> (returncode:int, stdout:str, stderr:str)
```

**描述**

执行给定命令并等待完成，分别读取标准输出与标准错误；输出不实时打印到终端。返回码非零不触发错误，由调用方检查。`?timeout` 超时后终止、回收并以 `ycSubProcess::TimeoutError` 抛出，不返回部分输出；子进程清理规则同 `Run`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_arg | any | | 命令，非字符串按 `%A` 转换 |
| ?timeout x_timeout | int / nil | nil | 等待上限（秒）；nil 表示不限；须为正整数 |
| ?interval x_interval | int / nil | nil | 等待提示打印间隔（秒）；nil 取 30；须为正整数 |
| l_args | any | | 命令的其余部分；多个参数以空格拼接 |

命令参数中形如 `?xxx` 的裸符号会被当作关键字参数解析；需要原样传给命令时写成字符串 `"?xxx"`。

非字符串参数的转换与过程字面量限制同 `Run`。

多参数调用按「参数列表」处理：每个参数单独加单引号保护，参数里的空格与 `;` `|` `&` `>` `*` 等字符原样交给命令，不再由 shell 解释。需要管道、重定向、变量展开或 `sh -c` 时，改用单参数形式写完整命令串。

**返回值**

`(returncode:int, stdout:str, stderr:str)` — 固定长度 3 的列表，依次为退出码、标准输出与标准错误；两路输出分别完整收集，不保证交错顺序；超时以 `ycSubProcess::TimeoutError` 抛出。

**例程**

```lisp
res = ycSubProcess::RunWithRead("sh -c 'printf out; printf err >&2; exit 7'")
car(res)
; => 7
cadr(res)
; => "out"
caddr(res)
; => "err"
```

```lisp
res = ycSubProcess::RunWithRead("printf 'hello'")
cadr(res)
; => "hello"
```

```lisp
; 多参数形式按参数列表处理，分号不会被 shell 当作命令分隔符
res = ycSubProcess::RunWithRead("echo" "a;b")
cadr(res)
; => "a;b
"
```

```lisp
res = ycSubProcess::RunWithRead("sleep" 5 ?timeout 2)
; *Error* ycSubProcess::RunWithRead: command timed out after 2s: sleep 5
```

### ycSubProcess::CreateJob <sub>`function`</sub>

```text
ycSubProcess::CreateJob(
    g_arg
    [ l_args ... ]
    [ ?userData g_data ]
    [ ?verbose g_enable ]
    [ ?retainOutput g_enable ]
)
=> ycSubProcess::AsyncJob
```

**描述**

创建异步任务对象。命令拼接规则与 `Run` 相同：只给一个实参时是完整命令串，给了后续参数时按参数列表逐个加引号保护。回调在对象创建后通过 `aj->callback-><槽>` 设置，槽位与数据契约见 `AsyncJob` 的 `callback` 属性；输出保留可在创建时通过 `?retainOutput` 指定，也可创建后通过 `aj->retainOutput` 修改，默认 `t`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_arg | any | | 命令，非字符串按 `%A` 转换 |
| l_args | any | | 命令的其余部分；多个参数以空格拼接 |
| ?userData g_data | any | nil | 可选，随任务对象携带的数据 |
| ?verbose g_enable | nil / t | nil | 可选，控制是否实时打印子进程输出 |
| ?retainOutput g_enable | t / nil | t | 可选，控制是否把 stdout/stderr 原始数据块保留到 Stream；t 写入，nil 不写入 |

**返回值**

`ycSubProcess::AsyncJob` — 未启动的任务对象，需调用 `start()` 启动。

**例程**

```lisp
aj = ycSubProcess::CreateJob("free -h")
; => <ycSubProcess::AsyncJob status=none, returncode=nil>

printf("%s" aj->await())
;               total        used        free      shared  buff/cache   available
; Mem:            15G        1.6G        8.9G        140M        5.0G         13G
; Swap:          4.0G          0B        4.0G
```

```lisp
aj = ycSubProcess::CreateJob("printf" "a\nb\n")
aj->callback->stdoutLine = lambda((g_job g_data "gg")
    printf("LINE: %s" g_data)
)
aj->await()
; LINE: a
; LINE: b
; => "a\nb\n"
```

```lisp
aj = ycSubProcess::CreateJob("echo hidden" ?retainOutput nil)
aj->await()
; => ""
aj->stdout()->isEmpty()
; => t
```

### ycSubProcess::AsyncJob <sub>`function`</sub> <sub>`class`</sub>

```text
ycSubProcess::AsyncJob(
    t_command
    [ ?userData g_data ]
    [ ?verbose g_enable ]
    [ ?retainOutput g_enable ]
)
=> ycSubProcess::AsyncJob
```

**描述**

异步任务对象，用于控制和获取任务及进程信息。命令串为已拼接好的完整命令；一般经 `CreateJob()`（先拼接命令段）创建。回调通过 `callback` 属性指向的回调集合对象设置，见下方「回调槽」；输出保留可在构造时通过 `?retainOutput` 指定，也可通过 `retainOutput` 属性修改，默认 `t`。`?command` 缺省或不是字符串时抛出类型化的 `ycException` 错误，消息形如 `ycSubProcess::AsyncJob: ?command must be a string, got 123`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| t_command | str | | 完整命令串 |
| ?userData g_data | any | nil | 可选，可用于携带任意数据 |
| ?verbose g_enable | nil / t | nil | 可选，控制是否实时打印子进程输出 |
| ?retainOutput g_enable | t / nil | t | 可选，控制是否把 stdout/stderr 原始数据块保留到 Stream；t 写入，nil 不写入 |

**返回值**

`ycSubProcess::AsyncJob` — 未启动的任务对象，需调用 `start()` 启动。

**例程**

```lisp
aj = ycSubProcess::AsyncJob("cat")
; => <ycSubProcess::AsyncJob status=none, returncode=nil>
aj->start()
; => <ycSubProcess::AsyncJob status=active, returncode=nil>
```

**属性**

`callback`、`userData`、`verbose` 与 `retainOutput` 是可读写属性；命令、进程 ID、退出码、耗时与两路输出通过只读方法读取（见下方方法）。

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| callback | 回调集合对象 | 七个回调槽；默认对象中全部为 nil；换成别的值时全部回调跳过 |
| userData | any | 可用于携带任意数据 |
| verbose | nil / t | 控制是否实时打印子进程输出 |
| retainOutput | t / nil | 控制是否把 stdout/stderr 原始数据块写入对应 Stream；默认 t |

+ `retainOutput` 默认为 `t`，每次收到 stdout/stderr 数据块时读取：为 `t` 时写入对应 `Stream`，为 `nil` 时跳过写入，`stdout()` 与 `stderr()` 保持空流，`await()` 返回空串；`stdout`/`stderr` 回调、行回调与 `verbose` 不受影响。
+ 运行中修改 `retainOutput` 只影响后续数据；已保留的数据不会自动清除，需要释放时调用 `stdout()->clear()` 或 `stderr()->clear()`。建议在 `start()` 前设置。

```lisp
aj = ycSubProcess::CreateJob("printf" "a\nb\n")
aj->retainOutput = nil
aj->callback->stdoutLine = lambda((g_job g_data "gg")
    printf("LINE: %s" g_data)
)
aj->await()
; LINE: a
; LINE: b
; => ""
aj->stdout()->isEmpty()
; => t
```

**回调槽**

`callback` 是每个任务自带的回调集合对象，通过 `aj->callback-><槽> = lambda((g_job g_data "gg") ...)` 设置。所有槽默认 `nil`，`nil` 槽跳过。

| 槽 | 数据 | 触发时机 |
| --- | --- | --- |
| stdout | 原始数据块字符串 | 标准输出有新数据 |
| stderr | 原始数据块字符串 | 标准错误有新数据 |
| stdoutLine | 一行字符串 | 标准输出形成一个完整行 |
| stderrLine | 一行字符串 | 标准错误形成一个完整行 |
| beforeBegin | nil | 任务进程开始执行前 |
| afterBegin | nil | 任务进程开始执行后 |
| post | nil | 任务进程执行结束后 |

+ 行回调接收的行包含末尾 `\n`；跨数据块的半行会拼接后触发，一个数据块含多个换行时逐行触发，空行也会触发，CRLF 原样保留。
+ 进程结束时，没有以 `\n` 结尾的残行也会作为最后一行触发；`g_data` 不含 `\n`，调用方可据此判断。行回调不会消费 `Stream`，`text()`/`read()`/`readLine()` 仍保留全量数据。
+ 同一次输出先触发 `stdout`/`stderr`，再触发对应的行回调；进程结束时先补发残行，再触发 `post`。生命周期回调的 `g_data` 恒为 `nil`。
+ `post` 中通过 `g_job->returncode()` 读取退出码。
+ 不要依赖 `afterBegin` 与输出回调的先后；需要确定顺序时，把顺序逻辑放进 `stdout` 或 `post` 回调内。
+ 当前实现下，`post` 之后不再触发行回调；该顺序取决于底层事件派发，不是 API 保证。
+ 回调槽建议在 `start()` 前设置；运行中修改只对后续事件生效，行回调不会补发此前已经过去的数据。
+ 把 `aj->callback` 换成回调集合以外的值（如数字、函数或 `nil`）时，所有回调一律跳过，任务照常运行，不产生错误；换回回调集合对象后回调重新生效。
+ 回调抛出的错误会被打印，但不会中断任务。

```lisp
aj = ycSubProcess::CreateJob("printf" "a\nb\n")
aj->callback->stdoutLine = lambda((g_job g_data "gg")
    printf("LINE: %s" g_data)
)
aj->await()
; LINE: a
; LINE: b
; => "a\nb\n"
```

**方法**

> 必须使用 `->` 符号调用方法。

#### command <sub>`method`</sub>

```text
aj->command()
=> str
```

返回创建任务时的完整命令串。

```lisp
ycSubProcess::CreateJob("echo" "ok")->command()
; => "echo ok"
```

#### ipcId <sub>`method`</sub>

```text
aj->ipcId()
=> nil | ipcId
```

返回底层进程间通信 ID；任务还未启动时为 `nil`。

```lisp
aj = ycSubProcess::CreateJob("cat")
aj->ipcId()
; => nil

aj->start()
aj->ipcId()
; => <ipcId 对象>（示例值）
```

#### returncode <sub>`method`</sub>

```text
aj->returncode()
=> nil | int
```

返回进程退出状态码；任务还未结束或超时后仍为 `nil`。

```lisp
aj = ycSubProcess::CreateJob("true")
aj->returncode()
; => nil

aj->await()
aj->returncode()
; => 0
```

#### elapsed <sub>`method`</sub>

```text
aj->elapsed()
=> ycSubProcess::Elapsed
```

返回任务执行时间对象；`start()` 与进程结束回调会自动记录起止时间。

```lisp
ycSubProcess::CreateJob("sleep 1")->start()->wait()->elapsed()->humanReadable()
; => "1s"（示例值）
```

#### stdout <sub>`method`</sub>

```text
aj->stdout()
=> ycSubProcess::Stream
```

返回标准输出流。`retainOutput` 为 `nil` 时该流保持为空。

```lisp
aj = ycSubProcess::CreateJob("echo" "ok")
aj->await()
aj->stdout()->text()
; => "ok\n"
```

#### stderr <sub>`method`</sub>

```text
aj->stderr()
=> ycSubProcess::Stream
```

返回标准错误输出流。`retainOutput` 为 `nil` 时该流保持为空。

```lisp
aj = ycSubProcess::CreateJob("ls /nonexistent-ycprobe")
aj->await()
aj->stderr()->text()
; => "ls: cannot access '/nonexistent-ycprobe': No such file or directory\n"（示例值）
```

#### start <sub>`method`</sub>

```text
aj->start()
=> ycSubProcess::AsyncJob
```

运行任务，启动进程；已启动时抛出类型化的 `ycException` 错误。命令串中的 `"`、`\`、`$` 与反引号会先补一层转义再交给进程接口，接口剥离后 shell 仍收到原文（引号与变量展开语义不变）。

```lisp
aj = ycSubProcess::CreateJob("cat")
aj->start()
; => <ycSubProcess::AsyncJob status=active, returncode=nil>
```

#### wait <sub>`method`</sub>

```text
aj->wait(
    [ n_timeout ]
    [ n_interval ]
)
=> ycSubProcess::AsyncJob
```

等待任务完成；任务未启动时抛出类型化的 `ycException` 错误。超时返回后任务并未结束：`returncode()` 仍为 `nil`，`state()` 也不会是 `'dead`；该方法不终止进程，需要终止请调用 `kill()`。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| n_timeout | int | 1000000 | 单位 **秒**，等待超时时间 |
| n_interval | int | 30 | 单位 **秒**，提示信息打印时间间隔 |

```lisp
ycSubProcess::CreateJob("echo" "ok")->start()->wait()->stdout()->last()
; => "ok\n"
```

#### await <sub>`method`</sub>

```text
aj->await(
    [ ?check g_enable ]
)
=> str
```

自动启动并等待完成，返回标准输出内容。永不超时：任务未结束就一直等待下去。

任务处于 `'stopped` 时无法等到结束，会抛出类型化的 `ycException` 错误，需先 `continue()` 继续或 `kill()` 终止。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?check g_enable | t / nil | nil | t 时检查返回码，非零以 `ycSubProcess::ProcessError` 抛出；nil 不检查 |

```lisp
ycSubProcess::CreateJob("whoami")->await()
; => "user\n"（示例值）
```

设置 `?check t` 时，进程返回码非零会以 `ycSubProcess::ProcessError` 抛出。

```lisp
ycSubProcess::CreateJob("whoamii")->await(?check t)
; sh: whoamii: command not found
; *Error* ycSubProcess::AsyncJob->await: job failed, returncode is 127
```

#### kill <sub>`method`</sub>

```text
aj->kill()
=> t | nil
```

强制终止任务；任务未启动时抛出类型化的 `ycException` 错误。

```lisp
ycSubProcess::CreateJob("sleep" "5")->start()->kill()
; => t
```

#### state <sub>`method`</sub>

```text
aj->state()
=> sym
```

获取任务进程状态。

| 状态 | 说明 |
| --- | --- |
| `'none` | 未启动 |
| `'active` | 运行中 |
| `'dead` | 已结束 |
| `'stopped` | 已暂停 |

```lisp
aj = ycSubProcess::CreateJob("true")
aj->await()
aj->state()
; => 'dead
```

#### stop <sub>`method`</sub>

```text
aj->stop()
=> t | nil
```

暂停任务，类似 Ctrl+Z；任务未启动时抛出类型化的 `ycException` 错误。

```lisp
aj = ycSubProcess::CreateJob("sleep" "5")->start()->wait(1)
aj->stop()
; => t
aj->kill()
```

#### continue <sub>`method`</sub>

```text
aj->continue()
=> t | nil
```

继续执行已暂停的任务；任务未启动时抛出类型化的 `ycException` 错误。

```lisp
aj = ycSubProcess::CreateJob("sleep" "5")->start()->wait(1)
aj->stop()
aj->continue()
; => t
aj->kill()
```

#### send <sub>`method`</sub>

```text
aj->send(
    t_formatString
    [ l_args ... ]
    [ ?end t_string ]
)
=> ycSubProcess::AsyncJob
```

向标准输入写入内容；任务未启动或进程已退出时抛出类型化的 `ycException` 错误。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| t_formatString | str | | 格式化字符串 |
| l_args | any | | 格式化参数 |
| ?end t_string | str | `"\n"` | 结尾字符 |

```lisp
aj = ycSubProcess::CreateJob("cat")
aj->start()
; => <ycSubProcess::AsyncJob status=active, returncode=nil>

aj->send("123")
aj->wait(1)
aj->stdout()->text()
; => "123\n"

aj->send("456")
aj->send("789")
aj->close()
aj->await()
; => "123\n456\n789\n"
```

#### close <sub>`method`</sub>

```text
aj->close()
=> t | nil
```

关闭标准输入通道，类似 `Ctrl + D`；任务未启动时抛出类型化的 `ycException` 错误。

```lisp
aj = ycSubProcess::CreateJob("cat")->start()
aj->close()
; => t
aj->wait(1)
```

#### signal <sub>`method`</sub>

```text
aj->signal(
    s_signal
)
=> t | nil
```

发送信号；任务未启动时抛出类型化的 `ycException` 错误。

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| s_signal | sym | 向任务进程发送信号 |

| 有效值 | 说明 |
| --- | --- |
| `'INT` | 中断任务进程，类似 `Ctrl + C` |
| `'QUIT` | 退出任务进程，类似 `Ctrl + \` |
| `'TERM` | 终止任务进程， 类似 `kill -15 PID` |
| `'KILL` | 强制终止任务进程，类似 `kill -9 PID` |

```lisp
aj = ycSubProcess::CreateJob("sleep" "5")->start()->wait(1)
aj->signal('TERM)
; => t
aj->wait(1)
```

#### sleep <sub>`method`</sub>

```text
aj->sleep(
    [ n_second ]
)
=> ycSubProcess::AsyncJob
```

控制父进程休眠，单位秒。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| n_second | int / float | 0 | 单位 **秒** |

```lisp
ycSubProcess::CreateJob("echo" "ok")->sleep(0.1)->await()
; => "ok\n"
```

#### 方法链

以下方法支持链式调用。

+ `start`
+ `send`
+ `wait`
+ `sleep`

`close`、`kill`、`stop`、`continue`、`signal` 返回 `t | nil`，`await` 返回 `str`；它们只能作为终端调用，不能继续链式调用。

```lisp
aj = ycSubProcess::CreateJob("cat")\
    ->start()\
    ->send("hello")\
    ->send("world")

aj->close()
; => t
```

```lisp
ycSubProcess::CreateJob("sleep 1")\
    ->start()\
    ->wait()\
    ->elapsed()->humanReadable()
; => "1s"（示例值）
```

### ycSubProcess::Stream <sub>`class`</sub>

一个 FIFO 数据流对象，用于获取任务进程输出。`readLine()` 拆出的剩余数据会留在流首，`text()` / `size()` / `peek()` / `last()` / `read()` 都会把它当成一条数据；`clear()` 同时清空队首残段与队列条目。

**方法**

> 必须使用 `->` 符号调用方法。

#### push <sub>`method`</sub>

```text
aj->stdout()->push(
    t_text
)
=> t
```

向数据流尾部追加一条数据。

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| t_text | str | 待追加的数据 |

```lisp
aj = ycSubProcess::CreateJob("cat")->start()
aj->stdout()->push("hello\n")
aj->stdout()->last()
; => "hello\n"
aj->kill()
```

#### text <sub>`method`</sub>

```text
aj->stdout()->text(
    [ ?clear g_enable ]
)
=> str
```

获取所有输出内容并拼接为字符串，空流时返回空字符串。只需要清空而不需要内容时用 `clear()`。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?clear g_enable | t / nil | nil | t 时获取后清空数据流；nil 保留；只需要清空时用 `clear()` |

```lisp
ycSubProcess::CreateJob("echo" "hello")->start()->wait()->stdout()->text()
; => "hello\n"
```

#### clear <sub>`method`</sub>

```text
aj->stdout()->clear()
=> ycSubProcess::Stream
```

清空数据流中的全部数据，包括 `readLine()` 拆分后留在流首的残段与队列中的条目。只清除已缓存数据，不影响关联任务、后续输出与回调；返回流本身以支持链式调用。

```lisp
st = makeInstance('ycSubProcess::Stream)
st->push("a\nb")
st->push("c")
st->readLine()
; => "a\n"
st->clear()
; => <ycSubProcess::Stream size=0>
st->isEmpty()
; => t
```

#### size <sub>`method`</sub>

```text
aj->stdout()->size()
=> int
```

获取数据流中的逻辑数据数量；按行读取拆出的剩余部分计一条。

```lisp
ycSubProcess::CreateJob("echo" "a")->start()->wait()->stdout()->size()
; => 1
```

#### lines <sub>`method`</sub>

```text
aj->stdout()->lines()
=> int
```

获取数据流的行数；一行指到第一个换行符为止（包含换行符），末尾没有换行符的残行也计一行，空流为 0。每次调用按当前流内容重新统计。

```lisp
st = makeInstance('ycSubProcess::Stream)
st->push("a\nb")
st->push("\nc\n")
st->lines()
; => 3
```

#### isEmpty <sub>`method`</sub>

```text
aj->stdout()->isEmpty()
=> t | nil
```

判断数据是否为空。

```lisp
ycSubProcess::CreateJob("echo" "a")->start()->wait()->stdout()->isEmpty()
; => nil
```

#### last <sub>`method`</sub>

```text
aj->stdout()->last()
=> str | nil
```

获取最后一条数据，无数据时返回 nil。

```lisp
ycSubProcess::CreateJob("echo" "a")->start()->wait()->stdout()->last()
; => "a\n"
```

#### peek <sub>`method`</sub>

```text
aj->stdout()->peek(
    [ x_index ]
)
=> str | nil
```

获取指定索引的数据但不移除；索引 0 起算，负值从末尾算。空流或索引越界时返回 nil；非整数索引抛出类型化的 `ycException` 错误。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| x_index | int | 0 | 索引；0 起算，负值从末尾算 |

> 调用时按下标传参（如 `peek(1)`）。

```lisp
st = makeInstance('ycSubProcess::Stream)
st->push("a")
st->push("b")
st->peek()
; => "a"
st->peek(-1)
; => "b"
st->peek(2)
; => nil
```

#### read <sub>`method`</sub>

```text
aj->stdout()->read(
    [ ?timeout g_timeout ]
)
=> str | nil
```

获取并移除一条原始数据；它可能是一行、多行，或半行。默认 `?timeout nil` 一直等待到有数据或数据源结束；`?timeout 0` 只看当前数据，无数据立即返回 nil；正数最多等待指定秒数，超时仍返回 nil；负数或非数值抛出类型化的 `ycException` 错误。手工创建且没有关联任务的 `Stream` 没有可等待的数据源，立即返回 nil。按行读取拆分后剩下的数据会作为一条原始数据返回。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?timeout g_timeout | int / float / nil | nil | 等待上限（秒）；nil 一直等待，0 不等待，正数可含小数 |

```lisp
ycSubProcess::CreateJob("echo" "a")->start()->wait()->stdout()->read()
; => "a\n"

aj = ycSubProcess::CreateJob("cat")->start()
aj->send("hello")
aj->stdout()->read()
; => "hello\n"
aj->kill()
```

#### readLine <sub>`method`</sub>

```text
aj->stdout()->readLine(
    [ ?timeout g_timeout ]
)
=> str | nil
```

读取第一行并移除；一行指到第一个换行符为止，返回值包含该换行符。末尾没有换行符的残行也算一行。默认 `?timeout nil` 一直等待到出现换行或数据源结束；`?timeout 0` 只看当前数据，当前没有换行时立即返回 nil 且已有数据保持不变；正数最多等待指定秒数；负数或非数值抛出类型化的 `ycException` 错误。进程已经结束时，直接把剩余残行作为最后一行返回；没有数据则返回 nil。手工创建且没有关联任务的 `Stream` 没有可等待的数据源，立即返回 nil。

按行读取会拆开原始数据块，拆出的剩余部分会留在流首；因此下一次 `text()`、`peek()`、`size()` 或 `read()` 都能看到它。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?timeout g_timeout | int / float / nil | nil | 等待上限（秒）；nil 一直等待，0 不等待，正数可含小数 |

```lisp
st = makeInstance('ycSubProcess::Stream)
st->push("hello")
st->readLine()
; => "hello"（手工 Stream 没有数据源可等，残行立即作为最后一行交出）
st->push("\n")
st->readLine()
; => "\n"
st->readLine()
; => nil

aj = ycSubProcess::CreateJob("cat")->start()
aj->send("hello")
aj->stdout()->readLine()
; => "hello\n"
aj->kill()
```

> 请求等待时，如果任务处于暂停状态且没有完整行，会抛出类型化的 `ycException` 错误；先 `continue()` 或 `kill()` 再读取。

#### peekLine <sub>`method`</sub>

```text
aj->stdout()->peekLine(
    [ x_index ]
)
=> str | nil
```

获取指定行但不移除，也不等待。索引 0 起算，负值从末尾算；空流或索引越界时返回 nil。没有换行符的当前残行也会作为最后一行返回。

行规则与 `readLine()`、`lines()` 一致：到第一个换行符为止（包含换行符），末尾换行不产生额外空行，`\r` 保留在行内。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| x_index | int | 0 | 行索引；0 起算，负值从末尾算 |

```lisp
st = makeInstance('ycSubProcess::Stream)
st->push("123\n456")
st->peekLine()
; => "123\n"
st->peekLine(-1)
; => "456"
st->peekLine(2)
; => nil
```

### ycSubProcess::Elapsed <sub>`class`</sub>

一个时间流逝对象，用于记录和计算任务进程执行时间。

**方法**

> 必须使用 `->` 符号调用方法。

#### mark <sub>`method`</sub>

```text
aj->elapsed()->mark()
=> str | nil
```

标记时间点。

前两次调用会返回当前时间，并依次记录为开始时间和结束时间，此后每次调用只会返回 `nil` 无实际效果。

跟随 `AsyncJob` 使用时不需要手动执行，任务会在进程启动和结束时会自动记录。

```lisp
aj->elapsed()->mark()
; => "Sep 27 19:46:09 2026"

aj->elapsed()->mark()
; => "Sep 27 19:46:10 2026"

aj->elapsed()->mark()
; => nil
```

#### getStart <sub>`method`</sub>

```text
aj->elapsed()->getStart()
=> str | nil
```

获取开始时间。

当开始时间未标记时返回 `nil`。

```lisp
aj->elapsed()->getStart()
; => "Sep 27 19:46:09 2026"
```

#### getEnd <sub>`method`</sub>

```text
aj->elapsed()->getEnd()
=> str | nil
```

获取结束时间。

当结束时间未标记时返回 `nil`。

```lisp
aj->elapsed()->getEnd()
; => "Sep 27 19:46:10 2026"
```

#### getSeconds <sub>`method`</sub>

```text
aj->elapsed()->getSeconds()
=> int
```

获取流逝时间，单位 **秒**。

当开始和结束时间未标记时会抛出类型化的 `ycException` 错误。

```lisp
aj->elapsed()->getSeconds()
; => 1
```

#### humanReadable <sub>`method`</sub>

```text
aj->elapsed()->humanReadable()
=> str
```

以人类可读格式返回耗时信息；起止时间未标记时经 `getSeconds()` 抛出类型化的 `ycException` 错误。

返回的格式有如下几种情况：

| 耗时(s) | 示例 |
| --- | --- |
| 0 | `~0s` |
| 1 | `1s` |
| 60 | `1m` |
| 61 | `1m1s` |
| 3600 | `1h` |
| 3601 | `1h1s` |
| 3660 | `1h1m` |
| 3661 | `1h1m1s` |

```lisp
aj->elapsed()->humanReadable()
; => "1s"（示例值）
```

## 错误类

错误类继承关系：

```text
ycException::Error
└── ycSubProcess::Error
    ├── ycSubProcess::TimeoutError
    └── ycSubProcess::ProcessError
```

+ `ycSubProcess::TimeoutError`：`Run` / `RunWithRead` 在 `?timeout` 内未等到进程结束。
+ `ycSubProcess::ProcessError`：`await(?check t)` 遇到非零退出码，或进程结束但退出码不可用。
+ `ycSubProcess::Error`：上述两类之外的子进程运行时错误基类。

任务未启动、重复启动、已暂停、已过期等调用方式或状态错误抛出 `ycException::StateError` 或 `ycException::ArgumentError`；依赖模块未加载抛出 `ycException::DependencyError`；回调抛出的错误只打印，不改变任务结果。

```lisp
ycTry(
    ycSubProcess::Run("sleep" 2 ?timeout 1)
    ?except(e)
        ycErrorCase(e
            (ycSubProcess::TimeoutError "timeout")
            (ycSubProcess::ProcessError "process")
            (t "other")
        )
)
; => "timeout"
```

[返回首页](../../README.md)
