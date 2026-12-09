class_name Bunker
extends TurretBase
## Bunker de concreto: atira pela fenda. Só cai com explosivo de tempo ou foguete.


func _config() -> Array:
	return [preload("res://assets/sprites/objetos/bunker.png"), Vector2(40, 36), 13.0, 9.0, true]


func _accepts(kind: StringName) -> bool:
	return kind in [&"time_bomb", &"rocket"]


func _fov_deg() -> float:
	return 90.0


func _range() -> float:
	return 240.0


func _fire_at(p: Node2D) -> float:
	_shot(p, Difficulty.enemy_accuracy(level))
	return 1.2
