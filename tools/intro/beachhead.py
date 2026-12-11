"""Cinématique de « Tête de pont » : `python3 tools/intro/beachhead.py` (relançable).

L'équipe part du pont de l'aéroglisseur : pas de pose possible (véhicules,
plateforme du DAP). L'Osprey arrive de la mer par l'arrière, passe
au-dessus de l'aéroglisseur, se met en stationnaire au-dessus de la proue
(au-dessus du Mrap) ; la corde tombe sur le pont, l'équipe descend et court
à ses places, l'appareil repart vers la côte. Repère du nœud : le pont, à
l'aplomb du stationnaire, sans rotation (nez de l'appareil vers le nord, -Z)."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from intro_kit import install

TARGET = "res://scenes/levels/beachhead/beachhead.tscn"
## Le nœud : pont de l'aéroglisseur (y 7,6), à l'aplomb du Mrap.
PLACE = (0, 7.6, 128)
HOVER = 10.5


def tf(x, y, z, yaw=0.0):
    """Transform3D tscn : position, cap (degrés, autour de Y ; 0 : nez vers -Z)."""
    c, s = round(math.cos(math.radians(yaw)), 4), round(math.sin(math.radians(yaw)), 4)
    return f"Transform3D({c}, 0, {s}, 0, 1, 0, {-s}, 0, {c}, {x}, {y}, {z})"


def look(x, y, z, tx, ty, tz):
    """Transform3D d'une caméra en (x, y, z) qui regarde (tx, ty, tz)."""
    f = [tx - x, ty - y, tz - z]
    n = math.sqrt(sum(v * v for v in f))
    back = [-v / n for v in f]
    right = [back[2], 0.0, -back[0]]
    rn = math.sqrt(right[0] ** 2 + right[2] ** 2)
    right = [v / rn for v in right]
    up = [back[1] * right[2] - back[2] * right[1], back[2] * right[0] - back[0] * right[2], back[0] * right[1] - back[1] * right[0]]
    r = lambda v: round(v, 4)
    return (f"Transform3D({r(right[0])}, {r(up[0])}, {r(back[0])}, {r(right[1])}, {r(up[1])}, {r(back[1])}, "
            f"{r(right[2])}, {r(up[2])}, {r(back[2])}, {x}, {y}, {z})")


def keys(group, points):
    out = f'[node name="{group}" type="Node3D" parent="IntroCinematic"]\n\n'
    for i, (t, x, y, z, yaw) in enumerate(points):
        out += (f'[node name="Key{i + 1}" type="Marker3D" parent="IntroCinematic/{group}"]\n'
                f'transform = {tf(x, y, z, yaw)}\nscript = ExtResource("cine_key")\ntime = {t}\n\n')
    return out


def shot(name, transform, end=None, **props):
    out = f'[node name="{name}" type="Camera3D" parent="IntroCinematic/Shots"]\ntransform = {transform}\n'
    if "fov" in props:
        out += f'fov = {props.pop("fov")}\n'
    out += 'far = 2000.0\nscript = ExtResource("cine_shot")\n'
    out += "".join(f"{k} = {v}\n" for k, v in props.items()) + "\n"
    if end:
        out += f'[node name="End" type="Marker3D" parent="IntroCinematic/Shots/{name}"]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {end[0]}, {end[1]}, {end[2]})\n\n'
    return out


block = f'''[node name="IntroCinematic" type="Node3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {PLACE[0]}, {PLACE[1]}, {PLACE[2]})
script = ExtResource("intro")
aircraft_lights = true
gear_up = true
ending = 2
duration = 27.0
fade_out = 26.0
stand_up = 9.4
ramp_open = 10.8
ramp_close = 21.0
run_start = 14.4
run_stagger = 1.1
rope_drop = 13.8
rope_floor = 0.0
vertical_climb = 1.5
conversion_time = 4.0
subtitles = Array[ExtResource("cine_line")]([])

[node name="Camera" type="Camera3D" parent="IntroCinematic"]
top_level = true
near = 0.05
far = 4000.0

''' + keys("Approach", [
    (0, 26, 34, 300, 0), (4, 12, 26, 170, 0), (8, 3, 19, 50, 0),
    (11, 0, 12.5, 8, 0), (13, 0, HOVER, 0, 0), (60, 0, HOVER, 0, 0),
]) + keys("Departure", [
    (21.4, 0, HOVER, 0, 0), (23, 0, 15, -6, 0), (25, -10, 22, -45, 10), (28, -30, 32, -130, 15),
]) + '[node name="Shots" type="Node3D" parent="IntroCinematic"]\n\n' + \
    shot("Mer", look(34, 4, 12, 20, 20, 200), end=(3, 1, -4), fov=42, start=0, aim=1, end_fov=55,
         smooth_move="false", cut_to_black="false") + \
    shot("Soute", "Transform3D(0.9984, -0.0056, 0.0568, 0, 0.9952, 0.0974, -0.0571, -0.0973, 0.9936, 0.25, 2.45, 2.95)",
         fov=68, start=5.4, frame=1, shake=0.012) + \
    shot("Pont", look(-9, 1.7, -11, 0, 12, 10), end=(2, 0, 1), fov=55, start=9.2, aim=1, aim_offset="Vector3(0, 1, 0)") + \
    shot("Corde", look(-10, 2.5, -10, 0, 6, 9), end=(1, 0, 1.5), fov=62, start=13.4, aim=3, aim_offset="Vector3(0, 6.5, 9)",
         aim_end=2, aim_end_offset="Vector3(0, 0.8, 0)", aim_blend="Vector2(0.5, 1)") + \
    shot("Proue", look(5, 4, -16, 0, 6, 10), fov=52, start=19.4, aim=1, aim_offset="Vector3(0, 1, 0)", aim_end=2,
         aim_end_offset="Vector3(0, 1, 0)", aim_blend="Vector2(0.75, 1)") + \
    shot("Plage", look(-4, 2.2, -13, 0, 8, -120), end=(-1, 1, -1), fov=50, start=23.4, aim=1, aim_end=3,
         aim_end_offset="Vector3(-20, 8, -170)", aim_blend="Vector2(0.4, 1)", cut_to_black="false")

install(TARGET, block, [
    (5.6, 8.2, "Pilote : « Aéroglisseur en vue. Je passe au-dessus et je me mets en stationnaire sur la proue. »"),
    (9.4, 12.6, "Pilote : « Pas question de me poser, le pont est plein. Corde à l'arrière, préparez-vous. »"),
    (14.0, 16.2, "Alpha : « Corde ! Un par un ! »"),
    (21.6, 25.2, "Alpha : « Plage ouest, entre les dunes. Le dépôt de carburant est derrière le bocage. »"),
])
print(TARGET, ": cinématique de l'aéroglisseur")
