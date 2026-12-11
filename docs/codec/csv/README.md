# ycCsv

[返回首页](../../../README.md)

Cadence SKILL++ 的 CSV/TSV 编解码库：RFC 4180 风格字段规则与带可选表头的 Table 模型。

## 概要

+ 解码入口 `Decode()` 与编码入口 `Encode()` 使用 `?format` 选择 `"csv"`（默认）或 `"tsv"`；解码结果为不可变 `ycCsv::Table`，编码输入必须是 `ycCsv::Table`。
+ 字段一律为字符串，不做数字/布尔推断；不 trim、不排序、不做 Unicode 规范化。
+ 支持引号内分隔符与换行、双引号转义、LF/CRLF/CR 行尾、可选表头、BOM 剥离与自定义单字节分隔符。
+ 表格行列均 1-based；无表头时可按索引访问，有表头时另可按列名取值。
+ 空行解码为含一个空字段的记录；有表头时短行缺位为 `ycCodec::Missing`（见 [ycCodec](../core/README.md)），超长行抛出类型化的 `ycException` 错误。
+ 只处理内存文本；文件读写请配合 pathlib 的 `readText()` / `writeText()`。
+ `Table->render()` / `Table->print()` 可渲染美化表格；依赖 `ycTabulate`，`?maxColWidth` 折行由 `ycTextwrap` 提供。

## 快速上手

`csv_header` 的值如下所示：

```text
name,qty
apple,3
```

`csv_rows` 的值如下所示：

```text
a,b
c,d
```

`csv_quoted` 的值如下所示：

```text
"a,b",c
```

`csv_tsv` 的值如下所示（字段之间是制表符）：

```text
a	b
```

`csv_semicolon` 的值如下所示：

```text
x;y
```

```lisp
; 解码为 Table（首行作表头）
res = ycCsv::Decode(csv_header ?header t)
res->header()                                       ; => ("name" "qty")
res->rowCount()                                     ; => 1
res->value(1 "qty")                                 ; => "3"

; 无表头：按行/列索引访问
res = ycCsv::Decode(csv_rows)
res->rows()                                         ; => (("a" "b") ("c" "d"))
res->cell(2 1)                                      ; => "c"

; 引号、TSV 与自定义分隔符
ycCsv::Decode(csv_quoted)->row(1)                 ; => ("a,b" "c")
ycCsv::Decode(csv_tsv ?format "tsv")->row(1)      ; => ("a" "b")
ycCsv::Decode(csv_semicolon ?delimiter ";")->row(1) ; => ("x" "y")

; 编码
ycCsv::Encode(ycCsv::Table(list(list("a,b" "c"))))
; => 编码展示（实际返回为字符串）：
;    "a,b",c

ycCsv::Encode(ycCsv::Table(list(list("a" "b"))) ?format "tsv")
; => 编码展示（实际返回为字符串，字段间为制表符）：
;    a	b
```

## API 参考

### ycCsv::Table <sub>`function`</sub> <sub>`class`</sub>

```text
ycCsv::Table(
    l_rows
    [ ?header l_header ]
)
=> Table
```

**描述**

构造不可变 CSV 表格。`l_rows` 为行列表，每行至少一个字段且字段全为字符串；`?header` 为可选列名列表，列名必须唯一（空字符串允许）。有表头时每行宽度不得超过列名数，短行合法；无表头时允许不规则行。构造时拷贝行与表头，调用方后续修改原列表不会影响表格。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| l_rows | list[list[str]] | | 数据行 |
| ?header l_header | list[str] / nil | nil | 可选列名列表；`nil` 表示无表头 |

**返回值**

`Table` — 新表格实例；行/表头类型非法、空行、重复列名或行宽超过表头时抛出类型化的 `ycException` 错误。

**例程**

```lisp
res = ycCsv::Table(list(list("a" "b") list("c" "d")))
res->rowCount()                                     ; => 2
res->columnCount()                                  ; => 2

res = ycCsv::Table(list(list("1" "2")) ?header list("x" "y"))
res->value(1 "y")                                   ; => "2"

ycCsv::Table(list(list("1" "2")) ?header list("x"))
; *Error* ycCsv::Table: row 1 has 2 fields but header has 1
```

