class_name VehiclePart
extends StaticBody3D
## Corps de collision d'une pièce mobile d'un véhicule (la coupole du
## Viper) : il suit la pièce et porte ses maillages (l'occlusion l'estompe à
## part) ; les coups qu'il reçoit vont au véhicule (`vehicle`).

var vehicle: Node3D


func take_shot(damage: float, at: Vector3, from: Vector3) -> void:
	if is_instance_valid(vehicle) and vehicle.has_method(&"take_shot"):
		vehicle.call(&"take_shot", damage, at, from)


## Boîte de collision (repère de la pièce).
func add_box(box: AABB) -> void:
	var shape := CollisionShape3D.new()
	var cube := BoxShape3D.new()
	cube.size = box.size
	shape.shape = cube
	shape.position = box.get_center()
	add_child(shape)
