extends "res://scripts/entities/enemy.gd"

const MonkeyPose = preload("res://scripts/entities/monkey_pose.gd")
const Directions := preload("res://scripts/entities/enemy_direction.gd")
const Shadow := preload("res://scripts/entities/leap_shadow.gd")
const YIELD_TIME := 0.9
const CROUCH_TIME := 0.065
const FLIGHT_TIME := 0.31
const LAND_TIME := 0.12
const REACH_TIME := 0.2
const PALM_REACH := 16.0
const MEAL_TIME := 0.6
const TURN_TIME := 0.23
const FALL_TIME := 0.46
const MISS_TIME := 0.16
const CRAWL_FRAMES := [0, 1, 2, 1]
enum Cell { STRIDE, PASSING, OPPOSITE_STRIDE, PIVOT, WINDUP, SNATCH, BITE, SKID, BELLY }
enum Action { CRAWL, TURN, REACH, MISS, EAT, FALL, YIELD_LANE, CARRY, FEED, TOSSED }

const Fruit := preload("res://scripts/entities/detached_banana.gd")
const TOSS_TIME := 0.42
var cargo: Fruit
var feeding_point := Vector2.ZERO
var bowling := false
var fall_facing := Vector2.DOWN
var impact_direction := Vector2.ZERO
var slide_from := Vector2.ZERO
var toss_end := Vector2.ZERO

## Secures the existing ground fruit; it stays in the world resource count.
func carry(fruit: Fruit, destination: Vector2) -> void:
    cargo = fruit
    feeding_point = destination
    fruit.set_carried(true, position)
    grab_target = null
    action = Action.CARRY
    step_distance = 0.0
    _update_pose()

## Detaches the same individual for recovery, stage cleanup or meal settlement.
func release_cargo() -> Fruit:
    var fruit := cargo
    cargo = null
    if fruit:
        fruit.set_carried(false, position)
    return fruit

## A secondary impact opens the lane but cannot launch another bowling collision.
func knocked_down(direction: Vector2) -> void:
    if can_be_bowled():
        impact_direction = direction.normalized()
        _fall(impact_direction * 95.0, false)

## Flies to the bounded lateral endpoint; no further contact is generated.
func tossed(destination: Vector2) -> void:
    bowling = false
    slide_from = position
    toss_end = destination
    facing = position.direction_to(destination)
    action = Action.TOSSED
    remaining = TOSS_TIME
    _update_pose()

var action := Action.CRAWL
var remaining := 0.0
var facing := Vector2.DOWN
var heading := Vector2.ZERO
var turn_from := Vector2.DOWN
var turn_to := Vector2.DOWN
var step_distance := 0.0
var grab_target: Node2D
var grab_direction := Vector2.DOWN
var pose := MonkeyPose.new()
var yield_origin := Vector2.ZERO
var yield_target := Vector2.ZERO
var hop_shadow := Shadow.new()

## Initializes the chaser with its approved front action sheet.
func setup(enemy_kind: String, texture: Texture2D) -> void:
    kind = enemy_kind
    health = 1
    speed = 82.0
    pose.setup(texture)
    add_child(pose)
    hop_shadow.hide()
    add_child(hop_shadow)
    z_index = 4

