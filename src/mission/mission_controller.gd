class_name MissionController
extends Node2D
## Raiz de cada fase. Monta a fase (_build_level), cria jogador, câmera, HUD, pausa e música,
## e decide o fim da missão com MissionOutcome.resolve.

signal ended(result: int)

const PLAYER_SCENE := preload("res://src/actors/player/player.tscn")
const ENEMY_SCENE := preload("res://src/actors/enemy/soldier_enemy.tscn")
const NEST_SCENE := preload("res://src/actors/enemy/mg_nest.tscn")
const BUNKER_SCENE := preload("res://src/actors/enemy/bunker.tscn")
const MINE_SCENE := preload("res://src/actors/hazards/mine.tscn")
const WIRE_SCENE := preload("res://src/actors/hazards/barbed_wire.tscn")
const BUSH_SCENE := preload("res://src/actors/bush.tscn")
const TILESET := preload("res://assets/tiles/terreno_tileset.tres")
const RELEVO_TILESET := preload("res://assets/tiles/relevo_tileset.tres")
const BORDAS_TILESET := preload("res://assets/tiles/bordas_tileset.tres")
const END_DELAY_S := 2.0
const MUSIC_DB := -6.0
const MUSIC_FLIGHT_DB := -20.0

@export var def: MissionDef
## Cor ambiente (CanvasModulate). Branco = dia.
@export var ambient := Color.WHITE

var skip_parachute := false
var player: Player
## Pegadas na neve desta fase.
var footprints: FootprintLayer
## Neve caindo na tela (nevasca). Definir em _build_level.
var snowfall := false
var _snow: CPUParticles2D
var clock: MissionClock
var alarm_raised := false
## Sobe quando o terreno muda durante a missão (ponte que cai): o mapa relê o terreno.
var terrain_rev := 0
## Civis atingidos pelo jogador nesta missão (penalidade nos pontos).
var civilians_hit := 0
var objective_done := false
var hud: Hud
var pause_menu: PauseMenu
var map_overlay: MapOverlay
## Avião do sobrevoo de inserção (nulo com skip_parachute e depois que ele sai do mapa).
var fly_over: FlyOver

var _level: int = Difficulty.Level.VETERANO
var _aborted := false
var _extracted := false
var _ended := false
var _music: AudioStreamPlayer
var _music_alarm: AudioStreamPlayer
var _music_tw: Tween
var _extraction: ExtractionZone
var _enemies_root: Node2D


# ------------------------------------------------------------ montagem (usada pelas fases)
## Sobrescrever nas fases: cria Terreno, Insercao, Extracao, alvos, inimigos etc.
func _build_level() -> void:
	pass


func make_terrain(size: Vector2i, fill: Vector2i) -> TileMapLayer:
	var t := TileMapLayer.new()
	t.name = "Terreno"
	t.tile_set = TILESET
	t.z_index = -10
	t.add_to_group("terreno")
	add_child(t)
	for y in size.y:
		for x in size.x:
			t.set_cell(Vector2i(x, y), 0, fill)
	return t


func terrain() -> TileMapLayer:
	return get_node_or_null(^"Terreno")


## Monta as camadas só de desenho do 3/4 a partir do Terreno (sem física).
## Pode ser chamada de novo: recria as camadas.
func _build_relief() -> void:
	var t := terrain()
	if t == null:
		return
	for nome in [^"Relevo", ^"Bordas"]:
		var old := get_node_or_null(nome)
		if old:
			remove_child(old)
			old.free()
	# chão: franja da grama (linha 0), paredes da trincheira (linha 1) e terra escavada
	# com sacos de areia em volta da trincheira (linha 2), que vence a franja da grama
	var b := TileMapLayer.new()
	b.name = "Bordas"
	b.tile_set = BORDAS_TILESET
	b.z_index = -9
	add_child(b)
	var grama := func(c: Vector2i) -> bool:
		var a := t.get_cell_atlas_coords(c)
		return a == Terreno.GRAMA or a == Terreno.GRAMA2
	var vala := func(c: Vector2i) -> bool: return t.get_cell_atlas_coords(c) == Terreno.TRINCHEIRA
	for c in t.get_used_cells():
		if vala.call(c):
			b.set_cell(c, 0, Vector2i(Terreno.relief_mask(vala.call(c + Vector2i.UP), vala.call(c + Vector2i.DOWN),
				vala.call(c + Vector2i.LEFT), vala.call(c + Vector2i.RIGHT)), 1))
			continue
		var am := Terreno.relief_mask(vala.call(c + Vector2i.UP), vala.call(c + Vector2i.DOWN),
			vala.call(c + Vector2i.LEFT), vala.call(c + Vector2i.RIGHT))
		if am > 0:
			b.set_cell(c, 0, Vector2i(am, 2))
		elif not grama.call(c):
			var gm := Terreno.relief_mask(grama.call(c + Vector2i.UP), grama.call(c + Vector2i.DOWN),
				grama.call(c + Vector2i.LEFT), grama.call(c + Vector2i.RIGHT))
			if gm > 0:
				b.set_cell(c, 0, Vector2i(gm, 0))
	var r := TileMapLayer.new()
	r.name = "Relevo"
	r.tile_set = RELEVO_TILESET
	r.y_sort_enabled = true
	add_child(r)
	for c in t.get_used_cells():
		var at := t.get_cell_atlas_coords(c)
		if not (at in Terreno.RELEVO):
			continue
		var same := func(d: Vector2i) -> bool: return t.get_cell_atlas_coords(c + d) == at
		var mask := Terreno.relief_mask(same.call(Vector2i.UP), same.call(Vector2i.DOWN), same.call(Vector2i.LEFT), same.call(Vector2i.RIGHT))
		r.set_cell(c, 0, Terreno.relief_atlas(at, mask))


