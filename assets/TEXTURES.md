# Textures et ressources externes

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
variable `COMMANDO_MODELS`). Un seul est utilisé : le Serenity, voir
[Avoir le modèle du Serenity](#avoir-le-modèle-du-serenity).

Un matériau demande une texture par une métadonnée donnant son chemin relatif
à ce dossier : `albedo_source`, `normal_source` ou `roughness_source`. Une
caisse choisit sa variante avec sa propriété `skin`. Une texture manquante
laisse le matériau à sa seule couleur, avec un avertissement.

## Avoir le modèle du Serenity

La coque du Serenity n'est pas dans le dépôt. Le jeu lit un seul fichier, une
scène Godot :

```
../CommandoAsset/vehicles/serenity/serenity.scn      (environ 7 Mo)
```

Sans lui, la carte « Essai du Serenity » s'ouvre quand même : un pavé gris
« Modèle manquant », avec le chemin attendu, remplace le vaisseau. Il n'y a
alors ni rampe, ni intérieur, ni vol.

### Vous avez déjà `serenity.scn` (autre machine, sauvegarde)

```sh
mkdir -p ../CommandoAsset/vehicles/serenity
cp /chemin/vers/serenity.scn ../CommandoAsset/vehicles/serenity/
```

C'est tout : ni Blender ni les autres fichiers ne sont nécessaires.

### Vous avez les deux glTF, ou le fichier Blender

Il faut `serenity.blend`, le modèle d'origine (98 Mo). Son auteur et sa licence
ne sont pas connus : le dépôt ne dit pas où le télécharger. Rangez-le dans
`../CommandoAsset/vehicles/serenity/`, puis, depuis la racine du projet :

```sh
B=$HOME/GRAPH3D/blender-5.2.1-linux-x64/blender             # Blender 5.2
G=$HOME/JEUX/GODOT/Godot_v4.7.2-stable_linux.x86_64         # Godot 4.7.2
D=../CommandoAsset/vehicles/serenity

# 1. Blender -> glTF : l'affichage, puis la collision (environ une minute chacun)
$B -b $D/serenity.blend --python tools/blender/resize_model.py -- \
    --length 164 --pivot base --ratio 0.1 --out $D/serenity.glb
$B -b $D/serenity.blend --python tools/blender/resize_model.py -- \
    --length 164 --pivot base --ratio 0.004 --min-faces 60 --out $D/serenity_collision.glb

# 2. glTF -> scène Godot (quelques secondes)
$G --headless --path . --script tools/godot/serenity_scene.gd
```

Si vous avez déjà `serenity.glb` et `serenity_collision.glb`, l'étape 2 suffit.
La longueur doit rester 164 m : l'intérieur, la rampe et l'emplacement du
Stingray sont construits pour cette taille.

| Fichier | Rôle | Taille |
|---|---|---|
| `serenity.blend` | modèle d'origine (étape 1) | 98 Mo |
| `serenity.glb` | affichage, 359 000 faces (étape 2) | 14 Mo |
| `serenity_collision.glb` | collision, 21 700 faces (étape 2) | 1 Mo |
| `serenity.scn` | **le seul fichier lu par le jeu** | 7 Mo |

### Vérifier

```sh
$G --path . scenes/levels/test_serenity/test_serenity.tscn
```

Le vaisseau doit apparaître, et non un pavé gris. Dans un terminal,
l'avertissement « Serenity : scène introuvable » donne le chemin cherché.

### À savoir

- **Autre dossier** : variable `COMMANDO_MODELS` (le dossier qui contient
  `serenity/`), ou réglage de projet `commando/assets/model_dir`.
- **Jeu exporté** : le modèle est cherché dans `../CommandoAsset/vehicles`, à
  partir du dossier de l'exécutable. La version Web ne l'emporte pas
  (`tools/web_pack.py` ne copie que les cartes et les textures).
- **Retouches** : la scène s'ouvre dans l'éditeur si le dossier est visible du
  projet (lien `build/CommandoAsset`) ; ses matériaux sont nommés. Relancer
  l'étape 2 écrase ces retouches.
- **Refaire l'étape 2** après un changement des salles
  (`SerenityInterior.ROOMS`) : la collision est creusée à leur emplacement.

### Pourquoi il reste hors du dépôt

- **Droits** : le modèle d'origine est de licence inconnue et représente un
  vaisseau d'une série protégée. La scène n'en est qu'une conversion : la
  versionner reviendrait à le redistribuer, et elle resterait dans
  l'historique même après suppression.
- **Poids** : Git garderait une copie entière à chaque régénération.

Seule la coque est concernée : l'intérieur, la rampe, les effets, la carte
d'essai et les outils de conversion sont dans le dépôt. `../CommandoAsset` est
donc à sauvegarder à part.

Le Stingray, le Pélican, le Sky Master et les autres véhicules n'ont besoin
d'aucun fichier externe : ils sont construits en code. Les images de référence
de `../CommandoAsset/vehicles` ne servent pas au jeu.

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

## Images de référence du Wardog

Les trois images d'après lesquelles le Wardog (`WardogModel`) est modélisé en
code sont dans `../CommandoAsset/vehicles/wardog/` (vues de face, de côté, de
dessus et de trois quarts ; version armée avec missiles et tourelle). Le jeu
ne les charge pas : elles ne servent qu'à retoucher le modèle.
