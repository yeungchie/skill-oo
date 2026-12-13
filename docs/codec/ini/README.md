# ycIni

[返回首页](../../../README.md)

Cadence SKILL++ 的 INI 配置编解码库：把行式配置文本读成有序映射，或把映射写成 INI 文本。

## 概要

+ 行式格式：每行一个 `键 = 值`；`[段名]` 开始一个段，段内键值归入该段的子 Dict。
+ 只有整行注释：行首（可带空格或制表符）的 `;` 或 `#` 后整行忽略；值和段名中的 `;`、`#` 是普通字符，不支持行内注释。
+ 根映射的键值位于第一个段之前；段名是字面量，不做点分嵌套；段内键值只保存在对应子 Dict 中。
+ 解码得到的值一律是字符串，包括空值；键和值两侧空白会被去掉，值内部空白、引号与反斜杠原样保留，不做转义或类型推断。
+ 支持 UTF-8 BOM 与 LF、CRLF、CR 行尾；按字节处理，非 ASCII 字符原样保留。
+ 编码时根标量键先输出，段按需在其后输出，段与段之间空一行（根标量键与第一个段之间同样空行）；不可表示的值、非法键名抛出类型化的 `ycException` 错误。

## 快速上手

`cfg_text` 的值如下所示：

```text
root = value
[server]
host = localhost
port = 8080
```

`cfg_colon` 的值如下所示：

```text
a: 1
[s]
b: 2
```

```lisp
cfg = ycIni::Decode(cfg_text)
cfg->get("root")              ; => "value"
cfg->get("server")->get("host")    ; => "localhost"
cfg->get("server")->get("port")    ; => "8080"

ycIni::Encode(cfg ?sortKeys t)
; => 编码展示（实际返回为字符串）：
;    root = value
;
;    [server]
;    host = localhost
;    port = 8080

cfg = ycIni::Decode(cfg_colon ?delimiter ":")
cfg->get("a")                 ; => "1"
cfg->get("s")->get("b")       ; => "2"
```

## API 参考

### ycIni::Decode <sub>`function`</sub>

```text
ycIni::Decode(
    t_str
    [ ?delimiter t_delimiter ]
    [ ?duplicates t_duplicates ]
)
=> ycCollection::Dict
```

**描述**

把 INI 文本解码为根 `ycCollection::Dict`。根映射的键值直接保存在根映射；每个段保存为同名的子 Dict。段名是字面量，`[a.b]` 得到键 `"a.b"`，不会展开为嵌套映射。

解码只识别整行注释：去掉行首空格和制表符后，以 `;` 或 `#` 开头的行被忽略。值和段名中的这两个字符没有特殊含义，不支持行内注释、续行或转义。键和值两侧的空格、制表符会被去掉；值内部的空白保留。空值解码为 `""`。重复键、重复段、非法段头、空键、缺少分隔符以及 C0 控制字符与 DEL（制表符除外）均抛出类型化的 `ycException` 错误。

默认分隔符是 `"="`；可用 `?delimiter` 指定其他单字节分隔符。分隔符不能是空白、`#`、`;`、`[` 或 `]`。`?duplicates` 控制重复项：

+ `"error"`（默认）：重复键或重复段抛出类型化的 `ycException` 错误。
+ `"first"`：保留第一次出现的值；重复段继续合并后面出现的新键。
+ `"last"`：后出现的值覆盖先前的值；重复段继续合并新键。

段名与根键同名时始终抛出类型化的 `ycException` 错误，不受 `?duplicates` 影响。输入可以是空串；空文档返回空 Dict。缺键用 `?default ycCodec:::Missing` 读取。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `t_str` | `str` | | INI 文本 |
| `?delimiter t_delimiter` | `str / nil` | `"="` | 单字节键值分隔符 |
| `?duplicates t_duplicates` | `str / nil` | `"error"` | 重复项策略：`"error"`、`"first"`、`"last"` |

`?duplicates` 的有效值：

| 有效值 | 结果 |
| --- | --- |
| `"error"` | 重复键或重复段抛出类型化的 `ycException` 错误 |
| `"first"` | 保留第一次出现的值；重复段继续合并新键 |
| `"last"` | 后出现的值覆盖先前值；重复段继续合并新键 |

其他值抛出类型化的 `ycException` 错误。

**返回值**

`ycCollection::Dict` — 解码后的根映射；每个段是一个子 Dict

**例程**

```lisp
res = ycIni::Decode("")
res->get("missing" ?default ycCodec:::Missing) ; => ycCodec::Missing

res = ycIni::Decode("a = 1\nb = text\n")
res->get("a") ; => "1"
res->get("b") ; => "text"

res = ycIni::Decode("[server]\nhost = localhost\n")
res->get("server")->get("host") ; => "localhost"

res = ycIni::Decode("a = 1\na = 2\n" ?duplicates "last")
res->get("a") ; => "2"

ycIni::Decode("[a]\n[a]\n")
; *Error* ycIni::Decode: duplicate section at line 2, column 1

ycIni::Decode("a = 1\n" ?delimiter " ")
; *Error* ycIni::Decode: ?delimiter must be a printable character other than '#' ';' '[' ']'
```

