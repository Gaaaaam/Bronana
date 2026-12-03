extends SceneTree

const Game := preload("res://scripts/main.gd")
const Gorilla := preload("res://scripts/entities/gorilla.gd")
const Monkey := preload("res://scripts/entities/chaser_monkey.gd")
const SCENE := preload("res://scenes/main.tscn")
const STEP := 1.0 / 60.0

var game: Game
var elite: Gorilla
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
    else:
        print("PASS ", message)

func _fresh(offset: Vector2 = Vector2(-150, 100)) -> void:
    if is_instance_valid(game):
        game.free()
    game = SCENE.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.starter_screen = false
    game.arsenal_menu.hide()
    game.spawn_clock = INF
    game._spawn_enemy("gorilla")
    elite = game.enemies.back() as Gorilla
    elite.position = game.player.position + offset

func _until(phase: Gorilla.Phase) -> void:
    for frame in 180:
        if elite.phase == phase:
            return
        game._process(STEP)
    _check(false, "timed out entering phase %s" % phase)

func _monkey(offset: Vector2) -> Monkey:
    game._spawn_enemy()
    var monkey := game.enemies.back() as Monkey
    monkey.position = elite.position + offset
    return monkey

func _test_motion_poses() -> void:
    _fresh()
    var monkey := _monkey(Vector2(20, -30))
    var origin := monkey.position
    var target := origin + Vector2.LEFT * Gorilla.YIELD_DISTANCE
    monkey.clear_lane(target)
    monkey.tick(0.04, origin)
    _check(monkey.position == origin and monkey.pose.texture == monkey.pose.HOP and monkey.pose.frame_coords == Vector2i(0, 1) and monkey.pose.flip_h, "side hop plants both feet before moving left")
    var hop_keys: Array[int] = []
    var apex := 0.0
    for frame in 54:
        monkey.tick(STEP, target)
        if monkey.pose.texture == monkey.pose.HOP:
            var key := monkey.pose.frame_coords.x
            if not hop_keys.has(key):
                hop_keys.append(key)
            apex = maxf(apex, -22.0 - monkey.pose.position.y)
    _check(hop_keys == [0, 1, 2, 3] and apex > 23.0, "hop plays crouch, toe-off, tuck and palm landing with a visible arc")
    _check(monkey.position.is_equal_approx(target) and not monkey.hop_shadow.visible and monkey.pose.texture != monkey.pose.HOP and monkey.pose.hframes == 3, "side hop lands at its assigned spot and restores normal atlas")
    monkey.clear_lane(origin)
    monkey.tick(0.2, origin)
    monkey.slip_from(monkey.position)
    _check(not monkey.hop_shadow.visible and monkey.pose.texture != monkey.pose.HOP and monkey.action == Monkey.Action.FALL, "fall interrupts the airborne pose and shadow immediately")
    var other := _monkey(Vector2(60, 0))
    other.clear_lane(other.position + Vector2(-40, -75))
    other.tick(0.13, origin)
    _check(other.pose.texture == other.pose.DIAGONAL_HOP and other.pose.frame_coords == Vector2i(1, 1) and other.pose.flip_h, "rear-left hop extends its arms toward its actual landing point")
    var starts := [Vector2(-150, 100), Vector2(150, 100), Vector2(-150, -100), Vector2(150, -100)]
    for row in starts.size():
        _fresh(starts[row])
        _until(Gorilla.Phase.LOCK)
        var keys: Array[int] = []
        var highest := 0.0
        var rows_match := true
        for frame in 150:
            game._process(STEP)
            if elite.sprite.texture == Gorilla.POUNCE:
                rows_match = rows_match and elite.sprite.frame_coords.y == row
                var key := elite.sprite.frame_coords.x
                if not keys.has(key):
                    keys.append(key)
                highest = maxf(highest, -34.0 - elite.sprite.position.y)
            if elite.phase == Gorilla.Phase.BRAKE and elite.elapsed > 0.22:
                break
        _check(rows_match and keys == [0, 1, 2, 3] and highest > 18.0 and not elite.ground_shadow.visible and elite.sprite.texture == Gorilla.KEYS, "pounce row %s plays all four distinct frames then returns to brake" % row)

func _test_interrupted_meal() -> void:
    _fresh(Vector2(-125, 0))
    game._detach_banana()
    game.detached_bananas[0].position = elite.position + Vector2.LEFT * 12.0
    game._resolve_interactions()
    var origin := elite.position
    game._process(0.16)
    _check(game.detached_bananas.is_empty() and elite.position == origin and elite.facing == Vector2.LEFT and elite.sprite.texture == Gorilla.EAT, "real bait bite stays planted and ignores the bunch behind it")
    elite.take_damage(1, Vector2.UP, 100.0, 0.1)
    _check(elite.sprite.texture == Gorilla.FALL and elite.recoil_velocity.y < 0.0 and elite.meal_pose_left == 0.0, "a side hit interrupts the meal immediately")
    game._process(0.12)
    game._process(STEP)
    _check(elite.phase == Gorilla.Phase.CHEST and elite.sprite.texture == Gorilla.KEYS and not elite.can_eat() and game.attached_count == 9, "recovery acquires the new target without replaying or refunding the meal")

