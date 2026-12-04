extends SceneTree

const Game := preload("res://scripts/main.gd")
const Gorilla := preload("res://scripts/entities/gorilla.gd")
const Monkey := preload("res://scripts/entities/chaser_monkey.gd")
const STEP := 1.0 / 60.0
var failed := false
var game: Game

func _initialize() -> void:
    call_deferred("_run")

func _check(condition: bool, label: String) -> void:
    if condition:
        print("PASS ", label)
    else:
        failed = true
        push_error(label)

func _fresh(kind: String) -> Node2D:
    if game:
        game.free()
    game = preload("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    game.set_process(false)
    game._clear_enemies()
    game.spawn_clock = INF
    game._spawn_enemy(kind)
    var actor := game.enemies[0]
    actor.position = Vector2(480, 320)
    return actor

func _place(point: Vector2) -> void:
    game._place_peel()
    game.peels.back().position = point

func _elite_slide(direction: Vector2, offset: Vector2, sprint: bool) -> float:
    var elite := _fresh("gorilla") as Gorilla
    game.player.position = elite.position + direction * (160.0 if sprint else 265.0)
    elite.cues_enabled = false
    if sprint:
        for frame in 120:
            game._update_world(STEP)
            if elite.sweep_from.is_finite() and elite.elapsed >= 0.16:
                break
    else:
        game._update_world(STEP)
    _place(elite.position + offset)
    game._resolve_interactions()
    var contact := elite.position
    _check(elite.phase == Gorilla.Phase.BRAKE and not elite.sweep_from.is_finite() and game.goal_progress == 1, "direct peel cancels sweep exactly once")
    _check(elite.slip_velocity.normalized().dot(direction) > 0.999 and elite.reaction_view == Gorilla.Directions.view(direction), "incoming %s offset %s: velocity and pose agree" % [direction, offset])
    game.player.position = contact + direction * 36.0
    for frame in 38:
        game._process(STEP)
    var travel := elite.position - contact
    _check(travel.dot(direction) > 0.0 and absf(travel.cross(direction)) < 0.1 and game.attached_count == 10, "forward fall never bites the bunch")
    return travel.length()

func _hop(land_on_peel: bool) -> void:
    var runner := _fresh("monkey") as Monkey
    var start := runner.position
    var end := start + Vector2.RIGHT * 200.0
    runner.clear_lane(end)
    var peel_position := end if land_on_peel else start.lerp(end, 0.5)
    _place(peel_position)
    for frame in 26:
        game._process(STEP)
        if runner.action == Monkey.Action.YIELD_LANE and not runner.can_be_bowled() and runner.position.distance_to(peel_position) < 30.0:
            _check(game.peels.size() == 1 and game.goal_progress == 0, "airborne overlap does not spend the peel")
    _check((runner.action == Monkey.Action.FALL) == land_on_peel and game.goal_progress == int(land_on_peel) and game.peels.size() == int(not land_on_peel), "only landing within peel radius trips the runner")

func _monkey_cases() -> void:
    var runner := _fresh("monkey") as Monkey
    runner.tick(STEP, runner.position + Vector2.LEFT * 100.0)
    runner.tick(STEP, runner.position + Vector2.RIGHT * 100.0)
    runner.tick(STEP, runner.position)
    runner.slip_from(runner.position)
    _check(runner.slip_velocity.is_zero_approx() and not runner.bowling, "stationary pivot ignores stale heading")
    runner = _fresh("monkey") as Monkey
    runner.tick(STEP, runner.position + Vector2.LEFT * 100.0)
    runner.knocked_down(Vector2.RIGHT)
    var contact := runner.position
    runner.tick(0.06, Vector2.ZERO)
    _check(runner.position.x > contact.x and runner.pose.flip_h and runner.pose.frame == Monkey.Cell.PIVOT and runner.pose.rotation > 0.0 and not runner.bowling, "front-on hit recoils backwards shoulder-first, not a second belly skid")
    runner = _fresh("monkey") as Monkey
    game._detach_banana()
    runner.carry(game.detached_bananas[0], runner.position + Vector2.UP * 160.0)
    runner.tick(STEP, Vector2.ZERO)
    runner.slip_from(runner.position + Vector2.RIGHT * 20.0)
    _check(runner.slip_velocity.is_equal_approx(Vector2.UP * 325.0) and runner.bowling and runner.cargo == null, "running carrier drops fruit and bowls along movement at normal monkey slide speed")

func _run() -> void:
    for direction: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2(1,-1).normalized()]:
        var walk := _elite_slide(direction, Vector2.ZERO, false)
        var central := _elite_slide(direction, direction * 35.0, true)
        var left := _elite_slide(direction, direction.orthogonal() * 45.0, true)
        var right := _elite_slide(direction, -direction.orthogonal() * 45.0, true)
        var coincident := _elite_slide(direction, Vector2.ZERO, true)
        _check(central > walk + 20.0 and absf(central - left) < 1.0 and absf(left - right) < 1.0 and absf(central - coincident) < 1.0, "rush slides farther than walk; peel offset does not steer or accelerate it")
    _hop(true)
    _hop(false)
    _monkey_cases()
    game.free()
    quit(int(failed))
