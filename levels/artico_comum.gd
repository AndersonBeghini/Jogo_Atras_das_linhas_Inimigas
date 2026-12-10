class_name ArticoFase
extends MissionController
## Peças comuns das fases do Ártico (160×100 tiles): campo de neve, estradas de neve
## batida, lagos de gelo, rochas nevadas e bosques de pinheiros que não tapam rotas.
## As fases chamam `pine_grove` por último: ele desvia de inimigos, rotas e objetivos.

const W := 160
const H := 100
## Distância mínima do tronco a pontos-chave, a rotas e a outro pinheiro (px).
const PINE_KEEP_PX := 28.0
const PINE_ROUTE_PX := 20.0
const PINE_GAP_PX := 14.0


func _px(x: float, y: float) -> Vector2:
	return Vector2(x * 16.0 + 8.0, y * 16.0 + 8.0)


## Campo de neve com manchas de neve2. Devolve o sorteador da fase (semente fixa).
func snow_field(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var t := make_terrain(Vector2i(W, H), Terreno.NEVE)
	for y in H:
		for x in W:
			# manchas contínuas (sem tiles soltos, que viram um xadrez na tela)
			var n := sin(x * 0.19) * cos(y * 0.17) + sin((x - y) * 0.06) + rng.randf() * 0.15
			if n > 0.7:
				t.set_cell(Vector2i(x, y), 0, Terreno.NEVE2)
	return rng


## Estrada de neve batida (2 tiles de largura) em linha reta, de `a` até `b` (tiles).
func road(a: Vector2i, b: Vector2i) -> void:
	var d := (b - a).sign()
	var side := Vector2i(1, 0) if d.y != 0 else Vector2i(0, 1)
	var c := a
	while true:
		paint([c, c + side], Terreno.NEVE_PISADA)
		if c == b:
			break
		c += d


## Lago congelado em elipse (tiles).
func ice(center: Vector2i, rx: float, ry: float) -> void:
	var cells: Array = []
	for y in range(center.y - int(ry), center.y + int(ry) + 1):
		for x in range(center.x - int(rx), center.x + int(rx) + 1):
			var dx := (x - center.x) / rx
			var dy := (y - center.y) / ry
			if dx * dx + dy * dy <= 1.0:
				cells.append(Vector2i(x, y))
	paint(cells, Terreno.GELO)


## Riacho congelado (2 tiles) passando pelos pontos (tiles).
func frozen_creek(points: Array) -> void:
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var n := int(a.distance_to(b)) + 1
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			paint([Vector2i(p), Vector2i(p) + Vector2i(1, 0)], Terreno.GELO)


## Grupos de rocha nevada em volta de cada centro (tiles).
func rocks(rng: RandomNumberGenerator, centers: Array, per: int = 6) -> void:
	for c in centers:
		for i in per:
			paint([c + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-1, 1))], Terreno.ROCHA_NEVE)


## Laço de rota em pixels a partir de cantos em tiles (o jipe anda no meio da estrada).
func loop_px(corners: Array, start: int = 0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in corners.size():
		var c: Vector2 = corners[(i + start) % corners.size()]
		out.append(_px(c.x, c.y))
	return out


## Até `n` pinheiros sorteados em `area` (tiles), só na neve e longe de rotas,
## inimigos, objetivos, inserção e extração.
func pine_grove(rng: RandomNumberGenerator, area: Rect2i, n: int) -> void:
	var keep := _pine_keep_points()
	var segs := _pine_route_segments()
	var t := terrain()
	var placed := 0
	for attempt in n * 4:
		if placed >= n:
			break
		var p := _px(rng.randf_range(area.position.x, area.end.x - 1), rng.randf_range(area.position.y, area.end.y - 1))
		if not Terreno.marks_footprints(t.get_cell_atlas_coords(t.local_to_map(p))):
			continue
		if keep.any(func(k: Vector2) -> bool: return k.distance_to(p) < PINE_KEEP_PX):
			continue
		if segs.any(func(sg: Array) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, sg[0], sg[1])) < PINE_ROUTE_PX):
			continue
		var near_pine := false
		for b in find_children("*", "StaticBody2D", false, false):
			if b.is_in_group("bush") and b.position.distance_to(p) < PINE_GAP_PX:
				near_pine = true
				break
		if near_pine:
			continue
		if add_pine(p) != null:
			placed += 1


func _pine_keep_points() -> Array:
	var out: Array = []
	for n in ["Insercao", "Extracao"]:
		var m := get_node_or_null(NodePath(n))
		if m:
			out.append(m.position)
	for n in find_children("*", "", true, false):
		if n is ObjectiveTarget or n is PhotoTarget or n is CollectItem or n is PrisonCell or n is Prisoner \
				or n is SoldierEnemy or n is TurretBase:
			out.append(n.position)
			if n is PrisonCell:
				out.append(n.position + Vector2(0, 16))
	return out


func _pine_route_segments() -> Array:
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
