"""Décor de « La Tour » : `python3 tools/decor/tower.py` (relançable)."""
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from decor_kit import DecorKit, ROOT

SCENE = "res://scenes/levels/tower/tower.tscn"
path = os.path.join(ROOT, "scenes/levels/tower/tower.tscn")
# Bandes de stationnement d'origine (remplacées par l'avenue) ; buisson
# déplacé hors de la chaussée.
s = open(path).read()
s = re.sub(r'\n\[node name="Lane\d+" type="MeshInstance3D" parent="Decor"[^\n]*\]\n(?:[^\[\n][^\n]*\n)*', "\n", s)
s = re.sub(r'(\[node name="Bush3"[^\n]*\]\ntransform = Transform3D\(1, 0, 0, 0, 1, 0, 0, 0, 1, )-4, 0, 26\)', r'\g<1>-4, 0, 20.5)', s)
open(path, "w").write(s)

k = DecorKit(SCENE)
k.ground = (170, 170)
# Cour pavée de l'enceinte.
k.area(0, -11, 41, 43, "tex_ctp1/tiles_g_2.jpg", 0.35, (0.9, 0.9, 0.88), y=0.004)
k.camera_bounds = (-60, -64, 60, 70)
# --- Rues : avenue sud (z 30), rue nord (z -50), avenues ouest et est (x ±42).
k.road((-130, 30), (130, 30))
k.road((-130, -50), (130, -50))
k.road((-42, -130), (-42, 130))
k.road((42, -130), (42, 130))
for x in (-42, 42):
    for z in (30, -50):
        k.crosswalk(x, z - 7.5, 0)
        k.crosswalk(x, z + 7.5, 0)
        k.crosswalk(x - 7.5, z, 90)
        k.crosswalk(x + 7.5, z, 90)
k.crosswalk(-4, 30, 90)
k.traffic([(-42, 30), (-42, -50), (42, -50), (42, 30)], 5, cruise=7.5)
k.traffic([(42, 30), (42, -50), (-42, -50), (-42, 30)], 3, cruise=8.0)
# Lampadaires, au bord des trottoirs.
# Caméras de la cinématique d'ouverture, au sud : rien devant elles.
CAMERAS = [(-10, 34.5, 6), (-8.5, 41.5, 4), (20, 71, 6), (18, 69, 6)]
for z in (24.6, 35.4):
    k.lamp_row((-76, z), (76, z), 16, CAMERAS)
for z in (-55.4, -44.6):
    k.lamp_row((-76, z), (76, z), 16)
for x in (-47.4, -36.6, 36.6, 47.4):
    k.lamp_row((x, -36), (x, 18), 18)
# --- Ouest de l'avenue : immeuble, boutiques, café.
k.tower(-58, -30, 3, (14, 10), doors=[(1, 0)], windows=[(1, -3), (1, 3), (0, -4), (0, 3), (2, 0), (3, -3), (3, 3)], texture="tex_ctp1/bricks_r_2.jpg", wall=(0.8, 0.7, 0.62))
k.building(-56, -12, (10, 9), 3.6, doors=[(1, 0)], windows=[(1, -3), (1, 3), (0, 2), (2, -2)], texture="tex_ctp1/stucco_o_1.jpg", wall=(0.85, 0.8, 0.7))
k.building(-56, 4, (10, 9), 3.4, doors=[(1, 1)], windows=[(1, -2.5), (0, 0), (2, 0)], texture="tex_ctp1/bricks_y_1.jpg", wall=(0.9, 0.85, 0.75))
k.building(-55, 17, (8, 7), 3.0, doors=[(1, 0), (0, 2)], windows=[(1, 2.5), (3, 0)], texture="tex_ctp1/concrete_g_7.jpg")
k.awning(-50.9, -12, 8, 90, (0.7, 0.18, 0.15))
k.sign(-50.85, -12, 5, 90, (0.7, 0.2, 0.15), y=3.7)
k.awning(-50.9, 4, 8, 90, (0.15, 0.4, 0.25))
k.sign(-50.85, 4, 4, 90, (0.15, 0.45, 0.3), y=3.5)
for z in (0, 4.5, 9):
    k.bench(-49.4, z, 90)
