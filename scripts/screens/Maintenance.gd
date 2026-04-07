extends Control

# ── Parámetro: qué módulo reparar ─────────────────────────────────────────────
var module_id : int = 0

# ── Referencias UI ────────────────────────────────────────────────────────────
@onready var lbl_title      : Label  = $Panel/VBox/LblTitle
@onready var lbl_module     : Label  = $Panel/VBox/LblModule
@onready var lbl_fault      : Label  = $Panel/VBox/LblFault
@onready var lbl_instruction: Label  = $Panel/VBox/LblInstruction
@onready var btn_hold       : Button = $Panel/VBox/BtnHold
@onready var bar_hold       : ProgressBar = $Panel/VBox/BarHold
@onready var lbl_status     : Label  = $Panel/VBox/LblStatus

# ── Estado del minijuego (mantener presionado) ────────────────────────────────
const HOLD_DURATION := 3.0
var _holding     : bool  = false
var _hold_timer  : float = 0.0
var _completed   : bool  = false

# ── Listo ─────────────────────────────────────────────────────────────────────
func _ready() -> void:
	var fault_names := ["", "MENOR", "GRAVE", "CRÍTICA"]
	var fault_type  := GameManager.module_faults[module_id]

	lbl_module.text      = "Módulo: %s" % GameManager.MODULE_NAMES[module_id]
	lbl_fault.text       = "Falla: %s"  % fault_names[fault_type]
	lbl_instruction.text = "Mantén presionado el botón para reiniciar el módulo."
	lbl_status.text      = ""
	bar_hold.value       = 0.0

	btn_hold.button_down.connect(_on_hold_start)
	btn_hold.button_up.connect(_on_hold_release)

# ── Proceso ───────────────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	if _completed:
		return

	if _holding:
		_hold_timer += delta
		bar_hold.value = (_hold_timer / HOLD_DURATION) * 100.0
		if _hold_timer >= HOLD_DURATION:
			_complete_repair()
	else:
		if _hold_timer > 0.0:
			_hold_timer -= delta * 2.0  # retrocede si sueltas
			_hold_timer  = maxf(_hold_timer, 0.0)
			bar_hold.value = (_hold_timer / HOLD_DURATION) * 100.0

# ── Handlers ──────────────────────────────────────────────────────────────────
func _on_hold_start() -> void:
	_holding = true
	lbl_status.text = "Reiniciando..."

func _on_hold_release() -> void:
	_holding = false
	if not _completed:
		lbl_status.text = "Suelta no! Mantén presionado."

func _complete_repair() -> void:
	_completed       = true
	_holding         = false
	bar_hold.value   = 100.0
	lbl_status.text  = "¡Módulo reiniciado!"
	btn_hold.disabled = true

	GameManager.repair_module(module_id)

	# Pequeña pausa antes de cerrar
	await get_tree().create_timer(0.8).timeout
	queue_free()
