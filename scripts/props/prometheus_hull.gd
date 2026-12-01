@tool
class_name PrometheusHull
extends StaticBody3D
## Corps de collision du Prometheus (posé, en vol ou épave) : les tirs qui
## le frappent (`take_shot`, tir libre) sont renvoyés au vaisseau.

var ship: Prometheus


func take_shot(damage: float, at: Vector3, from: Vector3) -> void:
	if ship:
		ship.take_shot(damage, at, from)
