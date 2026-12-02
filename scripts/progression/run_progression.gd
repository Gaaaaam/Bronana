extends RefCounted

const UpgradeItem = preload("res://scripts/progression/upgrade_item.gd")
const GearTier = preload("res://scripts/progression/gear_tier.gd")
const GRAFT_STRAP: UpgradeItem = preload("res://resources/upgrades/graft_strap.tres")
const CATALOG: Array[UpgradeItem] = [
    preload("res://resources/upgrades/whetstone.tres"),
    preload("res://resources/upgrades/windup_spring.tres"),
    preload("res://resources/upgrades/peel_boots.tres"),
    preload("res://resources/upgrades/crescent_guard.tres"),
    GRAFT_STRAP,
    preload("res://resources/upgrades/seed_pendant.tres"),
]
const CHOICE_COUNT := 3
const BASE_XP_TO_LEVEL := 5
const XP_INCREASE_PER_LEVEL := 2

var level := 1
var xp := 0
var pending_upgrades := 0
var options: Array[UpgradeItem] = []
var _bonuses: Dictionary[int, int] = {}

## Returns the XP threshold at the current level.
func xp_to_level() -> int:
    return BASE_XP_TO_LEVEL + (level - 1) * XP_INCREASE_PER_LEVEL

## Adds collected XP and returns how many upgrade choices it earned.
func gain_xp(amount: int) -> int:
    xp += amount
    var gained_levels := 0
    while xp >= xp_to_level():
        xp -= xp_to_level()
        level += 1
        gained_levels += 1
    pending_upgrades += gained_levels
    return gained_levels

## Drafts three distinct items for the oldest pending upgrade.
func roll_options(wave: int, needs_banana: bool) -> void:
    if pending_upgrades <= 0 or not options.is_empty():
        return
    options = draw_items(CHOICE_COUNT, wave, needs_banana)

## Picks distinct item types at wave-appropriate tiers for upgrades or the store.
static func draw_items(count: int, wave: int, needs_banana: bool) -> Array[UpgradeItem]:
    var pool := CATALOG.duplicate()
    pool.shuffle()
    var selected := pool.slice(0, count)
    if needs_banana and GRAFT_STRAP not in selected:
        selected[count - 1] = GRAFT_STRAP
    var draws: Array[UpgradeItem] = []
    for item: UpgradeItem in selected:
        var tier := 1 if needs_banana and item == GRAFT_STRAP else GearTier.roll(wave)
        draws.append(item.at_tier(tier) as UpgradeItem)
    return draws

## Applies a currently offered item and consumes exactly one pending upgrade.
func choose(item: UpgradeItem) -> bool:
    if pending_upgrades <= 0 or not options.has(item):
        return false
    apply_item(item)
    pending_upgrades -= 1
    options.clear()
    return true

## Adds the stat bonus for a granted or purchased item.
func apply_item(item: UpgradeItem) -> void:
    _bonuses[item.stat] = bonus(item.stat) + item.amount

## Returns the accumulated flat points or percentage points for a stat.
func bonus(stat: UpgradeItem.Stat) -> int:
    return _bonuses.get(stat, 0)

## Converts percentage-point bonuses into a multiplier of the base stat.
func multiplier(stat: UpgradeItem.Stat) -> float:
    return 1.0 + bonus(stat) * 0.01
