extends GutTest

## md5 (hex dos pixels) das linhas aprovadas antes do Ártico: não podem mudar.
const HASH_TERRENO_ANTIGO := "29852077b294cf1a37c01f203ef656da"
const HASH_RELEVO_ANTIGO := "7e34fdda2642a5c139e3a38e4160a2ba"
## md5 das 3 linhas do terreno aprovadas antes da Floresta (deserto, grama, Ártico).
const HASH_TERRENO_3_LINHAS := "1dccb206ccebc5f99bac5fae03078f50"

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
	"res://assets/sprites/soldados/cientista.png",
	"res://assets/sprites/objetos/pinheiro.png",
	"res://assets/sprites/objetos/pegada.png",
	"res://assets/sprites/objetos/estacao.png",
	"res://assets/sprites/objetos/aviao_pista.png",
	"res://assets/sprites/objetos/gerador.png",
	"res://assets/sfx/obturador.wav",
	"res://assets/sprites/objetos/tronco.png",
	"res://assets/sprites/objetos/copa.png",
	"res://assets/sprites/objetos/casa.png",
	"res://assets/sprites/objetos/ponte_partida.png",
	"res://assets/sprites/objetos/tanque_combustivel.png",
	"res://assets/sprites/soldados/civil_a.png",
	"res://assets/sprites/soldados/civil_b.png",
	"res://assets/sprites/soldados/piloto.png",
	"res://assets/sfx/bracada.wav",
	"res://assets/sfx/grito.wav",
	"res://assets/sprites/ui/titulo_fundo.png",
	"res://assets/sprites/ui/aviao_perfil.png",
	"res://assets/sprites/ui/paraquedista_perfil.png",
	"res://assets/sprites/ui/mochila.png",
	"res://assets/sprites/ui/itens_carga.png",
	"res://assets/sprites/ui/postos.png",
	"res://assets/sprites/ui/medalhas.png",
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


## Tela de título: fundo do tamanho da tela; avião de perfil e paraquedista (2 quadros) com transparência.
func test_title_art_sizes():
	var bg := (load("res://assets/sprites/ui/titulo_fundo.png") as Texture2D).get_image()
	assert_eq(bg.get_size(), Vector2i(640, 360))
	assert_eq(bg.get_pixel(0, 0).a, 1.0, "fundo opaco")
	var av := (load("res://assets/sprites/ui/aviao_perfil.png") as Texture2D).get_image()
	assert_eq(av.get_size(), Vector2i(96, 32))
	assert_eq(av.get_pixel(0, 0).a, 0.0)
	var pq := (load("res://assets/sprites/ui/paraquedista_perfil.png") as Texture2D).get_image()
	assert_eq(pq.get_size(), Vector2i(64, 48))
	assert_eq(pq.get_pixel(0, 0).a, 0.0)


## Mochila aberta (288×76) e os 5 ícones da carga em células de 40×16.
func test_backpack_art_sizes():
	var m := (load("res://assets/sprites/ui/mochila.png") as Texture2D).get_image()
	assert_eq(m.get_size(), Vector2i(288, 76))
	var it := (load("res://assets/sprites/ui/itens_carga.png") as Texture2D).get_image()
	assert_eq(it.get_size(), Vector2i(200, 16))


## Insígnias dos 10 postos (24×24 cada) e as medalhas (32×40 cada), na ordem de MEDAL_ORDER.
func test_rank_and_medal_art_sizes():
	var r := (load("res://assets/sprites/ui/postos.png") as Texture2D).get_image()
	assert_eq(r.get_size(), Vector2i(24 * Progression.RANKS.size(), 24))
	var m := (load("res://assets/sprites/ui/medalhas.png") as Texture2D).get_image()
	assert_eq(m.get_size(), Vector2i(32 * Progression.MEDAL_ORDER.size(), 40))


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


func _img(path: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(path))


func test_linhas_antigas_do_terreno_intactas():
	var im := _img("res://assets/tiles/terreno.png")
	assert_eq(im.get_height(), 16 * Terreno.ROWS)
	assert_eq(im.get_region(Rect2i(0, 0, 128, 48)).get_data().hex_encode().md5_text(), HASH_TERRENO_3_LINHAS)
	assert_eq(im.get_region(Rect2i(0, 0, 128, 32)).get_data().hex_encode().md5_text(), HASH_TERRENO_ANTIGO)


