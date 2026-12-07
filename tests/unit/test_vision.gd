extends GutTest

const V = Vision.Posture

func test_cone_and_range():
	assert_true(Vision.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(150, 0), 200, V.WALK, false, false))
	assert_false(Vision.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(-150, 0), 200, V.WALK, false, false))
	assert_false(Vision.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(150, 0), 200, V.CRAWL, false, false))
	assert_true(Vision.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(-15, 0), 200, V.CRAWL, true, false))

func test_edge_of_cone():
	# FOV 100°: 45° dentro, 60° fora
	assert_true(Vision.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(50, 50), 200, V.WALK, false, false))
	assert_false(Vision.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(50, 87), 200, V.WALK, false, false))

func test_trench_only_when_crawling():
	assert_almost_eq(Vision.effective_range(200, V.CRAWL, false, true), 30.0, 0.01)
	assert_almost_eq(Vision.effective_range(200, V.WALK, false, true), 200.0, 0.01)
	assert_almost_eq(Vision.effective_range(200, V.RUN, true, false), 100.0, 0.01)
