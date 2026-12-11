class_name CanopyLayer
extends Node2D
## Copas da mata fechada (Floresta): desenhadas por cima dos atores sobre as células de mata,
## com um círculo transparente em volta do soldado. O que está sob a copa (guardas, cones,
## minas) só aparece dentro do círculo. A bordo do avião não há círculo.

const TEX := preload("res://assets/sprites/objetos/copa.png")
const HOLE_RADIUS := 72.0
## Largura da borda suave do círculo (px).
const HOLE_SOFT := 16.0
const SHADER := """
shader_type canvas_item;
uniform vec2 hole_pos;
uniform float radius;
uniform float soft;
varying vec2 world;
void vertex() {
	world = VERTEX;
}
void fragment() {
	COLOR = texture(TEXTURE, UV) * COLOR;
	if (radius > 0.0) {
		COLOR.a *= smoothstep(radius - soft, radius, distance(world, hole_pos));
	}
}
"""

var hole_enabled := true
var _cells: Array[Vector2i] = []
var _edge: Array[Vector2i] = []
var _mat := ShaderMaterial.new()


## Lê as células de mata do terreno. Devolve false se não há nenhuma.
func setup(t: TileMapLayer) -> bool:
	_cells.clear()
	_edge.clear()
	var set := {}
	for c in t.get_used_cells():
		if Terreno.is_canopy(t.get_cell_atlas_coords(c)):
			_cells.append(c)
			set[c] = true
	for c in _cells:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not set.has(c + d):
				_edge.append(c)
				break
	return not _cells.is_empty()


func _ready() -> void:
	name = "Copa"
	z_index = 3
	z_as_relative = false
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	_mat.set_shader_parameter("radius", HOLE_RADIUS)
	_mat.set_shader_parameter("soft", HOLE_SOFT)
	material = _mat


func _process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	hole_enabled = p != null
	if p:
		_mat.set_shader_parameter("hole_pos", p.global_position + Vector2(0, -8))
	_mat.set_shader_parameter("radius", HOLE_RADIUS if hole_enabled else 0.0)


func _draw() -> void:
	# a copa sai de um quadro 64×64 que se repete sem emenda: cada célula pega o seu pedaço
	for c in _cells:
		var block := posmod(c.x / 4 * 7 + c.y / 4 * 13, 4)
		var src := Rect2(block * 64 + posmod(c.x, 4) * 16, posmod(c.y, 4) * 16, 16, 16)
		draw_texture_rect_region(TEX, Rect2(Vector2(c * 16), Vector2(16, 16)), src)
	# borda irregular: tufos que passam um pouco da mata
	for c in _edge:
		var h := posmod(c.x * 73856093 ^ c.y * 19349663, 1000) / 1000.0
		var center := Vector2(c * 16) + Vector2(8, 8)
		draw_circle(center + Vector2(h * 6.0 - 3.0, (1.0 - h) * 6.0 - 3.0), 9.0 + h * 3.0, Color("2f4a24"))
		draw_circle(center + Vector2(h * 4.0 - 4.0, h * 4.0 - 5.0), 4.0 + h * 2.0, Color("4a6e32"))
