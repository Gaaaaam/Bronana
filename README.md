# Bronana 果园猎杀

操控香蕉串，用鼠标瞄准连斩，冲刺追击受伤逃跑的猴子，在果园里撑过 35 秒。拾取经验果升级，每升一级可在局末从三件道具中选一件，强化一项属性。

## 启动与操作

用 Godot 4.7.1 打开根目录中的 `project.godot`，按 F5 运行。一轮共 20 局，每局倒计时归零时至少有一根香蕉存活即可通关。

- `WASD` / 方向键移动，按下或按住鼠标左键连斩。
- `Shift` 冲刺，`Space` 分离诱饵，`Q` 放香蕉皮，`E` 回收。
- `Tab` 显示当前角色属性。
- `R` 在失败或完成一轮后重新开局。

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
- [猎杀战斗与限时结算](docs/09_hunt_combat.md)
- [局内经验、属性和道具](docs/10_run_progression.md)
- [主玩法决策记录](docs/decisions/ADR-0006-monkey-hunt.md)
- [项目术语](CONTEXT.md)
- [AI 与协作规范](AGENTS.md)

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
