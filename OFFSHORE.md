# Complexe en mer et piste d'atterrissage

Pistes pour la suite du complexe pétrolier (`OilRig`) et de la nouvelle piste d'atterrissage flottante (`OffshoreAirstrip`). Le complexe a déjà : monte-charge, caméras, brouilleur, hélicoptère de ravitaillement, plongeurs ennemis, météo changeante, infirmerie, torchère, ouvriers civils, pétrolier gardé, et les missions « sabotage silencieux », « pétrolier détourné » et « relève de nuit » (voir `CHANGELOG.md`).

Chaque point a un numéro (section.point, puis une lettre pour les sous-points) pour qu'on puisse y renvoyer (« fais le point 2.1 »), comme dans `IMPROVEMENTS.md`. Les points faits sont retirés (voir `CHANGELOG.md`) ; les autres gardent leur numéro. Les règles tranchées en route vont dans `DECISIONS.md`.

## 1. Piste d'atterrissage : la faire vivre

- **1.1 Avion de transport au parking** : un bimoteur à hélices devant un hangar, soute arrière ouverte (rampe praticable), où cacher un corps ou un opérateur ; décor qu'on peut saboter (charge sur un moteur).
- **1.2 Atterrissages et décollages** : un avion arrive à heure fixe (`OperationClock`), roule jusqu'à un hangar, repart ; tout ce qui reste sur la piste à son passage est fauché ; le bruit des moteurs couvre les pas et les tirs étouffés pendant quelques secondes.
- **1.3 Intérieur des hangars** :
  - **a)** établis, caisses, fûts de kérosène (explosifs), chariot à bagages ;
  - **b)** un avion en maintenance sous bâche, mécaniciens civils (même règle que les ouvriers) ;
  - **c)** bureau du chef d'escale à l'étage, avec le registre des vols (documents en bonus).
- **1.4 Tour de contrôle praticable** : escalier, poste de guet vitré qui voit toute la piste ; la prendre coupe les feux de piste et la radio de l'aérodrome (lien avec le brouilleur et la salle de commandement).
- **1.5 Gardes et patrouilles** : sentinelles aux portes des hangars, ronde à pied le long de la piste, véhicule de piste (tracteur, voiture de suivi) qui fait le tour.
- **1.6 Balisage commandé** : feux de piste qu'on éteint depuis la tour ou un coffret électrique ; un avion ne peut pas se poser la nuit sans eux (diversion, ou empêcher les renforts d'arriver).
- **1.7 Défense de l'aérodrome** : canon antiaérien double au bout de piste, qui vise le convertible ; à neutraliser avant d'appeler l'extraction.

## 2. Relier la piste au complexe

- **2.1 Passerelle ou navette** : une vedette de liaison fait l'aller-retour entre l'appontement de la piste et celui du complexe, à heures fixes ; on peut s'y cacher ou la voler.
- **2.2 Câble ou pipeline sous-marin** : reliant les deux plateformes ; un plongeur le suit pour s'orienter dans le noir, ou y pose une charge.
- **2.3 Carte de mission complète** : la piste ajoutée à la carte de la mission d'otage (ou à une nouvelle), avec un objectif de chaque côté.

## 3. Missions

- **3.1 « Vol de nuit »** : voler l'avion de transport au décollage ; il faut éteindre la tour, faire le plein (pompe à kérosène) et faire monter toute l'équipe dans la soute avant l'arrivée de la relève.
- **3.2 « Piste coupée »** : un convoi d'armes doit se poser à l'aube ; saboter la piste (charges sur le pont, feux coupés) puis s'exfiltrer à la nage avant l'arrivée de l'avion.
- **3.3 « Le passager »** : un trafiquant arrive par avion, passe par le complexe et repart ; l'enlever pendant son court séjour (VIP à escorter jusqu'à la vedette).
- **3.4 « Marée noire »** : une fuite déclenchée par l'ennemi menace la côte ; fermer les vannes de trois puits dans un temps limité pendant que la tempête monte (lié à `SeaWeather`).

## 4. Complexe pétrolier, suite

- **4.1 Incendie qui se propage** : un fût ou une conduite touchée prend feu, la flamme gagne de proche en proche ; extincteurs et lances à incendie ; fumée qui bouche la vue.
- **4.2 Sirène d'évacuation** : à l'alerte maximale, les ouvriers courent vers les canots de sauvetage (radeaux en capsule) et les gardes se postent ; on peut se glisser parmi eux en combinaison d'ouvrier.
- **4.3 Combinaison d'ouvrier** : prendre la tenue d'un ouvrier assommé (déguisement civil sur la plateforme, comme l'uniforme pour les gardes).
- **4.4 Canot de sauvetage en capsule** : descend à l'eau au bout de son bossoir ; moyen d'exfiltration fermé et discret.
- **4.5 Grue de l'annexe, suite** : déplacer un conteneur pour ouvrir un passage, écraser une sentinelle, ou faire passer un opérateur d'une plateforme à l'autre suspendu au crochet.

## 5. Mer et météo

- **5.1 Brouillard** : la portée de vue de tous baisse, projecteurs moins efficaces ; il se lève ou tombe avec l'heure.
- **5.2 Courant** : les nageurs dérivent selon le vent et la marée, plus fort près des jambes de la plateforme.
- **5.3 Requins ou méduses** : zone de mer à éviter, qui oblige à passer près des gardes.
- **5.4 Sous-marin de poche** : insertion ou extraction sous l'eau, à un point de rendez-vous ; il ne peut attendre qu'un temps limité.
