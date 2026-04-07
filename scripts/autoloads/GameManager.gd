extends Node

# ── Señales ──────────────────────────────────────────────────────────────────
signal chocolates_updated(amount: float, rate: float)
signal time_updated(remaining: float)
signal game_ended(won: bool)
signal fault_occurred(module_id: int, fault_type: int)
signal module_repaired(module_id: int)
signal boost_state_changed(active: bool, cooldown: float, risk: int)

# ── Enums ─────────────────────────────────────────────────────────────────────
enum GameState { MENU, PLAYING, PAUSED, ENDED }
enum FaultType  { NONE, MINOR, MAJOR, CRITICAL }

# ── Constantes ────────────────────────────────────────────────────────────────
const TOTAL_TIME        := 150.0
const GOAL              := 295
const BASE_PRODUCTION   := 2.2
const BOOST_MULT        := 1.75
const BOOST_DURATION    := 10.0
const BOOST_COOLDOWN    := 10.0

const MODULE_NAMES := ["Mezclado", "Moldeado", "Enfriado", "Empaquetado", "Energía"]

# ── Estado ────────────────────────────────────────────────────────────────────
var game_state      : int   = GameState.MENU
var time_remaining  : float = TOTAL_TIME
var chocolates      : float = 0.0
var current_rate    : float = 0.0

var boost_active        : bool  = false
var boost_timer         : float = 0.0
var boost_cooldown_timer: float = 0.0
var boost_uses          : int   = 0

# Módulos [0=Mezclado, 1=Moldeado, 2=Enfriado, 3=Empaquetado, 4=Energía]
var module_faults : Array[int]   = [0, 0, 0, 0, 0]
var _fault_timers : Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]

# Primera falla garantizada (enseña la mecánica al jugador)
var _intro_fault_done  : bool  = false
var _intro_fault_timer : float = 0.0

# Stagger: evita que varios módulos fallen casi al mismo tiempo
var _time_since_last_fault : float = 999.0

# ── Ciclo de vida ─────────────────────────────────────────────────────────────
func _ready() -> void:
	_reset_fault_timers()

func _process(delta: float) -> void:
	if game_state != GameState.PLAYING:
		return
	_tick_boost(delta)
	_tick_time(delta)
	_tick_production(delta)
	_tick_faults(delta)

# ── API pública ───────────────────────────────────────────────────────────────
func start_game() -> void:
	time_remaining        = TOTAL_TIME
	chocolates            = 0.0
	current_rate          = 0.0
	boost_active          = false
	boost_timer           = 0.0
	boost_cooldown_timer  = 0.0
	boost_uses            = 0
	module_faults         = [0, 0, 0, 0, 0]
	_intro_fault_done          = false
	_intro_fault_timer         = randf_range(8.0, 13.0)
	_time_since_last_fault     = 999.0
	_reset_fault_timers()
	game_state = GameState.PLAYING

func activate_boost() -> void:
	if boost_active or boost_cooldown_timer > 0.0:
		return
	boost_active = true
	boost_timer  = BOOST_DURATION
	var risk     := _boost_risk()
	boost_uses   += 1
	emit_signal("boost_state_changed", true, 0.0, int(risk * 100))
	if randf() < risk:
		_apply_fault(_most_stressed_module(), FaultType.MINOR)

func repair_module(module_id: int) -> void:
	module_faults[module_id] = FaultType.NONE
	_reset_fault_timer(module_id)
	emit_signal("module_repaired", module_id)

func pause_game() -> void:
	if game_state == GameState.PLAYING:
		game_state = GameState.PAUSED

func resume_game() -> void:
	if game_state == GameState.PAUSED:
		game_state = GameState.PLAYING

func is_boost_available() -> bool:
	return not boost_active and boost_cooldown_timer <= 0.0

func get_boost_risk_percent() -> int:
	return int(_boost_risk() * 100)

func get_boost_cooldown_normalized() -> float:
	return boost_cooldown_timer / BOOST_COOLDOWN

func get_time_normalized() -> float:
	return time_remaining / TOTAL_TIME

func get_progress_normalized() -> float:
	return clampf(chocolates / GOAL, 0.0, 1.0)

func get_phase() -> int:
	# 0 = calentamiento | 1 = ritmo | 2 = caos | 3 = sprint final
	if   time_remaining > 110.0: return 0
	elif time_remaining > 70.0:  return 1
	elif time_remaining > 30.0:  return 2
	else:                        return 3

# ── Ticks ─────────────────────────────────────────────────────────────────────
func _tick_boost(delta: float) -> void:
	if boost_active:
		boost_timer -= delta
		if boost_timer <= 0.0:
			boost_active         = false
			boost_timer          = 0.0
			boost_cooldown_timer = BOOST_COOLDOWN
			emit_signal("boost_state_changed", false, BOOST_COOLDOWN, get_boost_risk_percent())
	elif boost_cooldown_timer > 0.0:
		boost_cooldown_timer -= delta
		if boost_cooldown_timer <= 0.0:
			boost_cooldown_timer = 0.0
			boost_uses           = 0
			emit_signal("boost_state_changed", false, 0.0, get_boost_risk_percent())

func _tick_time(delta: float) -> void:
	time_remaining -= delta
	emit_signal("time_updated", maxf(time_remaining, 0.0))
	if time_remaining <= 0.0:
		time_remaining = 0.0
		game_state     = GameState.ENDED
		emit_signal("game_ended", chocolates >= GOAL)

