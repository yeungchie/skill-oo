# ycPretty

[返回首页](../../README.md)

Cadence SKILL++ 的可读文本格式化库：把 SKILL 值输出为有界、可缩进的结构化文本。

## 概要

+ `Format` 返回格式化字符串；`Print` 直接写端口；`Formatter` 提供不可变链式配置。
+ list 输出 `(...)`，table 输出 `{key: value, ...}`；`nil` 输出 `nil`，空 table 输出 `{}`；table 按自身遍历顺序输出。
+ 列表与 table 自行递归生成文本，避免 `%A` 把函数名开头的列表显示成调用形式。
+ 字符串使用引号与转义；选项可限制深度、容器项数、字符串码点数、总文本码点数。
+ 循环引用按对象身份提前结束：祖先容器再次出现或 list 的 `cdr` 链成环时输出占位符，同一容器作为兄弟复用仍正常展开。
+ `?maxLength` 同时作为展开与布局预算：达到上限后停止展开和宽度判断，自引用或高分支结构不会为被截断部分继续遍历。
+ `?width` 指定行宽时按显示列宽换行，`?indent` 指定每层缩进单位。
+ 记法约定：例程注释中 `; =>` 标记返回值；错误例写 `; *Error*` 标记错误消息。

## 快速上手

```lisp
; 单行格式化
ycPretty::Format(list(1 2 list(3 4)))
; => 格式化展示（实际返回为字符串）：
;    (1 2 (3 4))

; table 输出为映射形式
tbl = makeTable("demo" nil)
tbl['a] = 1
ycPretty::Format(tbl)
; => 格式化展示（实际返回为字符串）：
;    {a: 1}

; 按宽度换行与缩进
ycPretty::Format(list(1 2 3) ?width 5)
; => 格式化展示（实际返回为字符串）：
;    (
;      1
;      2
;      3
;    )

; 链式配置并写出
w = ycIO::ToString()
ycPretty::Formatter(list(1 2 3))->maxItems(2)->print(?port w ?newline t)
w->close()
w->text()
; => "(1 2 ...)\n"
```

## API 参考

### ycPretty::Format <sub>`function`</sub>

```text
ycPretty::Format(
    g_value
    [ ?maxDepth n_maxDepth ]
    [ ?maxItems n_maxItems ]
    [ ?maxString n_maxString ]
    [ ?maxLength n_maxLength ]
    [ ?width n_width ]
    [ ?indent t_indent ]
    [ ?placeholder t_placeholder ]
)
=> str
```

**描述**

把任意 SKILL 值格式化为可读文本。非容器标量使用 `%A`；list 与 table 由本库递归生成字面量形式，字符串按 UTF-8 码点截断，超出预算的部分以占位符标记。`?width` 为 `nil` 时始终单行；指定宽度后按显示列宽决定容器是否换行，每层缩进追加一个 `?indent`，结束分隔符对齐当前层缩进。`?maxLength` 同时约束展开与宽度判断；被截断的结果按预算内可见前缀布局。递归受 `?maxDepth` 限制；table 条目按自身遍历顺序输出，`?maxItems` 截断遵循同一顺序。循环引用按对象身份检测：祖先容器再次出现或 list 的 `cdr` 链成环时立即以占位符结束该分支，同一容器作为兄弟复用仍完整展开。数值越界或文本取值非法时抛出 `ycException::ArgumentError` 或 `ycException::RangeError`，实参类型不符由参数检查拒绝。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_value | any |  | 待格式化值 |
| ?maxDepth n_maxDepth | int | `6` | 容器最大展开深度；非负整数 |
| ?maxItems n_maxItems | int | `32` | 每个容器最多显示的项数；正整数 |
| ?maxString n_maxString | int | `160` | 字符串最多保留的码点数；正整数 |
| ?maxLength n_maxLength | int | `4096` | 返回文本最多码点数（占位符计入上限）；正整数 |
| ?width n_width | int / nil | `nil` | 行宽；`nil` 不换行，正整数按显示列宽换行 |
| ?indent t_indent | str | `"  "` | 每层缩进单位；不得包含换行 |
| ?placeholder t_placeholder | str | `"..."` | 截断占位符；非空且不得包含换行 |

**返回值**

`str` — 格式化文本；选项取值非法时抛出异常。

**例程**

