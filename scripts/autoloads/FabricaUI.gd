## FabricaUI — Sistema de tema visual de Fábrica de Chocolate
## Paleta extraída del HTML de referencia (ChocoFactory.html)
extends Node

# ── Paleta de color (extraída del HTML de referencia) ────────────────────────
var C_BG        := Color(0.071, 0.031, 0.000)       # #120800
var C_DARK      := Color(0.173, 0.102, 0.055)       # #2C1A0E
var C_MID       := Color(0.361, 0.200, 0.090)       # #5C3317
var C_WARM      := Color(0.545, 0.271, 0.075)       # #8B4513
var C_CARAMEL   := Color(0.769, 0.478, 0.118)       # #C47A1E
var C_GOLD      := Color(0.910, 0.659, 0.220)       # #E8A838
var C_CREAM     := Color(0.992, 0.953, 0.878)       # #FDF3E0
var C_CREAM_MID := Color(0.961, 0.878, 0.690)       # #F5E0B0
var C_OK        := Color(0.180, 0.490, 0.196)       # #2E7D32
var C_WARN      := Color(0.902, 0.318, 0.000)       # #E65100
var C_DANGER    := Color(0.718, 0.110, 0.110)       # #B71C1C

var C_PANEL_BG  := Color(0.173, 0.102, 0.055, 0.88)
var C_BORDER    := Color(0.769, 0.478, 0.118, 0.40)

# ── Tweens activos (para poder detenerlos después) ────────────────────────────
var _active_tweens : Dictionary = {}  # node → Tween

# ─────────────────────────────────────────────────────────────────────────────
#  ESTILOS
# ─────────────────────────────────────────────────────────────────────────────

## Aplica fondo oscuro + grid semitransparente a un Control raíz.
func add_background(root: Control) -> void:
	# Fondo sólido
	var bg := ColorRect.new()
	bg.name = "FabricaBG"
	bg.color = C_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.z_index = -10
	root.add_child(bg)
	root.move_child(bg, 0)

	# Grid de líneas semitransparente (cargado dinámicamente)
	var GridClass = load("res://scripts/components/GridBackground.gd")
	if GridClass:
		var grid = GridClass.new()
		root.add_child(grid)
		root.move_child(grid, 1)

## StyleBox para paneles (PanelContainer).
func make_panel_style(radius: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = C_PANEL_BG
	s.border_color = C_BORDER
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left   = 12
	s.content_margin_right  = 12
	s.content_margin_top    = 10
	s.content_margin_bottom = 10
	return s

func apply_panel(container: PanelContainer) -> void:
	container.add_theme_stylebox_override("panel", make_panel_style())

## Botón primario: café cálido con borde dorado.
func apply_button_primary(btn: Button) -> void:
	var n := _btn_style(C_WARM, C_GOLD)
	var h := _btn_style(C_CARAMEL, C_GOLD)
	var p := _btn_style(C_DARK, C_CARAMEL)
	var d := _btn_style(Color(C_DARK.r, C_DARK.g, C_DARK.b, 0.6), Color(C_BORDER.r, C_BORDER.g, C_BORDER.b, 0.4))
	btn.add_theme_stylebox_override("normal",   n)
	btn.add_theme_stylebox_override("hover",    h)
	btn.add_theme_stylebox_override("pressed",  p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_color_override("font_color",          C_CREAM)
	btn.add_theme_color_override("font_hover_color",    C_CREAM)
	btn.add_theme_color_override("font_pressed_color",  C_CREAM_MID)
	btn.add_theme_color_override("font_disabled_color", Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, 0.35))

## Botón de reparación: tono rojo/naranja.
func apply_button_repair(btn: Button) -> void:
	var n := _btn_style(Color(0.44, 0.12, 0.04, 0.4), Color(C_WARN.r, C_WARN.g, C_WARN.b, 0.7))
	var h := _btn_style(Color(0.55, 0.16, 0.05, 0.6), Color(C_WARN.r, C_WARN.g, C_WARN.b, 0.9))
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover",  h)
	btn.add_theme_color_override("font_color",       Color("FF9050"))
	btn.add_theme_color_override("font_hover_color", Color("FFB070"))

## Botón secundario: transparente con borde caramel.
func apply_button_secondary(btn: Button) -> void:
	var n := _btn_style(Color(0, 0, 0, 0.0), Color(C_CARAMEL.r, C_CARAMEL.g, C_CARAMEL.b, 0.4))
	var h := _btn_style(Color(C_CARAMEL.r, C_CARAMEL.g, C_CARAMEL.b, 0.12), C_CARAMEL)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover",  h)
	btn.add_theme_color_override("font_color",       C_CREAM_MID)
	btn.add_theme_color_override("font_hover_color", C_CREAM)

## Barra de progreso con gradiente cálido.
func apply_progress_bar(bar: ProgressBar, fill_color: Color = C_CARAMEL) -> void:
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(3)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	bg.border_color = Color(C_CARAMEL.r, C_CARAMEL.g, C_CARAMEL.b, 0.3)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill",       fill)
	bar.add_theme_stylebox_override("background", bg)

func _btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color     = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.content_margin_left   = 14
	s.content_margin_right  = 14
	s.content_margin_top    = 8
	s.content_margin_bottom = 8
	return s

# ─────────────────────────────────────────────────────────────────────────────
#  ANIMACIONES
# ─────────────────────────────────────────────────────────────────────────────

## Flicker rojo — módulo con falla crítica.
func start_flicker(node: Control) -> void:
	stop_anim(node)
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "modulate", Color(1.0, 0.55, 0.55), 0.35).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "modulate", Color(1.0, 0.80, 0.80), 0.35).set_ease(Tween.EASE_IN_OUT)
	_active_tweens[node] = tw

## Pulse naranja — falla grave.
func start_pulse_warn(node: Control) -> void:
	stop_anim(node)
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "modulate", Color(1.0, 0.70, 0.40), 0.5).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "modulate", Color(1.0, 0.90, 0.75), 0.5).set_ease(Tween.EASE_IN_OUT)
	_active_tweens[node] = tw

## Pulse de opacidad — timer urgente, fase final.
func start_pulse_alpha(node: Control, min_a: float = 0.45) -> void:
	stop_anim(node)
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "modulate:a", min_a, 0.45).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "modulate:a", 1.0,   0.45).set_ease(Tween.EASE_IN_OUT)
	_active_tweens[node] = tw

## Glow dorado — boost activo.
func start_glow_boost(node: Control) -> void:
	stop_anim(node)
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "modulate", Color(1.0, 0.95, 0.55), 0.55).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "modulate", Color(1.0, 0.80, 0.30), 0.55).set_ease(Tween.EASE_IN_OUT)
	_active_tweens[node] = tw

## Detiene animación y resetea modulate.
func stop_anim(node: Control) -> void:
	if _active_tweens.has(node):
		_active_tweens[node].kill()
		_active_tweens.erase(node)
	node.modulate = Color.WHITE

## Fade-in + slide desde la izquierda — para alertas nuevas.
func slide_in_alert(node: Control) -> void:
	node.modulate.a = 0.0
	var tw := node.create_tween()
	tw.tween_property(node, "modulate:a", 1.0, 0.28).set_ease(Tween.EASE_OUT)

## Fade + scale down — para nodos que desaparecen.
func fade_out_free(node: Control) -> void:
	var tw := node.create_tween()
	tw.tween_property(node, "modulate:a", 0.0, 0.25)
	tw.tween_callback(node.queue_free)
