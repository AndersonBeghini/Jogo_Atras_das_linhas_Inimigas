class_name BridgeTarget
extends Node2D
## Ponte explodível (Floresta 1): os tiles PONTE do retângulo. Só o explosivo de tempo derruba;
## então as células viram rio, as cabeceiras ficam partidas e quem estava em cima cai na água
## (o soldado e os prisioneiros nadam; guardas, jipes e civis vão para a margem mais próxima).

signal destroyed

const BROKEN_TEX := preload("res://assets/sprites/objetos/ponte_partida.png")

var cells: Array[Vector2i] = []
var is_destroyed := false
## Alcance da explosão: metade do maior lado do retângulo (px).
var hit_extent := 16.0
var level: MissionController


func setup(r: Rect2i, p_level: MissionController) -> void:
	level = p_level
	cells.clear()
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			cells.append(Vector2i(x, y))
	hit_extent = maxf(r.size.x, r.size.y) * 16.0 / 2.0
	position = Vector2(r.position * 16) + Vector2(r.size * 16) / 2.0


func _ready() -> void:
	add_to_group("objective")
	add_to_group("damageable")


func take_damage(kind: StringName) -> void:
	if is_destroyed or kind != &"time_bomb":
		return
	is_destroyed = true
	remove_from_group("damageable")
	var t := level.terrain() if level else null
	if t:
		var xs := cells.map(func(c: Vector2i) -> int: return c.x)
		var x0: int = xs.min()
		var x1: int = xs.max()
		for c in cells:
			t.set_cell(c, 0, Terreno.RIO)
			# tábuas partidas nas duas cabeceiras
			if c.x == x0 or c.x == x1:
				var s := Sprite2D.new()
				s.texture = BROKEN_TEX
				s.position = t.map_to_local(c) - position
				s.z_index = -5
				s.flip_h = c.x == x1
				add_child(s)
		level.terrain_rev += 1
		# Depois da explosão: quem estava ao lado da bomba morre antes de ir para a margem
		# (a ponte pode vir antes dos guardas no grupo `damageable`).
		_to_shore.call_deferred()
	destroyed.emit()


func _to_shore() -> void:
	var t := level.terrain() if level else null
	if t == null:
		return
	# Guardas, jipes e civis não nadam (o rio é sólido para eles): quem ficou na água vai
	# para a margem; senão fica preso dentro do colisor, invertendo a rota sem sair do lugar.
	var nodes: Array = get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("civilian")
	for n in nodes:
		var alive := false
		if n is SoldierEnemy:
			alive = n.state != SoldierEnemy.State.DEAD
		elif n is Jeep:
			alive = not n.destroyed
		elif n is Civilian:
			alive = n.state != Civilian.State.DOWN and not n.sheltered
		if alive and Terreno.is_river(Terreno.atlas_at(t, n.global_position)):
			n.global_position = level.dry_spot(n.global_position)
