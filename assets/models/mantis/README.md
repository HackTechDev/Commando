# Coque du Mantis

`hull.res`, `upper.res`, `panel_left.res` et `panel_right.res` viennent de la maquette STL « The Betty »
(`../CommandoAsset/vehicles/mantis/The_Betty.stl`, modèle d'un kit Eaglemoss),
convertie pour un usage personnel : ne pas diffuser sans en vérifier la
licence.

Régénérer après un changement de la soute (`scripts/props/mantis.gd` :
`HOLD`, `DOOR_X`, `CUT_HEIGHT`… recopiés en tête de `tools/mantis_mesh.py`) :

```sh
tools/mantis_mesh.py
$G --headless --path . --script tools/godot/mantis_mesh.gd
```

Le script remet l'appareil en position posée (ailes relevées, ventre du
caisson arrière étiré jusqu'au sol, bas du caisson élargi), le met à
l'échelle (1 unité = 1,1 m), évide la soute, le couloir de la rampe et la
porte, et sépare le dessus de la soute et de la tête, où est la cabine de
pilotage (`upper`, effacé en coupe) et les
deux panneaux-moteurs (autour de leur articulation, `PANEL_HINGE` dans les
deux scripts : ils pivotent au décollage) du reste.
