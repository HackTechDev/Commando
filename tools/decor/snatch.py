"""Décor d'« Enlèvement » : `python3 tools/decor/snatch.py` (relançable).
Faubourg de villas sur les hauteurs : jardins, oliveraie, hameau, ferme."""
import os
import random
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from decor_kit import DecorKit, ROOT

SCENE = "res://scenes/levels/snatch/snatch.tscn"
path = os.path.join(ROOT, "scenes/levels/snatch/snatch.tscn")
k = DecorKit(SCENE)
k.ground = (150, 150)
k.camera_bounds = (-62, -60, 62, 62)
rng = random.Random(5)
# Sol au-delà de la carte (elle flottait dans le ciel).
k.box(0, 0, 3000, 0.1, 3000, k.tex_mat("tex_nature/desert009.png", 0.15, (0.95, 0.88, 0.74)), y=-0.15, base="Outer")
# --- Route goudronnée à l'ouest, reliée à la piste du départ.
k.road((-58, -120), (-58, 120), 7, sidewalk=0)
k.strip((-58, 52), (-38, 52), 4.5, k.tex_mat("tex_nature/dirt002.png", 0.3, (0.7, 0.62, 0.48)), y=0.009, base="Track")
for z in range(-110, 120, 22):
    k.pole(-63, z, 90)
k.parked_car(-55.5, 20, 0, 2101)
k.parked_car(-55.5, -30, 180, 2117)
# --- Enceinte de la villa : cour pavée, palmiers, oliviers en pot.
k.area(24, -27.5, 21, 18, "tex_ctp1/tiles_m_1.jpg", 0.35, (0.9, 0.85, 0.78), y=0.004)
for x, z in ((14.5, -35.5), (33.5, -35.5), (14.5, -19.5), (33.5, -19.5)):
    k.palm(x, z, 0.9)
k.area(24, -12, 10, 8, "tex_ctp1/pebbles_m_1.jpg", 0.4)
k.palm(19, -13, 0.8)
k.palm(29, -13, 0.8)
# --- Villa voisine à l'ouest : maison, jardin, piscine, murs de pierre.
k.building(-38, -26, (11, 8), 3.2, doors=[(1, 0), (0, 2)], windows=[(0, -3), (1, 3), (2, -2), (2, 2), (3, 0)], texture="tex_ctp1/concrete_g_5.jpg", wall=(0.98, 0.92, 0.8), roof=(0.62, 0.3, 0.2))
k.area(-38, -14, 14, 9, "tex_nature/grass_mowed_green_a.jpg", 0.25)
k.box(-40, -14, 7, 0.05, 4, k.color_mat("pool", (0.2, 0.55, 0.7), rough=0.1), y=0.01, base="Pool")
k.box(-40, -14, 7.8, 0.04, 4.8, k.color_mat("pool_rim", (0.85, 0.83, 0.78)), y=0.0, base="PoolRim")
k.stone_wall((-47, -33), (-29, -33))
k.stone_wall((-47, -33), (-47, -8))
k.stone_wall((-47, -8), (-38, -8))
k.stone_wall((-34, -8), (-29, -8))
k.cypress(-45, -31)
k.cypress(-45, -10)
k.palm(-31, -10.5)
k.bench(-33, -15, 270)
# --- Hameau au départ : deux maisons, un puits, un potager.
k.building(-22, 43, (8, 6), 3.0, doors=[(3, 0)], windows=[(0, 2), (2, -2), (1, 0)], texture="tex_ctp1/bricks_t_2.jpg", wall=(0.85, 0.78, 0.65), roof=(0.6, 0.3, 0.2))
k.building(-12, 34, (7, 6), 2.8, doors=[(0, 0)], windows=[(3, 0), (1, 0)], texture="tex_ctp1/concrete_g_5.jpg", wall=(0.95, 0.9, 0.78), roof=(0.55, 0.28, 0.2))
k.solid(-16, 46, 1.4, 0.8, 1.4, k.tex_mat("tex_ctp1/rocks_w_1.jpg", 0.6), base="Well")
k.area(-6, 44, 8, 6, "tex_nature/drymud.jpg", 0.4)
for i in range(4):
    k.box(-6, 41.8 + i * 1.5, 7, 0.3, 0.5, k.tex_mat("tex_nature/hedge001.jpg", 0.8, (0.45, 0.6, 0.3)), base="Crop")
