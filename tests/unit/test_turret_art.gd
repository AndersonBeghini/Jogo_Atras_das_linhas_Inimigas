extends GutTest
## Bunker e ninho em 3/4: o desenho não gira; escolhe a direção mais próxima do facing.


func test_art_dir():
	assert_eq(TurretBase.art_dir(Vector2.DOWN), 0)
	assert_eq(TurretBase.art_dir(Vector2.UP), 1)
	assert_eq(TurretBase.art_dir(Vector2.RIGHT), 2)
	assert_eq(TurretBase.art_dir(Vector2.LEFT), 3)
	assert_eq(TurretBase.art_dir(Vector2(1, 1)), 0)
	assert_eq(TurretBase.art_dir(Vector2(-1, -1)), 1)
	assert_eq(TurretBase.art_dir(Vector2(1, -0.4)), 2)
	assert_eq(TurretBase.art_dir(Vector2(-0.4, 1).normalized()), 0)