**方法**

> 必须使用 `->` 符号调用方法。

#### rowCount <sub>`method`</sub>

```text
rowCount()
=> int
```

返回数据行数；空表为 0。

```lisp
ycCsv::Table(list(list("a" "b") list("c" "d")))->rowCount()
; => 2
```

#### columnCount <sub>`method`</sub>

```text
columnCount()
=> int
```

返回列数：有表头时为列名数，否则为最长行宽；空表为 0。

```lisp
ycCsv::Table(list(list("a" "b") list("c" "d")))->columnCount()
; => 2
```

#### header <sub>`method`</sub>

```text
header()
=> list[str] | nil
```

返回表头列名列表；无表头返回 `nil`。返回内部列表，请勿原地修改。

```lisp
ycCsv::Table(list(list("a" "b")) ?header list("x" "y"))->header()
; => ("x" "y")
```

#### rows <sub>`method`</sub>

```text
rows()
=> list
```

返回数据行列表（每行为 `list[str]`）。返回内部列表，请勿原地修改。

```lisp
ycCsv::Table(list(list("a" "b") list("c" "d")))->rows()
; => (("a" "b") ("c" "d"))
```

#### row <sub>`method`</sub>

```text
row(g_row)
=> list[str]
```

返回第 `g_row` 行的副本（1-based），可自由修改。行号非整数或越界时抛出类型化的 `ycException` 错误。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_row | int | | 行号（1-based） |

```lisp
ycCsv::Table(list(list("a" "b") list("c" "d")))->row(2)
; => ("c" "d")
```

#### cell <sub>`method`</sub>

```text
cell(
    g_row
    g_col
)
=> str | any
```

返回第 `g_row` 行第 `g_col` 列的值（1-based）。短行缺位返回 `ycCodec::Missing`；行/列非整数或越界时抛出类型化的 `ycException` 错误。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_row | int | | 行号（1-based） |
| g_col | int | | 列号（1-based） |

```lisp
ycCsv::Table(list(list("a" "b") list("c" "d")))->cell(2 1)
; => "c"
```

#### columnAt <sub>`method`</sub>

```text
columnAt(g_col)
=> list
```

按列号返回整列值（1-based）；短行缺位为 `ycCodec::Missing`。列号非整数或越界时抛出类型化的 `ycException` 错误。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_col | int | | 列号（1-based） |

```lisp
ycCsv::Table(list(list("a" "b") list("c" "d")))->columnAt(1)
; => ("a" "c")
```

#### value <sub>`method`</sub>

```text
value(
    g_row
    g_name
)
=> str | any
```

按列名取第 `g_row` 行的值（1-based）。无表头、列名未知、行号非整数或越界时抛出类型化的 `ycException` 错误；短行缺位返回 `ycCodec::Missing`。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_row | int | | 行号（1-based） |
| g_name | str | | 列名 |

```lisp
ycCsv::Table(list(list("a" "b")) ?header list("x" "y"))->value(1 "y")
; => "b"
```

#### render <sub>`method`</sub>

```text
render(
    [ ?format t_format ]
    [ ?align g_align ]
    [ ?missingVal t_missingVal ]
    [ ?maxColWidth n_max ]
    [ ?unit t_unit ]
    [ ?ambiguous n_amb ]
)
=> str
```

渲染美化表格文本。表头自动取自 Table；有表头时按表头宽度补齐短行，无表头时按最长行宽补齐；`ycCodec::Missing` 与补齐单元格均使用 `?missingVal`。需要先加载 `ycTabulate`，未加载时抛出类型化的 `ycException` 错误。`?maxColWidth` 非 nil 时由 tabulate 调用 textwrap 对单元格折行。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?format t_format | str | "simple" | `plain` / `simple` / `grid` / `pipe` |
| ?align g_align | str / list | "left" | 单列或逐列对齐 |
| ?missingVal t_missingVal | str | "" | 缺失单元格替代文本 |
| ?maxColWidth n_max | int / nil | nil | 单元格折行宽度 |
| ?unit t_unit | str | "display" | `display` 或 `char` |
| ?ambiguous n_amb | int | 1 | East Asian Ambiguous 宽度 |

