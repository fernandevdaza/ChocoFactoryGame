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
@onready var overlay_alarm  : ColorRect   = $OverlayAlarm
@onready var mass_repair_box : VBoxContainer = $HBox/Left/MassRepairBox
@onready var btn_mass_repair : Button        = $HBox/Left/MassRepairBox/BtnMassRepair
@onready var bar_mass_repair : ProgressBar   = $HBox/Left/MassRepairBox/BarMassRepair

var module_labels    : Array[Label]      = []
var module_panels    : Array[PanelContainer] = []
var module_buttons   : Array[Button]     = []
var module_statbars  : Array[ColorRect]  = []

const MASS_REPAIR_DURATION := 7.0
var _mass_holding : bool  = false
var _mass_timer   : float = 0.0

# ── Listo ─────────────────────────────────────────────────────────────────────
func _ready() -> void:
	FabricaUI.add_background(self)
	_apply_theme()
	lbl_meta.text = "Meta: %d chocolates en 3:00" % GameManager.GOAL
	_build_module_display()
	_connect_signals()
	btn_boost.pressed.connect(_on_boost_pressed)
	btn_restart.pressed.connect(_on_restart_pressed)
	btn_mass_repair.button_down.connect(func(): _mass_holding = true)
	btn_mass_repair.button_up.connect(func(): _mass_holding = false)
	GameManager.start_game()

# ── Aplicar tema visual ────────────────────────────────────────────────────────
func _apply_theme() -> void:
	# Labels de cabecera
	for lbl in [lbl_chocolates, lbl_meta, lbl_tiempo, lbl_rate, lbl_phase]:
		lbl.add_theme_color_override("font_color", FabricaUI.C_CREAM)

	lbl_eficiencia.add_theme_color_override("font_color", FabricaUI.C_OK)

	# Barra de progreso
	FabricaUI.apply_progress_bar(bar_progress, FabricaUI.C_GOLD)
	FabricaUI.apply_progress_bar(bar_mass_repair, FabricaUI.C_WARN)

	# Botones
	FabricaUI.apply_button_primary(btn_boost)
	FabricaUI.apply_button_secondary(btn_restart)
	FabricaUI.apply_button_repair(btn_mass_repair)

	# Estilo del overlay de alarma
	overlay_alarm.color = Color(0.7, 0.0, 0.0, 0.0)

# ── Construir display de módulos ──────────────────────────────────────────────
func _build_module_display() -> void:
	for i in range(5):
		var panel := PanelContainer.new()
		panel.name = "ModulePanel%d" % i
		FabricaUI.apply_panel(panel)
		modules_box.add_child(panel)
		module_panels.append(panel)

		# Columna principal sin padding extra
		var outer := VBoxContainer.new()
		outer.add_theme_constant_override("separation", 0)
		panel.add_child(outer)

		# Barra de estado de color (replica .module-card::before del HTML)
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(0, 4)
		bar.color = FabricaUI.C_OK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		outer.add_child(bar)
		module_statbars.append(bar)

		# Contenido con margen interior
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left",   10)
		margin.add_theme_constant_override("margin_right",  10)
		margin.add_theme_constant_override("margin_top",     6)
		margin.add_theme_constant_override("margin_bottom",  6)
		outer.add_child(margin)

		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 4)
		margin.add_child(inner)

		var lbl := Label.new()
		lbl.name = "Module%d" % i
		lbl.text = "%s  ·  OK" % GameManager.MODULE_NAMES[i]
		lbl.add_theme_color_override("font_color", FabricaUI.C_OK)
		inner.add_child(lbl)
		module_labels.append(lbl)

		var btn := Button.new()
		btn.text = "⚙ REPARAR"
		btn.visible = false
		btn.name = "BtnRepair%d" % i
		FabricaUI.apply_button_repair(btn)
		btn.pressed.connect(_on_repair_pressed.bind(i))
		inner.add_child(btn)
		module_buttons.append(btn)

# ── Conexión de señales ────────────────────────────────────────────────────────
func _connect_signals() -> void:
	GameManager.chocolates_updated.connect(_on_chocolates_updated)
	GameManager.time_updated.connect(_on_time_updated)
	GameManager.game_ended.connect(_on_game_ended)
	GameManager.fault_occurred.connect(_on_fault_occurred)
	GameManager.module_repaired.connect(_on_module_repaired)
	GameManager.boost_state_changed.connect(_on_boost_state_changed)

# ── Handlers ──────────────────────────────────────────────────────────────────
func _on_chocolates_updated(amount: float, rate: float) -> void:
	lbl_chocolates.text = "Chocolates: %d / %d" % [int(amount), GameManager.GOAL]
	lbl_rate.text       = "Ritmo: %.1f / seg" % rate
	var eff := (rate / GameManager.BASE_PRODUCTION) * 100.0
	lbl_eficiencia.text = "Eficiencia: %d%%" % int(eff)
	bar_progress.value  = GameManager.get_progress_normalized() * 100.0

	var t := 1.0 - GameManager.get_time_normalized()
	lbl_eficiencia.add_theme_color_override("font_color",
		FabricaUI.C_OK.lerp(FabricaUI.C_DANGER, t))

