# Modèle des opérateurs

Pistes numérotées pour rendre le corps des opérateurs (et des soldats, VIP et figurants, qui partagent `SoldierModel`) plus réaliste. Même usage que `IMPROVEMENTS.md` : un point fait est retiré (le `CHANGELOG.md` en garde la trace), les autres gardent leur numéro.

## État actuel

- Corps calculé par le code (`BodyMesh`) : sections horizontales en super-ellipse raccordées ; bosses sur le torse (pectoraux, poitrine, omoplates, fessiers), aucune sur les membres.
- Squelette construit par le code (30 os, `Skeleton3D` sous `_body`) : jambes, bras, bassin, doigts et cou sont déformés ; les os recopient à chaque image la pose des pivots que pilotent les animations procédurales. Poitrine, tête, paume et équipement restent rigides.
- L'équipement (gilet, ceinturons, poches) se place d'après la surface calculée du torse (`BodyMesh.torso_front`, `torso_back`).

## 1. Dans le code actuel

- **1.1 Proportions** : vérifier les longueurs et largeurs sur une planche de référence (face, profil), par exemple l'avant-bras (0,29 m, aussi long que le bras), la main (environ 19 cm), la largeur d'épaules, la taille de la tête (environ 7,5 têtes de haut).
- **1.2 Formes anatomiques des membres** : bosses asymétriques comme sur le torse : mollet (arrière, intérieur), quadriceps, rotule, tibia plat, malléoles ; deltoïde, biceps, triceps ; avant-bras plus large côté coude ; clavicules et trapèzes plus marqués.
- **1.3 Pliures qui gardent leur volume** : os d'aide au genou et au coude (moitié de la rotation, comme le milieu du cou), ou formes correctives (blend shapes) dosées selon l'angle.
- **1.4 Matériaux** : diffusion sous la peau, rugosité variable (usure, salissure aux genoux et aux coudes), occlusion ambiante dans les creux.

## 2. Vêtements modélisés

- **2.1 Tissu décollé du corps** : couche plus large que le corps, ample aux cuisses et aux coudes, manches et bas de pantalon qui tombent ; coutures, cols, poignets et poches en relief ; plis sculptés aux zones de tension (creux du coude et du genou, aine, aisselles).

## 3. Corps de base sculpté (laissé de côté)

Décision du 1er janvier 2027 : **laissé de côté**, à ne pas reprendre sans demande.

Remplacer le corps calculé par un vrai maillage humain, en gardant la tête paramétrée, l'équipement, les tenues, les armes et les animations procédurales. Le corps importé serait déformé par les 30 os existants, liés par leur nom (« Hips_LegL_Knee »…).

- **3.1 Corps de base** : généré dans Blender avec MPFB (extension MakeHuman ; corps produits sous licence CC0), en version allégée (quelques milliers de triangles), posé dans la pose de repos du jeu (bras le long du corps). Extension à télécharger ; compatibilité avec Blender 5.2.1 non vérifiée.
- **3.2 Calage** : squelette Blender aux positions des pivots (hanches à 0,92 m, cuisse 0,44 m, tibia 0,40 m, bras 0,29 m, avant-bras 0,29 m, épaules à ±0,245 m, cou à 0,57 m au-dessus des hanches) ; corps ajusté pour que les articulations tombent au bon endroit ; influences des os peintes automatiquement puis corrigées aux genoux, coudes et bassin.
- **3.3 Variantes** : homme et femme, corpulence (`_bulk`) par formes intermédiaires exportées et dosées par le jeu ; la taille reste l'échelle du corps.
- **3.4 Zones de tissu** : maillage découpé selon les matériaux actuels (pantalon, haut, peau, gants) pour garder tenues et camouflages.
- **3.5 Import** : export glTF ; le jeu remplace les pièces de `BodyMesh` par ce corps, accroché au squelette existant ; la tête procédurale se pose sur le cou.
- **3.6 Équipement** : gilet, ceinturons et poches lisent la surface du nouveau corps, ou le nouveau corps garde les dimensions de l'actuel. Point le plus délicat.
- **3.7 Vérification** : rendus avant/après, tous angles et postures (debout, accroupi, couché, escalade, nage), coût avec 40 soldats à l'écran.
- **3.8 Rangement** : fichier Blender et modèle exporté dans le dépôt (CC0) ou dans `../CommandoAsset`, à décider.

Premier pas prévu s'il est repris : prototype limité (un corps d'homme calé sur le squelette, sans variantes ni ajustement de l'équipement), jugé sur des rendus avant de continuer.
