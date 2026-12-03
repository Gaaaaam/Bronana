extends "res://scripts/entities/enemy.gd"

signal first_beat(origin: Vector2, direction: Vector2)

enum Phase { CHASE, CHEST, LOCK, CHARGE, BRAKE }

const Directions := preload("res://scripts/entities/enemy_direction.gd")
const KEYS := preload("res://assets/art/enemies/gorilla_stride_beat_v2.png")
const FALL := preload("res://assets/art/enemies/gorilla_fall_v1.png")
const EAT := preload("res://assets/art/enemies/gorilla_eat_v1.png")
const MEAL_TIME := 0.32
const CARDINAL_POUNCE := preload("res://assets/art/enemies/gorilla_pounce_cardinal_v1.png")
const POUNCE_ROWS := [2, 2, 1, 3, 3, 1, 0, 0]
const POUNCE := preload("res://assets/art/enemies/gorilla_pounce_v1.png")
const Shadow := preload("res://scripts/entities/leap_shadow.gd")
const BEAT_SOUND := preload("res://assets/audio/sfx/gorilla_beat_v1.wav")
const ROAR_SOUND := preload("res://assets/audio/sfx/gorilla_roar_v1.wav")
const START_RANGE := 210.0
const CLEAR_LENGTH := 166.0
const CLEAR_HALF_WIDTH := 60.0
const YIELD_DISTANCE := 112.0
const LOCK_TIME := 0.5
const CHARGE_SPEED := 540.0
const OVERRUN := 88.0
const HIT_RADIUS := 17.0
const BRAKE_TIME := 0.65
const COOLDOWN := 3.0

var phase := Phase.CHASE
var facing := Vector2.DOWN
var locked_point := Vector2.ZERO
var sweep_from := Vector2.INF
var spent := false
var elapsed := 0.0
var cooldown := 0.0
var distance_left := 0.0
var charge_length := 0.0
var landed := false
var step_distance := 0.0
var meal_pose_left := 0.0
var cues_enabled := true
var reaction_duration := 0.0
var reaction_view: int = Directions.View.S
var health_bar := Node2D.new()
var max_health: int
var ground_shadow := Shadow.new()
var sound := AudioStreamPlayer2D.new()

## Sets up a grounded, direction-aware prototype pose and its two audio cues.
func setup(enemy_kind: String, texture: Texture2D) -> void:
    super(enemy_kind, texture)
    max_health = health
    health_bar.z_index = 1
    health_bar.draw.connect(_draw_health_bar)
    health_bar.hide()
    add_child(health_bar)
    sound.volume_db = -9.0
    add_child(sound)
    ground_shadow.hide()
    add_child(ground_shadow)
    _show_pose()

## Advances one world frame; an infinite bunch point means no attached fruit.
func advance(delta: float, target: Vector2, chasing_bunch: bool, bunch: Vector2, bounds: Rect2) -> void:
    sweep_from = Vector2.INF
    if is_dead:
        return
    if slip_timer > 0.0:
        var sliding := minf(delta, slip_timer)
        position += slip_velocity * sliding
        slip_velocity = slip_velocity.move_toward(Vector2.ZERO, 680.0 * sliding)
        slip_timer = maxf(0.0, slip_timer - delta)
        _show_pose()
        return
    eat_cooldown = maxf(0.0, eat_cooldown - delta)
    if meal_pose_left > 0.0:
        var chewing := minf(delta, meal_pose_left)
        meal_pose_left -= chewing
        cooldown = maxf(0.0, cooldown - chewing)
        delta -= chewing
        if delta <= 0.0:
            _show_pose()
            return
    var previous := elapsed
    elapsed += delta
    match phase:
        Phase.CHASE:
            cooldown = maxf(0.0, cooldown - delta)
            _face(target)
            if chasing_bunch and bunch.is_finite() and cooldown <= 0.0 and position.distance_to(bunch) <= START_RANGE:
                spent = false
                _enter(Phase.CHEST)
            else:
                var next := position.move_toward(target, speed * delta)
                step_distance += position.distance_to(next)
                position = next
        Phase.CHEST:
            if not bunch.is_finite():
                _enter(Phase.BRAKE)
            else:
                _face(bunch)
                if previous < 0.12 and elapsed >= 0.12:
                    _play(BEAT_SOUND)
                    first_beat.emit(position, facing)
                if previous < 0.36 and elapsed >= 0.36:
                    _play(BEAT_SOUND)
                if elapsed >= 0.53:
                    locked_point = bunch
                    charge_length = position.distance_to(bunch) + OVERRUN
                    distance_left = charge_length
                    _enter(Phase.LOCK)
                    _play(ROAR_SOUND)
        Phase.LOCK:
            if elapsed >= LOCK_TIME:
                _enter(Phase.CHARGE)
        Phase.CHARGE:
            var progress := _charge_fraction()
            var travel := charge_length * lerpf(progress, smoothstep(0.0, 1.0, progress), 0.7)
            var stride := clampf(travel - (charge_length - distance_left), 0.0, distance_left)
            var step := stride
            for axis in 2:
                if not is_zero_approx(facing[axis]):
                    var edge := bounds.end[axis] if facing[axis] > 0.0 else bounds.position[axis]
                    step = minf(step, maxf(0.0, (edge - position[axis]) / facing[axis]))
            if step > 0.0:
                sweep_from = position
                position += facing * step
            distance_left -= step
            if step < stride or distance_left < 0.001:
                _enter(Phase.BRAKE)
                landed = true
        Phase.BRAKE:
            if elapsed >= BRAKE_TIME:
                cooldown = COOLDOWN
                _enter(Phase.CHASE)
    _show_pose()

