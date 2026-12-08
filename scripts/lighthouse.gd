extends Node2D

signal heat_changed(heat: float, max_heat: float)
signal drive_level_changed(level: int)
signal overheat_started
signal overheat_ended

enum DriveLevel { NORMAL, OVERDRIVE, MAXIMUM }

const LEVEL_SPEED := [0.9, 1.8, 3.2]        # rad/s auto rotation
const LEVEL_HEAT := [3.0, 15.0, 35.0]       # heat per second
const COOLING_RATE := 13.0                  # only in NORMAL, not cranking
const MANUAL_BOOST := 2.6                   # rad/s while cranking
const MANUAL_HEAT := 4.0                    # extra heat while cranking
const MOMENTUM := 4.0                       # how fast angular speed approaches target
const MAX_HEAT := 100.0
const SHUTDOWN_TIME := 3.0
const POST_SHUTDOWN_HEAT := 20.0

var drive_level: int = DriveLevel.NORMAL
var heat: float = 0.0
var shut_down: bool = false
var _angular_speed := LEVEL_SPEED[DriveLevel.NORMAL]
var _shutdown_timer := 0.0
var _time := 0.0

@onready var beam: Node2D = $Beam
@onready var lamp_glow: Polygon2D = $LampGlow
@onready var shutdown_glow: Polygon2D = $ShutdownGlow


func _process(delta: float) -> void:
	_time += delta
	if shut_down:
		_angular_speed = move_toward(_angular_speed, 0.0, 6.0 * delta)
		beam.rotation += _angular_speed * delta
		_shutdown_timer -= delta
		# Blinking red emergency light while seized.
		lamp_glow.visible = false
		shutdown_glow.visible = fmod(_shutdown_timer, 0.5) > 0.25
		if _shutdown_timer <= 0.0:
			_end_shutdown()
		return

	if Input.is_action_just_pressed("drive_up"):
		drive_level = mini(drive_level + 1, DriveLevel.MAXIMUM)
		drive_level_changed.emit(drive_level)
		Audio.play_sfx("shift_up", -6.0, 1.0 + 0.15 * drive_level)
	elif Input.is_action_just_pressed("drive_down"):
		drive_level = maxi(drive_level - 1, DriveLevel.NORMAL)
		drive_level_changed.emit(drive_level)
		Audio.play_sfx("shift_down")

	var boost := 0.0
	if Input.is_action_pressed("rotate_left"):
		boost -= MANUAL_BOOST
	elif Input.is_action_pressed("rotate_right"):
		boost += MANUAL_BOOST
	Audio.set_crank(boost != 0.0)
	var target_speed: float = LEVEL_SPEED[drive_level] + boost
	_angular_speed = lerp(_angular_speed, target_speed, 1.0 - exp(-MOMENTUM * delta))
	beam.rotation = fmod(beam.rotation + _angular_speed * delta, TAU)

	var heat_delta: float = LEVEL_HEAT[drive_level]
	if boost != 0.0:
		heat_delta += MANUAL_HEAT
	elif drive_level == DriveLevel.NORMAL:
		heat_delta -= COOLING_RATE
	heat = clampf(heat + heat_delta * delta, 0.0, MAX_HEAT)
	heat_changed.emit(heat, MAX_HEAT)
	beam.level = drive_level
	beam.heat_ratio = heat / MAX_HEAT
	Audio.set_hum(true, drive_level)
	Audio.set_alarm(heat > 0.75 * MAX_HEAT)

	if drive_level == DriveLevel.MAXIMUM:
		lamp_glow.modulate.a = 0.6 + 0.4 * (1.0 if fmod(_time * 8.0, 1.0) > 0.5 else 0.0)
	else:
		lamp_glow.modulate.a = 1.0

	if heat >= MAX_HEAT:
		_start_shutdown()


func _start_shutdown() -> void:
	shut_down = true
	_shutdown_timer = SHUTDOWN_TIME
	drive_level = DriveLevel.NORMAL
	drive_level_changed.emit(drive_level)
	beam.active = false
	lamp_glow.visible = false
	shutdown_glow.visible = true
	Audio.set_alarm(false)
	Audio.set_crank(false)
	Audio.set_hum(false)
	Audio.play_sfx("heat", -4.0)
	overheat_started.emit()


func _end_shutdown() -> void:
	shut_down = false
	heat = POST_SHUTDOWN_HEAT
	heat_changed.emit(heat, MAX_HEAT)
	beam.active = true
	lamp_glow.visible = true
	shutdown_glow.visible = false
	_angular_speed = 0.0
	Audio.set_alarm(false)
	overheat_ended.emit()
