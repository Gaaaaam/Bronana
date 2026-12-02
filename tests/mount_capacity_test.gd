extends SceneTree

var failed := false

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, label: String) -> void:
    if ok:
        print("PASS ", label)
    else:
        failed = true
        push_error(label)

func _run() -> void:
    var game = preload("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    game.set_process(false)
    game._select_starting_weapon(preload("res://resources/weapons/orchard_blade.tres"))
    game._detach_banana()
    game._detach_banana()
    _check(game.attached_count == 8 and game.empty_slots == 2, "two detachments free two mounts")
    var leftover: Node2D = game.detached_bananas[0]
    var selected: Node2D = game.detached_bananas[1]
    game._finish_stage()
    game._leave_shop()
    _check(game.current_stage == 2 and game.detached_bananas.size() == 2 and game.empty_slots == 2 and game.reward_buttons.is_empty(), "clearing without a level preserves both field bananas")
    _check(game.mount_label.text == "串上 8\n场上 2\n空位 2", "HUD separates field count from capacity")
    leftover.position = game.player.position + Vector2.RIGHT * 30
    selected.position = game.player.position + Vector2.RIGHT * 10
    game._recall_nearest_banana()
    _check(game.attached_count == 9 and game.detached_bananas == [leftover], "recall picks only the nearest banana")
    # Simulate an already full bunch with an extra detached banana on the field.
    game.attached_count = game.capacity
    game._recall_nearest_banana()
    _check(game.empty_slots == 0 and game.detached_bananas == [leftover] and not leftover.is_queued_for_deletion(), "full bunch leaves unselected banana alive")
    game._consume_banana(leftover)
    _check(game.detached_bananas.is_empty() and game.empty_slots == 0, "field loss does not free a second mount")
    game._consume_banana(game.player)
    _check(game.empty_slots == 1, "attached loss frees a mount")
    _check(not game._can_grab_player(), "a recent bite protects the remaining attached fruit")
    game._finish_stage()
    game._leave_shop()
    _check(game.attached_count == 9 and game.capacity == 10, "the next wave does not grant a free banana")
    game._validate_resource_state()
    _check(not game.resource_error_reported, "mount invariant holds")
    game.queue_free()
    quit(1 if failed else 0)
