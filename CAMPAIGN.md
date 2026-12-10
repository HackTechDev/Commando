# Campagne

Plan de la campagne : une suite de missions en branches, jouée avec un effectif dont les pertes sont définitives, sauvegardée sur plusieurs emplacements.

Chaque point a un numéro (section.point, puis une lettre pour les sous-points) pour qu'on puisse y renvoyer (« fais le point 2.1 »), comme dans `IMPROVEMENTS.md`. Les points faits sont retirés (voir `CHANGELOG.md`) ; les autres gardent leur numéro. Les règles tranchées en route vont dans `DECISIONS.md`.

## Règles retenues

- **Structure en branches** : la campagne est un graphe de missions reliées par des conditions, pas une suite linéaire.
- **Mort définitive** : un opérateur tué est perdu pour toute la campagne.
- **L'échec ouvre une autre branche** : une mission ratée n'est pas rejouée, elle mène à une autre mission.
- **Plusieurs emplacements de sauvegarde**, chacun avec sa campagne et son effectif.
- **Onglet « Campagnes »** dans le choix de carte, à côté de « Mission » et « Test » : il peut accueillir plusieurs campagnes.
- **Tous les véhicules** : la première campagne fait utiliser chaque véhicule du jeu au moins une fois (voir « Les véhicules »).

## 1. Conception

### Le graphe de missions

