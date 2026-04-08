## Grid de fondo semitransparente — replica el patrón del HTML de referencia.
extends Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = -9

func _draw() -> void:
	var col := Color(0.769, 0.478, 0.118, 0.045)  # caramel 4.5% — igual al HTML
	var sz  := size
	var sp  := 60.0

	var x := 0.0
	while x <= sz.x:
		draw_line(Vector2(x, 0.0), Vector2(x, sz.y), col, 1.0)
		x += sp

	var y := 0.0
	while y <= sz.y:
		draw_line(Vector2(0.0, y), Vector2(sz.x, y), col, 1.0)
		y += sp