## Advances locomotion or the active action. Grabs resolve after peel contacts.
func tick(delta: float, target: Vector2) -> void:
    var before := position
    var slide_step := minf(delta, remaining)
    remaining = maxf(0.0, remaining - delta)
    match action:
        Action.CARRY:
            heading = position.direction_to(feeding_point)
            if not heading.is_zero_approx():
                facing = heading
            var next := position.move_toward(feeding_point, speed * 1.35 * delta)
            step_distance += position.distance_to(next)
            position = next
            if position.is_equal_approx(feeding_point):
                action = Action.FEED
                remaining = MEAL_TIME
        Action.TOSSED:
            position = slide_from.lerp(toss_end, 1.0 - remaining / TOSS_TIME)
            if remaining <= 0.0:
                is_dead = true
                queue_free()
        Action.YIELD_LANE:
            position = yield_origin.lerp(yield_target, _flight_fraction())
            if remaining <= 0.0:
                action = Action.CARRY if cargo else Action.CRAWL
        Action.CRAWL:
            _crawl(delta, target)
        Action.TURN:
            var progress := 1.0 - remaining / TURN_TIME
            facing = turn_from.rotated(turn_from.angle_to(turn_to) * smoothstep(0.1, 1.0, progress))
            if remaining <= 0.0:
                action = Action.CRAWL
        Action.EAT, Action.MISS:
            if remaining <= 0.0:
                action = Action.CRAWL
        Action.FALL:
            slide_from = position
            var next_velocity := slip_velocity.move_toward(Vector2.ZERO, 500.0 * slide_step)
            position += (slip_velocity + next_velocity) * 0.5 * minf(slide_step, slip_velocity.length() / 500.0)
            slip_velocity = next_velocity
    ground_velocity = (position - before) / delta if delta > 0.0 else Vector2.ZERO
    _update_pose()

## Releases an unresolved grab and clears the lane without damage or rewards.
func clear_lane(destination: Vector2) -> void:
    if is_dead or action in [Action.FALL, Action.TOSSED, Action.YIELD_LANE]:
        return
    grab_target = null
    yield_origin = position
    yield_target = destination
    facing = position.direction_to(destination)
    heading = facing
    action = Action.YIELD_LANE
    remaining = YIELD_TIME
    _update_pose()

func _flight_fraction() -> float:
    return clampf((YIELD_TIME - remaining - CROUCH_TIME) / FLIGHT_TIME, 0.0, 1.0)

## The hop only clears a bowling slide while the monkey is actually airborne.
func can_be_bowled() -> bool:
    return not is_dead and action not in [Action.FALL, Action.TOSSED] and not (action == Action.YIELD_LANE and _flight_fraction() > 0.0 and _flight_fraction() < 1.0)

func _crawl(delta: float, target: Vector2) -> void:
    var direction := position.direction_to(target)
    if direction.is_zero_approx():
        return
    var next_face := Directions.unit(Directions.view(direction))
    if heading == Vector2.ZERO:
        facing = next_face
    elif facing.dot(direction) < -0.35:
        turn_from = facing
        turn_to = next_face
        action = Action.TURN
        remaining = TURN_TIME
        return
    elif next_face.dot(direction) > facing.dot(direction) + 0.035:
        facing = next_face
    heading = direction
    var destination := position.move_toward(target, speed * delta)
    step_distance += position.distance_to(destination)
    position = destination

## Starts a reach toward a world-space contact point and locks its direction until closure.
func begin_grab(target: Node2D, aim: Vector2) -> void:
    if action != Action.CRAWL:
        return
    grab_target = target
    grab_direction = global_position.direction_to(aim)
    if grab_direction.is_zero_approx():
        grab_direction = global_position.direction_to(target.global_position)
    if grab_direction.is_zero_approx():
        grab_direction = facing
    action = Action.REACH
    remaining = REACH_TIME
    _update_pose()

## True only during the palm-closing frame, after the reach windup.
func palm_closed() -> bool:
    return action == Action.REACH and remaining <= 0.0

## Latches the outcome so a closed hand can consume at most one banana.
func finish_grab(caught: bool) -> void:
    grab_target = null
    action = Action.EAT if caught else Action.MISS
    remaining = MEAL_TIME if caught else MISS_TIME
    _update_pose()

## Interrupts a grab and keeps the fallen monkey visible until its slide ends.
func slip_from(_origin: Vector2) -> bool:
    if not can_be_bowled():
        return false
    var rolling := action in [Action.CRAWL, Action.CARRY] and not ground_velocity.is_zero_approx()
    var velocity := ground_velocity.normalized() * 325.0 if rolling else Vector2.ZERO
    if action == Action.REACH:
        velocity = grab_direction * 45.0
    _fall(velocity, rolling)
    return true

