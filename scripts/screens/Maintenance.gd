extends Control

# ── Parámetro: qué módulo reparar ─────────────────────────────────────────────
var module_id : int = 0

# ── Referencias UI ────────────────────────────────────────────────────────────
@onready var lbl_module : Label         = $Panel/VBox/LblModule
@onready var lbl_fault  : Label         = $Panel/VBox/LblFault
@onready var vbox       : VBoxContainer = $Panel/VBox

var _completed : bool = false
var _rng = RandomNumberGenerator.new()

# ── Tipos de minijuego ────────────────────────────────────────────────────────
enum MiniType { SLIDER, CODE, SEQUENCE, TETRIS }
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

# ── TETRIS — Reordenamiento de datos (MINOR) ──────────────────────────────────
const T_ROWS = 10
const T_COLS = 8
const T_CELL_SIZE = 22
const T_GOAL_SCORE = 2000

var _t_grid : Array = []
var _t_current_piece : Array = []
var _t_piece_pos : Vector2i
var _t_score : int = 0
var _t_grid_ui : Control
var _t_lbl_score : Label
var _t_tick_timer : float = 0.0
const T_TICK_SPEED = 0.3

const T_PIECES = [
	[Vector2i(0,0), Vector2i(1,0), Vector2i(2,0), Vector2i(3,0)], # I
	[Vector2i(0,0), Vector2i(1,0), Vector2i(0,1), Vector2i(1,1)], # O
	[Vector2i(1,0), Vector2i(0,1), Vector2i(1,1), Vector2i(2,1)], # T
	[Vector2i(0,0), Vector2i(1,0), Vector2i(1,1), Vector2i(2,1)]  # Z
]

# ── Listo ─────────────────────────────────────────────────────────────────────
func _ready() -> void:
	var panel := $Panel as PanelContainer
	FabricaUI.apply_panel(panel)
	FabricaUI.add_background(self)

	var fault_type  := GameManager.module_faults[module_id]
	var fault_names := ["", "MENOR", "GRAVE", "CRÍTICA"]
	var fault_colors := [FabricaUI.C_OK, FabricaUI.C_GOLD, FabricaUI.C_WARN, FabricaUI.C_DANGER]

	lbl_module.text = "Sistema: %s" % GameManager.MODULE_NAMES[module_id]
	lbl_fault.text  = "Falla: %s" % fault_names[fault_type]
	lbl_fault.add_theme_color_override("font_color", fault_colors[fault_type])

	var _mc_font = load("res://scenes/Minecraft.ttf")
	lbl_module.add_theme_font_override("font", _mc_font)
	lbl_fault.add_theme_font_override("font", _mc_font)
	var lbl_title := $Panel/VBox/LblTitle as Label
	if lbl_title:
		lbl_title.add_theme_color_override("font_color", FabricaUI.C_GOLD)
		lbl_title.add_theme_font_override("font", _mc_font)
	lbl_module.add_theme_color_override("font_color", FabricaUI.C_CREAM)

	# Asignación de minijuego según falla
	match fault_type:
		GameManager.FaultType.MINOR:
			var r = _rng.randi_range(0,1)
			if r == 1:
				_mini_type = MiniType.SLIDER
				_build_slider()
			else:
				_mini_type = MiniType.CODE
				_build_code()
		GameManager.FaultType.MAJOR:
			_mini_type = MiniType.SEQUENCE
			_build_sequence()
		_: # CRITI	CAL
			_mini_type = MiniType.TETRIS
			_build_tetris()

	#var sp := Control.new()
	#sp.custom_minimum_size = Vector2(0, 4)
	#vbox.add_child(sp)

	var btn_c := Button.new()
	btn_c.text = "Cancelar reparación"
	FabricaUI.apply_button_secondary(btn_c)
	btn_c.add_theme_font_override("font", _mc_font)
	btn_c.pressed.connect(queue_free)
	vbox.add_child(btn_c)

# ── Process ───────────────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	if _completed: return
	
	match _mini_type:
		MiniType.SLIDER: _tick_slider(delta)
		MiniType.TETRIS: _tick_tetris(delta)

