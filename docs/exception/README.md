# ycException

[返回首页](../../README.md)

Cadence SKILL++ 的对象化错误与语句级捕获库：错误携带类别、消息、来源、上下文与原因链，调用方按类分派而不用解析消息字符串。

## 概要

+ 所有错误类继承 `ycException::Error`；实例判定用 `classp`，子类自动匹配父类。
+ 错误对象只读：`message()`、`source()`、`context()`、`cause()`、`details()` 返回构造与最近一次抛出点的信息。
+ `Raise` 与 `e->raise(...)` 等价；`?context` 省略时沿用已有上下文，没有则自动取调用者名。
+ `ycTry` 按语句捕获：本体在前，`?except` / `?finally` 分段；处理器先执行，`?finally` 最后执行。
+ `ycErrorCase` 按错误类分派，写法接近 `case`；分支先写具体子类，再写父类。
+ `ycExceptionDef` 一行定义自定义错误类与构造器；类名必须先登记进所在模块的命名空间。
+ 参数类原生 `error()`（消息形如 `argument #N`、`argument for keyword` 或 `argument ... should be`）自动包装为 `TypeError`；其余原生 `error()` 包装为 `NativeError`；外来 `throw` 包装为 `ControlError`。原始载荷不可恢复。
+ 错误模块本身不主动打印或记录日志；需要输出时显式调用 `warn` / `print`。顶层没有 `ycTry` 时由 `Raise` 退化为原生 `error()` 输出描述，`ycException` 命名空间的错误类省略 `ycException::` 前缀。
+ `printself` / `%A` 输出对象字段形式 `ycException::IOError(message="...", source="...", context=..., cause=..., details=...)`；`message` 字段超长时只显示前 1000 字节，`cause` 字段只显示原因对象的类名、不展开原因链。`LastRaised()` 可取回最近一次抛出的完整错误对象。

## 快速上手

```lisp
; 构造与读取
e = ycException::IOError("file not found: %s" "./x")
e->message()
; => "file not found: ./x"
e->source()
; => "ycException::IOError"

; 捕获、处理与清理
ycTry(
    e->raise(?context "ycIO::Open")
    ?except(err)
        printf("%s: %s\n" err->context() err->message())
    ?finally
        printf("cleanup\n")
)
; => 依次打印 "ycIO::Open: file not found: ./x" 与 "cleanup"

; 按类分派
ycErrorCase(e
    (ycException::ValueError "value")
    (ycException::IOError "io")
    (t "other")
)
; => "io"

; 自定义错误类
ycExceptionDef(MyError ycException::ValueError ?source "ycMy::Error")
MyError("bad record: %d" 7)->message()
; => "bad record: 7"
```

## API 参考

错误类条目的编号与「错误类」树逐级对应：根类 `Error` 不编号，直接子类从 `1.` 起，更深层按 `1.1.`、`1.1.1.` 展开；其余符号不参与编号。

### ycException::Error <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::Error(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::Error
```

**描述**

构造通用错误对象。`t_fmt` 是消息或格式串；给出格式参数时按 `lsprintf` 规则展开，没有格式参数时原样作为消息，因此普通消息中的 `%` 不需要转义。`?source` 省略时默认为 `"ycException::Error"`，显式 `?source nil` 表示无来源。`?cause` 用于串接上一级错误。`?details` 接受表或 `nil`，用于携带标准字段之外的结构化信息；表按只读约定使用，换上下文重抛时保留。

`printself` / `%A` 输出对象字段形式 `ycException::Error(message="...", source="...", context=..., cause=..., details=...)`；`cause` 字段只显示原因对象的类名，不展开原因链。消息中的引号与反斜杠按字面量形式转义。完整消息保留在 `message()` 中，`printself` 的 `message` 字段最多取前 1000 字节，超出部分以 `... (N bytes omitted)` 标记，并保证不截断 UTF-8 字符。

构造器参数校验由共享工厂 `ycException::New` 执行，因此参数错误的消息前缀是 `ycException::New`，而不是具体子类名。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| t_fmt | str |  | 消息或格式串；不是字符串时抛出 `ycException::ArgumentError` |
| ?source g_source | str / nil | `"ycException::Error"` | 错误来源；显式 `nil` 表示不记录 |
| ?cause g_cause | Error / nil | nil | 原因链的上一级错误；不是错误对象时抛出 `ycException::ArgumentError` |
| ?details g_details | table / nil | nil | 结构化详情表；不是表且不是 `nil` 时抛出 `ycException::ArgumentError` |
| g_args | any |  | 可选格式参数；省略时 `t_fmt` 原样作为消息 |

**返回值**

`ycException::Error` — 新错误对象。

**例程**

```lisp
e = ycException::Error("plain 100%")
e->message()
; => "plain 100%"

