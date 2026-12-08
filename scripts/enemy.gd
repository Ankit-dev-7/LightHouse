extends Node2D

signal died(score_value: int)

const CENTER          := Vector2(640, 360)
const CONTACT_DISTANCE := 100.0

const SHIP_SCALE := {
	"drifter": 0.28,
	"runner":  0.20,
	"boat":    0.10,
	"shark":   0.09,
	"raft":    0.18,
}

const TYPES := {
	"drifter": {
		"hp": 30.0, "speed": 55.0,  "damage": 15.0, "score": 10, "radius": 16.0,
	},
	"runner": {
		"hp": 25.0, "speed": 140.0, "damage": 10.0, "score": 15, "radius": 12.0,
	},
	"brute": {
		"hp": 40.0, "speed": 32.0,  "damage": 40.0, "score": 30, "radius": 26.0,
	},
	# --- new enemies ---
	"boat": {
		"hp": 35.0, "speed": 70.0,  "damage": 20.0, "score": 12, "radius": 18.0,
	},
	"shark": {
		"hp": 20.0, "speed": 85.0,  "damage": 12.0, "score": 18, "radius": 13.0,
	},
	"raft": {
		"hp": 50.0, "speed": 30.0,  "damage": 35.0, "score": 25, "radius": 22.0,
	},
}

const LIT_MODULATE   := Color(1.55, 1.40, 1.00, 1.0)   # warm brighten in beam
const FLASH_MODULATE := Color(1.80, 2.00, 2.00, 1.0)   # cyan flash on hit
const BASE_MODULATE  := Color(1.0,  1.0,  1.0,  1.0)

var type   := "drifter"
var hp     := 30.0
var _dead  := false

var _speed  := 0.0
var _damage := 0.0
var _score  := 0
var _time   := 0.0
var _dir    := Vector2.ZERO
var _game: Node2D
var _lit        := false
var _lit_hold   := 0.0
var _flash_hold := 0.0   # counts down before lit-lerp resumes after a hit

@onready var visual: Sprite2D   = $Visual
@onready var eye:    Polygon2D  = $Eye


func _ready() -> void:
	var cfg: Dictionary = TYPES[type]
	hp      = cfg.hp
	_speed  = cfg.speed
	_damage = cfg.damage
	_score  = cfg.score

	_setup_visual(cfg)

	var s      := CircleShape2D.new()
	s.radius    = cfg.radius + 4.0
	$Hitbox/Shape.shape = s

	_dir     = (CENTER - global_position).normalized()
	rotation = _dir.angle()
	_game    = get_tree().get_first_node_in_group("game")
	add_to_group("enemy")

	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 1.5)


func _setup_visual(cfg: Dictionary) -> void:
	# Remove the polygon eye for sprite-based enemies —
	# the sprite art already has visible eyes.
	eye.visible = false

	if type == "brute":
		visual.texture = _make_brute_texture()
		visual.scale   = Vector2(1.6, 1.6)
	else:
		var tex: Texture2D
		match type:
			"drifter", "runner":
				tex = load("res://assets/sprites/ship.png")
			"boat":
				tex = load("res://assets/sprites/boat.png")
			"shark":
				tex = load("res://assets/sprites/shark.png")
			"raft":
				tex = load("res://assets/sprites/raft.png")
		visual.texture = tex
		var s: float = SHIP_SCALE[type]
		visual.scale = Vector2(s, s)
		# Runner: flip vertically + slight tint to distinguish from drifter.
		if type == "runner":
			visual.flip_v = true
			visual.modulate = Color(0.75, 0.80, 1.0)   # cool blue tint
		# Boat: flip horizontally so bow faces the lighthouse.
		elif type == "boat":
			visual.flip_h = true
		# Shark: flip horizontally so mouth faces the lighthouse + red tint.
		elif type == "shark":
			visual.flip_h = true
			visual.modulate = Color(1.0, 0.65, 0.65)
		# Raft: earthy brown tint — slow and tough.
		elif type == "raft":
			visual.modulate = Color(0.85, 0.72, 0.55)


