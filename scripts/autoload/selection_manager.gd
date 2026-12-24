extends Node
## Unités sélectionnées et transmission des ordres.
##
## Ordres simultanés : en mode préparation (`planning`), les ordres donnés
## (déplacement, attaque, tir libre, couteau, lancer, grenade, fumigène, grappin,
## caisse, escalade, pose et mise à feu d'une charge, soins, roulade) ne
## partent pas : chaque unité garde le dernier reçu, et
## `execute_plans` les lance tous ensemble. Les gestes (posture,
## rechargement, changement d'arme, bouclier, arme à l'épaule) se préparent
## aussi, au point où l'unité sera ; l'arrêt, non.
##
## Enchaînements : un ordre préparé touche `queue_order` enfoncée s'ajoute
## à la suite de ceux de l'unité au lieu de les remplacer. À l'exécution,
## chaque unité lance le premier, puis le suivant dès qu'elle n'a plus
## d'ordre en cours ; un ordre refusé arrête son enchaînement, un ordre
## donné directement à l'unité (`cancel_chains`) aussi. `undo_last_order`
## retire la dernière étape préparée.
##
## Signaux (`plan_sync`) : une étape « signal N » ajoutée aux unités
## sélectionnées est un rendez-vous. À l'exécution, chacune s'y arrête
## jusqu'à ce que toutes celles qui ont un signal N l'aient atteint (ou
## soient sorties du jeu) : « Alpha avance, signal ; Bravo signal, tire »
## fait tirer Bravo quand Alpha est arrivé.

signal selection_changed(units: Array[Commando])
## Ordres préparés modifiés (ajout, exécution, abandon).
signal plans_changed
## Mode préparation activé ou désactivé.
signal planning_changed(active: bool)

## Écart entre unités lorsqu'un ordre de déplacement vise plusieurs unités.
const FORMATION_SPACING := 1.1

var selected: Array[Commando] = []
## Mode préparation des ordres simultanés.
var planning: bool = false
## Noms des postures, pour l'étiquette d'un geste préparé.
const POSTURE_NAMES := ["debout", "accroupi", "couché"]
## Délai minimal entre deux ordres d'un enchaînement (s), le temps que
## l'ordre lancé prenne effet.
const CHAIN_STEP_DELAY := 0.25

## Ordres préparés : {Commando: [{"call": Callable, "point": Vector3, "kind": StringName}, …]}.
var _plans: Dictionary = {}
## Enchaînements en cours d'exécution : {Commando: {"queue": Array, "wait": float,
## "sync": clé du signal attendu}}.
var _chains: Dictionary = {}
## Signaux de l'exécution : {clé: {"members": [Commando], "arrived": [Commando]}}.
var _syncs: Dictionary = {}
## Numéro de l'exécution, pour distinguer les signaux de deux exécutions.
var _run: int = 0


## Remplace (ou complète si `additive`) la sélection courante.
func select(units: Array[Commando], additive: bool = false) -> void:
	if not additive:
		for unit in selected:
			if is_instance_valid(unit) and not units.has(unit):
				unit.set_selected(false)
		selected.clear()
	for unit in units:
		if not selected.has(unit) and not unit.is_dead:
			selected.append(unit)
			unit.set_selected(true)
	selection_changed.emit(selected)


## Retire une unité de la sélection (unité morte, par exemple).
func remove(unit: Commando) -> void:
	if selected.has(unit):
		selected.erase(unit)
		unit.set_selected(false)
		selection_changed.emit(selected)


## Vide la sélection.
func clear() -> void:
	select([] as Array[Commando])


## Active ou désactive le mode préparation. Le quitter sans exécuter
## abandonne les ordres préparés.
func set_planning(active: bool) -> void:
	if active == planning:
		return
	planning = active
	if not active and not _plans.is_empty():
		_plans.clear()
		plans_changed.emit()
	planning_changed.emit(planning)


## Enchaînements préparés (voir `_plans`), unités mortes ou retirées exclues.
func planned_chains() -> Dictionary:
	for unit: Commando in _plans.keys():
		if not is_instance_valid(unit) or unit.is_dead:
			_plans.erase(unit)
	return _plans


