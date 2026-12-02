extends HBoxContainer

const Arsenal = preload("res://scripts/weapons/auto_arsenal.gd")
const Art = preload("res://scripts/weapons/weapon_art.gd")
const GearTier = preload("res://scripts/progression/gear_tier.gd")

signal slot_selected(index: int)

var icons: Array[TextureRect] = []
var names: Array[Label] = []
var panels: Array[PanelContainer] = []
var selectors: Array[Button] = []
var frames: Array[StyleBoxFlat] = []

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_theme_constant_override("separation", 8)
    frames.append(_slot_frame(Color("#9b7456"), Color("#39231bef")))
    for tier in range(1, GearTier.COLORS.size() + 1):
        var accent := GearTier.color(tier)
        frames.append(_slot_frame(accent, Color("#2d221ddf").lerp(accent, 0.16)))
    var hover := _slot_frame(Color("#fff3db"), Color("#fce7bc35"))
    for index in range(Arsenal.SLOT_COUNT):
        var panel := PanelContainer.new()
        panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
        panel.custom_minimum_size = Vector2(138, 30)
        panel.add_theme_stylebox_override("panel", frames[0])
        add_child(panel)
        panels.append(panel)
        var row := HBoxContainer.new()
        row.alignment = BoxContainer.ALIGNMENT_CENTER
        row.mouse_filter = Control.MOUSE_FILTER_IGNORE
        panel.add_child(row)
        var icon := TextureRect.new()
        icon.custom_minimum_size = Vector2(25, 25)
        icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        icon.hide()
        row.add_child(icon)
        icons.append(icon)
        var label := Label.new()
        label.text = "空栏"
        label.add_theme_font_size_override("font_size", 14)
        label.add_theme_color_override("font_color", Color("#cfbca4"))
        row.add_child(label)
        names.append(label)
        var select := Button.new()
        select.flat = true
        select.tooltip_text = "替换此栏武器"
        select.add_theme_stylebox_override("hover", hover)
        select.add_theme_stylebox_override("focus", hover)
        select.pressed.connect(slot_selected.emit.bind(index))
        panel.add_child(select)
        select.hide()
        selectors.append(select)

## Displays the contents of each of the six weapon slots.
func show_loadout(arsenal: Arsenal) -> void:
    for index in range(Arsenal.SLOT_COUNT):
        var equipped := index < arsenal.slots.size()
        icons[index].visible = equipped
        if equipped:
            var weapon := arsenal.slots[index].definition
            icons[index].texture = Art.icon(weapon.pattern)
            names[index].text = "%s %s" % [GearTier.label(weapon.tier), weapon.title]
            names[index].add_theme_color_override("font_color", GearTier.color(weapon.tier).lerp(Color.WHITE, 0.32))
            panels[index].add_theme_stylebox_override("panel", frames[weapon.tier])
        else:
            icons[index].texture = null
            names[index].text = "空栏"
            names[index].add_theme_color_override("font_color", Color("#af9c89"))
            panels[index].add_theme_stylebox_override("panel", frames[0])

## Enables the weapon-slot buttons while choosing a full-loadout replacement.
func set_replacement_enabled(enabled: bool) -> void:
    for button in selectors:
        button.visible = enabled

func _slot_frame(border: Color, fill: Color) -> StyleBoxFlat:
    var frame := StyleBoxFlat.new()
    frame.bg_color = fill
    frame.border_color = border
    frame.set_corner_radius_all(5)
    frame.set_border_width_all(1)
    return frame
