extends Control

@onready var btn_play  : Button = $TileMapLayer/Label_Play/BtnPlay
@onready var btn_quit  : Button = $TileMapLayer/Label3/BtnQuit
@onready var btn_difficult : Button = $BtnDifficult
@onready var lbl_blink : Label  = $Center/Panel/VBox/LblBlink
@onready var lbl_play : Label = $TileMapLayer/Label_Play
@onready var btn_rules : Button = $TileMapLayer/Label2/BtnRules
@onready var btn_back : Button = $Center/Panel/VBox/Btn_Back
@onready var main_screen : VBoxContainer = $Center/Panel/VBox
@onready var dif_container : CenterContainer = $Dif_Container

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
	if (main_screen.visible == false):
		main_screen.visible = true
		btn_play.disabled = false
	else:
		main_screen.visible = false

func _on_btn_back_pressed() -> void:
	main_screen.visible = false

func _on_btn_difficult_pressed() -> void:
	if (dif_container.visible == false):
		dif_container.visible = true
	else:
		dif_container.visible = false

func _on_btn_easy_pressed() -> void:
	GameManager.GOAL = 200
	dif_container.visible = false

func _on_btn_inter_pressed() -> void:
	GameManager.GOAL = 250
	dif_container.visible = false

func _on_btn_hard_pressed() -> void:
	GameManager.GOAL = 275
	dif_container.visible = false

func _on_btn_insane_pressed() -> void:
	GameManager.GOAL = 325
	dif_container.visible = false
