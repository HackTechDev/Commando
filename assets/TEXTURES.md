# Textures

Les textures ne sont pas dans le dépôt : elles sont lues à la volée au
chargement d'un niveau (`TextureLibrary`, appelé par `LevelRoot`) depuis un
dossier externe, par défaut `../CommandoAsset/textures` (réglage de projet
`commando/assets/texture_dir`, ou variable d'environnement
`COMMANDO_TEXTURES`). Un chemin relatif part du dossier du projet quand le jeu
tourne depuis l'éditeur, et du dossier de l'exécutable dans un jeu exporté.

La vidéo du court-métrage (trailer, `trailer.ogv`) est rangée de la même
façon dans `../CommandoAsset/videos` (réglage `commando/assets/video_dir`, ou
variable `COMMANDO_VIDEOS`) ; voir `tools/trailer/README.md`.

Les modèles 3D convertis depuis Blender sont rangés dans
`../CommandoAsset/vehicles/<nom>/` (réglage `commando/assets/model_dir`, ou
variable `COMMANDO_MODELS`) : le Serenity, de licence inconnue. Le jeu lit
`serenity/serenity.scn`, une scène Godot native, obtenue en deux étapes :

1. Blender → glTF (`tools/blender/resize_model.py`) : `serenity.glb` (affichage)
   et `serenity_collision.glb` (collision) ;
2. glTF → scène Godot : `$G --headless --path . --script tools/godot/serenity_scene.gd`.

La scène s'ouvre dans l'éditeur si le dossier est visible du projet (lien
`build/CommandoAsset`). Relancer l'étape 2 écrase les retouches faites dans
l'éditeur.

Pourquoi `serenity.scn` reste hors du dépôt :

- **droits** : le modèle d'origine est de licence inconnue et représente un
  vaisseau d'une série protégée. La scène n'en est qu'une conversion : la
  versionner reviendrait à le redistribuer, et elle resterait dans
  l'historique même après suppression ;
- **poids** : environ 7 Mo en binaire, dont Git garderait une copie entière à
  chaque régénération.

Seule la coque est concernée : l'aménagement intérieur, la rampe, la carte
d'essai et l'outil de conversion sont dans le dépôt. Sur une autre machine,
copier `serenity.scn` ou refaire l'étape 2 (il faut les deux glTF) ; sans lui,
un pavé gris remplace la coque. `../CommandoAsset` est donc à sauvegarder à
part.

Un matériau demande une texture par une métadonnée donnant son chemin relatif
à ce dossier : `albedo_source`, `normal_source` ou `roughness_source`. Une
caisse choisit sa variante avec sa propriété `skin`. Une texture manquante
laisse le matériau à sa seule couleur, avec un avertissement.

## Licence

Le lot vient du jeu UFO:AI (http://ufoai.org) et mélange plusieurs licences :
certaines textures ne sont pas libres (liste sur http://ufoai.org/licenses/),
d'autres viennent de mayang.com ou cgtextures.com, utilisables dans un jeu
mais pas redistribuables en tant que textures. À vérifier une par une avant
toute diffusion publique, ou à remplacer par des textures CC0 (M10).

## Textures utilisées

| Texture | Usage |
|---|---|
| `tex_nature/grass_mowed_green_a.jpg` | sol du sandbox |
| `tex_nature/dirt002.png` | chemin de ronde du sandbox |
| `tex_ctp1/bricks_g_1.jpg` | murs (`wall.tscn`) |
| `tex_base/ecrate_cln.jpg` | caisses (`crate.tscn`) |
| `tex_base/ecrate_drty-fmtl3.jpg` | variante de caisse sombre |
| `tex_base/ecrate_dunno.jpg` | variante de caisse à bandes de danger |
