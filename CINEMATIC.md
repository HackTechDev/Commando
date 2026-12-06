# Améliorations du générique

Pistes pour le générique du lancement (`scenes/ui/opening_credits.tscn`, `OpeningCredits` et `IntroCinematic`) : un Osprey escorté de deux MH-60L DAP file au-dessus d'un boulevard, en début de soirée, et s'immobilise face au soleil couchant sur le fleuve.

Chaque point a un numéro (section.point) pour qu'on puisse y renvoyer, comme dans `IMPROVEMENTS.md`. Les points faits sont retirés (voir `CHANGELOG.md`) ; les autres gardent leur numéro.

Tous les points de la première liste (1.1 à 5.1) sont faits ; les nouvelles pistes prendront la suite de la numérotation (6.1…).

## 6. Cinématique de sortie

Jouée quand on quitte volontairement le jeu (bouton « Quitter » du menu), pas sur une fermeture brutale ; « passer » (Échap) reste possible. Elle répond au générique d'entrée avec les mêmes éléments : le toit, l'Osprey, la radio, la nappe.

- **6.1 Exfiltration au crépuscule** : sur le toit du générique, les trois opérateurs remontent dans l'Osprey, qui s'élève, bascule ses nacelles et s'éloigne vers le soleil couchant ; la caméra reste sur le toit vide, fondu au noir.
- **6.2 Dans la soute** : plan intérieur, opérateurs assis sur les banquettes, la rampe se referme lentement sur les lumières de la ville.
- **6.3 Atterrissage au petit matin** : l'Osprey se pose sur la base, les nacelles se relèvent, les rotors ralentissent jusqu'à l'arrêt ; silence, puis le titre.
- **6.4 La ville s'endort** : caméra fixe sur le boulevard, les fenêtres s'éteignent une à une, la circulation se raréfie, l'Osprey passe au loin, feux clignotants.
- **6.5 Le toit vide** : les pigeons reviennent se poser sur le parapet, clin d'œil au début.
- **6.6 Bilan de campagne** : les profils des opérateurs défilent en fondu (nom, missions, meilleure appréciation) sur la nappe.
- **6.7 Fin selon la dernière mission** : un opérateur perdu (casque posé sur une caisse) ou une mission « chirurgicale » (poignée de main sur la rampe).
- **6.8 Message radio de fin**, sous-titré : « Ici Dagger 21. Mission terminée. Fin de transmission. », bip de fin de message, noir sec.
- **6.9 Déclenchement** : seulement à la sortie volontaire, réglable dans les options comme le générique d'entrée, et toujours passable.

Priorités conseillées : 6.1 et 6.8 ensemble, avec 6.9 ; puis 6.2, 6.5, 6.6.
