extends Node
## Effets sonores provisoires, synthétisés au démarrage (bruit filtré,
## bips), en attendant de vrais sons CC0 (M10).
##
## `play_at` joue un son positionnel 3D (bus « SFX ») ; `play_ui` un son
## d'interface non spatialisé (bus « UI »). Les sons sont générés une fois et
## mis en cache.

## Émis à chaque son joué (tests, futurs sous-titres d'accessibilité).
signal played(sound: StringName, position: Vector3)

const MIX_RATE := 22050
## Portée et atténuation des sons 3D (voir l'écouteur de `CameraRig`).
const UNIT_SIZE := 10.0
const MAX_DISTANCE := 60.0
## Nombre maximal de sons 3D simultanés (les plus anciens sont coupés).
const MAX_VOICES := 32
## Boucle des moteurs : durée et fondu enchaîné du raccord (s).
const ENGINE_LOOP := 2.0
const ENGINE_CROSSFADE := 0.25
## Boucle du vent (s).
const WIND_LOOP := 8.0

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer3D] = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 12345
	_build_library()


## À la fermeture du jeu, coupe les sons en cours : sinon le serveur audio
## garde leurs flux et Godot signale des fuites.
func _exit_tree() -> void:
	for player in _voices:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	_voices.clear()


## Joue `sound` à `position` (monde). `pitch_jitter` varie la hauteur pour
## éviter l'effet mitraillette des sons répétés.
func play_at(sound: StringName, position: Vector3, volume_db: float = 0.0, pitch_jitter: float = 0.06) -> void:
	var stream: AudioStream = _streams.get(sound)
	var scene := get_tree().current_scene
	if stream == null or scene == null or not scene.is_inside_tree():
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	player.unit_size = UNIT_SIZE
	player.max_distance = MAX_DISTANCE
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	scene.add_child(player)
	player.global_position = position
	player.finished.connect(_on_voice_finished.bind(player))
	# Libérée avec sa scène (changement de niveau) : on l'oublie aussi.
	player.tree_exiting.connect(_voices.erase.bind(player))
	player.play()
	played.emit(sound, position)
	_voices.append(player)
	if _voices.size() > MAX_VOICES:
		# Variant : la voix a pu être libérée avec la scène précédente.
		var oldest: Variant = _voices.pop_front()
		if is_instance_valid(oldest):
			(oldest as Node).queue_free()


