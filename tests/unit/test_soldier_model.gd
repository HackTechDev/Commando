extends GutTest
## `SoldierModel` : mains, visage et gestes (le modèle est animé par code).

var model: SoldierModel


func before_each() -> void:
	model = SoldierModel.new()
	model.silent = true
	add_child_autofree(model)


## Laisse le modèle s'animer pendant `seconds` secondes simulées.
func _run(seconds: float) -> void:
	for i in int(seconds * 60.0):
		model._process(1.0 / 60.0)


func _finger_curl(shoulder: String) -> float:
	var finger: Node3D = model.find_child(shoulder, true, false).find_child("Finger1", true, false)
	return absf(finger.rotation.z)


func test_fingers_close_on_the_weapon_and_relax_without_it() -> void:
	_run(1.0)
	var holding := _finger_curl("ShoulderR")
	assert_gt(holding, 1.2, "poing serré sur la poignée")
	model.set_armed(false)
	_run(1.0)
	assert_lt(_finger_curl("ShoulderR"), holding * 0.5, "main détendue sans arme")
	model.crate_grip = true
	_run(1.0)
	assert_lt(_finger_curl("ShoulderL"), 0.3, "main ouverte contre la caisse")


func test_eyes_follow_the_target_and_close_when_dead() -> void:
	var lid: Node3D = model.find_child("Eyelid", true, false)
	var iris: Node3D = model.find_child("Iris", true, false)
	var rest := iris.position
	# Cible sur sa gauche (le modèle regarde vers -Z).
	model.look_target = model.global_position + Vector3(-4.0, 1.6, -2.0)
	_run(1.0)
	assert_gt(model.find_child("Head", true, false).rotation.y, 0.3, "tête tournée vers la cible")
	assert_lt(iris.position.x, rest.x, "iris tourné vers la cible")
	model._blink_wait = 100.0
	_run(0.5)
	assert_lt(lid.scale.y, 0.2, "œil ouvert")
	model.is_dead = true
	_run(0.2)
	assert_almost_eq(lid.scale.y, 1.0, 0.01, "yeux fermés une fois mort")


func test_face_shows_effort_and_pain() -> void:
	var outfit := OperatorProfile.defaults(0)
	outfit.balaclava = false
	model.outfit = outfit
	model._rebuild()
	var mouth: Node3D = model.find_child("Mouth", true, false)
	_run(0.5)
	var rest := mouth.scale.y
	model.strike_progress = 0.3
	_run(0.3)
	assert_lt(mouth.scale.y, rest, "lèvres serrées pendant l'effort")
	model.strike_progress = -1.0
	model.grabbed = true
	_run(0.5)
	var lower := mouth.get_node("LowerLip") as Node3D
	assert_lt(lower.position.y, -0.003, "bouche ouverte de douleur : la lèvre inférieure descend")
	assert_true((mouth.get_node("MouthInner") as Node3D).visible, "intérieur de la bouche visible")


func test_clothes_have_folds_and_seams() -> void:
	assert_not_null(model._m_uniform.normal_texture, "relief du tissu")
	assert_true(model._m_uniform.uv1_triplanar, "plaqué sans UV")
	assert_same(model._m_gear.normal_texture, model._m_uniform.normal_texture, "texture générée une seule fois")


func test_specialty_changes_the_silhouette() -> void:
	assert_null(model.find_child("Specialty", true, false), "rien sans spécialité")
	var outfit := OperatorProfile.defaults(0)
	outfit.specialty = &"medic"
	model.outfit = outfit
	model._rebuild()
	assert_not_null(model.find_child("Specialty", true, false), "sac de soins")
	assert_eq(model.find_children("Armband", "", true, false).size(), 2, "brassards aux deux bras")


func test_enemies_have_their_own_kit() -> void:
	var guard := SoldierModel.new()
	guard.operator_helmet = false
	guard.name = "Guard"
	add_child_autofree(guard)
	assert_null(guard.find_child("Balaclava", true, false), "visage découvert")
	assert_not_null(guard.find_child("Face", true, false))
	assert_null(guard.find_child("NvgTube*", true, false), "pas de JVN")
	assert_null(guard.find_child("Backpack", true, false))
	assert_not_null(guard.find_child("Magazine", true, false), "fusil à chargeur courbe")