func _run() -> void:
    _test_interrupted_meal()
    _test_motion_poses()
    _fresh()
    var forward := elite.position.direction_to(game.player.position)
    var normal := forward.orthogonal()
    var near := _monkey(forward * 58.0 + normal * 12.0)
    var initial := near.position
    near.begin_grab(game.player, game.player.position)
    var far := _monkey(normal * 150.0)
    var down := _monkey(forward * 50.0)
    down.slip_from(elite.position)
    var eaten := _monkey(forward * 84.0 - normal * 19.0)
    game._consume_banana(game.player)
    eaten.finish_grab(true)
    _until(Gorilla.Phase.CHEST)
    for frame in 9:
        game._process(STEP)
    _check(near.action == Monkey.Action.YIELD_LANE and near.grab_target == null and near.health == near.max_health, "first beat cancels an open grab without injury")
    _check(eaten.action == Monkey.Action.YIELD_LANE and game.attached_count == 9 and game.total_kills == 0, "already resolved meal is not refunded and no reward is created")
    _check(far.action != Monkey.Action.YIELD_LANE and down.action == Monkey.Action.FALL, "distant and fallen monkeys ignore the beat")
    _until(Gorilla.Phase.LOCK)
    _check((near.position - initial).dot(normal) > 95.0, "lane monkey clears more than 95 pixels before roar")
    _fresh()
    _until(Gorilla.Phase.LOCK)
    var lock := elite.locked_point
    var direction := elite.facing
    elite.take_damage(1, Vector2.DOWN, 230.0, 0.2)
    _check(elite.phase == Gorilla.Phase.LOCK and elite.health == elite.max_health - 1 and elite.recoil_time == 0.0, "ordinary damage lands without erasing the locked attack")
    _until(Gorilla.Phase.BRAKE)
    _check(game.attached_count == 9 and elite.spent and (elite.position - lock).dot(direction) > 80.0, "standing still costs one fruit and charge overruns original point")
    game.player.position = elite.position
    game.bite_grace_left = 0.0
    for frame in 20:
        game._process(STEP)
    _check(game.attached_count == 9 and game.capacity == 10, "braking in contact cannot feed again or change capacity")
    _until(Gorilla.Phase.CHASE)
    _check(elite.cooldown > 0.0, "recovery starts a fresh cooldown")
    _fresh()
    _until(Gorilla.Phase.CHEST)
    game._detach_banana()
    game.detached_bananas[0].position = elite.position + Vector2(5, 0)
    _until(Gorilla.Phase.LOCK)
    lock = elite.locked_point
    direction = elite.facing
    for frame in 30:
        game.player.position += direction.orthogonal() * game._walk_speed() * STEP
        game._process(STEP)
    _until(Gorilla.Phase.BRAKE)
    _check(elite.locked_point == lock and elite.facing == direction and game.attached_count == 9 and game.detached_bananas.size() == 1 and not elite.spent, "ordinary walking after roar dodges; bait does not redirect or get eaten")
    _fresh()
    _until(Gorilla.Phase.CHARGE)
    game._place_peel()
    game._process(0.48)
    _check(elite.phase == Gorilla.Phase.BRAKE and elite.health == elite.max_health - 1 and game.peels.is_empty() and game.attached_count == 10, "swept peel interrupts before a same-frame bite")
    _fresh()
    _until(Gorilla.Phase.CHARGE)
    game.dash_time = 1.0
    _until(Gorilla.Phase.BRAKE)
    _check(game.attached_count == 10 and not elite.spent, "dash protection prevents a charge bite")
    _fresh()
    _until(Gorilla.Phase.CHEST)
    game._detach_banana()
    game.attached_count = 0
    game._process(STEP)
    _check(elite.phase == Gorilla.Phase.BRAKE, "no attached fruit before roar cancels startup")
    _fresh()
    _until(Gorilla.Phase.CHEST)
    game.player.position += Vector2(30, -18)
    _until(Gorilla.Phase.LOCK)
    lock = elite.locked_point
    _check(lock == game.player.position, "snapshot uses position at roar rather than first chest beat")
    game._detach_banana()
    game.detached_bananas[0].position = lock
    game.attached_count = 0
    _until(Gorilla.Phase.BRAKE)
    _check(game.stranded and game.detached_bananas.size() == 1 and not elite.spent and elite.locked_point == lock, "losing attachments after lock neither redirects nor feeds on bait in the lane")
    _fresh()
    _until(Gorilla.Phase.CHARGE)
    while not elite.spent and elite.phase == Gorilla.Phase.CHARGE:
        game._process(STEP)
    game.bite_grace_left = 0.0
    _until(Gorilla.Phase.BRAKE)
    _check(game.attached_count == 9, "overlapping fruit cannot be eaten twice even without bite grace")
    _fresh()
    _until(Gorilla.Phase.CHARGE)
    elite.take_damage(elite.health, Vector2.LEFT, 10.0, 0.1)
    game._process(0.15)
    _check(elite.is_defeated and game.total_kills == 1 and game.attached_count == 10 and not elite.sweep_from.is_finite(), "lethal damage cancels sweep and awards exactly one kill")
    _fresh()
    game.player.position = game.ARENA_BOUNDS.end - Vector2(25, 25)
    elite.position = game.player.position - Vector2(100, 75)
    _until(Gorilla.Phase.LOCK)
    direction = elite.facing
    var origin := elite.position
    _until(Gorilla.Phase.BRAKE)
    _check(absf((elite.position - origin).cross(direction)) < 0.01 and is_equal_approx(elite.position.x, game.ARENA_BOUNDS.end.x), "arena edge ends charge on its original ray")
    _fresh()
    _until(Gorilla.Phase.LOCK)
    game.time_left = STEP
    game._process(STEP)
    _check(game.enemies.is_empty() and game.shop_screen and game.attached_count == 10, "round expiry clears pending charge without a late hit")
    game.free()
    quit(1 if failures else 0)
