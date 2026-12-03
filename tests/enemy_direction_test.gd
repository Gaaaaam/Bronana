extends SceneTree

const Directions := preload("res://scripts/entities/enemy_direction.gd")
const Gorilla := preload("res://scripts/entities/gorilla.gd")
const Monkey := preload("res://scripts/entities/chaser_monkey.gd")
const Pose := preload("res://scripts/entities/monkey_pose.gd")
const FRONT := preload("res://assets/art/enemies/monkey_chaser_actions_front_v2.png")
const VECTORS := [Vector2.UP, Vector2(1,-1), Vector2.RIGHT, Vector2(1,1), Vector2.DOWN, Vector2(-1,1), Vector2.LEFT, Vector2(-1,-1)]
const BODY_ROWS := [6, 7, 0, 1, 2, 3, 4, 5]
const LUNGE_ROWS := [0, 0, 2, 2, 1, 3, 3, 1]
const MONKEY_VIEWS := [Pose.BACK, Pose.DIAGONAL_BACK, Pose.SIDE, Pose.DIAGONAL_FRONT, FRONT, Pose.DIAGONAL_FRONT, Pose.SIDE, Pose.DIAGONAL_BACK]
const HOP_ROWS := [2, 1, 1, 0, 0, 0, 1, 1]
const BOUNDS := Rect2(-600,-600,1200,1200)
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, label: String) -> void:
    if ok:
        print("PASS ", label)
    else:
        failures += 1
        push_error(label)

func _run() -> void:
    for index in VECTORS.size():
        var direction: Vector2 = VECTORS[index].normalized()
        _check(Directions.view(direction.rotated(deg_to_rad(-21))) == BODY_ROWS[index] and Directions.view(direction.rotated(deg_to_rad(21))) == BODY_ROWS[index], "view cone around %s" % str(direction))
        _test_monkey(index, direction)
        _test_gorilla(index, direction)
    quit(int(failures > 0))

func _test_monkey(index: int, direction: Vector2) -> void:
    var monkey := Monkey.new()
    root.add_child(monkey)
    monkey.setup("monkey", FRONT)
    var target := direction * 100.0
    monkey.tick(0.09, target)
    var atlas: Texture2D = MONKEY_VIEWS[index]
    var mirror := direction.x < -0.1
    _check(monkey.facing.is_equal_approx(direction) and monkey.pose.texture == atlas and monkey.pose.flip_h == mirror, "crawl faces %s" % index)
    monkey.begin_grab(monkey, target)
    var reaches := monkey.pose.texture == atlas and monkey.pose.frame == Monkey.Cell.WINDUP
    monkey.tick(Monkey.REACH_TIME, target)
    reaches = reaches and monkey.pose.texture == atlas and monkey.pose.frame == Monkey.Cell.SNATCH
    monkey.finish_grab(true)
    _check(reaches and monkey.pose.texture == atlas and monkey.pose.frame == Monkey.Cell.BITE, "grab and eat retain view %s" % index)
    monkey.clear_lane(target)
    monkey.tick(0.20, target)
    var hop := Pose.DIAGONAL_HOP if index % 2 else Pose.HOP
    _check(monkey.pose.texture == hop and monkey.pose.frame_coords == Vector2i(2, HOP_ROWS[index]) and monkey.pose.flip_h == mirror, "airborne frame in view %s" % index)
    monkey.slip_from(Vector2.ZERO)
    var skids := monkey.pose.texture == atlas and monkey.pose.frame == Monkey.Cell.SKID
    monkey.tick(0.30, target)
    _check(skids and monkey.pose.texture == atlas and monkey.pose.frame == Monkey.Cell.BELLY, "fall frames in view %s" % index)
    monkey.free()

