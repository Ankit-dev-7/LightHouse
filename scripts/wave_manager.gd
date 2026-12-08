extends Node

signal wave_started(wave_number: int)
signal wave_cleared(wave_number: int)

const LULL_TIME := 2.0           # seconds between waves (was 4)
const MAX_WAVE_DURATION := 60.0  # cap per wave (was 40)
const MIN_SPAWN_INTERVAL := 0.5  # fastest possible spawn (was 1.0)

var current_wave := 0

var _active := false
var _phase_timer := 2.0
var _wave_duration := 0.0
var _wave_elapsed := 0.0
var _spawn_timer := 0.0
var _spawn_interval := 1.8      
var _game: Node2D

func _ready() -> void:
	_game = get_tree().get_first_node_in_group("game")

func _process(delta: float) -> void:
	if _game == null:
		_game = get_tree().get_first_node_in_group("game")
		if _game == null:
			return
	if _active:
		_wave_elapsed += delta
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = _spawn_interval
			_game.spawn_enemy(_pick_type(current_wave))
		if _wave_elapsed >= _wave_duration:
			_active = false
			_phase_timer = LULL_TIME
			wave_cleared.emit(current_wave)
	else:
		_phase_timer -= delta
		if _phase_timer <= 0.0:
			start_next_wave()

func start_next_wave() -> void:
	current_wave += 1
	_active = true
	_wave_elapsed = 0.0
	_spawn_timer = 0.3
	# Spawn interval drops 0.12s per wave, floor at MIN_SPAWN_INTERVAL.
	_spawn_interval = maxf(1.8 - 0.12 * current_wave, MIN_SPAWN_INTERVAL)
	# Wave duration grows 3s per wave, capped at MAX_WAVE_DURATION.
	_wave_duration = minf(25.0 + 3.0 * current_wave, MAX_WAVE_DURATION)
	wave_started.emit(current_wave)

func _pick_type(wave: int) -> String:
	# Build the pool for this wave.
	var pool: Array[String] = ["drifter", "runner", "boat", "shark"]
	if wave >= 2:
		pool.append("brute")
		pool.append("raft")
	return pool[randi() % pool.size()]
