extends Node2D

# Umožní vybrat scénu dalšího levelu přímo v Inspektoru
@export_file("*.tscn") var dalsi_level: String = ""

@onready var hrac: Node2D = $Hrac
@onready var btn_zpomalit: Button = $CanvasLayer/HBoxContainer/BtnZpomalit
@onready var btn_zrychlit: Button = $CanvasLayer/HBoxContainer/BtnZrychlit
@onready var vzorec_label: RichTextLabel = $CanvasLayer/VzorecLabel
@onready var kamera: Camera2D = get_node_or_null("Camera2D")


var seznam_symbolu: Array[Node2D] = []
var sebrano_pocet: int = 0

func _ready() -> void:
	# Ovládání rychlosti na kole
	btn_zpomalit.button_down.connect(func(): hrac.modifikator_rychlosti = 0.25)
	btn_zpomalit.button_up.connect(func(): hrac.modifikator_rychlosti = 1.0)
	btn_zrychlit.button_down.connect(func(): hrac.modifikator_rychlosti = 2.2)
	btn_zrychlit.button_up.connect(func(): hrac.modifikator_rychlosti = 1.0)
	
	# Volitelné tlačítko pro návrat do hlavního menu (pokud ve scéně existuje)
	if has_node("CanvasLayer/BtnMenu"):
		$CanvasLayer/BtnMenu.pressed.connect(func(): get_tree().change_scene_to_file("res://MainMenu.tscn"))
	
	# Propojení signálů výhry a prohry
	hrac.hrac_zemrel.connect(_on_hrac_zemrel)
	hrac.symbol_sebran.connect(_on_symbol_sebran)
	
	# Načteme všechny symboly z levelu a seřadíme je podle pořadí (1, 2, 3...)
	for s in get_tree().get_nodes_in_group("symboly"):
		seznam_symbolu.append(s)
	seznam_symbolu.sort_custom(func(a, b): return a.poradi < b.poradi)
	
	aktualizuj_text_vzorce()
		# Propojení signálu změny kola s kamerou
	hrac.kolo_zmeneno.connect(_on_hrac_kolo_zmeneno)
	
	#	# Propojení signálu změny kola s kamerou
	hrac.kolo_zmeneno.connect(_on_hrac_kolo_zmeneno)
	
	# Okamžité vycentrování kamery hned po načtení levelu
	if kamera != null:
		if hrac.aktualni_kolo != null:
			kamera.global_position = hrac.aktualni_kolo.global_position
		else:
			kamera.global_position = hrac.global_position
		kamera.reset_smoothing()



func _unhandled_input(event: InputEvent) -> void:
	# Klepnutí mimo tlačítka vyvolá přeskok na sousední kolo
	if event is InputEventScreenTouch and event.pressed:
		hrac.zkus_preskocit()

func _on_symbol_sebran(poradi: int) -> void:
	sebrano_pocet = poradi
	aktualizuj_text_vzorce()
	
	if sebrano_pocet >= seznam_symbolu.size():
		vzorec_label.text = "[center][color=spring_green]HOTOVO: " + ziskej_cely_text() + "[/color][/center]"
		await get_tree().create_timer(1.5).timeout
		
		# Přechod na další úroveň nebo zpět do menu
		if dalsi_level != "":
			get_tree().change_scene_to_file(dalsi_level)
		else:
			get_tree().change_scene_to_file("res://MainMenu.tscn")

func _on_hrac_zemrel() -> void:
	# Okamžitý restart aktuální úrovně při dotyku nepřítele
	get_tree().reload_current_scene()

func aktualizuj_text_vzorce() -> void:
	var bbcode := "[center]Cíl: "
	
	for i in range(seznam_symbolu.size()):
		var znak: String = seznam_symbolu[i].znak
		if i < sebrano_pocet:
			# Už sebraný znak (zelený)
			bbcode += "[color=spring_green]" + znak + "[/color]"
		elif i == sebrano_pocet:
			# Znak, který je právě teď na řadě (žlutý)
			bbcode += "[color=yellow]" + znak + "[/color]"
		else:
			# Znak, který přijde na řadu později (šedý)
			bbcode += "[color=gray]" + znak + "[/color]"
			
	bbcode += "[/center]"
	vzorec_label.text = bbcode

func ziskej_cely_text() -> String:
	var vysledek := ""
	for s in seznam_symbolu:
		vysledek += s.znak
	return vysledek
	
func _on_hrac_kolo_zmeneno(nove_kolo: Node2D) -> void:
	if kamera != null and nove_kolo != null:
		var tween := create_tween()
		# Plynulý přejezd na střed nového kola za 0.4 sekundy
		tween.tween_property(kamera, "global_position", nove_kolo.global_position, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
