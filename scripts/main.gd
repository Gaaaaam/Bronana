extends Node2D

const Enemy = preload("res://scripts/entities/enemy.gd")
const ChaserMonkey = preload("res://scripts/entities/chaser_monkey.gd")
const DetachedBanana = preload("res://scripts/entities/detached_banana.gd")
const Peel = preload("res://scripts/entities/peel.gd")
const BananaBunch = preload("res://scripts/entities/banana_bunch.gd")

const MONKEY_FRONT_SHEET: Texture2D = preload("res://assets/art/enemies/monkey_chaser_actions_front_v2.png")
const Gorilla := preload("res://scripts/entities/gorilla.gd")
const Bowling := preload("res://scripts/systems/bowling.gd")
const STUMP := preload("res://assets/art/environments/feeding_stump_v1.png")
const FEEDING_POINTS := [Vector2(192, 190), Vector2(960, 465)]
var previous_positions := {}
const PEEL_TEXTURE: Texture2D = preload("res://assets/art/effects/banana_peel_trap_v1.png")
const ARENA_TEXTURE: Texture2D = preload("res://assets/art/environments/orchard_arena_concept_v1.png")

const ARENA_SIZE := Vector2(1152.0, 648.0)
const ARENA_BOUNDS := Rect2(92.0, 74.0, 968.0, 500.0)
const ROUND_LENGTH := 20
const STAGE_TIME := 35.0
const GORILLA_CONTACT_DISTANCE := 22.0

var player: BananaBunch
var enemies: Array[Node2D] = []
var detached_bananas: Array[Node2D] = []
var peels: Array[Node2D] = []

var current_stage: int = 1
var time_left: float = STAGE_TIME
var spawn_clock: float = 0.0
var attached_count: int = 10:
    set(value):
        attached_count = value
        if player:
            player.set_mounts(attached_count, capacity)
var capacity: int = 10:
    set(value):
        capacity = value
        if player:
            player.set_mounts(attached_count, capacity)
var empty_slots: int:
    get:
        return capacity - attached_count
var peel_charges: int = 3
var peel_cooldown: float = 0.0
var speed_bonus: float = 0.0
var target_goal: int = 3
var goal_progress: int = 0
var goal_completed: bool = false
var stranded: bool = false
var game_over: bool = false
var reward_screen: bool = false
var round_complete: bool = false
var resource_error_reported: bool = false

var hud: CanvasLayer
var banana_label: Label
var mount_label: Label
var timer_label: Label
var stage_label: Label
var goal_label: Label
var hint_label: Label
var toast_label: Label
var reward_overlay: ColorRect
var reward_title: Label
var reward_subtitle: Label
var reward_buttons: Array[Button] = []

func _ready() -> void:
    randomize()
    _create_arena()
    _create_player()
    _create_ui()
    _begin_stage()

func _process(delta: float) -> void:
    if game_over or reward_screen or round_complete:
        return
    _update_player(delta)
    _update_world(delta)
    _resolve_interactions()
    _cleanup_entities()
    _validate_resource_state()
    time_left -= delta
    spawn_clock -= delta
    peel_cooldown = maxf(0.0, peel_cooldown - delta)
    if spawn_clock <= 0.0:
        _spawn_enemy()
        spawn_clock = maxf(0.75, 2.25 - current_stage * 0.06)
    _update_hud()
    if time_left <= 0.0:
        _finish_stage()

func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey) or not event.pressed or event.echo:
        return
    if event.keycode == KEY_SPACE:
        _detach_banana()
    elif event.keycode == KEY_Q:
        _place_peel()
    elif event.keycode == KEY_E:
        _recall_nearest_banana()
    elif event.keycode == KEY_R and (game_over or round_complete):
        get_tree().reload_current_scene()

