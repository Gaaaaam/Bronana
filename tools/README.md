# 开发工具

运行 `python tools/validate_project.py` 检查首版 Godot 项目的文件、`res://` 引用、Markdown 链接和核心 PNG 资源。

该脚本不能替代 Godot 编辑器或 headless 运行；引擎解析仍需在安装 Godot 的环境中执行。

使用 powershell -ExecutionPolicy Bypass -File tools/run_project.ps1 启动 Godot 项目。也可以通过 -GodotPath 指定其他 Godot 4.x 可执行文件。

