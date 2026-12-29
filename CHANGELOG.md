# 更新日志

本文件记录 skill-oo 的版本变更。版本号遵循语义化版本，Python 包版本由
`src/skill_oo/__init__.py` 的 `__version__` 提供。尚未发布的改动记录在
`[Unreleased]` 下，发版时再移入具体版本小节并补上发布日期。

## [Unreleased]

### 新增

- 新增 `ycPretty` 模块：`Format`、`Print` 与不可变链式 `Formatter`，支持 list/table 字面量、映射形式、预算截断与 `?width`/`?indent` 多行布局（`?indent` 与 `Formatter->indent` 使用每层缩进空格数，默认 2）；`?maxLength` 同时作为展开与布局预算，自引用或高分支结构达到上限后提前停止展开与宽度判定；祖先容器环与 list 的 `cdr` 脊环按对象身份提前输出占位符，同一容器在兄弟位置重复仍正常展开。
- `ycCollection::Dict` 新增 `getIn` 路径读取方法：按 `g_keys` 键列表逐层读取嵌套字典，整条路径共用 `?default`；中途缺键按 `?default` 处理，中途值不是 `Dict` 时抛出 `ycException::TypeError`。
- `ycException::Error` 新增 `warn` 与 `print` 方法：`warn` 使用原生 `warn` 队列输出错误描述；`print` 把错误描述写入 `poport`、原生输出端口（含 `errport`、`woport`、文件端口）或 `ycIO` 包装端口，末尾追加换行，两者返回 `self`。

### 变更

- 顶层错误显示省略 `ycException` 命名空间错误类的 `ycException::` 前缀，例如显示为 `*Error* IOError @上下文 | 消息`；其他命名空间的错误类保留完整类名。
- 优化 `ycJson` 编解码性能：减少数字与 JSONL 路径上的重复扫描/正则编译，使用输出片段缓冲避免嵌套编码重复拼接；修正 JSON 文档中的返回值展示、错误契约与边界描述，并修复 `ycJson::Decode("-")` 泄漏原生参数异常的问题。

## 0.1.0 - 2026-12-25

### 新增

- 首次发布 skill-oo：模块化 SKILL++ 工具库与 Python 包入口。
