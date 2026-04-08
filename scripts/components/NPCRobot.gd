extends Control

# --- Referencias a Nodos ---
@onready var lbl_name    : Label = $Panel/VBox/LblName
@onready var lbl_message : Label = $Panel/VBox/LblMessage
@onready var panel       : PanelContainer = $Panel

# --- Configuración de Animación ---
var _tween : Tween
const CHAR_TIME       := 0.03  # Segundos por cada carácter
const MESSAGE_INTERVAL := 8.0   # Tiempo entre mensajes automáticos
var _message_timer    : float = 0.0

# --- Diálogos de UNIDAD-7 ---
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

# --- Ciclo de Vida ---
func _ready() -> void:
	lbl_name.text = "UNIDAD-7  «Cacaito»"
	_say("Sistema de supervisión en línea. Bienvenido.")
	
	# Conexiones al GameManager (Asegúrate de que estas señales existan)
	GameManager.fault_occurred.connect(_on_fault)
	GameManager.boost_state_changed.connect(_on_boost)
	GameManager.module_repaired.connect(_on_repaired)

func _process(delta: float) -> void:
	if GameManager.game_state != GameManager.GameState.PLAYING:
		return
	
	_message_timer -= delta
	if _message_timer <= 0.0:
		_message_timer = MESSAGE_INTERVAL
		_say_contextual()

# --- Manejadores de Eventos ---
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

# --- Lógica de Mensajes ---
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
	# Carga de fuente
	lbl_message.add_theme_font_override("font", load("res://scenes/Minecraft.ttf"))
	
	# Reiniciar animación si hay una en curso
	if _tween:
		_tween.kill()
	
	lbl_message.text = text
	lbl_message.visible_ratio = 0.0
	
	# Crear animación de escritura
	_tween = create_tween()
	var duration = text.length() * CHAR_TIME
	
	_tween.tween_property(lbl_message, "visible_ratio", 1.0, duration)\
		.set_trans(Tween.TRANS_LINEAR)\
		.set_ease(Tween.EASE_IN_OUT)
		