func _on_time_updated(remaining: float) -> void:
	var total_secs : int = int(remaining)
	var mins : int = total_secs / 60
	var secs : int = total_secs % 60
	lbl_tiempo.text = "Tiempo: %02d:%02d" % [mins, secs]

	var phase_texts  := ["FASE 1 — Calentamiento", "FASE 2 — En Ritmo", "FASE 3 — CAOS", "FASE 4 — SPRINT FINAL"]
	var phase_colors := [Color.CYAN, Color.YELLOW, Color.ORANGE_RED, Color.RED]
	var phase        := GameManager.get_phase()
	lbl_phase.text   = phase_texts[phase]
	lbl_phase.add_theme_color_override("font_color", phase_colors[phase])

	# Alarma visual + pulse en últimos 30s
	if remaining <= 30.0:
		overlay_alarm.color.a = 0.10 + 0.08 * sin(Time.get_ticks_msec() * 0.006)
		if not FabricaUI._active_tweens.has(lbl_tiempo):
			FabricaUI.start_pulse_alpha(lbl_tiempo, 0.4)
	else:
		overlay_alarm.color.a = 0.0
		if FabricaUI._active_tweens.has(lbl_tiempo):
			FabricaUI.stop_anim(lbl_tiempo)

func _on_game_ended(won: bool) -> void:
	if won:
		get_tree().change_scene_to_file("res://scenes/Victory.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/Defeat.tscn")

func _on_fault_occurred(module_id: int, fault_type: int) -> void:
	var fault_names  := ["", "MENOR", "GRAVE", "CRÍTICA"]
	var fault_colors := [FabricaUI.C_OK, FabricaUI.C_GOLD, FabricaUI.C_WARN, FabricaUI.C_DANGER]
	var fc : Color    = fault_colors[fault_type]

	module_labels[module_id].text = "%s  ·  FALLA %s" % [
		GameManager.MODULE_NAMES[module_id], fault_names[fault_type]
	]
	module_labels[module_id].add_theme_color_override("font_color", fc)
	module_statbars[module_id].color = fc

	match fault_type:
		GameManager.FaultType.MINOR:
			FabricaUI.stop_anim(module_panels[module_id])
		GameManager.FaultType.MAJOR:
			FabricaUI.start_pulse_warn(module_panels[module_id])
		GameManager.FaultType.CRITICAL:
			FabricaUI.start_flicker(module_panels[module_id])

	module_buttons[module_id].visible = true
	_add_alert("⚠  FALLA en %s  (%s)" % [GameManager.MODULE_NAMES[module_id], fault_names[fault_type]], fault_type)

func _on_module_repaired(module_id: int) -> void:
	module_labels[module_id].text = "%s  ·  OK" % GameManager.MODULE_NAMES[module_id]
	module_labels[module_id].add_theme_color_override("font_color", FabricaUI.C_OK)
	module_statbars[module_id].color = FabricaUI.C_OK
	FabricaUI.stop_anim(module_panels[module_id])
	module_buttons[module_id].visible = false

	_add_alert("✔  %s restaurado." % GameManager.MODULE_NAMES[module_id], 0)

func _on_boost_state_changed(active: bool, cooldown: float, risk: int) -> void:
	if active:
		btn_boost.text = "⚡ BOOST ACTIVO"
		btn_boost.disabled = true
		lbl_boost_cd.text = "Riesgo siguiente: %d%%" % risk
		FabricaUI.start_glow_boost(btn_boost)
	elif cooldown > 0.0:
		btn_boost.text = "BOOST (recargando...)"
		btn_boost.disabled = true
		lbl_boost_cd.text = "Cooldown..."
		FabricaUI.stop_anim(btn_boost)
	else:
		btn_boost.text = "⚡ BOOST  —  riesgo %d%%" % risk
		btn_boost.disabled = false
		lbl_boost_cd.text = ""
		FabricaUI.stop_anim(btn_boost)

# ── Proceso ───────────────────────────────────────────────────────────────────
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
	mass_repair_box.visible = faulted >= 2
	btn_mass_repair.visible = faulted >= 2
	bar_mass_repair.visible = faulted >= 2 and _mass_timer > 0.0

func _complete_mass_repair() -> void:
	_mass_holding = false
	_mass_timer   = 0.0
	bar_mass_repair.value = 0.0
	for i in range(5):
		if GameManager.module_faults[i] != GameManager.FaultType.NONE:
			GameManager.repair_module(i)

# ── Botones ───────────────────────────────────────────────────────────────────
func _on_boost_pressed() -> void:
	GameManager.activate_boost()

func _on_restart_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _on_repair_pressed(module_id: int) -> void:
	var maintenance : Node = load("res://scenes/Maintenance.tscn").instantiate()
	(maintenance as Control).set("module_id", module_id)
	get_tree().root.add_child(maintenance)

# ── Alertas ───────────────────────────────────────────────────────────────────
func _add_alert(text: String, fault_type: int = 0) -> void:
	var colors := [FabricaUI.C_OK, FabricaUI.C_GOLD, FabricaUI.C_WARN, FabricaUI.C_DANGER]
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_color_override("font_color", colors[fault_type])
	alerts_box.add_child(lbl)
	FabricaUI.slide_in_alert(lbl)
	get_tree().create_timer(6.0).timeout.connect(func():
		if is_instance_valid(lbl):
			FabricaUI.fade_out_free(lbl)
	)
