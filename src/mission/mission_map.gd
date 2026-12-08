class_name MissionMap
extends Control
## Mapa simplificado da área: terreno, alvo, cápsulas, resgate e o soldado.
## Usado pelo menu de pausa e pelo mapa em tela cheia (F2).

const LEGENDA := "Verde: você\nAmarelo: alvo\nAzul: resgate\nBranco: cápsulas"

var controller: MissionController


func _init() -> void:
	draw.connect(_draw_map)


func _draw_map() -> void:
	if controller == null:
		return
	var t := controller.terrain()
	if t == null:
		return
	var used := t.get_used_rect()
	var world := Rect2(Vector2(used.position) * 16.0, Vector2(used.size) * 16.0)
	var area := size
	var k := minf(area.x / world.size.x, area.y / world.size.y)
	var off := (area - world.size * k) / 2.0
	var to_map := func(p: Vector2) -> Vector2: return off + (p - world.position) * k
	# marcadores crescem um pouco com o mapa maior
	var r := clampf(k * 16.0, 3.0, 6.0)
	draw_rect(Rect2(off, world.size * k), Color("c9a86e"))
	# terreno simplificado: tiles sólidos e trincheiras
	for cell in t.get_used_cells():
		var at := t.get_cell_atlas_coords(cell)
		var col := Color.TRANSPARENT
		if at in Terreno.SOLIDOS:
			col = Color("6e6258")
		elif at == Terreno.TRINCHEIRA:
			col = Color("5a4128")
		elif at == Terreno.ESTRADA:
			col = Color("9c8668")
		elif at == Terreno.GRAMA or at == Terreno.GRAMA2:
			col = Color("6f9446")
		if col.a > 0.0:
			draw_rect(Rect2(to_map.call(Vector2(cell) * 16.0), Vector2(16, 16) * k + Vector2.ONE * 0.5), col)
	for o in controller.get_tree().get_nodes_in_group("objective"):
		draw_circle(to_map.call(o.global_position), r, Tema.C_DESTAQUE)
	for p in controller.get_tree().get_nodes_in_group("supply_pod"):
		draw_circle(to_map.call(p.global_position), r * 0.75, Color.WHITE)
	var ext := controller.get_node_or_null("Extracao")
	if ext:
		draw_circle(to_map.call(ext.global_position), r * 1.25, Color("5aa0e6"))
	if controller.player:
		var pp: Vector2 = to_map.call(controller.player.global_position)
		draw_circle(pp, r + 1.0, Color.BLACK)
		draw_circle(pp, r, Tema.C_OK)
