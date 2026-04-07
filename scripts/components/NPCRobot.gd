extends Control

@onready var lbl_name    : Label = $Panel/VBox/LblName
@onready var lbl_message : Label = $Panel/VBox/LblMessage

# Líneas contextuales por situación
const LINES_NORMAL : Array[String] = [
	"Producción actual: %.1f chocolates por segundo. Rendimiento aceptable.",
	"Todo dentro de parámetros. Por ahora.",
	"La cuota es alcanzable. Técnicamente.",
	"Los sistemas funcionan. Qué sorpresa.",
]
const LINES_FAULT : Array[String] = [
	"Atención: el módulo de %s está fuera de rango.",
	"Falla detectada en %s. ¿Necesita ayuda? Puedo manejarlo yo.",
	"Incidencia en %s. Rendimiento comprometido. Como usted.",
	"El módulo %s ha fallado. Esto es subóptimo.",
]
const LINES_BOOST : Array[String] = [
	"Has activado aceleración. Qué decisión tan humana.",
	"Boost activado. Riesgo aumentado. Pero adelante.",
	"Sobreaceleración iniciada. Espero que sepa lo que hace.",
	"Aceleración al máximo. Los sistemas lo agradecerán. O no.",
]
const LINES_LOSING : Array[String] = [
	"La cuota se aleja. Interesante estrategia.",
	"Al ritmo actual, no llegaremos. Le recuerdo que yo sí podría.",
	"Producción insuficiente. ¿Puedo sugerir que se retire?",
	"Si fracasa, puedo ocupar su puesto inmediatamente.",
]
const LINES_WINNING : Array[String] = [
	"¡Excelente! La cuota está al alcance. Casi impresionante.",
	"Rendimiento superior al esperado. Manténgalo.",
	"Va bien. Sigo monitoreando por si acaso.",
]

var _message_timer : float = 0.0
const MESSAGE_INTERVAL := 8.0

func _ready() -> void:
	lbl_name.text    = "UNIDAD-7 «Cacaito»"
	lbl_message.text = "Sistema de supervisión en línea. Bienvenido."

	GameManager.fault_occurred.connect(_on_fault)
	GameManager.boost_state_changed.connect(_on_boost)

func _process(delta: float) -> void:
	if GameManager.game_state != GameManager.GameState.PLAYING:
		return
	_message_timer -= delta
	if _message_timer <= 0.0:
		_message_timer = MESSAGE_INTERVAL
		_say_contextual()

func _on_fault(module_id: int, _fault_type: int) -> void:
	var line := LINES_FAULT[randi() % LINES_FAULT.size()]
	_say(line % GameManager.MODULE_NAMES[module_id])
	_message_timer = MESSAGE_INTERVAL

func _on_boost(_active: bool, _cooldown: float, _risk: int) -> void:
	if _active:
		_say(LINES_BOOST[randi() % LINES_BOOST.size()])
		_message_timer = MESSAGE_INTERVAL

func _say_contextual() -> void:
	var progress := GameManager.get_progress_normalized()
	var time_n   := GameManager.get_time_normalized()

	# Si va perdiendo (progreso < tiempo esperado con margen)
	if progress < (1.0 - time_n) * 0.7:
		_say(LINES_LOSING[randi() % LINES_LOSING.size()])
	elif progress > (1.0 - time_n) * 1.1:
		_say(LINES_WINNING[randi() % LINES_WINNING.size()])
	else:
		var line := LINES_NORMAL[randi() % LINES_NORMAL.size()]
		_say(line % GameManager.current_rate if "%" in line else line)

func _say(text: String) -> void:
	lbl_message.text = text
