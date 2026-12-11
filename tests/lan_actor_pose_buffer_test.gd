extends SceneTree

const BUFFER := preload("res://scripts/multiplayer/lan_actor_pose_buffer.gd")

func _initialize() -> void:
    for fps in [30, 60, 120]:
        for delay in [0.075, 0.1]:
            _test_walk(fps, delay)
    _test_short_teleport()
    print("LAN_ACTOR_POSE_BUFFER_OK")
    quit()

func _test_short_teleport() -> void:
    var frames := SpriteFrames.new()
    var buffer := BUFFER.new(0.1)
    buffer.push(0.0, Vector2.ZERO, &"idle", 0.0, 1)
    buffer.push(0.05, Vector2(100, -40), &"idle", 0.0, -1, 1)
    buffer.push(0.1, Vector2(102, -40), &"idle", 0.0, -1, 1)
    assert(buffer.samples.size() == 2, "The new teleport revision must discard old poses once")
    assert(buffer.advance(1.0 / 60.0, frames)[0] == Vector2(100, -40), "A short teleport must snap to its arrival")

func _test_walk(fps: int, delay: float) -> void:
    var frames := SpriteFrames.new()
    frames.add_animation(&"move")
    for index in range(8):
        frames.add_frame(&"move", GradientTexture2D.new())
    var buffer := BUFFER.new(delay)
    buffer.push(0.0, Vector2.ZERO, &"move", 0.0, 1)
    var previous := 0.0
    var next_packet := 1
    var samples := 0
    var forwards := 0
    var elapsed := 1.0 / fps
    for frame in range(1, fps * 3):
        var received := frame * elapsed
        while received >= next_packet * 0.05 + (0.022 if next_packet % 3 == 0 else 0.0):
            var at := next_packet * 0.05
            if next_packet != 17:
                buffer.push(at, Vector2(at * 120.0, at * -30.0), &"move", fmod(at * 10.0, 8.0), 1)
            next_packet += 1
        var pose := buffer.advance(elapsed, frames)
        var position: Vector2 = pose[0]
        if received > 0.4:
            var step := position.x - previous
            assert(step >= -0.001 and step <= 120.0 * elapsed * 1.13, "A steady guest walk jumped or stepped backwards")
            assert(absf(position.y + position.x * 0.25) < 0.01, "The slope position drifted")
            assert(absf(fposmod(position.x / 12.0 + 4.0 - pose[2], 8.0) - 4.0) < 0.002, "Walk phase detached from its pose")
            samples += 1
            forwards += int(step > 0.01)
        previous = position.x
    assert(float(forwards) / samples > 0.9, "Guest movement spent too many frames frozen")
    buffer.push(3.0, Vector2(800, 0), &"move", 0.0, -1)
    buffer.push(2.99, Vector2.ZERO, &"move", 7.0, 1)
    var relocated := buffer.advance(elapsed, frames)
    assert(relocated[0] == Vector2(800, 0) and relocated[3] == -1, "An old packet moved the actor back after relocation")