# ─────────────────────────────────────────────────────────────────────────────
#  MINIJUEGO 1: SLIDER (Opcional/Legacy)
# ─────────────────────────────────────────────────────────────────────────────
func _build_slider() -> void:
	var center := randf_range(25.0, 75.0)
	_s_min = center - 12.0
	_s_max = center + 12.0
	var _mc_font = load("res://scenes/Minecraft.ttf")
	var li := Label.new()
	li.text = "Ajusta el regulador al rango objetivo."
	li.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	li.add_theme_font_override("font", _mc_font)
	vbox.add_child(li)
	
	var lhint := Label.new()
	lhint.text = "OBJETIVO: %d — %d" % [int(_s_min), int(_s_max)]
	lhint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lhint.add_theme_color_override("font_color", Color(0.3, 0.9, 0.3)) # Verde
	lhint.add_theme_font_override("font", _mc_font)
	vbox.add_child(lhint)
	
	_s_slider = HSlider.new()
	_s_slider.custom_minimum_size = Vector2(0, 40)
	vbox.add_child(_s_slider)
	_s_bar = ProgressBar.new()
	_s_bar.add_theme_font_override('font',load("res://scenes/Minecraft.ttf"))
	var sb = _s_bar.get_theme_stylebox("fill")
	sb.bg_color = Color.DARK_GREEN
	vbox.add_child(_s_bar)
	_s_status = Label.new()
	_s_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_s_status.add_theme_font_override("font", _mc_font)
	vbox.add_child(_s_status)

func _tick_slider(delta: float) -> void:
	var v := _s_slider.value
	var in_zone := v >= _s_min and v <= _s_max
	if in_zone:
		_s_hold += delta
		if _s_hold >= S_HOLD: _finish_repair()
	else:
		_s_hold = maxf(_s_hold - delta * 2.0, 0.0)
	_s_bar.value = (_s_hold / S_HOLD) * 100.0

# ─────────────────────────────────────────────────────────────────────────────
#  MINIJUEGO 2: CÓDIGO
# ─────────────────────────────────────────────────────────────────────────────
func _build_code() -> void:
	_c_code = "%04d" % randi_range(1000, 9999)
	var _mc_font = load("res://scenes/Minecraft.ttf")
	var li := Label.new()
	li.text = "Memoriza el código de acceso."
	li.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	li.add_theme_font_override("font", _mc_font)
	vbox.add_child(li)

	_c_lbl_code = Label.new()
	_c_lbl_code.text = "CÓDIGO: %s" % _c_code
	_c_lbl_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_c_lbl_code.add_theme_color_override("font_color", Color.YELLOW)
	_c_lbl_code.add_theme_font_override("font", _mc_font)
	vbox.add_child(_c_lbl_code)

	_c_lbl_disp = Label.new()
	_c_lbl_disp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_c_lbl_disp.add_theme_font_override("font", _mc_font)
	_c_lbl_disp.visible = false
	vbox.add_child(_c_lbl_disp)

	var center_wrap := CenterContainer.new()
	_c_numpad = GridContainer.new()
	_c_numpad.columns = 3
	_c_numpad.visible = false
	center_wrap.add_child(_c_numpad)
	vbox.add_child(center_wrap)

	for d in [7, 8, 9, 4, 5, 6, 1, 2, 3]:
		var btn := Button.new()
		btn.text = str(d)
		btn.custom_minimum_size = Vector2(60, 40)
		btn.add_theme_font_override("font", _mc_font)
		btn.pressed.connect(_on_digit.bind(d))
		_c_numpad.add_child(btn)
	
	var btn0 := Button.new()
	btn0.text = "0"
	btn0.add_theme_font_override("font", _mc_font)
	btn0.pressed.connect(_on_digit.bind(0))
	_c_numpad.add_child(Control.new())
	_c_numpad.add_child(btn0)
	
	var btnErase := Button.new()
	btnErase.text = "⌫"
	btnErase.add_theme_font_override("font", _mc_font)
	btnErase.pressed.connect(eraseDigit)
	_c_numpad.add_child(btnErase)

	_c_lbl_stat = Label.new()
	_c_lbl_stat.text = "Memorizando..."
	_c_lbl_stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_c_lbl_stat.add_theme_font_override("font", _mc_font)
	vbox.add_child(_c_lbl_stat)
	_countdown_code()
	
func eraseDigit() -> void:
	_c_input = _c_input.erase(_c_input.length()-1)
	_update_code_display()
	
