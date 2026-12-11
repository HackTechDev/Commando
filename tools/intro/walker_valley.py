"""Cinématique de « Vallée des marcheurs » : `python3 tools/intro/walker_valley.py`
(relançable). L'équipe au sud de la vallée, le marcheur juste au nord,
le bord de la carte au sud : pose à l'ouest de l'équipe, rampe vers l'est,
arrivée du nord (plans de « Col silencieux » en miroir) ; décollage filmé
au sud-ouest de l'équipe, à l'écart du marcheur."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from intro_kit import copy_intro, edit_shot

TARGET = "res://scenes/levels/walker_valley/walker_valley.tscn"
copy_intro("res://scenes/levels/silentpass/silentpass.tscn", TARGET,
           "Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, -22, 0, 38)", [
               (4.6, 6.6, "Pilote : « Le camp est au nord de la vallée. Je reste au sud, hors de vue. »"),
               (7.0, 9.6, "Pilote : « Votre marcheur est déjà là. Rampe ouverte. »"),
               (11.9, 14.2, "Alpha : « Go, go, go ! »"),
               (19.6, 23.2, "Alpha : « Pilote, gatling, passagers : tout le monde à bord. Le radar voit à travers les murs. »"),
           ], mirror=True)
for name in ("Decollage", "Grue"):
    edit_shot(TARGET, name, origin=(-5, 1.3, 16))
