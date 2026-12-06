@tool
class_name CinematicShot
extends Camera3D
## Plan de caméra d'une cinématique (`IntroCinematic`) : la caméra se place
## ici à `start` et y reste jusqu'au plan suivant. Un enfant `End` (un
## `Marker3D`) en fait un travelling : la caméra glisse jusqu'à lui pendant
## le plan. Elle garde son orientation, ou suit une cible (`aim`), qui peut
## changer en cours de plan (`aim_end`). Focale : celle de la caméra
## (`fov`), jusqu'à `end_fov` si elle est donnée.
##
## Repère `AIRCRAFT` : le plan est placé par rapport à l'appareil posé (tel
## qu'on le voit dans l'aperçu à l'atterrissage) et le suit en vol, par
## exemple dans la soute.

enum Frame { GROUND, AIRCRAFT }
## Cible suivie : aucune (orientation de la caméra), l'appareil, le
## milieu de l'équipe à ses places de départ, ou un point (décalage seul).
enum Target { NONE, AIRCRAFT, TEAM, POINT }

@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var start: float = 0.0
@export var frame: Frame = Frame.GROUND
@export var aim: Target = Target.NONE
## Décalage de la cible (repère de la cinématique ; le point lui-même pour
## `POINT`).
@export var aim_offset := Vector3.ZERO
## Cible de fin de plan (`NONE` : la même), et décalage.
@export var aim_end: Target = Target.NONE
@export var aim_end_offset := Vector3.ZERO
## Passage de la cible de début à celle de fin, en fraction du plan.
@export var aim_blend := Vector2(0.0, 1.0)
## Focale en fin de plan (0 : celle du début).
@export_range(0.0, 170.0, 0.5, "suffix:°") var end_fov: float = 0.0
## Travelling adouci (départ et arrivée lents) ou à vitesse constante.
@export var smooth_move: bool = true
## Tremblement (m), pour une caméra à bord.
@export_range(0.0, 0.2, 0.001, "suffix:m") var shake: float = 0.0
## Battement au noir à l'entrée du plan.
@export var cut_to_black: bool = true
## Plan pris de l'intérieur de l'appareil (poste de pilotage) : vitrage
## transparent pendant le plan.
@export var inside: bool = false


## Repère d'arrivée du travelling, ou null.
func end_marker() -> Node3D:
	return get_node_or_null(^"End") as Node3D
