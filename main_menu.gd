extends Control

@onready var btn_hrat: Button = $VBoxContainer/BtnHrat

func _ready() -> void:
	btn_hrat.pressed.connect(_on_btn_hrat_pressed)

func _on_btn_hrat_pressed() -> void:
	get_tree().change_scene_to_file("res://Level1.tscn")