## Dernier ordre préparé de chaque unité : {Commando: {"call", "point", "kind"}}.
func planned_orders() -> Dictionary:
	var last := {}
	for unit: Commando in planned_chains():
		last[unit] = (_plans[unit] as Array).back()
	return last


## Nombre total d'ordres préparés, enchaînements compris.
func planned_count() -> int:
	var count := 0
	for unit: Commando in planned_chains():
		count += (_plans[unit] as Array).size()
	return count


## Retire le dernier ordre préparé de chaque unité sélectionnée (toutes
## celles qui en ont, si aucune n'est sélectionnée). Renvoie vrai si un
## ordre a été retiré.
func undo_last_order() -> bool:
	var units: Array = selected.filter(func(unit: Commando) -> bool: return planned_chains().has(unit))
	if units.is_empty() and selected.is_empty():
		units = _plans.keys()
	for unit: Commando in units:
		var chain: Array = _plans[unit]
		chain.pop_back()
		if chain.is_empty():
			_plans.erase(unit)
	if not units.is_empty():
		plans_changed.emit()
	return not units.is_empty()


## Vrai si `unit` suit un enchaînement (ordres à lancer, ou le dernier
## pas encore fini).
func is_chaining(unit: Commando) -> bool:
	return _chains.has(unit)


## Abandonne les enchaînements en cours de `units` (ordre donné directement).
func cancel_chains(units: Array[Commando]) -> void:
	for unit in units:
		_drop_chain(unit)


## Étapes restant à lancer des enchaînements en cours : {Commando: Array}.
func running_chains() -> Dictionary:
	var result := {}
	for unit: Commando in _chains:
		if is_instance_valid(unit) and not unit.is_dead:
			result[unit] = _chains[unit]["queue"]
	return result


## Numéro du signal qu'attend `unit` (0 s'il n'en attend pas).
func waiting_signal(unit: Commando) -> int:
	if not is_waiting_signal(unit):
		return 0
	return int(String(_chains[unit]["sync"]).get_slice(":", 1))


## Vrai si `unit` attend un signal (rendez-vous) de son enchaînement.
func is_waiting_signal(unit: Commando) -> bool:
	return _chains.has(unit) and (_chains[unit] as Dictionary).has("sync")


## Lance tous les ordres préparés en même temps et quitte le mode
## préparation. Renvoie le nombre d'ordres acceptés.
func execute_plans() -> int:
	var accepted := 0
	var plans := planned_chains().duplicate()
	_plans.clear()
	planning = false
	_run += 1
	for unit: Commando in plans:
		_drop_chain(unit)
		var queue: Array = (plans[unit] as Array).duplicate()
		for index in queue.size():
			# Numéro d'origine de l'étape, pour l'afficher pendant l'exécution.
			queue[index]["step"] = index + 1
			queue[index]["steps"] = queue.size()
		for order: Dictionary in queue:
			if order["kind"] == &"sync":
				order["key"] = "%d:%d" % [_run, order["sync"]]
				if not _syncs.has(order["key"]):
					_syncs[order["key"]] = {"members": [], "arrived": []}
				_syncs[order["key"]]["members"].append(unit)
		_chains[unit] = {"queue": queue, "wait": 0.0}
	for unit: Commando in plans:
		if _advance(unit, true):
			accepted += 1
	plans_changed.emit()
	planning_changed.emit(false)
	return accepted


## Ajoute une étape « signal » (rendez-vous) à la suite des ordres préparés
## de chaque unité sélectionnée. Renvoie vrai si au moins une l'a reçue.
func plan_sync() -> bool:
	if not planning:
		return false
	var done := false
	for unit in selected:
		if unit.is_dead:
			continue
		var chain: Array = _plans.get(unit, [])
		var number := 1 + chain.filter(func(order: Dictionary) -> bool: return order["kind"] == &"sync").size()
		chain.append({"call": Callable(), "point": _chain_end(unit), "kind": &"sync", "sync": number,
				"label": "signal %d" % number})
		_plans[unit] = chain
		done = true
	if done:
		plans_changed.emit()
	return done


