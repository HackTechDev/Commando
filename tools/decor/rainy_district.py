"""Décor du « Quartier sous la pluie » : `python3 tools/decor/rainy_district.py`
(relançable)."""
import os
import random
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from decor_kit import DecorKit, ROOT

SCENE = "res://scenes/levels/rainy_district/rainy_district.tscn"
path = os.path.join(ROOT, "scenes/levels/rainy_district/rainy_district.tscn")
# Rues et passages piétons d'origine : remplacés par ceux du kit.
s = open(path).read()
s = re.sub(r'\n\[node name="(?:Track|Zebra)\d+" type="MeshInstance3D" parent="Decor"\]\n(?:[^\[\n][^\n]*\n)*', "\n", s)
open(path, "w").write(s)

k = DecorKit(SCENE)
k.ground = (190, 200)
# Caméras de la cinématique (sud) et zone d'extraction (nord-est) : dégagées.
CAMERAS = [(24, 88, 13), (22, 86, 13), (-4.5, 58.5, 4), (-6, 51.5, 4)]
EXTRACTION = (45, -51, 13)
# --- Rues : avenues nord-sud (x ±30), rues est-ouest (z 0 et -36).
for x in (-30, 30):
    k.road((x, -135), (x, 135), 9, sidewalk=2.5)
for z in (0, -36):
    k.road((-135, z), (135, z), 9, sidewalk=2.5)
k.road((-135, 72), (-30, 72), 8, sidewalk=2.5)
for x in (-30, 30):
    for z in (0, -36):
        k.crosswalk(x, z - 8, 0, 9)
        k.crosswalk(x, z + 8, 0, 9)
        k.crosswalk(x - 8, z, 90, 9)
        k.crosswalk(x + 8, z, 90, 9)
k.crosswalk(0, 0, 90, 9)
k.crosswalk(0, -36, 90, 9)
# --- Rues prolongées : lampadaires hors du cœur du quartier.
for x in (-35.4, 35.4):
    k.lamp_row((x, 60), (x, 92), 16, CAMERAS)
    k.lamp_row((x, -84), (x, -60), 12)
for z in (-5.4, 5.4):
    k.lamp_row((-90, z), (-58, z), 16)
    k.lamp_row((58, z), (90, z), 16)
# --- Arbres d'alignement et mobilier, au bord extérieur des trottoirs.
for z in (-58, -48, -24, -12, 14, 26):
    for x in (-37.6, 37.6):
        if abs(z - EXTRACTION[1]) > 14 or x < 0:
            k.tree(x, z, 0.9, int(z))
for x in (-52, -44, -16, -8, 8, 16, 44, 52):
    k.tree(x, 7.6, 0.85, x)
    k.tree(x, -43.6, 0.85, x + 1)
for x, z, f in ((-20, 7.4, 180), (20, -28.4, 0), (-48, -43.4, 180)):
    k.shelter(x, z, f)
for x, z in ((-26, 9), (26, -9), (-26, -27), (26, 27), (-34, 40), (34, 40), (-6, -45), (8, 9)):
    k.bin(x, z)
for x, z in ((-25.4, -14), (25.4, 14), (-34.6, 30), (34.6, -24), (-25.4, -50)):
    k.hydrant(x, z)
# Placette entre la résidence et les bureaux.
k.area(1.5, 20, 9, 22, "tex_ctp1/tiles_g_3.jpg", 0.35, (0.7, 0.7, 0.7))
k.planter(1.5, 13.5, 3.0, 1.2)
k.planter(1.5, 27, 3.0, 1.2)
k.bench(-1, 20, 90)
k.bench(4, 20, 270)
k.tree(1.5, 20, 1.0, 3)
# Place au sud (départ de l'équipe), aire de pose libre au-delà de z 62.
k.area(0, 50, 46, 22, "tex_ctp1/tiles_g_2.jpg", 0.3, (0.65, 0.65, 0.66))
for x in (-16, -8, 8, 16):
    k.planter(x, 40.5, 3.0, 1.1)