Chaque **nœud** est une mission (une carte existante, aussi jouable seule depuis l'onglet « Mission »). Il porte :

- la carte (chemin de la scène) ;
- ses **conditions de déblocage** : « mission X réussie », « une des missions X ou Y réussie », « objectif bonus Z obtenu » ;
- ses **conditions d'exclusion**, pour les vrais embranchements : choisir la voie A ferme la voie B ;
- deux **sorties**, réussite et échec, chacune menant à d'autres nœuds ;
- ses **effets** une fois terminée : renseignement ou matériel gagné, mission suivante facilitée ou durcie ;
- ses **textes** : briefing, liaison après une réussite, liaison après un échec.

La progression ne stocke que des faits (missions jouées et leur résultat, choix exclusifs, objectifs bonus, état de l'effectif) ; les missions disponibles se recalculent à partir de ces faits. Pas d'état dérivé sauvegardé, donc pas d'incohérence à réparer.

### Trois sortes de branches

- **Choix d'ordre** : plusieurs missions disponibles en même temps, toutes à faire, dans l'ordre voulu ; l'ordre a un effet (un renseignement pris dans l'une facilite l'autre).
- **Choix exclusif** : deux voies vers le même but, une seule jouée ; le choix est confirmé, il est définitif.
- **Missions facultatives** : débloquées par un objectif bonus, elles apportent un avantage pour la suite (appui, matériel, recrue).

Les branches se rejoignent sur des **missions pivots** (fin de chapitre), pour garder un nombre de missions raisonnable à écrire et à équilibrer.

### Les branches d'échec

- **Échec** : objectif principal raté, ou tous les opérateurs envoyés tués.
- **Quitter une mission en cours compte comme un échec** : sinon la mort définitive se contourne en abandonnant au dernier moment.
- Une mission d'échec rejoint ensuite le graphe normal, en général avec un désavantage (ennemi plus alerté, moins de matériel) : on peut perdre une mission sans perdre la campagne.

Exemples avec les cartes existantes :

- « La Tour » ratée (l'officier s'enfuit) → « Enlèvement » : l'intercepter pendant son transfert ;
- « Col silencieux » ratée (l'équipe est repérée) → « Embuscade » : l'ennemi est alerté, il faut s'en sortir ;
- « Ligne de front » ratée → « Passage en force » ou « Coup d'arrêt » ;
- « Le Mantis » raté (l'appareil décolle) → mission finale de rattrapage, par exemple « Pont du Prometheus ».

### L'effectif de campagne

`OperatorRoster` ne contient que trois opérateurs (`SIZE = 3`, apparence seulement, `user://operators.json`) et les cartes sont construites pour Alpha, Bravo et Charlie. La campagne a donc son propre effectif :

- **Propre à chaque emplacement** : au démarrage, copie des trois opérateurs personnalisés du joueur, plus une **réserve de recrues** générées (par exemple trois). `operators.json` n'est pas modifié.
- **Opérateur tué** : marqué mort dans l'emplacement (mission, date), visible dans un **mémorial**. Avant la mission suivante, le joueur choisit son remplaçant parmi les recrues ; les places Alpha, Bravo, Charlie ne changent pas, les cartes non plus.
- **Réserve épuisée** : s'il ne reste plus de quoi partir à trois, la campagne est perdue (variante possible : partir à deux sur les cartes qui le permettent).

### Les emplacements de sauvegarde

- Un fichier JSON par emplacement : `user://campaign/slot_1.json`, `slot_2.json`, `slot_3.json` (JSON plutôt que `.tres`, pour la même raison que `OperatorRoster` : un `.tres` modifié à la main peut exécuter un script).
- Contenu : campagne choisie, faits de progression, effectif (vivants, morts, recrues), date, temps de jeu.
- **Écriture** à la fin de chaque mission et **au lancement** d'une mission (enregistrée comme échec tant qu'elle n'est pas terminée) : un plantage ou une fermeture brutale ne contourne pas une mort. Écriture dans un fichier temporaire puis renommage : jamais d'emplacement à moitié écrit.
- Dossier redirigeable (comme `OperatorRoster.save_path`) pour les tests et les pilotes de rendu.

### Les écrans

- **Onglet « Campagnes »** du choix de carte, à côté de « Mission » et « Test » :
  - **les campagnes disponibles**, une carte par campagne comme pour les missions (titre, résumé, nombre de missions) ; chaque campagne est une ressource `CampaignInfo`, rangée comme les cartes et listée automatiquement ;
  - **les emplacements**, avec pour chacun la campagne, le chapitre en cours, les opérateurs vivants et la date ; « Continuer », « Nouvelle campagne » (choix de la campagne, confirmation si l'emplacement est occupé), « Effacer ». Un emplacement n'est pas lié à une campagne : il accueille celle qu'on y démarre.
- **Carte d'opérations** : les missions en points reliés par des lignes ; disponibles en surbrillance, réussies cochées, fermées par un choix barrées, verrouillées en grisé avec leur condition (« Réussir La Tour »). Un clic ouvre le briefing.
- **Briefing** : description, choix des remplaçants si besoin, confirmation d'un choix exclusif.
- **Après la mission** : l'écran de fin actuel, puis le retour à la carte d'opérations avec le résultat, les pertes et ce qui est débloqué. `scripts/ui/end_screen.gd` et `scripts/levels/mission_report.gd` restent tels quels : la campagne se branche après eux.

### Les véhicules

Véhicules que l'équipe peut prendre, et cartes de l'onglet « Mission » où ils sont déjà :

| Véhicule | Cartes |
| --- | --- |
| Convertible (quadrirotor) : insertion, extraction, élingage, treuil, ravitaillement, évacuation | presque toutes |
| Sabre | « Pont aérien », « Col silencieux », « Embuscade », « Enlèvement », « Le Mantis », « Pont du Prometheus »… |
| MRAP | « Tête de pont », « Passage en force » |
| Aéroglisseur | « Tête de pont » |
| Viper | « Rouleau compresseur » |
| Vedette de patrouille | « Eaux noires » |
| Hexapode | « Le Mantis », « Vallée des marcheurs » |
| Mantis (volé) | « Le Mantis » |
| Prometheus | « Pont du Prometheus » |
| CV-22B Osprey | aucune (seulement la carte d'essai) |
| MH-60L DAP | aucune (cartes d'essai, hélipont de l'aéroglisseur) |

Le pick-up armé reste un véhicule ennemi, les voitures civiles du décor.

Règle : **sur le chemin des réussites, chaque véhicule sert au moins une fois**. Les véhicules rares (vedette, aéroglisseur, Viper, hexapode, Mantis, Prometheus, Osprey, DAP) sont sur des missions que tous les chemins traversent ; les choix exclusifs ne départagent que des missions à Sabre ou à convertible, véhicules présents partout. Une branche d'échec peut remplacer une mission par une autre ; elle emploie un véhicule aussi souvent que possible (le MRAP de « Passage en force », le Sabre d'« Embuscade »).

### Exemple de première campagne

- **Chapitre 1 – Renseignement** (en ville) : « La Tour » et « Quartier sous la pluie » dans l'ordre voulu, extraction par le convertible au treuil ; les documents révèlent la suite. Échec de « La Tour » → « Enlèvement » (Sabre) : intercepter l'officier pendant son transfert.
- **Chapitre 2 – La côte** : « Eaux noires » (voler la vedette), puis « Tête de pont » (aéroglisseur, MRAP sur le pont, DAP en appui depuis l'hélipont, à ajouter). Échec d'« Eaux noires » → « Tête de pont » avec un ennemi alerté.
- **Chapitre 3 – L'intérieur** : « Pont aérien » (élinguer le Sabre au convertible), puis choix exclusif : « Col silencieux » (Sabre, discrétion) ou « Ligne de front » (convertible : ravitaillement, évacuation d'un blessé ; assaut). La discrétion laisse l'ennemi moins alerté au chapitre 4, l'assaut détruit une partie de ses défenses. Échec du col → « Embuscade » (Sabre) ; échec de la ligne de front → « Passage en force » (MRAP).
- **Chapitre 4 – La vallée** : « Rouleau compresseur » (Viper) et « Vallée des marcheurs » (hexapode) dans l'ordre voulu ; « Feux éteints » et « Nid de frelons » facultatives, débloquées par des objectifs bonus.
- **Chapitre 5 – Final** : « Le Mantis » (insertion en Osprey, à ajouter ; hexapode, Sabre, puis voler le Mantis), puis « Pont du Prometheus » (le vaisseau). Mantis volé : le final part avec un avantage ; échec : le Prometheus est alerté.

## 2. Réalisation

Un commit par point, tests GUT écrits pour chacun. Les points 2.1 à 2.3 ne touchent pas à l'interface et se testent entièrement.

- **2.1 Modèle** : `CampaignInfo` (nœuds, sorties réussite et échec, conditions, choix exclusifs, effets) et le calcul des missions disponibles ; tests des cas de branches (exclusion, « X ou Y », objectif bonus, sortie d'échec).
- **2.2 Emplacements** : `CampaignSave` (lecture, écriture sûre, effacement, mission lancée comptée comme échec tant qu'elle n'est pas terminée) ; tests.
- **2.3 Effectif de campagne** : copie de l'équipe du joueur, recrues générées, mort définitive, remplacement, réserve épuisée ; tests.
- **2.4 Menu** : onglet « Campagnes » (liste des campagnes disponibles) et écran des emplacements.
- **2.5 Carte d'opérations** : le graphe affiché, le briefing, la confirmation des choix exclusifs, le choix des remplaçants.
- **2.6 Enchaînement** : lancer une mission depuis la campagne, récupérer son résultat après l'écran de fin, revenir à la carte d'opérations ; mémorial.
- **2.7 Conséquences sur les cartes** : réglages lus au chargement (niveau d'alerte, défenses réduites, matériel en plus ou en moins).
- **2.8 Contenu** : le graphe de la première campagne et ses textes de liaison (réussite et échec). D'abord une campagne courte de cinq ou six missions avec au moins une branche d'échec, jouable de bout en bout, puis la campagne complète.
- **2.9 Osprey et DAP en mission** : réglage de campagne (ou variante de carte) qui fait de l'Osprey l'appareil d'insertion du « Mantis », et un DAP d'appui sur l'hélipont de l'aéroglisseur dans « Tête de pont » ; vérifiés par rendu.
- **2.10 Contrôle des véhicules** : test qui parcourt le chemin des réussites de la campagne et vérifie que chaque véhicule y figure (classes présentes dans les scènes, cellule de l'appareil d'insertion).
- **2.11 Fin de campagne** : victoire (cinématique de conclusion, générique) et défaite (réserve épuisée) ; documentation (README, CHANGELOG, DECISIONS).

## 3. Pistes pour une seconde version

- **3.1 Opérateur disparu** : dans certains échecs, un opérateur capturé plutôt que tué, qui ouvre une mission de sauvetage.
- **3.2 Partir à deux** : quand la réserve ne suffit plus, certaines cartes jouables avec deux opérateurs seulement.
