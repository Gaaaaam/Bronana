extends Sprite2D

const SIDE := preload("res://assets/art/enemies/monkey_chaser_actions_side_v2.png")
const BACK := preload("res://assets/art/enemies/monkey_chaser_actions_back_v2.png")
const DRAW_SCALE := 0.30
const HOP := preload("res://assets/art/enemies/monkey_yield_hop_v1.png")
const Directions := preload("res://scripts/entities/enemy_direction.gd")
const View := Directions.View
const DIAGONAL_FRONT := preload("res://assets/art/enemies/monkey_actions_diagonal_front_v1.png")
const DIAGONAL_BACK := preload("res://assets/art/enemies/monkey_actions_diagonal_back_v1.png")
const DIAGONAL_HOP := preload("res://assets/art/enemies/monkey_hop_diagonal_v1.png")
var front: Texture2D
const CARRY := preload("res://assets/art/enemies/monkey_carry_v1.png")
const CARRY_RUN := preload("res://assets/art/enemies/monkey_carry_run_v2.png")
const CARRY_VIEW := [2, 1, 0, 1, 2, 3, 4, 3]

## Draws two alternating footfalls per 36 ground pixels; only the art bobs.
func show_carry_run(direction: Vector2, distance: float) -> void:
    var view := Directions.view(direction)
    var phase := fposmod(distance / 36.0, 1.0)
    texture = CARRY_RUN
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    hframes = 4
    vframes = 5
    frame_coords = Vector2i(floori(phase * 4.0), CARRY_VIEW[view])
    flip_h = view in [View.SW, View.W, View.NW]
    scale = Vector2.ONE * 0.46
    position.y = -16.0 - 1.4 * sin(phase * TAU) ** 2

## Selects a hugging stride or tucked hop; facing affects only the drawn frame.
func show_carry(direction: Vector2, step: int, lift: float) -> void:
    var view := Directions.view(direction)
    texture = CARRY
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    hframes = 5
    vframes = 2
    frame_coords = Vector2i(CARRY_VIEW[view], step)
    flip_h = view in [View.SW, View.W, View.NW]
    scale = Vector2.ONE * (54.0 / (CARRY.get_height() / 2.0))
    position.y = -16.0 - lift

## Sets up equal-sized atlas cells with their ground contact just below the enemy origin.
func setup(front_sheet: Texture2D) -> void:
    front = front_sheet
    texture = front
    hframes = 3
    vframes = 3
    scale = Vector2.ONE * DRAW_SCALE
    position.y = -19.0

## Shows a key pose in the selected view. Left and right share one profile sheet.
func show_pose(direction: Vector2, cell: int, vertical_offset: float = 0.0) -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
    var view := Directions.view(direction)
    match view:
        View.N: texture = BACK
        View.NE, View.NW: texture = DIAGONAL_BACK
        View.SE, View.SW: texture = DIAGONAL_FRONT
        View.E, View.W: texture = SIDE
        _: texture = front
    hframes = 3
    vframes = 3
    scale = Vector2.ONE * DRAW_SCALE
    flip_h = view in [View.SW, View.W, View.NW]
    frame = cell
    position.y = -19.0 + vertical_offset

## Selects the hand/foot key for the current hop; lift is visual, in screen pixels.
func show_hop(direction: Vector2, key: int, lift: float) -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
    var view := Directions.view(direction)
    var diagonal := view % 2 == 1
    var row := 1 if view in [View.E, View.W] else (2 if view == View.N else 0)
    if diagonal:
        row = 1 if view in [View.NW, View.NE] else 0
    texture = DIAGONAL_HOP if diagonal else HOP
    hframes = 4
    vframes = 2 if diagonal else 3
    frame_coords = Vector2i(key, row)
    flip_h = view in [View.SW, View.W, View.NW]
    scale = Vector2.ONE
    position.y = -22.0 - lift
