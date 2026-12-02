extends Node2D

const Enemy = preload("res://scripts/entities/enemy.gd")
const Art = preload("res://scripts/weapons/weapon_art.gd")
const Weapon = preload("res://scripts/weapons/weapon_definition.gd")
const COMBO_WINDOW := 0.78
const SWING_TIME := 0.18
const SWING_TINT := Color("#ffe07d")
const BASE_RANGE := 103.0
const FINISHER_RANGE := 123.0

var damage_bonus := 0
var attack_rate := 1.0
var range_multiplier := 1.0
var combo_step := 0
var cooldown := 0.0
var combo_time := 0.0
var swing_time := 0.0
var aim_direction := Vector2.RIGHT
var aim_origin := Vector2.ZERO
var swing_origin := Vector2.ZERO
var swing_angle := 0.0
var swing_range := 0.0
var swing_half_angle := 0.0
var swing_finisher := false
var hit_points: Array[Vector2] = []
var aiming := false
var dashing := false

## Advances the attack clocks and updates the aiming and dash indicators.
func tick(delta: float, origin: Vector2, target: Vector2, enabled: bool, is_dashing: bool) -> void:
    aim_origin = origin
    _aim_at(origin, target)
    aiming = enabled
    dashing = is_dashing
    cooldown = maxf(0.0, cooldown - delta)
    combo_time = maxf(0.0, combo_time - delta)
    swing_time = maxf(0.0, swing_time - delta)
    if combo_time <= 0.0:
        combo_step = 0
    queue_redraw()

## Starts a swing and applies damage to each living enemy in the aimed arc once.
func swing(origin: Vector2, target: Vector2, enemies: Array[Enemy]) -> void:
    if cooldown > 0.0:
        return
    _aim_at(origin, target)
    combo_step = combo_step % 3 + 1
    var finisher := combo_step == 3
    cooldown = (0.42 if finisher else 0.25) / attack_rate
    combo_time = COMBO_WINDOW
    swing_time = SWING_TIME
    swing_origin = origin
    swing_angle = aim_direction.angle()
    swing_range = (FINISHER_RANGE if finisher else BASE_RANGE) * range_multiplier
    swing_half_angle = 1.2 if finisher else 0.78
    swing_finisher = finisher
    var damage := damage_bonus + (2 if finisher else 1)
    hit_points.clear()
    for enemy in enemies:
        if not is_instance_valid(enemy):
            continue
        var offset := enemy.global_position - origin
        if offset.length_squared() > swing_range * swing_range:
            continue
        var direction := offset.normalized() if not offset.is_zero_approx() else aim_direction
        if direction.dot(aim_direction) < cos(swing_half_angle):
            continue
        if enemy.take_damage(damage, direction, 260.0 if finisher else 110.0, 0.28 if finisher else 0.15):
            hit_points.append(enemy.global_position + Vector2(0, -14))
    queue_redraw()

## Ends a combo between stages while keeping earned combat upgrades.
func reset() -> void:
    cooldown = 0.0
    combo_step = 0
    combo_time = 0.0
    swing_time = 0.0
    aiming = false
    dashing = false
    hit_points.clear()
    queue_redraw()

func _aim_at(origin: Vector2, target: Vector2) -> void:
    var offset := target - origin
    if offset.length_squared() > 1.0:
        aim_direction = offset.normalized()

func _draw() -> void:
    var center := to_local(aim_origin)
    if dashing:
        draw_arc(center, 42.0, 0.0, TAU, 32, Color("#fff0a4b0"), 3.0, true)
    if aiming:
        var color := SWING_TINT if cooldown <= 0.0 else Color("#d7ae7488")
        draw_set_transform(center, aim_direction.angle())
        var pointer := PackedVector2Array([Vector2(67, -6), Vector2(78, 0), Vector2(67, 6)])
        draw_colored_polygon(pointer, color)
        draw_polyline(PackedVector2Array([pointer[0], pointer[1], pointer[2], pointer[0]]), Color("#442417"), 1.5, true)
        draw_set_transform(Vector2.ZERO)
    if swing_time <= 0.0:
        return
    var opacity := swing_time / SWING_TIME
    var frame := mini(3, floori((1.0 - opacity) * 4.0))
    var direction := Vector2.from_angle(swing_angle)
    center = to_local(swing_origin + direction * swing_range * 0.52)
    var size := Vector2(swing_range * 1.42, swing_range * (1.93 if swing_finisher else 1.50))
    var tint := Color("#ffb179") if swing_finisher else Color.WHITE
    draw_set_transform(center, swing_angle)
    draw_texture_rect_region(Art.ATTACKS, Rect2(-size * 0.5, size), Art.effect_region(Weapon.Pattern.SLASH, frame), tint)
    draw_set_transform(Vector2.ZERO)
    for hit in hit_points:
        var local_hit := to_local(hit)
        for point in range(5):
            var ray := Vector2.from_angle(point * TAU / 5.0 + swing_angle)
            draw_line(local_hit + ray * (7.0 - opacity * 5.0), local_hit + ray * (20.0 - opacity * 9.0), Color("#fff2be", opacity), 2.5, true)