## Donne l'ordre `call` à `unit`, ou le garde pour plus tard en mode
## préparation (`point` : où il mène, pour l'afficher). Renvoie le résultat de
## l'ordre (vrai en préparation).
func _issue(unit: Commando, call: Callable, point: Vector3, kind: StringName, extra: Dictionary = {}) -> bool:
	if planning:
		var order := {"call": call, "point": point, "kind": kind}
		order.merge(extra)
		if _plans.has(unit) and Input.is_action_pressed(&"queue_order"):
			(_plans[unit] as Array).append(order)
		else:
			_plans[unit] = [order]
		plans_changed.emit()
		return true
	_drop_chain(unit)
	var result: Variant = call.call()
	return result if result is bool else true


## Prépare un geste (`call`) de `unit`, là où l'unité sera à ce moment de
## l'enchaînement ; `label` l'étiquette sur la carte.
func _gesture(unit: Commando, call: Callable, kind: StringName, label: String, extra: Dictionary = {}) -> bool:
	if unit.is_dead:
		return false
	extra["label"] = label
	return _issue(unit, call, _planned_end(unit), kind, extra)


## Point où sera `unit` à la fin de ses ordres préparés (si le prochain
## s'y ajoute), sinon sa position. Une attaque à distance ou une mise à feu
## vise un point sans y mener : l'unité est restée où elle était.
func _planned_end(unit: Commando) -> Vector3:
	if Input.is_action_pressed(&"queue_order"):
		return _chain_end(unit)
	return unit.global_position


## Point où sera `unit` à la fin de ses ordres préparés.
func _chain_end(unit: Commando) -> Vector3:
	if _plans.has(unit):
		var chain: Array = _plans[unit]
		for i in range(chain.size() - 1, -1, -1):
			if not chain[i]["kind"] in [&"attack", &"detonate"]:
				return chain[i]["point"]
	return unit.global_position


## Posture qu'aura `unit` à la fin de ses ordres préparés (si le prochain
## s'y ajoute).
func _planned_posture(unit: Commando) -> SoldierModel.Posture:
	if _plans.has(unit) and Input.is_action_pressed(&"queue_order"):
		var chain: Array = _plans[unit]
		for i in range(chain.size() - 1, -1, -1):
			if (chain[i] as Dictionary).has("posture"):
				return chain[i]["posture"]
	return unit.posture


## Lance l'ordre préparé `order` ; vrai s'il est accepté.
func _launch(order: Dictionary) -> bool:
	var result: Variant = (order["call"] as Callable).call()
	return not (result is bool) or result


## Fait avancer les enchaînements : l'ordre suivant part quand l'unité n'a
## plus d'ordre en cours, ou, à un signal, quand tous sont au rendez-vous.
func _process(delta: float) -> void:
	for unit: Commando in _chains.keys():
		if not _chains.has(unit):
			continue
		if not is_instance_valid(unit) or unit.is_dead:
			_drop_chain(unit)
			continue
		var chain: Dictionary = _chains[unit]
		if chain.has("sync"):
			if not _released(chain["sync"]):
				continue
			chain.erase("sync")
		else:
			chain["wait"] = float(chain["wait"]) - delta
			if float(chain["wait"]) > 0.0 or not unit.is_idle() or unit.is_reloading():
				continue
		_advance(unit)


## Passe à l'étape suivante de l'enchaînement de `unit` : lance l'ordre, ou
## arrive au signal. Renvoie faux si l'ordre est refusé (l'enchaînement
## s'arrête, avec le son de refus sauf `quiet`).
func _advance(unit: Commando, quiet: bool = false) -> bool:
	var chain: Dictionary = _chains[unit]
	var queue: Array = chain["queue"]
	if queue.is_empty():
		_drop_chain(unit)
		return true
	var order: Dictionary = queue.pop_front()
	if order["kind"] == &"sync":
		(_syncs[order["key"]]["arrived"] as Array).append(unit)
		chain["sync"] = order["key"]
		return true
	if not _launch(order):
		_drop_chain(unit)
		if not quiet:
			Sfx.play_ui(&"denied")
		return false
	# Le dernier ordre lancé, l'enchaînement dure jusqu'à ce qu'il soit fini
	# (`_process` repasse ici, file vide, quand l'unité est libre).
	chain["wait"] = CHAIN_STEP_DELAY
	return true


## Vrai quand tous les participants du signal `key` y sont arrivés.
func _released(key: String) -> bool:
	var sync: Dictionary = _syncs.get(key, {})
	for unit: Commando in sync.get("members", []):
		if not (sync["arrived"] as Array).has(unit):
			return false
	return true


