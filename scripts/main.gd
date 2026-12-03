extends Node2D

const Enemy = preload("res://scripts/entities/enemy.gd")
const ChaserMonkey = preload("res://scripts/entities/chaser_monkey.gd")
const DetachedBanana = preload("res://scripts/entities/detached_banana.gd")
const Peel = preload("res://scripts/entities/peel.gd")
const BananaBunch = preload("res://scripts/entities/banana_bunch.gd")
const HuntCombat = preload("res://scripts/hunt_combat.gd")
const Pickup = preload("res://scripts/entities/hunt_pickup.gd")
const RunProgression = preload("res://scripts/progression/run_progression.gd")
const UpgradeItem = preload("res://scripts/progression/upgrade_item.gd")
const BananaShop = preload("res://scripts/progression/banana_shop.gd")
const Weapon = preload("res://scripts/weapons/weapon_definition.gd")
const AutoArsenal = preload("res://scripts/weapons/auto_arsenal.gd")
const ArsenalMenu = preload("res://scripts/ui/arsenal_menu.gd")
const WeaponSlots = preload("res://scripts/ui/weapon_slots.gd")
const GearTier = preload("res://scripts/progression/gear_tier.gd")
const GearCard = preload("res://scripts/ui/gear_card_style.gd")
const Stat = UpgradeItem.Stat

const POISON_BANANA_TEXTURE: Texture2D = preload("res://assets/art/characters/banana_poison_bait_v1.png")
const MONKEY_FRONT_SHEET: Texture2D = preload("res://assets/art/enemies/monkey_chaser_actions_front_v2.png")
const Gorilla := preload("res://scripts/entities/gorilla.gd")
const PEEL_TEXTURE: Texture2D = preload("res://assets/art/effects/banana_peel_trap_v1.png")
const ARENA_TEXTURE: Texture2D = preload("res://assets/art/environments/orchard_arena_concept_v1.png")

const ARENA_SIZE := Vector2(1152.0, 648.0)
const ARENA_BOUNDS := Rect2(92.0, 74.0, 968.0, 500.0)
const ROUND_LENGTH := 20
const STAGE_TIME := 35.0
const GORILLA_CONTACT_DISTANCE := 22.0
const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.15
const DASH_SPEED := 770.0
const BITE_GRACE := 0.85
const BASE_MOVE_SPEED := 180.0
const BASE_PICKUP_RANGE := 74.0
const XP_BAR_WIDTH := 174.0

var player: BananaBunch
var combat: HuntCombat
var arsenal: AutoArsenal
var shop := BananaShop.new()
var progression := RunProgression.new()
var enemies: Array[Enemy] = []
var pickups: Array[Pickup] = []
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
var dash_time := 0.0
var dash_cooldown := 0.0
var dash_direction := Vector2.ZERO
var bite_grace_left := 0.0
var stage_kills := 0
var total_kills := 0
var stranded: bool = false
var game_over: bool = false
var reward_screen: bool = false
var starter_screen := true
var shop_screen := false
var replacement_offer: BananaShop.Offer
var round_complete: bool = false
var resource_error_reported: bool = false

var hud: CanvasLayer
var banana_label: Label
var mount_label: Label
var timer_label: Label
var stage_label: Label
var hunt_label: Label
var xp_label: Label
var xp_bar_fill: ColorRect
var pending_label: Label
var stats_panel: ColorRect
var stats_label: Label
var toast_label: Label
var toast_tween: Tween
var reward_overlay: ColorRect
var reward_title: Label
var reward_subtitle: Label
var reward_buttons: Array[Button] = []
var arsenal_menu: ArsenalMenu
var weapon_slots: WeaponSlots

func _ready() -> void:
    randomize()
    _create_arena()
    _create_player()
    arsenal = AutoArsenal.new()
    arsenal.z_index = 6
    add_child(arsenal)
    combat = HuntCombat.new()
    combat.z_index = 7
    add_child(combat)
    _create_ui()
    _update_hud()
    arsenal_menu.show_starters()

