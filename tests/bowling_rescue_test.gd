extends SceneTree

const Game := preload("res://scripts/main.gd")
const Monkey := preload("res://scripts/entities/chaser_monkey.gd")
const Elite := preload("res://scripts/entities/gorilla.gd")
const Fruit := preload("res://scripts/entities/detached_banana.gd")
const STEP := 1.0 / 60.0
var game: Game
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)
    else:
        print("PASS ", label)

func _fresh() -> void:
    if game:
        game.free()
    game = preload("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    game.set_process(false)
    game._clear_enemies()
    game.player.position = Vector2(410, 360)
    game.spawn_clock = INF

func _monkey(point: Vector2) -> Monkey:
    game._spawn_enemy("monkey")
    var actor: Monkey = game.enemies.back()
    actor.position = point
    return actor

func _peel(point: Vector2) -> void:
    game.peel_cooldown = 0.0
    game._place_peel()
    game.peels.back().position = point

func _carry(actor: Monkey) -> Fruit:
    game._detach_banana()
    var fruit: Fruit = game.detached_bananas.back()
    fruit.position = actor.position
    game._resolve_interactions()
    game._update_world(Monkey.REACH_TIME)
    game._resolve_interactions()
    _check(actor.cargo == fruit and fruit.carried and not fruit.visible, "closure holds original fruit without consuming it")
    return fruit

func _ticks(count: int) -> void:
    for frame in count:
        game._process(STEP)

func _lanes(miss: bool) -> void:
    _fresh()
    var start := Vector2(535, 330)
    var slider := _monkey(start)
    var far := _monkey(start + Vector2(94, 0))
    var near := _monkey(start + Vector2(54, 0))
    for actor in [near, far]:
        actor.finish_grab(true)
    slider.tick(STEP, start + (Vector2.UP if miss else Vector2.RIGHT) * 100.0)
    _peel(start)
    game._resolve_interactions()
    _ticks(23)
    _check(game.goal_progress == 1 and game.peels.is_empty(), "one peel and one goal only")
    _check(near.action == (Monkey.Action.EAT if miss else Monkey.Action.FALL) and far.action == Monkey.Action.EAT, "miss leaves lane intact" if miss else "nearest contact wins irrespective of array order; no chain")

func _rescue() -> void:
    _fresh()
    var carrier := _monkey(Vector2(660, 355))
    var fruit := _carry(carrier)
    var original_destination := carrier.feeding_point
    game.player.position = carrier.position
    game._recall_nearest_banana()
    _check(game.attached_count == 9 and game.detached_bananas == [fruit], "E cannot recall from hands")
    var elite_origin := carrier.position - Vector2(60, 0)
    game._clear_gorilla_lane(elite_origin, Vector2.RIGHT)
    _ticks(12)
    _check(carrier.action == Monkey.Action.YIELD_LANE and carrier.pose.texture == carrier.pose.CARRY and carrier.hop_shadow.visible and carrier.position == fruit.position, "yield keeps cargo attached in flight")
    _ticks(47)
    _check(carrier.action == Monkey.Action.CARRY and carrier.feeding_point == original_destination and carrier.cargo == fruit, "hop resumes original feeding route")
    var slider := _monkey(carrier.position - Vector2(50, 0))
    slider.tick(STEP, slider.position + Vector2.RIGHT * 100.0)
    slider.slip_from(slider.position)
    carrier.position = carrier.feeding_point
    slider.position = carrier.position - Vector2(32, 0)
    _ticks(6)
    _check(not fruit.carried and fruit.visible and carrier.action == Monkey.Action.FALL and game.detached_bananas == [fruit], "bowling impact drops same fruit once")
    _check(fruit.sprite.texture == game.BananaBunch.FINGER, "rescued fruit uses the bunch's ordinary yellow skin, not a poison effect")
    game.player.position = fruit.position
    game.attached_count = game.capacity
    game._recall_nearest_banana()
    _check(game.detached_bananas == [fruit], "full bunch can free but not mount fruit")
    game.attached_count -= 1
    game._recall_nearest_banana()
    _check(game.attached_count == game.capacity and game.detached_bananas.is_empty(), "E recovers dropped individual into one slot")

func _outcomes(outcome: int) -> void:
    _fresh()
    var carrier := _monkey(Vector2(720, 365))
    var fruit := _carry(carrier)
    game.attached_count = 0
    game._resolve_interactions()
    _check(not game.game_over and game.stranded, "held last fruit counts as alive")
    if outcome == 0:
        var point := carrier.position
        game._finish_stage()
        game._choose_reward("speed")
        _check(game.detached_bananas == [fruit] and not fruit.carried and fruit.position == point and game.attached_count == 0, "stage cleanup preserves cargo on ground at last location")
        return
    for frame in 600:
        game._process(STEP)
        if carrier.action == Monkey.Action.FEED:
            break
    _check(carrier.position == carrier.feeding_point and fruit.carried and carrier.action == Monkey.Action.FEED, "carrier reaches tree by normal travel")
    if outcome == 1:
        _peel(carrier.position)
    game._update_world(Monkey.MEAL_TIME)
    game._resolve_interactions()
    if outcome == 1:
        _check(not game.game_over and not fruit.carried and carrier.cargo == null and fruit.position == carrier.position, "same-frame trip beats final bite")
        game.player.position = fruit.position
        game._recall_nearest_banana()
        _check(not game.stranded and game.attached_count == 1, "last fruit rescue restores control")
    else:
        _check(game.game_over and game.detached_bananas.is_empty() and game.empty_slots == game.capacity, "uninterrupted last bite ends run without changing capacity")

func _deflect(phase: Elite.Phase, direct: bool) -> void:
    _fresh()
    game._spawn_enemy("gorilla")
    var elite: Elite = game.enemies.back()
    elite.cues_enabled = false
    elite.position = game.player.position + Vector2(150, 0)
    for frame in 100:
        game._process(STEP)
        if elite.phase == phase:
            break
    var origin := elite.position
    var heading := elite.facing
    var elapsed := elite.elapsed
    var remaining := elite.distance_left
    var slider := _monkey(origin + Vector2(0, 24))
    slider.tick(STEP, origin)
    slider.slip_from(slider.position)
    if direct:
        _peel(origin)
    game._resolve_interactions()
    if direct:
        _check(elite.slip_timer > 0.0 and elite.phase == Elite.Phase.BRAKE and slider.action != Monkey.Action.TOSSED, "elite's direct peel takes priority over side throw")
        return
    _check(elite.brush_arm.visible and slider.action == Monkey.Action.TOSSED and elite.phase == phase and elite.position == origin and elite.facing == heading and elite.elapsed == elapsed and elite.distance_left == remaining, "throw leaves lock/charge trajectory and timing intact")
    var bystander := _monkey(slider.toss_end)
    bystander.finish_grab(true)
    game.player.position = slider.toss_end
    _ticks(10)
    _check(slider.hop_shadow.visible and slider.pose.position.y < -35.0, "toss has airborne silhouette and shadow")
    _ticks(18)
    _check(not game.enemies.has(slider) and bystander.action != Monkey.Action.FALL and game.goal_progress == 0 and game.attached_count == 10, "side landing retires slider without hitting bystander or bunch")

func _claims_and_last_sweep() -> void:
    _fresh()
    var point := Vector2(670, 280)
    var first := _monkey(point)
    var rival := _monkey(point)
    var fruit := _carry(first)
    _check(rival.action == Monkey.Action.MISS and rival.cargo == null and game._get_enemy_target(rival) != fruit, "two closed palms cannot claim the same individual")
    game._clear_enemies()
    var slider := _monkey(point)
    var victim := _monkey(point + Vector2.RIGHT * 104.0)
    victim.finish_grab(true)
    slider.tick(STEP, point + Vector2.RIGHT * 100.0)
    slider.slip_from(point)
    game._process(0.5)
    _check(victim.action == Monkey.Action.FALL, "even final low-frame-rate sweep resolves before removal")

func _run() -> void:
    _claims_and_last_sweep()
    _lanes(false)
    _lanes(true)
    _rescue()
    for outcome in 3:
        _outcomes(outcome)
    _deflect(Elite.Phase.LOCK, false)
    _deflect(Elite.Phase.CHARGE, false)
    _deflect(Elite.Phase.CHARGE, true)
    game.free()
    quit(1 if failures else 0)