## Centro da célula livre (não sólida) mais próxima de pos, dentro do mapa.
func free_spot(pos: Vector2) -> Vector2:
	return _nearest_cell(pos, func(a: Vector2i) -> bool: return a in Terreno.SOLIDOS)


## Como free_spot, mas também fora do rio fundo: pouso, spawn e quem fica na água sem ponte.
func dry_spot(pos: Vector2) -> Vector2:
	return _nearest_cell(pos, func(a: Vector2i) -> bool: return a in Terreno.SOLIDOS or Terreno.is_river(a))


func _nearest_cell(pos: Vector2, bad: Callable) -> Vector2:
	var t := terrain()
	if t == null:
		return pos
	var rect := t.get_used_rect()
	var c0 := t.local_to_map(pos)
	c0 = Vector2i(clampi(c0.x, rect.position.x, rect.end.x - 1), clampi(c0.y, rect.position.y, rect.end.y - 1))
	if not bad.call(t.get_cell_atlas_coords(c0)):
		return pos if rect.has_point(t.local_to_map(pos)) else t.map_to_local(c0)
	for r in range(1, maxi(rect.size.x, rect.size.y)):
		var best := Vector2i(-1, -1)
		var best_d := INF
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := c0 + Vector2i(dx, dy)
				if not rect.has_point(c) or bad.call(t.get_cell_atlas_coords(c)):
					continue
				var d := Vector2(c - c0).length_squared()
				if d < best_d:
					best_d = d
					best = c
		if best_d < INF:
			return t.map_to_local(best)
	return pos


func paint(cells: Array, atlas: Vector2i) -> void:
	var t := terrain()
	for c in cells:
		t.set_cell(c, 0, atlas)


func paint_rect(r: Rect2i, atlas: Vector2i) -> void:
	var t := terrain()
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			t.set_cell(Vector2i(x, y), 0, atlas)


func add_marker(n: String, pos: Vector2) -> Marker2D:
	var m := Marker2D.new()
	m.name = n
	m.position = pos
	add_child(m)
	return m


func add_extraction(pos: Vector2) -> ExtractionZone:
	var e := ExtractionZone.new()
	e.name = "Extracao"
	e.position = pos
	add_child(e)
	return e


func add_objective(n: String, pos: Vector2, art: StringName = &"radar") -> ObjectiveTarget:
	var o := ObjectiveTarget.new()
	o.name = n
	o.art = art
	o.position = pos
	add_child(o)
	return o


## Ponte explodível sobre o rio: pinta PONTE no retângulo (tiles) e cria o alvo.
func add_bridge(r: Rect2i) -> BridgeTarget:
	paint_rect(r, Terreno.PONTE)
	var b := BridgeTarget.new()
	b.name = "Ponte"
	b.setup(r, self)
	add_child(b)
	return b


## Instalação do objetivo "fotografar".
func add_photo_target(n: String, pos: Vector2) -> PhotoTarget:
	var o := PhotoTarget.new()
	o.name = n
	o.position = pos
	add_child(o)
	return o


