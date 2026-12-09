class_name SupplyPod
extends Area2D
## Cápsula de suprimento: cai de paraquedas no início da missão; encostar = pegar.

signal picked(kit: int)

const TEX := preload("res://assets/sprites/objetos/capsula.png")
const CHUTE := preload("res://assets/sprites/objetos/paraquedas.png")
const FALL_S := 2.0

var kit: int = PodKit.Kit.MUNICAO
var animate_drop := true
var _landed := false
var _sprite: Sprite2D
var _chute: Sprite2D
var _t := 0.0


func _ready() -> void:
	add_to_group("supply_pod")
	collision_layer = 16
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 7.0
	shape.shape = c
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.offset = Vector2(0, -TEX.get_height() / 2.0)
	add_child(_sprite)
	_chute = Sprite2D.new()
	_chute.texture = CHUTE
	_chute.z_index = 6
	add_child(_chute)
	if not animate_drop:
		_land()
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	if _landed:
		return
	_t += delta
	var k := clampf(_t / FALL_S, 0.0, 1.0)
	_chute.scale = Vector2.ONE * lerpf(1.6, 0.8, k)
	_chute.position.y = lerpf(-60.0, -8.0, k)
	_sprite.position.y = lerpf(-50.0, 0.0, k)
	if k >= 1.0:
		_land()


func _land() -> void:
	_landed = true
	_sprite.position = Vector2.ZERO
	_chute.visible = false
	for b in get_overlapping_bodies():
		_on_body(b)


func _on_body(b: Node) -> void:
	if not _landed or not (b is Player) or b.is_dead() or is_queued_for_deletion():
		return
	b.inventory.add(PodKit.contents(kit))
	Sfx.play(self, "res://assets/sfx/pegar.ogg", global_position)
	picked.emit(kit)
	queue_free()