```lisp
ycPretty::Format(list('getVersion))
; => 格式化展示（实际返回为字符串）：
;    (getVersion)

ycPretty::Format(list(1 2 3 4 5) ?maxItems 3)
; => 格式化展示（实际返回为字符串）：
;    (1 2 3 ...)

ycPretty::Format("abcdef" ?maxString 3)
; => 格式化展示（实际返回为字符串）：
;    "abc..."

ycPretty::Format(list(1 list(2 3) 4) ?width 6)
; => 格式化展示（实际返回为字符串）：
;    (
;      1
;      (
;        2
;        3
;      )
;      4
;    )

ycPretty::Format(1 ?width 0)
; *Error* ycPretty::Format: ?width must be nil or a positive integer (0)
```

### ycPretty::Print <sub>`function`</sub>

```text
ycPretty::Print(
    g_value
    [ ?port g_port ]
    [ ?newline g_newline ]
    [ ?maxDepth n_maxDepth ]
    [ ?maxItems n_maxItems ]
    [ ?maxString n_maxString ]
    [ ?maxLength n_maxLength ]
    [ ?width n_width ]
    [ ?indent t_indent ]
    [ ?placeholder t_placeholder ]
)
=> t
```

**描述**

按 `Format` 的规则生成文本并写入端口。`?port` 省略或为 `nil` 时写 `poport`；可传原生输出端口、`ycIO::Port` 或 `ycIO::StringPort`。`?newline` 非 `nil` 时在文本末尾追加换行。其余选项语义与 `Format` 相同。选项或端口非法时抛出异常；原生端口写入失败抛出 `ycException::WriteError`，包装端口沿用 `ycIO` 自身错误。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_value | any |  | 待格式化值 |
| ?port g_port | port / `ycIO::Port` / `ycIO::StringPort` / nil | `nil` | 输出端口；`nil` 写 `poport` |
| ?newline g_newline | t / nil | `nil` | 非 `nil` 时末尾追加换行 |
| ?maxDepth n_maxDepth | int | `6` | 同 `Format` |
| ?maxItems n_maxItems | int | `32` | 同 `Format` |
| ?maxString n_maxString | int | `160` | 同 `Format` |
| ?maxLength n_maxLength | int | `4096` | 同 `Format` |
| ?width n_width | int / nil | `nil` | 同 `Format` |
| ?indent t_indent | str | `"  "` | 同 `Format` |
| ?placeholder t_placeholder | str | `"..."` | 同 `Format` |

**返回值**

`t` — 写入成功。

**例程**

```lisp
w = ycIO::ToString()
ycPretty::Print(list(1 2) ?port w ?newline t)
; => t
w->close()
w->text()
; => "(1 2)\n"

w = ycIO::ToString()
ycPretty::Print(list(1 2 3 4) ?maxItems 2 ?port w)
w->close()
w->text()
; => "(1 2 ...)"

ycPretty::Print(1 ?port 123)
; *Error* ycPretty::Print: ?port must be an output port, got 123
```

### ycPretty::Formatter <sub>`function`</sub> <sub>`class`</sub>

```text
ycPretty::Formatter(
    g_value
    [ ?maxDepth n_maxDepth ]
    [ ?maxItems n_maxItems ]
    [ ?maxString n_maxString ]
    [ ?maxLength n_maxLength ]
    [ ?width n_width ]
    [ ?indent t_indent ]
    [ ?placeholder t_placeholder ]
)
=> ycPretty::Formatter
```

**描述**

构造持有值与布局选项的格式化器。配置方法返回新的 `Formatter`，原对象不变；末端用 `str()` 取字符串，或用 `print()` 写到端口。构造选项语义与 `Format` 相同；取值非法时抛出 `ycException::ArgumentError` 或 `ycException::RangeError`，实参类型不符由参数检查拒绝。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_value | any |  | 待格式化值 |
| ?maxDepth n_maxDepth | int | `6` | 最大展开深度 |
| ?maxItems n_maxItems | int | `32` | 每容器最多显示项数 |
| ?maxString n_maxString | int | `160` | 字符串最多保留码点数 |
| ?maxLength n_maxLength | int | `4096` | 返回文本最多码点数 |
| ?width n_width | int / nil | `nil` | 行宽 |
| ?indent t_indent | str | `"  "` | 每层缩进单位 |
| ?placeholder t_placeholder | str | `"..."` | 截断占位符 |

**返回值**

