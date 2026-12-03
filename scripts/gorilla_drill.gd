extends "res://scripts/main.gd"

## Starts a repeatable upper-right charge without waiting for a stage-four spawn.
func _ready() -> void:
    super()
    starter_screen = false
    arsenal_menu.hide()
    spawn_clock = INF
    _spawn_enemy("gorilla")
    var elite := enemies.back() as Gorilla
    elite.position = player.position + Vector2(-150, 100)
    var forward := elite.position.direction_to(player.position)
    for offset: Vector2 in [Vector2(38, 20), Vector2(66, -30), Vector2(100, 34), Vector2(76, -103)]:
        _spawn_enemy()
        enemies.back().position = elite.position + forward * offset.x + forward.orthogonal() * offset.y
    _update_hud()
    _show_toast("斜冲试玩：观察猴群让路，听到吼声后横移；R 重试")

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
        get_tree().reload_current_scene()
        return
    super(event)