## Déplace le modèle de `velocity` (repère du modèle) pendant `seconds`.
func _slide(velocity: Vector3, seconds: float) -> void:
	model.move_ratio = velocity.length() / 1.6
	for i in int(seconds * 60.0):
		model.position += velocity / 60.0
		model._process(1.0 / 60.0)


func test_pushed_sideways_or_back_it_steps_instead_of_sliding() -> void:
	_run(0.2)
	_slide(Vector3(1.5, 0.0, 0.0), 0.5)
	var legs_apart: float = absf(model._leg_r.rotation.z) + absf(model._leg_l.rotation.z)
	assert_gt(model._sideways(), 0.9, "déplacement latéral mesuré")
	model._phase = 0.0
	_slide(Vector3(1.5, 0.0, 0.0), 0.4)
	assert_gt(legs_apart + absf(model._leg_r.rotation.z) + absf(model._leg_l.rotation.z), 0.1, "pas chassés")
	var phase: float = model._phase
	_slide(Vector3(0.0, 0.0, 1.5), 0.6)
	assert_gt(model._backward(), 0.9, "recul mesuré")
	assert_lt(model._phase, phase, "foulée à reculons")


func test_pickup_bends_down_then_stands_up() -> void:
	_run(0.5)
	var standing: float = model._hips.position.y
	model.play_pickup()
	_run(SoldierModel.PICKUP_DURATION * 0.5)
	assert_true(model.is_picking_up())
	assert_lt(model._hips.position.y, standing - 0.2, "accroupi pour ramasser")
	_run(1.0)
	assert_false(model.is_picking_up())
	assert_almost_eq(model._hips.position.y, standing, 0.03, "relevé")


func test_unarmed_guard_raises_the_fists() -> void:
	model.set_armed(false)
	_run(0.5)
	var hand: Node3D = model.find_child("ShoulderR", true, false).find_child("Hand", true, false)
	var low := hand.global_position.y
	model.guard_up = true
	_run(1.0)
	assert_gt(hand.global_position.y, low + 0.4, "poings à hauteur du visage")
	assert_gt(_finger_curl("ShoulderR"), 1.2, "poings serrés")


func test_every_primary_weapon_is_modelled() -> void:
	var outfit := OperatorProfile.defaults(0)
	for id: StringName in GearCatalog.PRIMARY:
		outfit.primary = id
		model.outfit = outfit
		assert_not_null(model._rifle_mag, "%s : chargeur" % id)
		assert_lt(model._flash.position.z, -0.4, "%s : bouche du canon devant" % id)
		assert_true(GearCatalog.WEIGHTS.has(id), "%s : poids" % id)


func test_civilian_wears_a_suit_without_military_gear() -> void:
	var civilian := SoldierModel.new()
	civilian.civilian = true
	var vip := Vip.new()
	civilian.outfit = vip.civilian_outfit()
	vip.free()
	add_child_autofree(civilian)
	civilian.set_armed(false)
	assert_not_null(civilian.find_child("Suit", true, false), "costume et cravate")
	for gear in ["Vest", "Backpack", "Radio", "Sidearm", "KneePad", "Balaclava"]:
		assert_null(civilian.find_child(gear, true, false), "pas de %s" % gear)
	assert_same(civilian._m_glove, civilian._m_skin, "mains nues")
	assert_false(civilian._rifle.visible, "sans arme")


## Coupe militaire : tondu partout, dessus plus long ; sous un couvre-chef,
## seul le tondu reste.
func test_military_haircut() -> void:
	var outfit := OperatorProfile.defaults(0)
	outfit.balaclava = false
	outfit.headwear = &"none"
	outfit.hair_style = &"military"
	model.outfit = outfit
	assert_not_null(model.find_child("Hair", true, false), "tondu")
	assert_not_null(model.find_child("HairTop", true, false), "dessus")
	outfit.headwear = &"cap"
	model.outfit = outfit
	assert_not_null(model.find_child("Hair", true, false), "tondu sous la casquette")
	assert_null(model.find_child("HairTop", true, false), "dessus caché")


