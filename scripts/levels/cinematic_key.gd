@tool
class_name CinematicKey
extends Marker3D
## Point de passage de l'appareil d'une cinématique (`IntroCinematic`) :
## position et cap (rotation autour de Y : le nez vers -Z du point) à
## l'instant `time`. Les points d'un trajet sont les enfants d'un même
## nœud, dans l'ordre des temps ; le trajet passe par eux en courbe douce.

## Instant (s depuis le début de la cinématique).
@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var time: float = 0.0
