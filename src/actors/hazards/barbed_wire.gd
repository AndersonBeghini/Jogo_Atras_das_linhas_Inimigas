class_name BarbedWire
extends Area2D
## Arame farpado: atrasa (×0,3) e faz barulho a cada segundo enquanto o jogador está dentro.

const NOISE_EVERY := 1.0
const TEX := preload("res://assets/sprites/objetos/arame.png")

## Tamanho em pixels (múltiplos de 16 ficam melhores).
@export var size := Vector2(64, 16)

var _player_inside: Player
var _t := 0.0


func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	shape.shape = r
	add_child(shape)
	var tr := TextureRect.new()
	tr.texture = TEX
	tr.stretch_mode = TextureRect.STRETCH_TILE
	tr.size = size
	tr.position = -size / 2.0
	tr.z_index = -1
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _on_enter(b: Node) -> void:
	if b is Player:
		_player_inside = b
		b.slow_zones += 1
		_t = 0.0
		NoiseBus.emit_from(self, b.global_position, NoiseBus.BARBED_WIRE)


func _on_exit(b: Node) -> void:
	if b is Player:
		b.slow_zones = maxi(b.slow_zones - 1, 0)
		_player_inside = null


func _physics_process(delta: float) -> void:
	if _player_inside and is_instance_valid(_player_inside):
		_t += delta
		if _t >= NOISE_EVERY:
			_t = 0.0
			NoiseBus.emit_from(self, _player_inside.global_position, NoiseBus.BARBED_WIRE)
			Sfx.play(self, "res://assets/sfx/clique.ogg", _player_inside.global_position, -12.0, 0.3)
