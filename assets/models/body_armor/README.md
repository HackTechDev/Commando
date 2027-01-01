# Armure de la tenue Multicam

`body_armor.glb` : gilet pare-balles (`Vest`), protection pelvienne
(`PelvicGuard`), protection d'entrejambe (`GroinGuard`) et col balistique
(`NeckGuard`), en low poly (1 208 triangles), d'après la vidéo de référence de
la tenue Multicam. Trois matériaux (`Camo`, `Strap`, `Hardware`) que
`SoldierModel` remplace par les siens (toile camouflée, sangles, boucles).

Modèle fait par script, pour le torse d'un homme de corpulence 1, dans le
repère du torse (Y vers le haut, avant en -Z, origine aux hanches). Régénérer
après un changement du buste (`BodyMesh`) ou des plaques du gilet
(`SoldierModel.PLATE_*`, recopiés en tête du script Godot) :

```sh
G=$HOME/JEUX/GODOT/Godot_v4.7.2-stable_linux.x86_64
B=$HOME/GRAPH3D/blender-5.2.1-linux-x64/blender
$G --headless --path . --script tools/godot/body_armor_fit.gd   # cotes du buste → tools/blender/body_armor_fit.json
$B -b --python tools/blender/body_armor.py                      # modèle → body_armor.glb
```

Le script Blender affiche le nombre de triangles par pièce et la profondeur de
la bavette du col, à recopier dans `SoldierModel.ARMOR_BIB_PATCH` si elle change.
