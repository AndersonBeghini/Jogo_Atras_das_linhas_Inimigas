class_name Explosion
extends Node2D
## Explosão: dano em área, ruído, fumaça, fogo, clarão e tremor de câmera.

const SMOKE := preload("res://assets/sprites/particulas/fumaca.png")
const FIRE := preload("res://assets/sprites/particulas/fogo.png")
const SPARK := preload("res://assets/sprites/particulas/faisca.png")

var radius := 32.0
var kind: StringName = &"grenade"


static func spawn(parent: Node, pos: Vector2, p_radius: float, p_kind: StringName) -> Explosion:
	var e := Explosion.new()
	e.radius = p_radius
	e.kind = p_kind
	# A posição precisa estar certa antes do _ready, que aplica o dano.
	e.position = parent.to_local(pos) if parent is Node2D else pos
	parent.add_child(e)
	return e


func _ready() -> void:
	z_index = 5
	var p = get_tree().get_first_node_in_group("player")
	EventLog.write("explosão %s (raio %d) em %s; jogador a %s px" % [kind, radius, global_position,
		"%.0f" % p.global_position.distance_to(global_position) if p is Node2D else "?"])
	_damage()
	NoiseBus.emit_from(self, global_position, NoiseBus.EXPLOSION)
	Sfx.play(self, "res://assets/sfx/explosao.ogg", global_position, 2.0)
	for cam in get_tree().get_nodes_in_group("camera_shake"):
		cam.shake(radius / 8.0)
	_effects()
	get_tree().create_timer(2.0, false).timeout.connect(queue_free)


func _damage() -> void:
	for n in get_tree().get_nodes_in_group("damageable"):
		if n == null or not is_instance_valid(n) or not (n is Node2D):
			continue
		var d: float = n.global_position.distance_to(global_position)
		if d > radius + _extent(n):
			continue
		if n is Player:
			# perto do centro é fatal; na borda, um ferimento
			var hits: int = n.wounds.hits_to_die if d <= radius * 0.5 else 1
			n.apply_explosion(hits)
		elif n.has_method("take_damage"):
			n.take_damage(kind)


func _extent(n: Node) -> float:
	return n.get("hit_extent") if n.get("hit_extent") != null else 0.0


## 3/4: fogo, fumaça e faíscas centrados um pouco acima do chão; a marca fica no chão.
const EFFECT_LIFT := Vector2(0, -6)


func _effects() -> void:
	var fire := CPUParticles2D.new()
	fire.texture = FIRE
	fire.amount = 14
	fire.lifetime = 0.45
	fire.one_shot = true
	fire.explosiveness = 0.95
	fire.spread = 180.0
	fire.initial_velocity_min = radius * 0.8
	fire.initial_velocity_max = radius * 2.2
	fire.gravity = Vector2.ZERO
	fire.damping_min = 60.0
	fire.damping_max = 90.0
	fire.scale_amount_min = radius / 64.0
	fire.scale_amount_max = radius / 32.0
	fire.color_ramp = _ramp([Color(1, 0.95, 0.6), Color(1, 0.55, 0.15), Color(0.4, 0.15, 0.05, 0)])
	fire.position = EFFECT_LIFT
	add_child(fire)
	fire.emitting = true
	var smoke := CPUParticles2D.new()
	smoke.texture = SMOKE
	smoke.amount = 10
	smoke.lifetime = 1.6
	smoke.one_shot = true
	smoke.explosiveness = 0.8
	smoke.spread = 180.0
	smoke.initial_velocity_min = 8.0
	smoke.initial_velocity_max = radius
	smoke.gravity = Vector2(0, -6)
	smoke.damping_min = 10.0
	smoke.damping_max = 20.0
	smoke.scale_amount_min = radius / 40.0
	smoke.scale_amount_max = radius / 20.0
	smoke.color_ramp = _ramp([Color(0.35, 0.32, 0.3, 0.9), Color(0.5, 0.47, 0.44, 0.5), Color(0.6, 0.58, 0.55, 0)])
	smoke.z_index = 1
	smoke.position = EFFECT_LIFT
	add_child(smoke)
	smoke.emitting = true
	var sparks := CPUParticles2D.new()
	sparks.texture = SPARK
	sparks.amount = 12
	sparks.lifetime = 0.35
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.spread = 180.0
	sparks.initial_velocity_min = radius * 2.0
	sparks.initial_velocity_max = radius * 4.0
	sparks.gravity = Vector2.ZERO
	sparks.scale_amount_min = 0.15
	sparks.scale_amount_max = 0.3
	sparks.color = Color(1, 0.85, 0.4)
	sparks.position = EFFECT_LIFT
	add_child(sparks)
	sparks.emitting = true
	# clarão
	var light := PointLight2D.new()
	light.texture = _light_texture()
	light.texture_scale = radius / 16.0
	light.color = Color(1, 0.7, 0.35)
	light.energy = 2.0
	add_child(light)
	var tw := create_tween()
	tw.tween_property(light, "energy", 0.0, 0.5)
	# marca no chão
	var scorch := Sprite2D.new()
	scorch.texture = SMOKE
	scorch.modulate = Color(0.1, 0.08, 0.06, 0.55)
	scorch.scale = Vector2.ONE * radius / 18.0
	scorch.z_index = -4
	scorch.z_as_relative = false
	get_parent().add_child.call_deferred(scorch)
	scorch.set_deferred("global_position", global_position)


static func _ramp(colors: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray(colors)
	return g


static var _light_tex: Texture2D


static func _light_texture() -> Texture2D:
	if _light_tex == null:
		var gt := GradientTexture2D.new()
		gt.width = 64
		gt.height = 64
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		gt.gradient = g
		_light_tex = gt
	return _light_tex