func _create_arena() -> void:
    var background := Sprite2D.new()
    background.texture = ARENA_TEXTURE
    background.position = ARENA_SIZE * 0.5
    background.scale = Vector2(0.689, 0.688)
    background.z_index = -20
    add_child(background)
    for point: Vector2 in FEEDING_POINTS:
        var stump := Sprite2D.new()
        stump.texture = STUMP
        stump.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
        stump.scale = Vector2.ONE * (78.0 / STUMP.get_height())
        stump.position = point - Vector2(0, 29)
        stump.z_index = -2
        add_child(stump)

func _create_player() -> void:
    player = BananaBunch.new()
    player.name = "BananaBunch"
    player.position = ARENA_SIZE * 0.5
    player.z_index = 5
    player.set_mounts(attached_count, capacity)
    add_child(player)

func _create_ui() -> void:
    hud = CanvasLayer.new()
    hud.name = "HUD"
    add_child(hud)

    var top_strip := ColorRect.new()
    top_strip.color = Color(0.22, 0.08, 0.03, 0.82)
    top_strip.position = Vector2(0, 0)
    top_strip.size = Vector2(1152, 62)
    hud.add_child(top_strip)

    var title := _make_label("BRONANA  ·  香蕉兄弟", Vector2(24, 12), 24, Color("#FFF1C4"))
    hud.add_child(title)
    banana_label = _make_label("", Vector2(290, 14), 20, Color("#FFE66A"))
    hud.add_child(banana_label)
    mount_label = _make_label("", Vector2(444, 1), 14, Color("#FFF1C4"))
    mount_label.add_theme_constant_override("line_spacing", 0)
    hud.add_child(mount_label)
    timer_label = _make_label("00:35", Vector2(548, 13), 24, Color("#FFF1C4"))
    hud.add_child(timer_label)
    stage_label = _make_label("第 1 / 20 局", Vector2(870, 15), 20, Color("#FFF1C4"))
    hud.add_child(stage_label)

    var goal_panel := ColorRect.new()
    goal_panel.color = Color(0.18, 0.10, 0.05, 0.78)
    goal_panel.position = Vector2(20, 78)
    goal_panel.size = Vector2(300, 70)
    hud.add_child(goal_panel)
    goal_label = _make_label("主动目标", Vector2(34, 88), 17, Color("#FFE66A"))
    hud.add_child(goal_label)

    hint_label = _make_label("WASD / 方向键 移动   SPACE 分离   Q 香蕉皮   E 回收", Vector2(260, 607), 16, Color("#FFF1C4"))
    hud.add_child(hint_label)
    toast_label = _make_label("", Vector2(400, 530), 22, Color("#FFF1C4"))
    toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast_label.size = Vector2(350, 38)
    hud.add_child(toast_label)

    reward_overlay = ColorRect.new()
    reward_overlay.color = Color(0.10, 0.04, 0.02, 0.88)
    reward_overlay.position = Vector2.ZERO
    reward_overlay.size = ARENA_SIZE
    reward_overlay.visible = false
    hud.add_child(reward_overlay)
    reward_title = _make_label("", Vector2(300, 120), 34, Color("#FFE66A"))
    reward_title.size = Vector2(552, 54)
    reward_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    reward_title.visible = false
    hud.add_child(reward_title)
    reward_subtitle = _make_label("", Vector2(260, 182), 18, Color("#FFF1C4"))
    reward_subtitle.size = Vector2(632, 54)
    reward_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    reward_subtitle.visible = false
    hud.add_child(reward_subtitle)

