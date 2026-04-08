extends Control

@onready var lbl_title   : Label  = $VBox/LblTitle
@onready var lbl_score   : Label  = $VBox/LblScore
@onready var lbl_ranking : Label  = $VBox/LblRanking
@onready var lbl_message : Label  = $VBox/LblMessage
@onready var btn_restart : Button = $VBox/BtnRestart
@onready var btn_menu    : Button = $VBox/BtnMenu

func _ready() -> void:
	FabricaUI.add_background(self)

	var choco   := int(GameManager.chocolates)
	var ranking := _get_ranking(choco)

	lbl_title.text   = "CUOTA CUMPLIDA"
	lbl_title.add_theme_color_override("font_color", FabricaUI.C_GOLD)
	lbl_score.text   = "%d chocolates producidos" % choco
	lbl_score.add_theme_color_override("font_color", FabricaUI.C_CREAM)
	lbl_ranking.text = ranking[0]
	lbl_ranking.add_theme_color_override("font_color", FabricaUI.C_CARAMEL)
	lbl_message.text = ranking[1]
	lbl_message.add_theme_color_override("font_color", FabricaUI.C_CREAM_MID)

	FabricaUI.apply_button_primary(btn_restart)
	FabricaUI.apply_button_secondary(btn_menu)

	btn_restart.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Game.tscn"))
	btn_menu.pressed.connect(func():    get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))

func _get_ranking(choco: int) -> Array:
	if   choco >= 360:
		return ["Rango: CACAO SUPREMO", "Rendimiento excepcional. Incluso yo estoy impresionado."]
	elif choco >= 310:
		return ["Rango: ORO", "Por encima de las expectativas. Bien hecho."]
	elif choco >= 270:
		return ["Rango: PLATA", "Cuota superada con margen. Aceptable."]
	else:
		return ["Rango: BRONCE", "Cuota alcanzada por poco. Empleado biológico aún rentable."]
