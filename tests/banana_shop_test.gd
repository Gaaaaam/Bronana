extends SceneTree

const Game := preload("res://scripts/main.gd")
const Enemy := preload("res://scripts/entities/enemy.gd")
const Shop := preload("res://scripts/progression/banana_shop.gd")
const Pickup := preload("res://scripts/entities/hunt_pickup.gd")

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
    _test_starter()
    _test_automatic_attacks_and_meat()
    _test_shop()
    game.queue_free()
    quit(1 if failures else 0)

func _test_starter() -> void:
    game._process(1.0)
    _check(game.starter_screen and game.time_left == Game.STAGE_TIME and game.enemies.is_empty(), "time and enemies wait for the starting choice")
    _check(game.weapon_slots.names.size() == 6 and game.arsenal.slots.is_empty(), "six visible slots start empty")
    var starter := game.arsenal_menu.starter_buttons[1]
    starter.pressed.emit()
    starter.pressed.emit()
    _check(not game.starter_screen and not game.enemies.is_empty() and game.arsenal.slots.size() == 1 and game.shop.meat == 0, "one free starter equips and opens the first wave")

func _spawn(offset: Vector2, kind: String = "monkey") -> Enemy:
    game._spawn_enemy(kind)
    var enemy := game.enemies.back() as Enemy
    enemy.position = game.player.position + offset
    return enemy

func _test_automatic_attacks_and_meat() -> void:
    game._clear_enemies()
    var too_far := _spawn(Vector2(168, 0))
    game.arsenal.tick(0.02, game.player.global_position, game.enemies, true)
    _check(too_far.health == 2 and game.arsenal.slots[0].cooldown == 0.0, "a ranged check never wastes a ready attack")
    too_far.position = game.player.position + Vector2(155, 8)
    var target := _spawn(Vector2(85, 0), "gorilla")
    var flank := _spawn(Vector2(90, 55))
    game._process(0.01)
    _check(target.health == 3 and too_far.is_defeated and flank.health == 2, "the spear fires without a click and pierces aligned enemies")
    _check(game.arsenal.slots[0].effect_left > 0.0, "the attack starts its sprite animation")
    game._process(0.12)
    _check(target.health == 3, "the weapon waits for its independent cooldown")
    var dropped_meat := game.pickups.filter(func(drop: Pickup) -> bool: return drop.kind == Pickup.Kind.MONKEY_MEAT)
    _check(dropped_meat.size() == 1 and dropped_meat[0].amount == 1 and game.shop.meat == 0, "a kill spawns one meat pickup without immediately crediting the wallet")
    game.player.position = dropped_meat[0].position
    game._collect_pickups()
    _check(game.shop.meat == 1 and game.progression.xp == 1, "moving into pickup range collects meat and XP")

func _test_shop() -> void:
    game.time_left = 0.01
    game._process(0.02)
    _check(game.shop_screen and not game.reward_screen and game.shop.offers.size() == 4, "survival opens the shop with two weapons and two items")
    var weapon := game.shop.offers[0]
    var weapon_button := game.arsenal_menu.offer_buttons[0]
    _check(weapon_button.disabled, "unaffordable prices are disabled")
    weapon_button.pressed.emit()
    _check(game.shop.meat == 1 and game.arsenal.slots.size() == 1 and not weapon.sold, "a blocked purchase does not spend currency")
    game.shop.meat = 40
    game.arsenal_menu.refresh_shop(game.shop, game.arsenal)
    weapon_button.pressed.emit()
    weapon_button.pressed.emit()
    _check(game.shop.meat == 40 - weapon.price and game.arsenal.slots.size() == 2 and weapon.sold and game.arsenal.slots.back().definition == weapon.weapon, "a purchased weapon occupies a slot and is charged once")
    while game.arsenal.slots.size() < 6:
        game.arsenal.equip(Shop.STARTERS[0])
    game.arsenal_menu.refresh_shop(game.shop, game.arsenal)
    var remaining := game.shop.meat
    var replacement := game.shop.offers[1]
    var previous_weapon := game.arsenal.slots[4].definition
    game.arsenal_menu.offer_buttons[1].pressed.emit()
    _check(game.replacement_offer == replacement and game.arsenal_menu.loadout.selectors[4].visible and game.shop.meat == remaining, "a full arsenal presents a slot choice before taking money")
    game.arsenal_menu.replacement_cancel_button.pressed.emit()
    _check(game.replacement_offer == null and game.arsenal.slots[4].definition == previous_weapon and game.shop.meat == remaining, "cancelling replaces nothing and costs nothing")
    game.arsenal_menu.offer_buttons[1].pressed.emit()
    game._replace_weapon(6)
    _check(game.replacement_offer == replacement and game.shop.meat == remaining, "an invalid replacement slot costs nothing")
    game.arsenal_menu.loadout.selectors[4].pressed.emit()
    remaining -= replacement.price
    _check(game.replacement_offer == null and game.arsenal.slots.size() == 6 and game.shop.meat == remaining and game.arsenal.slots[4].definition == replacement.weapon, "confirming a slot replaces exactly one weapon and debits once")
    var item := game.shop.offers[2]
    game.arsenal_menu.offer_buttons[2].pressed.emit()
    _check(item.sold and game.shop.meat == remaining - item.price and game.progression.bonus(item.item.stat) == item.item.amount and game.progression.pending_upgrades == 0, "buying a stat item upgrades without consuming a level")
    game.arsenal_menu.continue_button.pressed.emit()
    _check(game.current_stage == 2 and game.arsenal.slots.size() == 6 and game.shop.meat == remaining - item.price and game.shop.offers.is_empty(), "continuing keeps loadout and wallet and closes the shop")
