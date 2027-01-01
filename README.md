# Commando

Jeu d'infiltration tactique en temps réel, vue 3D isométrique (Godot 4.8, GDScript typé).
Voir `CAHIER_DES_CHARGES.md` pour la vision, l'architecture et les jalons.

## Captures d'écran

| | |
|---|---|
| ![Infiltration de jour : l'équipe entre les cônes de vision des gardes](docs/screenshots/infiltration.jpg) | ![Port de nuit en vision nocturne : la vedette à quai sous le regard d'une sentinelle](docs/screenshots/port_de_nuit.jpg) |
| Terrain gardé : se glisser entre les cônes de vision | « Eaux noires » : la vedette à quai, en vision nocturne |
| ![Aéroglisseur de débarquement échoué sur la plage, un MRAP sur le pont et un hélicoptère sur l'hélipont](docs/screenshots/aeroglisseur.jpg) | ![Blindé lourd Viper à coupole et son équipe](docs/screenshots/viper.jpg) |
| Aéroglisseur de débarquement, MRAP et hélicoptère à bord | Le Viper, blindé lourd à coupole |

## Lancement

Le script `tools/play.sh` lance le jeu avec Godot 4.8 (variable `GODOT` pour un autre exécutable) :

```sh
./tools/play.sh                 # générique, puis menu
./tools/play.sh --menu          # le menu directement
./tools/play.sh sandbox         # une carte par son nom (./tools/play.sh --list pour la liste)
./tools/play.sh --export        # le dernier binaire exporté (build/linux)
./tools/play.sh sandbox -- --fullscreen   # options après « -- » transmises à Godot
```

Avec Godot directement :

```sh
godot --path .            # générique (l'Osprey à l'aube), puis le menu de démarrage devant le hangar de l'équipe : choix de la carte (onglet « Mission » : les cartes à scénario ; onglet « Test » : terrains et essais de véhicules, cartes UFO:AI sans scénario ; onglet « Campagnes » : campagnes en branches, trois emplacements de sauvegarde) ; « Court-métrage » (le trailer du jeu, vidéo externe `../CommandoAsset/videos/trailer.ogv`, voir `tools/trailer/README.md` ; Échap, Entrée ou un clic l'arrête); « Configuration » (son activé ou coupé, dézoom maximal de la carte)
godot --path . scenes/ui/main_menu.tscn   # le menu directement, sans générique
godot --path . scenes/levels/tutorial/tutorial.tscn        # lance directement le didacticiel
godot --path . scenes/levels/tutorial_orders/tutorial_orders.tscn   # didacticiel des ordres simultanés (sans ennemis)
godot --path . scenes/levels/sandbox/sandbox.tscn          # lance directement le terrain d'essai
godot --path . scenes/levels/guard_yard/guard_yard.tscn    # terrain d'essai gardé (sentinelle, officier, chien)
godot --path . scenes/levels/walker_valley/walker_valley.tscn  # vallée des marcheurs (hexapode)
godot --path . scenes/levels/mobile_command/mobile_command.tscn  # centre mobile 07 (centres de commandement déployé et replié)
godot --path . scenes/levels/mantis_lz/mantis_lz.tscn  # le Mantis (transporteur lourd, véhicules dans la soute)
godot --path . scenes/levels/oil_rig_hostage/oil_rig_hostage.tscn  # complexe pétrolier, l'otage du dortoir : de nuit, l'heure tourne ; bloc d'habitation, tourelles servies, relève à 3 h, gardes endormis au dortoir ; libérer l'ingénieur et repartir en convertible depuis l'hélipont de l'annexe
godot --path . scenes/levels/oil_rig_tanker/oil_rig_tanker.tscn  # complexe pétrolier, le pétrolier détourné : prendre la passerelle du château, larguer la manche à la bouée, repartir à la nage par le puits de la salle des pompes
godot --path . scenes/levels/oil_rig_relief/oil_rig_relief.tscn  # complexe pétrolier, relève de nuit : arrivée déguisée par l'hélicoptère du ravitaillement, relever la garde de la salle de commandement, repartir avec le ravitaillement suivant
godot --path . scenes/levels/oil_rig_sabotage/oil_rig_sabotage.tscn  # complexe pétrolier, sabotage silencieux : à la nage, quatre charges contre les piliers de l'annexe, minuterie de 4 min, exfiltration au large ; la moindre alerte fait échouer
godot --path . scenes/levels/oil_rig_complex/oil_rig_complex.tscn  # complexe pétrolier : la même plateforme, agrandie d'une annexe d'habitation reliée par une passerelle ; infiltration discrète en vedette par l'appontement de l'annexe, vingt-trois gardes
godot --path . scenes/levels/oil_rig/oil_rig.tscn  # plateforme pétrolière en mer, de nuit, balayée par quatre projecteurs : approche en aéroglisseur jusqu'au ponton, quatre niveaux d'acier reliés par des escaliers extérieurs (pont inférieur, pont principal et derrick, pont supérieur et salle de contrôle, hélipont), douze gardes, extraction par hélicoptère sur l'hélipont
godot --path . scenes/levels/prometheus_raid/prometheus_raid.tscn  # pont du Prometheus : insertion de nuit par le vaisseau, deux sabotages, extraction
godot --path . scenes/levels/test_mantis/test_mantis.tscn  # essai du Mantis, sans ennemis (Sabre, hexapode, décollage)
godot --path . scenes/levels/test_wardog/test_wardog.tscn  # essai du Wardog (robot quadrupède géant, quatre places), sans ennemis
godot --path . scenes/levels/test_osprey/test_osprey.tscn  # essai du CV-22B Osprey, sans ennemis (stationnaire, rappel, arrivée, décollage)
godot --path . scenes/levels/test_dap/test_dap.tscn  # essai du MH-60L DAP (canonnière), sans ennemis (stationnaire, rappel, arrivée, décollage)
godot --path . scenes/levels/test_stingray/test_stingray.tscn  # essai du KA-50 Stingray (drone de transport armé, six places), sans ennemis (tour de piste du menu de bord ou du cercle bleu, vol rapide, stationnaire, tourelle ventrale, rappel, arrivée, décollage)
godot --path . scenes/levels/test_mrap/test_mrap.tscn  # essai du MRAP (Cougar 6×6), sans ennemis (embarquement, conduite entre des murs, tourelle)
godot --path . scenes/levels/test_hovercraft/test_hovercraft.tscn  # essai de l'aéroglisseur, sans ennemis (dune, falaise, haut-fond, hérissons, rampe, pont, passerelle, pilotage, MRAP et hélicoptère à bord)
godot --path . scenes/levels/test_sky_master/test_sky_master.tscn  # essai du Sky Master (avion de transport super-lourd), sans ennemis (soute ouverte au pupitre et praticable à pied, passage sous le ventre, tour de piste)
godot --path . scenes/levels/test_pelican/test_pelican.tscn        # essai du Pélican, cargo original en forme d'oiseau, près de 100 m du bec à la queue, sans ennemis (porte-rampe au pupitre ; soute, salles, cabines et poste de pilotage praticables sur deux ponts ; tour de piste avec l'équipe à bord depuis le repère bleu de la place du pilote)
godot --path . scenes/levels/test_serenity/test_serenity.tscn      # essai du Serenity (modèle Blender converti en scène Godot, lu depuis ../CommandoAsset/vehicles), sans ennemis (164 m ; soute ouverte au pupitre ; intérieur complet sur trois ponts reliés par des escaliers, de la soute au poste de pilotage et à la salle des machines ; tour de piste depuis le repère bleu, derrière le siège du pilote, ou le cercle bleu au sol ; Stingray à garer en vol dans la soute, par son menu de bord)
godot --path . scenes/levels/test_oil_rig/test_oil_rig.tscn        # essai du complexe pétrolier, en plein jour (heure réglable), sans ennemi armé (stand de tir) ; grue de l'annexe, pétrolier amarré, salle des pompes et local de plongée ; bloc d'habitation à trois niveaux (armurerie, douches, cantine, cuisine ; chambres, dortoir ; salle de commandement, salle de repos, transmissions ; toit), machinerie, hélipont et convertible avec son hangar, tourelles à mitrailleuse lourde (sur le complexe et sur quatre petites plateformes en mer), aéroglisseur à son quai d'amarrage dédié (ponton accolé à celui de la plateforme : zone de la rampe, carburant, guérite), navire-base Requin au mouillage à l'est (catamaran : quartiers d'équipage, poste de commandement, soute de trois Stingray sur ascenseurs, trois aires de pose), piste d'atterrissage flottante et ses trois hangars au sud (tour de contrôle praticable, balisage commandé), vedette de liaison entre le complexe et la piste, conduite sous-marine du complexe à la piste, trois plateformes de production à cinq ponts reliées entre elles et à l'annexe (hélipont surélevé sur celle du nord, un hélicoptère posé dessus), un hélicoptère sur l'hélipont de la plateforme pétrolière, un sur celui de l'annexe (convertible rangé au hangar) et un sur les plateformes de production principale et sud, aire du Prometheus surélevée sur trois étages à l'ouest, vaisseau posé dessus, trois éoliennes au sud-ouest
godot --path . scenes/levels/test_erebus/test_erebus.tscn          # essai de l'Erebus, remorqueur lourd de 122 m, sur une grande plaine (640 m, collines, hameau, poste, ferme), sans ennemis (monte-charge ventral au cercle jaune, qui emporte l'équipe dans la soute praticable ; pupitres de la soute : monte-charge et décollage ; trois postes de tir qui font servir les tourelles, avec un champ de tir de six gardes désarmés ; décollage à vide au cercle bleu : propulseurs dressés, montée, grand tour, atterrissage)
godot --path . scenes/levels/test_viper/test_viper.tscn  # essai du Viper (blindé lourd à coupole), sans ennemis : embarquement par l'échelle, conduite, deux livrées
godot --path . scenes/levels/test_prometheus/test_prometheus.tscn  # essai du vaisseau Prometheus, sans ennemis (soute et poste de pilotage, Sabre à embarquer ; pupitres : décollage et atterrissage, tour de piste, départ et retour par le bord)
godot --path . scenes/levels/airbase/airbase.tscn          # lance directement la base aérienne (sabotage du convertible)
godot --path . scenes/levels/last_flight/last_flight.tscn  # « Dernier vol » : radar à saboter de nuit, extraction par le Sky Master
godot --path . scenes/levels/pelican_raid/pelican_raid.tscn  # « Reprise de vol » : reprendre de nuit le Pélican saisi (codes, sabotage, soute à tenir) et s'enfuir avec
godot --path . scenes/levels/patrol/patrol.tscn          # lance directement la patrouille en Sabre
godot --path . scenes/levels/breakthrough/breakthrough.tscn  # passage en force : la vallée de l'embuscade, en MRAP
godot --path . scenes/levels/steamroller/steamroller.tscn  # rouleau compresseur : la même vallée, en Viper, jusqu'au drapeau
godot --path . scenes/levels/roadblock/roadblock.tscn      # coup d'arrêt : un Viper ennemi descend la vallée, à détruire avant la base
godot --path . scenes/levels/training_a/training_a.tscn   # lance directement la carte UFO:AI « training_a »
godot --headless --path . --quit-after 60   # vérification sans affichage
godot --path . scenes/levels/sandbox/sandbox.tscn -- --seed=42   # rejoue les mêmes tirages (graine affichée au lancement de chaque mission)
```

(`godot` = exécutable Godot 4.8.) Dans l'éditeur, F5 ouvre le menu ; F6 lance directement la scène ouverte. Le bouton « Menu » du HUD ramène au choix de la carte. Pour débuter : le niveau « Didacticiel », en tête du menu, enseigne les commandes en sept ateliers ; une petite fenêtre explique chacun quand un opérateur y entre (× pour la masquer, « ? Astuce » pour la rouvrir). « Didacticiel : ordres simultanés » (onglet « Test ») enseigne, sur un terrain sans ennemis, la préparation et l'exécution d'ordres simultanés, leurs enchaînements, les gestes préparés et le signal entre opérateurs, en cinq ateliers. Pour une carte d'essai, la préparation propose l'heure de l'essai (heure de la carte, jour, crépuscule ou nuit) : la lumière, la nuit et la vue des gardes la suivent. Pour proposer un nouveau niveau dans le menu : un dossier `scenes/levels/<nom>/` avec la scène `<nom>.tscn` et ses informations `mission.tres` (`MissionInfo` : titre, description, camouflage conseillé, objectifs, place dans le menu), modifiables dans l'inspecteur.

Les textures et les cartes ne sont pas dans le dépôt : elles sont lues au chargement de chaque niveau dans `../CommandoAsset/textures` et `../CommandoAsset/maps` (réglages de projet `commando/assets/texture_dir` et `commando/assets/map_dir`, ou variables d'environnement `COMMANDO_TEXTURES` et `COMMANDO_MAPS`). Voir `assets/TEXTURES.md`.

### Modèle du Serenity

La coque du Serenity n'est pas non plus dans le dépôt (licence inconnue, vaisseau d'une série protégée). Le jeu lit un seul fichier : `../CommandoAsset/vehicles/serenity/serenity.scn` (réglage `commando/assets/model_dir`, ou variable `COMMANDO_MODELS` pour le dossier `vehicles`).

- **Vous avez `serenity.scn`** : copiez-le à cet endroit, rien d'autre à faire.
- **Vous avez les glTF** (`serenity.glb` et `serenity_collision.glb`, dans le même dossier) : `godot --headless --path . --script tools/godot/serenity_scene.gd`.
- **Vous n'avez que `serenity.blend`** : deux conversions par Blender d'abord ; les commandes exactes sont dans `assets/TEXTURES.md`, « Avoir le modèle du Serenity ».
- **Vous n'avez rien** : le jeu marche, un pavé gris « Modèle manquant » remplace le vaisseau sur sa carte d'essai. Le Pélican, cargo original du jeu, n'a besoin d'aucun fichier.

Pour le faire décoller : un opérateur sur le cercle bleu, à gauche du nez (une fenêtre l'explique au début de la carte).

## Export Linux (exécutable)

Il faut les modèles d'export Linux de Godot 4.8
(`~/.local/share/godot/export_templates/4.8.stable/linux_release.x86_64`,
tirés du paquet `Godot_v4.8-stable_export_templates.tpz`), puis :

```sh
./tools/export_linux.sh             # exporte dans build/linux/Commando-<commit>-<AAMMJJ>.x86_64
./tools/export_linux.sh --check     # puis lance le jeu sans affichage pour repérer les erreurs de script
./tools/export_linux.sh --run       # puis lance le jeu
./tools/export_linux.sh --archive   # puis range l'exécutable dans build/Commando-linux-<commit>-<AAMMJJ>.tar.gz
./tools/export_linux.sh --debug     # export en mode débogage
./tools/export_linux.sh --no-site   # export sans toucher au site web
./tools/update_website.sh           # met le site web à jour avec les dernières archives Linux et Windows de build/
./tools/build_website.sh            # tout d'un coup : exports Linux et Windows, essai de lancement, mise à jour et contrôle du site
./tools/build_website.sh --no-export --serve   # reprend les dernières archives, puis sert le site sur http://localhost:8000
```

Si le site web du jeu existe (`../Commando_website`, ou le dossier donné par
`COMMANDO_WEBSITE`), chaque export d'un commit propre, hors débogage, fait
aussi l'archive et met le site à jour (`tools/update_website.sh`) : archive et
empreinte dans `downloads/`, nom des fichiers, version, date et taille dans
`index.html`. Si le site est un dépôt git, ces deux fichiers y sont commités
(rien n'est poussé). Un export avec des changements non commités n'y touche pas.

Le script crée au besoin le lien `build/CommandoAsset` vers les ressources
UFO:AI (voir plus bas).

Le préréglage « Linux » (`export_presets.cfg`) produit un seul fichier (paquet
embarqué), sans les tests, GUT, les scripts de rendu (`build/`) ni le paquet
Web.

Les textures et cartes UFO:AI ne sont pas embarquées : le jeu les cherche dans
`../CommandoAsset` à côté de l'exécutable (ici `build/CommandoAsset`, un lien
vers `../../CommandoAsset` suffit : `ln -s ../../CommandoAsset build/CommandoAsset`),
ou dans les dossiers donnés par `COMMANDO_TEXTURES`, `COMMANDO_MAPS` et `COMMANDO_MODELS` (modèle du Serenity). Sans
elles, les murs et sols gardent leur seule couleur et les cartes UFO:AI
n'apparaissent pas ; un pavé gris remplace le Serenity.

## Export Windows

Il faut les modèles d'export Windows de Godot 4.8
(`~/.local/share/godot/export_templates/4.8.stable/windows_release_x86_64.exe`), puis :

```sh
./tools/export_windows.sh             # exporte dans build/windows/Commando-<commit>-<AAMMJJ>.exe
./tools/export_windows.sh --archive   # puis range le dossier dans build/Commando-windows-<commit>-<AAMMJJ>.zip
./tools/export_windows.sh --debug     # export en mode débogage (avec un lanceur console)
./tools/export_windows.sh --run       # puis lance le jeu avec Wine, s'il est installé
./tools/export_windows.sh --no-site   # export sans toucher au site web
```

Le préréglage « Windows » produit un seul fichier `.exe` (paquet embarqué),
sans les tests, GUT, les scripts de rendu ni le paquet Web. Comme sous Linux,
chaque export d'un commit propre, hors débogage, fait l'archive `.zip` et met
le site web à jour (bouton « Télécharger pour Windows »). L'icône et les informations de version du `.exe` ne sont pas
posées (il faudrait `rcedit`). Le rendu demandé est Direct3D 12 ; à défaut,
Godot passe à Vulkan.

Comme sous Linux, les textures et cartes UFO:AI ne sont pas embarquées : copier
le dossier `CommandoAsset` à côté du dossier du jeu (`windows\` et
`CommandoAsset\` côte à côte), ou donner leurs chemins par `COMMANDO_TEXTURES`,
`COMMANDO_MAPS` et `COMMANDO_MODELS`.

## Export Web (HTML)

```sh
./tools/export_web.sh            # exporte dans build/web/
./tools/export_web.sh --serve    # exporte puis sert le jeu sur http://localhost:8000
./tools/export_web.sh --debug    # export en mode débogage
```

Le script cherche Godot dans la variable `GODOT`, puis dans le PATH, puis à son emplacement par défaut.

**Version affichée.** Le menu indique en bas à droite la version, le numéro de build et le commit avec sa date, par exemple « Version 0.1 · build 382 (e7598cb) du 30/11/2026 à 22:06 ».
- La version se règle dans `project.godot` (`application/config/version`).
- Le numéro de build est le nombre de commits.
- La mention « avec modifications locales » signale un arbre de travail modifié.
- En développement, ces informations sont lues dans git au lancement. À l'export, le greffon `addons/build_info` les joint au jeu (`build_info.json`), car le jeu exporté ne peut pas lancer git.

Le dossier `build/` n'est pas versionné. La page doit être servie en HTTP : l'ouvrir directement depuis le disque (`file://`) ne fonctionne pas. Les modèles d'export Web de Godot 4.8 doivent être installés. Le jeu Web n'a pas accès au disque : sans paquet, il tourne sans les textures ni les cartes externes (sandbox sans textures). Pour les emporter :

```sh
tools/web_pack.py                          # training_a, training_b, fighter_crash et leurs textures
tools/web_pack.py --maps dam harbour mine  # d'autres cartes
tools/web_pack.py --export                 # prépare le paquet puis lance ./tools/export_web.sh
tools/web_pack.py --clean                  # retire le paquet
```

Le script copie les cartes choisies et les seules textures qu'elles utilisent (plus celles des scènes du jeu) dans `web_assets/` (non versionné, environ 14 Mo pour les trois cartes) et ajoute ce dossier au filtre d'inclusion du préréglage Web. Les licences des textures UFO:AI sont mélangées : à vérifier avant de publier le jeu (voir `assets/TEXTURES.md`).

## Contrôles

Équipe : trois opérateurs au départ (Alpha, Bravo, Charlie), jusqu'à sept. Dans l'écran « Opérateurs », le bouton « + » au bout des portraits en ajoute un (Delta, Echo, Foxtrot, Golf), « Retirer de l'équipe » renvoie un opérateur ajouté (Ctrl+Z annule). En mission, les opérateurs ajoutés arrivent en rangs à côté de l'équipe, du côté le plus loin des ennemis. En campagne aussi : l'équipe part avec autant de places que d'opérateurs au démarrage.

| Action | Touche (AZERTY) |
|---|---|
| Sélectionner | Clic gauche, rectangle, touches 1 à 6, 7 du pavé numérique pour un septième opérateur (Maj : ajouter ; Ctrl : centrer aussi la caméra sur l'opérateur) |
| Marcher / courir (la course s'entend à 2,5 m ; la marche est silencieuse) | Clic droit / double clic droit |
| Se tourner sur place à gauche / à droite, tant que la touche est tenue (un seul opérateur sélectionné ; vue tactique ; un ordre en cours est annulé ; la caméra ne bouge pas) | Ctrl + A / Ctrl + Z |
| Arrêter une unité en route (puis choisir une autre destination) | Clic droit pendant qu'elle marche |
| Interrompre une course (vers un point, une caisse, un ennemi, un véhicule) ; les opérateurs restent sélectionnés | Clic gauche ou clic droit sur la carte pendant qu'ils courent |
| Tirer sur un ennemi (de sa place : hors de portée ou derrière un obstacle, l'opérateur le garde en joue et attend qu'on le rapproche) | Clic droit sur l'ennemi |
| Tir libre (rafale de 5 coups sur un mur, un objet ou le sol) | : (touche à droite de « ; » en AZERTY), puis clic gauche sur le point |
| Lance-grenades MGL : un obus sur n'importe quel point de la carte. La cible au sol (cercle de souffle) est verte à portée (6 à 35 m de l'opérateur), rouge sinon ; hors de portée, le tir est refusé | Tir libre, puis clic gauche sur le point |
| Porter un corps (ennemi mort ou assommé) / le déposer | ! (touche à droite de « : » en AZERTY), puis clic gauche sur le corps ; de nouveau ! pour le déposer |
| Couteau (élimination silencieuse) | V, puis clic gauche sur l'ennemi |
| Assommer | B, puis clic gauche sur l'ennemi |
| Brouilleur de drones (équipement, 2 charges au plus) : aveugle et fige 15 s les drones à moins de 25 m (ils font du surplace, plus faciles à abattre) | H (ou bouton « Brouilleur » du HUD) |
| Abattre un drone de surveillance : tir libre sur le drone (au silencieux, le bruit reste discret ; il s'écrase au sol) | Tir libre, puis clic sur le drone |
| Taser (équipement, 2 cartouches au plus) : l'opérateur s'approche à 5 m et tire ; le garde touché s'effondre, inconscient 25 s, et peut être ligoté (sûr à moins de 2,5 m, 3 fois sur 4 au-delà) | 9, puis clic gauche sur l'ennemi |
| Corps à corps au choix (assommer, couteau, hachette si équipée, balayage, projection, désarmer, bouclier humain, ligoter un ennemi assommé, revêtir son uniforme ; sur un otage : relâcher, assommer) | Clic du milieu sur l'ennemi, puis choix dans le menu circulaire |
| Déguisement : « Revêtir son uniforme » sur un soldat assommé (5 s, accroupi). Debout, au pas, sans viser ni porter de corps, les soldats le repèrent bien plus lentement ; l'officier et le chien ne s'y trompent pas. L'alerte donnée, plus de faux-semblant | Clic du milieu sur l'ennemi assommé |
| Parer un coup | I, juste avant que l'ennemi frappe (option du menu pause : parade automatique au hasard) |
| Lancer le couteau (jusqu'à 7 m) | T, puis clic gauche sur l'ennemi ; passer sur le corps pour le ramasser |
| Ramasser du ravitaillement (chargeurs, grenades, fumigènes, trousse de soins, grappin ; un ennemi abattu laisse un chargeur) : l'opérateur prend ce qui lui manque, le reste demeure | Passer dessus à pied (clic droit à côté) |
| Caillou de diversion (jusqu'à 14 m) | T, puis clic gauche au sol : les ennemis à moins de 7 m vont voir |
| Grenades à la main : une seule touche. Le premier appui arme le dernier type utilisé ; chaque appui suivant passe au type suivant que l'équipe possède (grenade, fumigène, assourdissante), en boucle ; sans autre type, il désarme | N (une ou plusieurs fois), puis clic gauche au sol |
| Grenade explosive (équipement, jusqu'à 12 m) | N, puis clic gauche au sol |
| Grenade assourdissante (équipement, jusqu'à 12 m) : les ennemis à moins de 8 m qui la voient sont sonnés 3 à 7 s (ni vue, ni tir, ni défense : à désarmer, assommer ou saisir), puis en alerte | N jusqu'à « Assourdissante », puis clic gauche au sol |
| Poser une charge explosive / la faire sauter à distance | K / L |
| Poser une charge à retardement (saute seule au bout de 10 s, compte à rebours affiché ; L la fait sauter plus tôt) | Maj + K |
| Grenade fumigène (équipement, jusqu'à 12 m) | N jusqu'à « Fumigène », puis clic gauche au sol : le nuage cache les opérateurs aux ennemis |
| Lance-grenades M320 sous le canon (équipement « Grenades de 40 mm ») : l'opérateur s'approche à 35 m, épaule et tire ; l'obus vole presque droit et éclate à l'impact, au sol ou contre un mur (3,5 m). Pas à moins de 6 m. Possible à bord d'un véhicule ou en vol | ù (touche à droite de M en AZERTY), puis clic gauche au sol ; comme N, chaque appui passe à l'obus suivant (explosif, fumigène, lacrymogène) |
| Obus fumigène de 40 mm (M320, équipement) : le nuage naît là où l'obus touche, jusqu'à 35 m | ù jusqu'à « Obus fumigène », puis clic gauche au sol |
| Obus lacrymogène de 40 mm (M320, équipement) : le gaz ne cache rien, mais les gardes dedans suffoquent (ni vue, ni tir, ni défense, jusqu'à 2 s après en être sortis), toussent (leurs voisins viennent voir), puis passent en alerte. Les opérateurs sont masqués | ù jusqu'à « Lacrymogène », puis clic gauche au sol |
| Pousser / tirer une caisse | P, puis clic gauche sur le côté de la caisse ; clic droit au sol pour la déplacer dans l'axe ; W pour lâcher |
| Faire pivoter la caisse tenue d'un huitième de tour (pour la pousser en diagonale) | Maj + P |
| Caisse lourde (cerclée de fer) : un second opérateur la saisit par un autre côté, puis l'un des deux reçoit l'ordre de la déplacer | P, puis clic gauche sur la caisse, pour chacun |
| Grimper sur une caisse | Clic droit sur la caisse (un ordre au sol fait redescendre) |
| Monter dans le convertible (soute, par la rampe arrière ; Osprey ou quadrirotor posé : par la porte d'équipage (avant droite sur l'Osprey, avant gauche sous l'aile sur le quadrirotor) si elle est plus proche, et on en ressort par elle si le point visé en est plus près que la rampe) | Clic droit sur l'appareil ; clic droit au sol pour redescendre |
| Hélitreuillage : en vol stationnaire, porte ouverte, les opérateurs sélectionnés rejoignent le pied de la corde et sont treuillés jusqu'à la soute (le VIP qui les suit aussi) | Clic droit sur l'appareil en vol |
| Appeler le convertible d'extraction (cartes qui en ont un) : il se pose sur sa zone, repart seul quand tout le monde est à bord et les objectifs remplis | Clic milieu sur un opérateur au sol, « Appeler l'extraction » |
| Renvoyer l'appareil d'insertion, une fois la soute vide (il pourra revenir en extraction) | Clic milieu sur un opérateur au sol, « Renvoyer l'appareil » |
| Diversion : l'appareil parti passe une fois en rase-mottes au-dessus d'un point ; les sentinelles alentour vont voir | Clic milieu sur un opérateur au sol, « Diversion », puis clic sur la carte |
| Servir une tourelle de défense (mitrailleuse lourde) : elle tire seule sur l'ennemi le plus proche dans son champ | Se tenir sur le disque rouge, derrière l'arme |
| Couper le courant de la plateforme pétrolière (lampes, projecteurs et tourelles éteints 75 s ; 3 min après une charge sur les turbogénérateurs) | Se tenir sur le disque jaune devant le tableau électrique de la machinerie |
| Enfiler une tenue de nageur (recycleur, palmes ; gilet et sac laissés) au local de plongée | Se tenir 2 s sur le disque jaune devant les vestiaires |
| Couper les caméras de surveillance (cône rouge : un opérateur qui y reste à découvert donne l'alerte) | Entrer dans la salle de commandement ou les transmissions du bloc, sans garde debout dedans ; la coupure de courant les éteint aussi |
| Brouiller la radio d'une plateforme pétrolière (4 min sans appel de renforts) | Touche du brouilleur dans la salle des transmissions du bloc ou le local radio |
| Voler l'hélicoptère du ravitaillement (posé à heure fixe sur le pont d'envol, annoncé une minute avant) | Toute l'équipe à moins de 7 m de l'appareil posé, sans garde debout à moins de 14 m, 3 s |
| Neutraliser un plongeur ennemi (patrouille sous l'eau, tache de sa lampe devant lui ; il repère les nageurs en surface et les bulles) | Arriver en plongée à moins de 1,6 m de lui, hors de sa lampe |
| Coup de vent en mer (annoncé une minute avant) | Houle forte, vedette et aéroglisseur ralentis, le convertible ne décolle plus au plus fort ; le vent retombe ensuite |
| Soigner un otage blessé (il ne suit personne avant) | 1,5 s sur le disque de l'armoire de l'infirmerie (bloc, premier étage) : trousses refaites et trousse d'urgence ; puis 3 s à côté de l'otage |
| Éteindre la torchère (de nuit, elle éclaire le nord-est de la plateforme comme un lampadaire ; sa flamme brûle les appareils qui la frôlent) | Rester au pupitre d'arrêt d'urgence de la salle de contrôle, sans garde dedans |
| Ouvriers civils (combinaisons blanches, selon leurs heures de quart) | Vu de face à moins de 8 m, un ouvrier crie à l'aide (les gardes accourent) puis se terre ; s'en approcher à 2 m avant le fait taire. Ne pas les blesser (bonus) |
| Pétrolier gardé (carte d'essai) | Un garde en ronde sur le pont, un autre sur le toit du château, deux hommes d'équipage (combinaisons orange) ; le projecteur du château balaie le nord de la plateforme |
| Appeler le monte-charge, ou partir au niveau suivant (il emporte opérateurs, corps et caisses ; son moteur attire les gardes) | 1 s sur le disque jaune d'un pont ou de la plate-forme |
| Fuir en canot de sauvetage (toute l'équipe et les VIP à bord) | Monter dans le canot depuis le pont, se tenir 2 s sur le disque jaune de la barre |
| Ouvrir la purge du collecteur de gaz (fuite : alarme, les gardes évacuent vers les canots ; un coup de feu dans le nuage l'embrase) | Se tenir 2 s sur le disque jaune devant le collecteur ; ou une charge à côté |
| Déplacer le conteneur de la grue de l'annexe (il ferme ou rouvre le débouché de la passerelle) ; la plate-forme de la grue est un point haut | Monter par l'échelle, se tenir sur le disque jaune de la plate-forme |
| Rentrer le convertible dans son hangar ou l'en sortir (plateforme pétrolière) : le tracteur de piste le remorque, l'équipe à bord ; un décollage ordonné dans le hangar le sort d'abord | Se tenir sur le disque jaune du poste, contre le mur du hangar |
| Monter dans le Sabre (véhicule léger, cinq places : volant, chef de bord, arrière gauche, arrière droit, tourelle) | Clic droit sur le véhicule |
| Rouler en Sabre jusqu'à un point (chemin à la mesure du véhicule, assez loin des murs et des autres véhicules ; il ne traverse rien, longe un obstacle et s'arrête « Passage bloqué » s'il ne peut plus avancer ; un point derrière lui à moins de 12 m : il y recule (3 m/s) ; bloqué de face, il manœuvre en marche arrière en braquant, puis repart ; il faut quelqu'un au volant ; le moteur s'entend à 24 m) | Clic droit au sol avec un opérateur à bord sélectionné |
| Mantis : monter ou descendre l'ascenseur arrière (opérateur sur la plateforme ou au tableau près de la porte latérale ; personne dessous) ; décoller quand toute l'équipe et les véhicules demandés sont dans la soute et les autres objectifs remplis (cartes où on peut le voler) | Clic milieu sur un opérateur dans la soute ou sur la plateforme |
| Prometheus : monter ou descendre la plateforme ventrale (ascenseur entre le sol et la soute ; on y monte à pied ou en véhicule), faire monter toute l'équipe sur la plateforme, décoller (un opérateur au poste de pilotage, en haut de la galerie de la soute), se poser, tour de piste, partir pour une extraction (toute l'équipe à bord, objectifs remplis) | Clic milieu sur un opérateur à bord ou sur la plateforme, ou sur la coque (posé ou en vol) |
| Centre de commandement mobile : le déployer ou le replier (un opérateur au poste de manœuvre, cadre jaune à l'avant du plateau ; personne d'autre à bord ni sous les flancs), le faire rouler replié le long de son itinéraire ou l'arrêter, couper ou rallumer ses lumières | Clic milieu sur le centre (un opérateur à bord) ou sur un opérateur à bord |
| Mantis : monter un véhicule dans la soute (garé sur la plateforme descendue, la plateforme le recentre) | Menu de bord du véhicule (clic milieu sur un opérateur à bord) : « Monter l'ascenseur » |
| Garer le Sabre dans la soute du convertible (posé, rampe abaissée, moitié avant de la soute libre) : il monte la rampe, arceau et antennes repliés, et voyage avec l'appareil ; clic droit au sol pour le faire ressortir en marche arrière | Clic droit sur le convertible avec un opérateur à bord du Sabre sélectionné |
| De nuit, au volant du Sabre : « Allumer / Éteindre les phares » (éteints : 55 % de la vitesse, repéré de près seulement ; allumés : pleine vitesse, repéré jusqu'à 45 m) | Clic milieu sur le conducteur |
| S'abriter derrière le Sabre : accroupis le long de la caisse, côté opposé aux ennemis (la carrosserie prend les balles et s'abîme) | Clic milieu sur le Sabre avec des opérateurs à pied sélectionnés, « S'abriter derrière » |
| S'abriter derrière une voiture civile : elle s'arrête et attend tant que les opérateurs sont contre elle ; accroupis, côté opposé aux ennemis | Clic milieu sur la voiture avec des opérateurs à pied sélectionnés, « S'abriter derrière » |
| Leurre : laisser le moteur du Sabre tourner au ralenti à l'arrêt, même vide ; son bruit attire les gardes | Clic milieu sur le conducteur, ou sur le Sabre avec un opérateur à pied tout près, « Moteur au ralenti » |
| Se ravitailler au Sabre (dotation de départ ; quatre lots) | Clic milieu sur un passager, ou sur le Sabre avec des opérateurs à pied sélectionnés (ils vont au hayon), « Se ravitailler » |
| Coucher sur le plateau du Sabre un corps porté ou un otage (ligoté), depuis le hayon : les mains se libèrent ; « Décharger le plateau » pour les reposer au sol | Clic milieu sur le Sabre avec le porteur sélectionné |
| Escorter un VIP en Sabre : il suit un opérateur, qui monte ; le VIP monte derrière lui et descend dans la zone d'extraction | « Suivre » au VIP, puis faire monter son guide |
| Débarquement d'assaut : à l'arrivée, les passagers (ni conducteur ni tireur) descendent et se postent à couvert | Clic milieu sur un passager, « Débarquer à l'arrivée » |
| Barrière de poste de contrôle : la lever ou la baisser (sans bruit), ou la forcer en Sabre (fracas, dégâts) | Clic droit sur la barrière, opérateur à pied sélectionné |
| Mines et IED : un opérateur à pied les repère en passant près (2,5 m) ; les désamorcer | Clic droit sur la mine balisée, opérateur à pied sélectionné |
| Points de passage du Sabre (enchaînés sans arrêt, huit au plus) | Maj + clic droit, passager sélectionné |
| Réparer le Sabre (pneu crevé, moteur touché ou hors d'usage) : l'opérateur va à l'avant, 6 s sur place | Clic milieu sur le Sabre avec un opérateur à pied sélectionné, « Réparer » |
| Chef de bord ou arrière gauche du Sabre : « 7,62 : feu à volonté » (avant et droite, ou arrière et gauche ; 32 m) / « Cesser le feu » | Clic milieu sur le passager |
| Passager du Sabre (pas le conducteur) : « Missile antichar », puis clic sur la cible (90 m, à l'arrêt, 2,5 s de visée ; un par mission) | Clic milieu sur le passager |
| Tireur de la 12,7 : « 12,7 : tir désigné », puis clic sur un ennemi ou un objet (feu concentré jusqu'à ce qu'il tombe) | Clic milieu sur le tireur |
| Au volant du Sabre : « Couper le moteur » (roue libre à 2 m/s, sans bruit, 15 m au plus), « Relancer le moteur » | Clic milieu sur le conducteur |
| Monter dans l'hexapode (marcheur blindé à six pattes, cinq places dans la caisse : pilote, servant de la gatling, trois passagers ; on monte et descend par l'arrière) | Clic droit sur le marcheur |
| Faire marcher l'hexapode jusqu'à un point (il pivote sur place dans les virages serrés ; 2,6 m/s ; chaque foulée s'entend à 14 m). Un point derrière lui à moins de 10 m : il y recule (1,3 m/s) ; coincé sans place pour pivoter, il recule d'abord pour se dégager | Clic droit au sol avec un opérateur à bord sélectionné |
| Monter dans le MRAP (véhicule blindé à six roues, dix places dans la caisse : conducteur, tireur de la tourelle, chef de bord, sept passagers sur les banquettes ; on monte et descend par la porte arrière ; seul le tireur dépasse de la tourelle) | Clic droit sur le véhicule |
| Dans le MRAP : « Descendre », « Prendre le volant », tourelle et feu de la 12,7, roue libre, ralenti (comme le Sabre, en plus lent : 6,5 m/s) | Clic milieu sur le MRAP, opérateur à bord sélectionné |
| Monter dans la vedette (six places : barre et siège dans la timonerie, canon de 20 mm, trois sur la plage arrière ; on monte par la passerelle, ou à la nage au même endroit une fois au large) | Clic droit sur la vedette |
| Piloter la vedette (eau profonde seulement ; elle contourne la terre et les obstacles ; 7 m/s) ; à bord : « Descendre », « Prendre la barre », canon de 20 mm | Clic droit sur l'eau ; clic milieu sur la vedette, opérateur à bord sélectionné |
| Accoster avec la vedette (elle se range bâbord à quai en longeant le bord, puis s'amarre ; « Descendre » pose l'équipage sur le quai) | Clic droit sur le quai, ou sur l'eau tout contre |
| Monter à bord de l'aéroglisseur : à pied par la rampe avant (pont, escaliers, hélipont sont des sols ; les véhicules passent la rampe dans les deux sens) ; entrer dans une passerelle, à pied par sa porte ou aux places (six : commandes, navigateur, tourelle avant tribord, trois autres ; on monte dans la passerelle dont la porte est la plus proche) | Clic droit sur le pont ; clic droit sur l'aéroglisseur |
| Piloter l'aéroglisseur (terre et mer ; il contourne les obstacles, accélère et freine lentement, chasse en virage, pivote sur place, recule vers un point proche derrière lui ; 6 m/s ; la jupe se gonfle et la rampe se relève au départ ; véhicules, hélicoptère et piétons à bord voyagent avec lui) ; à bord : « Descendre », « Prendre les commandes », « Relever / Abaisser la rampe », « Régime lent » (2,5 m/s, entendu à 30 m au lieu de 90), tourelles tribord et bâbord, mitrailleuses de plat-bord, missiles des toits (à l'arrêt) ; l'hélicoptère décolle de l'hélipont et y apponte (« Déplacer » sur l'hélipont) | Clic droit au sol ou sur l'eau ; clic milieu sur l'aéroglisseur, opérateur à bord sélectionné |
| Monter dans le Viper (blindé lourd à coupole, huit places dans la caisse : conducteur, tireur de la coupole, deux mitrailleurs en boule, quatre passagers ; on monte et descend par l'une des échelles des flancs) | Clic droit sur le véhicule |
| Dans le Viper : « Descendre », « Prendre le volant », coupole (triple canon, rafales de trois obus explosifs à 80 m, rien à moins de 12 m), mitrailleuses en boule sur chaque flanc, douze roquettes (comme le missile du Sabre), « Fumigènes » (trois salves : huit nuages autour de lui) ; 5 m/s ; il écrase murets et caisses au pas ; de nuit, ses phares allumés attirent les gardes qui les voient (70 m) | Clic milieu sur le Viper, opérateur à bord sélectionné |
| Monter dans le Wardog (robot quadrupède géant, torse de la longueur du fuselage du Convertible, 16 m au sommet de la tête : pilote, tireur de la tourelle, deux passagers ; il se baisse, ouvre les portes des flancs et déplie ses rampes ; chacun monte par la rampe la plus proche, descend par celle du côté de sa place, et il se relève rampes repliées ; à bord, chacun est assis et visible dans la cabine, son corps s'estompe (pas les pattes, la tête ni les armes) ; [O] le rend opaque puis à nouveau transparent ; en vue subjective, l'opérateur se lève et marche dans la cabine, et se rassied en quittant la vue), le faire marcher (trot, 8 m/s, pivot lent, pieds plantés, il suit le relief et enjambe rochers, murs, murets et talus de moins de 4,5 m, et saute les obstacles jusqu'à 9 m si l'endroit où il retombe est libre ; il lui faut de larges passages, on passe à pied sous son ventre) | Clic droit sur le robot ; clic droit au sol avec un opérateur à bord sélectionné |
| Faire courir le Wardog jusqu'au point (18 m/s, au galop : pattes avant ensemble puis pattes arrière, pas entendus à 40 m au lieu de 22 ; il reprend le pas à l'arrivée) | Double clic droit au sol, opérateur à bord sélectionné |
| Dresser le Wardog sur ses pattes arrière, à l'arrêt (pattes avant pendantes, tête à plus de 20 m) ; « Retomber sur quatre pattes », ou il retombe de lui-même pour marcher ou embarquer | Menu de bord du pilote : « Se dresser » |
| Dans le Wardog : « Tourelle 12,7 » (feu à volonté ou tir désigné) ; « Missile antichar (2) » pour le tireur ou un passager, robot à l'arrêt (le gauche part le premier). Avec un équipage, la tête balaie : radar à 40 m comme l'hexapode | Clic milieu sur le Wardog, opérateur à bord sélectionné |
| Dans l'hexapode : « Descendre », « Prendre les commandes », « Tourelle Gatling », puis « Gatling : feu à volonté » (rafales de 18 coups, 42 m, très bruyant) ou « Gatling : tir désigné ». Avec un équipage, le radar signale les gardes à 40 m, même derrière les murs | Clic milieu sur l'hexapode, opérateur à bord sélectionné |
| Dans le Sabre : « Descendre », « Tout le monde descend », « Prendre le volant », « Tourelle 12,7 », puis « 12,7 : feu à volonté » (tir automatique tout autour, à 45 m ; bruyant) / « Cesser le feu » | Clic milieu sur un opérateur à bord |
| Stingray, au sol ou en vol stationnaire : « Tour de piste » (la rampe se ferme ; décollage, circuit à 32 m/s, puis retour à sa place, posé s'il était au sol ; la caméra suit) | Clic milieu sur un opérateur à bord |
| Stingray, sur la carte du Serenity : « Se garer dans le Serenity » (il entre en vol dans la soute, dont la rampe s'ouvre seule), puis « Sortir de la soute » ; garé, il suit le vaisseau en vol | Clic milieu sur un opérateur à bord |
| En vol stationnaire : « Déplacer », puis clic sur la carte (l'appareil y vole et s'arrête la corde au-dessus du point : bout de la rampe, ou potence du quadrirotor et du DAP ; la corde de rappel descend sur le toit ou le sol en dessous). Il ne se pose que sur un terrain plat (DAP : dévers de 8° au plus, Osprey et quadrirotor : 6°, une roue après l'autre). Osprey, quadrirotor et Stingray : « Vol rapide (mode avion) », puis clic : au-delà de 120 m, il monte au-dessus des obstacles du trajet, bascule ses nacelles, rentre le train, vire en s'inclinant si le point n'est pas devant, et traverse la carte bien plus vite, mais on l'entend à 90 m tout du long. « Prendre de l'altitude » / « Perdre de l'altitude » : paliers de 10, 20 et 30 m ; plus haut, le bruit des rotors porte moins loin (40, 28, 16 m) mais la corde est plus longue | Clic milieu sur un opérateur dans la soute |
| Depuis la soute en vol, porte ouverte : tir des opérateurs (un fusil de précision porte jusqu'à 1,6 fois plus loin grâce à la hauteur ; précision réduite par les vibrations, surtout dans les 4 s qui suivent un mouvement) | Clic droit sur un ennemi |
| À bord, blessé (moins de 60 % de santé) : « Évacuer le blessé » (il quitte la mission, sauvé, sans compter comme perdu) | Clic milieu sur l'opérateur dans la soute |
| En vol stationnaire : « Élinguer » une caisse ou un Sabre vide sous l'appareil, puis « Larguer la charge » ailleurs | Clic milieu sur un opérateur dans la soute |
| À bord : « Ravitaillement » (dotation de départ : munitions, grenades, fumigènes, trousses, charges ; trois lots par appareil) | Clic milieu sur un opérateur dans la soute |
| À bord : une entrée par arme (« Canon latéral » ; Osprey : aussi « Canon de rampe », vers l'arrière, rampe abaissée ; DAP : « Minigun droit » et « Minigun gauche ») : l'opérateur gagne le poste et l'arme tire seule par rafales sur les ennemis en vue de son côté, à 40 m ; bruyant / « Lâcher » ; « Ouverture » / « Fermeture » de la porte (rampe), « Monter » (vol stationnaire) / « Atterrir » ; Osprey rangé : « Déplier l'appareil » (14 s : aile, nacelles, pales) avant de décoller, « Descendre en rappel » (en vol, porte ouverte), « Piloter » (décoller avec toute l'équipe, sur les cartes où cela termine la mission) ; DAP en stationnaire : « Appui feu (passe de tir) », puis clic sur la cible (deux passes : il recule, pique en tirant roquettes et canons de 30 mm (obus traçants, éclatants la nuit ; les gardes dans l'axe courent se mettre à couvert sur le côté), dégage et revient, en passant au-dessus des toits et du relief ; réarmé après 45 s posé ; dangereux pour les opérateurs à moins de 5 m) | Clic milieu sur un opérateur dans la soute |
| Tirer depuis l'appareil en vol (porte ouverte) | Clic droit sur un ennemi, opérateurs à bord sélectionnés |
| Ouvrir / fermer une porte, crocheter une porte verrouillée | Clic droit sur la porte (on passe aussi une porte fermée en marchant : elle s'ouvre) |
| Prendre une clé (posée au sol, ou laissée par le garde qui la portait, abattu ou assommé) : les portes qu'elle ouvre se déverrouillent | Passer dessus (repère doré au sol) |
| Soigner le blessé le plus proche (trousse de soins) / lever ou baisser le bouclier balistique (il faut une arme secondaire) | 7 / 0 (équipement rare : emplacements 7 à 0, avec 8 grappin et 9 Taser) |
| Grappin (équipement) | 8, puis clic gauche sur un point en hauteur : l'opérateur lance le grappin et monte à la corde |
| Échelle, muret | Clic droit sur le toit ou de l'autre côté : le chemin passe par l'échelle ou enjambe le muret |
| Arme à la bretelle / en main | G (bascule) |
| Se fondre dans la foule (missions à tenue de rigueur, comme Centre de commandement ou La Tour) : tenue civile choisie dans l'écran « Opérateurs » (onglet Tenue), sans équipement militaire, pistolet-mitrailleur à la bretelle, debout et au pas | G pour libérer les mains, puis marcher |
| Arme secondaire / principale | Y |
| Blessures et fatigue : sous 85 % de ses points de vie, un opérateur boite (80 % de la vitesse, 60 % en rampant) jusqu'aux soins ; la blessure se garde d'une mission réussie à la suivante. La course et le port d'un corps vident l'endurance (jauge sous la vie) : à bout de souffle, il marche | Soigner : 7 (trousse de soins) |
| Éteindre une lampe : tir libre sur l'ampoule (ou détruire le groupe électrogène qui l'alimente). La nuit, un opérateur dans la lumière se voit d'aussi loin que de jour ; dans le noir, les gardes voient moins loin. Un garde vient changer l'ampoule (6 s) | Tir libre, puis clic sur l'ampoule |
| Lampe de l'arme de poing (HK45 silencieux à lampe) : la nuit, éblouit 1,5 s un garde à moins de 8 m qui regarde dans le faisceau ; mais un opérateur à lampe allumée se voit à 30 m | Maj + Y |
| Recharger | M |
| Annuler l'ordre en cours | W (clic droit pour annuler une action V / B / T / P armée) |
| Accroupi / rampé | C / X (bascule) |
| Plonger / remonter (à la nage ; sans la tenue de nageur : apnée courte, bulles en surface) | C ou X |
| Roulade vers le curseur (finit couché) | , (touche à droite de N en AZERTY) |
| Déplacer la caméra | ZQSD, flèches, bord d'écran, clic molette maintenu |
| Suivre le Sabre en route (passager sélectionné ; reprendre la caméra à la main suspend le suivi jusqu'à l'arrêt) | Automatique, option « La caméra suit le véhicule en route » |
| Zoom | Molette |
| Rotation de la caméra | A / E (maintenir) |
| Monter / descendre la caméra (vue plus plongeante ou plus rasante ; en vue subjective : lever ou baisser les yeux) | R / F (maintenir) ; vue la plus rasante réglable dans la page « Configuration » (10° à 35°) |
| Centrer sur l'unité | Origine |
| Vue subjective (un seul opérateur sélectionné) ; flèches ou ZQSD : avancer, reculer, tourner ; A, E : pas de côté ; Maj : courir ; glisser molette : regarder autour ; les clics dans la scène visent le réticule, au centre ; clic gauche sur un ennemi : tirer | 1 du pavé numérique : à la 1re personne ; 3 du pavé : à la 3e personne (derrière l'épaule ; 2 du pavé : changer d'épaule) ; l'autre touche change de vue, la même revient en vue de dessus |
| Vue subjective : viser (vue resserrée ; dans la lunette à la 1re personne avec le fusil de précision, le HK417 ou le Hécate II) ; la précision du tir ne change pas | maintenir Ctrl |
| Vue subjective : passer à un autre opérateur sans quitter la vue | 1 à 6 (7 du pavé numérique), son portrait, ou clic gauche sur lui |
| Vue subjective : action sur ce que vise le réticule, à moins de 5 m (assommer, ligoter, porter ou déposer un corps, porte, barrière, mine, ramasser, échelle, caisse, véhicule) ; son nom s'affiche sous le réticule | U, ou 0 du pavé numérique |
| Vue subjective : regard libre, la souris tourne la vue sans maintenir la molette (réglage conservé, aussi dans les Options) | 5 du pavé numérique |
| Passer la cinématique d'ouverture (« Convoi de nuit », « Nuit sans lune », « Base aérienne », « Centre de commandement », « Feux éteints », « Nid de frelons », « Station polaire », « Quartier sous la pluie », « Pont aérien », « Ligne de front », « Col silencieux », « Le Mantis », « La Tour », « Dernier vol » ; option « Cinématique d'ouverture » pour la désactiver) | Échap |
| Passer le générique du lancement (option « Générique au lancement du jeu » pour le désactiver) | Échap, Entrée ou clic gauche |
| Passer la cinématique de sortie, jouée en quittant le jeu (option « Cinématique en quittant le jeu » pour la désactiver) | Échap |
| Transmission d'état-major (au chargement d'une mission ; option pour la désactiver) : taper tout le message, puis la fermer une fois la mission chargée | Échap, Entrée ou clic gauche |
| Passer la scène de départ de l'appareil d'extraction | Échap |
| Compte rendu de fin de mission : taper tout le texte d'un coup | Échap ou clic sur le texte |
| Pause tactique (ordres possibles) | Espace |
| Ordres simultanés (déplacement, attaque, lancers, charge, mise à feu, soins, roulade, posture, rechargement, arme, bouclier…) | Tab (préparer / abandonner), Entrée (exécuter) |
| Enchaînement d'ordres (en préparation : l'ordre s'ajoute à la suite de ceux de l'unité) | Alt + ordre |
| Signal (rendez-vous) : les unités sélectionnées s'y attendent avant de poursuivre leurs ordres | J |
| Retirer le dernier ordre préparé (unités sélectionnées) | Retour arrière |
| Étage affiché (cartes à bâtiments) | Page suiv. (descendre), Page préc. (monter ; au-dessus du dernier étage, tout s'affiche) |
| Aide (toutes les commandes, jeu en pause) | F1 (Échap ou clic pour fermer) |
| Journal des objectifs / minicarte | F2 / F3 (clic sur la minicarte : centrer la caméra) |
| Masquer / afficher l'astuce (didacticiel, carte du Serenity ; sur cette dernière, le choix est retenu d'une partie à l'autre) | F4 (ou × et « ? Astuce ») |
| Sauvegarde rapide / la charger (une par mission ; aussi dans le menu pause et l'écran de fin ; pas en campagne) | F5 / F9 |
| Déplacer les cartouches des opérateurs (ensemble) ou la barre des commandes ; la place est retenue. « Remettre l'interface en place » (Options) rend celles d'origine | Glisser une cartouche ; glisser la barre, même par un bouton |
| Fenêtre d'astuce : la déplacer, changer sa hauteur (le texte défile s'il ne tient pas), revenir à la place et à la taille d'origine | Glisser son titre ; glisser la poignée du bas ; molette ; double clic sur le titre |
| Opérateurs à bord d'un appareil (DAP, Osprey, convertible) : la coque s'estompe pour les désigner ; la rendre opaque, puis à nouveau transparente | O |
| Opérateurs à bord du Viper : découper la caisse au-dessus et autour de chacun (on le voit à sa place ; clic gauche pour le sélectionner, clic milieu pour son menu de bord), puis la refermer | O |
| Abaisser ou relever les jumelles de vision nocturne : vue verte (abaissées d'office la nuit) | ² (à gauche de 1) |
| Vue thermique (un opérateur a une lunette thermique) : niveaux de gris, gardes, chiens et opérateurs en blanc, fumée et gaz transparents. La lunette fait aussi viser sans gêne à travers la fumée (arme principale en main) | ² : jumelles, puis vue thermique, puis rien |
| Menu pause (reprendre, recommencer, aide, options, menu, quitter) | Échap (annule d'abord une action V / B / T… armée), ou la croix de la fenêtre pendant une mission |
| Changer les touches : Options (menu pause) ou Configuration (menu de démarrage), « Touches du clavier… ». Clic sur une touche, puis appui sur la nouvelle ; une touche déjà prise est échangée avec l'autre action ; « Touches d'origine » revient au réglage ci-dessus. Les touches de ce tableau sont celles d'origine | Souris |
| Quitter | Menu pause (Échap), « Quitter » |

Les touches sont définies par position physique dans l'InputMap : sur un clavier QWERTY, ZQSD devient WASD et A/E devient Q/E.

## Campagne

Onglet « Campagnes » du choix de carte : « Nouvelle campagne » dans un des trois emplacements de sauvegarde, puis la carte d'opérations. Les missions s'y débloquent en branches (choix exclusifs, branches d'échec, missions facultatives) ; un opérateur tué l'est pour toute la campagne et une recrue de la réserve prend sa place. L'équipe compte autant de places que d'opérateurs au démarrage (trois à sept) ; on en ouvre d'autres, jusqu'à sept, avec des membres de la réserve (« ajouter un opérateur de la réserve » sous l'équipe) ; une place vide sans remplaçant reste vide et l'équipe part sans elle, à trois au moins. Pas de « Recommencer » : un échec ouvre une autre mission, et abandonner (menu de pause) compte comme un échec. Plan et règles : `CAMPAIGN.md` ; campagnes dans `campaigns/` (`CampaignInfo`).

## Éditeur de mission

Un greffon de l'éditeur Godot (`addons/mission_editor`, activé dans le projet) sert à modifier les missions (voir `MISSION_EDITOR.md`). Ouvrez la scène d'une mission (`scenes/levels/<dossier>/<dossier>.tscn`) : décors, unités et textures s'affichent dans la vue 3D, et l'onglet « Mission » apparaît dans le panneau de droite.

- **Carte** : nuit ou jour (avec l'éclairage), tenue de rigueur ; heure qui avance (`time_flow` dans l'inspecteur de la racine : minutes de mission par seconde ; l'aube, à 05:00, rend aux gardes leur vue de jour ; objectif bonus « repartir avant l'aube ») ; limites de la caméra (cadre bleu clair au sol, poignées au milieu des bords quand `CameraRig` est sélectionné, bouton pour les caler sur le terrain) ; « Vue du jeu » : fenêtre qui montre la carte sous l'angle et le zoom de la caméra du jeu (glisser, molette, rotation de 45°, retour au départ) ; couverture des gardes (case à cocher) : le sol se colore selon ce que voient les gardes, en rouge la zone proche (vu accroupi), en jaune la zone lointaine (vu debout), recalculée à chaque changement ; météo (case à cocher) : la neige et la pluie de la carte tombent aussi dans la vue 3D (sans le bruit).
- **Pose** : choisissez un élément de la palette, puis cliquez sur le sol dans la vue 3D (deux clics pour un tracé : mur, route, trottoir, piste ; un clic par point pour une ronde ou un passant, double-clic ou Entrée pour finir, Retour arrière pour retirer le dernier point). Grille de 0,5 m (case à cocher), pose sur les toits et les étages visés (case à cocher), R / Maj+R pour tourner de 15°, clic droit ou Échap pour arrêter. Chaque pose s'annule par Ctrl+Z.
- **Palette** : décor (dont l'immeuble à étages) ; obstacles (mine, engin improvisé, barrière) ; équipe (opérateur, VIP) ; ennemis (garde posté, garde en ronde, pick-up armé, avion ennemi : deux clics pour le tracé ; drone de surveillance : ronde point par point ; renforts) ; civils (invité, passant, boucle de voitures : deux coins opposés) ; objectifs (porteur des documents, groupe électrogène, dépôt de carburant) ; zone d'extraction, convertible (et ses cellules), Pelican, Serenity, Erebus, plateforme pétrolière, Sky Master, Sabre, hexapode, Wardog, MRAP, Viper, vedette, aéroglisseur, aire de poser.
- **Animation** : ▶ Lecture, barre de temps (3 min), vitesse × 1 à × 8, ⏮ ; rondes, pick-ups, avions, passants et voitures avancent comme en jeu (silhouettes, cône de vue des gardes), sans rien enregistrer.
- **Repères** dans la vue 3D : cône de vue des gardes (réduit la nuit), rondes des gardes, pick-ups et avions en vert (sens de marche, retour au premier point, pointillé jusqu'à l'unité), trajets des passants et des voitures avec une poignée par point, portée du klaxon et du moteur du Sabre. Le trajet d'un passant ou d'une voiture sélectionné gagne ou perd des points depuis le dock ; les rondes sont des `Path3D` (sous `PatrolPaths`), modifiés avec les outils de chemin de Godot.
- **Informations** : objectifs de la mission, modifiés sur place (identifiant, texte, ordre, ajout, retrait ; Ctrl+Z annule), avec leur cible sur la carte (un clic la sélectionne ; ⚠ si elle manque). « Titre, description, camouflage, date : inspecteur » ouvre `mission.tres` (dont la date et l'heure fictives de l'opération, affichées en jeu ; vides, celles du lancement), enregistré avec la scène ; « Créer les informations » pour une nouvelle mission.
- **Nouvelle mission** : tapez un nom de dossier (minuscules, chiffres, `_`) en haut du dock et choisissez le terrain (taille de 40 à 200 m, sol, nuit) : la scène `scenes/levels/<dossier>/<dossier>.tscn` (terrain, trois opérateurs, extraction) et son `mission.tres` sont créés et ouverts ; la mission apparaît aussitôt dans le choix des missions du jeu.
- **Vérifier** : équipe, objectifs et leurs cibles, trajets des rondes, nombre de gardes (au-delà de 40, la carte ralentit), chemins depuis le premier opérateur vers chaque cible et l'extraction, par les échelles, portes, murets et fenêtres, et à défaut par une corde de grappin (indique d'où la lancer) ; placement : opérateurs vus dès le départ, unités dans un obstacle ou superposées, caisses qui se chevauchent, éléments hors du terrain ou loin des limites de la caméra, points de ronde inaccessibles. Un clic sur un problème sélectionne le nœud en cause. Lancée aussi à chaque enregistrement (case à cocher), résumée sous le titre du dock.
- **Essayer** : enregistre la scène et la lance seule.
- Les raccourcis se changent dans Éditeur > Paramètres de l'éditeur > Raccourcis (« mission_editor »).
- **Cartes de série** : elles se modifient dans l'éditeur, leur scène est la source (les générateurs `tools/gen_*.py` ont été retirés ; seul reste celui du gabarit des nouvelles missions, `tools/gen_mission_template.py`).

Vérification sans toucher au projet : `tools/editor_check/check_all.sh` ouvre les missions dans l'éditeur (dans une copie), les enregistre et les compare aux originales.

Coque du Mantis : régénérée depuis la maquette STL par `tools/mantis_mesh.py` puis `tools/godot/mantis_mesh.gd` (voir `assets/models/mantis/README.md`).

## Tests

Les tests utilisent [GUT](https://github.com/bitwes/Gut) 9.7.1 (licence MIT), installé dans `addons/gut`.

```sh
./tools/run_tests.sh                                   # toute la suite (environ 6 min)
./tools/run_tests.sh -gdir=res://tests/unit            # tests unitaires seuls (quelques secondes)
./tools/run_tests.sh -gselect=test_crate.gd            # un fichier
./tools/run_tests.sh -gselect=test_crate.gd -gunit_test_name=push   # un test
```

Le script renvoie un code non nul si un test échoue. Dans l'éditeur, le panneau « GUT » (en bas) lance les mêmes tests.

- `tests/unit/` : logique pure, sans scène (cône de vision, points de vie, lecture des cartes UFO:AI, textures et dossiers externes, sons).
- `tests/gameplay/` : parties jouées dans le terrain d'essai (escalade, fusillade, postures, corps à corps, prises par derrière, lutte, parade, lancer de couteau, caisses, sons).
- `tests/levels/` : didacticiel, didacticiel des ordres simultanés, base aérienne (convertible), cartes `training_a`, `training_b` et `fighter_crash` (ignorées si le fichier de carte est absent) et menu de démarrage.
- `tests/helpers/level_test.gd` : classe de base `LevelTest` (chargement d'un niveau, attente en images de physique, mise à l'écart des ennemis).

Les tests de jeu tournent en temps réel simulé : ils sont lents (quelques secondes chacun) mais vérifient le comportement réel. Les tirages au sort sont rendus reproductibles par `seed()` ; un test qui dépend d'une probabilité la fixe sur une copie des réglages de l'unité (`own_stats`).
