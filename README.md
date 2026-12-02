# Bronana（香蕉兄弟）

Bronana 是一款面向 PC 的俯视角实时生存 RogueLite。玩家操控一串香蕉，在猴群和猩猩的追逐下存活，通过分离香蕉、铺设香蕉皮、诱导滑行和利用场景来间接消灭敌人，同时尽量保护香蕉数量。

首版美术设计与核心资产已经完成，首个 Godot 垂直切片正在开发。

## 当前设计重点

- 香蕉数量是核心生存资源；
- 挂载上限决定香蕉串最多能容纳多少根香蕉；
- 分离立即腾出空位；靠近想带走的香蕉按 E 回收，满载时其余香蕉留在场上。被吃掉的个体不会自动恢复；
- 分离出来的香蕉不会自动回归，会继续留在场景中并承担风险；
- 每局有生存时间和主动目标；
- 一轮包含 20 局，局内构筑和长期成长共同推进游戏。

## 文档入口

- [项目总览](docs/00_project_overview.md)
- [核心玩法](docs/01_core_gameplay.md)
- [系统与内容设计](docs/02_systems_and_content.md)
- [开发前置条件](docs/03_development_prerequisites.md)
- [开发路线图](docs/04_roadmap.md)
- [待决策事项](docs/05_open_questions.md)
- [首版美术设计规范](docs/06_art_direction.md)
- [垂直切片说明](docs/07_vertical_slice_implementation.md)
- [首版试玩检查表](docs/08_playtest_checklist.md)
- [核心身份决策记录](docs/decisions/ADR-0001-core-identity.md)
- [AI 与协作规范](AGENTS.md)

## 运行首个垂直切片

使用 Godot 4.x 打开仓库根目录中的 `project.godot`，然后运行主场景或按 F6/F5。当前切片的操作和规则见 [垂直切片说明](docs/07_vertical_slice_implementation.md)。

## 目录约定

```text
Bronana/
├── AGENTS.md
├── README.md
├── project.godot              # Godot 项目配置
├── docs/                      # 设计、决策和开发文档
├── assets/                    # 美术、音频和数据源文件
├── scenes/                    # Godot 场景
├── scripts/                   # GDScript 代码
├── resources/                 # Godot Resource 和可复用配置
├── tests/                     # 自动化或手动验证内容
└── tools/                     # 导入、检查和开发辅助工具
```

## 开发原则

先验证“逃跑、分离、回收、牺牲”是否好玩，再扩展 20 局、更多品种和大量敌人。任何新系统都应说明它如何服务于核心玩法。











