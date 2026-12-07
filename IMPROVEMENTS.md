# Idées d'amélioration

Pistes classées par priorité. Chaque point a un numéro (section.point, puis une lettre pour les sous-points) pour qu'on puisse y renvoyer. Les points faits sont retirés (voir `CHANGELOG.md`) ; les autres gardent leur numéro. Les renvois « § » et « M » pointent vers `CAHIER_DES_CHARGES.md`.

## 1. À faire en premier (fondations)

- **1.1 Tests, suite** : GUT est installé avec plus de 300 tests en 60 fichiers (`./run_tests.sh`). Reste à :
  - **a)** accélérer les tests de jeu (environ 6 min aujourd'hui), par exemple en accélérant le temps du moteur ;
  - **b)** les lancer automatiquement avant chaque commit (crochet Git) ou en intégration continue ;
  - **c)** couvrir ce qui manque encore : HUD et contrôles à la souris, sélection, caméra, transitions de posture debout/accroupi, patrouille et poursuite des ennemis, réveil puis lutte, chargement d'autres cartes UFO:AI ;
  - **d)** tester `SoldierModel.sample_keys` et les poses clés.
- **1.5 Factoriser le code commun à `Commando` et `Enemy`** : déplacement par navigation, évitement, pas de côté, orientation et tir sont dupliqués. Extraire des composants (`MovementComponent`, `WeaponComponent`), comme le prévoit le §3.

## 2. Gameplay d'infiltration

- **2.5 Alarme générale et renforts** (§5.3) : sirène, points d'apparition de renforts, niveau d'alerte 2 qui ne retombe pas tout seul.
- **2.9 Végétation** (couche 6) : buissons où se cacher, qui masquent partiellement la vue.
- **2.16 Véhicules terrestres** (en plus du convertiroptère, de la voiture civile, du Sabre et du pick-up armé) :
  - **a)** camion bâché : ronde avec haltes ; on monte dans la benne pour voyager caché ; il amène des renforts qui en descendent à l'alerte (lié au 2.5) ;
  - **b)** moto avec side-car : rapide et bruyante, deux opérateurs, le passager tire en roulant ;
  - **c)** blindé léger : les balles ne le traversent pas ; on l'arrête d'une charge posée dessus ou d'une roquette ; projecteur qui balaie le terrain la nuit ;
  - **d)** jeep d'officier : traverse la carte ; une embuscade fait de l'officier et de ses documents un objectif ;
  - **e)** chariot élévateur ou engin de chantier : soulève les caisses lourdes (2.8 e) et ouvre un passage ;
  - **f)** ambulance ou camion de pompiers : véhicule civil, sortie discrète d'une évasion avec la bonne tenue ;
  - **g)** bateau pneumatique : infiltration par l'eau (carte côtière ou rivière) ; moteur audible, pagaies silencieuses ;
  - **h)** centre de commandement mobile (`CommandCenter`), suite : aujourd'hui décor fixe en deux versions. Le déployer ou le replier en cours de mission (flancs, vérins), le faire rouler replié, et lui donner de vraies lumières pour les cartes de nuit.
- **2.17 Véhicules aériens** :
  - **a)** hélicoptère de patrouille ennemi : survol et vol stationnaire, cône de projecteur au sol la nuit, appelé par une alerte ;
  - **c)** avion de transport au sol (base aérienne) : sabotage, ou moyen d'extraction (le Mantis, décor fixe, offre déjà une soute praticable où cacher un corps) ;
  - **d)** parachutage d'ouverture : zone d'atterrissage choisie en début de mission, dispersion selon le vent (`LevelRoot.wind`) ;
  - **e)** ballon captif d'observation : poste de guet très haut, qu'on fait tomber en coupant son câble ;
  - **f)** drone, suite : bourdonnement audible à quelques mètres, drone armé ou qui suit un opérateur repéré, station de recharge à saboter.
- **2.22 Leurres à retardement** : réveil ou radio qui sonne au bout de quelques secondes, pour attirer un garde hors de son poste (en plus des appâts).
- **2.24 Progression des opérateurs** : l'expérience des missions (discrétion, tir, soins) améliore un peu leurs réglages.
- **2.26 Déguisement, suite** : reprendre sa tenue ; un garde qui trouve un corps dévêtu sait qu'un intrus porte l'uniforme (soldats plus soupçonneux) ; un soldat qui dévisage l'opérateur de près l'interpelle avant de donner l'alerte.
- **2.27 Blessures, suite** : blessure localisée (bras : tir moins précis ; jambe : boiterie), repos entre deux missions qui soigne peu à peu (avec la campagne, 10.1), essoufflement audible des gardes à proximité.
- **2.28 Gardes, suite** : relève et radio à heures de mission fixes quand l'heure avance (10.3) ; une patrouille envoyée vers un poste muet qui donne l'alerte si elle ne revient pas ; plusieurs gardes qui discutent en groupe.

