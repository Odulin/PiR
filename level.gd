extends Node2D

@export_file("*.tscn") var dalsi_level: String = ""
@export var cas_3_hvezdy: float = 12.0 # Limit v sekundách pro 3 hvězdy
@export var cas_2_hvezdy: float = 22.0 # Limit v sekundách pro 2 hvězdy
@export var delka_kroku_odpoctu: float = 0.65 # Délka jedné číslice (3, 2, 1) v sekundách

@onready var hrac: Node2D = $Hrac
@onready var vzorec_label: RichTextLabel = $CanvasLayer/VzorecLabel
@onready var cas_label: Label = get_node_or_null("CanvasLayer/CasLabel")
@onready var panel_vyhra: Control = get_node_or_null("CanvasLayer/PanelVyhra")
@onready var kamera: Camera2D = get_node_or_null("Camera2D")

var seznam_symbolu: Array[Node2D] = []
var sebrano_pocet: int = 0
var hrac_mrtvy: bool = false
var level_dokoncen: bool = false
var probiha_odpocet: bool = true
var uplynuly_cas: float = 0.0

var btn_zpomalit: BaseButton
var btn_zrychlit: BaseButton

func _ready() -> void:
	if panel_vyhra != null:
		panel_vyhra.visible = false
		
	btn_zpomalit = find_child("BtnZpomalit") as BaseButton
	btn_zrychlit = find_child("BtnZrychlit") as BaseButton
		# Propojí všechna tlačítka pro restart levelu (jak v HUDu, tak v PanelVyhra)
	for nazev_tlacitka in ["BtnZnovu", "BtnZnovuHUD"]:
		var tlacitko := find_child(nazev_tlacitka) as BaseButton
		if tlacitko != null:
			tlacitko.pressed.connect(func(): get_tree().reload_current_scene())

	var btn_dalsi := find_child("BtnDalsi") as BaseButton
	
	if btn_zpomalit != null:
		btn_zpomalit.button_down.connect(_aktualizuj_rychlost)
		btn_zpomalit.button_up.connect(_aktualizuj_rychlost)
	if btn_zrychlit != null:
		btn_zrychlit.button_down.connect(_aktualizuj_rychlost)
		btn_zrychlit.button_up.connect(_aktualizuj_rychlost)
			
	if btn_dalsi != null:
		btn_dalsi.pressed.connect(_on_btn_dalsi_pressed)
		
	for nazev_tlacitka in ["BtnMenu", "BtnMenuHUD"]:
		var tlacitko := find_child(nazev_tlacitka) as BaseButton
		if tlacitko != null:
			tlacitko.pressed.connect(_on_btn_menu_pressed)
	
	hrac.hrac_zemrel.connect(_on_hrac_zemrel)
	hrac.symbol_sebran.connect(_on_symbol_sebran)
	hrac.kolo_zmeneno.connect(_on_hrac_kolo_zmeneno)
	
	if kamera != null:
		kamera.global_position = hrac.aktualni_kolo.global_position if hrac.aktualni_kolo != null else hrac.global_position
		kamera.reset_smoothing()
	
	for s in get_tree().get_nodes_in_group("symboly"):
		seznam_symbolu.append(s)
	seznam_symbolu.sort_custom(func(a, b): return a.poradi < b.poradi)
	
	aktualizuj_text_vzorce()
	if cas_label != null:
		cas_label.text = "0.0 s"
		
	# Spustíme úvodní odpočet 3... 2... 1
	_spust_odpocet()

