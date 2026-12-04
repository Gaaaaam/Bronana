extends Node2D

var kind: String = "monkey"
var speed: float = 85.0
var health: int = 2
var eat_cooldown: float = 0.0
var slip_velocity: Vector2 = Vector2.ZERO
var ground_velocity := Vector2.ZERO
var slip_timer: float = 0.0
var is_dead: bool = false
var sprite: Sprite2D

func setup(enemy_kind: String, texture: Texture2D) -> void:
    kind = enemy_kind
    speed = 82.0 if kind == "monkey" else 48.0
    health = 1 if kind == "monkey" else 4
    sprite = Sprite2D.new()
    sprite.texture = texture
    sprite.scale = Vector2(0.075, 0.075) if kind == "monkey" else Vector2(0.085, 0.085)
    add_child(sprite)
    z_index = 4

func tick(delta: float, target: Vector2) -> void:
    ground_velocity = Vector2.ZERO
    if is_dead:
        return
    eat_cooldown = maxf(0.0, eat_cooldown - delta)
    if slip_timer > 0.0:
        position += slip_velocity * delta
        slip_velocity = slip_velocity.move_toward(Vector2.ZERO, 680.0 * delta)
        slip_timer -= delta
        rotation += 7.0 * delta
    else:
        var before := position
        position = position.move_toward(target, speed * delta)
        if delta > 0.0:
            ground_velocity = (position - before) / delta
        var direction := target - position
        if direction.length_squared() > 1.0:
            rotation = lerp_angle(rotation, direction.angle() + PI / 2.0, delta * 5.0)

func slip_from(_origin: Vector2) -> bool:
    if is_dead or slip_timer > 0.0:
        return false
    slip_velocity = (ground_velocity * 1.6).limit_length(320.0)
    slip_timer = 0.72
    health -= 1
    if health <= 0:
        is_dead = true
        queue_free()
    return true

func can_eat() -> bool:
    return not is_dead and eat_cooldown <= 0.0

func mark_eaten(_food_point: Vector2 = Vector2.INF) -> void:
    eat_cooldown = 1.25
