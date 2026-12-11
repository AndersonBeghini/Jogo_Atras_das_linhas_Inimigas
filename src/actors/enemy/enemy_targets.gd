class_name EnemyTargets
## Em quem os inimigos podem mirar: o jogador (no chão e vivo) e os prisioneiros libertos vivos.


static func candidates(tree: SceneTree) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var p = tree.get_first_node_in_group("player")
	if p is Player and not p.is_dead():
		out.append(p)
	for q in tree.get_nodes_in_group("prisoner"):
		if q is Prisoner and q.freed and not q.dead:
			out.append(q)
	return out


## O alvo mais próximo de `from` que `can_see` aceita, ou null.
static func nearest_visible(tree: SceneTree, from: Vector2, can_see: Callable) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for t in candidates(tree):
		var d := from.distance_squared_to(t.global_position)
		if d < best_d and can_see.call(t):
			best = t
			best_d = d
	return best


## O alvo está sob a copa da mata? (duck typing: jogador e prisioneiro têm `in_canopy`).
static func in_canopy(p: Node) -> bool:
	return bool(p.get("in_canopy")) if p.get("in_canopy") != null else false


## Multiplicador da visão de quem está dentro da mata (o mato atrapalha a vista dele).
static func observer_mult(n: Node2D) -> float:
	var t := n.get_tree().get_first_node_in_group("terreno") as TileMapLayer if n.is_inside_tree() else null
	return Vision.OBSERVER_CANOPY_MULT if Terreno.is_canopy(Terreno.atlas_at(t, n.global_position)) else 1.0
