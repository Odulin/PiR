@tool
extends Node2D

@export var polomer: float = 100.0:
	set(value):
		polomer = value
		queue_redraw()

@export var rychlost_otaceni: float = 1.5
@export var barva_kovu: Color = Color(0.82, 0.62, 0.25) # Mosaz (můžeš měnit v Inspektoru např. na měď)

func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		rotation += rychlost_otaceni * delta

func _draw() -> void:
	var barva_tmava := barva_kovu.darkened(0.45)
	var barva_stred := barva_kovu.lightened(0.25)
	
	# 1. Výpočet počtu zubů podle obvodu (aby do sebe různě velká kola pasovala)
	var pocet_zubu := int(round((TAU * polomer) / 26.0))
	pocet_zubu = max(pocet_zubu, 8)
	var vyska_zubu := 9.0
	var vnejsi_r := polomer + vyska_zubu * 0.5
	var vnitrni_r := polomer - vyska_zubu * 0.5
	
	# 2. Vykreslení jednotlivých zubů po obvodu
	for i in range(pocet_zubu):
		var uhel := (TAU / pocet_zubu) * i
		var sirka_zubu_uhel := (TAU / pocet_zubu) * 0.42
		
		var p1 := Vector2.RIGHT.rotated(uhel - sirka_zubu_uhel * 0.5) * (vnitrni_r - 2.0)
		var p2 := Vector2.RIGHT.rotated(uhel - sirka_zubu_uhel * 0.35) * vnejsi_r
		var p3 := Vector2.RIGHT.rotated(uhel + sirka_zubu_uhel * 0.35) * vnejsi_r
		var p4 := Vector2.RIGHT.rotated(uhel + sirka_zubu_uhel * 0.5) * (vnitrni_r - 2.0)
		
		draw_colored_polygon(PackedVector2Array([p1, p2, p3, p4]), barva_kovu)
	
	# 3. Hlavní obruč kola
	draw_arc(Vector2.ZERO, vnitrni_r - 5.0, 0, TAU, 64, barva_kovu, 11.0)
	draw_arc(Vector2.ZERO, vnitrni_r - 11.0, 0, TAU, 64, barva_tmava, 2.5)
	
	# 4. Vnitřní paprsky (4 loukotě)
	for i in range(4):
		var uhel_paprsku := (PI / 2.0) * i
		draw_line(Vector2.ZERO, Vector2.RIGHT.rotated(uhel_paprsku) * (vnitrni_r - 8.0), barva_kovu, 6.0)
	
	# 5. Středové ložisko a nýt (prostor pro symbol)
	draw_circle(Vector2.ZERO, 24.0, barva_tmava)
	draw_arc(Vector2.ZERO, 24.0, 0, TAU, 32, barva_stred, 3.0)
