extends Resource

enum Pattern { SLASH, THRUST, SHOT, SHOCKWAVE }

@export var title: String
@export var attack_label: String
@export var pattern: Pattern
@export var damage: int
@export var reach: float
@export var interval: float
@export var price: int

## Formats the weapon's base stats for the opening selection and shop.
func describe() -> String:
    return "%s · 伤害 %d\n射程 %.0f · %.2f 秒/击" % [attack_label, damage, reach, interval]
