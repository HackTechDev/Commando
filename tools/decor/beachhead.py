"""Décor de « Tête de pont » : `python3 tools/decor/beachhead.py` (relançable).
Un tronçon de mur côtier et son arrière-pays : plages, bunkers, phare,
routes, village, bocage, abords du dépôt. Couloir des renforts dégagé."""
import os
import random
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from decor_kit import DecorKit, ROOT

SCENE = "res://scenes/levels/beachhead/beachhead.tscn"
path = os.path.join(ROOT, "scenes/levels/beachhead/beachhead.tscn")
k = DecorKit(SCENE)
rng = random.Random(9)
concrete = k.tex_mat("tex_ctp1/concrete_g_7.jpg", 0.3, (0.8, 0.8, 0.76))
slit = k.color_mat("slit", (0.04, 0.04, 0.04))
dark = k.color_mat("iron", (0.18, 0.18, 0.19), metallic=0.5)
# Mer et terre au-delà de la carte.
far_land = k.tex_mat("tex_nature/grass_mowed_dry_a.jpg", 0.12, (0.55, 0.55, 0.45))
k.box(0, 760, 3000, 0.1, 1480, k.color_mat("far_sea", (0.1, 0.17, 0.24), rough=0.2), y=-0.4, base="FarSea")
k.box(0, -890, 3000, 0.1, 1380, far_land, y=-0.15, base="FarLand")
for x in (-1090, 1090):
    k.box(x, -90, 1820, 0.1, 220, far_land, y=-0.16, base="FarLand")
# --- Littoral : sable, laisse de mer, piquets, bois flotté.
sand = "tex_nature/desert009.png"
k.area(-125, 2, 110, 36, sand, 0.12, (0.95, 0.9, 0.78))
k.area(125, 2, 110, 36, sand, 0.12, (0.95, 0.9, 0.78))
k.area(0, 8, 50, 24, sand, 0.12, (0.95, 0.9, 0.78))
k.area(-125, 18.5, 110, 3, sand, 0.12, (0.7, 0.66, 0.56), y=0.012)
k.area(125, 18.5, 110, 3, sand, 0.12, (0.7, 0.66, 0.56), y=0.012)
wood = k.color_mat("wood_post", (0.32, 0.25, 0.18))
for x in range(-170, -75, 12):
    for z in (8, 13):
        k.box(x + rng.uniform(-1, 1), z, 0.3, 1.6, 0.3, wood, base="Post")
for x, z, f in ((-150, 12, 20), (-98, 16, -30), (-60, 4, 70), (160, 10, 40), (82, 14, -10)):
    k.box(x, z, 4.5, 0.4, 0.5, k.color_mat("driftwood", (0.55, 0.48, 0.4)), facing=f, base="Driftwood")
# --- Bunkers et emplacements, derrière les sentinelles.
def bunker(x, z, facing=0, w=8.0, d=6.0):
    k.solid(x, z, w, 2.6, d, concrete, facing=facing, base="Bunker")
    k.box(x, z, w + 0.6, 0.4, d + 0.6, concrete, y=2.6, facing=facing, base="BunkerRoof")
    import math
    a = math.radians(facing)
    k.box(x + math.sin(a) * (d / 2 + 0.02), z + math.cos(a) * (d / 2 + 0.02), w * 0.7, 0.35, 0.08, slit, y=1.6, facing=facing, base="Slit")
bunker(-112, -52)
bunker(-6, -48)
bunker(98, -26)
bunker(-84, -74, 0, 6, 5)
bunker(140, -38, 20, 6, 5)
# Pièce antiaérienne et projecteur sur la dune ouest (décor).
k.solid(-150, -40, 4, 0.8, 4, concrete, base="GunPit")
k.box(-150, -40, 0.4, 0.4, 4.5, dark, y=1.8, facing=30, base="Barrel")
k.box(-150, -40, 1.6, 1.0, 1.6, dark, y=0.8, base="GunMount")
# --- Phare sur la falaise est.
white = k.color_mat("lighthouse", (0.92, 0.92, 0.9))
red = k.color_mat("lighthouse_red", (0.7, 0.15, 0.12))
k.solid(55, 12, 3.2, 12, 3.2, white, y=8, base="Lighthouse")
k.box(55, 12, 3.3, 2, 3.3, red, y=13, base="LighthouseBand")
k.box(55, 12, 2.4, 1.6, 2.4, k.color_mat("lantern", (1, 0.9, 0.6), emission=(1, 0.85, 0.5)), y=20, base="Lantern")
k.box(55, 12, 3.2, 0.5, 3.2, red, y=21.6, base="LighthouseCap")
k.building(56, 2, (7, 6), 2.8, doors=[(3, 0)], windows=[(0, 0), (2, 0)], texture="tex_ctp1/bricks_w_1.jpg", wall=(0.9, 0.9, 0.88), roof=(0.3, 0.3, 0.32))
# Le bâtiment du gardien est sur la falaise (8 m) : on relève sa hauteur.
k.nav[-1] = re.sub(r", 56, 0, 2\)", ", 56, 8, 2)", k.nav[-1])
# --- Routes : côtière (z -70) et route du dépôt (crique → dépôt → nord).
k.road((-200, -70), (200, -70), 7, sidewalk=0)
k.road((0, -30), (0, -70), 6, dashes=False, sidewalk=0)
k.road((20, -70), (20, -230), 7, sidewalk=0)
k.strip((20, -110), (32, -110), 6, k.tex_mat("tex_ctp1/asphalt_b_1.jpg", 0.2, (0.62, 0.62, 0.64)), y=0.014, base="Road")
for x in range(-170, 180, 25):
    k.pole(x, -76, 0)