for x, z in ((-19, 45), (19, 45), (-19, 57), (19, 57)):
    k.tree(x, z, 1.0, x + z)
for x, z, f in ((-14, 47, 90), (-14, 55, 90), (14, 47, 270), (14, 55, 270)):
    k.bench(x, z, f)
k.solid(9, 49, 2.4, 1.2, 2.4, k.tex_mat("tex_ctp1/marble_m_1.jpg", 0.5), base="Plinth")
k.solid(9, 49, 1.0, 2.6, 1.0, k.color_mat("bronze", (0.35, 0.28, 0.18), metallic=0.6, rough=0.4), y=1.2, base="Statue")
k.bin(-21, 51)
k.bin(21, 51)
# Ruelles : bennes, caisses.
k.dumpster(23, -28, 90)
k.dumpster(23, -11, 90)
k.crate(-27, -28)
k.crate(-27, -26.6, dirty=True)
k.crate(-27, -27.3, 1.2)
k.dumpster(-58, 34, 0)
k.dumpster(58, 12, 0)
# --- Sud-ouest : parking derrière le mur.
k.area(-51, 53, 22, 20, "tex_ctp1/asphalt_b_1.jpg", 0.2, (0.45, 0.45, 0.47))
k.parking_lines(-51, 46.5, 7, 0, 2.9, 5.5)
k.parking_lines(-51, 59.5, 7, 0, 2.9, 5.5)
for i, x in enumerate((-59.7, -56.8, -51, -45.2, -42.3)):
    k.parked_car(x, 46.5, 0 if i % 2 else 180, 1200 + i * 11)
for i, x in enumerate((-56.8, -53.9, -48.1, -42.3)):
    k.parked_car(x, 59.5, 180 if i % 2 else 0, 1260 + i * 11)
k.bollards((-62, 42.5), (-40, 42.5), 2.0)
# --- Sud-est : petits commerces bas (sous le couloir d'approche).
k.building(51, 47, (14, 8), 3.4, doors=[(3, 0)], windows=[(3, -4), (3, 4), (0, -3), (0, 3)], texture="tex_ctp1/bricks_r_4.jpg", wall=(0.75, 0.65, 0.6))
k.awning(43.9, 45, 6, 270, (0.15, 0.35, 0.5))
k.sign(43.85, 47, 6, 270, (0.85, 0.25, 0.2), y=3.7)
k.building(52, 60, (12, 8), 3.2, doors=[(3, 1)], windows=[(3, -3), (2, 0)], texture="tex_ctp1/stucco_o_1.jpg", wall=(0.7, 0.72, 0.68))
k.sign(45.85, 60, 4, 270, (0.2, 0.65, 0.4), y=3.4)
k.parked_car(41, 55, 0, 1301)
k.kiosk(40.5, 64, 270, (0.3, 0.25, 0.4))
# --- Nord : ateliers bas autour de l'aire d'extraction, boutiques.
k.building(-28 - 30, -54, (10, 10), 3.4, doors=[(1, 0)], windows=[(1, 3), (0, 0)], texture="tex_ctp1/bricks_g_3.jpg")
k.sign(-52.85, -54, 4, 90, (0.7, 0.55, 0.15), y=3.6)
k.awning(-46, -47.9, 8, 180, (0.55, 0.15, 0.15))
k.awning(-12, -47.9, 10, 180, (0.15, 0.45, 0.3))
for i, x in enumerate((-22, -19)):
    k.parked_car(x, -59, 90, 1350 + i)