func _process(delta: float) -> void:
    if not _is_hunting():
        return
    delta = minf(delta, time_left)
    var mouse := get_global_mouse_position()
    _update_player(delta)
    combat.tick(delta, player.global_position, mouse, not stranded, dash_time > 0.0)
    if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        _try_attack(mouse)
    arsenal.tick(delta, player.global_position, enemies, not stranded)
    _update_world(delta)
    _resolve_interactions()
    _cleanup_entities()
    _validate_resource_state()
    if not _is_hunting():
        return
    _collect_pickups()
    time_left -= delta
    peel_cooldown = maxf(0.0, peel_cooldown - delta)
    dash_time = maxf(0.0, dash_time - delta)
    dash_cooldown = maxf(0.0, dash_cooldown - delta)
    bite_grace_left = maxf(0.0, bite_grace_left - delta)
    _update_hud()
    if time_left <= 0.0:
        _finish_stage()
        return
    spawn_clock -= delta
    if spawn_clock <= 0.0:
        _spawn_stage_enemy()
        spawn_clock = maxf(0.75, 2.25 - current_stage * 0.06)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        _try_attack(get_canvas_transform().affine_inverse() * event.position)
        return
    if not (event is InputEventKey) or not event.pressed or event.echo:
        return
    if event.keycode == KEY_SHIFT:
        _try_dash(get_global_mouse_position())
    elif event.keycode == KEY_SPACE:
        _detach_banana()
    elif event.keycode == KEY_Q:
        _place_peel()
    elif event.keycode == KEY_E:
        _recall_nearest_banana()
    elif event.keycode == KEY_TAB and _is_hunting():
        stats_panel.visible = not stats_panel.visible
    elif event.keycode == KEY_R and (game_over or round_complete):
        get_tree().reload_current_scene()

func _is_hunting() -> bool:
    return not starter_screen and not game_over and not reward_screen and not shop_screen and not round_complete

func _select_starting_weapon(weapon: Weapon) -> void:
    if not starter_screen or weapon not in BananaShop.STARTERS or not arsenal.equip(weapon):
        return
    starter_screen = false
    arsenal_menu.hide()
    weapon_slots.show_loadout(arsenal)
    _begin_stage()

func _try_attack(target: Vector2) -> void:
    if _is_hunting() and not stranded:
        combat.swing(player.global_position, target, enemies)

func _try_dash(target: Vector2) -> void:
    if not _is_hunting() or stranded or dash_cooldown > 0.0:
        return
    dash_direction = _movement_input()
    if dash_direction.is_zero_approx():
        dash_direction = player.global_position.direction_to(target)
    if dash_direction.is_zero_approx():
        dash_direction = combat.aim_direction
    dash_time = DASH_DURATION
    dash_cooldown = DASH_COOLDOWN

