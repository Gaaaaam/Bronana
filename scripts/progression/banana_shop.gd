extends RefCounted

const Weapon = preload("res://scripts/weapons/weapon_definition.gd")
const Arsenal = preload("res://scripts/weapons/auto_arsenal.gd")
const Progression = preload("res://scripts/progression/run_progression.gd")
const Item = preload("res://scripts/progression/upgrade_item.gd")
const GearTier = preload("res://scripts/progression/gear_tier.gd")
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
    var tier: int
    var sold := false

    func _init(product: Resource) -> void:
        if product is Weapon:
            weapon = product
            price = weapon.price
            tier = weapon.tier
        else:
            item = product
            price = item.shop_price
            tier = item.tier

var meat := 0
var offers: Array[Offer] = []

## Rolls two weapon and two item offers, reserving a graft strap if stranded.
func open(wave: int, needs_banana: bool) -> void:
    offers.clear()
    var weapons := STARTERS.duplicate()
    weapons.append(DURIAN_MAUL)
    weapons.shuffle()
    for index in range(2):
        offers.append(Offer.new(weapons[index].at_tier(GearTier.roll(wave))))
    for item in Progression.draw_items(2, wave, needs_banana):
        offers.append(Offer.new(item))

## Reports the current reason a product can or cannot be purchased.
func status(offer: Offer, arsenal: Arsenal) -> Status:
    if offer.sold:
        return Status.SOLD
    if meat < offer.price:
        return Status.NO_FUNDS
    if offer.weapon != null and arsenal.slots.size() >= Arsenal.SLOT_COUNT:
        return Status.FULL
    return Status.AVAILABLE

## Buys an unsold offer. A full loadout needs an explicit replacement slot.
func buy(offer: Offer, arsenal: Arsenal, progression: Progression, replace_slot: int = -1) -> bool:
    if not offers.has(offer):
        return false
    var available := status(offer, arsenal)
    if available == Status.FULL:
        if not arsenal.replace_weapon(replace_slot, offer.weapon):
            return false
    elif available != Status.AVAILABLE or replace_slot != -1:
        return false
    elif offer.weapon != null:
        if not arsenal.equip(offer.weapon):
            return false
    else:
        progression.apply_item(offer.item)
    meat -= offer.price
    offer.sold = true
    return true
