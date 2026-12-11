"""Cinématique d'« Enlèvement » : `python3 tools/intro/snatch.py` (relançable).
Même disposition que « Col silencieux » (Sabre et équipe au sud-ouest) : on
reprend sa cinématique, posée au sud du hameau."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from intro_kit import copy_intro

copy_intro("res://scenes/levels/silentpass/silentpass.tscn", "res://scenes/levels/snatch/snatch.tscn",
           "Transform3D(-1, 0, 0, 0, 1, 0, 0, 0, -1, -34.5, 0, 57)", [
               (4.6, 6.6, "Pilote : « La villa est sur la colline, au nord-est. Je vous pose derrière le hameau. »"),
               (7.0, 9.6, "Pilote : « Votre Sabre est au bord de la piste. Rampe ouverte. »"),
               (11.9, 14.2, "Alpha : « Go, go, go ! »"),
               (19.6, 23.2, "Alpha : « On le veut vivant. Pas un coup de feu près de la villa. »"),
           ])