k.planter(-49.8, -1.6, 1.2, 2.6)
k.planter(-49.8, 10.5, 1.2, 2.6)
# --- Est de l'avenue : immeuble, pharmacie, épicerie, garage.
k.tower(58, -30, 3, (14, 10), doors=[(3, 0)], windows=[(3, -3), (3, 3), (0, -4), (0, 3), (2, 0), (1, -3), (1, 3)], texture="tex_ctp1/concrete_g_9.jpg", wall=(0.72, 0.72, 0.7))
k.building(56, -12, (10, 9), 3.4, doors=[(3, 0)], windows=[(3, -3), (3, 3), (0, 0)], texture="tex_ctp1/bricks_w_1.jpg", wall=(0.9, 0.9, 0.88))
k.building(56, 4, (10, 9), 3.4, doors=[(3, -1)], windows=[(3, 2.5), (2, 0)], texture="tex_ctp1/stucco_o_1.jpg", wall=(0.75, 0.82, 0.85))
k.building(57, 18, (12, 8), 4.2, doors=[(3, 0)], windows=[(0, -3), (0, 3)], texture="tex_ctp1/metal_g_1.jpg", wall=(0.7, 0.72, 0.74), roof=(0.4, 0.4, 0.42))
k.awning(50.9, -12, 8, 270, (0.2, 0.5, 0.3))
k.sign(50.85, -12, 4, 270, (0.2, 0.6, 0.35), y=3.6)
k.awning(50.9, 4, 8, 270, (0.6, 0.45, 0.15))
k.sign(50.85, 4, 5, 270, (0.65, 0.5, 0.15), y=3.6)
k.shelter(37.2, -14, 90)
k.kiosk(-37.8, 16, 90)
# --- Nord : bureaux de l'autre côté de la rue.
k.tower(-22, -66, 4, (16, 12), doors=[(0, 0)], windows=[(0, -5), (0, 5), (1, -3), (1, 3), (3, -3), (3, 3)], texture="tex_ctp1/concrete_g_1.jpg")
k.tower(22, -66, 4, (16, 12), doors=[(0, 0)], windows=[(0, -5), (0, 5), (1, -3), (1, 3), (3, -3), (3, 3)], texture="tex_ctp1/concrete_g_10.jpg", wall=(0.7, 0.7, 0.72))
k.building(0, -64, (10, 10), 3.6, doors=[(0, 0)], windows=[(0, -3), (0, 3), (1, 0), (3, 0)], texture="tex_ctp1/marble_m_1.jpg", wall=(0.85, 0.83, 0.8))
for x in (-30, -12, 12, 30):
    k.tree(x, -57.8, 1.0, int(x))
k.shelter(-8, -44.2, 180)
# --- Abords de l'enceinte : parking ouest, conteneurs à l'est, voitures au nord.
k.area(-27.5, -26, 12, 30, "tex_ctp1/asphalt_b_1.jpg", 0.2, (0.5, 0.5, 0.52))
k.parking_lines(-29.5, -26, 9, 90, 2.9, 5.5)
for i, z in enumerate((-36.2, -33.3, -24.6, -18.8, -16)):
    k.parked_car(-29.5, z, 90 if i % 2 else 270, 300 + i * 17)
k.dumpster(28, -30, 90)
k.dumpster(28, -26.5, 90)
k.crate(31, -38)
k.crate(32.2, -38)
k.crate(31.6, -38, 1.2, True)
k.parked_car(31, -2, 0, 411)
k.parked_car(31, 4, 180, 457)
for i, x in enumerate((-14, -8, 8, 14)):
    k.parked_car(x, -40.5, 0 if i % 2 else 180, 520 + i * 13)
k.planter(0, -40.5, 3.0, 1.2)
k.bin(-21.5, 21)
k.bin(21.5, 21)
k.hydrant(-36.2, -20)
k.hydrant(36.2, 12)
# --- Sud : parc où se pose l'appareil, station-service, parking.
k.area(-2, 58, 66, 40, "tex_nature/grass_mowed_green_a.jpg", 0.2)
k.area(-2, 39.5, 66, 2.2, "tex_ctp1/tiles_g_1.jpg", 0.4, (0.85, 0.85, 0.82))
k.area(-34, 58, 2.2, 38, "tex_ctp1/pebbles_m_1.jpg", 0.4)
k.area(30, 58, 2.2, 38, "tex_ctp1/pebbles_m_1.jpg", 0.4)
k.area(-2, 76.5, 66, 2.2, "tex_ctp1/pebbles_m_1.jpg", 0.4)
for z in (44, 52, 60, 68, 74):
    k.tree(-31, z, 1.1, z)
    if z < 60:
        k.tree(27, z + 3, 1.0, z + 1)
for x in (-24, -14, -4, 6):
    k.tree(x, 74, 1.2, x)
for x, z, f in ((-36.5, 48, 90), (-36.5, 64, 90), (32.5, 52, 270), (32.5, 68, 270)):
    k.bench(x, z, f)
