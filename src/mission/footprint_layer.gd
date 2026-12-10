class_name FootprintLayer
extends Node2D
## Pegadas na neve de uma fase: guarda as marcas (regra em `Pegadas`), carimba só onde o
## terreno marca e desenha tudo no chão, abaixo dos atores. O relógio próprio para na pausa.

const TEX := preload("res://assets/sprites/objetos/pegada.png")
const REDRAW_S := 0.25

var trail := Pegadas.new()
## Segundos de jogo desde o início da fase (não conta a pausa).
var now := 0.0
var _redraw_t := 0.0
var _terreno: TileMapLayer


func _ready() -> void:
	add_to_group("pegadas")
	z_index = -8  # acima do chão e das bordas, abaixo dos atores


static func find(tree: SceneTree) -> FootprintLayer:
	return tree.get_first_node_in_group("pegadas") as FootprintLayer


## Carimba uma marca em `pos` se o chão ali é neve. `source`: quem pisou. Devolve o id ou -1.
func try_stamp(pos: Vector2, dir: Vector2, faint: bool, source: int = 0) -> int:
	if _terreno == null:
		_terreno = get_tree().get_first_node_in_group("terreno")
	if _terreno == null:
		return -1
	var cell := _terreno.local_to_map(_terreno.to_local(pos))
	if not Terreno.marks_footprints(_terreno.get_cell_atlas_coords(cell)):
		return -1
	var id := trail.add(pos, dir if dir != Vector2.ZERO else Vector2.DOWN, now, faint, source)
	queue_redraw()
	return id


func _physics_process(delta: float) -> void:
	now += delta
	_redraw_t += delta
	if _redraw_t >= REDRAW_S:
		_redraw_t = 0.0
		trail.prune(now)
		queue_redraw()


func _draw() -> void:
	var feet := Rect2(0, 0, 8, 8)
	var drag := Rect2(8, 0, 8, 8)
	for e in trail.entries(now):
		var a: float = e.alpha
		if a <= 0.0:
			continue
		var dir: Vector2 = e.dir
		# o desenho aponta para o norte (cima)
		draw_set_transform(e.pos, dir.angle() + PI / 2.0)
		draw_texture_rect_region(TEX, Rect2(-4, -4, 8, 8), drag if e.faint else feet, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)
