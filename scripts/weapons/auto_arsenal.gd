extends Node2D

const Enemy = preload("res://scripts/entities/enemy.gd")
const Weapon = preload("res://scripts/weapons/weapon_definition.gd")
const Pattern = Weapon.Pattern
const Art = preload("res://scripts/weapons/weapon_art.gd")
const SLOT_COUNT := 6
const EFFECT_TIME := 0.24

class EquippedWeapon:
    var definition: Weapon
    var cooldown := 0.0
    var effect_left := 0.0
    var origin := Vector2.ZERO
    var direction := Vector2.RIGHT
    var impact := Vector2.ZERO
    var reach := 0.0

    func _init(weapon: Weapon) -> void:
        definition = weapon

var slots: Array[EquippedWeapon] = []
var damage_bonus := 0
var attack_rate := 1.0
var range_multiplier := 1.0

## Adds a weapon to the next free slot. Duplicate weapons have independent cooldowns.
func equip(weapon: Weapon) -> bool:
    if slots.size() >= SLOT_COUNT:
        return false
    slots.append(EquippedWeapon.new(weapon))
    return true

## Replaces the explicitly selected weapon. The new weapon starts ready.
func replace_weapon(index: int, weapon: Weapon) -> bool:
    if index < 0 or index >= slots.size():
        return false
    slots[index] = EquippedWeapon.new(weapon)
    return true

## Advances weapon clocks and fires each ready weapon at its nearest living target.
func tick(delta: float, origin: Vector2, enemies: Array[Enemy], enabled: bool) -> void:
    for slot in slots:
        slot.cooldown = maxf(0.0, slot.cooldown - delta)
        slot.effect_left = maxf(0.0, slot.effect_left - delta)
        if not enabled or slot.cooldown > 0.0:
            continue
        var reach := slot.definition.reach * range_multiplier
        var target := _nearest_target(origin, reach, enemies)
        if target != null:
            _fire(slot, origin, reach, target, enemies)
    queue_redraw()

## Readies equipped weapons for a new wave and removes completed attack effects.
func reset() -> void:
    for slot in slots:
        slot.cooldown = 0.0
        slot.effect_left = 0.0
    queue_redraw()

func _nearest_target(origin: Vector2, reach: float, enemies: Array[Enemy]) -> Enemy:
    var closest: Enemy
    var best := reach * reach
    for enemy in enemies:
        if not is_instance_valid(enemy) or enemy.is_defeated:
            continue
        var distance := origin.distance_squared_to(enemy.global_position)
        if distance <= best:
            best = distance
            closest = enemy
    return closest

func _fire(slot: EquippedWeapon, origin: Vector2, reach: float, target: Enemy, enemies: Array[Enemy]) -> void:
    var weapon := slot.definition
    slot.origin = origin
    slot.impact = target.global_position
    slot.direction = origin.direction_to(slot.impact)
    if slot.direction.is_zero_approx():
        slot.direction = Vector2.RIGHT
    slot.reach = reach
    slot.effect_left = EFFECT_TIME
    slot.cooldown = weapon.interval / attack_rate
    var damage := weapon.damage + damage_bonus
    if weapon.pattern == Pattern.SHOT:
        target.take_damage(damage, slot.direction, 58.0, 0.1)
        return
    for enemy in enemies:
        if not is_instance_valid(enemy) or enemy.is_defeated:
            continue
        var offset := enemy.global_position - origin
        if _in_pattern(weapon.pattern, offset, reach, slot.direction):
            var push := offset.normalized() if not offset.is_zero_approx() else slot.direction
            var heavy := weapon.pattern == Pattern.SHOCKWAVE
            enemy.take_damage(damage, push, 150.0 if heavy else 88.0, 0.2 if heavy else 0.12)

func _in_pattern(pattern: Weapon.Pattern, offset: Vector2, reach: float, direction: Vector2) -> bool:
    if offset.length_squared() > reach * reach:
        return false
    if pattern == Pattern.SLASH:
        return offset.is_zero_approx() or offset.normalized().dot(direction) >= 0.71
    if pattern == Pattern.THRUST:
        return offset.dot(direction) >= 0.0 and absf(offset.cross(direction)) <= 21.0
    return true

func _draw() -> void:
    for slot in slots:
        if slot.effect_left <= 0.0:
            continue
        var progress := 1.0 - slot.effect_left / EFFECT_TIME
        var frame := mini(3, floori(progress * 4.0))
        var pattern := slot.definition.pattern
        var center := slot.origin
        var size := Vector2.ONE * slot.reach * 1.45
        match pattern:
            Pattern.SLASH:
                center += slot.direction * slot.reach * 0.54
            Pattern.THRUST:
                center += slot.direction * slot.reach * 0.52
                size = Vector2(slot.reach * 1.4, slot.reach * 0.72)
            Pattern.SHOT:
                center = slot.origin.lerp(slot.impact, minf(1.0, progress * 1.55))
                size = Vector2(86, 86)
            Pattern.SHOCKWAVE:
                size = Vector2.ONE * slot.reach * 2.45
        draw_set_transform(to_local(center), slot.direction.angle())
        draw_texture_rect_region(Art.ATTACKS, Rect2(-size * 0.5, size), Art.effect_region(pattern, frame))
