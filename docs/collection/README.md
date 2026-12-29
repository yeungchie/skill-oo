# ycCollection

[返回首页](../../README.md)

Cadence SKILL++ 的集合库：当前提供保持插入顺序的键值字典 `ycCollection::Dict`。

## 概要

+ 键值字典保持插入顺序：`keys` / `values` / `items` 按写入顺序返回；覆盖已有键只更新值，不改变位置。
+ 键与值都可以是任意 SKILL 值；键的比较沿用原生 table 的规则：字符串与符号按内容，列表按结构，整数与浮点数视为不同键。
+ 键存在但值为 `nil` 与键不存在是两种状态：`has` 能区分，`get` 分别返回 `nil` 或抛出 `ycException::KeyError`。
+ 缺键读取默认抛出 `ycException::KeyError`；用 `?default` 指定返回值可改为返回给定值。
+ `get` 的结果是 `Dict` 时可继续 `->get(...)` 链式读取；需要整条路径共用缺键默认值或明确中间类型错误时使用 `getIn`。
+ 删除键后重新写入同一键，会排到顺序链末尾。
+ 键在写入后不应再修改；尤其是列表键，修改内容会改变查表结果。
+ `copy` 返回新的 `Dict`；`toTable` 返回原生 table 拷贝，table 本身不保留顺序。
+ 记法约定：例程中的 `; =>` 表示该表达式的返回值。

## 快速上手

```lisp
; 写入与读取
d = ycCollection::Dict()
d->set("name" "skill-oo")->set("stage" 'alpha)
d->get("name")
; => "skill-oo"
d->has("stage")
; => t

; 插入顺序
d->keys()
; => ("name" "stage")
d->items()
; => (("name" "skill-oo") ("stage" alpha))

; 覆盖已有键不改变位置
d->set("name" "skill-oo2")
d->keys()
; => ("name" "stage")

; 缺键
d->get("missing")
; *Error* ycCollection::Dict->get: key not found: "missing"
d->get("missing" ?default nil)
; => nil

; 嵌套读取
nested = ycCollection::Dict(list(list("server" ycCollection::Dict(list(list("host" "localhost"))))))
nested->getIn(list("server" "host"))
; => "localhost"
nested->getIn(list("server" "tls") ?default "off")
; => "off"

; 导出原生 table 拷贝
tbl = d->toTable()
tablep(tbl)
; => t

; 删除与重新写入
d->delete("name")
; => "skill-oo2"
d->keys()
; => ("stage")
d->set("name" "again")
d->keys()
; => ("stage" "name")
```

## API 参考

### ycCollection::Dict <sub>`function`</sub> <sub>`class`</sub>

```text
ycCollection::Dict(
    [ g_items ]
)
=> ycCollection::Dict
```

**描述**

保持插入顺序的键值字典。`set` 写入或更新键值，`get` 读取，`delete` 删除并返回原值。键存在但值为 `nil` 时仍算存在。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_items | list / table / nil | nil | 可选，初始 `(key value)` 二元列表的列表或原生 table；列表按给定顺序写入，table 按遍历顺序写入；重复键保留首次位置与最后一次值 |

`g_items` 接受 `nil`、由二元列表组成的列表或原生 table；字符串、单个二元列表、一元的或三元的列表均抛出 `ycException::ArgumentError`。table 输入不承诺顺序，需要顺序时请用二元列表。

**返回值**

`ycCollection::Dict` — 新字典实例。

**例程**

```lisp
d = ycCollection::Dict()
; => <ycCollection::Dict size=0>

d = ycCollection::Dict(list(list("a" 1) list("b" 2)))
d->keys()
; => ("a" "b")
d->get("b")
; => 2

src = makeTable("ycTest")
src["b"] = 2
src["a"] = 1
d = ycCollection::Dict(src)
d->get("a")
; => 1
```

**方法**

> 必须使用 `->` 符号调用方法。

#### set <sub>`method`</sub>

```text
d->set(g_key g_value)
=> ycCollection::Dict
```

写入键值。键已存在时只更新值，位置不变；键不存在时追加到顺序链末尾。返回 `self`，支持链式调用。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_key | any | | 键 |
| g_value | any | | 值；`nil` 是合法值 |

