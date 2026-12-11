class_name MapData
extends RefCounted
## O que o mapa da missão mostra, lido de uma fase (dentro ou fora da árvore):
## o terreno agrupado por categoria (faixas horizontais mescladas) e os marcadores.
## Desenhado por Carta; usado pelo F2, pela pausa e pelo briefing.

const CATEGORY := {
	Terreno.ROCHA: &"rocha", Terreno.RUINA: &"rocha", Terreno.CONCRETO: &"concreto",
	Terreno.SACOS: &"sacos", Terreno.AGUA: &"agua", Terreno.GRAMA: &"grama", Terreno.GRAMA2: &"grama",
	Terreno.DUNA: &"duna", Terreno.ESTRADA: &"estrada", Terreno.TRINCHEIRA: &"trincheira",
	Terreno.PISO: &"piso",
	Terreno.NEVE: &"neve", Terreno.NEVE2: &"neve", Terreno.NEVE_PISADA: &"estrada",
	Terreno.GELO: &"gelo", Terreno.ROCHA_NEVE: &"rocha",
	Terreno.MATA: &"mata", Terreno.MATA2: &"mata", Terreno.RIO: &"agua", Terreno.VAU: &"vau",
	Terreno.PONTE: &"ponte",
}

## Mundo em pixels (o retângulo usado do terreno).
var world := Rect2()
## categoria -> Array[Rect2i] em células (faixas de uma linha, células vizinhas iguais juntas).
var terrain: Dictionary = {}
## {kind, pos, dir, size}
var markers: Array[Dictionary] = []
## O fundo de papel é verde (treino) em vez de areia.
var grass_base := false
## O fundo de papel é branco-neve (Ártico).
var snow_base := false
## `MissionController.terrain_rev` quando o terreno foi lido (a ponte que cai muda o terreno).
var terrain_rev := 0


static func from_level(lvl: MissionController, live: bool) -> MapData:
	var d := MapData.new()
	var t := lvl.terrain()
	if t:
		var used := t.get_used_rect()
		d.world = Rect2(Vector2(used.position) * 16.0, Vector2(used.size) * 16.0)
		d._read_terrain(t, used)
	d.terrain_rev = lvl.terrain_rev
	d.refresh_markers(lvl, live)
	return d


func _read_terrain(t: TileMapLayer, used: Rect2i) -> void:
	var grass := 0
	var snow := 0
	for y in range(used.position.y, used.end.y):
		var run_cat: StringName = &""
		var run_x := 0
		for x in range(used.position.x, used.end.x + 1):
			var cat: StringName = &""
			if x < used.end.x:
				cat = CATEGORY.get(t.get_cell_atlas_coords(Vector2i(x, y)), &"")
				if cat == &"grama":
					grass += 1
				elif cat == &"neve":
					snow += 1
			if cat != run_cat:
				if run_cat != &"":
					if not terrain.has(run_cat):
						terrain[run_cat] = [] as Array[Rect2i]
					terrain[run_cat].append(Rect2i(run_x, y, x - run_x, 1))
				run_cat = cat
				run_x = x
	grass_base = grass > used.get_area() / 2
	snow_base = snow > used.get_area() / 2


## Refaz só os marcadores (o terreno só muda com `terrain_rev`: aí o mapa é lido de novo).
func refresh_markers(lvl: MissionController, live: bool) -> void:
	markers.clear()
	for n in lvl.find_children("*", "", true, false):
		if n is ObjectiveTarget:
			if not n.is_destroyed:
				_add(&"alvo", n.position)
		elif n is BridgeTarget:
			if not n.is_destroyed:
				_add(&"alvo", n.position)
		elif n is StaticBody2D and n.is_in_group("casa"):
			_add(&"casa", n.position + Vector2(0, -14))
		elif n is PhotoTarget:
			if not n.is_destroyed:
				_add(&"foto", n.position)
		elif n is CollectItem:
			if not n.is_destroyed and not n.is_queued_for_deletion():
				_add(&"pasta", n.position)
		elif n is PrisonCell:
			if not n.is_open:
				_add(&"cela", n.position)
		elif n is BarbedWire:
			_add(&"arame", n.position, Vector2.RIGHT, n.size)
		elif not live and n is SoldierEnemy and n.mode == "tower":
			_add(&"torre", n.position)
		elif not live and n is TurretBase:
			_add(&"posicao", n.position, n.facing)
		elif live and n is SupplyPod:
			_add(&"capsula", n.global_position)
	var ext := lvl.get_node_or_null(^"Extracao")
	if ext:
		_add(&"resgate", ext.position)
	if live:
		if lvl.player:
			_add(&"jogador", lvl.player.global_position, lvl.player.facing)
	else:
		var ins := lvl.get_node_or_null(^"Insercao")
		if ins:
			_add(&"insercao", ins.position)


func _add(kind: StringName, pos: Vector2, dir: Vector2 = Vector2.RIGHT, size: Vector2 = Vector2.ZERO) -> void:
	markers.append({"kind": kind, "pos": pos, "dir": dir, "size": size})


func has_kind(kind: StringName) -> bool:
	return markers.any(func(m): return m.kind == kind)
