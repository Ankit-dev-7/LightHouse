extends Control

const GAME_SCENE := "res://scenes/game/game.tscn"

@onready var how_to_panel: Control = $HowToPanel

func _ready() -> void:
	theme = UITheme.create()
	$HowToPanel.theme = theme
	$Box/PlayButton.pressed.connect(_play)
	$Box/HowToButton.pressed.connect(_show_how_to)
	$Box/ExitButton.pressed.connect(func(): get_tree().quit())
	$HowToPanel/Box/BackButton.pressed.connect(_hide_panels)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and how_to_panel.visible:
		_hide_panels()

func _play() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)

func _show_how_to() -> void:
	how_to_panel.visible = true

func _hide_panels() -> void:
	how_to_panel.visible = false
