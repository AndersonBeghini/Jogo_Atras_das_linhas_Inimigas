class_name Career
extends RefCounted
## Uma carreira de soldado: patente, pontos, medalhas e missões cumpridas.

enum Status { ACTIVE, KIA, MIA }

const MAX_NAME_LEN := 20

var name: String = ""
var level: int = Difficulty.Level.VETERANO
var points: int = 0
var medals: Array[String] = []
var completed: Dictionary = {}
var missions_flown: int = 0
var status: int = Status.ACTIVE
var in_progress_mission: String = ""
var revives: int = 0


func rank() -> String:
	return Progression.rank_for(points)


func is_active() -> bool:
	return status == Status.ACTIVE


## Volta à ativa depois de morrer ou desaparecer; pontos e medalhas ficam.
func revive() -> void:
	if status != Status.ACTIVE:
		status = Status.ACTIVE
		revives += 1


func begin_mission(mission_id: String) -> void:
	in_progress_mission = mission_id


func apply_result(mission_id: String, result: int, p_points: int, new_medals: Array[String]) -> void:
	in_progress_mission = ""
	missions_flown += 1
	match result:
		MissionOutcome.Result.SUCCESS:
			points += p_points
			completed[mission_id] = true
			for m in new_medals:
				if not medals.has(m):
					medals.append(m)
		MissionOutcome.Result.KIA:
			status = Status.KIA
		MissionOutcome.Result.MIA:
			status = Status.MIA


static func validate_name(raw: String, existing: Array) -> String:
	var n := raw.strip_edges()
	if n.is_empty():
		return Textos.ERR_NAME_EMPTY
	if n.length() > MAX_NAME_LEN:
		return Textos.ERR_NAME_LONG
	for c in existing:
		if c.status == Status.ACTIVE and c.name.strip_edges().to_lower() == n.to_lower():
			return Textos.ERR_NAME_TAKEN
	return ""


func to_dict() -> Dictionary:
	return {
		"name": name, "level": level, "points": points, "medals": medals.duplicate(),
		"completed": completed.keys(), "missions_flown": missions_flown,
		"status": status, "in_progress_mission": in_progress_mission, "revives": revives,
	}


static func from_dict(d: Dictionary) -> Career:
	var c := Career.new()
	c.name = str(d.get("name", ""))
	c.level = clampi(int(d.get("level", Difficulty.Level.VETERANO)), 0, Difficulty.Level.size() - 1)
	c.points = int(d.get("points", 0))
	for m in d.get("medals", []):
		c.medals.append(str(m))
	for id in d.get("completed", []):
		c.completed[str(id)] = true
	c.missions_flown = int(d.get("missions_flown", 0))
	c.status = clampi(int(d.get("status", Status.ACTIVE)), 0, Status.size() - 1)
	c.in_progress_mission = str(d.get("in_progress_mission", ""))
	c.revives = maxi(int(d.get("revives", 0)), 0)
	return c
