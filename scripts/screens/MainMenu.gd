extends Control

@onready var btn_play  : Button = $TileMapLayer/BtnPlay
@onready var btn_quit  : Button = $TileMapLayer/BtnQuit
@onready var lbl_blink : Label  = $Center/Panel/VBox/LblBlink
@onready var lbl_play : Label = $TileMapLayer/Label_Play
@onready var btn_rules : Button = $TileMapLayer/Label2/BtnRules
@onready var btn_back : Button = $Center/Panel/VBox/Btn_Back
@onready var main_screen : VBoxContainer = $Center/Panel/VBox

var _blink_timer : float = 0.0

func _ready() -> void:
	FabricaUI.add_background(self)
	main_screen.visible = false
	btn_play.disabled = true
	var panel := $Center/Panel as PanelContainer
	if panel:
		FabricaUI.apply_panel(panel)

	# Estilos de labels si existen
	for child in get_tree().get_nodes_in_group(""):
		pass

	var lbl_title := get_node_or_null("Center/Panel/VBox/LblTitle") as Label
	if lbl_title:
		lbl_title.add_theme_color_override("font_color", FabricaUI.C_GOLD)

	var lbl_sub := get_node_or_null("Center/Panel/VBox/LblSub") as Label
	if lbl_sub:
		lbl_sub.add_theme_color_override("font_color", FabricaUI.C_CREAM_MID)

	FabricaUI.apply_button_primary(btn_play)
	#FabricaUI.apply_button_secondary(btn_quit)

	print(btn_play)
	btn_play.pressed.connect(_on_play)
	btn_quit.pressed.connect(_on_quit)

#func _process(delta: float) -> void:
	#_blink_timer += delta
	#lbl_blink.visible = fmod(_blink_timer, 1.2) < 0.8

func _on_play() -> void:
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _on_quit() -> void:
	get_tree().quit()

func _on_label_play_mouse_exited() -> void:
	lbl_play.add_theme_color_override("OVER", Color(Color.GRAY))

func _on_label_play_mouse_entered() -> void:
		lbl_play.add_theme_color_override("OVER", Color(Color.WHITE))
	
func _on_btn_rules_pressed() -> void:
	main_screen.visible = true
	btn_play.disabled = false

func _on_btn_back_pressed() -> void:
	main_screen.visible = false
	
