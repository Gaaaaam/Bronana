extends Node2D

var sprite: Sprite2D
var lifetime: float = 8.0
var radius: float = 52.0
var pulse_time: float = 0.0

func setup(texture: Texture2D) -> void:
    sprite = Sprite2D.new()
    sprite.texture = texture
    sprite.scale = Vector2(0.052, 0.052)
    add_child(sprite)
    z_index = 2

func tick(delta: float) -> void:
    lifetime -= delta
    pulse_time += delta
    if sprite:
        var glow := 1.0 + sin(pulse_time * 5.0) * 0.06
        sprite.scale = Vector2.ONE * 0.052 * glow
        sprite.modulate.a = clampf(lifetime / 1.0, 0.35, 1.0)