### ycIni::Encode <sub>`function`</sub>

```text
ycIni::Encode(
    g_val
    [ ?sortKeys g_sort ]
    [ ?strict g_strict ]
    [ ?delimiter t_delimiter ]
    [ ?finalNewline g_finalNewline ]
)
=> str
```

**描述**

把根映射编码为 INI 文本。根映射的标量键先输出；子映射作为段输出，段与段之间空一行（根标量键与第一个段之间同样空行）。空段只输出段头。值支持字符串、符号、整数、有限浮点数、`t`、`ycCodec::True`、`ycCodec::False` 和 `nil`：布尔值写成 `true` / `false`，`nil` 写成空值，数字写成可回读的最短文本（可能使用科学计数法，如 `1e+20`）。非空列表、嵌套映射、`ycCodec::Null`、`ycCodec::Missing` 以及其他不可表示的值抛出类型化的 `ycException` 错误；空列表在 SKILL 中即 `nil`，按空值写出。编码接受 `ycCollection::Dict` 与原生 `table`。

键默认接受字符串、符号和整数；`?strict t` 时只接受字符串。键不能为空、不能有首尾空白或 C0 控制字符/DEL、不能以 `[`、`#`、`;` 开头，也不能包含当前分隔符。段名同样不能为空、不能有首尾空白或 C0 控制字符/DEL，且不能包含 `[` 或 `]`。值的首尾空白和 C0 控制字符/DEL 会被拒绝；制表符可以出现在值内部，但原样写出。字符串中的引号和反斜杠不转义，直接写出。

不同键转换成文本后若发生碰撞（例如字符串键 `"a"` 与符号键 `'a`），抛出类型化的 `ycException` 错误；根标量键与段名碰撞也抛出类型化的 `ycException` 错误。`?sortKeys t` 分别排序根键、段名和段内键；默认 Dict 按插入顺序输出，table 按遍历顺序输出。

`?delimiter` 与解码的约束相同，默认 `"="`。输出非空时默认在末尾补一个换行；`?finalNewline nil` 不补。空 table 始终返回空串。U+2028、U+2029 等 Unicode 行/段分隔符不属于 C0 控制字符，编码时不拒绝；下游按行读取时可能把它们当成换行。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `g_val` | `table / Dict` | | 根映射 |
| `?sortKeys g_sort` | `t / nil` | `nil` | 分别排序根键、段名和段内键；默认随 Dict 插入顺序（table 输入随遍历顺序） |
| `?strict g_strict` | `t / nil` | `nil` | 键必须为字符串 |
| `?delimiter t_delimiter` | `str / nil` | `"="` | 单字节键值分隔符 |
| `?finalNewline g_finalNewline` | `t / nil` | `t` | 非空输出末尾补换行 |

**返回值**

`str` — INI 文本；根不是 table / Dict 或内容不可表示时抛出类型化的 `ycException` 错误

**例程**

```lisp
cfg = ycCollection::Dict()
cfg->set("title" "demo")
cfg->set("server" ycCollection::Dict())
cfg->get("server")->set("host" "localhost")

ycIni::Encode(cfg ?sortKeys t)
; => title = demo
;
;    [server]
;    host = localhost

ycIni::Encode(cfg ?delimiter ":")
; => title : demo
;
;    [server]
;    host : localhost

ycIni::Encode(cfg ?finalNewline nil)
; => title = demo
;
;    [server]
;    host = localhost

cfg["items"] = list(1 2)
ycIni::Encode(cfg)
; *Error* ycIni::Encode: list values are not supported

ycIni::Encode("not a table")
; *Error* ycIni::Encode: root value must be a table or Dict
```

## 错误类

错误类继承关系：

```text
ycException::DecodeError
└── ycIni::DecodeError

ycException::EncodeError
└── ycIni::EncodeError
```

`ycIni::DecodeError`（继承 `ycException::DecodeError`）覆盖 INI 语法与内容错误；`details` 表携带 `line` 与 `column`（均从 1 起，列按字节计）。

```lisp
ycTry(
    ycIni::Decode("a = 1\nbad\n")
    ?except(e)
        ycErrorCase(e
            (ycIni::DecodeError e->details()["line"])
            (t "other")
        )
)
; => 2
```

`ycIni::EncodeError`（继承 `ycException::EncodeError`）覆盖编码时的不可表示值、非法键/节名、重复键与不支持的嵌套/列表。

```lisp
v = makeTable("iniErr")
v["a"] = ycCodec::Missing
ycTry(
    ycIni::Encode(v)
    ?except(e)
        ycErrorCase(e
            (ycIni::EncodeError "encode error")
            (t "other")
        )
)
; => "encode error"
```

入参类型错误抛出 `ycException::TypeError`；`?delimiter`、`?duplicates` 等调用方式错误抛出 `ycException::ArgumentError`。

[返回首页](../../../README.md)
