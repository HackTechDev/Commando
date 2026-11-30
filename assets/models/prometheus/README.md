# Vaisseau Prometheus

Ces maillages viennent de la maquette STL du vaisseau Prometheus, convertie pour un usage personnel. Ne pas les diffuser sans en vérifier la licence.

- Source : `../CommandoAsset/vehicles/prometheus/prometheus1.stl`.
- Fichiers :
  - `hull.res`, la coque ;
  - `lift.res`, la plateforme ventrale ;
  - pour chaque nacelle `i` : `arm_<i>.res`, `pod_<i>.res`, `legs_<i>.res`.

Régénérer après un changement de la découpe ou de la livrée (`tools/prometheus_mesh.py`) :

```sh
tools/prometheus_mesh.py
$G --headless --path . --script tools/godot/prometheus_mesh.gd
```

Ce que fait le script :
- **Remise d'aplomb.** Il remet la maquette dans l'axe : rotation de 60° autour de la verticale, nez vers -X, sol à 0. Échelle : 1 unité = 20 m, soit 111 m de long.
- **Découpe en pièces mobiles.** Chaque pièce est relative à son pivot :
  - les bras autour de leur emplanture sur la coque ;
  - les nacelles autour de la rotule au bout de leur bras ;
  - les jambes avec leur nacelle.

  Ces pivots sont aussi recopiés dans `scripts/vehicles/prometheus_model.gd` : changer l'un sans l'autre désaligne les pièces.
- **Faces cachées.** Il retire, pièce par pièce, les faces jamais vues de l'extérieur. Le résultat est mis en cache dans `build/prometheus_mesh/visible_*.npy`, à effacer si la découpe change.
- **Livrée.** Il peint la livrée des photos en couleurs de sommets : blanc cassé, panneaux noir olive, repères jaunes.

Nacelles 0 à 3 : avant tribord, avant bâbord, arrière tribord, arrière bâbord (tribord = -Z).
