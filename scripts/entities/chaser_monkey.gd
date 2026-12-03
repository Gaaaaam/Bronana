extends "res://scripts/entities/enemy.gd"

const MonkeyPose = preload("res://scripts/entities/monkey_pose.gd")
const Directions := preload("res://scripts/entities/enemy_direction.gd")
const REACH_TIME := 0.2
const PALM_REACH := 16.0
const MEAL_TIME := 0.6
const TURN_TIME := 0.23
const FALL_TIME := 0.46
const MISS_TIME := 0.16
const CRAWL_FRAMES := [0, 1, 2, 1]
const YIELD_TIME := 0.9
const CROUCH_TIME := 0.065
const FLIGHT_TIME := 0.31
const LAND_TIME := 0.12
const Shadow := preload("res://scripts/entities/leap_shadow.gd")
enum Cell { STRIDE, PASSING, OPPOSITE_STRIDE, PIVOT, WINDUP, SNATCH, BITE, SKID, BELLY }
enum Action { CRAWL, TURN, REACH, MISS, EAT, FALL, YIELD_LANE }

var action := Action.CRAWL
var remaining := 0.0
var facing := Vector2.DOWN
var heading := Vector2.ZERO
var turn_from := Vector2.DOWN
var turn_to := Vector2.DOWN
var step_distance := 0.0
var grab_target: Node2D
var grab_direction := Vector2.DOWN
var yield_target := Vector2.ZERO
var yield_origin := Vector2.ZERO
var hop_shadow := Shadow.new()
var pose := MonkeyPose.new()
var is_fleeing: bool:
    get:
        return health < max_health and not is_defeated

## Initializes the chaser with its approved front action sheet.
func setup(enemy_kind: String, texture: Texture2D) -> void:
    kind = enemy_kind
    max_health = 2
    health = max_health
    speed = 98.0
    pose.setup(texture)
    sprite = pose
    add_child(pose)
    hop_shadow.hide()
    add_child(hop_shadow)
    z_index = 4

## Advances locomotion or the active action. Grabs resolve after peel contacts.
func tick(delta: float, target: Vector2) -> void:
    if is_dead:
        return
    if _advance_recoil(delta):
        _update_pose()
        if recoil_time <= 0.0 and not is_defeated:
            action = Action.CRAWL
        return
    remaining = maxf(0.0, remaining - delta)
    match action:
        Action.YIELD_LANE:
            position = yield_origin.lerp(yield_target, _flight_fraction())
            if remaining <= 0.0:
                action = Action.CRAWL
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
    _update_pose()

## Releases an unresolved grab and clears the lane without damage or rewards.
func clear_lane(destination: Vector2) -> void:
    if is_defeated or action == Action.FALL or recoil_time > 0.0:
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
    var move_speed := speed * 1.35 if is_fleeing else speed
    var destination := position.move_toward(target, move_speed * delta)
    step_distance += position.distance_to(destination)
    position = destination

## Starts a reach toward a world-space contact point and locks its direction until closure.
func begin_grab(target: Node2D, aim: Vector2) -> void:
    if action != Action.CRAWL or is_fleeing or is_defeated:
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

## Interrupts any grab and plays the hit reaction in the direction of the blow.
func take_damage(amount: int, direction: Vector2, force: float, duration: float) -> bool:
    if not super(amount, direction, force, duration):
        return false
    grab_target = null
    action = Action.FALL
    heading = direction
    _update_pose()
    return true

## Trips the monkey in the direction it was moving.
func slip_from(_origin: Vector2) -> bool:
    if recoil_time > 0.0:
        return false
    var direction := heading if heading != Vector2.ZERO else facing
    return take_damage(1, direction, 195.0, FALL_TIME)

func _update_pose() -> void:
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
            direction = heading if heading != Vector2.ZERO else facing
            cell = Cell.SKID if recoil_time > 0.20 else Cell.BELLY
    pose.show_pose(direction, cell, offset)
