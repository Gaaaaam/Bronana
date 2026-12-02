extends SceneTree

const Game := preload("res://scripts/main.gd")
const Enemy := preload("res://scripts/entities/enemy.gd")
const Progression := preload("res://scripts/progression/run_progression.gd")
const Item := preload("res://scripts/progression/upgrade_item.gd")
const Pickup := preload("res://scripts/entities/hunt_pickup.gd")
const Stat = Item.Stat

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

func _run() -> void:
    game = preload("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    game.set_process(false)
    game._select_starting_weapon(preload("res://resources/weapons/orchard_blade.tres"))
    _test_pickup_and_no_upgrade()
    _test_multiple_level_upgrades()
    _test_stat_wiring()
    _test_final_upgrade()
    game.queue_free()
    quit(1 if failures else 0)

func _spawn_and_defeat(kind: String, offset: Vector2) -> Enemy:
    game._spawn_enemy(kind)
    var enemy := game.enemies.back() as Enemy
    enemy.position = game.player.position + offset
    enemy.take_damage(enemy.health, Vector2.RIGHT, 0.0, 0.15)
    return enemy

func _test_pickup_and_no_upgrade() -> void:
    game._clear_enemies()
    var monkey := _spawn_and_defeat("monkey", Vector2(60, 0))
    _spawn_and_defeat("gorilla", Vector2(180, 0))
    monkey.take_damage(1, Vector2.RIGHT, 0.0, 0.15)
    var fruits := game.pickups.filter(func(drop: Pickup) -> bool: return drop.kind == Pickup.Kind.EXPERIENCE)
    _check(fruits.size() == 2 and fruits[0].amount == 1 and fruits[1].amount == 3, "each defeated enemy drops one fruit with its own XP value")
    _check(game.progression.xp == 0, "defeat alone grants no XP")
    game._process(0.016)
    _check(game.progression.xp == 1 and game.pickups.size() == 2, "only fruit within range grants XP")
    game.time_left = 0.01
    game._process(0.02)
    _check(game.current_stage == 1 and game.shop_screen and not game.reward_screen and game.reward_buttons.is_empty(), "a wave without a level-up goes directly to the shop")
    game._leave_shop()
    _check(game.current_stage == 2 and game.progression.xp == 1 and game.pickups.is_empty(), "collected XP carries over and stray drops expire")

func _test_multiple_level_upgrades() -> void:
    game._clear_enemies()
    for i in range(4):
        _spawn_and_defeat("gorilla", Vector2(35 + 8 * i, 0))
    game._process(0.016)
    _check(game.progression.level == 3 and game.progression.xp == 1 and game.progression.pending_upgrades == 2, "excess XP earns two levels and preserves the remainder")
    _check(not game.reward_screen and game.reward_buttons.is_empty(), "upgrading during a wave keeps combat active")
    game.time_left = 0.01
    game._process(0.02)
    _check(game.reward_screen and game.reward_buttons.size() == 3 and game.progression.options.size() == 3, "clearing with upgrades shows three choices")
    var draft := game.progression.options
    _check(draft[0] != draft[1] and draft[0] != draft[2] and draft[1] != draft[2], "the three choices are distinct items")
    var old_button := game.reward_buttons[0]
    var chosen := draft[0]
    old_button.pressed.emit()
    _check(game.progression.pending_upgrades == 1 and game.reward_screen and game.current_stage == 2 and game.reward_buttons.size() == 3, "the first choice consumes one slot and rolls a second draft")
    _check(game.progression.bonus(chosen.stat) == chosen.amount, "the chosen item changes its stat immediately")
    old_button.pressed.emit()
    _check(game.progression.pending_upgrades == 1, "a callback from a previous level cannot consume the next choice")
    game.reward_buttons[1].pressed.emit()
    _check(not game.reward_screen and game.shop_screen and game.current_stage == 2 and game.progression.pending_upgrades == 0 and game.progression.xp == 1, "the last choice opens the shop and keeps XP")
    game._leave_shop()

func _test_stat_wiring() -> void:
    # Exercise each stat through the stage UI once, with a known item in each draft.
    game.progression = Progression.new()
    game.capacity = 10
    game.attached_count = 10
    for item in Progression.CATALOG:
        game.progression.gain_xp(game.progression.xp_to_level())
        game.progression.options.append(item)
        game._finish_stage()
        game.reward_buttons[0].pressed.emit()
        game._leave_shop()
    _check(game.combat.damage_bonus == 1 and game.arsenal.damage_bonus == 1 and is_equal_approx(game.arsenal.attack_rate, 1.12), "damage and attack speed reach manual and automatic attacks")
    _check(is_equal_approx(game.arsenal.range_multiplier, 1.12) and is_equal_approx(game._walk_speed(), Game.BASE_MOVE_SPEED * 1.08), "range and movement stats feed their gameplay values")
    _check(game.capacity == 11 and game.attached_count == 11 and game._pickup_range() == Game.BASE_PICKUP_RANGE + 18.0, "capacity and pickup upgrades affect the bunch and collection radius")
    game._clear_enemies()
    _spawn_and_defeat("monkey", Vector2(0, Game.BASE_PICKUP_RANGE + 10.0))
    game._process(0.016)
    _check(game.progression.xp == 1, "the pickup upgrade collects fruit outside the original radius")

func _test_final_upgrade() -> void:
    game.current_stage = Game.ROUND_LENGTH
    game._begin_stage()
    game.progression.gain_xp(game.progression.xp_to_level())
    game.time_left = 0.01
    game._process(0.02)
    _check(game.reward_screen and not game.round_complete and game.reward_buttons.size() == 3, "the final wave offers its pending upgrade")
    game.reward_buttons[0].pressed.emit()
    _check(game.shop_screen and not game.round_complete and game.progression.pending_upgrades == 0, "the final upgrade still leads to the shop")
    game._leave_shop()
    _check(game.round_complete and game.current_stage == Game.ROUND_LENGTH, "the last shop leads to run summary")
