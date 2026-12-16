extends Node2D

signal hrac_zemrel
signal symbol_sebran(poradi: int)
signal kolo_zmeneno(nove_kolo: Node2D)

@export var aktualni_kolo: Node2D
@export var kola_kontejner: Node2D
@export var polomer: float = 16.8 # Zvětšeno o 20 % (z 14.0)

var uhel_na_kole: float = 0.0
var modifikator_rychlosti: float = 1.0
var ocekavane_poradi: int = 1

func _ready() -> void:
	z_index = 10 # Hráč se vykreslí vždy navrchu nad symboly i koly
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
	# 1. Kontrola nepřátel (přesný součet poloměrů hráče a nepřítele)
	for nepritel in get_tree().get_nodes_in_group("nepratele"):
		var polomer_nepritele: float = nepritel.polomer if "polomer" in nepritel else 15.6
		if global_position.distance_to(nepritel.global_position) < (polomer + polomer_nepritele):
			hrac_zemrel.emit()
			return
			
	# 2. Okamžité sebrání symbolu na obvodu při průjezdu kolem něj
	for symbol in get_tree().get_nodes_in_group("symboly"):
		if not symbol.sebrano and global_position.distance_to(symbol.global_position) < (polomer + 18.0):
			if symbol.poradi == ocekavane_poradi:
				symbol.seber()
				ocekavane_poradi += 1
				symbol_sebran.emit(symbol.poradi)
				
	# 3. Zvýrazní pouze symbol, který je zrovna na řadě, ostatní lehce ztlumí
	for symbol in get_tree().get_nodes_in_group("symboly"):
		if not symbol.sebrano:
			symbol.modulate.a = 1.0 if symbol.poradi == ocekavane_poradi else 0.45

func zkus_preskocit() -> void:
	if aktualni_kolo == null or kola_kontejner == null:
		return
		
	for kolo in kola_kontejner.get_children():
		if kolo == aktualni_kolo:
			continue
		var vzdalenost: float = global_position.distance_to(kolo.global_position)
		if abs(vzdalenost - kolo.polomer) < 35.0:
			aktualni_kolo = kolo
			uhel_na_kole = (global_position - kolo.global_position).angle()
			kolo_zmeneno.emit(aktualni_kolo)
			break

func _draw() -> void:
	# Vnější záře
	draw_circle(Vector2.ZERO, polomer * 1.5, Color(0.2, 0.85, 1.0, 0.35))
	# Střední prstenec
	draw_circle(Vector2.ZERO, polomer, Color(0.3, 0.9, 1.0))
	# Horké bílé jádro
	draw_circle(Vector2.ZERO, polomer * 0.5, Color.WHITE)