func _test_gorilla(index: int, direction: Vector2) -> void:
    var gorilla := Gorilla.new()
    gorilla.cues_enabled = false
    root.add_child(gorilla)
    gorilla.setup("gorilla", Gorilla.KEYS)
    var target := direction * 180.0
    var row: int = BODY_ROWS[index]
    gorilla.advance(0.30, target, false, target, BOUNDS)
    _check(gorilla.sprite.texture == Gorilla.KEYS and gorilla.sprite.frame_coords == Vector2i(1, row), "alternate walking stride in view %s" % index)
    var bite_origin := gorilla.position
    gorilla.mark_eaten(target)
    var raised := gorilla.sprite.texture == Gorilla.EAT and gorilla.sprite.frame_coords == Vector2i(0, row)
    gorilla.advance(0.16, -target, true, -target, BOUNDS)
    _check(gorilla.phase == Gorilla.Phase.CHASE and gorilla.position == bite_origin and gorilla.facing.is_equal_approx(direction), "bite stays planted despite a new charge target in view %s" % index)
    _check(raised and gorilla.sprite.texture == Gorilla.EAT and gorilla.sprite.frame_coords == Vector2i(1, row), "contact eating in view %s" % index)
    gorilla.advance(0.20, -target, false, -target, BOUNDS)
    _check(gorilla.position.is_equal_approx(bite_origin - direction * gorilla.speed * 0.04) and gorilla.facing.is_equal_approx(-direction), "pursuit uses only time left after chewing in view %s" % index)
    _check(gorilla.sprite.texture == Gorilla.KEYS and not gorilla.can_eat(), "finished bite retains cooldown in view %s" % index)
    gorilla.advance(0.01, target, true, target, BOUNDS)
    var beat := gorilla.sprite.frame_coords == Vector2i(2, row)
    gorilla.advance(0.37, target, true, target, BOUNDS)
    _check(beat and gorilla.sprite.frame_coords == Vector2i(3, row), "both chest beats in view %s" % index)
    var atlas := Gorilla.POUNCE if index % 2 else Gorilla.CARDINAL_POUNCE
    gorilla.advance(0.17, target, true, target, BOUNDS)
    _check(gorilla.phase == Gorilla.Phase.LOCK and gorilla.elapsed == 0.0 and gorilla.locked_point == target and gorilla.sprite.texture == atlas and gorilla.sprite.frame_coords == Vector2i(0, LUNGE_ROWS[index]), "crouch on the exact lock frame in view %s" % index)
    var seen: Array[int] = []
    var correct := true
    for frame in 120:
        gorilla.advance(1.0/60.0, target, true, target, BOUNDS)
        if gorilla.sprite.texture == atlas:
            correct = correct and gorilla.sprite.frame_coords.y == LUNGE_ROWS[index] and not gorilla.sprite.flip_h
            if not seen.has(gorilla.sprite.frame_coords.x):
                seen.append(gorilla.sprite.frame_coords.x)
        if gorilla.phase == Gorilla.Phase.BRAKE and gorilla.elapsed > 0.18:
            break
    _check(correct and seen == [0,1,2,3] and gorilla.sprite.texture == Gorilla.KEYS and gorilla.sprite.frame_coords.y == row, "lock, pounce, impact and brake in view %s" % index)
    var impact := direction.orthogonal()
    var impact_row := Directions.view(impact)
    _check(not gorilla.health_bar.visible, "full health hides overlay in view %s" % index)
    gorilla.slip_from(gorilla.position - impact)
    _check(gorilla.health_bar.is_visible_in_tree() and gorilla.health_bar.get_parent() == gorilla.sprite.get_parent() and gorilla.health_bar.z_index > gorilla.sprite.z_index, "wounded health bar draws in front of body in view %s" % index)
    var skids := gorilla.sprite.texture == Gorilla.FALL and gorilla.sprite.frame_coords == Vector2i(0, impact_row)
    gorilla.advance(0.42, target, true, target, BOUNDS)
    _check(skids and gorilla.sprite.frame_coords == Vector2i(1, impact_row) and gorilla.facing.is_equal_approx(direction), "side impact controls both fall frames without redirecting the charge in view %s" % index)
    while not gorilla.is_dead:
        gorilla.advance(0.75, target, false, target, BOUNDS)
        gorilla.slip_from(gorilla.position - impact)
    _check(not gorilla.health_bar.visible and gorilla.health == 0, "last peel hides bar in view %s" % index)
    gorilla.free()
