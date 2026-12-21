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
@export var barva_zare: Color = Color(0.2, 0.9, 1.0):
	set(value):
		barva_zare = value
		_aktualizuj_zari()
		queue_redraw()

@export var ve_stredu: bool = false:
	set(value):
		ve_stredu = value
		aktualizuj_pozici()
		_aktualizuj_zari()
		queue_redraw()
@export var pocet_otacek: float = 1.0

var sebrano: bool = false
var postup_otacky: float = 0.0
var zare_uzel: Node2D
var cas_pulzu: float = 0.0
var pocatecni_uhel: float = -PI / 2.0

func _ready() -> void:
	if has_node("TextLabel"):
		$TextLabel.text = znak
	add_to_group("symboly")
	
	# Vytvoříme samostatný poduzel pro pulzující záři (vykreslí se jen 1x a animuje přes GPU scale)
	zare_uzel = ZareSymbolu.new()
	zare_uzel.show_behind_parent = true
	add_child(zare_uzel)
	_aktualizuj_zari()
	
	aktualizuj_pozici()
	queue_redraw()

func _aktualizuj_zari() -> void:
	if zare_uzel == null:
		return
	zare_uzel.polomer_zare = 20.0 if ve_stredu else 22.0
	zare_uzel.barva = Color(barva_zare.r, barva_zare.g, barva_zare.b, 0.25)
	zare_uzel.queue_redraw()

func _process(delta: float) -> void:
	if sebrano:
		return
		
	# Pulzování záře pouze přes GPU škálování (nulová zátěž CPU, bez queue_redraw)
	if not Engine.is_editor_hint() and zare_uzel != null:
		cas_pulzu += delta * 6.0
		var amplituda := 0.12 if ve_stredu else 0.15
		var pulz := 1.0 + sin(cas_pulzu) * amplituda
		zare_uzel.scale = Vector2(pulz, pulz)
		
	# Pozici aktualizujeme jen u obvodových symbolů (nebo v editoru při přesouvání)
	if not ve_stredu or Engine.is_editor_hint():
		aktualizuj_pozici()

func aktualizuj_pozici() -> void:
	if aktualni_kolo == null:
		return
	if ve_stredu:
		global_position = aktualni_kolo.global_position
	else:
		var celkovy_uhel: float = aktualni_kolo.rotation + deg_to_rad(uhel_na_kole_stupne)
		global_position = aktualni_kolo.global_position + Vector2.RIGHT.rotated(celkovy_uhel) * aktualni_kolo.polomer

func nastav_postup(novy_postup: float, startovni_uhel: float = -PI / 2.0) -> void:
	var orezany := clampf(novy_postup, 0.0, 1.0)
	if not is_equal_approx(postup_otacky, orezany) or not is_equal_approx(pocatecni_uhel, startovni_uhel):
		postup_otacky = orezany
		pocatecni_uhel = startovni_uhel
		queue_redraw()

func _draw() -> void:
	if sebrano:
		return
		
	if ve_stredu:
		draw_arc(Vector2.ZERO, 25.0, 0, TAU, 32, Color(0.1, 0.1, 0.1, 0.75), 4.0)
		if postup_otacky > 0.0:
			# Oblouk teď začíná přesně tam, kde hráč na kolo nastoupil, a běží ve směru otáčení kola
			var smer := 1.0 if (aktualni_kolo == null or aktualni_kolo.rychlost_otaceni >= 0.0) else -1.0
			var koncovy_uhel: float = pocatecni_uhel + (postup_otacky * TAU * smer)
			draw_arc(Vector2.ZERO, 25.0, pocatecni_uhel, koncovy_uhel, 32, Color.SPRING_GREEN, 5.0)

	else:
		# Statický obvodový kruh a obrys (vykreslí se jen jednou při startu)
		draw_circle(Vector2.ZERO, 17.0, Color(0.08, 0.06, 0.05, 0.85))
		draw_arc(Vector2.ZERO, 17.0, 0, TAU, 32, barva_zare, 2.5)

func seber() -> void:
	sebrano = true
	visible = false
	set_process(false) # Sebraný symbol už nemusí vůbec běžet v _process
	queue_redraw()

# Pomocná třída pro vnější pulzující záři symbolu
class ZareSymbolu extends Node2D:
	var polomer_zare: float = 22.0
	var barva: Color = Color(0.2, 0.9, 1.0, 0.25)
	
	func _draw() -> void:
		draw_circle(Vector2.ZERO, polomer_zare, barva)