e = ycException::Error("count=%d" 3)
e->message()
; => "count=3"
e->source()
; => "ycException::Error"

inner = ycException::ValueError("inner")
outer = ycException::Error("outer" ?cause inner)
outer->cause() == inner
; => t
```

**方法**

> 必须使用 `->` 符号调用方法。

#### 方法

##### message <sub>`method`</sub>

```text
e->message()
=> str
```

返回构造时格式化后的完整消息；显示路径的裁剪不改变这里的结果。

**例程**

```lisp
ycException::Error("hello")->message()
; => "hello"
```

##### source <sub>`method`</sub>

```text
e->source()
=> str / nil
```

返回错误来源：构造时给出的模块名、类名缺省来源，或原生边界包装的 `nil`。自动包装原生 `error()` 时，`errset` 不提供原始调用函数，因此返回 `nil`；显式 `?source nil` 也为 `nil`。

**例程**

```lisp
ycException::IOError("x")->source()
; => "ycException::IOError"
ycException::IOError("x" ?source nil)->source()
; => nil
```

##### context <sub>`method`</sub>

```text
e->context()
=> str / nil
```

返回最近一次抛出点的上下文。尚未抛出过的对象为 `nil`；同一对象在不同函数中以不同上下文重抛时，只保留最近一次。

**例程**

```lisp
e = ycException::Error("x")
e->context()
; => nil

