# ycException 测试结果

日期：2026-11-22

命令：

```sh
./bin/skill.sh skill-oo/tests/exception/load.il
```

结果：

```text
PASS: 139 / FAIL: 0
```

覆盖范围：错误类构造与继承、格式串、来源与原因链、`New` 工厂、`Raise` / `raise`、上下文覆盖与自动上下文、原生错误与外来 `throw` 映射、`ycTry` 三种处理器形态与 `?finally` 四路径、嵌套捕获与重抛、`ycErrorCase` 单类/多类/默认分支、`ycExceptionDef` 生成类与构造器、展开期参数校验。
