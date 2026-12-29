# ycException 测试结果

日期：2026-12-29

- 命令：`load("skill-oo/tests/exception/load.il")`
- 结果：`PASS: 225 / FAIL: 0`

覆盖范围：错误类构造与继承（`ArgumentError` / `StateError` / `RangeError` / `ParseError` / `DecodeError` / `EncodeError` / `DependencyError` / `NotSupportedError` / `InternalError` 层次）、格式串、来源与原因链、`details` 结构化数据与换上下文重抛保留、`toSkill(?includeDetails t)`、`New` 工厂、`Raise` / `raise`、`warn` 原生警告队列、`print` 的 `poport` / 原生端口 / 文件端口 / `ycIO` 包装端口输出、`LastRaised` 最近抛出查询、上下文覆盖与自动上下文、原生错误与外来 `throw` 映射、`ycTry` 三种处理器形态与 `?finally` 四路径、嵌套捕获/重抛与局部 `_TryDepth` 恢复、`ycErrorCase` 单类/多类/默认分支、`ycExceptionDef` 生成类/构造器/父类校验与命名空间接入、展开期参数校验、顶层错误描述、长消息预览与 UTF-8 边界、原生错误信息缺失兜底、`errset` 吞错边界与标记对象。
