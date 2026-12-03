extends Node2D

signal defeated

var kind: String = "monkey"
var speed: float = 85.0
var max_health: int = 2
var health: int = 2
var eat_cooldown: float = 0.0
var recoil_velocity: Vector2 = Vector2.ZERO
var recoil_time: float = 0.0
var flash_time: float = 0.0
var is_dead: bool = false
var is_defeated: bool:
    get:
        return health <= 0
var sprite: Sprite2D
var health_bar: Node2D

## Configures the enemy's starting stats and appearance.
func setup(enemy_kind: String, texture: Texture2D) -> void:
    kind = enemy_kind
    speed = 60.0
    max_health = 5
    health = max_health
    sprite = Sprite2D.new()
    sprite.texture = texture
    sprite.scale = Vector2.ONE * 0.085
    add_child(sprite)
    if kind == "gorilla":
        health_bar = Node2D.new()
        health_bar.z_index = 1
        health_bar.draw.connect(_draw_health_bar)
        health_bar.hide()
        add_child(health_bar)
    z_index = 4

## Advances recoils and movement toward the current target.
func tick(delta: float, target: Vector2) -> void:
    if is_dead or _advance_recoil(delta):
        return
    eat_cooldown = maxf(0.0, eat_cooldown - delta)
    position = position.move_toward(target, speed * delta)
    var direction := target - position
    if direction.length_squared() > 1.0:
        rotation = lerp_angle(rotation, direction.angle() + PI / 2.0, minf(delta * 5.0, 1.0))
        if health_bar:
            health_bar.rotation = -rotation

## Applies damage once and starts a recoil. Defeated enemies reject further hits.
func take_damage(amount: int, direction: Vector2, force: float, duration: float) -> bool:
    if is_defeated:
        return false
    health = maxi(0, health - amount)
    recoil_velocity = direction * force
    recoil_time = maxf(duration, 0.42) if is_defeated else duration
    flash_time = 0.12
    sprite.modulate = Color("#ff8061")
    if health_bar:
        health_bar.visible = not is_defeated and health < max_health
        health_bar.queue_redraw()
    if is_defeated:
        defeated.emit()
    return true

## Trips an upright enemy and deals one point of damage.
func slip_from(origin: Vector2) -> bool:
    if recoil_time > 0.0:
        return false
    var direction := (position - origin).normalized()
    if direction == Vector2.ZERO:
        direction = Vector2.RIGHT
    return take_damage(1, direction, 250.0, 0.55)

func _advance_recoil(delta: float) -> bool:
    if flash_time > 0.0:
        flash_time = maxf(0.0, flash_time - delta)
        sprite.modulate = Color.WHITE.lerp(Color("#ff8061"), flash_time / 0.12)
    if recoil_time <= 0.0:
        return false
    var elapsed := minf(delta, recoil_time)
    position += recoil_velocity * elapsed
    recoil_velocity = recoil_velocity.move_toward(Vector2.ZERO, 690.0 * elapsed)
    recoil_time = maxf(0.0, recoil_time - delta)
    if recoil_time <= 0.0 and is_defeated:
        is_dead = true
        queue_free()
    return true

func _draw_health_bar() -> void:
    health_bar.draw_rect(Rect2(-23, 27, 46, 7), Color("#482519"))
    health_bar.draw_rect(Rect2(-21, 29, 42.0 * health / max_health, 3), Color("#ff8061"))

## Returns whether the enemy can currently eat a banana.
func can_eat() -> bool:
    return not is_defeated and recoil_time <= 0.0 and eat_cooldown <= 0.0

## Starts the recovery after a successful bite.
func mark_eaten(_food_point: Vector2 = Vector2.INF) -> void:
    eat_cooldown = 1.25
