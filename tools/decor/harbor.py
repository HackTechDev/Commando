"""Décor d'« Eaux noires » : `python3 tools/decor/harbor.py` (relançable).
Port de guerre de nuit : conteneurs, grues, cargo, cuves, voies ferrées,
port de pêche. Pas de lumière ajoutée dans la zone de jeu."""
import os
import random
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from decor_kit import DecorKit, ROOT

SCENE = "res://scenes/levels/harbor/harbor.tscn"
path = os.path.join(ROOT, "scenes/levels/harbor/harbor.tscn")
k = DecorKit(SCENE)
rng = random.Random(3)
COLORS = [(0.55, 0.16, 0.12), (0.15, 0.28, 0.5), (0.2, 0.42, 0.25), (0.6, 0.45, 0.12), (0.45, 0.45, 0.47), (0.5, 0.25, 0.1)]
steel = k.color_mat("crane", (0.75, 0.55, 0.12), metallic=0.4)
dark = k.color_mat("iron", (0.18, 0.18, 0.19), metallic=0.5)
# Mer au-delà de la carte, terre au nord.
k.box(0, 400, 3000, 0.1, 780, k.color_mat("far_sea", (0.03, 0.06, 0.08), rough=0.2), y=-0.4, base="FarSea")
k.box(0, -900, 3000, 0.1, 1640, k.tex_mat("tex_ctp1/concrete_g_1.jpg", 0.12, (0.5, 0.5, 0.49)), y=-0.15, base="FarLand")
# --- Quai : bord, bittes d'amarrage, défenses.
k.box(0, 9.6, 160, 0.06, 0.8, k.color_mat("quay_edge", (0.75, 0.62, 0.15)), y=0.01, base="QuayEdge")
for x in range(-76, 80, 9):
    k.box(x, 9.1, 0.45, 0.6, 0.45, dark, base="Bollard")
    k.box(x + 4.5, 10.05, 1.2, 0.9, 0.35, k.color_mat("fender", (0.08, 0.08, 0.08)), y=-0.5, base="Fender")
# --- Cour : sol en béton, voies ferrées, marquages.
rail = k.color_mat("rail", (0.35, 0.33, 0.3), metallic=0.6)
for z in (-44.7, -43.3):
    k.strip((-28, z), (79, z), 0.12, rail, y=0.02, base="Rail")
for x in range(-28, 80, 2):
    k.box(x, -44, 0.25, 0.05, 2.4, k.color_mat("sleeper", (0.28, 0.22, 0.17)), y=0.005, base="Sleeper")
paint = k.color_mat("yard_paint", (0.8, 0.68, 0.15))
for x in (-2, 60):
    k.strip((x, -48), (x, -12), 0.18, paint, y=0.015, base="Line")
k.strip((-2, -12), (60, -12), 0.18, paint, y=0.015, base="Line")
# Wagons plats chargés sur la voie.
for x in (36, 52):
    k.solid(x, -44, 12, 1.1, 2.6, dark, base="Wagon")
    k.container(x - 3, -44, 0, 0, rng.choice(COLORS))
    k.container(x + 3, -44, 0, 0, rng.choice(COLORS))
    for c in k.nav[-6:]:
        pass
# Piles de conteneurs : entre les entrepôts, à l'est, au nord-ouest.
def stack(x, z, heights, facing=0.0, step=2.6):
    import math
    a = math.radians(facing)
    for i, h in enumerate(heights):
        ox, oz = -math.sin(a) * step * i, math.cos(a) * step * i
        for level in range(h):
            k.container(x + ox, z + oz, facing, level, rng.choice(COLORS))
stack(28, -33, [2, 1, 2, 2, 1])
stack(28, -20, [1, 2])
stack(67, -46, [2, 3, 2, 1])
stack(67, -30, [1, 2, 2])
stack(74, -46, [3, 2, 3, 2])
stack(74, -30, [2, 1])
stack(-10, -46.5, [1, 2], facing=90, step=6.2)
k.crate(-6, -40)
k.crate(-4.8, -40, dirty=True)
k.crate(-5.4, -40, 1.2)
# Chariot élévateur et remorques garées.
k.solid(15, -36, 2.4, 1.9, 1.3, k.color_mat("forklift", (0.8, 0.6, 0.1), metallic=0.2), base="Forklift")
k.box(16.6, -36, 0.1, 3.2, 1.2, dark, y=0.1, base="Mast")
k.parked_car(64, -16, 90, 3101)
k.parked_car(-24, -44, 0, 3117)
# --- Grues de quai (portiques) : pieds de part et d'autre du chemin de ronde.
def crane(x):
    for dx in (-4, 4):
        for z in (-1.5, 8.5):
            k.box(x + dx, z, 0.8, 16, 0.8, steel, base="CraneLeg")
        k.box(x + dx, 3.5, 0.6, 0.8, 10.8, steel, y=6, base="CraneBrace")
    k.box(x, 3.5, 9.6, 2.2, 11.5, steel, y=16, base="CraneBody")
    k.box(x, 18, 2.2, 1.6, 34, steel, y=17, base="CraneBoom")
    k.box(x, -2, 3.6, 2.6, 4.2, k.color_mat("cab", (0.65, 0.65, 0.62)), y=18.2, base="CraneCab")
    k.box(x, 28, 0.08, 12, 0.08, dark, y=6, base="Cable")
    k.box(x, 28, 2.6, 0.5, 6.2, dark, y=5.5, base="Spreader")
