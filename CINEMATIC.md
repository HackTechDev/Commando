# Améliorations du générique

Pistes pour le générique du lancement (`scenes/ui/opening_credits.tscn`, `OpeningCredits` et `IntroCinematic`) : un Osprey escorté de deux MH-60L DAP file au-dessus d'un boulevard, en début de soirée, et s'immobilise face au soleil couchant sur le fleuve.

Chaque point a un numéro (section.point) pour qu'on puisse y renvoyer, comme dans `IMPROVEMENTS.md`. Les points faits sont retirés (voir `CHANGELOG.md`) ; les autres gardent leur numéro.

Tous les points de la première liste (1.1 à 5.1) sont faits ; les nouvelles pistes prendront la suite de la numérotation (6.1…).

## 6. Cinématique de sortie

Jouée quand on quitte volontairement le jeu (bouton « Quitter » du menu), pas sur une fermeture brutale ; « passer » (Échap) reste possible. Elle répond au générique d'entrée avec les mêmes éléments : le toit, l'Osprey, la radio, la nappe.

- **6.3 Atterrissage au petit matin** : l'Osprey se pose sur la base, les nacelles se relèvent, les rotors ralentissent jusqu'à l'arrêt ; silence, puis le titre.
- **6.4 La ville s'endort** : caméra fixe sur le boulevard, les fenêtres s'éteignent une à une, la circulation se raréfie, l'Osprey passe au loin, feux clignotants.
- **6.7 Fin selon la dernière mission** : un opérateur perdu (casque posé sur une caisse) ou une mission « chirurgicale » (poignée de main sur la rampe).

Priorité conseillée : 6.7.

## 7. Hangar du menu

Décor du menu principal (`scenes/ui/menu_hangar.tscn`, `MenuHangar`) : hangar de nuit, l'Osprey rampe ouverte, les trois opérateurs qui se préparent.

- **7.1 Gestes variés** : gestes tirés au sort qui s'enchaînent (gourde, casque, sangle, JVN, étirement, montre) au lieu d'un seul cycle.
- **7.2 Interactions** : le marcheur s'arrête devant l'opérateur assis, ils échangent quelques mots, tape sur l'épaule.
- **7.3 Préparation du matériel** : chargeurs remplis sur la caisse, contrôle croisé du sac d'un équipier.
- **7.4 Réaction au menu** : une mission survolée dans la liste, ils lèvent la tête ; une mission lancée, ils se lèvent, prennent leurs armes et marchent vers la rampe.
- **7.5 Tenue selon l'état de l'équipe** : un blessé porte un bandage et boite ; après une réussite, ambiance détendue, l'un assis sur la rampe.
- **7.6 Mécaniciens** : un figurant sous une nacelle avec une baladeuse, un plein au tuyau, un chariot au fond.
- **7.7 Vie de la base** : par la porte du fond, un hélicoptère qui se pose, des projecteurs, la pluie ou la brume de la prochaine mission.
- **7.8 Lumière** : néons qui grésillent, lampe qui se balance, gyrophare d'un tracteur, poussière dans les faisceaux.
- **7.9 Tableau de mission** : tableau blanc avec la carte de la mission survolée.
- **7.10 Plusieurs plans** : un changement de plan toutes les 15 à 20 s (mains qui chargent une arme, plan large depuis la rampe, contre-plongée sous l'aile).
- **7.11 Ambiance sonore** : néons, outils, radio de la tour, pas sur le béton.
- **7.12 Mise au point** : profondeur de champ qui passe d'un opérateur à l'autre.

Priorités conseillées : 7.4, puis 7.1 et 7.2, puis 7.6.