## Pasta de documentos do objetivo "pegar item".
func add_collect(pos: Vector2) -> CollectItem:
	var c := CollectItem.new()
	c.name = "Documentos"
	c.position = pos
	add_child(c)
	return c


## Palmeira: o tronco bloqueia a passagem, não a visão.
func add_palm(pos: Vector2) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = pos
	b.collision_layer = 1
	b.collision_mask = 0
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	shape.shape = c
	b.add_child(shape)
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/objetos/palmeira.png")
	s.offset = Vector2(0, -20)  # pé do tronco (16, 44) do quadro 32×48 no nó
	b.add_child(s)
	add_child(b)
	return b


## Pinheiro: o tronco (raio 3) bloqueia a passagem, não a visão; colado nele o soldado
## fica coberto, como num arbusto (grupo "bush"). Retorna null perto demais de uma mina.
func add_pine(pos: Vector2) -> StaticBody2D:
	for m in find_children("*", "Mine", false, false):
		if m.position.distance_to(pos) <= MINE_BUSH_CLEAR_PX:
			return null
	var b := StaticBody2D.new()
	b.position = pos
	b.collision_layer = 1
	b.collision_mask = 0
	b.add_to_group("bush")
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 3.0
	shape.shape = c
	b.add_child(shape)
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/objetos/pinheiro.png")
	s.offset = Vector2(0, -20)  # pé do tronco (16, 44) do quadro 32×48 no nó
	b.add_child(s)
	add_child(b)
	return b


## Tronco de árvore da mata: bloqueia passagem, tiros e visão. Não cobre como arbusto
## (a cobertura da mata é a copa).
func add_trunk(pos: Vector2) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.name = "Tronco"
	b.position = pos
	b.collision_layer = 1 | 4
	b.collision_mask = 0
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 5.0
	shape.shape = c
	b.add_child(shape)
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/objetos/tronco.png")
	s.offset = Vector2(0, -10)  # pé (8, 22) do quadro 16×24 no nó
	b.add_child(s)
	add_child(b, true)
	return b


## Chão comum que a mata cobre (rio, vau, ponte, estradas e sólidos ficam como estão).
const FOREST_GROUND := [Terreno.GRAMA, Terreno.GRAMA2, Terreno.AREIA, Terreno.AREIA2, Terreno.AREIA_ESCURA]


## Mata fechada no retângulo (tiles): chão de folhas sobre o chão comum e troncos espalhados
## na mata, longe de pontos-chave (40 px), de rotas (24 px) e uns dos outros (40 px).
## Chamar depois de pôr rio, estradas, inimigos, rotas e objetivos.
func forest(r: Rect2i, rng: RandomNumberGenerator, density: float = 0.06) -> void:
	var t := terrain()
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var n := sin(x * 0.31) * cos(y * 0.27) + rng.randf() * 0.4
			if t.get_cell_atlas_coords(Vector2i(x, y)) in FOREST_GROUND:
				t.set_cell(Vector2i(x, y), 0, Terreno.MATA2 if n > 0.75 else Terreno.MATA)
	var keep := keep_points()
	var segs := route_segments()
	var want := int(r.get_area() * density)
	var placed: Array[Vector2] = []
	for attempt in want * 4:
		if placed.size() >= want:
			break
		var p := Vector2(rng.randf_range(r.position.x, r.end.x) * 16.0, rng.randf_range(r.position.y, r.end.y) * 16.0)
		if not Terreno.is_canopy(t.get_cell_atlas_coords(t.local_to_map(p))):
			continue
		if keep.any(func(k: Vector2) -> bool: return k.distance_to(p) < 40.0):
			continue
		if segs.any(func(sg: Array) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, sg[0], sg[1])) < 24.0):
			continue
		if placed.any(func(q: Vector2) -> bool: return q.distance_to(p) < 40.0):
			continue
		add_trunk(p)
		placed.append(p)


## Pontos que vegetação (pinheiro, tronco) não pode tapar: inserção, extração, alvos,
## celas, prisioneiros, inimigos e torres.
func keep_points() -> Array:
	var out: Array = []
	for n in ["Insercao", "Extracao"]:
		var m := get_node_or_null(NodePath(n))
		if m:
			out.append(m.position)
	for n in find_children("*", "", true, false):
		if n is ObjectiveTarget or n is PhotoTarget or n is CollectItem or n is PrisonCell or n is Prisoner \
				or n is SoldierEnemy or n is TurretBase or n is BridgeTarget:
			out.append(n.position)
			if n is PrisonCell:
				out.append(n.position + Vector2(0, 16))
	return out


