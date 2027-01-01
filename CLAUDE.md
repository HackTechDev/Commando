# CLAUDE.md

Jeu d'infiltration tactique en temps réel, vue 3D isométrique, Godot 4.8, GDScript typé.

## À lire

- `CAHIER_DES_CHARGES.md` : vision, architecture, couches de collision, jalons, consignes (§11).
- `IMPROVEMENTS.md` : liste numérotée des améliorations (« fais le point 4.1 »). Un point fait est retiré de la liste (le `CHANGELOG.md` en garde la trace) ; les autres gardent leur numéro.
- `CINEMATIC.md` : améliorations numérotées du générique (même usage que `IMPROVEMENTS.md`).
- `CAMPAIGN.md` : plan numéroté de la campagne en branches (même usage que `IMPROVEMENTS.md`).
- `OFFSHORE.md` : améliorations numérotées du complexe en mer et de la piste d'atterrissage (même usage que `IMPROVEMENTS.md`).
- `MODEL_OPERATOR.md` : pistes numérotées pour le modèle des opérateurs (même usage que `IMPROVEMENTS.md`) ; le corps sculpté (point 3) est laissé de côté.
- `MISSION_EDITOR.md` : greffon « Éditeur de mission » (`addons/mission_editor`), didacticiel et référence ; vérification par `tools/editor_check`.
- `KEYBOARD_ACTION.md` : inventaire des touches d'action (toutes les lettres sont prises) et pistes pour en libérer.
- `DECISIONS.md` : choix de conception, à compléter à chaque règle tranchée.
- `CHANGELOG.md` : une section par fonctionnalité livrée.
- `README.md` : lancement, contrôles (à tenir à jour avec l'InputMap), tests.

## Godot

L'exécutable n'est pas dans le PATH :

```sh
G=$HOME/JEUX/GODOT/Godot_v4.8-stable_linux.x86_64
$G --headless --path . --import          # après tout nouveau `class_name`
$G --headless --path . --quit-after 60   # vérification sans affichage
```

## Blender

Sert aux modèles faits par script (armure Multicam) et aux conversions ; pas dans le PATH :

```sh
B=$HOME/GRAPH3D/blender-5.2.1-linux-x64/blender
$B -b --python tools/blender/body_armor.py   # régénère assets/models/body_armor/body_armor.glb
```

Chaque modèle de `assets/models/` a un `README.md` qui explique comment le régénérer (cotes relevées dans le jeu par `tools/godot/*.gd`, puis script Blender).

## Vérifications

```sh
./tools/run_tests.sh                           # toute la suite GUT (environ 6 min)
./tools/run_tests.sh -gselect=test_vip.gd      # un seul fichier
./tools/run_tests.sh -gunit_test_name=push     # tests dont le nom contient « push »
```

Les tests de jeu héritent de `tests/helpers/level_test.gd` (`load_level`, `node`, `frames`, `frames_until`, `park`, `hide_from_enemies`).

Rendus et sondes hors écran : scripts `build/shots/zz_*.gd` et `.tscn` (dossier ignoré), effacés après usage. Y rediriger `OperatorRoster.save_path` (et `OperatorRoster._current = null`) pour ne pas écraser les profils du joueur ; pour un niveau, aussi `Settings.use_file(...)`, `IntroCinematic.enabled = false`, et attendre `is_level_ready`.

## Conventions

- Textes, commentaires `##`, messages de commit : en français.
- GDScript typé partout ; `snake_case`, `PascalCase` pour `class_name` et nœuds, constantes en `UPPER_SNAKE_CASE`.
- Aucune touche en dur : tout passe par l'InputMap (`project.godot`), par position physique (AZERTY par défaut).
- Modèles 3D procéduraux (`SoldierModel`) : vérifier visuellement par un rendu hors écran quand on touche à la géométrie (avant/après).
- Style low poly à facettes pour les opérateurs : formes de `LowPoly` (boule, tronc de cône, dôme, tore, gélule, bloc chanfreiné), `_padded` pour l'équipement, `_part` et `_tube` pour les armes, coques en nappe (genouillères, rangers) ; facettes à plat (`set_smooth_group(0xFFFFFFFF)`) ; petits détails par la couleur plutôt que par la géométrie.
- Pas de fenêtre surgissante de Godot dans le jeu (le jeu exporté en version finale écrit des erreurs « disconnect … focus_entered ») : infobulles par l'autoload `Tooltips`, listes par `Dropdown`, couleurs par `ColorButton`, panneaux par `OverlayPanel`, champs de texte sans menu contextuel.
- Les textures, les cartes UFO:AI et le modèle du Serenity sont hors du dépôt (`../CommandoAsset`), voir `assets/TEXTURES.md`.
- Un commit par étape logique. La suite GUT est lancée par l'utilisateur ; si elle ne l'a pas été, l'indiquer dans le message de commit (« Suite GUT non lancée. »).
