class_name ViperSounds
extends RefCounted
## Sons propres du Viper (le nôtre et l'ennemi) : diesel grave en boucle, au
## ralenti à l'arrêt et plus fort et plus aigu en route ; moteur de la
## coupole, qui ne tourne que lorsqu'elle pivote. Le coup du triple canon
## est joué par l'arme elle-même (`Sfx` « autocannon »).

## Diesel : portée (m), volume (dB) et hauteur au ralenti et en route ;
## vitesse du changement de régime (par s).
const ENGINE_RANGE := 90.0
const ENGINE_IDLE_DB := -8.0
const ENGINE_DRIVE_DB := 2.0
const ENGINE_IDLE_PITCH := 0.8
const ENGINE_DRIVE_PITCH := 1.1
const ENGINE_RATE := 1.5
## Coupole : vitesse de cap (rad/s) au-dessus de laquelle le moteur tourne ;
## volume (dB) ; hauteur au repos et gain par rad/s.
const MOTOR_THRESHOLD := 0.05
const MOTOR_DB := -2.0
const MOTOR_PITCH := 0.8
const MOTOR_PITCH_GAIN := 0.6
## Le moteur tourne encore ce temps (s) après le dernier mouvement : la
## coupole avance par à-coups d'une image à l'autre.
const MOTOR_HOLD := 0.25
## Silence (dB) avant d'arrêter un son qui s'éteint.
const SILENT_DB := -40.0

var engine: AudioStreamPlayer3D
var motor: AudioStreamPlayer3D
var _load: float = 0.0
var _last_yaw: float = INF
var _motor_hold: float = 0.0
var _motor_rate: float = 0.0


## Lecteurs posés sur `vehicle` (rien dans l'éditeur ni sans `Sfx`).
func _init(vehicle: Node3D) -> void:
	var sfx := vehicle.get_node_or_null(^"/root/Sfx")
	if Engine.is_editor_hint() or sfx == null:
		return
	engine = _player(vehicle, "EngineSound", sfx.stream(&"diesel"), Vector3(0.0, 5.5, 9.0), 30.0, ENGINE_RANGE)
	motor = _player(vehicle, "TurretMotor", sfx.stream(&"turret_motor"), ViperModel.TURRET_PIVOT, 10.0, 50.0)


func _player(vehicle: Node3D, node_name: String, stream: AudioStream, at: Vector3, unit_size: float, reach: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.name = node_name
	player.stream = stream
	player.bus = &"SFX"
	player.position = at
	player.unit_size = unit_size
	player.max_distance = reach
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player.volume_db = SILENT_DB
	vehicle.add_child(player)
	return player


## `running` : moteur en marche ; `moving` : en route ; `turret_yaw` : cap
## de la coupole (rad).
func update(delta: float, running: bool, moving: bool, turret_yaw: float) -> void:
	if engine == null or not is_instance_valid(engine):
		return
	_load = move_toward(_load, 1.0 if moving else 0.0, delta * ENGINE_RATE)
	var volume := lerpf(ENGINE_IDLE_DB, ENGINE_DRIVE_DB, _load) if running else SILENT_DB
	engine.pitch_scale = lerpf(ENGINE_IDLE_PITCH, ENGINE_DRIVE_PITCH, _load)
	_fade(engine, volume, delta * 20.0)
	var rate := 0.0
	if _last_yaw != INF and delta > 0.0:
		rate = absf(wrapf(turret_yaw - _last_yaw, -PI, PI)) / delta
	_last_yaw = turret_yaw
	if running and rate > MOTOR_THRESHOLD:
		_motor_hold = MOTOR_HOLD
		_motor_rate = rate
	else:
		_motor_hold = maxf(_motor_hold - delta, 0.0)
	motor.pitch_scale = MOTOR_PITCH + minf(_motor_rate, 1.5) * MOTOR_PITCH_GAIN
	_fade(motor, MOTOR_DB if _motor_hold > 0.0 else SILENT_DB, delta * 120.0)


## Tout se tait (épave).
func stop() -> void:
	for player in [engine, motor]:
		if player and is_instance_valid(player):
			player.stop()


## Rapproche le volume de `target` (dB par appel au plus `step`) ; joue ou
## arrête le son selon qu'il est audible.
func _fade(player: AudioStreamPlayer3D, target: float, step: float) -> void:
	player.volume_db = move_toward(player.volume_db, target, step)
	if target > SILENT_DB and not player.playing:
		player.play()
	elif target <= SILENT_DB and player.volume_db <= SILENT_DB + 0.1 and player.playing:
		player.stop()