## 4. Contrôles et lisibilité

- **4.2 Prévisualisation du chemin** (§5.1) : tracer l'itinéraire avant et pendant le déplacement.
- **4.3 Cône à la demande** (§5.2) : n'afficher le cône qu'au survol ou avec Maj + clic, et montrer aussi la portée de tir des opérateurs.
- **4.5 Annulation propre pendant l'escalade** : l'opérateur n'accepte aucun ordre pendant 1 à 1,4 s. Il faudrait mettre l'ordre en file d'attente plutôt que de l'ignorer.
- **4.6 Groupes de contrôle** : enregistrer une sélection de plusieurs opérateurs sous un chiffre, et la rappeler. Ctrl + chiffre sélectionne déjà un opérateur et centre la caméra sur lui ; reste aussi le double appui sur un chiffre pour centrer la caméra.
- **4.9 Portée des lancers** : quand T ou N est armé, afficher au sol autour de l'opérateur concerné :
  - **a)** pour le couteau, les cercles de 7 m et de 4 m (où le lancer porte toujours), et la trajectoire au survol d'un ennemi ;
  - **b)** pour la grenade, le cercle de 12 m, et la zone de l'explosion au survol du sol.
- **4.10 Retour des actions refusées** : certains ordres impossibles ne font toujours rien (assommer un ennemi déjà inconscient). Afficher un court message, en plus du son de refus déjà joué pour les lancers, les charges et les soins.
- **4.12 Rediffusion** : revoir la mission en accéléré, cônes de vue affichés, pour comprendre où l'on a été repéré.
- **4.13 Ralenti tactique** : temps ralenti (pas en pause) pendant lequel on peut toujours donner des ordres.
- **4.14 Portée du bruit** : avant une action (course, caisse, tir), un cercle au sol montre jusqu'où elle s'entendra.
- **4.15 Roue d'équipement** (`KEYBOARD_ACTION.md`, §2.4) : une touche maintenue affiche autour du curseur tout l'équipement des opérateurs sélectionnés ; on relâche sur l'objet voulu. Le jeu reste en pause tant qu'elle est ouverte. À faire si l'équipement continue de grossir.
- **4.16 Touche contextuelle** (`KEYBOARD_ACTION.md`, §2.5) : une touche « Utiliser » fait l'action logique selon ce qui est sous le curseur (couteau, porter, caisse, échelle, porte, véhicule) ; les touches dédiées restent pour forcer un choix.

## 5. Interface

- **5.8 Traduction** : passer tous les textes par `tr()` (français et anglais, M10).
- **5.11 Touches du README** : les tableaux de touches du README sont écrits à la main et montrent les touches d'origine. Les générer depuis l'InputMap, comme l'aide en jeu.

## 6. Modèle et animation

- Ne pas implémenter : **6.6 Passer à des modèles et animations CC0** avec un `AnimationTree` (M10), quand le prototype sera stabilisé. `soldier_model.gd` dépasse 2 000 lignes de géométrie et d'images clés écrites à la main.

## 7. Niveau et technique

- **7.1 Maillage de navigation** : il est généré 0,5 m au-dessus du sol, et un réglage sur chaque agent compense ce décalage. Il faudrait trouver la cause (taille des cellules) plutôt que compenser.
- **7.2 Îlots de navigation sur les caisses** : le dessus des caisses collées reçoit un bout de maillage inutile. L'exclure à la génération.
- **7.3 Escalade sur les cartes UFO:AI** : placer échelles (`Ladder`) et murets (`LowWall`) sur ces cartes (ils existent déjà sur les cartes faites main).
- **7.7 Grandes cartes** :
  - **a)** sur `training_b` (100 × 62 m), la navigation met plus d'une seconde à se régénérer après chaque caisse déplacée : la générer par tuiles (un `NavigationMesh` par zone) ;
  - **b)** la lecture de la carte sur un fil de travail est trois fois plus lente que sur le fil principal (2,2 s contre 0,7 s) : à creuser ;
  - **c)** charger les modèles 3D des cartes (`misc_model`, `.md2`) pour l'épave de `fighter_crash` et les autres cartes.
