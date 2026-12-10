class_name Pegadas
extends RefCounted
## Pegadas na neve (regra pura): cada marca guarda posição, direção e instante, e some
## depois de `life_s` segundos (a marca fraca de quem rasteja dura metade).
## Os guardas procuram a mais nova que enxergam e seguem a trilha para as mais novas.

## Teto de marcas guardadas: as mais velhas saem primeiro.
const MAX := 600
## Distância máxima entre uma pegada e a próxima da mesma trilha.
const TRAIL_LINK_PX := 40.0

var life_s := 40.0
## {id, pos, dir, t, faint, source}, em ordem de criação. `source`: quem pisou (id da instância).
var _list: Array[Dictionary] = []
var _next_id := 0


func add(pos: Vector2, dir: Vector2, now: float, faint: bool = false, source: int = 0) -> int:
	var id := _next_id
	_next_id += 1
	_list.append({"id": id, "pos": pos, "dir": dir, "t": now, "faint": faint, "source": source})
	if _list.size() > MAX:
		_list = _list.slice(_list.size() - MAX)
	return id


func _life(e: Dictionary) -> float:
	return life_s * (0.5 if e.faint else 1.0)


func _is_alive(e: Dictionary, now: float) -> bool:
	return now - float(e.t) < _life(e)


func _find(id: int) -> Dictionary:
	for e in _list:
		if e.id == id:
			return e
	return {}


func prune(now: float) -> void:
	_list = _list.filter(func(e: Dictionary) -> bool: return _is_alive(e, now))


func alive(id: int, now: float) -> bool:
	var e := _find(id)
	return not e.is_empty() and _is_alive(e, now)


func pos_of(id: int) -> Vector2:
	var e := _find(id)
	return e.pos if not e.is_empty() else Vector2.INF


## Opacidade do desenho: 1 recém-feita, 0 ao sumir; a fraca é metade.
func alpha(id: int, now: float) -> float:
	var e := _find(id)
	return 0.0 if e.is_empty() else _alpha_of(e, now)


func _alpha_of(e: Dictionary, now: float) -> float:
	var a := clampf(1.0 - (now - float(e.t)) / _life(e), 0.0, 1.0)
	return a * (0.5 if e.faint else 1.0)


## Id da pegada viva mais nova com `accept.call(pos) == true`, ou -1.
func newest_visible(now: float, accept: Callable) -> int:
	for i in range(_list.size() - 1, -1, -1):
		var e := _list[i]
		if _is_alive(e, now) and accept.call(e.pos):
			return e.id
	return -1


## A próxima pegada da trilha: a mais antiga entre as mais novas que `id`, perto dela.
## Prefere a de quem fez `id`: com o prisioneiro atrás do soldado, as marcas se intercalam
## e o guarda iria e voltaria entre as duas trilhas.
func next_on_trail(id: int, now: float) -> int:
	var from := _find(id)
	if from.is_empty():
		return -1
	var other := -1
	for e in _list:
		if e.id > id and _is_alive(e, now) and (e.pos as Vector2).distance_to(from.pos) <= TRAIL_LINK_PX:
			if e.source == from.source:
				return e.id
			if other < 0:
				other = e.id
	return other


## Cópia das marcas (com `alpha` já calculado), para desenhar.
func entries(now: float = -1.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in _list:
		var c := e.duplicate()
		c["alpha"] = _alpha_of(e, now) if now >= 0.0 else 1.0
		out.append(c)
	return out