func _tick_production(delta: float) -> void:
	current_rate = _calculate_rate()
	chocolates  += current_rate * _empaquetado_modifier() * delta
	emit_signal("chocolates_updated", chocolates, current_rate)

func _tick_faults(delta: float) -> void:
	_time_since_last_fault += delta

	# Falla de introducción garantizada
	if not _intro_fault_done:
		_intro_fault_timer -= delta
		if _intro_fault_timer <= 0.0:
			_intro_fault_done = true
			# Falla menor en Mezclado (no crítico) para enseñar la mecánica
			_apply_fault(0, FaultType.MINOR)

	for i in range(5):
		if module_faults[i] != FaultType.NONE:
			continue
		_fault_timers[i] -= delta
		if _fault_timers[i] <= 0.0:
			_maybe_trigger_fault(i)

# ── Producción con degradación progresiva ─────────────────────────────────────
func _calculate_rate() -> float:
	if module_faults[4] >= FaultType.MAJOR:
		return 0.0

	# Degradación: la maquinaria se calienta. Cae del 100% al 45% al final.
	# Empieza a notarse desde los primeros 20s para incentivar boost temprano.
	var time_progress := 1.0 - get_time_normalized()
	var decay         := 1.0 - time_progress * 0.55

	var rate := BASE_PRODUCTION * decay

	if boost_active:
		rate *= BOOST_MULT

	match module_faults[0]:  # Mezclado
		FaultType.MINOR:                     rate *= 0.60
		FaultType.MAJOR, FaultType.CRITICAL: rate *= 0.30

	match module_faults[1]:  # Moldeado
		FaultType.MINOR:                     rate *= 0.50
		FaultType.MAJOR, FaultType.CRITICAL: return 0.0

	match module_faults[2]:  # Enfriado
		FaultType.MINOR:                     rate *= 0.80
		FaultType.MAJOR, FaultType.CRITICAL: rate *= 0.50

	return maxf(rate, 0.0)

func _empaquetado_modifier() -> float:
	match module_faults[3]:
		FaultType.MINOR:                     return 0.70
		FaultType.MAJOR, FaultType.CRITICAL: return 0.0
	return 1.0

# ── Sistema de fallas por fases ───────────────────────────────────────────────
# Fase 0 (t>110): calentamiento — fallas leves, poco frecuentes
# Fase 1 (t>70):  ritmo — fallas medianas, frecuencia media
# Fase 2 (t>30):  caos  — fallas graves, muy frecuentes
# Fase 3 (t≤30):  sprint — fallas críticas, intervalo mínimo
func _maybe_trigger_fault(module_id: int) -> void:
	var prob    : float
	var major_t : float
	var crit_t  : float

	match get_phase():
		0: prob = 0.40; major_t = 0.92; crit_t = 0.99
		1: prob = 0.62; major_t = 0.65; crit_t = 0.92
		2: prob = 0.80; major_t = 0.45; crit_t = 0.82
		3: prob = 0.92; major_t = 0.28; crit_t = 0.68
		_: prob = 0.50; major_t = 0.70; crit_t = 0.92

	# Stagger: si acaba de fallar otro módulo, reducir mucho la probabilidad
	var stagger_min : float
	match get_phase():
		0: stagger_min = 6.0
		1: stagger_min = 4.0
		2: stagger_min = 2.5
		3: stagger_min = 1.5
		_: stagger_min = 4.0

	if _time_since_last_fault < stagger_min:
		prob *= 0.15   # casi imposible que otro módulo falle al mismo tiempo

	if randf() < prob:
		var roll := randf()
		var ft   : int
		if   roll < major_t: ft = FaultType.MINOR
		elif roll < crit_t:  ft = FaultType.MAJOR
		else:                ft = FaultType.CRITICAL
		_apply_fault(module_id, ft)

	_reset_fault_timer(module_id)

func _apply_fault(module_id: int, fault_type: int) -> void:
	module_faults[module_id]   = fault_type
	_time_since_last_fault     = 0.0
	emit_signal("fault_occurred", module_id, fault_type)

func _most_stressed_module() -> int:
	var priorities := [1, 4, 0, 2, 3]
	for p in priorities:
		if module_faults[p] == FaultType.NONE:
			return p
	return 0

# ── Timers de falla por fase ──────────────────────────────────────────────────
func _reset_fault_timers() -> void:
	for i in range(5):
		_reset_fault_timer(i)

func _reset_fault_timer(module_id: int) -> void:
	var min_i : float
	var max_i : float
	match get_phase():
		0: min_i =  8.0; max_i = 15.0   # calentamiento: fallas cada 8-15s
		1: min_i =  5.0; max_i = 10.0   # ritmo: cada 5-10s
		2: min_i =  3.0; max_i =  7.0   # caos: cada 3-7s
		3: min_i =  2.0; max_i =  5.0   # sprint: cada 2-5s
		_: min_i =  8.0; max_i = 15.0
	_fault_timers[module_id] = randf_range(min_i, max_i)

# ── Boost risk ────────────────────────────────────────────────────────────────
func _boost_risk() -> float:
	match boost_uses:
		0: return 0.05
		1: return 0.12
		2: return 0.22
		_: return 0.35