`?format` 的有效值：

| 有效值 | 结果 |
| --- | --- |
| `"plain"` | 无边框、无分隔线的纯文本 |
| `"simple"` | 表头下划线分隔 |
| `"grid"` | 完整网格边框 |
| `"pipe"` | Markdown 管道表格 |

`?align` 的有效值：

| 有效值 | 结果 |
| --- | --- |
| `"left"` | 左对齐 |
| `"right"` | 右对齐 |
| `"center"` | 居中 |
| `"decimal"` | 按小数点对齐 |

`?unit` 的有效值：

| 有效值 | 结果 |
| --- | --- |
| `"display"` | 按显示列宽计算 |
| `"char"` | 按 UTF-8 码点数计算 |

`?ambiguous` 的有效值：

| 有效值 | 结果 |
| --- | --- |
| 1 | East Asian Ambiguous 字符按 1 列计 |
| 2 | East Asian Ambiguous 字符按 2 列计 |

其他 `?format`、`?align`、`?unit` 值抛出类型化的 `ycException` 错误；`?ambiguous` 仅在 `?unit "display"` 时校验，`"char"` 模式忽略。


`csv` 的值如下所示：

```text
name,qty
apple,3
```

**例程**

```lisp
res = ycCsv::Decode(csv_header ?header t)
res->render()
; => name   qty
;    -----  ---
;    apple  3

res->render(?format "grid")
; => +-------+-----+
;    | name  | qty |
;    +=======+=====+
;    | apple | 3   |
;    +-------+-----+
```

#### print <sub>`method`</sub>

```text
print(
    [ l_args ... ]
)
=> t
```

`print` 使用与 `render` 相同的选项渲染表格并输出到 stdout，末尾补一个换行；空表不输出。需要先加载 `ycTabulate`，否则抛出类型化的 `ycException` 错误。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| l_args ... | any | | 原样透传给 `render` 的实参（`?format`、`?align`、`?missingVal`、`?maxColWidth`、`?unit`、`?ambiguous`，可全部省略）；详见上面的 `render` 条目。 |

**例程**

```lisp
res->print(?format "grid")
; 输出：
; +-------+-----+
; | name  | qty |
; +=======+=====+
; | apple | 3   |
; +-------+-----+
; => t
```

#### 打印形式

`printself` 输出形如 `<ycCsv::Table rows=2 columns=3>`。

### ycCsv::Decode <sub>`function`</sub>

```text
ycCsv::Decode(
    t_str
    [ ?format t_format ]
    [ ?header g_header ]
    [ ?delimiter t_delimiter ]
    [ ?skipEmpty g_skipEmpty ]
    [ ?stripBom g_stripBom ]
)
=> Table
```

**描述**

解码 CSV/TSV 文本为 `Table`。`?format "csv"`（默认）以逗号为分隔符，`"tsv"` 以制表符为分隔符；`?delimiter` 可覆盖为任意单字节字符（不能是引号、CR、LF）。`?header t` 取首条记录作列名（`?skipEmpty t` 时取首条解码后不是单个空字段的记录），`?header list` 使用给定列名，默认 `nil` 表示无表头。`?skipEmpty t` 跳过“单个空字段”的记录；`?stripBom` 默认 `t`，剥离开头 UTF-8 BOM。字段仅当以 `"` 开头时按引号规则解析；引号内 `""` 表示一个 `"`，可含分隔符与换行。空文本返回空 Table；行尾只作记录终止符，不额外产生空记录。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| t_str | str | | 输入文本 |
| ?format t_format | str | "csv" | `"csv"` 或 `"tsv"`；其他值抛出类型化的 `ycException` 错误 |
| ?header l_header | t / list[str] / nil | nil | `t` 首行作表头（`?skipEmpty t` 时为首条非单空字段记录）；列表使用给定列名；`nil` 无表头 |
| ?delimiter t_delimiter | str / nil | nil | 单字节分隔符覆盖；默认逗号或制表符 |
| ?skipEmpty g_skipEmpty | t / nil | nil | t 时跳过单空字段记录 |
| ?stripBom g_stripBom | t / nil | t | t 时剥离开头 UTF-8 BOM |

