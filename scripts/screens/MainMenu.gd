extends Control

@onready var btn_play  : Button = $Center/Panel/VBox/Buttons/BtnPlay
@onready var btn_quit  : Button = $Center/Panel/VBox/Buttons/BtnQuit
@onready var lbl_blink : Label  = $Center/Panel/VBox/LblBlink

var _blink_timer : float = 0.0

func _ready() -> void:
	FabricaUI.add_background(self)

	# Panel central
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

	lbl_blink.add_theme_color_override("font_color", FabricaUI.C_CARAMEL)

	FabricaUI.apply_button_primary(btn_play)
	FabricaUI.apply_button_secondary(btn_quit)

	btn_play.pressed.connect(_on_play)
	btn_quit.pressed.connect(_on_quit)

func _process(delta: float) -> void:
	_blink_timer += delta
	lbl_blink.visible = fmod(_blink_timer, 1.2) < 0.8

func _on_play() -> void:
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _on_quit() -> void:
	get_tree().quit()
