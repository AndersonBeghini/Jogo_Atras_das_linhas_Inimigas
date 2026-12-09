class_name Loadout
extends RefCounted
## Carga escolhida no planejamento. Cada item ocupa espaço; a capacidade vem da dificuldade.

const COST := {&"rifle_mag": 1, &"grenades": 1, &"time_bombs": 2, &"rockets": 3, &"medkits": 1}
const ROUNDS_PER_MAG := 30
const ORDER: Array[StringName] = [&"rifle_mag", &"grenades", &"time_bombs", &"rockets", &"medkits"]

var counts: Dictionary = {&"rifle_mag": 0, &"grenades": 0, &"time_bombs": 0, &"rockets": 0, &"medkits": 0}


func used_capacity() -> int:
	var total := 0
	for k in counts:
		total += int(counts[k]) * int(COST[k])
	return total


func fits(capacity: int) -> bool:
	return used_capacity() <= capacity


func to_inventory() -> Inventory:
	var inv := Inventory.new()
	inv.rifle_ammo = int(counts[&"rifle_mag"]) * ROUNDS_PER_MAG
	inv.grenades = int(counts[&"grenades"])
	inv.time_bombs = int(counts[&"time_bombs"])
	inv.rockets = int(counts[&"rockets"])
	inv.medkits = int(counts[&"medkits"])
	return inv


func warnings(objective_type: int, bombs_needed: int = 1) -> Array[String]:
	var out: Array[String] = []
	var bombs := int(counts[&"time_bombs"])
	if objective_type == MissionDef.Objective.DESTROY:
		if bombs == 0:
			out.append(Textos.WARN_NO_BOMB)
		elif bombs < bombs_needed:
			out.append(Textos.WARN_FEW_BOMBS % bombs_needed)
	return out


static func default_for(capacity: int) -> Loadout:
	var l := Loadout.new()
	if capacity >= 18:
		l.counts = {&"rifle_mag": 7, &"grenades": 3, &"time_bombs": 2, &"rockets": 1, &"medkits": 1}
	else:
		l.counts = {&"rifle_mag": 4, &"grenades": 2, &"time_bombs": 1, &"rockets": 1, &"medkits": 1}
	# Completa o espaço que sobrar com carregadores.
	l.counts[&"rifle_mag"] += maxi(capacity - l.used_capacity(), 0)
	return l
