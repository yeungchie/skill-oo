# ycPathLib

[返回首页](../../README.md)

Cadence SKILL++ 的路径处理库：纯路径操作与文件系统操作。

## 概要

+ 方法名采用小驼峰命名（如 `withSuffix`、`relativeTo`、`expandUser`）。
+ 纯路径构造与拼接按词法解析，不访问磁盘；`..` 部件保留不折叠，仅 `resolve()` 规范化并解析符号链接。
+ 拼 shell 命令时用 `ycPathLib::ShellQuote` 包住路径与参数，空格与 `;` `|` `&` `>` 等字符不会被解释。
+ 例程中 `; =>` 表示返回值，`(...)` 为省略的输出、括注「示例值」「本地时间字符串」者为示意；`Path` 返回值常缩写为字符串形式，`$PWD` 与 `$HOME` 分别表示当前工作目录与 HOME 环境变量。类型标记沿用源码中的轻量类型词表（`str`/`int`/`list[T]`/`A | nil` 等）。

## 快速上手

```lisp
; 构造与拼接
ycPathLib::Path("/a" "b" "c.txt")                   ; => "/a/b/c.txt"
ycPathLib::Path("a")->join("b")->str()              ; => "a/b"

; 名称与后缀
ycPathLib::Path("archive.tar.gz")->stem()           ; => "archive.tar"
ycPathLib::Path("a/b.txt")->withSuffix(".md")->str() ; => "a/b.md"

; 相对化
ycPathLib::Path("/a/b/c")->relativeTo("/a")->str()  ; => "b/c"

; 链式组合
ycPathLib::Path("a")->join("b")->withName("c.md")->str() ; => "a/c.md"
```

## API 参考

### ycPathLib::Path <sub>`function`</sub> <sub>`class`</sub>

```text
ycPathLib::Path(g_args ...)
=> ycPathLib::Path
```

**描述**

构造路径对象。零参等价 `Path("")`（结果 `"."`）；多段按 `/` 连接，遇绝对段则丢弃此前拼接；每段为字符串或 `Path`（后者等价于取其 `str()` 再解析），其他类型抛出类型化的 `ycException` 错误。

解析规则（词法，不访问磁盘）：

+ 按 `/` 拆分，丢弃空部件与 `.` 部件；首字符为 `/` 则为绝对路径。
+ `..` 部件保留不折叠；规范化与符号链接解析由 `resolve()` 负责。

比较：`==` 与 `equal()` 对 `Path` 实例均为身份比较；相同规范化字符串在缓存容量内驻留同一实例，因此 `Path("a") == Path("a")` → `t`。驻留缓存容量为 8192；耗尽后缓存清空，之后同串可能得到不同实例，值比较请用 `p1->str() == p2->str()`。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| g_args ... | str / Path | 每段；零段时为 `"."` |

**返回值**

`ycPathLib::Path` — 按解析规则拼接后的新路径对象。

**例程**

```lisp
ycPathLib::Path()                    ; => ycPathLib::Path(".")
ycPathLib::Path("")                  ; => ycPathLib::Path(".")
ycPathLib::Path("/a/b/c.txt")        ; => ycPathLib::Path("/a/b/c.txt")
ycPathLib::Path("a" "b")             ; => ycPathLib::Path("a/b")
ycPathLib::Path("a" "/b" "c")        ; => ycPathLib::Path("/b/c")
ycPathLib::Path(ycPathLib::Path("a") "b")  ; => ycPathLib::Path("a/b")
ycPathLib::Path("a" 5)
; *Error* ycPathLib::Path: expected string or Path, got 5
```

实例显示为命名空间限定的构造调用形式（如 `ycPathLib::Path("a/b")`）；缓存容量内，顶层用 `evalstring` 执行该串可得同一驻留实例。

**方法**

> 必须使用 `->` 符号调用方法。

#### 字符串化

##### str <sub>`method`</sub>

```text
p->str()
=> str
```

**描述**

取路径的规范化字符串形式：丢弃空部件与 `.` 部件、去除尾部 `/`、`..` 保留。

**参数**

无

**返回值**

`str` — 归一后的路径串；空路径为 `"."`，根为 `"/"`。

**例程**

```lisp
ycPathLib::Path("a//b")->str()       ; => "a/b"
ycPathLib::Path("")->str()           ; => "."
ycPathLib::Path("/a/b/../c")->str()  ; => "/a/b/../c"
```

#### 名称与词干

##### name <sub>`method`</sub>

```text
p->name()
=> str
```

**描述**

取路径末尾的文件或目录名。

**参数**

无

**返回值**

`str` — 末位部件名；`.`、`/` 等无名路径为 `""`。

**例程**

```lisp
ycPathLib::Path("/a/b/c.txt")->name()  ; => "c.txt"
ycPathLib::Path("/")->name()           ; => ""
```

##### stem <sub>`method`</sub>

```text
p->stem()
=> str
```

**描述**

去掉最后一个后缀的名称。规则：`foo.` → `"foo."`；`.bashrc` → `".bashrc"`；`..foo` → `"."`；`a..b` → `"a."`；`..` → `".."`。

**参数**

无

**返回值**

`str` — 剥离末尾后缀后的名称；无有效后缀时即整个名称。

**例程**

```lisp
ycPathLib::Path("/a/b/c.txt")->stem()      ; => "c"
ycPathLib::Path("archive.tar.gz")->stem()  ; => "archive.tar"
ycPathLib::Path("noext")->stem()           ; => "noext"
```

##### suffix <sub>`method`</sub>

```text
p->suffix()
=> str
```

**描述**

取最后一个后缀；取值规则：`.bashrc` → `""`（隐藏名不算后缀）；`foo.` → `""`；`..foo` → `".foo"`。

**参数**

无

**返回值**

`str` — 末尾后缀（含点）；无后缀时为 `""`。

**例程**

```lisp
ycPathLib::Path("archive.tar.gz")->suffix()  ; => ".gz"
ycPathLib::Path("a.b.c")->suffix()           ; => ".c"
ycPathLib::Path(".bashrc")->suffix()         ; => ""
```

##### suffixes <sub>`method`</sub>

```text
p->suffixes()
=> list[str]
```

**描述**

