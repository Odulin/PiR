extends CanvasLayer

enum TypPocasi { DEST, MRAK_MLHA, DEST_A_MLHA }

@export var typ: TypPocasi = TypPocasi.MRAK_MLHA
@export_range(0.1, 1.5, 0.05) var intenzita: float = 0.7

@export_group("Nastavení deště")
@export_range(10, 250, 5) var pocet_kapek: int = 90
@export var rychlost_deste: float = 850.0
@export var sklon_deste: float = 0.22
@export var barva_deste: Color = Color(0.75, 0.85, 0.95, 0.55)
@export var barva_zavoje: Color = Color(0.12, 0.15, 0.20, 0.18)

@export_group("Nastavení mraků a páry")
@export_range(2, 25, 1) var pocet_mraku: int = 10
@export var rychlost_mraku: float = 45.0
@export var velikost_mraku: float = 140.0
@export var barva_mraku: Color = Color(0.82, 0.79, 0.74, 0.95)


var velikost_obrazovky := Vector2(720, 1280)

func _ready() -> void:
	# Celý efekt běží čistě v C++ částicovém enginu a na GPU – GDScript nepotřebuje _process()!
	set_process(false)
	velikost_obrazovky = get_viewport().get_visible_rect().size
	
	if typ == TypPocasi.DEST or typ == TypPocasi.DEST_A_MLHA:
		_vytvor_dest()
		
	if typ == TypPocasi.MRAK_MLHA or typ == TypPocasi.DEST_A_MLHA:
		_vytvor_mraky_gpu()

func _vytvor_dest() -> void:
	var zavoj := ColorRect.new()
	zavoj.size = velikost_obrazovky
	zavoj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := barva_zavoje
	col.a = clampf(col.a * intenzita, 0.0, 1.0)
	zavoj.color = col
	add_child(zavoj)
	
	var castice := CPUParticles2D.new()
	castice.amount = pocet_kapek
	castice.lifetime = (velikost_obrazovky.y + 100.0) / maxf(rychlost_deste, 100.0)
	castice.preprocess = 1.5
	
	castice.position = Vector2(velikost_obrazovky.x * 0.5, -20.0)
	castice.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	castice.emission_rect_extents = Vector2(velikost_obrazovky.x * 0.75, 10.0)
	
	castice.direction = Vector2(-sklon_deste, 1.0).normalized()
	castice.spread = 2.0
	castice.gravity = Vector2.ZERO
	castice.initial_velocity_min = rychlost_deste * 0.85
	castice.initial_velocity_max = rychlost_deste * 1.15
	castice.angle_min = -rad_to_deg(atan(sklon_deste))
	castice.angle_max = castice.angle_min
	
	var img := Image.create(2, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	castice.texture = ImageTexture.create_from_image(img)
	
	var kapka_col := barva_deste
	kapka_col.a = clampf(kapka_col.a * intenzita, 0.0, 1.0)
	castice.color = kapka_col
	add_child(castice)

func _vytvor_mraky_gpu() -> void:
	var velikost_tex := 64
	var stred := Vector2(velikost_tex * 0.5, velikost_tex * 0.5)
	var max_r := velikost_tex * 0.5
	
	var img := Image.create(velikost_tex, velikost_tex, false, Image.FORMAT_RGBA8)
	for y in range(velikost_tex):
		for x in range(velikost_tex):
			var dist := Vector2(x + 0.5, y + 0.5).distance_to(stred)
			# Syté jádro až do 45 % poloměru, poté plynulé rozmazání do ztracena
			var t := clampf(1.0 - maxf(0.0, (dist - max_r * 0.45) / (max_r * 0.55)), 0.0, 1.0)
			var alpha := t * t * (3.0 - 2.0 * t)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
			
	var tex := ImageTexture.create_from_image(img)
	
	var mraky := CPUParticles2D.new()
	mraky.amount = pocet_mraku
	mraky.texture = tex
	
	var vzdalenost_pruletu := velikost_obrazovky.x + velikost_mraku * 4.0
	mraky.lifetime = vzdalenost_pruletu / maxf(absf(rychlost_mraku), 10.0)
	mraky.preprocess = mraky.lifetime
	
	var smer_x := 1.0 if rychlost_mraku >= 0.0 else -1.0
	mraky.position = Vector2(-velikost_mraku * 1.5 if smer_x > 0 else velikost_obrazovky.x + velikost_mraku * 1.5, velikost_obrazovky.y * 0.5)
	mraky.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	mraky.emission_rect_extents = Vector2(40.0, velikost_obrazovky.y * 0.42)
	
	mraky.direction = Vector2(smer_x, 0.0)
	mraky.spread = 4.0
	mraky.gravity = Vector2.ZERO
	mraky.initial_velocity_min = absf(rychlost_mraku) * 0.75
	mraky.initial_velocity_max = absf(rychlost_mraku) * 1.25
	
	var zakladni_meritko := (velikost_mraku * 2.6) / float(velikost_tex)
	mraky.scale_amount_min = zakladni_meritko * 0.75
	mraky.scale_amount_max = zakladni_meritko * 1.35
	
	var mrak_col := barva_mraku
	mrak_col.a = clampf(mrak_col.a * intenzita, 0.0, 1.0)
	mraky.color = mrak_col
	
	add_child(mraky)