ycTry(
    e->raise(?context "ycLib::Load")
    ?except(err)
        err->context()
)
; => "ycLib::Load"
```

##### cause <sub>`method`</sub>

```text
e->cause()
=> Error / nil
```

返回原因链的上一级错误。

**例程**

```lisp
inner = ycException::ValueError("inner")
ycException::IOError("outer" ?cause inner)->cause() == inner
; => t
```

##### details <sub>`method`</sub>

```text
e->details()
=> table / nil
```

返回构造时传入的结构化详情表；未提供时为 `nil`。详情表用于携带标准字段之外的信息，例如解码位置、路径、返回码。表按只读约定使用；换上下文重抛保留同一个表引用，不做深拷贝。

**例程**

```lisp
d = makeTable("demoDetails")
d['line] = 7
e = ycException::Error("bad record" ?details d)
e->details()['line]
; => 7
```

##### raise <sub>`method`</sub>

```text
e->raise(
    [ ?context g_context ]
)
=> never
```

抛出自身，与 `ycException::Raise(e ...)` 等价。`?context` 省略时保留对象已有上下文；对象没有上下文时自动取调用者名；`?context nil` 清空；字符串覆盖。需要换上下文时生成同类型副本，原对象不变。每次成功抛出后，可用 `ycException::LastRaised()` 取回本次错误对象。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?context g_context | str / nil | 省略 | 抛出上下文；显式 `nil` 清空，非字符串抛出 `ycException::ArgumentError` |

**例程**

```lisp
ycTry(
    ycException::Error("boom")->raise(?context "ycRun")
    ?except(e)
        e->context()
)
; => "ycRun"
```

##### print <sub>`method`</sub>

```text
e->print(
    [ g_port ]
)
=> ycException::Error
```

把顶层错误描述（形如 `IOError @上下文 | 消息`，`ycException` 命名空间的错误类省略 `ycException::` 前缀）写入输出端口，末尾追加换行；不抛出错误对象本身。`g_port` 省略或为 `nil` 时写 `poport`；支持原生输出端口（如 `poport`、`errport`、`woport`、`outfile` 返回的文件端口）以及 `ycIO::Port` / `ycIO::StringPort`。端口不是输出端口或类型不支持时抛出 `ycException::ArgumentError`；写入失败抛出 `ycException::WriteError`；`ycIO` 包装端口自身的状态错误原样抛出。返回 `self`，支持链式调用。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_port | port / ycIO::Port / ycIO::StringPort / nil | nil | 可选输出端口；省略或 `nil` 写 `poport`；非输出端口或非法类型抛出 `ycException::ArgumentError` |

**例程**

```lisp
e = ycException::IOError("cannot open")
w = ycIO::ToString()
e->print(w)
w->close()
w->text()
; => "IOError | cannot open\n"

e->print(errport)
; 将 "IOError | cannot open\n" 写入 errport
```

##### warn <sub>`method`</sub>

```text
e->warn()
=> ycException::Error
```

使用原生 `warn` 队列输出顶层错误描述，末尾追加换行；不抛出错误对象。顶层返回后由系统显示为 `*WARNING* IOError @上下文 | 消息`（`ycException` 命名空间的错误类省略前缀），可用 `muffleWarnings` / `getMuffleWarnings` 控制或读取。返回 `self`，支持链式调用。

**例程**

```lisp
ycException::ValueError("bad value")->warn()
; 顶层显示：*WARNING* ValueError | bad value
```

##### toSkill <sub>`method`</sub>

```text
e->toSkill(
    [ ?includeDetails g_includeDetails ]
)
=> list
```

返回错误快照 `(类名 消息 来源 上下文 原因快照)`；原因快照是对 `cause()` 递归调用 `toSkill()` 的结果，没有原因时为 `nil`。`?includeDetails` 非 `nil` 时在快照末尾追加 `details` 表，原因快照也使用同一选项。

**例程**

```lisp
ycException::IOError("x" ?source "src")->toSkill()
; => (ycException::IOError "x" "src" nil nil)

d = makeTable("demoDetails")
d['line] = 7
e = ycException::IOError("x" ?details d)
length(e->toSkill())
; => 5
length(e->toSkill(?includeDetails t))
; => 6
```

以下内置错误类使用与 `ycException::Error` 相同的构造方式：`t_fmt`、`?source`、`?cause`、`?details` 与 `g_args` 的含义不变，默认来源为各自类名。条目只列签名、含义与例程，避免重复同一张参数表。

#### 1. ycException::IOError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::IOError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::IOError
```

表示文件、端口等底层 I/O 失败。数据库错误由具体模块自己的错误基类表达，不要依赖 `ycException::IOError` 统一捕获。构造参数与 `Error` 相同，默认来源为 `"ycException::IOError"`；继承 `Error` 的全部方法。

**例程**

```lisp
e = ycException::IOError("cannot open %s" "./x")
classp(e 'ycException::IOError)
; => t
classp(e 'ycException::Error)
; => t
```

##### 1.1. ycException::PathNotFoundError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::PathNotFoundError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::PathNotFoundError
```

表示目标路径不存在；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::PathNotFoundError"`。

**例程**

```lisp
classp(ycException::PathNotFoundError("p") 'ycException::IOError)
; => t
```

##### 1.1.1. ycException::BrokenSymlinkError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::BrokenSymlinkError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::BrokenSymlinkError
```

表示符号链接本身存在但目标不存在；继承 `PathNotFoundError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::BrokenSymlinkError"`。

**例程**

```lisp
classp(ycException::BrokenSymlinkError("b") 'ycException::PathNotFoundError)
; => t
```

##### 1.2. ycException::NotFileError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::NotFileError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::NotFileError
```

表示目标存在但不是普通文件；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::NotFileError"`。

**例程**

```lisp
classp(ycException::NotFileError("f") 'ycException::IOError)
; => t
```

##### 1.3. ycException::NotDirectoryError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::NotDirectoryError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::NotDirectoryError
```

表示目标存在但不是目录；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::NotDirectoryError"`。

**例程**

```lisp
classp(ycException::NotDirectoryError("d") 'ycException::IOError)
; => t
```

##### 1.4. ycException::AlreadyExistsError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::AlreadyExistsError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::AlreadyExistsError
```

表示创建目标时路径已存在；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::AlreadyExistsError"`。

**例程**

```lisp
classp(ycException::AlreadyExistsError("a") 'ycException::IOError)
; => t
```

##### 1.5. ycException::DirectoryNotEmptyError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::DirectoryNotEmptyError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::DirectoryNotEmptyError
```

表示删除目录时目录非空；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::DirectoryNotEmptyError"`。

**例程**

```lisp
classp(ycException::DirectoryNotEmptyError("d") 'ycException::IOError)
; => t
```

##### 1.6. ycException::PermissionError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::PermissionError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::PermissionError
```

表示权限不足的错误基类；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::PermissionError"`。

**例程**

```lisp
classp(ycException::PermissionError("p") 'ycException::IOError)
; => t
```

##### 1.6.1. ycException::NotReadableError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::NotReadableError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::NotReadableError
```

表示目标不可读；继承 `PermissionError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::NotReadableError"`。

**例程**

```lisp
classp(ycException::NotReadableError("r") 'ycException::PermissionError)
; => t
```

##### 1.6.2. ycException::NotWritableError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::NotWritableError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::NotWritableError
```

表示目标不可写；继承 `PermissionError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::NotWritableError"`。

**例程**

```lisp
classp(ycException::NotWritableError("w") 'ycException::PermissionError)
; => t
```

##### 1.6.3. ycException::NotExecutableError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::NotExecutableError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::NotExecutableError
```

表示目标不可执行；继承 `PermissionError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::NotExecutableError"`。

**例程**

```lisp
classp(ycException::NotExecutableError("x") 'ycException::PermissionError)
; => t
```

##### 1.7. ycException::OpenError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::OpenError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::OpenError
```

表示无法打开目标；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::OpenError"`。

**例程**

```lisp
classp(ycException::OpenError("o") 'ycException::IOError)
; => t
```

##### 1.8. ycException::ReadError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::ReadError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::ReadError
```

表示底层读取失败；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::ReadError"`。

**例程**

```lisp
classp(ycException::ReadError("r") 'ycException::IOError)
; => t
```

##### 1.9. ycException::WriteError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::WriteError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::WriteError
```

表示底层写入失败；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::WriteError"`。

**例程**

```lisp
classp(ycException::WriteError("w") 'ycException::IOError)
; => t
```

##### 1.10. ycException::FlushError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::FlushError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::FlushError
```

表示刷新缓冲失败；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::FlushError"`。

**例程**

```lisp
classp(ycException::FlushError("f") 'ycException::IOError)
; => t
```

##### 1.11. ycException::SeekError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::SeekError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::SeekError
```

表示定位失败；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::SeekError"`。

**例程**

```lisp
classp(ycException::SeekError("s") 'ycException::IOError)
; => t
```

##### 1.12. ycException::OperationError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::OperationError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::OperationError
```

表示无法归入更具体类别的文件系统操作失败；继承 `IOError` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::OperationError"`。

**例程**

```lisp
classp(ycException::OperationError("o") 'ycException::IOError)
; => t
```

#### 2. ycException::ArgumentError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::ArgumentError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::ArgumentError
```

表示调用方传参或调用方式错误；`TypeError` 是它的子类。构造参数与 `Error` 相同，默认来源为 `"ycException::ArgumentError"`。

**例程**

```lisp
classp(ycException::TypeError("t") 'ycException::ArgumentError)
; => t
```

##### 2.1. ycException::TypeError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::TypeError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::TypeError
```

表示参数类型不符；继承 `ArgumentError` 的全部方法。`ycTry` 捕获的原生错误若消息形如 argstring 诊断（`argument #N`、`argument for keyword` 或 `argument ... should be`），也自动归类为此类。构造参数与 `Error` 相同，默认来源为 `"ycException::TypeError"`。

**例程**

```lisp
ycException::TypeError("expected a list, got %A" 42)->message()
; => "expected a list, got 42"
```

#### 3. ycException::ValueError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::ValueError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::ValueError
```

表示取值非法或内容/格式不符；继承 `Error` 的全部方法。构造参数与 `Error` 相同，默认来源为 `"ycException::ValueError"`。

**例程**

```lisp
classp(ycException::ValueError("bad") 'ycException::Error)
; => t
```

##### 3.1. ycException::RangeError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::RangeError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::RangeError
```

表示索引、长度、数值或时间越界；继承 `ValueError` 的全部方法。默认来源为 `"ycException::RangeError"`。

**例程**

```lisp
classp(ycException::RangeError("r") 'ycException::ValueError)
; => t
```

##### 3.2. ycException::ParseError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::ParseError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::ParseError
```

表示输入文本的语法或结构无法解析；继承 `ValueError` 的全部方法。默认来源为 `"ycException::ParseError"`。

**例程**

```lisp
classp(ycException::ParseError("p") 'ycException::ValueError)
; => t
```

##### 3.3. ycException::DecodeError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::DecodeError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::DecodeError
```

表示输入文本解码失败；继承 `ValueError` 的全部方法。默认来源为 `"ycException::DecodeError"`。

**例程**

```lisp
classp(ycException::DecodeError("d") 'ycException::ValueError)
; => t
```

##### 3.4. ycException::EncodeError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::EncodeError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::EncodeError
```

表示值无法表示为目标格式；继承 `ValueError` 的全部方法。默认来源为 `"ycException::EncodeError"`。

**例程**

```lisp
classp(ycException::EncodeError("e") 'ycException::ValueError)
; => t
```

##### 3.5. ycException::KeyError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::KeyError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::KeyError
```

表示字典或映射中不存在请求的键；继承 `ValueError` 的全部方法。默认来源为 `"ycException::KeyError"`。

**例程**

```lisp
classp(ycException::KeyError("k") 'ycException::ValueError)
; => t
```

#### 4. ycException::StateError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::StateError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::StateError
```

表示对象或资源的当前状态不允许该操作（已关闭、未启动、队列已满等）。构造参数与 `Error` 相同，默认来源为 `"ycException::StateError"`。

**例程**

```lisp
classp(ycException::StateError("s") 'ycException::Error)
; => t
```

#### 5. ycException::DependencyError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::DependencyError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::DependencyError
```

表示操作依赖的模块或特性尚未加载；继承 `Error` 的全部方法。默认来源为 `"ycException::DependencyError"`。

**例程**

```lisp
classp(ycException::DependencyError("d") 'ycException::Error)
; => t
```

#### 6. ycException::NotSupportedError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::NotSupportedError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::NotSupportedError
```

表示请求的格式、特性或操作不受支持。构造参数与 `Error` 相同，默认来源为 `"ycException::NotSupportedError"`。

**例程**

```lisp
classp(ycException::NotSupportedError("n") 'ycException::Error)
; => t
```

#### 7. ycException::InternalError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::InternalError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::InternalError
```

表示内部不变量被破坏或进入“本不该发生”的分支。构造参数与 `Error` 相同，默认来源为 `"ycException::InternalError"`。

**例程**

```lisp
classp(ycException::InternalError("i") 'ycException::Error)
; => t
```

#### 8. ycException::NativeError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::NativeError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::NativeError
```

包装非参数类原生 `error()`；消息形如 argstring 诊断的原生参数错误由 `TypeError` 包装。由 `ycTry` 自动创建时 `source()` 为 `nil`：`errset` 不提供原始调用函数，边界类别由 `NativeError` 类本身表达；消息开头的 `*Error* ` 前缀会被去掉。也可以手动构造；默认来源为 `"ycException::NativeError"`。

**例程**

```lisp
ycTry(
    error("native boom")
    ?except(e)
        list(className(e) e->message())
)
; => (ycException::NativeError "native boom")
```

#### 9. ycException::ControlError <sub>`function`</sub> <sub>`class`</sub>

```text
ycException::ControlError(
    t_fmt
    [ ?source g_source ]
    [ ?cause g_cause ]
    [ ?details g_details ]
    [ g_args ... ]
)
=> ycException::ControlError
```

包装未匹配的外来 `throw`。原始载荷不可恢复，只能得到通用的抛出错误消息；自动包装时 `source()` 为 `nil`。也可以手动构造；默认来源为 `"ycException::ControlError"`。

**例程**

```lisp
ycTry(
    throw('other 1)
    ?except(e)
        classp(e 'ycException::ControlError)
)
; => t
```

### ycException::Raise <sub>`function`</sub>

```text
ycException::Raise(
    g_err
    [ ?context g_context ]
)
=> never
```

函数式抛出入口，与 `e->raise(...)` 等价。只接受 `ycException::Error` 及其子类；上下文解析规则与 `raise` 方法相同。每次成功抛出后，可用 `ycException::LastRaised()` 取回本次错误对象。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_err | Error |  | 待抛出的错误对象；其他类型抛出 `ycException::ArgumentError` |
| ?context g_context | str / nil | 省略 | 抛出上下文；显式 `nil` 清空，非字符串抛出 `ycException::ArgumentError` |

**返回值**

`never` — 总是抛出错误对象，不返回。

**例程**

```lisp
ycTry(
    ycException::Raise(ycException::ValueError("bad"))
    ?except(e)
        e->message()
)
; => "bad"
```

### ycException::LastRaised <sub>`function`</sub>

```text
ycException::LastRaised()
=> ycException::Error / nil
```

返回最近一次通过 `ycException::Raise` 或 `e->raise(...)` 抛出的错误对象。记录发生在真正抛出之前，因此顶层显示裁剪后的消息并中断后仍可查询；后续再次抛出会覆盖上一条记录。

只记录进入 `Raise` / `raise` 的错误。原生 `error()` 直接产生、被 `ycTry` 捕获且没有重抛时不会更新记录；在处理器里再次 `raise` 后才会更新。

**参数**

无。

**返回值**

`ycException::Error / nil` — 最近一次抛出的错误对象；尚未抛出过时为 `nil`。

**例程**

```lisp
ycTry(
    ycException::IOError(
        "big report"
        ?source "ycReport"
    )->raise(?context "ycReport::Run")
    ?except(e)
        ycException::LastRaised() == e
)
; => t

ycTry(
    ycException::IOError(
        "big report"
        ?source "ycReport"
    )->raise(?context "ycReport::Run")
    ?except(e)
        ycException::LastRaised()->toSkill()
)
; => (ycException::IOError "big report" "ycReport" "ycReport::Run" nil)
```

### ycException::New <sub>`function`</sub>

```text
ycException::New(
    s_class
    t_fmt
    l_args
    [ g_source ]
    [ g_cause ]
    [ ?details g_details ]
)
=> ycException::Error
```

按错误类名构造实例。供各构造器与跨模块子类共用；日常使用直接调用具体类构造器即可。`s_class` 必须是 `ycException::Error` 的子类，`l_args` 为空时 `t_fmt` 原样作为消息；`?details` 接受表或 `nil`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| s_class | sym |  | 目标错误类名 |
| t_fmt | str |  | 消息或格式串 |
| l_args | list |  | 格式参数列表；空列表表示不格式化 |
| g_source | str / nil | nil | 来源 |
| g_cause | Error / nil | nil | 原因错误 |
| ?details g_details | table / nil | nil | 结构化详情表 |

**返回值**

`ycException::Error` — 指定类的新实例；类不存在、不是错误子类或构造失败时抛出 `ycException::ArgumentError`。

`New` 用 `errset` 包住构造过程；自定义子类的 `initializeInstance` 不应在其中主动 `Raise`，否则会被压成“cannot construct”诊断。

**例程**

```lisp
e = ycException::New('ycException::IOError "made %s" list("x") "src" nil)
e->message()
; => "made x"
e->source()
; => "src"

d = makeTable("newDetails")
d['code] = 9
ycException::New('ycException::Error "made" nil nil nil ?details d)->details()['code]
; => 9
```

### ycTry <sub>`macro`</sub>

```text
ycTry(
    body ...
    [ ?except ]
    [ ?except() ]
    [ ?except(s_name) ]
    handler ...
    [ ?finally ]
    [ ?finally() ]
    cleanup ...
)
=> any
```

语句级捕获。第一个 `?except` / `?finally` 之前的全部形式是本体；处理器先执行，`?finally` 最后执行。

+ `?except` 与 `?except()` 等效：处理器不接收错误变量。
+ `?except(e)` 把错误对象绑定到局部变量 `e`；`e` 只在处理器段内可见。
+ `?finally` 与 `?finally()` 等效；不接受绑定。
+ `?finally` 在正常返回、抛出、原生错误与外来 `throw` 四条路径上都执行。
+ 没有 `?except` 时，捕获到的错误继续抛出；`?finally` 仍会执行。
+ `{ ... }` 只是把多条语句合成一个 `progn` 的可选分组，不写也可以。
+ 本体为空、重复关键字、`?except` 出现在 `?finally` 之后、未知 `?xxx`、`?except(...)` 参数非法时，在展开期抛出 `ycException::ArgumentError`。
+ 处理器自身抛出异常或重抛时，`?finally` 仍会执行；清理段自身抛出异常会覆盖原错误，且不会自动建立 `cause` 链。需要保留原错误时，在 `?except` 中执行可能失败的清理并用 `?cause` 显式包装；`?finally` 只应放不会抛出异常的收尾。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| body | any |  | 本体表达式，至少一个 |
| ?except s_name | sym |  | 可选；省略参数表示不绑定错误对象 |
| handler | any |  | `?except` 之后的处理器表达式，至少一个 |
| ?finally |  |  | 可选；其后为清理表达式 |
| cleanup | any |  | `?finally` 之后的清理表达式，可为空 |

**返回值**

`any` — 本体最后一个表达式的值；有处理器时为处理器最后一个表达式的值；无处理器且发生错误时继续抛出。

**例程**

```lisp
ycTry(
    printf("work\n")
    ycException::Error("boom")->raise()
    ?except(e)
        printf("caught: %s\n" e->message())
    ?finally
        printf("done\n")
)
; => 依次打印 work / caught: boom / done

; 只做清理
ycTry(
    printf("work\n")
    ?finally
        printf("cleanup\n")
)
; => 依次打印 work / cleanup
```

### ycErrorCase <sub>`macro`</sub>

```text
ycErrorCase(
    g_expr
    (s_class form ...)
    ((s_class1 s_class2 ...) form ...)
    ...
    (t form ...)
)
=> any
```

按错误类分派已捕获的错误；它不负责捕获，捕获请用 `ycTry`。表达式只求值一次；`t` 必须最后；无匹配且无 `t` 时返回 `nil`。表达式不是 `ycException::Error` 时抛出 `ycException::ArgumentError`。每个分支至少一个表达式，空分支在展开期抛出 `ycException::ArgumentError`。分支先写具体子类、再写父类，否则父类分支会截走子类。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_expr | Error |  | 待检查的错误对象 |
| s_class | sym |  | 单个类分支 |
| s_class1 ... | sym |  | 多个类分支，命中任一即可 |
| t | sym |  | 默认分支，必须最后 |
| form | any |  | 分支表达式 |

**返回值**

`any` — 匹配分支最后一个表达式的值；无匹配且无 `t` 时为 `nil`。

**例程**

```lisp
ycErrorCase(ycException::TypeError("bad")
    (ycException::IOError
        "io"
    )
    ((ycException::ValueError ycException::TypeError)
        "value-or-type"
    )
    (t
        "other"
    )
)
; => "value-or-type"
```

**类名简写**

标准写法是全限定类名；未限定名只作为 `ycErrorCase` 的扩展写法，不影响其他类名解析。

解析流程：

```text
类名
├─ 含 ::
│  ├─ 类存在且是 Error 子类 → 使用
│  └─ 否则 → 展开期抛出 ArgumentError
└─ 未限定
   ├─ 当前命名空间有同名符号
   │  ├─ 是 Error 子类 → 使用 当前命名空间::类名
   │  └─ 否则 → 展开期抛出 ArgumentError
   └─ 没有同名符号
      ├─ ycException::同名类存在且是 Error 子类 → 使用
      └─ 否则 → 展开期抛出 ArgumentError
```

例如，在 `ycJson` 命名空间中：

| 写法 | 解析为 |
| --- | --- |
| `EncodeError` | `ycJson::EncodeError` |
| `ValueError` | `ycException::ValueError` |
| `ycException::EncodeError` | `ycException::EncodeError` |

```lisp
; 当前命名空间优先
ycErrorCase(ycJson::EncodeError("bad")
    (EncodeError "json")
    (ycException::EncodeError "base")
    (t "other")
)
; => "json"

; 当前命名空间没有 ValueError，回退到 ycException
ycErrorCase(ycException::ValueError("bad")
    (ValueError "value")
    (t "other")
)
; => "value"

; 多类分支逐项解析
ycErrorCase(ycException::TypeError("bad")
    ((ValueError TypeError) "value-or-type")
    (t "other")
)
; => "value-or-type"
```

在 `ycSQLite` 命名空间中写 `Error` 会解析为 `ycSQLite::Error`；要匹配基础类必须写 `ycException::Error`。

当前命名空间存在同名函数、变量或非 Error 类时，同样会阻止回退，并在宏展开期抛出 `ycException::ArgumentError`；需要基础类时请写全限定名。

### ycExceptionDef <sub>`macro`</sub>

```text
ycExceptionDef(
    s_name
    s_parent
    [ ?source t_source ]
)
=> progn
```

一行定义错误子类及其构造器。展开为同名的 `defclass` 与 `procedure`；构造器支持格式串、`?source`、`?cause`、`?details` 与格式参数。`?source` 省略时取类名的基础名；显式 `?source nil` 表示默认来源为 `nil`；需要模块前缀时显式传入字符串。父类必须已加载且属于 `ycException::Error` 继承链。

`NativeError` / `ControlError` 是边界包装类，宏会拒绝把它们或其子类作为父类。

在模块中使用时，必须先把子类名登记进本模块的 `src/ns.il`，再调用本宏；`ns.il` 先于源码加载，类名才能落在本模块命名空间。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| s_name | sym |  | 子类名，不参与求值 |
| s_parent | sym |  | 父类名，不参与求值，必须是已加载的错误类 |
| ?source t_source | str / nil | 类名基础名 | 生成构造器的默认来源；显式 `nil` 表示无来源 |

**返回值**

`progn` — 展开为类定义与构造器定义；参数非法时抛出 `ycException::ArgumentError`。

**例程**

```lisp
ycExceptionDef(MyError ycException::ValueError ?source "ycMy::Error")

e = MyError("bad record: %d" 7)
e->message()
; => "bad record: 7"
e->source()
; => "ycMy::Error"
classp(e 'ycException::ValueError)
; => t

ycErrorCase(e
    (MyError "mine")
    (ycException::ValueError "value")
)
; => "mine"

d = makeTable("myDetails")
d['code] = 7
MyError("bad" ?details d)->details()['code]
; => 7
```

## 错误类

### 内置错误类

```text
ycException::Error
├── IOError
│   ├── PathNotFoundError
│   │   └── BrokenSymlinkError
│   ├── NotFileError
│   ├── NotDirectoryError
│   ├── AlreadyExistsError
│   ├── DirectoryNotEmptyError
│   ├── PermissionError
│   │   ├── NotReadableError
│   │   ├── NotWritableError
│   │   └── NotExecutableError
│   ├── OpenError
│   ├── ReadError
│   ├── WriteError
│   ├── FlushError
│   ├── SeekError
│   └── OperationError
├── ArgumentError
│   └── TypeError
├── ValueError
│   ├── RangeError
│   ├── ParseError
│   ├── DecodeError
│   ├── EncodeError
│   └── KeyError
├── StateError
├── DependencyError
├── NotSupportedError
├── InternalError
├── NativeError
└── ControlError
```

文件错误类含义：

| 类 | 含义 |
| --- | --- |
| `PathNotFoundError` | 目标路径不存在 |
| `BrokenSymlinkError` | 符号链接本身存在，但目标不存在 |
| `NotFileError` | 目标存在，但不是普通文件 |
| `NotDirectoryError` | 目标存在，但不是目录 |
| `AlreadyExistsError` | 创建目标时路径已存在 |
| `DirectoryNotEmptyError` | 删除目录时目录非空 |
| `PermissionError` | 权限不足的基类 |
| `NotReadableError` | 目标不可读 |
| `NotWritableError` | 目标不可写 |
| `NotExecutableError` | 目标不可执行 |
| `OpenError` | 无法打开目标 |
| `ReadError` | 底层读取失败 |
| `WriteError` | 底层写入失败 |
| `FlushError` | 刷新缓冲失败 |
| `SeekError` | 定位失败 |
| `OperationError` | 无法归入更具体类别的文件系统操作失败 |

### 模块扩展

```text
ycException::DecodeError
├── ycJson::DecodeError
├── ycYaml::DecodeError
├── ycCsv::DecodeError
├── ycToml::DecodeError
└── ycIni::DecodeError

ycException::EncodeError
├── ycJson::EncodeError
├── ycYaml::EncodeError
├── ycCsv::EncodeError
├── ycToml::EncodeError
└── ycIni::EncodeError

ycException::Error
├── ycSQLite::Error
│   ├── ycSQLite::BusyError
│   ├── ycSQLite::ConstraintError
│   └── ycSQLite::SessionError
└── ycSubProcess::Error
    ├── ycSubProcess::TimeoutError
    └── ycSubProcess::ProcessError
```

## 错误类扩展

扩展模块按以下顺序落地：

1. 在 `src/ns.il` 的 `addToNamespace` 名单中加入错误类名，标注 `proc, class`。
2. 在源码中调用 `ycExceptionDef(错误类名 父类名 ?source "模块::来源")`；父类必须属于 `ycException::Error` 继承链，且不能是 `NativeError` / `ControlError` 边界类。
3. 模块加载顺序排在 `ycException` 之后；宏生成的构造器在调用期解析 `ycException::New`。
4. 需要结构化字段时优先使用 `?details` 表，不要依赖手写子类的额外槽；额外槽在换上下文重抛时不会保留。

生成的构造器与 `Error` 共用全部访问器、`raise`、`toSkill` 与 `printself`，不需要重复实现。

## 边界

+ 错误消息在对象中完整保留；`printself` / `%A` 的 `message` 字段与顶层描述只显示前 1000 字节，超出部分标记为 `... (N bytes omitted)`。上限按字节计，纯 ASCII 即 1000 个字符；中文字符不会被截成半个。`printself` 的 `cause` 字段只显示类名；顶层文本只含类名、可选上下文与消息预览，不显示来源与原因链；`ycException` 命名空间的错误类在顶层显示时省略 `ycException::` 前缀，其他命名空间的错误类保留完整类名。
+ `details` 表按只读约定使用；换上下文重抛保留同一个表引用，不做深拷贝。需要独立副本时由调用方自行复制。
+ `LastRaised()` 只保留最近一次进入 `Raise` / `raise` 的错误对象；被 `ycTry` 捕获但未重抛的原生 `error()` 不更新记录。需要保留更早的错误时，应在处理器中自行复制或收集 `toSkill()` 快照。
+ 原生 `error()` 按消息中的 argstring 诊断格式区分：`argument #N`、`argument for keyword` 或 `argument ... should be` 包装为 `TypeError`，其余包装为 `NativeError`；自动包装时 `source()` 为 `nil`。
+ 没有完整调用栈：`context()` 只保留最近一次抛出点；自动上下文是尽力而为，取不到时为 `nil`。
+ 顶层直接 `e->raise()` 没有活动 `ycTry` 时，会退化为原生 `error()`，输出形如 `IOError @上下文 | 消息` 的描述（`ycException` 命名空间的错误类省略前缀，其他命名空间保留完整类名）；文本只含类名、可选上下文与消息预览，不再只显示通用 throw 信息。此时无法再按类型捕获。
+ 需要按类型处理时，必须在外层使用 `ycTry`；`ycTry` 没有 `?except` 时会把错误继续抛出，最外层最终仍以原生错误显示具体描述。
+ 顶层没有活动 `ycTry` 时，`errset` 能拿到具体消息但拿不到错误对象；活动 `ycTry` 内再用 `errset` 截住 `Raise` 的 `throw` 时，`?except` 看不到该错误。不要用 `errset` 包住可能 `raise` 的调用。
+ `err(err)` 不能按标签捕获；本模块只用 `throw` 与内部标签。
+ `unwindProtect` 保护体内不能用非局部 `return` 跳出外层 `prog`；`ycTry` 本体与处理器用返回值或状态变量传递结果。
+ 同一个错误对象在不同函数中重抛时，`raise` 生成副本，只复制 `message/source/context/cause/details`；手写子类的额外槽不会保留。处理器不要依赖对象身份，按字段与类型判断。
+ 嵌套 `ycTry` 的内层 `?finally` 先于外层处理器执行。

[返回首页](../../README.md)
