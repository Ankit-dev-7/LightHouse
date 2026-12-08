class_name UITheme

static func create() -> Theme:
	var theme := Theme.new()
	var font: FontFile = load("res://assets/fonts/silkscreen-regular.ttf")
	if font:
		theme.default_font = font
		theme.default_font_size = 16

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.063, 0.106, 0.180)
	normal.border_color = Color(0.545, 0.576, 0.655, 0.45)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(2)
	normal.content_margin_left = 8.0
	normal.content_margin_right = 8.0
	normal.content_margin_top = 4.0
	normal.content_margin_bottom = 4.0

	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(0.078, 0.125, 0.208)
	hover.border_color = Color(0.545, 0.576, 0.655, 0.65)

	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = Color(0.047, 0.082, 0.141)

	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())

	theme.set_color("font_color", "Button", Color(0.545, 0.576, 0.655))
	theme.set_color("font_hover_color", "Button", Color(0.545, 0.576, 0.655))
	theme.set_color("font_pressed_color", "Button", Color(0.545, 0.576, 0.655))

	theme.set_font_size("font_size", "Button", 16)
	return theme
