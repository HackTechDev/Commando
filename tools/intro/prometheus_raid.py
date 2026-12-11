"""Cinématique de « Pont du Prometheus » : `python3 tools/intro/prometheus_raid.py`
(relançable). L'arrivée est jouée en jeu (le Prometheus arrive de l'ouest,
pivote en stationnaire, se pose et descend sa plateforme, l'équipe et le
Sabre à bord) : une `ShipCinematic` la filme, sans rien mettre en scène.
Repère du nœud : le point de pose du vaisseau, sans rotation.
Chronologie mesurée : visible à 2,5 s, stationnaire de 18 à 35 s, posé
vers 51 s, plateforme en bas vers 58 s."""
import math
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from intro_kit import ROOT, SCRIPTS, _uid

TARGET = os.path.join(ROOT, "scenes/levels/prometheus_raid/prometheus_raid.tscn")
PLACE = (-120, 0, 120)
SCRIPTS = dict(SCRIPTS, ship_cine="res://scripts/levels/ship_cinematic.gd")


def look(x, y, z, tx, ty, tz):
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


def shot(name, transform, end=None, **props):
    out = f'[node name="{name}" type="Camera3D" parent="ShipCinematic/Shots"]\ntransform = {transform}\n'
    if "fov" in props:
        out += f'fov = {props.pop("fov")}\n'
    out += 'far = 4000.0\nscript = ExtResource("cine_shot")\n'
    out += "".join(f"{k} = {v}\n" for k, v in props.items()) + "\n"
    if end:
        out += (f'[node name="End" type="Marker3D" parent="ShipCinematic/Shots/{name}"]\n'
                f'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {end[0]}, {end[1]}, {end[2]})\n\n')
    return out


LINES = [
    (6.0, 9.0, "Prometheus : « Plateau en vue. Feux de navigation éteints, on se pose au sud-ouest du dépôt. »", True),
    (10.0, 13.5, "Prometheus : « Deux cent cinquante mètres jusqu'aux hangars. Ils ne nous entendront pas d'ici. »", True),
    (19.0, 23.0, "Alpha : « Sabre arrimé, équipe prête sur la plateforme. »", False),
    (31.0, 34.5, "Prometheus : « Cap au nord, je descends. Contact au sol dans vingt secondes. »", True),
    (52.0, 56.0, "Alpha : « Le groupe électrogène d'abord. Sans lumière, le dépôt est à nous. »", False),
]

block = f'''[node name="ShipCinematic" type="Node3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {PLACE[0]}, {PLACE[1]}, {PLACE[2]})
script = ExtResource("ship_cine")
ship = NodePath("../NavigationRegion3D/Prometheus")
subtitles = Array[ExtResource("cine_line")]([{", ".join(f'SubResource("cine_line_{i + 1}")' for i in range(len(LINES)))}])

[node name="Shots" type="Node3D" parent="ShipCinematic"]

''' + \
    shot("Horizon", look(-60, 2, 40, -200, 40, 0), end=(4, 0.5, -3), fov=38, start=0, aim=1, end_fov=50,
         smooth_move="false", cut_to_black="false") + \
    shot("Survol", look(-25, 1.5, -30, -60, 20, 0), end=(3, 0, 2), fov=55, start=9.5, aim=1) + \
    shot("Ventre", look(30, 1.4, 34, 0, 20, 0), end=(-6, 0.2, 2), fov=60, start=17.5, aim=1, aim_offset="Vector3(0, -4, 0)") + \
    shot("Pivot", look(95, 4, -70, 0, 20, 0), end=(-8, 2, 6), fov=40, start=29.5, aim=1) + \
    shot("Pose", look(-40, 1.2, 50, 0, 6, 0), end=(4, 0, -3), fov=50, start=38.5, aim=1, aim_offset="Vector3(0, 2, 0)") + \
    shot("Pose2", look(60, 7, -95, 0, 5, 0), end=(-12, 5, 8), fov=42, start=50.5, aim=1, aim_offset="Vector3(0, 3, 0)")

text = open(TARGET, encoding="utf-8").read()
# Ancienne version.
m = re.search(r'\[node name="ShipCinematic"[^\n]*\n', text)
if m:
    end = text.index('[node name="HUD"')
    text = text[:m.start()] + text[end:]
text = re.sub(r'\[sub_resource type="Resource" id="cine_line_\d+"\]\n(?:[^\[\n][^\n]*\n)*\n?', "", text)
for ident in ("cine_shot", "cine_line", "ship_cine"):
    path = SCRIPTS[ident]
    if f'id="{ident}"' not in text:
        uid = _uid(path)
        uid_text = ' uid="%s"' % uid if uid else ""
        last = list(re.finditer(r"^\[ext_resource [^\n]*\n", text, re.M))[-1]
        text = text[:last.end()] + f'[ext_resource type="Script"{uid_text} path="{path}" id="{ident}"]\n' + text[last.end():]
subs = "".join(f'[sub_resource type="Resource" id="cine_line_{i + 1}"]\nscript = ExtResource("cine_line")\nstart = {a}\nend = {b}\ntext = "{t}"\n'
               + ("radio = true\n" if radio else "") + "\n" for i, (a, b, t, radio) in enumerate(LINES))
first = text.index("\n[node ") + 1
text = text[:first] + subs + text[first:]
hud = text.index('[node name="HUD"')
text = text[:hud] + block + text[hud:]
text = re.sub(r"\[gd_scene load_steps=\d+ ", "[gd_scene ", text)
open(TARGET, "w", encoding="utf-8").write(text)
print("prometheus_raid.tscn : cinématique de l'arrivée du Prometheus")
