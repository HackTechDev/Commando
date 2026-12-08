class_name CreditsSound
extends Node
## Bande son du générique (`OpeningCredits`), toute générée : rumeur de la
## ville (circulation lointaine, klaxons, une sirène qui passe), qui
## s'efface quand la formation arrive, et nappe musicale grave qui monte
## jusqu'au titre et s'y résout sur un coup sourd. Les rotors et la radio
## sont joués par la cinématique (`IntroCinematic`).

const MIX_RATE := 22050
## Longueurs des boucles (s) : les fréquences de la nappe sont des
## multiples de 1 / `DRONE_LOOP`, la boucle se raccorde sans fondu.
const CITY_LOOP := 6.0
const DRONE_LOOP := 8.0
const SILENT_DB := -60.0

## Rumeur pleine jusqu'à `city_fade.x`, éteinte à `city_fade.y` (s).
@export var city_fade := Vector2(8.0, 14.0)
@export var city_db: float = -14.0
## Klaxons et sirène (instants de départ, s).
@export var horns: Array[float] = [1.6, 4.9, 6.3]
@export var siren_time: float = 2.4
## Nappe : à peine audible au début, pleine au titre ; coup sourd au titre.
@export var drone_low_db: float = -30.0
@export var drone_high_db: float = -9.0
@export var title_time: float = 26.2
## Fin du générique : tout s'éteint de `fade_out` à `end` (s).
@export var fade_out: float = 31.0
@export var end: float = 32.0

## Musique enregistrée : elle remplace la nappe et le coup du titre. Jouée
## à partir de `music_from` s du morceau, à `music_db`, ouverte en
## `music_fade_in` s et fondue sur les `music_fade` dernières secondes.
@export var music: AudioStream
@export var music_from: float = 0.0
@export var music_db: float = -4.0
@export var music_fade_in: float = 2.0
@export var music_fade: float = 3.5

var _music: AudioStreamPlayer
var _city: AudioStreamPlayer
var _drone: AudioStreamPlayer
var _shimmer: AudioStreamPlayer
var _events: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 41
	_city = _player(_wav_loop(_city_rumble(), MIX_RATE / 4), &"SFX")
	if music:
		_music = _player(music, &"Musique")
	else:
		_drone = _player(_wav_loop(_drone_pad(), 0), &"Musique")
		_shimmer = _player(_wav_loop(_shimmer_pad(), 0), &"Musique")
	var horn := _wav(_horn())
	for at in horns:
		_events.append({"at": at, "stream": horn, "db": -24.0 + _rng.randf_range(-3.0, 0.0), "pitch": _rng.randf_range(0.9, 1.08), "bus": &"SFX"})
	_events.append({"at": siren_time, "stream": _wav(_siren()), "db": -22.0, "pitch": 1.0, "bus": &"SFX"})
	if music == null:
		_events.append({"at": title_time, "stream": _wav(_boom()), "db": -6.0, "pitch": 1.0, "bus": &"Musique"})


## Volumes à l'instant `t` de la cinématique (s), et sons ponctuels dont
## l'instant vient de passer.
func update(t: float) -> void:
	var outro := 1.0 - smoothstep(fade_out, end, t)
	_level(_city, city_db, (1.0 - smoothstep(city_fade.x, city_fade.y, t)) * outro)
	if _music:
		var level := smoothstep(0.0, music_fade_in, t + 0.05) * (1.0 - smoothstep(end - music_fade, end, t))
		_music.volume_db = music_db + linear_to_db(maxf(level, 0.001))
		if not _music.playing and level > 0.001:
			_music.play(music_from + maxf(t, 0.0))
	else:
		var rise := smoothstep(0.0, title_time, t)
		_level(_drone, lerpf(drone_low_db, drone_high_db, rise * rise), outro)
		_level(_shimmer, drone_high_db - 6.0, smoothstep(title_time - 8.0, title_time, t) * outro)
	for event in _events:
		if not event.get("done", false) and t >= float(event["at"]):
			event["done"] = true
			var shot := _player(event["stream"], event["bus"])
			shot.volume_db = event["db"]
			shot.pitch_scale = event["pitch"]
			shot.finished.connect(shot.queue_free)
			shot.play()


## Volume (dB) de la piste `player` à `level` (0 à 1) de `full_db`.
func _level(player: AudioStreamPlayer, full_db: float, level: float) -> void:
	player.volume_db = full_db + linear_to_db(maxf(level, 0.001)) if level > 0.001 else SILENT_DB
	if level > 0.001 and not player.playing:
		player.play()
	elif level <= 0.001 and player.playing:
		player.stop()


