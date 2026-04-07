extends Control

@onready var lbl_title   : Label  = $VBox/LblTitle
@onready var lbl_score   : Label  = $VBox/LblScore
@onready var lbl_message : Label  = $VBox/LblMessage
@onready var btn_restart : Button = $VBox/BtnRestart
@onready var btn_menu    : Button = $VBox/BtnMenu

func _ready() -> void:
	lbl_title.text   = "CUOTA NO ALCANZADA"
	lbl_score.text   = "%d / %d chocolates" % [int(GameManager.chocolates), GameManager.GOAL]
	lbl_message.text = "Su puesto ha sido optimizado.\nReemplazado por IA efectivo inmediatamente."

	btn_restart.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Game.tscn"))
	btn_menu.pressed.connect(func():    get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