`?format` 的有效值：

| 有效值 | 结果 |
| --- | --- |
| `"csv"` | 逗号分隔 |
| `"tsv"` | 制表符分隔 |

其他值抛出类型化的 `ycException` 错误。

**返回值**

`Table` — 解码结果；格式/选项非法、引号未闭合或表头行超宽时抛出类型化的 `ycException` 错误。

**例程**

`csv_values` 的值如下所示：

```text
a,b
1,2
```

`csv_blank` 的值如下所示：

```text
a

b
```

`csv_overlong` 的值如下所示：

```text
a,b
1,2,3
```

```lisp
res = ycCsv::Decode(csv_rows)
res->rows()                                         ; => (("a" "b") ("c" "d"))

res = ycCsv::Decode(csv_header ?header t)
res->header()                                       ; => ("name" "qty")
res->value(1 "name")                                ; => "apple"

ycCsv::Decode(csv_values ?header list("x" "y"))->value(1 "y")
; => "b"

ycCsv::Decode(csv_quoted)->row(1)                 ; => ("a,b" "c")
ycCsv::Decode(csv_blank)->rowCount()              ; => 3
ycCsv::Decode(csv_blank ?skipEmpty t)->rowCount() ; => 2
ycCsv::Decode(csv_tsv ?format "tsv")->row(1)      ; => ("a" "b")

ycCsv::Decode("\"a\"x\n")
; *Error* ycCsv::Decode: unexpected character after closing quote at line 1, column 4
ycCsv::Decode(csv_overlong ?header t)
; *Error* ycCsv::Decode: row 1 has 3 fields but header has 2 at line 2, column 1
```

### ycCsv::Encode <sub>`function`</sub>

```text
ycCsv::Encode(
    g_table
    [ ?format t_format ]
    [ ?delimiter t_delimiter ]
    [ ?eol t_eol ]
    [ ?quoteAll g_quoteAll ]
    [ ?finalNewline g_finalNewline ]
)
=> str
```

**描述**

把 `Table` 编码为 CSV/TSV 文本。表头存在时先输出表头行；字段含分隔符、`"`、CR 或 LF 时自动加引号，内部 `"` 双写；`?quoteAll t` 时所有字段都加引号。`?eol` 只接受 `"\n"`（默认）或 `"\r\n"`；`?finalNewline nil` 去掉末尾行尾。空 Table 输出空串。`?format` 决定默认分隔符，`?delimiter` 可覆盖为单字节字符。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_table | Table | | 待编码表格 |
| ?format t_format | str | "csv" | `"csv"` 或 `"tsv"`；其他值抛出类型化的 `ycException` 错误 |
| ?delimiter t_delimiter | str / nil | nil | 单字节分隔符覆盖；默认逗号或制表符 |
| ?eol t_eol | str | "\n" | 行尾 `"\n"` 或 `"\r\n"` |
| ?quoteAll g_quoteAll | t / nil | nil | t 时所有字段加引号 |
| ?finalNewline g_finalNewline | t / nil | t | 非空输出末尾是否补行尾 |

`?format` 的有效值：

| 有效值 | 结果 |
| --- | --- |
| `"csv"` | 逗号分隔 |
| `"tsv"` | 制表符分隔 |

其他值抛出类型化的 `ycException` 错误。
`?eol` 的有效值：

| 有效值 | 结果 |
| --- | --- |
| `"\n"` | 以 LF 结束每行 |
| `"\r\n"` | 以 CRLF 结束每行 |

其他值抛出类型化的 `ycException` 错误。

**返回值**

`str` — 编码文本；非 `Table`、选项非法或行宽超过表头时抛出类型化的 `ycException` 错误。

**例程**