## Only free pursuit can use the old contact-eating interaction.
func can_eat() -> bool:
    return phase == Phase.CHASE and slip_timer <= 0.0 and super()

## Faces the consumed fruit in arena coordinates and plants both feet during the bite.
func mark_eaten(food_point: Vector2 = Vector2.INF) -> void:
    super(food_point)
    if food_point.is_finite():
        _face(food_point)
    meal_pose_left = MEAL_TIME
    _show_pose()

## Tests both swept charge movement and stationary contact for a peel.
func touches_peel(center: Vector2, radius: float) -> bool:
    var nearest := position
    if sweep_from.is_finite():
        nearest = Geometry2D.get_closest_point_to_segment(center, sweep_from, position)
    return nearest.distance_squared_to(center) <= radius * radius

## A successful trip cancels every pending cue, hit and follow-through.
func slip_from(origin: Vector2) -> bool:
    if is_dead or slip_timer > 0.0:
        return false
    if sweep_from.is_finite():
        position = Geometry2D.get_closest_point_to_segment(origin, sweep_from, position)
    _enter(Phase.BRAKE)
    if not super(origin):
        return false
    reaction_duration = slip_timer
    reaction_view = Directions.view(slip_velocity)
    health_bar.visible = not is_dead
    health_bar.queue_redraw()
    sweep_from = Vector2.INF
    sound.stop()
    _show_pose()
    return true

func _draw_health_bar() -> void:
    health_bar.draw_rect(Rect2(-23, 27, 46, 7), Color("#482519"))
    health_bar.draw_rect(Rect2(-21, 29, 42.0 * health / max_health, 3), Color("#ff8061"))

func _enter(next: Phase) -> void:
    meal_pose_left = 0.0
    phase = next
    elapsed = 0.0
    landed = false

func _charge_fraction() -> float:
    return clampf(elapsed * CHARGE_SPEED / maxf(charge_length, 1.0), 0.0, 1.0)

func _show_pounce(key: int, height_ratio: float) -> void:
    var view := Directions.view(facing)
    var atlas := CARDINAL_POUNCE if view % 2 == 0 else POUNCE
    _set_key(atlas, 4, 4, key, POUNCE_ROWS[view])
    sprite.position.y -= height_ratio * 19.0
    ground_shadow.show_at_height(39.0, height_ratio)

func _set_key(atlas: Texture2D, columns: int, rows: int, key: int, row: int) -> void:
    sprite.texture = atlas
    sprite.hframes = columns
    sprite.vframes = rows
    sprite.frame_coords = Vector2i(key, row)
    sprite.scale = Vector2.ONE
    sprite.rotation = 0.0
    sprite.position = Vector2(0.0, -34.0)

func _face(point: Vector2) -> void:
    if not position.is_equal_approx(point):
        facing = position.direction_to(point)

func _play(stream: AudioStream) -> void:
    if not cues_enabled:
        return
    sound.stream = stream
    sound.play()

func _show_pose() -> void:
    var view := Directions.view(facing)
    ground_shadow.hide()
    if slip_timer > 0.0 or is_dead:
        var flattened := slip_timer <= reaction_duration * 0.45
        _set_key(FALL, 2, 8, int(flattened), reaction_view)
        return
    if phase == Phase.CHASE and meal_pose_left > 0.0:
        _set_key(EAT, 2, 8, int(meal_pose_left <= MEAL_TIME * 0.6), view)
        return
    if phase == Phase.CHARGE:
        var progress := _charge_fraction()
        var key := 1 if progress < 0.29 else (2 if progress < 0.89 else 3)
        var flight := clampf(progress / 0.92, 0.0, 1.0)
        _show_pounce(key, 4.0 * flight * (1.0 - flight))
        return
    if phase == Phase.LOCK:
        _show_pounce(0, 0.0)
        return
    if phase == Phase.BRAKE and landed and elapsed < 0.16:
        _show_pounce(3, 0.0)
        return
    var key := 0
    match phase:
        Phase.CHASE:
            key = floori(step_distance / 13.0) % 2
        Phase.CHEST:
            key = 2 if elapsed < 0.34 else 3
    _set_key(KEYS, 4, 8, key, view)
    if phase == Phase.CHEST:
        var pulse := maxf(0.0, 1.0 - minf(absf(elapsed - 0.12), absf(elapsed - 0.36)) / 0.09)
        sprite.position.y += 3.0 * pulse
    elif phase == Phase.BRAKE:
        sprite.position -= facing * (4.0 * maxf(0.0, 1.0 - elapsed / BRAKE_TIME))
