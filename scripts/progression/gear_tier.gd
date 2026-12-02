extends RefCounted

const COLORS: Array[Color] = [Color("#dbd0bd"), Color("#8fd5a5"), Color("#8dbffa"), Color("#d8a4fa")]
const PRICE_PREMIUM: Array[int] = [0, 3, 6, 10]
const WAVE_THRESHOLDS: Array[int] = [1, 3, 6, 10, 15]
const TIER_ODDS := [
    [100, 0, 0, 0],
    [72, 28, 0, 0],
    [52, 32, 16, 0],
    [36, 36, 21, 7],
    [18, 35, 30, 17],
]

## Returns the shared color for a weapon or item's tier.
static func color(tier: int) -> Color:
    return COLORS[tier - 1]

## Returns an explicit tier label for cards and weapon slots.
static func label(tier: int) -> String:
    return "%d 级" % tier

## Adds the tier premium to a product's base price.
static func price(base_price: int, tier: int) -> int:
    return base_price + PRICE_PREMIUM[tier - 1]

## Draws a tier using the current wave's odds.
static func roll(wave: int) -> int:
    var band := 0
    for index in range(1, WAVE_THRESHOLDS.size()):
        if wave < WAVE_THRESHOLDS[index]:
            break
        band = index
    var ticket := randi_range(1, 100)
    var weights: Array = TIER_ODDS[band]
    for index in range(weights.size()):
        ticket -= int(weights[index])
        if ticket <= 0:
            return index + 1
    return 1
