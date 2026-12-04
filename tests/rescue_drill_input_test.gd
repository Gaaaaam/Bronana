extends SceneTree

const Drill := preload("res://scripts/rescue_drill.gd")
const Monkey := preload("res://scripts/entities/chaser_monkey.gd")
const Gorilla := preload("res://scripts/entities/gorilla.gd")
var game: Drill
var failed := false
var capture_dir := ""
var frame_id := 0

func _initialize() -> void:
    call_deferred("_run")

func _key(code: Key) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.pressed = true
    game._unhandled_input(event)

func _check(result: bool, label: String) -> void:
    if not result:
        failed = true
        for actor in game.enemies:
            print("actor=", actor.kind, " point=", actor.position, " state=", actor.action if actor is Monkey else actor.phase)
        print("goal=", game.goal_progress, " peels=", game.peels.size(), " player=", game.player.position)
        push_error(label)
    else:
        print("PASS ", label)

func _move(code: Key, pressed: bool) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func _frames(count: int) -> void:
    for step in count:
        game._process(1.0 / 60.0)
        if not capture_dir.is_empty() and step % 4 == 0:
            await process_frame
            RenderingServer.force_draw(false)
            var screen := root.get_texture().get_image()
            var frame := screen.get_region(Rect2i(360, 185, 650, 330))
            var err := frame.save_png(capture_dir.path_join("frame_%04d.png" % frame_id))
            if err != OK:
                failed = true
            frame_id += 1

func _run() -> void:
    capture_dir = OS.get_environment("BRONANA_CAPTURE_DIR")
    game = preload("res://scenes/rescue_drill.tscn").instantiate()
    root.add_child(game)
    game.set_process(false)
    _key(KEY_1)
    _key(KEY_Q)
    await _frames(120)
    _check(game.goal_progress == 1 and game.enemies.is_empty(), "exercise 1: one player-placed peel clears both converging monkeys")
    _key(KEY_2)
    await _frames(47)
    var carrier := game.enemies[0] as Monkey
    _check(carrier.cargo != null, "exercise 2: monkey takes the ground banana")
    _move(KEY_S, true)
    await _frames(24)
    _move(KEY_S, false)
    _key(KEY_Q)
    await _frames(57)
    _key(KEY_E)
    _check(game.attached_count == 10 and game.detached_bananas.is_empty(), "exercise 2: intercept with Q and recover with E")
    _key(KEY_3)
    _key(KEY_Q)
    var thrown := false
    for group in 36:
        if group == 2:
            _move(KEY_S, true)
        if group == 10:
            _move(KEY_S, false)
        await _frames(4)
        for actor in game.enemies:
            if actor is Monkey and actor.action == Monkey.Action.TOSSED:
                thrown = true
    _check(thrown, "exercise 3: player peel launches a monkey into the elite")
    _key(KEY_4)
    await _frames(42)
    var elite := game.enemies[0] as Gorilla
    _check(elite.phase == Gorilla.Phase.LOCK, "exercise 4: roar locks the original position")
    _move(KEY_S, true)
    await _frames(50)
    _move(KEY_S, false)
    _check(game.attached_count == 10 and game.player.position.y > 400.0, "normal movement dodges the locked charge")
    _key(KEY_R)
    _key(KEY_Q)
    _move(KEY_A, true)
    await _frames(20)
    _move(KEY_A, false)
    await _frames(100)
    elite = game.enemies[0] as Gorilla
    _check(game.attached_count == 10 and game.goal_progress == 1 and elite.health < elite.max_health, "retry and Q stop charge before contact")
    _key(KEY_5)
    var held := game.detached_bananas[0]
    var runner := game.enemies[0] as Monkey
    var jumped := false
    for group in 29:
        await _frames(4)
        if runner.action == Monkey.Action.YIELD_LANE and runner.cargo == held:
            jumped = true
    _check(jumped and runner.action == Monkey.Action.CARRY and runner.cargo == held, "exercise 5: real chest beat makes carrier hop and resume without dropping")
    game.free()
    quit(1 if failed else 0)