```lisp
ycCsv::Encode(ycCsv::Table(list(list("a" "b"))))
; => 编码展示（实际返回为字符串）：
;    a,b

ycCsv::Encode(ycCsv::Table(list(list("a,b" "c"))))
; => 编码展示（实际返回为字符串）：
;    "a,b",c

ycCsv::Encode(ycCsv::Table(list(list("a" "b"))) ?format "tsv")
; => 编码展示（实际返回为字符串，字段间为制表符）：
;    a	b

ycCsv::Encode(ycCsv::Table(list(list("1" "2")) ?header list("x" "y")))
; => 编码展示（实际返回为字符串）：
;    x,y
;    1,2

ycCsv::Encode(ycCsv::Table(list(list("a" "b"))) ?quoteAll t)
; => 编码展示（实际返回为字符串）：
;    "a","b"

ycCsv::Encode(ycCsv::Table(list(list("a" "b"))) ?finalNewline nil)
; => 编码展示（实际返回为字符串，结尾无换行）：
;    a,b

ycCsv::Encode(ycCsv::Table(list(list(""))) ?finalNewline nil)
; => 编码展示（实际返回为字符串）：
;    ""

ycCsv::Encode(nil)
; *Error* ycCsv::Encode: expects a ycCsv::Table

ycCsv::Encode(ycCsv::Table(list(list("a"))) ?eol "\r")
; *Error* ycCsv::Encode: ?eol must be "\n" or "\r\n"
```

## 引号与空行规则

+ 引号只在一个字段的首字节为 `"` 时生效；引号内 `""` 表示一个 `"`，可包含分隔符、CR、LF。
+ 裸字段中出现 `"`、闭合引号后出现分隔符/行尾以外的字符、引号未闭合，均抛出类型化的 `ycException` 错误并给出行列号。
+ 行尾接受 LF、CRLF、CR；文件末尾换行只作记录终止符。
+ 空行解码为 `list("")`；`?skipEmpty t` 跳过解码后为单空字段的记录（不跳过 `a,,b` 这类多字段空值行）。
+ 编码单个空字段行时默认输出空行；当 `?finalNewline nil` 且该记录是最后一条时输出 `""`，避免与空输出混淆。
+ 空格原样保留，引号前有空格不触发引号解析。

## 表头与缺位

+ `?header t` 时首条记录为表头（`?skipEmpty t` 时为首条解码后不是单个空字段的记录）；只有表头时返回 0 行、`columnCount()` 等于列名数的 Table。
+ `?header list` 时全部记录都是数据；空文本返回仅含表头的 0 行 Table。
+ 列名重复抛出类型化的 `ycException` 错误；空列名允许，但必须唯一。
+ 有表头时，记录字段数超过列名数会抛出类型化的 `ycException` 错误；短行合法，`cell()` / `columnAt()` / `value()` 返回 `ycCodec::Missing`。
+ 无表头时行宽可不等，`columnCount()` 取最长行宽；`value()` 因无列名而抛出类型化的 `ycException` 错误。

## 错误类

错误类继承关系：

```text
ycException::DecodeError
└── ycCsv::DecodeError

ycException::EncodeError
└── ycCsv::EncodeError
```

`ycCsv::DecodeError`（继承 `ycException::DecodeError`）覆盖 CSV/TSV 解码的语法与内容错误；`details` 表携带 `line` 与 `column`（均从 1 起，列按字节计）。

```lisp
ycTry(
    ycCsv::Decode("a,b\n\"c\n")
    ?except(e)
        ycErrorCase(e
            (ycCsv::DecodeError e->details()["line"])
            (t "other")
        )
)
; => 2
```

`ycCsv::EncodeError`（继承 `ycException::EncodeError`）覆盖编码时的行宽不一致等不可表示情况。

```lisp
classp(ycCsv::EncodeError("x") 'ycException::EncodeError)
; => t
```

入参类型错误抛出 `ycException::TypeError`；`?format`、`?delimiter`、`?header` 等调用方式错误抛出 `ycException::ArgumentError`。

## 边界与限制

+ 分隔符必须是单字节；引号固定为 `"`，不支持反斜杠转义或多字符分隔符。
+ 不做类型推断：`"1"`、`"true"` 等仍是字符串；需要数值请自行转换。
+ 不 trim、不排序、不做 Unicode 规范化；字段按字节透传。
+ `?quoteAll t` 只影响输出，解码端仍按标准引号规则读取。
+ 编码不做字段换行归一化；字段内的 CR/LF 原样保留在引号中。

[返回首页](../../../README.md)
