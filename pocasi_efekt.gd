extends CanvasLayer

enum TypPocasi { DEST, MRAK_MLHA, DEST_A_MLHA }

@export var typ: TypPocasi = TypPocasi.MRAK_MLHA
@export_range(0.1, 1.5, 0.05) var intenzita: float = 0.7 # Celková neprůhlednost efektu

@export_group("Nastavení deště")
@export_range(10, 250, 5) var pocet_kapek: int = 90
@export var rychlost_deste: float = 850.0
@export var sklon_deste: float = 0.22 # Šikmý vítr (0 = svisle, 0.4 = prudký vítr)
@export var barva_deste: Color = Color(0.75, 0.85, 0.95, 0.55)
@export var barva_zavoje: Color = Color(0.12, 0.15, 0.20, 0.18) # Ztmavení při dešti

@export_group("Nastavení mraků a páry")
@export_range(2, 25, 1) var pocet_mraku: int = 10
@export var rychlost_mraku: float = 45.0
@export var velikost_mraku: float = 140.0
@export var barva_mraku: Color = Color(0.82, 0.79, 0.74, 0.65)

var platno: Node2D
var oblaka: Array[Dictionary] = []
var kapky: Array[Dictionary] = []
var velikost_obrazovky := Vector2(720, 1280)

func _ready() -> void:
	velikost_obrazovky = get_viewport().get_visible_rect().size
	
	platno = Node2D.new()
	platno.draw.connect(_on_platno_draw)
	add_child(platno)
	
	if typ == TypPocasi.MRAK_MLHA or typ == TypPocasi.DEST_A_MLHA:
		_inicializuj_oblaka()
		
	if typ == TypPocasi.DEST or typ == TypPocasi.DEST_A_MLHA:
		_inicializuj_dest()

func _inicializuj_oblaka() -> void:
	for i in range(pocet_mraku):
		oblaka.append({
			"pos": Vector2(randf_range(-200, velikost_obrazovky.x + 200), randf_range(80, velikost_obrazovky.y - 120)),
			"polomer": velikost_mraku * randf_range(0.7, 1.3),
			"rychlost": rychlost_mraku * randf_range(0.6, 1.4) * (1.0 if i % 2 == 0 else -0.85),
			"pruhlednost": randf_range(0.6, 1.0) * intenzita
		})

func _inicializuj_dest() -> void:
	for i in range(pocet_kapek):
		kapky.append({
			"pos": Vector2(randf_range(-150, velikost_obrazovky.x + 150), randf_range(0, velikost_obrazovky.y)),
			"delka": randf_range(18.0, 34.0),
			"rychlost": rychlost_deste * randf_range(0.8, 1.2)
		})

func _process(delta: float) -> void:
	for o in oblaka:
		o["pos"].x += o["rychlost"] * delta
		if o["rychlost"] > 0 and o["pos"].x > velikost_obrazovky.x + o["polomer"] + 50.0:
			o["pos"].x = -o["polomer"] - 50.0
		elif o["rychlost"] < 0 and o["pos"].x < -o["polomer"] - 50.0:
			o["pos"].x = velikost_obrazovky.x + o["polomer"] + 50.0
			
	for k in kapky:
		k["pos"].y += k["rychlost"] * delta
		k["pos"].x -= k["rychlost"] * sklon_deste * delta
		if k["pos"].y > velikost_obrazovky.y + 40.0:
			k["pos"].y = -40.0
			k["pos"].x = randf_range(-100, velikost_obrazovky.x + 200)
			
	platno.queue_redraw()

func _on_platno_draw() -> void:
	# 1. Šikmý déšť + celkový tón atmosféry
	if kapky.size() > 0:
		var zavoj := barva_zavoje
		zavoj.a *= intenzita
		platno.draw_rect(Rect2(Vector2.ZERO, velikost_obrazovky), zavoj, true)
		
		var kapka_col := barva_deste
		kapka_col.a = clampf(kapka_col.a * intenzita, 0.0, 1.0)
		for k in kapky:
			var start: Vector2 = k["pos"]
			var konec: Vector2 = start + Vector2(-k["delka"] * sklon_deste, k["delka"])
			platno.draw_line(start, konec, kapka_col, 1.8)
			
	# 2. Plující oblaka páry / mlhy
	for o in oblaka:
		var stred: Vector2 = o["pos"]
		var r: float = o["polomer"]
		var alpha: float = clampf(o["pruhlednost"], 0.0, 1.0)
		
		var barva_pary := Color(barva_mraku.r, barva_mraku.g, barva_mraku.b, barva_mraku.a * alpha * 0.65)
		var barva_jadro := Color(barva_mraku.r, barva_mraku.g, barva_mraku.b, barva_mraku.a * alpha)
		
		platno.draw_circle(stred, r, barva_pary)
		platno.draw_circle(stred + Vector2(-r * 0.55, r * 0.1), r * 0.72, barva_pary)
		platno.draw_circle(stred + Vector2(r * 0.55, r * 0.12), r * 0.68, barva_pary)
		platno.draw_circle(stred, r * 0.6, barva_jadro)
		platno.draw_circle(stred + Vector2(-r * 0.3, 0), r * 0.45, barva_jadro)