k.stone_wall((-27, 48), (-2, 48))
k.parked_car(-27, 34, 0, 2203)
k.tree(-18, 30, 1.0, 1)
k.cypress(-27, 30)
# --- Oliveraie au sud-est (hors de la boucle du pick-up).
for i in range(5):
    for j in range(4):
        x, z = 2 + i * 7 + rng.uniform(-0.6, 0.6), 24 + j * 6.5 + rng.uniform(-0.6, 0.6)
        if (x, z) != (30, 20):
            k.tree(x, z, 0.6 + rng.uniform(0, 0.15), 2)
k.stone_wall((-1, 20), (38, 20))
k.stone_wall((-1, 20), (-1, 46))
# Ferme : hangar, citerne, foin, caisses.
k.building(48, 36, (12, 8), 4.0, doors=[(3, 0), (2, 2)], windows=[(0, 0)], texture="tex_ctp1/metal_r_1.jpg", wall=(0.65, 0.55, 0.45), roof=(0.45, 0.4, 0.35))
k.solid(50, 24, 2.2, 3.0, 2.2, k.color_mat("tank", (0.75, 0.76, 0.74), metallic=0.5), base="Tank")
for x, z in ((40, 30), (40, 32.2), (41.2, 30), (40.6, 31.1)):
    k.crate(x, z, 1.2 if (x, z) == (40.6, 31.1) else 0.0, dirty=True)
k.solid(42, 42, 3.0, 1.2, 1.4, k.color_mat("hay", (0.78, 0.66, 0.36)), base="Hay")
k.solid(42, 44, 3.0, 1.2, 1.4, k.color_mat("hay", (0.78, 0.66, 0.36)), base="Hay")
# Château d'eau, loin de l'aire d'extraction.
k.box(54, 4, 0.4, 9, 0.4, k.color_mat("iron", (0.18, 0.18, 0.19), metallic=0.5), base="Leg")
k.box(58, 4, 0.4, 9, 0.4, k.color_mat("iron", (0.18, 0.18, 0.19), metallic=0.5), base="Leg")
k.box(56, 8, 0.4, 9, 0.4, k.color_mat("iron", (0.18, 0.18, 0.19), metallic=0.5), base="Leg")
k.box(56, 5.4, 5, 3.4, 5, k.color_mat("water_tank", (0.55, 0.6, 0.62), metallic=0.4), y=9, base="WaterTank")
# --- Champs et broussailles.
k.area(-30, 20, 22, 12, "tex_nature/grass_tall_dry_a.jpg", 0.25, (0.75, 0.72, 0.58))
k.area(10, -50, 30, 14, "tex_nature/grass_tall_dry_b.jpg", 0.25, (0.75, 0.72, 0.58))
k.area(52, -40, 18, 30, "tex_nature/grass_tall_dry_c.jpg", 0.25, (0.75, 0.72, 0.58))
for x, z in ((-50, 4), (-46, 30), (6, -18), (48, -20), (-2, 52), (40, -50)):
    k.bush(x, z)
for x, z in ((-52, -44), (-24, -52), (2, -58), (52, -56), (58, 52), (-50, 58), (8, 58)):
    k.cypress(x + rng.uniform(-1, 1), z)
# --- Collines et villas lointaines en toile de fond.
for x, z, r, h in ((-130, -110, 45, 14), (-10, -150, 60, 22), (110, -120, 50, 18), (150, 20, 50, 16), (120, 130, 55, 14), (-140, 60, 50, 16), (0, 150, 45, 12)):
    k.hill(x, z, r, h, 10, "tex_nature/desert009.png", (0.8, 0.72, 0.58))
for x, z in ((-95, -60), (-90, -20), (90, -70), (95, 60), (70, 95), (-80, 90)):
    k.highrise(x, z, 12, 9, 6.5, "tex_ctp1/concrete_g_5.jpg", tint=(1.0, 0.94, 0.82), glass=(0.25, 0.22, 0.2), floor=3.2, solid=False)
    k.cypress(x + 9, z + 4)
    k.palm(x - 8, z - 3)
k.apply()
t = open(path).read()
t = re.sub(r'(\[sub_resource type="StandardMaterial3D" id="ground_mat"\]\n)albedo_color = [^\n]*\n(?:(?:uv1|texture_filter|metadata)[^\n]*\n)*',
           lambda m: m.group(1) + 'albedo_color = Color(0.95, 0.88, 0.74, 1)\nuv1_scale = Vector3(0.15, 0.15, 0.15)\nuv1_triplanar = true\nuv1_world_triplanar = true\ntexture_filter = 5\nmetadata/albedo_source = "tex_nature/desert009.png"\n', t, count=1)
open(path, "w").write(t)