## Trechos das rotas de patrulha e de jipe (fechadas), como pares [a, b].
func route_segments() -> Array:
	var out: Array = []
	for n in find_children("*", "", true, false):
		var r: Array = []
		if n is SoldierEnemy and n.mode == "patrol":
			r = Array(n.patrol_points)
		elif n is Jeep:
			r = Array(n.route)
		if r.size() < 2:
			continue
		r.append(r[0])
		for i in r.size() - 1:
			out.append([r[i], r[i + 1]])
	return out


## Civil do vilarejo andando pela rota (px). A visão segue a noite da missão.
func add_civilian(pos: Vector2, route: PackedVector2Array, sheet: String = "") -> Civilian:
	var c := Civilian.new()
	c.name = "Civil"
	c.position = pos
	c.route = route
	if sheet != "":
		c.sheet = sheet
	if def:
		c.vision_mult = def.vision_mult
	c.hit.connect(func(by_player: bool) -> void:
		if by_player:
			civilians_hit += 1)
	add_child(c, true)
	return c


## Casa do vilarejo (3 desenhos): o nó fica no meio da frente, no chão; a casa ocupa
## 52×28 px atrás dele (bloqueia passagem e visão). `door_pos` é onde o civil se esconde.
func add_house(pos: Vector2, variant: int) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.name = "Casa"
	b.position = pos
	b.collision_layer = 1 | 4
	b.collision_mask = 0
	b.add_to_group("casa")
	b.set_meta(&"door", pos + Vector2(0, 6))
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(52, 28)
	shape.shape = r
	shape.position = Vector2(0, -14)
	b.add_child(shape)
	var s := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/sprites/objetos/casa.png")
	at.region = Rect2(posmod(variant, 3) * 64, 0, 64, 64)
	s.texture = at
	s.offset = Vector2(0, -28)  # base (y 60 do quadro 64) no nó
	b.add_child(s)
	add_child(b, true)
	return b


## Tenda de 40×16 px no chão, com o nó no meio da frente. Lona bloqueia passagem e visão;
## a frente tem uma abertura de 16 px.
func add_tent(pos: Vector2) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = pos
	b.collision_layer = 1 | 4
	b.collision_mask = 0
	for r in [Rect2(-20, -16, 40, 3), Rect2(-20, -16, 3, 16), Rect2(17, -16, 3, 16),
			Rect2(-20, -3, 12, 3), Rect2(8, -3, 12, 3)]:
		var shape := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = r.size
		shape.shape = rs
		shape.position = r.get_center()
		b.add_child(shape)
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/objetos/tenda.png")
	s.offset = Vector2(0, -16)  # base (24, 36) do quadro 48×40 no nó
	b.add_child(s)
	add_child(b)
	return b


## Cela com `count` prisioneiros (objetivo "resgate"). `sheet`: outra folha de sprites
## para os prisioneiros (o cientista do Ártico).
func add_cell(pos: Vector2, count: int = 2, sheet: String = "") -> PrisonCell:
	var c := PrisonCell.new()
	c.name = "Cela"
	c.position = pos
	add_child(c)
	for i in count:
		var p := Prisoner.new()
		if sheet != "":
			p.sheet = sheet
		p.position = pos + Vector2(-6 + 12 * i - 6 * (count - 2), -9)
		add_child(p)
		c.prisoners.append(p)
		p.died.connect(_on_prisoner_died)
		p.died.connect(c.reslot)
	c.opened.connect(_on_cell_opened)
	return c


func _on_cell_opened() -> void:
	if hud:
		hud.show_message(Textos.MSG_FREED, 4.0)


func _on_prisoner_died() -> void:
	for p in get_tree().get_nodes_in_group("prisoner"):
		if not p.dead:
			return
	if hud:
		hud.show_message(Textos.MSG_PRISONERS_LOST, 4.0)


func _enemies() -> Node2D:
	if _enemies_root == null:
		_enemies_root = get_node_or_null(^"Inimigos")
		if _enemies_root == null:
			_enemies_root = Node2D.new()
			_enemies_root.name = "Inimigos"
			_enemies_root.y_sort_enabled = true
			add_child(_enemies_root)
	return _enemies_root


func add_enemy(pos: Vector2, facing: Vector2, mode: String = "sentry", patrol: PackedVector2Array = PackedVector2Array()) -> SoldierEnemy:
	var e: SoldierEnemy = ENEMY_SCENE.instantiate()
	e.position = pos
	e.facing = facing
	e.mode = mode
	e.patrol_points = patrol
	_enemies().add_child(e)
	return e


