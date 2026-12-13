# Trailer (« Court-métrage » du menu)

Le trailer est une suite de séquences, chacune une scène
`scenes/trailer/seq_NN_nom.tscn` (`TrailerSequence` : une carte, des réglages
de ses nœuds, sa cinématique jouée pendant `duration` s, ou une
`ShipCinematic` ajoutée qui filme le jeu). Les scènes sont écrites par
`tools/trailer/build_scenes.py` (relançable), sauf `seq_01_opening.tscn`.

- `tools/trailer/render.sh NN_nom` : rend une séquence avec le mode Movie
  Maker de Godot (1920×1080, 30 i/s, images régulières même si le jeu rame),
  coupe le chargement, et écrit `build/trailer/seq_NN_nom.mp4` (son du jeu).
- `tools/trailer/final.sh` : la séquence 7 (final), montée à partir des
  séquences déjà rendues (coupes de plus en plus rapides, puis le titre) ;
  à relancer quand l'une d'elles change.
- `tools/trailer/assemble.sh` : enchaîne les séquences, pose la musique
  (`assets/musics/intro.ogg` puis `outro.ogg`) par-dessus le son du jeu, et
  écrit `build/trailer/trailer.mp4`, puis la version lue par le jeu,
  `trailer.ogv` (Ogg Theora, 1280×720), dans le dossier des vidéos
  (`../CommandoAsset/videos` par défaut, réglage `commando/assets/video_dir`
  ou variable `COMMANDO_VIDEOS`).

La vidéo n'est pas dans le dépôt (trop lourde) ; sans elle, le bouton
« Court-métrage » du menu est grisé.

Pendant un rendu, la fenêtre de Godot doit rester visible (ni réduite, ni
recouverte, ni sur un autre bureau) : sinon Godot ne dessine plus et la
vidéo répète la dernière image. `render.sh` garde la fenêtre au premier
plan, recommence une séquence dont des images n'ont pas été dessinées
(trois fois au plus) et coupe d'après la fin réelle de la vidéo.

