# Changelog

## Première ébauche (M0 partiel, aperçu de M1 et M2)

- Arborescence du projet, autoloads `EventBus`, `GameState`, `SelectionManager`, InputMap, noms des couches de collision.
- Caméra isométrique orthographique : déplacement, zoom, rotation par pas de 90°, limites.
- Unité `Commando` : sélection (clic, rectangle, touches), déplacement par `NavigationAgent3D`, marche/course, postures debout/accroupi/rampé.
- Modèle 3D procédural d'opérateur des forces spéciales modernes (`SoldierModel`), animé par code.
- Niveau `sandbox` : sol, murs, caisses, navigation générée au chargement, trois opérateurs.

## Ennemi et cône de vision (M3)

- `Enemy` : patrouille en boucle sur les points d'un `Path3D`, avec pause à chaque point.
- `VisionComponent` : cône affiché au sol, occulté par les murs et les caisses, zone proche (détection immédiate) et zone lointaine (cibles debout uniquement).
- Jauge de détection progressive au-dessus de l'ennemi, états `PATROL` / `SUSPICIOUS` / `ALERT`, cône vert / jaune / rouge.
- Indicateur d'alerte global dans le HUD.

## Poursuite et tir en alerte

- En alerte, l'ennemi court vers la cible jusqu'à portée, vise puis tire (traceur, bruit `gunshot`) ; précision décroissante avec la distance et la posture de la cible.
- Cible perdue de vue : il court à sa dernière position connue, y attend, puis reprend sa patrouille.
- `HealthComponent` : points de vie des commandos, affichés dans le HUD ; mort d'un opérateur (corps au sol, retiré de la sélection, message d'échec).

## Tir des opérateurs

- Clic droit sur un ennemi : les unités sélectionnées s'approchent jusqu'à avoir une ligne de tir, puis tirent jusqu'à sa mort.
- Les ennemis ont des points de vie ; un ennemi touché passe en alerte vers le tireur ; mort, il reste au sol et son cône disparaît.

## Munitions limitées

- Chargeur de 10 cartouches et 20 en réserve par opérateur ; rechargement automatique à chargeur vide ou manuel (R), 2 s.
- À sec, l'opérateur cesse d'attaquer et refuse les ordres d'attaque ; le HUD affiche chargeur / réserve.

## Collisions entre unités

- Opérateurs et ennemis se bloquent physiquement et se contournent (évitement de `NavigationAgent3D`).
- Une unité à l'arrêt ne se fait pas pousser ; une destination occupée par une autre unité met fin à l'ordre à proximité.

## Rotation fluide de la caméra

- La caméra tourne en continu tant que A / E est maintenue, avec accélération et arrêt progressifs.

## HUD

- Portraits des opérateurs en bas à gauche : numéro, nom, barre de vie, posture, munitions, surbrillance de sélection ; clic pour sélectionner, double clic pour centrer la caméra.
- Barre d'actions en bas à droite : accroupi, rampé, recharger, stop (nouvelle touche F), avec infobulles.
- Indicateur d'alerte en haut à droite ; thème unique `res://assets/ui/theme.tres`.

## Grimper sur les caisses

- Clic droit sur une caisse : un opérateur sélectionné la rejoint et grimpe dessus ; un ordre au sol le fait redescendre du côté le plus proche de sa destination.
- Une seule unité par caisse ; depuis la caisse, l'opérateur tire par-dessus les obstacles bas et ne redescend que s'il n'a pas de ligne de tir.

## Animation d'escalade

- Montée en plusieurs temps : arme en bandoulière, élan, mains sur le rebord, traction, passage d'une jambe, redressement (1,4 s).
- Descente : accroupi au bord, appui des mains, chute, réception fléchie, redressement (1 s).
- Les bras du modèle sont désormais articulés (épaule et coude) et posés par IK.

## Bouton « Quitter »

- Bouton « Quitter » en haut à droite du HUD, à côté de l'indicateur d'alerte ; il ferme le jeu immédiatement.

## Passage direct entre caisses voisines

- Un opérateur perché qui reçoit l'ordre d'aller sur une caisse collée à la sienne y passe à pied, sans redescendre ; pour une caisse en diagonale, il passe par la caisse intermédiaire.
- Si la caisse visée est occupée, un opérateur déjà perché reste où il est au lieu de redescendre.

## Export Web

- Préréglage d'export « Web » (`export_presets.cfg`), sans threads pour être hébergeable partout ; sortie dans `build/web/`.
- Script `export_web.sh` : export Web automatisé, avec options `--serve` et `--debug`.
- En passant d'une caisse à l'autre, l'opérateur marche réellement (jambes animées), à 60 % de sa vitesse au sol.

## Élimination silencieuse

- Couteau (V) et assommer (B) : l'action s'arme par la touche ou le bouton, puis un clic gauche sur un ennemi la confie à l'opérateur sélectionné le plus proche ; clic droit pour annuler.
- L'opérateur s'approche à la vitesse de sa posture et frappe à 1,3 m : animation de saisie et de frappe, couteau visible dans la main.
- Couteau : mort immédiate, sans alerte. Assommer : l'ennemi tombe 25 s (« z z » au-dessus de lui), ne voit plus rien, ne bloque plus le passage ; à son réveil il donne l'alerte sur place, puis reprend sa ronde.
- Un ennemi assommé peut être achevé au couteau ou par balle.
- Correction : une unité retirée de la scène quitte désormais la sélection.

## Ennemi d'entraînement

- Options `armed` et `stationary` sur les ennemis : sans arme, il ne tire jamais (bras le long du corps) ; immobile, il ne se déplace pas, même en alerte.
- Sandbox : un ennemi sans arme et immobile (`Enemies/TrainingDummy`) à l'ouest du terrain, dos aux opérateurs, pour s'entraîner au couteau.

## Escalade sans traverser la caisse

- Cheville articulée : les pieds restent à plat (IK simple compensant hanche et genou), ce qui évite aussi les pointes de pied enfoncées dans le sol en position accroupie.
- Poses clés de montée et de descente recalculées par optimisation (géométrie de la caisse de 1,2 m) : passage de jambe au-dessus du rebord, appui des mains sur le dessus, descente face au vide (accroupi au bord, saut, réception accroupie).
- Interpénétration mesurée avec la caisse : au pire 2,5 cm à la montée et 3 cm à la descente (contre 49 cm et 17 cm auparavant).

## Postures et animations de combat

- Accroupi : marche accroupie en mouvement, un genou à terre à l'arrêt.
- Rampé : appui sur les coudes, buste relevé, arme pointée vers l'avant ; en reptation, les genoux remontent sur le côté, à plat au sol.
- Visée : l'unité qui attaque épaule son arme (buste de trois quarts, tête dans l'axe) ; elle reste épaulée 1,5 s après chaque tir.
- Tir : recul de l'arme et petit flash de bouche, pour les opérateurs comme pour les ennemis.
- Rechargement : arme inclinée, la main gauche retire le chargeur, le lâche au sol (il disparaît après quelques secondes), en prend un neuf dans le gilet et l'insère.
- Blessure : le buste et la tête encaissent le choc, dans le sens du tir quand il est connu.
- Mort et perte de connaissance : les genoux cèdent, le corps bascule sur le dos, l'arme tombe à côté et les bras retombent ; à plat ventre, il s'affaisse sur place. Un ennemi qui se réveille se relève.

## Reptation améliorée

- Cycle en diagonale : le coude gauche avance pendant que le genou droit remonte, puis l'inverse ; les deux jambes travaillent en continu.
- Rythme lié à la distance parcourue (environ 0,8 m par cycle), au lieu d'un cycle trop lent qui faisait glisser le corps.
- La main gauche lâche l'arme pour prendre appui au sol et se soulève en avançant ; la main droite porte l'arme, qui avance avec le coude droit ; coudes au sol.
- Épaules et bassin ondulent, le corps avance par poussées et se fait plus bas ; la tête reste tournée vers l'avant.

## Transitions de posture

- Se coucher : l'opérateur se met à genoux, pose la main gauche au sol, puis s'allonge (1,1 s depuis debout, 0,9 s depuis accroupi).
- Se relever : appui sur la main, genou à terre, puis debout (1,1 s) ou accroupi (0,8 s).
- L'animation part de la pose du moment (en marche, en pleine transition), sans à-coup ; l'arme reste tenue de la main droite, pointée vers l'avant.
- Pendant la transition, l'opérateur ne se déplace pas et ne tire pas ; l'ordre en cours reprend ensuite.

## Arme à la bretelle

- Nouveau geste : l'opérateur bascule son fusil canon vers le bas, le laisse pendre sur son flanc droit et lâche la poignée pour avoir les mains libres (0,7 s) ; il le reprend en main par le geste inverse.
- Automatique avant de grimper ou de redescendre (l'escalade attend la fin du geste) et pendant l'approche d'un ennemi au corps à corps ; l'arme est reprise une fois l'action terminée.
- Mains libres : les bras se balancent à la marche ; couché, les deux mains prennent appui au sol et travaillent en alternance pendant la reptation.
- L'opérateur ne tire et ne recharge qu'arme en main.

## Touche « arme à la bretelle »

- G (ou le bouton « Bretelle » de la barre d'actions) passe l'arme des opérateurs sélectionnés à la bretelle, ou la leur fait reprendre en main. Avec une sélection mixte, tous la passent à la bretelle.
- Un ordre d'attaque ou de rechargement fait reprendre l'arme automatiquement.

## Uppercut

- « Assommer » se fait désormais mains nues, arme à la bretelle, par un uppercut : genoux fléchis et buste tourné, main gauche qui saisit l'ennemi, poing droit à la hanche ; puis jambes et hanches qui se détendent, fente vers la cible et poing qui remonte en arc jusqu'au menton.
- Le couteau garde son animation de frappe.

## Coups de pied

- Trois coups de pied s'ajoutent à l'uppercut pour assommer : coup de pied de face (genou monté puis jambe tendue), circulaire (pivot sur le pied d'appui, jambe qui fouette jusqu'à la poitrine) et chassé latéral (de profil, genou ramené puis poussée du talon). Poings en garde, regard sur la cible.
- L'opérateur choisit un coup au hasard, jamais deux fois de suite le même ; accroupi, il donne un uppercut.

## Coup de crosse

- « Assommer » dépend désormais de l'arme : arme en main, l'opérateur frappe d'un coup de crosse (arme ramenée sur la hanche, crosse projetée vers le visage avec rotation du buste et fente) ; arme à la bretelle (G), il frappe à mains nues (uppercut ou coup de pied).
- Pour assommer, l'opérateur ne passe plus automatiquement son arme à la bretelle ; il le fait toujours pour le couteau et l'escalade.

## Prises par derrière

- Dans le dos d'un ennemi, « Assommer » devient un étranglement : l'opérateur se colle à lui, passe le bras autour du cou et serre (2,5 s) ; la victime se débat, mains à la gorge, puis s'effondre en avant, inconsciente, sans un bruit.
- Le couteau devient un égorgement : main gauche sur la bouche, lame passée sous la gorge (1 s), chute vers l'avant, silencieux.
- La victime est immobilisée dès la saisie (son cône s'éteint) ; si l'opérateur est tué avant la fin, elle se dégage et passe en alerte.
- De face, les coups restent les mêmes, mais le couteau fait crier la victime (bruit de 6 m).

## Lutte de l'ennemi en alerte

- Un ennemi en alerte qui voit l'opérateur arriver de face le repousse : poussée à deux mains (ou du plat de l'arme, tenue en travers de la poitrine), l'opérateur encaisse et recule d'un mètre, le coup (couteau ou assommer) n'a pas lieu.
- L'ennemi reste en alerte et reprend le combat ; il faut le prendre de flanc ou de dos.

## Parade, esquive et contre

- Au contact de sa cible (1,6 m), un ennemi en alerte frappe au lieu de tirer : coup de crosse s'il est armé, uppercut sinon (25 PV, un coup toutes les 2 s environ). Un ennemi sans arme vient désormais au contact.
- L'opérateur pare (45 % : arme levée en travers du visage, ou avant-bras croisés à mains nues), esquive (35 % : pas de côté, buste baissé) ou encaisse. Occupé (en train de frapper, couché, en escalade), il encaisse toujours.
- Un coup paré ou esquivé déséquilibre l'ennemi 1,5 s : il recule, vacille, ne frappe ni ne tire, et ne repousse plus l'opérateur. C'est la fenêtre du contre : un ordre « Assommer » ou « Couteau » réussit à coup sûr, et part aussitôt s'il était déjà donné pendant l'attaque.

## Casque des opérateurs

- Nouveau casque balistique « high cut » pour les opérateurs : coque découpée au-dessus des oreilles avec garniture, rails RIS crantés sur les flancs (lampe tactique sur le rail droit), protection auditive électronique fixée aux rails par des adaptateurs, micro sur perche, support et jumelles de vision nocturne relevées, contrepoids à l'arrière, marqueur d'équipe.
- Les soldats ennemis gardent leur casque simple, ce qui aide à distinguer les camps.

## Lancer de couteau

- Nouvelle action « Lancer » (T ou bouton, puis clic gauche sur un ennemi) : l'opérateur sélectionné le plus proche s'approche à 7 m avec une ligne de vue dégagée, passe son arme à la bretelle, arme le bras derrière la tête et lance ; le couteau vole en tournoyant.
- Touché, l'ennemi meurt sans bruit (vers l'avant s'il est atteint dans le dos). Le lancer porte toujours jusqu'à 4 m, puis de moins en moins (70 % à 7 m).
- Raté, le couteau file au-delà et tombe près de l'ennemi, qui l'entend et devient méfiant.
- Chaque opérateur a un couteau de lancer : il reste au sol (repère violet) et se ramasse en passant dessus. Le portrait indique « sans couteau » en attendant. Le couteau de combat (V) reste toujours disponible.

## Pousser et tirer les caisses

- Nouvelle action « Caisse » (P ou bouton, puis clic gauche sur le côté d'une caisse) : l'opérateur sélectionné le plus proche rejoint ce côté, se relève s'il le faut, passe son arme à la bretelle et pose les mains sur la caisse.
- Clic droit au sol : il pousse (buste en avant, mains à plat, 1 m/s) ou tire (buste en arrière, mains au rebord, 0,8 m/s) la caisse dans l'axe du côté tenu, jusqu'au point visé ou au premier obstacle (mur, autre caisse, unité, ennemi assommé).
- La caisse frotte au sol (bruit de 3 m). La navigation est recalculée dès qu'elle s'arrête : chemins, points d'escalade et passages entre caisses suivent sa nouvelle position.
- Tout autre ordre (attaque, corps à corps, escalade, rechargement, reprise de l'arme avec G, posture), F ou P fait lâcher la caisse. On ne peut ni saisir une caisse occupée, ni monter sur une caisse tenue.
- Les jambes marchent en poussant ou en tirant (elles restaient figées et le corps glissait) : pas courts et appuyés, cadence réglée sur la vitesse de la caisse ; pieds en arrière et jambe arrière qui pousse pour pousser, pieds en avant et marche à reculons pour tirer.

## Sons provisoires

- Premiers sons, synthétisés par le jeu au démarrage (aucun fichier audio) : tirs (sourds pour les armes à silencieux des opérateurs, détonation pour les ennemis), pas (plus forts en courant, discrets accroupi ou en poussant une caisse, bruissement en rampant), impacts, chutes de corps, coups, couteau, parade, esquive, lancer, tintement du couteau au sol, rechargement, caisse qui frotte.
- Signaux d'état des ennemis : deux bips montants quand l'un passe en alerte, un bip interrogatif quand il devient méfiant.
- Interface : bip de sélection, double bip d'ordre reçu, bip d'action armée (V, B, T, P), son grave d'ordre refusé.
- Sons positionnels 3D : l'écoute se fait au centre de la vue, plus ou moins haut selon le zoom ; un son hors de l'écran est plus faible et vient du bon côté.
- Bus audio du cahier des charges : Master, Musique, SFX, Voix, UI.

## Textures du sandbox

- Sol en herbe, chemin de terre qui suit la ronde de la sentinelle, murs en parpaings, caisses en bois (trois variantes : claire, sombre, marquée de bandes de danger).
- Textures tirées du lot `../CommandoAsset/textures` (anciennement `data/textures`) et copiées dans `assets/textures` (origine de chacune dans `assets/TEXTURES.md`).
- Nouvelle propriété `skin` des caisses (`Climbable`) pour choisir la texture d'une caisse dans l'éditeur.

## Textures lues au chargement du niveau

- Les textures ne sont plus copiées dans le projet : chaque niveau les lit au chargement dans le dossier externe `../CommandoAsset/textures` (`TextureLibrary`), en décodant les images en parallèle.
- Un matériau désigne sa texture par une métadonnée (`albedo_source`, `normal_source`, `roughness_source`) ; la propriété `skin` des caisses devient un chemin dans ce dossier.
- Dossier réglable (réglage de projet `commando/assets/texture_dir`, variable d'environnement `COMMANDO_TEXTURES`) ; une texture manquante laisse le matériau à sa couleur, avec un avertissement.
- Liste des textures utilisées et licence : `assets/TEXTURES.md`.

## Cartes UFO:AI

- Lecture des cartes sources d'UFO:AI (`.map`, format Radiant de Quake 2) à la volée, au chargement du niveau, depuis `../CommandoAsset/maps` (`UfoMap`, `UfoMapLevel`).
- Géométrie reconstruite à partir des brushes : maillage texturé (textures du lot externe, cartes normales quand elles existent, faces lumineuses, tonneaux lissés), collisions (sol, murs qui masquent la vue, murs invisibles qui arrêtent seulement les unités).
- Opérateurs placés sur les points de départ de la carte, sentinelles fixes sur les positions des aliens, limites de la caméra réglées sur la carte.
- Premier niveau converti : `scenes/levels/training_a/training_a.tscn` (carte d'entraînement de 41 × 41 m, 8 sentinelles).
- Navigation plus fine sur ce niveau (cellules de 10 cm) pour passer dans les couloirs d'une case.

## Menu de démarrage

- Le jeu s'ouvre sur un menu qui propose les cartes (terrain d'essai, Entraînement A) avec leur description ; une carte dont le fichier UFO:AI est introuvable est grisée, avec la raison.
- Chargement du niveau en arrière-plan, avec sa progression.
- Bouton « Menu » dans le HUD pour abandonner la partie et revenir au choix de la carte.

## Tests automatisés

- Framework de tests GUT 9.7.1 installé (`addons/gut`), lancé par `./run_tests.sh` ou depuis le panneau GUT de l'éditeur.
- 63 tests permanents remplacent les scripts de vérification jetables perdus : logique pure (cône de vision, points de vie, cartes UFO:AI, textures et dossiers externes, sons) et parties jouées (escalade, fusillade, postures, coups pour assommer, coup de crosse, prises par derrière, lutte, parade, esquive, contre, lancer de couteau, caisses, sons, carte `training_a`, menu).
- GUT et les tests sont exclus de l'export Web.

## Caisses des cartes UFO:AI

- Les caisses en bois des cartes UFO:AI (cubes d'une case posés au sol, rien dessus) deviennent de vraies caisses du jeu : on peut y grimper, passer de l'une à sa voisine, les pousser et les tirer. Elles gardent leurs textures d'origine. Neuf caisses sur `training_a`.
- Échelle des cartes ramenée à 32 unités = 1,2 m (au lieu de 1,28 m) pour que ces caisses aient la hauteur prévue par les animations d'escalade ; `training_a` mesure désormais 38,4 m de côté.
- Les murs invisibles qui doublaient ces caisses disparaissent avec elles.

## Escalade des murs depuis une caisse

- Depuis le dessus d'une caisse, un opérateur peut grimper sur le mur voisin (murs pleins de 2,25 à 2,5 m sur les cartes UFO:AI) : clic droit sur le dessus du mur. Ordonné depuis le sol, il passe par la caisse la plus proche qui y mène.
- Sur les murs, il marche de case en case et peut redescendre sur une autre caisse. Pour revenir au sol, il repasse par une caisse ; s'il n'y en a plus (caisse poussée ailleurs), il saute.

## Saut du haut d'un mur

- Descendre d'un mur sans caisse à côté se fait désormais par un vrai saut : l'opérateur s'accroupit au bord, prend son impulsion, tombe jambes groupées (chute accélérée), se réceptionne accroupi puis se relève (1,7 s). La réception fait du bruit (son sourd, bruit signalé dans un rayon de 4 m).

## Bidons déplaçables

- Les 22 bidons de `training_a` se poussent et se tirent comme les caisses (même ordre : action caisse, puis clic de destination). On ne monte pas dessus : un clic droit sur un bidon envoie à côté. Ils gardent leurs textures et ont une collision cylindrique.
- Les murs invisibles partagés entre un objet déplaçable et du décor fixe sont désormais découpés au lieu de figer l'objet : seule l'emprise de l'objet est retirée.

## Confirmation avant de quitter

- Les boutons « Quitter » du menu et du jeu ouvrent une petite fenêtre « Quitter le jeu ? » (Quitter / Annuler). « Annuler » est sélectionné par défaut et Échap annule ; le jeu est en pause tant que la fenêtre est ouverte.
- Le bouton « Menu » en jeu demande aussi confirmation : « Revenir au menu ? La partie en cours sera perdue. » (Menu / Annuler).

## Deux nouveaux niveaux

- **Entraînement B** (`training_b`) : grande carte UFO:AI de 100 × 62 m, bunkers, tranchées et murets.
- **Gare du désert** (`fighter_crash`) : 56 × 58 m, hameau en ruine, voie ferrée et wagons sur un relief en terrasses. L'épave du vaisseau, faite de modèles 3D absents, n'apparaît pas.
- Douze sentinelles sur chacune, réparties sur toute la carte (au lieu des douze premières positions du fichier, toutes du même côté).
- Déplacements plus sûrs sur terrain inégal (opérateurs et ennemis) : une marche basse (jusqu'à 35 cm) est franchie d'elle-même, et un point de chemin bloqué (coéquipier immobile dessus, décalage en hauteur sur une pente) est sauté au lieu de faire tourner l'unité en rond.

## Écran de chargement

- Les niveaux se préparent derrière un écran de chargement (nom du niveau, étape en cours, points animés) au lieu de figer l'affichage : la carte UFO:AI est lue sur un fil de travail, le décor construit par tranches entre deux images, et la navigation générée en arrière-plan. Le jeu reste en pause jusqu'à la fin ; un ordre donné entre-temps s'exécute ensuite.
- Correction : quitter un niveau pendant sa préparation ne laisse pas le jeu en pause.

## Bâtiments et escaliers d'Entraînement B

- Quand un opérateur entre dans un bâtiment, le toit s'efface en fondu et ne fait plus d'ombre : on voit l'intérieur. Les clics traversent le toit effacé pour donner des ordres à l'intérieur. Le toit réapparaît quand plus aucun opérateur n'est dessous, et il reste solide : un opérateur peut toujours se tenir dessus.
- Les petits escaliers (0,9 m de large) entre le terrain et les tranchées se montent et se descendent : la navigation de `training_b` les prend en compte, et le modèle de l'opérateur suit les marches en douceur au lieu de sauter d'un coup.

## Toits sur toutes les cartes UFO:AI

- Les toits sont aussi repérés sur la Gare du désert (gare, hangars) : le repérage précédent n'en trouvait aucun, car les opérateurs y partent d'une terrasse plus haute que les bâtiments.
- Bâtiments à étage : au rez-de-chaussée, l'étage et son toit s'effacent aussi ; à l'étage, seul le toit.
- Les deux pans d'un toit en pente s'effacent ensemble.
- Sur Entraînement B, les tranchées couvertes laissent aussi voir l'intérieur.

## Personnalisation des opérateurs

- Nouvelle entrée « Opérateurs » au menu principal : un écran pour personnaliser les trois opérateurs de l'équipe, choisis par des portraits cliquables (indicatif et nom).
- Identité : nom, indicatif (affiché dans le HUD, nom complet en info-bulle), teinte du visage, barbe, coupe et couleur des cheveux.
- Tenue : couleurs du haut, du pantalon, du gilet et du couvre-chef (palette de 16 teintes), ou camouflage woodland, désert, urbain, neige ou nuit.
- Accessoires : couvre-chef (casque balistique, casquette, chapeau de brousse, bonnet, aucun), cagoule, jumelles de vision nocturne, casque audio, gilet tactique, sac à dos, radio, genouillères.
- Armement : carabine silencieuse, pistolet-mitrailleur silencieux, fusil de précision ou fusil de combat, chacun avec ses réglages de tir en mission (portée, dégâts, cadence, chargeur, bruit) ; arme secondaire ; couteaux de lancer (0 à 2), grenades, charges explosives et trousse de soins (pour l'instant seulement visibles sur l'opérateur).
- Aperçu 3D en temps réel : l'opérateur tourne sur un socle, on le fait pivoter en glissant et on zoome à la molette ; animations repos, marche, course, accroupi, couché et visée.
- Bouton pour remettre un opérateur dans sa tenue par défaut (avec confirmation).
- Les choix sont sauvegardés aussitôt et s'appliquent automatiquement en mission.


## Opérateurs : équipement utilisable, spécialités et préparation de mission

- En mission, l'équipement sert enfin :
  - **arme secondaire** : l'opérateur dégaine seul son pistolet quand l'arme principale est à sec, ou sur ordre (H). Le pistolet se tient à deux mains et l'arme principale passe dans le dos.
  - **grenades** (N, puis clic au sol) : l'opérateur s'approche à 12 m et lance. La grenade vole en cloche puis explose 1 s après être retombée (dégâts jusqu'à 4 m, les murs protègent). L'explosion est très bruyante et rend méfiants les ennemis proches qu'elle épargne.
  - **charges explosives** : K pose une charge aux pieds de l'opérateur (il s'accroupit pour l'armer), L fait sauter les charges posées.
  - **trousse de soins** (J) : l'opérateur soigne le plus blessé à moins de 2 m, lui compris (+50 PV en 2 s).
- Ces actions ont des boutons dans le HUD, sur une seconde rangée. Les portraits affichent l'équipement restant et l'arme secondaire en main.
- Charge portée : chaque arme, accessoire et équipement a un poids. Jusqu'à 18 kg, aucune gêne. Jusqu'à 23 kg, l'opérateur est 8 % plus lent. Jusqu'à 28 kg, il est 18 % plus lent et son équipement s'entend quand il court. Au-delà, l'écran refuse d'ajouter du poids. La tenue par défaut (17,5 kg) ne change rien.
- Spécialités, chacune avec un petit bonus et une tenue conseillée :
  - tireur d'élite : +15 % de portée, meilleure précision de loin ;
  - éclaireur : +10 % de vitesse ;
  - sapeur : explosions plus larges, charges posées plus vite ;
  - infirmier : soins plus forts et plus rapides.
- Écran « Opérateurs » :
  - annuler le dernier changement (bouton ou Ctrl+Z) ;
  - « Même tenue pour l'équipe » ;
  - raccourcis : 1 à 3 pour l'opérateur, Tab / Maj+Tab pour l'onglet ;
  - visage en 3D dans les sélecteurs ;
  - décor de l'aperçu assorti au camouflage (forêt, désert, ville, neige, nuit) ;
  - la caméra cadre ce qu'on modifie (tête, buste, arme, jambes) ;
  - nouvelles animations : rechargement, lancer de couteau, coup de couteau, escalade d'une caisse ;
  - comparaison des armes principales en barres (portée, dégâts, cadence, chargeur, discrétion) ;
  - jauge de charge ;
  - jusqu'à 6 tenues enregistrées par opérateur (onglet « Tenues enregistrées »).
- « Jouer » ouvre une préparation de mission : le camouflage conseillé pour la carte (un bouton pour toute l'équipe, un par opérateur), le choix d'une tenue enregistrée par opérateur, puis « Lancer la mission ».

## Casque des opérateurs retravaillé

- La coque est maintenant un vrai casque « high cut » : découpée au-dessus des oreilles, ras des sourcils devant et plus basse sur la nuque, avec une bordure caoutchouc et une doublure visibles.
- Rails latéraux courbes et crantés, lampe sur le rail droit, platine de JVN épousant le front, bras articulé et bagues des jumelles, scratchs sur le dessus et l'arrière, contrepoids sur la nuque.
- Jugulaire : sangles devant et derrière l'oreille jusqu'à la mentonnière, avec ou sans cagoule.

## Visage et corps des opérateurs retravaillés

- Visage : une tête lisse d'un seul tenant, avec une mâchoire qui s'affine. Elle a des yeux (blanc et iris), des sourcils, un nez, une bouche, des oreilles, et des cheveux qui suivent le crâne.
- Barbes de trois jours et barbes fournies avec moustache. Avec la cagoule, les yeux restent visibles dans l'ouverture.
- Corps : membres galbés (cuisses, mollets, avant-bras), genoux et coudes, mains gantées avec pouce, bottes avec tige, semelle et lacets. Le pantalon a des poches cargo et des bas resserrés.
- Torse : bassin, ceinturon à boucle, buste et épaules arrondis. Le gilet a des plaques avant et arrière, des porte-chargeurs à rabat, une poche administrative et un écusson.
- Les ennemis partagent le nouveau corps. Les animations sont inchangées.

## Modèle et animation (points 6.x)

- Mains articulées : quatre doigts de deux phalanges et un pouce. Elles se ferment sur l'arme, le couteau ou la grenade et en poing pour frapper. Elles s'ouvrent pour pousser, parer, s'agripper en escaladant ou prendre appui au sol, et se détendent le long du corps.
- Yeux vivants : clignements, regard qui erre au repos, yeux fermés une fois mort ou inconscient. La tête et les yeux suivent la cible : ennemi visé, attaqué ou point d'un lancer pour les opérateurs, cible ou endroit suspect pour les ennemis.
- Expressions : sourcils froncés et lèvres serrées dans l'effort (frappe, lancer, escalade, caisse), yeux plissés, sourcils relevés et bouche ouverte quand l'opérateur encaisse un coup, est saisi, vacille ou tombe.
- Tissus en relief : plis et coutures piquées sur l'uniforme, trame plus fine sur le gilet et les poches, en uni comme en camouflage.
- Silhouette de spécialité :
  - tireur d'élite : écharpe de camouflage, télémètre, tapis de tir roulé sur le haut du dos ;
  - éclaireur : jumelles sur la poitrine, poche à eau sans sac ;
  - sapeur : pied-de-biche d'effraction en travers du dos, bobine de cordeau détonant ;
  - infirmier : brassards à croix rouge et grand sac de soins à la hanche.
- Ennemis reconnaissables d'un coup d'œil :
  - casque ancien à bord évasé sous couvre-casque, casquette ou béret ;
  - visage découvert, avec peau, cheveux et barbe tirés au hasard (toujours les mêmes pour un même soldat) ;
  - gilet à quatre porte-chargeurs et bretelles croisées, radio pour certains ;
  - fusil d'assaut à crosse en bois et chargeur courbe ;
  - ni JVN, ni cagoule, ni sac.
- Déplacements subis : l'opérateur repoussé recule pas à pas, l'esquive se fait en pas chassés, et un soldat déséquilibré recule d'un pied. Le corps ne glisse plus avec une marche en avant.
- Ramassage du couteau de lancer : l'opérateur s'arrête un instant, s'accroupit en se penchant, ouvre la main vers le sol puis la referme. Il prend le couteau de la main gauche s'il tient son arme. Son ordre reprend ensuite.
- Un ennemi sans arme en alerte se met en garde entre deux coups : poings serrés devant le visage, genoux souples, léger rebond.

## Nouvelles armes principales

- FAMAS : bullpup à cadence très élevée, chargeur de 25, sans silencieux.
- FN SCAR Light (5,56 mm) : silencieux, chargeur de 20, couleur sable.
- FN SCAR Heavy (7,62 mm) : silencieux, plus de portée et de dégâts, cadence plus lente.
- HK417 : fusil de tireur d'élite 7,62 mm à lunette, silencieux.
- M249 : mitrailleuse légère, bande de 100 cartouches. Elle est lourde (8 kg), bruyante, peu précise de loin et longue à recharger.
- Chaque arme a son modèle 3D, son poids et ses réglages de tir. La comparaison des armes de l'écran « Opérateurs » montre maintenant une ligne par arme.
- Corrigé : une erreur pouvait survenir quand un son était joué juste après un changement de niveau (voix libérée avec l'ancienne scène).

## Actions des opérateurs restructurées

- Ce que fait un opérateur est désormais une action (`scripts/units/actions/`). Chaque ordre (déplacement, attaque, approche d'escalade, de corps à corps ou de lancer, caisse) et chaque geste (frappe, lancer, charge, soins, ramassage, parade, recul) a sa classe et sa propre remise à zéro.
- Petits changements de comportement :
  - un couteau de lancer déjà lancé part même si un nouvel ordre arrive pendant le geste ;
  - un opérateur occupé à lancer ou à ramasser encaisse les coups au lieu de parer ;
  - poser une charge ou soigner est abandonné pour parer ou esquiver.

## Personnages non joueurs : VIP à escorter

- Nouvelle carte d'essai « Escorte » : il faut ramener un VIP jusqu'à la zone d'extraction, au nord-est. Elle est gardée par deux lignes de murs, deux patrouilles et une sentinelle.
- `Vip` : un personnage non joueur en costume, sans arme, repéré par un anneau doré. Le joueur ne lui donne pas d'ordres :
  - il se rallie à l'opérateur en vue le plus proche (6 m) et le suit à 1,8 m ;
  - il court quand son guide court ou s'il est distancé ;
  - il prend la posture de son guide (accroupi, couché) ;
  - si son guide s'éloigne à plus de 14 m, il l'attend sur place ; seul pendant l'alarme, il s'accroupit.
- Les ennemis repèrent le VIP, lui tirent dessus et le frappent comme un opérateur. Les grenades le blessent aussi.
- `ExtractionZone` : zone tracée au sol. Quand tous les VIP y sont entrés, la mission est réussie ; si l'un d'eux meurt, elle est manquée. Le résultat s'affiche à la place de l'indicateur d'alerte. Une fois à l'abri dans la zone, le VIP n'est plus pris pour cible.
- `SoldierModel` a une tenue civile (`civilian`) : costume, chemise, cravate, mains nues et chaussures de ville, sans aucun équipement militaire.

## Bouclier balistique

- Nouvel équipement « Bouclier balistique » (7 kg), à choisir dans l'écran « Opérateurs ».
- En mission, U ou le bouton « Bouclier » le lève ou le baisse. Levé :
  - l'opérateur le tient de la main gauche et tire à l'arme de poing, qu'il dégaine de lui-même ;
  - il marche 30 % plus lentement, ne court plus et ne peut pas ramper (se coucher baisse le bouclier) ;
  - reprendre l'arme principale baisse le bouclier.
- Les balles ennemies qui croisent le bouclier levé sont arrêtées, avec un tintement métallique. Cela protège le porteur et ceux qui s'abritent derrière lui (un coéquipier, un VIP). Les tirs venant de côté ou de dos passent toujours.
- Pendant un geste (frappe, lancer, soins, escalade, caisse), le bouclier passe un instant dans le dos, puis revient.
- Modèle 3D : panneau noir, hublot de visée, bande aux couleurs de l'équipe, poignée à l'arrière. Il est porté dans le dos quand il est baissé.

## Modèle féminin

- Écran « Opérateurs », section Visage : nouveau choix « Morphologie » (Homme / Femme), sauvegardé avec l'opérateur.
- Silhouette féminine :
  - un peu plus petite (95 %), taille plus fine, buste et épaules plus étroits, hanches plus larges ;
  - cou et bras plus fins ;
  - visage plus fin : mâchoire étroite, menton moins marqué, petit nez, lèvres plus pleines, sourcils fins, sans barbe.
- Deux nouvelles coupes pour tous : « Cheveux longs » (sur les épaules, visibles même sous un casque) et « Chignon ».
- Bravo (Inès Morel) a désormais la morphologie féminine et les cheveux longs par défaut.

## Visage : bouche, nez et barbe

- La bouche est posée sur le visage (ou sur la barbe) au lieu de flotter devant, pour les deux morphologies.
- Nouveau nez modelé : arête partant d'entre les yeux, bout arrondi, ailes et narines, ancré dans la peau. Il est plus petit pour une opératrice.
- Barbe courte et barbe fournie : elles épousent désormais la mâchoire sous le nez et remontent en favoris jusqu'aux oreilles. La barbe fournie s'épaissit vers le menton et garde sa moustache. Auparavant, c'était un ellipsoïde qui flottait à plusieurs centimètres du visage et cachait le nez.

## Changement d'arme animé, bretelle 3 points

- Corrigé : avec l'arme de poing en main (bouclier levé, ou touche H), l'arme principale apparaissait mal placée, en travers du dos et dépassant sur le côté.
- Le changement d'arme est maintenant un mouvement continu :
  - l'arme principale descend des mains et pend à sa bretelle 3 points, sur le flanc droit, canon vers le bas ;
  - le pistolet sort de l'étui de cuisse jusqu'à la main ;
  - pour revenir, le pistolet rentre dans l'étui, puis l'arme principale remonte de la bretelle.
- Avec le bouclier, celui-ci ne passe du dos à l'avant qu'une fois le fusil lâché. Le tout prend environ 1,2 s, pendant lequel l'opérateur ne tire pas.

## Ordres au VIP : menu circulaire

- Le VIP ne suit plus d'office l'opérateur le plus proche : il attend un ordre.
- Clic du milieu sur le VIP (sans glisser, sinon la caméra se déplace) : un menu circulaire s'ouvre autour du curseur.
  - « Suivre l'opérateur » : le VIP suit l'opérateur sélectionné (le plus proche de lui si plusieurs le sont) et imite sa posture. L'option est grisée sans sélection.
  - « Attendre ici » : il quitte son guide et reste sur place.
- Survol pour mettre une option en évidence, clic gauche pour la choisir ; clic droit, clic du milieu, Échap ou clic hors de la couronne pour fermer.
- Au-dessus du VIP, une étiquette indique « Suit <opérateur> » ou « Attend ». Son guide mort, il attend sur place.

## Escalade généralisée : échelles, murets, toits

- Échelle (`Ladder`) contre un bâtiment à toit plat : un clic droit sur le toit y conduit l'opérateur. Il passe son arme à la bretelle, gravit les barreaux (mains et pieds en alternance), puis se rétablit sur le toit. Il redescend face à l'échelle.
- Muret (`LowWall`, 1 m) : il arrête la marche, mais le chemin peut passer par-dessus. L'opérateur l'enjambe (escalade, puis descente de l'autre côté).
- Ces passages sont des liens de navigation : les ennemis et le VIP les empruntent aussi, par exemple pour rejoindre un opérateur réfugié sur un toit.
- Un ennemi armé tire d'en bas sur un opérateur perché (caisse, mur, toit), sans chercher à passer dessous ; il ne tente plus de le frapper au corps à corps.
- Terrain d'essai : un bunker avec son échelle et un muret, à l'est.

## Curseur contextuel

- Le curseur indique ce que ferait un clic à l'endroit survolé, avec des curseurs dessinés pour le jeu :
  - viseur rouge sur un ennemi (tirer) ;
  - flèche verte sur une caisse ou une corniche (grimper) ;
  - cercle bleu sur le VIP (ses ordres, clic du milieu) ;
  - sens interdit sur un endroit inaccessible (dessus d'un mur, hors du terrain).
- Une action armée montre sa cible : poignard (couteau, assommer), poignard lancé, cible de grenade, flèches de déplacement d'une caisse ; sens interdit hors d'une cible valable.
- Au-dessus de l'interface, le curseur redevient la flèche habituelle.

## Grappin

- Nouvel équipement, le grappin (2,5 kg), à choisir dans l'écran « Opérateurs ». Il pend au flanc gauche de l'opérateur, en rouleau de corde.
- W (ou le bouton « Grappin »), puis clic gauche sur un point en hauteur : l'opérateur sélectionné le plus proche qui en a un va au pied de la paroi, lance le grappin, puis monte à la corde jusqu'au point visé.
- La corde épouse le relief : sur des terrasses en gradins, l'opérateur escalade les ressauts bas comme une caisse et gravit les parois hautes à la corde, en alternant les mains.
- Portée : le point visé doit être à 10 m au plus du pied de la paroi et de 1 à 9 m plus haut. Le curseur montre un grappin vert quand c'est possible, un sens interdit sinon.
- La corde reste en place : coéquipiers, VIP et ennemis peuvent l'emprunter, dans les deux sens.
- Terrain d'essai : des terrasses en gradins à l'est, à côté du bunker.

## Pause tactique et ordres simultanés

- Espace : pause tactique. Le jeu s'arrête, mais on peut toujours sélectionner, déplacer la caméra et donner des ordres ; ils partent à la reprise. Un bandeau le rappelle en haut de l'écran.
- Tab : préparation d'ordres simultanés. Chaque unité garde le dernier ordre reçu (déplacement, tir, couteau, lancer, grenade, grappin, caisse, escalade) sans l'exécuter ; un trait pointillé numéroté montre sa destination ou sa cible. Entrée lance tous les ordres en même temps ; Tab à nouveau les abandonne.
- Les deux se combinent : en pause, préparer les ordres de chaque unité, les lancer, puis reprendre.
- Les sons d'interface jouent aussi pendant la pause.

## Retour visuel des tirs

- Une balle manquée ne traverse plus les murs : elle s'arrête sur le premier obstacle derrière la cible (mur, caisse, sol), dans une petite gerbe de poussière.
- Une balle qui touche fait jaillir une gerbe rouge sur la cible, et le chiffre des dégâts (« -25 ») s'élève au-dessus d'elle avant de s'effacer : jaune sur un ennemi, rouge sur un opérateur ou le VIP.
- Une balle arrêtée par un bouclier fait des étincelles.

## Cône de vision moins coûteux

- Le cône affiché d'un ennemi (un rayon par segment) n'est plus recalculé à chaque image : seulement quand l'ennemi bouge ou tourne, quand une caisse est déplacée, et au plus tard une fois par seconde. Une sentinelle immobile ne coûte presque plus rien.
- Hors de l'écran, le cône attend d'y revenir pour être recalculé.
- Caméra très dézoomée, le cône a moins de segments (jusqu'à 16 au lieu de 48).
- La détection des opérateurs, elle, ne change pas : un rayon par cible, à chaque image.

## Étages affichés au choix

- Page suiv. / Page préc. choisissent l'étage affiché : les toits de cet étage et des étages supérieurs s'effacent, même sans opérateur dessous. On voit ainsi l'intérieur d'un bâtiment avant d'y entrer, étage par étage.
- Au-dessus du dernier étage, l'affichage normal revient (seuls les toits au-dessus d'un opérateur s'effacent). Un bandeau rappelle l'étage choisi.

## Toits et murs, suite

- Le décor des cartes UFO:AI s'efface en pointillé autour de chaque opérateur, quand un mur, un surplomb ou une dalle est entre lui et la caméra : on ne perd plus un opérateur derrière un bâtiment. Le sol qu'il foule et ce qui est plus bas que ses genoux restent affichés.
- Un toit ne s'efface plus d'un bloc : seule sa partie au-dessus de l'intérieur couvert disparaît, avec 50 cm de marge pour les murs. Une dalle de terrain qui couvre une tranchée, ou un surplomb au-dessus d'un passage, ne s'efface plus qu'au-dessus du passage ; les clics ne la traversent que là.
- Garder la souris sur un toit (0,8 s) l'efface : on voit l'intérieur sans y entrer.
- Le repérage des toits est mis en cache par carte (`user://roof_cache`) : les chargements suivants sautent ce calcul (2 s sur Entraînement B).

## Page d'aide

- H ouvre une page d'aide qui liste toutes les commandes par rubrique (sélection, combat, équipement, tactique, caméra), avec les touches lues dans l'InputMap selon la disposition du clavier. Le jeu est en pause tant qu'elle est ouverte ; H, Échap ou un clic la referment. Elle s'ouvre aussi pendant la pause tactique, qui reste active à la fermeture.
- Les longues lignes de commandes en haut de l'écran sont remplacées par un rappel « H : aide ».
- Le changement d'arme passe de H à Y.

## Indicatifs des opérateurs

- Un petit texte au-dessus de chaque opérateur affiche son indicatif (Alpha, Bravo…). Il reste lisible quel que soit le zoom, se voit même derrière un mur, passe au jaune quand l'opérateur est sélectionné, descend quand il s'accroupit ou rampe, et disparaît à sa mort.

## Sauvegarde d'état (préparation de la sauvegarde rapide)

- Opérateurs, VIP, ennemis, points de vie, caisses déplaçables et zone d'extraction savent donner et reprendre leur état (`save_state()` / `load_state()`) : place, orientation, posture, vie, munitions, équipement, arme en main, bouclier, état d'alerte ou perte de connaissance d'un ennemi, guide du VIP, VIP évacués.
- `QuickSave` réunit ces états par chemin de nœud, avec le niveau d'alerte, les écrit dans un fichier et les rend à un niveau rechargé. Les touches de sauvegarde et de chargement viendront avec M7.

## Pourquoi l'opérateur ne tire pas

- Sous l'indicatif, un court message orangé dit pourquoi l'opérateur ne tire pas ou ne lance pas encore : « Hors de portée » ou « Obstacle : pas de ligne de tir » pendant qu'il s'approche, pour un tir, un couteau ou une grenade.
- Un ordre refusé s'explique un instant : « À sec », « Plus de couteau », « Plus de grenade ».

## Menu, suite

- Échap ouvre un menu pause : reprendre, recommencer la mission, aide, menu principal, quitter. Il annule d'abord une action armée (couteau, grenade…). L'aide et les confirmations ouvertes depuis lui y ramènent.
- Chaque carte du menu a une vignette : une vue du dessus, enregistrée à la fin du premier chargement (`user://previews`).
- La dernière carte jouée passe en tête de liste, sélectionnée (`user://settings.cfg`, autoload `Settings`).
- Les autres cartes UFO:AI du dossier (`.map` hors catalogue) sont proposées à la suite, jouables dans un niveau générique : opérateurs sur les points de départ, sentinelles sur les positions des aliens, camouflage deviné d'après le nom.

## Préparation de mission, suite

- La préparation montre l'aperçu de la carte et ses objectifs (escorter le VIP, neutraliser les sentinelles, ne perdre personne…), décrits dans le catalogue des niveaux.
- « Modifier la tenue… » ouvre l'écran « Opérateurs » complet (identité, tenue, accessoires, armement, équipement) par-dessus la préparation, sur l'opérateur choisi ; « Retour à la préparation » y ramène avec les changements.

## Écran de fin et redémarrage

- À la fin d'une mission (VIP évacué ou tué, opérateur tué), un écran annonce « MISSION RÉUSSIE » ou « MISSION ÉCHOUÉE » avec la raison (« ÉCHEC — Bravo tué »), après un court délai, jeu en pause. Il propose de recommencer (le niveau est rechargé), de continuer à jouer, ou de revenir au menu.

## Journal d'objectifs, minicarte, options (5.7)

- `Objectives` suit les objectifs du niveau (catalogue) : en cours, rempli, échoué. Toutes les sentinelles neutralisées ou un opérateur tué terminent la mission ; la mort du VIP fait échouer son objectif.
- Journal d'objectifs en haut à droite (O), affiché quelques secondes au début de la partie.
- Minicarte en haut à gauche (touche à droite de L : M sur AZERTY) : aperçu de la carte, opérateurs, VIP, ennemis (gris s'ils sont assommés), champ de la caméra ; un clic y centre la caméra.
- Menu pause : bouton « Options » (volumes général, musique, effets ; plein écran ; défilement aux bords de l'écran), enregistrées dans `user://settings.cfg`.

## Fusil à pompe

- Nouvelle arme principale « Fusil à pompe » : 95 points de dégâts à bout portant, 20 à 9 m (les dégâts baissent avec la distance), magasin tubulaire de 5 cartouches (+15), sans silencieux.
- Modèle : long canon, magasin tubulaire, garde-main mobile ; après chaque tir, la main gauche manœuvre la pompe (avec son bruit). Le rechargement se fait cartouche par cartouche, sans chargeur qui tombe.
- `UnitStats.fire_damage_far` et `damage_at(distance)` : dégâts selon la distance, pour toute arme qui le souhaite. La comparaison des armes affiche « 95 → 20 ».

## Grappin : raison des refus

- Touche du grappin sans opérateur équipé : « Pas de grappin (à équiper : écran Opérateurs) » s'affiche sous l'indicatif, au lieu d'un curseur interdit partout. Le grappin s'ajoute dans l'onglet Armement de l'écran Opérateurs.
- Lancer refusé : la raison s'affiche (« Grappin : pas assez haut », « trop loin », « relief trop accidenté »…).
- Les tests n'utilisent plus la dernière carte jouée du joueur ni son cache des toits (`UfoMapLevel.roof_cache_dir`).

## Esquive du côté libre (3.13)

- Le pas de côté part du côté dégagé (mur, caisse, autre unité testés sur le trajet) ; au hasard si les deux le sont. Coincé des deux côtés, l'opérateur pare au lieu d'esquiver.

## Parade au choix du joueur (3.11)

- Touche de parade (I) : un coup qui porte dans les 0,45 s qui suivent l'appui est paré à coup sûr, et l'assaillant est déséquilibré (contre possible). On ne peut rappuyer qu'au bout de 0,9 s.
- Sans la touche, l'opérateur encaisse. L'ancienne défense au hasard (parade ou esquive) reste disponible : option « Parade automatique » du menu pause.

## Garde de l'ennemi (3.9)

- Un ennemi en alerte dont la cible est à moins de 2,2 m devant lui lève sa garde : arme en travers de la poitrine (poings levés sans arme), genoux fléchis. En garde, il ne tire plus : il avance pour frapper.
- Un coup de face sur un ennemi en garde est repoussé ; l'opérateur affiche « En garde : parer son coup pour contrer, ou le prendre à revers ». Parer (touche I) le déséquilibre et ouvre le contre ; par derrière, la prise reste possible.

## Riposte au corps à corps des ennemis à sec (3.10)

- Les ennemis ont un nombre de cartouches (`EnemyStats.ammo`, 30 pour le soldat ; sauvegardé par la sauvegarde rapide). À sec (déclic à vide), un ennemi ne tire plus : il charge jusqu'au contact et frappe à coups de crosse.

## Coup de coude et coup de genou (3.1)

- À mains nues, au contact (moins de 0,95 m) ou pour un contre après une parade, l'opérateur s'avance et frappe du coude (horizontal, en pivotant le buste) ou du genou (mains derrière la nuque de la cible), en alternance.
- `SoldierModel.MOVES` : coups décrits par des pistes (corps, jambe droite) et des trajets de mains, pour ajouter de nouveaux coups sans code d'animation.

## Enchaînement direct + crochet (3.3)

- Nouveau coup à mains nues dans le tirage : direct du gauche (la cible encaisse, reste debout), puis crochet du droit qui l'assomme. Le geste dure 1,6 fois un coup simple.

## Balayage et menu de corps à corps (3.2)

- Clic du milieu sur un ennemi (opérateur sélectionné) : menu circulaire de corps à corps (assommer, couteau, balayage).
- Balayage : accroupi d'un coup, main au sol, l'opérateur fauche les jambes d'un coup de pied bas en pivotant. L'ennemi tombe à la renverse et reste sonné 30 % du temps d'un ennemi assommé.

## Projection (3.4)

- Menu de corps à corps → « Projection » : l'opérateur saisit l'ennemi au col et à la manche, pivote et le fait passer par-dessus sa hanche. L'ennemi bascule en l'air et retombe sur le dos devant lui, sonné un instant ; l'opérateur s'accroupit aussitôt à côté de sa poitrine et le frappe au sol, ce qui l'assomme pour de bon.

## Désarmement (3.5)

- Menu de corps à corps → « Désarmer » : l'opérateur s'avance au contact, saisit l'arme à deux mains, la tord et l'arrache. Elle tombe au sol ; l'ennemi lève les mains et ne fait plus rien (ni tir, ni coup, ni poursuite, plus de cône de vision), sans être neutralisé : on peut encore l'assommer.
- De face, il faut le prendre de court : pas encore en alerte, en alerte depuis moins de 1,5 s, ou déséquilibré par une parade. Sinon, il repousse l'opérateur comme pour un coup.
- Un ennemi désarmé ne compte plus pour le niveau d'alerte ; l'état est conservé par la sauvegarde rapide.

## Bouclier humain (3.6)

- Menu de corps à corps → « Bouclier humain » : l'opérateur saisit l'ennemi par derrière (refusé de face, ou sans arme de poing), le bras gauche autour du cou, et dégaine son pistolet.
- L'otage reste devant lui, tourné comme lui. L'opérateur avance à pas lents (45 % de la marche, même en courant), reste debout, tire au pistolet ; grenades, couteaux, escalade, caisses, soins, bouclier et autres corps à corps attendent qu'il lâche l'otage.
- Les ennemis retiennent leur tir tant que l'otage couvre la ligne de tir.
- Clic du milieu sur l'otage : « Relâcher » (il se dégage et donne l'alerte) ou « Assommer » (V sur l'otage fait de même). Si l'opérateur est tué, l'otage se libère.

## Appel à l'aide (3.12)

- Un ennemi saisi crie à l'aide après 1,2 s, puis toutes les 2,5 s : à pleine voix (12 m) s'il est tenu en otage, étouffé (4 m) s'il est étranglé. Une victime égorgée n'a pas le temps de crier.
- Première ouïe des ennemis : ceux qui entendent l'appel passent en alerte et courent vers le cri.

## Couteau planté dans le corps (3.7 a)

- Un couteau de lancer qui touche reste planté dans le torse de la cible, dans l'axe du lancer, et la suit dans sa chute. Le repère violet se place au sol sous lui ; on le ramasse en passant sur le corps.

## Caillou de diversion (3.7 b)

- T, puis clic gauche au sol : l'opérateur le plus proche lance un caillou (jusqu'à 14 m, sans limite). Il tombe avec un bruit sec.
- Les ennemis qui l'entendent (7 m) deviennent méfiants, vont voir au pas, balaient les alentours du regard trois secondes, puis reprennent leur ronde. Un ennemi en alerte n'en tient pas compte.

## Roulade (3.8)

- Touche « , » (AZERTY) : les opérateurs sélectionnés plongent vers le curseur sur 2,5 m (moins si un obstacle les arrête), se reçoivent sur les mains et finissent couchés, en 0,8 s. Couchés dès l'envol, ils sont plus difficiles à toucher.
- Refusée depuis la position couchée, perché, pendant un autre geste ou avec un otage.

## Corps à corps à plusieurs (3.14)

- Un second ennemi qui vient frapper un opérateur déjà au contact d'un camarade le contourne pour l'attaquer de flanc (100° du premier).
- Pendant que l'opérateur pare ou esquive, un autre assaillant frappe aussitôt, sans attendre sa récupération, et son coup passe.
- Un opérateur attaqué au corps à corps appelle les coéquipiers inoccupés à moins de 8 m : ils accourent pour assommer l'assaillant (souvent par derrière, d'une prise).

## Didacticiel

- Nouveau niveau « Didacticiel », en tête du menu : une allée du sud au nord, sept ateliers signalés par un « ? » jaune (« ✓ » vert une fois réussis) :
  1. se déplacer (sélection, marche, caméra) jusqu'à un cercle ;
  2. courir et se baisser (course, postures, roulade, muret à enjamber) ;
  3. grimper (caisses, échelle du bunker, déplacer une caisse) jusqu'au toit ;
  4. corps à corps sur trois mannequins (assommer, couteau, menu des coups, parade) ;
  5. stand de tir, trois cibles (tir, rechargement, arme de poing, grenade) ;
  6. infiltration : une sentinelle non armée qui patrouille derrière un mur (cône de vision, caillou, pause tactique) ;
  7. zone de fin, qui termine la mission une fois les autres ateliers réussis.
- Petite fenêtre d'astuce à gauche de l'écran (`TutorialPanel`) : titre, étape « n / 7 », texte où les touches sont lues dans l'InputMap (AZERTY ou autre). Le jeu continue ; × la masque, « ? Astuce » la rouvre. À la réussite d'un atelier, elle l'annonce et indique la suite.
- Chaque atelier est un objectif du journal.
- `Enemy.blind` : ennemi qui ne voit rien (mannequins et cibles d'entraînement), sans cône affiché.

## Chargement des cartes UFO:AI

- La lecture de la carte et le repérage des toits tournent chacun sur un fil dédié (`Thread`) au lieu du `WorkerThreadPool`, où la tâche restait parfois sans démarrer (suite de tests bloquée sur `test_roof_detection_is_cached_per_map`). Un niveau quitté en plein calcul attend la fin du fil.

## Grenades fumigènes et gestes de lancer

- Nouvel équipement « Grenades fumigènes » (3 au plus, 0,5 kg pièce), choisi dans l'écran Opérateurs ou la préparation de mission.
- Touche « ; » (AZERTY, à droite de « , ») ou bouton « Fumigène » de la barre d'actions, puis clic au sol : l'opérateur le plus proche qui en a un s'approche à 12 m et le lance.
- Le nuage (`SmokeCloud`) se forme en 2 s, fait 4 m de rayon et dure environ 16 s : un ennemi ne voit rien à travers ni depuis l'intérieur. Il ne blesse personne.
- Gestes de lancer distincts (`SoldierModel.ThrowStyle`) :
  - grenade lancée loin : la main gauche dégoupille, le bras droit s'arme derrière la tête, pas en avant, lâcher puis accompagnement ;
  - grenade lobée à la cuillère sous 5 m, genoux fléchis ;
  - caillou lancé d'un petit mouvement du poignet ;
  - couteau : geste vif inchangé.
- L'objet tenu (grenade, fumigène, caillou, couteau) est visible dans la main jusqu'au lâcher.

## Ordres simultanés, suite

- La pose d'une charge, sa mise à feu, les soins et la roulade se préparent aussi en mode ordres simultanés (Tab) : par exemple, faire sauter une charge au moment où un coéquipier plonge hors d'un cône de vision, puis tout lancer d'Entrée.
- Sur la carte, la mise à feu préparée est tracée vers la charge, en rouge.

## Rondes des sentinelles (7.9 g)

- Sur les cartes UFO:AI, une sentinelle sur deux (`UfoMapLevel.patrol_ratio`) fait une ronde autour de son poste ; les autres restent fixes.
- La ronde est tracée une fois la navigation prête (`UfoMapLevel.patrol_route`) : deux points atteignables à 6 à 12 m, de part et d'autre du poste (le premier du côté où regarde la sentinelle), au même étage et sans grand détour ; la sentinelle repasse par son poste entre les deux. Un seul point trouvé : un aller-retour ; aucun : elle reste fixe.
- Une sentinelle en ronde n'est plus fixe : en alerte, elle poursuit comme un soldat.

## Coiffures des opératrices

- Chignon refait : boule enroulée sur elle-même (torsade) tenue par un élastique, haut sur l'arrière du crâne tête nue, plus bas sous un casque ou une casquette pour dépasser sous le bord.
- Cheveux longs refaits : sept mèches effilées qui épousent l'arrière de la tête et tombent sur la nuque, deux mèches qui encadrent le visage, frange de côté tête nue.

## Hachette

- Nouvel équipement « Hachette » (une au plus, 0,9 kg), choisi dans l'écran Opérateurs ou la préparation de mission.
- Au corps à corps (menu circulaire, clic du milieu sur l'ennemi : « Hachette », grisée si aucun opérateur sélectionné n'en porte) : coup de haut en bas, bras armé au-dessus de l'épaule, pas en avant.
- Elle tue net, même de face, sans laisser à la victime le temps de crier ; mais le choc s'entend (1,5 fois le bruit d'un coup de poing). Comme les autres coups, elle est repoussée par un ennemi en garde ; elle achève un ennemi au sol.
- La hachette n'apparaît dans la main que pendant le coup.

## Dégâts au décor (2.14 a)

- Une explosion (grenade, charge) détruit les caisses et bidons tout près (moins de 45 % de son rayon) et projette les autres, jusqu'à 2,5 m, dans l'axe du souffle et jusqu'au premier obstacle. Un objet sur lequel se tient un opérateur, ou qu'il pousse, ne bouge pas.
- Murs fragiles (`FragileWall`, briques fissurées) : ils arrêtent la vue et les balles, mais une explosion proche les abat et ouvre un passage. Le terrain d'essai en a un, au sud-ouest.
- Éclats projetés qui retombent et restent quelques secondes au sol (`Debris`). La navigation est recalculée ; l'état (détruit, abattu) est sauvegardé par la sauvegarde rapide.

## Tir libre

- Touche « : » (AZERTY, à droite de « ; ») ou bouton « Tir libre », puis clic gauche sur un mur, un objet ou le sol : chaque opérateur sélectionné s'approche à portée s'il le faut, épaule et tire une rafale de 5 coups sur ce point (rechargement compris). Se prépare aussi en ordres simultanés.
- Chaque balle part avec un écart qui dépend de la distance et de la précision de l'arme, et s'arrête sur le premier obstacle (gerbe de poussière) ; un ennemi sur la trajectoire est touché.
- Les objets destructibles cèdent sous les balles : mur fragile (environ 9 coups de carabine), caisse (7), bidon (4). Un objet sur lequel se tient un opérateur, ou qu'il pousse, ne cède pas.
- Bruyant comme tout tir.

## Corps : porter, déposer, cacher (2.2)

- Touche « ! » (AZERTY, à droite de « : ») ou bouton « Porter », puis clic gauche sur un ennemi mort ou assommé : l'opérateur sélectionné le plus proche va le prendre sur ses épaules. De nouveau « ! » : il le dépose le long de son flanc droit. Se prépare aussi en ordres simultanés.
- Le porteur marche lentement (60 % de la marche), reste debout, arme à la bretelle : ni tir, ni lancer, ni escalade, ni corps à corps. Mort, il lâche le corps ; un ennemi assommé qui se réveille sur ses épaules lui échappe.
- Un ennemi qui voit un corps (mort ou assommé) pas encore découvert crie (les ennemis proches accourent) et passe en alerte vers lui. La fumée et les murs cachent le corps comme un opérateur.
- Cachettes (`HidingSpot`) : buisson, eau (le corps s'y enfonce) et abri ; un corps sous un toit est aussi caché. Le terrain d'essai a un buisson et une mare à l'ouest.
- Le corps porté et l'état « découvert » sont gardés par la sauvegarde rapide.

## Paquet Web : cartes et textures embarquées

- `tools/web_pack.py` copie trois cartes UFO:AI (par défaut celles du catalogue : `training_a`, `training_b`, `fighter_crash`) et les seules textures qu'elles utilisent, plus celles des scènes du jeu, dans `web_assets/` (images gardées telles quelles, importeur `keep`) ; il complète le filtre d'inclusion du préréglage Web. Options `--maps`, `--export`, `--clean`.
- Sur le Web, `AssetPaths` lit `res://web_assets/maps` et `res://web_assets/textures` quand le paquet est présent.
- Export Web sans fils : `UfoMapLevel._run_in_thread` exécute la tâche dans le fil principal.

## Portes, fenêtres et bâtiments

- `Door` : porte pivotante ; fermée, elle arrête la marche, la vue et les balles. Le seuil est coupé dans la navigation (obstacle) et se passe par un lien (`TraversalLink`, sorte `DOOR`) : une unité qui l'emprunte ouvre la porte en passant, sans changer de posture. Clic droit sur une porte : l'opérateur le plus proche l'ouvre ou la ferme (pas si quelqu'un est dans le passage).
- Porte verrouillée (métal sombre) : réservée aux ennemis, qui ont les clés (couche de navigation 2) ; un opérateur la crochète, accroupi, en 4 s. Une explosion proche ou des balles (tir libre) la font voler en éclats.
- `WallWindow` : fenêtre sans vitre ; la vue et les balles passent au-dessus de l'allège (une unité accroupie reste cachée), on l'enjambe comme un muret.
- `Building` : bâtiment à quatre murs, portes, fenêtres, sol et toit. Opérateur à l'intérieur : vue en coupe (toit et haut des murs effacés en fondu, traversés par les clics). Un corps déposé à l'intérieur est caché. Un bâtiment dans la sandbox (porte avant, porte arrière verrouillée, trois fenêtres).
- Sauvegarde rapide : état des portes (ouverte, verrouillée, détruite).

## Convertible et carte « Base aérienne »

- `TiltrotorModel` : convertible quadrirotor fictif construit en code (d'après trois visuels de référence) : fuselage à facettes au nez en bec et verrière en fentes, deux paires d'ailes épaisses, quatre nacelles chanfreinées numérotées avec prises d'air et feux de position, rotors à 2–6 pales (disque flou à pleine vitesse), tourelle sous le menton, canon latéral, crochets d'élingage, train d'atterrissage. Livrées olive, grise et hiver (camouflage numérique généré). Épave : coque calcinée, pales tordues.
- `Tiltrotor` : l'appareil posé au sol, obstacle (marche, vue, balles) et cible : une explosion près de la coque (charge, grenade) le détruit ; le réservoir saute à son tour (rayon 7 m), l'épave brûle et fume, l'objectif `aircraft_destroyed` est rempli et la mission réussie 3 s plus tard. Sauvegarde rapide de l'état.
- Carte « Base aérienne » (`scenes/levels/airbase/`) : plateforme et convertible au centre, hangar (échelle vers le toit), poste de garde, armurerie verrouillée, murets, caisses, buissons, clôture sud à deux brèches ; sept soldats (deux patrouilles, cinq sentinelles). Objectifs : détruire le convertible sans perdre d'opérateur.
- `Commando.mission_explosives` : charges fournies par le niveau, en plus de l'équipement choisi (Alpha et Charlie en ont une sur la base aérienne).

## Convertible agrandi, soute accessible

- L'appareil est agrandi d'un quart (`Tiltrotor.SCALE`, environ 21 m de long) ; la plateforme de la base aérienne et ses abords suivent (rayon 13,5 m, ronde, murets et caisses écartés).
- Soute ouverte : queue relevée, rampe abaissée jusqu'au sol (bandes jaunes, vérins), plancher, bancs, cloison du cockpit. La collision est creuse (nez, parois, toit, dessus de la queue ; plancher et rampe à part) : la navigation monte la rampe et couvre le plancher.
- Clic droit sur l'appareil : la sélection embarque, les unités à la file dans l'axe de la soute (`SelectionManager.order_board`). Opérateur à bord : coque translucide sans ombre, clics qui la traversent jusqu'au plancher ; les parois le cachent des ennemis (sauf par l'arrière ouvert). Un corps déposé dans la soute est caché.

## HUD : plus de bouton « Quitter »

- Le bouton « Quitter » en haut à droite disparaît du jeu ; on quitte par le menu pause (Échap, « Quitter », avec confirmation).

## Convertible : rampe et pilotage

- Clic milieu sur un opérateur dans la soute : menu circulaire de bord, « Fermer » / « Ouvrir » (la rampe se relève jusqu'au bout de la queue, ou s'abaisse) et « Piloter ».
- Rampe relevée : elle arrête la marche, la vue et les balles ; la navigation est recalculée (plus d'accès à la soute). Impossible tant que quelqu'un se tient dessus. État gardé par la sauvegarde rapide.
- « Piloter » : possible quand tous les opérateurs vivants sont à bord. La rampe se relève, les rotors se lancent (bruit qui alerte la garde), puis l'appareil décolle avec l'équipe ; l'objectif de la carte est rempli (« détruire ou voler ») et la mission réussie.
- En vol, la coque redevient opaque (elle n'est translucide qu'au sol, opérateur à bord).

## Retour au menu sans plantage

- Retour au menu (écran de fin ou menu pause) avec des opérateurs sélectionnés : le HUD, déjà hors de la scène, ne rafraîchit plus ses boutons quand les unités quittent la sélection (le jeu plantait).

## Casque audio : arceau courbe

- Sans casque balistique, le casque audio a un vrai arceau : bande courbe qui passe au sommet de la tête (ou par-dessus casquette, bob, béret, bonnet), coussin sous le sommet, coulisses qui entrent dans les coquilles. La barre droite au-dessus de la tête disparaît.
- Coquilles rapprochées de la tête (`SoldierModel.EAR_CUP_OFFSET`), coussinets contre les tempes ; micro et bras du casque balistique suivent.

## Clic droit : arrêter une unité en route

- Clic droit simple pendant qu'une unité sélectionnée marche ou court vers sa destination : elle s'arrête (`SelectionManager.stop_walkers`, `Commando.is_walking`). Le clic droit suivant donne la nouvelle destination.
- Le double clic droit reste un ordre de course (il redirige sans arrêt) ; en ordres simultanés (Tab), le clic droit prépare toujours un ordre.

## Clic sur un toit : la hauteur est gardée

- Un clic droit sur une surface où l'on peut se tenir (toit, dessus du bunker du didacticiel) garde la hauteur du point visé ; seul un clic sur le flanc d'un mur vise le sol à son pied (`PlayerController.FLAT_SURFACE`). Avant, la destination était ramenée au sol : l'opérateur montait l'échelle, redescendait, remontait et s'arrêtait en haut.

## Fusil PGM Hécate II et tir à longue distance

- Nouvelle arme principale `hecate` (PGM Hécate II, 12,7 mm, à verrou) : portée 48 m (deux fois celle des autres armes), 160 de dégâts (une cible abattue d'un tir), précision qui baisse peu avec la distance ; visée de 1,4 s, un tir toutes les 2,4 s, chargeur de 7 (+14), sans silencieux (détonation entendue à 32 m), 13,8 kg. Choisissable sur l'écran des opérateurs.
- Modèle 3D (`SoldierModel._build_hecate`) : boîtier massif, long canon à frein de bouche, crosse squelette avec monopode, grosse lunette à tourelles, poignée de transport, bipied replié.
- `Commando.mission_primary` : une carte peut imposer l'arme principale d'un opérateur (sans toucher à son profil d'équipe).
- Didacticiel : huitième atelier « Tir à longue distance » (objectif `tuto_sniper`) à l'est du stand de tir ; Charlie y porte l'Hécate et abat trois cibles placées à 40–42 m sans quitter le stand. Les ateliers suivants sont renumérotés.

## Convertible : vol stationnaire, rappel, tir depuis la soute ; carte « Héliportage »

- Menu de bord (clic milieu sur un opérateur dans la soute) : « Ouverture » / « Fermeture » de la porte (la rampe), « Monter » (vol stationnaire à 10 m avec ceux à bord), en vol « Descendre en rappel » et « Atterrir » ; « Piloter » (décollage qui termine la mission) seulement là où il a un sens (`ends_mission`).
- En vol, les opérateurs à bord (`Commando.airborne_in`) ne reçoivent que des ordres de tir. Porte fermée, ils ne tirent pas ; porte ouverte, ils tirent par l'ouverture (la coque n'arrête plus leurs balles, ni leurs tirs manqués).
- Rappel : l'opérateur rejoint le bout de la rampe abaissée et descend une corde jusqu'au sol (2,5 m/s). On n'atterrit pas pendant un rappel ni avec quelqu'un sous l'appareil. La navigation est recalculée à la montée et à l'atterrissage (le sol sous l'appareil se libère en vol). État de vol gardé par la sauvegarde rapide.
- Carte « Héliportage » (`tools/gen_heliport.py`) : le convertible seul sur sa plateforme, l'équipe à côté, trois cibles d'entraînement. Objectifs : monter en vol stationnaire, descendre en rappel, abattre les cibles depuis l'appareil.
- Libellés du menu de bord : « Ouvrir » / « Fermer » deviennent « Ouverture » / « Fermeture ».

## Carte de nuit et vision nocturne

- Nouvelle carte « Nuit sans lune » : un dépôt clos (entrepôt, dortoir, caisses, buissons) gardé par cinq soldats, dont deux en ronde, éclairé seulement par la lune et cinq lampadaires.
- `LevelRoot.night` : sur une carte de nuit, la portée de vue lointaine des ennemis tombe à 55 % (zone proche inchangée), et le filtre de vision nocturne (`NightVision`) est ajouté.
- `Commando.mission_nvg` : la mission équipe les opérateurs de jumelles de vision nocturne, et du casque qui les porte.
- Vision nocturne : la lumière est amplifiée en vert phosphore, avec grain, lignes et vignettage circulaire ; les lampes éblouissent un peu. Les cônes de vision et les marqueurs d'équipe gardent leur teinte, et l'interface reste en couleurs. Elle est allumée d'office si un opérateur vivant porte des JVN ; touche ² (à gauche de 1) pour l'éteindre ou la rallumer. Elle s'éteint quand le dernier porteur tombe.
- Les jumelles s'abaissent devant les yeux des opérateurs quand la vision nocturne est allumée, et se relèvent sur le casque quand elle est éteinte.

## Rangers refaits

- La tige est portée par la jambe et non plus par le pied : elle suit le tibia quelle que soit la flexion de la cheville. À genou, elle ne sort plus de la jambe en équerre.
- Tige plus haute, avec col rembourré, languette, laçage croisé et crochets ; le pantalon blouse sur le haut de la tige ; une rotule comble la pliure de la cheville.
- Pied : talon arrondi, cou-de-pied incliné, bout renforcé et laçage ; semelle crantée au bout arrondi, talon plus épais. Le VIP en civil garde des chaussures basses.
- Un genou à terre : le tibia arrière remonte vers la cheville et le pied se dresse sur la pointe, orteils repliés, semelle crantée vers l'arrière ; il ne s'enfonce plus dans le sol.

## Extraction par le convertible (8.1)

- `Tiltrotor.extraction` : l'appareil n'est pas là au début de la mission (caché, sans collision ; la navigation passe sur son point de pose).
- Clic milieu sur un opérateur au sol : « Appeler l'extraction ». Le convertible arrive de l'arrière en 14 s, rotors lancés ; le bruit des rotors, émis au sol sous lui toutes les 1,5 s, fait accourir les ennemis.
- Au-dessus de son point de pose, il attend que la place soit libre d'opérateurs et de VIP ; les ennemis attirés dessous sont écartés sur le côté au moment du poser. Posé, il abaisse la rampe.
- Il repart seul 1,5 s après que tous les opérateurs vivants et les VIP sont à bord, si les autres objectifs sont remplis (« Extraction : objectifs en cours » sinon) : objectif rempli, « RÉUSSITE — équipe extraite ». Détruit au sol, il fait échouer la mission.
- « Nuit sans lune » : convertible d'extraction au sud du dépôt, nouvel objectif « Repartir à bord du convertible d'extraction » ; l'équipe part plus à l'ouest.
- `Objectives.done_except` et groupe `objectives`.

## Riposte ennemie contre le convertible (8.7)

- En l'air (approche d'extraction, montée, vol stationnaire, descente), le convertible est une cible : un ennemi armé sans opérateur en vue, qui le voit à moins de 1,5 fois sa portée de tir, s'arrête, se tourne vers lui et tire (+15 % de chances de toucher : grande cible). Chaque coup de feu fait du bruit.
- Structure de 400 points ; une balle en ôte le quart de ses dégâts, avec étincelles et ricochet. Jauge « Structure NN % » au-dessus de l'appareil dès la première balle ; fumée sous la moitié.
- À zéro, l'appareil est abattu : atterrissage d'urgence à la verticale avec ceux à bord (« Appareil touché : atterrissage d'urgence »), ou droit sur sa zone pendant une approche. Hors d'usage, il ne revole plus (« appareil endommagé ») ; un appareil d'extraction abattu fait échouer la mission. Sur la base aérienne, l'épave posée peut encore être détruite.
- Il n'est pas visé en partance (la mission est gagnée), ni posé.
- Structure et état « abattu » gardés par la sauvegarde rapide.

## Canon latéral du convertible (8.5)

- Clic milieu sur un opérateur à bord : « Canon latéral » (un seul servant ; « Lâcher le canon » pour arrêter). Au sol comme en vol, le canon tire alors seul sur l'ennemi debout le plus proche qu'il peut atteindre : côté droit de l'appareil, vers l'avant ou le travers, à moins de 40 m.
- Le canon pivote vers sa cible (pièce à part du modèle : boîtier, canon, poignées, caisse de munitions) et tire des rafales de 6 coups (45 de dégâts, écart qui croît avec la distance), traçantes orangées.
- Les balles arrêtées par une caisse, un bidon ou un mur fragile les abîment : un ennemi abrité derrière reste une cible, l'abri cède vite.
- Très bruyant : chaque rafale s'entend à 50 m.
- Le servant qui quitte la soute (marche, rappel) ou tombe lâche le canon.

## Vol tous feux éteints (8.9)

- Sur une carte de nuit, le convertible vole feux de position éteints (`Tiltrotor.blacked_out`). Les ennemis ne le voient qu'à 14 m (au lieu de 1,5 fois leur portée de tir) ; le bruit des rotors, lui, porte toujours et les attire. Sur « Nuit sans lune », les gardes ouvrent le feu à la fin de l'approche plutôt qu'au milieu.
- Une rafale du canon latéral trahit l'appareil pendant 3 s : il redevient visible de loin.
- Un stroboscope infrarouge sur le dos de l'appareil clignote (un éclair toutes les 1,2 s), visible seulement en vision nocturne (`NightVision.viewing`) : l'équipe suit l'appareil, pas les ennemis.
- Extraction : l'appareil cesse d'être une cible dès qu'il touche le sol (avant, les gardes tiraient encore pendant que les rotors ralentissaient).

## Sabre, véhicule léger des forces spéciales

- `SabreModel` : 4×4 ouvert d'après l'Arquus Sabre (dérivé du Sherpa Light), construit en code sur la base `FacetModel` partagée avec le convertible : capot, pare-brise, caisse ouverte, arceau, tourelleau avec 12,7 pivotante, 7,62 latérales, tube antichar, roue de secours, jerricans, antennes ; les roues tournent et braquent.
- `Sabre` : cinq places (volant, chef de bord, arrière gauche, arrière droit, tourelle). Clic droit sur le véhicule : les opérateurs sélectionnés le rejoignent et montent. À bord (`Commando.riding`), un opérateur ne marche plus et tire depuis sa place.
- Conduite : avec un passager sélectionné, clic droit au sol ; le véhicule suit le chemin de navigation à 8 m/s, ralentit dans les virages, s'arrête devant une unité et renonce au bout de 3 s. Le moteur fait du bruit (24 m, toutes les secondes) ; les passagers sont emportés.
- Menu de bord (clic milieu sur un passager) : descendre, tout le monde descend, prendre le volant, passer à la tourelle, ouvrir ou cesser le feu avec la 12,7 (`MountedGun`, tout autour du véhicule, 45 m).
- Sauvegarde rapide : position, cap, équipage et feu de la tourelle.
- Nouvelle carte « Patrouille Sabre » (désert) : piste du départ au point de ralliement, une patrouille et un poste de contrôle ; objectifs : conduire le Sabre au drapeau et neutraliser les gardes.

## Sabre dans la soute du convertible

- Clic droit sur un convertible posé, rampe abaissée, avec un passager du Sabre sélectionné : le véhicule roule jusque derrière la rampe, s'aligne, replie son arceau (tourelleau compris) et ses antennes, monte la rampe en épousant sa pente et se gare à l'avant de la soute (`Sabre.load_into`, `Tiltrotor.cargo`).
- Le convertible l'emporte avec son équipage en vol stationnaire comme au décollage. Dans la soute, la 12,7 est muette ; on monte à bord et on en descend par l'arrière du véhicule.
- Clic droit au sol, appareil posé et rampe abaissée : le Sabre redescend la rampe en marche arrière, redéploie l'arceau et file vers sa destination.
- Sauvegarde rapide : véhicule garé ou non.
- « Patrouille Sabre » : la mission commence à côté d'un convertible d'insertion, le Sabre garé dans sa soute (`Sabre.start_stowed_in`).

## Translucidité dans l'export web

- La coque du convertible (opérateur à bord) et le haut des bâtiments (opérateur à l'intérieur) s'estompent désormais aussi dans l'export web. `GeometryInstance3D.transparency`, ignoré par le rendu Compatibility (WebGL 2), est remplacé par `MeshFade`, qui estompe des copies des matériaux de chaque surface par leur canal alpha.

## Déplacement en vol stationnaire (8.4)

- En vol stationnaire, « Déplacer » dans le menu de bord, puis clic sur la carte : le convertible pivote, vole jusqu'au point (9 m/s, bruit des rotors au sol sous lui) et s'arrête le bout de la rampe au-dessus (`Tiltrotor.fly_to`).
- La corde de rappel descend jusqu'au premier sol sous la rampe (`rope_foot`) : terrain, toit ou caisse. Une équipe se dépose sur un toit, une autre au sol ailleurs.
- L'appareil ne se pose que sur un terrain plat : nez, queue et nacelles au niveau du centre (« terrain impropre » sinon).
- Les passagers et le véhicule en soute suivent l'appareil, rotation comprise ; la sauvegarde rapide garde sa position et son cap.

## Hélitreuillage (8.3)

- En vol stationnaire, porte ouverte : clic droit sur l'appareil avec des opérateurs au sol (ou sur un toit) sélectionnés. Ils rejoignent le pied de la corde et y sont treuillés jusqu'à la soute (`Tiltrotor.request_winch`, 1,8 m/s).
- Un VIP qui se tient au pied de la corde est treuillé aussi (il suit son escorte).
- Pendant un treuillage, l'appareil ne se déplace pas et ne se pose pas.

## Hauteur de vol et bruit (8.10)

- Trois paliers de vol stationnaire : 10, 20 et 30 m (« Prendre de l'altitude » / « Perdre de l'altitude » dans le menu de bord, `Tiltrotor.change_altitude`).
- En vol, les rotors s'entendent en continu (toutes les 2 s en vol stationnaire) au sol sous l'appareil. Le rayon décroît avec la hauteur : 40 m jusqu'au premier palier, 28 m à 20 m, 16 m à 30 m (`rotor_noise_radius`). L'approche de l'appareil d'extraction, à 30 m, est donc plus discrète au début.
- Plus haut, la corde est plus longue : un rappel depuis 30 m prend environ 14 s.
- Le menu affiche, pour chaque palier, le rayon du bruit.

## Insertion en début de mission (8.2)

- `Tiltrotor.insertion` : la mission commence en vol stationnaire à 30 m au-dessus de la place de l'appareil, toute l'équipe en soute, porte ouverte. On le déplace (8.4) et on descend en rappel ; près des sentinelles, le bruit des rotors les alerte (8.10).
- Soute vide, « Renvoyer l'appareil » au menu radio (clic milieu sur un opérateur au sol) : il prend de la hauteur et quitte la zone. S'il est aussi l'appareil d'extraction, « Appeler l'extraction » le fait revenir se poser sur sa zone, dans son cap d'origine.

## Tireur d'élite embarqué (8.6)

- Depuis la soute d'un convertible en vol, un fusil de précision (portée d'au moins 20 m : Hécate, HK417) porte plus loin grâce à la hauteur : +1/30 de sa portée par mètre, jusqu'à 1,6 fois (`Commando.fire_range`). L'Hécate passe de 48 à 77 m à 30 m de haut.
- En vol, les vibrations réduisent la précision de toutes les armes : 85 % de la précision au sol appareil stabilisé, 45 % juste après un mouvement, montée ou déplacement, qui remonte en 4 s (`Tiltrotor.steadiness`).

## Lance-roquettes ennemi (8.8)

- `Enemy.launcher` : un garde porte un lance-roquettes en travers du dos (`SoldierModel.set_launcher`), avec `rockets` roquettes (2 par défaut).
- Contre un convertible en vol à moins de 60 m qu'il voit, il tire en priorité, même s'il a des opérateurs en vue : 2,2 s de visée, une roquette avec un écart de quelques mètres, 6 s de rechargement.
- `Rocket` : file à 34 m/s avec une traînée de fumée. Près de la coque (fusée de proximité), elle explose et ôte 230 points de structure sur 400 (`Tiltrotor.take_rocket`) : deux roquettes abattent l'appareil. Sinon, elle explose sur le premier obstacle (petite charge) ou se perd après 110 m.
- Sans roquettes, il redevient un garde ordinaire ; le tube disparaît. La sauvegarde garde les roquettes restantes.

## Diversion par le convertible (8.11)

- Appareil parti (extraction pas encore appelée, ou insertion renvoyée) : « Diversion » au menu radio, puis clic sur la carte. Il passe une fois en rase-mottes (15 m) au-dessus du point, venu du côté de sa zone de pose, et file au-delà (`Tiltrotor.divert`).
- Pendant le passage, le bruit (34 m, toutes les 0,8 s) rend les sentinelles méfiantes : elles vont voir (`distraction`), sans donner l'alerte.
- Une diversion par mission. L'appareil reste ensuite à appeler pour l'extraction ; abattu pendant le passage, il tombe sur place.

## Ravitaillement dans la soute (8.12)

- « Ravitaillement » au menu de bord du convertible : l'opérateur reprend sa dotation de départ, munitions de réserve des deux armes, grenades, fumigènes, trousses de soins et charges (`Commando.resupply`).
- La soute emporte trois lots (`Tiltrotor.supplies`), un par opérateur ravitaillé ; « rien ne manque » si sa dotation est complète. Un message liste ce qui a été repris.
- La sauvegarde rapide garde les lots restants.

## Évacuation des blessés (8.13)

- Un opérateur blessé (moins de 60 % de sa santé) à bord du convertible : « Évacuer le blessé » au menu de bord. Il quitte la mission, sauvé (`Commando.evacuate`) : caché, hors du groupe des opérateurs, il n'est plus une cible et l'appareil d'extraction ne l'attend plus.
- Il ne compte pas comme perdu (`no_operator_lost` reste rempli). Son portrait affiche « Évacué » et ne se sélectionne plus.
- On n'évacue pas le dernier opérateur. La sauvegarde rapide garde l'évacuation.

## Transport de corps et de documents (8.14)

- `Enemy.documents` : un officier porte une sacoche de documents en cuir à la hanche (`SoldierModel.set_documents`).
- Un opérateur qui passe près de son corps (mort ou assommé, et que personne ne porte) prend les documents : « Documents récupérés », mention « Documents » sur son portrait.
- `Tiltrotor.documents_objective` : l'objectif est rempli dès que les documents sont à bord, sur un opérateur ou avec le corps de l'officier porté dans la soute.
- La sauvegarde rapide garde qui porte les documents.

## Élingage (8.15)

- En vol stationnaire : « Élinguer » au menu de bord accroche, sous les deux crochets du modèle, la caisse déplaçable libre ou le Sabre vide le plus proche (4 m autour des crochets ou du pied de la corde). Elle est hissée en 2,5 s, à 3 m d'élingues.
- La charge suit l'appareil pendant « Déplacer » et les changements d'altitude ; sans collision pendant le transport (navigation et vues recalculées).
- « Larguer la charge » la dépose sous l'appareil, au sol ou sur un toit : bloquer une porte, créer un abri, poser le Sabre ailleurs.
- On n'atterrit pas et on ne renvoie pas l'appareil avec une charge. Abattu, il la lâche sur place. La sauvegarde rapide garde la charge suspendue.

## Raid nocturne sur « Nuit sans lune » (8.16)

- L'équipe commence à bord du convertible (`insertion`), en vol stationnaire à 30 m au sud-ouest du dépôt, hors de portée d'oreille des gardes. Rappel, puis on renvoie l'appareil ; rappelé par radio, il revient se poser au même endroit pour l'extraction.
- `SabotageTarget` : groupe électrogène sur patins au fond de la cour. Une charge qui explose tout près le détruit (carcasse noircie), remplit l'objectif `sabotage` et éteint les lampadaires qu'il alimente.
- Objectifs : saboter le groupe électrogène, repartir à bord, ne perdre personne. Neutraliser tous les gardes n'est plus exigé. Alpha et Bravo reçoivent une charge de la mission.

## Course contre la montre (8.17)

- `Tiltrotor.pickup_window` : appelée, l'extraction ne se pose pas. Elle reste en vol stationnaire au-dessus de son point, porte ouverte, pendant le temps donné ; on y monte au treuil (clic droit sur l'appareil). Ni atterrissage ni déplacement pendant l'attente.
- Décompte au-dessus des opérateurs, toutes les 10 s puis chaque seconde à la fin.
- Elle repart dès que toute l'équipe (et les VIP) est à bord et les objectifs remplis : réussite. À la fin du temps, elle repart avec ceux qui sont à bord : échec s'il manque quelqu'un ou si les objectifs sont inachevés. Abattue pendant l'attente, l'extraction échoue.
- « Patrouille Sabre » : extraction en 60 s à l'ouest du poste de contrôle (objectif `extracted`).

## Appareil ennemi (8.18)

- `EnemyAircraft` : convertible ennemi (livrée grise) en ronde, en boucle sur un chemin (`patrol_path`) à 25 m, à 7 m/s.
- Sous lui, un cercle au sol montre ce qu'il voit : de jour, 10 m de rayon sous et devant l'appareil ; de nuit, la tache de son projecteur (7 m), qui balaie de part et d'autre.
- Un opérateur à découvert dans le cercle (ni dans une cachette, ni sous un toit, ni masqué par un mur) est repéré en 0,5 s : le cercle rougit, puis l'alerte part autour de lui (45 m) et les gardes accourent. Ensuite, 10 s avant une nouvelle alerte.
- Hors d'atteinte : on l'évite. « Nuit sans lune » en a un, qui tourne au-dessus du dépôt.

## Moteur coupé (9.1)

- Au volant du Sabre : « Couper le moteur ». Le véhicule avance en roue libre à 2 m/s, sans aucun bruit, sur 15 m au plus en tout ; ensuite « plus d'élan », et il faut « Relancer le moteur » (bruyant) pour rouler de nouveau.
- La sauvegarde rapide garde l'état du moteur et l'élan restant.

## Phares et conduite de nuit (9.2)

- La nuit, le Sabre roule tous feux éteints : 55 % de sa vitesse, et les sentinelles ne repèrent son équipage que dans la zone proche de leur cône, même le tireur debout à la tourelle.
- Au volant, de nuit : « Allumer les phares ». Deux projecteurs éclairent la route sur 28 m ; le Sabre roule à pleine vitesse, mais une sentinelle qui le voit le repère jusqu'à 45 m, quelle que soit la posture de l'équipage (`Sabre.sight_zone`).
- Correction : au-delà de la portée du cône (cas des phares), la détection montait à reculons ; elle monte désormais au plus lent.
- La sauvegarde rapide garde l'état des phares.

## Structure et pannes du Sabre (9.8)

- Jauge de structure (400 points) au-dessus du Sabre dès le premier dégât, avec l'état des pneus et du moteur.
- Une balle tirée sur un passager touche la carrosserie une fois sur deux (`Sabre.shields_rider`) : le passager est épargné, le véhicule encaisse. Les tirs des opérateurs (et les rafales) qui touchent la caisse l'abîment aussi (`take_shot`).
- Une balle près d'une roue peut crever un pneu (vitesse divisée par deux). Dans le capot, elle use le moteur : il fume à mi-usure, puis lâche (« moteur hors d'usage », véhicule immobilisé).
- Les explosions l'abîment selon la distance (`Explosion.VEHICLES_GROUP`) : structure, moteur, pneus.
- À zéro, c'est une épave noircie et fumante ; l'équipage saute à terre, blessé.
- Clic milieu sur le Sabre, avec un opérateur à pied sélectionné : menu du véhicule, « Réparer ». Il va à l'avant et répare pneus et moteur en 6 s, s'il reste sur place ; la caisse reste abîmée.
- La sauvegarde rapide garde structure, pneus, moteur et épave.

## Le Sabre comme couvert (9.3)

- Menu du véhicule (clic milieu sur le Sabre, opérateurs à pied sélectionnés) : « S'abriter derrière ». Ils se placent côte à côte le long de la caisse, du côté opposé aux ennemis (en alerte ou méfiants, sinon le plus proche), et s'accroupissent.
- Accroupis derrière, les sentinelles ne les voient pas. Une balle tirée sur quelqu'un à travers le véhicule frappe la carrosserie, qui s'abîme (`Sabre.blocks_shot`, jauge de 9.8).
- Refusé quand le Sabre roule, est dans une soute ou est élingué.

## Leurre du moteur au ralenti (9.4)

- « Moteur au ralenti » : au volant, ou depuis le menu du véhicule avec un opérateur à pied à moins de 3,5 m. Le Sabre arrêté fait du bruit (24 m, toutes les 1,5 s), même vide : les gardes deviennent méfiants et viennent voir (`distraction`), sans donner l'alerte.
- Il s'arrête en roulant, si le moteur lâche ou si le véhicule est détruit ; « Couper le ralenti » pour le faire taire.
- Un garde à poste fixe ne quitte pas sa place pour un bruit, mais se tourne désormais vers lui et le surveille (avant, il balayait au hasard) : le leurre détourne aussi son regard.

## 7,62 latérales servies (9.5)

- Le chef de bord (avant droit) et l'arrière gauche servent chacun une mitrailleuse de 7,62 : « 7,62 : feu à volonté » dans le menu de leur place.
- Champ de tir limité : avant et droite pour le chef de bord, arrière et gauche pour l'arrière gauche. Les armes pivotent désormais sur leur bras (`SabreModel.side_gun_pivots`).
- Même composant que la 12,7 (`MountedGun`), mais 32 m de portée au lieu de 45, 35 de dégâts au lieu de 60, et un bruit de 40 m au lieu de 55. Elles tirent aussi en roulant, pas dans une soute ni sur une épave.
- La sauvegarde rapide garde leur état.

## Missile antichar du Sabre (9.6)

- Tout passager sauf le conducteur : « Missile antichar » au menu de sa place, puis clic sur la cible (sol, mur, caisse, ennemi, véhicule), à 90 m au plus, véhicule à l'arrêt.
- Après 2,5 s de visée, interrompue si le Sabre repart ou si le tireur quitte sa place, le missile part du tube avec une traînée de fumée et explose sur le premier obstacle : rayon de 4,5 m, 160 de dégâts, murs fragiles abattus, caisses détruites, véhicules endommagés.
- Un seul missile par mission (`Sabre.missiles`), gardé par la sauvegarde rapide.
- `Rocket` sert aussi au missile : charge réglable, et la fusée de proximité contre les appareils devient optionnelle.

## Tir désigné à la 12,7 (9.7)

- Tireur de la tourelle : « 12,7 : tir désigné », puis clic sur un ennemi ou un objet destructible (caisse, bidon, mur fragile, véhicule).
- La mitrailleuse y concentre son feu, même sans feu à volonté et même si d'autres ennemis sont plus près, tant que la cible tient debout et reste à portée (`MountedGun.designated`). Ensuite elle reprend le feu à volonté s'il était ouvert, sinon elle se tait.
- « 12,7 : cesser le feu » annule aussi la désignation.

## Ravitaillement au Sabre (9.9)

- Les jerricans et les caisses du plateau emportent quatre lots (`Sabre.supplies`). Un opérateur y reprend sa dotation de départ : munitions de réserve, grenades, fumigènes, trousses et charges (`Commando.resupply`, comme dans la soute du convertible).
- À bord : « Se ravitailler » au menu de sa place. À pied : menu du véhicule, « Se ravitailler » ; les opérateurs sélectionnés à qui il manque quelque chose vont au hayon et se servent en arrivant.
- La sauvegarde rapide garde les lots restants.

## Corps et otage sur le plateau du Sabre (9.10)

- Menu du véhicule : « Coucher sur le plateau ». Un opérateur à pied qui porte un corps (ennemi mort ou assommé) ou tient un otage va au hayon et le couche en travers du plateau arrière, ce qui lui libère les mains. L'otage est ligoté : assommé, il ne se réveille pas tant qu'il y reste (`Enemy.on_vehicle`).
- Deux places. Les corps suivent le véhicule, cachés sous la bâche : les gardes ne les découvrent pas. Le corps d'un officier (8.14) remplit l'objectif des documents si le Sabre monte dans la soute du convertible.
- « Décharger le plateau » les dépose au sol derrière le hayon ; on peut aussi reprendre un corps sur l'épaule.
- La sauvegarde rapide garde ce qui est sur le plateau.

## Escorte du VIP en Sabre (9.11)

- Un VIP qui suit un opérateur monté dans le Sabre le rejoint et s'assoit à une place passagère libre (arrière droite, arrière gauche, puis chef de bord). Il ne prend jamais le volant ni la tourelle.
- À bord, il suit le véhicule, profite de la nuit (phares éteints) et de l'abri partiel de la caisse comme un opérateur.
- Il descend avec « Tout le monde descend », ou de lui-même quand le véhicule entre dans la zone d'extraction, ce qui remplit l'objectif d'escorte.
- La sauvegarde rapide garde les VIP à bord.

## Points de passage du Sabre (9.17)

- Passager sélectionné : Maj (sélection additive) + clic droit ajoute un point au bout de l'itinéraire du Sabre. Le véhicule les enchaîne sans s'arrêter, jusqu'à huit points en attente.
- Chaque point en attente est marqué au sol par un disque numéroté, effacé quand le véhicule le passe.
- Un clic droit simple remplace l'itinéraire ; s'arrêter ou une route bloquée l'efface.

## Rouler et débarquer (9.18)

- Menu de bord : « Débarquer à l'arrivée » (ou « Rester à bord à l'arrivée » pour l'annuler).
- Au bout de l'itinéraire, points de passage compris, les passagers sautent à terre et se postent accroupis derrière la caisse, du côté opposé aux ennemis (même placement que « S'abriter derrière »).
- Le conducteur reste au volant et le tireur de la 12,7 à la tourelle, pour couvrir ou repartir. Un VIP reste assis.
- Pas de débarquement sur un arrêt forcé (route bloquée, élan épuisé, ordre d'arrêt).

## Caméra qui suit le véhicule (9.19)

- Tant que le Sabre roule avec un passager sélectionné, la caméra reste centrée sur lui.
- Déplacer la caméra à la main (touches, bord d'écran, glisser) suspend le suivi jusqu'à l'arrêt du véhicule ; il reprend au trajet suivant.
- Option « La caméra suit le véhicule en route » (activée par défaut), dans les options du menu pause et du menu principal.

## Barrage routier (9.13)

- Nouvel objet `RoadBarrier` : deux poteaux, un coffret de commande et une lisse rayée rouge et blanc en travers de la piste. La carte « Patrouille Sabre » en a une à l'entrée du poste de contrôle.
- Forcer : le Sabre qui roule dessus brise la lisse. Le fracas s'entend à 30 m et le véhicule prend de 20 (au pas) à 90 (à pleine vitesse) de dégâts, avec un pneu crevé une fois sur deux au-delà de 70 % de la vitesse.
- Ouvrir : clic droit sur la barrière avec des opérateurs à pied sélectionnés. Le plus proche va au coffret et la lève en 1,2 s, avec un grincement qui ne porte qu'à 3 m ; même geste pour la baisser.
- La lisse n'a pas de collision : les fantassins passent dessous et la navigation n'est pas coupée. La sauvegarde rapide garde son état (levée, brisée).
- Générateur `tools/gen_patrol.py` mis à jour.

## Mines et IED (9.14)

- Nouvel objet `Landmine` : mine antichar ou engin explosif improvisé (`improvised`), enfoui et invisible. « Patrouille Sabre » a un IED sur la piste, à mi-chemin du poste.
- Seuls les véhicules la déclenchent : un Sabre qui roule dessus saute (explosion de 3,5 m, épave, passagers blessés, bruit à 45 m).
- Un opérateur à pied qui passe à moins de 2,5 m (1,5 m de nuit) la repère. Elle est alors balisée d'un fanion « MINE » ou « IED », la navigation la contourne, et le Sabre s'arrête devant au lieu de rouler dessus.
- Clic droit sur une mine repérée avec des opérateurs à pied sélectionnés : le plus proche va la désamorcer, accroupi, en 4 s.
- La sauvegarde rapide garde l'état de chaque mine (repérée, désamorcée, explosée).

## Pick-ups ennemis armés, « technicals » (9.15)

- Nouvel ennemi `Technical` : pick-up avec un chauffeur et un mitrailleur debout derrière une mitrailleuse lourde à bouclier. « Patrouille Sabre » en a un, qui fait sa ronde à l'est du poste.
- Il entend les bruits (moteur du Sabre, tirs, explosions) jusqu'à leur portée plus 10 m et fonce vers le dernier entendu. S'il voit un opérateur ou un VIP (28 m de jour, 13 m de nuit sauf phares allumés, moitié moins pour un opérateur couché), il s'arrête, donne l'alerte et tire par rafales. La caisse du Sabre arrête une partie des balles.
- Faute de nouveau contact pendant 10 s, il reprend sa ronde.
- Destructible : 300 de structure, blindage léger (les balles ne font que 35 % de leurs dégâts). Grenades, charges, mines et missile comptent pleinement. Détruit, c'est une épave noircie et fumante.
- La 12,7 et les 7,62 du Sabre au feu à volonté le prennent pour cible d'elles-mêmes quand aucun ennemi à pied n'est à portée ; le tir désigné marche aussi.
- La sauvegarde rapide garde sa position, sa structure et son épave.

## Convoi de nuit (9.12)

- Nouvelle carte « Convoi de nuit » (générateur `tools/gen_convoy.py`). De nuit, l'équipe ramène son Sabre par une piste sinueuse jusqu'au terrain d'extraction ; le convertible ne repart qu'avec le véhicule dans sa soute.
- Sur la route :
  - un poste fermé par une barrière, avec deux sentinelles sous un lampadaire ;
  - une mine et un IED ;
  - un guetteur et une ronde dans les rochers ;
  - un pick-up armé à l'est ;
  - deux gardes au terrain d'extraction.
- Nouvel objectif de véhicule : `Sabre.stow_objective`, rempli quand le Sabre entre dans la soute d'un convertible. Ici « Faire monter le Sabre dans la soute du convertible d'extraction », exigé avant le départ de l'extraction.
- La caméra de « Patrouille Sabre » et du « Convoi de nuit » couvre toute la carte (100 m), pour la caméra qui suit le véhicule.

## Raid éclair (9.16)

- « Convoi de nuit » devient un raid. Il faut faire sauter un dépôt de carburant au nord-ouest, gardé par une sentinelle et une ronde, puis ramener le Sabre jusqu'à l'extraction.
- Nouveau nœud `Reinforcements` : quand un objectif est rempli (ici le dépôt détruit), un compte à rebours s'affiche en haut de l'écran (« Renforts dans 1:59 »). À zéro, quatre soldats en alerte et un pick-up armé arrivent par le nord et foncent vers le dépôt (`Technical.hunt`).
- Nouvel objectif bonus « Repartir avant l'arrivée des renforts » (`Objectives.OPTIONAL`) : manqué à l'arrivée des renforts, il reste affiché en échec mais ne bloque ni l'extraction ni la réussite.
- `SabotageTarget.fuel` : variante dépôt de carburant (citerne et fûts). Détruit, il s'embrase dans une explosion secondaire qui s'entend à 70 m, et son lampadaire s'éteint.

## Menu principal : liste des cartes lisible

- Chaque carte de la liste n'affiche plus que trois lignes de description (texte complet en infobulle) : les descriptions longues des dernières missions faisaient qu'une seule carte tenait à l'écran.
- La description complète s'affiche dans la préparation de la mission (défilante si elle est longue).
- La liste occupe toute la hauteur disponible de la fenêtre, titre et boutons compris.

## La Tour : immeuble à cinq étages

- Nouvel élément `Tower` (`scripts/props/tower.gd`) : un immeuble de plusieurs étages (cinq par défaut, 3,2 m chacun), avec un toit-terrasse accessible bordé d'un parapet. Ses dalles sont solides : elles arrêtent la vue et les balles. Il a des fenêtres à chaque étage, et des portes (dont une verrouillée) au rez-de-chaussée.
- Un escalier à volées alternées longe le mur nord : deux couloirs séparés par une cloison, des paliers aux deux bouts, une trémie dans chaque dalle avec son garde-corps. La navigation y passe : un opérateur monte du rez-de-chaussée au toit en 13 s environ. Les ennemis en patrouille sur un étage l'empruntent aussi.
- Vue en coupe :
  - quand un opérateur est dans l'immeuble, l'étage le plus bas qu'il occupe s'affiche coupé à hauteur de hanche ;
  - tout ce qui est au-dessus s'efface en fondu : murs, dalles, volées, ainsi que les caisses, les cachettes, les ennemis et les corps ;
  - les touches d'étage (Page suiv. / Page préc.) choisissent aussi l'étage affiché ; `Roof.storey_count` compte les étages des immeubles ;
  - les parties effacées laissent passer les clics.
- Un ennemi dans un immeuble compte comme à couvert pour les corps cachés, comme dans un `Building`.
- Le convertible en attente au-dessus d'un toit valide l'objectif « documents » dès qu'un opérateur qui les porte est treuillé à bord.
- Nouvelle carte « La Tour » (générateur `tools/gen_tower.py`), de jour, en ville :
  - neuf gardes, de la cour jusqu'au toit (rondes intérieures aux 1er et 3e étages) ;
  - un officier au 4e étage porte des documents ;
  - l'extraction attend 90 s en vol stationnaire au-dessus de la terrasse : on y est treuillé.
- Vérifié par scénarios : chemins de navigation vers chaque étage et le toit ; montée à pied, la coupe suivant l'étage ; rendus de la coupe aux 2e et 4e étages ; mission de bout en bout (documents, appel, treuil des trois opérateurs, « RÉUSSITE »). La suite GUT n'a pas été lancée.

## Kit de génération de cartes et « Oued sec »

- `tools/mapkit.py` : outils communs aux générateurs (`MapBuilder`). Il couvre le décor (piste, rochers, buissons, caisses, murs, bâtiments, lampadaires, aire de poser), les unités, les ennemis et leurs rondes, les pick-ups, l'appareil ennemi, les renforts, les véhicules et objets de mission. Il gère le jour et la nuit.
- Nouvelle carte « Oued sec » (`tools/gen_wadi.py`), de jour, en Sabre. Il faut détruire un relais radar retranché (missile antichar, tir désigné ou charge). Sur la piste : un barrage gardé, trois engins (mines et IED), un pick-up armé. À l'arrivée, le Sabre doit monter dans la soute de l'extraction.
- Vérifié par scénario : chemins du départ au relais et à l'extraction ; un missile tiré à 30 m détruit le relais et remplit l'objectif. La suite GUT n'a pas été lancée.

## Kasbah

- Nouvelle carte « Kasbah » (`tools/gen_kasbah.py`), de jour, en ville. On y emploie l'insertion en vol stationnaire (8.2), le déplacement de l'appareil et le rappel sur les toits (8.4), la hauteur de vol (8.10), les documents d'un officier (8.14) et l'extraction au treuil en temps limité (8.3, 8.17).
- Disposition : sept maisons à toit plat et un immeuble de bureaux de trois étages (`Tower`). L'officier est au 2e étage ; des gardes occupent le rez-de-chaussée, le 1er étage, la terrasse et un toit voisin. L'extraction attend 75 s au-dessus de la terrasse.
- `mapkit.add_tower` : immeuble à étages dans les générateurs.
- Vérifié par scénario : chemins de la place jusqu'au 2e étage et à la terrasse, et retour. La suite GUT n'a pas été lancée.

## Nid de frelons

- Nouvelle carte « Nid de frelons » (`tools/gen_hornets.py`), de jour, sur un plateau rocheux. Il faut neutraliser un camp retranché et ses avant-postes. Trois gardes portent des lance-roquettes, dont un qui en a trois (8.8), et le reste du camp riposte contre l'appareil (8.7).
- L'équipe commence en vol stationnaire (8.2). L'appui vient de la soute : le canon latéral (8.5) et Alpha à l'Hécate, plus loin grâce à la hauteur (8.6). La soute a trois lots de ravitaillement (8.12). Le même appareil sert à l'extraction.
- Vérifié par scénario : chemins de la zone de poser au camp et à l'avant-poste ouest. La suite GUT n'a pas été lancée.

## Feux éteints

- Nouvelle carte « Feux éteints » (`tools/gen_blackout.py`), de nuit. Il faut saboter le groupe électrogène d'une station radio, ce qui éteint ses lampadaires.
- On y emploie le vol tous feux éteints (8.9), l'appareil ennemi à projecteur qui tourne au-dessus de la station (8.18) et la diversion par le convertible pour attirer les sentinelles du portail (8.11). Un garde à lance-roquettes punit l'appareil qui vole trop près (8.8).
- Vérifié par scénario : chemins de la zone de poser à la station et au groupe électrogène ; rendu de nuit. La suite GUT n'a pas été lancée.

## Pont aérien

- Nouvelle carte « Pont aérien » (`tools/gen_airlift.py`), de jour. Un ravin infranchissable sépare l'équipe, en vol au nord, de son Sabre resté au sud. Il faut élinguer le véhicule (8.15), lui faire passer le ravin, le larguer, puis le conduire jusqu'au poste d'observation au-delà d'un barrage, d'une mine et d'un pick-up armé.
- `mapkit.wall_line` : murs de 6 m bout à bout entre deux points.
- Vérifié par scénario : le ravin coupe bien la navigation ; l'appareil vole au-dessus du Sabre, l'élingue, le largue rive nord, d'où un chemin mène au poste. La suite GUT n'a pas été lancée.

## Ligne de front

- Nouvelle carte « Ligne de front » (`tools/gen_frontline.py`), de jour. Il faut faire sauter un dépôt de munitions au fond d'une zone tenue (tranchées, bunker, poste de commandement, garde à lance-roquettes).
- 90 s après l'explosion, des renforts arrivent : cinq soldats et un pick-up armé (9.16), avec l'objectif bonus de partir avant eux.
- Le convertible d'insertion et d'extraction sert de base : ravitaillement en soute (8.12) et évacuation des blessés (8.13).
- `mapkit.reinforcements` règle le délai, l'effectif et le pick-up.
- Vérifié par scénario : chemins de la zone de poser au dépôt et au bunker, et du point d'arrivée des renforts au dépôt. La suite GUT n'a pas été lancée.

## Escorte motorisée

- Nouvelle carte « Escorte motorisée » (`tools/gen_motorcade.py`), de jour. Il faut prendre un ambassadeur à la maison sûre et le conduire en Sabre (9.11) jusqu'à la zone d'extraction. En route : un barrage gardé, une mine, un IED, un village tenu en embuscade et deux pick-ups armés.
- On y emploie les points de passage (9.17), le débarquement d'assaut (9.18) et la caméra qui suit le véhicule (9.19).
- `mapkit.vip` et `mapkit.extraction_zone`.
- Vérifié par scénario : le VIP qui suit Alpha monte à bord en 6 s ; le Sabre roule jusqu'à la zone ; le VIP en descend, d'où « RÉUSSITE — VIP évacué ». La suite GUT n'a pas été lancée.

## Col silencieux

- Nouvelle carte « Col silencieux » (`tools/gen_silentpass.py`), de nuit. Il faut faire passer le Sabre par l'unique défilé, entre deux falaises qui barrent la carte, jusqu'au point de ralliement.
- La sortie du col est gardée par deux sentinelles sous un lampadaire et une ronde. On y joue la discrétion : phares (9.2), moteur coupé en roue libre (9.1), leurre du moteur au ralenti (9.4), abri derrière le véhicule (9.3).
- L'extraction attend 60 s en vol stationnaire au-dessus d'une clairière (8.17).
- Vérifié par scénario : chemin du départ au ralliement ; aucun contournement du col (il faut 107 m pour franchir 20 m de falaise). La suite GUT n'a pas été lancée.

## Enlèvement

- Nouvelle carte « Enlèvement » (`tools/gen_snatch.py`), de jour. Il faut enlever un officier dans sa villa fortifiée : l'assommer ou le prendre en otage, le coucher sur le plateau du Sabre (9.10), puis faire monter le véhicule dans la soute de l'extraction. L'officier sur le plateau, ou ses documents (8.14), remplissent l'objectif.
- Gardes au portail, dans la villa et en ronde ; un garde au terrain d'extraction ; un pick-up armé à l'est.
- Vérifié par scénario de bout en bout : officier assommé, porté puis couché sur le plateau ; Sabre chargé dans l'extraction posée ; « documents », « sabre_extracted » puis « RÉUSSITE — équipe extraite ». La suite GUT n'a pas été lancée.

## Embuscade

- Nouvelle carte « Embuscade » (`tools/gen_ambush.py`), de jour. La piste du ralliement traverse une vallée tenue des deux côtés : dix tireurs derrière des murets, une mine, un IED et trois pick-ups armés.
- Il faut nettoyer la vallée au feu du Sabre : 12,7 en feu à volonté ou en tir désigné, 7,62 latérales (9.5), missile. Le véhicule encaisse et se répare (9.8), se ravitaille (9.9) et sert d'abri (9.3).
- L'extraction attend 90 s en vol stationnaire, au treuil.
- Vérifié par scénario : chemin du départ au ralliement ; au rendu, les murets longent la vallée et abritent les tireurs. La suite GUT n'a pas été lancée.

## Mouvement sur la corde du convertible

- Rappel depuis un appareil en vol stationnaire : l'opérateur va au bout de la rampe, saisit la corde et se laisse pendre dessous. Il glisse ensuite jusqu'au sol, en vibrant un peu. Pose : main droite haute, main gauche à hauteur du menton, jambes croisées autour de la corde (pied droit devant, qui freine), arme à la bretelle, regard vers le sol.
- Treuillage : l'opérateur (ou le VIP) pend au crochet, les deux mains serrées au-dessus de la tête, les jambes ballantes qui oscillent à contretemps. Il regarde l'appareil et se balance lentement. Arrivé en haut, il est hissé sur la rampe puis rejoint sa place dans la soute.
- Placement : sur la corde, l'unité fait face à l'appareil, la corde à 24 cm devant la poitrine (`SoldierModel.ROPE_GAP`), les mains sous le point d'attache. Un opérateur accroupi ou couché se relève avant de descendre.
- `SoldierModel.rope_move` (`FAST_ROPE`, `HOIST`) pilote la pose. Le modèle continue de s'animer pendant le trajet, alors que l'unité a son traitement suspendu, sauf quand le jeu est en pause.
- Vérifié par scénario et rendus rapprochés : rappel à 10 m (pose de glissade jusqu'au sol, puis pose normale), treuillage (pose pendue pendant la montée, normale à bord). La suite GUT n'a pas été lancée.

## Montée à la corde main après main

- Au treuil, un opérateur grimpe désormais main après main. Une main serre la corde, bras tendu, et descend jusqu'au ventre pendant que le corps monte ; puis elle lâche, s'ouvre et va reprendre plus haut, en s'écartant de la corde pour passer devant l'autre. Les deux mains alternent à une demi-période d'écart.
- Les jambes serrent la corde, et chaque genou remonte quand la main du même côté tire. Le regard est tourné vers l'appareil.
- Le geste est calé sur la hauteur réellement gagnée (`SoldierModel.ROPE_PULL_LOW`, `ROPE_GRIP_SHARE`) : la main serrée reste immobile sur la corde, à 3 cm près.
- Aidé par le treuil, l'opérateur monte à 1,2 m/s (`Tiltrotor.CLIMB_SPEED`), soit environ trois prises par seconde. Le VIP reste hissé pendu au crochet, à 1,8 m/s.
- Vérifié par scénario : hauteur des mains mesurée pendant la montée, et rendus successifs. La suite GUT n'a pas été lancée.

## Câble du treuil arrêté au crochet

- Pendant un treuillage, le câble ne pend plus jusqu'au sol : il s'arrête au crochet de l'unité accrochée la plus basse, à sa ceinture (`Tiltrotor.HOOK_HEIGHT`, 1 m), et raccourcit avec la montée.
- Un crochet (lest et anneau d'acier) termine le câble du treuil. La corde de rappel n'en a pas.
- Quand plus personne n'est accroché, le câble redescend au sol à 3 m/s (`CABLE_DROP_SPEED`) pour le suivant ; il retombe aussitôt si quelqu'un s'accroche entre-temps.
- Vérifié par scénario : bas du câble à la hauteur de la ceinture pendant la montée (3,09 m pour 3,09 m), redescente en 3 s depuis 8,8 m ; rendu rapproché du crochet. La suite GUT n'a pas été lancée.

## Le VIP grimpe aussi à la corde

- Au treuil, le VIP grimpe désormais main après main, comme les opérateurs, accroché au câble par la ceinture, à la même vitesse (1,2 m/s, `Tiltrotor.CLIMB_SPEED`).
- La pose « pendu au crochet » (`RopeMove.HOIST`) et la vitesse du treuil seul (`WINCH_SPEED`, 1,8 m/s) n'ont plus d'usage et sont retirées.
- Vérifié par scénario : un VIP au pied du câble, sous Alpha qui monte déjà ; sa main serrée reste fixe sur la corde ; il arrive à bord. La suite GUT n'a pas été lancée.

## Tenues civiles et lunettes de soleil

- Deux tenues s'ajoutent au treillis, onglet « Tenue » de l'écran « Opérateurs » (`GearCatalog.CLOTHING`, `OperatorProfile.clothing`) :
  - costume-cravate : veste et pantalon bleu nuit, chemise, cravate, revers, chaussures de ville ;
  - décontractée : blouson ouvert sur un t-shirt chiné, jean, ceinture de cuir, baskets à semelle blanche.
- Les choisir retire l'équipement militaire voyant et met tête nue. En tenue civile, l'étui de cuisse et les couteaux de poitrine disparaissent (portés sous la veste), et le pistolet-mitrailleur se cache une fois à la bretelle.
- Se fondre dans la foule : une mission peut déclarer une tenue de rigueur (`LevelRoot.dress_code`). Un opérateur qui en a l'air (`Commando.looks_civilian` : tenue civile sans rien de militaire, debout, au pas, mains libres, arme compacte cachée) est repéré bien moins vite (`Commando.blend_factor`). Dans la tenue de l'occasion, à distance, la détection plafonne sous le seuil de méfiance ; de près, ×0,25. Une autre tenue civile : ×0,6. Une fois l'alerte donnée, plus d'effet.
- Kasbah demande la tenue décontractée, La Tour le costume-cravate (scènes, générateurs, fiches de mission). `MapBuilder` accepte `dress_code`.
- Nouvel accessoire : lunettes de soleil Oakley (`sunglasses`), enveloppantes, verres miroir, 50 g.
- Vérifié par rendus (les trois tenues, visages, écran « Opérateurs ») et par scénario sur Kasbah, garde à 8,5 m : décontractée, PM à la bretelle, la détection reste à 0,16 ; à 2 m, alerte en 4 s ; en costume, alerte en 2,5 s ; avec une carabine ou le PM en main, alerte en 1,3 s, comme en treillis. La suite GUT n'a pas été lancée.

## Carte « Réception »

- Nouvelle mission (`tools/gen_reception.py`, `scenes/levels/reception/`) : une garden-party de jour dans le parc d'une résidence gardée, tenue de rigueur costume-cravate. Prendre les documents de l'hôte dans son bureau, puis repartir par l'extraction, qui se pose derrière la grille de service au nord.
- L'équipe arrive en costume, pistolet-mitrailleur sous la veste. C'est une tenue imposée par la mission (`Commando.mission_clothing`, `MapBuilder.team(clothing=…)`) ; le profil des opérateurs n'est pas modifié.
- Invités (`Guest`, `MapBuilder.guests`) : civils en costume ou tailleur, apparence tirée d'une graine, par groupes qui bavardent. Ils barrent le passage (la navigation les contourne) sans cacher la vue ni arrêter les balles, et ne réagissent à rien.
- Gardes : deux à la grille d'honneur, à l'écart de l'allée ; un sur le perron, un dans le bureau ; deux rondes dans le parc, une autour de la résidence ; un à la grille de service.
- Objectif bonus `no_alert` (« Ne jamais donner l'alerte ») : il échoue à la première alerte générale sans empêcher la réussite. Il était déjà listé par « Entraînement B » mais n'était géré nulle part.
- Vérifié par scénario. L'équipe, PM à la bretelle, passe la grille et traverse le parc au pas : détection plafonnée à 0,16, aucune méfiance. Dans le bureau, le garde devient méfiant. Chemins de navigation contrôlés (rue, perron, bureau, porte de service, extraction). La suite GUT n'a pas été lancée.

## Cravate et devant du costume refaits

- Cravate : nœud bombé, plus large en haut ; pan qui s'élargit vers le bas ; soie à rayures en biais plus claires. La couleur varie selon le personnage (bordeaux, marine, vert, or, prune) et reste la même pour un même civil.
- Chemise dans l'encolure en V, col à pointes de part et d'autre du nœud, col blanc autour du cou.
- Les revers se croisent au bas du V, comme une veste boutonnée, et cachent le bout de la cravate.
- Toutes ces pièces épousent désormais le buste (`SoldierModel._chest_panel`, `_chest_front`, poitrine féminine comprise) : de profil, elles ne flottent plus en planche devant la poitrine.
- Vérifié par rendus rapprochés (face, trois-quarts, profil ; homme et femme). La suite GUT n'a pas été lancée.

## Blouson de la tenue décontractée refait

- Le t-shirt chiné est plaqué sur le buste, de l'encolure au bas du blouson, avec son col rond.
- Les pans du blouson ouvert ont une épaisseur visible et s'écartent vers le haut. La fermeture éclair court sur leur tranche.
- Poches de poitrine à rabat en relief, avec bouton-pression ; col montant côtelé, ouvert devant ; bas côtelé.
- Les pièces épousent le buste jusqu'à la taille (`_chest_front` étendu sous la poitrine) au lieu de flotter en planches.
- Vérifié par rendus rapprochés (face, trois-quarts, profil ; homme et femme). La suite GUT n'a pas été lancée.

## Réception : quartier autour de la résidence

- La carte passe de 100 × 100 m à 220 × 220 m. La résidence et son parc ne bougent pas ; un quartier résidentiel les entoure.
- Rues goudronnées bordées de trottoirs : deux avenues, une rue nord, des rues ouest et est. Nouvelles bandes `road` et `sidewalk` de `MapBuilder.track`.
- Bâti : deux rangées de maisons de ville entre les avenues, avec une placette (terrasse de café) ; des maisons à jardin à l'ouest et à l'est ; un îlot au nord.
- Ruelles le long des murs de la résidence, avec haies et poubelles. Haies dans les jardins.
- Passants en tenue décontractée (`Guest`, couleurs variées de blouson et de jean) à la terrasse, à l'arrêt de bus et sur les trottoirs.
- L'équipe part du coin sud-ouest. Quatre gardes s'ajoutent (13 en tout) : rondes sur l'avenue et dans les rues ouest et est, guetteur au nord de la pelouse d'atterrissage.
- Vérifié par scénario : l'équipe, PM à la bretelle, va du départ au bureau en une minute environ, sans méfiance dans les rues ni dans le parc ; le garde du bureau devient méfiant de près. Chemins de navigation contrôlés (290 m d'un coin à l'autre). La suite GUT n'a pas été lancée.

## Passants dans les rues

- Nouveau décor `Passerby` (`MapBuilder.passersby`) : un civil qui marche le long d'un tracé, en aller-retour ou en boucle, à son propre pas (vitesses variées).
  - Il tient sa droite pour croiser les autres et change de côté en douceur au demi-tour.
  - Il s'arrête devant quelqu'un (opérateur, garde, VIP, autre passant), puis repart au bout de 2,5 s au plus.
  - Comme les invités, il ne voit rien, ne réagit à rien et ne barre pas le passage. Apparence partagée avec les invités (`Guest.random_look`).
- Réception : 32 passants sur les trottoirs. Une boucle fait le tour de l'îlot de la placette ; des allers-retours suivent les deux avenues et les rues ouest, est et nord.
- Figurants allégés (`CrowdModel`) : hors de l'écran ils ne s'animent pas ; à l'écran, une image sur trois (immobiles) ou sur deux (en marche). Les passants avancent une fois par image et, hors de l'écran, ne sont replacés qu'une image sur dix.
  - Les 54 figurants immobiles de Réception coûtaient environ 26 ms de script par image. La carte passe de 7 à 27 images/s, mesurées pendant qu'une autre partie tournait sur la machine.
  - Avec les 32 passants en marche, elle reste autour de 22 à 29 images/s, autant qu'avec les passants immobiles.
- Vérifié par scénario : cap dans le sens de la marche, demi-tour au bout du trottoir, arrêt devant Alpha puis reprise. La suite GUT n'a pas été lancée.

## Voitures dans les rues

- Nouveau décor `TrafficCar` : une berline procédurale aux couleurs variées, avec caisse, capot et coffre, habitacle vitré, pare-chocs, phares, feux arrière, rétroviseurs et roues qui tournent.
  - Elle roule en boucle sur la voie de droite et accélère ou freine en douceur.
  - Elle s'arrête à environ 1,5 m de son pare-chocs devant quelqu'un (opérateur, garde, VIP, passant) ou derrière une autre voiture. Au bout de 5 s, elle passe quand même.
  - Comme les figurants, elle ne voit rien, ne fait pas de bruit qui compte et ne barre pas le passage.
- `MapBuilder.traffic` décale le tracé des rues sur la voie de droite et arrondit les virages aux carrefours.
- Réception : 7 voitures sur trois boucles (autour de l'îlot de la placette, autour de la résidence, grand tour en sens inverse).
- Vérifié par scénario : 6,8 m/s de moyenne sur sa boucle ; arrêt devant Alpha posé sur la voie (pare-chocs à 1,4 m), reprise quand il s'écarte ; prise de virage dans un carrefour. La suite GUT n'a pas été lancée.

## Voitures abris

- Les voitures (`TrafficCar`, désormais `AnimatableBody3D`) ont une caisse solide sur la couche des obstacles qui cachent la vue, comme les murs et le Sabre. Elle va du ras du sol au toit (1,38 m).
- Elles arrêtent le regard et les balles : un opérateur accroupi ou couché derrière est caché ; debout, il dépasse du toit et reste visible. Elles barrent aussi le passage.
- Devant une unité (opérateur, garde, VIP), une voiture attend sans limite au lieu de passer au bout de 5 s. Devant un passant ou une autre voiture, l'attente maximale reste.
- Vérifié par scénario : garde à 8 m, Alpha derrière une voiture arrêtée. Debout il est vu, accroupi ou couché il ne l'est pas ; la voiture partie, il l'est à nouveau. Alpha posé sur la voie depuis 9 s, la voiture reste arrêtée, pare-chocs à 1,5 m. La suite GUT n'a pas été lancée.

## « S'abriter derrière » une voiture

- Clic milieu sur une voiture civile avec des opérateurs à pied sélectionnés : menu « Voiture », « S'abriter derrière ».
  - La voiture pile, et les places se calculent là où elle s'arrête.
  - Les opérateurs s'y accroupissent côte à côte, du côté opposé aux ennemis (alertés ou méfiants, sinon le plus proche).
  - Elle attend tant qu'un opérateur abrité reste à moins de 3,5 m, et au moins 12 s pour leur laisser le temps d'arriver ; elle repart quand ils s'en vont.
- Le calcul de la menace et des places est commun avec le Sabre (`CoverSpots`). Les gardes morts n'y comptent plus.
- Une voiture arrêtée pour une unité ou un abri (`TrafficCar.halted`) est attendue sans limite par celles qui la suivent. Deux voitures de la même boucle mesurent leur écart le long du tracé : la suivante freine à temps, même au sortir d'un virage.
- Vérifié par scénario :
  - le menu s'ouvre sur la voiture et la voiture s'arrête aussitôt ;
  - Alpha et Bravo, vus debout sur le trottoir par un garde de l'autre côté de la rue, s'accroupissent à 2 m de la voiture, côté opposé, et ne sont plus vus ;
  - la voiture suivante s'arrête 1,6 m derrière, au sortir d'un virage ;
  - après 13 s les deux voitures attendent toujours, et repartent quand les opérateurs s'éloignent.
- La suite GUT n'a pas été lancée.

## Les gardes viennent voir une voiture qui klaxonne

- Une voiture arrêtée pour une unité, pour un abri ou derrière une voiture ainsi arrêtée klaxonne au bout de 5 s, puis toutes les 7 s tant qu'elle reste bloquée (nouveau son `horn`, deux notes tenues).
- Chaque coup de klaxon est un bruit de diversion de 22 m (`TrafficCar.honked`). Les gardes à portée deviennent méfiants sans donner l'alerte, et ils viennent voir à la portière du conducteur ; un garde posté se tourne vers le bruit sans quitter son poste.
- Un arrêt devant un passant ou une autre voiture qui roule ne fait pas klaxonner.
- Vérifié par scénario avec Alpha abrité derrière une voiture :
  - premier coup de klaxon à 6,3 s après l'ordre (le temps de piler, plus 5 s) ;
  - un garde en ronde à 11 m devient méfiant, s'approche, contourne la caisse par l'avant et repère Alpha ;
  - un garde à 40 m ne réagit pas ;
  - un garde posté se tourne vers le bruit sans bouger.
- La suite GUT n'a pas été lancée.

## Jumelles de vision nocturne GPNVG-18

- L'accessoire du casque balistique devient « Jumelles de vision nocturne GPNVG-18 (casque) ».
- Le modèle 3D est refait en panoramique à quatre tubes : un pont large avec un bouton et des molettes, deux tubes centraux devant les yeux avec oculaires, et deux tubes extérieurs plus petits, tournés de 30° vers l'extérieur.
- Relevées, l'appareil bascule vers le ciel au-dessus du front ; abaissées, les quatre tubes passent devant les yeux. Le contrepoids sur la nuque et le support ne changent pas.
- Poids : 0,75 kg (au lieu de 0,6).
- Vérifié par rendu (face, profil, trois-quarts, relevées et abaissées). La suite GUT n'a pas été lancée.

## Vue verte dès que les jumelles sont abaissées

- La vision nocturne (`NightVision`) est installée sur toutes les cartes, plus seulement la nuit. La touche `toggle_nvg` (² par défaut) abaisse ou relève les jumelles de tous les opérateurs qui en portent, et affiche ou retire la vue verte.
- La nuit, rien ne change : jumelles abaissées d'office, forte amplification.
- De jour, elles restent relevées au départ. Abaissées, la vue verte n'amplifie que faiblement la lumière (1,3 au lieu de 6), pour que l'image reste lisible au lieu de virer au blanc.
- Aide (H) et README mis à jour.
- Vérifié par scénario et rendus :
  - de jour (Base aérienne), vue normale au départ ; à la touche, vue verte, et seuls Bravo et Charlie, qui portent des jumelles, les abaissent ;
  - de nuit (Nuit), vue verte d'office ; à la touche, les jumelles se relèvent et la vue verte disparaît.
- La suite GUT n'a pas été lancée.

## Éditeur de mission, étape 1 : informations de mission en ressources

- Nouvelles ressources `MissionInfo` (titre, description, camouflage conseillé, carte UFO:AI requise, place dans le menu, objectifs) et `MissionObjective` (identifiant, proposé dans une liste par l'inspecteur, et texte).
- Chaque mission a son fichier `scenes/levels/<nom>/mission.tres`, à côté de sa scène `<nom>.tscn`. Les 23 entrées du tableau `LevelCatalog.LEVELS` y ont été migrées par `tools/godot/migrate_missions.gd`.
- `LevelCatalog.levels()` lit ces fichiers (triés par `order`) et les garde en mémoire ; `LevelCatalog.reload()` les relit. Le tableau `LEVELS` disparaît ; tests et scripts de rendu passent par `levels()`.
- Vérifié par scénario : le catalogue lu des fichiers est identique à l'ancien tableau, entrée par entrée (23 missions) ; menu, briefing et lancement d'une mission inchangés. La suite GUT n'a pas été lancée.

## Éditeur de mission, étape 2 : décors et unités visibles dans l'éditeur

- Les décors et unités construits par leur script s'affichent dans l'éditeur Godot : bâtiments et tours (portes, fenêtres), haies, mines, barrières, cibles de sabotage, murs fragiles, invités, passants et voitures (au début de leur trajet), Sabre, convertibles, avion ennemi, pick-ups armés, zone d'extraction, ateliers du didacticiel, et les modèles des gardes, opérateurs et VIP.
- Les cartes UFO:AI (Entraînement A et B, Gare du désert) sont construites en aperçu dans l'éditeur, sans placer les unités ni les ennemis.
- Nouveau greffon `addons/mission_editor` (activé) : il pose les textures externes sur la scène de mission ouverte et les retire le temps de chaque enregistrement (point 7.10 a d'`IMPROVEMENTS.md`).
- Rien de ce qui s'affiche dans l'éditeur n'est enregistré : les scripts ne modifient dans l'éditeur aucune propriété enregistrée (les couches de collision des cibles, invités et murs fragiles ne sont plus réglées que dans le jeu).
- Outils de vérification `tools/editor_check` : `run.sh` ouvre et photographie des scènes dans l'éditeur, dans une copie du projet ; `check_all.sh` les enregistre aussi et compare chaque scène enregistrée à l'originale, propriété par propriété.
- Vérifié : les 23 missions s'ouvrent dans l'éditeur sans erreur de script, avec décors, unités et textures ; enregistrées depuis l'éditeur, elles sont identiques aux originales. La suite GUT n'a pas été lancée.

## Éditeur de mission, étape 3 : base du greffon

- Dock « Mission » (panneau de droite) quand une mission est ouverte : titre, réglages de la carte (nuit ou jour avec son éclairage, tenue de rigueur), grille, palette du décor.
- Pose au clic dans la vue 3D : bâtiment, mur de 6 m, tracé de mur, muret, caisse, haie, lampadaire, échelle, route, trottoir, piste. Grille de 0,5 m, rotation par pas de 15° (R / Maj+R), arrêt par clic droit ou Échap ; repère du point visé, du cap et de la longueur du tracé dans la vue. Poses et réglages s'annulent (Ctrl+Z).
- Raccourcis du greffon dans les raccourcis de l'éditeur (« mission_editor »).
- Cartes générées : le dock nomme le générateur. Les générateurs (`tools/mapkit.py`, `write_scene`) écrivent leur nom et une empreinte dans la scène, et refusent d'écraser une carte modifiée depuis ou sans empreinte (`MAPKIT_FORCE=1` pour forcer). Les 17 cartes générées sont estampillées (seules les deux lignes de métadonnées changent) ; le didacticiel, retouché à la main, n'est plus écrasé par `gen_tutorial.py`.
- Vérifié dans l'éditeur (`tools/editor_check/step3.gd`, sur le Terrain d'essai et l'Oued sec) : poses sous le bon parent, au bon cap, enregistrées sans les nœuds d'aperçu ; nuit et tenue annulées puis rétablies ; dock et avertissement affichés. La suite GUT n'a pas été lancée.

## Éditeur de mission, étape 4 : unités, trajets et mission

- Palette complétée : opérateur (nom et numéro suivants), VIP, garde posté, garde en ronde et pick-up armé (avec leur chemin sous `PatrolPaths`), invité, passant, boucle de voitures, porteur des documents, groupe électrogène, dépôt de carburant, zone d'extraction, convertible d'extraction, Sabre.
- Repères dans la vue 3D (`addons/mission_editor/gizmos.gd`) : cône de vue des gardes (zones proche et lointaine, réduite la nuit), trajets des passants et des voitures avec une poignée par point (aimantée à la grille, annulable), portée du klaxon et du moteur du Sabre.
- Dock : section « Informations » (objectifs et leur cible sur la carte, ⚠ si elle manque, clic pour la sélectionner ; ouverture de `mission.tres` dans l'inspecteur, création pour une nouvelle mission, enregistrement avec la scène) ; section « Trajet » pour le passant ou la voiture sélectionné (ajouter, retirer un point).
- Passants et voitures : aperçu replacé au début du trajet quand on en déplace les points (`place_preview`).
- Vérifié dans l'éditeur (`tools/editor_check/step4.gd`, Terrain d'essai) : poses, trajets, poignée, annulations, cibles des objectifs, repères ; la carte enregistrée se joue (ronde, voiture, passant et pick-up en route, porteur des documents, Delta dans l'équipe). La suite GUT n'a pas été lancée.

## Éditeur de mission, étape 5 : vérification, essai, nouvelle mission

- Bouton « Vérifier » (`addons/mission_editor/checker.gd`) : équipe (au moins un opérateur, six au plus), informations de la mission, cible de chaque objectif, trajets des rondes et des pick-ups, plus de 40 gardes, et chemins à pied depuis le premier opérateur vers chaque cible et vers l'extraction (navigation calculée dans l'éditeur). Chaque problème se clique pour sélectionner le nœud en cause.
- Bouton « Essayer » : enregistre la scène et la lance seule ; objectifs, équipe et équipement comme depuis le choix des missions.
- « Nouvelle mission » : nom de dossier, puis scène créée à partir du gabarit (`template.tscn`, écrit par `tools/gen_mission_template.py` : terrain d'herbe de 80 m, trois opérateurs, extraction) et son `mission.tres`, ouverte aussitôt et visible dans le choix des missions.
- Première version de l'éditeur de mission terminée (étapes 1 à 5 de `MISSION_EDITOR.md`).
- Vérifié dans l'éditeur (`tools/editor_check/step5.gd`) : rapport sans problème sur le Terrain d'essai, erreurs volontaires détectées, avertissements justes sur Kasbah (extraction sur le toit, officier à l'étage) et Réception ; nouvelle mission créée, vérifiée, essayée, puis jouée (ronde, porteur des documents, objectifs, titre au catalogue). Les 23 missions de série, ouvertes et enregistrées avec le greffon complet, restent identiques. La suite GUT n'a pas été lancée.

## Éditeur de mission : palette complète (8.1 a)

- Nouveaux éléments dans la palette : immeuble à étages, mine, engin improvisé, barrière (en travers de la route, un muret de chaque côté, comme `MapBuilder.barrier`), avion ennemi (deux clics : son chemin sous `PatrolPaths`), renforts (dirigés vers le dépôt de la carte, sinon la première cible de sabotage), aire de poser.
- L'avion ennemi s'affiche dans l'éditeur au début de son trajet, à son altitude.
- « Vérifier » signale des renforts sans cible valable.
- Vérifié dans l'éditeur (`tools/editor_check/step81a.gd`, Convoi de nuit) puis en jeu : mines actives, barrière, immeuble construit, avion en vol à 25 m, renforts reliés au dépôt. La suite GUT n'a pas été lancée.

## Éditeur de mission : pose sur les toits et les étages (8.1 b)

- Les éléments se posent sur la surface visée : toit d'un bâtiment, étage ou toit d'un immeuble, dessus d'un mur, décor des cartes UFO:AI ; les murs sont traversés. Case « Sur les toits et les étages » dans le dock (cochée par défaut).
- Revêtements, bâtiments, immeubles, buissons, barrières, aire de poser et civils restent au sol ; le second point d'un tracé reste à la hauteur du premier.
- Vérifié dans l'éditeur (`tools/editor_check/step81b.gd`, Kasbah) : garde sur le toit d'une maison (3,4 m) et d'un immeuble (9,6 m), route et case décochée au sol, ronde tracée sur un toit ; en jeu, les gardes y tiennent et la ronde parcourt le toit. La suite GUT n'a pas été lancée.

## Éditeur de mission : chemins par échelles, portes, murets et fenêtres (8.2 a)

- « Vérifier » recrée dans sa navigation les passages que le jeu crée au lancement : échelles, portes (même verrouillées), murets, fenêtres, y compris ceux des bâtiments. Les extrémités viennent d'une fonction partagée avec le jeu (`link_ends()` dans `ladder.gd`, `door.gd`, `low_wall.gd`, `wall_window.gd`).
- Une cible est atteinte à 2 m du bord de son emprise au sol, et non plus à 4 m de son centre (convertible posé sur un toit).
- Fausses alertes levées : hôte de Réception, officier, extraction de Kasbah et de La Tour. Reste, à juste titre, le Sabre d'Héliportage, au-delà du ravin.
- Vérifié en jeu : les passages créés sont identiques avant et après (nombre et positions, Kasbah, Réception, La Tour). La suite GUT n'a pas été lancée.

## Éditeur de mission : carte de couverture des gardes (8.3 a)

- Case « Couverture des gardes » dans la section Carte du dock : le sol se colore par cases de 1 m selon ce que voient les gardes, en rouge la zone proche (vu même accroupi), en jaune la zone lointaine (vu debout), plus soutenu quand plusieurs gardes voient la case. Gardes postés à leur place, gardes en ronde sur tout leur chemin ; de nuit, zone lointaine réduite.
- Recalculée à chaque action (pose, déplacement, Nuit, annulation), jamais enregistrée dans la scène (`addons/mission_editor/coverage.gd`).
- Le dock suit aussi les annulations faites directement sur l'historique de la scène.
- Vérifié (`tools/editor_check/step83a.gd`, Kasbah, Réception, bac à sable) : pour chaque garde posté, cases identiques à celles calculées dans le jeu lancé ; de nuit, 2 483 cases vues à Kasbah tombent à 1 003 ; rien dans la scène enregistrée. La suite GUT n'a pas été lancée.

## Éditeur de mission : rondes tracées point par point (8.1 c)

- Garde en ronde, pick-up armé, avion ennemi et passant se tracent en un clic par point ; double-clic ou Entrée pour finir, Retour arrière pour retirer le dernier point, clic droit ou Échap pour abandonner le tracé (un second pour arrêter l'outil). La vue montre le tracé, le nombre de points et la longueur ; le dock guide chaque étape.
- Le garde est posé au premier point, tourné vers le second.
- Vérifié (`tools/editor_check/step81c.gd`, Terrain d'essai) : ronde de quatre points avec un point retiré, pick-up et passant de trois points, un point seul ne pose rien, abandon au clic droit, annulation. Scénarios précédents adaptés. La suite GUT n'a pas été lancée.

## Éditeur de mission : rondes dessinées (8.1 d)

- Les rondes des gardes, pick-ups armés et avions ennemis sont dessinées dans la vue 3D en vert, la couleur du greffon : bande au sol, chevrons dans le sens de marche, retour au premier point plus pâle, pointillé de l'unité à son premier point. Le dessin suit en direct les retouches faites avec les outils de chemin de Godot.
- Carte de couverture : le retour du dernier point au premier est compté (le garde boucle).
- Vérifié par capture dans l'éditeur (`tools/editor_check/step81c.gd`, Terrain d'essai) : ronde tracée, chemin retouché, garde écarté de son chemin. La suite GUT n'a pas été lancée.

## Éditeur de mission : contrôles de placement (8.2 b)

- « Vérifier » signale aussi : opérateur vu par un garde dès le départ ; unité dans un obstacle ou sur une autre ; caisse ou cible de sabotage qui en chevauche une autre ou un mur ; élément ou point de ronde hors du terrain ou à plus de 10 m des limites de la caméra ; point de ronde hors de la zone praticable ou inaccessible. Un clic sur l'avertissement sélectionne les nœuds en cause.
- Sur les cartes UFO:AI, l'équipe (placée au lancement) n'est pas contrôlée.
- Vérifié (`tools/editor_check/step82b.gd`, Terrain d'essai) : chaque faute posée est signalée, et seulement elle ; sur les 24 cartes, seul un vrai défaut apparaît (Héliportage : `BarrierGuard2` posé dans le muret de la barrière). La suite GUT n'a pas été lancée.

## Héliportage : garde de la barrière hors du muret

- `BarrierGuard2` était posé dans le muret nord-est de la barrière (signalé par les contrôles de placement de l'éditeur) : décalé de 1,2 m vers la piste, en (16,4 ; -15,3), même cap (`tools/gen_airlift.py`, carte régénérée).
- Vérifié : « Vérifier » ne signale plus que le Sabre, au-delà du ravin. La suite GUT n'a pas été lancée.

## Éditeur de mission : terrain choisi à la création (8.1 e)

- Sous « Nouvelle mission », le dock propose la largeur et la profondeur du terrain (40 à 200 m), le sol (herbe, désert, sable, terre, roche, ville) et la nuit. L'équipe, l'extraction, la caméra et ses limites suivent la taille du terrain.
- Vérifié (`tools/editor_check/step81e.gd`) : réglages par défaut, scène identique à la précédente ; mission de 120 × 60 m sur sable, de nuit : sol, couleurs, éclairage, positions et limites justes, « Vérifier » sans problème. La suite GUT n'a pas été lancée.

## Éditeur de mission : limites de la caméra (8.1 f)

- Les limites de déplacement de la caméra (`CameraRig.bounds`) sont dessinées au sol en cadre bleu clair. `CameraRig` sélectionné, une poignée au milieu de chaque bord les règle : aimantée à la grille, gardée sur le terrain, collée à son bord à moins de 1 m, 10 m de côté au moins.
- Bouton « Caler les limites de la caméra sur le terrain » (section Carte) : cadre à 2 m des bords du terrain.
- Vérifié (`tools/editor_check/step81f.gd`, Terrain d'essai) : chaque bord tiré, annulations, geste abandonné, calage et son annulation, limites enregistrées dans la scène. La suite GUT n'a pas été lancée.

## Éditeur de mission : vérification à chaque enregistrement (8.2 c)

- « Vérifier » tourne seule après chaque enregistrement de la mission (case « Vérifier à chaque enregistrement », cochée par défaut). Son résumé (erreurs, avertissements, origine et heure) s'affiche sous le titre du dock ; un clic montre le rapport. Un enregistrement pendant une vérification en relance une à la fin.
- Vérifié (`tools/editor_check/step82c.gd`, Terrain d'essai) : résumé après Ctrl+S, faute signalée à l'enregistrement, seconde vérification en attente puis lancée, case décochée sans effet, résumé masqué à l'ouverture d'une autre scène. La suite GUT n'a pas été lancée.

## Éditeur de mission : chemins par une corde de grappin (8.2 d)

- « Vérifier » cherche, pour une cible qu'aucun chemin n'atteint, une corde de grappin lancée depuis la zone atteinte par l'équipe, avec le calcul du jeu (`GrapnelRope.plan`, qui accepte désormais une carte de navigation). Trouvée, la ligne (✓) dit d'où la lancer et rappelle d'emporter un grappin ; sinon l'avertissement précise « même avec une corde de grappin ».
- Vérifié (`tools/editor_check/step82d.gd`, Terrain d'essai) : extraction sur un toit de 3,2 m sans échelle, atteinte par corde ; cible sur un toit de 10,2 m, signalée. En jeu, Alpha, avec un grappin, monte sur ce toit par la corde. Sur les 23 cartes de série, rien de nouveau, moins d'une seconde par carte. La suite GUT n'a pas été lancée.

## Éditeur de mission : rondes et trajets animés (8.3 b)

- Section « Animation » du dock : ▶ Lecture, barre de temps de 3 minutes, vitesse × 1 à × 8, ⏮. Gardes en ronde (avec leur cône de vue), pick-ups armés, avions ennemis (et leur cercle de détection), passants et voitures avancent dans la vue 3D comme en jeu ; silhouettes jamais enregistrées, refaites à chaque modification.
- Comparé au jeu lancé à 5, 10, 20 et 40 s (Réception, Blackout, Convoi) : 50 unités sur 52 à moins de 2 m ; restent une voiture retenue derrière une autre et le pick-up, qui ralentit dans les virages.
- Correction : une vérification en cours (lancée par l'enregistrement) n'échoue plus quand on ouvre une autre scène ; elle s'arrête.
- Vérifié (`tools/editor_check/step83b.gd`) : lecture, barre de temps, modification, enregistrement sans silhouettes, retour au début. La suite GUT n'a pas été lancée.

## Éditeur de mission : vue du jeu (8.3 c)

- Bouton « Vue du jeu » (section Carte) : fenêtre qui montre la carte sous l'angle, l'orientation et le zoom de départ de la caméra du jeu, centrée sur `CameraRig`. Glisser pour la déplacer (dans les limites de la caméra), molette ou − / + pour zoomer (dans les bornes du jeu), ⟲ / ⟳ pour tourner de 45°, « Départ » pour revenir. La fenêtre suit la scène ouverte.
- Vérifié (`tools/editor_check/step83c.gd`, Kasbah) : caméra à la même position et de la même taille qu'au lancement du jeu, même cadrage ; zoom borné, déplacement gardé dans les limites, retour au départ, changement de scène. La suite GUT n'a pas été lancée.

## Éditeur de mission : événements et zones de déclenchement (8.4 d)

- Jeu : zone de déclenchement (`TriggerZone`, invisible) : le premier opérateur qui y entre déclenche l'événement qu'elle désigne, une seule fois (sauvegarde rapide comprise). Les renforts (`Reinforcements`) se lancent par leur objectif, par une zone, ou les deux ; sans cible, ils foncent vers la zone qui les a appelés ; `announce` décoché, ils arrivent sans compte à rebours ni alerte ; `count` à 0 : un pick-up seul.
- Palette, nouvelle catégorie « Événements » : Renforts, Pick-up qui arrive, Zone de déclenchement (deux clics, reliée à l'événement sélectionné ou choisi dans le dock).
- Section « Événements » du dock : une fiche par événement (déclenchement, objectif déclencheur, délai, soldats, pick-up, annonce), « Tracer une zone ». Repères dans la vue : zones à poignées de coin, liens vers leur événement, point et places d'arrivée, trait vers la cible.
- Vérification : événement que rien ne déclenche, objectif déclencheur absent de la mission, zone sans événement, zone sans chemin depuis l'équipe, arrivants hors du terrain.
- Vérifié (`tools/editor_check/step84d.gd`, puis en jeu sur la carte enregistrée) : la zone lance le pick-up une seule fois, sans annonce ; l'autre lance les renforts annoncés (« Renforts dans 0:15 ») ; tous arrivent et foncent vers leur zone. La suite GUT n'a pas été lancée.

## Éditeur de mission : carte UFO:AI comme fond (8.6 b)

- « Nouvelle mission » propose un fond : terrain plat, ou l'une des cartes UFO:AI entières du dossier des cartes. La carte remplace le terrain plat ; une fois construite, l'équipe se place sur ses départs, l'extraction sur le départ d'alien le plus éloigné, la caméra et ses limites sur la carte ; avec « Gardes », un garde posté sur chaque départ d'alien à plus de 15 m de l'équipe. On y ajoute ensuite ses éléments comme sur une autre carte.
- Jeu : `UfoMapLevel` donne les départs de la carte (`player_starts`, `alien_starts`), aussi dans l'éditeur ; sans `units_parent` ni `enemies_parent`, la mission garde ses propres unités (c'était déjà le cas).
- Vérification : sur une carte de fond, l'équipe est contrôlée comme ailleurs (elle n'est sautée que si la carte la place au lancement) ; le terrain des contrôles et du calage de la caméra est l'emprise de la carte.
- Vérifié (`tools/editor_check/step86b.gd`, carte « office ») : mission créée en 7 s, 3 opérateurs, extraction, 16 gardes ; en jeu : 17 ennemis (les gardes posés et une ronde, pas de sentinelles ajoutées), équipe à sa place, Alpha suit la navigation jusqu'à son but. La suite GUT n'a pas été lancée.

## Éditeur de mission : relief et bâtiments dessinés (8.6 a)

- Jeu : plateau (`Terrace`) aux flancs à pic et à rampes, dont le dessus est un sol où l'on marche et les flancs un obstacle ; bâtiment dessiné (`DrawnBuilding`) fait de pièces rectangulaires par étage, aux murs partagés, avec portes (celles de l'immeuble), fenêtres et volées d'escalier ; il hérite de l'immeuble sa coupe par étage et le niveau de vue.
- Palette, catégorie « Relief et plans » : Plateau, Pièce, Porte, Fenêtre, Escalier. Section « Relief et bâtiments dessinés » du dock : étage où poser, contenu du bâtiment sélectionné, retrait du dernier élément. Chaque geste s'annule ; un plateau ou un bâtiment se reconstruit dès qu'un réglage change.
- Vérification : bâtiment sans pièce, ouverture loin des murs, escalier hors des pièces de son étage.
- Vérifié (`tools/editor_check/step86a.gd`, puis en jeu) : extractions sur le plateau, dans la seconde pièce et à l'étage toutes atteintes, dans la vérification comme en jeu (rampe, porte intérieure, escalier) ; coupe au rez-de-chaussée puis à l'étage. La suite GUT n'a pas été lancée.

## Cartes de série reprises dans l'éditeur (8.5 b)

- Les 17 cartes générées (Base aérienne, Pont aérien, Embuscade, Feux éteints, Convoi de nuit, Ligne de front, Héliportage, Nid de frelons, Kasbah, Escorte motorisée, Nuit sans lune, Patrouille Sabre, Réception, Col silencieux, Enlèvement, La Tour, Oued sec) sont désormais des scènes enregistrées par l'éditeur Godot, sans métadonnées de génération : elles se modifient dans l'éditeur de mission, sans avertissement du dock.
- Leurs générateurs `tools/gen_*.py` et celui du didacticiel sont retirés du dépôt ; restent `tools/mapkit.py` et `tools/gen_mission_template.py` (gabarit des nouvelles missions).
- Vérifié carte par carte (`tools/editor_check/check_all.sh` puis `compare.gd`) : chaque scène reprise est identique à la scène générée, nœud par nœud et propriété par propriété, aux deux métadonnées de génération près. La suite GUT n'a pas été lancée.

## Éditeur de mission : objectifs dans le dock (8.4 c)

- Section « Informations » : chaque objectif se modifie sur place, avec son identifiant (liste du jeu), son texte, ↑ / ↓ pour l'ordre du journal et ✕ pour le retirer ; « + Ajouter un objectif… » en ajoute un, avec un texte proposé. L'état des cibles (✓, ⚠, •) reste affiché à côté. Chaque changement s'annule par Ctrl+Z ; `mission.tres` est enregistré avec la scène.
- Vérifié (`tools/editor_check/step84c.gd`, Kasbah) : texte, identifiant, ajout, ordre, retrait, annulation et rétablissement, enregistrement, puis objectifs relus dans le catalogue du jeu dans le nouvel ordre. La suite GUT n'a pas été lancée.

## Ouïe des ennemis (2.1)

- `HearingComponent` sur chaque ennemi : il entend tous les bruits du jeu dans leur rayon, réduit de moitié à travers un mur. Cris, appels à l'aide, coups de feu (y compris ceux des opérateurs, selon le silencieux) et explosions donnent l'alerte : il court à la source.
- Pas de course, coups, couteau raté qui tombe, réception d'un saut, caisse poussée, équipement lourd, fumigène et appâts le rendent méfiant : il va voir (activité `Investigate`), regarde autour de lui, puis reprend sa ronde. Un bruit faible le fait seulement se tourner.
- Nouveau bruit : les pas d'un opérateur qui court debout (2,5 m) ; la marche reste silencieuse. La réception d'un saut (4 m) est désormais entendue (point 7.8 a).
- `Enemy.startle` est retiré : le couteau raté et les ennemis épargnés par une explosion réagissent à leur bruit.
- Vérifié en jeu sur le bac à sable (pas dans le dos, coup faible, caillou, tir derrière le bunker et à découvert, explosion, couteau tombé, cri, fumigène trop loin, sauvegarde rapide pendant une enquête). La suite GUT n'a pas été lancée.

## Fouille et retour des ennemis (2.4)

- Cible perdue : l'ennemi fouille les environs du dernier point connu (trois points, regard autour de chacun), méfiant, puis rentre au point de sa ronde le plus proche, ou à son poste et à son cap pour un garde sans ronde. Un garde fixe fouille du regard.
- Après une fouille, il reste plus vigilant pendant 90 s (jauge de détection 1,5 fois plus rapide).
- Un bruit entendu en pleine fouille la déplace ; une enquête sur un bruit se termine aussi par le retour au poste.
- Fouille, retour et vigilance sont gardés par la sauvegarde rapide.
- Vérifié en jeu sur le bac à sable : alerte sans cible, fouille, reprise de la ronde ; garde sans ronde revenu à son poste et à son cap ; caillou ; bruit en pleine fouille ; sauvegarde pendant une fouille ; alerte en 1,2 s au lieu de 1,8 s quand il est vigilant. La suite GUT n'a pas été lancée.

## Regard des ennemis en patrouille (2.7)

- Au calme, les ennemis jettent des coups d'œil sur le côté au hasard (25 à 55°), balaient du regard pendant leurs pauses (±60°) et font des haltes imprévues en route. Le cône de vision et la tête suivent le regard.
- Plus vigilants après une fouille : coups d'œil plus fréquents et plus larges.
- Vérifié en jeu sur le bac à sable : 6 coups d'œil et 2 haltes en 60 s de ronde ; un opérateur à 50° sur le côté n'est vu que pendant un coup d'œil ; en alerte, le regard revient dans l'axe. La suite GUT n'a pas été lancée.

## Ravitaillement à ramasser (2.10)

- Nouvel objet `SupplyPickup` : chargeurs, grenades, fumigènes ou trousse de soins, avec son modèle et un repère au sol de sa couleur. Un opérateur à pied qui passe dessus prend ce qui lui manque (dans la limite de sa dotation de départ, au moins 2 grenades, 2 fumigènes et 1 trousse) ; le reste du lot demeure pour un autre. Texte flottant au ramassage.
- Un ennemi armé abattu laisse un chargeur à côté de son corps.
- Éditeur de mission : catégorie « Ravitaillement » dans la palette (parent `Pickups`).
- Sauvegarde rapide : quantité restante des lots de la carte et chargeur de chaque ennemi.
- Vérifié en jeu sur le bac à sable (opérateur à sec, grenades partagées entre deux opérateurs, opérateur déjà pourvu, trousse ramassée puis utilisée, chargeur d'un ennemi abattu, rien pour un mannequin sans arme, sauvegarde rapide) et par un rendu des quatre modèles. La suite GUT n'a pas été lancée.

## Couverture (2.12)

- Derrière une caisse, un muret ou à l'angle d'un mur, une cible est plus dure à toucher : la chance de toucher dépend de la part du corps visible depuis l'arme (`Cover`), et une balle manquée finit souvent dans l'abri.
- S'applique aux tirs des ennemis, des opérateurs et des pick-up armés.
- Vérifié en jeu sur le bac à sable, 200 tirs par cas à 8-9 m : 56 % de touchés à découvert, 33 % debout derrière une caisse (moitié du corps visible), 40 % à l'angle d'un mur (deux tiers), aucun accroupi derrière la caisse ; balles manquées arrêtées par la caisse ou le mur. La suite GUT n'a pas été lancée.

## Occlusion des cartes faites main (7.5)

- Un mur, un bâtiment ou un décor solide qui cache un opérateur à la caméra s'estompe en fondu (25 % d'opacité), puis revient quand plus personne n'est derrière. Les clics le traversent tant qu'il est estompé.
- Le fondu se combine avec l'effacement des toits et la coupe des immeubles.
- Les cartes UFO:AI gardent leur propre découpe.
- Vérifié en jeu sur le bac à sable par des rendus (Alpha derrière le bunker, puis dans un bâtiment). La suite GUT n'a pas été lancée.

## Hasard rejouable (1.2)

- `GameRng` : chaque unité a son propre générateur, dont la graine dérive de la graine de la mission. Parade, esquive, précision des tirs et du lancer, couverture, véhicules, regard et fouille des ennemis l'utilisent ; les effets visuels gardent le hasard global.
- La graine de la mission est affichée dans la console au lancement ; `-- --seed=N` la rejoue. La sauvegarde rapide garde l'état des générateurs.
- Les tests imposent la graine 1234 (`GameRng.forced_seed`).
- Vérifié en jeu : 40 tirs d'un ennemi identiques avec la même graine, différents avec une autre, et identiques après une sauvegarde rapide au milieu. Tests de parade, désarmement, équipement, tirs, otage, prises, lancer, tir libre et fusil à pompe au vert ; suite complète non relancée.

## Page « Configuration »

- Menu de démarrage : bouton « Configuration », qui ouvre la page du même nom. Pour l'instant, une option : son activé ou coupé (enregistrée, appliquée aussitôt ; les volumes des options sont gardés).
- Vérifié en jeu (rendu du menu et de la page ; son coupé puis rétabli ; Échap). Tests du menu au vert.

## Page « Configuration » : volume

- Son activé, une barre règle le volume général (0 à 100 %, enregistré ; c'est le même réglage que « Volume général » des options). Son coupé, la barre est masquée.
- Vérifié en jeu (rendu de la page, barre masquée son coupé).

## IA ennemie en machine à états (1.3)

- `enemy.gd` (1 640 lignes) est découpé : un état par comportement dans `scripts/enemies/behaviors/` (`EnemyPatrol`, `EnemyWatch`, `EnemyInvestigate`, `EnemySearch`, `EnemyReturn`, `EnemyChase`, `EnemyStunned`, `EnemyGrabbed`, `EnemyDisarmed`), et trois composants : tir (`EnemyGunner`), corps à corps (`EnemyBrawler`), regard (`EnemyGaze`). `enemy.gd` garde la perception, les transitions, les corps et la sauvegarde.
- Comportement inchangé. Vérifié en jeu, ancien et nouveau code avec la même graine : corps à corps, poussée, saisie et cris, réveil, fouille, sauvegarde rapide et rechargement, désarmement donnent les mêmes résultats ; ouïe, fouille et retour, regard et couverture se comportent comme avant. Seul changement : un ennemi assommé ou saisi n'affiche plus d'activité périmée.
- Tests mis à jour pour les nouveaux noms (`stunned_behavior.left`, `brawler.cooldown`, `patrol_behavior.pause_left`, `EnemyBrawler.FLANK_ANGLE`, `EnemyGrabbed.HELP_DELAY`). Suite GUT non lancée.


## Ctrl + chiffre : sélection et centrage

- Ctrl + chiffre (rangée du haut) sélectionne l'opérateur et centre la caméra sur lui (action `select_focus` de l'InputMap, Ctrl par défaut). Le chiffre seul ne fait que sélectionner, comme avant.
- Aide en jeu et README mis à jour. Vérifié en jeu.

## Date, heure et durée de l'opération

- En haut à droite, avant l'alerte : « Opération du 22/11/2026 à 14:32 » (lancement de la mission, heure locale) et un chronomètre de la durée (temps de jeu, arrêté pendant les pauses).
- L'écran de fin rappelle la date et la durée de l'opération. La sauvegarde rapide les garde.
- Vérifié en jeu (rendus du HUD et de l'écran de fin ; chronomètre arrêté en pause, rendu au rechargement).

## Date et heure fictives des missions

- `MissionInfo` : champs `date` (« JJ/MM/AAAA ») et `time` (« HH:MM ») de l'opération, réglables dans l'inspecteur depuis l'éditeur de mission (« Titre, description, camouflage, date : inspecteur »). Affichés en jeu (en haut à droite, écran de fin) et dans la préparation de la mission ; vides ou invalides, ce sont la date et l'heure du lancement.
- Les quatre missions de nuit ont une heure nocturne : Feux éteints 02:30, Nuit sans lune 01:45, Convoi de nuit 03:10, Col silencieux 04:20 (date : celle du lancement).
- Vérifié en jeu (Nuit sans lune à 01:45, Terrain d'essai à l'heure du lancement, préparation de Feux éteints).

## Tir sur ordre : de sa place

- Clic droit sur un ennemi : l'opérateur tire de là où il est. Hors de portée ou derrière un obstacle, il ne s'approche plus : il garde l'ennemi en joue, affiche « Hors de portée » ou l'obstacle, et tire dès que la cible passe à portée. C'est au joueur de le rapprocher.
- Aide en jeu et README mis à jour ; tests du tir adaptés (l'opérateur est placé à portée).
- Vérifié en jeu : immobile hors de portée, tir dès que la cible est à portée ; le stand de tir du didacticiel reste à portée (13 m pour 16 m).

## « Kasbah » devient « Centre de commandement »

- La carte s'appelle désormais « Centre de commandement » (titre du menu, de la préparation et du HUD ; nœud racine de la scène). Le dossier devient `scenes/levels/command_center/` (scène `command_center.tscn`).


## Carte polaire : « Station polaire »

- Nouvelle mission « Station polaire » (`scenes/levels/polar_station/`), de jour, 110 × 96 m, sur sol enneigé : une station de recherche aux bâtiments rouges dans une enceinte (portail au sud, brèche à l'est), un groupe électrogène à saboter (il éteint les lampadaires), une crête de glace à l'ouest, un lac gelé à l'est, des congères, des sapins. Huit gardes : deux au portail, une ronde dehors, une dedans, un guetteur sur la crête, un au groupe électrogène, un devant le dortoir, un autour du lac. Camouflage conseillé : neige.
- Lumière froide et brume légère, chute de neige continue.
- `SnowPine` : sapin enneigé procédural ; le tronc arrête la vue et les balles.
- `Snowfall` : particules de neige qui suivent la caméra.
- Éditeur de mission : sol « Neige » pour une nouvelle mission ; « Sapin enneigé » et « Chute de neige » dans la palette (Décor).

## Carte urbaine sous la pluie : « Quartier sous la pluie »

- Nouvelle mission « Quartier sous la pluie » (`scenes/levels/rainy_district/`), en fin de journée, 120 × 124 m : quatre rues avec trottoirs et passages piétons, huit immeubles de deux à six niveaux (escaliers, toits-terrasses), des boutiques, voitures et passants, des flaques, des lampadaires allumés.
- Objectif : prendre les documents de l'officier, au 4e étage du siège, et les rapporter à bord du convertible d'extraction, sur la place nord-est. Quatorze gardes : dans les rues, à chaque niveau du siège, sur les toits.
- Ciel bas, lumière grise, brume, sol mouillé (brillant).
- `Rainfall` : pluie en traits fins qui suit la caméra, avec le bruit de l'averse (boucle synthétisée, bus SFX).
- `WeatherParticles` : base commune de la neige (`Snowfall`) et de la pluie.
- Éditeur de mission : « Pluie » dans la palette (Décor). Les deux nouvelles cartes s'ouvrent et s'enregistrent dans l'éditeur sans changement.

## Ligoter un ennemi assommé (2.3)

- Menu de corps à corps (clic du milieu) : « Ligoter », sur un ennemi assommé. L'opérateur s'en approche, s'accroupit 3 s et lui lie poignets et chevilles : il ne se réveille plus de la mission (marque « ligoté » au-dessus de lui). Un nouvel ordre ou un corps emporté interrompt le geste.
- On peut toujours le porter, le cacher ou l'achever. L'état est gardé par la sauvegarde rapide.

## Chargeurs et rechargement des ennemis (2.11)

- Les ennemis armés tirent par chargeurs (`EnemyStats.magazine_size`, 10 cartouches) : chargeur vide, ils rechargent `reload_time` (2,6 s) sans tirer, avec le geste et le bruit du rechargement, et la marque « recharge » au-dessus d'eux en alerte. Une fenêtre pour se mettre à couvert ou foncer.
- Au calme, un garde complète de lui-même un chargeur entamé. Assommé ou saisi, il perd le rechargement en cours. Chargeur et rechargement sont gardés par la sauvegarde rapide.
- La réserve (`ammo`, 30 cartouches) reste comptée comme avant : à sec, il charge au corps à corps.

## Balles perdues et impacts (2.13)

- Une balle manquée (opérateur ou ennemi) file jusqu'au premier obstacle, ou jusqu'à la première unité sur sa trajectoire : un ennemi derrière la cible, ou un opérateur (tir ami), encaisse les dégâts.
- Chaque impact sur un obstacle se voit et s'entend : étincelles et tintement sur le métal (voitures, convertible, Sabre, technical), échardes et choc sourd sur le bois (caisses, portes), poussière et claquement sur les murs et le sol. Une trace reste à l'endroit touché (trou sombre, éraflure claire sur le métal et les vitres), accrochée à l'objet : elle suit une voiture qui roule. Les 150 plus récentes sont gardées.
- Le bruit d'impact (7 m) intrigue les gardes proches, qui viennent voir : même un tir au silencieux trahit l'endroit où la balle a frappé.
- Valable pour le tir libre (mur, caisse, voiture, convertible…), les balles manquées et la mitrailleuse de bord.

## Météo dans l'éditeur de mission (8.6)

- La neige et la pluie tombent aussi dans la vue 3D de l'éditeur, autour de ce que regarde sa caméra, sans le bruit de la pluie ; nombre de particules et vent se règlent dans l'inspecteur, avec un aperçu immédiat.
- Case « Météo (neige, pluie) » dans la section Carte du dock pour les masquer.
- `WeatherParticles` devient un `Node3D` dont les particules sont un enfant interne, jamais enregistré, placé hors de son repère : la scène reste identique après enregistrement (vérifié par `tools/editor_check/check_all.sh`).

## Charge à retardement (2.14 b)

- Maj + K : l'opérateur pose une charge qui saute d'elle-même 10 s après avoir été armée. Compte à rebours au-dessus de la charge, voyant qui clignote de plus en plus vite, bips des trois dernières secondes. L la fait sauter plus tôt, comme une charge ordinaire.
- Action `action_variant` (Maj, par position physique : variante d'une action) dans l'InputMap ; l'aide en jeu affiche les combinaisons (« Maj + K »).

## Grenade assourdissante (2.14 c)

- Nouvel équipement « Grenades assourdissantes » (3 au plus, 0,4 kg), dans l'écran Opérateurs. Maj + N (ou le bouton « Assourdissante ») puis clic au sol : l'opérateur la lance à 12 m au plus.
- Éclair et détonation : les ennemis debout à moins de 8 m qui ont la détonation en vue directe (les murs protègent) sont sonnés 7 s au plus près, 3 s au bord. Sonné (`EnemyDazed`, marque « sonné ») : aveugle, il ne tire pas, ne se défend pas (désarmer, assommer, saisir passent de face), bras devant le visage ; remis, il est en alerte vers la détonation. La détonation donne l'alerte comme une explosion. Les opérateurs ne sont pas touchés.
- Ravitaillement à bord, sauvegarde rapide et portrait du HUD à jour. L'action Maj (`timed_fuse`) devient `action_variant` : variante d'une action (charge à retardement, grenade assourdissante).

## Fumée au vent (2.14 d)

- Les nuages de fumigène dérivent avec le vent de la carte (`LevelRoot.wind`, réglable dans l'inspecteur de la racine ; 0,5 m/s par défaut), d'autant plus qu'ils sont formés ; les bouffées sont poussées dans le même sens.
- Un opérateur qui tire à travers un nuage épais tire au jugé : sa précision tombe à 30 %.

## Météo en jeu : vue et ouïe des gardes (2.15 a, b)

- Sous la pluie, les gardes entendent les bruits discrets (pas, course, chutes, appâts, impacts…) à 60 % de leur portée, et voient à 80 % de leur zone lointaine. Sous la neige : 85 % et 75 %. Les coups de feu, explosions et cris portent toujours. Réglable par carte (`sight_factor`, `hearing_factor` des nœuds « Pluie » et « Chute de neige »).
- Les effets se cumulent avec la nuit. L'éditeur de mission en tient compte (cône des gardes, carte de couverture).

## Traces de pas dans la neige (2.15 c)

- Sur une carte enneigée (nœud « Chute de neige », `tracks`), un opérateur qui marche, court ou rampe dehors, au sol, laisse des empreintes (pied gauche, pied droit ; une trace large en rampant). La neige les recouvre en 2 min 30 ; elles pâlissent avec l'âge.
- Un garde au calme ou méfiant qui voit des empreintes de moins de 75 s va voir la plus récente, puis suit la piste vers les plus fraîches : marcher dans la neige devant une ronde trahit le passage de l'équipe.
- Sauvegarde rapide à jour (empreintes gardées).

## Unités mouillées ou enneigées (2.15 d)

- Sous la pluie, opérateurs, ennemis et VIP ont des tenues plus sombres et plus brillantes (trempées) ; sous la neige, des teintes un peu blanchies. Les unités qui arrivent en cours de mission (renforts) aussi. Le point 2.15 est terminé.

## Types d'ennemis : sentinelle, officier, chien (2.6)

- **Sentinelle** (`sweeping`) : au calme, elle balaie sans cesse du regard de gauche à droite, au lieu de simples coups d'œil.
- **Officier** (`kind` = officier) : bande rouge au casque. En alerte, il crie ses ordres : les gardes à moins de 20 m passent en alerte vers ce qu'il a repéré. Tant qu'il est debout, les gardes à moins de 12 m repèrent 25 % plus vite.
- **Chien** (`kind` = chien) : berger procédural qui trotte, se jette pour mordre, se couche assommé ou mort. Il flaire les opérateurs à 4,5 m tout autour de lui, même dans son dos ou à plat ventre ; en alerte, il aboie (les gardes à 20 m accourent), court (6,4 m/s) et mord. Fragile (45 PV), sans arme ; ni balayage, ni projection, ni bouclier humain, ni ligotage.
- Un garde qui voit un camarade se faire saisir (prise, bouclier humain) passe en alerte vers l'assaillant et crie.
- Nouvelle carte « Terrain d'essai : gardes » (`guard_yard`) : le terrain d'essai avec deux soldats qui se voient, une sentinelle, un officier et un chien. Le terrain d'essai d'origine, chargé par les tests, ne change pas.

## Caisses : corps cachés dessous, ennemis coincés (2.8 a, b)

- Une caisse poussée ou tirée passe par-dessus un ennemi assommé, au lieu de s'arrêter contre lui.
- Posée sur son bassin, elle le coince : il ne se réveille pas tant qu'elle y est (marque « coincé »).
- Si elle couvre le corps entier (bassin et tête), il échappe aux regards : les gardes ne le découvrent pas. Un corps derrière une caisse était déjà caché par elle, qui arrête la vue.

## Caisses qui tombent d'un rebord et écrasent (2.8 b, c)

- Une caisse poussée (ou soufflée par une explosion) au-delà d'un rebord, son centre dans le vide, tombe : l'opérateur la lâche.
- À l'arrivée : un fracas qui porte à 16 m. Un ennemi dessous est tué si elle tombe de 1,5 m ou plus, assommé sinon. Un opérateur dessous perd 60 PV.
- Une caisse posée sur une autre tombe quand celle du dessous est déplacée ou détruite.

## Faire pivoter une caisse (2.8 d)

- Maj + P fait pivoter d'un huitième de tour la caisse tenue : l'opérateur tourne autour avec elle, mains sur le même côté. Elle se pousse ensuite dans le nouvel axe (en diagonale). La rotation s'arrête contre un obstacle et frotte au sol comme une poussée.

## Caisses lourdes, à deux (2.8 e)

- Caisse lourde (`heavy`, cerclée de fer ; « Caisse lourde (à deux) » dans la palette de l'éditeur) : seul, un opérateur la tient mais ne la bouge pas (« Trop lourde : il faut être deux »).
- Un second opérateur peut la saisir par un autre côté libre. À deux, un ordre de déplacement donné à l'un ou à l'autre la fait glisser (plus lentement : 60 %), et Maj + P la fait pivoter ; le premier mène le mouvement, le second suit.

## Gardes qui remarquent une caisse déplacée (2.8 f)

- Une caisse déplacée de plus d'un mètre, ou tournée, n'est plus « à sa place » : un garde au calme ou méfiant qui la voit va voir. Les gardes la savent ensuite à sa nouvelle place (on ne la remarque qu'une fois). Ils remarquent le résultat, pas le geste : une caisse tenue n'attire pas encore leur attention. Le point 2.8 est terminé.

## Visage 3D dans les portraits du HUD (5.1)

- Chaque portrait du HUD de mission montre, à gauche, le visage 3D de l'opérateur dans sa tenue (casque, cagoule, jumelles), comme l'écran « Opérateurs ». Il rougit avec les blessures, devient gris à la mort, et n'est plus rendu une fois l'opérateur mort ou évacué.
- Code commun aux deux écrans : `FacePortrait.build`.

## Couleurs libres des vêtements (5.2 b)

- Écran « Opérateurs » : au bout de chaque palette (haut, pantalon, gilet, couvre-chef), un sélecteur de couleur libre. La couleur choisie s'y affiche quand elle n'est pas dans la palette ; une couleur libre pour le haut ou le pantalon retire le camouflage, comme une couleur de la palette. Les retouches successives au sélecteur ne font qu'une annulation.

## Camouflage par vêtement (5.2 c)

- Écran « Opérateurs », onglet Tenue : le camouflage choisi habille le haut (et le pantalon, s'il reste « comme le haut ») ; le pantalon, le gilet (et les pièces de toile qui en ont la couleur) et le couvre-chef ont chacun leur rangée de motifs : uni ou un camouflage. Une couleur unie choisie pour le pantalon ne retire plus que son propre motif.
- Profils, tenues enregistrées et « même tenue pour l'équipe » à jour (`pants_camo`, `vest_camo`, `headwear_camo`) ; les anciens profils gardent un pantalon assorti au haut.

## Traits du visage, coupes, cicatrices, peintures (5.2 a)

- Écran « Opérateurs », Identité : nez (droit, petit, large, aquilin), mâchoire (moyenne, fine, carrée), yeux (moyens, plissés, ronds, rapprochés), cicatrice (joue, sourcil, lèvre) et peinture de camouflage (bandes, ou visage couvert du motif woodland).
- Deux coupes de plus : afro et undercut (côtés rasés).
- La barbe, les lèvres et le nez épousent la mâchoire choisie. Une peinture de camouflage trahit un opérateur en tenue civile. Le point 5.2 est terminé.

## Hexapode : marcheur blindé, gatling et radar

- Nouveau véhicule `Hexapod` (dérivé du `Sabre` : embarquement, conduite par clic droit et points de passage, tourelle, leurre au ralenti, réparation, abri, sauvegarde) et son modèle procédural `HexapodModel` : caisse blindée sur six pattes articulées (hanche, cuisse à vérin, jambe, patin), cabine de pilotage vitrée à l'avant, gatling à six canons sur le toit de la cabine, radar tournant derrière elle, feux et bandes de signalisation.
- Marche réaliste : tripode alterné (avant et arrière d'un côté, milieu de l'autre), pieds plantés fixes au sol pendant que les trois autres se lèvent en arc et se reposent en anticipant le mouvement ; pattes en cinématique inverse (genoux au-dessus des hanches) ; pieds posés sur le relief (rayon vers le sol) ; la caisse suit les pieds (hauteur, tangage, roulis), rebondit à chaque foulée, se balance vers le tripode porteur et se penche en marche. Il pivote sur place dans les virages serrés ; à l'arrêt, les pieds restés en arrière se recalent. Chaque foulée sonne (nouveau son `stomp`) et s'entend à 14 m.
- Équipage enfermé dans la caisse : invisible et protégé (les balles qui le visent frappent le blindage) ; les gardes voient le marcheur lui-même, de plus loin qu'un homme. Blindage : une balle ne fait que 35 % de ses dégâts ; une patte touchée ralentit la marche ; moteur à l'arrière.
- Gatling : rafales de 18 coups, 42 m, canons qui tournent au tir, très bruyante. Radar : avec un équipage, un balayage toutes les 2 s signale les gardes debout à 40 m par un écho rouge au sol, visible à travers les murs.
- Menus adaptés (« Prendre les commandes », « Tourelle Gatling », ni plateau, ni ravitaillement, ni missile, ni roue libre) ; clic milieu sur la caisse : menu de bord de l'opérateur sélectionné à bord.
- Nouvelle carte « Vallée des marcheurs » (`walker_valley`) : l'hexapode au sud, un camp gardé au nord (sentinelle, officier, chien, rondes, pick-up armé). Hexapode dans la palette de l'éditeur de mission.

## Collisions des véhicules

- Le Sabre, l'hexapode et le pick-up armé ne traversent plus rien : avant chaque pas, leur emprise est essayée à sa future place contre les murs, bâtiments, immeubles, murets, caisses, poteaux de barrière, le convertible et les autres véhicules (`VehicleClearance`). Contre un obstacle, ils braquent ou glissent pour le longer (l'hexapode se décale franchement en crabe) ; sans issue pendant 2,5 s, le Sabre et l'hexapode s'arrêtent (« Passage bloqué »), le pick-up cherche un autre chemin.
- Chemins à la mesure des véhicules (`VehicleNavigation`) : chaque véhicule a sa carte de navigation, générée avec son rayon (1,3 m pour le Sabre et le pick-up, 2,2 m pour l'hexapode) et sans son propre corps, préparée au chargement et régénérée quand une caisse ou un véhicule change de place. Ils ne coupent plus les virages au ras des murs et ne s'engagent plus là où ils ne passent pas.
- La voiture civile s'arrête derrière un Sabre, un hexapode ou un pick-up armé dans sa voie, et l'attend (en klaxonnant), comme devant un piéton.
- L'hexapode a une collision à chaque pied : les autres véhicules ne passent pas entre ses pattes.

## Marche arrière de l'hexapode

- Un clic au sol derrière l'hexapode, à moins de 10 m de trajet : il y recule (1,3 m/s), en orientant son arrière vers le point. Plus loin, il pivote sur place ; s'il n'en a pas la place (coincé entre un véhicule et un bloc), il recule d'abord pour se dégager, puis pivote. À reculons, il s'arrête devant une unité derrière lui et ne force pas de barrière.

## Marche arrière du Sabre

- Un clic au sol derrière le Sabre, à moins de 12 m de trajet : il y recule (3 m/s, moins vite tous feux éteints ou pneu crevé), roues braquées à l'envers. Bloqué de face (mur, bloc, véhicule), il manœuvre : il recule 1,5 s en braquant vers son but, puis repart en avant ; quatre manœuvres au plus par trajet, puis « Passage bloqué ». À reculons, il s'arrête devant une unité derrière lui, ne force pas de barrière et ne recule pas en roue libre.

## Collisions des pattes de l'hexapode

- Chaque patte a sa collision, de la hanche au pied : les véhicules, les hommes et les balles l'arrêtent (une balle basse peut l'abîmer).
- En marche, l'emprise testée couvre toute l'envergure des pattes, pieds compris (5,5 × 4,6 m), et non plus la seule caisse ; ses chemins gardent 2,8 m des obstacles.
- Un pied ne se pose jamais dans un mur, un rocher, une caisse ou un véhicule : il raccourcit son pas, ou reste planté.
- Une unité devant lui est repérée sur toute la largeur des pattes (le Sabre garde sa largeur).

## Lance-grenades M320

- Nouvel équipement « Grenades de 40 mm (lance-grenades M320) », jusqu'à 4 obus (0,25 kg chacun, plus 1,5 kg pour le lance-grenades dès le premier obus).
- Touche ù (`action_launcher`) ou bouton « M320 », puis clic au sol : l'opérateur le plus proche qui a des obus s'approche à 35 m, épaule et tire. L'obus vole presque droit (26 m/s) et éclate à l'impact, au sol ou contre un obstacle (rayon 3,5 m). Refusé à moins de 6 m (« Trop près »).
- Tir possible à bord d'un véhicule ou en vol, comme le tir libre ; l'opérateur reprend son arme principale s'il tenait l'arme secondaire.
- Départ audible à 18 m (son « thump »), puis le bruit de l'explosion.
- Tube visible sous le garde-main de la carabine, du FAMAS, des SCAR et du HK417 ; ravitaillement, sauvegarde, portrait et aide en jeu à jour.

## Obus fumigènes et lacrymogènes (M320)

- Deux nouveaux équipements : « Obus fumigènes de 40 mm » et « Obus lacrymogènes de 40 mm » (3 au plus chacun, 0,25 kg), tirés au M320 jusqu'à 35 m.
- Maj + ; : obus fumigène, le nuage naît à l'impact. Maj + ù : obus lacrymogène.
- `GasCloud` : nuage jaunâtre qui ne cache rien ; les gardes dedans (chiens compris) sont sonnés tant qu'ils y restent et 2,5 s après, toussent (bruit qui intrigue à 9 m), puis passent en alerte. Les opérateurs, masqués, ne sont pas gênés.
- Correctif : une tache noire apparaissait au cœur des nuages (fumigène et gaz) pendant leurs premières secondes. Les bouffées s'éteignent désormais en rétrécissant, sans couleur par particule, et ne projettent plus d'ombre.

## HK45 silencieux à lampe

- Nouvelle arme secondaire « HK45 silencieux à lampe » : calibre .45 (36 de dégâts, 11 m), chargeur de 10, 1,3 kg.
- Maj + Y allume ou éteint sa lampe tactique (cône de lumière visible), qui n'éclaire que lorsque le HK45 est en main.
- La nuit, un garde à moins de 8 m, dans l'axe du faisceau et qui regarde vers la lampe, est ébloui 1,5 s (comme sonné), au plus une fois toutes les 8 s.
- En contrepartie, la nuit, un opérateur à lampe allumée se voit jusqu'à 30 m dans le champ de vision des gardes.

## Taser

- Nouvel équipement « Taser (cartouches) », 2 au plus (0,3 kg chacune).
- Maj + B ou bouton « Taser », puis clic sur un ennemi : l'opérateur le plus proche qui a une cartouche s'approche à 5 m avec une ligne de tir dégagée, vise 0,5 s et tire deux dards reliés par des fils.
- Touché (à coup sûr à moins de 2,5 m, 3 fois sur 4 au-delà), le garde s'effondre, inconscient 25 s, et peut être ligoté. Bruit faible (5 m), son de crépitement.

## Lunette thermique

- Nouvel accessoire « Lunette thermique (arme principale) », 0,7 kg, visible sur le dessus de l'arme (montée devant la lunette des armes qui en ont déjà une).
- Arme principale en main, l'opérateur vise à travers la fumée sans pénalité.
- Touche ² : jumelles (vue verte), puis vue thermique, puis rien (selon l'équipement de l'équipe). La vue thermique est en niveaux de gris : gardes, chiens et opérateurs ressortent en silhouettes blanches, la fumée et le gaz deviennent transparents, les cônes de vision gardent leur couleur.

## Une touche par famille d'objets

- N arme le dernier type de grenade à la main utilisé ; chaque appui suivant passe au type suivant que l'équipe possède encore (grenade, fumigène, assourdissante), en boucle. Sans autre type, l'appui désarme comme avant.
- ù fait de même pour les obus de 40 mm du M320 (explosif, fumigène, lacrymogène).
- Les touches « ; » (fumigène), Maj + N, Maj + ; et Maj + ù disparaissent. Les boutons du HUD, un par type, affichent la touche de leur famille ; l'aide, le README et l'écran des opérateurs sont à jour.

## Menus sur les touches de fonction

- Aide sur F1, journal des objectifs sur F2, minicarte sur F3 (au lieu de H, O et M). Les trois lettres, bien placées, sont gardées en réserve pour de prochaines actions de mission (voir `KEYBOARD_ACTION.md`).

## Équipement rare sur 7 à 0

- Trousse de soins sur 7, grappin sur 8, Taser sur 9 (nouvelle action `action_taser`, au lieu de Maj + B), bouclier sur 0. J, W et U sont libérées et gardées en réserve.
- 9 sans Taser dans la sélection : message « Pas de Taser » plutôt qu'une action armée inutile.
- Les boutons du HUD et l'aide de l'écran des opérateurs lisent leurs touches dans l'InputMap.

## Touches du clavier réglables

- Écran « Touches du clavier » dans les Options (menu pause) et la page Configuration (menu de démarrage) : une ligne par action, clic sur la touche puis appui sur la nouvelle. Une touche déjà prise par une autre action lui est échangée ; les touches fixes (flèches, modificateurs, Échap) sont refusées ; « Touches d'origine » revient au réglage du jeu. Les touches modifiées s'affichent en bleu.
- Enregistrées dans `user://settings.cfg` (section `keys`, par position physique) et appliquées à l'InputMap au lancement (`KeyBindings`).
- Les boutons du HUD et l'aide en jeu lisent toutes leurs touches dans l'InputMap et se mettent à jour aussitôt (fin du point 5.10).
- Noms de touches lisibles : « : », « ! », « ù » plutôt que « Colon », « Exclam » ; la rangée des chiffres garde son chiffre en AZERTY.

## Centre de commandement mobile et carte « Centre mobile 07 »

- Nouveau décor `CommandCenter`, construit en code d'après les images de `CommandoAsset/vehicles/commandcenter` : deux porteurs blindés 8 × 8 côte à côte et une remorque sur vérins, en deux versions (`deployed`).
  - **Replié** : module à section hexagonale perché au-dessus du plateau, gros caissons d'extrémité numérotés, tour de contrôle, antennes, panneaux solaires. Deux escaliers mènent au plateau, couvert par le module ; un troisième mène à la coursive du flanc, devant les portes éclairées.
  - **Déployé** : pont de 34 × 20 m sur vérins, garde-corps jaunes, jupes éclairées, cinq escaliers. Sur le pont, la salle des opérations (un `Tower` d'un étage : portes, fenêtres, escalier intérieur, coupe) et son toit-terrasse avec tourelle de défense rapprochée, tour de contrôle et pylône d'antennes ; conteneurs. On se glisse sous le pont (2,1 m) par les bouts et entre les jupes.
  - Chaque pièce est un corps à part : l'occlusion n'estompe que celle qui cache un opérateur (le pont au-dessus d'un opérateur caché dessous, par exemple).
- Nouvelle carte « Centre mobile 07 » (`mobile_command`, désert, de jour, 150 × 150 m) : le centre 07 déployé au nord, le centre 12 replié à l'est. Objectifs : détruire le groupe électrogène de la salle des opérations, puis celui du plateau du centre replié (Alpha porte deux charges), repartir par le convertible d'extraction. Quatorze gardes (pont, toit, salle, officier, chien, rondes, coursive), un pick-up armé qui fait le tour de la vallée, une sentinelle sur un promontoire, un dépôt de carburant à faire sauter en diversion ; rochers et buissons sur l'approche.
- Test : `tests/levels/test_mobile_command.gd`.

## Centre de commandement dans la palette de l'éditeur de mission

- Deux entrées dans la catégorie Décor : « Centre de commandement replié » et « Centre de commandement déployé » (`CommandCenter`, rangé sous `NavigationRegion3D`, tourné par le cap). Seul le nœud est enregistré dans la mission, pas les pièces qu'il construit ; les gardes et objectifs se posent sur ses ponts.
- Scénario de vérification `tools/editor_check/command_center.gd` (`CAPTURE_TEST=command_center`).

## Lumières qu'on coupe (point 2.21)

- Chaque lampe des cartes (nœud avec une lumière « Light » et une ampoule « Bulb ») reçoit un `StreetLamp` au chargement : une balle (tir libre sur l'ampoule) la brise, avec un bruit de verre entendu à 10 m.
- La nuit, un opérateur dans le disque d'une lampe allumée se voit d'aussi loin que de jour ; dans le noir, la vue des gardes reste réduite. Détruire le groupe électrogène (`SabotageTarget.lights`) éteint toutes ses lampes.
- Lampe brisée : le garde au calme le plus proche (35 m) vient changer l'ampoule en 6 s, puis rentre. Courant coupé : un seul garde vient constater devant le groupe électrogène.
- Nouvelle activité des gardes, la mission (`EnemyErrand`, `Enemy.send_on_errand`) : aller à un point (même un garde posté), y travailler, puis rentrer ou y prendre son poste. Elle servira aussi à la relève et à la radio. Le poste du garde est sauvegardé.
- Portée de la vue des gardes recalculée en jeu (`Enemy._refresh_sight`, `LevelRoot.darkness_of`), en vue de l'heure qui avance.
- État des ampoules dans la sauvegarde rapide. Test : `tests/levels/test_street_lamps.gd`.

## Heure qui avance (point 10.3)

- Réglage `time_flow` de la carte (minutes de mission par seconde de jeu) : l'heure de la mission avance (`OperationClock.current_hour`, affichée sous la durée dans le HUD) et un `DayCycle` en tire l'obscurité : pleine nuit de 20:00 à 05:00, aube de 05:00 à 06:30, crépuscule de 18:30 à 20:00.
- Le soleil et le ciel passent des teintes de nuit à celles du jour (orangées à l'aube et au crépuscule) ; la portée de la vue des gardes suit l'obscurité ; les jumelles se relèvent au lever du jour et s'abaissent à la tombée de la nuit.
- Annonces radio 30 et 10 minutes avant l'aube, puis au lever du jour ; nouveau bandeau des messages radio dans le HUD (`RadioLog`, signal `EventBus.radio_message`), qui servira aussi à la relève et à la radio des gardes.
- Objectif bonus `before_dawn` (« repartir avant l'aube »), manqué quand le jour se lève, proposé par l'éditeur de mission.
- « Nuit sans lune » : départ à 01:45, l'heure avance au quart (aube après 13 minutes de jeu), bonus avant l'aube. Test : `tests/levels/test_day_cycle.gd`.

## Gardes qui discutent (point 2.20)

- Réglage `talk_partner` des gardes (lien posé des deux côtés au chargement) : deux gardes au calme, à leur poste et à moins de 4 m, se font face et bavardent, une bulle « … » au-dessus de celui qui parle. Leur jauge de repérage monte deux fois moins vite (`EnemyChat`).
- Chacun remarque la disparition de l'autre : tué, assommé, saisi, emporté, ou garde posté parti à plus de 8 m sans raison. Trois secondes plus tard, le garde resté devient méfiant et va voir là où l'autre se tenait. Une mission (lampe à réparer) ou une enquête n'est pas une disparition.
- « Centre mobile 07 » : le chauffeur du centre replié bavarde avec un mécanicien. Test : `tests/enemies/test_enemy_chat.gd`.

## Relève de la garde (point 2.18)

- Nouveau nœud `GuardRelief` (sentinelle `post`, remplaçant `relief`, intervalle et première relève en secondes) : le remplaçant marche jusqu'au poste, s'arrête devant la sentinelle, puis les deux échangent leur place ; les rôles s'inversent pour la relève suivante.
- Poste vide à son arrivée (sentinelle tuée, assommée, saisie, emportée ou partie à plus de 6 m) : le remplaçant devient méfiant, fouille autour du poste, puis le garde. Plus de relève ensuite.
- La radio ennemie, interceptée, annonce la relève 20 s avant (bandeau radio du HUD).
- Correction : un garde posté qui rentre après une mission (lampe réparée) regagne son poste à pied (`Enemy.walking_home`) au lieu de rester sur place.
- « Centre mobile 07 » : relève de la sentinelle de l'escalier par un garde au repos près du campement, à 1 min 15 puis toutes les 2 min 30. Test : `tests/gameplay/test_guard_relief.gd`.

## Déguisement pris sur l'ennemi (point 2.25)

- Nouvelle entrée du menu de corps à corps (clic milieu) : « Revêtir son uniforme », sur un soldat ou un officier assommé (pas un chien). L'opérateur s'accroupit 5 s près du corps, puis porte l'uniforme et le couvre-chef du garde (sans cagoule, sac, jumelles ni peinture en vue) ; le garde reste en maillot clair.
- En uniforme, debout, au pas, sans viser, sans corps ni otage et bouclier baissé (`Commando.passes_as_guard`), il est repéré par les soldats à 30 % de la vitesse normale (`blend_factor`, `BLEND_DISGUISE`), même de près. L'officier et le chien ne s'y trompent pas ; une fois l'alerte donnée, plus de faux-semblant.
- Déguisement et garde dévêtu gardés par la sauvegarde rapide. Test : `tests/gameplay/test_disguise.gd`.

## Radio des gardes (point 2.19)

- Nouveau nœud `GuardRadio` (postes `guards`, noms `post_names`, intervalle, premier appel) : chaque poste se signale à tour de rôle, avec un grésillement près du garde.
- Un garde hors de combat (tué, assommé, saisi, emporté) ne répond pas : la radio ennemie, interceptée, le signale dans le bandeau radio, et le garde au calme le plus proche (80 m) part voir à son poste, puis fouille les alentours. Une seule fois par poste.
- Un opérateur déguisé (uniforme ennemi, debout, au pas) à moins de 8 m du poste répond à sa place : rien ne se passe.
- « Centre mobile 07 » : le promontoire, le pont, le toit et la coursive se signalent toutes les 90 s, la première fois à 50 s. Test : `tests/gameplay/test_guard_radio.gd`.

## Blessures et fatigue (point 2.23)

- Un opérateur sous 85 % de ses points de vie boite (`Commando.is_limping`, `SoldierModel.limp` : la hanche plonge à chaque appui) : marche, course et accroupi à 80 % de la vitesse, rampé à 60 %, jusqu'à ce qu'une trousse le soigne. Le portrait affiche « boite ».
- Les blessures se gardent d'une mission à l'autre : à la réussite d'une mission, les points de vie manquants sont enregistrés dans le profil (`OperatorProfile.wound`) et retirés au départ suivant (35 % des points de vie au moins). L'écran des opérateurs le rappelle. Un échec ne garde rien.
- Endurance : 30 s de course ou 45 s à porter un corps la vident ; à zéro, l'opérateur ne court plus avant d'avoir repris son souffle (20 s au pas ou à l'arrêt pour la remplir). Petite jauge sous la vie dans le portrait, quand elle n'est pas pleine.
- Endurance et souffle gardés par la sauvegarde rapide. Test : `tests/gameplay/test_wounds_fatigue.gd`.

## Drone de surveillance (point 2.17 b)

- Nouvel ennemi `SurveillanceDrone` : petit quadricoptère (modèle procédural : quatre rotors, caméra en boule, feu clignotant) en ronde aérienne sur un chemin, à 12 m. Sa caméra regarde droit vers le bas : un disque bleu de 8 m au sol, toits et hauteurs compris ; seuls un toit au-dessus de la tête, une cachette ou un surplomb en protègent. Un opérateur à découvert 1 s dans le disque est repéré : les gardes à 40 m accourent. Un opérateur déguisé qui passe pour un garde est ignoré.
- Une balle (tir libre, clic sur le drone) l'abat : il tombe en tournoyant et s'écrase (bruit entendu à 14 m).
- Nouvel équipement, le brouilleur de drones (2 charges au plus, 0,8 kg, écran des opérateurs) sur la touche H (`action_jammer`) : chaque charge aveugle et fige sur place 15 s les drones à moins de 25 m (feu orange clignotant, disque éteint), le temps de passer ou de l'abattre.
- Bouton « Brouilleur [H] » dans la barre d'équipement du HUD : visible quand un opérateur sélectionné en emporte un, grisé quand les charges sont épuisées.
- Éditeur de mission : « Drone de surveillance » dans la palette (catégorie Ennemis, ronde point par point), trajet vérifié, disque montré par l'animation de la carte.
- « Centre mobile 07 » : un drone tourne au-dessus du centre déployé et du campement. Test : `tests/gameplay/test_surveillance_drone.gd`.

## Transporteur lourd Mantis et carte « Le Mantis »

- Nouveau décor `Mantis`, construit en code (création originale inspirée des images de `CommandoAsset/vehicles/mantis`) : transporteur lourd à décollage vertical posé sur huit jambes de train. Long fuselage à section carrée, cabine de pilotage en coin vitrée sur l'avant, échine dorsale, deux grosses nacelles moteur tenues par des bras repliés comme les pattes avant d'une mante (on passe dessous), ailerons en flèche, poutre de queue relevée au-dessus de la rampe ; livrée sable à bandes rouille, immatriculation sur le nez (`hull_number`).
  - **Soute** de 28 × 11 m, 5,2 m sous plafond : plusieurs gros véhicules y tiennent (Sabre, hexapode, pick-up). Plancher, rampe arrière large de toute la soute et marchepied de la porte latérale tribord sont des sols praticables par la navigation des fantassins et des véhicules ; rampe relevée au choix (`ramp_open`), qui ferme la soute. Pont roulant, caisses arrimées, plafonniers allumés (`hold_lights`).
  - **Coupe** : un opérateur dans la soute efface en fondu le toit, l'échine, le pont roulant et le haut des flancs ; les clics les traversent (`Mantis.is_revealed_body`). Un corps déposé dans la soute est caché.
- Nouvelle carte « Le Mantis » (`mantis_lz`, plateau caillouteux, 150 × 150 m) : au crépuscule (18 h 45), l'heure avance et la nuit tombe pendant la mission. Le Mantis s'est posé pour ravitailler ; sa soute emporte un Sabre et un hexapode. Objectifs : conduire le Sabre puis l'hexapode au point de ralliement à l'est, détruire la citerne de ravitaillement (elle éteint sa lampe), ne perdre personne. Onze gardes (deux sentinelles éclairées au pied de la rampe, chef de soute et garde dans la soute, pilote et mécanicien qui bavardent au pied du nez, ronde autour de l'appareil, citerne gardée avec un chien, sentinelles nord et est), radio des gardes toutes les 90 s, pick-up armé autour du plateau ; rochers et buissons sur l'approche sud-ouest.
- Test : `tests/levels/test_mantis_lz.gd`.

## Mantis dans la palette de l'éditeur de mission

- Entrées « Transporteur Mantis, rampe abaissée » et « rampe relevée » dans la catégorie Décor.
- La visée de pose traverse le toit, l'échine et le haut des flancs du Mantis (`Mantis.is_cut_body`) : un clic sur l'appareil pose dans la soute.
- Vérification : un véhicule garé dans la soute d'un Mantis à rampe relevée est signalé (il ne pourrait pas sortir).
- Scénario `tools/editor_check/mantis.gd` : pose des deux versions, seul le nœud enregistré, garde posé dans la soute, remarque de la vérification, annulation.

## Mantis en jeu : rampe, décollage, renforts (point 10.5 a)

- **Rampe** articulée : un opérateur au tableau de commande, près de la porte latérale, l'abaisse ou la relève (menu de bord : clic du milieu sur un opérateur dans la soute). Elle pivote en 2 s ; relevée, elle ferme la soute (passage, vue, balles), et la navigation est recalculée. Refusée si quelqu'un (ou un véhicule) se tient dessus ou à son pied.
- **Décollage** (`extraction`) : « Décoller » dans le menu de bord quand tous les opérateurs vivants sont dans la soute (à pied ou en véhicule), que les véhicules demandés (`required_cargo`) y sont garés et que les autres objectifs sont remplis. Rampe relevée, jets allumés, bruit qui alerte ; le Mantis monte à la verticale puis s'éloigne nez en avant, emportant tout ce qui est dans la soute. Objectif `objective_id` rempli, mission réussie.
- **Arrivée avec renforts** (`arrives`) : absent au début, le Mantis arrive au bout de `arrival_time` s, ou 20 s après une alerte générale (`arrive_on_alarm`) ; la radio ennemie l'annonce 30 s avant. Il approche nez en avant, attend qu'aucun opérateur ne soit sous lui, se pose, abaisse la rampe, et `reinforcements` soldats descendent prendre position en cercle autour de `reinforcement_target` (ou foncent vers l'alerte en cours).
- Plancher, rampe abaissée et marchepied passent sur la seule couche du sol : un véhicule qui aborde la rampe de biais ne bute plus contre son flanc.
- « Le Mantis » : le Sabre et l'hexapode attendent dehors (au sud-ouest, gardé, et au nord) ; objectif : les ramener dans la soute du M-3 et décoller avec l'équipe (après la citerne). Un second Mantis, le M-7, se pose au nord au bout de six minutes (ou après une alerte) et débarque quatre soldats.
- Sauvegarde rapide : rampe, compte à rebours et arrivée gardés ; un Mantis en approche est rechargé posé, ses renforts à leur poste.
- Tests : `tests/levels/test_mantis_lz.gd` (rampe, décollage, renforts, chemins des véhicules jusqu'à la soute).

## Mantis d'après la maquette

- Le modèle du `Mantis` reprend le vaisseau des images de `CommandoAsset/vehicles/mantis` : tête en tambour au nez bombé et grande entrée d'air ronde à aubes, joues portant deux moteurs ronds, poste de pilotage en menton vitré d'une grille de hublots ; deux grands panneaux-moteurs plats dressés en V, tournés vers l'avant, sur des bras articulés à vérins (jet au pied en vol) ; ailes basses en flèche avec leurs réacteurs, ailerons arrière en dièdre négatif ; réacteurs de ventre, caissons à coiffes rondes et radiateur sur les flancs, radiateur à lamelles sur le dos ; poutre de queue terminée par un grand cadre-grille ; patins grillagés. Livrée moutarde à chevrons brun-rouge.
- Soute, rampe, porte, tableau et coupe inchangés.

## Mantis : ailes et tête plus fidèles à la maquette

- Panneaux-moteurs en gros caissons épais (8,6 × 21 × 2,6 m), pointus au pied, à plaques en relief et chevrons en V sur les deux faces ; bras-poutres sur une épaule en tambour, double vérin jusqu'au poignet.
- Grandes ailes basses en flèche (13 m d'envergure au-delà des flancs, épaisses), chevrons le long du bord d'attaque, volets, feux de position ; gros réacteur à l'emplanture.
- Tête en tronc de cône qui se resserre vers une entrée d'air plus large ; poste de pilotage plus long, hublots sur les côtés ; radiateur dorsal plus haut.

## Mantis : reproduction fidèle de la maquette

- Coque refaite en volumes lissés d'après les vues de dessus, de face et de profil des photos : bloc avant haut, épaulements larges, partie arrière plus étroite et plus basse, trois caissons de flanc, tuyères jumelles au-dessus de la rampe.
- Long poste de pilotage en coin sous la tête, verrière à montants, hublots latéraux ; tête en tronc de cône à grande entrée d'air, radiateur à lamelles sur le dessus.
- Sponsons trapézoïdaux à disques de réacteurs ; panneaux-moteurs posés loin du flanc, penchés en A vers l'intérieur et orientés vers l'avant, vérin et grille sur la face intérieure, bras épais depuis le sponson et jambe de force articulée jusqu'au dos.
- Ailes en flèche plus longues (pointe à 19 m de l'axe) sur des nacelles de réacteur sous les sponsons ; queue à 30° avec grand cadre-grille.
- Carte `mantis_lz` : objets écartés de la nouvelle emprise (Sabre et sa garde, pilote et mécanicien, caisses, sacs de sable, lampadaire, buissons, rocher, ronde du périmètre) ; le M-7 se pose en (20, 0, -50), l'hexapode est déplacé hors de son panneau.

## Mantis d'après la maquette STL

- La coque du Mantis vient de la maquette STL « The Betty » (`CommandoAsset/vehicles/mantis`), convertie par `tools/mantis_mesh.py` et `tools/godot/mantis_mesh.gd` en `assets/models/mantis/*.res` : tête-tambour, poste de pilotage, panneaux-moteurs à plat au bout de leurs bras, ailes sur nacelles, caisson de soute à ouïes, poutre de queue.
- Remise en position posée : ailes relevées presque à plat, ventre du caisson arrière étiré jusqu'au sol et bas élargi pour envelopper la soute ; 1 unité = 1,1 m (72 m de long, 82 m d'envergure). Soute, porte et couloir de la rampe évidés ; le dessus de la soute est un maillage à part, effacé en coupe.
- La soute jouable, la rampe et l'aménagement restent construits en code ; la porte latérale passe à x = 7, derrière la nacelle tribord. Collisions en boîtes (poste de pilotage, tête, nacelles, bras, panneaux à plus de 2,6 m, dessus de la soute, queue) ; train avant sous le poste de pilotage.
- L'ancienne coque procédurale est retirée.
- Carte `mantis_lz` : le M-7 se pose en (30, 0, -45), tourné nez au nord, rampe vers le M-3 ; la ronde du pick-up et l'hexapode sont déplacés.

## Camouflage du Mantis

- Coque peinte comme la maquette : larges bandes mauves en biais, aux bords adoucis et légèrement ondulés, sur le sable, avec un léger marbrage. Motif raccordable généré une fois pour tous les Mantis (`Mantis._camo_texture`), projeté sur les trois plans (la maquette STL n'a pas de coordonnées de texture).

## Panneaux-moteurs du Mantis orientables

- Les panneaux-moteurs sont des maillages à part (`panel_left.res`, `panel_right.res`), montés sur une articulation au bout des bras (`PANEL_HINGE`).
- Au décollage, ils basculent de 80° pour souffler vers le bas pendant la montée à la verticale, puis reviennent face à l'avant pendant le départ ; le Mantis qui arrive avec des renforts les bascule pendant sa descente et les relève une fois posé (`panel_tilt`). Leurs jets les suivent.

## Carte d'essai du Mantis

- Nouvelle carte « Essai du Mantis » (`scenes/levels/test_mantis`), sans ennemis : le Mantis posé, rampe abaissée, un Sabre et un hexapode derrière lui, trois opérateurs. Objectif : garer les deux véhicules dans la soute et décoller avec toute l'équipe.

## Son des moteurs du Mantis

- Nouveau son en boucle « engine » (`Sfx`, synthétisé comme les autres : grondement sourd, battement grave, sifflement de turbine ; raccord fondu, `Sfx.stream`).
- Le Mantis le porte (`EngineSound`, portée 160 m) : au décollage, les moteurs montent en régime (volume et hauteur) pendant la mise en route, puis le son part avec l'appareil ; le Mantis des renforts arrive moteurs lancés et les coupe une fois posé (`engines_running`).

## Mantis : turbines ventrales et ascenseur

- La soute est perchée à 4,8 m, au-dessus des deux turbines ventrales et des petits ailerons arrière de la maquette, rendus au modèle (`tools/mantis_mesh.py` : caisson abaissé de `DROP`, ce qui pend dessous suit).
- La rampe arrière est remplacée par un ascenseur : une plateforme de 7,6 × 9 m (le dessous du carénage) qui descend au sol sur quatre vérins. Manœuvrée sur la plateforme (à pied ou depuis le menu de bord d'un véhicule garé dessus) ou au tableau près de la porte ; tout ce qui est dessus voyage avec elle, les véhicules recentrés et redressés. Bloquée si quelqu'un est dessous ou si un véhicule est à cheval sur le bord.
- La porte latérale a une passerelle en pente jusqu'au sol, au dessous fermé.
- Le décollage remonte l'ascenseur s'il est en bas ; les renforts du M-7 descendent par l'ascenseur.
- Éditeur : entrées « ascenseur descendu / en haut » (`lift_lowered`), remarque pour un véhicule posé au-dessus du puits ouvert ; la vérification des chemins vise le plancher de la soute (`objective_point`).

## Bell-Boeing CV-22B Osprey

- Nouvelle cellule du convertible (`Tiltrotor.airframe` : quadrirotor ou Osprey) : l'Osprey garde tout le jeu du convertible (rampe, stationnaire, déplacement, rappel, treuil, élingage, extraction, insertion, canon de porte, ravitaillement, évacuation), sauf le Sabre, trop large pour sa soute.
- Modèle `OspreyModel` à l'échelle réelle : fuselage à section carrée arrondie, nez du radar de suivi de terrain, verrière à montants, porte d'équipage avant droite (canon), sponsons avec train principal, aile haute en flèche avant et dièdre, nacelles orientables (0 à 97,5°), rotors tripales vrillés de 11,6 m, empennage en H, perche de ravitaillement, tourelle infrarouge, train tricycle escamotable, rampe sous la queue, soute de 7,37 × 1,80 × 1,83 m avec sièges ; livrées gris « gunship », gris-vert, hiver.
- Vol : les nacelles suivent le couloir de conversion (vitesse, accélération, cabrées au freinage), assiette (arrondi, montée, roulis en virage), train rentré en vol d'avion et sorti à l'approche, amortisseurs qui se détendent au décollage ; les passagers suivent l'assiette.
- Décollage : mise en route des rotors, décollage vertical, stationnaire de contrôle, puis accélération en montée pendant la conversion. Arrivée : en conversion depuis 420 m, freinage régulier sur une pente constante, stationnaire au-dessus du point, descente douce, rotors qui ralentissent.
- Poussière soulevée par les rotors près du sol, son des proprotors (claquement des pales, turbines) qui suit leur régime.
- Opérateurs à bord : le toit, l'aile et le plafond de la soute s'estompent ; on les désigne d'en haut et le clic milieu ouvre le menu de bord (« Monter », « Piloter »…).
- Carte d'essai `test_osprey`, sans ennemis : un Osprey posé, un second à appeler par radio. Entrée « CV-22B Osprey d'extraction » dans la palette de l'éditeur.

## MH-60L DAP, hélicoptère canonnière

- Troisième cellule du convertible (`Tiltrotor.Airframe.DAP`) : le Black Hawk « Direct Action Penetrator » des forces spéciales garde le jeu du convertible (stationnaire, déplacement, rappel, treuil, extraction, insertion, canon latéral, ravitaillement, évacuation), sauf le Sabre.
- Modèle `DapModel` à l'échelle réelle : fuselage du Black Hawk (nez, verrière à montants, portes du poste, fenêtres des tireurs), porte coulissante droite de la soute qui glisse vers l'arrière, dos avec carénage de transmission, deux turbines à séparateurs de particules et échappements HIRSS tournés vers l'extérieur, rotor principal quadripale de 16,36 m (bouts en flèche, pales affaissées à l'arrêt, relevées en vol), rotor de queue quadripale incliné de 20° à droite de la dérive, stabilisateur mobile, ailettes ESSS avec paniers de 19 roquettes et canons M230 de 30 mm, miniguns M134 aux fenêtres, perche de ravitaillement, tourelle infrarouge, coupe-câbles, train à roulette de queue ; noir des « Night Stalkers », vert armée, hiver.
- Soute réelle de 1,37 m de haut : on y entre par la porte droite (marchepied) et les opérateurs s'y accroupissent d'eux-mêmes, puis se relèvent en sortant.
- Vol : piqué pour accélérer, cabré au freinage, roulis en virage et léger roulis à gauche en stationnaire, léger cabré avant le contact, stabilisateur braqué à 40° à basse vitesse et à plat en croisière, amortisseurs qui se détendent au décollage. Décollage : mise en route du rotor (7 s), décollage vertical à 3 m, stationnaire de contrôle, départ nez bas en montée. Arrivée : depuis 320 m à 40 m/s, freinage constant, stationnaire, descente lente, rotor qui ralentit.
- Son de rotor propre (claquement du rotor principal, bourdonnement du rotor de queue, turbines), poussière au sol.
- Le vol réaliste (durées, départ, arrivée, allure) est commun à l'Osprey et au DAP : réglages dans le modèle (`TiltrotorModel.realistic_flight`).
- Carte d'essai `test_dap`, sans ennemis : un DAP posé, un second à appeler par radio. Entrée « MH-60L DAP canonnière » dans la palette de l'éditeur.

## Coque des appareils opaque ou transparente (O)

- Opérateurs à bord du DAP (et de l'Osprey ou du convertible) : la touche O (`toggle_aircraft_hull`) rend la coque opaque, un second appui l'estompe à nouveau pour désigner les opérateurs. Le changement est immédiat, même en vol ; quand plus personne n'est à bord, la coque s'estompera d'office à la prochaine montée. Sans opérateur à bord, O ne fait rien.
- Touche ajoutée à l'aide (F1), à l'écran des touches, au README et à `KEYBOARD_ACTION.md` (O n'est plus libre).

## Places assises dans les soutes (10.6 e, 10.7 e)

- Chaque cellule a ses places (`TiltrotorModel.seat_points`) : 16 sur les bancs du convertible, 19 sur les banquettes de l'Osprey, 8 dans le DAP (banquette du fond, cinq au plancher face à la porte ; les sièges des tireurs sont aux miniguns), à 0,65 m l'une de l'autre pour que les opérateurs ne se bousculent pas. Leur nombre est la capacité de la soute ; un véhicule garé à l'avant condamne les places qu'il occupe.
- L'ordre d'embarquer réserve une place à chaque opérateur, qui y est posé une fois à bord et au repos, et s'y assoit (accroupi, face au milieu ou à l'avant) ; il se relève en sortant. Plus de place : « Plus de place à bord », l'opérateur reste dehors, et le treuil refuse de hisser.
- Les opérateurs entrés d'eux-mêmes, treuillés ou insérés prennent aussi une place libre.

## Plusieurs armes à bord : canon de rampe, minigun gauche (10.6 c, 10.7 d)

- Les appareils ont des affûts (`TiltrotorModel.gun_mounts`), chacun avec son servant, son poste et son champ de tir : canon latéral du convertible ; canon de la porte d'équipage et canon de rampe de l'Osprey (vers l'arrière, seulement rampe abaissée) ; miniguns droit et gauche du DAP.
- Le menu de bord a une entrée par arme ; l'opérateur gagne le poste (debout, à genoux dans le DAP) et quitte sa place assise. Un autre opérateur peut servir la seconde arme en même temps.
- Menu de bord du DAP : « ouvrir / fermer la porte » au lieu de la rampe.

## Équipage à bord (10.6 f, 10.7 f)

- Les appareils ont leur équipage (`TiltrotorModel.crew_points`), en combinaison de vol et casque : pilote et copilote au poste de l'Osprey (qui a maintenant un plancher, des sièges et une planche de bord, visibles par la coque estompée) et du DAP ; mécanicien navigant au canon de rampe de l'Osprey ; chefs de bord à genoux aux miniguns du DAP.
- Celui qui tient une arme s'efface quand un opérateur la sert ; l'équipage suit l'assiette de l'appareil et disparaît avec l'épave.
- Un servant à bord est posé à son poste (la soute est encombrée de passagers) ; les places sont écartées des parois de collision.

## Claquement des pales sous charge (10.6 h)

- Osprey et DAP : un second son, le claquement des pales (coups secs au rythme de leur passage : 20 Hz pour les proprotors, près de 18 Hz pour le rotor du Black Hawk), se mêle au son des rotors selon la charge du rotor : freinage, virage serré, descente. Il retombe en vol stabilisé et en stationnaire.

## Poussière des rotors selon le sol (10.6 g)

- Le souffle des rotors (Osprey, DAP) dépend du sol, tiré du camouflage de la mission : nuage de sable dense en désert, neige soufflée en hiver, herbe couchée et débris légers en forêt, poussière grise en ville et de nuit ; embruns au-dessus d'une mare (cachette d'eau).
- Sable et neige, assez épais près du sol (« brownout », voile blanc), coupent la vue comme un fumigène (`SmokeCloud.blocks_sight`, groupe `dust_clouds`) : les ennemis ne voient ni l'appareil ni les opérateurs dans le nuage, et les tirs au travers sont gênés.

## DAP : disque du rotor incliné, pales qui battent (10.7 g)

- Le disque du rotor principal devance le fuselage : il s'incline d'abord vers l'avant pour accélérer, vers l'arrière pour freiner, sur le côté en virage, puis le fuselage suit ; il recule un peu avec la vitesse. Chaque pale bat selon son azimut pour suivre ce plan, et le disque de flou s'incline avec lui.

## Chute d'un appareil abattu (10.6 d, 10.7 c)

- DAP abattu : rotor de queue touché, il part en vrille (de plus en plus vite, près de deux tiers de tour par seconde) ; autorotation : le rotor garde son régime, la descente est rapide puis arrondie juste avant l'impact (cabré).
- Osprey abattu : moteur touché, il roule vers ce côté en vacillant et dérive en lacet ; les proprotors ralentissent, arrondi brutal au ras du sol.
- La chute se fait là où l'appareil est touché (en approche aussi) ; passagers emportés, épave fumante au sol. Le quadrirotor garde sa descente d'urgence.

## DAP : porte gauche et potence de corde rapide (10.7 b)

- Les deux portes coulissantes de la soute s'ouvrent et se ferment ensemble (commande de la porte) ; le mur intérieur gauche est interrompu à la porte.
- Potence de corde rapide (FRIES) sur le toit, au-dessus de la porte droite : rangée le long du fuselage, elle pivote vers l'extérieur à l'ouverture ; la corde de rappel pend à son bout (et non plus au marchepied).

## DAP : pose en dévers, une roue après l'autre (10.7 h)

- Le DAP se pose selon le plan de ses trois roues : il touche d'abord de la roue amont, bascule en roulis sur l'autre roue principale, puis en tangage sur la roulette de queue (1,2 s) ; au décollage, il se remet à plat en quittant le sol. Dévers admis jusqu'à 8° ; au-delà, ou si le reste de l'emprise dépasse du plan des roues, « terrain impropre ».

## Osprey : porte supérieure de la rampe, porte d'équipage (10.6 a)

- La porte supérieure de la rampe (le dessous de la queue) remonte dans la queue quand la rampe s'abaisse, et redescend à la fermeture.
- La porte d'équipage (avant droit) s'ouvre en deux parties comme la vraie : le haut remonte dans la coque, le bas se rabat en marchepied à trois marches.
- Osprey posé, portes ouvertes : un opérateur plus près de la porte d'équipage que de la rampe embarque par elle (il marche jusqu'au marchepied, monte, puis gagne sa place).

## Convertible quadrirotor : vol réaliste (apports de l'Osprey et du DAP)

- Le quadrirotor passe au vol réaliste, avec des réglages propres (cellule fictive et vive : mise en route de 2,5 s, arrivée de 130 m à 20 m/s, départ en 9 s) : décollage, départ et arrivée en trajectoire continue au lieu des anciens trajets fixes.
- Assiette de multirotor : toute la cellule pique pour accélérer et en croisière, se cabre au freinage et à l'arrondi, roule en virage ; chaque disque de rotor devance l'assiette. Les passagers suivent.
- Poussière soulevée selon le sol (brownout qui coupe la vue), son de rotors et claquement des pales en charge.
- Poste de pilotage visible coque estompée (plancher, sièges, planche de bord) et ses deux pilotes.
- Abattu : il roule fortement vers le rotor perdu en tournant en lacet, rotors ralentis, arrondi avant l'impact.
- Pose en dévers sur la roue avant et le train principal, une roue après l'autre (6° au plus).
- L'équipage des appareils garde sa taille réelle dans un modèle mis à l'échelle.

## Osprey rangé : aile tournée, pales repliées (10.6 j)

- Réglage de décor `stowed` (Osprey) : nacelles couchées en mode avion, pales repliées vers l'arrière le long des nacelles, aile tournée d'un quart de tour sur le fuselage. Collisions à l'avenant ; il ne décolle pas (« appareil rangé »).
- L'aile et les nacelles forment désormais un ensemble (`Wing`) sur le plateau tournant du dos.

## Osprey : vol rapide en mode avion (10.6 b)

- Nouvelle option en vol stationnaire, « Vol rapide (mode avion) », puis clic sur la carte : l'Osprey pivote, accélère en montant de 30 m, bascule ses nacelles (couchées aux trois quarts de la croisière, 55 m/s), rentre son train, puis freine et redescend jusqu'au stationnaire au-dessus du point. Bruit des proprotors portant à 90 m pendant tout le trajet. En dessous de 120 m, c'est un déplacement ordinaire.

## DAP : passe d'appui feu (10.7 a)

- Option « Appui feu (passe de tir) » du DAP en vol stationnaire, puis clic sur la cible : il pivote, recule à 110 m et 35 m de haut face à la cible, pique en tirant ses roquettes (huit, en salve) et ses deux canons de 30 mm (obus explosifs dont la gerbe remonte l'axe jusqu'à la cible), cesse le feu à 30 m, dégage en cabré et revient en stationnaire à son point de départ. Deux passes par mission (gardées dans la sauvegarde) ; grand bruit ; les éclats blessent aussi les opérateurs trop près.

## Renforts aéroportés : Osprey ou DAP ennemi (10.6 i)

- Réglage `aircraft` des renforts (`Reinforcements`) : à la fin du compte à rebours, un Osprey ou un DAP ennemi (`EnemyTransport`) arrive en vol réaliste de 160 m derrière le point, freine, se pose, ouvre sa rampe ou ses portes ; les soldats en sortent un à un et foncent vers la cible, puis il referme, repart vers l'avant et disparaît. On l'entend ; il n'attire pas les gardes et reste hors d'atteinte. Sauvegarde : des renforts déjà arrivés réapparaissent au sol.

## Dévers et épaves : collisions inclinées, chute qui dérive (10.8 b, e ; 10.9 c, d)

- L'Osprey se pose aussi en dévers (6° au plus), une roue après l'autre.
- Collisions, plancher, rampe, places assises, postes de tir et volume de la soute suivent l'assiette du modèle : posé en dévers ou en épave couchée, on marche et on s'assoit sur le plancher incliné.
- Appareil abattu : son élan l'emporte pendant la chute (il tombe plus loin que le point touché), l'épave reste couchée sur le flanc (DAP 24°, Osprey 16° sur une nacelle, quadrirotor 10°), et les passagers sont blessés au choc (15 à 40 points). Assiette de l'épave gardée dans la sauvegarde.

## Osprey : sortie par la porte d'équipage (10.8 a)

- Osprey posé, porte ouverte : un opérateur à bord envoyé vers un point plus proche de la porte d'équipage que du bas de la rampe sort par elle (il quitte son poste ou sa place, descend le marchepied et va au point).

## Osprey : virage et relief en vol rapide (10.8 c)

- Vol rapide vers un point qui n'est pas devant : au lieu de pivoter sur place, l'Osprey part dans l'axe et vire en courbe en s'inclinant (jusqu'à 28°).
- Altitude de croisière au-dessus du plus haut point du trajet (sol, toits, relief) avec 25 m de marge.
- Le lacet mesuré est lissé : l'inclinaison en virage ne saute plus d'une image à l'autre.

## DAP : passe d'appui feu au-dessus des obstacles, réarmement (10.9 a)

- L'axe du piqué est relevé pour passer toits et relief avec 10 m de marge ; la mise en place et le retour montent au-dessus des obstacles du trajet quand la ligne droite ne les passe pas.
- Passes épuisées : la canonnière posée 45 s est réarmée (deux passes de nouveau, message aux passagers).

## DAP : obus de 30 mm traçants, gardes qui se mettent à couvert (10.9 b)

- Les obus de la passe d'appui feu volent jusqu'à l'impact (300 m/s) ; un sur deux est traçant : trait fin le jour, épais et éclatant la nuit.
- Nouveau comportement ennemi `EnemyCover` : au début du piqué, les gardes dans l'axe de la gerbe courent sur le côté après un temps de réaction, s'y tassent face à la canonnière, puis repartent en alerte. Les plus lents sont pris sous le feu.

## Osprey : dépliage animé de l'appareil rangé (10.8 d)

- Nouvelle commande « Déplier l'appareil » (menu de l'appareil, Osprey rangé) : en 14 s, l'aile revient en travers, les nacelles se relèvent et les pales s'ouvrent, au bruit des vérins. L'appareil peut ensuite décoller ; ses collisions suivent.
- Les feux de bout d'aile sont portés par l'aile (visibles aussi rangé) ; état déplié gardé dans la sauvegarde.

## Vaisseau Prometheus : modèle d'après la maquette STL, posé et en vol

- **Conversion de la maquette.** `tools/prometheus_mesh.py` et `tools/godot/prometheus_mesh.gd` convertissent la maquette STL (649 000 triangles) en ressources (`assets/models/prometheus`), découpées en pièces mobiles :
  - la coque et la plateforme ventrale ;
  - pour chacune des quatre nacelles : son bras, la nacelle elle-même, ses jambes.
- **Faces cachées et livrée.** Les faces jamais vues sont retirées (environ 590 000 triangles restants, peinture comprise). La livrée suit les photos : blanc cassé, nez et dos noir olive, cockpit et bandes jaunes, dôme noir des nacelles barré de jaune.
- **Deux configurations (`PrometheusModel`).**
  - Posé, comme la maquette : nacelles dressées, jambes déployées, plateforme au sol.
  - En vol, comme les photos : plateforme remontée, jambes repliées, nacelles basculées d'un quart de tour (entrée d'air vers l'avant), bras inclinés de 32° (avant en bas, arrière en haut), tuyères allumées.
- **Bascule animée.** Elle se fait par étapes en 9 s (`transition`), et une bascule interrompue repart d'où elle en était.
- **Décor `Prometheus`.** Il se pose depuis la palette de l'éditeur de mission, posé ou en vol. Il est solide une fois posé ; `take_off()` décolle, bascule puis monte, et `land()` descend, bascule puis se pose.

## Carte d'essai du Prometheus

- **Nouvelle carte `test_prometheus` (« Essai du Prometheus »).** Elle ne contient aucun ennemi.
  - Terrain de 320 m, avec le vaisseau posé au milieu d'une aire marquée.
  - Les trois opérateurs partent au sud, près d'un pupitre (carré jaune).
  - Un opérateur qui entre sur le pupitre fait décoller le vaisseau (bascule en configuration de vol, montée à 40 m). Y revenir le fait se reposer. Deux objectifs suivent ces deux manœuvres.
- **Zones de déclenchement.** Nouvelle option `repeat` : la zone se déclenche à chaque entrée d'un opérateur, au lieu d'une seule fois.
- **Prometheus.**
  - Il se commande depuis une zone (`trigger` : décolle s'il est posé, se pose s'il vole).
  - Il remplit les objectifs `takeoff_objective` et `landing_objective`.
  - Sa configuration est gardée par la sauvegarde rapide.

## Prometheus en formes simples

- **Nouveau modèle du vaisseau Prometheus.** Il est construit en code avec des formes géométriques simples, comme le convertible :
  - la coque est faite de prismes octogonaux : un nez en plateau sur une quille, un corps arrondi, des bas-flancs, une bosse de poste de pilotage et des capots sur le dos ;
  - les nacelles sont des fûts à facettes, avec un dôme noir barré de jaune et une tuyère dessous ;
  - les bras sont des lames avec leur rotule ;
  - chaque nacelle a quatre jambes en diagonale (cuisse, jambe, pied) ;
  - la plateforme ventrale a un tablier, des pieds et des vérins.
- Les pivots, les dimensions, l'animation de bascule et les collisions ne changent pas.
- La maquette convertie (`assets/models/prometheus`, 15 Mo) et ses outils de conversion sont retirés.

## Prometheus, détails

- **Nacelles.**
  - Entrée d'air avec une lèvre jaune, un ventilateur à dix pales et une barre jaune en travers.
  - Capot noir sur le côté qui devient le dessus en vol.
  - Trois bidons coiffés sur le flanc extérieur, des nervures sur le fût, une jupe de tubes autour de la tuyère.
- **Jambes.** Chacune a maintenant un vérin et un sabot à orteils.
- **Bras.** Vérins jumeaux et gaine sur la lame, axe de la rotule.
- **Nez.** Bandes jaunes qui suivent son évasement, visière sombre, phares, aileron sous le menton.
- **Coque.**
  - Nacelle de capteurs sur le flanc tribord, mâts d'antenne à bâbord.
  - Hublots, lignes de panneaux, grilles et volets sur les bas-flancs, prises d'air en haut des flancs.
  - Nervures sur les capots du dos, antenne parabolique, quatre tuyères sous la queue.
- **Feux.** Feux de position (rouge à bâbord, vert à tribord) et feu blanc de queue.
- **Plateforme ventrale.** Garde-corps à montants, rampe d'accès à bords jaunes, caissons de matériel.

## Prometheus, jambes articulées

- Les jambes du Prometheus se replient maintenant pour de bon au décollage, au lieu de se tasser :
  - la cuisse et ses vérins pivotent à la hanche et se relèvent vers l'extérieur jusqu'à l'horizontale ;
  - la jambe et le sabot se replient ensuite au genou, sous la nacelle, vers la tuyère.
- L'atterrissage refait le mouvement à l'envers.

## Carte d'essai du Prometheus, dézoom

- **Molette.** Sur la carte d'essai du Prometheus, la molette dézoome jusqu'à 170 m de hauteur de vue (40 m ailleurs), pour voir tout le vaisseau. La caméra y est reculée à 300 m, et la portée des ombres va jusqu'à 600 m.
- **Portée de la caméra.** Elle s'allonge maintenant selon le recul et le dézoom maximal de la carte (`distance`, `max_size`), sinon le décor lointain était coupé. Les autres cartes ne changent pas.

## Prometheus en vol : déplacement, assiette, bord de la carte

- **Déplacement en vol (`fly_to`, `fly_path`).** Le vaisseau suit un pilote : accélération et freinage bornés, croisière à 30 m/s, virages à 18°/s, le nez dans le sens de la marche.
- **Assiette.** Elle suit le mouvement : nez en avant à l'accélération et en croisière, cabré au freinage, incliné dans les virages. Elle revient à plat au stationnaire.
- **Atterrissage.** Où qu'il soit, il revient d'abord au-dessus de son point et se remet dans l'axe avant de descendre.
- **Bord de la carte.**
  - `depart` : il décolle s'il le faut, puis s'en va au-delà des limites de la caméra en prenant de l'altitude, et disparaît.
  - `arrive` : il revient de ce bord et se pose (`land_on_arrival`).
  - Réglages : cap `approach_heading`, `start_away` (absent au départ de la mission), objectifs `departure_objective` et `arrival_objective`, signaux `departed` et `arrived`.
- **Zones de déclenchement.** Elles choisissent l'action par la métadonnée `prometheus_action` : `toggle`, `tour` ou `away`.
- **Carte d'essai.** Deux pupitres de plus :
  - le bleu lance un tour de piste au-dessus de l'aire ;
  - le rouge le fait partir vers l'est, puis le fait revenir.
  - Deux objectifs de plus suivent ces manœuvres.

## Version de build dans le menu

- **Ligne de version.** En bas à droite du menu, une ligne discrète affiche la version, le numéro de build, le commit et sa date, par exemple « Version 0.1 · build 382 (e7598cb) du 30/11/2026 à 22:06 ». Elle ajoute « avec modifications locales » si l'arbre de travail est modifié.
- **Version du projet.** Nouveau réglage `application/config/version`, à 0.1.
- **Sources.** Le jeu lance git pour lire ces informations (`BuildInfo`). Le nouveau greffon `addons/build_info` les joint à chaque export, pour le jeu web.

## Poussière soulevée par le Mantis

- **Composant `Downwash`.** Il reprend le rendu du souffle des rotors du convertible : la couleur dépend du sol de la carte, et le sable ou la neige épais coupent la vue. Il est réutilisable par tout appareil, à la taille voulue.
- **Mantis.** Ses turbines et ses panneaux-moteurs soulèvent la poussière au décollage et à l'approche :
  - elle monte avec les moteurs et retombe une fois l'appareil posé ;
  - elle s'efface au-delà de 32 m de haut.

## Prometheus, bras télescopiques

- Les bras des nacelles s'allongent de 9 m en vol : une coulisse plus mince sort de la lame pendant l'inclinaison, avec la rotule au bout. Les nacelles avant et arrière sont ainsi nettement décalées en hauteur, comme sur les photos en vol.

## Prometheus, navigation et atterrissage

- **Navigation.** Elle est recalculée au décollage et à l'atterrissage : en vol, la place des pieds, des nacelles et de la plateforme redevient praticable ; une fois posé, elle est de nouveau contournée. Les lignes de vue sont mises à jour en même temps.
- **Atterrissage.** Le vaisseau ne se pose sur personne :
  - les opérateurs sous un pied ou la plateforme s'écartent en courant pendant la descente ;
  - au contact, ceux qui y sont encore, ennemis compris, sont posés à côté.

## Prometheus, collisions et dégâts

- **Collisions posé.** Elles serrent mieux la forme : nez, quille, corps, queue, bas-flancs, un cylindre par nacelle, les jambes et la plateforme.
- **Collisions en vol.** Le vaisseau a maintenant des collisions qui suivent son cap et son assiette. On peut tirer dessus et cliquer dessus.
- **Dégâts.**
  - Les balles en tir libre et les explosions (grenades, charges, roquettes) l'abîment, et une jauge de structure apparaît au premier dégât. Il est blindé : les balles l'égratignent à peine.
  - Il fume à 60 %, puis prend feu à 30 %.
  - Détruit, il explose et devient une épave noircie et en feu. En vol, il tombe et s'écrase sur place.
  - Nouvel objectif `destroyed_objective`. La sauvegarde rapide garde la structure et l'épave.

## Prometheus, embarquement et rôle en mission

- **Embarquement.**
  - Les opérateurs montent à bord par le pied de la rampe, à l'avant de la plateforme ventrale.
  - Ceux qui sont à bord sont cachés dans la soute et voyagent avec le vaisseau.
  - Ils débarquent en rang au pied de la rampe.
- **Menu de bord.** Il s'ouvre au clic milieu, sur un opérateur près de la rampe ou sur la coque, posé ou en vol. Il propose : monter à bord, faire monter toute l'équipe, débarquer, décoller, se poser, faire un tour de piste et, sur les cartes d'extraction, partir. Il faut quelqu'un à bord pour le piloter.
- **Extraction (`extraction`).** Toute l'équipe à bord et les autres objectifs remplis, « Partir » l'emmène par le bord de la carte et la mission est réussie. Si le vaisseau est détruit, elle échoue.
- **Renforts (`reinforcements`).** Ennemi, le vaisseau arrive au bout d'un délai (`arrival_delay`) ou à l'alarme (`arrive_on_alarm`), avec une annonce à la radio. Il se pose, et ses soldats descendent la rampe et prennent position.
- **Sauvegarde rapide.** Elle garde ceux qui sont à bord, l'arrivée en attente et les renforts débarqués.

## Prometheus, détails du modèle

- **Ventilateurs.** Ceux des entrées d'air tournent avec le régime des moteurs, qui monte au décollage et retombe une fois posé.
- **Détails esquissés.**
  - Sur la coque : grilles à lames, portes latérales, tuyauteries avec colliers et coude, trappe du dos et grille d'extraction.
  - Sur les nacelles : grille d'aération, collecteur et descente vers la tuyère, trappe de visite.

## Prometheus, livrée et feux

- **Livrée.** Immatriculation « PR-07 » sur les bas-flancs, bandes de danger jaunes et noires au bord de la plateforme et au pied de la rampe, pictogrammes de danger, suie derrière les capots et les tuyères, crasse au bas des flancs et sur la rampe.
- **Feux.** Les feux anticollision rouges clignotent et les flashs blancs des nacelles éclatent par deux, moteurs en marche.
- **Projecteurs d'atterrissage.** Trois projecteurs éclairent le sol au décollage, à l'atterrissage et en vol bas.

## Prometheus, tuyères, poussière et son

- **Tuyères.** Elles crachent une flamme orange qui vacille et s'allonge avec le régime, et projettent une lueur chaude dessous.
- **Poussière.** Au décollage et à l'atterrissage, le souffle soulève la poussière du sol (composant `Downwash`, couleur selon le sol de la carte). Elle cesse au-delà d'environ 60 m.
- **Son.** Le grondement des moteurs (nouveau son « thruster ») monte en volume et en hauteur avec le régime, et se tait une fois posé ou parti.

## Prometheus, soute visitable, poste de pilotage et insertion

- **Plateforme-ascenseur.**
  - La plateforme ventrale se pose au sol, bordée de rives inclinées. On y monte à pied ou en véhicule : le Sabre s'y gare.
  - « Monter la plateforme » la hisse jusqu'au plancher de la soute, à 15 m, avec ce qu'elle porte (véhicule recentré, équipage). « Descendre la plateforme » la ramène au sol.
  - Ses vérins s'étirent jusqu'au ventre.
- **Soute visitable.**
  - On y marche sur des planchers autour du puits, parmi rangements et caisses.
  - Une galerie en pente le long du flanc bâbord monte au poste de pilotage : une mezzanine avec pupitres, écrans et sièges, face aux hublots.
  - Dès qu'un opérateur est à bord, la coque est vue en coupe, et les clics traversent ses flancs et son toit.
- **Pilotage.** Il faut un opérateur au poste de pilotage pour décoller, se poser ou faire un tour de piste depuis le menu de bord.
- **En vol.** Au décollage, la plateforme remonte et tout ce qui est à bord (opérateurs, véhicules, otages) voyage avec le vaisseau jusqu'à l'atterrissage. Détruit, il tue ses passagers et ses véhicules deviennent des épaves.
- **Insertion (`start_aboard`).** Les opérateurs et les véhicules désignés commencent la mission à bord. Avec `start_away`, ils arrivent avec le vaisseau, qui descend sa plateforme une fois posé (`unload_on_arrival`).
- **Renforts.** Ils paraissent dans la soute et descendent avec la plateforme.
- **Menu de bord.** Il propose : monter ou descendre la plateforme, faire monter l'équipe sur la plateforme, décoller, se poser, faire un tour de piste et partir. L'embarquement abstrait, où les passagers étaient cachés, est remplacé.
- **Carte d'essai.** Elle a maintenant un Sabre à embarquer.
- **Sauvegarde rapide.** Elle garde la plateforme et la cargaison emportée en vol.

## Prometheus, soute vivante en vol stationnaire

- **Vol stationnaire.** Immobile et à plat, le vaisseau rend la soute aux passagers. Ils y marchent, montent au poste de pilotage et tirent par les portes. Dès qu'il manœuvre, ils sont figés et emportés, puis libérés au prochain arrêt.
- **Portes latérales.** Il y en a une par flanc, au ras du plancher, avec un seuil bordé de jaune. Elles sont ouvertes à l'arrêt et fermées en manœuvre. Les tirs partis de la soute n'abîment pas la coque.
- **Éditeur de mission.** La visée traverse la coque : on pose une unité directement dans la soute, posée ou en vol. Au lancement, si le vaisseau vole ou est absent, elle est emportée.
- **Hexapode.** Il a été essayé sur la plateforme : il y monte, il est hissé, emporté en vol, puis il redescend et repart.
- **Sauvegarde rapide.** Elle garde aussi ceux qui marchent dans la soute en vol stationnaire.
- **Galerie.** Son garde-corps va jusqu'au pied, et l'on ne s'y coince plus de côté.

## MRAP (Cougar 6×6) et carte d'essai

- **Modèle `MrapModel`.** Construit en code d'après la maquette et les images de référence (`CommandoAsset/vehicles/mrap`) :
  - caisse blindée avec glaces en caissons, coffres, réservoir, et coque en V entre les roues ;
  - poste de conduite à pare-brise en deux glaces ;
  - capot à calandre, ailes anguleuses, phares ronds, filtre à air et tuyauterie sur le toit ;
  - porte arrière vitrée avec marchepied ;
  - six roues à crampons, celles de devant braquent ;
  - tourelle à boucliers qui suit la 12,7.
- **Véhicule `Mrap`.** Il a cinq places et son équipage est enfermé : seul le tireur dépasse de la tourelle. On monte et l'on descend par la porte arrière.
  - Il roule plus lentement que le Sabre et il est blindé, avec une coque en V contre les explosions.
  - Il garde tout le reste du Sabre : conduite, points de passage, tourelle, roue libre, ralenti, ravitaillement, réparation, abri, sauvegarde.
- **Carte d'essai `test_mrap`.** Elle n'a pas d'ennemis. Le MRAP et l'équipe sont à l'ouest, entre des murs et des blocs ; l'objectif est de le garer dans le cercle jaune.
- **Éditeur de mission.** Le MRAP est dans la palette (« Extraction et véhicules »).
- **Code commun.** Les quelques valeurs propres à chaque véhicule passent par des méthodes du `Sabre`, au lieu de tests sur l'hexapode : vitesse, braquage, structure, nom, emprise, équipage enfermé.

## MRAP, dix places

- Le MRAP a maintenant dix places, comme le Cougar 6×6 : conducteur, tireur de la tourelle, chef de bord, et sept passagers sur les banquettes de l'arrière.
- Les places se remplissent de la porte vers l'avant, la tourelle en dernier ; les VIP prennent les banquettes.
- À la descente, l'équipe se range en trois colonnes derrière la porte.

## MRAP, porte arrière et marchepied

- La porte arrière s'ouvre vers l'extérieur, sur ses charnières, quand l'équipe approche pour monter, et à chaque montée ou descente ; elle se referme d'elle-même et reste fermée en route.
- Le marchepied se déplie sous la porte ouverte et se replie sous la caisse.
- Ceux qui descendent se rangent à droite de la porte ouverte.

## MRAP dans les soutes, et mission « Passage en force »

- Le MRAP a été essayé sur l'ascenseur du Mantis : il est recentré, hissé, se gare dans la soute, et le Mantis l'emporte en vol.
- Il a aussi été essayé sur la plateforme du Prometheus, à côté du Sabre : hissé, emporté, redescendu, il repart.
- Nouvelle mission « Passage en force » : la vallée de l'embuscade, traversée en MRAP jusqu'au point de ralliement.

## MRAP, suspension et épave

- **Suspension.** La caisse du MRAP suit le terrain : elle s'incline en tangage et en roulis, et chaque roue débat sur les bosses.
- **Épave.** La roue avant droite est arrachée et gît à côté, la roue arrière gauche est faussée, la caisse s'affaisse. La tourelle bascule, l'arme pique du nez, la porte reste entrouverte et une antenne est tordue.

## MRAP, montée et descente par l'échelle arrière

- Pour monter, les opérateurs marchent jusqu'au marchepied, se mettent dans son axe et grimpent un par un jusqu'à la porte arrière avant de prendre leur place.
- Pour descendre, ils sortent un par un sur le seuil, descendent l'échelle et vont se placer derrière le véhicule. Au débarquement d'assaut, ils filent s'accroupir à l'abri.
- La porte reste ouverte tant que l'échelle est occupée, et le MRAP ne démarre pas pendant ce temps.

## Viper, blindé lourd à coupole

- **Modèle construit en code** (`ViperModel`), d'après la planche et la photo :
  - une caisse avec glacis, coupole vitrée du chef, épaulements, trappe ronde, grilles, rotule, durites et tambours d'admission ;
  - un cou incliné portant des mitrailleuses jumelées en rotule ;
  - une coupole en soucoupe qui tourne, avec des coutures rayonnantes rivetées, une arête au-dessus du nez (fenêtre rouge, capteur), un radôme, des feux de rebord et deux paniers de six roquettes ;
  - trois canons longs dans un berceau qui se règle en site ;
  - deux bras avant à deux roues chacun, qui braquent, et deux essieux arrière à roues jumelées ;
  - un plateau arrière à rambarde, des garde-boue et des feux.
- **Deux livrées** : camouflage numérique désert, comme sur la photo, ou olive, comme sur la planche. Les marques « 444 » et « UNGDF » sont peintes, et le bas de caisse est poussiéreux.
- **Carte d'essai « Essai du Viper »**, sans ennemis. Le Viper y est posé en décor (obstacle), coupole en balayage lent, et un second Viper est en livrée olive.

## Viper conduit et armé

- **Véhicule complet.** Le Viper se conduit comme le Sabre et le MRAP : clic droit pour monter, clic droit au sol pour rouler, menu de bord. Il a huit places, et son équipage est enfermé.
- **Montée par les échelles.** On monte par l'échelle du flanc d'où l'on vient et on redescend par l'échelle, un par un.
- **Armes.**
  - Trois canons de coupole à obus explosifs, à longue portée : la coupole tourne et les canons se lèvent vers la cible.
  - Des mitrailleuses jumelées dans les rotules du cou, une par flanc.
  - Douze roquettes, tirées depuis les paniers de la coupole.
- **Blindage.** Il est très lourd : les balles et les explosions ne lui font qu'une petite part de leurs dégâts.

## Viper, coupole solide

- **Coupole solide.** La coupole du Viper a un corps de collision qui tourne avec elle. Elle arrête les balles, qui abîment le Viper, et elle masque la vue des sentinelles. Un clic dessus désigne le Viper.
- **Fondu sous la coupole.** Quand la coupole cache un opérateur, elle s'estompe, camouflage compris : les matériaux à shader peuvent maintenant s'estomper.

## Viper, suspension et épave

- **Suspension.** La caisse du Viper suit le terrain en tangage et en roulis. Les bras avant pivotent pour poser leur roue de tête, et les autres roues débattent.
- **Épave.** La roue de tête droite est arrachée et gît au sol, son bras s'effondre et une paire arrière est faussée. La caisse s'affaisse, et la coupole bascule, canons vers le sol.

## Viper en mission et dans l'éditeur

- **Mission « Rouleau compresseur ».** Il faut traverser en Viper la vallée de l'embuscade : dix tireurs, une mine, deux IED et trois pick-ups armés, jusqu'au drapeau du ralliement.
- **Éditeur de mission.** Le Viper est dans la palette, catégorie « Extraction et véhicules ».

## Viper, caisse transparente

- **Voir l'équipage.** Avec au moins un opérateur à bord, O rend la caisse du Viper transparente : chaque occupant apparaît à sa place. Un clic gauche le sélectionne, un clic milieu ouvre son menu de bord. O à nouveau rend la caisse opaque, et elle le redevient d'elle-même quand le Viper est vide.

## Viper, caisse découpée autour des occupants

- **Découpe locale.** O ne rend plus tout le Viper transparent : seule la zone au-dessus de chaque occupant et autour de lui s'efface, en pointillé, dans un rayon d'environ 3,8 m. Le reste de la caisse reste opaque.

## Viper, intérieur aménagé

- **Cabine.** Un plancher, un poste de pilotage (tableau de bord, écrans, volant, épiscopes), des baies d'ordinateurs le long des parois et un siège à chaque place.
- **Plateforme des tireurs.** Sous la coupole, on y monte par une échelle. Chaque tireur a son siège et sa console de visée.
- **Éclairage.** La cabine s'éclaire quand la caisse est découpée (O).
- **Sol lisible.** Le plancher est plus clair et les plafonniers plus forts. Un Viper n'est plus estompé à cause de ses propres occupants : l'aménagement n'est plus voilé.

## Viper, rouleau compresseur

- **Écraser.** Le Viper roule droit sur les murets et les caisses bas : ils volent en éclats, il ralentit le temps de les franchir, et le fracas s'entend à 30 m.

## Viper, dégâts progressifs

- **Touché (sous 50 %).** Il fume, roule moins vite, tire moins juste et sa coupole tourne plus lentement.
- **En feu (sous 25 %).** Il brûle sous une fumée noire et perd sa roue de tête droite, qui reste sur place. Il est nettement plus lent, et sa coupole grippe.

## Viper, lance-fumigènes

- **Rideau de fumée.** Depuis le menu de bord, « Fumigènes » entoure le Viper de huit nuages, qui coupent la vue des sentinelles. Il a trois salves.

## Viper, phares de nuit

- **Phares.** De nuit, le conducteur allume ou éteint les phares. Allumés, ils éclairent la piste loin devant, mais les gardes qui les voient à moins de 70 m viennent voir.

## Viper ennemi

- **`EnemyViper`.** Le Viper piloté par l'ennemi suit une route jusqu'au bout sans dévier, en écrasant murets et caisses. Sa coupole tire des obus explosifs sur l'opérateur visible le plus proche, ses mitrailleuses balaient ses flancs de près, et il donne l'alerte. Seules les explosions l'entament (charges, missiles, mines) ; il fume, brûle et perd une roue comme le Viper de l'équipe, puis finit en épave.
- **Mission « Coup d'arrêt ».** Le Viper ennemi descend la vallée vers la base : il faut le détruire avant qu'il n'y arrive, avec quatre charges, le Sabre et ses trois missiles, et deux mines sur la piste.
- **Éditeur de mission.** Entrée « Viper ennemi » (catégorie Ennemis) : on trace sa route point par point ; il remplit l'objectif `viper_destroyed`.
- **Marquages réglables.** Le numéro et le sigle du Viper (`ViperModel.number`, `marking`) peuvent être vidés ; l'ennemi n'en porte pas.

## Viper, équipage assis

- **Posture assise.** Dans le Viper, chaque occupant est assis sur son siège (cuisses à l'horizontale, pieds au plancher) au lieu d'être accroupi devant ; il se relève en descendant.

## Viper, postes de tir pivotants

- **Coupole.** Le siège et la console du tireur de la coupole sont posés sur un plateau tournant : ils suivent la coupole quand elle pivote.
- **Rotules.** Les tireurs des mitrailleuses latérales font face à leur flanc, et leur poste suit leur arme.

## Viper, inscriptions découpées

- **Caisse découpée.** Le numéro et le sigle peints sur le Viper s'effacent avec la coque autour des occupants (O), au lieu de flotter dans le vide.

## Viper, sons

- **Moteur.** Un diesel grave tourne au ralenti dès qu'un conducteur est à bord, et monte en régime quand le Viper roule.
- **Coupole.** Un moteur électrique se fait entendre quand elle pivote.
- **Triple canon.** Chaque obus part avec une détonation lourde et un claquement de culasse, sur notre Viper comme sur l'ennemi.

## Viper, poussière et ornières

- **Sol meuble.** Sur le sable de la vallée (réglage `soft_ground` de la carte) ou dans la neige, le Viper soulève un nuage de poussière en roulant et laisse des ornières qui s'effacent en quelques minutes.
- **Les gardes les remarquent.** Un garde qui voit des ornières fraîches de notre Viper vient voir, et remonte la piste.

## Viper, livrée dans la palette

- **Éditeur de mission.** La palette propose le Viper en sable ou en olive, et de même le Viper ennemi.

## « Coup d'arrêt », dézoom

- **Molette.** Sur la carte « Coup d'arrêt », la molette dézoome jusqu'à 100 m de hauteur de vue (40 m ailleurs), comme sur la carte d'essai du Prometheus : on voit toute la vallée et le Viper ennemi de loin. La vue de départ est un peu plus large (30 m), la caméra est reculée à 200 m et les ombres portent jusqu'à 400 m.

## Dézoom de la carte réglable

- **Configuration.** Nouvelle section « Carte » : une barre règle le dézoom maximal de la molette, de 40 m (comme avant) à 200 m de hauteur de vue. Sur toutes les cartes, on peut ainsi voir tout le terrain d'un coup ; une carte qui dézoomait déjà plus loin garde sa limite.

## Opérateurs, corps et visages plus fidèles

- **Corps sculpté.** Le buste, les bras et les jambes ne sont plus des cylindres empilés : bassin et fessiers, taille, cage thoracique, pectoraux ou poitrine, omoplates, trapèzes qui descendent du cou vers les épaules, deltoïdes, biceps, mollets, et la cambrure du dos de profil. Homme et femme ont leurs propres proportions : épaules et taille plus étroites, hanches plus larges et cuisses plus pleines chez une opératrice.
- **Tête aux proportions réelles.** La tête est plus étroite et un peu plus petite (environ 17 × 23 × 20 cm, 7,8 hauteurs de tête pour le corps), sur un cou plus épais. Le casque, les cheveux et les lunettes suivent.
- **Visage.** Arcade sourcilière, pommettes, museau, menton et angle de la mâchoire (plus marqués chez un homme) ; lèvres dessinées (arc de Cupidon, lèvre inférieure plus charnue) ; oreilles avec ourlet et lobe ; sourcils posés sur la peau.
- **Cheveux.** La chevelure épouse le crâne jusqu'à une ligne d'implantation nette (front, tempes, pattes chez un homme, nuque), au lieu d'un bol posé sur la tête. La crête suit le milieu du crâne, côtés rasés.
- **Équipement ajusté.** Le ceinturon, la sangle ventrale du gilet, la ceinture du gilet des gardes et le bas du blouson suivent maintenant la taille et les hanches au lieu de faire un tonneau ; la boucle, les porte-chargeurs du ceinturon et la trousse de soins s'y appuient. Les poignets nus des civils sont plus fins, comme la manchette des gants.

## MRAP, poussière et ornières

- **Comme le Viper.** Sur sol meuble (sable de la vallée, neige), le MRAP soulève un nuage de poussière en roulant et laisse des ornières, une par rangée de roues, qui s'effacent en quelques minutes.
- **Les gardes les remarquent.** Un garde qui voit des ornières fraîches du MRAP vient voir et remonte la piste. Il repère aussi mieux celles qui passent juste devant lui, pour le Viper comme pour le MRAP.

## Opérateurs, gilet porte-plaques

- **Plaques galbées.** Les plaques avant et arrière épousent la courbure du buste, sans le traverser, au lieu d'être des boîtes droites ; les coins du haut de la plaque avant sont échancrés pour dégager les épaules.
- **Détails.** Bretelles rembourrées qui passent sur les trapèzes, trois porte-chargeurs à rabat qui suivent le galbe, poche utilitaire, écusson ; dans le dos, rangées de sangles et poignée de traction.

## Mains nues plus fines

- **Civils et tenues civiles.** Les mains nues (VIP, otages, opérateurs en costume ou en tenue décontractée) ne reprennent plus la forme d'un gant : paume plus mince, doigts plus fins et plus longs (auriculaire plus court), jointures sur le dos de la main, ongles au bout des doigts et du pouce.

## Plis du tissu selon la posture

- **Au creux des articulations.** Quand un genou, une hanche ou un coude se plie (accroupi, assis, en visée), le tissu fait des plis derrière le genou, à l'aine et au creux du coude ; jambes et bras tendus, ils disparaissent.

## Gardes de toutes corpulences

- **Plus de jumeaux.** Chaque garde tire une corpulence parmi cinq : mince, moyen (le plus fréquent), trapu, grand ou costaud avec du ventre. Le buste et les membres s'élargissent ou s'affinent, la taille varie de 96 à 105 %, et le gilet à chargeurs se cale sur le ventre. Un même garde garde la même silhouette d'une partie à l'autre, comme son visage.

## Expressions des visages

- **En visée**, l'opérateur ou le garde ferme l'œil gauche et fronce les sourcils.
- **En courant chargé** (palier de charge moyen ou lourd, ou un corps sur les épaules), il grimace : sourcils froncés, lèvres étirées et serrées, yeux plissés.
- **Le garde qui donne l'alerte** crie : mâchoire tombante, bouche grande ouverte en ovale et sourcils levés pendant un peu plus d'une seconde.

## Mission « Pont du Prometheus » (10.12 j)

- **Échelle du Prometheus confirmée** : 111 m de long (1 unité de la maquette = 20 m).
- **Nouvelle mission jouable à sa taille**, sur un plateau désertique de 400 m de côté, de nuit :
  - **Insertion.** Le vaisseau arrive par l'ouest avec l'équipe et un Sabre dans sa soute, se pose au sud-ouest et descend sa plateforme.
  - **Objectifs.** Détruire le groupe électrogène du dépôt ennemi, au nord-est (les lampadaires s'éteignent), et faire sauter le dépôt de carburant, à l'écart à l'est. Alpha porte deux charges, Charlie une.
  - **Opposition.** Treize gardes : portes, groupe électrogène, un officier qui bavarde devant le quartier général, deux patrouilles dans la base, une sentinelle et un chien au dépôt de carburant, un poste avancé et une patrouille dans la plaine, un dormeur à la caserne. Un pick-up armé fait le grand tour et les sentinelles se signalent par radio.
  - **Extraction.** Retour au vaisseau, toute l'équipe à bord et un opérateur au poste de pilotage, puis « Partir ». La mission échoue si le Prometheus est détruit.

## Tests du Viper (10.15 m)

- **Nouveau fichier `tests/gameplay/test_viper.gd`** :
  - montée et descente par l'échelle, et refus quand les huit places sont prises ;
  - coupole : un tir venu d'en haut s'arrête sur son corps de collision, qui masque la vue, abîme le Viper (blindage compris) et tourne avec elle ;
  - caisse découpée (O) : équipage montré puis caché, refus sur un Viper vide, retour à l'opaque quand le dernier occupant descend, effet limité aux Viper occupés ;
  - épave : équipage éjecté et blessé, plus de découpe ni de montée, plus de dégâts encaissés ; paliers de dégâts avant l'épave ;
  - « Rouleau compresseur » : l'objectif du ralliement se remplit au drapeau, et pas au départ.

## Osprey, battement des proprotors (10.11 d)

- **Disques qui s'inclinent.** En mode hélicoptère, les disques des proprotors de l'Osprey devancent le fuselage quand il change d'assiette et reculent avec la vitesse ; chaque pale bat pour suivre le plan du disque, et le flou des rotors s'incline avec lui. En mode avion, ils restent droits. L'Osprey ennemi des renforts en profite aussi.

## Équipages des appareils vivants (10.11 c)

- **Regard.** Pilotes et chefs de bord tournent la tête de temps en temps vers un autre point de leur secteur ; en vol, ils regardent aussi vers le sol.
- **Blessures.** En vol, une balle qui frappe la coque près d'un membre d'équipage peut l'atteindre : il sursaute, puis il est tué au coup suivant. Si tous les pilotes sont tués, l'appareil est abattu.
- **Évacuation.** Quand l'appareil devient une épave au sol, l'équipage survivant sort et court s'accroupir à l'écart, face à l'épave.

## Appareil ennemi de renforts (10.11 a)

- **Livrée ennemie.** L'Osprey ou le DAP qui amène des renforts ennemis est maintenant sable, sans numéro de queue ; cette livrée est aussi au choix des appareils dans l'éditeur.
- **Vulnérable.** Sa coque arrête les balles et la vue. Il encaisse les tirs comme un appareil du joueur, et une explosion contre la coque le détruit. Abattu en vol, il tombe, explose et brûle : les soldats encore à bord ne débarquent pas.
- **Survol du relief.** Son approche se relève au-dessus des obstacles qu'elle croise au lieu de les traverser.
- **Sauvegarde rapide.** Une sauvegarde faite pendant son vol le remet en vol au même point au chargement, avec les soldats déjà débarqués au sol.

## Renforts en Mantis (10.11 b)

- **Nouvel appareil de renforts.** Les renforts (`Reinforcements`) peuvent arriver en Mantis : il se pose au point des renforts, ses soldats descendent par l'ascenseur et prennent position autour de la cible. La radio ennemie annonce sa pose.

## Mantis, renforts sauvegardés (10.5 f)

- **Sauvegarde rapide.** Les soldats débarqués par un Mantis reviennent au chargement tels qu'ils étaient : morts, blessés, ligotés ou déplacés, au lieu d'être recréés vivants à leur poste.

## Mantis, assiette en vol (10.5 h)

- **Assiette.** Le Mantis ne vole plus à plat : il pique du nez en partant, garde un léger piqué en croisière et se cabre à l'arrondi de l'arrivée, avant de descendre à plat. Ce qui est dans la soute suit.

## Mantis ennemi, feu et départ (10.5 e)

- **Sous le feu.** Le Mantis des renforts encaisse balles et explosions : il fume à mi-structure et, abattu en approche, tombe avec ses soldats ; l'épave reste, calcinée et en feu. Les messages radio ennemis annoncent qu'il est touché puis abattu. Le Mantis à voler reste intact.
- **Départ à vide.** Ses renforts débarqués, il remonte sa plateforme et repart 25 s plus tard (réglable : `departs_after_unload`), sauf si un opérateur est à bord ou dessous.
- **Sauvegarde rapide.** Structure, épave (à sa place) et départ sont gardés.

## Mantis, lampes (10.5 b)

- **Lampes.** Les plafonniers de la soute et le feu de la porte latérale comptent comme des lampes : la nuit, ils exposent l'opérateur qui passe dessous ; une balle les brise (un garde vient changer l'ampoule), et la sauvegarde rapide s'en souvient. L'épave d'un Mantis abattu est éteinte.

## Mantis, parking de la soute (10.5 d)

- **Places de parking.** La soute du Mantis a quatre places peintes au sol : une large à l'avant pour l'hexapode, trois sur les côtés pour les Sabre, l'allée du milieu restant libre.
- **Rangement automatique.** Un véhicule envoyé dans la soute va à la place libre la plus proche à sa taille et s'y range de lui-même : l'hexapode passe toujours, même un Sabre déjà garé.

## Mantis, cabine de pilotage (10.5 c)

- **Cabine.** La tête du Mantis est une cabine praticable : porte dans la cloison avant de la soute, poste de pilotage à écrans, deux sièges face au nez, banquettes d'équipage, plafonnier. Son dessus s'efface en coupe quand un opérateur y entre ; elle compte comme à bord (décollage, passagers).
- **Journal de bord.** Nouvel objectif `logbook` (`logbook_objective` du Mantis) : un opérateur qui passe au poste de pilotage prend le journal ; la sauvegarde rapide s'en souvient.

## Portrait, munitions de l'arme rangée (5.3 c)

- **Deux armes.** Le portrait d'un opérateur montre, en petit à côté des munitions de l'arme en main, celles de l'arme rangée (« sec. 8/16 », ou « princ. 10/20 » arme de poing en main).

## Obus de 40 mm reconnaissables en vol (5.3 e)

- **Apparence par type.** Les obus du M320 volent dans l'axe de leur trajectoire, avec une bande de couleur et une traînée propres à leur type : explosif olive à bande jaune et traînée grise, fumigène clair à bande blanche et traînée blanche, lacrymogène gris à bande rouge et traînée jaunâtre.

## Gestes de pose d'une charge et de soin (5.3 a)

- **Charge.** L'opérateur qui pose une charge se penche, mains au sol devant lui, et tapote le détonateur.
- **Soins.** Il tend les mains vers le blessé et enroule le pansement ; sur lui-même, il bande son propre avant-bras.

## Effet visuel du soin (5.3 d)

- **Croix vertes.** À la fin des soins, des croix vertes lumineuses montent autour du blessé, visibles même derrière un obstacle.

## Grenade qui rebondit et roule (5.3 b)

- **Relief.** Une grenade à main (explosive, fumigène, assourdissante) rebondit à la chute puis roule : un mètre environ sur le plat, elle dévale une pente, ricoche contre un mur et tombe d'un rebord avant d'éclater.

## Sauvegarde rapide : lampe du HK45 (7.14 a)

- **Lampe.** La lampe de l'arme de poing revient allumée si elle l'était.

## Sauvegarde rapide : missions des gardes, aube, retour au poste (7.14 b, c)

- **Missions.** Un garde parti changer une ampoule, prendre la relève ou voir un poste muet reprend sa mission au chargement, et la mène à bout (ampoule changée, relève faite, fouille).
- **Aube.** Les annonces de l'aube déjà faites ne sont pas rejouées, ni le lever du jour.
- **Retour au poste.** Un garde posté qui rentrait à pied le fait toujours après un chargement.

## Jour et nuit qui basculent en cours de mission (7.15)

- **Véhicules et appareils.** À l'aube et au crépuscule, le Sabre, l'hexapode, le MRAP et le Viper passent en conduite de jour ou de nuit, l'avion ennemi allume ou éteint son projecteur, le convertible ses feux.
- **Lampes.** Les lampadaires et les plafonniers du Mantis sont éteints le jour et s'allument à la nuit tombée.

## Coupe dans l'éditeur (8.8)

- **Case « Coupe ».** Dans la section Carte du dock, elle efface dans la vue 3D le toit des bâtiments et du Mantis (soute et cabine) et les étages des immeubles au-dessus de l'étage choisi pour l'outil Plan : on voit où l'on pose. Rien n'est enregistré.
- **Vérification.** Scénario `tools/editor_check/cut.gd`.

## Modèle du lance-grenades MGL

- **Modèle.** Milkor M32A1 en teinte sable, relevé sur la vue de profil des références (`CommandoAsset/weapons/mgl`) : tube à bouche renforcée, garde-main à quatre rails et poignée verticale, barillet de six chambres en lobes entre deux flasques, tige supérieure, viseur à réflexion sur rail, carcasse arrière avec pontet, poignée pistolet, crosse télescopique. Main gauche sur la poignée verticale (`MGL_LEFT_GRIP`). Construit par `SoldierModel` pour l'arme `mgl`.

## Lance-grenades MGL en arme principale

- **Arme.** « Lance-grenades MGL (M32A1) » dans l'écran Opérateurs : barillet de six obus explosifs de 40 mm (12 en réserve), portée 35 m, rechargement de 6 s, 6 kg. Chaque coup est un obus qui éclate à l'impact, d'autant plus écarté du point visé que le tir est long.
- **Règles.** Pas de tir à moins de 6 m (« Trop près : l'obus ne s'armerait pas ») ; le tir libre ne part qu'un obus. Les obus fumigènes et lacrymogènes emportés se tirent au MGL, sans M320 ni son poids. Lunette thermique posée sur le rail du garde-main.

## Cible du lance-grenades MGL

- **Tir sur un point.** En tir libre, le MGL vise n'importe quel point de la carte. Une cible au sol (cercle de souffle de l'obus et croix) suit le curseur : verte si l'opérateur l'atteint d'où il est (6 à 35 m), rouge sinon ; hors de portée, le tir est refusé (« Hors de portée » ou « Trop près »).

## Tenue Multicam

- **Motif.** Camouflage « Multicam » (`GearCatalog.multicam_image`) relevé sur les photos (`CommandoAsset/military/multicam`) : fond kaki fondu du clair au verdâtre, grandes taches olive et brunes aux bords doux, petites brindilles brun foncé étirées en hauteur, éclats crème ; plaqué plus grand que les autres motifs.
- **Tenue.** « Multicam » dans l'écran Opérateurs, militaire : chemise, pantalon, gilet et couvre-casque en Multicam, cagoule cache-cou, casque audio et rails coyote, lunettes balistiques enveloppantes à verres rouges, rangers coyote.
- **Protections et accessoires.** Protège-cou fixé au gilet (col rembourré jusqu'au menton, bavette et écusson), protège-bras rembourrés avec leurs écussons (drapeau basse visibilité, bandeau d'unité, écussons ronds), protection d'entrejambe sous la boucle, ceinturon de combat rembourré (porte-chargeurs de pistolet, poche utilitaire, poche de vidage), poche radio et antenne, chargeurs coyote qui dépassent des porte-chargeurs ouverts, écussons cousus sur la plaque, montre, gants renforcés (coques des jointures), écussons du casque.


## Escalier escamotable du Mantis

- **Modèle.** La passerelle de la porte latérale (arrière gauche) devient un vrai escalier : palier au seuil, deux volées de seize marches horizontales en caillebotis à nez jaunes entre deux limons, mains courantes jaunes à montants, charnières et patins au pied.
- **Escamotage.** Au décollage (vol de l'équipe ou départ du Mantis de renforts), l'escalier rentre en 5 s : mains courantes couchées sur les marches, volée du bas repliée sous celle du haut, mise à plat sous le seuil, puis il coulisse dans sa soute sous le plancher ; la trappe de la soute se relève et la porte coulissante de la soute se ferme. Le Mantis de renforts arrive escalier rentré et porte fermée, et fait l'inverse une fois posé. On n'y marche qu'une fois sorti.

## Cinématique d'ouverture : insertion par l'Osprey

- **Scène.** « Convoi de nuit » s'ouvre sur une insertion de nuit d'une trentaine de secondes, vue aux jumelles : l'Osprey arrive en rase-mottes, nacelles basculées, et passe au-dessus de la caméra ; dans la soute, sous la lumière rouge, Alpha, Bravo et Charlie attendent sur les banquettes puis se lèvent, la rampe s'ouvre ; l'appareil arrondit, pivote et se pose dans la poussière ; les opérateurs dévalent la rampe et courent un par un jusqu'à leur place, où ils mettent un genou à terre ; l'Osprey referme la rampe et repart vers le sud ; la caméra s'élève au-dessus de l'équipe, fondu, et la partie commence. Bandes noires, titre de la mission et heure, échanges radio en sous-titres, coupes au noir entre les plans.
- **Commandes.** Échap passe la cinématique. Option « Cinématique d'ouverture » (Options) pour ne plus la voir.
- **Pour une autre carte.** Poser un nœud `IntroCinematic` à l'endroit où l'Osprey se pose (nez vers -Z, rampe vers l'équipe) ; l'équipe court jusqu'à ses places de départ.

## Cinématique éditable dans l'éditeur Godot

- **Dans la scène.** Le trajet de l'Osprey (points `CinematicKey` sous `Approach` et `Departure` : position, cap, instant), les plans de caméra (`CinematicShot`, des `Camera3D` sous `Shots` : début, cible suivie, travelling vers un enfant `End`, focale, tremblement, plan à bord), les moments clés, le titre et les sous-titres (`CinematicLine`) se règlent dans l'éditeur. Voir `MISSION_EDITOR.md`.
- **Aperçu.** Curseur de temps, « Lire » et « Arrêter » dans l'inspecteur : appareil, rampe et silhouettes des opérateurs placés à l'instant voulu, trajet tracé en jaune, image du plan dans la caméra `Camera`.
- **Correction.** Le nœud de « Convoi de nuit » était tourné à l'envers (rampe à l'opposé de l'équipe, qui contournait l'appareil) : la rampe regarde maintenant l'équipe, l'appareil arrive par le nord.

## Banquettes de l'Osprey élargies

- **Banquettes.** Assise de 56 cm au lieu de 38 ; les places du jeu reculent de 14 cm vers l'allée (accroupis, deux opérateurs face à face ne se touchent pas).
- **Cinématique.** Assis sur la banquette, les opérateurs avancent les pieds vers l'allée : bassin sur l'assise, sac à dos contre le dossier, plus dans la carlingue. Places en quinconce le long de la soute.

## Générique au lancement et hangar derrière le menu

- **Générique.** Au lancement du jeu, à l'aube : un Osprey file en rase-mottes dans une vallée désertique, passe au-dessus de la caméra, ralentit en basculant ses nacelles et s'immobilise face au soleil levant ; le titre s'inscrit, fondu vers le menu. Une fois par lancement ; Échap, Entrée ou un clic le passent ; option « Générique au lancement du jeu ». Scène `scenes/ui/opening_credits.tscn` (scène principale), réglable dans l'éditeur comme la cinématique d'ouverture.
- **Hangar.** Derrière le menu, un hangar de nuit : l'Osprey rampe ouverte, les trois opérateurs dans leur tenue de l'écran Opérateurs ; l'un recharge et épaule son arme, l'un est assis sur une caisse et suit des yeux le troisième, qui fait les cent pas. Lampe de travail, néons, caméra qui glisse lentement. Le menu passe à gauche, sur un voile sombre. Option « Hangar animé derrière le menu ». Scène `scenes/ui/menu_hangar.tscn` : caméra, cible, appareil et places des opérateurs se déplacent dans l'éditeur.
- **Cinématique.** L'appareil entre dans le champ à sa vitesse (nacelles et vitesse réglées pour le premier tronçon) ; sans équipe, elle sert au générique ; taille et place du titre réglables.

## Cinématique d'ouverture de « Nuit sans lune »

- **Insertion en stationnaire.** Nouvelle fin `HOVER` de la cinématique : l'appareil arrive, l'équipe se lève et attend face à la rampe ouverte, la main est rendue en vol stationnaire, au moment du rappel. La cinématique se cale sur le vrai appareil d'insertion (place, hauteur, cellule, livrée), masqué pendant la scène.
- **Toutes les cellules.** La cinématique montre la cellule choisie (`airframe` : quadrirotor, Osprey, DAP) ; places, allée et course se déduisent du modèle.
- **Quadrirotor.** Le dessus du carénage bas, qui traversait la soute à hauteur de taille, est retiré (invisible de l'extérieur).
- **Aperçu dans l'éditeur.** Les silhouettes prennent leur pose (assises, debout) à l'instant montré.

## Transmission d'état-major

- **Pendant le chargement.** Après « Lancer la mission », un message chiffré de l'état-major se tape lettre à lettre (opération, date et heure H, objectifs, autorisation), à côté de la vue satellite de la carte, verdie, qui zoome lentement sous un réticule ; la barre de réception suit le chargement, lignes de balayage, grésillement radio au début et à la fin. On entre dans la mission quand le message est lu et la carte chargée.
- **Passer.** Échap, Entrée ou un clic tapent d'un coup le reste du message, puis ferment la transmission une fois la mission chargée.
- **Texte.** Tiré des informations de la mission : chaque mission a sa transmission. Option « Transmission d'état-major avant les missions ».

## Compte rendu d'opération

- **Fin de mission.** L'écran de fin devient un compte rendu de l'état-major, sur le terminal de la transmission du départ (texte vert à chasse fixe, tapé lettre à lettre) : résultat et message, objectifs remplis ou manqués (bonus compris), chronologie (heure H, heure de fin, durée, première alerte générale, alerte maximale), état de chaque opérateur (indemne, blessé, tué, points de vie), bilan (ennemis tués et assommés, fois où l'équipe a été repérée, corps découverts, tirs et précision).
- **Appréciation de l'état-major.** « Fantôme » (ni alerte, ni mort, ni repérage), « Chirurgical » (sans alerte générale ni perte), « Bruyant mais efficace » (réussie malgré l'alerte générale ou une perte), « À revoir » (échec), avec un mot du commandement.
- **Commandes.** Échap ou un clic sur le texte le tapent d'un coup ; boutons inchangés (recommencer, continuer à jouer, menu).

## Records des missions

- **Records.** Chaque réussite est enregistrée par mission (`user://records.cfg`) : meilleure appréciation, meilleur temps, nombre de réussites. Le compte rendu annonce « NOUVEAU RECORD » (appréciation, temps).
- **Menu.** Une mission réussie porte un insigne à côté de son titre : étoile, meilleure appréciation (couleur de l'or pour « Fantôme » au gris pour « À revoir ») et meilleur temps ; le nombre de réussites en infobulle.

## Carte du compte rendu

- **Vue satellite rejouée.** À droite du compte rendu, la vue de dessus de la mission, verdie : le trajet de chaque opérateur se dessine peu à peu à sa couleur (départ, point d'arrivée), puis apparaissent les ennemis neutralisés (croix rouge : tué, jaune : assommé) et les endroits où l'équipe a été repérée (cercles rouges). Légende sous la carte.

## Départ de l'appareil d'extraction

- **Scène de départ.** Après une extraction réussie par appareil, une scène de 7 s précède le compte rendu : l'appareil, équipe à bord, prend de la vitesse et s'éloigne en couchant ses nacelles ; plan large du côté, puis plan de poursuite, bandes noires, bruit des rotors, fondu au noir. Échap la passe.

## Cliquetis du téléscripteur

- **Son de frappe.** Les lettres de la transmission d'état-major et du compte rendu de fin s'affichent au cliquetis discret d'un téléscripteur (son généré, rien sur les espaces et retours à la ligne, une frappe toutes les 30 ms au plus).

## Bruit de moteur des véhicules

- **Moteurs.** Le Sabre, le MRAP, les voitures de la circulation et les pick-up ennemis font entendre leur moteur : au ralenti quand il tourne à l'arrêt, plus fort et plus aigu à mesure qu'ils prennent de la vitesse, éteint en fondu quand on le coupe. Le Sabre et le pick-up ont un moteur à essence (nouveau son généré), le MRAP le diesel du Viper, les voitures un moteur plus discret.
- **Quand il tourne.** Sabre et MRAP : avec quelqu'un au volant ou laissés au ralenti ; pas dans une soute ni en épave. Pick-up : tant qu'il n'est pas détruit. Voitures : toujours.

## Bruit des rotors en vol

- **Convertible ennemi.** Le convertible ennemi en patrouille (« Blackout », « Nuit sans lune ») fait entendre ses rotors, en boucle, comme les appareils de l'équipe : on l'entend venir avant de voir son cercle de détection.
- **Tous les convertibles.** Le son des rotors ne dépend plus du vol réaliste : toute cellule dont les rotors tournent s'entend.

## Générique en ville

- **Décor urbain.** Le générique du lancement passe de la vallée désertique à une grande ville à l'aube : l'Osprey file à hauteur des toits au-dessus d'un boulevard bordé d'immeubles et de tours (béton, enduit, brique ; fenêtres qui reflètent le ciel, quelques-unes encore allumées), d'arbres sur le terre-plein, de réverbères allumés et de voitures garées ; il s'immobilise au bout de l'avenue, face au soleil qui se lève sur le fleuve, et le titre s'inscrit. Trajet et plans inchangés.

## Immeubles du générique plus réalistes

- **Volumes.** Hauteurs en étages entiers ; tours en socle, fût en retrait et couronnement plus étroit, avec antenne ; certains immeubles ont leurs deux derniers étages en retrait ; corniches de pierre ou acrotères métalliques.
- **Façades.** Quatre styles : habitation (fenêtres percées à encadrement, meneau et appui), bureaux (bandeaux vitrés à meneaux entre allèges de béton), brique (fenêtres étroites sous linteau de pierre), mur-rideau des tours (verre bleuté du sol au plafond). Rez-de-chaussée en vitrines sous un bandeau d'enseigne. Fenêtres calées sur les angles, rideaux et stores à certaines, ombre du linteau, pied des façades plus sale.
- **Toits.** Locaux des machines, climatiseurs, réservoirs d'eau sur pieds.

## Générique en début de soirée

- **Lumière.** Le générique passe de l'aube au début de soirée : soleil bas et voilé au bout du boulevard, au-dessus du fleuve, qui n'éclaire plus que doucement ; ciel bleu profond, horizon orangé du côté du soleil et mauve ailleurs ; brume plus sombre. Bien des fenêtres et la plupart des vitrines sont déjà allumées.
- **Nuages.** Ciel nuageux : nuages dorés du côté du soleil, gris-bleu ailleurs, liserés lumineux face au couchant ; ils se reflètent dans les vitres et le fleuve.
- **Soleil.** Halo réduit sur le plan du titre : disque plus petit et moins éclatant, lueur du ciel autour de lui plus faible ; la lueur de l'image ne touche plus que les fenêtres et les réverbères.

## MH-60L DAP dans le générique

- **Escorte.** Un MH-60L DAP gris (« 07 ») escorte l'Osprey pendant tout le générique : à sa gauche, un peu en arrière et plus haut, entre les immeubles, puis en stationnaire à ses côtés au moment du titre. Assiette et rotors suivent son vol, avec son propre bruit de rotor.
- **Escortes de cinématique.** Toute cinématique d'ouverture peut recevoir des appareils d'escorte : nœuds `CinematicEscort` sous `Escorts` (cellule, livrée, numéro, retard sur le trajet ; décalage donné par leur position dans le repère de l'appareil de tête), visibles dans l'aperçu de l'éditeur.
- **Bruit du DAP.** Le DAP du générique se fait entendre malgré l'Osprey, plus proche de la caméra : bruit de rotor plus fort (+6 dB) et claquement de ses pales. Volumes réglables sur chaque escorte (`rotor_boost_db`, `blade_slap_db`).
- **Second DAP.** Un second DAP (« 12 ») vole à droite de l'Osprey, plus près de lui que le premier (10 m) et plus haut, pour garder 12 m entre ses pales et les façades au début du boulevard.
- **Plan du titre.** Caméra reculée dans l'axe du boulevard et focale resserrée : l'Osprey et ses deux DAP sont cadrés ensemble au-dessus du titre, le soleil couchant et le fleuve à droite.

## Générique : feux des appareils

- **Feux de navigation.** Dans le générique, l'Osprey et les deux DAP volent tous feux allumés : feux de position rouge, vert et blanc, feux anticollision rouges dessus et dessous qui clignotent une fois par seconde (décalés d'un appareil à l'autre), stroboscope blanc en double éclat. Option `aircraft_lights` de la cinématique (éteints par défaut : vol tactique de nuit des missions).

## Générique : la formation se défait au titre

- **Rupture de formation.** Pendant le titre, les deux DAP quittent l'Osprey en stationnaire : le premier vire à gauche en montant, le second à droite, chacun en cinq secondes environ ; l'Osprey reste seul face au couchant.
- **Escortes.** `CinematicEscort` reçoit une rupture de formation réglable : instant (`break_time`), durée, décalage d'arrivée et virage ; l'assiette suit le mouvement.

## Générique : souffle des rotors

- **Arbres.** Sous l'Osprey et les DAP, les arbres du terre-plein ploient en s'écartant de l'appareil, pied fixe, avec un frémissement ; d'autant plus que l'appareil est proche et bas.
- **Feuilles et papiers.** Ils s'envolent de la chaussée sous chaque appareil qui survole le boulevard assez bas, tourbillonnent et retombent ; effacés à l'approche de la caméra.

## Générique : circulation sur le boulevard

- **Circulation.** Des voitures de couleurs variées roulent dans les deux sens sur le boulevard, phares blancs et feux arrière rouges allumés ; elles gardent leurs distances et s'arrêtent quand un appareil passe bas juste devant elles, puis repartent.

## Générique : descente en rappel sur un toit

- **Fin du générique.** L'Osprey quitte le boulevard et s'immobilise au-dessus du toit d'un immeuble de brique au bord du fleuve, nacelles à la verticale et train rentré ; la rampe s'ouvre, la corde tombe de dessous la queue. Les trois opérateurs descendent l'un après l'autre, courent à leur place et s'y mettent un genou à terre, en joue. Le titre apparaît sur ce dernier plan.
- **Plans.** Arrivée vue du coin du toit, corde vue d'en bas, plan large du toit, puis l'équipe prête au premier plan, l'Osprey et un DAP en stationnaire au-dessus ; durée portée à 32 s.
- **Opérateurs.** Ce sont ceux de l'équipe (visage, corps, couleurs), en tenue d'assaut complète quelle que soit leur tenue du moment : treillis, casque balistique à JVN relevées, cagoule, casque radio, porte-plaques, sac, genouillères, arme longue (`OperatorProfile.assault_kit`).
- **Cinématique.** Troisième fin `FAST_ROPE` (corde, glissade, places marquées par le nœud `Team`) ; option `gear_up` (train rentré pendant tout le vol) ; deux points de passage à la même place font un stationnaire, rejoint à vitesse nulle.
- **Ville.** Un immeuble repère remplace l'îlot tiré au hasard à cet endroit : toit plat sombre, acrotère, cage d'escalier et climatiseurs côté fleuve.

## Générique : feux d'obstacle

- **Feux d'obstacle.** Les tours portent un balisage rouge en haut de leur mât et à deux angles de leur couronnement ; tous les feux clignotent ensemble (0,8 s allumés toutes les 1,5 s).

## Générique : enseignes, pont, bateau, pigeons

- **Enseignes lumineuses.** Une boutique sur deux a son enseigne au néon (rouge, bleu, ambre, vert ou blanc) dans le bandeau au-dessus de la vitrine.
- **Pont.** Un pont de pierre franchit le fleuve dans l'axe d'une rue : tablier sur piles, parapets, lampadaires allumés.
- **Bateau.** Un bateau de croisière fluviale, rouf éclairé et feu de mât, remonte lentement le fleuve.
- **Pigeons.** Posés sur l'acrotère de l'immeuble du rappel, ils s'envolent en battant des ailes quand la formation approche.

## Générique : voitures détaillées

- **Six gabarits.** Berline, citadine, SUV, fourgon utilitaire, pick-up et taxi (`CarModel`), garés le long des trottoirs ou dans la circulation, de couleurs variées (taxis noirs à lumineux allumé, utilitaires surtout blancs).
- **Détails.** Caisse profilée à épaule marquée, pare-brise et lunette inclinés, vitres sombres et montants noirs, passages de roue, pneus et jantes en alliage à cinq branches, phares qui tournent sur l'aile, clignotants, calandre chromée à lames, boucliers, plaques, feux arrière et troisième feu stop, rétroviseurs, poignées, lignes des portes, essuie-glaces, pot d'échappement ; barres de toit et protections du SUV, vitres des portes arrière du fourgon, benne bâchée du pick-up.
- **Feux.** Phares et feux allumés sur les voitures qui roulent, éteints sur les voitures garées.

## Générique : nuages qui dérivent

- **Nuages.** Ils dérivent lentement avec le vent, les petits détails un peu plus vite que les grandes masses (dérive dans le shader du ciel ; le reflet du ciel n'est pas recalculé à chaque image).

## Générique : plan cockpit et travelling le long des façades

- **Plan cockpit.** Vue du pilote de l'Osprey entre les tours, vitrage transparent pendant le plan : planche de bord avec quatre écrans (horizons artificiels, cartes), bandeau d'alarmes, compas de secours, console à écrans de navigation, manches, leviers de poussée, palonniers, panneau de plafond. Ces instruments sont aussi ceux de l'Osprey en jeu.
- **Travelling latéral.** Caméra au pied des façades, en contre-plongée, qui glisse le long du trottoir pendant que la formation passe au-dessus ; reflets de l'écran dans les vitres (réflexions en espace écran).
- **Plan depuis un toit.** Réalisé par la nouvelle fin : arrivée de la formation vue du coin du toit, puis l'équipe en joue au premier plan.
- **Montage.** Rase-mottes, poursuite, cockpit, travelling, conversion, puis la fin sur le toit.

## Générique : son et titre

- **Ambiance de ville (4.1).** Rumeur de la circulation, klaxons lointains, sirène qui passe ; elle s'efface quand la formation arrive (`CreditsSound`, sons générés au lancement).
- **Échanges radio (4.2).** Six messages sous-titrés entre Dagger 21 (l'Osprey), Venom 07 et 12 (les escortes) et Alpha au sol, chacun ouvert par un grésillement (`CinematicLine.radio`).
- **Nappe musicale (4.3).** Drone grave (bus Musique) qui monte jusqu'au titre, voix aiguës dans les dernières secondes, coup sourd à l'apparition du titre.
- **Titre (5.1).** « COMMANDO » s'écrit lettre à lettre, puis un reflet doré le traverse (`IntroCinematic.title_reveal`) ; sous-titres « Infiltration tactique en temps réel » puis « Un jeu du Sanglier des Ardennes ».

## Osprey : perche de ravitaillement hors du poste

- La perche de ravitaillement en vol traversait le poste de pilotage (son carénage était à l'intérieur du nez) : elle est maintenant plaquée contre le flanc droit, à l'extérieur. Le plan cockpit du générique est pris du siège de gauche.

## Voitures de la circulation détaillées

- Les voitures civiles des niveaux (`TrafficCar`) prennent les modèles du générique : berline, citadine, SUV, fourgon, pick-up ou taxi, tirés de la graine de chaque voiture, roues qui tournent.
- Leur encombrement suit le gabarit : la caisse arrête toujours le regard d'un opérateur accroupi ou couché ; derrière un SUV, un fourgon ou un pick-up, un opérateur debout est caché lui aussi (il dépasse d'une berline ou d'une citadine).

## Cinématique de sortie (6.1, 6.8, 6.9)

- **Exfiltration.** Quand on quitte le jeu (« Quitter » au menu ou en mission, après confirmation), une cinématique de 27 s : l'Osprey posé sur le toit du générique, rampe ouverte, les escortes en couverture ; les trois opérateurs quittent leur poste l'un après l'autre, remontent la rampe et s'assoient ; vue de la soute pendant que la rampe se referme ; décollage, conversion, départ vers le soleil couchant avec les escortes ; titre sur le toit vide, « Merci d'avoir joué ». Le jeu se ferme à la fin.
- **Radio.** Quatre messages sous-titrés, jusqu'à « Ici Dagger 21. Mission terminée. Fin de transmission. »
- **Déclenchement.** Option « Cinématique en quittant le jeu » (cochée par défaut) ; Échap la passe et ferme le jeu aussitôt. Une fermeture de la fenêtre ne la joue pas.
- **Nouvelle fin `BOARDING`** de `IntroCinematic` : l'équipe embarque au lieu de débarquer.

## Cinématique de sortie : soute et toit vide (6.2, 6.5)

- **Dans la soute.** Plan pris de l'avant de la soute : les opérateurs montent et s'assoient sous la lumière rouge, la rampe se referme sur la ville.
- **Le toit vide.** Les pigeons, partis à l'arrivée de l'appareil, reviennent se poser sur le parapet au premier plan pendant que la formation s'éloigne et que le titre apparaît (`OpeningCredits.birds_return`).

## Cinématique de sortie : bilan de campagne (6.6)

- **Bilan des opérateurs.** Chaque opérateur garde dans son profil le nombre de missions jouées jusqu'au bout, de missions réussies, et sa meilleure appréciation de l'état-major (noté à la fin de chaque mission, une seule fois même si la fin est annoncée deux fois). « Réinitialiser » dans l'écran « Opérateurs » remet l'apparence, pas le bilan.
- **Défilé.** Après le titre de la cinématique de sortie, les trois opérateurs défilent en fondu sur le toit vide : portrait à visage découvert, indicatif, nom, « 12 missions, 10 réussies », « Meilleure appréciation : FANTÔME » (`RollCall`). La cinématique dure 36 s.

## Cinématique de sortie : l'équipe reste à bord

- Correction : une fois l'Osprey en l'air, les opérateurs tombaient de l'appareil. Leur trajet jusqu'à la soute était recalculé à chaque image depuis le toit ; l'appareil s'élevant, il s'allongeait et l'opérateur, déjà assis, se retrouvait replacé entre le toit et l'appareil. Le trajet est maintenant fixé à son départ, l'appareil posé.

## Osprey : perche et tubes de Pitot rattachés au nez

- La perche de ravitaillement a un carénage qui suit le flanc droit du nez jusqu'à l'endroit où le tube en sort ; elle ne part plus dans le vide quand le nez se resserre.
- Les tubes de Pitot, qui flottaient à 30 cm du nez (vus du poste de pilotage dans le générique), sont plantés sur les flancs du nez, sous le champ du pilote.

## Hangar du menu : l'équipe réagit au menu (7.4)

- **Mission survolée.** Quand la souris passe sur une mission de la liste, ou pendant sa préparation, les trois opérateurs du hangar s'interrompent et regardent le joueur : le marcheur s'arrête et se tourne, celui qui épaulait baisse son arme et pivote, l'assis lève les yeux. Ils reprennent ensuite là où ils en étaient.
- **Mission lancée.** Les opérateurs se lèvent et montent l'un après l'autre par la rampe dans la soute de l'Osprey (4,2 s, la mission se charge pendant ce temps), puis la transmission d'état-major s'ouvre.

## Hangar du menu : tableau de mission et râtelier d'armes (7.9)

- **Tableau de mission.** Tableau blanc sur pieds, éclairé par une baladeuse : vue du dessus de la mission survolée dans le menu (ou ouverte en préparation ; papier quadrillé si elle n'a jamais été jouée), son nom, un itinéraire au feutre rouge, photos et notes aimantées. L'opérateur assis l'étudie, le marcheur s'y arrête à chaque bout de son trajet.
- **Râtelier d'armes.** À droite de la rampe : six armes principales debout (carabine, FAMAS, SCAR-L, fusil de précision, mitrailleuse, fusil à pompe), deux pistolets et des boîtes de munitions sur l'étagère, sous une réglette au néon. Les armes sont celles des opérateurs (`SoldierModel.weapon_prop`).
- Tableau et râtelier se déplacent dans l'éditeur (marqueurs `Board` et `Rack` de `menu_hangar.tscn`).

## Cinématique de sortie : décollage rotors à plat

- L'Osprey décolle du toit nacelles verticales, rotors à l'horizontale, et monte tout droit pendant 4 s ; la conversion vers le mode avion ne commence qu'ensuite, à la vitesse des vérins. Nouveau réglage `vertical_climb` de `IntroCinematic` (groupe « Déroulement »).

## Cinématique de sortie : conversion en mode avion

- Après 2,5 s de montée verticale au-dessus du toit, les nacelles de l'Osprey basculent vers l'avant en 6 s : il s'éloigne en mode avion, hélices face à la route. Nouveau réglage `conversion_time` de `IntroCinematic`.

## Export Linux

- Préréglage d'export « Linux » : un seul exécutable x86_64 (`build/linux/Commando.x86_64`), script `export_linux.sh` (`--check`, `--run`, `--archive`, `--debug`), sans tests, GUT, scripts de rendu ni paquet Web ; textures et cartes lues à côté (README).
- Correction : `CarModel._take_mesh` ne se libérait pas par `free.call_deferred()`, refusé par le jeu exporté (la voiture de la circulation ne se compilait pas) ; `call_deferred(&"free")`.

## Essai du MRAP : un quartier et une colline

- **Carte refaite.** Dix petits immeubles de deux ou trois étages (`Tower`), quatre maisons basses et des murets, séparés par des rues assez larges pour le MRAP ; au nord-est, une colline de 6 m. Le cercle jaune est maintenant au sommet.
- **Colline (`Hill`, nouvel accessoire).** Butte ronde aux pentes douces avec un replat au sommet : rayon, replat, hauteur, couleur et texture réglables dans l'éditeur. On y marche et on y roule (la navigation la couvre) ; sa masse arrête la vue et les balles.
- **Véhicules dans une pente.** Le Sabre et le MRAP lèvent le nez en montée, le baissent en descente et penchent à flanc de colline (seul le modèle penche). Leur contrôle d'obstacles (`VehicleClearance`) ne prend plus la colline pour un mur.

## Eau : gués et eau profonde (11.1)

- **Eau (`Water`, nouvel accessoire).** Nappe rectangulaire réglable dans l'éditeur (emprise, fond) : rivière, mare, bord de mer. Plus claire en gué, sombre en eau profonde, rides à la surface, berge de boue.
- **Gué** (jusqu'à 0,8 m de fond) : opérateurs et ennemis passent au ralenti, de l'eau jusqu'aux genoux ou à la taille, et chaque pas s'entend, même au pas. Le Sabre et le MRAP passent aussi, au ralenti, la caisse dans l'eau.
- **Eau profonde** : infranchissable à pied et en véhicule (retirée de la navigation) ; un ordre donné dans l'eau mène au bord.
- **Carte « Essai de l'eau »** : une rivière profonde coupée d'un gué, une mare, un Sabre à faire passer sur la rive est.

## Nage libre en surface (11.2, 11.3 a)

- **Nageurs.** Un opérateur nageur (`can_swim`) entre en eau profonde et y nage où il veut : il traverse une rivière tout droit, la longe, aborde à l'endroit choisi. Les autres opérateurs, les ennemis et les véhicules restent au bord.
- **En surface.** Seule la tête dépasse ; 1,3 m/s même en courant ; arme inutilisable ; les gardes ne le voient pas de loin (comme un homme à plat ventre), sauf en alerte. La fiche de l'opérateur indique « À la nage ».
- **Carte « Essai de l'eau »** : Alpha et Bravo sont nageurs, Charlie doit passer par le gué.

## Tenue « Nageur de combat » (11.4)

- **Nouvelle tenue** dans l'écran des opérateurs (rubrique « Tenue »), ouverte à tout opérateur : combinaison noire, cagoule, sans casque. Elle fait entrer en eau profonde et y nager à la palme (2 m/s).
- **Contreparties.** Ni gilet ni sac à dos (retirés en la choisissant ; remis, l'écran prévient qu'il ne pourra pas nager) ; moitié moins de munitions de réserve ; en sortant de l'eau, 3 s sur la berge, au ralenti et sans tirer, le temps de sortir l'arme du sac étanche.
- **Carte « Essai de l'eau »** : la tenue est imposée à Alpha et Bravo par la carte.

## Plongée (11.3)

- **Plonger et remonter.** À la nage, en tenue de nageur, les touches « accroupi » et « rampé » (ou leurs boutons) font plonger et remonter. Sous la surface, le plongeur est invisible des gardes, même en alerte ; il avance à 1,5 m/s. Un reflet clair à la surface montre au joueur où il est, et sa fiche indique « En plongée ».
- **Réserve d'air.** 45 s de plongée, barre bleue sur la fiche de l'opérateur ; elle se refait en 15 s en surface ou à terre. Vide, il remonte (« Plus d'air : il remonte »).
- Sans la tenue (nageur par réglage de la carte) : « Sans recycleur : pas de plongée ». Pas de roulade dans l'eau.

## Modèle et animation du nageur (11.5)

- **Nage.** L'opérateur s'allonge à la surface au lieu de rester debout dans l'eau : battements de jambes, brasse en avançant, bras qui godillent à l'arrêt, arme à la bretelle. Il se redresse en reprenant pied.
- **Équipement de la tenue de nageur.** Recycleur sur la poitrine (sac, bouteille, tuyaux), ceinture de lest, bottillons noirs ; masque et palmes dans l'eau seulement.
- En plongée, le modèle descend à 1,1 m sous la surface (allongé).

## Actions depuis l'eau (11.6)

- **Charge sous la surface.** Un nageur pose sa charge sans sortir de l'eau : fixée sous la surface, invisible, elle détruit la cible de sabotage voisine à la mise à feu.
- **Sortir derrière une sentinelle.** Un ordre de corps à corps donné à la nage (en plongée aussi) fait sortir l'opérateur de l'eau pour frapper, sans le ralentissement de la berge et sans bruit de pataugeage.
- **Exfiltration par l'eau.** Nouvelle zone `SwimExit` (cadre et bouées orange, « EXFILTRATION ») à poser en eau profonde : objectifs remplis, les nageurs qui y entrent quittent la mission ; quand tous sont partis, « RÉUSSITE — équipe exfiltrée par l'eau ».
- Correction : en sortant de l'eau profonde, l'opérateur n'est plus ralenti ni entendu comme s'il traversait un gué.

## Mission « Eaux noires » (11.7)

- **Nouvelle mission** (`scenes/levels/harbor`) : un port de nuit, une vedette de patrouille amarrée au quai sous les lampadaires, cinq soldats (portail, passerelle, entrepôts, deux rondes). La clôture ferme le port par la terre ; les trois nageurs de combat la contournent par la mer depuis la plage de l'ouest, posent une charge contre la coque et repartent à la nage vers la zone balisée au large.
- **Vedette** : nouvelle variante de la cible de sabotage (`SabotageTarget.boat`). Sa coque arrête les nageurs ; détruite, elle prend de la gîte et s'enfonce, ses munitions sautent.

## Vedette : nouveau modèle

- **`PatrolBoatModel`** remplace l'assemblage de boîtes : coque galbée tracée par couples (carène en V, bouchain, étrave élancée, tableau arrière), carène rouge et liston, pavois et pont en retrait, hublots, numéro de coque « P 21 ».
- **Superstructure** : roufle à hublots et portes, timonerie à pare-brise incliné en trois vitres, toit débordant, projecteur, corne de brume, radeaux de survie, feux de route rouge et vert ; mât tripode avec radar, vergue, antennes, feu de mât et pavillon.
- **Ponts** : canon de 20 mm sous masque, brise-lames, guindeau, ancre et bittes à l'avant ; panneau des machines, manches à air, échappements, mitrailleuse sur pivot, fûts et caisse à l'arrière ; rambardes à deux filières.
- **Amarrage** (côté quai) : passerelle à garde-corps, défenses, amarres de pointe et de poupe sur des bollards. La sentinelle de la passerelle est déplacée à son pied.
- À flot, la vedette roule doucement ; coulée, elle noircit et ses feux s'éteignent.

## Guetteurs de l'eau (11.8)

- **Projecteur** (`Searchlight`) : mât en treillis, lanterne orientable dont le faisceau balaie l'eau. La nuit, un nageur en surface resté 0,8 s dans la tache de lumière est repéré (« Repéré par le projecteur ») : les gardes à 70 m accourent, le faisceau le suit 6 s. Une balle dans la lanterne l'éteint.
- **Patrouille en canot** (`BoatPatrol`) : semi-rigide à deux hommes qui suit un tracé sur l'eau, phare allumé la nuit. Il repère un nageur en surface dans son cône (16 m, 35°) ou à moins de 4,5 m, donne l'alerte et s'arrête sur lui.
- **Traces mouillées** (`WetTracks`) : sorti de l'eau, un opérateur ruisselle 12 s et laisse des empreintes sombres ; un garde qui en voit de fraîches va voir et suit la piste.
- Un plongeur échappe au projecteur comme au canot.
- **« Eaux noires »** : un projecteur sur le quai balaie les abords de la vedette, un canot tourne dans la baie.

## Vedette : on monte à bord et on la pilote

- **Véhicule** (`PatrolBoat`, dérivé du `Sabre`) : la vedette du port n'est plus un décor à faire sauter. Clic droit dessus : les opérateurs montent par la passerelle (au large, à la nage, au même endroit) ; six places : la barre et un siège dans la timonerie, le canon de 20 mm à l'avant, trois sur la plage arrière.
- **Intérieur** : la timonerie est une coque creuse aménagée (pupitre, roue, fauteuil, table à cartes) ; son toit et le mât s'effacent tant que quelqu'un est dedans.
- **Navigation** : clic droit sur l'eau, points de passage comme pour les autres véhicules. Amarres larguées et passerelle rentrée, elle déborde du quai puis fait route en ligne droite, 7 m/s, en virant large ; elle ne quitte pas l'eau profonde (« la vedette ne navigue qu'en eau profonde », « la terre barre la route »).
- **Canon de 20 mm** servi depuis sa place (tir à volonté ou cible désignée), sur l'avant et les côtés.
- **Dégâts** : les balles l'entament à peine ; une charge contre la coque la coule toujours (équipage jeté à l'eau, plus personne n'y monte).
- **« Eaux noires »** : la mission se gagne aussi en volant la vedette. Arrivée dans la zone d'exfiltration avec l'équipe à bord, elle remplit l'objectif de sabotage et l'équipe part avec elle.
- `SabotageTarget` perd sa variante `boat`.

## Aéroglisseur de débarquement

- **Modèle** (`HovercraftModel`), d'après la planche « Hovercraft concept » (`CommandoAsset/vehicles/hovercraft`), 74 × 33 m : jupe noire à 62 lobes sous une coque au plan en stade ; pavois arrondi à l'avant, ouvert sur la rampe de débarquement ; deux tourelles et deux canots ; de chaque bord un rouf (passerelle à pare-brise incliné, lance-missiles sur le toit, bloc à tourelle légère, long bloc à baies vitrées, galerie en encorbellement et ses réservoirs) ; pont à véhicules qui passe sous l'hélipont ; hélipont à nez en pointe et ailes arrière, cercle et « H », deux escaliers ; mât incliné (radôme, vergue à deux dômes, radar tournant) ; plage arrière (entrées d'air, conduits, réservoirs) ; deux nacelles et deux hélices carénées à grilles, trois gouvernails derrière chacune.
- **Véhicule** (`Hovercraft`, dérivé du `Sabre`) sur lequel on marche : à l'arrêt, la rampe, le pont, les escaliers et l'hélipont sont des sols. Les opérateurs montent à pied, les véhicules roulent sur le pont, un hélicoptère tient sur l'hélipont.
- **Intérieur** : clic droit sur l'engin, les opérateurs entrent dans la passerelle par sa porte (six places : commandes, navigateur, tourelle avant, trois autres). Le haut de la passerelle occupée s'efface : on voit l'équipage à son pupitre.
- **Pilotage** : clic droit au sol ou sur l'eau. La rampe se relève, les hélices tournent, il file en ligne droite à 6 m/s, sur terre comme sur mer ; à l'arrêt la rampe redescend et la carte refait sa navigation. Tout ce qui est à bord voyage avec lui (véhicules, aéronefs posés, piétons, immobiles pendant le trajet).
- **Carte d'essai** (`scenes/levels/test_hovercraft`) : une plage, la mer, l'aéroglisseur échoué rampe abaissée, un MRAP sur le pont, un hélicoptère de combat (DAP) sur l'hélipont.

## Convertible quadrirotor : conversion, vol rapide, porte et potence (10.10)

- **Nacelles basculantes** : chaque nacelle est sur un pivot à hauteur d'aile, son rotor et ses feux avec elle. Elles se couchent vers l'avant avec la vitesse (de 8 à 30 m/s, 70° au plus), penchent à l'accélération, se redressent au freinage et sous 2 m ; couchées, la cellule ne pique presque plus et suit la pente de sa trajectoire.
- **Vol rapide** : « Vol rapide (mode avion) » vaut aussi pour le quadrirotor (40 m/s, contre 55 pour l'Osprey), avec le même trajet (montée au-dessus des obstacles, virage incliné, bruit à 90 m).
- **Porte d'équipage** à bâbord, sous l'aile avant : porte coulissante à hublot et marchepied, ouverte avec la rampe. Un opérateur plus près d'elle que du bas de la rampe monte et descend par là.
- **Potence de corde** sous l'aile, au-dessus de la porte, avec treuil et poulie : la corde de rappel et de treuil y pend, et c'est elle que « Déplacer » amène au-dessus du point cliqué.
- **Missions chronométrées** : l'approche réaliste dure 13 s (14 s avant) et le décompte ne part qu'en stationnaire : les fenêtres (60, 75, 90 s) sont gardées. Le stationnaire d'extraction est décalé pour que la corde tombe au même endroit que celle du bout de la rampe (terrasse, toit).

## Aéroglisseur : suite (`IMPROVEMENTS.md` §12)

- **Véhicules par la rampe (12.2)** : le MRAP descend la rampe et la remonte. Il se bloquait à mi-pente : son emprise, horizontale, butait sous la rampe contre le flanc de la jupe, qui s'arrête maintenant 3 m plus bas. L'aéroglisseur refuse de partir tant qu'un piéton ou un véhicule est sur la rampe.
- **Hélicoptère sur l'hélipont (12.3)** : le DAP décolle de l'hélipont (stationnaire 10 m au-dessus), va se poser ailleurs et revient apponter. « Déplacer » sur l'hélipont centre l'appareil sur le point d'appontage au lieu d'y amener sa corde ; il ne se pose pas sur un aéroglisseur en marche.
- **Contournement automatique (12.4)** : `CraftRoute` cherche la route des gros engins. Droit au but si rien ne barre ; sinon A* sur une grille autour du départ (pas de 10 m pour l'aéroglisseur, 4 m pour la vedette), puis lissage qui ne garde que les coudes nécessaires. L'aéroglisseur évite les obstacles à sa taille, la vedette la terre et les obstacles : plus besoin de poser les points de passage à la main.
- **Pilotage et sensations (12.5)** : inertie (0,9 m/s² à l'accélération, 1 m/s² au freinage, il freine de loin et finit sa course sur son élan), glisse (sa route ne rattrape son cap que peu à peu : il chasse en virage) ; jupe qui se gonfle au départ (l'engin, son équipage et sa cargaison montent de 60 cm) et se dégonfle à l'arrêt, avant que la rampe ne redescende ; embruns en mer et nuage de sable à terre tout autour de la jupe, sillage, souffle des hélices ; gouvernails qui braquent, hélices qui montent en régime ; marche arrière vers un point proche derrière lui (2,5 m/s) et pivot sur place quand le point est de côté. On ne descend pas avant l'arrêt complet.
- **Intérieur et équipage (12.6)** : chaque passerelle a sa porte (on monte dans celle dont la porte est la plus proche, et on en redescend par là) ; les passerelles sont des pièces où l'on entre à pied, porte ouverte côté pont, et leur toit s'efface dès qu'un opérateur y est ; trois postes d'armes de plus, pris depuis le menu de bord : tourelle bâbord (comme celle de tribord), mitrailleuses de plat-bord tribord et bâbord (45 m, par le travers) ; six missiles aux lance-missiles des toits, tirés à l'arrêt par tout autre que le pilote ; « Relever la rampe » / « Abaisser la rampe » au menu du pilote (elle se relève toujours au départ et revient à l'arrêt dans l'état choisi).
- **Tactique (12.7)** : version ennemie (`EnemyLandingCraft`, livrée sable) qui arrive du large, s'échoue, abaisse sa rampe, débarque des renforts puis repart (`Reinforcements.aircraft` « Aéroglisseur ») ; une explosion contre sa coque le détruit avec ceux encore à bord. Dégâts localisés : les balles usent la jupe (touchée en bas) et les hélices ; une charge crève la jupe (il se traîne en mer, s'échoue à terre), détruit une hélice (il ne vire plus que vers elle et tourne en rond ; les deux : plus de poussée) ou met le feu au pont (45 s, la structure brûle, on se brûle à y rester). Cible de sabotage : immobilisé ou détruit, il remplit `objective_id`. Bruit : entendu à 90 m en marche, 30 m au « Régime lent » (2,5 m/s) du menu du pilote.
- **Finitions (12.8 a, b, d)** : numéro de coque sur les deux flancs (`hull_number`), livrées gris marine, camouflage à taches ou sable (`paint`) ; feux de navigation (rouge à bâbord, vert à tribord, blancs en tête de mât et à la poupe) et balisage de l'hélipont (plots verts du cercle, feux de bord, éclairage) allumés la nuit avec les phares, éteints tous feux éteints ; canot pneumatique sur ses chantiers à bâbord arrière, fûts et caisse arrimés à tribord, bittes et touret d'amarrage à la poupe, filets de sécurité en porte-à-faux sur les deux bords de l'hélipont. La carte d'essai a ses objectifs : prendre les commandes, débarquer le MRAP, prendre la mer, décoller de l'hélipont et y revenir.
- **Piétons libres en route (12.8 c)** : un opérateur à pied sur le pont garde ses ordres de déplacement pendant le trajet (`Hovercraft.walk_on_deck`) ; il marche ou court dans le repère de l'engin, en contournant roufs, escaliers, tourelle, véhicules et aéronefs arrimés (`deck_free`, `CraftRoute`), et son modèle s'anime à son allure sur le pont (`SoldierModel.motion_frame`), non à celle de l'engin. Il reste sur son niveau (pont ou hélipont) ; le reste (tir, escaliers, descente) attend l'arrêt.
- **Mission de débarquement (12.1)** : « Tête de pont » (`scenes/levels/beachhead`). L'équipe part du large sur le pont de l'aéroglisseur, un MRAP à bord ; une pointe rocheuse sépare deux plages (l'ouest peu gardé mais loin, l'est proche du dépôt et tenu par un tireur de roquettes). Débarquer le MRAP, faire sauter le dépôt de carburant, puis rembarquer et reprendre la mer avant les renforts (3 min). Nouveaux réglages de `Hovercraft` : `away_objective`, `away_after`, `ends_mission` — une fois l'objectif `away_after` rempli, l'engin arrêté en mer à 60 m au moins de là où il était, tous les opérateurs vivants à bord (`team_aboard`), termine la mission ; mis hors d'usage avant, il la fait échouer. Sauvegarde rapide comprise.

## Nageurs de combat : bulles et canot armé (§11)

- **Apnée et bulles** : un nageur sans la tenue (sans recycleur) peut plonger, en apnée : 14 s d'air (`Water.APNEA_AIR_TIME`), 1 m/s, et des bulles à la surface (`Commando.leaves_bubbles`). Un garde à moins de 10 m qui les a dans son cône de vue pendant 1,5 s vient voir, méfiant, sans alerte ; le projecteur et le canot de patrouille repèrent ce plongeur comme un nageur de surface. Avec le recycleur, rien ne change : pas de bulles, invisible.
- **Canot de patrouille armé et neutralisable** : le guetteur de l'avant tire par rafales sur l'opérateur que le canot tient sous son phare (`BoatPatrol.armed`). Le canot encaisse : chaque homme 50 points (`take_shot` près de lui, `blast`), les boudins 160 ; barreur tombé, il s'arrête ; guetteur tombé, il ne tire plus et ne voit plus qu'autour du bord ; les deux tombés ou boudins crevés (il coule), il est neutralisé, phare éteint (`is_neutralized`, `objective_id`). Touché sans être neutralisé, il se tourne vers le tireur et alerte les gardes. État compris dans la sauvegarde rapide.

## Centre de commandement mobile : déploiement, roulage, lumières (2.16 h)

- **En mission** : `CommandCenter.set_deployed_live` déploie ou replie le centre en 6 s — les flancs et leurs vérins se rabattent ou se relèvent, puis le véhicule est reconstruit dans l'autre version, la navigation et les lignes de vue recalculées. Il faut un opérateur au poste de manœuvre (pupitre et cadre jaune à l'avant du plateau, `POST`), personne d'autre à bord ni sous les flancs (`transform_problem`). Les objets posés par la carte là où il n'y a plus de sol sont rangés.
- **Roulage** : replié, il roule le long de `route` (un `Path3D`) : vérins relevés et escaliers du sol remontés (3 s), puis 3,5 m/s, moteur audible, phares la nuit ; il emporte ceux qui sont à bord, s'arrête devant qui lui barre la route, repose ses vérins au bout (`arrival_objective`) ou sur `halt`.
- **Fuite** : `trigger` (zone de déclenchement) ou `flee_on_alarm` (alerte générale) le font se replier puis partir, sans opérateur, dès que plus personne ne gêne.
- **Lumières** : projecteurs aux quatre coins du pont et lampes des portes (déployé), lampes de la coursive et du caisson arrière (replié) sont de vraies lampes gérées par `StreetLamp` : allumées la nuit, elles éclairent comme en plein jour ceux qui passent dessous, se brisent d'une balle, se coupent du poste (`set_lights`) ou par un groupe électrogène dont `lights` désigne le nœud `Lamps`.
- **Commandes** : clic milieu sur le centre (un opérateur à bord) ou sur un opérateur à bord : « Déployer » / « Replier », « Rouler » / « Arrêter », « Éteindre / Allumer les lumières ». Sauvegarde rapide comprise.
- `OcclusionFader` ne garde plus de référence à un décor détruit entre deux relevés.

## Aéroglisseur : pont vivant, relief des plages (12.9, 12.10)

- **Pont vivant en route (12.9)** : les piétons emportés ne sont plus désactivés (`Commando.deck_of`, `Enemy.carried_by`) ; l'engin les déplace, ils gardent leurs sens et leurs armes.
  - a) escaliers : `walk_on_deck` mène du pont à l'hélipont et retour par l'escalier le plus court (`deck_route`, `stair_ends`) ;
  - b) entrer et sortir : on monte en route dans la passerelle ou dans un véhicule arrimé (`board_from_deck`), on en redescend sur le pont (`adopt_walker`) ; le MRAP se quitte par l'arrière sans sa séquence d'échelle ;
  - c) tir : ordres d'attaque, de tir libre et de lance-roquettes acceptés depuis le pont, précision réduite jusqu'à 45 % à pleine vitesse (`Hovercraft.steadiness`) ; debout au pavois (`at_rail`, 1,6 m du bord), l'opérateur tire par-dessus la coque ; accroupi, il est à couvert et ne tire pas dehors ;
  - d) vulnérable : le corps reste présent ; debout au pavois, la vue et les balles ennemies ignorent la coque (`Unit.sight_exclusions`) ; ailleurs, c'est la géométrie qui décide ;
  - e) ennemis emportés : un garde surpris à bord voit, donne l'alerte et tire depuis sa place.
- **Relief des plages (12.10)** :
  - a) pente et dunes : `Dune` (dune allongée, sol et masque de vue) ; l'aéroglisseur épouse le relief (`terrain_height`, 1,5 m/s au plus), franchit `Dune` et `Hill` au lieu de les contourner, refuse une pente de plus de 30 % (`too_steep`, « Pente trop forte ») et ne sort plus de la carte pour contourner (`on_map`) ;
  - b) falaises : `Cliff`, massif à facettes et éboulis, replat accessible au grappin ou à l'échelle seulement ;
  - c) hauts-fonds : `Reef`, zone où la vedette (`PatrolBoat`) n'a pas assez d'eau et que l'aéroglisseur franchit ;
  - d) obstacles de plage : `BeachObstacle`, rangée de hérissons qui ferme une plage à l'engin ; une explosion à leur contact ouvre une brèche de 52 m (objectif `objective_id`) ; mines derrière la plage de l'est ;
  - e) « Tête de pont » refaite : grande plage de l'ouest derrière sa dune (loin, peu gardée), crique centrale entre deux falaises derrière un haut-fond (courte, tireur de roquettes sur le replat), plage de l'est (proche, hérissons et mines) ; objectif bonus `beach_open`.

## Générique : toit du rappel détaillé

- Le toit où l'équipe descend à la corde n'était qu'une dalle sombre entre quatre murets. `OpeningCredits._build_roof_details` y ajoute : lés d'étanchéité à joints visibles, reprises et flaques, couvertine de pierre sur l'acrotère, chemin de dalles de l'édicule aux climatiseurs, six lanterneaux éclairés par les étages, gaine de ventilation sur supports le long d'un acrotère, chapeaux d'aération, réservoir d'eau en bois sur pieds dans un angle, porte, auvent et lampe de l'édicule, antenne, parabole, armoires électriques, conduits et palettes.
- Tout est placé hors de la zone de descente et de course de l'équipe, et hors du titre dans le plan final.

## Générique et cinématique de sortie : musiques enregistrées

- `assets/musics/intro.ogg` accompagne le générique du lancement, `assets/musics/outro.ogg` la cinématique de sortie (`OpeningCredits.INTRO_MUSIC`, `OUTRO_MUSIC`), sur le bus « Musique » (réglage du volume des options).
- La musique remplace la nappe synthétique et le coup grave du titre (`CreditsSound.music`) ; la rumeur de la ville, les klaxons et la sirène restent. Le morceau (2 min 18 s) est calé sur l'image : on le prend assez loin pour que l'entrée de son final (`INTRO_MUSIC_HIT` 120,3 s, `OUTRO_MUSIC_HIT` 119,5 s), juste après une respiration de deux secondes, tombe sur l'apparition du titre « COMMANDO ». Volume à −4 dB, ouverture en 2 s, fondu sur les 3,5 dernières secondes.
- Sans le fichier, la nappe synthétique joue comme avant.

## Cinématique de sortie : le train rentre au décollage

- L'Osprey gardait ses roues sorties jusqu'à dépasser 32 m/s, soit bien après avoir quitté le toit. `IntroCinematic.gear_up_after` (s) fixe l'instant où le train rentre ; la scène de sortie le règle à 13,6 s, juste après le décollage : il se replie pendant la montée et il est escamoté vers 19,5 s.

## Choix de la carte : onglets « Mission » et « Test »

- Au-dessus de la liste des cartes, deux onglets avec leur nombre de cartes : « Mission » (les cartes à scénario, didacticiel compris) et « Test » (terrains d'essai, essais de véhicules, cartes UFO:AI sans scénario, et les autres cartes UFO:AI du dossier).
- `MissionInfo.test` marque une carte d'essai (case de l'inspecteur dans l'éditeur de mission), `LevelCatalog.is_test` la reconnaît. Marquées : terrain d'essai, terrain d'essai gardé, essais du DAP, de l'aéroglisseur, du Mantis, du MRAP, de l'Osprey, du Prometheus, du Viper et de l'eau, Escorte, Héliportage, Entraînement A et B, Gare du désert.
- Le menu s'ouvre sur l'onglet de la dernière carte jouée, celle-ci en tête.

## « Base aérienne » : cinématique d'ouverture

- L'Osprey de l'équipe arrive de l'est au ras du désert, survole les abords de la base (le convertible ennemi sur sa plateforme, derrière la clôture), se pose au sud, rampe tournée vers la base ; l'équipe dévale la rampe et court à ses places de départ, l'appareil repart vers l'ouest. Même découpage que « Convoi de nuit » (survol, soute, pose, rampe, décollage, grue), sous-titres propres à la mission.
- Pour les plans au ras du sol : un sol de désert (décor, hors navigation) prolonge la base de 70 m sur un carré de 700 m, et un ciel procédural remplace le fond uni (lumière ambiante inchangée, reflets du fond coupés).

## Cinématiques d'ouverture de cinq cartes de l'onglet « Mission »

- « Centre de commandement », « Feux éteints » (de nuit, aux jumelles) et « Nid de frelons » : arrivée en vol stationnaire, à la place du vrai appareil d'insertion, l'équipe debout dans l'allée à la fin ; répliques propres à chaque mission (survol du quartier, vol tous feux éteints, lance-roquettes du camp).
- « Station polaire » et « Quartier sous la pluie » : pose de l'Osprey au sud, derrière l'équipe, course jusqu'aux places de départ, décollage ; neige et rafales de pluie visibles dans la scène.
- Grand sol de décor (4 km) autour de ces cartes et de « Base aérienne », ciel procédural de jour pour les cartes urbaines et désertiques, portée de caméra des cinématiques portée à 4 km.
- Titre : le sous-titre suit l'heure de la mission (« insertion de nuit », « à l'aube », « de jour », « au crépuscule ») au lieu de toujours annoncer une insertion de nuit.
- Tests : `test_hover_maps_end_aboard_their_insertion_aircraft`, `test_landing_maps_set_down_south_of_the_team`, `test_title_wording_follows_the_hour`.

## Cinématiques d'ouverture de cinq autres cartes de l'onglet « Mission »

- « Pont aérien » et « Ligne de front » : arrivée en vol stationnaire à la place du vrai appareil d'insertion (le ravin et le Sabre à élinguer ; le dépôt et le compte à rebours des renforts).
- « Col silencieux » (de nuit, aux jumelles), « Le Mantis » (au crépuscule, ciel orangé) et « La Tour » (en ville, de jour) : pose de l'Osprey au sud de l'équipe, course jusqu'aux places de départ, décollage. Au « Col silencieux », les plans au ras du sol passent de l'autre côté de la rampe, à l'écart du Sabre garé près de l'équipe.
- Sol de décor de 4 km, ciel procédural pour les cartes de jour et de crépuscule, répliques propres à chaque mission.
- Tests : les cinq cartes ajoutées à `test_hover_maps_end_aboard_their_insertion_aircraft` et `test_landing_maps_set_down_south_of_the_team`.

## Campagne : modèle du graphe de missions

- `CampaignInfo` (ressource rangée dans `campaigns/`, listée par `CampaignInfo.all`) et `CampaignMission` (carte, chapitre, conditions « toutes » et « au moins une », exclusions, mission facultative ou finale, effets de la réussite et de l'échec, textes).
- État de chaque mission calculé à partir des faits de la progression ; missions jouables, campagne gagnée ou bloquée ; contrôle du graphe (`problems`).
- Tests : `tests/unit/test_campaign_info.gd`.

## Campagne : emplacements de sauvegarde

- `CampaignSave` : trois emplacements, un fichier JSON chacun dans `user://campaign/` (campagne jouée, faits de la progression, effectif, dates, temps de jeu) ; dossier redirigeable pour les tests.
- Écriture dans un fichier temporaire puis renommage : jamais d'emplacement à moitié écrit ; fichier illisible lu comme un emplacement vide.
- Mission enregistrée dès son lancement (`launch`), ratée tant qu'elle n'est pas terminée ; `finish` ajoute le résultat et ses effets ; chapitre en cours pour la liste des emplacements.
- Tests : `tests/unit/test_campaign_save.gd`.

## Campagne : effectif

- `CampaignRoster` : copie des trois opérateurs du joueur et réserve de recrues générées (indicatif, nom, visage), trois places en mission.
- Mort définitive (mission et date gardées pour le mémorial), place libérée, remplacement par un vivant de la réserve, remplissage automatique ; campagne perdue sous trois vivants.
- Équipe de mission pour `OperatorRoster.use` ; enregistrement dans l'emplacement (blessures comprises).
- Tests : `tests/unit/test_campaign_roster.gd`.

## Campagne : onglet « Campagnes »

- Troisième onglet du choix de carte (`CampaignPanel`) : les campagnes disponibles (titre, résumé, nombre de missions et de chapitres, campagne choisie), puis les trois emplacements de sauvegarde (campagne, chapitre en cours ou campagne gagnée/perdue, opérateurs en vie et morts, date) avec « Continuer », « Nouvelle campagne » et « Effacer » (confirmation avant d'écraser ou d'effacer).
- Nouvelle campagne : effectif de départ copié des opérateurs du joueur, plus les recrues ; la campagne ouverte est gardée par `CampaignSession` (la carte d'opérations suit au point 2.5).
- Première campagne, « Opération Sirocco » (`campaigns/sirocco.tres`) : seize missions en cinq chapitres, choix exclusif col / ligne de front, branches d'échec (« Enlèvement », « Embuscade », « Passage en force »), deux missions facultatives ; textes à venir.
- Tests : `tests/ui/test_campaign_tab.gd`.

## Campagne : carte d'opérations

- `OperationsMap` (`scenes/ui/operations_map.tscn`), ouverte par « Continuer » ou « Nouvelle campagne » : une colonne par chapitre, chaque mission colorée selon son état (verrouillée, jouable, fermée, réussie, ratée ; facultatives marquées), liens vers les missions qui la débloquent (rouges pour une branche d'échec, masqués pour une voie fermée).
- Briefing de la mission choisie : condition de déblocage en clair (« réussir « La Tour » ou terminer « Enlèvement » »), description de la carte, texte après réussite ou échec ; avertissement et confirmation d'un choix exclusif au lancement.
- Équipe : les trois places, blessés signalés, choix d'un remplaçant dans la réserve pour une place vide (enregistré aussitôt), lancement impossible tant qu'une place est vide ; réserve et mémorial des morts.
- Tests : `tests/ui/test_operations_map.gd`.

## Campagne : enchaînement des missions

- « Lancer la mission » charge la carte avec l'équipe de campagne (camouflage conseillé), la mission étant notée jouée dès le lancement (`CampaignSession.start_mission`).
- Fin de mission : morts rayés de l'effectif (mémorial), blessures et bilan des opérateurs gardés, résultat et effets enregistrés dans l'emplacement ; « Carte d'opérations » remplace « Menu principal » sur l'écran de fin, « Recommencer » disparaît.
- En mission, « Abandonner la mission » (menu de pause) ramène à la carte d'opérations et compte comme un échec ; quitter le jeu aussi.
- Équipe de campagne jamais enregistrée dans le fichier des opérateurs du joueur (`OperatorRoster.persistent`).
- Tests : `tests/levels/test_campaign_mission.gd`.

## Campagne : conséquences sur les cartes

- Vigilance des sentinelles (`Enemy.vigilance`) : portée de la vue et vitesse de détection, plus fortes après un échec passé (« alert:… »), plus faibles grâce à un avantage (« route:assault », « mantis:stolen », missions facultatives réussies) ; listes `hardened_by` et `eased_by` des missions de campagne, `CampaignInfo.vigilance_for`.
- « Opération Sirocco » : le port après une alerte en ville, la côte et l'intérieur après un échec au chapitre précédent, la vallée selon la voie choisie au col ou à la ligne de front, le Mantis facilité par les missions facultatives, le Prometheus par le Mantis volé.
- Annonce dans le briefing de la carte d'opérations (« Ennemi sur ses gardes (vigilance : 125 %) ») et message radio au début de la mission.

## Campagne : textes de l'« Opération Sirocco »

- Briefing, texte après réussite et texte après échec pour les seize missions : de l'officier de la tour au Prometheus, en passant par le port, la côte, le ravin, le choix du col ou de la ligne de front et la vallée ; chaque échec annonce la branche qu'il ouvre.

## Campagne : l'Osprey et le DAP en mission

- « Tête de pont » : un MH-60L DAP posé sur l'hélipont de l'aéroglisseur, à côté du MRAP ; l'équipe peut y monter et le faire voler.
- « Le Mantis » : l'équipe commence à bord d'un CV-22B Osprey en vol stationnaire au sud-ouest du plateau (appareil d'insertion : déplacement, rappel, renvoi). Sa cinématique d'ouverture passe en arrivée en vol stationnaire, avec le plan de soute de l'Osprey et de nouvelles répliques.
- Tableau des véhicules de `CAMPAIGN.md` à jour : chaque véhicule a maintenant une mission.

## Campagne : contrôle des véhicules

- `tests/unit/test_campaign_vehicles.gd` : parcourt les chemins des réussites de l'« Opération Sirocco » (une branche par voie d'un choix exclusif, missions facultatives exclues), lit les scènes comme du texte et vérifie que chaque voie mène à la mission finale et utilise les onze véhicules (convertible, Osprey, DAP, Sabre, MRAP, aéroglisseur, Viper, vedette, hexapode, Mantis, Prometheus).

## Campagne : fin de campagne

- Conclusion sur la carte d'opérations : « CAMPAGNE GAGNÉE » (texte de la mission finale) ou « CAMPAGNE PERDUE » (réserve épuisée, plus aucune mission possible, ou mission finale ratée), bilan (missions jouées et réussies, opérateurs tombés, temps en mission) et mémorial ; « Revoir la carte » ou « Retour au menu » ; plus de lancement possible.
- README : section « Campagne ».
- Tests : `tests/ui/test_operations_map.gd`.

## Cartes refaites : « La Tour »

- Le quartier autour de l'immeuble : quatre rues (chaussée, ligne médiane, trottoirs, bordures, passages piétons) avec voitures en circulation et passants, lampadaires, boutiques et café où l'on entre (auvents, enseignes, bancs, jardinières), deux immeubles à étages de chaque côté, des bureaux au nord, un parking et des voitures garées autour de l'enceinte, des bennes, un kiosque, un abribus, une station-service, un parc arboré au sud (où se pose l'appareil) et une ligne d'immeubles hauts en toile de fond. Sol en béton texturé, cour pavée.
- La carte passe de 90 à 170 m de côté ; la caméra va jusqu'aux avenues. Objectifs, gardes, cinématique et extraction inchangés ; caméras de la cinématique dégagées.
- `tools/decor_kit.py` (plan de chaque carte dans `tools/decor/`) : décor de ville ajouté à une carte existante (relançable, tout sous `City`, `NavigationRegion3D/City` et `CityLamps`). Le décor sans collision est regroupé en `MultiMesh` (un par maillage) : quelques dizaines d'appels de dessin au lieu de plusieurs centaines.
- `TextureLibrary` texture aussi les maillages des `MultiMeshInstance3D`.

## Cartes refaites : « Quartier sous la pluie »

- Rues refaites (asphalte, ligne médiane, bordures, trottoirs pavés, passages piétons) et prolongées au-delà du quartier, une rue de plus au sud-ouest avec sa circulation, passants dans les rues voisines.
- Place pavée au départ de l'équipe (jardinières, bancs, arbres, une statue sur son socle qui sert d'abri), placette entre la résidence et les bureaux, arbres d'alignement, abribus, poubelles, bouches d'incendie, bennes et caisses dans les ruelles, auvents et enseignes lumineuses.
- Parking derrière le mur au sud-ouest, deux commerces et un kiosque au sud-est, un atelier au nord, quatre immeubles à étages et trois bâtiments dans les quartiers voisins, immeubles hauts dans le brouillard en toile de fond. Sol d'asphalte mouillé.
- La carte passe de 120 × 124 à 190 × 200 m. Couloir d'approche, aire de pose, extraction et caméras de la cinématique laissés libres. Plan : `tools/decor/rainy_district.py`.

## Cartes refaites : « Enlèvement »

- Un faubourg de villas autour de la villa fortifiée : villa voisine avec jardin, piscine et murs de pierre, hameau au départ (deux maisons, puits, potager, voiture), oliveraie close de murs, ferme (hangar, citerne, foin, caisses), château d'eau, champs secs, cyprès et palmiers, buissons.
- Cour pavée et palmiers dans l'enceinte de la villa ; route goudronnée à l'ouest avec ses poteaux électriques et ses voitures garées ; collines et villas lointaines en toile de fond, sol de sable jusqu'à l'horizon (la carte flottait dans le ciel).
- La carte passe de 100 à 150 m de côté. Chemin de ronde, route de patrouille, boucle du pick-up armé et aire d'extraction laissés libres. Plan : `tools/decor/snatch.py`.
- `tools/decor_kit.py` : cyprès, palmiers, murs de pierre, collines de fond, poteaux électriques.

## Cartes refaites : « Eaux noires »

- Le port de guerre : piles de conteneurs (entre les entrepôts, à l'est, au nord-ouest), deux grues portiques sur le quai, voie ferrée et wagons plats chargés, chariot élévateur, caisses, marquages au sol, bittes d'amarrage, défenses et liseré jaune le long du quai, un cargo à quai à l'est.
- Au nord, au-delà de la clôture : une route éclairée, deux hangars, des cuves. À l'ouest, au départ : un petit port de pêche (cabanes, bateaux, filets, voiture). Mer et terre jusqu'à l'horizon, sol en béton texturé.
- Pas de lumière ajoutée dans la zone de jeu (mission de nuit) ; tracés des patrouilles, vedette, projecteur et sortie à la nage inchangés. Plan : `tools/decor/harbor.py`.
- `tools/decor_kit.py` : conteneurs maritimes empilables, cuves cylindriques.

## Cartes refaites : « Tête de pont »

- Le littoral : sable et laisse de mer sur les trois plages, piquets et bois flotté, cinq bunkers en béton à meurtrière derrière les sentinelles, une pièce antiaérienne sur la dune ouest, un phare et la maison du gardien sur la falaise est.
- L'arrière-pays : route côtière avec ses poteaux et deux épaves, route de la crique au dépôt et vers le nord (celle des renforts), village clos de murs (cinq maisons, une église et son clocher), bâtiment de service, cuves et conteneurs près du dépôt, bocage (prés clos de haies vives qui abritent, percées d'un passage), arbres isolés, buissons.
- Sol de prairie (le sol d'origine gardait sa texture de terre, déclarée deux fois), mer et terre jusqu'à l'horizon. Ronde du dépôt, couloir des renforts, mines et obstacles de plage inchangés. Plan : `tools/decor/beachhead.py`.

## Cinématiques des autres cartes de la campagne : « Enlèvement »

- Arrivée en Osprey derrière le hameau, pose, course de l'équipe jusqu'au Sabre, départ ; plans repris de « Col silencieux » (même disposition), répliques propres à la mission.
- `tools/intro_kit.py` : recopie la cinématique d'une carte sur une autre (nœud, trajet, plans, scripts, répliques), posée ailleurs, avec de nouvelles répliques ; un script par carte dans `tools/intro/`.

## Cinématiques des autres cartes de la campagne : « Eaux noires »

- Osprey feux éteints, en vision nocturne : arrivée de l'ouest, pose derrière le port de pêche (au nord de l'équipe, la mer étant au sud), course jusqu'aux places, départ vers l'intérieur des terres ; plans repris de « Col silencieux », répliques propres à la mission (`tools/intro/harbor.py`).

## Cinématiques des autres cartes de la campagne : « Tête de pont »

- Pas de pose possible sur le pont de l'aéroglisseur (Mrap, plateforme du DAP) : l'Osprey, feux allumés à l'aube, arrive de la mer par l'arrière, passe au-dessus de l'aéroglisseur et se met en stationnaire au-dessus de la proue ; la corde tombe sur le pont, l'équipe descend un par un et court à ses places, l'appareil repart vers la côte (`tools/intro/beachhead.py`, plans écrits pour la carte).
- Fin `FAST_ROPE` : la corde est larguée à la fermeture de la rampe (elle restait tendue jusqu'au pont pendant le départ ; le générique, où la rampe ne se referme pas, est inchangé).
- `tools/intro_kit.py` : `install` pose une cinématique écrite à part.

## Cinématiques des autres cartes de la campagne : « Embuscade »

- Osprey posé au bout de la piste, au nord de l'équipe (petite carte, équipe dans le coin sud-ouest : pas de place au sud ni à l'ouest), course jusqu'au Sabre, décollage filmé derrière l'équipe en joue ; plans de « Col silencieux », répliques propres à la mission (`tools/intro/ambush.py`).
- `tools/intro_kit.py` : `edit_shot` retouche un plan recopié ; `mirror` recopie trajet et plans en miroir gauche-droite.

## Cinématiques des autres cartes de la campagne : « Passage en force »

- Même départ qu'« Embuscade » (la vallée, le lendemain, en Mrap) : sa cinématique reprise telle quelle, répliques propres à la mission (`tools/intro/breakthrough.py`).

## Cinématiques des autres cartes de la campagne : « Rouleau compresseur » et « Vallée des marcheurs »

- « Rouleau compresseur » : la cinématique d'« Embuscade », posée un peu plus à l'est (équipe près du bord ouest) ; le Viper, immense, couvre les places de l'équipe : rampe filmée de l'ouest, décollage entre l'appareil et l'équipe, grue prise de l'est sur le Viper (`tools/intro/steamroller.py`).
- « Vallée des marcheurs » : le marcheur au nord de l'équipe, le bord de la carte au sud ; pose à l'ouest, rampe vers l'est, arrivée du nord (plans de « Col silencieux » en miroir), décollage filmé au sud-ouest (`tools/intro/walker_valley.py`).
- `tools/intro_kit.py` : `edit_shot(origin=…)` déplace un plan sans changer son orientation.
- « Pont du Prometheus » garde son ouverture : l'arrivée du Prometheus, qui se pose et débarque l'équipe, est déjà jouée en jeu.

## Cinématiques des autres cartes de la campagne : « Pont du Prometheus »

- L'arrivée du Prometheus, jouée en jeu, est filmée : le vaisseau arrive de l'ouest au ras de l'horizon, passe au-dessus de la caméra, pivote en stationnaire, descend, se pose dans la poussière (environ 58 s). Bandes noires, titre, messages radio du Prometheus et répliques d'Alpha ; Échap passe la scène.
- `ShipCinematic` (`scripts/levels/ship_cinematic.gd`) : cinématique sans mise en scène, le jeu tourne et des plans (`CinematicShot`) filment ce qui se passe vraiment ; interface et étiquettes des opérateurs masquées, clics gardés pendant la scène ; même option et même interrupteur (`IntroCinematic.enabled`) que les cinématiques d'ouverture.
- `Prometheus.land_now()` : arrivée achevée d'un coup (cinématique passée) ; posé, l'équipe reprend vie et la plateforme descend comme après un atterrissage.
- Plan : `tools/intro/prometheus_raid.py`. Tests : `tests/levels/test_ship_cinematic.gd`.

## Trailer : séquence 1 et « Court-métrage » au menu

- Menu principal : bouton « Court-métrage », à gauche d'« Opérateurs », qui lit le trailer en plein écran (`ShortFilm`, vidéo Ogg Theora externe `../CommandoAsset/videos/trailer.ogv`, `AssetPaths.videos_dir`) ; Échap, Entrée ou un clic l'arrêtent ; grisé sans la vidéo.
- Fabrication du trailer (`tools/trailer/`, `TrailerSequence`) : une scène par séquence, rendue par le mode Movie Maker de Godot (1080p, 30 i/s), puis assemblée avec la musique (`intro.ogg` puis `outro.ogg`).
- Séquence 1, l'ouverture (27 s) : insertion de nuit en Osprey sur le port d'« Eaux noires », en vision nocturne, jusqu'au titre « COMMANDO » écrit lettre à lettre.
- Cinématiques : `skip_hint` masque l'indication « Échap : passer » (trailer).

## Trailer : séquence 2, les airs

- Au-dessus de la ville au soir, l'Osprey et ses deux DAP d'escorte (plans du générique) ; le quadrirotor en stationnaire au-dessus du plateau et du Mantis posé ; le Mantis M-7 qui arrive au crépuscule, passe au-dessus du M-3 et se pose dans la poussière (son arrivée en renfort, avancée, filmée en jeu). Le trailer fait 70 s.
- `TrailerSequence` : nœuds retirés de la carte (`remove`), début en cours de cinématique (`start_at`), nœuds ajoutés à la carte (enfants de la séquence), musique du jeu coupée (celle du trailer est posée au montage).
- `ShipCinematic` filme aussi un vaisseau qui se déplace en bloc (Mantis), pas seulement le modèle du Prometheus.
- `tools/trailer/build_scenes.py` écrit les scènes des séquences (caméras comprises).

## Trailer : séquence 3, l'infiltration

- De nuit, en vision nocturne, le semi-rigide de la patrouille longe le bassin d'« Eaux noires », phare allumé (filmé en jeu) ; vue tactique d'« Enlèvement », interface comprise : l'équipe s'accroupit et progresse jusqu'à une caisse, sous le champ de vision d'un garde de la route ; descente en corde sur le pont de l'aéroglisseur. Le trailer fait 1 min 46.
- `TrailerSequence` : actions programmées (`actions` : ordres aux opérateurs, caméra de jeu).

## Trailer : séquence 4, le Prometheus

- Sa vraie arrivée de nuit (« Pont du Prometheus »), en vision nocturne : il grossit à l'horizon pendant que la caméra resserre, passe au-dessus de la caméra au temps fort du premier morceau (2:00), puis pivote en stationnaire jusqu'à la fin du morceau. Le trailer fait 2 min 18, la longueur de `intro.ogg`.

## Trailer : séquence 5, le sol

- Ouvre le second morceau : les voitures civiles sous la pluie (« Quartier sous la pluie ») ; l'équipe saute dans le Sabre, qui file vers le hameau d'« Enlèvement » ; le Mrap traverse la mine de « Passage en force » dans la poussière ; le Viper s'ébranle (« Rouleau compresseur ») ; le pick-up armé ennemi fait sa ronde dans la « Vallée des marcheurs ». Le trailer fait 3 min 12.
- `ShipCinematic` masque aussi les étiquettes d'interface posées dans la scène (état d'un véhicule, alerte d'un garde), même apparues en cours de route.
- `TrailerSequence` : un argument d'action « @chemin » désigne un nœud de la carte (opérateur à faire monter dans un véhicule).

## Trailer : séquence 6, l'assaut

- L'hexapode de la « Vallée des marcheurs », équipe à bord, se met en marche ; l'aéroglisseur de « Tête de pont », Mrap et DAP sur le pont, fonce dans les embruns et accoste, rampe baissée ; un Osprey ennemi amène des renforts et se pose (renforts appelés d'emblée). Le trailer fait 4 min 03.

## Trailer : séquence 7, le final

- Quatorze coupes de plus en plus brèves, un véhicule chacune (Osprey et DAP, Mantis, quadrirotor, Prometheus, semi-rigide, voiture civile, Sabre, Mrap, Viper, pick-up armé, hexapode, aéroglisseur, Osprey ennemi, descente en corde), jusqu'au temps fort du second morceau (4:18) ; puis « COMMANDO » et « Infiltration tactique en temps réel » sur fond noir jusqu'à la fin de la musique. Le trailer complet fait 4 min 33.
- `tools/trailer/final.sh` monte ce final à partir des séquences déjà rendues.

## Enchaînements d'ordres par unité

- En ordres simultanés (Tab), Alt + ordre l'ajoute à la suite de ceux de l'unité : aller à la caisse, poser une charge, revenir… À l'exécution (Entrée), chaque unité lance le premier, puis le suivant dès qu'elle a fini. Un ordre refusé arrête l'enchaînement ; un ordre donné directement à l'unité l'abandonne.
- Les étapes sont tracées bout à bout sur la carte et numérotées « unité.étape » ; le bandeau compte tous les ordres préparés et rappelle la touche.
- Retour arrière (réattribuable) retire la dernière étape préparée des unités sélectionnées.

## Gestes dans les ordres simultanés

- Posture, rechargement, changement d'arme, bouclier et arme à l'épaule se préparent et s'enchaînent (Alt) : s'accroupir, avancer, se relever. Ils s'affichent au point où l'unité sera, avec leur nom (« 1.3 debout »).

## Signal entre opérateurs

- En ordres simultanés, J ajoute un signal (rendez-vous) aux unités sélectionnées : à l'exécution, chacune s'y arrête jusqu'à ce que toutes y soient. Alpha : avancer, signal ; Bravo : signal, tirer — Bravo tire quand Alpha est en place. Une unité tuée ou reprise en main n'est plus attendue. Les signaux de même numéro sont reliés en jaune sur la carte.

## Suivi des ordres simultanés en cours

- Pendant l'exécution, les étapes qui restent à chaque unité sont tracées (plus pâles, numéros d'origine) et une unité arrêtée à un rendez-vous affiche « attend le signal N ».

## Didacticiel des ordres simultanés

- Nouvelle carte « Didacticiel : ordres simultanés » (onglet « Test »), sans ennemis, en cinq ateliers du sud au nord : deux opérateurs arrivés ensemble sur deux cercles ; un opérateur qui passe par trois cercles en un seul plan (Alt) ; un trajet accroupi préparé (gestes) ; Bravo qui part au signal d'Alpha (J) ; la fin.
- `TutorialStation` : ateliers SIMULTANEOUS, SEQUENCE et SIGNAL (cercles numérotés ou A et B), posture exigée sur le cercle d'un atelier REACH.
- Un enchaînement reste actif jusqu'à la fin de son dernier ordre.

## Trailer : l'infiltration filmée en cinématique

- Le plan « vue tactique » de la séquence 3 (« Enlèvement », vers 1:20) n'affiche plus l'interface du jeu : il est filmé comme les autres, en plans de cinéma au ras du sol (l'équipe accroupie longe le Sabre, puis rejoint la caisse).
- Pendant une cinématique (d'ouverture ou filmée en jeu), le décor qui cache un opérateur n'est plus estompé (`OcclusionFader.suspended`) : plus de voiture ni de mur translucides à l'image. Plans de l'infiltration et du pick-up armé refaits.
- Les caméras des cinématiques ne montrent plus les cônes de vision des gardes (zones vertes, jaunes ou rouges au sol) : calque des surimpressions exclu. Séquences du trailer tournées en jeu refaites.
- `tools/trailer/render.sh` : fenêtre de rendu au premier plan, séquence recommencée si des images n'ont pas été dessinées (fenêtre cachée), coupe d'après la fin réelle de la vidéo.


## Avion de transport HCA-40 Sky Master

- **Modèle `SkyMasterModel`**, construit en code d'après les images de référence (`../CommandoAsset/vehicles/airliftcommand`).
  - Fuselage porteur en pointe de flèche, bosse du poste de pilotage, arête et prises d'air dorsales, ventre en V.
  - Ailes en delta qui descendent vers les bouts, grandes dérives de bout d'aile inclinées, feux rouges.
  - Quatre nacelles ovales à double tuyère : deux sur le dos, deux sous les ailes.
  - Train à roues jumelées : atterrisseur avant, deux trains principaux à trois essieux.
  - Soute traversante : le nez-soute se relève, la rampe avant descend au sol, la porte-rampe arrière s'abaisse (`cargo_open`, `rear_open`).
- **Appareil posé `SkyMaster`** : corps de collision dans la couche des occultants, ventre à 3 m du sol (on passe dessous). Il s'ouvre ou se ferme en 6 s, et un pupitre (`TriggerZone`) le commande.
- **Carte d'essai `test_sky_master`** (ordre 31), sans ennemis : l'appareil au milieu de l'aire, un hangar, l'équipe devant le nez. Le pupitre jaune ouvre la soute (objectif), puis la referme.
- **Soute praticable à pied.** Plancher, parois et plafond ; portes ouvertes, on monte par la rampe avant ou la porte-rampe arrière et on traverse l'appareil. Les rampes deviennent praticables une fois au sol, et le nez et la porte arrière bouchent la soute une fois refermés. La navigation est recalculée à chaque ouverture et à chaque fermeture.
- **Tour de piste.** Un pupitre bleu le lance : soute refermée, l'avion roule en accélérant, décolle, monte à 50 m, vire deux fois à gauche (inclinaison dans les virages), se présente en finale dans l'axe, se pose et freine jusqu'à sa place de départ (environ deux minutes). Les opérateurs restés dans la soute voyagent avec lui. En vol, l'appareil n'a plus de collision ; la navigation est recalculée au départ et à l'arrivée.
- **Carte d'essai agrandie** : une piste de 900 m dans l'axe de l'avion, une campagne autour, l'équipe et les pupitres à l'écart de la piste.
- **Train escamotable et bruit des réacteurs.** Le train remonte dans le nez et dans deux carénages sous l'emplanture des ailes 40 m après le décollage, et ressort avant la finale. Les réacteurs ont leur son (grondement et sifflement des soufflantes, synthétisé comme les autres) : plein régime au roulage et à la montée, réduit en croisière, ralenti après le toucher, puis arrêt une fois posé.

## Mission « Dernier vol » : extraction par le Sky Master

- **Mission de nuit** (`scenes/levels/last_flight`). Un radar ennemi, dans une enceinte au nord-ouest gardée par huit soldats (deux rondes dehors, une dans la cour, quatre sentinelles, une devant le vieux hangar de la piste), empêche le Sky Master de venir. Saboter son groupe électrogène éteint le radar et les lampadaires ; l'avion arrive alors en finale, se pose sur la piste, à l'est, et ouvre sa soute. Il repart quand toute l'équipe est à bord : la mission est réussie quand il quitte la carte. Jumelles de vision nocturne, une charge pour Alpha et une pour Bravo.
- **Sky Master, arrivée et extraction.**
  - Absent au départ (`start_away`), il arrive une fois l'objectif `arrive_after` rempli : descente, finale, freinage jusqu'à sa place, puis ouverture de la soute.
  - Extraction (`extraction`) : toute l'équipe en vie dans la soute et les autres objectifs remplis, le pilote l'annonce par radio et décolle au bout de 4 s (annulé si quelqu'un redescend). Il monte droit devant jusqu'à 150 m et quitte la carte : objectif `extraction_objective` rempli, mission réussie.
  - Messages radio du pilote à l'approche, à l'arrivée, au départ.
  - Éclairage de soute (visible de loin la nuit, portes ouvertes).
- **Cinématique d'ouverture de « Dernier vol ».** Un plan sur le mât du radar (titre), puis un convertible dépose l'équipe au sud-ouest et repart ; échange radio avec le pilote du Sky Master, en attente au large. Les plans du poser reprennent ceux de « Base aérienne ».
- **Les gardes entendent le Sky Master.** Bruit au sol proportionnel au régime des réacteurs, toutes les 1,5 s : les gardes à portée deviennent méfiants et viennent voir. Posé pour l'extraction, il attend réacteurs au ralenti.
- **« Dernier vol » dans la campagne Sirocco.** Mission pivot de fin de chapitre 4 : elle s'ouvre après « Rouleau compresseur » et « Vallée des marcheurs », et « Le Mantis » l'attend. Réussite : le Sky Master amène l'équipe au plateau du Mantis ; échec : on continue, mais le Prometheus est prévenu (`alert:prometheus`). Plus vigilante si la vallée est en alerte, plus facile après « Feux éteints ». Le test des véhicules de la campagne compte le Sky Master.
- **Dégâts du Sky Master.** Structure de 1 600 : une balle n'en retire qu'un dixième de ses dégâts (blindé, ricochet), une explosion jusqu'à 500 selon la distance à la coque (cinq charges au contact le détruisent). Jauge dès le premier dégât, fumée sur deux nacelles à 60 %, feu à 30 %. Détruit : trois explosions, épave noircie en feu, solide, portes closes ; ceux qui sont à bord sont tués. En vol, il pique et s'écrase un peu plus loin, ventre au sol. Avion d'extraction détruit : mission échouée.

## Outil Blender : redimensionner un modèle

- **`tools/blender/resize_model.py`**, à lancer avec Blender sans interface (`blender -b modele.blend --python tools/blender/resize_model.py -- options`).
  - `--scale F` multiplie les dimensions par F, `--length L` met la plus grande dimension à L m. Le point fixe est l'origine, le centre ou le dessous du modèle (`--pivot`).
  - `--ratio R` allège les gros maillages (modificateur Decimate en fin de pile).
  - `--out` écrit une copie `.blend` ou un `.glb`/`.gltf` pour Godot (modificateurs appliqués, sans lumières ni caméras) ; `--info` affiche dimensions et faces.
  - Essai sur le Serenity : 130 m ramenés à 82 m, 1,96 million de faces ramenées à 359 000 (`--ratio 0.1`), `.glb` de 14 Mo en une minute.

## Serenity : conversion et carte d'essai

- Le modèle Blender du Serenity est converti par `tools/blender/resize_model.py` en deux glTF rangés hors du dépôt (`../CommandoAsset/vehicles/serenity`) : `serenity.glb` (82 m, 359 000 faces) et `serenity_collision.glb` (21 700 faces).
  - Commandes : `--length 82 --pivot base --ratio 0.1`, puis `--ratio 0.004 --min-faces 60`.
- **`Serenity`** (`scripts/props/serenity.gd`) charge le modèle à la volée (`GLTFDocument`).
  - Il le tourne nez vers -Z, le pose au sol et le centre.
  - Il le repeint d'après ses matériaux : coque gris chaud, pièces sombres, panneaux solaires, feux lumineux.
  - Il tire sa collision de la version simplifiée. Fichier absent : un pavé gris de remplacement.
- **`AssetPaths.models_dir()`** : dossier des modèles externes (réglage `commando/assets/model_dir`, variable `COMMANDO_MODELS`).
- Carte **`test_serenity`** (ordre 32, sans ennemis) : le vaisseau au centre, l'équipe devant le nez ; l'objectif est de rejoindre le cercle derrière lui. Le chemin passe sous le vaisseau.

## Serenity : soute praticable

- La porte avant de la soute, sous le cou, s'abaisse en rampe jusqu'au sol (`cargo_open`, `open_cargo` / `close_cargo`, 5 s). Elle est actionnée par un pupitre `TriggerZone` à méta `serenity_action` = "cargo".
- Le corps principal est creusé dans la collision : plancher praticable à 2,8 m, parois, plafond, plancher sombre et éclairage chaud. La rampe n'est praticable qu'une fois au sol ; sinon un bouchon ferme l'ouverture. Vu du dessus, le vaisseau s'estompe autour d'un opérateur à bord.
- Une zone peut remplir un objectif par sa méta `serenity_objective`.
- Carte `test_serenity` : un pupitre à gauche du nez et un nouvel objectif, monter dans la soute.

## Serenity : taille doublée et soute aménagée

- Le Serenity fait 164 m de long au lieu de 82 m : les deux glTF sont réexportés par `resize_model.py --length 164`, et les cotes de la soute doublées.
  - Plancher à 5,6 m, 25,6 m de large, rampe de 9,5 m.
- La soute est aménagée, avec plusieurs niveaux praticables : passerelle en U à 8 m au-dessus du plancher, avec garde-corps ; deux escaliers ; cinq piles de caisses ; trois plafonniers.
- Carte `test_serenity` agrandie (300 m), décor et zones écartés.

## Serenity : coque transparente à bord

- **`OcclusionFader`** : un décor peut régler son estompage par une méthode `occlusion_fade()`, et garder net un sous-arbre marqué de la méta `occlusion_keep` (`OcclusionFader.KEEP_META`).
- **Serenity** : sa coque perd 95 % de son opacité quand un opérateur est dans la soute (75 % sinon). L'aménagement reste net : plancher, passerelles, escaliers, garde-corps, rampe et caisses.

## Vue subjective

- **1 du pavé numérique** (action `first_person_view`), avec un seul opérateur sélectionné : la vue passe à hauteur de ses yeux (selon la posture), et son corps est caché.
  - Flèches ou ZQSD : haut et bas le font avancer et reculer ; gauche et droite le font tourner. Maj : courir.
  - À l'arrêt, il regarde où regarde la vue. Les clics marchent comme d'habitude, visés depuis cette vue.
- Retour à la vue isométrique, centrée sur lui : même touche, sélection changée, ou mort de l'opérateur.
- **`FirstPersonView`** (`scripts/camera/first_person_view.gd`) ; action ajoutée au menu des touches et au README.

## Vue subjective : regard à la souris

- En vue subjective, le glisser molette fait regarder autour.
  - Gauche et droite : la vue tourne, et l'opérateur avec elle.
  - Haut et bas : la vue s'incline, de -70° à +60°.
- Le clic molette court ouvre toujours les menus ; clic gauche et clic droit restent libres pour les ordres.

## Vue subjective : murs opaques

- En vue subjective, rien ne devient transparent : ni l'estompage des décors, ni la découpe des cartes UFO:AI, ni l'effacement des toits, ni la coupe des bâtiments faits main (indicateur `OcclusionFader.first_person`). Tout revient au retour à la vue de dessus.
- Les indicatifs des opérateurs ne se voient plus à travers les murs, et celui de l'opérateur suivi est caché. Ils retrouvent leur réglage au retour.

## Vue subjective : réticule

- Un réticule s'affiche au centre de l'écran ; il rougit quand il est sur un ennemi (le décor l'arrête).
- En vue subjective, les clics dans la scène visent le réticule, pas le curseur : déplacement, attaque, actions armées, sélection, barrières (`FirstPersonView.aim_point`). L'interface et les menus du clic molette gardent le curseur.
- La vue de départ est un peu moins inclinée (-2°), pour viser à hauteur du torse.

## Vue à la troisième personne

- **3 du pavé numérique** (action `third_person_view`), avec un seul opérateur sélectionné : la caméra se place derrière son épaule droite (4 m en arrière, 0,5 m au-dessus, 0,7 m à droite), et l'opérateur reste visible.
  - Mêmes commandes qu'à la première personne : flèches ou ZQSD, Maj, glisser molette, réticule, murs opaques.
- La caméra ne traverse pas les murs : elle s'avance devant l'obstacle entre la tête de l'opérateur et elle.
- 1 et 3 du pavé passent d'une vue à l'autre ; la touche de la vue en cours ramène à la vue de dessus.

## Troisième personne : caméra selon la posture

- La caméra se rapproche selon la posture : 4 m debout, 3 m accroupi, 2,2 m couché (et un peu plus haut, pour voir le sol devant lui).
- Elle glisse d'une place à l'autre au changement de posture.

## Vues à la première et à la troisième personne : améliorations

- La barre d'actions est masquée pendant ces vues, et revient en vue de dessus. Les touches des actions restent actives.
- Pas de côté avec A et E (les touches qui tournent la caméra en vue de dessus). L'opérateur regarde toujours dans l'axe de la vue, même de côté ou à reculons.
- Tir direct : un clic gauche avec le réticule sur un ennemi tire aussitôt, un coup par clic, à la cadence de l'arme (`Commando.shoot_now`, `SnapShotOrder`). Un clic gauche dans le vide ne désélectionne plus l'opérateur, ce qui fermait la vue.
- 2 du pavé numérique (action `swap_shoulder`) : à la troisième personne, la caméra glisse d'une épaule à l'autre, pour regarder derrière un angle de mur.
- Indice de discrétion : quand un garde voit l'opérateur, le bord de l'écran se colore, du jaune (il commence à le repérer) au rouge (repéré). Une flèche près du réticule indique la direction de chaque garde qui le voit (`Enemy.exposure_of`).
- À la première personne, l'arme et les mains de l'opérateur sont visibles (`FirstPersonWeapon`). C'est l'arme de son équipement, avec les couleurs de sa tenue. Elle recule au tir, se balance à la marche et s'abaisse quand il recharge, change d'arme ou la met à la bretelle.
- Les cônes de vision au sol sont masqués pendant ces vues : le bord coloré les remplace. La détection des gardes ne change pas.

## Pélican : cargo original et son intérieur

- **`PelicanModel`** : cargo P-07 à décollage vertical, conception originale construite en code (60 m, bleu pétrole et orange, poste de pilotage décalé à tribord, quatre propulseurs carrés orientables par `thruster_tilt`, porte-rampe arrière).
- **`PelicanInterior`** : deux ponts meublés. En bas, soute à double hauteur, salle des machines, infirmerie, atelier, armurerie ; en haut, passerelles, quatre cabines, salle commune avec cuisine, poste de pilotage vitré.
- **`Pelican`** : collision, sols praticables, porte-rampe (`open_cargo` / `close_cargo`, zone à méta `pelican_action` = "cargo"), objectifs par zone (méta `pelican_objective`), caisses escaladables.
- Vue de dessus : cloisons coupées à 1,1 m, pont supérieur caché quand l'équipe est en bas ; tout est en place dans les vues subjectives.
- Carte **`test_pelican`** (ordre 32, sans ennemis) : trois objectifs, la soute, les machines et le poste de pilotage.

## Serenity retiré

- Le Serenity (script, carte `test_serenity`, réglage `commando/assets/model_dir` et `AssetPaths.models_dir()`, devenus inutiles) est retiré du jeu : le Pélican le remplace. `tools/blender/resize_model.py` reste disponible.

## Première personne : arme relevée devant un mur

- L'arme recule et se relève, canon vers le haut, quand un mur est à moins d'une longueur de canon : elle ne le traverse plus à l'écran (`FirstPersonWeapon`).

## Vues subjectives : visée

- Maintenir Ctrl (`view_aim`) resserre la vue (75° → 45°), ralentit la souris et remplace la course par la marche. À la première personne, l'arme monte dans l'axe du regard.
- Fusils à lunette (fusil de précision, HK417, Hécate II) : vue à travers la lunette (14°), avec cercle noir, fils croisés et graduations.
- La précision du tir ne change pas.

## Vues subjectives : regard libre à la souris

- Touche 5 du pavé numérique (`free_look`) ou case des Options : la souris tourne la vue sans maintenir la molette. Le réglage est conservé ; il est éteint par défaut.
- Le curseur, capturé pendant la vue, est rendu quand un menu circulaire s'ouvre, en pause et à la sortie de la vue.

## Vues subjectives : action au réticule

- Touche U ou 0 du pavé numérique (`view_action`) : une seule touche pour agir sur ce que vise le réticule, à moins de 5 m. L'action est annoncée sous le réticule.
- Assommer, ligoter, porter ou déposer un corps, ouvrir, fermer ou crocheter une porte, barrière, mine, ramasser, échelle, caisse, monter dans un véhicule (`PlayerController.view_action`).

## Vues subjectives : indicateur de bruit

- En bas de l'écran, un haut-parleur donne la portée du dernier bruit de l'opérateur (course, équipement, saut, tir…), ou « Silencieux ». Il passe du jaune au rouge si un garde l'entend, murs et météo compris.

## Vues subjectives : changer d'opérateur sans quitter la vue

- Les touches 1 à 6, un portrait ou un clic gauche sur un équipier passent la vue à cet opérateur, à la même personne (`FirstPersonView.switch_to`). Une sélection vide ou de plusieurs opérateurs ramène à la vue de dessus.

## Pélican : vol

- **Tour de piste** (`Pelican.fly_circuit`, environ 80 s) : la rampe se ferme, l'appareil s'élève à la verticale, bascule ses quatre propulseurs, fait un tour à gauche à 45 m et se repose à sa place ; la rampe se rouvre s'il y a quelqu'un à bord.
- Départ depuis le repère bleu de la place du pilote, ou le cercle bleu au sol (méta `pelican_action` = "circuit"). Objectif `pelican_flight` rempli à l'atterrissage.
- Opérateurs, ennemis et caisses à bord sont emportés. Son, éclat des brûleurs, poussière, et bruit au sol qui intrigue les gardes.
- La caméra suit l'appareil quand un opérateur à bord est sélectionné ; les vues subjectives tournent et s'inclinent avec lui.
- **`FlyoverScenery`** : parcelles, routes et arbres autour de l'aire d'essai, sans collision.

## Mission « Reprise de vol »

- **Mission de nuit** (`scenes/levels/pelican_raid`, ordre 233) : le Pélican, saisi, est gardé dans une enceinte par onze soldats et un projecteur. Porte au sud, brèche à l'ouest.
- Objectifs : prendre les codes de démarrage sur le commandant, saboter le groupe électrogène des verrous au sol, mettre toute l'équipe à bord et décoller, ne perdre personne.
- **Évasion du Pélican** (`extraction`) : depuis la place du pilote, 20 s de préchauffage (bruit des réacteurs, relève de trois soldats), puis la rampe se ferme, l'appareil décolle et quitte la carte. S'il manque quelqu'un ou un objectif, l'opérateur le dit.
- Vue de dessus : les ennemis du pont supérieur sont cachés avec lui.
- Sauvegarde rapide : rampe et préchauffage du Pélican enregistrés.

## Pélican : nouvelle silhouette

- **Extérieur entièrement redessiné** (`PelicanModel`) : corps rond et ventru, tête à verrière panoramique, long bec orange, grandes ailes en « M », queue en éventail de plumes, pattes palmées.
- Quatre propulseurs ronds à aubes : deux gros au bout des ailes, deux plus petits à l'arrière. Ils basculent toujours entre le vol vertical et la croisière.
- Collisions de la coque refaites pour suivre la nouvelle forme ; intérieur, rampe, vol et mission inchangés.

## Serenity : carte d'essai remise

- La carte `test_serenity` est de retour, telle qu'avant son retrait : vaisseau, rampe avant, soute aménagée. Le script `Serenity`, le réglage `commando/assets/model_dir` et `AssetPaths.models_dir()` sont rétablis avec elle.
- Le modèle reste hors du dépôt (`../CommandoAsset/vehicles/serenity`) ; le Pélican garde le vol et la mission.

## Clic sur la carte : interrompre une course

- Clic gauche dans le vide pendant que des opérateurs sélectionnés courent : ils s'arrêtent et restent sélectionnés ; le clic suivant désélectionne comme avant. Un opérateur qui marche n'est pas concerné.
- Le clic droit simple arrête désormais toute course, et plus seulement celle vers un point au sol : caisse, ennemi, véhicule (`Commando.is_running`, `SelectionManager.stop_walkers`).

## Serenity : scène Godot native

- `tools/godot/serenity_scene.gd` convertit les deux glTF en une scène `serenity.scn` : pièces peintes et orientées, matériaux nommés (`Coque`, `Details`, `Hublots`…), collision déjà creusée pour la soute.
- `Serenity` charge cette scène au lieu des glTF : aspect et collision identiques, chargement du vaisseau environ six fois plus rapide.

## Unités coincées dans une embrasure

- Une unité qui coupait trop court un coin de son chemin pouvait buter de face sur un montant de porte ou un bout de rampe, et y rester. Elle revient maintenant au coin, puis repart (`PathWalker`, opérateurs et ennemis).

## Serenity : intérieur complet

- Le vaisseau d'essai se visite à pied sur trois ponts, d'après les plans et images de référence (`SerenityInterior`) :
  - en bas, la soute (passerelles, pont transversal, grand disque au fond), le salon des passagers, l'infirmerie et six chambres ;
  - au milieu, cinq cabines d'équipage, toutes différentes, et les douches ;
  - en haut, le poste de pilotage, le couloir avant, le réfectoire avec cuisine et salon sous la verrière, le couloir arrière et la salle des machines.
- Les ponts sont reliés par des escaliers praticables dans les deux sens : soute, passerelles, équipage, couloir avant et pilotage à l'avant ; trois volées à l'arrière.
- Vue de dessus : les ponts au-dessus de l'opérateur sélectionné sont cachés, clics compris. En vue subjective à bord, la coque ne traverse plus les salles.
- La caméra se centre correctement sur un opérateur en hauteur (`CameraRig.focus_on`).
- Carte `test_serenity` : trois objectifs de plus (pilotage, machines, infirmerie).
- `tools/godot/serenity_scene.gd` creuse la collision autour de toutes les salles ; `serenity.scn` est à refaire avec lui.
- Les outils d'aménagement du Pélican sont partagés avec le Serenity (`ShipInterior`) ; le Pélican est inchangé.

## Vue subjective : rampes et escaliers

- À la première et à la troisième personne, l'opérateur monte les rampes et les escaliers en marchant droit dessus ; il restait au pied, ou passait dessous (`FirstPersonView._step_goal`).
- Plus d'erreur écrite à chaque image dans la console pendant la vue subjective.

## Vaisseaux habitables : vol commun

- **`FlyingShip`** réunit la porte-rampe, le tour de piste, le transport de ce qui est à bord, le son et la sauvegarde rapide, jusqu'ici propres au Pélican. Le Pélican l'utilise ; son vol ne change pas.
- Vue de dessus : la caméra recule devant le vaisseau en vol qu'elle suit, qui ne lui passe plus devant ou derrière.

## Serenity : décollage et atterrissage

- **Tour de piste** (environ 100 s) : la rampe se ferme, les nacelles d'ailes basculent tuyères vers le bas, le vaisseau s'élève à 30 m, fait un tour à gauche à 75 m, puis se repose à sa place. La rampe se rouvre s'il y a quelqu'un à bord.
- Départ depuis le repère bleu derrière le siège du pilote, ou le cercle bleu au sol à gauche du nez (méta `serenity_action` = "circuit"). Objectif `serenity_flight`.
- **Effets** (`SerenityEngines`) : flammes et lueurs des nacelles et du réacteur arrière, anneau gravitationnel qui tourne, poussière du sol sous chaque nacelle (elle coupe la vue sur sable ou neige), feux anticollision et éclats blancs, projecteurs d'atterrissage, assiette dans les virages, son, et bruit au sol qui intrigue les gardes.
- Opérateurs, ennemis et caisses à bord sont emportés ; la caméra et les vues subjectives suivent le vaisseau.
- Carte `test_serenity` : campagne survolée autour de l'aire (`FlyoverScenery`), dézoom plus large.

## Caméra : monter et descendre (R, F)

- R (maintenue) monte la caméra, vue plus plongeante, jusqu'à 85° ; F la descend, vue plus rasante, jusqu'à 20° (`camera_tilt_up`, `camera_tilt_down`). L'inclinaison d'origine reste 35°.
- En vue subjective, les mêmes touches lèvent et baissent les yeux.
- **Touches déplacées** : « Stop » passe de F à W, « Recharger » de R à M (AZERTY). Toutes se règlent dans « Touches du clavier ».

## Configuration : vue la plus rasante

- Page « Configuration », rubrique « CARTE » : barre « Vue la plus rasante », de 10° à 35° au-dessus du sol (20° au départ). C'est la limite de la touche F (`Settings.low_angle`).

## Réglages après une partie

- Changer un réglage dans la page « Configuration » après avoir joué une carte n'écrit plus d'erreur : le panneau d'options du niveau quitté restait abonné aux réglages (`OptionsPanel`).

## KA-50 Stingray : drone de transport armé, six places

- Quatrième cellule du convertible (`Tiltrotor.Airframe.STINGRAY`, `StingrayModel`), construite en code d'après les images de `CommandoAsset/vehicles/stingray` : nez en plaque hexagonale, deux nacelles à soufflante carénée, empennage en V, quatre paniers hexagonaux de sept roquettes et un panier rond, boule optronique, patins. Environ 15 m de long et 12 m de large.
- Pour emporter six opérateurs, le fuselage est élargi et rehaussé, avec une soute (deux rangs de trois sièges) et une rampe sous la queue. Pas de pilote : c'est un drone.
- Il garde tout le jeu du convertible : stationnaire, déplacement, rappel, treuil, extraction, insertion, deux passes d'appui feu. La double Gatling sous le nez se sert depuis le pupitre de la soute (« Tourelle ventrale »).
- Rebords de rampe (`TiltrotorModel.ramp_rail`) : la navigation contourne le bout de la rampe au lieu d'en couper le flanc. Seul le Stingray en a.
- Carte d'essai `test_stingray`, sans ennemis : six opérateurs, un Stingray posé, un second à appeler par radio. Entrée « KA-50 Stingray (6 places) » dans la palette de l'éditeur.

## Menu principal figé après une partie

- Revenir au menu principal par le menu pause (Échap, « Menu principal ») ne laisse plus le jeu en pause : tous les boutons du menu répondent, « Quitter » compris. La confirmation (`ConfirmDialog`) lève toujours la pause avant de quitter la partie.

## Stingray : décollage, tour de piste et atterrissage

- « Tour de piste » dans le menu de bord (`Tiltrotor.fly_tour`) : la rampe se relève, l'appareil décolle à la verticale, accélère à 32 m/s, monte à 45 m, vire deux fois à gauche, revient à sa place, s'y pose et rabaisse la rampe (environ 55 s). Parti d'un stationnaire, il y revient. Si quelqu'un se tient sur l'aire, il attend au-dessus qu'elle se libère.
- La caméra et les vues subjectives suivent l'équipe à bord ; la coque reste opaque pendant le tour (la touche de la coque la rend transparente).
- « Vol rapide » : le Stingray traverse la carte jusqu'au point cliqué (36 m/s).
- Effets : nacelles qui piquent avec la vitesse, flammes et lueur des tuyères selon la poussée, feux rouges clignotants, éclats blancs au bout des ailes, projecteurs d'atterrissage près du sol (tous éteints en vol tous feux éteints), en plus de la poussière et du son.
- Carte d'essai : cercle bleu qui lance un tour à vide, vu du sol ; campagne autour de l'aire ; objectif « Faire un tour de piste » (`tour_objective`).
- Correction : le feu blanc de l'aileron arrière gauche ne se décolle plus en vol (il suivait la bascule d'une nacelle).

## Stingray : entrée et sortie en vol dans la soute du Serenity

- « Se garer dans le Serenity » dans le menu de bord (`Tiltrotor.dock`), posé ou en stationnaire : l'appareil rejoint le côté du vaisseau, passe sous le cou, s'aligne devant la porte, entre à reculons et se pose à l'avant de la soute, rampe abaissée. La rampe du vaisseau s'ouvre seule.
- « Sortir de la soute » (`undock`) : il ressort nez devant et reste en stationnaire à côté du vaisseau.
- Quelqu'un sur le passage : il attend, puis renonce après 20 s. Pendant la manœuvre, la rampe reste ouverte et le Serenity ne décolle pas.
- Garé, il est arrimé : il suit le Serenity pendant son tour de piste, avec ceux qui sont à bord. Il ne peut pas sortir en vol.
- Carte d'essai du Serenity : un Stingray près de l'équipe, objectif « Garer le Stingray dans la soute » (`dock_objective`) ; deux piles de caisses reculées vers le fond.

## Carte du Serenity : aide au décollage

- Une fenêtre d'astuce explique, dès le début, comment faire décoller le Serenity, du sol ou avec l'équipe à bord. Elle se ferme (×), se rouvre (« ? Astuce ») et revient quand un opérateur passe sur le « ? » jaune, près du départ.
- Les deux cercles portent une étiquette, « DÉCOLLAGE » et « RAMPE », visible à travers la coque.

## Documentation à jour

- `assets/TEXTURES.md`, « Avoir le modèle du Serenity » : où ranger `serenity.scn`, comment le refaire depuis les glTF ou le fichier Blender (commandes rejouées, résultat identique), comment vérifier. Résumé dans le README.
- README : menus du Stingray, sélection de 1 à 6, durée de la suite de tests, variable `COMMANDO_MODELS` pour le jeu exporté ; les rubriques « Campagne » et « Éditeur de mission » étaient mélangées.
- `KEYBOARD_ACTION.md` : inventaire des touches refait d'après l'InputMap (toutes les lettres sont prises).
- `MISSION_EDITOR.md`, `CAHIER_DES_CHARGES.md`, `DECISIONS.md`, `CLAUDE.md` : Stingray, inclinaison de la caméra, renvois.

## Astuces : touche F4 et choix retenu

- F4 masque ou affiche la fenêtre d'astuce (didacticiel, carte du Serenity) ; la touche est rappelée sur les boutons et se règle dans les options.
- Carte du Serenity : astuce masquée, elle reste fermée aux parties suivantes ; la rouvrir annule ce choix. Passer sur le « ? » jaune l'affiche toujours. Le didacticiel, lui, l'ouvre toujours (`TutorialStation.remember_as`).
- La fenêtre d'astuce se déplace par son titre et se redimensionne en hauteur par la poignée du bas ; une barre de défilement apparaît si le texte ne tient pas. Place et hauteur sont retenues, pour toutes les cartes ; un double clic sur le titre rend celles d'origine.

## Interface déplaçable

- Les cartouches des opérateurs (ensemble) et la barre des commandes se déplacent en les glissant ; leur place est retenue et elles restent en entier à l'écran (`HudMover`).
- Un clic simple agit comme avant ; un glissement ne sélectionne personne et ne déclenche aucune commande. Un opérateur est donc sélectionné quand on relâche le bouton de la souris, et non à l'appui.
- Options : « Remettre l'interface en place » (cartouches, commandes, fenêtre d'astuce).

## Wardog : robot quadrupède

- Nouveau véhicule `Wardog` (dérivé de l'`Hexapod`) et son modèle `WardogModel`, construit en code d'après les images de référence (`../CommandoAsset/vehicles/wardog/`) : torse blindé olive à plaques chanfreinées, tête de capteurs au bout d'un cou articulé (trois objectifs, bandeau lumineux), deux missiles à bandes jaunes le long des flancs, cadre porte-charge sur le dos avec une tourelle en caisson, deux antennes fouets, flexibles en boucle sur la croupe, quatre pattes de chien à gros vérins ronds et pieds à quatre griffes.
- Robot géant : son torse a la taille du fuselage du Convertible (environ 20 m de long, 4,2 m de large, 3,5 m de haut) ; 24 m du nez à la croupe, 11 m au sommet de la tourelle. Le modèle est construit à petite échelle puis agrandi (`WardogModel.SIZE`), le torse allongé (`STRETCH`).
- Quatre places dans le torse : pilote, tireur de la tourelle (12,7), deux passagers. Marche au trot (diagonales), 6 m/s, pivot lent, pieds plantés et caisse qui suit le relief ; pattes en cinématique inverse (coude vers l'arrière, genou vers l'avant, jarret).
- Deux missiles antichar (menu de bord, tireur ou passager, robot à l'arrêt) : chacun disparaît de son rail une fois tiré. Avec un équipage, la tête balaie les alentours (radar de l'hexapode).
- Carte d'essai « Essai du Wardog » (`scenes/levels/test_wardog`), sans ennemis : butte, rochers, portail, épaves de chars ; objectif : conduire le robot jusqu'au cercle jaune. Entrée « Wardog » dans la palette de l'éditeur, ligne dans l'aide (F1).
- L'hexapode lit maintenant ses réglages de marche, ses places et sa hauteur dans son modèle (`rest_feet`, `gait_groups`, `seat_spots()`…), sans changement de comportement.

## Wardog fidèle aux images

- Modèle refait sur les silhouettes relevées dans la planche de référence (vues de côté, de dessus, de face) : poitrail haut et profond, dos plat, ventre qui remonte vers une croupe fine, tête en coin plus grande à face inclinée (bandeau lumineux, trois objectifs) et articulation ronde sur la joue, épaulières et cuissards épais plus larges que le torse, gros disque de hanche, pattes presque droites (épaule et hanche, coude ou genou, poignet ou jarret), pieds longs et larges à quatre griffes.
- Agrandi d'un bloc (×5,2) au lieu d'un torse étiré : il garde la longueur du fuselage du Convertible (20 m de torse) avec les proportions des images, 16 m au sommet de la tête. Trot à 8 m/s ; carte d'essai inchangée.

## Wardog : la course

- Double clic droit au sol (opérateur à bord sélectionné) : le Wardog court jusqu'au point, à 18 m/s au lieu de 8, foulées plus rapides (jusqu'à 0,16 s) : la foulée ne dépasse pas ce que les pattes atteignent (`HexapodModel.max_stride`), et le pied se pose un peu en avant de sa place (`land_ahead`) pour ne pas traîner derrière, et ses pas s'entendent à 40 m au lieu de 22. Il reprend le pas à l'arrivée ou au prochain ordre simple.
- `HexapodModel.fast_speed` : vitesse à laquelle la foulée est la plus courte (3 m/s pour l'hexapode, inchangé) ; `Hexapod._step_noise()` : portée du bruit d'une foulée.

## Wardog : bassin

- Les pattes arrière sont reliées au torse : un bassin blindé sous la croupe, entre les cuissards, porte l'axe des hanches ; les cuissards remontent jusqu'au flanc.

## Wardog : montée par les rampes des flancs

- Pour monter, il se baisse (torse descendu, pattes repliées, ventre à deux mètres et demi du sol sans le toucher), la porte de chaque flanc s'abat vers le bas, puis la rampe repliée en accordéon bascule et se déplie panneau par panneau jusqu'au sol (environ 5 s).
- Chacun va au pied de la rampe la plus proche et monte à pied jusqu'à sa place ; une fois tout le monde à bord, il replie les rampes, ferme et se relève. Pour descendre : la rampe du côté de sa place. Il ne repart qu'une fois relevé ; ses collisions de torse descendent avec lui.
- `WardogModel.hatch_goal`, `is_hatch_open()`, `ramp_points()` ; `Wardog._climbers`.

## Wardog : la cabine

- Cabine dans le torse, au niveau du seuil des portes : poste de pilotage au poitrail (siège, pupitre, trois écrans des caméras de la tête, manches), cloison basse, poste du tireur sous la tourelle (siège, colonne du périscope, poignées, écran), sas balisé entre les deux portes, banquettes des passagers face à face, râteliers contre la croupe.
- À bord, les opérateurs sont assis et visibles à leur place (comme dans le Viper) ; les places suivent le torse quand il se baisse ou se balance. Ils marchent de la rampe jusqu'à leur siège, et de leur siège à la rampe pour descendre.
- Vu du dessus, la coque s'estompe sur l'équipage (`Wardog.ABOARD_FADE`) ; la cabine reste nette (méta `occlusion_keep`), sans ombre.

## Wardog : pattes repliées sans se croiser

- Baissé, le haut des pattes ne descend plus sous le bas : les pieds glissent (avant un peu en arrière, coudes repliés vers l'arrière ; arrière sous le ventre, genoux en avant), métacarpes et jarrets se couchent, et le torse descend un peu moins (ventre à 3,5 m). Pas de foulée tant qu'il est baissé (`HexapodModel.hold_feet`).
- Rampe à six panneaux (13 m) pour garder une pente douce ; pied de rampe à 14,6 m du flanc.

## Wardog : transparence et marche dans la cabine

- Avec un équipage, tout le robot s'estompe (coque, tête, pattes, portes, rampes), plus seulement ce qui cache un opérateur ; la cabine reste nette. [O] (`toggle_aircraft_hull`) le rend opaque, puis à nouveau transparent.
- En vue subjective, l'opérateur à bord se lève et marche dans la cabine (1,6 m/s, 3 m/s avec la touche de variante), sans quitter le plancher ; il se rassied à sa place en quittant la vue (`Wardog.cabin_step`).

## Wardog : seul le corps s'estompe

- Avec un équipage, seul le corps s'estompe (torse, bassin, portes) ; pattes, tête, tourelle et missiles restent opaques (`WardogModel.hull_meshes`).

## Wardog : il enjambe les obstacles

- Rochers, murs, murets et talus de moins de 4,5 m (`Wardog.STEP_OVER`) : son chemin passe par-dessus (carte de navigation sans les obstacles bas, marche franchissable de 4,5 m : `VehicleNavigation`, méthode `nav_climb`), son gabarit ne commence qu'au-dessus, ses pieds se posent sur les rochers, le haut des murs et les talus, et sa hauteur suit celle de ses pieds.
- `HexapodModel.ground_mask`, `ground_up`, `ground_down`, `ground_exclude` : où un pied se pose.
- Carte d'essai : un muret de 2 m en travers de la route, un rocher de 3,5 m, un talus de 3 m avant le cercle d'arrivée.

## Wardog : allures et attitudes de chien

- Au trot, le dos ondule ; en course, il galope (pattes avant ensemble, puis pattes arrière), nez en l'air puis en bas, en bondissant ; il penche dans les virages.
- À l'arrêt, la tête flaire de droite et de gauche, nez au sol par moments ; avec un équipage, elle balaie (radar).
- Immobile 8 s, il s'assoit sur son arrière-train (pattes arrière glissées sous lui, jarrets à plat, torse cabré) ; il se relève avant de marcher ou de se baisser pour l'embarquement.
- `HexapodModel._pose_extra()` : tangage, hauteur et roulis ajoutés par un modèle dérivé.

## Wardog : le saut

- Un obstacle trop haut pour être enjambé mais de moins de 9 m (`Wardog.JUMP_MAX`) : son chemin passe par-dessus ; arrivé devant, il s'accroupit, bondit en arc (pattes repliées sous lui, nez en l'air puis en bas) et se reçoit en amortissant, avec un choc qui s'entend à 55 m. Il ne saute pas si l'obstacle est plus haut ou si l'endroit où il retombe est encombré ; arrêté en plein bond, il le termine.
- `VehicleNavigation` : méthode `nav_obstacle_height` (obstacles retirés de la carte du véhicule) à côté de `nav_climb` (marche franchissable).
- Carte d'essai : un mur de 7 m en travers de la route.

## Wardog : dressé sur les pattes arrière

- Menu de bord du pilote : « Se dresser » (à l'arrêt, hors embarquement) / « Retomber sur quatre pattes ». Il se cabre, torse reculé au-dessus des pieds arrière glissés sous lui, pattes avant pendantes devant le poitrail ; il retombe de lui-même pour marcher ou se baisser.
- `HexapodModel._supports()` : un pied levé ne compte ni pour la hauteur ni pour l'assiette du corps (dressé, en l'air pendant le saut) ; `_pose_shift()` : recul du corps.

## Wardog : les pattes passent au-dessus du muret

- Pendant une foulée, le pied monte au-dessus de ce qui dépasse sur son trajet (sondé tous les 25 cm, recalculé tant que la cible avance), avec une marge (`HexapodModel.step_margin`, 0,8 m pour le Wardog) : il ne traverse plus un muret plus haut que sa levée de pied.
- Le pied ne se pose plus contre un obstacle : empreinte à sa taille (`foot_radius`, 1,4 m pour le Wardog), places de repli plus loin ou plus près (`landing_tries`), cible qui saute de l'autre côté sans glisser à travers, place revérifiée à la pose.

## Éditeur de mission : tous les véhicules dans la palette

- Palette « Extraction et véhicules » : ajout du Pelican et du Sky Master d'extraction, du Serenity, de la vedette et de l'aéroglisseur ; tous les véhicules du jeu se posent désormais d'un clic.
- Scénario `tools/editor_check/vehicles.gd` : pose dans l'éditeur chacun des 20 véhicules de la palette (alliés et ennemis), vérifie qu'il est construit et que seul son nœud est enregistré, puis annule. Tous passent.
- `tests/levels/test_hill.gd` : type explicite d'une variable (erreur d'analyse qui empêchait le fichier de se charger).

## Tenue Multicam de reconnaissance

- Nouvelle tenue dans l'écran « Opérateurs » (onglet Tenue), d'après une vidéo de référence : Multicam complet, chapeau de brousse camouflé, cagoule et masque grillagé olive sur le bas du visage, chèche olive autour du cou, casque audio.
- Harnais de poitrine sans plaques : quatre chargeurs noirs qui dépassent, poche administrative suspendue avec drapeau basse visibilité, bretelles en H croisées dans le dos.
- Ceinturon rembourré, porte-chargeur de pistolet, grande poche de vidage ouverte sur la hanche gauche, poche médicale, holster de cuisse.
- Bande nominative noire sur l'épaule droite, drapeau basse visibilité sur la gauche (pas de protège-bras) ; gants renforcés, montre, rangers coyote, genouillères.
- Sac d'assaut à poche avant, panneau à scratch olive, poches latérales et sangles.
- Test `test_recon_outfit_wears_its_kit`.
- Chèche affiné : deux tours fins serrés autour du cou, pan mince plaqué sur la poitrine.
- Bande nominative brodée « NEK-666 » (lettres en relief, `SoldierModel.NAME_TAPE`).

## Équipe jusqu'à sept opérateurs

- Écran « Opérateurs » : bouton « + » au bout des portraits pour ajouter un opérateur (Delta, Echo, Foxtrot, Golf, chacun avec son visage), jusqu'à sept ; « Retirer de l'équipe » pour un opérateur ajouté (les trois premiers restent) ; annulable (Ctrl+Z), sauvegardé ; portraits plus étroits au-delà de quatre ; touches 1 à 7.
- En mission : les opérateurs ajoutés arrivent avec l'équipe, en rangs à côté d'elle, du côté le plus loin des ennemis, ramenés sur la navigation ; portrait dans le HUD, indicatif, touche de sélection.
- Touche « Opérateur 7 » (7 du pavé numérique par défaut, modifiable dans les options).
- La campagne reste à trois opérateurs.
- Tests `test_roster_grows_to_seven`, `test_screen_adds_and_removes_operators`, `test_added_operators_join_the_team_on_the_map`.

## Campagne jusqu'à sept opérateurs

- L'effectif de campagne prend tous les opérateurs du joueur au démarrage (trois à sept), une place chacun ; les recrues prennent des indicatifs libres.
- Carte d'opérations : « ajouter un opérateur de la réserve » ouvre une place de plus, jusqu'à sept ; une place vide sans remplaçant reste vide et l'équipe part sans elle, à trois au moins.
- En mission, les opérateurs au-delà de trois arrivent comme hors campagne ; un mort libère bien sa place (opérateur n : n-ième place occupée).
- Tests `test_start_with_seven_operators`, `test_add_place_from_the_reserve`, `test_team_leaves_without_an_unfilled_place`, `test_reserve_member_joins_a_new_place`.

## Bande nominative propre à chaque opérateur

- Chaque opérateur a son indicatif d'équipe sur la bande nominative (`OperatorProfile.name_tape`) : NEK-666 pour Alpha, puis NEK-667 à NEK-672 jusqu'à Golf ; recrues de campagne à la suite (NEK-673 et au-delà).
- Écran « Opérateurs », onglet Identité : champ « Bande nominative » (10 caractères, en majuscules dès la frappe), sauvegardé ; « Même tenue pour l'équipe » ne le copie pas.
- Tests `test_each_operator_has_its_own_name_tape`, bande de Bravo dans `test_recon_outfit_wears_its_kit`.

## Sauvegarde rapide jouable

- F5 sauvegarde, F9 recharge (touches modifiables) ; aussi « Sauvegarder » et « Charger la sauvegarde » dans le menu pause, et « Charger la sauvegarde » sur l'écran de fin. Une sauvegarde par mission, gardée d'une partie à l'autre ; la cinématique d'ouverture est sautée au chargement.
- Repris en plus : ordres en cours, préparés et enchaînés, signaux, sélection, vue, pause tactique, objectifs, relevé de mission, charges, couteaux, grenades amorcées, fumigènes et gaz, cordes de grappin, otage, perchoir, plongée et air, rechargement en cours, lots ramassés, état des renforts arrivés.
- Une escalade, un coup, un lancer ou un projectile en vol fait attendre la sauvegarde, qui part dès la fin de l'action (abandon après 15 s).
- Refusée en campagne (pertes définitives) et une fois la mission terminée.
- Les nœuds sans nom fixe (parois du Serenity et du Pelican) retrouvent leur état.

## Construction du site web

- Script `build_website.sh` : exporte la version Linux, vérifie qu'elle se lance, met le site à jour (`update_website.sh`), puis contrôle l'empreinte, les liens et les images de la page. Options `--no-export` et `--serve [port]` ; refuse d'exporter des changements non commités.
- `export_linux.sh --check` ne prend plus pour une erreur les messages de Godot à la fermeture du jeu.

## Correctif : plantage à la fermeture du jeu

- Chaque porte gardait une poignée modèle jamais ajoutée ni libérée (dupliquée pour les deux côtés du battant) : ces nœuds orphelins laissaient leurs ressources de rendu (maillage, matériau, instance) en vie jusqu'à la fermeture, d'où les fuites signalées à la sortie et une corruption du tas (« corrupted size vs. prev_size », arrêt brutal). Les deux poignées partagent maintenant maillage et matériau, sans modèle. Vérifié : plus aucune fuite à la fermeture sur les 31 missions et le menu.

## Se tourner sur place (Ctrl + A / Ctrl + Z)

- Un opérateur seul sélectionné se tourne sur place à gauche (Ctrl + A) ou à droite (Ctrl + Z) tant que la touche est tenue, sans bouger ; un ordre en cours (marche, tir) est annulé. Rien si plusieurs opérateurs sont sélectionnés, en vue subjective ou pendant la pause.
- La caméra ne pivote ni n'avance pendant ce temps ; A et Z seuls la commandent toujours.
- Touches modifiables dans les options ; aide (F1), README.
- Test `test_selected_operator_turns_in_place`.

## Animation de rotation sur place

- Un soldat (opérateur ou ennemi) qui tourne sans avancer piétine : petits pas alternés dans le sens du virage, pied levé tourné vers le virage, épaules et tête en avance, bassin en retard ; accroupi, il pivote sur le genou à terre (le pied avant se décale) ; couché, il se décale sur les coudes. Les pieds se reposent à plat dès qu'il s'arrête. Mesuré sur la vitesse de lacet du modèle (dans le repère de l'engin qui le porte) : vaut pour Ctrl + A / Ctrl + Z comme pour un soldat qui se tourne vers une cible.
- Test `test_turning_in_place_steps`.

## Erebus, remorqueur lourd, et sa carte d'essai

- Nouveau vaisseau `Erebus` (`scripts/props/erebus.gd`) sur le modèle `ErebusModel` : 122 m de long, 113 m d'envergure aux propulseurs, inspiré du remorqueur du film « Alien » mais nom, plan et détails propres au jeu. Coque à facettes très détaillée : face avant en caisson à bec, cou, corps élargi vers l'arrière, trois tuyères, bosse dorsale (poste de commandement, modules de vie), quatre jambes, deux propulseurs latéraux pivotants, neuf postes de mitrailleuse lourde (dessus, flancs, dessous).
- Intérieur visible en coupe : poste de pilotage aménagé, centre de commandement, ordinateur central, infirmerie, cuisine et salle de repos, soute à quatre Stingray sur monte-charge ventral, machineries, salle des machines ; pont haut avec armurerie, salle de conférence et douze chambres avec salle d'eau ; passerelle du poste de commandement.
- Vol (`FlyingShip`) : les propulseurs se dressent, il décolle à la verticale (flammes, poussière, bruit qui intrigue les gardes), les recouche pour la croisière sur ses tuyères arrière, fait un grand tour et se repose à sa place.
- Monte-charge ventral au ras du sol : ce qui est dessus quand il remonte part dans la soute et voyage avec le vaisseau ; il redescend le déposer après l'atterrissage.
- Vue de dessus, la coque se coupe quand elle cacherait un opérateur (dessous ou dans la soute).
- Carte d'essai `test_erebus` : plaine de 640 m, huit collines, un hameau, un poste, une ferme, aire bétonnée ; pupitres du monte-charge et du décollage, pastille de décollage sur le plateau ; quatre objectifs.
- Palette de l'éditeur de mission : « Erebus (remorqueur lourd) ».
- Tests `test_erebus.gd`.

## Soute de l'Erebus praticable

- La soute se visite à pied : plancher autour du puits, plateau du monte-charge quand il est en haut, établi, caisses, fûts, cage d'ascenseur et glissières solides ; coque creusée autour (toit et flancs).
- Navigation propre à la soute, recalculée à chaque manœuvre du monte-charge (trou quand il est en bas), coupée en vol ; celle de la carte n'est toujours jamais recalculée.
- Le monte-charge porte dans les deux sens : ceux qui sont sur le plateau voyagent figés et repartent à pied à l'arrivée, en haut comme en bas.
- Deux pupitres dans la soute : monte-charge (pastille jaune, à l'avant) et décollage (pastille bleue, au fond). À l'atterrissage, le monte-charge reste en haut ; ceux de la soute la retrouvent.
- Vue de dessus coupée au ras du sol : la soute laisse passer les clics vers le sol.
- Carte d'essai : pupitres de la soute, objectif « Monter dans la soute », aide et fiche mises à jour. Tests adaptés, test de la navigation de la soute.

## La croix de la fenêtre ouvre le menu pause

- Pendant une mission, cliquer sur la croix de la fenêtre ouvre le menu pause au lieu de fermer le jeu : on quitte par son bouton « Quitter ». Menu déjà ouvert : il reste. Mission terminée (écran de fin) ou hors mission : la croix ferme le jeu comme avant.
- Test `test_window_close_button_opens_the_pause_menu_during_a_mission`.

## Correctif : avertissement de navigation sur la carte de l'Erebus

- Au chargement de `test_erebus`, Godot signalait 11 erreurs d'arêtes dans la navigation (« Navigation region synchronization had 11 edge error(s) »). Elles venaient des pieds des collines, placées à des coordonnées rondes, en combinaison entre elles et avec les bâtiments. Les collines sont décalées de quelques centimètres : plus aucun avertissement.

## Postes de tir de l'Erebus

- Trois pupitres rouges dans la soute : un opérateur qui s'y tient sert les tourelles du dessus (3), des flancs (4) ou du dessous (2). Elles cherchent seules l'ennemi le plus proche dans leur champ (mitrailleuses lourdes, 120 m, rafales, bruit) et tirent au sol comme en vol : le servant reste à son poste, emporté.
- Chaque tourelle tourne autour de son axe vers sa cible ; champ de tir selon sa place (dessus : de l'horizon à un peu dessous ; dessous : vers le bas ; flancs : de leur côté).
- Carte d'essai : champ de tir de six gardes désarmés et immobiles, objectif « Abattre les six cibles » (`targets_objective`), aide mise à jour.
- Tests `test_operator_at_a_gun_station_mans_its_turrets`, `test_turrets_cover_only_their_side`.

## Image de fond de l'écran de chargement

- L'écran de chargement d'une mission montre l'équipe en opération au lieu d'un fond uni : cinq scènes rendues dans le jeu (`assets/ui/loading/`), choisies selon l'ambiance de la carte (désert, ville, neige, nuit ; une ambiance sans image prend le désert), assombries, avec le titre et l'étape dans un bandeau en bas de l'écran.
- Test `test_background_picture_matches_the_mission_mood`.

## Plateforme pétrolière

- Nouvelle mission « Plateforme pétrolière » (`scenes/levels/oil_rig`) : en pleine mer, l'équipe part d'un aéroglisseur de débarquement à 150 m, le mène au ponton d'accostage (rampe posée sur la zone hachurée) et investit la plateforme tenue par douze gardes. Objectifs : accoster et débarquer, prendre la salle de contrôle, neutraliser toute la garnison, ne perdre personne.
- `OilRig`, plateforme procédurale tout acier : quatre jambes en treillis (zone de marnage jaune, anodes, conduites montantes), ponton au ras de l'eau (défenses, bittes, fret), pont inférieur (têtes de puits, réservoirs, séparateurs verticaux, pompes, groupe électrogène, manifold, rack de tuyauterie), pont principal (halle de procédé avec séparateurs, compresseur, module glycol et bardage ; derrick sur son plancher de forage, râtelier de tiges, traiteur vertical, conteneurs, grue du ponton, torchère au bout de sa flèche, canots de sauvetage suspendus), pont supérieur (salle de contrôle et local radio, cheminées des turbines, mât d'antennes, grue), hélipont en porte-à-faux. Caillebotis, garde-corps jaunes, nappes de tuyaux sous les plafonds.
- Cinq escaliers extérieurs à deux volées et palier, dans leur cage, relient les niveaux ; la navigation les suit.
- Coupe : sur un pont couvert, les ponts au-dessus s'effacent avec leurs gardes, et les clics les traversent ; les touches d'étage choisissent le pont affiché.
- Palette de l'éditeur de mission : « Plateforme pétrolière ».
- Tests `tests/levels/test_oil_rig.gd`.

### Extraction sur l'hélipont

- L'hélipont de la plateforme devient une vraie aire d'atterrissage : un MH-60L DAP d'extraction, appelé par radio, arrive de l'ouest par la mer et s'y pose ; nouvel objectif « Repartir par l'hélicoptère d'extraction ».
- Test `test_extraction_helicopter_lands_on_the_helideck`.

## Plateforme pétrolière : approche de nuit

- La mission se joue à 2 h 30 : lune, brume sombre, plateforme éclairée (`OilRig.lamps` : plafonniers du pont inférieur, projecteurs des ponts, lampadaires du ponton, balisage vert de l'hélipont), torchère qui se voit de loin.
- Quatre projecteurs balaient la mer depuis les ponts : un opérateur pris dans leur tache, même à bord de l'aéroglisseur, donne l'alerte.
- `Searchlight.spot_drop` : un projecteur posé sur un pont éclaire la surface en contrebas.
- Test `test_night_searchlights_sweep_the_sea_below_their_deck`.

## Plateforme pétrolière : canot de patrouille

- Un canot armé (`BoatPatrol`) fait la navette autour de la plateforme, au nord, à l'est et à l'ouest, phare allumé : il repère qui est à découvert dans son cône et donne l'alerte.
- Les armes montées (canon de l'aéroglisseur, tourelles) prennent aussi les canots de patrouille pour cible, faute d'ennemi à pied, comme les pick-ups armés ; un canot neutralisé n'en est plus une.
- Test `test_patrol_boat_circles_the_rig_and_the_cannon_can_take_it`.

## Plateforme pétrolière : accès à la nage

- Aéroglisseur arrêté en mer, rampe baissée : un passage (échelle) relie le bas de la rampe à l'eau ; seuls les nageurs l'empruntent. Il disparaît quand la rampe se relève.
- Deux échelles montent de la mer au pont inférieur (côtés ouest et nord de la plateforme) : les nageurs abordent sans passer par le ponton.
- Nappes d'eau de la carte recentrées sur le ponton, pour que leur zone de nage se raccorde à son bord.
- Tests `test_swimmers_leave_the_hovercraft_at_sea_and_climb_a_leg_ladder`, `test_driving_off_removes_the_swim_link`.

## Plateforme pétrolière : grappin

- Nouveau lot de ravitaillement « grappin » (`SupplyPickup.Kind.GRAPNEL`, rouleau de corde orange et crochet) : un opérateur qui passe dessus en prend un s'il n'en a pas.
- Deux grappins sont posés sur le pont de l'aéroglisseur de la plateforme.
- `GrapnelRope.HEIGHT_META` : un sol peut permettre un dénivelé plus grand que 9 m ; le pont inférieur de la plateforme s'atteint ainsi au grappin depuis le ponton (9,75 m).
- Test `test_grapnel_reaches_the_cellar_deck_from_the_pontoon`.

## Plateforme pétrolière : alarme générale

- `OilRig.alarm` : quand un garde de la plateforme passe en alerte, la sirène retentit 4 s plus tard (haut-parleurs sur chaque pont) ; toute la garnison accourt vers lui et les renforts listés (`OilRig.reinforcements`) se mettent en route.
- Sur la carte : deux renforts sortent du local radio, trois des quartiers du pont inférieur.
- Salle de contrôle prise avant : pas de sirène.
- Nouveau son « sirène » (hululement).
- La plateforme se sauvegarde (objectifs, alarme).
- Tests `test_general_alarm_wakes_the_rig_and_calls_reinforcements`, `test_no_siren_once_the_control_room_is_taken`.

## Plateforme pétrolière : local radio

- `OilRig.radio_call` : à l'alarme générale, si aucun opérateur ne tient le local radio, la garnison appelle des renforts ; sur la carte, un DAP qui se pose sur l'hélipont avec quatre soldats, au bout d'un compte à rebours de 75 s.
- Un opérateur qui prend le local radio (sans ennemi debout dedans) avant leur arrivée coupe l'appel.
- `Reinforcements.cancel()` et `is_counting()`.
- Test `test_radio_room_calls_a_helicopter_until_an_operator_takes_it`.

## Plateforme pétrolière : relève et bavardage

- Deux gardes bavardent au pied des conteneurs du pont principal (`talk_partner`).
- La sentinelle du ponton est relevée toutes les 4 min (la première à 2 min 30) par un garde qui se repose au pont inférieur (`GuardRelief`).
- Test `test_chatting_guards_and_pontoon_relief`.

## Plateforme pétrolière : tireur sur le derrick

- La plate-forme d'accrochage du derrick devient un sol solide avec garde-corps, tournée vers le pont principal (`OilRig.MONKEY_BOARD`).
- Un tireur d'élite y est posté : vue longue et étroite, tir lent mais précis jusqu'à 40 m.
- Ce qui dépasse du pont principal hors du pont supérieur (derrick) s'efface avec le pont principal.
- Test `test_sniper_on_the_derrick_overlooks_the_main_deck`.

## Plateforme pétrolière : sabotage

- `OilRig.sabotage_objective` : une explosion (charge, grenade) contre les têtes de puits ou les séparateurs les embrase (flammes, lumière vacillante) ; les deux en feu, l'objectif est rempli et un compte à rebours de 3 min s'affiche.
- À zéro, la plateforme saute : explosions en chaîne, et quiconque est encore dessus (hors appareil en vol) meurt.
- Objectif bonus `rig_sabotage` sur la carte (ajouté aux objectifs facultatifs).
- Test `test_charges_on_wellheads_and_separators_blow_the_rig_after_evacuation`.

## Plateforme pétrolière : otages

- `Vip.captive` : un otage retenu reste accroupi et les gardes ne le prennent pas pour cible, jusqu'au premier ordre d'un opérateur (« Suivre », « Attendre ») ; son étiquette dit « Otage ».
- `Vip.headwear`, `Vip.headwear_color` : couvre-chef d'un civil (casque de chantier blanc des employés).
- Deux employés de la plateforme sont retenus au local radio ; l'hélicoptère d'extraction ne repart pas sans eux (objectif `vip_alive`). L'explosion de la plateforme les tue aussi.
- Test `test_hostages_wait_in_the_radio_room_until_an_operator_takes_them`.

## Plateforme pétrolière : vanne d'arrêt d'urgence

- Pupitre d'arrêt d'urgence contre la paroi ouest de la salle de contrôle (armoire, volant rouge, repère jaune au sol).
- Un opérateur qui y reste 2,5 s, sans ennemi debout dans la salle, ferme la vanne : la torchère et sa lumière s'éteignent ; objectif `rig_valve` (`OilRig.valve_objective`).
- Test `test_emergency_valve_puts_out_the_flare`.

## Plateforme pétrolière : houle, écume, mouettes et sons

- `Water.swell` : la surface ondule en longues vagues (dessin seulement), crêtes un peu plus claires ; elle monte d'autant pour que le creux reste au-dessus du fond. Houle de 20 cm autour de la plateforme.
- `RigAmbience` (`OilRig.ambience`) : écume animée au pied des quatre jambes ; six mouettes perchées (garde-corps, hélipont, ponton) qui s'envolent en criant quand un opérateur passe à moins de 6 m ; ronronnement des machines (turbines, compresseur, groupe électrogène) et vent du large.
- Nouveaux sons : « machinery », « wind » (boucles), « gull ».
- Test `test_sea_swells_foam_beats_the_legs_and_gulls_take_off`.

## Plateforme pétrolière : intérieurs

- Quartiers d'équipage sous le pont supérieur (bâtiment fermé du pont principal, porte au sud du couloir de la halle) : couchettes superposées, table de cantine et bancs, casiers, réfrigérateur ; un garde au repos à la table.
- Atelier ouvert au pont inférieur : établi et étau, panneau d'outils, tour, caisses à outils, rangée de casiers ; la place devant les casiers cache un corps (`HidingSpot` abri).
- `OilRig._building` prend le pont du bâtiment.
- Test `test_crew_quarters_and_workshop_are_furnished_and_reachable`.

## Plateforme pétrolière : pièces mobiles

- Les deux grues pivotent lentement sur leur fût (± 26°, en 70 s) ; sous la grue sud, une palette de fûts pend au crochet et se balance.
- Monte-charge sur le ponton, contre le bord du pont inférieur : puits en treillis (solide), cabine chargée de caisses qui monte et descend toutes les 23 s.
- Test `test_cranes_slew_the_load_swings_and_the_goods_lift_runs`.

## Plateforme pétrolière : tempête

- Averse poussée par un vent fort sur la plateforme (`Rainfall`, vent de la carte à 3,8 m/s : la fumée file vite) : les gardes voient moins loin (75 %) et entendent moitié moins les bruits discrets, dont l'aéroglisseur.
- `Rainfall.aim_factor` et `WeatherParticles.aim_factor_of` : une tempête réduit la précision des tirs des opérateurs (`Commando.steadiness`) comme des gardes ; 80 % sur la plateforme.
- Test `test_storm_covers_noise_and_hampers_fire`.

## Plateforme pétrolière : noms des ponts

- Sur la plateforme, le bandeau d'étage de vue nomme le pont affiché (« pont inférieur », « pont principal », « pont supérieur ») au lieu de « rez-de-chaussée », « étage 1 »… (`OilRig.VIEW_NAMES`, `PlayerController.view_level_name`).
- Test `test_view_banner_names_the_decks`.

## Plateforme pétrolière : cinématique d'ouverture

- Cinématique filmée en jeu (`ShipCinematic`, 26 s) : la plateforme éclairée dans la nuit et la pluie, la torchère et le derrick, puis l'aéroglisseur qui arrive du large au ralenti, vu de côté puis de haut derrière la poupe ; deux messages radio.
- `HovercraftApproach` : pendant la cinématique, l'aéroglisseur et l'équipe reculent de 26 m vers le large, Alpha prend la barre et le ramène à sa place au régime lent, puis la quitte. Sans cinématique (option, tests, reprise), rien ne bouge.
- Test `test_opening_cinematic_films_the_hovercraft_approach`.

## Carte « Complexe pétrolier »

- Nouvelle carte `oil_rig_complex` : la plateforme pétrolière, de nuit par tempête, agrandie d'une annexe à l'est (option `OilRig.annex`) reliée au pont principal par une passerelle en treillis de 34 m. Annexe : quatre jambes, pont inférieur (dessalement, groupe électrogène, réservoirs d'eau douce, rack), pont principal (quartiers d'habitation et cantine meublés, mât de télécommunications, conteneurs, canots), échelle de nage au nord, et côté est un appontement au ras de l'eau avec un escalier vers le pont inférieur.
- L'équipe arrive en vedette de patrouille (`PatrolBoat.start_crew` : à bord au départ, Alpha à la barre), plus discrète que l'aéroglisseur ; deux grappins sur l'appontement. Six gardes de plus (appontement, passerelle, ponts de l'annexe, quartiers, cantine), un cinquième projecteur, des renforts qui sortent des quartiers de l'annexe ; le canot armé fait le tour du complexe.
- Vedette : accostage (`_find_berth`) — un clic sur un quai la range bâbord à quai, amarrée ; elle en déborde en repartant. Au large, ni amarres ni passerelle.
- Cinématique d'ouverture : `HovercraftApproach` mène aussi une vedette (l'équipage assis reste à bord).
- Tests `test_oil_rig_complex.gd`.

## Correctif : listes déroulantes de la préparation et de la carte des opérations

- Choisir une tenue enregistrée (préparation) ou un remplaçant (carte des opérations) refaisait la rangée pendant que la liste déroulante se refermait : Godot affichait « Attempt to disconnect a nonexistent connection … 'focus_entered' / 'tree_exited' ». La rangée est maintenant refaite à l'image suivante.

## Carte d'essai « Essai du complexe pétrolier »

- Nouvelle carte `test_oil_rig` : le complexe pétrolier en plein jour, sans ennemis ni projecteurs ni tempête.
- `OilRig.habitation` (avec l'annexe) : un bloc d'habitation à trois niveaux (`QuartersBlock`, dérivé de `Tower` : escalier intérieur, couloir à chaque étage, coupe par niveau). Rez-de-chaussée : armurerie (râteliers ; munitions, grenades, fumigènes et trousses à ramasser), douches et vestiaire, cantine, cuisine. Premier étage : quatre chambres, un dortoir. Second : salle de commandement, salle de repos, transmissions. Toit-terrasse.
- Machinerie fermée au pont inférieur de l'annexe : deux turbogénérateurs, dessalement, tableaux électriques, pompe.
- Hélipont du convertible au nord de l'annexe, au niveau du pont supérieur, relié au pont principal de l'annexe par un escalier ; le convertible (sans objectif) y est posé.
- Tourelles de défense (`DefenseTurret`) : mitrailleuse lourde derrière un muret ; un opérateur debout sur le disque rouge la sert, elle tire seule sur l'ennemi le plus proche dans son champ. Deux sur le toit du bloc, une sur l'annexe, deux sur la plateforme.
- Plateformes armées (`TurretPlatform`) : quatre petites plateformes en mer autour du complexe, chacune avec une tourelle tournée vers le large et une échelle de nage.
- L'aéroglisseur est à quai au ponton de la plateforme, la vedette à l'appontement de l'annexe.
- Tests `test_oil_rig_trial.gd`.

## Quai d'amarrage de l'aéroglisseur

- Nouveau décor `HovercraftDock` : ponton flottant à la mesure du grand aéroglisseur, zone hachurée où poser la rampe (chevrons, flèches), grosses bittes, défenses, poste de carburant (citerne, pompe, enrouleur), guérite du chef de quai, manche à air, lampadaires, bouée. `berth_point()` donne où ranger l'aéroglisseur, `in_berth()` si un point est sur la zone.
- Carte d'essai du complexe pétrolier : le quai est accolé à l'ouest du ponton de la plateforme, l'aéroglisseur y est rangé, rampe abaissée sur la zone.

## Correctif : infobulles de la liste des cartes

- Les descriptions de la liste des cartes n'ont plus d'infobulle (le texte complet est dans la préparation) : en faisant défiler la liste à la barre, la fenêtre de l'infobulle faisait écrire à Godot « Attempt to disconnect a nonexistent connection … 'focus_entered' / 'tree_exited' ».

## Hangar du convertible

- Avec `OilRig.habitation`, l'hélipont de l'annexe se prolonge au nord par un hangar à la taille du convertible : trois murs en bardage sur ossature, toit à deux pans, baie de 23 m sous un rideau relevé, ouverte sur la zone de pose. Dedans : établi, armoires à outils, pales de rechange, fûts, tracteur de piste, projecteurs. Le haut des murs et le toit s'effacent quand un opérateur est dedans.

## Remorquage du convertible au hangar

- `HangarTow` : un opérateur sur le disque jaune du poste, contre le mur du hangar de l'annexe, fait rentrer ou sortir le convertible par le tracteur de piste (qui s'attelle au nez, remorque, puis revient se garer). L'équipe à bord voyage dans la soute. Le passage doit être libre.
- Un décollage ou un vol stationnaire ordonné dans le hangar sort d'abord l'appareil (`Tiltrotor.hangar`), puis il part.

## Tourelles tenues par l'ennemi

- `DefenseTurret` : un garde posté sur le disque du servant sert la tourelle dès qu'il est en alerte ; elle tire des rafales sur l'opérateur visible le plus proche dans son champ (portée réduite de nuit, moitié moins loin sur un homme couché, chance de toucher selon la distance et le couvert). Pour la neutraliser : abattre ou assommer le servant, ou la faire sauter (charge, grenade : canon affaissé, plus personne ne la sert). Détruite, elle le reste à la sauvegarde.

## Coupure de courant de la plateforme

- Avec `OilRig.habitation` : un opérateur sur le disque jaune devant le tableau électrique de la machinerie coupe le courant 75 s ; une charge (ou une grenade) sur les turbogénérateurs le coupe 3 min. Les lampes de la plateforme, ses projecteurs et ses tourelles s'éteignent, puis le groupe de secours rétablit le courant (annonces de la radio ennemie). Un garde au calme vient voir le tableau. Les plateformes armées en mer gardent leur courant.

## Clés et armurerie fermée

- Nouvelles clés (`KeyPickup`) : en passer une déverrouille les portes de même `key_id` (`Door.key_id`). Un garde peut en porter une (`Enemy.key_id`) : abattu ou assommé, il la laisse au sol ; elle reste gardée par la sauvegarde.
- `OilRig.armory_key` : l'armurerie du bloc d'habitation est fermée par une porte verrouillée, à ouvrir avec la clé, en la crochetant ou en la faisant sauter. Sur la carte d'essai, la clé traîne dans la cantine.

## Salle de commandement

- Avec `OilRig.habitation` : un opérateur qui entre dans la salle de commandement du bloc d'habitation, sans garde dedans, la prend. Pendant 60 s, un repère rouge flotte au-dessus de chaque garde, vu à travers les murs et les ponts effacés (`GuardReveal`), et l'appel de renforts par radio (`radio_call`) est coupé, en cours ou à venir.

## Vie à bord : emploi du temps des gardes

- `GuardSchedule` et ses créneaux `GuardShift` : chaque garde a une place par tranche horaire (poste fixe, ronde, ou couchette où il dort). Au lancement, chacun est à la place de l'heure de la mission : cantine pleine à midi, dortoir plein la nuit. Quand l'heure tourne, le garde au calme gagne à pied sa nouvelle place. Un dormeur ne voit rien (repère « z z z ») ; un bruit qui l'inquiète ou l'alerte le réveille.
- Tests `test_guard_schedule.gd`.

## Grue de l'annexe

- `RigCrane` : grue sur colonne, plate-forme de manœuvre à 8 m (échelle, garde-corps : un point haut pour un tireur), cabine, flèche en treillis de 27 m, câble et crochet. Un opérateur sur le disque jaune de la plate-forme fait porter le conteneur d'une place à l'autre : il monte au-dessus du bloc, la flèche pivote, il se pose. Posé, il barre le passage et la navigation est recalculée.
- Avec `OilRig.habitation`, la grue est au nord du bloc d'habitation : son conteneur, d'abord à l'écart, peut fermer le débouché de la passerelle sur l'annexe.

## Pétrolier amarré à sa bouée

- `Tanker` : pétrolier de 140 m amarré à une bouée de chargement (aussière de tête, manche flottante). Pont visitable à 9 m : passerelle dans l'axe, nappes de tuyaux et collecteur (couverts bas), grues à manches, treuils et bittes ; château de trois niveaux (escalier, toit-terrasse), cheminée, canot en chute libre. Deux échelles de pilote montent de l'eau au pont. Sa coque cache une embarcation qui approche.
- La carte d'essai du complexe pétrolier le reçoit au nord.
- Eau : la zone de nage est découpée autour des grandes coques (`Water.SWIM_BLOCKERS`) ; la sonde de berge refuse un pont qui surplombe l'eau (la mer du nord de la carte d'essai avait sa zone de nage en l'air) ; une pleine mer sans berge prend la hauteur des autres zones.

## Salle des pompes et local de plongée

- Avec `OilRig.habitation`, le pont inférieur de l'annexe reçoit une salle des pompes (deux pompes d'eau de mer, caissons qui plongent jusqu'à la mer, tableau) et un local de plongée (`DiveLocker`).
- `DiveLocker` : vestiaires, combinaisons, bouteilles. Un opérateur sur le disque jaune y enfile une tenue de nageur (`Commando.suit_up_diver`) : gilet et sac laissés, palmes, recycleur ; sa tenue change à l'écran. Trois tenues ; gardé par la sauvegarde rapide.
- Par la porte ouest de la salle, une échelle descend à la mer dans un caisson ouvert par en dessous : on quitte la plateforme, ou on y entre, à la nage sans passer par le pont.

## Heure réglable sur les cartes d'essai

- La préparation d'une carte d'essai propose l'heure de l'essai : heure de la carte, jour (12:00), crépuscule (19:00) ou nuit (01:00). `LevelRoot.trial_hour` remplace l'heure de la mission ; la lumière du soleil et du ciel, la nuit (jumelles, lampes) et la vue des gardes suivent (`DayCycle`, même sans écoulement du temps).

## Stand de tir du complexe pétrolier

- `TargetPontoon` : ponton-cible flottant (caillebotis sur flotteurs, panneaux-cibles, bouées d'ancrage, fanion).
- La carte d'essai du complexe pétrolier reçoit au sud de la plateforme un stand de tir : six gardes désarmés et immobiles sur le ponton, à portée des tourelles, comme sur la carte d'essai de l'Erebus.

## Mission « Complexe pétrolier : l'otage du dortoir »

- Nouvelle mission (`oil_rig_hostage`) : le complexe pétrolier avec bloc d'habitation, hangar et convertible, de nuit, l'heure qui tourne. Garnier, l'ingénieur, est retenu au dortoir, où deux gardes dorment et un troisième veille (il porte la clé de l'armurerie). Tourelles servies au toit du bloc et au coin de l'annexe, relève à 3 h (`GuardSchedule`), plateformes armées en mer. Approche en vedette ; on repart en convertible depuis l'hélipont de l'annexe, toute l'équipe et l'otage à bord. Salle de commandement, coupure de courant, grue, local de plongée : tout le complexe sert.
- `Tiltrotor.wait_for_vips` : un convertible volé ne décolle pas sans les VIP vivants à bord ; la fin annonce « otage ramené ».
- Tests `test_oil_rig_hostage.gd`.

## Alerte au gaz

- `GasLeak` : collecteur de gaz ; sa purge (2 s au disque jaune) ou une explosion à côté ouvre une fuite de 90 s. Nuage, alarme radio ; les gardes au calme alentour évacuent vers le point de rassemblement des canots, le temps de la fuite. Un coup de feu ou une explosion dans le nuage l'embrase : tous ceux qui s'y trouvent brûlent, à couvert ou non.
- Sur le pont principal de la plateforme, dans la carte d'essai et la mission de l'otage.

## Canots de sauvetage utilisables

- `Lifeboat` : canot pendu à ses bossoirs, au ras du pont. Toute l'équipe et les VIP à bord, la barre le descend à la mer : il file au large (sortie de mission) ou, sur la carte d'essai, attend et remonte. À l'alarme (`coast_alert`), un garde le prépare : sans opérateur à proximité, il part vide alerter la côte et des renforts arrivent.
- Mission de l'otage : le canot est une seconde sortie, et alerte la côte à l'alarme.

## Monte-charge de la plateforme

- `FreightLift` : monte-charge de chantier le long du bord des ponts (mât, plate-forme grillagée avec un seuil qui avance sur le pont). Disques d'appel à chaque pont, disque de départ sur la plate-forme. Il emporte opérateurs, VIP, gardes, corps et caisses ; son moteur fait du bruit au départ et à l'arrivée.
- À l'angle sud-ouest de la plateforme (pont inférieur, principal, supérieur), sur la carte d'essai et dans la mission de l'otage.

## Caméras de surveillance

- `SecurityCamera` : caméra sur potence qui balaie un cône rouge translucide ; un opérateur à découvert dedans 1,2 s donne l'alerte. Éteinte par la coupure de courant de la plateforme ; coupée pour de bon par un opérateur dans la salle de commandement ou les transmissions du bloc (`OilRig.cut_cameras`) ; une explosion la détruit.
- Une caméra sur la passerelle de la carte d'essai, trois dans la mission de l'otage.

## Brouilleur aux transmissions

- `Commando.use_jammer` dans la salle des transmissions du bloc ou le local radio d'une plateforme (`OilRig.jam_radio`) : un boîtier est posé, la radio de la plateforme est coupée quatre minutes. L'appel de renforts en cours tombe, l'alerte générale ne peut plus en lancer, sans avoir à prendre la salle de commandement.

## Hélicoptère de ravitaillement

- `SupplyHelicopter` : un DAP ennemi se pose à heure fixe (annoncée une minute avant à la radio ennemie) et reste deux minutes rampe ouverte. Les gardes au calme les plus proches quittent leur poste pour décharger des caisses (diversion). L'alerte le détourne ou le fait repartir.
- Volé si toute l'équipe est autour sans garde debout à proximité : l'équipe repart avec lui. Dans la mission de l'otage, c'est une troisième façon de repartir (avec Garnier).
- `EnemyTransport` : durée d'attente posée réglable et départ anticipé (`depart`).

## Plongeurs ennemis

- `EnemyDiver` : plongeur ennemi au recycleur qui patrouille sous l'eau le long d'une boucle (reflet à la surface, tache de sa lampe devant lui). Il repère dans sa lampe les nageurs en surface et les plongeurs qui laissent des bulles, et un nageur de combat seulement de tout près ; l'alerte est donnée aux gardes des environs.
- Neutralisé par un opérateur en plongée qui arrive hors de sa lampe, ou par une explosion : il coule.
- Un plongeur autour des piliers de la carte d'essai, deux dans la mission de l'otage (plateforme et annexe).

## Météo changeante en mer

- `SeaWeather` : coup de vent à heure fixe, annoncé une minute avant. La houle de toutes les nappes grossit, la vedette et l'aéroglisseur ralentissent (60 % au plus fort), le convertible ne peut plus décoller au-delà de 70 % du vent ; puis le vent retombe.
- Carte d'essai : après cinq minutes ; mission de l'otage : après dix minutes, pendant quatre minutes.

## Infirmerie et otage blessé

- Bloc d'habitation : la chambre sud-est du premier étage devient l'infirmerie (lit médical, paillasse, armoire à pharmacie). `Infirmary` : 1,5 s sur le disque de l'armoire refait les trousses de soins et donne une trousse d'urgence s'il y a un blessé.
- `Vip.wounded` : un VIP blessé ne suit personne ; 3 s à côté de lui avec la trousse d'urgence le soigne (`Vip.treat`). Garnier est blessé dans la mission de l'otage.

## Torchère dangereuse

- La torchère allumée éclaire de nuit le nord-est de la plateforme (34 m autour de sa bouche) : les gardes y voient un opérateur d'aussi loin que de jour (`StreetLamp.AREA_GROUP`, `OilRig.lights_point`).
- Sa flamme brûle les appareils en vol à moins de 14 m (convertible, appareils ennemis : `take_heat`).
- Fermer la vanne d'arrêt d'urgence éteint la lumière et la chaleur.

## Ouvriers civils

- `RigWorker` : ouvrier en combinaison blanche qui fait sa tournée (comme un passant) pendant ses heures de quart. Un opérateur vu de face à moins de 8 m pendant une seconde le fait crier à l'aide (bruit qui attire les gardes) ; il se terre ensuite, mains en l'air. Approché à 2 m avant, il se tait. L'alerte le fait aussi se terrer.
- Une explosion ou le gaz enflammé qui le touche le blesse : nouvel objectif bonus `no_civilian_hurt` (« ne blesser aucun ouvrier civil »), dans la mission de l'otage.
- Trois ouvriers dans la mission (pont principal, annexe, pont inférieur à partir de 2 h 45), un sur la carte d'essai.

## Pétrolier gardé

- Carte d'essai : un garde en ronde sur le pont du pétrolier, un autre posté sur le toit du château, deux hommes d'équipage en combinaison orange (`RigWorker.overall_color`).
- Un projecteur sur le toit du château balaie le nord de la plateforme, à 110 m.

## Mission « Complexe pétrolier : sabotage silencieux »

- Nouvelle mission (même complexe que l'otage, de nuit) : à la nage, poser une charge contre chacun des quatre piliers de l'annexe (`DemolitionCharges`), puis rejoindre la zone d'exfiltration au large (`SwimExit`) pendant les quatre minutes de la minuterie. L'explosion tue ceux restés sur l'annexe ; la moindre alerte fait échouer la mission.
- `SupplyHelicopter.can_be_stolen` : ici, l'hélicoptère du ravitaillement n'est qu'une diversion.

## Mission « Complexe pétrolier : le pétrolier détourné »

- Nouvelle mission : le complexe de l'otage avec le pétrolier gardé au nord (deux gardes, deux hommes d'équipage, projecteur du château). Prendre la passerelle du château, larguer la manche de chargement à la bouée, repartir à la nage par le puits de la salle des pompes (`SwimExit` au pied du puits).
- `Tanker` : objectifs `bridge_objective` (opérateur sur la passerelle, plus de garde debout dans le château) et `loading_objective` (quatre secondes à la nage contre la bouée).

## Mission « Complexe pétrolier : relève de nuit »

- Nouvelle mission : l'équipe arrive déjà en uniforme de la milice (`StartDisguise`), débarquée de l'hélicoptère du ravitaillement posé au lancement (`SupplyHelicopter.start_landed`). Relever la garde de la salle de commandement (`OilRig.command_objective`), puis repartir avec le ravitaillement suivant, dix minutes plus tard (`disguised_board` : les gardes alentour ne gênent pas une équipe qui passe pour des leurs).
- `SupplyHelicopter` : avec un objectif, il attend que les autres soient remplis avant de partir avec l'équipe. `Enemy.uniform_look`.

## Piste d'atterrissage flottante

- `OffshoreAirstrip` : plateforme de 220 × 46 m sur flotteurs, piste peinte (seuils, axe, marques de toucher) et balisée, trois hangars ouverts sur le côté avec leurs lignes de roulage, tour de contrôle ; appontement à hauteur de bastingage et rampe d'accès. Placée au sud de la plateforme d'essai.

## Navire-base Requin

- `RequinModel` : catamaran furtif de 185 × 51 m d'après les images de référence (étraves perce-vagues, superstructure à facettes, passerelle vitrée, pyramide et mât, pont d'envol arrière).
- `RequinShip` : navire praticable sur trois niveaux (`RequinInterior`) : quartiers d'équipage (infirmerie, cabines, sanitaires, cuisine, carré, salle de repos), passerelle (poste de commandement, opérations, cabine du commandant, transmissions, briefing), soute ; deux escaliers ; coupe quand un opérateur est dedans.
- `AircraftLift` : trois ascenseurs montent les Stingray de la soute aux aires de pose, ou les y redescendent (poste au sol de la soute ; un ordre de décollage dans la soute monte d'abord l'appareil).
- Plateforme d'essai : le Requin remplace la vedette, avec trois Stingray dans sa soute.

## Complexe pétrolier : raccords de structure

- Monte-charge (`FreightLift`) : le mât ne plonge plus dans la mer ; il part sous le premier pont et il est ancré au bord de chaque pont par deux entretoises.
- Hangar du convertible : les entretoises basses de ses poteaux rejoignent les poteaux de l'hélipont au lieu de finir dans le vide.

## Piste d'atterrissage : intérieur des hangars

- Premier hangar : établis sous une mezzanine (rampe, bureau vitré du chef d'escale) où l'on prend le registre des vols (`FlightLog`, compte comme des documents).
- Deuxième : avion en maintenance sous bâche, servantes, escabeau ; troisième : caisses, chariot à bagages, fûts de kérosène qui sautent à une explosion (`FuelDrums`).
- Deux mécaniciens civils (règle des ouvriers) sur la plateforme d'essai ; le haut des murs et le toit d'un hangar s'effacent quand un opérateur y entre.

## Piste d'atterrissage : tour de contrôle praticable

- Escalier extérieur de quatre volées autour du fût, cabine vitrée (pupitres face à la piste, radio) dont le haut s'efface quand on y entre.
- Un opérateur dans la cabine, plus aucun garde debout : tour prise (`tower_objective`), balisage de la piste éteint, radio de l'aérodrome (`radio_call`) coupée.

## Piste d'atterrissage : balisage commandé

- Disque jaune au pupitre de la cabine de la tour et au coffret électrique du pont : un opérateur qui y reste allume ou éteint les feux de la piste.
- De nuit, piste éteinte : `OffshoreAirstrip.landing_problem` ; des renforts aéroportés (`Reinforcements`) qui devaient s'y poser font demi-tour.

## Vedette de liaison

- `ShuttleBoat` : vedette qui fait seule la navette entre ses escales (`stops`), amarrée `wait_time` s à chacune ; on s'y cache à bord ; un opérateur à la barre la prend (vedette ordinaire).
- Plateforme d'essai : navette entre l'appontement du complexe et celui de la piste, déplacé à l'est (loin de l'aéroglisseur).
- Vedettes : l'eau sous un ouvrage posé sur la mer (piste flottante, Requin, pétrolier) n'est plus navigable (`Water.under_blocker`).

## Conduite sous-marine

- `SubseaPipeline` : conduite entre deux ouvrages, devinée sous la surface et jalonnée d'anodes qui luisent (plus fort la nuit) pour guider un nageur.
- Collecteur sous une bouée jaune : un nageur y pose une charge en restant à côté ; elle saute 20 s plus tard (nappe et bouillonnement, bruit, `objective_id`).
- Plateforme d'essai : conduite du ponton du complexe à l'appontement de la piste.

## Plateforme de production

- `ProductionPlatform` : plateforme de 60 × 60 m sur huit jambes, cinq ponts (têtes de puits, séparateurs, turbines et ateliers, habitation, hélipont avec grue et mât radio), reliés par des rampes le long du bord nord.
- Passerelle en treillis vers l'ouvrage voisin (`bridge_to`), appontement et rampe depuis la mer ; un opérateur sur un pont efface ceux du dessus.
- `OilRig.east_link` : ouverture dans le garde-corps est de l'annexe pour la passerelle.
- Plateforme d'essai : la plateforme de production à l'est de l'annexe, dans l'axe de la passerelle, à l'écart de l'appontement de l'annexe et des tourelles en mer ; le Requin et ses Stingray reculés de 25 m vers l'est, mer et fond élargis d'autant.

## Plateforme d'essai agrandie

- Mer, fond, zone de navigation et limites de la caméra agrandis d'environ 60 m de chaque côté (586 × 560 m de mer).

## Vue subjective : décor entier

- En vue subjective (première ou troisième personne), plus aucune coupe : ponts du complexe pétrolier et de la plateforme de production, Requin, hangars et tour de la piste, immeubles à étages, convertible, Prometheus et Mantis restent entiers ; la coupe revient en quittant la vue.

## Curseur par défaut

- La flèche du système est remplacée, dès le lancement, par une flèche claire à contour sombre, dessinée comme les autres curseurs (`GameCursor.Kind.DEFAULT`, `GameCursor.install`).

## Requin : proue redessinée

- Étraves perce-vagues inversées (pointe à la flottaison, arête du haut et pied qui reculent), avant des coques plus haut, flancs rentrants au-dessus du bouchain.
- Entre les coques : avant de la plage en chevron qui plonge vers une voûte en ogive, dessous en ogive jusqu'au tableau.

## Pétrolier « Nordic Spirit » redessiné

- Coque par couples (`TankerModel`) : étrave inclinée, flancs évasés, gaillard surélevé (rampes depuis le pont), bulbe d'étrave, partie droite à bouchain arrondi, arrière qui se resserre jusqu'au tableau, gouvernail ; liseré et fond rouges.
- Gaillard : guindeaux, chaînes, stoppeurs, écubiers, ancres au bossoir, chaumards, mât avant et son feu, caisson de chargement par l'étrave.
- Pont : lisses à chandeliers, pavois du gaillard, trous d'homme des citernes, mâts de dégazage, canons à mousse.
- Château : ailerons de passerelle et feux de côté, cheminée sur le toit (bande et initiale), mât radar, canot en chute libre sur sa rampe, canot de secours au bossoir, radeaux, treuils d'amarrage.
- Marques : nom à l'avant et au tableau, port d'attache, tirants d'eau, propulseur d'étrave.

## Deux autres plateformes de production

- `ProductionPlatform` : la passerelle part du bord qui fait face à `bridge_to` (n'importe lequel), avec des piles en mer tous les 25 m au plus ; `open_edges` ouvre le garde-corps du pont principal où arrive la passerelle d'une voisine.
- Plateforme d'essai : deux grandes plateformes de plus, au nord (tournée, appontement au nord) et au sud de la première, reliées à elle au pont principal ; la petite plateforme armée du nord-est déplacée.

## Aire d'atterrissage du Prometheus

- `PrometheusPad` (hérite de `ProductionPlatform`) : aire de 130 × 100 m en mer, surélevée sur trois étages (citernes et pompes ; atelier, magasin et poste de contrôle ; quartiers et salle d'opérations), l'aire au sommet à 34 m (cercle, croix, carré des jambes, flèche d'approche, feux de bord, abris d'angle, manches à air, projecteurs sur mâts).
- `ProductionPlatform` : dimensions, hauteurs des ponts, jambes et équipements redéfinissables (`half`, `heights`, `legs`, `_build_equipment`).
- `OilRig.link_edges` : ouvertures du garde-corps du pont principal pour les passerelles d'autres ouvrages.
- Plateforme d'essai : l'aire à l'ouest du complexe, reliée à son pont principal par une passerelle sur piles, le Prometheus posé dessus ; carte de navigation élargie à l'ouest et en hauteur.

## Éoliennes en mer

- `WindTurbine` : grande éolienne (monopieu jaune, plateforme de service à 18 m avec échelle de nage et porte du mât, mât blanc effilé, nacelle à 95 m, rotor tripale de 56 m qui tourne, bouts de pales rouges, feu d'obstacle clignotant).
- Plateforme d'essai : trois éoliennes au sud-ouest, face au vent d'ouest, rotors déphasés.

## Correctif : textures du curseur à la fermeture

- `GameCursor.uninstall` (appelé quand l'autoload `Settings` quitte l'arbre) rend la flèche du système et libère les images des curseurs avant l'arrêt du serveur de rendu : plus de « RIDs of type Texture were leaked » ni de « RenderingServer::get_singleton() is null » en quittant le jeu.

## Correctif : bouton « Menu » du HUD sans infobulle

- L'infobulle du bouton « Menu » (en haut à droite) était encore ouverte quand la fenêtre de confirmation, exclusive, s'affichait : Godot écrivait « Attempt to disconnect a nonexistent connection … 'focus_entered' / 'tree_exited' » (même cause que pour les descriptions de la liste des cartes). La fenêtre de confirmation dit déjà ce que fait le bouton.

## Hélipont de la plateforme de production nord

- `ProductionPlatform.heliport` : hélipont surélevé (26 × 26 m, à 46,5 m) en porte-à-faux au-dessus du bord sud du pont supérieur, à la place de l'aire peinte : cercle et H, bordure, filet de sécurité incliné, feux verts de périmètre, manche à air, poteaux et jambes de force, escalier depuis le pont supérieur. Il est coupé avec le pont supérieur.
- Plateforme d'essai : la plateforme de production nord en est équipée (l'hélipont surplombe le large, au nord).

## Hélicoptère sur l'hélipont nord

- Plateforme d'essai : un DAP gris (`Tiltrotor`, indicatif H4) posé au centre de l'hélipont de la plateforme de production nord, nez vers l'escalier ; sans objectif, sa destruction ne termine pas la partie.

## Hélicoptère sur l'hélipont de la plateforme principale

- Plateforme d'essai : un DAP vert olive (indicatif H1) posé au centre de l'hélipont de la plateforme pétrolière, nez vers l'escalier, comme dans les missions de la plateforme ; sans objectif.

## Hélicoptère sur l'hélipont de l'annexe

- Plateforme d'essai : un DAP en livrée sable (indicatif H2) posé au centre de l'hélipont de l'annexe, nez vers l'escalier ; le convertible commence rangé dans son hangar.
- `HangarTow.pad_blocked` : un autre appareil posé sur la zone de pose empêche de sortir l'appareil rangé (« zone de pose occupée », pour le remorquage, le décollage et le vol stationnaire) ; un hélicoptère (DAP) n'est jamais pris pour l'appareil du hangar.

## Export Windows

- `export_windows.sh` : exporte le jeu en `build/windows/Commando-<commit>-<AAMMJJ>.exe` (paquet embarqué), avec `--archive` (zip), `--debug` (lanceur console) et `--run` (Wine) ; vérifie le modèle d'export et crée le lien `build/CommandoAsset`.
- `export_presets.cfg` : préréglage « Windows » (x86_64, mêmes exclusions que Linux, sans modification des ressources du `.exe`).

## Hélicoptère sur l'hélipont de la plateforme sud

- Plateforme d'essai : un DAP en livrée hiver (indicatif H3) posé sur l'aire peinte du pont supérieur de la plateforme de production sud ; sans objectif.

## Hélicoptère sur la plateforme de production principale

- Plateforme d'essai : un DAP vert olive (indicatif H5) posé sur l'aire peinte du pont supérieur de la plateforme de production principale ; sans objectif.

## Membres d'un seul tenant, déformés par un squelette

- `SoldierModel` : jambes (cuisse, genou, mollet) et bras (bras, coude, avant-bras) sont chacun un seul maillage déformé par un `Skeleton3D` construit par le code, au lieu de deux pièces rigides et d'une boule d'articulation : genoux et coudes plient en douceur. Les huit os suivent à chaque image les pivots existants (hanches, genoux, épaules, coudes), que les animations procédurales continuent de piloter ; l'équipement reste porté par les pivots.
- `BodyMesh.skinned_limb` : sections des deux parties raccordées sous la jointure, deux os par sommet, fondu de part et d'autre de la jointure.
- Test `test_limbs_are_skinned_and_follow_their_joints`.

## Squelette du torse et des mains

- Bassin déformé par le squelette (`BodyMesh.torso_skinned`) : le bas suit les hanches et les cuisses, le haut le buste ; quand le buste se penche ou pivote, le bassin ne bascule plus avec lui contre les cuisses.
- Mains : doigts et pouce en un seul maillage par main (`BodyMesh.hand`), déformé par neuf os (deux phalanges par doigt, le pouce) et fondu dans la paume ; les capsules rigides des doigts disparaissent, les ongles et protections restent portés par les phalanges.
- Squelette : 28 os par soldat, nommés d'après le chemin de leur pivot (« Hips_LegL_Knee ») ; recopie des poses calculée une fois par pivot dans une chaîne précalculée (environ 13 µs par soldat et par image, moins qu'avant avec 8 os).

## Squelette de la tête et du cou

- Cou déformé par trois os (`BodyMesh.neck`) : le bas suit le buste, le haut la tête, le milieu un os de cou (`NeckMid`) qui prend la moitié de la rotation de la tête ; le cou se courbe quand la tête tourne ou s'incline, au lieu de pivoter d'un bloc et de sortir du col.
- La tête (crâne, visage, couvre-chef) a son os ; elle reste un bloc rigide. Le squelette comptait alors 30 os par soldat.

## Proportions des opérateurs

- Bras plus long que l'avant-bras (0,31 et 0,27 m), épaules un peu resserrées, main d'adulte (paume et doigts allongés, environ 18 cm) ; objets tenus recentrés dans la main (point 1.1 de `MODEL_OPERATOR.md`).

## Reliefs des membres

- Cuisse (quadriceps, vaste interne, ischio-jambiers, adducteurs, méplat externe), jambe (rotule, mollet plus saillant à l'intérieur, tibia plat), bras (deltoïde, biceps, triceps) et avant-bras (plus épais côté coude, pointe du coude) sculptés par des reliefs radiaux, plus discrets chez une femme (point 1.2 de `MODEL_OPERATOR.md`).
- Écussons, panneau de manche, protège-bras et brassard posés par-dessus le deltoïde et le biceps.

## Pliures des genoux et des coudes

- Os d'aide au genou et au coude (moitié de la rotation du bas) : la jambe et le bras pliés gardent leur volume au lieu de se pincer. Le squelette compte 34 os par soldat (point 1.3 de `MODEL_OPERATOR.md`).

## Clavicules et trapèzes

- Clavicules marquées sous la base du cou, creux dessous ; trapèzes plus pleins en haut du dos et sur la pente cou-épaule (point 1.2 de `MODEL_OPERATOR.md`).

## Matériaux des opérateurs

- Peau diffusante (diffusion sous la surface, reflet plus doux).
- Ombre dans les creux du corps (aisselles, entrejambe, sous le col, arrière du genou, pli du coude) et salissure terreuse aux genoux, aux coudes et en bas du pantalon, calculées dans le maillage (point 1.4 de `MODEL_OPERATOR.md`).

## Visages low poly

- Tête à facettes (`LowPolyHead`) : front, arête de l'arcade, orbites en retrait, pommettes, angle de la mâchoire, menton ; nez à facettes. Cheveux, barbe, lèvres, sourcils, marques, lunettes et cagoule suivent la nouvelle surface.

## Bouche refaite

- Lèvres à facettes, séparées, qui épousent la courbure du visage (coins rentrés vers les joues) ; la lèvre inférieure descend pour ouvrir, sur les dents du haut et l'intérieur sombre (dents serrées de douleur, bouche ouverte au cri).

## Corps à facettes

- Torse, membres, cou et doigts à facettes, à la taille de celles de la tête low poly, rangées sur les repères du corps ; le corps passe de 12 800 à 5 900 triangles.

## Tête et épaules retouchées

- Joues : pommettes en saillie, creux dessous, côtés du visage en grands plans de la pommette à l'angle de la mâchoire ; menton plus avancé, lèvres plus pleines.
- Épaules : articulation rapprochée du cou (21 cm de l'axe au lieu de 23) et deltoïde affiné qui prolonge la pente du torse, au lieu d'une boule en épaulette.

## Joues lissées, yeux et oreilles refaits

- Joues : devant des joues en deux plans droits (de la pommette au creux, du creux à la mâchoire), sans reflets en bandes.
- Yeux : globe et iris à facettes, enfoncés dans l'orbite, plus petits, avec une ligne de cils ; paupières animées inchangées.
- Oreilles : pavillon low poly d'un seul tenant, avec ourlet en relief, sillon, anthélix, conque et lobe.

## Cou raccordé à la tête

- Racine du nez sans pincement entre les yeux (glabelle au niveau de l'arcade).
- Cou plus épais d'avant en arrière, incliné vers l'avant, qui remplit le dessous de la mâchoire et rentre haut sous le crâne : plus de vide entre le haut du cou et la tête.
- Faces du cou remises à l'endroit : on voyait sa paroi intérieure (cou trop clair, effet de face cachée).
- Racine du nez enfoncée sous la peau et haut du nez élargi : plus de lamelles entre les yeux.
- Col de la veste élargi et ovale : il entoure le cou épaissi, plus de dents de scie à sa base.
- Arête du nez entre les yeux intégrée à la tête : plus de lignes claires qui scintillaient à la racine du nez en jeu.
- Scintillement sous les yeux : globe de l'œil plus profond, dont les bords plongent sous la peau ; les petits détails du visage (yeux, paupières, cils, sourcils, nez, oreilles, lèvres, barbe) ne projettent plus d'ombre.
- Nez refait : arête régulière, pointe, ailes évasées avec leur sillon, columelle et dessous des narines ; bosse de l'aquilin sur le haut de l'arête.
- Matériau de peau aux noms de Godot 4 : spéculaire et diffusion sous la peau enfin appliqués, plus d'avertissements.

## Cheveux à facettes

- Chevelure low poly : mèches en relief du sommet vers le bord, terminées en pointes sur le front, les tempes et la nuque.
- Queue de cheval effilée en deux mèches, chignon en mèches enroulées, cheveux longs, afro en grappes de boucles, crête en lames : tous à facettes.

## Sourcils, cheveux longs, coupes retirées

- Sourcils à facettes : ils suivent l'arcade, épais côté nez, arqués, effilés en pointe vers la tempe ; plus fins et plus arqués chez une femme.
- Cheveux longs refaits : un rideau qui épouse l'arrière du crâne puis tombe droit jusqu'aux épaules, plus long au milieu du dos, terminé par des pointes de mèches ; deux mèches encadrent le visage, frange de côté tête nue.
- Coupes Afro, Crête et Undercut retirées. Un profil enregistré avec l'une d'elles reprend la coupe par défaut de l'opérateur ; Foxtrot passe en cheveux courts.

## Frange des cheveux longs

- Frange refaite : sept mèches pointues qui partent du dessus de la chevelure et balaient le front vers un côté, plus longues de ce côté, sans cacher les sourcils.
- Portraits de visage : plus d'avertissement « Sub-surface scattering is not supported in viewports with a transparent background ».

## Écran « Opérateurs » : erreur « disconnect » à l'ouverture

- Plus d'infobulle sur « Retirer de l'équipe » : ce bouton tombe sous la souris quand on ouvre l'écran depuis le menu, et son infobulle provoquait les erreurs « Attempt to disconnect a nonexistent connection… focus_entered / tree_exited ».

## Chignon et queue de cheval

- Queue de cheval refaite : attache haute à l'arrière du crâne avec un élastique visible, puis une queue à facettes qui s'écarte de la nuque, s'épaissit, retombe dans le dos et s'effile en pointe. Sous un couvre-chef, elle part plus bas, sous le bord.
- Chignon refait : une mèche enroulée en spirale sur elle-même, en dôme, sur une base tenue par un élastique ; plus gros, il dépasse maintenant aussi sous le casque balistique.

## Barbe, moustache, yeux

- Barbe fournie refaite à facettes : elle épouse la mâchoire, mèches en relief vers le bas et pointes sous le menton ; la bouche est dégagée.
- Moustache refaite : un boudin à facettes qui suit la lèvre supérieure, plus épais de part et d'autre du philtrum, pointes tombantes aux coins de la bouche.
- Yeux rentrés de 5 mm dans l'orbite : le globe ne dépasse plus de la tête.

## Cou affiné

- Cou plus fin (environ 12 % de rayon en moins, un peu moins profond) ; le col de la veste est resserré d'autant pour rester près du cou.

## Infobulles dessinées par le jeu

- Les infobulles sont dessinées dans un calque de l'interface (autoload `Tooltips`) ; les infobulles natives de Godot sont désactivées. Fin des erreurs « Attempt to disconnect a nonexistent connection… focus_entered / tree_exited » et « Signal … is already connected ».

## Barbe de trois jours, coupe militaire

- Barbe de trois jours refaite : à facettes comme la tête, grain (teinte variable d'une facette à l'autre), bords fondus dans la peau le long des joues, aux favoris et sous la mâchoire ; plus clairsemée en haut des joues, plus dense autour de la bouche et au menton.
- Nouvelle coupe « Militaire » : tondu ras partout, dessus un peu plus long ; sous un couvre-chef, seul le tondu reste.

## Écran « Opérateurs » : choix des listes appliqué après leur fermeture

- Un choix fait à la souris dans une liste déroulante (morphologie, arme, couvre-chef…) est appliqué à l'image suivante, une fois la liste refermée, comme pour les tenues de la préparation de mission. Vise les erreurs « disconnect … focus_entered / tree_exited » au changement de sexe.

## Coupe militaire à l'iroquoise

- Le dessus de la coupe militaire n'est plus un rond : c'est une bande du front à l'arrière du crâne, côtés tondus.

## Sourcils féminins

- Sourcils des femmes refaits : tête assez pleine côté nez, montée droite jusqu'à une pointe d'arc aux deux tiers, queue fine qui redescend ; un peu plus près de l'œil. Fini le fil en arc-en-ciel.

## Vêtements, accessoires et armes en low poly (première passe)

- Toutes les formes arrondies de l'équipement sont à facettes, en ombrage plat : genouillères, casques, casquettes, chapeaux de brousse, bonnets, casques antibruit, poches, corde du grappin, protège-cou, canons et lunettes des armes, lance-roquettes.
- Casque balistique à facettes (20 × 6 au lieu de 56 × 14, ombrage plat).
- Vêtements : facettes plus grandes (5 cm au lieu de 3,6 cm), plus lisibles en low poly.

## Gilets et sacs en low poly

- Porte-chargeurs, poches, panneaux de harnais et sacs aux arêtes chanfreinées (toile rembourrée) au lieu de boîtes à angles vifs ; plaques du gilet à facettes franches.
- Sac d'assaut redessiné : corps resserré en haut, rabat, poche avant gonflée, poches latérales, sangles de compression, poignée.

## Armes en low poly

- Pièces des armes (carcasses, crosses, chargeurs, garde-mains, poignées, lunettes, holsters) aux arêtes finement chanfreinées ; canons, silencieux, lunettes et tubes à six pans. Pour toutes les armes, y compris l'arme de poing, le lance-grenades sous le canon, la lunette thermique et le fusil des ennemis.

## Armure Multicam en low poly

- Nouvelle armure de la tenue Multicam, modélisée par script Blender (`tools/blender/body_armor.py`, `assets/models/body_armor/body_armor.glb`, 1 208 triangles) d'après la vidéo de référence : gilet pare-balles (plaques avant et arrière épaisses, plaque en relief, ceinture sur les flancs, larges bretelles, rangées de sangles, poignée de traction), col balistique montant abaissé devant avec bavette en pointe, protection pelvienne (panneaux de hanche et panneau arrière sous le ceinturon), protection d'entrejambe (rabat en trapèze sous la boucle).
- Elle remplace le gilet, le protège-cou et la protection d'entrejambe dessinés en code ; poches, chargeurs, écussons et ceinturon restent. Gilet et col sur le torse, protections du bassin sur les hanches, ajustés à la carrure (femme comprise).
- Le rabat d'entrejambe pivote vers l'avant quand une cuisse se lève (coups de pied, genou, accroupi).
- Trois nouvelles cases dans « Accessoires » : col balistique, protection pelvienne, protection d'entrejambe (le gilet garde la sienne). Purement visuelles : ni poids, ni protection, ni effet en jeu.

## Genouillères en low poly

- Genouillères refaites : coussin de toile à facettes qui épouse le genou, bombé au milieu, coins abattus ; coque rigide à facettes avec une arête en croix ; sangle sous le genou.

## Rangers en low poly

- Rangers refaites : pied d'une pièce à facettes (section octogonale du talon à la pointe, cou-de-pied incliné), semelle chanfreinée qui en suit le contour, pare-pierres en caoutchouc sur le bout, barrettes de laçage posées sur le dessus, crochets de la tige en petits blocs. Chaussures civiles sur le même pied, sans pare-pierres.

## Listes déroulantes sans fenêtre surgissante

- `Dropdown` remplace `OptionButton` et `ColorButton` remplace `ColorPickerButton` dans le jeu (écran « Opérateurs », menu principal, carte des opérations). Leur liste ou leur sélecteur s'ouvre dans un `OverlayPanel` : un calque de l'interface, placé sous le contrôle (au-dessus si la place manque), fermé au clic à côté, à Échap ou quand le contrôle disparaît.
- Corrige les erreurs « Attempt to disconnect a nonexistent connection … focus_entered / tree_exited » et « Signal … is already connected » écrites à chaque choix dans une liste (changement de sexe d'un opérateur, etc.) par le jeu exporté en version finale.
- Menus contextuels (clic droit) des champs de texte de l'écran « Opérateurs » désactivés, pour la même raison.

## Passage à Godot 4.8

- Scripts d'export, de tests (`run_tests.sh`), de vérification de l'éditeur (`tools/editor_check`), de la bande-annonce et documentation pointent vers `Godot_v4.8-stable_linux.x86_64` ; `project.godot` déclare la version 4.8.
- Les modèles d'export 4.8 doivent être installés (Éditeur > Gérer les modèles d'export) avant `./export_linux.sh`, `export_windows.sh` et `export_web.sh`.

## Aéroglisseur ennemi en patrouille : ronde en mer (12.11 a)

- `HovercraftPatrol` : aéroglisseur ennemi (livrée sable, numéro de coque `hull_number`) qui rejoint l'un après l'autre les points de son tracé `patrol_path`, en boucle (tracé fermé) ou en va-et-vient, avec une halte de `halt_time` s à chacun. Il reste sur l'eau et contourne ce qui barre la ligne droite (`CraftRoute`, rayon 19 m) ; un engin qui surgit devant lui : autre route, ou il attend. Inertie : il accélère et freine lentement, freine de loin avant une halte, pivote sur place avant un virage serré. Jupe gonflée, embruns, rampe relevée. Sa position est dans la sauvegarde rapide.
- Carte d'essai de l'aéroglisseur : une patrouille en va-et-vient au large.
- `EnemyLandingCraft.hull_box` et `make_spray` partagés avec la patrouille.

## Aéroglisseur ennemi en patrouille : veille (12.11 b)

- De jour, l'équipage voit devant l'étrave (75 m, 45° de part et d'autre) ; la nuit, seulement dans la tache de son projecteur (toit de la passerelle tribord), qui balaie la mer devant lui (70° en 24 s, tache de 10 m à 45 m) ; tout près de la coque (8 m), de jour comme de nuit.
- Il repère un opérateur à découvert (`Searchlight.exposed` : nageur en surface, plongeur qui laisse des bulles, pas celui au recycleur) ou un engin du joueur sur l'eau (canot, vedette, aéroglisseur) en 1,5 s (de nuit 0,8 s, comme le projecteur fixe). Il s'arrête, se tourne vers lui, le tient sous son projecteur 12 s et donne l'alerte à la côte (gardes à moins de `alert_radius`, 150 m). Le message « Repéré par l'aéroglisseur ennemi » s'affiche sur l'opérateur, ou sur ceux à bord de l'engin.

## Aéroglisseur ennemi en patrouille : armement (12.11 c)

- Tant qu'il tient quelqu'un (`armed`), ses deux tourelles (70 m, vers l'avant et les flancs) et ses mitrailleuses de rambarde (45 m, chacune son bord) visent 1,5 s puis tirent par rafales, s'il reste à découvert : un nageur qui plonge (sans bulles) ou s'éloigne leur échappe. Chance de toucher réduite par la distance et le couvert (`Cover`) ; un nageur repéré à 45 m tient une dizaine de secondes.
- Sur un engin du joueur, elles tirent aussi (le pont et les passerelles d'un aéroglisseur, pas la jupe), et ses lance-missiles de toit lancent un missile toutes les 10 s, de 20 à 105 m (`missiles`, 4 par défaut ; explosion de 5 m). Messages « L'aéroglisseur ennemi ouvre le feu » et « Missile ! » sur les opérateurs visés. Missiles restants dans la sauvegarde rapide.

## Aéroglisseur ennemi en patrouille : débarquement à l'alerte (12.11 d)

- À l'alerte (il repère quelqu'un, ou l'alarme générale est donnée), s'il a des soldats à bord (`troops`, 6 par défaut) et des plages (`beaches` : repères au milieu de l'engin échoué, -Z vers la terre), il rejoint le large de la plus proche (70 m), se met face à la terre, fonce dessus, s'échoue, se dégonfle et abaisse sa rampe ; ses soldats descendent un à un, en alerte vers l'endroit de l'alerte. Puis il relève sa rampe, se regonfle, recule vers le large et reprend sa ronde. Une seule fois ; il tire toujours sur ce qu'il tient pendant la manœuvre.
- Sauvegarde rapide : étape, plage, soldats déjà à terre (recréés sous le même nom, la sauvegarde leur rend leur état).
- Carte d'essai : deux plages (ouest et est) pour la patrouille.

## Tous les véhicules dans la palette de l'éditeur de mission

- Nouvelles entrées : vedette ennemie en ronde (`BoatPatrol`) et aéroglisseur ennemi en patrouille (`HovercraftPatrol`), tracés point par point avec leur chemin sous `PatrolPaths` ; hélicoptère de ravitaillement (`SupplyHelicopter`) ; renforts en Osprey, DAP, Mantis ou aéroglisseur ennemi ; vedette de liaison (`ShuttleBoat`, escales tracées point par point), canot de sauvetage, pétrolier, navire-base Requin.
- L'hélicoptère de ravitaillement est montré dans l'éditeur (DAP ennemi posé, rampe fermée, non enregistré).
- Repères de l'éditeur : le trajet de la vedette et de l'aéroglisseur ennemis s'affiche (demi-tour au bout) ; la vérification signale s'ils n'ont pas de trajet.
- Scénario `tools/editor_check/vehicles.gd` : 29 véhicules posés et construits, aucun échec.

## Script de lancement

- `play.sh` : lance le jeu depuis les sources (générique, `--menu`, une carte par son nom, `--list`) ou le dernier binaire exporté (`--export`) ; options après `--` transmises à Godot.

## Scripts rangés dans tools/

- `play.sh`, `run_tests.sh`, `export_linux.sh`, `export_windows.sh`, `export_web.sh`, `update_website.sh` et `build_website.sh` passent de la racine du projet à `tools/` (ex. : `./tools/play.sh`, `./tools/run_tests.sh`). Ils se lancent de n'importe quel dossier.

## Site web : téléchargement pour Windows

- Le site propose l'archive Windows (`.zip`) à côté de l'archive Linux : bouton, version, taille, marche à suivre sous Windows (extraction, avertissement SmartScreen), empreinte dans `SHA256SUMS`.
- `tools/update_website.sh` traite les deux plateformes (sans argument : les dernières archives Linux et Windows de `build/`) ; `tools/export_windows.sh` met le site à jour comme l'export Linux (commit propre, hors débogage ; `--no-site` pour s'en passer) ; `tools/build_website.sh` exporte les deux.