func add_tower(pos: Vector2, facing: Vector2) -> SoldierEnemy:
	var s := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/sprites/objetos/torre.png")
	at.region = Rect2(0, 0, 40, 64)
	s.texture = at
	# o nó fica em (20, 56) do quadro; base 1 px acima do guarda para ele ordenar na frente
	s.offset = Vector2(0, -24)
	s.position = pos - Vector2(0, 1)
	add_child(s)
	return add_enemy(pos, facing, "tower")


func add_nest(pos: Vector2, facing: Vector2) -> MgNest:
	var n: MgNest = NEST_SCENE.instantiate()
	n.position = pos
	n.facing = facing
	_enemies().add_child(n)
	return n


func add_bunker(pos: Vector2, facing: Vector2) -> Bunker:
	var b: Bunker = BUNKER_SCENE.instantiate()
	b.position = pos
	b.facing = facing
	_enemies().add_child(b)
	return b


## Jipe de patrulha numa rota em laço (pontos globais; o primeiro é a partida).
func add_jeep(route: PackedVector2Array) -> Jeep:
	var j := Jeep.new()
	j.route = route
	j.position = route[0] if route.size() > 0 else Vector2.ZERO
	_enemies().add_child(j)
	return j


## Distância mínima entre arbusto e mina: arbusto nunca esconde mina.
const MINE_BUSH_CLEAR_PX := 24.0


func add_mine(pos: Vector2) -> Mine:
	var m: Mine = MINE_SCENE.instantiate()
	m.position = pos
	add_child(m)
	for b in find_children("*", "Bush", false, false):
		if b.position.distance_to(pos) <= MINE_BUSH_CLEAR_PX:
			b.free()
	return m


func add_wire(pos: Vector2, size: Vector2) -> BarbedWire:
	var w: BarbedWire = WIRE_SCENE.instantiate()
	w.position = pos
	w.size = size
	add_child(w)
	return w


## Retorna null se o lugar fica perto demais de uma mina.
func add_bush(pos: Vector2, variant: int = -1) -> Bush:
	for m in find_children("*", "Mine", false, false):
		if m.position.distance_to(pos) <= MINE_BUSH_CLEAR_PX:
			return null
	var b: Bush = BUSH_SCENE.instantiate()
	b.position = pos
	b.variant = variant if variant >= 0 else randi() % 3
	add_child(b)
	return b


func add_sign(pos: Vector2, text: String) -> Node2D:
	var n := Node2D.new()
	n.position = pos
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/objetos/placa.png")
	s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	n.add_child(s)
	var l := Tema.label(text, 16)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.add_theme_font_override("font", Tema.FONT)
	l.add_theme_constant_override("line_spacing", -4)
	l.custom_minimum_size = Vector2(120, 0)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Tema._box(Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), 2))
	box.add_child(l)
	n.add_child(box)
	# posiciona a caixa acima da placa depois que o texto for medido
	box.resized.connect(func(): box.position = Vector2(-box.size.x / 2.0, -22.0 - box.size.y))
	# o poste ordena com os atores (3/4); o texto fica por cima de tudo
	box.z_index = 4
	add_child(n)
	return n


## Área (em pixels) que chama cb(player) quando o jogador entra. once = só na primeira vez.
func add_trigger(r: Rect2, cb: Callable, once: bool = true) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	a.position = r.get_center()
	var s := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	s.shape = shape
	a.add_child(s)
	add_child(a)
	a.body_entered.connect(func(b):
		if b is Player:
			cb.call(b)
			if once:
				a.set_deferred("monitoring", false))
	return a


func add_training_target(pos: Vector2) -> TrainingTarget:
	var t := TrainingTarget.new()
	t.position = pos
	add_child(t)
	return t


func spawn_pod(kit: int, pos: Vector2, animate: bool = true) -> SupplyPod:
	var p := SupplyPod.new()
	p.kit = kit
	p.animate_drop = animate
	p.position = free_spot(pos)
	add_child(p)
	p.picked.connect(func(k): if hud: hud.show_message("Cápsula: " + PodKit.description(k)))
	return p


