class_name WoundState
extends RefCounted
## Ferimentos do soldado: cada tiro fere; ao atingir hits_to_die, morre.

const WOUNDED_SPEED := 0.6

var hits_to_die: int
var wounds: int = 0
var total_hits_taken: int = 0


func _init(p_hits_to_die: int = 2) -> void:
	hits_to_die = p_hits_to_die


func take_hit() -> void:
	if is_dead():
		return
	wounds += 1
	total_hits_taken += 1


func heal() -> bool:
	if is_dead() or wounds == 0:
		return false
	wounds -= 1
	return true


func is_wounded() -> bool:
	return wounds > 0


func is_dead() -> bool:
	return wounds >= hits_to_die


func speed_factor() -> float:
	return WOUNDED_SPEED if is_wounded() else 1.0
