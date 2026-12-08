extends Node2D

const BEAM_LENGTH     : float = 520.0
const ORIGIN_STUB_LEN : float = 28.0

const MAX_OSC_DEG : float = 1.4
const MAX_OSC_HZ  : float = 6.7

const FLICKER_HZ      : float = 7.0
const FLICKER_AMP     : float = 0.04
const MAX_FLICKER_AMP : float = 0.10

var LEVEL_ANGLE_DEG    : Array[float] = [14.0, 18.0, 23.0]
var LEVEL_BASE_ALPHA   : Array[float] = [0.72, 0.84, 0.92]
var LEVEL_DIST_FALLOFF : Array[float] = [1.6,  1.3,  1.1]
var LEVEL_EDGE_SHARP   : Array[float] = [3.5,  4.2,  5.0]
var LEVEL_DPS          : Array[float] = [20.0, 45.0, 100.0]

var LEVEL_NEAR_COLOR : Array[Color] = [
	Color(1.000, 0.878, 0.502),
	Color(1.000, 0.957, 0.780),
	Color(1.000, 0.980, 0.900),
]

const WARNING_COLOR : Color = Color(1.0, 0.55, 0.18)
const ORIGIN_COLOR  : Color = Color(1.0, 0.980, 0.900, 1.0)

var level: int = 0
var heat_ratio: float = 0.0
var active: bool = true

var _time: float = 0.0
var _mat: ShaderMaterial
var _beam_uv: PackedVector2Array

@onready var beam_mesh:   Polygon2D          = $BeamMesh
@onready var origin_stub: Polygon2D          = $OriginStub
@onready var detection:   Area2D             = $Detection
@onready var _shape:      CollisionPolygon2D = $Detection/Shape

func _ready() -> void:
	_beam_uv = PackedVector2Array([
		Vector2(0.0,  0.0),
		Vector2(1.0, -1.0),
		Vector2(1.0,  1.0),
	])

	var shader := load("res://assets/shaders/beam.gdshader") as Shader
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	beam_mesh.material = _mat

	origin_stub.polygon = _triangle(5.0, ORIGIN_STUB_LEN)
	origin_stub.color   = ORIGIN_COLOR

	_rebuild_detection()

func _process(delta: float) -> void:
	_time += delta
	_update_visual()
	if not active:
		return
	var dps: float = LEVEL_DPS[level]
	for area in detection.get_overlapping_areas():
		var target := area.get_parent()
		if target and target.has_method("take_damage"):
			target.take_damage(dps * delta)
		if target and target.has_method("set_lit"):
			target.set_lit(true)

func _update_visual() -> void:
	beam_mesh.visible   = active
	origin_stub.visible = active
	if not active:
		return

	var warn: float = clampf((heat_ratio - 0.55) / 0.40, 0.0, 1.0)

	var half_deg: float = LEVEL_ANGLE_DEG[level]
	if level == 2:
		half_deg += sin(_time * TAU * MAX_OSC_HZ) * MAX_OSC_DEG

	var flicker_amp: float = lerp(FLICKER_AMP, MAX_FLICKER_AMP, float(level) / 2.0)
	var flicker: float = (sin(_time * TAU * FLICKER_HZ) * 0.7
						+ sin(_time * TAU * FLICKER_HZ * 1.618) * 0.3) * flicker_amp

	var beam_c: Color = LEVEL_NEAR_COLOR[level].lerp(WARNING_COLOR, warn * 0.65)

	beam_mesh.polygon = _triangle(half_deg, BEAM_LENGTH)
	beam_mesh.uv      = _beam_uv

	_mat.set_shader_parameter("beam_color",     beam_c)
	_mat.set_shader_parameter("base_alpha",     LEVEL_BASE_ALPHA[level] * (1.0 + warn * 0.2))
	_mat.set_shader_parameter("dist_falloff",   LEVEL_DIST_FALLOFF[level])
	_mat.set_shader_parameter("edge_sharpness", LEVEL_EDGE_SHARP[level])
	_mat.set_shader_parameter("flicker",        flicker)

	origin_stub.color = ORIGIN_COLOR.lerp(WARNING_COLOR, warn * 0.6)

func _triangle(half_deg: float, length: float) -> PackedVector2Array:
	var spread: float = tan(deg_to_rad(half_deg)) * length
	return PackedVector2Array([
		Vector2(-8.0,   0.0),
		Vector2(length, -spread),
		Vector2(length,  spread),
	])

func _rebuild_detection() -> void:
	_shape.polygon = _triangle(LEVEL_ANGLE_DEG[2] + 3.0, BEAM_LENGTH)