# ------------------------------------------------------------ ciclo da missão
func _ready() -> void:
	# 3/4: quem tem a base mais abaixo na tela é desenhado na frente
	y_sort_enabled = true
	# o barramento de ruído vem antes da fase: os inimigos se conectam a ele no _ready
	if get_tree().get_first_node_in_group("noise_bus") == null:
		var bus := NoiseBus.new()
		bus.name = "NoiseBus"
		add_child(bus)
	# pegadas na neve: antes da fase, para os inimigos acharem a camada no _ready
	footprints = FootprintLayer.new()
	footprints.name = "Pegadas"
	add_child(footprints)
	_build_level()
	footprints.trail.life_s = def.footprint_life_s
	_build_relief()
	_add_canopy()
	var g := get_node_or_null(^"/root/Game")
	if g and g.current:
		_level = g.current.level
	clock = MissionClock.new(Difficulty.time_limit(def.time_limit_s, _level) if def.time_limit_s > 0.0 else 0.0)
	if ambient != Color.WHITE:
		var cm := CanvasModulate.new()
		cm.color = ambient
		add_child(cm)
	_spawn_player(g)
	if def.vision_mult < 1.0:
		_add_night_light()
	if snowfall:
		_add_snowfall()
	_setup_enemies()
	for o in get_tree().get_nodes_in_group("objective"):
		o.destroyed.connect(_on_objective_destroyed)
	_extraction = get_node_or_null(^"Extracao")
	if _extraction:
		_extraction.extracted.connect(_on_extracted)
		_extraction.boarding.connect(func(): clock.running = false)  # a bordo, o tempo não conta mais
	hud = Hud.new()
	hud.controller = self
	add_child(hud)
	player.photo_missed.connect(func(): hud.show_message(Textos.MSG_OUT_OF_FRAME, 2.0))
	pause_menu = PauseMenu.new()
	pause_menu.controller = self
	add_child(pause_menu)
	map_overlay = MapOverlay.new()
	map_overlay.controller = self
	add_child(map_overlay)
	_setup_music()
	Input.joy_connection_changed.connect(_on_joy_changed)
	if skip_parachute:
		clock.running = true
	else:
		_start_fly_over(g.pod_plan if g else [])


## Mata fechada: a camada de copas só existe se a fase tiver alguma célula de mata.
func _add_canopy() -> void:
	var t := terrain()
	if t == null:
		return
	var c := CanopyLayer.new()
	if c.setup(t):
		add_child(c)
	else:
		c.free()


func _spawn_player(g: Node) -> void:
	player = PLAYER_SCENE.instantiate()
	player.level = _level
	player.wounds = WoundState.new(Difficulty.hits_to_die(_level))
	var lo: Loadout = g.loadout if g and g.loadout else Loadout.default_for(Difficulty.carry_capacity(_level))
	player.inventory = lo.to_inventory()
	if def.objective_type == MissionDef.Objective.PHOTO:
		player.has_camera = true
		player.selected_item = &"camera"
	player.position = dry_spot(get_node(^"Insercao").position)
	add_child(player)
	var cam := ShakeCamera.new()
	var t := terrain()
	if t:
		var r := t.get_used_rect()
		cam.limit_left = r.position.x * 16
		cam.limit_top = r.position.y * 16
		cam.limit_right = r.end.x * 16
		cam.limit_bottom = r.end.y * 16 + 24  # espaço para a barra do HUD
	player.add_child(cam)
	cam.make_current.call_deferred()


## Nevasca: flocos caindo na diagonal em volta da câmera. Ficam na fase (não no jogador,
## que some a bordo do avião e do helicóptero) e acompanham a câmera em _physics_process.
func _add_snowfall() -> void:
	var p := CPUParticles2D.new()
	p.name = "Nevasca"
	p.amount = 260
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(380, 230)
	p.direction = Vector2(0.4, 1.0)
	p.spread = 10.0
	p.gravity = Vector2(12, 30)
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 45.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.0
	p.color = Color(1, 1, 1, 0.95)
	p.z_index = 50
	add_child(p)
	_snow = p
	_follow_snow()
	p.emitting = true


func _follow_snow() -> void:
	if _snow == null:
		return
	var cam := get_viewport().get_camera_2d()
	var center := cam.get_screen_center_position() if cam else player.global_position
	_snow.global_position = center + Vector2(0, -60)


## Noite: luz fraca em volta do soldado (~70 px), para ele não se perder no escuro.
func _add_night_light() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var light := PointLight2D.new()
	light.name = "LuzNoturna"
	light.texture = tex
	light.texture_scale = 140.0 / 64.0
	light.energy = 0.8
	light.color = Color(1.0, 0.95, 0.8)
	player.add_child(light)


