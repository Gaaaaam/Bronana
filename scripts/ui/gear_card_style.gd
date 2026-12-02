extends RefCounted

const Tier = preload("res://scripts/progression/gear_tier.gd")

## Styles a purchase or upgrade card by tier, retaining color when disabled.
static func apply(button: Button, tier: int) -> void:
    var accent := Tier.color(tier)
    button.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.44))
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", accent.lerp(Color.WHITE, 0.6))
    button.add_theme_color_override("font_disabled_color", accent.lerp(Color("#a79a91"), 0.30))
    button.add_theme_stylebox_override("normal", _frame(Color("#30221e").lerp(accent, 0.21), accent))
    button.add_theme_stylebox_override("hover", _frame(Color("#3f2b29").lerp(accent, 0.33), accent.lightened(0.24)))
    button.add_theme_stylebox_override("pressed", _frame(Color("#251916").lerp(accent, 0.18), accent))
    button.add_theme_stylebox_override("disabled", _frame(Color("#2a211e").lerp(accent, 0.12), accent.darkened(0.26)))

static func _frame(fill: Color, border: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(2)
    style.set_corner_radius_all(8)
    style.content_margin_left = 12
    style.content_margin_right = 12
    return style
