@tool
extends Control

@export_range(0, 3) var pocet_hvezd: int = 0:
	set(hodnota):
		pocet_hvezd = clampi(hodnota, 0, 3)
		queue_redraw()

@export var velikost_hvezdy: float = 16.0:
	set(hodnota):
		velikost_hvezdy = hodnota
		_aktualizuj_min_velikost()
		queue_redraw()

@export var rozestup: float = 6.0:
	set(hodnota):
		rozestup = hodnota
		_aktualizuj_min_velikost()
		queue_redraw()

# Výraznější steampunk barvy
const BARVA_ZISKANA := Color(1.0, 0.88, 0.15)       # Jasná zářivá zlatá
const BARVA_ZISKANA_OKRAJ := Color(1.0, 0.98, 0.75) # Světlý zlatý odlesk na hraně
const BARVA_PRAZDNA := Color(0.12, 0.10, 0.08, 0.9) # Hluboký tmavý důlek
const BARVA_PRAZDNA_OKRAJ := Color(0.75, 0.62, 0.42)# Výrazný bronzový obrys

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aktualizuj_min_velikost()

func _aktualizuj_min_velikost() -> void:
	custom_minimum_size = Vector2(velikost_hvezdy * 3 + rozestup * 2, velikost_hvezdy)

func _draw() -> void:
	var polomer_vnejsi := velikost_hvezdy * 0.5
	var polomer_vnitrni := polomer_vnejsi * 0.45
	
	var celkova_sirka := velikost_hvezdy * 3 + rozestup * 2
	var start_x := (size.x - celkova_sirka) * 0.5 + polomer_vnejsi
	var stred_y := size.y * 0.5
	
	for i in range(3):
		var stred := Vector2(start_x + i * (velikost_hvezdy + rozestup), stred_y)
		var ziskana := i < pocet_hvezd
		var barva_vyplne := BARVA_ZISKANA if ziskana else BARVA_PRAZDNA
		var barva_okraje := BARVA_ZISKANA_OKRAJ if ziskana else BARVA_PRAZDNA_OKRAJ
		
		var body := _vypocitej_body_hvezdy(stred, polomer_vnejsi, polomer_vnitrni)
		draw_colored_polygon(body, barva_vyplne)
		
		var obrys := body.duplicate()
		obrys.append(body[0])
		draw_polyline(obrys, barva_okraje, maxf(1.8, velikost_hvezdy * 0.1), true)

func _vypocitej_body_hvezdy(stred: Vector2, r_vnejsi: float, r_vnitrni: float) -> PackedVector2Array:
	var body := PackedVector2Array()
	for j in range(10):
		var uhel := -PI / 2.0 + j * (PI / 5.0)
		var r := r_vnejsi if j % 2 == 0 else r_vnitrni
		body.append(stred + Vector2(cos(uhel), sin(uhel)) * r)
	return body