取名称首点之后的全部后缀。注意 `a..b` → `("." ".b")`，`x.y.`、`foo.` → `nil`。

**参数**

无

**返回值**

`list[str]` — 全部后缀列表；无后缀时为 `nil`。

**例程**

```lisp
ycPathLib::Path("archive.tar.gz")->suffixes()  ; => (".tar" ".gz")
ycPathLib::Path("a.b.c")->suffixes()           ; => (".b" ".c")
ycPathLib::Path("noext")->suffixes()           ; => nil
```

#### 路径结构

##### parts <sub>`method`</sub>

```text
p->parts()
=> list[str]
```

**描述**

取路径按 `/` 拆分的部件列表，`..` 保留不折叠。

**参数**

无

**返回值**

`list[str]` — 拆分后的部件；绝对路径首元素为 `"/"`，`.` 与空路径为 `nil`。

**例程**

```lisp
ycPathLib::Path("/a/b/c.txt")->parts()  ; => ("/" "a" "b" "c.txt")
ycPathLib::Path("a//b")->parts()        ; => ("a" "b")
ycPathLib::Path(".")->parts()           ; => nil
```

##### parent <sub>`method`</sub>

```text
p->parent()
=> Path
```

**描述**

取上级目录路径。

**参数**

无

**返回值**

`Path` — 上级目录；单部件相对路径与 `.` 为 `"."`，根为自身。

**例程**

```lisp
ycPathLib::Path("a/b/c")->parent()->str()  ; => "a/b"
ycPathLib::Path("a")->parent()->str()      ; => "."
ycPathLib::Path("/")->parent()->str()      ; => "/"
```

##### parents <sub>`method`</sub>

```text
p->parents()
=> list[Path]
```

**描述**

取自上级起直至根的全部祖先（不含自身）。

**参数**

无

**返回值**

`list[Path]` — 祖先 `Path` 列表；`.`、根为 `nil`。

**例程**

```lisp
ycPathLib::Path("a/b/c")->parents()  ; => ("a/b" "a" ".")
ycPathLib::Path("/a/b")->parents()   ; => ("/a" "/")
ycPathLib::Path("/")->parents()      ; => nil
```

##### isAbsolute <sub>`method`</sub>

```text
p->isAbsolute()
=> t | nil
```

**描述**

是否为绝对路径（锚非空）。

**参数**

无

**返回值**

`t | nil` — 绝对路径为 `t`，相对路径为 `nil`。

**例程**

```lisp
ycPathLib::Path("/a/b")->isAbsolute()  ; => t
ycPathLib::Path("a/b")->isAbsolute()   ; => nil
```

##### absolute <sub>`method`</sub>

```text
p->absolute()
=> Path
```

**描述**

相对路径基于 `getWorkingDir()` 拼接，不做规范化。

**参数**

无

**返回值**

`Path` — 已绝对时为自身，否则为当前工作目录与原路径的拼接结果。

**例程**

```lisp
ycPathLib::Path("/x/y")->absolute()->str()  ; => "/x/y"
ycPathLib::Path("a")->absolute()->str()     ; => $PWD/a
```

##### resolve <sub>`method`</sub>

```text
p->resolve()
=> Path
```

**描述**

`absolute()` 后经 `simplifyFilename` 展开：折叠 `.` 与 `..`、去除冗余斜杠，并解析符号链接。

**参数**

无

**返回值**

`Path` — 规范化并解析符号链接后的绝对路径，`.` 与 `..` 已折叠。

**例程**

```lisp
ycPathLib::Path("/a/b/../c")->resolve()->str()  ; => "/a/c"
ycPathLib::Path("/")->resolve()->str()          ; => "/"

; 若 ./link.txt 是指向 ./real.txt 的符号链接：
ycPathLib::Path("link.txt")->absolute()->str()  ; => "$PWD/link.txt"
ycPathLib::Path("link.txt")->resolve()->str()   ; => "$PWD/real.txt"
```

##### join <sub>`method`</sub>

```text
p->join(
    [ l_args ... ]
)
=> Path
```

**描述**

将各段拼接为新路径；绝对片段重置此前拼接；`.` 片段丢弃；`..` 保留不折叠；库不提供 `/` 运算符。非 `str`/`Path` 片段抛出类型化的 `ycException` 错误。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| l_args ... | str / Path | 每段 |

**返回值**

`Path` — 由全部片段拼接出的新路径（原对象不变）。

**例程**

```lisp
ycPathLib::Path("/a")->join("b" "c")  ; => "/a/b/c"
ycPathLib::Path("a")->join("/b")      ; => "/b"
ycPathLib::Path("/a")->join("../b")   ; => "/a/../b"
ycPathLib::Path("a")->join(42)
; *Error* ycPathLib::Path->join: expected string or Path, got 42
```

##### relativeTo <sub>`method`</sub>

```text
p->relativeTo(g_other)
=> Path
```

**描述**

计算相对 `g_other` 的路径；前缀不匹配（含绝对/相对混用）抛出类型化的 `ycException` 错误。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| g_other | str / Path | 前缀路径 |

**返回值**

`Path` — 与前缀相等时为 `"."`，否则为去掉前缀后的相对路径。

**例程**

```lisp
ycPathLib::Path("/a/b/c")->relativeTo("/a")  ; => "b/c"
ycPathLib::Path("a/b")->relativeTo("a/b")    ; => "."
ycPathLib::Path("a/b")->relativeTo("a/c")
; *Error* ycPathLib::Path->relativeTo: 'a/b' is not in the subpath of 'a/c'
```

##### isRelativeTo <sub>`method`</sub>

```text
p->isRelativeTo(g_other)
=> t | nil
```

**描述**

`relativeTo` 的布尔版（不抛出类型化的 `ycException` 错误；仅参数类型非法时抛出类型化的 `ycException` 错误）。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| g_other | str / Path | 前缀路径 |

**返回值**

`t | nil` — 前缀匹配为 `t`，不匹配为 `nil`。

**例程**

```lisp
ycPathLib::Path("a/b")->isRelativeTo("a")    ; => t
ycPathLib::Path("/a/b")->isRelativeTo("/b")  ; => nil
ycPathLib::Path("a")->isRelativeTo(42)
; *Error* ycPathLib::Path->isRelativeTo: expected string or Path, got 42
```

##### withName <sub>`method`</sub>

