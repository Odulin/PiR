@tool
extends Node2D

@export var aktualni_kolo: Node2D:
	set(value):
		aktualni_kolo = value
		_aktualizuj_startovni_pozici()

@export_range(-360.0, 360.0, 1.0) var startovni_uhel_stupne: float = 0.0:
	set(value):
		startovni_uhel_stupne = value
		_aktualizuj_startovni_pozici()

@export var rychlost_nasobic: float = -1.0
@export var polomer: float = 15.6

var uhel: float = 0.0
var aura_uzel: Node2D
var cas_pulzu: float = 0.0

func _ready() -> void:
	z_index = 5
	_aktualizuj_startovni_pozici()
	queue_redraw()
	
	if Engine.is_editor_hint():
		return
		
	add_to_group("nepratele")
	
	aura_uzel = AuraJiskry.new()
	aura_uzel.polomer_aury = polomer * 1.6
	aura_uzel.show_behind_parent = true
	add_child(aura_uzel)

func _aktualizuj_startovni_pozici() -> void:
	uhel = deg_to_rad(startovni_uhel_stupne)
	if aktualni_kolo != null:
		global_position = aktualni_kolo.global_position + Vector2.RIGHT.rotated(uhel) * aktualni_kolo.polomer

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_aktualizuj_startovni_pozici()
		return
		
	cas_pulzu += delta * 15.0
	var pulz: float = 1.0 + sin(cas_pulzu) * 0.25
	if aura_uzel != null:
		aura_uzel.scale = Vector2(pulz, pulz)
	
	if aktualni_kolo == null:
		return
	uhel += aktualni_kolo.rychlost_otaceni * rychlost_nasobic * delta
	global_position = aktualni_kolo.global_position + Vector2.RIGHT.rotated(uhel) * aktualni_kolo.polomer

func _draw() -> void:
	draw_circle(Vector2.ZERO, polomer, Color(1.0, 0.35, 0.0))
	draw_circle(Vector2.ZERO, polomer * 0.5, Color(1.0, 0.9, 0.5))

class AuraJiskry extends Node2D:
	var polomer_aury: float = 25.0
	
	func _draw() -> void:
		draw_circle(Vector2.ZERO, polomer_aury, Color(1.0, 0.25, 0.05, 0.4))
