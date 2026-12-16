@tool
extends Node2D

@export var poradi: int = 1
@export var znak: String = "π":
	set(value):
		znak = value
		if has_node("TextLabel"):
			$TextLabel.text = znak

@export var aktualni_kolo: Node2D
@export var uhel_na_kole_stupne: float = 0.0
@export var barva_zare: Color = Color(0.2, 0.9, 1.0) # Tyrkysová záře

var sebrano: bool = false

func _ready() -> void:
	$TextLabel.text = znak
	add_to_group("symboly")
	aktualizuj_pozici()
	queue_redraw()

func _process(_delta: float) -> void:
	aktualizuj_pozici()
	if not sebrano:
		queue_redraw() # Plynulé pulzování záře

func aktualizuj_pozici() -> void:
	if aktualni_kolo != null:
		# Symbol sedí na obvodu kola a otáčí se spolu s ním
		var celkovy_uhel: float = aktualni_kolo.rotation + deg_to_rad(uhel_na_kole_stupne)
		global_position = aktualni_kolo.global_position + Vector2.RIGHT.rotated(celkovy_uhel) * aktualni_kolo.polomer

func _draw() -> void:
	if sebrano:
		return
		
	# 1. Tmavé podkladové kolečko, aby písmeno nezanikalo přes zuby kola
	draw_circle(Vector2.ZERO, 17.0, Color(0.08, 0.06, 0.05, 0.85))
	
	# 2. Jemná pulzující záře kolem symbolu
	var pulz := 1.0 + sin(Time.get_ticks_msec() * 0.006) * 0.15
	draw_circle(Vector2.ZERO, 22.0 * pulz, Color(barva_zare.r, barva_zare.g, barva_zare.b, 0.25))
	draw_arc(Vector2.ZERO, 17.0, 0, TAU, 32, barva_zare, 2.5)

func seber() -> void:
	sebrano = true
	visible = false
	queue_redraw()