func _spust_odpocet() -> void:
	probiha_odpocet = true
	hrac.set_process(false)
	_nastav_pohyb_nepratel(false)
	_nastav_pohyb_kol(false)
	
	# Vytvoříme centrovaný popisek pro odpočet přímo v CanvasLayer
	var odpocet_label := Label.new()
	odpocet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	odpocet_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	odpocet_label.set_anchors_preset(Control.PRESET_CENTER)
	odpocet_label.custom_minimum_size = Vector2(200, 200)
	odpocet_label.position = Vector2(-100, -100)
	odpocet_label.pivot_offset = Vector2(100, 100)
	odpocet_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	odpocet_label.add_theme_font_size_override("font_size", 110)
	odpocet_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.2))
	odpocet_label.add_theme_color_override("font_outline_color", Color(0.12, 0.09, 0.05))
	odpocet_label.add_theme_constant_override("outline_size", 12)
	
	$CanvasLayer.add_child(odpocet_label)
	
	for cislo in ["3", "2", "1"]:
		if not is_inside_tree():
			return
		odpocet_label.text = cislo
		odpocet_label.scale = Vector2(1.4, 1.4)
		odpocet_label.modulate.a = 1.0
		AudioManager.prehraj_klik()
		
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(odpocet_label, "scale", Vector2(0.85, 0.85), delka_kroku_odpoctu * 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(odpocet_label, "modulate:a", 0.25, delka_kroku_odpoctu * 0.9)
		await tween.finished
		
	if is_instance_valid(odpocet_label):
		odpocet_label.queue_free()
		
	probiha_odpocet = false
	hrac.set_process(true)
	_nastav_pohyb_nepratel(true)
	_nastav_pohyb_kol(true)
	_aktualizuj_rychlost()

func _nastav_pohyb_nepratel(aktivni: bool) -> void:
	for nepritel in get_tree().get_nodes_in_group("nepratele"):
		if is_instance_valid(nepritel):
			nepritel.set_process(aktivni)

func _nastav_pohyb_kol(aktivni: bool) -> void:
	var kola_kontejner := get_node_or_null("Kola")
	if kola_kontejner != null:
		for kolo in kola_kontejner.get_children():
			if is_instance_valid(kolo):
				kolo.set_process(aktivni)

func _aktualizuj_rychlost() -> void:
	if hrac == null:
		return
	var zpomaluje := (btn_zpomalit != null and btn_zpomalit.button_pressed) \
		or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
	var zrychluje := (btn_zrychlit != null and btn_zrychlit.button_pressed) \
		or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
		
	if zpomaluje and not zrychluje:
		hrac.modifikator_rychlosti = 0.25
	elif zrychluje and not zpomaluje:
		hrac.modifikator_rychlosti = 2.2
	else:
		hrac.modifikator_rychlosti = 1.0

func _process(delta: float) -> void:
	if not hrac_mrtvy and not level_dokoncen and not probiha_odpocet:
		uplynuly_cas += delta
		if cas_label != null:
			cas_label.text = "%.1f s" % uplynuly_cas

func _unhandled_input(event: InputEvent) -> void:
	if hrac_mrtvy or level_dokoncen or probiha_odpocet:
		return
		
	if event is InputEventScreenTouch and event.pressed:
		hrac.zkus_preskocit()
	elif event is InputEventKey and not event.echo:
		if event.pressed and (event.keycode == KEY_SPACE or event.keycode == KEY_UP or event.keycode == KEY_W):
			hrac.zkus_preskocit()
		elif event.keycode in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
			_aktualizuj_rychlost()

func _on_hrac_kolo_zmeneno(nove_kolo: Node2D) -> void:
	if kamera != null and nove_kolo != null:
		var tween := create_tween()
		tween.tween_property(kamera, "global_position", nove_kolo.global_position, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _on_symbol_sebran(poradi: int) -> void:
	sebrano_pocet = poradi
	aktualizuj_text_vzorce()
	
	if sebrano_pocet >= seznam_symbolu.size():
		dokonci_level()
	else:
		AudioManager.prehraj_symbol()

func dokonci_level() -> void:
	level_dokoncen = true
	hrac.set_process(false)
	AudioManager.prehraj_vyhru()
	
	var hvezdy: int = 1
	if uplynuly_cas <= cas_3_hvezdy:
		hvezdy = 3
	elif uplynuly_cas <= cas_2_hvezdy:
		hvezdy = 2
		
	GameData.uloz_hvezdy(scene_file_path, hvezdy)
	
	if panel_vyhra != null:
		var hvezdy_box := panel_vyhra.find_child("HvezdyBox")
		if hvezdy_box != null:
			hvezdy_box.pocet_hvezd = hvezdy
		panel_vyhra.find_child("VysledekCasLabel").text = "Čas: %.1f s" % uplynuly_cas
		panel_vyhra.visible = true
	else:
		await get_tree().create_timer(1.5).timeout
		_on_btn_dalsi_pressed()

func _on_btn_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://Main_menu.tscn")

func _on_btn_dalsi_pressed() -> void:
	if dalsi_level != "":
		get_tree().change_scene_to_file(dalsi_level)
	else:
		get_tree().change_scene_to_file("res://Main_menu.tscn")

func _on_hrac_zemrel() -> void:
	if hrac_mrtvy or level_dokoncen:
		return
	hrac_mrtvy = true
	AudioManager.prehraj_smrt()
	hrac.modulate = Color(1.0, 0.2, 0.2)
	hrac.set_process(false)
	await get_tree().create_timer(0.4).timeout
	get_tree().reload_current_scene()

func aktualizuj_text_vzorce() -> void:
	var bbcode := "[center]Cíl: "
	for i in range(seznam_symbolu.size()):
		var znak: String = seznam_symbolu[i].znak
		if i < sebrano_pocet:
			bbcode += "[color=spring_green]" + znak + "[/color]"
		elif i == sebrano_pocet:
			bbcode += "[color=yellow]" + znak + "[/color]"
		else:
			bbcode += "[color=gray]" + znak + "[/color]"
	bbcode += "[/center]"
	vzorec_label.text = bbcode
