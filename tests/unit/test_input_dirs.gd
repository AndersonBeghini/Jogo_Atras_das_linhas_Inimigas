extends GutTest

func test_snap():
	assert_eq(InputDirs.to_8dir(Vector2(0.1, 0.1)), Vector2.ZERO)
	assert_eq(InputDirs.to_8dir(Vector2(1, 0.2)), Vector2.RIGHT)
	assert_true(InputDirs.to_8dir(Vector2(0.9, 0.8)).is_equal_approx(Vector2(1, 1).normalized()))
	assert_true(InputDirs.to_8dir(Vector2(-0.1, -1)).is_equal_approx(Vector2.UP))

func test_index():
	assert_eq(InputDirs.dir_index(Vector2.RIGHT), 0)
	assert_eq(InputDirs.dir_index(Vector2(1, 1)), 1)
	assert_eq(InputDirs.dir_index(Vector2.DOWN), 2)
	assert_eq(InputDirs.dir_index(Vector2.LEFT), 4)
	assert_eq(InputDirs.dir_index(Vector2.UP), 6)
	assert_eq(InputDirs.dir_index(Vector2(1, -1)), 7)
