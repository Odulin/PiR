extends Node2D

@export var aktualni_kolo: Node2D
@export var startovni_uhel_stupne: float = 0.0
@export var rychlost_nasobic: float = -1.0
@export var polomer: float = 15.6 # Zvětšeno o 20 % (z 13.0)

var uhel: float = 0.0
var aura_uzel: Node2D
var cas_pulzu: float = 0.0

func _ready() -> void:
	z_index = 5 # Nepřítel se vykreslí nad symboly a koly, ale pod hráčem
	uhel = deg_to_rad(startovni_uhel_stupne)
	add_to_group("nepratele")
	
	# Vytvoříme samostatný poduzel pro pulzující vnější auru (vykreslí se jen 1x!)
	aura_uzel = AuraJiskry.new()
	aura_uzel.polomer_aury = polomer * 1.6
	aura_uzel.show_behind_parent = true
	add_child(aura_uzel)
	
	# Jádro jiskry vykreslíme také jen jednou při startu
	queue_redraw()

func _process(delta: float) -> void:
	# Pulzování pouze přes GPU škálování (nulová zátěž CPU, žádné queue_redraw)
	cas_pulzu += delta * 15.0
	var pulz: float = 1.0 + sin(cas_pulzu) * 0.25
	aura_uzel.scale = Vector2(pulz, pulz)
	
	if aktualni_kolo == null:
		return
	uhel += aktualni_kolo.rychlost_otaceni * rychlost_nasobic * delta
	global_position = aktualni_kolo.global_position + Vector2.RIGHT.rotated(uhel) * aktualni_kolo.polomer

func _draw() -> void:
	# Pevné jádro elektrické jiskry (vykreslí se jen jednou v _ready)
	draw_circle(Vector2.ZERO, polomer, Color(1.0, 0.35, 0.0))
	draw_circle(Vector2.ZERO, polomer * 0.5, Color(1.0, 0.9, 0.5))

# Pomocná třída pro vnější auru, kterou lze nezávisle škálovat
class AuraJiskry extends Node2D:
	var polomer_aury: float = 25.0
	
	func _draw() -> void:
		draw_circle(Vector2.ZERO, polomer_aury, Color(1.0, 0.25, 0.05, 0.4))
