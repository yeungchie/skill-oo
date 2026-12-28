# skill-oo

基于 Cadence SKILL++ 开发的模块化工具库。

## 安装

### 方法一

从 GitHub 仓库下载：

```sh
git clone https://github.com/yeungchie/skill-oo.git
```

将仓库拉取到本地后，在 `.cdsinit` 中追加：

```lisp
load("<path-to-dir>/skill-oo/load.il")
```

### 方法二

通过 pip 安装：

```sh
python -m pip install skill-oo
python -m skill_oo
```

将输出的一行 `load(...)` 语句追加到 `.cdsinit`。

```sh
python -m skill_oo >> ~/.cdsinit
```

## 文档

模块与教程目录见 [docs/README.md](https://github.com/yeungchie/skill-oo/blob/main/docs/README.md)。

## 更新记录

见 [CHANGELOG.md](CHANGELOG.md)。

## License

Copyright (c) 2026 YEUNGCHIE

本仓库以 [MIT License](https://github.com/yeungchie/skill-oo/blob/main/LICENSE)（MIT）发布。允许自由使用、修改、再分发与商业使用，仅需保留版权声明与许可声明。