func _fall(velocity: Vector2, rolls: bool) -> void:
    fall_facing = grab_direction if action in [Action.REACH, Action.MISS, Action.EAT] else facing
    if rolls:
        fall_facing = velocity.normalized()
    release_cargo()
    bowling = rolls
    slide_from = position
    grab_target = null
    action = Action.FALL
    remaining = FALL_TIME
    slip_velocity = velocity
    _update_pose()

func _update_pose() -> void:
    pose.rotation = 0.0
    if cargo:
        cargo.position = position
        if action == Action.CARRY:
            hop_shadow.show_at_height(19.0, 0.0)
            pose.show_carry_run(facing, step_distance)
            return
        var height := 0.0
        var stride := 0
        if action == Action.YIELD_LANE:
            var flight := _flight_fraction()
            height = 4.0 * flight * (1.0 - flight)
            stride = int(flight < 0.5)
        elif action == Action.FEED:
            pose.rotation = 0.12 * sin((1.0 - remaining / MEAL_TIME) * TAU)
        hop_shadow.show_at_height(19.0, height)
        pose.show_carry(facing, stride, height * 24.0)
        return
    if action == Action.TOSSED:
        var flight := 1.0 - remaining / TOSS_TIME
        var height := 4.0 * flight * (1.0 - flight)
        hop_shadow.show_at_height(20.0, height)
        pose.show_pose(facing, Cell.SKID if flight < 0.55 else Cell.BELLY, -38.0 * height)
        pose.rotation = signf(facing.x + 0.01) * sin(PI * flight) * 0.85
        return
    if action == Action.YIELD_LANE:
        var age := YIELD_TIME - remaining
        if age < CROUCH_TIME + FLIGHT_TIME + LAND_TIME:
            var flight := _flight_fraction()
            var height_ratio := 4.0 * flight * (1.0 - flight)
            var key := 0 if age < CROUCH_TIME else (1 if flight < 0.34 else (2 if flight < 0.88 else 3))
            hop_shadow.show_at_height(21.0, height_ratio)
            pose.show_hop(facing, key, 24.0 * height_ratio)
            return
    hop_shadow.hide()
    var direction := facing
    var cell: int = Cell.PASSING
    var offset := 0.0
    match action:
        Action.CRAWL:
            cell = CRAWL_FRAMES[int(step_distance / 6.25) % CRAWL_FRAMES.size()]
        Action.TURN:
            cell = Cell.PIVOT
        Action.REACH:
            direction = grab_direction
            cell = Cell.WINDUP if remaining > REACH_TIME * 0.55 else Cell.SNATCH
        Action.MISS:
            direction = grab_direction
            cell = Cell.SNATCH if remaining > MISS_TIME * 0.4 else Cell.WINDUP
        Action.EAT:
            direction = grab_direction
            cell = Cell.BITE
            offset = sin((1.0 - remaining / MEAL_TIME) * TAU * 2.0) * 0.7
        Action.FALL:
            direction = fall_facing
            if not impact_direction.is_zero_approx():
                var progress := 1.0 - remaining / FALL_TIME
                var recoil := sin(PI * minf(progress / 0.66, 1.0))
                cell = Cell.PIVOT if progress < 0.48 else Cell.BELLY
                pose.show_pose(direction, cell, -6.0 * recoil)
                pose.rotation = impact_direction.x * (0.3 + 0.65 * recoil)
                pose.scale.y *= 1.0 - 0.22 * absf(impact_direction.y) * (1.0 - progress)
                return
            cell = Cell.SKID if remaining > FALL_TIME * 0.60 else Cell.BELLY
    pose.show_pose(direction, cell, offset)
