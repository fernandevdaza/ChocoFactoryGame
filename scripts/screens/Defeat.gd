extends Control

@onready var lbl_title   : Label  = $VBox/LblTitle
@onready var lbl_score   : Label  = $VBox/LblScore
@onready var lbl_message : Label  = $VBox/LblMessage
@onready var btn_restart : Button = $VBox/BtnRestart
@onready var btn_menu    : Button = $VBox/BtnMenu

func _ready() -> void:
	FabricaUI.add_background(self)

	lbl_title.text   = "CUOTA NO ALCANZADA"
	lbl_title.add_theme_color_override("font_color", FabricaUI.C_DANGER)
	lbl_score.text   = "%d / %d chocolates" % [int(GameManager.chocolates), GameManager.GOAL]
	lbl_score.add_theme_color_override("font_color", FabricaUI.C_CREAM)
	lbl_message.text = "Su puesto ha sido optimizado.\nReemplazado por IA efectivo inmediatamente."
	lbl_message.add_theme_color_override("font_color", FabricaUI.C_CREAM_MID)

	FabricaUI.apply_button_primary(btn_restart)
	FabricaUI.apply_button_secondary(btn_menu)

	btn_restart.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Game.tscn"))
	btn_menu.pressed.connect(func():    get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
