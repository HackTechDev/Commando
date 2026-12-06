@tool
class_name CinematicLine
extends Resource
## Sous-titre d'une cinématique : texte affiché de `start` à `end` (s).

@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var start: float = 0.0
@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var end: float = 2.0
@export_multiline var text: String = ""
## Message radio : grésillement à l'ouverture (`Sfx` « radio »).
@export var radio: bool = false
