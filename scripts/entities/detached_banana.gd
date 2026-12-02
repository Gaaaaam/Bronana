extends Node2D

var sprite: Sprite2D
var pulse_time: float = 0.0

func setup(texture: Texture2D) -> void:
    sprite = Sprite2D.new()
    sprite.texture = texture
    sprite.scale = Vector2(0.052, 0.052)
    add_child(sprite)
    z_index = 3

func tick(delta: float) -> void:
    pulse_time += delta
    if sprite:
        var glow := 1.0 + sin(pulse_time * 4.0) * 0.04
        sprite.scale = Vector2.ONE * 0.052 * glow
        sprite.rotation = sin(pulse_time * 1.4) * 0.08
