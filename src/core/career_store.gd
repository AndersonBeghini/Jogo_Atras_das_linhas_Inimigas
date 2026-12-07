class_name CareerStore
## Gravação das carreiras em JSON. Arquivo ruim é guardado como .corrompido.

const SAVE_VERSION := 1
const DEFAULT_PATH := "user://carreiras.json"


static func save_all(careers: Array, path: String = DEFAULT_PATH) -> Error:
	var data := {"version": SAVE_VERSION, "careers": careers.map(func(c): return c.to_dict())}
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path)


static func load_all(path: String = DEFAULT_PATH) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	var parsed = json.data if json.parse(text) == OK else null
	if not (parsed is Dictionary) or int(parsed.get("version", -1)) != SAVE_VERSION \
			or not (parsed.get("careers") is Array):
		_set_aside(path)
		return []
	var out: Array = []
	var fixed := false
	for d in parsed["careers"]:
		if not (d is Dictionary):
			continue
		var c := Career.from_dict(d)
		# Fechar o jogo no meio da missão conta como missão abortada.
		if c.in_progress_mission != "":
			c.apply_result(c.in_progress_mission, MissionOutcome.Result.FAIL_ABORT, 0, [] as Array[String])
			fixed = true
		out.append(c)
	if fixed:
		save_all(out, path)
	return out


static func _set_aside(path: String) -> void:
	var bad := path + ".corrompido"
	if FileAccess.file_exists(bad):
		DirAccess.remove_absolute(bad)
	DirAccess.rename_absolute(path, bad)