func test_female_body_is_slimmer_and_beardless() -> void:
	var outfit := OperatorProfile.defaults(0)
	outfit.balaclava = false
	outfit.headwear = &"none"
	outfit.beard = &"full"
	outfit.hair_style = &"long"
	outfit.body = &"female"
	model.outfit = outfit
	assert_true(model._female)
	assert_almost_eq(model._body.scale.y, SoldierModel.FEMALE_SCALE, 0.001, "un peu plus petite")
	assert_null(model.find_child("Beard", true, false), "pas de barbe")
	assert_not_null(model.find_child("LongHair", true, false), "cheveux longs")
	assert_ne((model.find_child("Chest", true, false) as MeshInstance3D).mesh, BodyMesh.torso(false, SoldierModel.TORSO_SPLIT, INF), "buste féminin")
	assert_lt(BodyMesh.torso_front(0.37, 0.066, true), BodyMesh.torso_front(0.37, 0.066, false), "poitrine")
	assert_ne((model.find_child("Face", true, false) as MeshInstance3D).mesh, SoldierModel._head_mesh(false), "visage plus fin")
	assert_eq(OperatorProfile.defaults(1).body, &"female", "Bravo : Inès Morel")
	# Les articulations ne changent pas : les animations restent valables.
	assert_eq(model.find_child("ShoulderR", true, false).position, model._shoulder_position(1.0))
	_run(1.0)
	model.posture = SoldierModel.Posture.PRONE
	_run(2.0)
	assert_false(model.is_changing_posture(), "se couche normalement")


func test_mouth_and_nose_sit_on_the_face() -> void:
	for body: StringName in [&"male", &"female"]:
		for beard: StringName in [&"none", &"stubble", &"full"]:
			var outfit := OperatorProfile.defaults(0)
			outfit.balaclava = false
			outfit.body = body
			outfit.beard = beard
			model.outfit = outfit
			var female := body == &"female"
			var mouth: Node3D = model.find_child("Mouth", true, false)
			var surface := SoldierModel.face_depth(0.0, SoldierModel.MOUTH_HEIGHT, female)
			# Lèvres à moitié enfoncées dans la peau ou dans la barbe.
			assert_between(mouth.position.z, surface - 0.03, surface + 0.006, "%s/%s : bouche contre le visage" % [body, beard])
			var nose := model.find_child("Nose", true, false) as MeshInstance3D
			var box := nose.get_aabb()
			assert_lt(box.position.z, SoldierModel.face_depth(0.0, 0.148, female) - 0.015, "%s : nez saillant" % body)
			assert_gt(box.end.z, SoldierModel.face_depth(0.0, 0.17, female), "%s : nez ancré dans le visage" % body)


func test_switch_to_sidearm_slings_the_rifle_then_draws_the_pistol() -> void:
	var outfit := OperatorProfile.defaults(0)
	outfit.shield = 1
	model.outfit = outfit
	_run(0.5)
	assert_true(model.is_weapon_ready())
	model.sidearm_drawn = true
	model.shield_raised = true
	_run(0.3)
	assert_false(model.is_weapon_ready(), "pas de tir pendant le changement")
	assert_null(model.find_child("SlungPrimary", true, false), "le fusil descend d'abord à la bretelle")
	assert_false(model.is_shield_up(), "le bouclier attend que le fusil ait quitté les mains")
	_run(0.6)
	var slung: Node3D = model.find_child("SlungPrimary", true, false)
	assert_not_null(slung, "fusil pendu à la bretelle")
	assert_true(slung.transform.is_equal_approx(model._rifle_slung), "sur le flanc, là où la bretelle l'a laissé")
	assert_lt(model._draw, 1.0, "le pistolet sort de l'étui")
	_run(1.0)
	assert_true(model.is_weapon_ready(), "pistolet en main")
	assert_true(model.is_shield_up())
	model.sidearm_drawn = false
	model.shield_raised = false
	_run(0.3)
	assert_not_null(model.find_child("SlungPrimary", true, false), "le pistolet rentre d'abord dans l'étui")
	_run(0.4)
	assert_null(model.find_child("SlungPrimary", true, false))
	assert_false(model.is_weapon_ready(), "le fusil remonte de la bretelle")
	_run(1.0)
	assert_true(model.is_weapon_ready(), "fusil en main")


