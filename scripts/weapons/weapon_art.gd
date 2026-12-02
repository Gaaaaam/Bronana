extends RefCounted

const ICONS: Texture2D = preload("res://assets/art/items/arsenal_icons_v1.png")
const ATTACKS: Texture2D = preload("res://assets/art/effects/weapon_attacks_v1.png")
const MEAT_ICON := 4
const PASSIVE_ICON := 5

## Returns a single transparent item sprite from the shop and pickup atlas.
static func icon(index: int) -> AtlasTexture:
    var cell_size := ICONS.get_size() / Vector2(3, 2)
    var texture := AtlasTexture.new()
    texture.atlas = ICONS
    texture.region = Rect2(Vector2(index % 3, floori(index / 3.0)) * cell_size, cell_size)
    texture.filter_clip = true
    return texture

## Returns a frame region from one row (weapon pattern) of the attack atlas.
static func effect_region(row: int, frame: int) -> Rect2:
    var cell_size := ATTACKS.get_size() / 4.0
    return Rect2(Vector2(frame, row) * cell_size, cell_size)
