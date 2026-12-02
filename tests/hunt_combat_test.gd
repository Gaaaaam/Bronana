extends SceneTree

const Enemy := preload("res://scripts/entities/enemy.gd")
const Monkey := preload("res://scripts/entities/chaser_monkey.gd")
const Game := preload("res://scripts/main.gd")
const SCENE := preload("res://scenes/main.tscn")
const GRAFT_STRAP := preload("res://resources/upgrades/graft_strap.tres")

var game: Game
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(condition: bool, label: String) -> void:
    if condition:
        print("PASS ", label)
    else:
        failures += 1
        push_error(label)

func _mouse_click(target: Vector2) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.pressed = true
    event.position = game.get_canvas_transform() * target
    game._unhandled_input(event)

func _press_key(key: Key) -> void:
    var event := InputEventKey.new()
    event.keycode = key
    event.pressed = true
    game._unhandled_input(event)

func _spawn(offset: Vector2, kind: String = "monkey") -> Enemy:
    game._spawn_enemy(kind)
    var enemy := game.enemies.back() as Enemy
    enemy.position = game.player.position + offset
    return enemy

func _run() -> void:
    game = SCENE.instantiate()
    root.add_child(game)
    current_scene = game
    game.set_process(false)
    game._select_starting_weapon(preload("res://resources/weapons/orchard_blade.tres"))
    await process_frame
    _test_slashes()
    _test_dash()
    _test_countdown()
    _test_failure()
    _press_key(KEY_R)
    await process_frame
    await process_frame
    var fresh := current_scene as Game
    _check(is_instance_valid(fresh) and fresh.starter_screen and fresh.arsenal.slots.is_empty() and fresh.shop.meat == 0 and fresh.current_stage == 1 and not fresh.game_over and fresh.total_kills == 0 and fresh.progression.level == 1 and fresh.capacity == 10, "R resets weapons, currency, and progression")
    if is_instance_valid(fresh):
        game = fresh
        game.set_process(false)
        game._select_starting_weapon(preload("res://resources/weapons/orchard_blade.tres"))
        _test_final_stage()
        game.queue_free()
    quit(1 if failures else 0)

func _test_slashes() -> void:
    game._clear_enemies()
    var center := game.player.global_position
    var in_front := _spawn(Vector2(66, 0)) as Monkey
    var behind := _spawn(Vector2(-55, 0))
    var outside := _spawn(Vector2(122, 0), "gorilla")
    var aim := center + Vector2.RIGHT * 150
    in_front.begin_grab(game.player, center)
    _mouse_click(aim)
    _check(in_front.health == 1 and in_front.grab_target == null and in_front.is_fleeing, "aimed hit wounds and interrupts a grab")
    _check(behind.health == 2 and outside.health == 5 and game.stage_kills == 0, "first slash respects both cone and range")
    _mouse_click(aim)
    _check(in_front.health == 1 and game.combat.combo_step == 1, "attack cooldown rejects an immediate repeat")
    game.combat.tick(0.26, center, aim, true, false)
    _mouse_click(aim)
    _check(in_front.is_defeated and game.stage_kills == 1 and game.total_kills == 1, "second hit counts the kill immediately")
    game.combat.tick(0.26, center, aim, true, false)
    _mouse_click(aim)
    _check(game.combat.combo_step == 3 and outside.health == 3 and game.stage_kills == 1, "finisher reaches farther and cannot double count a falling target")
    game.combat.tick(0.80, center, aim, true, false)
    _mouse_click(aim)
    _check(game.combat.combo_step == 1 and outside.health == 3, "expired combo restarts at the first strike")

func _test_dash() -> void:
    game._clear_enemies()
    var center := game.player.position
    var monkey := _spawn(Vector2(-42, 0)) as Monkey
    monkey.begin_grab(game.player, game.player.closest_fruit_point(monkey.position))
    monkey.remaining = 0.0
    _press_key(KEY_SHIFT)
    _check(game.dash_time > 0.0 and game.dash_cooldown > 0.0, "Shift starts a dash and its cooldown")
    game._resolve_interactions()
    _check(game.attached_count == 10 and monkey.action == Monkey.Action.MISS, "a closing grab misses during dash")
    game._clear_enemies()
    game._process(0.08)
    _check(game.player.position.distance_to(center) >= 60.0, "dash moves faster than walking")

func _test_countdown() -> void:
    game._clear_enemies()
    game.spawn_clock = 1.0
    game._process(0.02)
    _check(not game.reward_screen and game.enemies.is_empty(), "an empty arena leaves the countdown running")
    _spawn(Vector2(235, 0))
    game.time_left = 0.01
    game._process(0.02)
    _check(not game.reward_screen and game.shop_screen and game.current_stage == 1 and game.time_left == 0.0 and game.total_kills == 1, "surviving the timer opens the shop with enemies alive and no upgrade")
    game._leave_shop()
    game._clear_enemies()
    game._detach_banana()
    game.attached_count = 0
    game._update_stranded_state()
    game.progression.gain_xp(game.progression.xp_to_level() - game.progression.xp)
    game.time_left = 0.01
    game._process(0.02)
    _check(game.reward_screen and not game.game_over and game.detached_bananas.size() == 1, "a detached survivor is enough to clear the timer")
    var graft_index := game.progression.options.find(GRAFT_STRAP)
    _check(graft_index >= 0, "a stranded bunch is offered the graft strap")
    if graft_index >= 0:
        game.reward_buttons[graft_index].pressed.emit()
    game._leave_shop()
    _check(game.current_stage == 3 and not game.stranded and game.attached_count == 1 and game.capacity == 11, "the graft strap restores the stranded bunch")

func _test_failure() -> void:
    game._clear_enemies()
    game.progression.gain_xp(game.progression.xp_to_level())
    game._consume_banana(game.detached_bananas[0])
    game._consume_banana(game.player)
    game._process(0.02)
    _check(game.game_over and not game.reward_screen and not game.shop_screen and game.reward_buttons.is_empty() and game.time_left > 0.0, "losing all bananas ends the run without upgrades or shopping")

func _test_final_stage() -> void:
    game.current_stage = Game.ROUND_LENGTH
    game._begin_stage()
    game.time_left = 0.01
    game._process(0.02)
    _check(game.shop_screen and not game.reward_screen and game.current_stage == Game.ROUND_LENGTH, "final countdown opens the last shop without a pending upgrade")
    game._leave_shop()
    _check(game.round_complete, "leaving the final shop completes the run")
    var charges := game.peel_charges
    _press_key(KEY_Q)
    _check(game.peel_charges == charges and game.peels.is_empty(), "round completion blocks combat input")
