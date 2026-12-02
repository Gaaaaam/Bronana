extends Control

const Shop = preload("res://scripts/progression/banana_shop.gd")
const Weapon = preload("res://scripts/weapons/weapon_definition.gd")
const Arsenal = preload("res://scripts/weapons/auto_arsenal.gd")
const WeaponSlots = preload("res://scripts/ui/weapon_slots.gd")
const Art = preload("res://scripts/weapons/weapon_art.gd")
const GOLD := Color("#f6ce80")
const TEXT := Color("#fff4de")
const MUTED := Color("#dbbca3")
const GREEN := Color("#9be0a5")

signal starter_selected(weapon: Weapon)
signal offer_selected(offer: Shop.Offer)
signal continued

var starter_buttons: Array[Button] = []
var offer_buttons: Array[Button] = []
var continue_button: Button
var wallet_label: Label
var loadout: WeaponSlots

## Shows the starting weapon selection and waits for one choice.
func show_starters() -> void:
    _reset_view()
    _label("请选择初始武器", Vector2(142, 149), 38, GOLD)
    _label("靠近敌人时，装备的武器会自动攻击。", Vector2(144, 207), 19, MUTED)
    for index in range(Shop.STARTERS.size()):
        var weapon := Shop.STARTERS[index]
        var button := _card(Vector2(142 + index * 296, 268), Vector2(276, 154), Art.icon(weapon.pattern), GOLD)
        button.text = "%s\n%s" % [weapon.title, weapon.describe()]
        button.pressed.connect(starter_selected.emit.bind(weapon))
        starter_buttons.append(button)

## Builds the shop for the current wave and shows the wallet, offers, and loadout.
func show_shop(stage: int, final_stage: bool, shop: Shop, arsenal: Arsenal) -> void:
    _reset_view()
    _label("香蕉商店", Vector2(110, 54), 40, GOLD)
    _label("第 %d 局结束" % stage, Vector2(112, 109), 17, MUTED)
    _texture(Art.icon(Art.MEAT_ICON), Vector2(822, 66), Vector2(50, 50))
    wallet_label = _label("", Vector2(870, 74), 23, TEXT)
    _label("武器", Vector2(112, 149), 17, GOLD)
    _label("属性道具", Vector2(112, 285), 17, GREEN)
    for index in range(shop.offers.size()):
        var offer := shop.offers[index]
        var icon_index := Art.PASSIVE_ICON
        var accent := offer.item.accent if offer.item != null else GOLD
        if offer.weapon != null:
            icon_index = offer.weapon.pattern
        var card_position := Vector2(112 + (index % 2) * 472, 174 if index < 2 else 310)
        var card := _card(card_position, Vector2(456, 100), Art.icon(icon_index), accent)
        card.pressed.connect(offer_selected.emit.bind(offer))
        offer_buttons.append(card)
    _label("武器栏", Vector2(112, 445), 16, MUTED)
    loadout = WeaponSlots.new()
    loadout.position = Vector2(112, 473)
    add_child(loadout)
    continue_button = _card(Vector2(779, 541), Vector2(261, 55), null, GOLD)
    continue_button.text = "完成本轮" if final_stage else "开始下一局"
    continue_button.pressed.connect(continued.emit)
    refresh_shop(shop, arsenal)

## Refreshes available actions after a purchase without rerolling the shop.
func refresh_shop(shop: Shop, arsenal: Arsenal) -> void:
    wallet_label.text = "猴子肉  %d" % shop.meat
    loadout.show_loadout(arsenal)
    for index in range(offer_buttons.size()):
        var offer := shop.offers[index]
        var card := offer_buttons[index]
        var title := offer.weapon.title if offer.weapon != null else offer.item.title
        var detail := offer.weapon.describe() if offer.weapon != null else offer.item.describe().replace("\n", " · ")
        var status := shop.status(offer, arsenal)
        var price := "%d 块猴子肉" % offer.price
        match status:
            Shop.Status.SOLD: price = "已购入"
            Shop.Status.NO_FUNDS: price += " · 余额不足"
            Shop.Status.FULL: price = "武器栏已满"
        card.text = "%s\n%s\n%s" % [title, detail, price]
        card.disabled = status != Shop.Status.AVAILABLE

func _reset_view() -> void:
    for child in get_children():
        child.hide()
        child.queue_free()
    starter_buttons.clear()
    offer_buttons.clear()
    show()
    var backdrop := ColorRect.new()
    backdrop.color = Color("#24150feb")
    backdrop.size = size
    add_child(backdrop)

func _label(value: String, anchor: Vector2, font_size: int, color: Color) -> Label:
    var control := Label.new()
    control.text = value
    control.position = anchor
    control.add_theme_font_size_override("font_size", font_size)
    control.add_theme_color_override("font_color", color)
    add_child(control)
    return control

func _texture(texture: Texture2D, anchor: Vector2, dimensions: Vector2) -> void:
    var control := TextureRect.new()
    control.position = anchor
    control.size = dimensions
    control.texture = texture
    control.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    control.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    control.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(control)

func _card(anchor: Vector2, dimensions: Vector2, icon: Texture2D, border: Color) -> Button:
    var button := Button.new()
    button.position = anchor
    button.size = dimensions
    button.icon = icon
    if icon != null:
        button.expand_icon = true
        button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.add_theme_constant_override("icon_max_width", 74)
    button.add_theme_font_size_override("font_size", 17)
    button.add_theme_color_override("font_color", TEXT)
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", TEXT)
    button.add_theme_color_override("font_disabled_color", MUTED)
    button.add_theme_stylebox_override("normal", _style(Color("#4d3024"), border))
    button.add_theme_stylebox_override("hover", _style(Color("#69442f"), border.lightened(0.2)))
    button.add_theme_stylebox_override("pressed", _style(Color("#362119"), border))
    button.add_theme_stylebox_override("disabled", _style(Color("#37271e"), Color("#775b45")))
    add_child(button)
    return button

func _style(fill: Color, border: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(2)
    style.set_corner_radius_all(8)
    style.content_margin_left = 12
    style.content_margin_right = 12
    return style