## Tenue Multicam : militaire (pas civile), motif Multicam, protections et
## accessoires des photos de référence.
func test_multicam_outfit_wears_its_protections() -> void:
	var profile := OperatorProfile.new()
	profile.set_clothing(&"multicam")
	assert_false(profile.is_civilian(), "tenue militaire")
	assert_eq(profile.camo, &"multicam")
	var soldier := SoldierModel.new()
	soldier.silent = true
	soldier.outfit = profile
	add_child_autofree(soldier)
	for part in ["NeckGuard", "PelvicGuard", "ArmGuard", "GroinGuard", "BattleBelt", "Watch", "KnuckleGuard", "Magazine", "Vest", "Balaclava"]:
		assert_not_null(soldier.find_child(part, true, false), part)
	assert_null(soldier.find_child("AdminPouch", true, false), "écussons cousus à la place")
	var texture := GearCatalog.camo_texture(&"multicam")
	assert_eq(texture.get_width(), GearCatalog.MULTICAM_SIZE)


## Armure Multicam (`body_armor.glb`) : chaque pièce se retire par son
## interrupteur ; le rabat d'entrejambe se soulève avec la cuisse.
func test_multicam_body_armor() -> void:
	var profile := OperatorProfile.new()
	profile.set_clothing(&"multicam")
	var soldier := SoldierModel.new()
	soldier.silent = true
	soldier.outfit = profile
	add_child_autofree(soldier)
	for part in ["ArmorVest", "NeckGuard", "PelvicGuard", "GroinGuard"]:
		assert_not_null(soldier.find_child(part, true, false), part)
	var groin := soldier.find_child("GroinGuard", true, false) as Node3D
	var leg := soldier.find_child("LegR", true, false) as Node3D
	leg.rotation = Vector3(1.4, 0.0, 0.0)
	soldier._update_groin_guard()
	assert_gt(groin.basis.get_euler().x, 1.2, "la cuisse levée soulève le rabat")
	leg.rotation = Vector3.ZERO
	soldier._update_groin_guard()
	assert_almost_eq(groin.basis.get_euler().x, 0.0, 0.01, "jambe droite : rabat pendant")
	var bare := OperatorProfile.new()
	bare.set_clothing(&"multicam")
	bare.neck_guard = false
	bare.pelvic_guard = false
	bare.groin_guard = false
	var other := SoldierModel.new()
	other.silent = true
	other.outfit = bare
	add_child_autofree(other)
	for part in ["NeckGuard", "PelvicGuard", "GroinGuard"]:
		assert_null(other.find_child(part, true, false), part)
	assert_not_null(other.find_child("ArmorVest", true, false), "le gilet a son propre interrupteur")


## Tenue Multicam de reconnaissance (vidéo de référence) : chapeau de
## brousse, masque grillagé, chèche, harnais sans plaques, sac d'assaut.
func test_recon_outfit_wears_its_kit() -> void:
	var profile := OperatorProfile.new()
	profile.set_clothing(&"recon")
	assert_false(profile.is_civilian(), "tenue militaire")
	assert_eq(profile.camo, &"multicam")
	assert_eq(profile.headwear, &"boonie")
	var soldier := SoldierModel.new()
	soldier.silent = true
	soldier.outfit = profile
	add_child_autofree(soldier)
	for part in ["MeshMask", "Shemagh", "RigPanel", "HangerPouch", "Magazine", "DumpPouch", "NameTape", "VelcroPatch", "Headwear", "Balaclava", "KnuckleGuard"]:
		assert_not_null(soldier.find_child(part, true, false), part)
	var letters := soldier.find_child("NameTapeText", true, false) as MeshInstance3D
	assert_eq((letters.mesh as TextMesh).text, "NEK-666", "bande nominative")
	var bravo := OperatorProfile.defaults(1)
	bravo.set_clothing(&"recon")
	var other := SoldierModel.new()
	other.silent = true
	other.outfit = bravo
	add_child_autofree(other)
	var tape := other.find_child("NameTapeText", true, false) as MeshInstance3D
	assert_eq((tape.mesh as TextMesh).text, "NEK-667", "bande de l'opérateur")
	for part in ["FrontPlate", "NeckGuard", "GroinGuard", "ArmGuard", "Radio"]:
		assert_null(soldier.find_child(part, true, false), "pas de " + part)


