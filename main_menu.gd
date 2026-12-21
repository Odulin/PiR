extends Control

@onready var kapitola_label: Label = find_child("KapitolaLabel")
@onready var levely_grid: GridContainer = find_child("LevelyGrid")
@onready var btn_predchozi: Button = find_child("BtnPredchoziKap")
@onready var btn_dalsi: Button = find_child("BtnDalsiKap")

const BTN_STYLE: StyleBox = preload("res://BtnStyle1.tres")
const BTN_STYLE2: StyleBox = preload("res://BtnStyle2.tres")
const HVEZDY_BOX_SCENA: PackedScene = preload("res://HvezdyBox.tscn")

var aktualni_kapitola: int = 0

func _ready() -> void:
	if btn_predchozi != null:
		btn_predchozi.pressed.connect(func(): zmen_kapitolu(-1))
	if btn_dalsi != null:
		btn_dalsi.pressed.connect(func(): zmen_kapitolu(1))
		
	vykresli_kapitolu()

func zmen_kapitolu(smer: int) -> void:
	aktualni_kapitola = clamp(aktualni_kapitola + smer, 0, GameData.kapitoly.size() - 1)
	vykresli_kapitolu()

func vykresli_kapitolu() -> void:
	var data_kapitoly: Dictionary = GameData.kapitoly[aktualni_kapitola]
	if kapitola_label != null:
		var nazev: String = data_kapitoly["nazev"]
		if aktualni_kapitola > 0:
			var potrebne: int = data_kapitoly.get("potrebne_hvezdy", 0)
			var nasbirane: int = GameData.ziskej_hvezdy_v_kapitole(aktualni_kapitola - 1)
			if nasbirane < potrebne:
				nazev += "\n(%d / %d hvězd)" % [nasbirane, potrebne]
		kapitola_label.text = nazev
		
	if levely_grid == null:
		return
		
	for child in levely_grid.get_children():
		child.queue_free()
		
	var levely: Array = data_kapitoly["levely"]
	for i in range(levely.size()):
		var cesta: String = levely[i]
		var odemceno: bool = GameData.je_level_odemceny(aktualni_kapitola, i)
		var hvezdy: int = GameData.ziskej_hvezdy_pro_level(cesta)
		
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(85, 85)
		btn.text = ""
		btn.add_theme_stylebox_override("normal", BTN_STYLE)
		btn.add_theme_stylebox_override("hover", BTN_STYLE)
		btn.add_theme_stylebox_override("pressed", BTN_STYLE2)
		btn.add_theme_stylebox_override("disabled", BTN_STYLE)
		
		# Společný kontejner pro dokonalé vycentrování obsahu tlačítka
		var vbox := VBoxContainer.new()
		vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 6)
		
		var lbl := Label.new()
		lbl.text = str(i + 1)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 24)
		vbox.add_child(lbl)
		
		if odemceno:
			btn.pressed.connect(func(): get_tree().change_scene_to_file(cesta))
			
			var hvezdy_box := HVEZDY_BOX_SCENA.instantiate()
			hvezdy_box.velikost_hvezdy = 17.0
			hvezdy_box.rozestup = 4.0
			hvezdy_box.pocet_hvezd = hvezdy
			hvezdy_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			vbox.add_child(hvezdy_box)
		else:
			btn.disabled = true
			lbl.modulate = Color(0.65, 0.6, 0.55)
			
			var zamek := IkonaZamku.new()
			zamek.custom_minimum_size = Vector2(20, 20)
			zamek.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			vbox.add_child(zamek)
			
		btn.add_child(vbox)
		levely_grid.add_child(btn)

# Procedurální vykreslení steampunkového visacího zámku
class IkonaZamku extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		
	func _draw() -> void:
		var barva_kovu := Color(0.72, 0.65, 0.55)
		var barva_telo := Color(0.55, 0.42, 0.25)
		var barva_dirka := Color(0.12, 0.10, 0.08)
		
		var cx := size.x * 0.5
		# Horní oblouk zámku (oko)
		draw_arc(Vector2(cx, 7.0), 5.0, PI, TAU, 16, barva_kovu, 2.2, true)
		draw_line(Vector2(cx - 5.0, 7.0), Vector2(cx - 5.0, 10.0), barva_kovu, 2.2)
		draw_line(Vector2(cx + 5.0, 7.0), Vector2(cx + 5.0, 10.0), barva_kovu, 2.2)
		
		# Tělo zámku
		var telo := Rect2(cx - 7.5, 9.5, 15.0, 10.5)
		draw_rect(telo, barva_telo, true)
		draw_rect(telo, barva_kovu, false, 1.5)
		
		# Klíčová dírka uprostřed
		draw_circle(Vector2(cx, 13.5), 1.6, barva_dirka)
		draw_line(Vector2(cx, 13.5), Vector2(cx, 17.0), barva_dirka, 1.6)
