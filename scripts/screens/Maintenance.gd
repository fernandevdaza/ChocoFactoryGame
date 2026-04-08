extends Control

# ── Parámetro: qué módulo reparar ─────────────────────────────────────────────
var module_id : int = 0

# ── Referencias UI ────────────────────────────────────────────────────────────
@onready var lbl_module : Label         = $Panel/VBox/LblModule
@onready var lbl_fault  : Label         = $Panel/VBox/LblFault
@onready var vbox       : VBoxContainer = $Panel/VBox

var _completed : bool = false

# ── Tipos de minijuego ────────────────────────────────────────────────────────
enum MiniType { SLIDER, CODE, SEQUENCE }
var _mini_type : int

# ── SLIDER — Ajustar control al rango verde ───────────────────────────────────
var _s_min    : float
var _s_max    : float
var _s_slider : HSlider
var _s_bar    : ProgressBar
var _s_status : Label
var _s_hold   : float = 0.0
const S_HOLD  := 1.5

# ── CODE — Memorizar e ingresar código de 4 dígitos ──────────────────────────
var _c_code     : String
var _c_input    : String = ""
var _c_showing  : bool   = true
var _c_lbl_code : Label
var _c_lbl_disp : Label
var _c_lbl_stat : Label
var _c_numpad   : GridContainer

# ── SEQUENCE — Repetir secuencia de válvulas ──────────────────────────────────
var _q_seq         : Array   = []
var _q_cur         : int     = 0
var _q_player_turn : bool    = false
var _q_btns        : Array   = []
var _q_stat        : Label
const Q_LEN        := 4

# ── Listo ─────────────────────────────────────────────────────────────────────
func _ready() -> void:
	# Estilo del panel
	var panel := $Panel as PanelContainer
	FabricaUI.apply_panel(panel)
	FabricaUI.add_background(self)

	var fault_type  := GameManager.module_faults[module_id]
	var fault_names := ["", "MENOR", "GRAVE", "CRÍTICA"]
	var fault_colors := [FabricaUI.C_OK, FabricaUI.C_GOLD, FabricaUI.C_WARN, FabricaUI.C_DANGER]

	lbl_module.text = "Sistema: %s" % GameManager.MODULE_NAMES[module_id]
	lbl_fault.text  = "Falla: %s" % fault_names[fault_type]
	lbl_fault.add_theme_color_override("font_color", fault_colors[fault_type])

	# Título con color gold
	var lbl_title := $Panel/VBox/LblTitle as Label
	if lbl_title:
		lbl_title.add_theme_color_override("font_color", FabricaUI.C_GOLD)
	lbl_module.add_theme_color_override("font_color", FabricaUI.C_CREAM)

	match fault_type:
		GameManager.FaultType.MINOR:
			_mini_type = MiniType.SLIDER
			_build_slider()
		GameManager.FaultType.MAJOR:
			_mini_type = MiniType.CODE
			_build_code()
		_:  # CRITICAL
			_mini_type = MiniType.SEQUENCE
			_build_sequence()

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(sp)

	var btn_c := Button.new()
	btn_c.text = "Cancelar reparación"
	FabricaUI.apply_button_secondary(btn_c)
	btn_c.pressed.connect(queue_free)
	vbox.add_child(btn_c)

# ── Process ───────────────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	if _completed or _mini_type != MiniType.SLIDER:
		return
	_tick_slider(delta)

# ─────────────────────────────────────────────────────────────────────────────
#  MINIJUEGO 1: SLIDER — Falla MENOR
#  Arrastra el control al rango verde y mantenlo 1.5s.
# ─────────────────────────────────────────────────────────────────────────────
func _build_slider() -> void:
	var center := randf_range(25.0, 75.0)
	_s_min = center - 12.0
	_s_max = center + 12.0

	var li := Label.new()
	li.text = "Ajusta el regulador al rango objetivo\ny mantenlo estable."
	li.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	li.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(li)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(sp)

	var lhint := Label.new()
	lhint.text = "▶  Zona verde: %d — %d  ◀" % [int(_s_min), int(_s_max)]
	lhint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lhint.add_theme_color_override("font_color", Color(0.3, 0.9, 0.3))
	vbox.add_child(lhint)

	_s_slider = HSlider.new()
	_s_slider.min_value = 0
	_s_slider.max_value = 100
	_s_slider.step = 1
	_s_slider.value = randf_range(0.0, 35.0) if center > 50 else randf_range(65.0, 100.0)
	_s_slider.custom_minimum_size = Vector2(0, 40)
	vbox.add_child(_s_slider)

	_s_bar = ProgressBar.new()
	_s_bar.custom_minimum_size = Vector2(0, 22)
	_s_bar.value = 0.0
	vbox.add_child(_s_bar)

	_s_status = Label.new()
	_s_status.text = "Mueve el control hacia la zona verde..."
	_s_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_s_status)

