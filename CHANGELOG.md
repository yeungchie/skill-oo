# 更新日志

本文件记录 skill-oo 的版本变更。版本号遵循语义化版本，Python 包版本由
`src/skill_oo/__init__.py` 的 `__version__` 提供。

## 0.2.0 - 2026-12-28

### 新增

- 新增 `ycPretty` 模块：`Format`、`Print` 与不可变链式 `Formatter`，支持 list/table 字面量、映射形式、预算截断与 `?width`/`?indent` 多行布局（`?indent` 与 `Formatter->indent` 使用每层缩进空格数，默认 2）；`?maxLength` 同时作为展开与布局预算，自引用或高分支结构达到上限后提前停止展开与宽度判定；祖先容器环与 list 的 `cdr` 脊环按对象身份提前输出占位符，同一容器在兄弟位置重复仍正常展开。

## 0.1.0 - 2026-12-25

### 新增

- 首次发布 skill-oo：模块化 SKILL++ 工具库与 Python 包入口。
