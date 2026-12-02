extends Resource

const GearTier = preload("res://scripts/progression/gear_tier.gd")

enum Stat { DAMAGE, ATTACK_SPEED, MOVE_SPEED, SWING_RANGE, CAPACITY, PICKUP_RANGE }

@export var stat: Stat
@export var title: String
@export_range(1, 4, 1) var tier := 1
@export var base_amount: int
@export var base_price: int = 6
var amount: int:
    get:
        if stat == Stat.DAMAGE or stat == Stat.CAPACITY:
            return base_amount + tier - 1
        return roundi(base_amount * (1.0 + (tier - 1) * 0.5))
var shop_price: int:
    get:
        return GearTier.price(base_price, tier)

## Returns the variant at the requested tier without changing the catalogue item.
func at_tier(target_tier: int) -> Resource:
    if target_tier == tier:
        return self
    var variant = duplicate()
    variant.tier = target_tier
    return variant

## Describes the item's stat increase for the upgrade card.
func describe() -> String:
    match stat:
        Stat.DAMAGE: return "攻击伤害 +%d" % amount
        Stat.ATTACK_SPEED: return "攻击速度 +%d%%" % amount
        Stat.MOVE_SPEED: return "移动速度 +%d%%" % amount
        Stat.SWING_RANGE: return "攻击范围 +%d%%" % amount
        Stat.CAPACITY: return "挂载上限 +%d\n立即长出 %d 根香蕉" % [amount, amount]
        Stat.PICKUP_RANGE: return "拾取范围 +%d 像素" % amount
    return ""
