@tool
extends Node2D

signal hrac_zemrel
signal symbol_sebran(poradi: int)
signal kolo_zmeneno(nove_kolo: Node2D)

@export var aktualni_kolo: Node2D:
	set(value):
		aktualni_kolo = value
		if Engine.is_editor_hint():
			_aktualizuj_startovni_pozici()

@export_range(-360.0, 360.0, 1.0) var startovni_uhel_stupne: float = 0.0:
	set(value):
		startovni_uhel_stupne = value
		if Engine.is_editor_hint():
			_aktualizuj_startovni_pozici()

@export var kola_kontejner: Node2D
@export var polomer: float = 16.8
@export var tolerance_preskoku: float = 20.0
@export_range(0.5, 1.0) var tolerance_otacky: float = 0.85

var uhel_na_kole: float = 0.0
var uhel_nastupu_na_kolo: float = 0.0
var modifikator_rychlosti: float = 1.0
var ocekavane_poradi: int = 1
var urazeny_uhel_na_kole: float = 0.0

var seznam_nepratel: Array[Node] = []
var seznam_symbolu: Array[Node] = []
var cas_pulzu: float = 0.0

var kolo_v_dosahu: Node2D = null
var indikator_skoku: Node2D

func _ready() -> void:
	z_index = 10
	# Startovní pozici a úhel nastavíme jen jednou na začátku levelu
	_aktualizuj_startovni_pozici()
	uhel_nastupu_na_kolo = uhel_na_kole
	queue_redraw()
	
	if Engine.is_editor_hint():
		return
		
	indikator_skoku = IndikatorSkoku.new()
	indikator_skoku.polomer_prstence = polomer + 8.0
	indikator_skoku.visible = false
	add_child(indikator_skoku)
	
	_inicializuj_skupiny.call_deferred()

func _aktualizuj_startovni_pozici() -> void:
	uhel_na_kole = deg_to_rad(startovni_uhel_stupne)
	if aktualni_kolo != null:
		global_position = aktualni_kolo.global_position + Vector2.RIGHT.rotated(uhel_na_kole) * aktualni_kolo.polomer

func _inicializuj_skupiny() -> void:
	seznam_nepratel = get_tree().get_nodes_in_group("nepratele")
	seznam_symbolu = get_tree().get_nodes_in_group("symboly")
	aktualizuj_viditelnost_symbolu()

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_aktualizuj_startovni_pozici()
		return
		
	cas_pulzu += delta * 6.0
	var pulz := 1.0 + sin(cas_pulzu) * 0.04
	scale = Vector2(pulz, pulz)
	
	if aktualni_kolo == null:
		return
		
	var zmena_uhlu: float = aktualni_kolo.rychlost_otaceni * modifikator_rychlosti * delta
	uhel_na_kole += zmena_uhlu
	global_position = aktualni_kolo.global_position + Vector2.RIGHT.rotated(uhel_na_kole) * aktualni_kolo.polomer
	
	kolo_v_dosahu = najdi_kolo_v_dosahu()
	if indikator_skoku != null:
		indikator_skoku.visible = (kolo_v_dosahu != null)
		if indikator_skoku.visible:
			indikator_skoku.rotation += delta * 4.0
	
	zkontroluj_kolize(abs(zmena_uhlu))

func najdi_kolo_v_dosahu() -> Node2D:
	if aktualni_kolo == null or kola_kontejner == null:
		return null
		
	var nejlepsi_kolo: Node2D = null
	var nejmensi_rozdil: float = tolerance_preskoku
	
	for kolo in kola_kontejner.get_children():
		if kolo == aktualni_kolo or not ("polomer" in kolo):
			continue
		var vzdalenost: float = global_position.distance_to(kolo.global_position)
		var rozdil: float = abs(vzdalenost - kolo.polomer)
		if rozdil < nejmensi_rozdil:
			nejmensi_rozdil = rozdil
			nejlepsi_kolo = kolo
			
	return nejlepsi_kolo

func zkus_preskocit() -> void:
	if kolo_v_dosahu == null:
		kolo_v_dosahu = najdi_kolo_v_dosahu()
		
	if kolo_v_dosahu != null:
		resetuj_postup_symbolu()
		urazeny_uhel_na_kole = 0.0
		
		aktualni_kolo = kolo_v_dosahu
		kolo_v_dosahu = null
		if indikator_skoku != null:
			indikator_skoku.visible = false
			
		# Při přeskoku se úhel spočítá přirozeně z místa, kde kulička na nové kolo naskočila
		uhel_na_kole = (global_position - aktualni_kolo.global_position).angle()
		uhel_nastupu_na_kolo = uhel_na_kole
		AudioManager.prehraj_preskok()
		kolo_zmeneno.emit(aktualni_kolo)

func zkontroluj_kolize(prirustek_uhlu: float) -> void:
	for nepritel in seznam_nepratel:
		if not is_instance_valid(nepritel):
			continue
		var polomer_nepritele: float = nepritel.polomer if "polomer" in nepritel else 15.6
		var min_vzdalenost: float = polomer + polomer_nepritele
		if global_position.distance_squared_to(nepritel.global_position) < (min_vzdalenost * min_vzdalenost):
			hrac_zemrel.emit()
			return
			
	var dosah_symbolu_sq: float = (polomer + 18.0) * (polomer + 18.0)
	for symbol in seznam_symbolu:
		if not is_instance_valid(symbol) or symbol.sebrano:
			continue
		if symbol.poradi != ocekavane_poradi:
			continue
			
		if symbol.ve_stredu:
			if symbol.aktualni_kolo == aktualni_kolo:
				if is_zero_approx(urazeny_uhel_na_kole):
					uhel_nastupu_na_kolo = uhel_na_kole
					
				urazeny_uhel_na_kole += prirustek_uhlu
				var cilovy_uhel: float = TAU * max(symbol.pocet_otacek, 0.1) * tolerance_otacky
				symbol.nastav_postup(urazeny_uhel_na_kole / cilovy_uhel, uhel_nastupu_na_kolo)
				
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

func resetuj_postup_symbolu() -> void:
	for symbol in seznam_symbolu:
		if is_instance_valid(symbol) and not symbol.sebrano and symbol.ve_stredu:
			symbol.nastav_postup(0.0)

func _draw() -> void:
	draw_circle(Vector2.ZERO, polomer * 1.5, Color(0.2, 0.85, 1.0, 0.35))
	draw_circle(Vector2.ZERO, polomer, Color(0.3, 0.9, 1.0))
	draw_circle(Vector2.ZERO, polomer * 0.5, Color.WHITE)

class IndikatorSkoku extends Node2D:
	var polomer_prstence: float = 25.0
	
	func _draw() -> void:
		var barva := Color(0.2, 1.0, 0.55, 0.95)
		var pocet_oblouku := 4
		var delka_oblouku := (TAU / pocet_oblouku) * 0.55
		
		for i in range(pocet_oblouku):
			var start := i * (TAU / pocet_oblouku)
			draw_arc(Vector2.ZERO, polomer_prstence, start, start + delka_oblouku, 12, barva, 3.0, true)
