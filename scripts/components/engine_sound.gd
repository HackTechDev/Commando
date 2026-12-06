class_name EngineSound
extends RefCounted
## Bruit de moteur d'un véhicule à roues (Sabre, MRAP, voiture de la
## circulation, pick-up ennemi) : un son `Sfx` en boucle posé sur le
## véhicule, au ralenti quand le moteur tourne à l'arrêt, plus fort et plus
## aigu à mesure que le véhicule prend de la vitesse (vitesse mesurée d'une
## image à l'autre, rapportée à `top_speed`). Moteur coupé : il s'éteint en
## fondu. Le Viper a ses propres sons (`ViperSounds`).

## Volume (dB) et hauteur au ralenti et à pleine vitesse ; vitesse du
## changement de régime (par s).
var idle_db: float = -12.0
var drive_db: float = 0.0
var idle_pitch: float = 0.8
var drive_pitch: float = 1.25
const RATE := 2.0
## Silence (dB) avant d'arrêter le son.
const SILENT_DB := -40.0

var player: AudioStreamPlayer3D
## Vitesse (m/s) du plein régime.
var top_speed: float = 8.0
var _vehicle: Node3D
var _last := Vector3.INF
var _load: float = 0.0


## Son `sound` sur `vehicle`, à `at` (repère du véhicule), entendu jusqu'à
## `reach` m ; rien dans l'éditeur ni sans `Sfx`.
func _init(vehicle: Node3D, sound: StringName, at: Vector3, top: float, reach: float = 70.0) -> void:
	_vehicle = vehicle
	top_speed = top
	var sfx := vehicle.get_node_or_null(^"/root/Sfx")
	if Engine.is_editor_hint() or sfx == null or not sfx.has_sound(sound):
		return
	player = AudioStreamPlayer3D.new()
	player.name = "EngineSound"
	player.stream = sfx.stream(sound)
	player.bus = &"SFX"
	player.position = at
	player.unit_size = 14.0
	player.max_distance = reach
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player.volume_db = SILENT_DB
	vehicle.add_child(player)


## Règle les volumes et hauteurs (dB, facteurs).
func tune(idle_volume: float, drive_volume: float, idle_scale: float, drive_scale: float) -> EngineSound:
	idle_db = idle_volume
	drive_db = drive_volume
	idle_pitch = idle_scale
	drive_pitch = drive_scale
	return self


## Régime (0 au ralenti, 1 à pleine vitesse).
func engine_load() -> float:
	return _load


## À chaque image : `running`, moteur en marche.
func update(delta: float, running: bool) -> void:
	if player == null or not is_instance_valid(player) or delta <= 0.0:
		return
	var at := _vehicle.global_position
	var speed := 0.0 if _last == Vector3.INF else Vector2(at.x - _last.x, at.z - _last.z).length() / delta
	_last = at
	var goal := clampf(speed / maxf(top_speed, 0.1), 0.0, 1.0) if running else 0.0
	_load = move_toward(_load, goal, delta * RATE)
	player.pitch_scale = lerpf(idle_pitch, drive_pitch, _load)
	var volume := lerpf(idle_db, drive_db, _load) if running else SILENT_DB
	player.volume_db = move_toward(player.volume_db, volume, delta * 30.0)
	if player.volume_db > SILENT_DB + 0.5:
		if not player.playing:
			player.play(randf() * 1.5)
	elif player.playing:
		player.stop()


func stop() -> void:
	if player and is_instance_valid(player):
		player.stop()
		player.volume_db = SILENT_DB
