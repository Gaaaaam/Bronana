extends SceneTree

const Game := preload("res://scripts/main.gd")
const Tier := preload("res://scripts/progression/gear_tier.gd")
const Shop := preload("res://scripts/progression/banana_shop.gd")
const Progression := preload("res://scripts/progression/run_progression.gd")
const Weapon := preload("res://scripts/weapons/weapon_definition.gd")
const Item := preload("res://scripts/progression/upgrade_item.gd")
const Enemy := preload("res://scripts/entities/enemy.gd")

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
    _test_numeric_variants()
    _test_roll_bands()
    var game = preload("res://scenes/main.tscn").instantiate() as Game
    root.add_child(game)
    game.set_process(false)
    game._select_starting_weapon(Shop.STARTERS[0])
    _test_cards(game)
    game.queue_free()
    quit(1 if failures else 0)

func _test_numeric_variants() -> void:
    var base_weapon := Shop.STARTERS[1]
    var rare_weapon := base_weapon.at_tier(4) as Weapon
    _check(base_weapon.tier == 1 and base_weapon.damage == 2 and rare_weapon.damage == 5, "tier four raises damage without modifying the catalogue")
    _check(is_equal_approx(rare_weapon.reach, 158.0 * 1.21) and is_equal_approx(rare_weapon.interval, 1.15 * 0.76) and rare_weapon.price == 15, "tier four increases reach and price and shortens cooldown")
    _check((rare_weapon.at_tier(2) as Weapon).damage == 3, "changing a variant tier does not compound its base stats")
    var speed_item := Progression.CATALOG[1].at_tier(3) as Item
    var graft := Progression.GRAFT_STRAP.at_tier(4) as Item
    _check(speed_item.amount == 24 and speed_item.shop_price == 12 and graft.amount == 4 and graft.shop_price == 15, "item tiers increase both flat and percentage bonuses")

func _test_roll_bands() -> void:
    seed(9042)
    var cases := {1: 1, 2: 1, 3: 2, 5: 2, 6: 3, 9: 3, 10: 4, 15: 4}
    for wave: int in cases:
        var highest := 0
        for attempt in range(240):
            highest = maxi(highest, Tier.roll(wave))
        _check(highest == cases[wave], "wave %d draws from the unlocked tiers" % wave)
    for attempt in range(20):
        var draft := Progression.draw_items(3, 18, true)
        if not draft.has(Progression.GRAFT_STRAP):
            _check(false, "stranded drafts preserve the accessible tier one graft")
            return
    _check(true, "stranded drafts preserve the accessible tier one graft")

func _test_cards(game: Game) -> void:
    game._finish_stage()
    game.shop.meat = 60
    game.shop.offers.assign([
        Shop.Offer.new(Shop.STARTERS[0]),
        Shop.Offer.new(Shop.STARTERS[1].at_tier(2)),
        Shop.Offer.new(Progression.CATALOG[0].at_tier(3)),
        Shop.Offer.new(Progression.GRAFT_STRAP.at_tier(4)),
    ])
    game.arsenal_menu.show_shop(game.current_stage, false, game.shop, game.arsenal)
    for index in range(4):
        var card := game.arsenal_menu.offer_buttons[index]
        var frame := card.get_theme_stylebox("normal") as StyleBoxFlat
        _check(card.text.begins_with(Tier.label(index + 1)) and frame.border_color == Tier.color(index + 1), "tier %d has the expected label and color" % (index + 1))
    game.arsenal_menu.offer_buttons[1].pressed.emit()
    _check(game.arsenal.slots[1].definition.tier == 2 and game.weapon_slots.names[1].text.begins_with("2 级"), "purchased weapon retains its tier in the loadout")
    game.arsenal_menu.offer_buttons[3].pressed.emit()
    _check(game.capacity == 14 and game.attached_count == 14 and game.shop.meat == 37, "purchasing tier four applies its stronger stat and tier-adjusted price")
    game._leave_shop()
    game._clear_enemies()
    game._spawn_enemy("gorilla")
    var target := game.enemies[0] as Enemy
    target.position = game.player.position + Vector2(165, 0)
    game._process(0.016)
    _check(target.health == 2, "the purchased tier two spear reaches farther and applies its increased damage")
    game.progression.gain_xp(game.progression.xp_to_level())
    game.progression.options.append(Progression.CATALOG[0].at_tier(3) as Item)
    game._finish_stage()
    var upgrade := game.reward_buttons[0]
    var upgrade_frame := upgrade.get_theme_stylebox("normal") as StyleBoxFlat
    _check(upgrade.text.begins_with("3 级") and upgrade_frame.border_color == Tier.color(3), "level-up cards use the same tier palette as the shop")
