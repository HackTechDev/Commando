extends Node
## Bus de signaux globaux, réservé aux événements transverses.

@warning_ignore_start("unused_signal")
signal unit_spotted(unit: Node3D, by: Node3D)
signal unit_damaged(unit: Node3D, amount: float)
signal unit_ammo_changed(unit: Node3D)
signal unit_died(unit: Node3D)
signal enemy_killed(enemy: Node3D)
## Un ennemi a été assommé (pas à nouveau s'il l'était déjà).
signal enemy_knocked_out(enemy: Node3D)
## Un opérateur a tiré : sur un ennemi (`aimed`, touché ou non) ou à volonté.
signal shot_fired(unit: Node3D, aimed: bool, hit: bool)
## Un ennemi (`by`) a découvert le corps d'un camarade (`body`).
signal body_discovered(body: Node3D, by: Node3D)
signal alarm_raised(position: Vector3)
signal objective_completed(objective_id: StringName)
## Fin de mission : objectif atteint (`success`) ou manqué, et message affiché.
signal mission_ended(success: bool, message: String)
signal noise_emitted(position: Vector3, radius: float, type: StringName)
## Un obstacle (caisse) a été déplacé : la navigation doit être recalculée.
signal navigation_obstacle_moved
## Message radio affiché dans le HUD (`RadioLog`) : aube, relève, poste
## muet.
signal radio_message(text: String)
## Porte ouverte, fermée ou détruite : la vue change, pas la navigation.
signal sight_blockers_changed
## Le jour se lève (`night` faux) ou la nuit tombe (`DayCycle`) : phares,
## feux, projecteurs et lampadaires suivent.
signal night_changed(night: bool)
@warning_ignore_restore("unused_signal")
