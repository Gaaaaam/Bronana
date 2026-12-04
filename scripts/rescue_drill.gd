extends "res://scripts/main.gd"

var exercise := 1

func _ready() -> void:
    super()
    select_exercise(1)

## Resets the exercise only; actors use the same interaction code as the main arena.
func select_exercise(number: int) -> void:
    exercise = number
    _clear_enemies()
    for node in detached_bananas + peels:
        node.queue_free()
    detached_bananas.clear()
    peels.clear()
    attached_count = capacity
    stranded = false
    reward_screen = false
    reward_overlay.hide()
    reward_title.hide()
    reward_subtitle.hide()
    for button in reward_buttons:
        button.queue_free()
    reward_buttons.clear()
    game_over = false
    time_left = STAGE_TIME
    peel_charges = 4
    peel_cooldown = 0.0
    goal_progress = 0
    spawn_clock = INF
    player.position = Vector2(550, 330)
    if number == 1:
        _actor("monkey", Vector2(500, 330))
        _actor("monkey", Vector2(605, 330))
    elif number == 2:
        player.position = Vector2(790, 325)
        _detach_banana()
        detached_bananas[0].position = Vector2(660, 355)
        _actor("monkey", Vector2(692, 355))
    elif number == 3:
        _actor("gorilla", Vector2(625, 330))
        enemies.back().cooldown = 2.5
        _actor("monkey", Vector2(500, 330))
    elif number == 4:
        _actor("gorilla", Vector2(690, 330))
    else:
        player.position = Vector2(705, 395)
        _detach_banana()
        detached_bananas[0].position = Vector2(580, 395)
        _actor("monkey", Vector2(580, 395))
        _actor("gorilla", Vector2(492, 395))
    hint_label.text = "1 开路   2 救蕉   3 侧甩   4 骗扑或拦停   5 抱蕉让路   R 重试   WASD / Q / E"
    _show_toast(["引两只猴相向，放皮后横移", "小猴要抱走香蕉，抢先到树篮前铺皮", "引小猴踩皮撞猩猩，观察谁被甩开", "听吼后横移；重试时在扑击路线上放皮", "看抱蕉猴侧跳；它仍会跑向原来的树篮"][number - 1])
    _update_hud()

func _actor(kind: String, point: Vector2) -> void:
    _spawn_enemy(kind)
    enemies.back().position = point

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode >= KEY_1 and event.keycode <= KEY_5:
            select_exercise(event.keycode - KEY_1 + 1)
            return
        if event.keycode == KEY_R:
            select_exercise(exercise)
            return
    super(event)
