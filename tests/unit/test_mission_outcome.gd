extends GutTest

const R = MissionOutcome.Result

func test_table():
	assert_eq(MissionOutcome.resolve(false, false, true, true, false), R.SUCCESS)
	assert_eq(MissionOutcome.resolve(false, false, true, false, false), R.FAIL_NO_OBJECTIVE)
	assert_eq(MissionOutcome.resolve(false, true, false, false, false), R.FAIL_ABORT)
	assert_eq(MissionOutcome.resolve(false, false, false, true, true), R.MIA)
	assert_eq(MissionOutcome.resolve(true, false, false, false, false), R.KIA)
	assert_eq(MissionOutcome.resolve(false, false, false, true, false), -1)

func test_same_frame_precedence():
	assert_eq(MissionOutcome.resolve(true, false, true, true, false), R.KIA)
	assert_eq(MissionOutcome.resolve(false, false, true, true, true), R.SUCCESS)
	assert_eq(MissionOutcome.resolve(true, true, false, false, true), R.KIA)

func test_career_end():
	assert_true(MissionOutcome.ends_career(R.MIA))
	assert_true(MissionOutcome.ends_career(R.KIA))
	assert_false(MissionOutcome.ends_career(R.FAIL_ABORT))
	assert_false(MissionOutcome.ends_career(R.FAIL_NO_OBJECTIVE))
	assert_false(MissionOutcome.ends_career(R.SUCCESS))

func test_names():
	assert_eq(MissionOutcome.display_name(R.MIA), "Desaparecido em ação")
	assert_eq(MissionOutcome.display_name(R.SUCCESS), "Missão cumprida")

func test_rescue_ok():
	assert_false(MissionOutcome.rescue_ok(0))
	assert_true(MissionOutcome.rescue_ok(1))
	assert_true(MissionOutcome.rescue_ok(2))