## Arrête l'enchaînement de `unit` ; les signaux ne l'attendent plus.
func _drop_chain(unit: Commando) -> void:
	_chains.erase(unit)
	for key: String in _syncs:
		(_syncs[key]["members"] as Array).erase(unit)
	if _chains.is_empty():
		_syncs.clear()


## Ordonne aux unités sélectionnées de rejoindre `target` (en formation).
func order_move(target: Vector3, run: bool) -> void:
	var count := selected.size()
	for i in count:
		var offset := Vector3.ZERO
		if count > 1:
			var angle := TAU * float(i) / float(count)
			offset = Vector3(cos(angle), 0.0, sin(angle)) * FORMATION_SPACING
		# Une unité qui tient une caisse la déplace vers le point visé.
		var point := target if selected[i].is_handling_crate() else target + offset
		# À bord d'un Osprey posé : par la porte d'équipage si elle est plus
		# près du point que la rampe.
		var unit := selected[i]
		var aircraft := Tiltrotor.carrying(get_tree(), unit)
		if aircraft and aircraft.crew_door_open():
			_issue(unit, unit.leave_aircraft.bind(aircraft, point, run), point, &"move")
			continue
		_issue(selected[i], selected[i].move_to.bind(point, run), point, &"move")


## Envoie les unités sélectionnées (pas encore à bord) monter dans `sabre`.
## Renvoie vrai si au moins une a obéi.
func order_mount(sabre: Sabre, run: bool) -> bool:
	var any := false
	for unit in selected:
		any = sabre.request_board(unit, run) or any
	return any


## Envoie les unités sélectionnées au pied de la corde de `aircraft` (en vol
## stationnaire), pour y être hélitreuillées. Renvoie vrai si au moins une a
## obéi.
func order_winch(aircraft: Tiltrotor, run: bool) -> bool:
	var any := false
	for unit in selected:
		any = aircraft.request_winch(unit, run) or any
	return any


## Fait embarquer les unités sélectionnées dans la soute de `aircraft`,
## chacune vers sa place assise ; celles pour qui il n'y en a plus restent.
func order_board(aircraft: Tiltrotor, run: bool) -> void:
	for unit in selected:
		var index := aircraft.seat_for(unit)
		if index < 0:
			unit.flash_message("Plus de place à bord")
			continue
		# Par la porte d'équipage si elle est plus proche que la rampe.
		if aircraft.door_is_closer(unit):
			_issue(unit, aircraft.request_door_board.bind(unit, run), aircraft.crew_door_point(), &"move")
			continue
		var point := aircraft.seat_point(index)
		_issue(unit, unit.move_to.bind(point, run), point, &"move")


## Ordonne aux unités sélectionnées une rafale de tir libre sur `target`
## (mur, objet, sol). Renvoie vrai si au moins une a obéi.
func order_fire_at(target: Vector3, run: bool = false) -> bool:
	var any := false
	for unit in selected:
		any = _issue(unit, unit.fire_at.bind(target, run), target, &"attack") or any
	return any


## Envoie l'unité sélectionnée la plus proche de `body` (mains libres) le
## prendre sur les épaules. Renvoie vrai si une unité a obéi.
func order_carry(body: Enemy, run: bool = false) -> bool:
	var best: Commando
	for unit in selected:
		if unit.carried_body != null or unit.is_dead:
			continue
		if best == null or unit.global_position.distance_to(body.global_position) < best.global_position.distance_to(body.global_position):
			best = unit
	if best == null:
		return false
	return _issue(best, best.carry_body.bind(body, run), body.body_center(), &"move")


## Envoie l'unité sélectionnée la plus proche ouvrir, fermer ou crocheter
## la porte `door`. Renvoie vrai si une unité a obéi.
func order_door(door: Door, run: bool = false) -> bool:
	var best: Commando
	for unit in selected:
		if unit.is_dead:
			continue
		if best == null or unit.global_position.distance_to(door.global_position) < best.global_position.distance_to(door.global_position):
			best = unit
	if best == null:
		return false
	return _issue(best, best.use_door.bind(door, run), door.near_side(best.global_position), &"move")


## Les unités sélectionnées qui portent un corps le déposent. Renvoie vrai
## si au moins une l'a fait.
func drop_bodies() -> bool:
	var any := false
	for unit in selected:
		any = unit.drop_body() or any
	return any


