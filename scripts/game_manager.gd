extends Node2D

signal game_over

enum State { PLAYING, PAUSED, GAME_OVER }

const ENEMY_SCENE := preload("res://scenes/enemies/enemy.tscn")
const CENTER := Vector2(640, 360)
const SPAWN_RADIUS := 660.0
const MAX_ENEMIES := 20
const MAX_HEALTH := 200.0

const MAIN_MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const LEVEL_NAMES := ["NORMAL", "OVERDRIVE", "MAXIMUM"]
const DEBUG := false

var state: int = State.PLAYING
var health: float = MAX_HEALTH
var score := 0
var enemies_killed := 0
var elapsed := 0.0
var _debug_prev_keys := {}

@onready var world: Node2D = $World
@onready var lighthouse: Node2D = $World/Lighthouse
@onready var wave_manager: Node = $WaveManager
@onready var ui: CanvasLayer = $HUD

func _ready() -> void:
	add_to_group("game")
	process_mode = Node.PROCESS_MODE_ALWAYS

	lighthouse.heat_changed.connect(
		func(heat, max_heat): ui.set_heat(heat / max_heat)
	)
	lighthouse.drive_level_changed.connect(_on_drive_level_changed)
	lighthouse.overheat_started.connect(
		func(): ui.blink_mode("OVERHEAT — SHUTDOWN")
	)
	lighthouse.overheat_ended.connect(
		func(): ui.set_mode(LEVEL_NAMES[lighthouse.drive_level])
	)
	wave_manager.wave_started.connect(_on_wave_started)
	wave_manager.wave_cleared.connect(_on_wave_cleared)

	ui.resume_requested.connect(_resume)
	ui.restart_requested.connect(_restart)
	ui.main_menu_requested.connect(_to_main_menu)

	ui.set_mode(LEVEL_NAMES[lighthouse.drive_level])
	ui.set_health(1.0)
	ui.set_score(0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if state == State.PLAYING:
			_pause()
		elif state == State.PAUSED:
			_resume()

func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	elapsed += delta
	ui.set_timer(elapsed)
	ui.set_wave_info(wave_manager.current_wave)

	if DEBUG:
		_debug_spawn_on_edge(KEY_1, "drifter")
		_debug_spawn_on_edge(KEY_2, "runner")
		_debug_spawn_on_edge(KEY_3, "brute")

func apply_contact_damage(damage: float) -> void:
	if state != State.PLAYING:
		return
	health = maxf(health - damage, 0.0)
	Audio.play_sfx("break", -4.0)
	ui.set_health(health / MAX_HEALTH)
	if health <= 0.0:
		_trigger_game_over()

func register_kill(score_value: int) -> void:
	score += score_value
	enemies_killed += 1
	Audio.play_sfx("kill", -8.0, randf_range(0.9, 1.15))
	ui.set_score(score)

func spawn_enemy(enemy_type: String) -> void:
	if get_tree().get_nodes_in_group("enemy").size() >= MAX_ENEMIES:
		return
	var enemy := ENEMY_SCENE.instantiate()
	enemy.type = enemy_type
	enemy.position = CENTER + Vector2(SPAWN_RADIUS, 0).rotated(randf() * TAU)
	enemy.died.connect(register_kill)
	world.add_child(enemy)

func _pause() -> void:
	state = State.PAUSED
	get_tree().paused = true
	ui.show_pause()

func _resume() -> void:
	state = State.PLAYING
	get_tree().paused = false
	ui.hide_pause()

func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

func _trigger_game_over() -> void:
	state = State.GAME_OVER
	get_tree().paused = true
	Audio.set_crank(false)
	Audio.set_hum(false)
	Audio.set_alarm(false)
	Audio.play_sfx("game_over", -2.0)
	ui.show_game_over(
		score,
		"%02d:%02d" % [int(elapsed) / 60, int(elapsed) % 60],
		enemies_killed,
		wave_manager.current_wave
	)

func _debug_spawn_on_edge(key: int, enemy_type: String) -> void:
	var pressed := Input.is_key_pressed(key)
	if pressed and not _debug_prev_keys.get(key, false):
		spawn_enemy(enemy_type)
	_debug_prev_keys[key] = pressed

func _on_wave_started(wave_number: int) -> void:
	Audio.play_sfx("wave_start", -6.0)
	ui.show_banner("WAVE  %d" % wave_number)

func _on_wave_cleared(wave_number: int) -> void:
	score += 50 * wave_number
	Audio.play_sfx("wave_start", -12.0, 0.8)
	ui.set_score(score)
	health = MAX_HEALTH
	ui.set_health(1.0)
	ui.show_banner("WAVE %d  CLEARED  +%d" % [wave_number, 50 * wave_number], 1.5)

func _on_drive_level_changed(level: int) -> void:
	if not lighthouse.shut_down:
		ui.set_mode(LEVEL_NAMES[level])
