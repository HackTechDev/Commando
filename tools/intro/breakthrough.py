"""Cinématique de « Passage en force » : `python3 tools/intro/breakthrough.py`
(relançable). Même carte de départ qu'« Embuscade » (équipe et véhicule
dans le coin sud-ouest) : on reprend sa cinématique, avec ses répliques."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from intro_kit import copy_intro

copy_intro("res://scenes/levels/ambush/ambush.tscn", "res://scenes/levels/breakthrough/breakthrough.tscn",
           "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -36, 0, 21)", [
               (4.6, 6.6, "Pilote : « Même vallée qu'hier, mêmes tireurs. Je vous pose à côté du Mrap. »"),
               (7.0, 9.6, "Pilote : « Blindé au sol, moteur chaud. Rampe ouverte. »"),
               (11.9, 14.2, "Alpha : « Go, go, go ! »"),
               (19.6, 23.2, "Alpha : « Cette fois, on traverse en blindé. Mine et IED sur la piste : le Cougar encaisse. »"),
           ])
