class_name MgNest
extends TurretBase
## Ninho de metralhadora: rajadas num arco de 60°. Só cai com granada, explosivo ou foguete.

const BURST := 5
const BURST_GAP := 0.1
const PAUSE := 1.5


func _config() -> Array:
	return [preload("res://assets/sprites/objetos/ninho.png"), Vector2(32, 28), 9.0, 9.0, false]


func _accepts(kind: StringName) -> bool:
	return kind in [&"grenade", &"time_bomb", &"rocket"]


func _fov_deg() -> float:
	return 60.0


func _range() -> float:
	return 220.0


func _fire_at(p: Node2D) -> float:
	_burst(p)
	return BURST * BURST_GAP + PAUSE


func _burst(p: Node2D) -> void:
	for i in BURST:
		if destroyed or not is_instance_valid(p) or (p is Player and p.is_dead()) or (p is Prisoner and p.dead):
			return
		_shot(p, Difficulty.enemy_accuracy(level) * 0.6)
		await get_tree().create_timer(BURST_GAP, false).timeout
