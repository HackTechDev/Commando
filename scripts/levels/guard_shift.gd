class_name GuardShift
extends Node
## Créneau de l'emploi du temps d'un garde (`GuardSchedule`, son parent) :
## de `from_hour` à `to_hour` (heures de la mission, décimales ; un créneau
## qui passe minuit, 22 → 6, est permis), `guard` tient `post` : un point
## (`Marker3D` ou tout `Node3D` : il y reste, tourné comme lui) ou une ronde
## (`Path3D` : il la parcourt). `sleeping` : il dort (ne voit rien) jusqu'à
## la fin du créneau ou jusqu'à ce qu'un bruit ou l'alerte le réveille.

@export var guard: Enemy
@export_range(0.0, 24.0, 0.25) var from_hour: float = 0.0
@export_range(0.0, 24.0, 0.25) var to_hour: float = 24.0
@export var post: Node3D
@export var sleeping: bool = false
## Ce qu'il y fait (« repas », « sommeil », « garde ») : annonces de la radio.
@export var activity: String = ""


## Vrai si l'heure `hour` est dans le créneau.
func covers(hour: float) -> bool:
	if from_hour <= to_hour:
		return hour >= from_hour and hour < to_hour
	return hour >= from_hour or hour < to_hour


## Points de la ronde (`Path3D`), vides pour un poste fixe.
func patrol_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	var path := post as Path3D
	if path and path.curve:
		for i in path.curve.point_count:
			points.append(path.to_global(path.curve.get_point_position(i)))
	return points
