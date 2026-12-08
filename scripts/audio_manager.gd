extends Node

const PATH := {
	"ocean": "res://assets/audio/ocean.wav",
	"beam_hum": "res://assets/audio/beam_hum.wav",
	"crank": "res://assets/audio/crank.wav",
	"alarm": "res://assets/audio/alarm.wav",
	"shift_up": "res://assets/audio/shift_up.wav",
	"shift_down": "res://assets/audio/shift_down.wav",
	"kill": "res://assets/audio/kill.wav",
	"wave_start": "res://assets/audio/wave_start.wav",
	"game_over": "res://assets/audio/game_over.wav",
	"break": "res://sound/break.mp3",
	"heat": "res://sound/heat.mp3",
}

const HUM_PITCH := [1.0, 1.18, 1.4]

var _loops: Dictionary = {}
var _sfx_streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in PATH:
		_sfx_streams[key] = load(PATH[key])
	for key in ["ocean", "beam_hum", "crank", "alarm"]:
		var p := AudioStreamPlayer.new()
		p.stream = _looped(PATH[key])
		p.bus = "Master"
		add_child(p)
		_loops[key] = p
	
	(_loops.ocean as AudioStreamPlayer).volume_db = -14.0
	(_loops.ocean as AudioStreamPlayer).play()
	# Alarm loop starts silent-paused; volume used as on/off.
	(_loops.alarm as AudioStreamPlayer).volume_db = -10.0
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)


func _looped(path: String) -> AudioStreamWAV:
	var stream: AudioStreamWAV = load(path)
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = stream.data.size() / 2  # 16-bit mono frames
	return stream


func play_sfx(key: String, volume_db := -6.0, pitch := 1.0) -> void:
	if not _sfx_streams.has(key):
		return
	for p in _pool:
		if not p.playing:
			p.stream = _sfx_streams[key]
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return


func set_crank(active: bool) -> void:
	var p: AudioStreamPlayer = _loops.crank
	p.volume_db = -12.0 if active else -80.0
	if active and not p.playing:
		p.play()


func set_hum(active: bool, level := 0) -> void:
	var p: AudioStreamPlayer = _loops.beam_hum
	if not active:
		p.volume_db = -80.0
		return
	p.volume_db = -16.0
	p.pitch_scale = HUM_PITCH[clampi(level, 0, 2)]
	if not p.playing:
		p.play()


func set_alarm(active: bool) -> void:
	var p: AudioStreamPlayer = _loops.alarm
	if active and not p.playing:
		p.play()
	p.volume_db = -10.0 if active else -80.0
