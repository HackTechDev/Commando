"""Cinématique d'« Eaux noires » : `python3 tools/intro/harbor.py` (relançable).
Osprey feux éteints, posé derrière le port de pêche, au nord de l'équipe ;
plans repris de « Col silencieux »."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from intro_kit import copy_intro

copy_intro("res://scenes/levels/silentpass/silentpass.tscn", "res://scenes/levels/harbor/harbor.tscn",
           "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -62, 0, -17)", [
               (4.6, 6.6, "Pilote : « Port en vue. Pas un feu à bord, je vous pose derrière les cabanes des pêcheurs. »"),
               (7.0, 9.6, "Pilote : « La vedette fait sa ronde dans le bassin. Attendez qu'elle passe. »"),
               (11.9, 14.2, "Alpha : « Go, go, go ! »"),
               (19.6, 23.2, "Alpha : « Lunettes de vision nocturne. On longe le quai jusqu'à la cour. »"),
           ])