crane(-8)
crane(48)
# --- Cargo à quai à l'est (décor), au-delà du chemin de la vedette ennemie.
hull = k.color_mat("hull", (0.2, 0.22, 0.25), metallic=0.3)
k.box(72, 17.5, 16, 6.5, 13, hull, y=-3.5, facing=90, base="Hull")
k.box(72, 25, 16, 6.5, 2, hull, y=-3.5, facing=90, base="Hull")
k.box(72, 17, 14.6, 0.3, 12.2, k.color_mat("deck", (0.45, 0.2, 0.15)), y=3, facing=90, base="Deck")
k.box(72, 27, 10, 7, 6, k.color_mat("bridge", (0.85, 0.85, 0.82)), y=3.3, facing=90, base="Bridge")
k.box(72, 26.5, 1.6, 4, 1.6, k.color_mat("funnel", (0.6, 0.15, 0.12)), y=10.3, base="Funnel")
for z in (11, 16, 21):
    for dx in (-3, 3):
        k.box(72 + dx, z, 2.4, 2.6, 4.6, k.color_mat("cargo_%d" % abs(dx), rng.choice(COLORS)), y=3.3, base="Cargo")
# --- Nord, au-delà de la clôture : route, hangars, cuves, lampadaires.
k.road((-130, -62), (130, -62), 8, sidewalk=2.0)
k.building(-6, -76, (22, 12), 6.0, doors=[(0, -6), (0, 6)], windows=[(0, 0)], texture="tex_ctp1/metal_g_2.jpg", wall=(0.6, 0.62, 0.64), roof=(0.35, 0.36, 0.38))
k.building(24, -76, (18, 12), 5.0, doors=[(0, 0)], windows=[(0, -5), (0, 5)], texture="tex_ctp1/metal_r_2.jpg", wall=(0.55, 0.45, 0.4), roof=(0.35, 0.3, 0.28))
for x in (48, 58, 68):
    k.tank(x, -76, 4.2, 9)
k.tank(78, -72, 3, 7, (0.6, 0.62, 0.6))
k.lamp_row((-70, -67), (70, -67), 20)
# --- Ouest : port de pêche (bateaux, cabanes, filets), départ de l'équipe.
k.building(-66, -26, (9, 7), 3.0, doors=[(1, 0)], windows=[(0, 0), (2, 2)], texture="tex_ctp1/bricks_w_1.jpg", wall=(0.75, 0.78, 0.8), roof=(0.3, 0.35, 0.42))
k.building(-52, -42, (8, 6), 2.8, doors=[(0, 0)], windows=[(1, 0)], texture="tex_ctp1/concrete_g_6.jpg", roof=(0.4, 0.25, 0.2))
k.area(-62, 14, 4, 12, "tex_ctp1/concrete_g_8.jpg", 0.3)
for z, color in ((15, (0.7, 0.68, 0.6)), (21, (0.25, 0.4, 0.55))):
    k.box(-56.5, z, 7, 1.4, 2.4, k.color_mat("fishing_%d" % z, color), y=-0.6, facing=90, base="Fishing")
    k.box(-56.5, z + 1, 2, 1.6, 1.6, k.color_mat("cabin", (0.85, 0.85, 0.82)), y=0.8, base="Cabin")
for x, z in ((-70, -10), (-64, -12), (-75, -2)):
    k.solid(x, z, 1.6, 0.8, 1.2, k.color_mat("nets", (0.25, 0.3, 0.28)), base="Nets")
k.parked_car(-68, -38, 0, 3203)
for x, z in ((-74, -48), (-40, -55), (-72, 4)):
    k.tree(x, z, 0.9, 1)
k.apply()
t = open(path).read()
t = re.sub(r'(\[sub_resource type="StandardMaterial3D" id="ground_mat"\]\n)albedo_color = [^\n]*\n(?:(?:uv1|texture_filter|metadata)[^\n]*\n)*',
           lambda m: m.group(1) + 'albedo_color = Color(0.5, 0.5, 0.49, 1)\nuv1_scale = Vector3(0.12, 0.12, 0.12)\nuv1_triplanar = true\nuv1_world_triplanar = true\ntexture_filter = 5\nmetadata/albedo_source = "tex_ctp1/concrete_g_1.jpg"\n', t, count=1)
open(path, "w").write(t)