`ycPretty::Formatter` — 新格式化器。

**例程**

```lisp
f = ycPretty::Formatter(list(1 2 3))
f->str()
; => 格式化展示（实际返回为字符串）：
;    (1 2 3)

f2 = f->maxItems(2)
f2->str()
; => 格式化展示（实际返回为字符串）：
;    (1 2 ...)

f->str()
; => 格式化展示（实际返回为字符串）：
;    (1 2 3)

f->width(5)->indent("  ")->str()
; => 格式化展示（实际返回为字符串）：
;    (
;      1
;      2
;      3
;    )
```

**方法**

> 必须使用 `->` 符号调用方法。

#### 输出

##### str <sub>`method`</sub>

```text
f->str()
=> str
```

**描述**

按当前选项把值格式化为字符串。

**参数**

无。

**返回值**

`str` — 格式化文本。

**例程**

```lisp
ycPretty::Formatter(list(1 2))->str()
; => 格式化展示（实际返回为字符串）：
;    (1 2)
```

##### print <sub>`method`</sub>

```text
f->print(
    [ ?port g_port ]
    [ ?newline g_newline ]
)
=> t
```

**描述**

按当前选项把值格式化并写入端口；`?port`、`?newline` 语义与 `ycPretty::Print` 相同。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?port g_port | port / `ycIO::Port` / `ycIO::StringPort` / nil | `nil` | 输出端口；`nil` 写 `poport` |
| ?newline g_newline | t / nil | `nil` | 非 `nil` 时末尾追加换行 |

**返回值**

`t` — 写入成功。

**例程**

```lisp
w = ycIO::ToString()
ycPretty::Formatter(1)->print(?port w ?newline t)
; => t
w->close()
w->text()
; => "1\n"
```

#### 配置

##### width <sub>`method`</sub>

```text
f->width(n_width)
=> ycPretty::Formatter
```

**描述**

设置行宽并返回新的 `Formatter`；`nil` 表示不换行。非法值抛出 `ycException::RangeError`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| n_width | int / nil |  | 行宽；`nil` 不换行 |

**返回值**

`ycPretty::Formatter` — 新实例。

**例程**

```lisp
ycPretty::Formatter(list(1 2))->width(4)->str()
; => 格式化展示（实际返回为字符串）：
;    (
;      1
;      2
;    )

ycPretty::Formatter(list(1 2))->width(5)->width(nil)->str()
; => 格式化展示（实际返回为字符串）：
;    (1 2)
```

##### indent <sub>`method`</sub>

```text
f->indent(t_indent)
=> ycPretty::Formatter
```

**描述**

设置每层缩进单位并返回新的 `Formatter`；不得包含换行，非法值抛出 `ycException::ArgumentError`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| t_indent | str |  | 每层缩进单位 |

**返回值**

`ycPretty::Formatter` — 新实例。

**例程**

```lisp
ycPretty::Formatter(list(1 2))->width(4)->indent("    ")->str()
; => 格式化展示（实际返回为字符串）：
;    (
;        1
;        2
;    )
```

##### maxDepth <sub>`method`</sub>

```text
f->maxDepth(n_maxDepth)
=> ycPretty::Formatter
```

**描述**

设置最大展开深度并返回新的 `Formatter`；非法值抛出 `ycException::RangeError`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| n_maxDepth | int |  | 非负整数 |

**返回值**

`ycPretty::Formatter` — 新实例。

**例程**

```lisp
ycPretty::Formatter(list(1 list(2 list(3))))->maxDepth(2)->str()
; => 格式化展示（实际返回为字符串）：
;    (1 (2 ...))
```

##### maxItems <sub>`method`</sub>

```text
f->maxItems(n_maxItems)
=> ycPretty::Formatter
```

**描述**

设置每个容器最多显示的项数并返回新的 `Formatter`；非法值抛出 `ycException::RangeError`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| n_maxItems | int |  | 正整数 |

**返回值**

`ycPretty::Formatter` — 新实例。

**例程**

```lisp
ycPretty::Formatter(list(1 2 3))->maxItems(2)->str()
; => 格式化展示（实际返回为字符串）：
;    (1 2 ...)
```

##### maxString <sub>`method`</sub>

```text
f->maxString(n_maxString)
=> ycPretty::Formatter
```

**描述**

设置字符串最多保留的码点数并返回新的 `Formatter`；非法值抛出 `ycException::RangeError`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| n_maxString | int |  | 正整数 |