- **7.8 Murs escaladables, suite** :
  - **b)** corniches sur les murs minces ou en biais (aujourd'hui, seules les cases entières du dessus comptent) ;
  - **c)** vue et tir depuis le haut d'un mur à régler (portée de vision, couverture).
- **7.9 Cartes UFO:AI, suite** :
  - **a)** caisses restées fixes : piles de deux caisses, caisses à couvercle, caisses blanches surmontées, palettes basses. Il faut les escalader à d'autres hauteurs (2,4 m pour une pile, 0,6 m pour une palette, avec de nouvelles animations) et pouvoir déplacer une pile entière ;
  - **b)** lumières (`light`) ;
  - **c)** portes (`func_door`) et objets destructibles (`func_breakable`) ;
  - **f)** remplacer les modèles absents (arbres, mobilier) par des modèles CC0 ;
  - **h)** cartes aléatoires assemblées à partir des tuiles et des `.ump`.
- **7.10 Textures, suite** :
  - **b)** si le chargement devient lent : compression pour la carte graphique (`Image.compress`), ou cache des textures préparées ;
  - **c)** remplacer les textures UFO:AI, aux licences mélangées (voir `assets/TEXTURES.md`), par des textures CC0 (M10) ;
  - **d)** ajouter des cartes normales et de rugosité ;
  - **e)** casser la répétition de l'herbe (mélange de deux textures, taches de terre) ;
  - **f)** texturer les uniformes et l'équipement ;
  - **g)** rendre les bords du chemin moins nets (décalques, ou mélange dans le shader du sol).
- **7.11 Son, suite** (§9) :
  - **a)** remplacer les sons synthétisés par de vrais sons CC0 (M10) ;
  - **b)** musique dynamique selon le niveau d'alerte (le bus « Musique » est prêt) ;
  - **c)** répliques des opérateurs à la sélection et aux ordres (bus « Voix ») ;
  - **e)** sons d'ambiance (vent, circulation, oiseaux ; la pluie a déjà le sien, synthétisé) ;
  - **f)** sous-titres des sons importants, pour l'accessibilité (le signal `Sfx.played` existe).
- **7.12 Sauvegarde complète** : plusieurs emplacements avec vignette, en plus de la sauvegarde rapide.
- **7.13 Performances des grandes cartes** : regrouper les tests de vue des gardes (aujourd'hui un par garde et par image) pour tenir une soixantaine de gardes.

## 8. Éditeur de mission

Greffon `addons/mission_editor`, première version décrite dans `MISSION_EDITOR.md`.

- **8.4 Confort d'édition** :
  - **a)** copier-coller entre missions ; rotation et alignement d'un groupe d'éléments ;
  - **b)** routes au pinceau, avec carrefours, et trottoirs posés le long des routes.
- **8.5 Fiabilité et ménage** :
  - **a)** tests GUT du greffon, sans affichage : vérification (`checker.gd`), palette, cibles des objectifs, création d'une mission ; scénarios de `tools/editor_check` dans la routine de vérification ;
  - **b)** trajets de l'avion ennemi et du drone : ils ne se referment pas d'eux-mêmes (l'appareil saute du dernier point au premier). Les refermer à la pose, ou signaler un trajet ouvert dans la vérification.
- **8.6 Événements des gardes dans l'éditeur** : relève (`GuardRelief`), radio (`GuardRadio`) et paires qui discutent (`talk_partner`) se règlent aujourd'hui à la main dans l'inspecteur. Les ajouter à la palette, montrer leurs liens dans la vue 3D (poste et remplaçant, postes appelés, paires) et les vérifier (garde manquant, remplaçant trop loin).

## 10. Missions et campagne

- **10.1 Campagne** : carte d'opérations où les missions s'enchaînent ; opérateurs perdus pour de bon, matériel récupéré.
- **10.2 Objectifs secondaires** : aucun mort, aucune alerte, temps limite, documents en bonus (l'appréciation de fin de mission existe : compte rendu d'opération).
- **10.4 Rondes tirées au hasard** : même carte, gardes et rondes différents à chaque partie (graine de `GameRng`), pour la rejouabilité.
- **10.10 Convertible quadrirotor, suite** :
  - **a)** nacelles fixes : pas de vraie conversion (nacelles qui basculent avec la vitesse) ni de vol rapide comme l'Osprey ;
  - **b)** ses durées de vol réaliste (décollage, approche, départ) remplacent les anciennes : revoir les missions qui le chronomètrent (fenêtres d'extraction, `pickup_window`) ;
  - **c)** pas de porte d'équipage ni de potence de corde : la corde pend au bout de la rampe.

