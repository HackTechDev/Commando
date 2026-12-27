class_name Unit
extends CharacterBody3D
## Personnage du camp des joueurs (opérateur, VIP) : les ennemis le cherchent
## du regard (`targets`), lui tirent dessus et le frappent. La scène fournit un
## `SoldierModel` et un `HealthComponent`.

signal posture_changed(posture: SoldierModel.Posture)

## Groupes des unités que les ennemis repèrent et prennent pour cible.
const TARGET_GROUPS: Array[StringName] = [&"commandos", &"vips"]

var is_dead: bool = false
var posture: SoldierModel.Posture = SoldierModel.Posture.STANDING:
	set(value):
		if value != posture:
			posture = value
			if _model:
				_model.posture = value
			posture_changed.emit(posture)

## Assis sur un siège (voir `SoldierModel.seated`) : posé par le véhicule,
## levé dès que l'unité descend.
var seated: bool = false:
	set(value):
		seated = value
		if _model:
			_model.seated = value

@onready var _model: SoldierModel = $SoldierModel


func _enter_tree() -> void:
	add_to_group(QuickSave.GROUP)

@onready var health: HealthComponent = $HealthComponent


## Unités vivantes que les ennemis peuvent prendre pour cible.
static func targets(tree: SceneTree) -> Array[Unit]:
	var result: Array[Unit] = []
	for group in TARGET_GROUPS:
		for node in tree.get_nodes_in_group(group):
			var unit := node as Unit
			# Otage retenu (`Vip.captive`) : pas une cible.
			if unit and not unit.is_dead and unit.get(&"captive") != true:
				result.append(unit)
	return result


## Corps que la vue et les balles ennemies traversent pour atteindre cette
## unité (pavois de l'engin par-dessus lequel elle se tient debout).
func sight_exclusions() -> Array[RID]:
	return []


## Coup au corps à corps porté par `enemy` : l'unité l'encaisse. Renvoie vrai
## s'il est évité (voir `Commando.defend_against`).
func defend_against(enemy: Enemy) -> bool:
	if is_dead:
		return false
	Sfx.play_at(&"punch", global_position + Vector3.UP * 1.4)
	health.take_damage(enemy.stats.melee_damage)
	if not is_dead:
		_model.play_hit(enemy.global_position, PushGesture.HIT_STRENGTH)
	return false


## Sauvegarde rapide (`QuickSave`) : place, orientation, posture et vie.
func save_state() -> Dictionary:
	return {
		"position": global_position, "rotation": rotation.y,
		"posture": posture, "health": health.save_state(),
	}


## Rend l'état `data` : l'unité est replacée immobile.
func load_state(data: Dictionary) -> void:
	velocity = Vector3.ZERO
	global_position = data.get("position", global_position)
	rotation.y = data.get("rotation", rotation.y)
	health.load_state(data.get("health", {}))
	if not is_dead:
		posture = data.get("posture", posture)
