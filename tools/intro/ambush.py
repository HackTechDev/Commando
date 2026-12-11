"""Cinématique d'« Embuscade » : `python3 tools/intro/ambush.py` (relançable).
L'équipe et le Sabre sont dans le coin sud-ouest d'une petite carte : pas
de place au sud ni à l'ouest ; l'Osprey se pose au nord de l'équipe, rampe
vers elle (plans de « Col silencieux »)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from intro_kit import copy_intro

copy_intro("res://scenes/levels/silentpass/silentpass.tscn", "res://scenes/levels/ambush/ambush.tscn",
           "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -36, 0, 21)", [
               (4.6, 6.6, "Pilote : « Le convoi passe dans le vallon. Je vous pose au bout de la piste. »"),
               (7.0, 9.6, "Pilote : « Votre Sabre est derrière le muret. Rampe ouverte. »"),
               (11.9, 14.2, "Alpha : « Go, go, go ! »"),
               (19.6, 23.2, "Alpha : « On prend position derrière les murets. Personne ne tire avant mon signal. »"),
           ], mirror=False)
# Le Sabre est là où « Col silencieux » filme le décollage : caméras à l'est de l'équipe.
from intro_kit import edit_shot
edit_shot("res://scenes/levels/ambush/ambush.tscn", "Decollage",
          "Transform3D(0.9597, -0.0092, 0.2807, 0, 0.9995, -0.0328, -0.2809, 0.0314, 0.9592, 7, 1.3, 23)")
edit_shot("res://scenes/levels/ambush/ambush.tscn", "Grue",
          "Transform3D(0.7761, 0.0427, 0.6291, 0, 0.9977, 0.0678, -0.6306, -0.0526, 0.7743, 7, 1.3, 23)")
