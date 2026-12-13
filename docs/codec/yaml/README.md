# ycYaml

[返回首页](../../../README.md)

Cadence SKILL++ 的 YAML 1.2 编解码库：块式与流式集合、块标量、锚点别名、核心标签与多文档流。

## 概要

+ 解码入口：`Decode()`；`?format` 选 `"yaml"`（单文档，默认）或 `"yaml-stream"`（多文档流）。
+ 编码入口：`Encode()`；默认块式输出，`?flow t` 切换流式风格；`?format "yaml-stream"` 逐文档输出。
+ `null`、`true`、`false` 解码为哨兵对象 `ycCodec::Null`、`ycCodec::True`、`ycCodec::False`；`nil` 表示空序列，不表示 `null`。
+ 解码得到的映射是 `ycCollection::Dict`；空映射是 `size` 为 0 的 Dict，空序列是 `nil`。缺键用 `?default ycCodec:::Missing` 读取。
+ 哨兵对象由 `ycCodec` 命名空间统一提供，各编解码库共用同一组实例；类型与转换规则见 [ycCodec](../core/README.md)。
+ 支持块映射/序列、流式映射/序列、单双引号标量、字面/折叠块标量、注释、文档标记、锚点别名、`<<` 合并键与核心标签。
+ 不支持复杂映射键（`?` 形式）、自定义标签与跨行流式集合；这些输入抛出类型化的 `ycException` 错误。`%YAML` 指令会被跳过，不做版本校验。
+ 例程中 `; =>` 表示返回值；字符串输出中的 `\n` 是转义表示。

## 快速上手

`yaml` 的值如下所示：

```text
name: demo
items:
  - 1
  - 2
```

`yaml_anchor` 的值如下所示：

```text
base: &b {a: 1}
copy: *b
```

`yaml_stream` 的值如下所示：

```text
---
1
---
2
```

```lisp
; 块式文档
res = ycYaml::Decode(yaml)
res->get("name")                                    ; => "demo"
res->get("items")                                   ; => (1 2)

; 标量类型与哨兵
ycYaml::Decode("null")                              ; => ycCodec::Type("Null")
ycYaml::Decode("true")                              ; => ycCodec::Type("True")
ycYaml::Decode("0x10")                              ; => 16
ycYaml::Decode("[]")                                ; => nil

; 锚点、别名与合并
res = ycYaml::Decode(yaml_anchor)
res->get("copy")->get("a")                          ; => 1

; 多文档流
ycYaml::Decode(yaml_stream ?format "yaml-stream")
; => (1 2)

; 编码
ycYaml::Encode(list(1 2))
; => 块式展示（实际返回为字符串）：
;    - 1
;    - 2
ycYaml::Encode(res ?flow t ?sortKeys t)
; => 流式展示（实际返回为字符串）：
;    {base: {a: 1}, copy: {a: 1}}
```

## API 参考

### ycYaml::Decode <sub>`function`</sub>

```text
ycYaml::Decode(
    t_str
    [ ?format t_format ]
    [ ?maxDepth n_max ]
)
=> any | list
```

**描述**

解码 YAML 文本。`?format "yaml"`（默认）解析单个文档，多文档输入抛出类型化的 `ycException` 错误；空输入或仅含注释的输入返回 `ycCodec::Null`。`?format "yaml-stream"` 按 `---`/`...` 拆分并返回文档列表，空输入返回 `nil`。

块映射与序列按缩进解析；映射值可直接以与键同缩进的 `- ` 开始序列。空序列解码为 `nil`，空映射解码为 `size` 为 0 的 Dict。流式集合须位于同一行。单引号按 YAML 规则转义单引号，双引号支持常见转义与 `\xNN`、`\uNNNN`、`\UNNNNNNNN`。`\u0000`（NUL）无法保存在字符串中，解码时被丢弃。