func _countdown_code() -> void:
	await get_tree().create_timer(2.5).timeout
	if not is_inside_tree() or _completed: return
	_c_showing = false
	_c_lbl_code.hide()
	_c_lbl_disp.show()
	_c_numpad.show()
	_update_code_display()

func _on_digit(d: int) -> void:
	if _c_showing or _completed or _c_input.length() >= 4: return
	_c_input.erase(_c_input.length()-1)
	_c_input += str(d)
	_update_code_display()
	if _c_input.length() == 4: _check_code()

func _update_code_display() -> void:
	_c_lbl_disp.text = _c_input.lpad(4, "_")

func _check_code() -> void:
	if _c_input == _c_code: _finish_repair()
	else:
		_c_input = ""
		_update_code_display()

# ─────────────────────────────────────────────────────────────────────────────
#  MINIJUEGO 3: SECUENCIA
# ─────────────────────────────────────────────────────────────────────────────
func _build_sequence() -> void:
	for _i in range(Q_LEN): _q_seq.append(randi() % 4)
	var _mc_font = load("res://scenes/Minecraft.ttf")
	_q_stat = Label.new()
	_q_stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_q_stat.add_theme_font_override("font", _mc_font)
	vbox.add_child(_q_stat)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(hbox)

	var colors := [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN]
	for i in range(4):
		var btn := Button.new()
		btn.text = "V-" + str(i+1)
		btn.custom_minimum_size = Vector2(60, 60)
		btn.add_theme_font_override("font", _mc_font)
		btn.set_meta("base_color", colors[i])
		btn.pressed.connect(_on_valve.bind(i))
		hbox.add_child(btn)
		_q_btns.append(btn)
	_show_sequence(false)

func _show_sequence(error) -> void:
	_q_player_turn = false
	_q_cur = 0
	if error == true:
		_q_stat.text = "ERROR"
		await get_tree().create_timer(1).timeout
	_q_stat.text = "Observa..."
	await get_tree().create_timer(0.5).timeout
	for idx in _q_seq:
		_q_btns[idx].modulate = Color(4.085, 0.306, 3.166, 1.0)
		await get_tree().create_timer(0.4).timeout
		_q_btns[idx].modulate = Color.WHITE
		await get_tree().create_timer(0.2).timeout
	_q_player_turn = true
	_q_stat.text = "Tu turno"

func _on_valve(idx: int) -> void:
	if not _q_player_turn or _completed: return
	if idx == _q_seq[_q_cur]:
		_q_cur += 1
		if _q_cur >= Q_LEN: _finish_repair()
	else: _show_sequence(true)

# ─────────────────────────────────────────────────────────────────────────────
#  MINIJUEGO 4: TETRIS — Falla MENOR
# ─────────────────────────────────────────────────────────────────────────────
func _build_tetris() -> void:
	# Reiniciar score y grid
	_t_score = 0
	_t_grid.clear()
	for y in range(T_ROWS):
		var row = []; row.resize(T_COLS); row.fill(0)
		_t_grid.append(row)

	# UI de Ayuda y Score
	var _mc_font = load("res://scenes/Minecraft.ttf")
	var help_lbl := Label.new()
	help_lbl.text = "FLECHAS: Mover | ARRIBA: Rotar\nObjetivo: %d pts" % T_GOAL_SCORE
	help_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_lbl.add_theme_font_size_override("font_size", 12)
	help_lbl.add_theme_font_override("font", _mc_font)
	vbox.add_child(help_lbl)

	_t_lbl_score = Label.new()
	_t_lbl_score.text = "SCORE: 0"
	_t_lbl_score.add_theme_color_override("font_color", FabricaUI.C_GOLD)
	_t_lbl_score.add_theme_font_override("font", _mc_font)
	_t_lbl_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_t_lbl_score)

	var center_box = CenterContainer.new()
	_t_grid_ui = Control.new()
	_t_grid_ui.custom_minimum_size = Vector2(T_COLS * T_CELL_SIZE, T_ROWS * T_CELL_SIZE)
	_t_grid_ui.draw.connect(_draw_tetris)
	center_box.add_child(_t_grid_ui)
	vbox.add_child(center_box)
	
	_t_spawn_piece()

