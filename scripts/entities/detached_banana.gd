extends Node2D

const GROUND_SCALE := 0.65
const REST_ANGLE := PI / 3.0

var sprite: Sprite2D
var carried := false
var pulse_time := 0.0

## Retains this field individual while its carrier artwork displays the fruit.
func set_carried(value: bool, ground_point: Vector2) -> void:
    carried = value
    position = ground_point
    visible = not value

func setup(texture: Texture2D) -> void:
    sprite = Sprite2D.new()
    sprite.texture = texture
    sprite.scale = Vector2.ONE * GROUND_SCALE
    sprite.rotation = REST_ANGLE
    add_child(sprite)
    z_index = 3

func tick(delta: float) -> void:
    pulse_time += delta
    if sprite:
        var pulse := 1.0 + sin(pulse_time * 4.0) * 0.04
        sprite.scale = Vector2.ONE * GROUND_SCALE * pulse
        sprite.rotation = REST_ANGLE + sin(pulse_time * 1.4) * 0.08
