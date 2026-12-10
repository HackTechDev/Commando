class_name CampaignSession
extends RefCounted
## Campagne en cours (ouverte depuis l'onglet « Campagnes ») : l'emplacement
## joué, partagé par la carte d'opérations, le lancement des missions et le
## retour de mission. Vide hors campagne.

## Carte d'opérations de la campagne.
const OPERATIONS_SCENE := "res://scenes/ui/operations_map.tscn"

static var active: CampaignSave


## Vrai si une campagne est en cours.
static func is_active() -> bool:
	return active != null


static func close() -> void:
	active = null
