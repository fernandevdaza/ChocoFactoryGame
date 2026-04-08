extends Control

@onready var lbl_name    : Label = $Panel/VBox/LblName
@onready var lbl_message : Label = $Panel/VBox/LblMessage
@onready var panel       : PanelContainer = $Panel

# Sprite de Cacaito (se crea en _ready)
var _cacaito_img : TextureRect

const LINES_NORMAL : Array[String] = [
	"Producción actual: %.1f choco/seg. Rendimiento aceptable.",
	"Todo dentro de parámetros. Por ahora.",
	"La cuota es alcanzable. Técnicamente.",
	"Los sistemas funcionan. Qué sorpresa.",
]
const LINES_FAULT : Array[String] = [
	"%s fuera de rango. ¿Necesita ayuda? Puedo manejarlo yo.",
	"Incidencia en %s. Rendimiento comprometido. Como usted.",
	"El sistema %s ha fallado. Esto es subóptimo.",
	"Falla detectada en %s. Interesante estrategia de autosabotaje.",
]
const LINES_BOOST : Array[String] = [
	"Boost activado. Qué decisión tan humana.",
	"Sobreaceleración iniciada. Espero que sepa lo que hace.",
	"Aceleración al máximo. Los sistemas lo agradecerán. O no.",
]
const LINES_LOSING : Array[String] = [
	"La cuota se aleja. Interesante estrategia.",
	"Al ritmo actual, no llegaremos. Yo sí podría.",
	"Producción insuficiente. ¿Puedo sugerir que se retire?",
]
const LINES_WINNING : Array[String] = [
	"Rendimiento superior al esperado. Casi impresionante.",
	"Va bien. Sigo monitoreando por si acaso.",
	"La cuota está al alcance. Manténgalo.",
]
const LINES_REPAIRED : Array[String] = [
	"Sistema restaurado. Esta vez.",
	"Reparación completada. No cuente con que siempre funcione.",
	"Módulo en línea. Eficiencia recuperada parcialmente.",
]

var _message_timer : float = 0.0
const MESSAGE_INTERVAL := 8.0

func _ready() -> void:
	FabricaUI.apply_panel(panel)
	lbl_name.add_theme_color_override("font_color", FabricaUI.C_GOLD)
	lbl_message.add_theme_color_override("font_color", FabricaUI.C_CREAM_MID)
	lbl_name.text    = "UNIDAD-7  «Cacaito»"
	lbl_message.text = "Sistema de supervisión en línea. Bienvenido."

	_try_load_cacaito()

	GameManager.fault_occurred.connect(_on_fault)
	GameManager.boost_state_changed.connect(_on_boost)
	GameManager.module_repaired.connect(_on_repaired)

func _try_load_cacaito() -> void:
	var svg_path := "res://assets/cacaito.svg"
	if not ResourceLoader.exists(svg_path):
		return
	var tex := load(svg_path) as Texture2D
	if tex == null:
		return
	_cacaito_img = TextureRect.new()
	_cacaito_img.texture = tex
	_cacaito_img.custom_minimum_size = Vector2(64, 80)
	_cacaito_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cacaito_img.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# Insertarlo antes de lbl_name en el VBox
	var vbox := $Panel/VBox as VBoxContainer
	vbox.add_child(_cacaito_img)
	vbox.move_child(_cacaito_img, 0)

func _process(delta: float) -> void:
	if GameManager.game_state != GameManager.GameState.PLAYING:
		return
	_message_timer -= delta
	if _message_timer <= 0.0:
		_message_timer = MESSAGE_INTERVAL
		_say_contextual()

	# Animar antena de Cacaito si está visible
	if _cacaito_img:
		var t := Time.get_ticks_msec() * 0.002
		_cacaito_img.modulate = Color(1.0, 1.0, 1.0).lerp(
			FabricaUI.C_GOLD, 0.3 + 0.2 * sin(t)
		)

func _on_fault(module_id: int, _fault_type: int) -> void:
	var line := LINES_FAULT[randi() % LINES_FAULT.size()]
	_say(line % GameManager.MODULE_NAMES[module_id])
	_message_timer = MESSAGE_INTERVAL

func _on_boost(active: bool, _cd: float, _risk: int) -> void:
	if active:
		_say(LINES_BOOST[randi() % LINES_BOOST.size()])
		_message_timer = MESSAGE_INTERVAL

func _on_repaired(_module_id: int) -> void:
	_say(LINES_REPAIRED[randi() % LINES_REPAIRED.size()])
	_message_timer = MESSAGE_INTERVAL

func _say_contextual() -> void:
	var progress := GameManager.get_progress_normalized()
	var time_n   := GameManager.get_time_normalized()

	if progress < (1.0 - time_n) * 0.7:
		_say(LINES_LOSING[randi() % LINES_LOSING.size()])
	elif progress > (1.0 - time_n) * 1.1:
		_say(LINES_WINNING[randi() % LINES_WINNING.size()])
	else:
		var line := LINES_NORMAL[randi() % LINES_NORMAL.size()]
		if "%.1f" in line:
			_say(line % GameManager.current_rate)
		else:
			_say(line)

func _say(text: String) -> void:
	lbl_message.text = text
	# Pequeño fade para que el texto nuevo sea notorio
	lbl_message.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(lbl_message, "modulate:a", 1.0, 0.4)