func _create_arena() -> void:
    var background := Sprite2D.new()
    background.texture = ARENA_TEXTURE
    background.position = ARENA_SIZE * 0.5
    background.scale = Vector2(0.689, 0.688)
    background.z_index = -20
    add_child(background)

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
    top_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_strip.position = Vector2(0, 0)
    top_strip.size = Vector2(1152, 62)
    hud.add_child(top_strip)

    var title := _make_label("BRONANA  ·  果园猎杀", Vector2(24, 12), 24, Color("#FFF1C4"))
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

    xp_label = _make_label("", Vector2(642, 8), 16, Color("#bdffde"))
    hud.add_child(xp_label)
    var xp_track := ColorRect.new()
    xp_track.color = Color("#301e18")
    xp_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
    xp_track.position = Vector2(642, 35)
    xp_track.size = Vector2(XP_BAR_WIDTH + 4.0, 11)
    hud.add_child(xp_track)
    xp_bar_fill = ColorRect.new()
    xp_bar_fill.color = Color("#70e9b0")
    xp_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    xp_bar_fill.position = Vector2(2, 2)
    xp_track.add_child(xp_bar_fill)
    pending_label = _make_label("", Vector2(1016, 17), 16, Color("#bdffde"))
    hud.add_child(pending_label)

    var hunt_panel := ColorRect.new()
    hunt_panel.color = Color(0.18, 0.10, 0.05, 0.84)
    hunt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hunt_panel.position = Vector2(20, 77)
    hunt_panel.size = Vector2(214, 88)
    hud.add_child(hunt_panel)
    hunt_label = _make_label("", Vector2(34, 86), 16, Color("#FFE66A"))
    hud.add_child(hunt_label)

    stats_panel = ColorRect.new()
    stats_panel.color = Color(0.18, 0.10, 0.05, 0.91)
    stats_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    stats_panel.position = Vector2(906, 77)
    stats_panel.size = Vector2(226, 198)
    stats_panel.hide()
    hud.add_child(stats_panel)
    stats_label = _make_label("", Vector2(14, 11), 16, Color("#fff1c4"))
    stats_panel.add_child(stats_label)

    var controls_strip := ColorRect.new()
    controls_strip.color = Color(0.22, 0.08, 0.03, 0.77)
    controls_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    controls_strip.position = Vector2(0, 558)
    controls_strip.size = Vector2(ARENA_SIZE.x, 90)
    hud.add_child(controls_strip)
    weapon_slots = WeaponSlots.new()
    weapon_slots.position = Vector2(142, 568)
    hud.add_child(weapon_slots)
    var hint_label := _make_label("WASD / 方向键 移动    左键 连斩    SHIFT 冲刺    SPACE 诱饵    Q 香蕉皮    E 回收    TAB 属性", Vector2(0, 610), 16, Color("#FFF1C4"))
    hint_label.size.x = ARENA_SIZE.x
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hud.add_child(hint_label)
    toast_label = _make_label("", Vector2(400, 530), 22, Color("#FFF1C4"))
    toast_label.add_theme_color_override("font_outline_color", Color("#482519"))
    toast_label.add_theme_constant_override("outline_size", 5)
    toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast_label.size = Vector2(350, 38)
    hud.add_child(toast_label)

    reward_overlay = ColorRect.new()
    reward_overlay.color = Color(0.10, 0.04, 0.02, 0.88)
    reward_overlay.position = Vector2.ZERO
    reward_overlay.size = ARENA_SIZE
    reward_overlay.z_index = 1
    reward_overlay.visible = false
    hud.add_child(reward_overlay)
    reward_title = _make_label("", Vector2(300, 120), 34, Color("#FFE66A"))
    reward_title.size = Vector2(552, 54)
    reward_title.z_index = 2
    reward_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    reward_title.visible = false
    hud.add_child(reward_title)
    reward_subtitle = _make_label("", Vector2(260, 182), 18, Color("#FFF1C4"))
    reward_subtitle.size = Vector2(632, 54)
    reward_subtitle.z_index = 2
    reward_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    reward_subtitle.visible = false
    hud.add_child(reward_subtitle)
    arsenal_menu = ArsenalMenu.new()
    arsenal_menu.size = ARENA_SIZE
    arsenal_menu.z_index = 3
    arsenal_menu.starter_selected.connect(_select_starting_weapon)
    arsenal_menu.offer_selected.connect(_buy_offer)
    arsenal_menu.replacement_requested.connect(_replace_weapon)
    arsenal_menu.replacement_cancelled.connect(_cancel_replacement)
    arsenal_menu.continued.connect(_leave_shop)
    hud.add_child(arsenal_menu)