k.bin(-36.5, 56)
k.bin(32.5, 60)
k.bush(-27, 49)
k.bush(23, 66)
k.bush(-20, 71, 3.4, 2.4)
# Station-service au sud-ouest.
k.area(-62, 56, 26, 30, "tex_ctp1/concrete_g_5.jpg", 0.25)
k.building(-66, 64, (10, 8), 3.2, doors=[(1, 0)], windows=[(1, 3), (0, -2)], texture="tex_ctp1/bricks_w_1.jpg", wall=(0.92, 0.92, 0.9))
k.box(-58, 48, 12, 0.6, 8, k.color_mat("canopy", (0.85, 0.85, 0.82)), y=4.6, base="Canopy")
k.box(-58, 48, 12.1, 0.3, 8.1, k.color_mat("canopy_red", (0.7, 0.15, 0.12), emission=(0.3, 0.05, 0.03)), y=4.6, base="Canopy")
for x in (-63, -53):
    for z in (45, 51):
        k.box(x, z, 0.35, 4.6, 0.35, k.color_mat("canopy", (0.85, 0.85, 0.82)), base="Pillar")
for x in (-61, -55):
    k.solid(x, 48, 0.8, 1.6, 1.4, k.color_mat("pump", (0.75, 0.2, 0.15), metallic=0.2), base="Pump")
k.parked_car(-55, 44, 0, 777)
# Parking au sud-est (bas : sous le couloir d'approche).
k.area(62, 54, 26, 28, "tex_ctp1/asphalt_b_1.jpg", 0.2, (0.5, 0.5, 0.52))
k.parking_lines(62, 47, 8, 0, 2.9, 5.5)
k.parking_lines(62, 61, 8, 0, 2.9, 5.5)
for i, x in enumerate((52.9, 55.8, 61.6, 67.4, 70.3)):
    k.parked_car(x, 47, 0 if i % 2 else 180, 900 + i * 7)
for i, x in enumerate((55.8, 58.7, 64.5, 70.3)):
    k.parked_car(x, 61, 180 if i % 2 else 0, 960 + i * 7)
k.bollards((49, 41), (75, 41), 2.0)
# --- Passants : trottoirs des avenues.
k.passersby([(-76, 35.6), (76, 35.6)], 5)
k.passersby([(-76, 24.4), (-47.6, 24.4), (-47.6, -44.4), (-76, -44.4)], 3, dress="suit")
k.passersby([(47.6, -44.4), (47.6, 24.4), (76, 24.4)], 3)
k.passersby([(-30, -55.6), (30, -55.6)], 3, dress="suit")
# --- Toile de fond : immeubles hauts hors de portée (pas vers l'est, où
# arrive l'appareil).
import random
rng = random.Random(7)
textures = ["tex_ctp1/concrete_g_4.jpg", "tex_ctp1/concrete_g_8.jpg", "tex_ctp1/bricks_r_2.jpg", "tex_ctp1/concrete_g_10.jpg", "tex_ctp1/bricks_g_2.jpg", "tex_ctp1/concrete_s_1.jpg"]
glasses = [(0.16, 0.2, 0.26), (0.12, 0.16, 0.2), (0.22, 0.26, 0.3)]
def backdrop(x, z, sx, sz, h):
    if any(abs(z - r) < sz / 2 + 9 for r in (30, -50)) or any(abs(x - r) < sx / 2 + 9 for r in (-42, 42)):
        return
    k.highrise(x, z, sx, sz, h, rng.choice(textures), glass=rng.choice(glasses), solid=False)
for x in range(-120, 130, 24):
    backdrop(x, -96 - rng.randint(0, 10), rng.randint(14, 20), rng.randint(12, 18), rng.choice((18, 24, 30, 36, 44)))
for z in range(-72, 100, 22):
    backdrop(-96 - rng.randint(0, 8), z, rng.randint(12, 18), rng.randint(14, 18), rng.choice((15, 21, 27, 33)))
for z in range(-72, 30, 22):
    backdrop(96 + rng.randint(0, 8), z, rng.randint(12, 18), rng.randint(14, 18), rng.choice((15, 21, 27, 33)))
for x in range(-60, 60, 24):
    backdrop(x, 100 + rng.randint(0, 8), rng.randint(14, 20), rng.randint(12, 16), rng.choice((12, 18, 24)))
# Sud-est, sous l'approche : bâtiments bas.
for x, z in ((92, 50), (92, 72), (114, 50), (114, 72)):
    k.highrise(x, z, 14, 14, 6.8, "tex_ctp1/bricks_r_3.jpg", solid=False)
k.apply()
# Sol : béton texturé (aussi sous le sol extérieur, même matériau).
t = open(path).read()
t = re.sub(r'(\[sub_resource type="StandardMaterial3D" id="ground_mat"\]\n)albedo_color = [^\n]*\n(?:(?:uv1|texture_filter|metadata)[^\n]*\n)*',
           lambda m: m.group(1) + 'albedo_color = Color(0.5, 0.5, 0.49, 1)\nuv1_scale = Vector3(0.12, 0.12, 0.12)\nuv1_triplanar = true\nuv1_world_triplanar = true\ntexture_filter = 5\nmetadata/albedo_source = "tex_ctp1/concrete_g_1.jpg"\n', t, count=1)
open(path, "w").write(t)
