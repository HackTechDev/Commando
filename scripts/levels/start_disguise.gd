class_name StartDisguise
extends Node
## Opérateurs déjà en uniforme ennemi au lancement (relève déguisée) :
## chacun revêt l'uniforme du garde `model` (`Enemy.uniform_look`), comme
## s'il le lui avait pris (`Commando.wear_disguise`).

@export var model: Enemy


func _ready() -> void:
	_dress.call_deferred()


func _dress() -> void:
	if model == null:
		return
	var look := model.uniform_look()
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.disguised:
			unit.wear_disguise(look)
