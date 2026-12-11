extends RefCounted
## Guest-only history of synchronized host positions and animation phases.

const MAX_SAMPLES := 12
const EXPIRED_GAP := 0.45
const SNAP_DISTANCE := 200.0

var delay: float
var render_time := 0.0
var samples: Array[Array] = []
var pose_discontinuity := 0

func _init(buffer_delay: float) -> void:
    delay = buffer_delay

func push(at: float, position: Vector2, animation: StringName, phase: float, facing: int, discontinuity := 0) -> void:
    var state := [at, position, animation, phase, facing]
    if not samples.is_empty():
        var newest: Array = samples.back()
        if at < newest[0]:
            return
        if discontinuity != pose_discontinuity or at - newest[0] > EXPIRED_GAP or position.distance_to(newest[1]) > SNAP_DISTANCE:
            samples.clear()
        elif at == newest[0]:
            samples[-1] = state
            return
    if samples.is_empty():
        render_time = at - delay
    pose_discontinuity = discontinuity
    samples.append(state)
    while samples.size() > MAX_SAMPLES:
        samples.pop_front()

func advance(delta: float, frames: SpriteFrames) -> Array:
    var latest: Array = samples.back()
    var ahead: float = latest[0] - render_time
    var rate := 1.0
    if ahead > delay + 0.05:
        rate = 1.1
    elif ahead < delay - 0.05:
        rate = 0.9
    render_time = minf(latest[0], render_time + delta * rate)
    while samples.size() > 1 and samples[1][0] <= render_time:
        samples.pop_front()
    var first: Array = samples.front()
    var pose: Array = first.slice(1)
    if samples.size() == 1 or render_time <= first[0]:
        return pose
    var next: Array = samples[1]
    var weight := inverse_lerp(first[0], next[0], render_time)
    pose[0] = (first[1] as Vector2).lerp(next[1], weight)
    if first[2] != next[2] or not frames.has_animation(first[2]):
        return pose
    var end_phase: float = next[3]
    var count := frames.get_frame_count(first[2])
    if end_phase < first[3]:
        if not frames.get_animation_loop(first[2]):
            return pose
        end_phase += count
    pose[2] = fposmod(lerpf(first[3], end_phase, weight), count)
    return pose