## Ordonne aux unités sélectionnées d'attaquer `enemy`.
func order_attack(enemy: Enemy, run: bool) -> void:
	for unit in selected:
		_issue(unit, unit.attack.bind(enemy, run), enemy.global_position, &"attack")


## Confie l'élimination au corps à corps de `enemy` à l'unité sélectionnée
## la plus proche qui peut s'en charger. Renvoie faux si aucune ne le peut.
func order_melee(enemy: Enemy, kind: Commando.MeleeKind, run: bool = false) -> bool:
	var candidates: Array[Commando] = selected.duplicate()
	candidates.sort_custom(func(a: Commando, b: Commando) -> bool:
		return a.global_position.distance_squared_to(enemy.global_position) < b.global_position.distance_squared_to(enemy.global_position))
	for unit in candidates:
		if planning:
			if not unit.is_dead:
				return _issue(unit, unit.melee.bind(enemy, kind, run), enemy.global_position, &"melee")
		elif unit.melee(enemy, kind, run):
			return true
	return false


## Confie un lancer de couteau sur `enemy` à l'unité sélectionnée la plus
## proche qui a encore un couteau. Renvoie faux si aucune ne le peut.
func order_throw(enemy: Enemy, run: bool = false) -> bool:
	var candidates: Array[Commando] = selected.duplicate()
	candidates.sort_custom(func(a: Commando, b: Commando) -> bool:
		return a.global_position.distance_squared_to(enemy.global_position) < b.global_position.distance_squared_to(enemy.global_position))
	for unit in candidates:
		if planning:
			if not unit.is_dead and unit.throwing_knives > 0:
				return _issue(unit, unit.throw_knife.bind(enemy, run), enemy.global_position, &"melee")
		elif unit.throw_knife(enemy, run):
			return true
	return false


## Fait lâcher leur caisse aux unités sélectionnées. Renvoie faux si
## aucune n'en tenait.
func release_crates() -> bool:
	var released := false
	for unit in selected:
		if unit.is_handling_crate():
			unit.release_crate()
			released = true
	return released


## Fait pivoter d'un huitième de tour les caisses tenues par la sélection.
## Renvoie faux si personne n'en tient.
func turn_crates() -> bool:
	var turned := false
	for unit in selected:
		if unit.is_handling_crate():
			(unit._order as CrateHoldOrder).turn()
			turned = true
	return turned


## Confie la caisse `crate` à l'unité sélectionnée la plus proche, qui se
## place du côté le plus proche de `near`. Renvoie faux si aucune ne le peut.
func order_crate(crate: Climbable, near: Vector3) -> bool:
	var candidates: Array[Commando] = selected.duplicate()
	candidates.sort_custom(func(a: Commando, b: Commando) -> bool:
		return a.global_position.distance_squared_to(near) < b.global_position.distance_squared_to(near))
	for unit in candidates:
		if planning:
			if not unit.is_dead:
				return _issue(unit, unit.handle_crate.bind(crate, near), crate.global_position, &"move")
		elif unit.handle_crate(crate, near):
			return true
	return false


## Fait grimper une unité sélectionnée sur `target` ; les autres unités au
## sol se regroupent autour.
func order_climb(target: Climbable, run: bool) -> void:
	var climber_found := false
	var others := 0
	for unit in selected:
		if not climber_found and planning and not unit.is_dead:
			climber_found = _issue(unit, unit.climb.bind(target, run), target.get_top_position(), &"move")
		elif not climber_found and not planning and unit.climb(target, run):
			climber_found = true
		elif unit.perched_on == null:
			# Une unité déjà perchée qui ne peut pas y aller reste où elle est.
			var angle := TAU * float(others) / float(maxi(selected.size() - 1, 1))
			var point := target.global_position + Vector3(cos(angle), 0.0, sin(angle)) * (target.half_extent + FORMATION_SPACING)
			_issue(unit, unit.move_to.bind(point, run), point, &"move")
			others += 1


## Annule le déplacement ou l'attaque des unités sélectionnées.
func stop() -> void:
	cancel_chains(selected)
	for unit in selected:
		unit.stop()


