# ycToml

[返回首页](../../../README.md)

Cadence SKILL++ 的 TOML 1.0 编解码库。

## 概要

+ 解码入口：`Decode()`；编码入口：`Encode()`。
+ 解码返回根 `ycCollection::Dict`；编码接受 `ycCollection::Dict` 或原生 `table`。
+ 日期与时间解码为原始文本字符串，编码时按普通字符串加引号；不做日期时间对象转换。
+ 布尔值使用 `ycCodec::True` / `ycCodec::False`；缺键返回 `ycCodec::Missing`；TOML 无 null。
+ 整数按 32 位 fixnum 范围校验，越界抛出类型化的 `ycException` 错误；浮点支持 `inf` / `nan`。
+ 解码 `nil` 表示空数组；编码 `nil` 输出 `[]`。表数组解码为 Dict 列表。
+ 输入与输出字符串必须是合法 UTF-8；解码剥离开头 BOM，接受 LF / CRLF / CR 行尾；语法错误通常带行列号。

## 快速上手

`toml` 的值如下所示：

```text
title = "demo"

[server]
host = "localhost"
ports = [8000, 8001]
```

`toml_date` 的值如下所示：

```text
d = 1979-05-27
```

`toml_products` 的值如下所示：

```text
[[products]]
name = "Hammer"
```

`toml_bad_int` 的值如下所示：

```text
x = 2147483648
```

```lisp
res = ycToml::Decode(toml)
res->get("title")                                   ; => "demo"
res->get("server")->get("host")                     ; => "localhost"
res->get("server")->get("ports")                    ; => (8000 8001)
res->get("missing" ?default ycCodec:::Missing)      ; => ycCodec::Missing

ycToml::Encode(res ?sortKeys t)
; => title = "demo"
;
;    [server]
;    host = "localhost"
;    ports = [8000, 8001]

ycToml::Decode(toml_date)->get("d")               ; => "1979-05-27"
ycToml::Decode(toml_products)->get("products")
; => (<ycCollection::Dict size=1>)

ycToml::Decode(toml_bad_int)
; *Error* ycToml::Decode: integer out of fixnum range at line 1, column 5
```

## API 参考

### ycToml::Decode <sub>`function`</sub>

```text
ycToml::Decode(
    t_str
    [ ?maxDepth n_max ]
)
=> ycCollection::Dict
```

**描述**

解码完整 TOML 文档为根 `ycCollection::Dict`。支持 TOML 1.0 的注释、裸键/引号键/点分键、表、表数组、内联表、数组、基本字符串/字面量字符串/多行字符串、整数、浮点、布尔和日期时间。数组与块式表结构允许换行和注释；内联表禁止换行与尾逗号；重复键、表冲突、非法转义、非法数字、非法日期、非法 UTF-8 和未闭合结构均抛出类型化的 `ycException` 错误。`?maxDepth` 限制嵌套深度，防止过深结构耗尽栈（默认 800）。

日期、时间和日期时间保留输入原文，不转换为时间对象；解码结果与字符串无法区分。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| t_str | str | | 输入文本 |
| ?maxDepth n_max | int | 800 | 最大嵌套深度（≥1；超限抛出类型化的 `ycException` 错误） |

**返回值**

`ycCollection::Dict` — 文档根映射；空文档返回空 Dict。语法或语义错误抛出类型化的 `ycException` 错误；多数消息带 `line` / `column`，Unicode 码点错误（超范围或代理区）不带。

**例程**

`toml_dotted` 的值如下所示：

```text
a.b = 1
```

`toml_escape` 的值如下所示：

```text
name = "a\tb"
```

`toml_arrays` 的值如下所示：

```text
[[a]]
x = 1

[[a]]
x = 2
```

`toml_numbers` 的值如下所示：

```text
f = 1e3
n = nan
```

`toml_duplicate` 的值如下所示：

```text
a = 1
a = 2
```

`toml_bad_date` 的值如下所示：

```text
a = 2023-02-29
```

```lisp
res = ycToml::Decode(toml_dotted)
res->get("a")->get("b")                              ; => 1

res = ycToml::Decode(toml_escape)
res->get("name")                                     ; => "a\tb"

res = ycToml::Decode(toml_arrays)
res->get("a")                                        ; => (<ycCollection::Dict size=1> <ycCollection::Dict size=1>)

res = ycToml::Decode(toml_numbers)
res->get("f")                                        ; => 1000.0
isNaN(res->get("n"))                                 ; => t

ycToml::Decode(toml_duplicate)
; *Error* ycToml::Decode: duplicate key at line 2, column 1

ycToml::Decode(toml_bad_date)
; *Error* ycToml::Decode: invalid date at line 1, column 5
```

### ycToml::Encode <sub>`function`</sub>

```text
ycToml::Encode(
    g_val
    [ ?sortKeys g_sort ]
    [ ?strict g_strict ]
    [ ?finalNewline g_finalNewline ]
    [ ?maxDepth n_max ]
)
=> str
```

**描述**

