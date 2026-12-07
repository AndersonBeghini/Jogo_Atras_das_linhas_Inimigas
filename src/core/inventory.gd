class_name Inventory
extends RefCounted
## O que o soldado carrega durante a missão.

const ITEMS: Array[StringName] = [&"rifle_ammo", &"grenades", &"time_bombs", &"rockets", &"medkits"]

var rifle_ammo: int = 0
var grenades: int = 0
var time_bombs: int = 0
var rockets: int = 0
var medkits: int = 0


func count(item: StringName) -> int:
	return int(get(item))


func use(item: StringName) -> bool:
	var n := count(item)
	if n <= 0:
		return false
	set(item, n - 1)
	return true


func add(d: Dictionary) -> void:
	for item in d:
		var key := StringName(item)
		if key in ITEMS:
			set(key, count(key) + int(d[item]))
