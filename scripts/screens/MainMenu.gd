extends Control

@onready var btn_play  : Button = $Center/Panel/VBox/Buttons/BtnPlay
@onready var btn_quit  : Button = $Center/Panel/VBox/Buttons/BtnQuit
@onready var lbl_blink : Label  = $Center/Panel/VBox/LblBlink

var _blink_timer : float = 0.0

func _ready() -> void:
	btn_play.pressed.connect(_on_play)
	btn_quit.pressed.connect(_on_quit)

func _process(delta: float) -> void:
	_blink_timer += delta
	lbl_blink.visible = fmod(_blink_timer, 1.2) < 0.8

func _on_play() -> void:
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _on_quit() -> void:
	get_tree().quit()
