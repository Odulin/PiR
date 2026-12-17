extends Node

var hudba_pozadi := AudioStreamPlayer.new()
var sfx_preskok := AudioStreamPlayer.new()
var sfx_symbol := AudioStreamPlayer.new()
var sfx_smrt := AudioStreamPlayer.new()
var sfx_vyhra := AudioStreamPlayer.new()
var sfx_klik := AudioStreamPlayer.new()

func _ready() -> void:
	# Umožní přehrávat zvuky kliknutí i při případném pozastavení hry
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	for p in [hudba_pozadi, sfx_preskok, sfx_symbol, sfx_smrt, sfx_vyhra, sfx_klik]:
		add_child(p)
		
	# Až později seženeš zvuky, jen sem doplníš cesty a odkomentuješ:
	# hudba_pozadi.stream = preload("res://zvuky/hudba.ogg")
	# sfx_preskok.stream = preload("res://zvuky/preskok.ogg")
	# sfx_symbol.stream = preload("res://zvuky/symbol.ogg")
	# sfx_smrt.stream = preload("res://zvuky/smrt.ogg")
	# sfx_vyhra.stream = preload("res://zvuky/vyhra.ogg")
	# sfx_klik.stream = preload("res://zvuky/klik.ogg")
	
	if hudba_pozadi.stream != null:
		hudba_pozadi.play()
		
	# Automatické ozvučení všech tlačítek (včetně dynamicky generovaných v Main_menu)
	get_tree().node_added.connect(_on_uzel_pridan)
	_pripoj_tlacitka_ve_stromu(get_tree().root)

func _on_uzel_pridan(uzel: Node) -> void:
	if uzel is BaseButton:
		if not uzel.pressed.is_connected(prehraj_klik):
			uzel.pressed.connect(prehraj_klik)

func _pripoj_tlacitka_ve_stromu(koren: Node) -> void:
	for potomok in koren.get_children():
		_on_uzel_pridan(potomok)
		_pripoj_tlacitka_ve_stromu(potomok)

func prehraj_klik() -> void:
	if sfx_klik.stream != null:
		sfx_klik.pitch_scale = randf_range(0.96, 1.04)
		sfx_klik.play()

func prehraj_preskok() -> void:
	if sfx_preskok.stream != null:
		sfx_preskok.pitch_scale = randf_range(0.95, 1.05)
		sfx_preskok.play()

func prehraj_symbol() -> void:
	if sfx_symbol.stream != null:
		sfx_symbol.play()

func prehraj_smrt() -> void:
	if sfx_smrt.stream != null:
		sfx_smrt.play()

func prehraj_vyhru() -> void:
	if sfx_vyhra.stream != null:
		sfx_vyhra.play()
