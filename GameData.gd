extends Node

# Definice kapitol, jejich levelů a počtu hvězd nutných k odemčení z předchozí kapitoly
var kapitoly := [
	{
		"nazev": "Kapitola 1: 2πr",
		"potrebne_hvezdy": 0,
		"levely": [
			"res://Level1.tscn",
			"res://Level2.tscn",
			"res://Level3.tscn",
			"res://Level4.tscn",
			"res://Level5.tscn",
			"res://Level6.tscn",
			"res://Level7.tscn",
			"res://Level8.tscn",
			"res://Level9.tscn",
			"res://Level10.tscn",
		]
	},
	{
		"nazev": "Kapitola 2: πr²",
		"potrebne_hvezdy": 20, # Hráč musí mít v Kapitole 1 alespoň 20 z 30 hvězd
		"levely": [
			"res://Level2_1.tscn",
			"res://Level2_2.tscn",
			"res://Level2_3.tscn",
			"res://Level2_4.tscn",
			"res://Level2_5.tscn",
			# Sem pak doplníš cesty k levelům druhé kapitoly
		]
	}
]

const SAVE_CESTA := "user://savegame.cfg"
var ziskane_hvezdy: Dictionary = {} # Klíč = bezpečný název scény, Hodnota = 1 až 3

func _ready() -> void:
	nacti_postup()

func _bezpecny_klic(cesta_levelu: String) -> String:
	return cesta_levelu.replace("://", "_").replace("/", "_").replace(".", "_")

func uloz_hvezdy(cesta_levelu: String, pocet_hvezd: int) -> void:
	if cesta_levelu == "":
		push_error("GameData: Cesta levelu je prázdná, nelze uložit.")
		return
		
	var klic := _bezpecny_klic(cesta_levelu)
	var aktualni_maximum: int = ziskane_hvezdy.get(klic, 0)
	
	if pocet_hvezd > aktualni_maximum:
		ziskane_hvezdy[klic] = pocet_hvezd
		var cfg := ConfigFile.new()
		for k in ziskane_hvezdy.keys():
			cfg.set_value("progress", k, ziskane_hvezdy[k])
		
		var chyba := cfg.save(SAVE_CESTA)
		if chyba != OK:
			push_error("GameData: Selhal zápis do souboru! Kód chyby: " + str(chyba))

func nacti_postup() -> void:
	var cfg := ConfigFile.new()
	var chyba := cfg.load(SAVE_CESTA)
	if chyba == OK and cfg.has_section("progress"):
		for k in cfg.get_section_keys("progress"):
			ziskane_hvezdy[k] = cfg.get_value("progress", k, 0)
	elif chyba != OK and chyba != ERR_FILE_NOT_FOUND:
		push_error("GameData: Chyba při čtení souboru! Kód chyby: " + str(chyba))

func ziskej_hvezdy_pro_level(cesta_levelu: String) -> int:
	var klic := _bezpecny_klic(cesta_levelu)
	return ziskane_hvezdy.get(klic, 0)

# Spočítá, kolik hvězd hráč celkem nasbíral v celé kapitole
func ziskej_hvezdy_v_kapitole(index_kapitoly: int) -> int:
	if index_kapitoly < 0 or index_kapitoly >= kapitoly.size():
		return 0
	var soucet: int = 0
	for cesta in kapitoly[index_kapitoly]["levely"]:
		soucet += ziskej_hvezdy_pro_level(cesta)
	return soucet

func je_level_odemceny(index_kapitoly: int, index_levelu: int) -> bool:
	# 1. Kontrola, zda je odemčená samotná kapitola (podle počtu hvězd v předchozí kapitole)
	if index_kapitoly > 0:
		var pozadovane: int = kapitoly[index_kapitoly].get("potrebne_hvezdy", 0)
		var nasbirane_v_predchozi: int = ziskej_hvezdy_v_kapitole(index_kapitoly - 1)
		if nasbirane_v_predchozi < pozadovane:
			return false
			
	# 2. První level v odemčené kapitole je rovnou přístupný
	if index_levelu == 0:
		return true
		
	# 3. Další levely v rámci stejné kapitoly se odemknou po získání alespoň 1 hvězdy v předchozím levelu
	var predchozi_cesta: String = kapitoly[index_kapitoly]["levely"][index_levelu - 1]
	return ziskej_hvezdy_pro_level(predchozi_cesta) >= 1
