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
@onready var mass_repair_box : VBoxContainer = $HBox/Left/ModulesBox/MassRepairBox
@onready var btn_mass_repair : Button        = $HBox/Left/ModulesBox/MassRepairBox/BtnMassRepair
@onready var bar_mass_repair : ProgressBar   = $HBox/Left/ModulesBox/MassRepairBox/BarMassRepair

var module_labels   : Array[Label]         = []
var module_panels   : Array[PanelContainer] = []
var module_buttons  : Array[Button]        = []

var MASS_REPAIR_DURATION := 7.0
var _mass_holding : bool  = false
var _mass_timer   : float = 0.0

# ── Listo ─────────────────────────────────────────────────────────────────────
func _ready() -> void:
	lbl_meta.text = "Meta: %d chocolates en 3:00" % GameManager.GOAL
	_build_module_display()
	_connect_signals()
	btn_boost.pressed.connect(_on_boost_pressed)
	btn_restart.pressed.connect(_on_restart_pressed)
	btn_mass_repair.text = 'Reinicio Masivo (Mantener %ds)' %MASS_REPAIR_DURATION
	btn_mass_repair.button_down.connect(func(): _mass_holding = true)
	btn_mass_repair.button_up.connect(func(): _mass_holding = false)
	GameManager.start_game()

# ── Construir display de módulos ──────────────────────────────────────────────
func _build_module_display() -> void:
	for i in range(modules_box.get_child_count()):
		var panel = modules_box.get_child(i)
		
		# This looks for the unique name %Module1, %Module2, etc.
		var lbl = panel.find_child("Module%d" % (i + 1)) as Label
		var btn = panel.find_child("BtnRepair%d" % (i + 1)) as Button

		if lbl and btn:
			lbl.text = "%s  ·  OK" % GameManager.MODULE_NAMES[i]
			module_labels.append(lbl)
			module_buttons.append(btn)
			btn.pressed.connect(_on_repair_pressed.bind(i))
	for i in range(5):
		var panel := modules_box.get_child(i) as PanelContainer
		module_panels.append(panel)
		print(i)
		var lbl := panel.get_node("VBoxContainer/HBoxContainer/Module%d" % (i + 1)) as Label
		#var lbl := panel.get_node("HBox/Left/ModulesBox/ModulePanel%d/VBoxContainer/HBoxContainer/Module%d" % (i + 1)) as Label
		lbl.text = "%s  ·  OK" % GameManager.MODULE_NAMES[i]
		module_labels.append(lbl)

		var btn := panel.get_node("VBoxContainer/BtnRepair%d" % (i + 1)) as Button
		btn.visible = false
		btn.pressed.connect(_on_repair_pressed.bind(i))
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
	var sb = bar_progress.get_theme_stylebox("fill")
	sb.bg_color = Color.DARK_GREEN
	
func _on_time_updated(remaining: float) -> void:
	var total_secs : int = int(remaining)
	var mins : int = total_secs / 60
	var secs : int = total_secs % 60
	lbl_tiempo.text = "Tiempo: %02d:%02d" % [mins, secs]

	var phase_texts := ["FASE 1 — Calentamiento", "FASE 2 — En Ritmo", "FASE 3 — CAOS", "FASE 4 — SPRINT FINAL"]
	var phase       := GameManager.get_phase()
	lbl_phase.text  = phase_texts[phase]

	overlay_alarm.color.a = 0.10 if remaining <= 30.0 else 0.0

func _on_game_ended(won: bool) -> void:
	if won:
		get_tree().change_scene_to_file("res://scenes/Victory.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/Defeat.tscn")

func _on_fault_occurred(module_id: int, fault_type: int) -> void:
	var fault_names := ["", "MENOR", "GRAVE", "CRÍTICA"]
	module_labels[module_id].add_theme_font_override("font", load("res://scenes/Minecraft.ttf"))
	module_labels[module_id].text = "%s  ·  FALLA %s" % [
		GameManager.MODULE_NAMES[module_id], fault_names[fault_type]
	]
	module_buttons[module_id].visible = true
	_add_alert("⚠  FALLA en %s  (%s)" % [GameManager.MODULE_NAMES[module_id], fault_names[fault_type]])

func _on_module_repaired(module_id: int) -> void:
	module_labels[module_id].text = "%s  ·  OK" % GameManager.MODULE_NAMES[module_id]
	module_buttons[module_id].visible = false
	_add_alert("✔  %s restaurado." % GameManager.MODULE_NAMES[module_id])

func _on_boost_state_changed(active: bool, cooldown: float, risk: int) -> void:
	if active:
		btn_boost.text     = "⚡ BOOST ACTIVO"
		btn_boost.disabled = true
		lbl_boost_cd.add_theme_font_override("font", load("res://scenes/Minecraft.ttf"))
		lbl_boost_cd.text  = "Riesgo siguiente: %d%%" % risk
	elif cooldown > 0.0:
		btn_boost.text     = "BOOST (recargando...)"
		btn_boost.disabled = true
		lbl_boost_cd.text  = "Cooldown..."
	else:
		btn_boost.text     = "⚡ BOOST  —  riesgo %d%%" % risk
		btn_boost.disabled = false
		lbl_boost_cd.text  = ""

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
	MASS_REPAIR_DURATION *= 1.5
	btn_mass_repair.text = 'Reinicio Masivo (Mantener %ds)' %MASS_REPAIR_DURATION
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
func _add_alert(text: String) -> void:
	var lbl := Label.new()
	lbl.add_theme_font_override("font", load("res://scenes/Minecraft.ttf"))
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alerts_box.add_child(lbl)
	get_tree().create_timer(6.0).timeout.connect(func():
		if is_instance_valid(lbl):
			lbl.queue_free()
	)
	