k.planter(0, -58, 4, 1.2)
# --- Quartiers voisins : immeubles où l'on entre à portée, fond au-delà.
k.tower(-76, -18, 4, (16, 14), doors=[(1, 0)], windows=[(1, -4), (1, 4), (0, 0), (2, 0)], texture="tex_ctp1/bricks_r_5.jpg", wall=(0.7, 0.6, 0.55))
k.tower(-76, 20, 3, (16, 14), doors=[(1, 0)], windows=[(1, -4), (1, 4), (0, 0), (2, 0)], texture="tex_ctp1/concrete_g_6.jpg")
k.tower(76, -18, 4, (16, 14), doors=[(3, 0)], windows=[(3, -4), (3, 4), (0, 0), (2, 0)], texture="tex_ctp1/concrete_g_7.jpg")
k.tower(76, 22, 3, (16, 12), doors=[(3, 0)], windows=[(3, -4), (3, 4), (0, 0), (2, 0)], texture="tex_ctp1/bricks_g_2.jpg")
k.building(-74, -54, (14, 10), 3.6, doors=[(1, 0)], windows=[(1, -4), (1, 4)], texture="tex_ctp1/bricks_y_1.jpg", wall=(0.8, 0.75, 0.65))
k.building(-74, 50, (14, 10), 3.6, doors=[(1, 0)], windows=[(1, -4), (1, 4)], texture="tex_ctp1/bricks_w_1.jpg")
k.building(74, -54, (14, 10), 3.4, doors=[(3, 0)], windows=[(3, -4), (3, 4)], texture="tex_ctp1/metal_g_2.jpg", wall=(0.6, 0.62, 0.64))
# Passants des rues voisines.
k.passersby([(-90, -5.6), (-36, -5.6)], 3)
k.passersby([(36, 5.6), (90, 5.6)], 3)
k.passersby([(-36, 62), (-36, 92)], 2)
k.traffic([(-30, 72), (-30, -36), (-130, -36), (-130, 72)], 3, lane=2.0, cruise=7.0)
# Toile de fond : immeubles hauts au-delà de la portée, dans le brouillard.
rng = random.Random(11)
textures = ["tex_ctp1/concrete_g_4.jpg", "tex_ctp1/concrete_g_8.jpg", "tex_ctp1/bricks_r_2.jpg", "tex_ctp1/concrete_g_10.jpg", "tex_ctp1/bricks_g_2.jpg", "tex_ctp1/concrete_s_1.jpg"]

def backdrop(x, z, sx, sz, h):
    if any(abs(z - r) < sz / 2 + 9 for r in (0, -36)) or any(abs(x - r) < sx / 2 + 9 for r in (-30, 30)):
        return
    if x > 20 and 55 < z < 100:
        return  # couloir d'approche de l'appareil
    k.highrise(x, z, sx, sz, h, rng.choice(textures), glass=(0.25, 0.24, 0.18), solid=False)

for x in range(-130, 140, 22):
    backdrop(x, -95 - rng.randint(0, 10), rng.randint(14, 20), rng.randint(12, 18), rng.choice((20, 26, 32, 40)))
for z in range(-75, 110, 20):
    backdrop(-110 - rng.randint(0, 10), z, rng.randint(12, 18), rng.randint(14, 18), rng.choice((18, 24, 30)))
    backdrop(110 + rng.randint(0, 10), z, rng.randint(12, 18), rng.randint(14, 18), rng.choice((18, 24, 30)))
for x in range(-100, 20, 24):
    backdrop(x, 110 + rng.randint(0, 8), rng.randint(14, 20), rng.randint(12, 16), rng.choice((16, 22, 28)))
for x, z in ((70, 70), (92, 70), (70, 92)):
    k.highrise(x, z, 14, 14, 6.4, "tex_ctp1/bricks_r_3.jpg", solid=False)
k.apply()
# Sol : asphalte mouillé (aussi sous le sol extérieur).
t = open(path).read()
t = re.sub(r'(\[sub_resource type="StandardMaterial3D" id="ground_mat"\]\n)albedo_color = [^\n]*\n(?:(?:uv1|texture_filter|metadata)[^\n]*\n)*',
           lambda m: m.group(1) + 'albedo_color = Color(0.42, 0.42, 0.43, 1)\nuv1_scale = Vector3(0.12, 0.12, 0.12)\nuv1_triplanar = true\nuv1_world_triplanar = true\ntexture_filter = 5\nmetadata/albedo_source = "tex_ctp1/concrete_g_1.jpg"\n', t, count=1)
open(path, "w").write(t)
