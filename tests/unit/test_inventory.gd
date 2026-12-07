extends GutTest

func test_use_and_pods():
	var inv := Inventory.new()
	inv.grenades = 1
	assert_true(inv.use(&"grenades"))
	assert_false(inv.use(&"grenades"))
	inv.add(PodKit.contents(PodKit.Kit.EXPLOSIVOS))
	assert_eq(inv.time_bombs, 2)
	assert_eq(inv.rockets, 1)
	assert_eq(inv.count(&"time_bombs"), 2)

func test_pod_kits():
	assert_eq(PodKit.contents(PodKit.Kit.MUNICAO), {&"rifle_ammo": 60, &"grenades": 2})
	assert_eq(PodKit.contents(PodKit.Kit.MEDICO), {&"medkits": 2, &"rifle_ammo": 30})
	assert_eq(PodKit.PODS_PER_MISSION, 3)