锚点定义后可用 `*name` 引用；别名与锚点值共享同一对象。`<<` 合并键接受映射或映射列表，已存在的显式键优先，`<<` 本身不保留在结果 Dict 中。支持核心标签 `!!str`、`!!int`、`!!float`、`!!bool`、`!!null`、`!!seq`、`!!map` 及其 `tag:yaml.org,2002:` 形式。

`?maxDepth` 控制容器嵌套深度（默认 800）；超限抛出类型化的 `ycException` 错误。解码错误消息带行号与列号（部分深层错误只保留统一前缀）。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| t_str | str | | 输入文本 |
| ?format t_format | str | "yaml" | `"yaml"` 或 `"yaml-stream"`；其他值抛出类型化的 `ycException` 错误 |
| ?maxDepth n_max | int | 800 | 最大容器嵌套深度（≥1；超限抛出类型化的 `ycException` 错误） |

`?format` 的有效值：

| 有效值 | 结果 |
| --- | --- |
| `"yaml"` | 单个文档 |
| `"yaml-stream"` | 多文档流；结果是文档列表 |

其他值抛出类型化的 `ycException` 错误。

**返回值**

`any|list` — 单文档值，或 `"yaml-stream"` 的文档值列表；空文档为 `ycCodec::Null`。输入非法、格式未知或标签/别名无法解析时抛出类型化的 `ycException` 错误。

**例程**

`yaml_map` 的值如下所示：

```text
a: 1
b: 2
```

`yaml_literal` 的值如下所示：

```text
s: |
  a
  b
```

`yaml_folded` 的值如下所示：

```text
s: >
  a
  b
```

```lisp
ycYaml::Decode(yaml_map)                        ; => <ycCollection::Dict size=2>
ycYaml::Decode("[1, 2.5, true, null]")
; => (1 2.5 ycCodec::Type("True") ycCodec::Type("Null"))
ycYaml::Decode(yaml_literal)->get("s")             ; => "a\nb\n"
ycYaml::Decode(yaml_folded)->get("s")              ; => "a b\n"
ycYaml::Decode("a: 1\r\nb: 2\r\n")->get("b")       ; => 2

ycYaml::Decode("a: [1, 2\n")
; *Error* ycYaml::Decode: unterminated or invalid flow value at line 1, column 3

ycYaml::Decode("a: 1\n b: 2\n")
; *Error* ycYaml::Decode: unexpected indentation at line 2, column 1
```

### ycYaml::Encode <sub>`function`</sub>

```text
ycYaml::Encode(
    g_val
    [ ?format t_format ]
    [ ?indent n_indent ]
    [ ?sortKeys g_sort ]
    [ ?strict g_strict ]
    [ ?flow g_flow ]
    [ ?explicitStart g_start ]
    [ ?explicitEnd g_end ]
    [ ?finalNewline g_newline ]
    [ ?maxDepth n_max ]
)
=> str
```

**描述**

把库内表示编码为 YAML 文本。默认块式风格；`?flow t` 时全部值使用流式风格，含 `,`、`[`、`]`、`{`、`}` 的字符串自动加双引号。`nil` 输出 `[]`（空序列），`ycCodec::Null` 输出 `null`，`ycCodec::True`/`ycCodec::False` 输出 `true`/`false`；普通符号、`ycCodec::Missing` 与无法表示的容器抛出类型化的 `ycException` 错误。

映射键支持字符串、符号与 fixnum：字符串按需加双引号，符号取符号名，fixnum 输出十进制数字；`?strict t` 时非字符串键抛出类型化的 `ycException` 错误；其他键型始终抛出类型化的 `ycException` 错误；不同键转为同一文本时抛出类型化的 `ycException` 错误。编码同时接受 `ycCollection::Dict` 与原生 `table`；默认不排序：Dict 按插入顺序，table 按遍历顺序；`?sortKeys t` 按编码后的键文本升序输出。

`?indent` 指定每层空格数（默认 2）。`?explicitStart`/`?explicitEnd` 只在单文档格式添加 `---`/`...`，对 `"yaml-stream"` 不生效。`?format "yaml-stream"` 要求 `g_val` 为列表，每个元素输出为一个 `---` 文档；空列表输出空串。`?finalNewline nil` 去掉单文档末尾换行；非空流输出同样受此控制。

