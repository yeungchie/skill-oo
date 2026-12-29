# skill-oo 文档

[返回首页](../README.md)

## 模块

### 文件与进程

+ [ycIO](io/README.md) —— 文件与字符串端口：按行/全文读写、定位与关闭。
+ [ycPathLib](pathlib/README.md) —— POSIX 路径与文件系统操作。
+ [ycSubProcess](subprocess/README.md) —— 子进程启动、交互与输出管理。

### 文本处理

+ [ycRegEx](regex/README.md) —— 正则表达式搜索、匹配与替换。
+ [ycUtf8](utf8/README.md) —— UTF-8 编解码、码点操作与显示宽度。
+ [ycString](string/README.md) —— 字符串操作、链式调整、转义与标识符转换。
+ [ycTextwrap](textwrap/README.md) —— 定宽折行、缩进与截断。
+ [ycPretty](pretty/README.md) —— SKILL 值的可读格式化：字面量列表、映射 table 与多行缩进文本。

### 编解码

+ [ycCodec](codec/core/README.md) —— 编解码哨兵：`true`、`false`、`null` 与缺键标记。
+ [ycJson](codec/json/README.md) —— JSON、jsonc、jsonl 的解码与编码。
+ [ycYaml](codec/yaml/README.md) —— YAML 1.2 的解码与编码。
+ [ycToml](codec/toml/README.md) —— TOML 1.0 编解码。
+ [ycIni](codec/ini/README.md) —— INI 配置读写。
+ [ycCsv](codec/csv/README.md) —— CSV/TSV 编解码与 Table 模型。

### 数据与存储

+ [ycUnits](units/README.md) —— SI 工程计数与单位解析/格式化。
+ [ycRadix](radix/README.md) —— 任意进制整数解析、格式化与掩码。
+ [ycDateTime](datetime/README.md) —— Unix 时间对象、格式化与偏移。
+ [ycQueue](queue/README.md) —— FIFO/LIFO 队列：任意值存取、空读契约与容量上限。
+ [ycCollection](collection/README.md) —— 集合容器库，当前提供有序键值字典。
+ [ycSQLite](sqlite/README.md) —— SQLite 数据库：连接、查询、执行、事务与 schema。

### 输出与日志

+ [ycTabulate](tabulate/README.md) —— 文本表格渲染。
+ [ycLog](log/README.md) —— 分级日志：级别过滤、控制台输出与文件追加。

### 语言辅助

+ [ycNamespace](namespace/README.md) —— 命名空间占位与函数/变量存在性断言。
+ [ycLang](lang/README.md) —— 作用域资源管理：`ycWith` 与对象进入/退出协议。
+ [ycException](exception/README.md) —— 对象化错误、语句级捕获/清理与按类分派。

### 几何

+ [ycGeom](geom/README.md) —— 平面点、线段、直线、矩形、keyhole 多边形、区域布尔运算、零宽度折线 Route 与带宽度描边 Path。

## 教程

教程独立成册，讲原理、算法与完整案例；接口细节以对应模块手册为准。

+ [ycGeom 图形算法教程](geom/tutorial/README.md) —— 平面几何算法：从问题到实现，再用 `ycGeom` 跑通。
+ [ycSQLite 数据库教程](sqlite/tutorial/README.md) —— 从 Excel 表格迁移到 SQLite：建表、关联、汇总、事务与约束。
