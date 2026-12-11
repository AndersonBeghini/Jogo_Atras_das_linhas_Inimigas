class_name MissionCatalog
## Lista de missões existentes e regra de liberação em sequência.

const THEATERS := ["deserto", "artico", "floresta"]
const THEATER_NAMES := {"deserto": "Deserto", "artico": "Ártico", "floresta": "Floresta"}
const SLOTS_PER_THEATER := 4

## Lista explícita: no .exe exportado não dá para listar a pasta de forma confiável.
const _PATHS := [
	"res://data/missions/treino.tres",
	"res://data/missions/deserto_1.tres",
	"res://data/missions/deserto_2.tres",
	"res://data/missions/deserto_3.tres",
	"res://data/missions/deserto_4.tres",
	"res://data/missions/artico_1.tres",
	"res://data/missions/artico_2.tres",
	"res://data/missions/artico_3.tres",
	"res://data/missions/artico_4.tres",
	"res://data/missions/floresta_1.tres",
	"res://data/missions/floresta_2.tres",
	"res://data/missions/floresta_3.tres",
	"res://data/missions/floresta_4.tres",
]

static var _cache: Array[MissionDef] = []


static func all() -> Array[MissionDef]:
	if _cache.is_empty():
		for p in _PATHS:
			_cache.append(load(p) as MissionDef)
	return _cache


static func get_def(id: String) -> MissionDef:
	for d in all():
		if d.id == id:
			return d
	return null


static func slots_for(theater: String) -> Array:
	var out: Array = []
	for i in range(1, SLOTS_PER_THEATER + 1):
		out.append(get_def("%s_%d" % [theater, i]))
	return out


static func is_unlocked(def: MissionDef, completed: Dictionary) -> bool:
	if def.is_training or def.index <= 1:
		return true
	return completed.has("%s_%d" % [def.theater, def.index - 1])


static func theater_ids() -> Dictionary:
	var out := {}
	for t in THEATERS:
		var ids: Array = []
		for i in range(1, SLOTS_PER_THEATER + 1):
			ids.append("%s_%d" % [t, i])
		out[t] = ids
	return out
