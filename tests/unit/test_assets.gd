extends GutTest

const REQUIRED := [
	"res://assets/tiles/terreno_tileset.tres",
	"res://assets/tiles/relevo_tileset.tres",
	"res://assets/tiles/relevo.png",
	"res://assets/tiles/bordas_tileset.tres",
	"res://assets/sprites/soldados/jogador.png",
	"res://assets/sprites/soldados/inimigo.png",
	"res://assets/sprites/objetos/radar.png",
	"res://assets/sprites/objetos/bunker.png",
	"res://assets/sprites/objetos/ninho.png",
	"res://assets/sprites/objetos/torre.png",
	"res://assets/sprites/objetos/mina.png",
	"res://assets/sprites/objetos/arbusto.png",
	"res://assets/sprites/objetos/capsula.png",
	"res://assets/sprites/objetos/paraquedas.png",
	"res://assets/sprites/objetos/helicoptero.png",
	"res://assets/sprites/objetos/arame.png",
	"res://assets/sprites/objetos/placa.png",
	"res://assets/sprites/objetos/alvo.png",
	"res://assets/sprites/objetos/projeteis.png",
	"res://assets/sprites/objetos/aviao.png",
	"res://assets/sprites/objetos/palmeira.png",
	"res://assets/sprites/objetos/tenda.png",
	"res://assets/sprites/objetos/pasta.png",
	"res://assets/sprites/objetos/cela.png",
	"res://assets/sprites/objetos/tanque.png",
	"res://assets/sprites/objetos/jipe.png",
	"res://assets/sprites/soldados/prisioneiro.png",
	"res://assets/sprites/particulas/fumaca.png",
	"res://assets/sprites/particulas/fogo.png",
	"res://assets/sprites/particulas/faisca.png",
	"res://assets/sfx/tiro.wav",
	"res://assets/sfx/explosao.ogg",
	"res://assets/sfx/faca.ogg",
	"res://assets/sfx/passos.ogg",
	"res://assets/sfx/alarme.wav",
	"res://assets/sfx/helicoptero.wav",
	"res://assets/sfx/aviao.wav",
	"res://assets/sfx/pegar.ogg",
	"res://assets/sfx/ferido.ogg",
	"res://assets/sfx/clique.ogg",
	"res://assets/sfx/tique.ogg",
	"res://assets/music/menu.wav",
	"res://assets/music/missao_tensa.wav",
	"res://assets/music/missao_alarme.wav",
	"res://assets/fonts/pixel.ttf",
]


func test_required_assets_exist():
	for p in REQUIRED:
		assert_true(ResourceLoader.exists(p), p)


func test_soldier_sheet_size():
	for who in ["jogador", "inimigo"]:
		var t: Texture2D = load("res://assets/sprites/soldados/%s.png" % who)
		assert_eq(t.get_width(), 16 * 5 * 4, who)
		assert_eq(t.get_height(), 24 * 6, who)


func test_soldier_feet_at_origin():
	var a := SoldierAnim.new()
	a.setup("res://assets/sprites/soldados/jogador.png")
	assert_eq(a.offset, Vector2(0, -12))
	var tex: AtlasTexture = a.sprite_frames.get_frame_texture(&"idle_2", 0)
	assert_eq(tex.region.size, Vector2(16, 24))
	a.free()


func test_tileset_has_collision_on_rock():
	var ts: TileSet = load("res://assets/tiles/terreno_tileset.tres")
	assert_eq(ts.tile_size, Vector2i(16, 16))
	var src: TileSetAtlasSource = ts.get_source(0)
	var rock := src.get_tile_data(Terreno.ROCHA, 0)
	assert_gt(rock.get_collision_polygons_count(0), 0)
	var sand := src.get_tile_data(Terreno.AREIA, 0)
	assert_eq(sand.get_collision_polygons_count(0), 0)


func test_music_loops():
	var m: AudioStreamWAV = load("res://assets/music/missao_tensa.wav")
	assert_eq(m.loop_mode, AudioStreamWAV.LOOP_FORWARD)


func test_plane_art_and_loop():
	var t: Texture2D = load("res://assets/sprites/objetos/aviao.png")
	assert_eq(t.get_size(), Vector2(64, 64))
	var s: AudioStreamWAV = load("res://assets/sfx/aviao.wav")
	assert_eq(s.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_almost_eq(s.get_length(), 2.0, 0.01)