func _make_label(text_value: String, pos: Vector2, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = text_value
    label.position = pos
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    return label

func _begin_stage() -> void:
    time_left = STAGE_TIME
    spawn_clock = 1.2
    stage_kills = 0
    peel_charges = 3
    peel_cooldown = 0.0
    dash_time = 0.0
    dash_cooldown = 0.0
    bite_grace_left = 0.0
    combat.reset()
    arsenal.reset()
    _clear_enemies()
    for i in range(2 + mini(current_stage, 3)):
        _spawn_stage_enemy()
    _update_hud()
    if current_stage == 1:
        _show_toast("靠近拾取经验果和猴子肉")
    else:
        _show_toast("第 %d 局开始" % current_stage)

func _movement_input() -> Vector2:
    var input_vector := Vector2.ZERO
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        input_vector.x -= 1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        input_vector.x += 1.0
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        input_vector.y -= 1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        input_vector.y += 1.0
    return input_vector.normalized()

func _update_player(delta: float) -> void:
    var dash_step := minf(dash_time, delta)
    var movement_speed := _walk_speed()
    player.position += dash_direction * DASH_SPEED * dash_step
    player.position += _movement_input() * movement_speed * (delta - dash_step)
    player.position = _clamp_to_arena(player.position)
    player.rotation = sin(Time.get_ticks_msec() * 0.004) * 0.025
    player.modulate.a = 0.65 + 0.35 * absf(cos(bite_grace_left * 35.0))

func _clamp_to_arena(point: Vector2) -> Vector2:
    return point.clamp(ARENA_BOUNDS.position, ARENA_BOUNDS.end)

func _walk_speed() -> float:
    return BASE_MOVE_SPEED * progression.multiplier(Stat.MOVE_SPEED) * (0.55 if stranded else 1.0)

func _pickup_range() -> float:
    return BASE_PICKUP_RANGE + progression.bonus(Stat.PICKUP_RANGE)

func _update_world(delta: float) -> void:
    for enemy in enemies:
        if not is_instance_valid(enemy):
            continue
        var target := _get_enemy_target(enemy)
        var destination := target.position
        if enemy is ChaserMonkey and enemy.is_fleeing:
            var away := player.position.direction_to(enemy.position)
            destination = _clamp_to_arena(enemy.position + away * 180.0)
        if enemy is Gorilla:
            enemy.advance(delta, destination, target == player, player.position if attached_count > 0 else Vector2.INF, ARENA_BOUNDS)
        else:
            enemy.tick(delta, destination)
        enemy.position = _clamp_to_arena(enemy.position)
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
        var destination := _clamp_to_arena(enemy.position + side * Gorilla.YIELD_DISTANCE)
        if destination.distance_to(enemy.position) < Gorilla.CLEAR_HALF_WIDTH:
            destination = _clamp_to_arena(enemy.position - side * Gorilla.YIELD_DISTANCE)
        enemy.clear_lane(destination)

func _get_enemy_target(enemy: Node2D) -> Node2D:
    var target: Node2D = player
    var best_distance := enemy.position.distance_squared_to(player.position) * 0.72
    if attached_count <= 0:
        best_distance = INF
    for banana in detached_bananas:
        var distance := enemy.position.distance_squared_to(banana.position)
        if distance < best_distance:
            target = banana
            best_distance = distance
    return target

func _resolve_interactions() -> void:
    for peel in peels.duplicate():
        if not is_instance_valid(peel) or peel.lifetime <= 0.0:
            continue
        for enemy in enemies:
            if not is_instance_valid(enemy):
                continue
            var touches: bool = enemy.touches_peel(peel.position, peel.radius) if enemy is Gorilla else enemy.position.distance_to(peel.position) <= peel.radius
            if touches and enemy.slip_from(peel.position):
                peel.queue_free()
                peels.erase(peel)
                break
    for enemy in enemies:
        if not is_instance_valid(enemy):
            continue
        if enemy is ChaserMonkey:
            _resolve_monkey_grab(enemy)
        elif enemy is Gorilla and enemy.sweep_from.is_finite():
            if not enemy.spent and _can_grab_player() and player.touches_sweep(enemy.sweep_from, enemy.position, Gorilla.HIT_RADIUS):
                enemy.spent = true
                _consume_banana(player)
        elif enemy.can_eat():
            var fruit_point := player.closest_fruit_point(enemy.global_position) if _can_grab_player() else Vector2.INF
            if enemy.global_position.distance_to(fruit_point) <= GORILLA_CONTACT_DISTANCE:
                _consume_banana(player)
                enemy.mark_eaten(to_local(fruit_point))
            else:
                for banana in detached_bananas:
                    if enemy.position.distance_to(banana.position) <= 30.0:
                        var bite_point := banana.position
                        _consume_banana(banana)
                        enemy.mark_eaten(bite_point)
                        break
    if attached_count <= 0 and detached_bananas.is_empty():
        _end_run("香蕉兄弟全部被吃掉了")
    _update_stranded_state()

func _resolve_monkey_grab(monkey: ChaserMonkey) -> void:
    if monkey.palm_closed():
        var caught := false
        if is_instance_valid(monkey.grab_target):
            var target := monkey.grab_target
            if target == player:
                var hand_tip := monkey.global_position + monkey.grab_direction * ChaserMonkey.PALM_REACH
                caught = _can_grab_player() and player.touches_sweep(monkey.global_position, hand_tip)
            else:
                var offset := target.global_position - monkey.global_position
                caught = detached_bananas.has(target) and offset.length() <= 30.0 and offset.dot(monkey.grab_direction) >= 0.0
            if caught:
                _consume_banana(target)
        monkey.finish_grab(caught)
    elif monkey.action == ChaserMonkey.Action.CRAWL and not monkey.is_fleeing:
        var target := _get_enemy_target(monkey)
        var aim := player.closest_fruit_point(monkey.global_position) if target == player else target.global_position
        var reach := ChaserMonkey.PALM_REACH if target == player else 30.0
        if monkey.global_position.distance_to(aim) <= reach:
            monkey.begin_grab(target, aim)

func _can_grab_player() -> bool:
    return attached_count > 0 and dash_time <= 0.0 and bite_grace_left <= 0.0

func _consume_banana(target: Node2D) -> void:
    if target == player:
        attached_count -= 1
        bite_grace_left = BITE_GRACE
        _show_toast("糟糕！一根香蕉被吃掉了")
        if attached_count == 0 and not detached_bananas.is_empty():
            _show_toast("主串失联！赶快回收一根分离香蕉")
    else:
        detached_bananas.erase(target)
        target.queue_free()
        _show_toast("分离香蕉被吃掉了")

func _update_stranded_state() -> void:
    stranded = attached_count <= 0 and not detached_bananas.is_empty()
    if stranded:
        dash_time = 0.0

func _validate_resource_state() -> void:
    var invalid := attached_count < 0 or attached_count > capacity
    if invalid and not resource_error_reported:
        resource_error_reported = true
        push_error("Banana resource invariant failed: attached=%d detached=%d empty=%d capacity=%d" % [attached_count, detached_bananas.size(), empty_slots, capacity])
func _cleanup_entities() -> void:
    for enemy in enemies.duplicate():
        if not is_instance_valid(enemy) or enemy.is_dead:
            enemies.erase(enemy)
    for peel in peels.duplicate():
        if not is_instance_valid(peel) or peel.lifetime <= 0.0:
            if is_instance_valid(peel):
                peel.queue_free()
            peels.erase(peel)

func _spawn_stage_enemy() -> void:
    var is_elite := current_stage >= 4 and randf() < 0.18
    _spawn_enemy("gorilla" if is_elite else "monkey")

func _spawn_enemy(kind: String = "monkey") -> void:
    var enemy: Enemy = ChaserMonkey.new() if kind == "monkey" else Gorilla.new()
    enemy.setup(kind, MONKEY_FRONT_SHEET if kind == "monkey" else Gorilla.KEYS)
    enemy.speed += minf((current_stage - 1) * 0.8, 14.0)
    if kind == "gorilla":
        (enemy as Gorilla).first_beat.connect(_clear_gorilla_lane)
        enemy.max_health += floori((current_stage - 1) / 3.0)
        enemy.health = enemy.max_health
    enemy.position = _random_edge_position()
    enemy.defeated.connect(_on_enemy_defeated.bind(enemy))
    add_child(enemy)
    enemies.append(enemy)

func _on_enemy_defeated(enemy: Enemy) -> void:
    stage_kills += 1
    total_kills += 1
    var amount := 3 if enemy.kind == "gorilla" else 1
    _drop_pickup(Pickup.Kind.EXPERIENCE, amount, enemy.position - Vector2(10, 0))
    _drop_pickup(Pickup.Kind.MONKEY_MEAT, amount, enemy.position + Vector2(10, 0))

func _drop_pickup(kind: Pickup.Kind, amount: int, spot: Vector2) -> void:
    var pickup := Pickup.new(kind, amount)
    pickup.position = _clamp_to_arena(spot)
    add_child(pickup)
    pickups.append(pickup)

func _collect_pickups() -> void:
    var radius := _pickup_range()
    var gained_levels := 0
    for index in range(pickups.size() - 1, -1, -1):
        var pickup := pickups[index]
        if player.position.distance_squared_to(pickup.position) > radius * radius:
            continue
        pickups.remove_at(index)
        if pickup.kind == Pickup.Kind.EXPERIENCE:
            gained_levels += progression.gain_xp(pickup.amount)
        else:
            shop.meat += pickup.amount
        pickup.queue_free()
    if gained_levels > 0:
        _show_toast("升到 %d 级 · 局末选择道具" % progression.level)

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
    if attached_count <= 1 or not _is_hunting():
        return
    attached_count -= 1
    var banana := DetachedBanana.new()
    banana.setup(POISON_BANANA_TEXTURE)
    var angle := randf_range(0.0, TAU)
    banana.position = player.position + Vector2(cos(angle), sin(angle)) * 96.0
    banana.position = _clamp_to_arena(banana.position)
    add_child(banana)
    detached_bananas.append(banana)
    _show_toast("分离了一根香蕉：它会吸引附近敌人")

func _recall_nearest_banana() -> void:
    if not _is_hunting():
        return
    if empty_slots <= 0:
        _show_toast("主串已满，没有可回收的挂载位")
        return
    var nearest: Node2D = null
    var nearest_distance := 145.0
    for banana in detached_bananas:
        if not is_instance_valid(banana):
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
    if peel_cooldown > 0.0 or peel_charges <= 0 or not _is_hunting():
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
    if not _is_hunting():
        return
    _clear_combat_field()
    if progression.pending_upgrades == 0:
        _open_shop()
        return
    reward_screen = true
    stats_panel.hide()
    reward_overlay.visible = true
    reward_title.visible = true
    reward_subtitle.visible = true
    _show_upgrade_choices()

func _show_upgrade_choices() -> void:
    progression.roll_options(current_stage, stranded)
    var upgrade_level := progression.level - progression.pending_upgrades + 1
    reward_title.text = "等级 %d · 选择一件道具" % upgrade_level
    reward_subtitle.text = "第 %d 局完成　·　本局击杀 %d 只\n待选升级 %d 次" % [current_stage, stage_kills, progression.pending_upgrades]
    for i in range(progression.options.size()):
        var item := progression.options[i]
        var button := Button.new()
        button.text = "%s · %s\n%s" % [GearTier.label(item.tier), item.title, item.describe()]
        button.position = Vector2(185 + i * 267, 270)
        button.size = Vector2(248, 116)
        button.z_index = 2
        button.add_theme_font_size_override("font_size", 18)
        GearCard.apply(button, item.tier)
        button.pressed.connect(_choose_upgrade.bind(item, upgrade_level))
        hud.add_child(button)
        reward_buttons.append(button)

func _choose_upgrade(item: UpgradeItem, upgrade_level: int) -> void:
    if not reward_screen or upgrade_level != progression.level - progression.pending_upgrades + 1:
        return
    if not progression.choose(item):
        return
    for button in reward_buttons:
        button.hide()
        button.queue_free()
    reward_buttons.clear()
    _apply_item_effects(item)
    _update_hud()
    if progression.pending_upgrades > 0:
        _show_upgrade_choices()
        return
    _open_shop()

func _apply_item_effects(item: UpgradeItem) -> void:
    combat.damage_bonus = progression.bonus(Stat.DAMAGE)
    combat.attack_rate = progression.multiplier(Stat.ATTACK_SPEED)
    combat.range_multiplier = progression.multiplier(Stat.SWING_RANGE)
    arsenal.damage_bonus = combat.damage_bonus
    arsenal.attack_rate = combat.attack_rate
    arsenal.range_multiplier = combat.range_multiplier
    if item.stat == Stat.CAPACITY:
        capacity += item.amount
        attached_count += item.amount
    _update_stranded_state()

func _open_shop() -> void:
    reward_screen = false
    reward_overlay.hide()
    reward_title.hide()
    reward_subtitle.hide()
    stats_panel.hide()
    shop_screen = true
    shop.open(current_stage, stranded)
    arsenal_menu.show_shop(current_stage, current_stage == ROUND_LENGTH, shop, arsenal)
    _update_hud()

func _buy_offer(offer: BananaShop.Offer) -> void:
    if not shop_screen or not shop.offers.has(offer):
        return
    if shop.status(offer, arsenal) == BananaShop.Status.FULL:
        replacement_offer = offer
        arsenal_menu.show_replacement(offer)
        return
    _purchase_offer(offer)

func _replace_weapon(index: int) -> void:
    if replacement_offer != null:
        _purchase_offer(replacement_offer, index)

func _cancel_replacement() -> void:
    replacement_offer = null
    arsenal_menu.show_replacement(null)

func _purchase_offer(offer: BananaShop.Offer, replace_slot: int = -1) -> void:
    if not shop_screen or not shop.buy(offer, arsenal, progression, replace_slot):
        return
    _cancel_replacement()
    if offer.item != null:
        _apply_item_effects(offer.item)
    weapon_slots.show_loadout(arsenal)
    arsenal_menu.refresh_shop(shop, arsenal)
    _update_hud()

func _leave_shop() -> void:
    if not shop_screen:
        return
    _cancel_replacement()
    shop_screen = false
    shop.offers.clear()
    arsenal_menu.hide()
    _advance_stage()

func _advance_stage() -> void:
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
    reward_title.text = "果园猎杀完成"
    reward_subtitle.text = "20 局全部存活　·　等级 %d　·　总击杀 %d 只\nR 重新开始" % [progression.level, total_kills]

func _clear_enemies() -> void:
    for enemy in enemies:
        if is_instance_valid(enemy):
            enemy.queue_free()
    enemies.clear()

func _clear_combat_field() -> void:
    player.modulate.a = 1.0
    combat.reset()
    arsenal.reset()
    _clear_enemies()
    for peel in peels:
        if is_instance_valid(peel):
            peel.queue_free()
    peels.clear()
    for pickup in pickups:
        pickup.queue_free()
    pickups.clear()

func _end_run(reason: String) -> void:
    game_over = true
    reward_overlay.visible = true
    reward_title.visible = true
    reward_subtitle.visible = true
    reward_title.text = "猎杀失败"
    reward_subtitle.text = "%s\n第 %d 局结束　·　等级 %d　·　总击杀 %d 只　·　R 重新开始" % [reason, current_stage, progression.level, total_kills]
    _clear_combat_field()
    _update_hud()

func _update_hud() -> void:
    if not banana_label:
        return
    banana_label.text = "挂载 %d / %d" % [attached_count, capacity]
    mount_label.text = "串上 %d\n场上 %d\n空位 %d" % [attached_count, detached_bananas.size(), empty_slots]
    var total_seconds := maxi(0, int(ceil(time_left)))
    timer_label.text = "%02d:%02d" % [floori(total_seconds / 60.0), total_seconds % 60]
    timer_label.add_theme_color_override("font_color", Color("#FF6B59") if time_left <= 8.0 else Color("#FFF1C4"))
    stage_label.text = "第 %d / %d 局" % [current_stage, ROUND_LENGTH]
    var dash_status := "就绪" if dash_cooldown <= 0.0 else "%.1f 秒" % dash_cooldown
    if stranded:
        dash_status = "失联"
    hunt_label.text = "本局击杀 %d\n猴子肉 %d\n冲刺 %s　·　香蕉皮 %d" % [stage_kills, shop.meat, dash_status, peel_charges]
    var xp_needed := progression.xp_to_level()
    xp_label.text = "等级 %d    %d / %d XP" % [progression.level, progression.xp, xp_needed]
    xp_bar_fill.size = Vector2(XP_BAR_WIDTH * progression.xp / xp_needed, 7)
    pending_label.text = "待选升级 %d" % progression.pending_upgrades
    pending_label.visible = progression.pending_upgrades > 0 and not game_over
    if stats_panel.visible:
        stats_label.text = "\n".join([
            "角色属性",
            "斩击伤害   %d / %d" % [1 + combat.damage_bonus, 2 + combat.damage_bonus],
            "出刀速度   %d%%" % (100 + progression.bonus(Stat.ATTACK_SPEED)),
            "移动速度   %.0f" % _walk_speed(),
            "斩击范围   %.0f / %.0f" % [HuntCombat.BASE_RANGE * combat.range_multiplier, HuntCombat.FINISHER_RANGE * combat.range_multiplier],
            "挂载上限   %d" % capacity,
            "经验拾取   %.0f" % _pickup_range(),
        ])

func _show_toast(message: String) -> void:
    if toast_label:
        if toast_tween and toast_tween.is_valid():
            toast_tween.kill()
        toast_label.text = message
        toast_label.modulate.a = 1.0
        toast_tween = create_tween()
        toast_tween.tween_interval(1.15)
        toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.45)












