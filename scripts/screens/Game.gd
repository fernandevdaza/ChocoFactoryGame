extends Control

# ── Referencias UI ────────────────────────────────────────────────────────────
@onready var lbl_chocolates : Label       = $HBox/Right/Stats/LblChocolates
@onready var lbl_meta       : Label       = $HBox/Right/Stats/LblMeta
@onready var lbl_tiempo     : Label       = $HBox/Right/Stats/LblTiempo
@onready var lbl_rate       : Label       = $HBox/Right/Stats/LblRate
@onready var lbl_eficiencia : Label       = $HBox/Right/Stats/LblEficiencia
@onready var btn_boost      : Button      = $HBox/Right/Stats/BtnBoost
@onready var lbl_boost_cd   : Label       = $HBox/Right/Stats/LblBoostCD
@onready var btn_restart    : Button      = $HBox/Right/Stats/BtnRestart
@onready var bar_progress   : ProgressBar = $HBox/Right/Stats/BarProgress
@onready var lbl_phase      : Label       = $HBox/Right/Stats/LblPhase
@onready var alerts_box     : VBoxContainer = $HBox/Right/Alerts
@onready var modules_box    : VBoxContainer = $HBox/Left/ModulesBox
@onready var npc_robot      : Control     = $NPCRobot
@onready var overlay_alarm    : ColorRect     = $OverlayAlarm
@onready var btn_mass_repair  : Button        = $HBox/Left/MassRepairBox/BtnMassRepair
@onready var bar_mass_repair  : ProgressBar   = $HBox/Left/MassRepairBox/BarMassRepair

# Etiquetas de módulos (se crean dinámicamente)
var module_labels : Array[Label] = []

# Reinicio masivo
const MASS_REPAIR_DURATION := 7.0
var _mass_holding : bool  = false
var _mass_timer   : float = 0.0

# ── Listo ─────────────────────────────────────────────────────────────────────
func _ready() -> void:
	_build_module_display()
	_connect_signals()
	btn_boost.pressed.connect(_on_boost_pressed)
	btn_restart.pressed.connect(_on_restart_pressed)
	btn_mass_repair.button_down.connect(func(): _mass_holding = true)
	btn_mass_repair.button_up.connect(func(): _mass_holding = false)
	GameManager.start_game()

# ── Construir display de módulos ──────────────────────────────────────────────
func _build_module_display() -> void:
	for i in range(5):
		var lbl := Label.new()
		lbl.name = "Module%d" % i
		lbl.text = "%s: OK" % GameManager.MODULE_NAMES[i]
		lbl.add_theme_color_override("font_color", Color.GREEN)
		modules_box.add_child(lbl)
		module_labels.append(lbl)

		var btn := Button.new()
		btn.text = "Reparar"
		btn.visible = false
		btn.name = "BtnRepair%d" % i
		btn.pressed.connect(_on_repair_pressed.bind(i))
		modules_box.add_child(btn)

# ── Conexión de señales ────────────────────────────────────────────────────────
func _connect_signals() -> void:
	GameManager.chocolates_updated.connect(_on_chocolates_updated)
	GameManager.time_updated.connect(_on_time_updated)
	GameManager.game_ended.connect(_on_game_ended)
	GameManager.fault_occurred.connect(_on_fault_occurred)
	GameManager.module_repaired.connect(_on_module_repaired)
	GameManager.boost_state_changed.connect(_on_boost_state_changed)

# ── Handlers de señales ───────────────────────────────────────────────────────
func _on_chocolates_updated(amount: float, rate: float) -> void:
	lbl_chocolates.text = "Chocolates: %d / %d" % [int(amount), GameManager.GOAL]
	lbl_rate.text       = "Ritmo: %.1f / seg" % rate
	var eff := (rate / GameManager.BASE_PRODUCTION) * 100.0
	lbl_eficiencia.text = "Eficiencia: %d%%" % int(eff)
	bar_progress.value  = GameManager.get_progress_normalized() * 100.0

	# Color de eficiencia según degradación
	var decay_color := Color.GREEN.lerp(Color.RED, 1.0 - GameManager.get_time_normalized())
	lbl_eficiencia.add_theme_color_override("font_color", decay_color)

