extends Resource

const GearTier = preload("res://scripts/progression/gear_tier.gd")

enum Pattern { SLASH, THRUST, SHOT, SHOCKWAVE }

@export var title: String
@export var attack_label: String
@export var pattern: Pattern
@export_range(1, 4, 1) var tier := 1
@export var base_damage: int
@export var base_reach: float
@export var base_interval: float
@export var base_price: int
var damage: int:
    get:
        return base_damage + tier - 1
var reach: float:
    get:
        return base_reach * (1.0 + (tier - 1) * 0.07)
var interval: float:
    get:
        return base_interval * (1.0 - (tier - 1) * 0.08)
var price: int:
    get:
        return GearTier.price(base_price, tier)

## Returns the variant at the requested tier without changing the catalogue weapon.
func at_tier(target_tier: int) -> Resource:
    if target_tier == tier:
        return self
    var variant = duplicate()
    variant.tier = target_tier
    return variant

## Formats the weapon's tier-adjusted stats for the opening selection and shop.
func describe() -> String:
    return "%s · 伤害 %d\n射程 %.0f · %.2f 秒/击" % [attack_label, damage, reach, interval]
