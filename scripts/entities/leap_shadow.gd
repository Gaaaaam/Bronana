extends Node2D

var breadth := 0.0
var opacity := 0.0

## Places a soft contact cue behind the body, without affecting ground collisions.
func show_at_height(width: float, lift_ratio: float) -> void:
    z_index = -1
    visible = true
    breadth = width * lerpf(1.0, 0.72, lift_ratio)
    opacity = lerpf(0.24, 0.13, lift_ratio)
    queue_redraw()

func _draw() -> void:
    draw_set_transform(Vector2(0, 10), 0.0, Vector2(1.0, 0.25))
    draw_circle(Vector2.ZERO, breadth, Color(0.24, 0.12, 0.09, opacity), true, -1.0, true)
