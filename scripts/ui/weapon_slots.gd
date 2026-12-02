extends HBoxContainer

const Arsenal = preload("res://scripts/weapons/auto_arsenal.gd")
const Art = preload("res://scripts/weapons/weapon_art.gd")

var icons: Array[TextureRect] = []
var names: Array[Label] = []

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_theme_constant_override("separation", 8)
    var frame := StyleBoxFlat.new()
    frame.bg_color = Color("#39231bef")
    frame.border_color = Color("#a47b53")
    frame.set_corner_radius_all(5)
    frame.set_border_width_all(1)
    for index in range(Arsenal.SLOT_COUNT):
        var panel := PanelContainer.new()
        panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
        panel.custom_minimum_size = Vector2(138, 30)
        panel.add_theme_stylebox_override("panel", frame)
        add_child(panel)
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

## Displays the contents of each of the six weapon slots.
func show_loadout(arsenal: Arsenal) -> void:
    for index in range(Arsenal.SLOT_COUNT):
        var equipped := index < arsenal.slots.size()
        icons[index].visible = equipped
        if equipped:
            var weapon := arsenal.slots[index].definition
            icons[index].texture = Art.icon(weapon.pattern)
            names[index].text = weapon.title
        else:
            icons[index].texture = null
            names[index].text = "空栏"
        names[index].modulate = Color.WHITE if equipped else Color(1.0, 1.0, 1.0, 0.65)
