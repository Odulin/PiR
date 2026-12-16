extends Node2D

@export var aktualni_kolo: Node2D
@export var startovni_uhel_stupne: float = 0.0
@export var rychlost_nasobic: float = -1.0 # -1.0 = jede proti směru otáčení kola

var uhel: float = 0.0

func _ready() -> void:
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
	var pulz := 1.0 + sin(Time.get_ticks_msec() * 0.015) * 0.25
	draw_circle(Vector2.ZERO, 13.0 * pulz, Color(1.0, 0.25, 0.05, 0.4))
	draw_circle(Vector2.ZERO, 8.0, Color(1.0, 0.35, 0.0))
	draw_circle(Vector2.ZERO, 4.0, Color(1.0, 0.9, 0.5))