编码根映射为 TOML 文本。根中的标量/数组键值先输出，子表以 `[a.b]` 分节，表数组以 `[[a.b]]` 分节；分节之间空一行。空根输出空字符串。`nil` 输出空数组，`t` 与 `ycCodec::True` 输出 `true`，`ycCodec::False` 输出 `false`；`ycCodec::Null`、`ycCodec::Missing`、普通符号和其他不可表示值抛出类型化的 `ycException` 错误。浮点的 `inf` / `nan` 按 TOML 字面量输出；字符串按键与值分别转义；非法 UTF-8 字符串抛出类型化的 `ycException` 错误。编码接受 `ycCollection::Dict` 与原生 `table`。

键默认把字符串原样、符号取符号名、fixnum 转十进制；转换后发生碰撞时抛出类型化的 `ycException` 错误。`?strict t` 要求键必须为字符串。Dict 默认按插入顺序输出，table 按遍历顺序输出；需要确定性结果时传 `?sortKeys t`。`?finalNewline nil` 关闭非空输出的末尾换行。

日期时间不自动识别：字符串中的日期文本按普通字符串加引号输出。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_val | table / Dict | | 根映射 |
| ?sortKeys g_sort | t / nil | nil | 每层键是否按字符串升序输出；默认随 Dict 插入顺序（table 输入随遍历顺序） |
| ?strict g_strict | t / nil | nil | t 时键必须为字符串，符号/整数键抛出类型化的 `ycException` 错误 |
| ?finalNewline g_finalNewline | t / nil | t | 非空输出末尾是否补换行 |
| ?maxDepth n_max | int | 800 | 最大嵌套深度（≥1；超限抛出类型化的 `ycException` 错误） |

**返回值**

`str` — TOML 文本；无法表示或根不是 `table` / `Dict` 时抛出类型化的 `ycException` 错误。

**例程**

`toml_encode` 的值如下所示：

```text
title = "demo"

[server]
host = "localhost"
```

```lisp
res = ycToml::Decode(toml_encode)
ycToml::Encode(res ?sortKeys t)
; => title = "demo"
;
;    [server]
;    host = "localhost"

res = makeTable("demo")
res["a"] = list(1 2)
res["s"] = "a\"b"
ycToml::Encode(res ?sortKeys t)
; => 格式化展示（实际返回为字符串）：
;    a = [1, 2]
;    s = "a\"b"

ycToml::Encode(makeTable("demo") ?finalNewline nil)  ; => ""

ycToml::Encode("not a table")
; *Error* ycToml::Encode: root value must be a table or Dict

ycToml::Encode(list(1 2))
; *Error* ycToml::Encode: root value must be a table or Dict
```

## 类型映射

| TOML | 解码结果 | 编码输入 |
| --- | --- | --- |
| table | `ycCollection::Dict` | `ycCollection::Dict` / table |
| array | list；空数组为 `nil` | list；`nil` 输出空数组 |
| string | str | str |
| integer | fixnum（32 位范围） | fixnum |
| float | flonum | flonum、`inf`、`nan` |
| boolean | `ycCodec::True` / `ycCodec::False` | `t`、`ycCodec::True`、`ycCodec::False` |
| date / time / datetime | str（原文） | str（按普通字符串输出） |

## 错误类

错误类继承关系：

```text
ycException::DecodeError
└── ycToml::DecodeError

ycException::EncodeError
└── ycToml::EncodeError
```

`ycToml::DecodeError`（继承 `ycException::DecodeError`）覆盖 TOML 语法与内容错误；`details` 表携带 `line` 与 `column`（均从 1 起，列按字节计）。

```lisp
ycTry(
    ycToml::Decode("a = 1\ntrailing\n")
    ?except(e)
        ycErrorCase(e
            (ycToml::DecodeError e->details()["line"])
            (t "other")
        )
)
; => 2
```

`ycToml::EncodeError`（继承 `ycException::EncodeError`）覆盖编码时的不可表示值、非字符串键、非法 UTF-8、重复键与嵌套过深。

```lisp
ycTry(
    ycToml::Encode(ycCodec::Missing)
    ?except(e)
        ycErrorCase(e
            (ycToml::EncodeError "encode error")
            (t "other")
        )
)
; => "encode error"
```

入参类型错误抛出 `ycException::TypeError`；`?maxDepth`、`?format` 等调用方式错误抛出 `ycException::ArgumentError` 或 `ycException::RangeError`。

## 边界说明

+ 整数超出 32 位 fixnum 范围时抛出类型化的 `ycException` 错误，不截断、不回绕。
+ 解码后的日期时间与普通字符串不可区分；需要保留类型语义时，由调用方自行约定字段。
+ `\u0000` 解码为空串：SKILL 字符串不能稳定承载 NUL 字节；其余 Unicode 标量值正常编码。
+ 空数组与空表数组都表示为 `nil`；编码 `nil` 输出空数组 `[]`，无法保留原始书写形式。
+ 未指定 `?sortKeys` 时，Dict 按插入顺序输出；原生 table 的遍历顺序不承诺稳定。

[返回首页](../../../README.md)
