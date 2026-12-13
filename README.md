# skill-oo

基于 Cadence SKILL++ 开发的模块化工具库。

## 安装

在 `.cdsinit` 文件中追加：

```lisp
load("<path-to-dir>/skill-oo/load.il")
```

## 模块

### 文件与进程

+ [ycIO](docs/io/README.md) —— 文件与字符串端口：按行/全文读写、定位与关闭。
+ [ycPathLib](docs/pathlib/README.md) —— POSIX 路径与文件系统操作。
+ [ycSubProcess](docs/subprocess/README.md) —— 子进程启动、交互与输出管理。

### 文本处理

+ [ycRegEx](docs/regex/README.md) —— 正则表达式搜索、匹配与替换。
+ [ycUtf8](docs/utf8/README.md) —— UTF-8 编解码、码点操作与显示宽度。
+ [ycString](docs/string/README.md) —— 字符串操作、链式调整、转义与标识符转换。
+ [ycTextwrap](docs/textwrap/README.md) —— 定宽折行、缩进与截断。

### 编解码

+ [ycCodec](docs/codec/core/README.md) —— 编解码哨兵：`true`、`false`、`null` 与缺键标记。
+ [ycJson](docs/codec/json/README.md) —— JSON、jsonc、jsonl 的解码与编码。
+ [ycYaml](docs/codec/yaml/README.md) —— YAML 1.2 的解码与编码。
+ [ycToml](docs/codec/toml/README.md) —— TOML 1.0 编解码。
+ [ycIni](docs/codec/ini/README.md) —— INI 配置读写。
+ [ycCsv](docs/codec/csv/README.md) —— CSV/TSV 编解码与 Table 模型。

### 数据与存储

+ [ycUnits](docs/units/README.md) —— SI 工程计数与单位解析/格式化。
+ [ycRadix](docs/radix/README.md) —— 任意进制整数解析、格式化与掩码。
+ [ycDateTime](docs/datetime/README.md) —— Unix 时间对象、格式化与偏移。
+ [ycQueue](docs/queue/README.md) —— FIFO/LIFO 队列：任意值存取、空读契约与容量上限。
+ [ycCollection](docs/collection/README.md) —— 集合容器库，当前提供有序键值字典。
+ [ycSQLite](docs/sqlite/README.md) —— SQLite 数据库：连接、查询、执行、事务与 schema。

### 输出与日志

+ [ycTabulate](docs/tabulate/README.md) —— 文本表格渲染。
+ [ycLog](docs/log/README.md) —— 分级日志：级别过滤、控制台输出与文件追加。

### 语言辅助

+ [ycLang](docs/lang/README.md) —— 作用域资源管理：`ycWith` 与对象进入/退出协议。
+ [ycException](docs/exception/README.md) —— 对象化错误、语句级捕获/清理与按类分派。

### 几何

+ [ycGeom](docs/geom/README.md) —— 平面点、线段、直线、矩形、keyhole 多边形、区域布尔运算、零宽度折线 Route 与带宽度描边 Path。

## 教程

教程独立成册，讲原理、算法与完整案例；接口细节以对应模块手册为准。

+ [ycGeom 图形算法教程](docs/geom/tutorial/README.md) —— 平面几何算法：从问题到实现，再用 `ycGeom` 跑通。
+ [ycSQLite 数据库教程](docs/sqlite/tutorial/README.md) —— 从 Excel 表格迁移到 SQLite：建表、关联、汇总、事务与约束。

## License

Copyright (c) 2026 YEUNGCHIE

本仓库以 [MIT License](LICENSE)（MIT）发布。允许自由使用、修改、再分发与商业使用，仅需保留版权声明与许可声明。