## Arrête les unités sélectionnées qui marchent vers une destination, ou qui
## courent, quel que soit leur but. `only_runners` : celles qui courent
## seulement. Renvoie vrai si au moins une a été arrêtée.
func stop_walkers(only_runners: bool = false) -> bool:
	var stopped := false
	for unit in selected:
		if unit.is_running() or (unit.is_walking() and not only_runners):
			_drop_chain(unit)
			unit.stop()
			stopped = true
	return stopped


## Fait recharger les unités sélectionnées.
func reload() -> void:
	for unit in selected:
		if planning:
			_gesture(unit, unit.reload, &"reload", "rechargement")
		else:
			unit.reload()


## Passe l'arme à la bretelle si au moins une unité sélectionnée l'a en main,
## sinon la fait reprendre en main à toutes.
func toggle_sling() -> void:
	var sling := selected.any(func(unit: Commando) -> bool: return not unit.weapon_slung)
	for unit in selected:
		if planning:
			_gesture(unit, unit.set.bind(&"weapon_slung", sling), &"sling", "arme à l'épaule" if sling else "arme en main")
		else:
			unit.weapon_slung = sling


## Applique une posture à toutes les unités sélectionnées (bascule).
func toggle_posture(posture: SoldierModel.Posture) -> void:
	for unit in selected:
		if not planning:
			unit.toggle_posture(posture)
			continue
		# Bascule par rapport à la posture qu'aura l'unité à ce moment de
		# l'enchaînement ; à l'exécution, elle prend cette posture-là.
		var target := SoldierModel.Posture.STANDING if _planned_posture(unit) == posture else posture
		_gesture(unit, unit.take_posture.bind(target), &"posture", POSTURE_NAMES[target], {"posture": target})


## Confie un lancer de grenade vers `target` à l'unité sélectionnée la plus
## proche qui en a encore. Renvoie faux si aucune ne le peut.
func order_grenade(target: Vector3, run: bool = false) -> bool:
	for unit in _nearest_first(target):
		if planning:
			if not unit.is_dead and unit.grenades > 0:
				return _issue(unit, unit.throw_grenade.bind(target, run), target, &"attack")
		elif unit.throw_grenade(target, run):
			return true
	return false


## Confie un lancer de fumigène vers `target` à l'unité sélectionnée la plus
## proche qui en a encore. Renvoie faux si aucune ne le peut.
func order_smoke(target: Vector3, run: bool = false) -> bool:
	for unit in _nearest_first(target):
		if planning:
			if not unit.is_dead and unit.smoke_grenades > 0:
				return _issue(unit, unit.throw_smoke.bind(target, run), target, &"attack")
		elif unit.throw_smoke(target, run):
			return true
	return false


## Confie le lancer d'une grenade assourdissante vers `target` à l'unité
## sélectionnée la plus proche qui en a une.
func order_stun(target: Vector3, run: bool = false) -> bool:
	for unit in _nearest_first(target):
		if planning:
			if not unit.is_dead and unit.stun_grenades > 0:
				return _issue(unit, unit.throw_stun.bind(target, run), target, &"attack")
		elif unit.throw_stun(target, run):
			return true
	return false


## Confie un tir au lance-grenades M320 (obus `shell`, `Commando.SHELLS`)
## vers `target` à l'unité sélectionnée la plus proche qui a encore de ces
## obus.
func order_launcher(target: Vector3, run: bool = false, shell: StringName = Commando.SHELL_EXPLOSIVE) -> bool:
	for unit in _nearest_first(target):
		if planning:
			if not unit.is_dead and unit.launcher_rounds(shell) > 0:
				return _issue(unit, unit.fire_launcher.bind(target, run, shell), target, &"attack")
		elif unit.fire_launcher(target, run, shell):
			return true
	return false


## Confie le Taser sur `enemy` à l'unité sélectionnée la plus proche qui a
## encore une cartouche.
func order_taser(enemy: Enemy, run: bool = false) -> bool:
	for unit in _nearest_first(enemy.global_position):
		if planning:
			if not unit.is_dead and unit.tasers > 0:
				return _issue(unit, unit.tase.bind(enemy, run), enemy.global_position, &"melee")
		elif unit.tase(enemy, run):
			return true
	return false