func _t_spawn_piece() -> void:
	_t_current_piece = T_PIECES.pick_random().duplicate()
	_t_piece_pos = Vector2i(T_COLS / 2 - 1, 0)
	
	# Si al spawnear hay colisión, es Game Over
	if _t_check_collision(_t_piece_pos, _t_current_piece):
		_t_game_over()

func _t_game_over() -> void:
	# En lugar de reconstruir, cerramos la ventana por fallo crítico de reparación
	# Opcional: Podrías poner un mensaje de "Error de Sistema" antes de cerrar
	queue_free()

func _tick_tetris(delta: float) -> void:
	_t_tick_timer += delta
	
	# Inputs
	if Input.is_action_just_pressed("ui_left"): _t_move(Vector2i(-1, 0))
	if Input.is_action_just_pressed("ui_right"): _t_move(Vector2i(1, 0))
	if Input.is_action_just_pressed("ui_down"): _t_move(Vector2i(0, 1))
	if Input.is_action_just_pressed("ui_up"): _t_rotate() # Rotación con flecha arriba

	if _t_tick_timer >= T_TICK_SPEED:
		_t_tick_timer = 0
		if not _t_move(Vector2i(0, 1)):
			_t_lock_piece()
	
	_t_grid_ui.queue_redraw()

func _t_move(dir: Vector2i) -> bool:
	var new_pos = _t_piece_pos + dir
	if not _t_check_collision(new_pos, _t_current_piece):
		_t_piece_pos = new_pos
		return true
	return false

func _t_rotate() -> void:
	var rotated_piece = []
	for block in _t_current_piece:
		# Matriz de rotación 90 grados: (x, y) -> (-y, x)
		rotated_piece.append(Vector2i(-block.y, block.x))
	
	if not _t_check_collision(_t_piece_pos, rotated_piece):
		_t_current_piece = rotated_piece

func _t_check_collision(pos: Vector2i, piece: Array) -> bool:
	for block in piece:
		var grid_pos = pos + block
		if grid_pos.x < 0 or grid_pos.x >= T_COLS or grid_pos.y >= T_ROWS:
			return true
		if grid_pos.y >= 0 and _t_grid[grid_pos.y][grid_pos.x] == 1:
			return true
	return false

func _t_lock_piece() -> void:
	for block in _t_current_piece:
		var y = _t_piece_pos.y + block.y
		var x = _t_piece_pos.x + block.x
		if y >= 0: _t_grid[y][x] = 1
	_t_clear_lines()
	_t_spawn_piece()

func _t_clear_lines() -> void:
	var lines_cleared = 0
	for y in range(T_ROWS - 1, -1, -1):
		if not 0 in _t_grid[y]:
			_t_grid.remove_at(y)
			var new_row = []; new_row.resize(T_COLS); new_row.fill(0)
			_t_grid.insert(0, new_row)
			lines_cleared += 1
			y += 1 

	if lines_cleared > 0:
		_t_score += lines_cleared * 500
		_t_lbl_score.text = "SCORE: %d" % _t_score
		if _t_score >= T_GOAL_SCORE:
			_finish_repair()

func _draw_tetris() -> void:
	_t_grid_ui.draw_rect(Rect2(Vector2.ZERO, _t_grid_ui.custom_minimum_size), Color(0.08, 0.08, 0.08))
	# Dibujar bloques estáticos
	for y in range(T_ROWS):
		for x in range(T_COLS):
			if _t_grid[y][x] == 1:
				_t_grid_ui.draw_rect(Rect2(x*T_CELL_SIZE, y*T_CELL_SIZE, T_CELL_SIZE-1, T_CELL_SIZE-1), FabricaUI.C_CREAM)
	# Dibujar pieza activa
	for block in _t_current_piece:
		var draw_pos = (_t_piece_pos + block) * T_CELL_SIZE
		_t_grid_ui.draw_rect(Rect2(draw_pos.x, draw_pos.y, T_CELL_SIZE-1, T_CELL_SIZE-1), FabricaUI.C_GOLD)
# ── Finalizar ─────────────────────────────────────────────────────────────────
func _finish_repair() -> void:
	if _completed: return
	_completed = true
	GameManager.repair_module(module_id)
	await get_tree().create_timer(0.8).timeout
	if is_inside_tree(): queue_free()
