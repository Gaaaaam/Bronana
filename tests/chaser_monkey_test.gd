extends SceneTree

const Monkey = preload("res://scripts/entities/chaser_monkey.gd")
var game
var failed := false

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, label: String) -> void:
    if not ok:
        failed = true
        push_error(label)
    else:
        print("PASS ", label)

func _run() -> void:
    game = preload("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    game.set_process(false)
    game._clear_enemies()
    game._spawn_enemy()
    var m: Monkey = game.enemies[0]
    var center: Vector2 = game.player.position
    m.position = center - Vector2(45, 0)
    game._update_world(0.016)
    game._resolve_interactions()
    _check(m.action == Monkey.Action.REACH and game.attached_count == 10, "reach telegraphs before loss")
    _check(m.pose.frame == Monkey.Cell.WINDUP and m.pose.texture == m.pose.SIDE, "windup faces target")
    game._update_world(0.13)
    game._resolve_interactions()
    _check(m.pose.frame == Monkey.Cell.SNATCH and game.empty_slots == 0, "extended palm before closure")
    game.player.position = center + Vector2(40, 0)
    game._update_world(0.21)
    game._resolve_interactions()
    _check(m.action == Monkey.Action.MISS and game.empty_slots == 0, "dodge on closure")
    game._update_world(0.17)
    game.player.position = center
    game._resolve_interactions()
    game._update_world(0.21)
    game._resolve_interactions()
    game._resolve_interactions()
    _check(m.action == Monkey.Action.EAT and game.attached_count == 9 and game.empty_slots == 1, "single attached loss on closure")
    _check(m.pose.frame == Monkey.Cell.BITE, "successful closure displays banana")
    var meal_position := m.position
    game._update_world(0.59)
    _check(m.position == meal_position and m.action == Monkey.Action.EAT, "stationary meal")
    game._update_world(0.02)
    game._detach_banana()
    var bait: Node2D = game.detached_bananas[0]
    m.position = bait.position
    game._resolve_interactions()
    game._recall_nearest_banana()
    await process_frame
    game._update_world(0.21)
    game._resolve_interactions()
    _check(m.action == Monkey.Action.MISS and game.empty_slots == 1, "recalled target cannot be consumed")
    game._update_world(0.17)
    game._detach_banana()
    _check(game.empty_slots == 2, "detachment frees its mount before the monkey closes")
    m.position = game.detached_bananas[0].position
    game._resolve_interactions()
    game._update_world(0.21)
    game._resolve_interactions()
    _check(m.action == Monkey.Action.CARRY and game.detached_bananas == [m.cargo] and game.empty_slots == 2, "ground grab secures a live field banana on closure")
    m.position = m.feeding_point
    game._update_world(0.01)
    game._update_world(Monkey.MEAL_TIME)
    game._resolve_interactions()
    _check(m.action == Monkey.Action.EAT and game.detached_bananas.is_empty(), "completed meal consumes cargo once")
    game._update_world(0.61)
    m.position = center - Vector2(32, 0)
    game._update_world(0.01)
    game._resolve_interactions()
    game._place_peel()
    game._update_world(0.21)
    game._resolve_interactions()
    _check(m.action == Monkey.Action.FALL and game.goal_progress == 1 and game.empty_slots == 2, "peel beats closure")
    _check(m.pose.frame == Monkey.Cell.SKID, "slip begins with splayed paws")
    var slide_start := m.position
    game._update_world(0.12)
    game._resolve_interactions()
    _check(m.position.x > slide_start.x and not m.is_dead, "visible forward slide")
    game._update_world(0.08)
    _check(m.pose.frame == Monkey.Cell.BELLY, "belly lands before despawn")
    game._update_world(0.28)
    game._cleanup_entities()
    _check(game.enemies.is_empty() and game.goal_progress == 1, "single slip followed by exit")
    game._spawn_enemy()
    m = game.enemies[0]
    m.tick(0.01, m.position + Vector2.RIGHT * 100)
    m.tick(0.01, m.position + Vector2.LEFT * 100)
    var pivot := m.position
    _check(m.action == Monkey.Action.TURN, "reverse initiates turn")
    m.tick(0.24, pivot + Vector2.LEFT * 100)
    _check(m.position == pivot and m.facing.is_equal_approx(Vector2.LEFT) and m.rotation == 0, "grounded pivot")
    _check(m.pose.texture == m.pose.SIDE and m.pose.flip_h, "left profile mirrored after turn")
    game.queue_free()
    quit(1 if failed else 0)