```text
p->withName(t_name)
=> Path
```

**描述**

替换最后一个部件。非法输入抛出类型化的 `ycException` 错误：新名为空 / 含 `/` / 等于 `"."` → `Invalid name`；self 无名（`.`、`/`）→ `has an empty name`；`..` 可作为新名。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| t_name | str | 新的最后部件 |

**返回值**

`Path` — 用新名替换末部件后的新路径（原对象不变）。

**例程**

```lisp
ycPathLib::Path("a/b.txt")->withName("b.md")  ; => "a/b.md"
ycPathLib::Path("/a/b")->withName("x")        ; => "/a/x"
ycPathLib::Path("a/b")->withName("c/d")
; *Error* ycPathLib::Path->withName: Invalid name 'c/d'
```

##### withSuffix <sub>`method`</sub>

```text
p->withSuffix(t_suffix)
=> Path
```

**描述**

替换最后一个后缀；`""` 清除后缀；无后缀则追加。非法输入抛出类型化的 `ycException` 错误：非空且不以 `.` 开头、等于 `"."`、含 `/` → `Invalid suffix`；self 无名（`.`、`/`）→ `has an empty name`；替换后的名称为 `.`（如 `..foo` 配合 `""`）→ `Invalid name '.'`。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| t_suffix | str | 新后缀（`.` 开头）或 `""` |

**返回值**

`Path` — 应用新后缀后的路径（原对象不变）。

**例程**

```lisp
ycPathLib::Path("a/b.txt")->withSuffix(".md")  ; => "a/b.md"
ycPathLib::Path("a.tar.gz")->withSuffix(".xz") ; => "a.tar.xz"
ycPathLib::Path("a/b")->withSuffix("")         ; => "a/b"
ycPathLib::Path("a/b.txt")->withSuffix("c")
; *Error* ycPathLib::Path->withSuffix: Invalid suffix 'c'
ycPathLib::Path("..foo")->withSuffix("")
; *Error* ycPathLib::Path->withSuffix: Invalid name '.'
```

##### match <sub>`method`</sub>

```text
p->match(t_pattern)
=> t | nil
```

**描述**

按部件匹配：以 `/` 开头的 pattern 要求锚相等并按整路径部件比较；否则右对齐到部件边界比较。支持 `*`、`?`、字符类 `[seq]` / `[!seq]`（均不跨部件），以及整段 `**`：单部件通配且允许匹配空部件，在 `match` 中不表示递归；仅根路径例外：`/` 可与 `**` 对齐。字符类区间须升序，降序区间（如 `[z-a]`）按永不匹配处理，不抛出类型化的 `ycException` 错误。大小写敏感；pattern 锚为空且解析后无部件（如 `"."`、`""`）时抛出类型化的 `ycException` 错误，消息 `empty pattern`。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| t_pattern | str | 匹配模式 |

**返回值**

`t | nil` — 匹配为 `t`，不匹配为 `nil`。

**例程**

```lisp
ycPathLib::Path("a/b/c.txt")->match("*.txt")     ; => t
ycPathLib::Path("/a/b")->match("/?/b")           ; => t
ycPathLib::Path("hello.txt")->match("*.tx[yz]")  ; => nil
ycPathLib::Path("a/b")->match("**/b")           ; => t
ycPathLib::Path(".")->match(".")
; *Error* ycPathLib::Path->match: empty pattern
```

##### expandUser <sub>`method`</sub>

```text
p->expandUser(
    [ ?checkExists g_checkExists ]
)
=> Path
```

**描述**

展开首部件的 `~` 或 `~user`：`~` 使用当前用户的 `HOME`，`~user` 使用该用户的主目录。展开只做路径处理，默认不检查结果是否存在、也不输出提示。用户不在用户库时，按当前 `HOME` 的父目录推导（如 `HOME` 为 `/home/user` 时 `~no_such_user` 展开为 `/home/no_such_user`），推导同样不检查该路径是否存在。`HOME` 未设置或为空串、且无法从用户库取得主目录时抛出类型化的 `ycException` 错误。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?checkExists g_checkExists | t / nil | nil | 展开结果不存在时抛出类型化的 `ycException` 错误；仅作用于发生 `~` / `~user` 展开的路径 |

**返回值**

`Path` — `~`、`~/...` 展开为当前用户主目录，`~user`、`~user/...` 展开为指定用户主目录；其余形式原样返回。

**例程**

```lisp
ycPathLib::Path("~")->expandUser()->str()    ; => $HOME
ycPathLib::Path("~/x")->expandUser()->str()  ; => $HOME/x
ycPathLib::Path(strcat("~" getShellEnvVar("USER")))->expandUser()->str()
; => 当前用户的主目录
ycPathLib::Path("~no_such_user")->expandUser()->str()
; => $HOME 的父目录/no_such_user（不检查是否存在）
ycPathLib::Path("~no_such_user")->expandUser(?checkExists t)
; *Error* ycPathLib::Path->expandUser: expanded path does not exist: /home/no_such_user
```

##### expandVars <sub>`method`</sub>

```text
p->expandVars(
    [ ?undefined s_undefined ]
)
=> Path
```

**描述**