func _setup_enemies() -> void:
	for n in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("destructible"):
		if "level" in n:
			n.level = _level
		if "vision_mult" in n:
			n.vision_mult = def.vision_mult
		if n.has_signal("alarm_raised") and not n.alarm_raised.is_connected(_on_alarm):
			n.alarm_raised.connect(_on_alarm)
		if n is SoldierEnemy:
			n.listen_to_noise()
	for c in get_tree().get_nodes_in_group("civilian"):
		c.vision_mult = def.vision_mult


## Sobrevoo: o jogador vai a bordo até saltar; cada tiro lança uma cápsula do plano.
func _start_fly_over(kits: Array) -> void:
	var t := terrain()
	var r := t.get_used_rect()
	var world := Rect2(Vector2(r.position) * 16.0, Vector2(r.size) * 16.0)
	fly_over = FlyOver.new()
	fly_over.name = "Sobrevoo"
	fly_over.path = FlightPath.for_map(world, get_node(^"Insercao").position)
	fly_over.kits = kits.duplicate()
	fly_over.rider = player
	player.set_airborne(true)
	_music.volume_db = MUSIC_FLIGHT_DB
	fly_over.pod_dropped.connect(func(kit: int, pos: Vector2):
		var drift := Vector2.from_angle(randf() * TAU) * randf() * PodKit.DRIFT_PX
		spawn_pod(kit, pos + drift)
		_show_fly_prompt())
	fly_over.jumped.connect(_on_jumped)
	fly_over.finished.connect(func(): fly_over = null)
	add_child(fly_over)
	_show_fly_prompt()


func _show_fly_prompt() -> void:
	if hud and fly_over and not fly_over.has_jumped:
		hud.show_message(fly_over.prompt(), 30.0)


func _on_jumped(pos: Vector2) -> void:
	player.set_airborne(false)
	player.set_solid(false)  # volta no pouso (_parachute)
	if hud:
		hud.show_message("", 0.0)
	if not alarm_raised:
		_music_tw = create_tween()
		_music_tw.tween_property(_music, "volume_db", MUSIC_DB, 2.0)
	_parachute(pos)


func _parachute(from: Vector2) -> void:
	player.global_position = from
	player.controls_enabled = false
	var chute := Sprite2D.new()
	chute.texture = load("res://assets/sprites/objetos/paraquedas.png")
	chute.z_index = 8
	player.add_child(chute)
	var drift := Vector2.from_angle(randf() * TAU) * randf() * 32.0
	var target := dry_spot(_clear_of_extraction(player.position + drift))
	player.scale = Vector2(1.8, 1.8)
	chute.position = Vector2(0, -10)
	var tw := create_tween().set_parallel()
	tw.tween_property(player, "position", target, 3.0)
	tw.tween_property(player, "scale", Vector2.ONE, 3.0).set_ease(Tween.EASE_OUT)
	tw.tween_property(chute, "modulate:a", 0.0, 0.6).set_delay(2.6)
	tw.chain().tween_callback(func():
		chute.queue_free()
		player.set_solid(true)
		player.controls_enabled = true
		clock.running = true
		if hud:
			hud.show_message(def.title, 3.0))


## Ponto de pouso fora da área do helicóptero: cair nele não pode embarcar o soldado.
func _clear_of_extraction(p: Vector2) -> Vector2:
	var ext := get_node_or_null(^"Extracao") as Node2D
	if ext == null:
		return p
	var d := p - ext.position
	const CLEAR := 44.0
	if absf(d.x) >= CLEAR or absf(d.y) >= CLEAR:
		return p
	if absf(d.x) > absf(d.y):
		return Vector2(ext.position.x + signf(d.x) * CLEAR, p.y)
	return Vector2(p.x, ext.position.y + (-CLEAR if d.y < 0.0 else CLEAR))


func _setup_music() -> void:
	_music = AudioStreamPlayer.new()
	_music.stream = load("res://assets/music/missao_tensa.wav")
	_music.bus = &"Music"
	_music.volume_db = MUSIC_DB
	add_child(_music)
	_music.play()
	_music_alarm = AudioStreamPlayer.new()
	_music_alarm.stream = load("res://assets/music/missao_alarme.wav")
	_music_alarm.bus = &"Music"
	_music_alarm.volume_db = -60.0
	add_child(_music_alarm)


