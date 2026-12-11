"""Cinématique de « Rouleau compresseur » : `python3 tools/intro/steamroller.py`
(relançable). La vallée d'« Embuscade », l'équipe plus à l'ouest, près du
bord, et le Viper au sud-est : pose au nord de l'équipe, un peu à l'est ;
rampe et décollage filmés à l'ouest de l'équipe, à l'écart du Viper."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from intro_kit import copy_intro, edit_shot

TARGET = "res://scenes/levels/steamroller/steamroller.tscn"
copy_intro("res://scenes/levels/ambush/ambush.tscn", TARGET,
           "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -40, 0, 8)", [
               (4.6, 6.6, "Pilote : « Troisième passage dans cette vallée. Je vous pose au bout de la piste. »"),
               (7.0, 9.6, "Pilote : « Le Viper vous attend. Huit places, une coupole. Rampe ouverte. »"),
               (11.9, 14.2, "Alpha : « Go, go, go ! »"),
               (19.6, 23.2, "Alpha : « Deux IED cette fois. On roule, et on écrase tout ce qui tire. »"),
           ])
# Le Viper, large, est à l'est de l'équipe : caméras de la rampe et du décollage à l'ouest.
edit_shot(TARGET, "Rampe", origin=(-9, 0.7, 14))
# Le Viper couvre les places de l'équipe : décollage filmé entre l'appareil
# et l'équipe, grue prise à l'est (l'équipe au pied du Viper).
edit_shot(TARGET, "Decollage", origin=(-8, 1.3, 10))
edit_shot(TARGET, "Grue", origin=(10, 1.3, 6))
