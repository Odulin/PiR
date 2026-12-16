extends Node2D

signal hrac_zemrel
signal symbol_sebran(poradi: int)
signal kolo_zmeneno(nove_kolo: Node2D)


@export var aktualni_kolo: Node2D
@export var kola_kontejner: Node2D

var uhel_na_kole: float = 0.0
var modifikator_rychlosti: float = 1.0
var ocekavane_poradi: int = 1

func _ready() -> void:
	if aktualni_kolo != null:
		uhel_na_kole = (global_position - aktualni_kolo.global_position).angle()
	queue_redraw()

func _process(delta: float) -> void:
	if aktualni_kolo == null:
		return
		
	var zmena_uhlu: float = aktualni_kolo.rychlost_otaceni * modifikator_rychlosti * delta
	uhel_na_kole += zmena_uhlu
	global_position = aktualni_kolo.global_position + Vector2.RIGHT.rotated(uhel_na_kole) * aktualni_kolo.polomer
	
	zkontroluj_kolize()

func zkontroluj_kolize() -> void:
	# 1. Kontrola nepřátel
	for nepritel in get_tree().get_nodes_in_group("nepratele"):
		if global_position.distance_to(nepritel.global_position) < 16.0:
			hrac_zemrel.emit()
			return
			
	# 2. Okamžité sebrání symbolu na obvodu při průjezdu kolem něj
	for symbol in get_tree().get_nodes_in_group("symboly"):
		if not symbol.sebrano and global_position.distance_to(symbol.global_position) < 28.0:
			if symbol.poradi == ocekavane_poradi:
				symbol.seber()
				ocekavane_poradi += 1
				symbol_sebran.emit(symbol.poradi)

func zkus_preskocit() -> void:
	if aktualni_kolo == null or kola_kontejner == null:
		return
		
	for kolo in kola_kontejner.get_children():
		if kolo == aktualni_kolo:
			continue
		var vzdalenost: float = global_position.distance_to(kolo.global_position)
		if abs(vzdalenost - kolo.polomer) < 35.0:
			aktualni_kolo = kolo
			kolo_zmeneno.emit(aktualni_kolo)
			uhel_na_kole = (global_position - kolo.global_position).angle()
			break

func _draw() -> void:
	# Vnější záře
	draw_circle(Vector2.ZERO, 14.0, Color(0.2, 0.85, 1.0, 0.35))
	# Střední prstenec
	draw_circle(Vector2.ZERO, 9.0, Color(0.3, 0.9, 1.0))
	# Horké bílé jádro
	draw_circle(Vector2.ZERO, 4.5, Color.WHITE)
