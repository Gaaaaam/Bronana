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
    game._detach_banana()
    game._detach_banana()
    _check(game.attached_count == 8 and game.empty_slots == 2, "two detachments free two mounts")
    var leftover: Node2D = game.detached_bananas[0]
    var selected: Node2D = game.detached_bananas[1]
    game._finish_stage()
    _check(not game.reward_buttons[0].disabled, "free mounts enable regrowth without losses")
    game.reward_buttons[0].pressed.emit()
    _check(game.current_stage == 2 and game.detached_bananas.size() == 2 and game.empty_slots == 1, "regrow fills one mount, preserves both field bananas across stages")
    _check(game.mount_label.text == "串上 9\n场上 2\n空位 1", "HUD separates field count from capacity")
    leftover.position = game.player.position + Vector2.RIGHT * 30
    selected.position = game.player.position + Vector2.RIGHT * 10
    game._recall_nearest_banana()
    _check(game.attached_count == 10 and game.detached_bananas == [leftover], "nearest chosen banana fills the last mount")
    game._recall_nearest_banana()
    _check(game.empty_slots == 0 and game.detached_bananas == [leftover] and not leftover.is_queued_for_deletion(), "full bunch leaves unselected banana alive")
    game._consume_banana(leftover)
    _check(game.detached_bananas.is_empty() and game.empty_slots == 0, "field loss does not free a second mount")
    game._consume_banana(game.player)
    _check(game.empty_slots == 1, "attached loss frees a mount")
    _check(not game._can_grab_player(), "a recent bite protects the remaining attached fruit")
    game.stage_kills = game.target_goal
    game._finish_stage()
    game.reward_buttons[0].pressed.emit()
    _check(game.attached_count == game.capacity and game.peel_charges == 5, "objective bonus becomes two peels if the reward fills the last mount")
    game._validate_resource_state()
    _check(not game.resource_error_reported, "mount invariant holds")
    game.queue_free()
    quit(1 if failed else 0)
