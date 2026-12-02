extends Node2D

const Art = preload("res://scripts/weapons/weapon_art.gd")
enum Kind { EXPERIENCE, MONKEY_MEAT }

var kind: Kind
var amount: int
var age := 0.0
var meat_sprite: AtlasTexture

## Initializes one battlefield drop with its type and collectible amount.
func _init(pickup_kind: Kind, value: int) -> void:
    kind = pickup_kind
    amount = value
    z_index = 4
    if kind == Kind.MONKEY_MEAT:
        meat_sprite = Art.icon(Art.MEAT_ICON)

func _process(delta: float) -> void:
    age += delta
    queue_redraw()

func _draw() -> void:
    var radius := 11.0 if amount > 1 else 7.0
    draw_set_transform(Vector2(0.0, 3.0), 0.0, Vector2(1.0, 0.35))
    draw_circle(Vector2.ZERO, radius + 4.0, Color("#45302162"), true, -1.0, true)
    draw_set_transform(Vector2(0.0, -4.0 + sin(age * 4.0) * 1.8))
    if kind == Kind.MONKEY_MEAT:
        var size := Vector2.ONE * (radius * 4.3)
        draw_texture_rect(meat_sprite, Rect2(-size * 0.5, size), false)
        return
    draw_circle(Vector2.ZERO, radius + 4.0, Color("#55e7c74c"), true, -1.0, true)
    var seed := PackedVector2Array([
        Vector2(0.0, -1.2), Vector2(0.85, -0.1), Vector2(0.55, 0.74), Vector2(-0.55, 0.74), Vector2(-0.85, -0.1)
    ])
    seed = Transform2D(0.0, Vector2.ONE * radius, 0.0, Vector2.ZERO) * seed
    draw_colored_polygon(seed, Color("#62dfad"))
    seed.append(seed[0])
    draw_polyline(seed, Color("#244639"), 2.3, true)
    draw_line(Vector2(-radius * 0.23, -radius * 0.15), Vector2(0, -radius * 0.65), Color("#edffbc"), 2.0, true)