## Rotation sur place : arrêté, il piétine (petits pas alternés) tant
## qu'il tourne, puis repose les pieds.
func test_turning_in_place_steps() -> void:
	_run(0.5)
	var rest := [model._leg_l.rotation.x, model._leg_r.rotation.x]
	var lifted := 0.0
	for i in 60:
		model.rotation.y += 2.4 / 60.0
		model._process(1.0 / 60.0)
		lifted = maxf(lifted, maxf(model._leg_l.rotation.x - rest[0], model._leg_r.rotation.x - rest[1]))
	assert_gt(model._turn_step, 0.5, "il piétine en tournant")
	assert_gt(lifted, 0.1, "une jambe se lève")
	_run(1.0)
	assert_lt(model._turn_step, 0.01, "arrêté, il ne piétine plus")
	assert_almost_eq(model._leg_l.rotation.x, rest[0], 0.05, "pied reposé")


func test_body_is_skinned_and_follows_its_joints() -> void:
	var skeleton := model.find_child("Skeleton", true, false) as Skeleton3D
	assert_not_null(skeleton, "squelette des membres")
	assert_eq(skeleton.get_bone_count(), 34, "hanches, buste, tête et milieu du cou ; hanche, genou, épaule, coude et leurs os d'aide, neuf os par main, des deux côtés")
	var skins := skeleton.find_children("*Skin", "MeshInstance3D", false, false)
	assert_eq(skins.size(), 6, "deux jambes, deux bras et deux mains d'un seul tenant")
	assert_not_null(skeleton.get_node_or_null("Pelvis"), "bassin déformé")
	assert_not_null(skeleton.get_node_or_null("Neck"), "cou déformé")
	for node in skins:
		var limb := node as MeshInstance3D
		assert_not_null(limb.skin, "%s : liaison aux os" % limb.name)
		assert_eq(limb.get_skeleton_path(), NodePath(".."), "%s : déformé par le squelette" % limb.name)
	model.posture = SoldierModel.Posture.CROUCHED
	_run(1.0)
	# Chaque os reprend la pose de son pivot, dans le repère du corps.
	var knee := model.find_child("LegL", true, false).get_node("Knee") as Node3D
	var bone := skeleton.find_bone("Hips_LegL_Knee")
	var body := skeleton.get_parent() as Node3D
	var expected := body.global_transform.affine_inverse() * knee.global_transform
	var pose := skeleton.get_bone_global_pose(bone)
	assert_lt(pose.origin.distance_to(expected.origin), 0.001, "os du genou à la place du genou")
	assert_gt(absf(knee.rotation.x), 0.3, "genou plié accroupi")
	# Doigts : l'os du bout suit la phalange, qui se ferme sur l'arme.
	var phalanx := model.find_child("ShoulderR", true, false).find_child("Finger1", true, false).get_node("Phalanx") as Node3D
	var tip := skeleton.find_bone(String(body.get_path_to(phalanx)).replace("/", "_"))
	assert_gt(tip, -1, "os du bout du doigt")
	var phalanx_pose := body.global_transform.affine_inverse() * phalanx.global_transform
	assert_lt(skeleton.get_bone_global_pose(tip).origin.distance_to(phalanx_pose.origin), 0.001, "os à la place de la phalange")
	# Cou : son milieu prend la moitié de la rotation de la tête.
	var head := model.find_child("Head", true, false) as Node3D
	var middle := model.find_child("NeckMid", true, false) as Node3D
	assert_almost_eq(middle.quaternion.get_angle(), head.quaternion.get_angle() * 0.5, 0.01, "milieu du cou à mi-chemin de la tête")