func _tick_slider(delta: float) -> void:
	var v       := _s_slider.value
	var in_zone := v >= _s_min and v <= _s_max

	if in_zone:
		_s_hold += delta
		_s_bar.value = (_s_hold / S_HOLD) * 100.0
		_s_status.text = "Estabilizando... %d%%" % int(_s_bar.value)
		_s_status.add_theme_color_override("font_color", Color(0.3, 0.9, 0.3))
		if _s_hold >= S_HOLD:
			_finish_repair()
	else:
		_s_hold = maxf(_s_hold - delta * 2.0, 0.0)
		_s_bar.value = (_s_hold / S_HOLD) * 100.0
		_s_status.text = "Fuera de rango  [valor actual: %d]" % int(v)
		_s_status.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))

# ─────────────────────────────────────────────────────────────────────────────
#  MINIJUEGO 2: CÓDIGO — Falla GRAVE
#  Se muestra un código de 4 dígitos por 2.5s, luego el jugador lo ingresa.
# ─────────────────────────────────────────────────────────────────────────────
func _build_code() -> void:
	_c_code    = "%04d" % randi_range(1000, 9999)
	_c_input   = ""
	_c_showing = true

	var li := Label.new()
	li.text = "Memoriza el código de acceso al sistema."
	li.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	li.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(li)

	_c_lbl_code = Label.new()
	_c_lbl_code.text = "CÓDIGO:  %s" % _c_code
	_c_lbl_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_c_lbl_code.add_theme_color_override("font_color", Color.YELLOW)
	vbox.add_child(_c_lbl_code)

	_c_lbl_disp = Label.new()
	_c_lbl_disp.text = "_ _ _ _"
	_c_lbl_disp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_c_lbl_disp.visible = false
	vbox.add_child(_c_lbl_disp)

	# Numpad centrado
	var center_wrap := CenterContainer.new()
	_c_numpad = GridContainer.new()
	_c_numpad.columns = 3
	_c_numpad.visible = false
	center_wrap.add_child(_c_numpad)
	vbox.add_child(center_wrap)

	for d in [7, 8, 9, 4, 5, 6, 1, 2, 3]:
		var btn := Button.new()
		btn.text = str(d)
		btn.custom_minimum_size = Vector2(72, 46)
		btn.pressed.connect(_on_digit.bind(d))
		_c_numpad.add_child(btn)

	# Fila inferior: vacío | 0 | ⌫
	var blank := Control.new()
	blank.custom_minimum_size = Vector2(72, 46)
	_c_numpad.add_child(blank)

	var btn0 := Button.new()
	btn0.text = "0"
	btn0.custom_minimum_size = Vector2(72, 46)
	btn0.pressed.connect(_on_digit.bind(0))
	_c_numpad.add_child(btn0)

	var btn_bs := Button.new()
	btn_bs.text = "⌫"
	btn_bs.custom_minimum_size = Vector2(72, 46)
	btn_bs.pressed.connect(_on_backspace)
	_c_numpad.add_child(btn_bs)

	_c_lbl_stat = Label.new()
	_c_lbl_stat.text = "Memoriza el código..."
	_c_lbl_stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_c_lbl_stat)

	# Ocultar código automáticamente
	_countdown_code()

func _countdown_code() -> void:
	await get_tree().create_timer(2.5).timeout
	if not is_inside_tree() or _completed:
		return
	_c_showing = false
	_c_lbl_code.hide()
	_c_lbl_disp.show()
	_c_numpad.show()
	_c_lbl_stat.text = "Ingresa el código:"
	_update_code_display()

func _on_digit(d: int) -> void:
	if _c_showing or _completed or _c_input.length() >= 4:
		return
	_c_input += str(d)
	_update_code_display()
	if _c_input.length() == 4:
		_check_code()

func _on_backspace() -> void:
	if _c_showing or _completed or _c_input.is_empty():
		return
	_c_input = _c_input.left(_c_input.length() - 1)
	_update_code_display()

func _update_code_display() -> void:
	var disp := ""
	for i in range(4):
		disp += _c_input[i] if i < _c_input.length() else "_"
		if i < 3:
			disp += " "
	_c_lbl_disp.text = disp

