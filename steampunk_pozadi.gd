extends Node2D

@export var barva_pozadi := Color(0.84, 0.78, 0.68)        # Teplý pergamen / zašlá slonovina
@export var barva_plechu_okraj := Color(0.74, 0.67, 0.56)  # Jemné rýsovací linky
@export var barva_nytu := Color(0.66, 0.58, 0.47)           # Dekorační body

var otacejici_se_kola: Array[Dictionary] = []

func _ready() -> void:
	# Statické pozadí (mřížka a nýty) se vykreslí jen JEDNOU při startu!
	queue_redraw()
	
	var definice_kol := [
		{ "pos": Vector2(180, 260), "r": 160.0, "zuby": 24, "rychlost": 0.12, "barva": Color(0.77, 0.70, 0.59) },
		{ "pos": Vector2(460, 420), "r": 210.0, "zuby": 32, "rychlost": -0.09, "barva": Color(0.79, 0.72, 0.61) },
		{ "pos": Vector2(140, 820), "r": 240.0, "zuby": 36, "rychlost": 0.07, "barva": Color(0.76, 0.69, 0.58) },
		{ "pos": Vector2(560, 980), "r": 140.0, "zuby": 20, "rychlost": -0.15, "barva": Color(0.78, 0.71, 0.60) },
		{ "pos": Vector2(-120, 540), "r": 190.0, "zuby": 28, "rychlost": -0.10, "barva": Color(0.77, 0.70, 0.59) },
		{ "pos": Vector2(820, 620), "r": 220.0, "zuby": 30, "rychlost": 0.08, "barva": Color(0.79, 0.72, 0.61) }
	]
	
	# Každé kolo vytvoříme jako vlastní uzel, který se vykreslí jen jednou a pak se jen otáčí přes GPU (.rotation)
	for d in definice_kol:
		var kolo_uzel := DekoracniKolo.new()
		kolo_uzel.position = d["pos"]
		kolo_uzel.polomer = d["r"]
		kolo_uzel.pocet_zubu = d["zuby"]
		kolo_uzel.barva = d["barva"]
		add_child(kolo_uzel)
		otacejici_se_kola.append({ "uzel": kolo_uzel, "rychlost": d["rychlost"] })

func _process(delta: float) -> void:
	# Pouze měníme úhel natočení uzlu (GPU transformace), žádné překreslování!
	for k in otacejici_se_kola:
		k["uzel"].rotation += k["rychlost"] * delta

func _draw() -> void:
	# Tento kód proběhne jen 1x za celý level!
	var plocha := Rect2(-2500, -2500, 6000, 6000)
	draw_rect(plocha, barva_pozadi, true)
	
	var krok := 400.0
	for x in range(-2400, 3600, int(krok)):
		draw_line(Vector2(x, -2500), Vector2(x, 3500), barva_plechu_okraj, 2.0)
	for y in range(-2400, 3600, int(krok)):
		draw_line(Vector2(-2500, y), Vector2(3500, y), barva_plechu_okraj, 2.0)
		
	for x in range(-2400, 3600, int(krok)):
		for y in range(-2400, 3600, int(krok)):
			draw_circle(Vector2(x + 16, y + 16), 3.0, barva_nytu)
			draw_circle(Vector2(x + krok - 16, y + 16), 3.0, barva_nytu)
			draw_circle(Vector2(x + 16, y + krok - 16), 3.0, barva_nytu)
			draw_circle(Vector2(x + krok - 16, y + krok - 16), 3.0, barva_nytu)

# Pomocná třída pro jedno dekorační kolo (vykreslí se také jen 1x při startu)
class DekoracniKolo extends Node2D:
	var polomer: float = 150.0
	var pocet_zubu: int = 24
	var barva: Color = Color.GRAY
	
	func _draw() -> void:
		var zub_vyska := 12.0
		var r_vnejsi := polomer + zub_vyska * 0.5
		var r_vnitrni := polomer - zub_vyska * 0.5
		var barva_obrysu := barva.darkened(0.08)
		
		for i in range(pocet_zubu):
			var a := i * (TAU / pocet_zubu)
			var p1 := Vector2(cos(a), sin(a)) * r_vnitrni
			var p2 := Vector2(cos(a), sin(a)) * r_vnejsi
			draw_line(p1, p2, barva, (TAU * polomer / pocet_zubu) * 0.45)
			
		draw_arc(Vector2.ZERO, polomer - 14.0, 0, TAU, 48, barva, 18.0, true)
		draw_arc(Vector2.ZERO, polomer - 6.0, 0, TAU, 48, barva_obrysu, 1.5, true)
		
		for i in range(5):
			var a := i * (TAU / 5.0)
			draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * (polomer - 14.0), barva, 12.0)
			
		draw_circle(Vector2.ZERO, polomer * 0.22, barva)
		draw_arc(Vector2.ZERO, polomer * 0.22, 0, TAU, 24, barva_obrysu, 1.5, true)
