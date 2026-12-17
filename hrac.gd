extends Node2D

signal hrac_zemrel
signal symbol_sebran(poradi: int)
signal kolo_zmeneno(nove_kolo: Node2D)

@export var aktualni_kolo: Node2D
@export var kola_kontejner: Node2D
@export var polomer: float = 16.8

var uhel_na_kole: float = 0.0
var modifikator_rychlosti: float = 1.0
var ocekavane_poradi: int = 1
var urazeny_uhel_na_kole: float = 0.0

# Uložené reference pro rychlý přístup bez prohledávání stromu každý snímek
var seznam_nepratel: Array[Node] = []
var seznam_symbolu: Array[Node] = []
var cas_pulzu: float = 0.0

func _ready() -> void:
	z_index = 10
	if aktualni_kolo != null:
		uhel_na_kole = (global_position - aktualni_kolo.global_position).angle()
		
	queue_redraw()
	# Počkáme na dokončení _ready() všech ostatních uzlů ve scéně (symbolů a nepřátel)
	_inicializuj_skupiny.call_deferred()

func _inicializuj_skupiny() -> void:
	seznam_nepratel = get_tree().get_nodes_in_group("nepratele")
	seznam_symbolu = get_tree().get_nodes_in_group("symboly")
	aktualizuj_viditelnost_symbolu()


func _process(delta: float) -> void:
	# Lehké GPU pulzování plazmové kuličky (nulová zátěž CPU)
	cas_pulzu += delta * 6.0
	var pulz := 1.0 + sin(cas_pulzu) * 0.04
	scale = Vector2(pulz, pulz)
	
	if aktualni_kolo == null:
		return
		
	var zmena_uhlu: float = aktualni_kolo.rychlost_otaceni * modifikator_rychlosti * delta
	uhel_na_kole += zmena_uhlu
	global_position = aktualni_kolo.global_position + Vector2.RIGHT.rotated(uhel_na_kole) * aktualni_kolo.polomer
	
	zkontroluj_kolize(abs(zmena_uhlu))

func zkontroluj_kolize(prirustek_uhlu: float) -> void:
	# 1. Kontrola nepřátel (optimalizováno přes distance_squared_to bez odmocniny)
	for nepritel in seznam_nepratel:
		if not is_instance_valid(nepritel):
			continue
		var polomer_nepritele: float = nepritel.polomer if "polomer" in nepritel else 15.6
		var min_vzdalenost: float = polomer + polomer_nepritele
		if global_position.distance_squared_to(nepritel.global_position) < (min_vzdalenost * min_vzdalenost):
			hrac_zemrel.emit()
			return
			
	# 2. Kontrola symbolů (řešíme jen ten, který je zrovna na řadě)
	var dosah_symbolu_sq: float = (polomer + 18.0) * (polomer + 18.0)
	for symbol in seznam_symbolu:
		if not is_instance_valid(symbol) or symbol.sebrano:
			continue
		if symbol.poradi != ocekavane_poradi:
			continue
			
		if symbol.ve_stredu:
			if symbol.aktualni_kolo == aktualni_kolo:
				urazeny_uhel_na_kole += prirustek_uhlu
				var cilovy_uhel: float = TAU * max(symbol.pocet_otacek, 0.1)
				symbol.nastav_postup(urazeny_uhel_na_kole / cilovy_uhel)
				
				if urazeny_uhel_na_kole >= cilovy_uhel:
					symbol.seber()
					ocekavane_poradi += 1
					urazeny_uhel_na_kole = 0.0
					aktualizuj_viditelnost_symbolu()
					symbol_sebran.emit(symbol.poradi)
		else:
			if global_position.distance_squared_to(symbol.global_position) < dosah_symbolu_sq:
				symbol.seber()
				ocekavane_poradi += 1
				urazeny_uhel_na_kole = 0.0
				aktualizuj_viditelnost_symbolu()
				symbol_sebran.emit(symbol.poradi)

func aktualizuj_viditelnost_symbolu() -> void:
	for symbol in seznam_symbolu:
		if is_instance_valid(symbol) and not symbol.sebrano:
			symbol.modulate.a = 1.0 if symbol.poradi == ocekavane_poradi else 0.45

func zkus_preskocit() -> void:
	if aktualni_kolo == null or kola_kontejner == null:
		return
		
	for kolo in kola_kontejner.get_children():
		if kolo == aktualni_kolo:
			continue
		var vzdalenost: float = global_position.distance_to(kolo.global_position)
		if abs(vzdalenost - kolo.polomer) < 35.0:
			resetuj_postup_symbolu()
			urazeny_uhel_na_kole = 0.0
			
			aktualni_kolo = kolo
			uhel_na_kole = (global_position - kolo.global_position).angle()
			AudioManager.prehraj_preskok()
			kolo_zmeneno.emit(aktualni_kolo)
			break

func resetuj_postup_symbolu() -> void:
	for symbol in seznam_symbolu:
		if is_instance_valid(symbol) and not symbol.sebrano and symbol.ve_stredu:
			symbol.nastav_postup(0.0)

func _draw() -> void:
	draw_circle(Vector2.ZERO, polomer * 1.5, Color(0.2, 0.85, 1.0, 0.35))
	draw_circle(Vector2.ZERO, polomer, Color(0.3, 0.9, 1.0))
	draw_circle(Vector2.ZERO, polomer * 0.5, Color.WHITE)
