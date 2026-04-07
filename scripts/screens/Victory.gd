extends Control

@onready var lbl_title    : Label  = $VBox/LblTitle
@onready var lbl_score    : Label  = $VBox/LblScore
@onready var lbl_ranking  : Label  = $VBox/LblRanking
@onready var lbl_message  : Label  = $VBox/LblMessage
@onready var btn_restart  : Button = $VBox/BtnRestart
@onready var btn_menu     : Button = $VBox/BtnMenu

func _ready() -> void:
	var choco   := int(GameManager.chocolates)
	var ranking := _get_ranking(choco)

	lbl_title.text   = "CUOTA CUMPLIDA"
	lbl_score.text   = "%d chocolates producidos" % choco
	lbl_ranking.text = ranking
	lbl_message.text = "Empleado biológico aún rentable."

	btn_restart.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Game.tscn"))
	btn_menu.pressed.connect(func():    get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))

func _get_ranking(choco: int) -> String:
	if   choco >= 800: return "Rango: CACAO SUPREMO"
	elif choco >= 650: return "Rango: ORO"
	elif choco >= 550: return "Rango: PLATA"
	else:              return "Rango: BRONCE"