func _on_alarm() -> void:
	if alarm_raised:
		return
	alarm_raised = true
	if _music_tw:
		_music_tw.kill()
	if hud:
		hud.show_message("Você foi visto!", 2.0)
	if _music_alarm and _music_alarm.is_inside_tree():
		_music_alarm.play()
		var tw := create_tween().set_parallel()
		tw.tween_property(_music_alarm, "volume_db", -4.0, 1.0)
		tw.tween_property(_music, "volume_db", -60.0, 1.0)


func _on_objective_destroyed() -> void:
	var left := objectives_left()
	if left > 0:
		if hud:
			var total := get_tree().get_nodes_in_group("objective").size()
			hud.show_message(Textos.MSG_TARGETS_LEFT % [total - left, total], 3.0)
		return
	objective_done = true
	if hud:
		var msg := "Alvo destruído! Vá para o resgate."
		if get_tree().get_nodes_in_group("objective").all(func(o): return o is BridgeTarget):
			msg = Textos.MSG_BRIDGE_DOWN
		if def.objective_type == MissionDef.Objective.COLLECT:
			msg = Textos.MSG_COLLECTED
		elif def.objective_type == MissionDef.Objective.PHOTO:
			msg = Textos.MSG_PHOTO_DONE
		hud.show_message(msg, 4.0)


## Alvos do grupo "objective" ainda de pé.
func objectives_left() -> int:
	return get_tree().get_nodes_in_group("objective").filter(func(o): return not o.is_destroyed).size()


func _on_extracted() -> void:
	if def.objective_type == MissionDef.Objective.RESCUE:
		objective_done = MissionOutcome.rescue_ok(_extraction.prisoners_near())
	_extracted = true


func abort() -> void:
	if _extraction and _extraction.boarded:
		return  # já embarcou: o helicóptero só espera os prisioneiros
	_aborted = true
	_check_end()


## Espera até a tela de resultado: com embarque, o tempo da decolagem.
func end_delay() -> float:
	if _extracted and _extraction and _extraction.boarded:
		return ExtractionZone.TAKEOFF_S + 0.5
	return END_DELAY_S


func compass_target() -> Vector2:
	if def.objective_type == MissionDef.Objective.RESCUE:
		var c := get_node_or_null(^"Cela") as PrisonCell
		if c and not c.is_open:
			return c.global_position
	elif not objective_done and def.objective_type != MissionDef.Objective.NONE:
		for o in get_tree().get_nodes_in_group("objective"):
			if not o.is_destroyed:
				return o.global_position
	return _extraction.global_position if _extraction else player.global_position


func _physics_process(delta: float) -> void:
	_follow_snow()
	if _ended:
		return
	clock.tick(delta)
	_check_end()


func _check_end() -> void:
	if _ended or player == null:
		return
	var obj_ok := objective_done or def.objective_type == MissionDef.Objective.NONE
	var r := MissionOutcome.resolve(player.is_dead(), _aborted, _extracted, obj_ok, clock.is_expired())
	if r == -1:
		return
	_ended = true
	clock.running = false
	player.controls_enabled = false
	ended.emit(r)
	if hud:
		hud.show_message(MissionOutcome.display_name(r), end_delay() + 1.0)
	var stats := {
		"hits_taken": player.wounds.total_hits_taken, "alarm_raised": alarm_raised,
		"time_left_ratio": clock.elapsed_ratio_left(), "mission_id": def.id, "theater": def.theater,
		"civilians_hit": civilians_hit,
	}
	# grava já: fechar o jogo durante a pausa final não desfaz o resultado
	var g := get_node_or_null(^"/root/Game")
	var counts: bool = g != null and g.current != null and g.current.in_progress_mission == def.id
	if counts:
		g.record_result(r, stats)
	get_tree().create_timer(end_delay(), false).timeout.connect(_after_end.bind(counts))


func _after_end(counts: bool) -> void:
	var g := get_node_or_null(^"/root/Game")
	if g == null:
		return
	if counts:
		g.show_result()
	elif def.is_training:
		var router := get_node_or_null(^"/root/Router")
		if router:
			router.go(&"mission_select")


func _unhandled_input(event: InputEvent) -> void:
	if _ended:
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		pause_menu.open()
	elif event.is_action_pressed(&"map"):
		get_viewport().set_input_as_handled()
		map_overlay.open()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not _ended and is_inside_tree():
		_pause_now()


func _on_joy_changed(_device: int, connected: bool) -> void:
	if not connected and not _ended:
		_pause_now()


func _pause_now() -> void:
	if map_overlay and map_overlay.visible:
		map_overlay.close()
	if pause_menu:
		pause_menu.open()
	else:
		get_tree().paused = true
