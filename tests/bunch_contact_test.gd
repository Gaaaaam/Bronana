extends SceneTree

const Monkey := preload("res://scripts/entities/chaser_monkey.gd")
var game
var failed := false

func _initialize() -> void:
    call_deferred("_run")

func _check(condition: bool, label: String) -> void:
    if condition:
        print("PASS ", label)
    else:
        failed = true
        push_error(label)

func _press(key: Key) -> void:
    var event := InputEventKey.new()
    event.keycode = key
    event.pressed = true
    game._unhandled_input(event)

func _run() -> void:
    game = preload("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    game.set_process(false)
    game._select_starting_weapon(preload("res://resources/weapons/orchard_blade.tres"))
    game._clear_enemies()
    game._spawn_enemy()
    var monkey: Monkey = game.enemies[0]
    var center: Vector2 = game.player.global_position
    monkey.global_position = center + Vector2(-68, 8)
    _press(KEY_SPACE)
    game.detached_bananas[0].position = center + Vector2.RIGHT * 100
    game._resolve_interactions()
    _check(game.attached_count == 9 and game.player.visible_fingers == 5 and monkey.grab_target == game.player, "nine attached: monkey reaches for left outer fruit")
    var direction := monkey.grab_direction
    _press(KEY_SPACE)
    game.detached_bananas[1].position = center + Vector2.RIGHT * 90
    game._update_world(Monkey.REACH_TIME + 0.01)
    game._resolve_interactions()
    _check(monkey.action == Monkey.Action.MISS and game.attached_count == 8 and game.player.visible_fingers == 4, "nine to eight during windup: same hand closes on empty space")
    game._update_world(Monkey.MISS_TIME + 0.01)
    game._resolve_interactions()
    _check(monkey.action == Monkey.Action.CRAWL, "absent left edge no longer triggers a reach")
    _press(KEY_E)
    game._resolve_interactions()
    _check(game.attached_count == 9 and game.player.visible_fingers == 5 and monkey.action == Monkey.Action.REACH and monkey.grab_direction.is_equal_approx(direction), "eight to nine restores fruit at the original strike position")
    game._update_world(Monkey.REACH_TIME + 0.01)
    game._resolve_interactions()
    _check(monkey.action == Monkey.Action.EAT and game.attached_count == 8 and game.empty_slots == 2, "same monkey and same strike now consume exactly one")
    _press(KEY_E)
    _check(game.attached_count == 9 and game.player.visible_fingers == 5 and game.player.touches_sweep(center + Vector2(-68, 8), center + Vector2(-68, 8) + direction * Monkey.PALM_REACH), "returning the last field banana restores the edible edge")
    game._clear_enemies()
    var tips := [Vector2(-52, 6), Vector2(52, 6), Vector2(-32, 30), Vector2(32, 30), Vector2(0, 38)]
    for attached in range(9, 0, -1):
        var visible := ceili(attached * 0.5)
        var matches: bool = game.player.visible_fingers == visible
        for index in tips.size():
            var tip: Vector2 = center + tips[index]
            var contact: bool = game.player.touches_sweep(tip, tip + Vector2.DOWN)
            matches = matches and contact == (index >= 5 - visible)
        _check(matches, "outer-to-center contact matches visible fingers at %d attached" % attached)
        if attached > 1:
            _press(KEY_SPACE)
    game._consume_banana(game.player)
    game._resolve_interactions()
    _check(game.stranded and game.player.visible_fingers == 0 and not game.player.closest_fruit_point(center).is_finite() and not game.player.touches_sweep(center, center + Vector2.DOWN * 50), "stranded stem has no edible contact")
    game.queue_free()
    quit(1 if failed else 0)
