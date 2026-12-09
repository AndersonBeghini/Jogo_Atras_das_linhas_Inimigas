class_name FlightPath
extends RefCounted
## Rota do avião do sobrevoo: entra pela borda oposta à inserção (o fundo do
## território inimigo, lado do resgate) e atravessa em linha reta até a borda da
## inserção, passando sobre ela. Assim o salto automático no fim cai perto da inserção.

const MARGIN := 16.0

var world: Rect2
var start: Vector2
var end: Vector2
var dir: Vector2
## Perpendicular à rota: o sentido do desvio lateral.
var side: Vector2


static func for_map(p_world: Rect2, insertion: Vector2) -> FlightPath:
	var f := FlightPath.new()
	f.world = p_world
	var inner := p_world.grow(-MARGIN)
	# borda da inserção = a mais próxima dela; empate: baixo, esquerda, cima, direita.
	# Cada entrada guarda o sentido do voo, que termina nessa borda.
	var dists := [
		[p_world.end.y - insertion.y, Vector2(0, 1)],
		[insertion.x - p_world.position.x, Vector2(-1, 0)],
		[insertion.y - p_world.position.y, Vector2(0, -1)],
		[p_world.end.x - insertion.x, Vector2(1, 0)],
	]
	var best: Array = dists[0]
	for d in dists:
		if d[0] < best[0]:
			best = d
	f.dir = best[1]
	f.side = f.dir.orthogonal()
	var p := insertion.clamp(inner.position, inner.end)
	if f.dir.x == 0.0:
		f.start = Vector2(p.x, inner.end.y if f.dir.y < 0.0 else inner.position.y)
		f.end = Vector2(p.x, inner.position.y if f.dir.y < 0.0 else inner.end.y)
	else:
		f.start = Vector2(inner.position.x if f.dir.x > 0.0 else inner.end.x, p.y)
		f.end = Vector2(inner.end.x if f.dir.x > 0.0 else inner.position.x, p.y)
	return f


func length() -> float:
	return (end - start).length()


## Distância de start até p, medida ao longo da rota.
func progress(p: Vector2) -> float:
	return (p - start).dot(dir)


func clamp_inside(p: Vector2) -> Vector2:
	var inner := world.grow(-MARGIN)
	return p.clamp(inner.position, inner.end)
