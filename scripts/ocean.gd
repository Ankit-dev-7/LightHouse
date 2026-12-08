extends Node2D

const C_SHORE     := Color(0.149, 0.235, 0.376)
const C_HIGHLIGHT := Color(0.118, 0.200, 0.329)

# Half-screen dimensions — water must cover all of 1280×720.
const HALF_W       := 640.0
const HALF_H       := 360.0
const ISLAND_RADIUS := 95.0
const TILE_SIZE    := 64.0

const SCROLL_X := 6.0
const SCROLL_Y := 3.0

const FOAM_ARCS := [
	[  0.0, 55.0, 2.5, 0.28, 1.0],
	[ 70.0, 40.0, 2.0, 0.22, 1.3],
	[130.0, 65.0, 2.5, 0.26, 0.8],
	[210.0, 45.0, 2.0, 0.20, 1.1],
	[270.0, 70.0, 2.5, 0.28, 0.9],
	[355.0, 50.0, 2.0, 0.24, 1.2],
]

const SPARKLE_COUNT := 18
var _sparkles: Array = []

var _time   := 0.0
var _offset := Vector2.ZERO
var _water_tex: Texture2D

func _ready() -> void:
	_water_tex = load("res://assets/sprites/water.png")

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in SPARKLE_COUNT:
		_sparkles.append([
			rng.randf() * TAU,
			rng.randf_range(130.0, 580.0),
			rng.randf() * TAU,
			rng.randf_range(0.06, 0.18),
		])

func _process(delta: float) -> void:
	_time   += delta
	_offset += Vector2(SCROLL_X, SCROLL_Y) * delta
	_offset.x = fmod(_offset.x, TILE_SIZE)
	_offset.y = fmod(_offset.y, TILE_SIZE)
	queue_redraw()

func _draw() -> void:
	_draw_tiled_water()
	_draw_shore_foam()
	_draw_sparkles()

func _draw_tiled_water() -> void:
	if _water_tex == null:
		return

	# Start one tile before the top-left corner to cover scroll overhang.
	var start_x := -HALF_W - TILE_SIZE
	var start_y := -HALF_H - TILE_SIZE
	var cols := int((HALF_W * 2.0 + TILE_SIZE * 2.0) / TILE_SIZE) + 1
	var rows := int((HALF_H * 2.0 + TILE_SIZE * 2.0) / TILE_SIZE) + 1

	for row in rows:
		for col in cols:
			var tx := start_x + col * TILE_SIZE - _offset.x
			var ty := start_y + row * TILE_SIZE - _offset.y
			draw_texture_rect(
				_water_tex,
				Rect2(tx, ty, TILE_SIZE, TILE_SIZE),
				false
			)

func _draw_shore_foam() -> void:
	for arc in FOAM_ARCS:
		var alpha: float = arc[3] + 0.06 * sin(_time * float(arc[4]) + float(arc[0]) * 0.05)
		var r:     float = ISLAND_RADIUS + 4.0 + sin(_time * float(arc[4]) * 0.7 + float(arc[0]) * 0.02) * 2.0
		draw_arc(Vector2.ZERO, r,
			deg_to_rad(float(arc[0])), deg_to_rad(float(arc[0]) + float(arc[1])),
			32, Color(C_SHORE, alpha), float(arc[2]))
	draw_arc(Vector2.ZERO, ISLAND_RADIUS + 1.5, 0.0, TAU, 64, Color(C_SHORE, 0.12), 1.0)

func _draw_sparkles() -> void:
	for sp in _sparkles:
		var alpha: float = maxf(0.0, sin(_time * 1.8 + float(sp[2]))) * 0.18
		if alpha < 0.02:
			continue
		var pos := Vector2(
			cos(float(sp[0]) + _time * float(sp[3])),
			sin(float(sp[0]) + _time * float(sp[3]))
		) * float(sp[1])
		draw_circle(pos, 1.2, Color(C_HIGHLIGHT, alpha))
