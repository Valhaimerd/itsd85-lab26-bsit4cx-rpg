extends RefCounted

signal changed
signal loading_requested(assignments: Dictionary)

const CATALOG = preload("res://scripts/character_catalog.gd")
const SELECTION_SECONDS := 30.0

var players: Dictionary = {}
var remaining := 0.0
var multiplayer := false
var phase := "selection"
var available_classes: Array = []

func apply_lan_players(roster: Dictionary, current_phase: String) -> void:
    players = roster
    phase = current_phase

func setup(player_ids: Array, available = null, multiplayer_mode := false) -> void:
    assert(not player_ids.is_empty() and player_ids.size() <= 4)
    available_classes.clear()
    for index in CATALOG.IDS.size():
        if available == null or index in available:
            available_classes.append(index)
    players.clear()
    for id in player_ids:
        assert(not players.has(id))
        players[id] = {"preview": -1, "locked": -1}
    multiplayer = multiplayer_mode
    remaining = SELECTION_SECONDS if multiplayer else 0.0
    phase = "selection"
    changed.emit()

func choose(id, index: int) -> bool:
    if phase != "selection" or not players.has(id) or players[id].locked != -1 or index not in available_classes:
        return false
    players[id].preview = index
    changed.emit()
    return true

func set_ready(id, ready: bool) -> bool:
    if not players.has(id) or phase == "countdown" or phase == "started":
        return false
    if not ready:
        if players[id].locked == -1:
            return false
        players[id].locked = -1
        phase = "selection"
        if multiplayer and remaining <= 0.0:
            remaining = SELECTION_SECONDS
        changed.emit()
        return true
    if phase != "selection" or players[id].locked != -1:
        return false
    var choice: int = players[id].preview
    if choice not in available_classes or _is_locked(choice):
        return false
    players[id].locked = choice
    _after_lock()
    return true

func advance(delta: float) -> void:
    if multiplayer and phase == "selection" and remaining > 0.0:
        remaining = maxf(0.0, remaining - maxf(delta, 0.0))
        if remaining == 0.0:
            _auto_lock()
        else:
            changed.emit()
    elif phase == "countdown":
        remaining = maxf(0.0, remaining - maxf(delta, 0.0))
        if remaining == 0.0:
            phase = "started"
        changed.emit()

func arena_loaded() -> bool:
    if phase != "loading":
        return false
    phase = "countdown" if multiplayer else "started"
    remaining = 3.0 if multiplayer else 0.0
    changed.emit()
    return true

func _is_locked(index: int) -> bool:
    for player in players.values():
        if player.locked == index:
            return true
    return false

func _auto_lock() -> void:
    for id in players:
        if players[id].locked != -1:
            continue
        var choice: int = players[id].preview
        if choice not in available_classes or _is_locked(choice):
            choice = -1
            for candidate in available_classes:
                if not _is_locked(candidate):
                    choice = candidate
                    break
        if choice < 0:
            continue
        players[id].preview = choice
        players[id].locked = choice
    _after_lock()

func _after_lock() -> void:
    for player in players.values():
        if player.locked == -1:
            changed.emit()
            return
    phase = "loading"
    var assignments := {}
    for id in players:
        assignments[id] = players[id].locked
    changed.emit()
    loading_requested.emit(assignments)
