extends Node2D

const Gorilla := preload("res://scripts/entities/gorilla.gd")
const Monkey := preload("res://scripts/entities/chaser_monkey.gd")
const Directions := preload("res://scripts/entities/enemy_direction.gd")
const FRONT := preload("res://assets/art/enemies/monkey_chaser_actions_front_v2.png")
const NAMES := ["N · 正上", "NE · 右上", "E · 正右", "SE · 右下", "S · 正下", "SW · 左下", "W · 正左", "NW · 左上"]
const BOUNDS := Rect2(-500, -500, 1000, 1000)

var gorillas: Array[Gorilla] = []
var monkeys: Array[Monkey] = []
var age := 0.0
var compare_gaits := true

func _ready() -> void:
    _restart()

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
        compare_gaits = not compare_gaits
        _restart()
        queue_redraw()

func _restart() -> void:
    for carrier in get_children():
        carrier.free()
    gorillas.clear()
    monkeys.clear()
    age = 0.0
    for index in 8:
        var gorilla := Gorilla.new()
        var monkey := Monkey.new()
        gorilla.setup("gorilla", Gorilla.KEYS)
        monkey.setup("monkey", FRONT)
        gorilla.cues_enabled = false
        gorillas.append(gorilla)
        monkeys.append(monkey)
        for unit in [gorilla, monkey]:
            var carrier := Node2D.new()
            add_child(carrier)
            carrier.add_child(unit)
        _place(index)
        var direction := Directions.unit((index + Directions.View.N) % 8)
        if compare_gaits:
            var fruit := Monkey.Fruit.new()
            monkey.get_parent().add_child(fruit)
            monkey.carry(fruit, direction * 600.0)
        gorilla.advance(0.0, direction * 195.0, false, direction * 195.0, BOUNDS)
        monkey.tick(0.0, direction * 280.0)

func _place(index: int) -> void:
    var origin := Vector2(12 + 285 * (index % 4), 81 + 265 * floori(index / 4.0))
    var gorilla := gorillas[index]
    var follow := 1.0 if compare_gaits else 0.91
    gorilla.get_parent().position = origin + Vector2(83, 155) - gorilla.position * follow
    if is_instance_valid(monkeys[index]):
        var monkey := monkeys[index]
        monkey.get_parent().position = origin + Vector2(208, 155) - monkey.position * follow

func _process(delta: float) -> void:
    var previous := age
    age += delta
    if age >= 3.95:
        _restart()
        return
    for index in 8:
        var direction := Directions.unit((index + Directions.View.N) % 8)
        var gorilla := gorillas[index]
        var target := direction * 195.0
        if compare_gaits:
            gorilla.advance(delta, direction * 600.0, false, target, BOUNDS)
            monkeys[index].tick(delta, Vector2.ZERO)
            _place(index)
            continue
        gorilla.advance(delta, target, age >= 0.70, target, BOUNDS)
        if not is_instance_valid(monkeys[index]):
            _place(index)
            continue
        var monkey := monkeys[index]
        monkey.tick(delta, direction * 280.0)
        if previous < 0.32 and age >= 0.32:
            gorilla.mark_eaten()
        if previous < 0.55 and age >= 0.55:
            monkey.begin_grab(gorilla, monkey.global_position + direction * 30.0)
        if monkey.palm_closed():
            monkey.finish_grab(true)
        if previous < 1.33 and age >= 1.33:
            monkey.clear_lane(monkey.position + direction * Gorilla.YIELD_DISTANCE)
        if previous < 2.75 and age >= 2.75:
            gorilla.slip_from(gorilla.position - direction)
            monkey.slip_from(monkey.position - direction)
        _place(index)

func _draw() -> void:
    draw_rect(Rect2(0, 0, 1152, 648), Color("30282d"))
    var caption := "猩猩体量 · 小猴抱蕉跑" if compare_gaits else "猩猩：追逐 → 捶胸 → 扑击    ·    小猴：追逐 → 抓取 → 侧跳"
    draw_string(ThemeDB.fallback_font, Vector2(22, 47), "八向检视   /   " + caption + "      [Space] 切换", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("fff1c4"))
    for index in 8:
        var origin := Vector2(12 + 285 * (index % 4), 81 + 265 * floori(index / 4.0))
        draw_rect(Rect2(origin, Vector2(274, 246)), Color("e5b67c"))
        draw_string(ThemeDB.fallback_font, origin + Vector2(15, 35), NAMES[index], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("472b27"))