func _check_code() -> void:
	if _c_input == _c_code:
		_c_lbl_stat.text = "Acceso concedido. Sistema restaurado."
		_c_lbl_stat.add_theme_color_override("font_color", Color(0.3, 0.9, 0.3))
		_finish_repair()
	else:
		_c_lbl_stat.text = "Código incorrecto. Intenta de nuevo."
		_c_lbl_stat.add_theme_color_override("font_color", Color.RED)
		_c_input = ""
		_update_code_display()

# ─────────────────────────────────────────────────────────────────────────────
#  MINIJUEGO 3: SECUENCIA — Falla CRÍTICA
#  El sistema muestra una secuencia de 4 válvulas. Repítela en orden.
# ─────────────────────────────────────────────────────────────────────────────
func _build_sequence() -> void:
	_q_seq = []
	for _i in range(Q_LEN):
		_q_seq.append(randi() % 4)
	_q_cur         = 0
	_q_player_turn = false

	var li := Label.new()
	li.text = "Repite la secuencia de válvulas en el\nmismo orden que aparezcan."
	li.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	li.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(li)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(sp)

	_q_stat = Label.new()
	_q_stat.text = "Observa la secuencia..."
	_q_stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_q_stat)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 10)
	vbox.add_child(hbox)

	_q_btns = []
	var labels := ["V-1", "V-2", "V-3", "V-4"]
	var colors := [
		Color(0.9, 0.2, 0.2),
		Color(0.2, 0.55, 0.95),
		Color(0.95, 0.8, 0.1),
		Color(0.2, 0.8, 0.35),
	]

	for i in range(4):
		var btn := Button.new()
		btn.text = labels[i]
		btn.custom_minimum_size = Vector2(80, 64)
		btn.disabled = true
		btn.modulate = colors[i] * Color(0.35, 0.35, 0.35)
		var idx := i
		btn.pressed.connect(_on_valve.bind(idx))
		hbox.add_child(btn)
		_q_btns.append(btn)

	# Guardar colores normales para restaurarlos
	# (usamos metadata para esto)
	for i in range(4):
		_q_btns[i].set_meta("base_color", colors[i])

	_show_sequence()

func _show_sequence() -> void:
	_q_player_turn = false
	_q_cur         = 0
	_q_stat.text   = "Observa la secuencia..."
	_q_stat.add_theme_color_override("font_color", Color.WHITE)

	for btn in _q_btns:
		btn.disabled = true
		btn.modulate = btn.get_meta("base_color") * Color(0.35, 0.35, 0.35)

	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree() or _completed:
		return

	for i in range(Q_LEN):
		var idx : int = _q_seq[i]
		# Encender
		_q_btns[idx].modulate = _q_btns[idx].get_meta("base_color") * Color(1.6, 1.6, 1.6)
		await get_tree().create_timer(0.5).timeout
		if not is_inside_tree() or _completed:
			return
		# Apagar
		_q_btns[idx].modulate = _q_btns[idx].get_meta("base_color") * Color(0.35, 0.35, 0.35)
		await get_tree().create_timer(0.2).timeout
		if not is_inside_tree() or _completed:
			return

	# Turno del jugador
	for btn in _q_btns:
		btn.disabled = false
		btn.modulate = btn.get_meta("base_color")

	_q_stat.text = "¡Tu turno! Repite la secuencia."
	_q_player_turn = true

func _on_valve(idx: int) -> void:
	if not _q_player_turn or _completed:
		return

	if idx == int(_q_seq[_q_cur]):
		# Correcto
		_q_btns[idx].modulate = _q_btns[idx].get_meta("base_color") * Color(1.4, 1.4, 1.4)
		_q_cur += 1
		if _q_cur >= Q_LEN:
			_q_stat.text = "¡Secuencia correcta! Sistema restaurado."
			_q_stat.add_theme_color_override("font_color", Color(0.3, 0.9, 0.3))
			_finish_repair()
	else:
		# Incorrecto — reiniciar secuencia
		_q_player_turn = false
		_q_stat.text   = "Secuencia incorrecta. Observa de nuevo..."
		_q_stat.add_theme_color_override("font_color", Color.RED)
		for btn in _q_btns:
			btn.disabled = true
			btn.modulate = btn.get_meta("base_color") * Color(0.35, 0.35, 0.35)
		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree() or _completed:
			return
		_show_sequence()

# ── Finalizar ─────────────────────────────────────────────────────────────────
func _finish_repair() -> void:
	if _completed:
		return
	_completed = true
	GameManager.repair_module(module_id)
	await get_tree().create_timer(0.8).timeout
	if is_inside_tree():
		queue_free()