func _process(delta: float) -> void:
	if _dead:
		return
	_time     += delta
	_lit_hold  -= delta
	_flash_hold -= delta
	_update_lit(delta)

	var move := _dir * _speed
	if type == "runner":
		move += _dir.orthogonal() * sin(_time * 4.0) * 40.0
		# Squash/stretch conveys speed.
		visual.scale.y = SHIP_SCALE["runner"] * (1.0 + 0.08 * sin(_time * TAU * 5.0))
	elif type == "drifter":
		rotation = _dir.angle() + sin(_time * 2.5) * 0.10
	elif type == "brute":
		var pulse := 1.0 + 0.04 * sin(_time * TAU / 1.5)
		visual.scale = Vector2(1.6 * pulse, 1.6 * pulse)
	elif type == "boat":
		# Gentle side-to-side rock, medium pace.
		move += _dir.orthogonal() * sin(_time * 2.0) * 25.0
		rotation = _dir.angle() + sin(_time * 1.8) * 0.12
	elif type == "shark":
		# Fast, aggressive weave — wider arc than runner.
		move += _dir.orthogonal() * sin(_time * 5.5) * 30.0
		visual.scale.y = SHIP_SCALE["shark"] * (1.0 + 0.10 * sin(_time * TAU * 6.0))
	elif type == "raft":
		# Slow and steady, slight rotation wobble like a heavy vessel.
		rotation = _dir.angle() + sin(_time * 1.2) * 0.08
		var pulse := 1.0 + 0.03 * sin(_time * TAU / 2.0)
		visual.scale = Vector2(SHIP_SCALE["raft"] * pulse, SHIP_SCALE["raft"] * pulse)

	position += move * delta
	if global_position.distance_to(CENTER) <= CONTACT_DISTANCE:
		_reach_target()


func set_lit(_flag: bool) -> void:
	_lit_hold = 0.12
	_lit      = true


func _update_lit(delta: float) -> void:
	if _lit_hold <= 0.0:
		_lit = false
	if _flash_hold > 0.0:
		return   # let the flash colour persist untouched
	var target := LIT_MODULATE if _lit else BASE_MODULATE
	visual.modulate = visual.modulate.lerp(target, 10.0 * delta)


func take_damage(amount: float) -> void:
	if _dead:
		return
	hp -= amount
	if hp <= 0.0:
		_die()
		return
	visual.modulate = FLASH_MODULATE
	_flash_hold = 0.08   # hold flash for ~5 frames at 60fps


func _die() -> void:
	_dead = true
	died.emit(_score)
	remove_from_group("enemy")
	set_process(false)
	$Hitbox.set_deferred("monitorable", false)
	visual.modulate = Color(2.0, 2.0, 2.0)
	var tw := create_tween()
	tw.set_parallel()
	tw.tween_property(self, "scale",       Vector2(0.15, 0.15), 0.25)
	tw.tween_property(self, "modulate:a",  0.0,                 0.25)
	tw.chain().tween_callback(queue_free)


func _reach_target() -> void:
	if _dead:
		return
	if _game and _game.has_method("apply_contact_damage"):
		_game.apply_contact_damage(_damage)
	queue_free()

## Palette: dark hull #402933, mid tone #5C3344, highlight #7A4455, eye #9FE8E0.
func _make_brute_texture() -> ImageTexture:
	# 16-column pixel grid, read top-to-bottom.
	# 0 = transparent, 1 = dark hull, 2 = mid, 3 = highlight, 4 = eye
	var grid: Array = [
		[0,0,0,0,1,1,1,1,1,1,1,1,0,0,0,0],  # 0
		[0,0,0,1,2,2,2,2,2,2,2,2,1,0,0,0],  # 1
		[0,0,1,2,3,3,2,2,2,2,3,3,2,1,0,0],  # 2  tentacle tips
		[0,1,2,3,3,2,4,2,2,4,2,3,3,2,1,0],  # 3  eyes
		[0,1,2,2,2,2,2,2,2,2,2,2,2,2,1,0],  # 4
		[1,2,2,2,2,2,2,2,2,2,2,2,2,2,2,1],  # 5  widest head
		[1,2,3,2,2,2,2,2,2,2,2,2,2,3,2,1],  # 6
		[1,2,2,2,2,2,2,2,2,2,2,2,2,2,2,1],  # 7
		[0,1,2,2,3,2,2,2,2,2,2,3,2,2,1,0],  # 8  mantle start
		[0,1,1,2,2,2,2,2,2,2,2,2,2,1,1,0],  # 9
		[0,0,1,2,2,1,2,2,2,2,1,2,2,1,0,0],  # 10 tentacle root
		[0,1,2,1,0,1,2,2,2,2,1,0,1,2,1,0],  # 11
		[1,2,1,0,0,0,1,2,2,1,0,0,0,1,2,1],  # 12
		[1,1,0,0,0,0,0,1,1,0,0,0,0,0,1,1],  # 13 tentacle tips
		[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0],  # 14
		[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0],  # 15
	]

	var palette := [
		Color(0, 0, 0, 0),                   # 0 transparent
		Color(0.251, 0.161, 0.200),           # 1 dark hull   #402933
		Color(0.361, 0.200, 0.267),           # 2 mid         #5C3344
		Color(0.478, 0.267, 0.333),           # 3 highlight   #7A4455
		Color(0.624, 0.910, 0.878),           # 4 eye         #9FE8E0
	]

	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			img.set_pixel(x, y, palette[grid[y][x]])

	return ImageTexture.create_from_image(img)
