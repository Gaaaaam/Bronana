extends Node2D

const FINGER := preload("res://assets/art/characters/bunch_finger.svg")
const STEM := preload("res://assets/art/characters/bunch_stem.svg")
const ANGLES := [62.0, -62.0, 32.0, -32.0, 0.0]
const ANCHOR := Vector2(0, -22)
const OUTLINE := [Vector2(0, 2), Vector2(-5, 11), Vector2(-11, 19), Vector2(-14, 27), Vector2(-14, 39), Vector2(-11, 52), Vector2(-3, 67), Vector2(1, 69), Vector2(5, 66), Vector2(11, 51), Vector2(14, 35), Vector2(13, 25), Vector2(9, 17), Vector2(4, 10), Vector2(4, 3)]

var visible_fingers: int = 0
var contours: Array[PackedVector2Array] = []

func _init() -> void:
    for angle: float in ANGLES:
        var polygon := PackedVector2Array()
        for point: Vector2 in OUTLINE:
            polygon.append(ANCHOR + point.rotated(deg_to_rad(angle)))
        contours.append(polygon)

## Updates drawing and edible contours together from the current mount counts.
func set_mounts(attached: int, capacity: int) -> void:
    var count := ceili(ANGLES.size() * float(clampi(attached, 0, capacity)) / capacity) if capacity > 0 else 0
    if visible_fingers != count:
        visible_fingers = count
        queue_redraw()

func _draw() -> void:
    draw_set_transform(ANCHOR + Vector2.DOWN * 68, 0, Vector2(8 + 7.6 * visible_fingers, 5))
    draw_circle(Vector2.ZERO, 1, Color("6435092e"))
    for index in range(ANGLES.size() - visible_fingers, ANGLES.size()):
        draw_set_transform(ANCHOR, deg_to_rad(ANGLES[index]))
        draw_texture(FINGER, Vector2(-20, -4))
    draw_set_transform(ANCHOR)
    draw_texture(STEM, Vector2(-17, -20))

## Returns the closest edible world point, or Vector2.INF when no fruit is attached.
func closest_fruit_point(origin: Vector2) -> Vector2:
    var local_origin := to_local(origin)
    var best := Vector2.INF
    var best_distance := INF
    for index in range(contours.size() - visible_fingers, contours.size()):
        var polygon := contours[index]
        if Geometry2D.is_point_in_polygon(local_origin, polygon):
            return origin
        for edge in polygon.size():
            var candidate := Geometry2D.get_closest_point_to_segment(local_origin, polygon[edge - 1], polygon[edge])
            var distance := local_origin.distance_squared_to(candidate)
            if distance < best_distance:
                best_distance = distance
                best = candidate
    return to_global(best) if best.is_finite() else Vector2.INF

## Checks a world-space palm sweep against only the currently drawn fingers.
func touches_sweep(origin: Vector2, tip: Vector2, radius: float = 0.0) -> bool:
    var start := to_local(origin)
    var end := to_local(tip)
    for index in range(contours.size() - visible_fingers, contours.size()):
        var polygon := contours[index]
        if Geometry2D.is_point_in_polygon(start, polygon) or Geometry2D.is_point_in_polygon(end, polygon):
            return true
        for edge in polygon.size():
            if Geometry2D.segment_intersects_segment(start, end, polygon[edge - 1], polygon[edge]) != null:
                return true
            if radius > 0.0:
                var closest := Geometry2D.get_closest_points_between_segments(start, end, polygon[edge - 1], polygon[edge])
                if closest[0].distance_squared_to(closest[1]) <= radius * radius:
                    return true
    return false
