extends LevelTest
## Lance-grenades MGL en arme principale : il tire des obus explosifs de
## 40 mm (barillet de six), refuse de tirer à moins de 6 m, et le tir libre
## ne part qu'un obus.


func _arm(alpha: Commando) -> void:
	var profile := alpha.profile.duplicate() as OperatorProfile
	profile.primary = &"mgl"
	alpha._apply_profile(profile)
	alpha.ammo_in_magazine = alpha.stats.magazine_size
	alpha.ammo_reserve = alpha.stats.reserve_ammo


func test_mgl_shell_kills_a_target() -> void:
	await load_level()
	var alpha: Commando = node("Units/Alpha")
	_arm(alpha)
	assert_true(alpha.fires_shells())
	assert_eq(alpha.ammo_in_magazine, 6)
	var dummy: Enemy = node("Enemies/TrainingDummy")
	(node("Enemies/Soldier1") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	alpha.global_position = dummy.global_position + Vector3(-14, 0, 0)
	await frames(2)
	alpha.attack(dummy, false)
	assert_gt(await frames_until(func() -> bool: return dummy.is_dead, 600), -1, "abattu par l'obus")
	assert_eq(alpha.ammo_in_magazine, 5, "un seul obus")


func test_mgl_does_not_fire_too_close() -> void:
	await load_level()
	var alpha: Commando = node("Units/Alpha")
	_arm(alpha)
	var soldier: Enemy = node("Enemies/Soldier1")
	soldier.process_mode = Node.PROCESS_MODE_DISABLED
	alpha.global_position = soldier.global_position + Vector3(3, 0, 0)
	await frames(2)
	alpha.attack(soldier, false)
	await frames(180)
	assert_eq(alpha.ammo_in_magazine, 6, "pas de tir à 3 m")
	assert_false(soldier.is_dead)


func test_mgl_free_fire_is_a_single_shell() -> void:
	await load_level()
	var alpha: Commando = node("Units/Alpha")
	_arm(alpha)
	alpha.global_position = Vector3(10, 0, 10)
	await frames(2)
	assert_true(alpha.fire_at(Vector3(10, 0, -5)))
	await frames(240)
	assert_eq(alpha.ammo_in_magazine, 5)


func test_mgl_spares_the_m320_weight() -> void:
	var profile := OperatorProfile.new()
	profile.launcher_grenades = 2
	profile.primary = &"carbine"
	var with_m320 := GearCatalog.load_of(profile) - float(GearCatalog.WEIGHTS[&"carbine"])
	profile.primary = &"mgl"
	var with_mgl := GearCatalog.load_of(profile) - float(GearCatalog.WEIGHTS[&"mgl"])
	assert_almost_eq(with_m320 - with_mgl, GearCatalog.LAUNCHER_WEIGHT, 0.05)