`?maxDepth` 控制容器嵌套深度（默认 800），超限抛出类型化的 `ycException` 错误。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_val | any | | 待编码值；`"yaml-stream"` 时为文档列表 |
| ?format t_format | str | "yaml" | `"yaml"` 或 `"yaml-stream"`；其他值抛出类型化的 `ycException` 错误 |
| ?indent n_indent | int | 2 | 每层缩进空格数（须为正整数） |
| ?sortKeys g_sort | t / nil | nil | t 时映射键按编码后的文本升序输出；默认随 Dict 插入顺序（table 输入随遍历顺序） |
| ?strict g_strict | t / nil | nil | t 时映射键必须为字符串 |
| ?flow g_flow | t / nil | nil | t 时全部使用流式风格 |
| ?explicitStart g_start | t / nil | nil | 单文档格式是否在开头添加 `---` |
| ?explicitEnd g_end | t / nil | nil | 单文档格式是否在末尾添加 `...` |
| ?finalNewline g_newline | t / nil | t | 输出末尾是否补换行 |
| ?maxDepth n_max | int | 800 | 最大容器嵌套深度（≥1；超限抛出类型化的 `ycException` 错误） |

`?format` 的有效值：

| 有效值 | 结果 |
| --- | --- |
| `"yaml"` | 单个文档 |
| `"yaml-stream"` | 输入为文档列表；输出为 `---` 分隔的多文档字符串 |

其他值抛出类型化的 `ycException` 错误。

**返回值**

`str` — YAML 文本；`"yaml-stream"` 空列表返回空串。值或选项非法时抛出类型化的 `ycException` 错误。

**例程**

```lisp
ycYaml::Encode(nil)
; => 实际返回为字符串：
;    []

ycYaml::Encode(list(1 2))
; => 块式展示（实际返回为字符串）：
;    - 1
;    - 2

ycYaml::Encode(list(nil))
; => 块式展示（实际返回为字符串）：
;    - []

ycYaml::Encode("a\nb")
; => 实际返回为字符串：
;    "a\nb"

ycYaml::Encode(list(1 2) ?flow t)
; => 流式展示（实际返回为字符串）：
;    [1, 2]

ycYaml::Encode(1 ?explicitStart t)
; => 实际返回为字符串：
;    ---
;    1

ycYaml::Encode(list(1 2) ?format "yaml-stream")
; => 多文档展示（实际返回为字符串）：
;    ---
;    1
;    ---
;    2

ycYaml::Encode('foo)
; *Error* ycYaml::Encode: cannot dump value of type symbol
ycYaml::Encode(ycCodec::Missing)
; *Error* ycYaml::Encode: cannot dump the Missing marker
```

## 错误类

错误类继承关系：

```text
ycException::DecodeError
└── ycYaml::DecodeError

ycException::EncodeError
└── ycYaml::EncodeError
```

`ycYaml::DecodeError`（继承 `ycException::DecodeError`）覆盖解码错误；可定位时 `details` 表携带 `line` 与 `column`（均从 1 起，列按字节计）。

```lisp
ycTry(
    ycYaml::Decode("a: 1\nb: \"x\n")
    ?except(e)
        ycErrorCase(e
            (ycYaml::DecodeError e->details()["line"])
            (t "other")
        )
)
; => 2
```

`ycYaml::EncodeError`（继承 `ycException::EncodeError`）覆盖编码时不可表示的值、非字符串键、重复键与嵌套过深。

```lisp
ycTry(
    ycYaml::Encode(ycCodec::Missing)
    ?except(e)
        ycErrorCase(e
            (ycYaml::EncodeError "encode error")
            (t "other")
        )
)
; => "encode error"
```

入参类型错误抛出 `ycException::TypeError`；`?maxDepth`、`?format` 等调用方式错误抛出 `ycException::ArgumentError` 或 `ycException::RangeError`。

[返回首页](../../../README.md)
