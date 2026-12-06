# Améliorations du générique

Pistes pour le générique du lancement (`scenes/ui/opening_credits.tscn`, `OpeningCredits` et `IntroCinematic`) : un Osprey escorté de deux MH-60L DAP file au-dessus d'un boulevard, en début de soirée, et s'immobilise face au soleil couchant sur le fleuve.

Chaque point a un numéro (section.point) pour qu'on puisse y renvoyer, comme dans `IMPROVEMENTS.md`. Les points faits sont retirés (voir `CHANGELOG.md`) ; les autres gardent leur numéro.

Priorités conseillées : 1.1 et 2.2 (ambiance du soir), 1.2 (finir sur un mouvement), 2.1 (une ville qui vit).

## 1. Appareils

- **1.1 Feux de navigation** : rouge à gauche, vert à droite, feux anticollision clignotants sur l'Osprey et les DAP ; en début de soirée, ils détachent les appareils du ciel.
- **1.2 Formation qui se défait au titre** : les deux DAP s'écartent chacun de leur côté pendant que l'Osprey reste en stationnaire, comme un départ en mission.
- **1.3 Souffle des rotors** : les arbres du terre-plein ploient au passage de la formation ; feuilles et papiers volent sur la chaussée.

## 2. Ville vivante

- **2.1 Circulation** : quelques voitures roulent sur le boulevard, phares allumés, et s'arrêtent sous les appareils.
- **2.2 Feux d'obstacle** : lumières rouges clignotantes au sommet des tours.
- **2.3 Détails** : enseignes lumineuses au rez-de-chaussée, un pont sur le fleuve, un bateau, des oiseaux qui s'envolent d'un toit au passage de la formation.
- **2.4 Nuages qui dérivent** lentement : animation dans le shader du ciel, pour un coût de rendu modéré.

## 3. Plans de caméra

- **3.1 Plan cockpit** : vue du pilote de l'Osprey entre les tours, tableau de bord au premier plan.
- **3.2 Plan depuis un toit** : la formation passe à hauteur de la caméra, une silhouette d'opérateur au premier plan.
- **3.3 Travelling latéral** en contre-plongée à hauteur des façades, avec les reflets des appareils dans les vitres.

## 4. Son

- **4.1 Ambiance de ville** : rumeur, klaxon lointain, sirène, qui s'efface quand la formation arrive.
- **4.2 Échanges radio sous-titrés**, sur le modèle de la cinématique de « Convoi de nuit » : « Dagger 21, Venom 07 et 12 en position. »
- **4.3 Nappe musicale générée** (drone grave) qui monte jusqu'au titre.

## 5. Titre

- **5.1 Apparition du titre** lettre à lettre ou par un balayage lumineux, puis un sous-titre de crédits (« Un jeu de… »).