func _make_label(text_value: String, pos: Vector2, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = text_value
    label.position = pos
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    return label

func _begin_stage() -> void:
    time_left = STAGE_TIME
    spawn_clock = 0.1
    goal_progress = 0
    goal_completed = false
    target_goal = 3 + mini(int(current_stage / 5), 3)
    _clear_enemies()
    for i in range(2 + mini(current_stage, 3)):
        _spawn_enemy()
    _update_hud()
    _show_toast("第 %d 局开始：让 %d 只敌人在香蕉皮上摔倒" % [current_stage, target_goal])

func _update_player(delta: float) -> void:
    var input_vector := Vector2.ZERO
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        input_vector.x -= 1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        input_vector.x += 1.0
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        input_vector.y -= 1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        input_vector.y += 1.0
    if input_vector.length_squared() > 1.0:
        input_vector = input_vector.normalized()
    var movement_speed := 170.0 + speed_bonus
    if stranded:
        movement_speed *= 0.55
    player.position += input_vector * movement_speed * delta
    player.position.x = clampf(player.position.x, ARENA_BOUNDS.position.x, ARENA_BOUNDS.end.x)
    player.position.y = clampf(player.position.y, ARENA_BOUNDS.position.y, ARENA_BOUNDS.end.y)
    player.rotation = sin(Time.get_ticks_msec() * 0.004) * 0.025

func _update_world(delta: float) -> void:
    previous_positions.clear()
    for enemy in enemies:
        if is_instance_valid(enemy):
            previous_positions[enemy] = enemy.position
            var target := _get_enemy_target(enemy)
            if enemy is Gorilla:
                enemy.advance(delta, target.position, target == player, player.position if attached_count > 0 else Vector2.INF, ARENA_BOUNDS)
                enemy.position = enemy.position.clamp(ARENA_BOUNDS.position, ARENA_BOUNDS.end)
            else:
                enemy.tick(delta, target.position)
    for banana in detached_bananas:
        if is_instance_valid(banana):
            banana.tick(delta)
    for peel in peels:
        if is_instance_valid(peel):
            peel.tick(delta)

func _clear_gorilla_lane(origin: Vector2, direction: Vector2) -> void:
    var normal := direction.orthogonal()
    for enemy in enemies:
        if not enemy is ChaserMonkey:
            continue
        var offset := enemy.position - origin
        var forward := direction.dot(offset)
        var across := normal.dot(offset)
        if forward < 0.0 or forward > Gorilla.CLEAR_LENGTH or absf(across) > Gorilla.CLEAR_HALF_WIDTH:
            continue
        var side := normal if across >= 0.0 else -normal
        var destination := (enemy.position + side * Gorilla.YIELD_DISTANCE).clamp(ARENA_BOUNDS.position, ARENA_BOUNDS.end)
        if destination.distance_to(enemy.position) < Gorilla.CLEAR_HALF_WIDTH:
            destination = (enemy.position - side * Gorilla.YIELD_DISTANCE).clamp(ARENA_BOUNDS.position, ARENA_BOUNDS.end)
        enemy.clear_lane(destination)

func _get_enemy_target(enemy: Node2D) -> Node2D:
    var target: Node2D = player
    var best_distance := enemy.position.distance_squared_to(player.position) * 0.72
    if attached_count <= 0:
        best_distance = INF
    for banana in detached_bananas:
        if banana.carried:
            continue
        var distance := enemy.position.distance_squared_to(banana.position)
        if distance < best_distance:
            target = banana
            best_distance = distance
    return target

func _resolve_interactions() -> void:
    for peel in peels.duplicate():
        if not is_instance_valid(peel):
            continue
        var peel_script = peel
        for enemy in enemies.duplicate():
            if not is_instance_valid(enemy):
                continue
            var enemy_script = enemy
            var touches: bool = enemy.touches_peel(peel.position, peel_script.radius) if enemy is Gorilla else enemy.position.distance_to(peel.position) <= peel_script.radius
            if touches:
                if enemy_script.slip_from(peel.position):
                    goal_progress += 1
                    peel.queue_free()
                    peels.erase(peel)
                    _show_toast("滑倒！目标进度 %d / %d" % [goal_progress, target_goal])
                    break
    for slider in enemies:
        if slider is ChaserMonkey:
            Bowling.resolve(slider, enemies, previous_positions, ARENA_BOUNDS)
    for enemy in enemies:
        if not is_instance_valid(enemy) or enemy.is_dead:
            continue
        if enemy is ChaserMonkey:
            _resolve_monkey_grab(enemy)
        elif enemy is Gorilla and enemy.sweep_from.is_finite():
            if not enemy.spent and attached_count > 0 and player.touches_sweep(enemy.sweep_from, enemy.position, Gorilla.HIT_RADIUS):
                enemy.spent = true
                _consume_banana(player)
        elif enemy.can_eat():
            var fruit_point := player.closest_fruit_point(enemy.global_position) if attached_count > 0 else Vector2.INF
            if enemy.global_position.distance_to(fruit_point) <= GORILLA_CONTACT_DISTANCE:
                _consume_banana(player)
                enemy.mark_eaten(to_local(fruit_point))
            else:
                for banana in detached_bananas:
                    if not banana.carried and enemy.position.distance_to(banana.position) <= 30.0:
                        var bite_point := banana.position
                        _consume_banana(banana)
                        enemy.mark_eaten(bite_point)
                        break
    if attached_count <= 0 and detached_bananas.is_empty():
        _end_run("香蕉兄弟全部被吃掉了")
    _update_stranded_state()

func _resolve_monkey_grab(monkey: ChaserMonkey) -> void:
    if monkey.action == ChaserMonkey.Action.FEED and monkey.remaining <= 0.0 and monkey.cargo:
        _consume_banana(monkey.release_cargo())
        monkey.finish_grab(true)
        return
    if monkey.palm_closed():
        var caught := false
        if is_instance_valid(monkey.grab_target):
            var target := monkey.grab_target
            if target == player:
                var hand_tip := monkey.global_position + monkey.grab_direction * ChaserMonkey.PALM_REACH
                caught = player.touches_sweep(monkey.global_position, hand_tip)
            else:
                var offset := target.global_position - monkey.global_position
                caught = detached_bananas.has(target) and offset.length() <= 30.0 and offset.dot(monkey.grab_direction) >= 0.0
            if caught and target != player:
                if not target.carried:
                    monkey.carry(target, _feeding_destination(monkey.position))
                    _show_toast("小猴抱走了香蕉！去树篮前拦它")
                    return
                caught = false
            if caught:
                _consume_banana(target)
        monkey.finish_grab(caught)
    elif monkey.action == ChaserMonkey.Action.CRAWL:
        var target := _get_enemy_target(monkey)
        var aim := player.closest_fruit_point(monkey.global_position) if target == player else target.global_position
        var reach := ChaserMonkey.PALM_REACH if target == player else 30.0
        if monkey.global_position.distance_to(aim) <= reach:
            monkey.begin_grab(target, aim)

func _consume_banana(target: Node2D) -> void:
    if target == player:
        attached_count -= 1
        _show_toast("糟糕！一根香蕉被吃掉了")
        if attached_count == 0 and not detached_bananas.is_empty():
            _show_toast("主串失联！赶快回收一根分离香蕉")
    else:
        detached_bananas.erase(target)
        target.queue_free()
        _show_toast("分离香蕉被吃掉了")

func _feeding_destination(point: Vector2) -> Vector2:
    var near: Vector2 = FEEDING_POINTS[0]
    var far: Vector2 = FEEDING_POINTS[1]
    if point.distance_to(far) < point.distance_to(near):
        near = FEEDING_POINTS[1]
        far = FEEDING_POINTS[0]
    return near if point.distance_to(near) >= 135.0 else far

func _update_stranded_state() -> void:
    stranded = attached_count <= 0 and not detached_bananas.is_empty()

func _validate_resource_state() -> void:
    var invalid := attached_count < 0 or attached_count > capacity
    if invalid and not resource_error_reported:
        resource_error_reported = true
        push_error("Banana resource invariant failed: attached=%d detached=%d empty=%d capacity=%d" % [attached_count, detached_bananas.size(), empty_slots, capacity])
func _cleanup_entities() -> void:
    for enemy in enemies.duplicate():
        if is_instance_valid(enemy) and enemy is ChaserMonkey and enemy.action == ChaserMonkey.Action.FALL and enemy.remaining <= 0.0:
            enemy.is_dead = true
            enemy.queue_free()
        if not is_instance_valid(enemy) or enemy.is_dead:
            enemies.erase(enemy)
    for peel in peels.duplicate():
        if not is_instance_valid(peel) or peel.lifetime <= 0.0:
            if is_instance_valid(peel):
                peel.queue_free()
            peels.erase(peel)

func _spawn_enemy(kind: String = "") -> void:
    if kind.is_empty():
        kind = "gorilla" if current_stage >= 4 and randf() < 0.18 else "monkey"
    var enemy: Enemy = ChaserMonkey.new() if kind == "monkey" else Gorilla.new()
    enemy.setup(kind, MONKEY_FRONT_SHEET if kind == "monkey" else Gorilla.KEYS)
    if enemy is Gorilla:
        enemy.first_beat.connect(_clear_gorilla_lane)
    enemy.position = _random_edge_position()
    add_child(enemy)
    enemies.append(enemy)

func _random_edge_position() -> Vector2:
    var side := randi_range(0, 3)
    if side == 0:
        return Vector2(ARENA_BOUNDS.position.x, randf_range(ARENA_BOUNDS.position.y, ARENA_BOUNDS.end.y))
    if side == 1:
        return Vector2(ARENA_BOUNDS.end.x, randf_range(ARENA_BOUNDS.position.y, ARENA_BOUNDS.end.y))
    if side == 2:
        return Vector2(randf_range(ARENA_BOUNDS.position.x, ARENA_BOUNDS.end.x), ARENA_BOUNDS.position.y)
    return Vector2(randf_range(ARENA_BOUNDS.position.x, ARENA_BOUNDS.end.x), ARENA_BOUNDS.end.y)

func _detach_banana() -> void:
    if attached_count <= 1 or reward_screen or game_over or round_complete:
        return
    attached_count -= 1
    var banana := DetachedBanana.new()
    banana.setup(BananaBunch.FINGER)
    var angle := randf_range(0.0, TAU)
    banana.position = player.position + Vector2(cos(angle), sin(angle)) * 96.0
    banana.position.x = clampf(banana.position.x, ARENA_BOUNDS.position.x, ARENA_BOUNDS.end.x)
    banana.position.y = clampf(banana.position.y, ARENA_BOUNDS.position.y, ARENA_BOUNDS.end.y)
    add_child(banana)
    detached_bananas.append(banana)
    _show_toast("分离了一根香蕉：它会吸引附近敌人")

func _recall_nearest_banana() -> void:
    if reward_screen or game_over or round_complete:
        return
    if empty_slots <= 0:
        _show_toast("主串已满，没有可回收的挂载位")
        return
    var nearest: Node2D = null
    var nearest_distance := 145.0
    for banana in detached_bananas:
        if not is_instance_valid(banana) or banana.carried:
            continue
        var distance := player.position.distance_to(banana.position)
        if distance <= nearest_distance:
            nearest = banana
            nearest_distance = distance
    if nearest == null:
        _show_toast("附近没有可以回收的香蕉")
        return
    detached_bananas.erase(nearest)
    nearest.queue_free()
    attached_count += 1
    _update_stranded_state()
    _show_toast("香蕉兄弟回来了！")

func _place_peel() -> void:
    if peel_cooldown > 0.0 or peel_charges <= 0 or reward_screen:
        return
    var peel := Peel.new()
    peel.setup(PEEL_TEXTURE)
    peel.position = player.position
    peel.rotation = randf_range(0.0, TAU)
    add_child(peel)
    peels.append(peel)
    peel_charges -= 1
    peel_cooldown = 0.7

func _finish_stage() -> void:
    if reward_screen or game_over:
        return
    reward_screen = true
    goal_completed = goal_progress >= target_goal
    _clear_enemies()
    reward_overlay.visible = true
    reward_title.visible = true
    reward_subtitle.visible = true
    reward_title.text = "第 %d 局完成" % current_stage
    var bonus_text := "主动目标完成！奖励更丰厚。" if goal_completed else "活下来就是收获，下一局继续保护香蕉。"
    reward_subtitle.text = "串上 %d / %d　场上 %d　空位 %d　·　%s" % [attached_count, capacity, detached_bananas.size(), empty_slots, bonus_text]
    _create_reward_buttons()

func _create_reward_buttons() -> void:
    for button in reward_buttons:
        if is_instance_valid(button):
            button.queue_free()
    reward_buttons.clear()
    var choices := [
        ["复育香蕉", "填补一个空位" if empty_slots > 0 else "当前没有空位", "regrow"],
        ["香蕉皮训练", "+2 香蕉皮充能", "peel"],
        ["轻盈成熟", "+25 移动速度", "speed"]
    ]
    for i in range(choices.size()):
        var button := Button.new()
        button.text = "%s\n%s" % [choices[i][0], choices[i][1]]
        button.position = Vector2(250 + i * 225, 275)
        button.size = Vector2(195, 92)
        button.add_theme_font_size_override("font_size", 16)
        button.disabled = choices[i][2] == "regrow" and empty_slots <= 0
        var action: String = choices[i][2]
        button.pressed.connect(_choose_reward.bind(action))
        hud.add_child(button)
        reward_buttons.append(button)

func _choose_reward(action: String) -> void:
    for button in reward_buttons:
        if is_instance_valid(button):
            button.queue_free()
    reward_buttons.clear()
    if action == "regrow" and empty_slots > 0:
        attached_count += 1
        _show_toast("新的香蕉长出来了")
    elif action == "peel":
        peel_charges += 2
    elif action == "speed":
        speed_bonus += 25.0
    if goal_completed:
        if empty_slots > 0:
            attached_count += 1
            _show_toast("主动目标奖励：额外复育一根香蕉")
        else:
            speed_bonus += 10.0
    _update_stranded_state()
    if current_stage >= ROUND_LENGTH:
        _update_hud()
        _finish_round()
        return
    current_stage += 1
    reward_screen = false
    reward_overlay.visible = false
    reward_title.visible = false
    reward_subtitle.visible = false
    _begin_stage()

func _finish_round() -> void:
    reward_screen = false
    round_complete = true
    reward_overlay.visible = true
    reward_title.visible = true
    reward_subtitle.visible = true
    reward_title.text = "香蕉兄弟撑过了一整轮！"
    reward_subtitle.text = "20 局完成    ·    R 重新开始"

func _clear_enemies() -> void:
    for enemy in enemies:
        if is_instance_valid(enemy):
            if enemy is ChaserMonkey:
                enemy.release_cargo()
            enemy.queue_free()
    enemies.clear()

func _end_run(reason: String) -> void:
    game_over = true
    reward_overlay.visible = true
    reward_title.visible = true
    reward_subtitle.visible = true
    reward_title.text = "香蕉串失守"
    reward_subtitle.text = "%s\n第 %d 局结束    ·    R 重新开始" % [reason, current_stage]
    _clear_enemies()

func _update_hud() -> void:
    if not banana_label:
        return
    banana_label.text = "挂载 %d / %d" % [attached_count, capacity]
    mount_label.text = "串上 %d\n场上 %d\n空位 %d" % [attached_count, detached_bananas.size(), empty_slots]
    var total_seconds := maxi(0, int(ceil(time_left)))
    timer_label.text = "%02d:%02d" % [total_seconds / 60, total_seconds % 60]
    timer_label.add_theme_color_override("font_color", Color("#FF6B59") if time_left <= 8.0 else Color("#FFF1C4"))
    stage_label.text = "第 %d / %d 局" % [current_stage, ROUND_LENGTH]
    goal_label.text = "主动目标\n让敌人在香蕉皮上摔倒：%d / %d\n香蕉皮充能：%d" % [goal_progress, target_goal, peel_charges]

func _show_toast(message: String) -> void:
    if toast_label:
        toast_label.text = message
        toast_label.modulate.a = 1.0
        var tween := create_tween()
        tween.tween_interval(1.15)
        tween.tween_property(toast_label, "modulate:a", 0.0, 0.45)












