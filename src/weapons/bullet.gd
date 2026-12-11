class_name Bullet
extends Area2D
## Projétil de fuzil/metralhadora. Do jogador: acerta inimigos e alvos. Do inimigo: acerta o jogador.

const SPEED := 400.0
## 3/4: o desenho da bala sai à altura da arma; o nó e o impacto continuam no chão.
const VISUAL_LIFT := 10.0
const PROJ_TEX := preload("res://assets/sprites/objetos/projeteis.png")

var direction := Vector2.RIGHT
var max_range := 220.0
var from_player := true
var _travelled := 0.0
var _ignore: Array[RID] = []
var _origin := Vector2.ZERO


static func spawn(parent: Node, pos: Vector2, dir: Vector2, p_from_player: bool, p_range: float = 220.0) -> Bullet:
	var b := Bullet.new()
	b.direction = dir.normalized()
	b.from_player = p_from_player
	b.max_range = p_range
	parent.add_child(b)
	b.global_position = pos
	b._origin = pos
	return b


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1 | 2
	monitorable = false
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 1.5
	shape.shape = c
	add_child(shape)
	var s := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = PROJ_TEX
	at.region = Rect2(0, 0, 8, 8)
	s.texture = at
	s.rotation = direction.angle()
	s.position.y = -VISUAL_LIFT
	add_child(s)
	# A área não detecta corpos estáticos (ninho, bunker, antena, rocha): o impacto
	# é medido por um raio no trecho percorrido a cada quadro.
	monitoring = false


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	var step := SPEED * delta
	var to := global_position + direction * step
	var hit := Bullet.sweep(self, global_position, to, _ignore)
	while not hit.is_empty():
		global_position = hit.position
		if _on_body(hit.collider):
			queue_free()
			return
		_ignore.append(hit.rid)
		hit = Bullet.sweep(self, global_position, to, _ignore)
	global_position = to
	_travelled += step
	if _travelled >= max_range:
		queue_free()


## Primeiro corpo (mundo ou atores) no segmento from→to, ignorando os RIDs dados.
static func sweep(node: Node2D, from: Vector2, to: Vector2, ignore: Array[RID]) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(from, to, 1 | 2, ignore)
	return node.get_world_2d().direct_space_state.intersect_ray(q)


## Trata o impacto. Retorna true se a bala para aqui.
func _on_body(body: Node) -> bool:
	if body is Player:
		if from_player:
			return false
		var took: bool = body.apply_hit()
		EventLog.write("tiro vindo de %s %s o jogador em %s" % [_origin, "acertou" if took else "não feriu (trincheira)", body.global_position])
		return took
	if body is Prisoner:
		# a bala do jogador não fere prisioneiro; a inimiga fere fora da trincheira
		return false if from_player else body.apply_hit()
	if body is Civilian:
		body.take_damage(&"bullet" if from_player else &"enemy_bullet")
		return true
	if body.is_in_group("enemy"):
		if not from_player:
			return false
		body.take_damage(&"bullet")
		return true
	if body.has_method("take_damage"):
		body.take_damage(&"bullet")
	return true
