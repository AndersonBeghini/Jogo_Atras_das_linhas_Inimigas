class_name MissionClock
extends RefCounted
## Cronômetro regressivo da missão. limit_s <= 0 significa sem limite (treino).

var limit_s: float
var running: bool = false
var _elapsed: float = 0.0


func _init(p_limit_s: float = 0.0) -> void:
	limit_s = p_limit_s


func has_limit() -> bool:
	return limit_s > 0.0


func tick(delta: float) -> void:
	if running:
		_elapsed += delta


func remaining() -> float:
	if not has_limit():
		return INF
	return maxf(limit_s - _elapsed, 0.0)


func is_expired() -> bool:
	return has_limit() and _elapsed >= limit_s


func elapsed_ratio_left() -> float:
	if not has_limit():
		return 1.0
	return remaining() / limit_s
