extends GutTest

const P := "user://test_carreiras.json"

func after_each():
	for f in [P, P + ".corrompido", P + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)

func _write(text: String) -> void:
	var f := FileAccess.open(P, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func test_missing_file_is_empty():
	assert_eq(CareerStore.load_all(P), [])

func test_roundtrip():
	var c := Career.new()
	c.name = "Ana"
	assert_eq(CareerStore.save_all([c], P), OK)
	assert_eq(CareerStore.load_all(P)[0].name, "Ana")
	assert_false(FileAccess.file_exists(P + ".tmp"))

func test_corrupted_file_is_kept_aside():
	_write("{lixo")
	assert_eq(CareerStore.load_all(P), [])
	assert_true(FileAccess.file_exists(P + ".corrompido"))

func test_wrong_version_is_kept_aside():
	_write('{"version":99,"careers":[]}')
	assert_eq(CareerStore.load_all(P), [])
	assert_true(FileAccess.file_exists(P + ".corrompido"))

func test_wrong_shape_is_kept_aside():
	_write('[1,2,3]')
	assert_eq(CareerStore.load_all(P), [])
	assert_true(FileAccess.file_exists(P + ".corrompido"))

func test_quit_mid_mission_counts_as_abort():
	var c := Career.new()
	c.name = "Ana"
	c.begin_mission("deserto_1")
	CareerStore.save_all([c], P)
	var loaded: Career = CareerStore.load_all(P)[0]
	assert_eq(loaded.in_progress_mission, "")
	assert_eq(loaded.missions_flown, 1)
	assert_eq(loaded.status, Career.Status.ACTIVE)
	# e o ajuste foi gravado
	var again: Career = CareerStore.load_all(P)[0]
	assert_eq(again.missions_flown, 1)
