extends CanvasLayer

signal resume_requested
signal restart_requested
signal main_menu_requested

const HEAT_LOW := Color(1, 0.851, 0.439)
const HEAT_HIGH := Color(0.898, 0.2824, 0.302)
const HULL_WARN_COLOR := Color(0.898, 0.2824, 0.302)
const HULL_OK_COLOR := Color(0.7216, 0.7373, 0.7843)

@onready var heat_fill: ColorRect = $HeatBarFill
@onready var health_fill: ColorRect = $HealthBarFill
@onready var mode_label: Label = $ModeLabel
@onready var timer_label: Label = $TimerLabel
@onready var score_label: Label = $ScoreLabel
@onready var wave_info_label: Label = $WaveInfoLabel
@onready var wave_banner: Label = $WaveBanner
@onready var pause_panel: Control = $PausePanel
@onready var game_over_panel: Control = $GameOverPanel
@onready var game_over_stats: Label = $GameOverPanel/Box/Stats

var _banner_tween: Tween
var _mode_tween: Tween

func _ready() -> void:
	pause_panel.visible = false
	game_over_panel.visible = false
	var theme := UITheme.create()
	pause_panel.theme = theme
	game_over_panel.theme = theme
	$PausePanel/Box/ResumeButton.pressed.connect(func(): resume_requested.emit())
	$PausePanel/Box/RestartButton.pressed.connect(func(): restart_requested.emit())
	$PausePanel/Box/MenuButton.pressed.connect(func(): main_menu_requested.emit())
	$GameOverPanel/Box/RetryButton.pressed.connect(func(): restart_requested.emit())
	$GameOverPanel/Box/GameOverMenuButton.pressed.connect(func(): main_menu_requested.emit())

func set_heat(ratio: float) -> void:
	heat_fill.scale.x = clampf(ratio, 0.001, 1.0)
	var warn := clampf((ratio - 0.6) / 0.35, 0.0, 1.0)
	heat_fill.color = HEAT_LOW.lerp(HEAT_HIGH, warn)

func set_health(ratio: float) -> void:
	health_fill.scale.x = clampf(ratio, 0.001, 1.0)
	health_fill.color = HULL_WARN_COLOR if ratio < 0.3 else HULL_OK_COLOR

func set_mode(text: String) -> void:
	if _mode_tween and _mode_tween.is_valid():
		_mode_tween.kill()
	mode_label.modulate.a = 1.0
	mode_label.text = text

func blink_mode(text: String) -> void:
	mode_label.text = text
	if _mode_tween and _mode_tween.is_valid():
		_mode_tween.kill()
	_mode_tween = create_tween()
	_mode_tween.set_loops()
	_mode_tween.tween_property(mode_label, "modulate:a", 0.0, 0.25)
	_mode_tween.tween_property(mode_label, "modulate:a", 1.0, 0.25)

func set_timer(seconds: float) -> void:
	timer_label.text = "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func set_score(score: int) -> void:
	score_label.text = "SCORE  %d" % score

func set_wave_info(wave: int) -> void:
	wave_info_label.text = "WAVE  %d" % wave

func show_banner(text: String, hold := 2.0) -> void:
	wave_banner.text = text
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	wave_banner.modulate.a = 1.0
	_banner_tween = create_tween()
	_banner_tween.tween_interval(hold)
	_banner_tween.tween_property(wave_banner, "modulate:a", 0.0, 1.0)

func show_pause() -> void:
	pause_panel.visible = true

func hide_pause() -> void:
	pause_panel.visible = false

func show_game_over(score: int, time_text: String, kills: int, wave: int) -> void:
	game_over_stats.text = "SCORE  %d\nSURVIVED  %s\nELIMINATED  %d\nREACHED WAVE  %d" % [
		score, time_text, kills, wave
	]
	game_over_panel.visible = true
