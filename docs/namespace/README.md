# ycNamespace

[返回首页](../../README.md)

Cadence SKILL++ 的命名空间辅助库：命名空间占位与函数/变量存在性断言。

## 概要

+ `Require` 为尚未加载的库建立空壳命名空间，不加载任何代码，使跨库引用在加载前可被解析。
+ 对尚未存在的命名空间只接受内置名单内的名称，名单外名称触发原生错误；已存在的命名空间保持不变。
+ `AssertFunction` 与 `AssertVariable` 在入口处确认符号存在，失败时触发原生错误并显示调用方给出的提示。
+ 本模块在异常库之前加载，自身不依赖 `ycException`。
+ 名称与命名空间参数都接受字符串或符号；命名空间省略时检查全局符号。

## 快速上手

```lisp
; 预建命名空间占位
ycNamespace:::Require("ycIO")
findNamespace("ycIO") != nil
; => t

; 断言全局内置函数存在
ycNamespace:::AssertFunction("car" "car is required")
; => t

; 断言命名空间中的变量存在
ycNamespace:::AssertVariable("_ValidNames" "missing _ValidNames" ?namespace "ycNamespace")
; => t
```

## API 参考

### ycNamespace::Require <sub>`function`</sub>

```text
ycNamespace::Require(
    [ l_names ... ]
)
=> t
```

**描述**

确保给定的命名空间可用。命名空间不存在时，只有属于内置名单的名称才建立空壳命名空间；创建后不加载任何代码，也不会影响当前命名空间。已存在的命名空间保持不变。零个参数不执行任何操作。

内置名单外的名称触发原生错误，因为本模块在 `ycException` 之前加载。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| l_names | str | | 可选，可传多个命名空间名；尚不存在且不在内置名单内的名称触发原生错误 |

**返回值**

`t` — 全部命名空间均已存在或已建立；名单外名称触发原生错误。

**例程**

```lisp
ycNamespace:::Require("ycIO" "ycCollection")
findNamespace("ycIO") != nil
; => t
findNamespace("ycCollection") != nil
; => t
ycNamespace:::Require("ycIO")
; => t
ycNamespace:::Require("ycNoSuchNs")
; *Error* ycNamespace::Require: unknown namespace "ycNoSuchNs"
```

### ycNamespace::AssertFunction <sub>`function`</sub>

```text
ycNamespace::AssertFunction(
    S_name
    t_prompt
    [ ?namespace g_namespace ]
)
=> t
```

**描述**

断言指定函数存在且已绑定为函数。`S_name` 为符号或字符串；省略 `?namespace` 时检查全局符号。名称不存在或符号不是函数时触发原生错误，错误消息使用 `t_prompt`；参数类型不符时同样触发原生错误。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| S_name | sym / str | | 函数名 |
| t_prompt | str | | 断言失败时的错误消息 |
| ?namespace g_namespace | sym / str / nil | nil | 可选，目标命名空间；省略或传 `nil` 时检查全局 |

**返回值**

`t` — 断言通过；失败时触发原生错误。

**例程**

```lisp
ycNamespace:::AssertFunction("car" "car is required")
; => t
ycNamespace:::AssertFunction('Require "missing Require" ?namespace 'ycNamespace)
; => t
ycNamespace:::AssertFunction("Nope" "missing Nope")
; *Error* missing Nope
```

### ycNamespace::AssertVariable <sub>`function`</sub>

```text
ycNamespace::AssertVariable(
    S_name
    t_prompt
    [ ?namespace g_namespace ]
)
=> t
```

**描述**

断言指定变量存在且已绑定。`S_name` 为符号或字符串；省略 `?namespace` 时检查全局符号。名称不存在或符号不是变量时触发原生错误，错误消息使用 `t_prompt`；参数类型不符时同样触发原生错误。

**参数**

| 名称 | 类型 | 默认值 | 说明 |
| --- | --- | --- | --- |
| S_name | sym / str | | 变量名 |
| t_prompt | str | | 断言失败时的错误消息 |
| ?namespace g_namespace | sym / str / nil | nil | 可选，目标命名空间；省略或传 `nil` 时检查全局 |

**返回值**

`t` — 断言通过；失败时触发原生错误。

**例程**

```lisp
ycNamespace:::AssertVariable("_ValidNames" "missing _ValidNames" ?namespace "ycNamespace")
; => t
ycNamespace:::AssertVariable("Nope" "missing Nope")
; *Error* missing Nope
```

[返回首页](../../README.md)
