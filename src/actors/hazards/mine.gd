class_name Mine
extends Area2D
## Mina terrestre: quase invisível de longe; a até 48 px aparece em parte para quem anda
## e por inteiro para quem rasteja. Explode ao contato.

const REVEAL_PX := 48.0
const ALPHA_FAR := 0.12
const ALPHA_WALK := 0.6
const MARK_R := 6.0
const RADIUS := 24.0
## 3/4: a mina é rente ao chão, mas é desenhada acima de tudo que fica em pé (z 0),
## para nunca ficar escondida atrás de parede, rocha, bunker ou torre. Abaixo da silhueta (z 2).
const Z := 1
const TEX := preload("res://assets/sprites/objetos/mina.png")

var hit_extent := 3.0
var _sprite: Sprite2D
var _marker: Node2D
var _armed := true


func _ready() -> void:
	add_to_group("damageable")
	collision_layer = 16
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	shape.shape = c
	add_child(shape)
	_sprite = Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = TEX
	at.region = Rect2(8, 0, 8, 8)
	_sprite.texture = at
	_sprite.z_as_relative = false
	_sprite.z_index = Z
	add_child(_sprite)
	# marca de alerta desenhada por código: o sprite sozinho some na areia
	_marker = Node2D.new()
	_marker.z_as_relative = false
	_marker.z_index = Z
	_marker.visible = false
	_marker.draw.connect(_draw_marker)
	add_child(_marker)
	body_entered.connect(func(b):
		if b is Player or b is SoldierEnemy:
			EventLog.write("mina pisada por %s em %s" % [b.name, global_position])
			detonate())


func _process(_delta: float) -> void:
	var p = get_tree().get_first_node_in_group("player")
	var alpha := ALPHA_FAR
	if p is Player and p.global_position.distance_to(global_position) <= REVEAL_PX:
		alpha = 1.0 if p.posture == Vision.Posture.CRAWL else ALPHA_WALK
	_sprite.modulate.a = alpha
	_marker.visible = alpha > ALPHA_FAR
	if _marker.visible:
		_marker.modulate.a = alpha
		_marker.queue_redraw()


func _draw_marker() -> void:
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 6.0)
	_marker.draw_circle(Vector2.ZERO, MARK_R, Color(0.16, 0.13, 0.1))
	_marker.draw_arc(Vector2.ZERO, MARK_R, 0.0, TAU, 20, Color(0.95, 0.15, 0.1), 1.5)
	_marker.draw_circle(Vector2.ZERO, 1.5, Color(1.0, 0.35, 0.2))
	_marker.draw_arc(Vector2.ZERO, MARK_R + 3.0 + pulse * 2.0, 0.0, TAU, 24, Color(1.0, 0.2, 0.1, 0.3 + 0.5 * pulse), 1.0)


func marker_shown() -> bool:
	return _marker.visible


func marker_radius() -> float:
	return MARK_R


func visibility() -> float:
	return _sprite.modulate.a


## Explosões próximas também detonam a mina.
func take_damage(_kind: StringName) -> void:
	detonate.call_deferred()


func detonate() -> void:
	if not _armed:
		return
	_armed = false
	remove_from_group("damageable")
	Explosion.spawn(get_parent(), global_position, RADIUS, &"grenade")
	queue_free()