## Confie le lancer d'un caillou de diversion vers `target` à l'unité
## sélectionnée la plus proche.
func order_pebble(target: Vector3, run: bool = false) -> bool:
	for unit in _nearest_first(target):
		if planning:
			if not unit.is_dead:
				return _issue(unit, unit.throw_pebble.bind(target, run), target, &"move")
		elif unit.throw_pebble(target, run):
			return true
	return false


## Confie le lancer du grappin vers `target` à l'unité sélectionnée la plus
## proche qui peut y monter. Renvoie faux si aucune ne le peut.
func order_grapple(target: Vector3, run: bool = false) -> bool:
	for unit in _nearest_first(target):
		if planning:
			if not unit.is_dead and unit.grapnels > 0 and unit.grapple_route(target)["ok"]:
				return _issue(unit, unit.grapple.bind(target, run), target, &"move")
		elif unit.grapple(target, run):
			return true
	return false


## Fait poser une charge explosive à la première unité sélectionnée qui en a.
func plant_explosive(timed: bool = false) -> bool:
	for unit in _by_index():
		if planning:
			if not unit.is_dead and unit.explosives > 0:
				return _issue(unit, unit.plant_explosive.bind(timed), unit.global_position, &"plant")
		elif unit.plant_explosive(timed):
			return true
	return false


## Fait sauter les charges posées par les unités sélectionnées. Renvoie leur
## nombre.
func detonate_explosives() -> int:
	var count := 0
	for unit in selected:
		var charges := ExplosiveCharge.planted_by(unit.get_tree(), unit)
		if planning:
			if not charges.is_empty():
				_issue(unit, unit.detonate_explosives, (charges[0] as Node3D).global_position, &"detonate")
				count += charges.size()
		else:
			count += unit.detonate_explosives()
	return count


## Fait soigner le blessé le plus proche par la première unité sélectionnée
## qui a une trousse (et un blessé à portée).
func use_medkit() -> bool:
	for unit in _by_index():
		if planning:
			if not unit.is_dead and unit.medkits > 0:
				return _issue(unit, unit.use_medkit, unit.global_position, &"medkit")
		elif unit.use_medkit():
			return true
	return false


## Brouilleur de drones : le premier opérateur sélectionné qui en a un.
func use_jammer() -> bool:
	for unit in _by_index():
		if not unit.is_dead and unit.jammers > 0:
			return unit.use_jammer()
	if not selected.is_empty():
		selected[0].use_jammer()
	return false


## Fait lever le bouclier aux unités sélectionnées qui en ont un, ou le leur
## fait baisser s'il est déjà levé chez toutes. Renvoie vrai si au moins une
## a obéi.
func toggle_shield() -> bool:
	var carriers := selected.filter(func(unit: Commando) -> bool: return unit.shields > 0)
	var raise := not carriers.all(func(unit: Commando) -> bool: return unit.shield_raised)
	var done := false
	for unit: Commando in carriers:
		if planning:
			done = _gesture(unit, unit.set_shield.bind(raise), &"shield", "bouclier levé" if raise else "bouclier baissé") or done
		else:
			done = unit.set_shield(raise) or done
	return done


## Fait changer d'arme (principale ↔ secondaire) aux unités sélectionnées.
## Roulade de chaque unité sélectionnée vers `toward`. Renvoie vrai si au
## moins une plonge.
func dive(toward: Vector3) -> bool:
	var any := false
	for unit in selected:
		any = _issue(unit, unit.dive.bind(toward), toward, &"dive") or any
	return any


func switch_weapons() -> void:
	for unit in selected:
		if planning:
			_gesture(unit, unit.swap_weapon, &"weapon", "changement d'arme")
		else:
			unit.switch_weapon()


## Allume (ou éteint, si toutes sont allumées) la lampe de l'arme de poing
## des unités sélectionnées qui en ont une. Renvoie faux si aucune.
func toggle_lamps() -> bool:
	var carriers := selected.filter(func(unit: Commando) -> bool: return unit.has_lamp())
	var light := not carriers.all(func(unit: Commando) -> bool: return unit.lamp_on)
	for unit: Commando in carriers:
		if unit.lamp_on != light:
			unit.toggle_lamp()
	return not carriers.is_empty()


func _nearest_first(point: Vector3) -> Array[Commando]:
	var candidates: Array[Commando] = selected.duplicate()
	candidates.sort_custom(func(a: Commando, b: Commando) -> bool:
		return a.global_position.distance_squared_to(point) < b.global_position.distance_squared_to(point))
	return candidates


