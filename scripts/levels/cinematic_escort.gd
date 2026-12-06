@tool
class_name CinematicEscort
extends Marker3D
## Appareil d'escorte d'une cinématique (`IntroCinematic`) : il suit le
## trajet de l'appareil de tête avec `delay` s de retard, décalé de la
## position de ce nœud dans le repère de la tête (X : droite, Y : haut,
## Z : arrière, le nez vers -Z). Enfant du nœud `Escorts` de la
## cinématique ; assiette, rotors et bruit comme pour la tête.
##
## Rupture de formation (`break_time` > 0) : à partir de cet instant,
## l'escorte glisse en `break_duration` s vers `break_offset` (même repère)
## en virant de `break_turn` degrés (positif : à gauche).

@export var airframe: Tiltrotor.Airframe = Tiltrotor.Airframe.DAP:
	set(value):
		airframe = value
		_changed()
@export var livery: TiltrotorModel.Livery = TiltrotorModel.Livery.OLIVE:
	set(value):
		livery = value
		_changed()
@export var tail_number: String = "":
	set(value):
		tail_number = value
		_changed()
## Volume du bruit de rotor ajouté à celui de la tête (dB) : l'escorte,
## souvent plus loin de la caméra, se fait entendre malgré la tête.
@export_range(-20.0, 20.0, 0.5, "suffix:dB") var rotor_boost_db: float = 6.0
## Claquement des pales mêlé au bruit de rotor (dB ; -80 : aucun).
@export_range(-80.0, 10.0, 0.5, "suffix:dB") var blade_slap_db: float = -4.0
## Rupture de formation : instant (s, 0 : jamais), durée, décalage
## d'arrivée et virage (degrés, positif à gauche).
@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var break_time: float = 0.0
@export_range(0.1, 20.0, 0.05, "suffix:s") var break_duration: float = 4.0
@export var break_offset: Vector3 = Vector3.ZERO
@export_range(-180.0, 180.0, 1.0, "suffix:°") var break_turn: float = 0.0
## Retard sur le trajet de la tête (s).
@export_range(0.0, 10.0, 0.05, "suffix:s") var delay: float = 0.5:
	set(value):
		delay = value
		_changed()


func _changed() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	var cinematic := get_parent().get_parent() as IntroCinematic if get_parent() else null
	if cinematic:
		cinematic.call_deferred(&"_rebuild_preview")


## Part de la rupture de formation faite à `t` (temps de la cinématique).
func break_share(t: float) -> float:
	if break_time <= 0.0:
		return 0.0
	return smoothstep(break_time, break_time + break_duration, t)


## Décalage dans le repère de la tête à `t`.
func offset_at(t: float) -> Vector3:
	return position.lerp(break_offset, break_share(t))


## Virage ajouté au cap de la tête à `t` (rad).
func turn_at(t: float) -> float:
	return deg_to_rad(break_turn) * break_share(t)
