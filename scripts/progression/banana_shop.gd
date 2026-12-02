extends RefCounted

const Weapon = preload("res://scripts/weapons/weapon_definition.gd")
const Arsenal = preload("res://scripts/weapons/auto_arsenal.gd")
const Progression = preload("res://scripts/progression/run_progression.gd")
const Item = preload("res://scripts/progression/upgrade_item.gd")
const STARTERS: Array[Weapon] = [
    preload("res://resources/weapons/orchard_blade.tres"),
    preload("res://resources/weapons/vine_spear.tres"),
    preload("res://resources/weapons/shell_sling.tres"),
]
const DURIAN_MAUL: Weapon = preload("res://resources/weapons/durian_maul.tres")

enum Status { AVAILABLE, SOLD, NO_FUNDS, FULL }

class Offer:
    var weapon: Weapon
    var item: Item
    var price: int
    var sold := false

    func _init(product: Resource) -> void:
        if product is Weapon:
            weapon = product
            price = weapon.price
        else:
            item = product
            price = item.shop_price

var meat := 0
var offers: Array[Offer] = []

## Rolls two weapon and two item offers, reserving a graft strap if stranded.
func open(needs_banana: bool) -> void:
    offers.clear()
    var weapons := STARTERS.duplicate()
    weapons.append(DURIAN_MAUL)
    weapons.shuffle()
    var items := Progression.CATALOG.duplicate()
    items.shuffle()
    if needs_banana and Progression.GRAFT_STRAP not in items.slice(0, 2):
        items[1] = Progression.GRAFT_STRAP
    for index in range(2):
        offers.append(Offer.new(weapons[index]))
    for index in range(2):
        offers.append(Offer.new(items[index]))

## Reports the current reason a product can or cannot be purchased.
func status(offer: Offer, arsenal: Arsenal) -> Status:
    if offer.sold:
        return Status.SOLD
    if offer.weapon != null and arsenal.slots.size() >= Arsenal.SLOT_COUNT:
        return Status.FULL
    return Status.AVAILABLE if meat >= offer.price else Status.NO_FUNDS

## Equips or applies an unsold product and debits the wallet on success.
func buy(offer: Offer, arsenal: Arsenal, progression: Progression) -> bool:
    if not offers.has(offer) or status(offer, arsenal) != Status.AVAILABLE:
        return false
    if offer.weapon != null:
        if not arsenal.equip(offer.weapon):
            return false
    else:
        progression.apply_item(offer.item)
    meat -= offer.price
    offer.sold = true
    return true