## 11. Nageurs de combat

Opérateurs équipés pour franchir l'eau et aborder un objectif par la rive non gardée. Deux chantiers : l'eau (nouvel élément de carte, absent du jeu aujourd'hui) et l'opérateur (tenue, postures, modèle). L'eau (gués, eau profonde, carte « Essai de l'eau »), la nage libre en surface, la plongée, la tenue « Nageur de combat » (écran des opérateurs), son modèle, l'animation de nage et les actions depuis l'eau (charge sous la surface, sortie derrière une sentinelle, zone d'exfiltration `SwimExit`) et la mission « Eaux noires » (vedette à couler dans un port, de nuit) sont faits.

Choix arrêtés (voir `DECISIONS.md`) : nage libre (fait) ; tenue ouverte à tout opérateur (fait) ; gués franchissables par les véhicules (fait).

Tous les points prévus sont faits. Pistes restantes : gardes qui remarquent les bulles d'un plongeur sans recycleur (la plongée demande aujourd'hui la tenue), canot de patrouille qui tire et que l'on peut neutraliser.

## 12. Aéroglisseur

Le grand aéroglisseur de débarquement (`Hovercraft`, `HovercraftModel`) est livré avec sa carte d'essai : on y monte par la rampe, on entre dans la passerelle, on le pilote sur terre et sur mer avec sa cargaison. Reste à lui donner un rôle, des sensations et des finitions.

- **12.1 Mission de débarquement** : il n'a qu'une carte d'essai. Une mission où l'équipe part du large, choisit sa plage, débarque le MRAP et repart avant l'arrivée des renforts.
- **12.2 Débarquer les véhicules par la rampe** : la conduite du MRAP sur le pont et la rampe n'a pas été essayée. La vérifier et la fiabiliser (chemin du véhicule, pente, largeur de la rampe).
- **12.3 Hélicoptère sur l'hélipont** : le DAP tient sur l'hélipont, mais son décollage depuis là-haut n'a pas été essayé. Le vérifier, puis permettre l'appontage sur l'engin à l'arrêt.
- **12.4 Contournement automatique** : il va droit au point cliqué et s'arrête devant un obstacle. Recherche de chemin à sa taille, pour ne plus poser les points de passage à la main (vaut aussi pour la vedette).
- **12.5 Pilotage et sensations** :
  - **a)** inertie et glisse : accélération lente, virages qui chassent, arrêt long ;
  - **b)** jupe qui se gonfle : dégonflée à l'arrêt (l'engin s'affaisse un peu), elle se gonfle au départ ;
  - **c)** embruns en mer, nuage de sable à terre, sillage, souffle des hélices ;
  - **d)** gouvernails qui braquent dans les virages, hélices qui montent en régime ;
  - **e)** marche arrière et pivot sur place, pour manœuvrer sur une plage étroite.
- **12.6 Intérieur et équipage** :
  - **a)** porte propre à la passerelle bâbord (tout le monde entre aujourd'hui par tribord) ;
  - **b)** intérieur praticable : entrer à pied dans les roufs (coursives, poste de commandement, soute sous l'hélipont) au lieu d'être placé à un siège ;
  - **c)** postes d'armes servis : tourelle bâbord, lance-missiles des toits, mitrailleuses de plat-bord (seule la tourelle tribord tire) ;
  - **d)** rampe commandée à la main depuis le menu de bord, indépendamment du départ.
- **12.7 Tactique** :
  - **a)** version ennemie : un aéroglisseur qui arrive du large et débarque des renforts, comme le Mantis ;
  - **b)** dégâts localisés : jupe crevée (il ralentit ou s'échoue), hélice détruite (il tourne en rond), incendie sur le pont ;
  - **c)** cible de sabotage : charges sur les hélices ou la jupe pour l'immobiliser ;
  - **d)** bruit et repérage : très bruyant en marche ; un régime lent plus discret.
- **12.8 Finitions** :
  - **a)** livrée et marquages : numéro de coque, camouflage, feux de navigation, projecteurs, éclairage de l'hélipont la nuit ;
  - **b)** détails de la planche laissés de côté : canot pneumatique, filets de l'hélipont, matériel de la plage arrière ;
  - **c)** piétons libres en route : ils sont figés pendant le trajet ; les laisser marcher sur le pont en mouvement (le plus lourd techniquement) ;
  - **d)** objectifs propres à la carte d'essai, qui affiche ceux par défaut.