**返回值**

`ycPretty::Formatter` — 新实例。

**例程**

```lisp
ycPretty::Formatter("abcdef")->maxString(3)->str()
; => 格式化展示（实际返回为字符串）：
;    "abc..."
```

##### maxLength <sub>`method`</sub>

```text
f->maxLength(n_maxLength)
=> ycPretty::Formatter
```

**描述**

设置返回文本最多码点数并返回新的 `Formatter`；非法值抛出 `ycException::RangeError`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| n_maxLength | int |  | 正整数 |

**返回值**

`ycPretty::Formatter` — 新实例。

**例程**

```lisp
ycPretty::Formatter(list(1 2 3))->maxLength(4)->str()
; => 格式化展示（实际返回为字符串）：
;    (...
```

##### placeholder <sub>`method`</sub>

```text
f->placeholder(t_placeholder)
=> ycPretty::Formatter
```

**描述**

设置截断占位符并返回新的 `Formatter`；必须为非空单行字符串，非法值抛出 `ycException::ArgumentError`。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| t_placeholder | str |  | 非空单行字符串 |

**返回值**

`ycPretty::Formatter` — 新实例。

**例程**

```lisp
ycPretty::Formatter(list(1 2 3))->maxItems(1)->placeholder("~")->str()
; => 格式化展示（实际返回为字符串）：
;    (1 ~)
```

## 格式化效果示例

以下展示各类 SKILL 值经 `ycPretty::Format` 得到的格式化文本（实际返回类型均为字符串）。

### nil 与标量

```lisp
ycPretty::Format(nil)
ycPretty::Format(t)
ycPretty::Format(42)
ycPretty::Format(3.14)
ycPretty::Format('getVersion)
ycPretty::Format("hello")
ycPretty::Format(strcat("a" intToChar(10) "b"))
```

依次输出的格式化文本：

```text
nil
t
42
3.14
getVersion
"hello"
"a\nb"
```

### list

```lisp
ycPretty::Format(list(1 2 3))
ycPretty::Format(list('getVersion))
ycPretty::Format(list(1 nil list(2 3)))
ycPretty::Format(list('plus 1 2))
```

依次输出的格式化文本：

```text
(1 2 3)
(getVersion)
(1 nil (2 3))
(plus 1 2)
```

### table

```lisp
emptyTbl = makeTable("demoEmpty" nil)
ycPretty::Format(emptyTbl)

symbolTbl = makeTable("demoSymbol" nil)
symbolTbl['a] = 1
ycPretty::Format(symbolTbl)

stringTbl = makeTable("demoString" nil)
stringTbl["a"] = 1
ycPretty::Format(stringTbl)

listTbl = makeTable("demoList" nil)
listTbl['a] = list(1 2)
ycPretty::Format(listTbl)
```

依次输出的格式化文本：

```text
{}
{a: 1}
{"a": 1}
{a: (1 2)}
```

### 其他对象

非 list/table 对象按 `%A`（即其 `printself`）输出：

```lisp
ycPretty::Format(ycString::String("abc"))
ycPretty::Format(ycDateTime::DateTime(0))
```

依次输出的格式化文本：

```text
ycString::String("abc")
ycDateTime::DateTime(0)
```

### 多行布局

```lisp
ycPretty::Format(list(1 list(2 3) 4) ?width 6)

listTbl = makeTable("demoList" nil)
listTbl['a] = list(1 2)
ycPretty::Format(listTbl ?width 8)

ycPretty::Format(list(1 2) ?width 4 ?indent "    ")
```

依次输出的格式化文本：

```text
(
  1
  (
    2
    3
  )
  4
)
```

```text
{
  a: (
    1
    2
  )
}
```

```text
(
    1
    2
)
```

### 截断与占位符

```lisp
ycPretty::Format(list(1 2 3 4 5) ?maxItems 3)
ycPretty::Format(list(1 list(2 list(3))) ?maxDepth 2)
ycPretty::Format("abcdef" ?maxString 3)
ycPretty::Format(list(1 2 3) ?maxLength 5)
ycPretty::Format(list(1 2 3) ?maxItems 1 ?placeholder "~")
```

依次输出的格式化文本：

```text
(1 2 3 ...)
(1 (2 ...))
"abc..."
(1...
(1 ~)
```

[返回首页](../../README.md)
