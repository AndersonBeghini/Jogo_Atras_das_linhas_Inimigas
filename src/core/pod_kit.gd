class_name PodKit
## Conteúdo das cápsulas de suprimento lançadas antes do salto.

enum Kit { MUNICAO, EXPLOSIVOS, MEDICO }

const PODS_PER_MISSION := 3
const DRIFT_PX := 48.0

const _CONTENTS := {
	Kit.MUNICAO: {&"rifle_ammo": 60, &"grenades": 2},
	Kit.EXPLOSIVOS: {&"time_bombs": 2, &"rockets": 1},
	Kit.MEDICO: {&"medkits": 2, &"rifle_ammo": 30},
}
const _NAMES := {Kit.MUNICAO: "Munição", Kit.EXPLOSIVOS: "Explosivos", Kit.MEDICO: "Médico"}
const _DESCRIPTIONS := {
	Kit.MUNICAO: "60 balas e 2 granadas",
	Kit.EXPLOSIVOS: "2 explosivos de tempo e 1 foguete",
	Kit.MEDICO: "2 kits médicos e 30 balas",
}


static func contents(kit: int) -> Dictionary:
	return _CONTENTS[kit].duplicate()


static func display_name(kit: int) -> String:
	return _NAMES[kit]


static func description(kit: int) -> String:
	return _DESCRIPTIONS[kit]
