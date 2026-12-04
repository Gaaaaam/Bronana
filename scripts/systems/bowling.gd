extends RefCounted

const Monkey := preload("res://scripts/entities/chaser_monkey.gd")
const Gorilla := preload("res://scripts/entities/gorilla.gd")

## Sweeps the slide relative to each target's movement; resolves only the earliest contact.
static func resolve(monkey: Monkey, enemies: Array[Node2D], previous: Dictionary, bounds: Rect2) -> void:
    if not monkey.bowling or monkey.is_dead:
        return
    var first: Node2D
    var first_time := INF
    for other in enemies:
        if other == monkey or other.is_dead:
            continue
        var radius := 21.0
        if other is Gorilla:
            if other.slip_timer > 0.0:
                continue
            radius = 35.0
        elif not other is Monkey or not other.can_be_bowled():
            continue
        var origin: Vector2 = previous.get(other, other.position) if monkey.slide_from != monkey.position else other.position
        var start := monkey.slide_from - origin
        var travel := monkey.position - other.position - start
        var contact := _entry(start, travel, radius)
        if contact < first_time:
            first_time = contact
            first = other
    if not first:
        return
    monkey.bowling = false
    if first is Gorilla:
        monkey.position = monkey.slide_from.lerp(monkey.position, first_time)
        monkey.tossed(first.deflect(monkey.position, bounds))
    else:
        first.knocked_down(monkey.fall_facing)

static func _entry(start: Vector2, travel: Vector2, radius: float) -> float:
    var gap := start.length_squared() - radius * radius
    if gap <= 0.0:
        return 0.0
    var length_sq := travel.length_squared()
    var projection := start.dot(travel)
    var discriminant := projection * projection - length_sq * gap
    if length_sq <= 0.00001 or projection >= 0.0 or discriminant < 0.0:
        return INF
    var entry := (-projection - sqrt(discriminant)) / length_sq
    return entry if entry <= 1.0 else INF