k.solid(-40, -68.5, 5.5, 2.2, 2.3, k.color_mat("wreck", (0.15, 0.13, 0.12), metallic=0.4), facing=8, base="Wreck")
k.solid(120, -71, 4.4, 1.6, 2.0, k.color_mat("wreck", (0.15, 0.13, 0.12), metallic=0.4), facing=-12, base="Wreck")
k.parked_car(-2.5, -60, 180, 4101)
# --- Abords du dépôt : cuves, conteneurs, fûts (hors de la ronde).
for x, z in ((74, -100), (74, -114), (84, -107)):
    k.tank(x, z, 4.0, 7)
for i, z in enumerate((-130, -127.4)):
    k.container(4, z, 0, 0, ((0.3, 0.35, 0.25), (0.45, 0.4, 0.3))[i])
k.container(4, -128.7, 0, 1, (0.3, 0.35, 0.25))
for x, z in ((62, -128), (63.2, -128), (62.6, -129.2), (8, -96)):
    k.crate(x, z, dirty=True)
k.building(-6, -112, (12, 8), 3.4, doors=[(1, 0)], windows=[(0, -3), (0, 3), (2, 0)], texture="tex_ctp1/concrete_g_6.jpg", wall=(0.7, 0.7, 0.66), roof=(0.3, 0.32, 0.3))
# --- Village à l'ouest du dépôt.
houses = [(-60, -120, (9, 7), "tex_ctp1/bricks_t_2.jpg"), (-46, -136, (8, 7), "tex_ctp1/concrete_g_5.jpg"),
          (-74, -140, (10, 8), "tex_ctp1/bricks_g_3.jpg"), (-58, -156, (9, 7), "tex_ctp1/concrete_g_5.jpg"),
          (-36, -158, (8, 6), "tex_ctp1/bricks_r_3.jpg")]
for x, z, size, tex in houses:
    k.building(x, z, size, 3.0, doors=[(0, 0)], windows=[(1, 0), (3, 0), (2, 0)], texture=tex, wall=(0.85, 0.8, 0.72), roof=(0.45, 0.25, 0.2))
k.tower(-28, -128, 2, (10, 14), doors=[(0, 0)], windows=[(1, -4), (1, 4), (3, -4), (3, 4)], texture="tex_ctp1/rocks_w_1.jpg", wall=(0.8, 0.78, 0.72))
k.solid(-28, -138, 3.5, 16, 3.5, k.tex_mat("tex_ctp1/rocks_w_1.jpg", 0.4, (0.8, 0.78, 0.72)), base="Belfry")
k.box(-28, -138, 3.8, 3.2, 3.8, k.color_mat("slate", (0.25, 0.27, 0.3)), y=16, base="Spire")
k.stone_wall((-82, -112), (-40, -112))
k.stone_wall((-82, -112), (-82, -166))
for x, z in ((-66, -128), (-50, -146), (-40, -122), (-68, -164), (-44, -170)):
    k.tree(x, z, 1.1, x)
k.parked_car(-52, -128, 90, 4203)
k.bush(-70, -130)
# --- Bocage : haies vives entre les prés (abri, arrête la marche).
hedge = k.tex_mat("tex_nature/hedge001.jpg", 0.6, (0.5, 0.65, 0.4))
def hedgerow(a, b, gap=None):
    import math
    (x1, z1), (x2, z2) = a, b
    length = math.hypot(x2 - x1, z2 - z1)
    facing = math.degrees(math.atan2(z2 - z1, x2 - x1))
    parts = [(0.0, length)] if gap is None else [(0.0, gap - 3), (gap + 3, length)]
    for s0, s1 in parts:
        t0, t1 = s0 / length, s1 / length
        mx, mz = x1 + (x2 - x1) * (t0 + t1) / 2, z1 + (z2 - z1) * (t0 + t1) / 2
        k.solid(mx, mz, s1 - s0, 1.5, 1.4, hedge, facing=facing, base="Hedgerow")
fields = "tex_nature/grass_tall_green_a.jpg"
for x0, z0 in ((-170, -100), (-130, -100), (-170, -150), (100, -100), (140, -100), (100, -150), (140, -150)):
    k.area(x0 + 18, z0 - 22, 34, 42, fields, 0.2, (0.8, 0.85, 0.65))
    hedgerow((x0, z0), (x0 + 36, z0), gap=18)
    hedgerow((x0, z0), (x0, z0 - 46), gap=23)
    for t in range(3):
        k.tree(x0 + 4 + t * 14, z0 - 1.5, 1.0 + rng.uniform(0, 0.3), t)
hedgerow((-170, -196), (-94, -196))
hedgerow((100, -196), (176, -196))
# Arbres isolés et broussailles derrière les dunes.
for x, z in ((-60, -40), (-30, -60), (30, -50), (80, -60), (120, -50), (160, -60), (-140, -70), (-170, -60)):
    k.tree(x + rng.uniform(-2, 2), z, 0.9, int(x))
for x, z in ((-40, -30), (120, -10), (-160, -30), (70, -40)):
    k.bush(x, z)
k.apply()
t = open(path).read()
t = re.sub(r'(\[sub_resource type="StandardMaterial3D" id="ground_mat"\]\n)(?:[^\[\n][^\n]*\n)*',
           lambda m: m.group(1) + 'albedo_color = Color(0.62, 0.64, 0.5, 1)\nroughness = 1.0\nuv1_scale = Vector3(0.12, 0.12, 0.12)\nuv1_triplanar = true\nuv1_world_triplanar = true\ntexture_filter = 5\nmetadata/albedo_source = "tex_nature/grass_mowed_dry_a.jpg"\n', t, count=1)
open(path, "w").write(t)