## Joue un son d'interface (bips de sélection, d'ordre…), non spatialisé.
func play_ui(sound: StringName, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"UI"
	# Les sons d'interface jouent aussi en pause (pause tactique, menus).
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	played.emit(sound, Vector3.INF)


## Flux du son `sound` (null s'il n'existe pas), pour un lecteur qui le
## tient lui-même : sons en boucle (moteurs) qui suivent leur source.
func stream(sound: StringName) -> AudioStream:
	return _streams.get(sound)


## Vrai si le son `sound` existe.
func has_sound(sound: StringName) -> bool:
	return _streams.has(sound)


func _on_voice_finished(player: AudioStreamPlayer3D) -> void:
	_voices.erase(player)
	player.queue_free()


# --- Synthèse ---------------------------------------------------------------

func _build_library() -> void:
	# Tir à silencieux (opérateurs) : claquement sourd et bref.
	_streams[&"shot_suppressed"] = _wav(_mix([
		_noise(0.09, 0.001, 0.05, 0.35, 0.9),
		_tone([180.0, 70.0], 0.08, 0.6, 0.002, 0.06),
	]))
	# Ampoule brisée : éclat de verre clair et tintements.
	_streams[&"glass"] = _wav(_mix([
		_noise(0.12, 0.001, 0.06, 1.0, 0.7),
		_tone([3100.0, 2600.0], 0.18, 0.18, 0.001, 0.12),
		_tone([4200.0, 3900.0], 0.25, 0.12, 0.01, 0.2),
	]))
	# Radio : grésillement bref et bip de fin de message.
	_streams[&"radio"] = _wav(_mix([
		_noise(0.32, 0.01, 0.05, 0.55, 0.28),
		_tone([1250.0, 1250.0], 0.09, 0.3, 0.002, 0.02),
	]))
	# Frappe du téléscripteur (transmission, compte rendu) : déclic sec et
	# bref, une note de marteau à peine audible.
	_streams[&"type"] = _wav(_mix([
		_noise(0.022, 0.0005, 0.008, 0.9, 0.45),
		_tone([2300.0, 1900.0], 0.018, 0.12, 0.0005, 0.008),
	]))
	# Tir ennemi (sans silencieux) : détonation et queue.
	_streams[&"shot"] = _wav(_mix([
		_noise(0.35, 0.001, 0.12, 0.8, 1.0),
		_tone([140.0, 45.0], 0.25, 0.8, 0.001, 0.15),
	]))
	# Sirène d'alarme (plateforme, base) : hululement qui monte et redescend.
	_streams[&"siren"] = _wav(_concat([
		_mix([_tone([520.0, 980.0], 1.1, 0.4, 0.05, 3.0), _tone([1040.0, 1960.0], 1.1, 0.12, 0.05, 3.0)]),
		_mix([_tone([980.0, 520.0], 1.1, 0.4, 0.01, 3.0), _tone([1960.0, 1040.0], 1.1, 0.12, 0.01, 3.0)]),
	]))
	# Klaxon de voiture : deux notes tenues, un peu nasillardes.
	_streams[&"horn"] = _wav(_mix([
		_tone([415.0, 415.0], 0.7, 0.32, 0.015, 3.0),
		_tone([523.0, 523.0], 0.7, 0.28, 0.015, 3.0),
		_tone([830.0, 830.0], 0.7, 0.1, 0.015, 3.0),
		_tone([1046.0, 1046.0], 0.7, 0.08, 0.015, 3.0),
	]))
	# Pas : petit frottement grave ; reptation : bruissement plus long.
	_streams[&"step"] = _wav(_noise(0.06, 0.002, 0.03, 0.12, 0.7))
	_streams[&"crawl"] = _wav(_noise(0.22, 0.05, 0.1, 0.18, 0.4))
	# Impact sur un corps, coup de poing ou de crosse, chute d'un corps.
	_streams[&"hit"] = _wav(_mix([
		_noise(0.08, 0.001, 0.04, 0.25, 0.8),
		_tone([110.0, 60.0], 0.1, 0.7, 0.001, 0.06),
	]))
	_streams[&"punch"] = _wav(_mix([
		_noise(0.07, 0.001, 0.03, 0.3, 0.7),
		_tone([150.0, 80.0], 0.08, 0.8, 0.001, 0.05),
	]))
	_streams[&"fall"] = _wav(_mix([
		_noise(0.25, 0.005, 0.12, 0.08, 1.0),
		_tone([70.0, 40.0], 0.3, 0.9, 0.003, 0.15),
	]))
	# Couteau : lame qui tranche (souffle aigu bref).
	_streams[&"knife"] = _wav(_sweep_noise(0.16, 0.6, 0.95, 0.5))
	# Parade : choc sec ; esquive, lancer : souffle.
	_streams[&"block"] = _wav(_mix([
		_noise(0.05, 0.001, 0.02, 0.7, 0.8),
		_tone([900.0, 700.0], 0.06, 0.25, 0.001, 0.03),
	]))
	# Balle arrêtée par un bouclier : impact sec et tintement métallique.
	_streams[&"ricochet"] = _wav(_mix([
		_noise(0.06, 0.001, 0.03, 0.6, 0.9),
		_tone([1900.0, 1500.0], 0.22, 0.3, 0.001, 0.08),
		_tone([3100.0, 2800.0], 0.15, 0.18, 0.001, 0.05),
	]))
	# Balle qui frappe un mur, le sol : claquement sec et poussière ;
	# du bois : choc plus sourd.
	_streams[&"impact"] = _wav(_mix([
		_noise(0.12, 0.001, 0.04, 0.55, 0.9),
		_tone([420.0, 180.0], 0.06, 0.35, 0.001, 0.03),
	]))
	_streams[&"impact_wood"] = _wav(_mix([
		_noise(0.1, 0.001, 0.035, 0.3, 0.8),
		_tone([260.0, 150.0], 0.09, 0.55, 0.001, 0.04),
	]))
	_streams[&"whoosh"] = _wav(_sweep_noise(0.22, 0.1, 0.5, 0.5))
	# Couteau qui tombe au sol : tintement métallique.
	_streams[&"clink"] = _wav(_mix([
		_tone([2400.0, 2300.0], 0.25, 0.35, 0.001, 0.08),
		_tone([3700.0, 3600.0], 0.18, 0.2, 0.001, 0.05),
	]))
	# Rechargement : deux déclics.
	_streams[&"reload"] = _wav(_concat([
		_noise(0.03, 0.001, 0.01, 0.9, 0.7),
		_silence(0.35),
		_noise(0.04, 0.001, 0.015, 0.9, 0.9),
	]))
	# Explosion : souffle grave et long, grondement.
	_streams[&"explosion"] = _wav(_mix([
		_noise(1.3, 0.002, 0.45, 0.45, 1.0),
		_tone([95.0, 28.0], 1.0, 1.0, 0.002, 0.4),
	]))
	# Grenade assourdissante : détonation sèche, très claire, et sifflement.
	_streams[&"bang"] = _wav(_mix([
		_noise(0.5, 0.001, 0.08, 0.95, 1.0),
		_tone([2600.0, 2400.0], 0.6, 0.18, 0.002, 0.4),
		_tone([160.0, 60.0], 0.3, 0.7, 0.001, 0.1),
	]))
	# Départ d'un obus de 40 mm (M320) : « pop » sourd et creux.
	_streams[&"thump"] = _wav(_mix([
		_tone([140.0, 70.0], 0.18, 0.9, 0.001, 0.06),
		_noise(0.12, 0.001, 0.04, 0.25, 0.55),
	]))
	# Taser : claquement sec puis crépitement électrique.
	_streams[&"zap"] = _wav(_concat([
		_noise(0.03, 0.001, 0.015, 0.9, 0.8),
		_mix([_noise(0.45, 0.005, 0.3, 0.95, 0.5), _tone([3200.0, 2900.0], 0.45, 0.12, 0.005, 0.3)]),
	]))
	# Toux d'un garde dans le gaz lacrymogène : deux quintes rauques.
	var hack := _mix([
		_noise(0.16, 0.005, 0.1, 0.35, 0.7),
		_tone([240.0, 170.0], 0.14, 0.3, 0.005, 0.08),
	])
	_streams[&"cough"] = _wav(_concat([hack, _silence(0.09), hack]))
	# Trousse de soins : bande qu'on déchire.
	_streams[&"bandage"] = _wav(_sweep_noise(0.35, 0.3, 0.8, 0.35))
	# Caisse qui frotte au sol.
	_streams[&"scrape"] = _wav(_noise(0.5, 0.05, 0.35, 0.1, 0.6))
	# Alerte : deux bips montants ; méfiance : un bip interrogatif.
	_streams[&"alert"] = _wav(_concat([
		_tone([880.0, 880.0], 0.1, 0.5, 0.005, 0.02),
		_tone([1320.0, 1320.0], 0.16, 0.5, 0.005, 0.05),
	]))
	_streams[&"suspicious"] = _wav(_tone([600.0, 900.0], 0.18, 0.35, 0.01, 0.05))
	# Appel à l'aide d'un ennemi saisi : deux syllabes criées, rauques.
	_streams[&"cry"] = _wav(_mix([
		_concat([_tone([380.0, 520.0], 0.22, 0.4, 0.02, 0.12), _tone([520.0, 340.0], 0.32, 0.4, 0.02, 0.18)]),
		_noise(0.54, 0.02, 0.3, 0.3, 0.12),
	]))
	# Aboiement de chien de garde : deux « wouf » graves et rauques.
	var woof := _mix([
		_tone([330.0, 520.0, 260.0], 0.16, 0.55, 0.004, 0.08),
		_noise(0.16, 0.003, 0.08, 0.45, 0.35),
	])
	_streams[&"bark"] = _wav(_concat([woof, _silence(0.12), woof]))
	# Pied de l'hexapode qui se pose : choc sourd et métallique, puis
	# sifflement bref du vérin.
	_streams[&"stomp"] = _wav(_mix([
		_tone([62.0, 38.0], 0.32, 0.9, 0.002, 0.14),
		_noise(0.18, 0.001, 0.06, 0.2, 0.6),
		_tone([620.0, 540.0], 0.12, 0.08, 0.002, 0.05),
		_concat([_silence(0.08), _sweep_noise(0.16, 0.7, 0.4, 0.12)]),
	]))
	# Moteurs du Mantis, en boucle : grondement sourd, battement grave des
	# panneaux-moteurs et sifflement de turbine (fréquences rondes sur la
	# durée de la boucle, pour un raccord sans claquement).
	var loop := ENGINE_LOOP + ENGINE_CROSSFADE
	_streams[&"engine"] = _wav_loop(_mix([
		_noise(loop, 0.001, 1.0e6, 0.06, 0.9),
		_noise(loop, 0.001, 1.0e6, 0.4, 0.12),
		_throb(loop, 55.0, 4.0, 0.45),
		_throb(loop, 110.0, 4.0, 0.2),
		_tone([640.0, 640.0], loop, 0.07, 0.001, 1.0e6),
		_tone([1290.0, 1290.0], loop, 0.04, 0.001, 1.0e6),
	]), int(ENGINE_CROSSFADE * MIX_RATE))
	# Tuyères du Prometheus, en boucle : grondement profond et soufflé,
	# battement lent, sifflement des ventilateurs des entrées d'air.
	_streams[&"thruster"] = _wav_loop(_mix([
		_noise(loop, 0.001, 1.0e6, 0.04, 1.0),
		_noise(loop, 0.001, 1.0e6, 0.25, 0.22),
		_throb(loop, 36.0, 2.0, 0.4),
		_throb(loop, 72.0, 2.0, 0.15),
		_tone([920.0, 920.0], loop, 0.05, 0.001, 1.0e6),
		_tone([1840.0, 1840.0], loop, 0.025, 0.001, 1.0e6),
	]), int(ENGINE_CROSSFADE * MIX_RATE))
	# Réacteurs du Sky Master, en boucle : grondement large et soufflé des
	# quatre réacteurs, léger battement entre eux, sifflement aigu des
	# soufflantes.
	_streams[&"jet"] = _wav_loop(_mix([
		_noise(loop, 0.001, 1.0e6, 0.06, 0.9),
		_noise(loop, 0.001, 1.0e6, 0.35, 0.3),
		_throb(loop, 48.0, 1.5, 0.3),
		_tone([2400.0, 2400.0], loop, 0.06, 0.001, 1.0e6),
		_tone([3150.0, 3150.0], loop, 0.035, 0.001, 1.0e6),
	]), int(ENGINE_CROSSFADE * MIX_RATE))
	# Proprotors de l'Osprey, en boucle : claquement des pales (trois pales à
	# près de 6,7 tours/s, soit 20 Hz), souffle et sifflement des turbines.
	_streams[&"proprotor"] = _wav_loop(_mix([
		_pulsed_noise(loop, 20.0, 6.0, 0.22, 1.0),
		_throb(loop, 40.0, 20.0, 0.32),
		_noise(loop, 0.001, 1.0e6, 0.5, 0.1),
		_tone([1520.0, 1520.0], loop, 0.035, 0.001, 1.0e6),
	]), int(ENGINE_CROSSFADE * MIX_RATE))
	# Rotors du Black Hawk (DAP), en boucle : claquement sourd du rotor
	# principal (quatre pales à 4,3 tours/s, près de 17,8 Hz), bourdonnement
	# du rotor de queue (80 Hz), sifflement des deux turbines.
	_streams[&"helicopter"] = _wav_loop(_mix([
		_pulsed_noise(loop, 40.0 / loop, 8.0, 0.16, 1.1),
		_throb(loop, 32.0, 40.0 / loop, 0.36),
		_throb(loop, 80.0, 40.0 / loop, 0.12),
		_noise(loop, 0.001, 1.0e6, 0.45, 0.08),
		_tone([1840.0, 1840.0], loop, 0.03, 0.001, 1.0e6),
	]), int(ENGINE_CROSSFADE * MIX_RATE))
	# Claquement des pales sous charge (freinage, virage serré, descente) :
	# coups secs et clairs au rythme du passage des pales, mêlé au son de
	# base selon la charge (`Tiltrotor`).
	_streams[&"proprotor_slap"] = _wav_loop(_mix([
		_pulsed_noise(loop, 20.0, 30.0, 0.55, 1.6),
		_throb(loop, 60.0, 20.0, 0.2),
	]), int(ENGINE_CROSSFADE * MIX_RATE))
	_streams[&"helicopter_slap"] = _wav_loop(_mix([
		_pulsed_noise(loop, 40.0 / loop, 34.0, 0.5, 1.7),
		_throb(loop, 48.0, 40.0 / loop, 0.22),
	]), int(ENGINE_CROSSFADE * MIX_RATE))
	# Diesel du Viper, en boucle : grondement très grave, battement des
	# cylindres (8 Hz sur la boucle : raccord propre), cliquetis sourd et
	# sifflement du turbo.
	_streams[&"diesel"] = _wav_loop(_mix([
		_noise(loop, 0.001, 1.0e6, 0.03, 1.0),
		_throb(loop, 32.0, 8.0, 0.55),
		_throb(loop, 64.0, 8.0, 0.25),
		_pulsed_noise(loop, 8.0 * 4.0, 10.0, 0.12, 0.35),
		_tone([2240.0, 2240.0], loop, 0.025, 0.001, 1.0e6),
	]), int(ENGINE_CROSSFADE * MIX_RATE))
	# Machines d'une plateforme (turbines, compresseur), en boucle :
	# ronronnement grave, bourdonnement électrique et souffle.
	_streams[&"machinery"] = _wav_loop(_mix([
		_noise(loop, 0.001, 1.0e6, 0.05, 0.6),
		_throb(loop, 48.0, 4.0, 0.4),
		_throb(loop, 96.0, 4.0, 0.15),
		_tone([400.0, 400.0], loop, 0.05, 0.001, 1.0e6),
		_tone([1600.0, 1600.0], loop, 0.015, 0.001, 1.0e6),
	]), int(ENGINE_CROSSFADE * MIX_RATE))
	# Vent du large, en boucle de 8 s : souffle sourd qui enfle en rafales
	# (nombre entier de rafales sur la boucle).
	var gusts := _noise(WIND_LOOP + ENGINE_CROSSFADE, 0.001, 1.0e6, 0.03, 0.9)
	var whistle := _noise(WIND_LOOP + ENGINE_CROSSFADE, 0.001, 1.0e6, 0.25, 0.12)
	for i in gusts.size():
		var t := float(i) / MIX_RATE
		var gust := 0.55 + 0.3 * sin(TAU * t / WIND_LOOP) + 0.15 * sin(TAU * 3.0 * t / WIND_LOOP + 1.0)
		gusts[i] = gusts[i] * gust + whistle[i] * gust * gust
	_streams[&"wind"] = _wav_loop(gusts, int(ENGINE_CROSSFADE * MIX_RATE))
	# Cri de mouette : trois appels aigus qui retombent.
	var call := _mix([_tone([2100.0, 1350.0], 0.2, 0.28, 0.01, 0.14), _tone([4200.0, 2700.0], 0.2, 0.06, 0.01, 0.14)])
	_streams[&"gull"] = _wav(_concat([call, _silence(0.09), call, _silence(0.12), call]))
	# Moteur à essence (Sabre, voitures, pick-up), en boucle : ronflement
	# grave, explosions des cylindres (24 Hz sur la boucle : raccord propre),
	# souffle de l'échappement et sifflement léger.
	_streams[&"car_engine"] = _wav_loop(_mix([
		_noise(loop, 0.001, 1.0e6, 0.05, 0.7),
		_throb(loop, 48.0, 24.0, 0.45),
		_throb(loop, 96.0, 24.0, 0.2),
		_pulsed_noise(loop, 24.0, 4.0, 0.2, 0.45),
		_tone([1600.0, 1600.0], loop, 0.015, 0.001, 1.0e6),
	]), int(ENGINE_CROSSFADE * MIX_RATE))
	# Moteur de rotation de la coupole, en boucle : bourdonnement d'engrenage
	# et sifflement électrique.
	_streams[&"turret_motor"] = _wav_loop(_mix([
		_throb(loop, 120.0, 24.0, 0.3),
		_tone([240.0, 240.0], loop, 0.18, 0.001, 1.0e6),
		_tone([880.0, 880.0], loop, 0.06, 0.001, 1.0e6),
		_noise(loop, 0.001, 1.0e6, 0.3, 0.12),
	]), int(ENGINE_CROSSFADE * MIX_RATE))
	# Triple canon du Viper : détonation lourde, souffle grave et claquement
	# de culasse.
	_streams[&"autocannon"] = _wav(_mix([
		_noise(0.7, 0.001, 0.22, 0.5, 1.0),
		_tone([110.0, 32.0], 0.55, 1.0, 0.001, 0.25),
		_concat([_silence(0.12), _noise(0.04, 0.001, 0.015, 0.85, 0.45)]),
	]))
	# Interface : sélection, ordre, action armée.
	_streams[&"select"] = _wav(_tone([1000.0, 1000.0], 0.05, 0.3, 0.003, 0.02))
	_streams[&"order"] = _wav(_concat([
		_tone([700.0, 700.0], 0.045, 0.3, 0.003, 0.015),
		_tone([1050.0, 1050.0], 0.06, 0.3, 0.003, 0.02),
	]))
	_streams[&"arm"] = _wav(_tone([1400.0, 1600.0], 0.05, 0.25, 0.002, 0.02))
	_streams[&"denied"] = _wav(_tone([300.0, 220.0], 0.15, 0.35, 0.005, 0.05))


## Bruit blanc filtré passe-bas (`brightness` de 0, sourd, à 1, clair),
## avec attaque et décroissance exponentielle (`decay` en secondes).
func _noise(duration: float, attack: float, decay: float, brightness: float, gain: float) -> PackedFloat32Array:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var alpha := clampf(brightness, 0.01, 1.0)
	var low := 0.0
	for i in count:
		var t := float(i) / MIX_RATE
		low += alpha * (_rng.randf_range(-1.0, 1.0) - low)
		samples[i] = low * _envelope(t, attack, decay) * gain / sqrt(alpha)
	return samples


## Bruit dont le filtre s'ouvre de `from` à `to` (souffle, lame).
func _sweep_noise(duration: float, from: float, to: float, gain: float) -> PackedFloat32Array:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var low := 0.0
	for i in count:
		var u := float(i) / count
		var alpha := lerpf(from, to, u)
		low += alpha * (_rng.randf_range(-1.0, 1.0) - low)
		samples[i] = low * sin(PI * u) * gain
	return samples


## Bruit dont le volume claque `rate` fois par seconde (pales qui passent),
## d'autant plus sec que `sharpness` est grand.
func _pulsed_noise(duration: float, rate: float, sharpness: float, brightness: float, gain: float) -> PackedFloat32Array:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var alpha := clampf(brightness, 0.01, 1.0)
	var low := 0.0
	for i in count:
		var t := float(i) / MIX_RATE
		low += alpha * (_rng.randf_range(-1.0, 1.0) - low)
		samples[i] = low * pow(0.5 + 0.5 * cos(TAU * rate * t), sharpness) * gain / sqrt(alpha)
	return samples


## Sinus glissant de `freqs[0]` à `freqs[1]` Hz.
func _tone(freqs: Array, duration: float, gain: float, attack: float, decay: float) -> PackedFloat32Array:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / MIX_RATE
		var freq := lerpf(freqs[0], freqs[1], float(i) / count)
		phase += TAU * freq / MIX_RATE
		samples[i] = sin(phase) * _envelope(t, attack, decay) * gain
	return samples


## Sinus de `freq` Hz dont le volume bat à `rate` Hz (moteur qui tourne).
func _throb(duration: float, freq: float, rate: float, gain: float) -> PackedFloat32Array:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / MIX_RATE
		samples[i] = sin(TAU * freq * t) * (0.65 + 0.35 * sin(TAU * rate * t)) * gain
	return samples


func _silence(duration: float) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	samples.resize(int(duration * MIX_RATE))
	return samples


func _envelope(t: float, attack: float, decay: float) -> float:
	if t < attack:
		return t / attack
	return exp(-(t - attack) / maxf(decay, 0.001))


func _mix(parts: Array) -> PackedFloat32Array:
	var length := 0
	for part: PackedFloat32Array in parts:
		length = maxi(length, part.size())
	var out := PackedFloat32Array()
	out.resize(length)
	for part: PackedFloat32Array in parts:
		for i in part.size():
			out[i] += part[i]
	return out


func _concat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for part: PackedFloat32Array in parts:
		out.append_array(part)
	return out


## Convertit en flux 16 bits mono, avec un court fondu de fin ; un son trop
## fort est ramené à une crête de 0,9 au lieu d'être écrêté.
func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var peak := 0.0
	for value in samples:
		peak = maxf(peak, absf(value))
	if peak > 0.9:
		for i in samples.size():
			samples[i] *= 0.9 / peak
	var fade := mini(64, samples.size())
	for i in fade:
		samples[samples.size() - 1 - i] *= float(i) / fade
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream


## Flux en boucle : les `crossfade` derniers échantillons sont fondus dans
## les premiers, la boucle reprend sans raccord audible.
func _wav_loop(samples: PackedFloat32Array, crossfade: int) -> AudioStreamWAV:
	var length := samples.size() - crossfade
	var body := samples.slice(0, length)
	for i in crossfade:
		var w := float(i) / crossfade
		body[i] = samples[i] * w + samples[length + i] * (1.0 - w)
	var peak := 0.0
	for value in body:
		peak = maxf(peak, absf(value))
	if peak > 0.9:
		for i in body.size():
			body[i] *= 0.9 / peak
	var data := PackedByteArray()
	data.resize(body.size() * 2)
	for i in body.size():
		data.encode_s16(i * 2, int(clampf(body[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = body.size()
	return wav