```lisp
d = ycCollection::Dict()
d->set("a" 1)->set("b" 2)
d->set("a" 10)
d->keys()
; => ("a" "b")
d->get("a")
; => 10
d->set("c" nil)
d->has("c")
; => t
```

#### get <sub>`method`</sub>

```text
d->get(
    g_key
    [ ?default g_default ]
)
=> any
```

读取键值。键不存在且未指定 `?default` 时抛出 `ycException::KeyError`；指定了则原样返回给定值，字典状态不变。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_key | any | | 键 |
| ?default g_default | any | | 可选，缺键时的返回值；未指定（或传入共享标记 `ycLang::NoneArg`）时抛出 `ycException::KeyError` |

```lisp
d = ycCollection::Dict()
d->set("a" 1)->set("b" nil)
d->get("a")
; => 1
d->get("b")
; => nil
d->get("x" ?default "none")
; => "none"
d->get("x")
; *Error* ycCollection::Dict->get: key not found: "x"
```

#### getIn <sub>`method`</sub>

```text
d->getIn(
    g_keys
    [ ?default g_default ]
)
=> any
```

按路径读取嵌套字典。`g_keys` 是键列表，按顺序从当前字典逐层读取；每层取到的值若还要继续向下读取，必须是 `Dict`。路径为空（`list()` 或 `nil`）时返回当前字典自身。

任一层缺键时，指定了 `?default` 就原样返回给定值，否则抛出 `ycException::KeyError`；中途值不是 `Dict`（包括键存在但值为 `nil`）时抛出 `ycException::TypeError`，即使指定了 `?default` 也不会吞掉该类型错误。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_keys | list | | 键路径列表；元素可以是任意键值，列表键本身需写成内层列表；空列表返回 `self`；不是列表时抛出 `ycException::ArgumentError` |
| ?default g_default | any | | 可选，任一层缺键时的返回值；未指定（或传入共享标记 `ycLang::NoneArg`）时抛出 `ycException::KeyError` |

```lisp
d = ycCollection::Dict(list(
    list("server" ycCollection::Dict(list(
        list("host" "localhost")
        list("nilv" nil)
    )))
    list("flags" ycCollection::Dict(list(list("debug" nil))))
))
d->getIn(list("server" "host"))
; => "localhost"
d->getIn(list("flags" "debug"))
; => nil
d->getIn(list("server" "tls") ?default "off")
; => "off"
d->getIn(list("server" "host" "x"))
; => 抛出 ycException::TypeError（中途值不是 Dict）
d->getIn(list("server" "missing"))
; => 抛出 ycException::KeyError（key not found）
d->getIn("server")
; => 抛出 ycException::ArgumentError（路径不是列表）
```

#### has <sub>`method`</sub>

```text
d->has(g_key)
=> t / nil
```

判断键是否存在。键存在且值为 `nil` 时仍返回 `t`。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_key | any | | 键 |

```lisp
d = ycCollection::Dict()
d->set("a" nil)
d->has("a")
; => t
d->has("b")
; => nil
```

#### delete <sub>`method`</sub>

```text
d->delete(
    g_key
    [ ?default g_default ]
)
=> any
```

删除键并返回原值；剩余键保持相对顺序。键不存在且未指定 `?default` 时抛出 `ycException::KeyError`；指定了则原样返回给定值。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| g_key | any | | 键 |
| ?default g_default | any | | 可选，缺键时的返回值；未指定（或传入共享标记 `ycLang::NoneArg`）时抛出 `ycException::KeyError` |

```lisp
d = ycCollection::Dict()
d->set("a" 1)->set("b" 2)->set("c" 3)
d->delete("b")
; => 2
d->keys()
; => ("a" "c")
d->delete("b" ?default nil)
; => nil
d->delete("b")
; *Error* ycCollection::Dict->delete: key not found: "b"
```

#### keys <sub>`method`</sub>

```text
d->keys()
=> list
```

按插入顺序返回键列表的拷贝。空字典返回 `nil`。

```lisp
d = ycCollection::Dict()
d->set("a" 1)->set("b" 2)
d->keys()
; => ("a" "b")
d->keys() == nil
; => nil
```