func test_limb_relief_is_mirrored_and_swells_the_deltoid() -> void:
	# Deltoïde : le bras est plus large vers l'extérieur qu'un bras lisse,
	# et les deux côtés sont symétriques.
	var widest := func(mesh: ArrayMesh, y: float) -> float:
		var most := 0.0
		for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(v.y - y) < 0.012:
				most = maxf(most, absf(v.x))
		return most
	var smooth := BodyMesh.skinned_limb(&"arm", 1.0, 0.31, 1.0, 1.0, 0.0, 0.06, 1.0, 1.0, 0.0)
	var right := BodyMesh.skinned_limb(&"arm", 1.0, 0.31, 1.0, 1.0, 0.0, 0.06, 1.0, 1.0, 1.0)
	var left := BodyMesh.skinned_limb(&"arm", -1.0, 0.31, 1.0, 1.0, 0.0, 0.06, 1.0, 1.0, 1.0)
	assert_gt(widest.call(right, -0.05), widest.call(smooth, -0.05) + 0.01, "deltoïde saillant")
	assert_almost_eq(widest.call(left, -0.05), widest.call(right, -0.05), 0.001, "reliefs reflétés")
	assert_gt(BodyMesh.upper_arm_relief(90.0, -0.05, 1.0, 1.0, 1.0), 0.01, "saillie connue pour poser l'équipement")


func test_knee_helper_bone_takes_half_the_bend() -> void:
	var model := SoldierModel.new()
	add_child_autofree(model)
	await wait_frames(2)
	var knee := model.find_child("LegL", true, false).get_node("Knee") as Node3D
	var helper := model.find_child("LegL", true, false).get_node("KneeMid") as Node3D
	model.set_process(false)
	knee.rotation = Vector3(1.2, 0.0, 0.0)
	model.call("_sync_skin")
	assert_almost_eq(helper.quaternion.get_angle(), 0.6, 0.01, "os d'aide du genou à mi-pliure")
	assert_almost_eq(helper.position.distance_to(knee.position), 0.0, 0.0001, "os d'aide sur la jointure")


func test_body_cloth_carries_crease_shade_and_skin_scatters_light() -> void:
	var model := SoldierModel.new()
	model.outfit = OperatorProfile.new()
	add_child_autofree(model)
	await wait_frames(2)
	var leg := model.find_child("LegLSkin", true, false) as MeshInstance3D
	assert_true((leg.material_override as StandardMaterial3D).vertex_color_use_as_albedo, "l'étoffe du corps lit les couleurs de sommet")
	var colors: PackedColorArray = leg.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var darkest := 1.0
	for c: Color in colors:
		darkest = minf(darkest, c.r)
	assert_lt(darkest, 0.7, "creux ombrés (arrière du genou, entrejambe)")
	var skin := model.get("_m_skin") as StandardMaterial3D
	assert_true(skin.subsurf_scatter_enabled and skin.subsurf_scatter_skin_mode, "peau diffusante")


func test_low_poly_head_drives_the_face_surface() -> void:
	# Le visage est la tête à facettes ; ce qui l'épouse lit sa surface.
	var jaw := SoldierModel.jaw_squeeze(false)
	var face := model.find_child("Face", true, false) as MeshInstance3D
	if face:
		assert_eq(face.mesh, LowPolyHead.mesh(model.get("_female"), SoldierModel.jaw_squeeze(model.get("_female"), model.get("_jaw"))), "tête low poly")
	assert_almost_eq(SoldierModel.face_depth(0.036, 0.19), LowPolyHead.depth(0.036, 0.19, false, jaw), 0.0001, "profondeur lue sur les facettes")
	assert_gt(SoldierModel.face_depth(0.036, 0.19), SoldierModel.face_depth(0.036, 0.21) + 0.01, "orbite en retrait sous l'arcade")
	var top := LowPolyHead.point(Vector3.UP, false, jaw)
	assert_almost_eq(top.y, LowPolyHead.TOP.y, 0.003, "sommet du crâne")