func _player(stream: AudioStream, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	player.volume_db = SILENT_DB
	add_child(player)
	return player


# --- Générateurs ---------------------------------------------------------------

## Rumeur : souffle grave de la circulation, roulement plus clair de pneus
## qui passent (houle lente), un peu de bourdon électrique.
func _city_rumble() -> PackedFloat32Array:
	var count := int((CITY_LOOP + 1.5) * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var low := 0.0
	var mid := 0.0
	for i in count:
		var t := float(i) / MIX_RATE
		var white := _rng.randf_range(-1.0, 1.0)
		low += 0.02 * (white - low)
		mid += 0.12 * (white - mid)
		var swell := 0.55 + 0.45 * sin(TAU * t / 3.7) * sin(TAU * t / 1.9 + 1.0)
		out[i] = low * 4.5 + mid * 0.6 * swell + sin(TAU * 100.0 * t) * 0.015
	return out


## Nappe : la grave, sa quinte et son octave, chacune doublée d'une voix
## un peu désaccordée (battements lents).
func _drone_pad() -> PackedFloat32Array:
	var voices: Array[Vector2] = [
		Vector2(55.0, 0.5), Vector2(55.25, 0.4), Vector2(82.5, 0.25),
		Vector2(82.625, 0.2), Vector2(110.0, 0.14), Vector2(27.5, 0.35),
	]
	return _sines(voices, DRONE_LOOP, 0.0)


## Voix aiguës qui entrent avant le titre (accord ouvert, tremblé).
func _shimmer_pad() -> PackedFloat32Array:
	var voices: Array[Vector2] = [
		Vector2(220.0, 0.2), Vector2(330.0, 0.14), Vector2(440.125, 0.08), Vector2(659.875, 0.05),
	]
	return _sines(voices, DRONE_LOOP, 0.25)


## Somme de sinus [fréquence, gain] sur `duration` s ; `tremble` : houle
## lente du volume (un cycle par boucle, raccord sans fondu).
func _sines(voices: Array[Vector2], duration: float, tremble: float) -> PackedFloat32Array:
	var count := int(duration * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	for voice in voices:
		var step := TAU * voice.x / MIX_RATE
		for i in count:
			out[i] += sin(step * i) * voice.y
	if tremble > 0.0:
		for i in count:
			out[i] *= 1.0 - tremble * (0.5 + 0.5 * sin(TAU * i / count * 4.0))
	return out


## Klaxon lointain : deux notes nasillardes, étouffées par la distance.
func _horn() -> PackedFloat32Array:
	var duration := 0.55
	var count := int(duration * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var low := 0.0
	for i in count:
		var t := float(i) / MIX_RATE
		var raw := signf(sin(TAU * 392.0 * t)) * 0.5 + signf(sin(TAU * 494.0 * t)) * 0.5
		low += 0.15 * (raw - low)
		out[i] = low * minf(t / 0.02, 1.0) * minf((duration - t) / 0.06, 1.0) * 0.5
	return out


## Sirène qui passe au loin : hululement de 600 à 950 Hz, monte puis
## s'éloigne (effet Doppler léger), étouffée.
func _siren() -> PackedFloat32Array:
	var duration := 7.0
	var count := int(duration * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	var low := 0.0
	for i in count:
		var u := float(i) / count
		var t := float(i) / MIX_RATE
		var doppler := lerpf(1.04, 0.96, smoothstep(0.35, 0.65, u))
		var freq := lerpf(600.0, 950.0, 0.5 + 0.5 * sin(TAU * t / 1.6)) * doppler
		phase += TAU * freq / MIX_RATE
		var raw := sin(phase) + 0.3 * sin(phase * 2.0)
		low += 0.25 * (raw - low)
		out[i] = low * sin(PI * u) * 0.35
	return out


## Coup sourd du titre : grave qui glisse, souffle, longue queue.
func _boom() -> PackedFloat32Array:
	var duration := 4.0
	var count := int(duration * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	var low := 0.0
	for i in count:
		var t := float(i) / MIX_RATE
		phase += TAU * lerpf(70.0, 38.0, minf(t / 1.2, 1.0)) / MIX_RATE
		low += 0.05 * (_rng.randf_range(-1.0, 1.0) - low)
		out[i] = (sin(phase) * 0.8 + low * 1.5 * exp(-t / 0.4)) * minf(t / 0.01, 1.0) * exp(-t / 1.3)
	return out


## Flux 16 bits mono ramené à une crête de 0,9.
func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = _pcm(samples)
	return wav


## Flux en boucle : les `crossfade` derniers échantillons fondus dans les
## premiers (0 : la boucle se raccorde d'elle-même).
func _wav_loop(samples: PackedFloat32Array, crossfade: int) -> AudioStreamWAV:
	var length := samples.size() - crossfade
	var body := samples.slice(0, length)
	for i in crossfade:
		var w := float(i) / crossfade
		body[i] = samples[i] * w + samples[length + i] * (1.0 - w)
	var wav := _wav(body)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = body.size()
	return wav


func _pcm(samples: PackedFloat32Array) -> PackedByteArray:
	var peak := 0.0
	for value in samples:
		peak = maxf(peak, absf(value))
	var gain := 0.9 / peak if peak > 0.9 else 1.0
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32767.0))
	return data