#### values <sub>`method`</sub>

```text
d->values()
=> list
```

按插入顺序返回值列表。空字典返回 `nil`；值为 `nil` 的条目保留在对应位置。

```lisp
d = ycCollection::Dict()
d->set("a" 1)->set("b" nil)
d->values()
; => (1 nil)
```

#### items <sub>`method`</sub>

```text
d->items()
=> list
```

按插入顺序返回 `(key value)` 二元列表的列表。空字典返回 `nil`。

```lisp
d = ycCollection::Dict()
d->set("a" 1)->set("b" 2)
d->items()
; => (("a" 1) ("b" 2))
```

#### size <sub>`method`</sub>

```text
d->size()
=> int
```

返回当前键值对数量。

```lisp
d = ycCollection::Dict()
d->size()
; => 0
d->set("a" 1)
d->size()
; => 1
```

#### isEmpty <sub>`method`</sub>

```text
d->isEmpty()
=> t / nil
```

字典为空时返回 `t`，否则返回 `nil`。

```lisp
d = ycCollection::Dict()
d->isEmpty()
; => t
d->set("a" 1)
d->isEmpty()
; => nil
```

#### clear <sub>`method`</sub>

```text
d->clear()
=> ycCollection::Dict
```

移除全部键值对，回到初始状态。返回 `self`，支持链式调用。

```lisp
d = ycCollection::Dict()
d->set("a" 1)->set("b" 2)
d->clear()
; => <ycCollection::Dict size=0>
d->size()
; => 0
```

#### copy <sub>`method`</sub>

```text
d->copy()
=> ycCollection::Dict
```

返回浅拷贝：键、值与插入顺序相同，新旧字典互不影响；嵌套值共享引用。

```lisp
d = ycCollection::Dict()
d->set("a" 1)->set("b" nil)
c = d->copy()
c->set("c" 3)
d->size()
; => 2
c->size()
; => 3
c->has("b")
; => t
```

#### toTable <sub>`method`</sub>

```text
d->toTable(
    [ ?default g_default ]
)
=> table
```

返回与当前键值相同的新 table 拷贝。table 本身不保留插入顺序；键与值均为浅拷贝引用，修改 table 不影响字典，修改字典也不影响 table。

| 参数 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| ?default g_default | any | | 可选，table 缺键时的默认返回值；未指定时按原生 table 的未绑定行为 |

```lisp
d = ycCollection::Dict()
d->set("a" 1)->set("b" nil)
tbl = d->toTable()
tablep(tbl)
; => t
tbl["a"]
; => 1
tbl["b"]
; => nil
tbl["a"] = 99
d->get("a")
; => 1
tbl["missing"]
; => unbound（未指定 ?default）

tbl2 = d->toTable(?default nil)
tbl2["missing"]
; => nil

tbl3 = d->toTable(?default 0)
tbl3["missing"]
; => 0
```

## 键语义

+ 键的比较沿用原生 table 的规则：字符串与符号按内容比较，列表按结构比较，`nil` 可以作为键。
+ 整数键与浮点键是不同键：`1` 与 `1.0` 可以同时存在，互不覆盖。
+ 键在写入后不应再修改。列表键写入后若修改其内容，后续用原内容查表会找不到该键；需要修改键时请先删除旧键再写入新键。
+ 值不参与比较，任意 SKILL 值都可以作为值；`nil` 值与缺键通过存在表区分。

## 复杂度

| 操作 | 复杂度 | 说明 |
| --- | --- | --- |
| `set` / `get` / `has` | O(1) | 原生 table 直接存取 |
| `getIn` | O(深度) | 按键路径逐层查表，每层 O(1) |
| `delete` | O(n) | 重建顺序链，保持剩余键的相对顺序 |
| `keys` / `values` / `items` | O(n) | 按顺序生成新列表 |
| `size` / `isEmpty` | O(1) | 读取计数器 |
| `clear` | O(1) | 换用新的空表与空顺序链 |
| `copy` | O(n) | 按顺序复制全部键值 |
| `toTable` | O(n) | 按顺序复制到新的原生 table |

[返回首页](../../README.md)