展开路径串中的环境变量引用，支持 `$NAME`、`${NAME}` 与 `${NAME-default}`（`NAME` 为 `[A-Za-z_][A-Za-z0-9_]*`）。`${NAME-default}` 仅在 `NAME` 不存在时使用 `default` 字面量；`NAME` 存在但值为空串时仍使用其空值，不用默认值。`default` 取到第一个 `}` 为止，不再二次展开。替换值取自环境变量；本方法对原路径只扫描一次，不再次扫描替换进来的内容。以下形式按字面保留：单独的 `$`、`$1`、`$$`、`$(...)`、`%NAME%`、`${NAME:-default}`、`${}`、未闭合的 `${NAME` 或 `${NAME-default`，以及 `$` 后不是合法名字首字符的写法。展开结果按 `Path` 的解析规则重新构造（如变量展开为空串时结果为 `"."`）。需要同时展开 `~` 时链式调用：`expandVars()->expandUser()`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?undefined s_undefined | sym | 'error | 未定义变量处理：`'error` 抛出类型化的 `ycException` 错误；`'keep` 保留原引用；`'empty` 替换为空串 |

**返回值**

`Path` — 展开后的路径；未定义变量按 `?undefined` 处理，非法取值抛出类型化的 `ycException` 错误。

**例程**

```lisp
ycPathLib::Path("$HOME")->expandVars()->str()      ; => $HOME
ycPathLib::Path("${HOME}/x")->expandVars()->str()  ; => $HOME/x
ycPathLib::Path("$NO_SUCH_VAR")->expandVars()
; *Error* ycPathLib::Path->expandVars: undefined environment variable: NO_SUCH_VAR
ycPathLib::Path("$NO_SUCH_VAR")->expandVars(?undefined 'keep)->str()
; => "$NO_SUCH_VAR"
ycPathLib::Path("${NO_SUCH_VAR-fallback}")->expandVars()->str()
; => "fallback"
ycPathLib::Path("${NO_SUCH_VAR-a$b}")->expandVars()->str()
; => "a$b"
ycPathLib::Path("${HOME:-/tmp}")->expandVars()->str()
; => "${HOME:-/tmp}"
```

#### 文件系统

##### exists <sub>`method`</sub>

```text
p->exists()
=> t | nil
```

**描述**

路径条目是否存在（跟随符号链接；断链符号链接视为不存在）。

**参数**

无

**返回值**

`t | nil` — 存在为 `t`，不存在为 `nil`（broken symlink 视为不存在）。

**例程**

```lisp
p = ycPathLib::Path("./probe")
p->mkdir(?parents t ?existOk t)
p->exists()  ; => t
```

##### isDir <sub>`method`</sub>

```text
p->isDir()
=> t | nil
```

**描述**

是否为目录（跟随符号链接）。

**参数**

无

**返回值**

`t | nil` — 是目录为 `t`，否则为 `nil`（路径不存在同样为 `nil`）。

**例程**

```lisp
ycPathLib::Path(".")->isDir()  ; => t
```

##### isFile <sub>`method`</sub>

```text
p->isFile()
=> t | nil
```

**描述**

是否为普通文件（跟随符号链接）。

**参数**

无

**返回值**

`t | nil` — 是普通文件为 `t`，否则为 `nil`（路径不存在同样为 `nil`）。

**例程**

```lisp
p = ycPathLib::Path("./hello.txt")
p->writeText("x")
p->isFile()  ; => t
```

##### isSymlink <sub>`method`</sub>

```text
p->isSymlink()
=> t | nil
```

**描述**

不跟随符号链接：判断符号链接本身。

**参数**

无

**返回值**

`t | nil` — 是符号链接为 `t`（含 broken symlink），否则为 `nil`。

**例程**

```lisp
; 若 ./link.txt 是指向任意目标的符号链接：
ycPathLib::Path("./link.txt")->isSymlink()  ; => t
```

##### readable <sub>`method`</sub>

```text
p->readable()
=> t | nil
```

**描述**

判断当前用户是否可读该路径（跟随符号链接）。访问失败即返回 `nil`（不预检、直接返回 `nil`），与直接访问判断一致。

**参数**

无

**返回值**

`t | nil` — 可读为 `t`；路径不存在或不可读为 `nil`（直接返回 `nil`）。

**例程**

```lisp
p = ycPathLib::Path("./hello.txt")
p->writeText("x")
p->readable()                               ; => t
ycPathLib::Path("no-such-entry")->readable() ; => nil（直接返回 nil）
```

##### writable <sub>`method`</sub>

```text
p->writable()
=> t | nil
```

**描述**

判断当前用户是否可写该路径（跟随符号链接）。

**参数**

无

**返回值**

`t | nil` — 可写为 `t`；路径不存在或不可写为 `nil`（直接返回 `nil`）。

**例程**

```lisp
p = ycPathLib::Path("./hello.txt")
p->writeText("x")
p->writable()  ; => t
```

##### executable <sub>`method`</sub>

```text
p->executable()
=> t | nil
```

**描述**

判断当前用户是否可执行该路径（跟随符号链接）。目录的可执行位表示可穿越。

**参数**

无

**返回值**

`t | nil` — 可执行为 `t`；路径不存在或不可执行为 `nil`（直接返回 `nil`）。

**例程**

```lisp
ycPathLib::Path(".")->executable()               ; => t（目录）
p = ycPathLib::Path("./hello.txt")
p->writeText("x")
p->executable()                                   ; => nil（文本文件无 x 位）
```

> 注意：三个谓词对不存在的路径**直接返回 `nil`**，不中断调用方。

##### size <sub>`method`</sub>

```text
p->size()
=> int
```

**描述**

取文件字节数（跟随符号链接取目标值）。目标不存在（含 broken symlink）抛出类型化的 `ycException` 错误。

**参数**

无

**返回值**

`int` — 文件大小（字节）；目录返回目录自身字节数。

**例程**

```lisp
p = ycPathLib::Path("./a.txt")
p->writeText("x")
p->size()    ; => 1
```

##### mtime <sub>`method`</sub>

```text
p->mtime()
=> int
```

**描述**

取文件最后修改时间（跟随符号链接取目标值）；目标不存在（含 broken symlink）抛出类型化的 `ycException` 错误。转本地时间字符串：`timeToString(p->mtime())`（`timeToString`/`stringToTime` 家族按本地时间处理，非 GMT）。

**参数**

无

**返回值**

`int` — 修改时间的整数秒时间戳。

**例程**

```lisp
p = ycPathLib::Path("./a.txt")
p->mtime()               ; => 1791055804（示例值，随机器而异）
timeToString(p->mtime()) ; => 本地时间字符串
```

##### mkdir <sub>`method`</sub>

```text
p->mkdir(
    [ ?parents g_parents ]
    [ ?existOk g_existOk ]
)
=> t
```

**描述**

创建目录。已存在目录 → 抛出类型化的 `ycException` 错误（`?existOk t` 豁免）；已存在非目录条目不豁免；父目录缺失 → 抛出类型化的 `ycException` 错误（`?parents t` 逐级创建）。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?parents g_parents | t / nil | nil | 逐级创建父目录 |
| ?existOk g_existOk | t / nil | nil | 目录已存在时不抛出类型化的 `ycException` 错误 |

**返回值**

`t` — 成功为 `t`。

**例程**

```lisp
p = ycPathLib::Path("./probe")
p->mkdir(?parents t ?existOk t)  ; => t
p->mkdir()
; *Error* ycPathLib::Path->mkdir: file exists: probe
```

##### rmdir <sub>`method`</sub>

```text
p->rmdir()
=> t
```

**描述**

删除空目录。非目录 / 非空 / 不存在均抛出类型化的 `ycException` 错误。

**参数**

无

**返回值**

`t` — 删除成功为 `t`。

**例程**

```lisp
p = ycPathLib::Path("./e")
p->mkdir(?parents t)  ; => t
p->rmdir()            ; => t
```

##### unlink <sub>`method`</sub>

```text
p->unlink(
    [ ?missingOk g_missingOk ]
)
=> t
```

**描述**

删除文件。不存在 → 抛出类型化的 `ycException` 错误，`?missingOk t` 静默；目标为真实目录 → 抛出类型化的 `ycException` 错误（不提供递归删除）；指向目录的符号链接按链接处理：删除链接本体，保留目标目录。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?missingOk g_missingOk | t / nil | nil | 目标不存在时不抛出类型化的 `ycException` 错误 |

**返回值**

`t` — 成功删除为 `t`。

**例程**

```lisp
ycPathLib::Path("./a.txt")->unlink()  ; => t
```

##### rename <sub>`method`</sub>

```text
p->rename(g_target)
=> Path
```

**描述**

重命名/移动（覆盖已有目标的移动语义）。抛出类型化的 `ycException` 错误的情形：`g_target` 非 `str`/`Path`、源不存在、目标为已存在目录、移动后源仍存在或目标缺失。源与目标解析后相同则不做操作。实现经 shell 调用 `mv(1)`，需要 PATH 中存在该命令；路径中的 `~` / `~user` 会先展开为对应用户主目录。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| g_target | str / Path | 目标路径 |

**返回值**

`Path` — 目标路径 `g_target` 对应的新路径对象。

**例程**

```lisp
p = ycPathLib::Path("./src.txt")
p->writeText("x")
p->rename("./dst.txt")  ; => "dst.txt"
```

##### touch <sub>`method`</sub>

```text
p->touch()
=> t
```

**描述**

文件不存在则创建；已存在不截断内容并更新修改时间（mtime）；目标为目录抛出类型化的 `ycException` 错误。实现经 shell 调用 `touch(1)`，需要 PATH 中存在该命令；路径中的 `~` / `~user` 会先展开为对应用户主目录。

**参数**

无

**返回值**

`t` — 操作成功为 `t`。

**例程**

```lisp
p = ycPathLib::Path("./new.txt")
p->touch()  ; => t
```

##### open <sub>`method`</sub>

```text
p->open(
    [ ?mode t_mode ]
)
=> ycIO::Port
```

**描述**

打开文件并返回端口包装；模式 `"r"`（默认）/ `"w"` / `"a"`；其他模式、`"r"` 下目标为目录或文件不存在均抛出类型化的 `ycException` 错误。打开前需要 ycIO 已加载，未加载时抛出类型化的 `ycException` 错误并提示先加载；打开失败统一以 `ycPathLib::Path->open:` 前缀中断。返回对象的方法见 [ycIO](../io/README.md)；需要底层原生 port 时调用 `->port()`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?mode t_mode | str | `"r"` | `"r"` / `"w"` / `"a"` |

`?mode` 的有效值：

| 有效值 | 结果 |
| --- | --- |
| `"r"` | 只读打开；目标必须是已存在文件 |
| `"w"` | 创建或截断后写入 |
| `"a"` | 创建或追加写入 |

其他值抛出类型化的 `ycException` 错误。

**返回值**

`ycIO::Port` — 端口包装；非法模式、目标为目录、文件缺失或打开失败时抛出类型化的 `ycException` 错误。

**例程**

```lisp
p = ycPathLib::Path("./a.txt")
p->writeText("x")

port = p->open()               ; => ycIO::Port
port->readAll()
; => "x"
port->close()

; with：退出时自动关闭
ycWith(q p->open(?mode "w")
    q->write("done")
)
p->readText()
; => "done"

p->open(?mode "b")
; *Error* ycPathLib::Path->open: invalid mode: 'b'
```

##### readText <sub>`method`</sub>

```text
p->readText()
=> str
```

**描述**

读取整个文件内容；文件不存在 / 为目录抛出类型化的 `ycException` 错误。

**参数**

无

**返回值**

`str` — 文件全文（保留换行）。

**例程**

```lisp
p = ycPathLib::Path("./a.txt")
p->writeText("hi\n")
p->readText()  ; => "hi\n"
```

##### readJson <sub>`method`</sub>

```text
p->readJson(
    [ l_args ... ]
)
=> any | list
```

**描述**

读取整个文件内容并解码为 JSON 值。需要先加载 `ycJson`；未加载时抛出类型化的 `ycException` 错误（`ycPathLib::Path->readJson: ycJson is not loaded - load it first`）。解码选项与错误契约由 `ycJson::Decode` 提供，本方法原样透传实参，不复制其校验逻辑。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| l_args ... | any | 原样透传给 `ycJson::Decode` 的实参（`?format`、`?maxDepth` 等，可全部省略）；文件文本自动读入，不占实参位。详见 [ycJson 手册](../codec/json/README.md) 的 `Decode` 条目。 |

**返回值**

`any | list` — `ycJson::Decode` 的返回值（`jsonl` 为 list）。

**例程**

`json_scalar` 的值如下所示：

```text
42
```

`json_doc` 的值如下所示：

```text
{"a": [1, 2]}
```

`jsonl` 的值如下所示：

```text
{"a": 1}
{"a": 2}
```

```lisp
p = ycPathLib::Path("./a.json")
p->writeText(json_scalar)
p->readJson()                    ; => 42

p->writeText(json_doc)
p->readJson()                    ; => <ycCollection::Dict size=1>（键 "a" → (1 2)）

p->writeText(jsonl)
p->readJson(?format "jsonl")     ; => (<ycCollection::Dict size=1> <ycCollection::Dict size=1>)

p->readJson(?format "xml")
; *Error* ycJson::Decode: unknown format "xml"
```

##### readYaml <sub>`method`</sub>

```text
p->readYaml(
    [ l_args ... ]
)
=> any | list
```

**描述**

读取整个文件内容并解码为 YAML 值。需要先加载 `ycYaml`；未加载时抛出类型化的 `ycException` 错误（`ycPathLib::Path->readYaml: ycYaml is not loaded - load it first`）。解码选项与错误契约由 `ycYaml::Decode` 提供，本方法原样透传实参，不复制其校验逻辑。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| l_args ... | any | 原样透传给 `ycYaml::Decode` 的实参（`?format`、`?maxDepth` 等，可全部省略）；文件文本自动读入，不占实参位。详见 [ycYaml 手册](../codec/yaml/README.md) 的 `Decode` 条目。 |

**返回值**

`any | list` — `ycYaml::Decode` 的返回值（`yaml-stream` 为 list）。

**例程**

`yaml` 的值如下所示：

```text
a: 1
b: [true, null]
```

`yaml_stream` 的值如下所示：

```text
---
1
---
2
```

```lisp
p = ycPathLib::Path("./a.yaml")
p->writeText(yaml)
doc = p->readYaml()
doc->get("a")                    ; => 1

p->writeText(yaml_stream)
p->readYaml(?format "yaml-stream")  ; => (1 2)

p->readYaml(?format "xml")
; *Error* ycYaml::Decode: unknown format "xml"
```

##### readCsv <sub>`method`</sub>

```text
p->readCsv(
    [ l_args ... ]
)
=> Table
```

**描述**

读取整个文件内容并解码为 CSV/TSV `Table`。需要先加载 `ycCsv`；未加载时抛出类型化的 `ycException` 错误（`ycPathLib::Path->readCsv: ycCsv is not loaded - load it first`）。解码选项与错误契约由 `ycCsv::Decode` 提供，本方法原样透传实参，不复制其校验逻辑。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| l_args ... | any | 原样透传给 `ycCsv::Decode` 的实参（`?format`、`?header`、`?delimiter` 等，可全部省略）；文件文本自动读入，不占实参位。详见 [ycCsv 手册](../codec/csv/README.md) 的 `Decode` 条目。 |

**返回值**

`Table` — `ycCsv::Table` 实例；文件读取或解码失败抛出类型化的 `ycException` 错误。

**例程**

`csv` 的值如下所示：

```text
name,qty
apple,3
```

`tsv` 的值如下所示（字段之间是制表符）：

```text
a	b
```

```lisp
p = ycPathLib::Path("./a.csv")
p->writeText(csv)
t = p->readCsv(?header t)
t->value(1 "qty")                ; => "3"

p->writeText(tsv)
p->readCsv(?format "tsv")->row(1)  ; => ("a" "b")

p->readCsv(?format "xml")
; *Error* ycCsv::Decode: unknown format "xml"
```

##### readToml <sub>`method`</sub>

```text
p->readToml(
    [ l_args ... ]
)
=> ycCollection::Dict
```

**描述**

读取整个文件内容并解码为 TOML 根 `ycCollection::Dict`。需要先加载 `ycToml`；未加载时抛出类型化的 `ycException` 错误（`ycPathLib::Path->readToml: ycToml is not loaded - load it first`）。解码选项与错误契约由 `ycToml::Decode` 提供，本方法原样透传实参，不复制其校验逻辑。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| l_args ... | any | 原样透传给 `ycToml::Decode` 的实参（`?maxDepth` 等，可全部省略）；文件文本自动读入，不占实参位。详见 [ycToml 手册](../codec/toml/README.md) 的 `Decode` 条目。 |

**返回值**

`ycCollection::Dict` — `ycToml::Decode` 的根映射；文件读取或解码失败抛出类型化的 `ycException` 错误。

**例程**

`toml` 的值如下所示：

```text
title = "demo"

[server]
host = "localhost"
```

`toml_deep` 的值如下所示：

```text
a = [[1]]
```

```lisp
p = ycPathLib::Path("./a.toml")
p->writeText(toml)
cfg = p->readToml()
cfg->get("title")                ; => "demo"
cfg->get("server")->get("host")  ; => "localhost"

p->writeText(toml_deep)
p->readToml(?maxDepth 1)
; => 抛出 ycException::ArgumentError（嵌套过深）
```

##### readIni <sub>`method`</sub>

```text
p->readIni(
    [ l_args ... ]
)
=> ycCollection::Dict
```

**描述**

读取整个文件内容并解码为 INI 根 `ycCollection::Dict`。需要先加载 `ycIni`；未加载时抛出类型化的 `ycException` 错误（`ycPathLib::Path->readIni: ycIni is not loaded - load it first`）。解码选项与错误契约由 `ycIni::Decode` 提供，本方法原样透传实参，不复制其校验逻辑。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| l_args ... | any | 原样透传给 `ycIni::Decode` 的实参（`?delimiter`、`?duplicates` 等，可全部省略）；文件文本自动读入，不占实参位。详见 [ycIni 手册](../codec/ini/README.md) 的 `Decode` 条目。 |

**返回值**

`ycCollection::Dict` — `ycIni::Decode` 的根映射；文件读取或解码失败抛出类型化的 `ycException` 错误。

**例程**

`ini` 的值如下所示：

```text
root = value
[server]
host = localhost
port = 8080
```

`ini_colon` 的值如下所示：

```text
a: 1
[s]
b: 2
```

```lisp
p = ycPathLib::Path("./a.ini")
p->writeText(ini)
cfg = p->readIni()
cfg->get("root")                 ; => "value"
cfg->get("server")->get("host")  ; => "localhost"
cfg->get("server")->get("port")  ; => "8080"

p->writeText(ini_colon)
p->readIni(?delimiter ":")->get("s")->get("b")  ; => "2"

p->writeText("a = 1\na = 2\n")
p->readIni(?duplicates "last")->get("a")   ; => "2"
p->readIni()
; *Error* ycIni::Decode: duplicate key "a" at line 2, column 1
```

##### writeText <sub>`method`</sub>

```text
p->writeText(
    t_text
)
=> t
```

**描述**

写入字符串（覆盖已有内容）。父目录缺失抛出类型化的 `ycException` 错误。内容先写入缓冲，在关闭时刷盘；刷盘失败（如磁盘已满）以原生错误中断，消息带系统原因。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| t_text | str | 写入内容 |

**返回值**

`t` — 写入完成为 `t`；打开、写入或刷盘失败均抛出类型化的 `ycException` 错误。

**例程**

```lisp
p = ycPathLib::Path("./a.txt")
p->writeText("hi\n")  ; => t
```

##### load <sub>`method`</sub>

```text
p->load([g_password])
=> t
```

**描述**

预检后执行该路径的文件（原生 `load`）。文件内的运行期错误照原生 `load` 外传。`g_password` 仅原样传给原生 `load`；加密文件能否加载由运行环境决定，本库不做额外处理。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_password | str / nil | nil | 原样透传给原生 `load` 的密码；`nil` 不传密码 |

**返回值**

`t` — 成功返回 t；路径为目录、文件缺失、密码非字符串时走 `*Error*`。

**例程**

```lisp
p = ycPathLib::Path("./script.il")
p->load()            ; 加载脚本
p->load("secret")    ; 密码原样透传给原生 load
```

##### loadi <sub>`method`</sub>

```text
p->loadi([g_password])
=> t
```

**描述**

预检后执行该路径的文件（原生 `loadi`）。与 `load` 的差别仅在**文件内运行期错误**：`loadi` 打印 `*Error*` 后照常返回，`load` 则外传。`g_password` 仅原样传给原生 `loadi`；加密文件能否加载由运行环境决定，本库不做额外处理。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_password | str / nil | nil | 原样透传给原生 `loadi` 的密码；`nil` 不传密码 |

**返回值**

`t` — 成功返回 t；路径为目录、文件缺失、密码非字符串时走 `*Error*`。

**例程**

```lisp
ycPathLib::Path("./bad.il")->loadi()  ; 示意：文件内运行期出错时打印后照常返回，不中断调用方
```

##### iterdir <sub>`method`</sub>

```text
p->iterdir()
=> list[Path] | nil
```

**描述**

列举直接子项（不含 `.`/`..`，包含点开头名与子目录）。非目录抛出类型化的 `ycException` 错误；顺序未定义，比较请按集合。

**参数**

无

**返回值**

`list[Path] | nil` — 子项的 `Path` 列表；空目录为 `nil`。

**例程**

```lisp
ycPathLib::Path(".")->iterdir()  ; => (...)
```

#### glob 系列

##### glob <sub>`method`</sub>

```text
p->glob(t_pattern)
=> list[Path] | nil
```

**描述**

按 pattern 匹配直接/递归后代。

+ 模式按 `/` 分段，每段按通配符匹配（`*` `?`、字符类 `[seq]`/`[!seq]`，不跨部件）；字符类区间须升序，降序区间（如 `[z-a]`）按永不匹配处理。
+ `**` 段匹配零级或多级目录；非整段 `**`（如 `a**b`、`**txt`）按单个 `*` 处理；`**` 递归不跟随目录符号链接（链接目录只产出条目、不进入），显式段（如 `linkdir/*`）按普通目录处理并跟随符号链接；终端 `**` 产出自身与全部条目（文件、目录、链接目录条目；链接目录只产出不进入）。
+ 点开头的隐藏名与普通名同等待遇：`*`、`**` 均可匹配、可进入。
+ 尾部 `/` 要求匹配项为目录；`..` 段按字面拼接（`p->glob("..")` 产出 `dir/..`）。
+ 绝对 pattern → 抛出类型化的 `ycException` 错误，消息 `ycPathLib::Path->glob: non-relative patterns are unsupported`；解析后无有效段（如空、`.`、`./`）→ 抛出类型化的 `ycException` 错误，消息 `ycPathLib::Path->glob: unacceptable pattern: ...`。
+ 结果按字符串去重；顺序未定义（部分来自文件系统返回顺序，且同一遍内混用前插与后接），比较请按集合。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| t_pattern | str | 相对 pattern |

**返回值**

`list[Path] | nil` — 匹配的 `Path` 列表；起点非目录或无匹配为 `nil`。

**例程**

```lisp
ycPathLib::Path("src")->glob("**/*.il")  ; => (...)
ycPathLib::Path("src")->glob("*.txt")    ; => nil
```

##### rglob <sub>`method`</sub>

```text
p->rglob(t_pattern)
=> list[Path] | nil
```

**描述**

递归版本，先拼 `**/` 再执行 `glob` 规则（规则见上）。等价于 `glob("**/" + t_pattern)`。因为拼接后总含 `**` 段，`.` / `./` 不会触发「无有效段」错误：`rglob(".")` 等价 `glob("**")`（全部条目）；`rglob("")` 与 `rglob("./")` 等价 `glob("**/")`（仅目录）。

**参数**

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| t_pattern | str | 相对 pattern（可为空） |

**返回值**

`list[Path] | nil` — 递归匹配的 `Path` 列表；无匹配为 `nil`。

**例程**

```lisp
ycPathLib::Path("src")->rglob("*.il")  ; => (...)
```

##### globUp <sub>`method`</sub>

```text
p->globUp(
    g_pattern
    [ ?first g_enable ]
)
=> list[Path] | nil
```

**描述**

从当前路径向上逐级按 glob 模式匹配直接子项，按由近及远的顺序返回命中的相对路径，默认返回全部命中。起点为当前路径；当前路径是已存在的普通文件时从其父目录开始。每级目录按 fnmatch 规则匹配 `g_pattern`（`*`、`?`、字符类 `[seq]`/`[!seq]`；点开头名不特殊；模式针对单个条目名，不能含 `/`）。起点先经 `resolve()` 规范化为绝对路径（折叠 `.`/`..` 并解析符号链接），再沿 `parent()` 上移到文件系统根；起点为相对路径时也能越过 `.` 继续向上。返回路径相对于规范化后的起点目录：同一目录命中为 `<匹配路径>`，上一级为 `../<匹配路径>`，再上一级为 `../../<匹配路径>`。同一层命中按路径字符串升序排列。按目录条目名匹配，不要求目标存在。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_pattern | str | | 单个条目名的 glob 模式；非字符串、空串、`.`、`..` 或含 `/` 时抛出 `ycException::ArgumentError` |
| ?first g_enable | t / nil | nil | 可选；`t` 时找到首个命中即停止并仅返回该条目（仍为单元素列表），`nil` 时返回全部命中 |

**返回值**

`list[Path] | nil` — 从起点目录到根依次命中的相对路径列表；同一层按字符串升序，`?first t` 时至多一个元素；无命中返回 `nil`。

**例程**

```lisp
; 在 /a/b/c 下，仅 /a/b/c/x.marker 与 /a/x.marker 存在时：
ycPathLib::Path("/a/b/c")->globUp("*.marker")  ; => ("x.marker" "../../x.marker")
ycPathLib::Path("/a/b/c")->globUp("*.marker" ?first t)  ; => ("x.marker")
ycPathLib::Path("/a/b/c")->globUp("absent*")   ; => nil
ycPathLib::Path("/a/b/file.txt")->globUp("file.txt")  ; => ("file.txt")
ycPathLib::Path("/a")->globUp("a/b")           ; => 抛出 ycException::ArgumentError（模式含 `/`）
```

#### 方法链

**描述**

返回 `Path` 的方法均可继续链式调用：

**例程**

```lisp
ycPathLib::Path("a")->join("b")->withSuffix(".md")->str()  ; => "a/b.md"
```

### ycPathLib::Cwd <sub>`function`</sub>

```text
ycPathLib::Cwd()
=> Path
```

**描述**

取当前工作目录（基于 `getWorkingDir()`）。

**参数**

无

**返回值**

`Path` — 工作目录的路径对象。

**例程**

```lisp
ycPathLib::Cwd()->str()  ; => $PWD
```

### ycPathLib::Home <sub>`function`</sub>

```text
ycPathLib::Home()
=> Path
```

**描述**

取 `HOME` 环境变量对应的路径；未设置或为空串时抛出类型化的 `ycException` 错误。

**参数**

无

**返回值**

`Path` — `HOME` 变量对应的路径。

**例程**

```lisp
ycPathLib::Home()->str()  ; => $HOME
```

### ycPathLib::CurrentFile <sub>`function`</sub>

```text
ycPathLib::CurrentFile(
    [ g_args ... ]
)
=> Path
```

**描述**

返回当前正在加载的文件路径。无参数时返回当前文件本身；提供路径段时以当前文件父目录为基准拼接，等价于 `CurrentFile()->parent()->join(g_args...)`。绝对路径段按 `join` 规则重置结果。

在 CIW 等取不到当前文件的场景，无参数调用抛出类型化的 `ycException::StateError`；提供参数时直接构造 `Path(g_args...)`，相对路径以当前工作目录为基准。建议在文件顶部取一次存入变量：

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_args | str / Path | | 可选路径段；省略时返回当前文件，提供时按当前文件父目录拼接；无当前文件时直接按这些段构造 `Path` |

**返回值**

`Path` — 当前文件路径或拼接结果。

**例程**

```lisp
; 在文件 /a/b/main.il 加载期间：
ycPathLib::CurrentFile()->str()                ; => "/a/b/main.il"
ycPathLib::CurrentFile("sub" "x.il")->str()    ; => "/a/b/sub/x.il"
ycPathLib::CurrentFile("/abs/x.il")->str()     ; => "/abs/x.il"

; 在 CIW 中：
ycPathLib::CurrentFile("sub" "x.il")->str()    ; => "sub/x.il"
ycPathLib::CurrentFile()                       ; => 抛出 ycException::StateError（无当前文件）

here = ycPathLib::CurrentFile()->parent()
```

> 注：`get_filename` 在文件最后一个表达式处取值存在已知异常，避免在文件末行调用本函数。

### ycPathLib::ShellQuote <sub>`function`</sub>

```text
ycPathLib::ShellQuote(
    t_str
)
=> str
```

**描述**

把串转成可安全拼进 shell 命令的形式。只含安全字符（字母、数字与 `_ . / : = @ % + , ^ -`）时原样返回；其余一律用单引号包裹，内部单引号转义为 `'\''`，空串得到 `''`。拼 `system()` 命令时逐参数套一层，路径里的空格与 `;` `|` `&` `>` 等元字符就不会被解释。非字符串实参抛出类型化的 `ycException` 错误。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| t_str | str | | 原始参数串 |

**返回值**

`str` — 可直接拼进命令串的形式。

**例程**

```lisp
ycPathLib::ShellQuote("a-b_c.d/e")   ; => "a-b_c.d/e"
ycPathLib::ShellQuote("my file")     ; => "'my file'"
ycPathLib::ShellQuote("it's")        ; => "'it'\\''s'"
ycPathLib::ShellQuote("")            ; => "''"
ycPathLib::ShellQuote("a;b|&>")      ; => "'a;b|&>'"
```

## 错误类

文件系统错误统一使用 `ycException::IOError` 的具体子类：

+ `size` / `mtime`：目标不存在抛出 `PathNotFoundError`，符号链接断裂抛出 `BrokenSymlinkError`。
+ `mkdir` / `rmdir` / `unlink` / `rename` / `touch`：目标类型不符、已存在、目录非空、父目录缺失或底层操作失败，分别抛出 `NotFileError` / `NotDirectoryError` / `AlreadyExistsError` / `DirectoryNotEmptyError` / `PathNotFoundError` / `OperationError`。
+ `open` / `readText` / `writeText`：目录、缺失、不可读、不可写、打开、读取或写入失败，分别抛出 `NotFileError` / `PathNotFoundError` / `NotReadableError` / `NotWritableError` / `OpenError` / `ReadError` / `WriteError`。
+ `load` / `loadi`：目标为目录或缺失，分别抛出 `NotFileError` / `PathNotFoundError`。
+ `iterdir` / `glob` / `rglob`：目标不是目录、符号链接断裂或缺失，分别抛出 `NotDirectoryError` / `BrokenSymlinkError` / `PathNotFoundError`。

纯路径语法、非法 glob 模式（空串、`.`、`..` 或含 `/`）、参数类型、密码类型等调用方式错误抛出 `ycException::ArgumentError`；依赖模块未加载抛出 `ycException::DependencyError`；`HOME` 或当前文件不可用时抛出 `ycException::StateError`。

```lisp
ycTry(
    ycPathLib::Path("./missing.txt")->size()
    ?except(e)
        classp(e 'ycException::PathNotFoundError)
)
; => t
```

[返回首页](../../README.md)