func test_linhas_antigas_do_relevo_intactas():
	var im := _img("res://assets/tiles/relevo.png")
	assert_eq(im.get_height(), Terreno.RELEVO_TILE.y * Terreno.RELEVO.size())
	var antigo := Rect2i(0, 0, Terreno.RELEVO_TILE.x * 16, Terreno.RELEVO_TILE.y * 4)
	assert_eq(im.get_region(antigo).get_data().hex_encode().md5_text(), HASH_RELEVO_ANTIGO)


func test_tileset_tem_tiles_de_neve():
	var src: TileSetAtlasSource = (load("res://assets/tiles/terreno_tileset.tres") as TileSet).get_source(0)
	for t in [Terreno.NEVE, Terreno.NEVE2, Terreno.NEVE_PISADA, Terreno.GELO, Terreno.ROCHA_NEVE]:
		assert_true(src.has_tile(t), str(t))
	assert_gt(src.get_tile_data(Terreno.ROCHA_NEVE, 0).get_collision_polygons_count(0), 0)
	assert_gt(src.get_tile_data(Terreno.ROCHA_NEVE, 0).get_collision_polygons_count(1), 0)
	assert_eq(src.get_tile_data(Terreno.GELO, 0).get_collision_polygons_count(0), 0)
	var rel: TileSetAtlasSource = (load("res://assets/tiles/relevo_tileset.tres") as TileSet).get_source(0)
	assert_true(rel.has_tile(Terreno.relief_atlas(Terreno.ROCHA_NEVE, 15)))


func test_alvos_do_artico_tem_dois_quadros():
	assert_eq(_img("res://assets/sprites/objetos/gerador.png").get_size(), Vector2i(64, 40))
	# avião em escala com o soldado (24 px de altura): ~76 px de envergadura
	assert_eq(_img("res://assets/sprites/objetos/aviao_pista.png").get_size(), Vector2i(320, 128))


func test_cientista_tem_folha_de_soldado():
	var im := _img("res://assets/sprites/soldados/cientista.png")
	assert_eq(im.get_size(), Vector2i(16 * 5 * 4, 24 * 6))


func test_rio_solido_so_na_camada_agua():
	var ts: TileSet = load("res://assets/tiles/terreno_tileset.tres")
	assert_eq(ts.get_physics_layer_collision_layer(2), 32)
	var src := ts.get_source(0) as TileSetAtlasSource
	for t in [Terreno.MATA, Terreno.MATA2, Terreno.RIO, Terreno.VAU, Terreno.PONTE]:
		assert_true(src.has_tile(t), str(t))
	assert_eq(src.get_tile_data(Terreno.RIO, 0).get_collision_polygons_count(2), 1)
	assert_eq(src.get_tile_data(Terreno.RIO, 0).get_collision_polygons_count(0), 0)
	assert_eq(src.get_tile_data(Terreno.VAU, 0).get_collision_polygons_count(2), 0)
	assert_eq(src.get_tile_data(Terreno.AGUA, 0).get_collision_polygons_count(2), 0)


func test_arte_da_floresta_tamanhos():
	assert_eq(_img("res://assets/sprites/objetos/tanque_combustivel.png").get_size(), Vector2i(64, 40))
	assert_eq(_img("res://assets/sprites/objetos/casa.png").get_size(), Vector2i(192, 64))
	assert_eq(_img("res://assets/sprites/objetos/copa.png").get_size(), Vector2i(256, 64))
	assert_eq(_img("res://assets/sprites/objetos/tronco.png").get_size(), Vector2i(16, 24))
	assert_eq(_img("res://assets/sprites/objetos/ponte_partida.png").get_size(), Vector2i(16, 16))
	for n in ["civil_a", "civil_b", "piloto"]:
		assert_eq(_img("res://assets/sprites/soldados/%s.png" % n).get_size(), Vector2i(16 * 5 * 4, 24 * 6))


func test_tanque_combustivel_e_alvo():
	assert_true(ObjectiveTarget.TEXTURES.has(&"tanque_combustivel"))