func _on_time_updated(remaining: float) -> void:
	var mins := int(remaining) / 60
	var secs := int(remaining) % 60
	lbl_tiempo.text = "Tiempo: %02d:%02d" % [mins, secs]

	# Indicador de fase
	var phase_texts  := ["FASE 1 — Calentamiento", "FASE 2 — En Ritmo", "FASE 3 — CAOS", "FASE 4 — SPRINT FINAL"]
	var phase_colors := [Color.CYAN, Color.YELLOW, Color.ORANGE_RED, Color.RED]
	var phase        := GameManager.get_phase()
	lbl_phase.text   = phase_texts[phase]
	lbl_phase.add_theme_color_override("font_color", phase_colors[phase])

	# Alarma visual en los últimos 30 segundos
	if remaining <= 30.0:
		overlay_alarm.modulate.a = 0.12 + 0.08 * sin(Time.get_ticks_msec() * 0.006)
	else:
		overlay_alarm.modulate.a = 0.0

func _on_game_ended(won: bool) -> void:
	if won:
		get_tree().change_scene_to_file("res://scenes/Victory.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/Defeat.tscn")

func _on_fault_occurred(module_id: int, fault_type: int) -> void:
	var fault_names := ["", "MENOR", "GRAVE", "CRÍTICA"]
	var colors      := [Color.GREEN, Color.YELLOW, Color.ORANGE_RED, Color.RED]

	module_labels[module_id].text = "%s: FALLA %s" % [
		GameManager.MODULE_NAMES[module_id],
		fault_names[fault_type]
	]
	module_labels[module_id].add_theme_color_override("font_color", colors[fault_type])

	# Mostrar botón de reparar
	var btn := modules_box.get_node("BtnRepair%d" % module_id) as Button
	if btn:
		btn.visible = true

	_add_alert("⚠ FALLA en %s (%s)" % [GameManager.MODULE_NAMES[module_id], fault_names[fault_type]])

func _on_module_repaired(module_id: int) -> void:
	module_labels[module_id].text = "%s: OK" % GameManager.MODULE_NAMES[module_id]
	module_labels[module_id].add_theme_color_override("font_color", Color.GREEN)

	var btn := modules_box.get_node("BtnRepair%d" % module_id) as Button
	if btn:
		btn.visible = false

func _on_boost_state_changed(active: bool, cooldown: float, risk: int) -> void:
	if active:
		btn_boost.text     = "BOOST ACTIVO"
		btn_boost.disabled = true
		lbl_boost_cd.text  = "Riesgo siguiente: %d%%" % risk
	elif cooldown > 0.0:
		btn_boost.text     = "BOOST (cooldown)"
		btn_boost.disabled = true
		lbl_boost_cd.text  = "Cooldown..."
	else:
		btn_boost.text     = "BOOST (%d%% riesgo)" % risk
		btn_boost.disabled = false
		lbl_boost_cd.text  = ""

# ── Botones ───────────────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	_tick_mass_repair(delta)
	_update_mass_repair_visibility()

func _tick_mass_repair(delta: float) -> void:
	if _mass_holding:
		_mass_timer += delta
		bar_mass_repair.value = (_mass_timer / MASS_REPAIR_DURATION) * 100.0
		if _mass_timer >= MASS_REPAIR_DURATION:
			_complete_mass_repair()
	elif _mass_timer > 0.0:
		_mass_timer -= delta * 2.0
		_mass_timer = maxf(_mass_timer, 0.0)
		bar_mass_repair.value = (_mass_timer / MASS_REPAIR_DURATION) * 100.0

func _update_mass_repair_visibility() -> void:
	var faulted := GameManager.module_faults.filter(func(f): return f != GameManager.FaultType.NONE).size()
	btn_mass_repair.visible = faulted >= 2
	bar_mass_repair.visible = faulted >= 2 and _mass_timer > 0.0

func _complete_mass_repair() -> void:
	_mass_holding = false
	_mass_timer   = 0.0
	bar_mass_repair.value = 0.0
	for i in range(5):
		if GameManager.module_faults[i] != GameManager.FaultType.NONE:
			GameManager.repair_module(i)

func _on_boost_pressed() -> void:
	GameManager.activate_boost()

func _on_restart_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _on_repair_pressed(module_id: int) -> void:
	# El juego SIGUE corriendo mientras reparas
	var maintenance : Node = load("res://scenes/Maintenance.tscn").instantiate()
	(maintenance as Control).set("module_id", module_id)
	get_tree().root.add_child(maintenance)

# ── Alertas ───────────────────────────────────────────────────────────────────
func _add_alert(text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", Color.ORANGE_RED)
	alerts_box.add_child(lbl)
	# Remover alerta después de 5 segundos
	get_tree().create_timer(5.0).timeout.connect(func(): lbl.queue_free())
