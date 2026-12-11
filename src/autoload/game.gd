extends Node
## Estado da sessão: carreiras, carreira atual, missão escolhida, carga e cápsulas planejadas.

var save_path: String = CareerStore.DEFAULT_PATH
var careers: Array = []
var current: Career
var mission: MissionDef
var loadout: Loadout
## Kits das cápsulas (PodKit.Kit) na ordem em que o avião os lança.
var pod_plan: Array = []
## Último resultado: result, points, medals, rank_before, rank_after, career_over
var last_report: Dictionary = {}


func _ready() -> void:
	careers = CareerStore.load_all(save_path)


func save() -> void:
	CareerStore.save_all(careers, save_path)


func active_careers() -> Array:
	return careers.filter(func(c): return c.is_active())


func fallen_careers() -> Array:
	return careers.filter(func(c): return not c.is_active())


func create_career(p_name: String, level: int) -> Career:
	var c := Career.new()
	c.name = p_name.strip_edges()
	c.level = level
	careers.append(c)
	save()
	return c


func delete_career(c: Career) -> void:
	careers.erase(c)
	if current == c:
		current = null
	save()


## Prepara a missão para a carreira atual: carga padrão e cápsulas vazias.
func choose_mission(def: MissionDef) -> void:
	mission = def
	var cap := Difficulty.carry_capacity(current.level if current else Difficulty.Level.VETERANO)
	loadout = Loadout.default_for(cap)
	pod_plan = []


## Revive o soldado atual e prepara de novo a mesma missão (carga e cápsulas zeradas).
func revive_current() -> void:
	if current == null:
		return
	current.revive()
	save()
	if mission:
		choose_mission(mission)


func start_mission() -> void:
	if current and mission and not mission.is_training:
		current.begin_mission(mission.id)
		save()
	_go(&"mission")


func finish_mission(result: int, stats: Dictionary) -> void:
	record_result(result, stats)
	show_result()


## Aplica o resultado à carreira e salva na hora (sem trocar de tela).
func record_result(result: int, stats: Dictionary) -> void:
	var c := current
	var rank_before := c.rank()
	var pts := 0
	var medals: Array[String] = []
	var civilians := int(stats.get("civilians_hit", 0))
	var penalty := 0
	if result == MissionOutcome.Result.SUCCESS:
		var repeat := c.completed.has(stats.get("mission_id", ""))
		var base := mission.base_points if mission else 0
		var ratio := float(stats.get("time_left_ratio", 0.0))
		pts = Progression.mission_points(base, c.level, ratio, repeat, civilians)
		penalty = Progression.mission_points(base, c.level, ratio, repeat) - pts
		var after := c.completed.duplicate()
		after[stats.get("mission_id", "")] = true
		for m in Progression.medals_for(stats, after, MissionCatalog.theater_ids()):
			if not c.medals.has(m):
				medals.append(m)
	c.apply_result(stats.get("mission_id", ""), result, pts, medals)
	save()
	last_report = {
		"result": result, "points": pts, "medals": medals,
		"rank_before": rank_before, "rank_after": c.rank(),
		"career_over": MissionOutcome.ends_career(result),
		"civilians_hit": civilians if result == MissionOutcome.Result.SUCCESS else 0,
		"civilian_penalty": penalty,
	}


func show_result() -> void:
	_go(&"result")


func _go(screen: StringName) -> void:
	var r := get_node_or_null(^"/root/Router")
	if r:
		r.go(screen)
