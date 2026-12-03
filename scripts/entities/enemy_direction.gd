extends RefCounted

enum View { E, SE, S, SW, W, NW, N, NE }

## Selects the nearest 45-degree screen view. A zero direction defaults to the front.
static func view(direction: Vector2) -> int:
    if direction.is_zero_approx():
        return View.S
    return posmod(roundi(direction.angle() / (TAU / 8.0)), 8)

## Unit vector for presentation only; never quantize an attack or movement target.
static func unit(octant: int) -> Vector2:
    return Vector2.from_angle(octant * TAU / 8.0)
