extends Sprite2D

const SIDE := preload("res://assets/art/enemies/monkey_chaser_actions_side_v2.png")
const BACK := preload("res://assets/art/enemies/monkey_chaser_actions_back_v2.png")
const DRAW_SCALE := 0.30
var front: Texture2D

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
    var profile := absf(direction.x) > absf(direction.y)
    texture = SIDE if profile else (BACK if direction.y < 0.0 else front)
    flip_h = profile and direction.x < 0.0
    frame = cell
    position.y = -19.0 + vertical_offset
