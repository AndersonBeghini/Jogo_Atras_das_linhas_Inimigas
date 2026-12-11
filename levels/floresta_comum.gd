class_name FlorestaFase
extends MissionController
## Peças comuns das fases da Floresta (160×100 tiles): campo de grama, estradas de terra,
## rio com vau, vilarejo com casas e arbustos espalhados. A mata vem de `forest` (no
## MissionController), chamada depois de rio, estradas, inimigos e rotas.

const W := 160
const H := 100


func _px(x: float, y: float) -> Vector2:
	return Vector2(x * 16.0 + 8.0, y * 16.0 + 8.0)


## Campo de grama com manchas de grama2. Devolve o sorteador da fase (semente fixa).
func grass_field(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var t := make_terrain(Vector2i(W, H), Terreno.GRAMA)
	for y in H:
		for x in W:
			var n := sin(x * 0.17) * cos(y * 0.21) + sin((x + y) * 0.05) + rng.randf() * 0.15
			if n > 0.75:
				t.set_cell(Vector2i(x, y), 0, Terreno.GRAMA2)
	return rng


## Estrada de terra (2 tiles de largura) em linha reta, de `a` até `b` (tiles).
func dirt_road(a: Vector2i, b: Vector2i) -> void:
	var d := (b - a).sign()
	var side := Vector2i(1, 0) if d.y != 0 else Vector2i(0, 1)
	var c := a
	while true:
		paint([c, c + side], Terreno.TERRA)
		if c == b:
			break
		c += d


## Rio fundo passando pelos pontos (tiles), com `width` tiles de largura centrados no ponto.
func river(points: Array, width: int = 6) -> void:
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var n := int(a.distance_to(b)) + 1
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			var x0 := roundi(p.x) - width / 2
			var cells: Array = []
			for dx in width:
				cells.append(Vector2i(x0 + dx, roundi(p.y)))
			paint(cells, Terreno.RIO)


## Vau: troca por água rasa só as células de rio dentro do retângulo.
func ford(r: Rect2i) -> void:
	var t := terrain()
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if Terreno.is_river(t.get_cell_atlas_coords(Vector2i(x, y))):
				t.set_cell(Vector2i(x, y), 0, Terreno.VAU)


## Ponte comum (não é alvo): tábuas sobre as células de rio do retângulo.
func plain_bridge(r: Rect2i) -> void:
	var t := terrain()
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if Terreno.is_river(t.get_cell_atlas_coords(Vector2i(x, y))):
				t.set_cell(Vector2i(x, y), 0, Terreno.PONTE)


## Vilarejo: praça de terra `plaza` (tiles) e casas nas posições dadas (tiles, o nó no meio
## da frente). Devolve a porta de cada casa (px), para as rotas dos civis.
func village(plaza: Rect2i, houses: Array) -> Array:
	paint_rect(plaza, Terreno.TERRA)
	var doors: Array = []
	for i in houses.size():
		var h: Vector2 = houses[i]
		var b := add_house(Vector2(h.x * 16.0, h.y * 16.0), i)
		doors.append(b.get_meta(&"door"))
	return doors


## Arbustos espalhados na área (tiles), fora de rio, sólidos, casas, rotas e pontos-chave.
func bushes(rng: RandomNumberGenerator, area: Rect2i, n: int) -> void:
	var t := terrain()
	var keep := keep_points()
	var segs := route_segments()
	var houses: Array = []
	for h in find_children("Casa*", "StaticBody2D", false, false):
		houses.append(Rect2(h.position + Vector2(-34, -36), Vector2(68, 48)))
	var placed := 0
	for attempt in n * 5:
		if placed >= n:
			break
		var p := _px(rng.randf_range(area.position.x, area.end.x - 1), rng.randf_range(area.position.y, area.end.y - 1))
		var a := t.get_cell_atlas_coords(t.local_to_map(p))
		if a in Terreno.SOLIDOS or Terreno.is_river(a) or a == Terreno.VAU or a == Terreno.PONTE:
			continue
		if keep.any(func(k: Vector2) -> bool: return k.distance_to(p) < 28.0):
			continue
		if segs.any(func(sg: Array) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, sg[0], sg[1])) < 16.0):
			continue
		if houses.any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		if add_bush(p) != null:
			placed += 1


## Laço de rota em pixels a partir de cantos em tiles (centro do tile).
func loop_px(corners: Array, start: int = 0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in corners.size():
		var c: Vector2 = corners[(i + start) % corners.size()]
		out.append(_px(c.x, c.y))
	return out
