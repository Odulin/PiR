extends Node2D

@export_file("*.tscn") var dalsi_level: String = ""
@export var cas_3_hvezdy: float = 12.0 # Limit v sekundách pro 3 hvězdy
@export var cas_2_hvezdy: float = 22.0 # Limit v sekundách pro 2 hvězdy

@onready var hrac: Node2D = $Hrac
@onready var vzorec_label: RichTextLabel = $CanvasLayer/VzorecLabel
@onready var cas_label: Label = get_node_or_null("CanvasLayer/CasLabel")
@onready var panel_vyhra: Control = get_node_or_null("CanvasLayer/PanelVyhra")
@onready var kamera: Camera2D = get_node_or_null("Camera2D")

var seznam_symbolu: Array[Node2D] = []
var sebrano_pocet: int = 0
var hrac_mrtvy: bool = false
var level_dokoncen: bool = false
var uplynuly_cas: float = 0.0
var btn_zpomalit: BaseButton
var btn_zrychlit: BaseButton

func _ready() -> void:
	if panel_vyhra != null:
		panel_vyhra.visible = false
		
	btn_zpomalit = find_child("BtnZpomalit") as BaseButton
	btn_zrychlit = find_child("BtnZrychlit") as BaseButton
	
	if btn_zpomalit != null:
		btn_zpomalit.button_down.connect(_aktualizuj_rychlost)
		btn_zpomalit.button_up.connect(_aktualizuj_rychlost)
	if btn_zrychlit != null:
		btn_zrychlit.button_down.connect(_aktualizuj_rychlost)
		btn_zrychlit.button_up.connect(_aktualizuj_rychlost)
		
	var btn_znovu := find_child("BtnZnovu") as BaseButton
	var btn_dalsi := find_child("BtnDalsi") as BaseButton
	
	# Spolehlivé přepínání rychlosti i při rychlém přehmátnutí mezi tlačítky
	if btn_zpomalit != null and btn_zrychlit != null:
		var aktualizuj_rychlost := func() -> void:
			if btn_zpomalit.button_pressed and not btn_zrychlit.button_pressed:
				hrac.modifikator_rychlosti = 0.25
			elif btn_zrychlit.button_pressed and not btn_zpomalit.button_pressed:
				hrac.modifikator_rychlosti = 2.2
			else:
				hrac.modifikator_rychlosti = 1.0
				
		btn_zpomalit.button_down.connect(aktualizuj_rychlost)
		btn_zpomalit.button_up.connect(aktualizuj_rychlost)
		btn_zrychlit.button_down.connect(aktualizuj_rychlost)
		btn_zrychlit.button_up.connect(aktualizuj_rychlost)
	else:
		if btn_zpomalit != null:
			btn_zpomalit.button_down.connect(func(): hrac.modifikator_rychlosti = 0.25)
			btn_zpomalit.button_up.connect(func(): hrac.modifikator_rychlosti = 1.0)
		if btn_zrychlit != null:
			btn_zrychlit.button_down.connect(func(): hrac.modifikator_rychlosti = 2.2)
			btn_zrychlit.button_up.connect(func(): hrac.modifikator_rychlosti = 1.0)
			
	if btn_znovu != null:
		btn_znovu.pressed.connect(func(): get_tree().reload_current_scene())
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
	if not hrac_mrtvy and not level_dokoncen:
		uplynuly_cas += delta
		if cas_label != null:
			cas_label.text = "%.1f s" % uplynuly_cas

func _unhandled_input(event: InputEvent) -> void:
	if hrac_mrtvy or level_dokoncen:
		return
		
	# Dotyk na mobilu
	if event is InputEventScreenTouch and event.pressed:
		hrac.zkus_preskocit()
		
	# Ovládání na klávesnici při testování na PC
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
