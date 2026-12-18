extends Node

# Definice kapitol a jejich levelů (snadno sem dopíšeš další)
var kapitoly := [
	{
		"nazev": "Kapitola 1: 2πr",
		"levely": [
			"res://Level1.tscn",
			"res://Level2.tscn",
			"res://Level3.tscn",
			"res://Level4.tscn",
			"res://Level5.tscn",
			"res://Level6.tscn",
			"res://Level7.tscn",
		]
	},
	{
		"nazev": "Kapitola 2: πr²",
		"levely": [
			# Sem pak doplníš cesty k levelům druhé kapitoly
		]
	}
]

const SAVE_CESTA := "user://savegame.cfg"
var ziskane_hvezdy: Dictionary = {} # Klíč = bezpečný název scény, Hodnota = 1 až 3

func _ready() -> void:
	nacti_postup()

# Převede "res://Level1.tscn" na bezpečný klíč "res_Level1_tscn" bez dvojteček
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

func je_level_odemceny(index_kapitoly: int, index_levelu: int) -> bool:
	# První level první kapitoly je vždy odemčený
	if index_kapitoly == 0 and index_levelu == 0:
		return true
	# Ostatní levely v kapitole se odemknou po získání alespoň 1 hvězdy v předchozím levelu
	if index_levelu > 0:
		var predchozi_cesta: String = kapitoly[index_kapitoly]["levely"][index_levelu - 1]
		return ziskej_hvezdy_pro_level(predchozi_cesta) >= 1
	# První level další kapitoly se odemkne po dohrání posledního levelu předchozí kapitoly
	var predchozi_levely: Array = kapitoly[index_kapitoly - 1]["levely"]
	if predchozi_levely.size() > 0:
		return ziskej_hvezdy_pro_level(predchozi_levely.back()) >= 1
	return false
