extends Node2D

@export var aktualni_kolo: Node2D
@export var startovni_uhel_stupne: float = 0.0
@export var rychlost_nasobic: float = -1.0
@export var polomer: float = 15.6 # Zvětšeno o 20 % (z 13.0)

var uhel: float = 0.0

func _ready() -> void:
	z_index = 5 # Nepřítel se vykreslí nad symboly a koly, ale pod hráčem
	uhel = deg_to_rad(startovni_uhel_stupne)
	add_to_group("nepratele")

func _process(delta: float) -> void:
	if aktualni_kolo == null:
		return
	uhel += aktualni_kolo.rychlost_otaceni * rychlost_nasobic * delta
	global_position = aktualni_kolo.global_position + Vector2.RIGHT.rotated(uhel) * aktualni_kolo.polomer
	queue_redraw()

func _draw() -> void:
	# Pulzující velikost podle času
	var pulz: float = 1.0 + sin(Time.get_ticks_msec() * 0.015) * 0.25
	draw_circle(Vector2.ZERO, polomer * 1.6 * pulz, Color(1.0, 0.25, 0.05, 0.4))
	draw_circle(Vector2.ZERO, polomer, Color(1.0, 0.35, 0.0))
	draw_circle(Vector2.ZERO, polomer * 0.5, Color(1.0, 0.9, 0.5))
