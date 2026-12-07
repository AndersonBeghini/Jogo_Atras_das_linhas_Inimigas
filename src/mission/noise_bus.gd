class_name NoiseBus
extends Node
## Ruídos da missão (tiros, explosões, arame). Inimigos no raio vão investigar.

signal noise(pos: Vector2, radius: float)

const GUNSHOT := 320.0
const EXPLOSION := 480.0
const BARBED_WIRE := 96.0


func _enter_tree() -> void:
	add_to_group("noise_bus")


func emit_noise(pos: Vector2, radius: float) -> void:
	if radius > 0.0:
		noise.emit(pos, radius)


## Atalho para emitir a partir de qualquer nó da árvore.
static func emit_from(node: Node, pos: Vector2, radius: float) -> void:
	var bus := node.get_tree().get_first_node_in_group("noise_bus") if node.is_inside_tree() else null
	if bus:
		bus.emit_noise(pos, radius)
