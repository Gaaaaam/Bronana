extends Resource

enum Stat { DAMAGE, ATTACK_SPEED, MOVE_SPEED, SWING_RANGE, CAPACITY, PICKUP_RANGE }

@export var stat: Stat
@export var title: String
@export var amount: int
@export var accent: Color
@export var shop_price: int = 6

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