func _by_index() -> Array[Commando]:
	var candidates: Array[Commando] = selected.duplicate()
	candidates.sort_custom(func(a: Commando, b: Commando) -> bool: return a.unit_index < b.unit_index)
	return candidates


# --- Sauvegarde rapide (`QuickSave`) -------------------------------------------

## Sélection, ordre en cours de chaque opérateur, ordres préparés,
## enchaînements et signaux de la carte `root`, en données.
func save_orders(root: Node) -> Dictionary:
	var data := {"selected": _paths(root, selected), "current": [], "planning": planning,
		"plans": [], "chains": [], "syncs": {}, "run": _run}
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		var call := EnemyErrand.pack_call(unit.current_call(), root) if unit else {}
		if not call.is_empty():
			(data["current"] as Array).append(call)
	for unit: Commando in planned_chains():
		(data["plans"] as Array).append({"unit": String(root.get_path_to(unit)), "queue": _pack_queue(root, _plans[unit])})
	for unit: Commando in running_chains():
		var chain: Dictionary = _chains[unit]
		(data["chains"] as Array).append({"unit": String(root.get_path_to(unit)), "queue": _pack_queue(root, chain["queue"]),
			"wait": chain["wait"], "sync": chain.get("sync", "")})
	for key: String in _syncs:
		data["syncs"][key] = {"members": _paths(root, _syncs[key]["members"]), "arrived": _paths(root, _syncs[key]["arrived"])}
	return data


## Rend ce qu'a donné `save_orders` : les ordres en cours repartent, les
## enchaînements reprennent où ils en étaient.
func load_orders(root: Node, data: Dictionary) -> void:
	_plans.clear()
	_chains.clear()
	_syncs.clear()
	_run = data.get("run", _run)
	for packed: Dictionary in data.get("current", []):
		var call := EnemyErrand.unpack_call(packed, root)
		if call.is_valid():
			call.call()
	for key: String in data.get("syncs", {}):
		var sync: Dictionary = data["syncs"][key]
		_syncs[key] = {"members": _units(root, sync["members"]), "arrived": _units(root, sync["arrived"])}
	for entry: Dictionary in data.get("chains", []):
		var unit := root.get_node_or_null(NodePath(entry["unit"])) as Commando
		if unit == null or unit.is_dead:
			continue
		_chains[unit] = {"queue": _unpack_queue(root, entry["queue"]), "wait": entry["wait"]}
		if entry["sync"] != "":
			_chains[unit]["sync"] = entry["sync"]
	select(_units(root, data.get("selected", [])))
	set_planning(data.get("planning", false))
	for entry: Dictionary in data.get("plans", []):
		var unit := root.get_node_or_null(NodePath(entry["unit"])) as Commando
		var queue := _unpack_queue(root, entry["queue"])
		if unit and not queue.is_empty():
			_plans[unit] = queue
	plans_changed.emit()


func _pack_queue(root: Node, queue: Array) -> Array:
	var packed: Array = []
	for order: Dictionary in queue:
		var copy := order.duplicate()
		copy.erase("call")
		copy["packed"] = EnemyErrand.pack_call(order["call"], root)
		packed.append(copy)
	return packed


## Étapes rendues ; celle dont l'appel ne se retrouve pas est retirée.
func _unpack_queue(root: Node, packed: Array) -> Array:
	var queue: Array = []
	for entry: Dictionary in packed:
		var order := entry.duplicate()
		order.erase("packed")
		order["call"] = EnemyErrand.unpack_call(entry["packed"], root)
		if order["kind"] == &"sync" or (order["call"] as Callable).is_valid():
			queue.append(order)
	return queue


func _paths(root: Node, units: Array) -> Array[String]:
	var paths: Array[String] = []
	for unit: Variant in units:
		if is_instance_valid(unit) and root.is_ancestor_of(unit):
			paths.append(String(root.get_path_to(unit)))
	return paths


func _units(root: Node, paths: Array) -> Array[Commando]:
	var units: Array[Commando] = []
	for path: String in paths:
		var unit := root.get_node_or_null(NodePath(path)) as Commando
		if unit and not unit.is_dead:
			units.append(unit)
	return units
