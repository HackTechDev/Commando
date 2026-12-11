"""Scènes des séquences du trailer : `python3 tools/trailer/build_scenes.py`
(relançable) écrit `scenes/trailer/seq_*.tscn` ; puis
`tools/trailer/render.sh <séquence>` et `tools/trailer/assemble.sh`.

Une séquence : une carte, des réglages de ses nœuds, des nœuds retirés, une
cinématique (celle de la carte, ou une `ShipCinematic` ajoutée qui filme le
jeu), un début et une durée. Voir `TrailerSequence`."""
import math
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")


def look(x, y, z, tx, ty, tz):
    """Transform3D d'une caméra en (x, y, z) qui regarde (tx, ty, tz)."""
    f = [tx - x, ty - y, tz - z]
    n = math.sqrt(sum(v * v for v in f))
    back = [-v / n for v in f]
    right = [back[2], 0.0, -back[0]]
    rn = math.sqrt(right[0] ** 2 + right[2] ** 2) or 1.0
    right = [v / rn for v in right]
    up = [back[1] * right[2] - back[2] * right[1], back[2] * right[0] - back[0] * right[2], back[0] * right[1] - back[1] * right[0]]
    r = lambda v: round(v, 4)
    return (f"Transform3D({r(right[0])}, {r(up[0])}, {r(back[0])}, {r(right[1])}, {r(up[1])}, {r(back[1])}, "
            f"{r(right[2])}, {r(up[2])}, {r(back[2])}, {x}, {y}, {z})")


def value(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str) and not v.startswith(("Vector", "Transform", "Color", "NodePath")):
        return '"%s"' % v
    return str(v)


def shot(parent, name, transform, start, end=None, **props):
    """Plan de caméra (`CinematicShot`) ; `end` : arrivée du travelling (repère du plan)."""
    out = f'[node name="{name}" type="Camera3D" parent="{parent}"]\ntransform = {transform}\n'
    if "fov" in props:
        out += f'fov = {props.pop("fov")}\n'
    out += f'far = 4000.0\nscript = ExtResource("cine_shot")\nstart = {start}\n'
    out += "".join(f"{k} = {value(v)}\n" for k, v in props.items()) + "\n"
    if end:
        out += (f'[node name="End" type="Marker3D" parent="{parent}/{name}"]\n'
                f'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {end[0]}, {end[1]}, {end[2]})\n\n')
    return out


def sequence(name, level, duration, settings=None, remove=(), start_at=0.0, cinematic="IntroCinematic", film=None):
    """Écrit `scenes/trailer/seq_<name>.tscn`. `film` : (place, ship, [plans]) d'une
    `ShipCinematic` ajoutée à la carte (alors `cinematic` = « ShipCinematic »)."""
    node = "Seq" + "".join(part.capitalize() for part in name.split("_"))
    out = '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://scripts/trailer/trailer_sequence.gd" id="seq"]\n'
    if film:
        out += ('[ext_resource type="Script" path="res://scripts/levels/ship_cinematic.gd" id="ship_cine"]\n'
                '[ext_resource type="Script" path="res://scripts/levels/cinematic_shot.gd" id="cine_shot"]\n')
    out += f'\n[node name="{node}" type="Node"]\nscript = ExtResource("seq")\nlevel = "{level}"\nduration = {duration}\n'
    if start_at:
        out += f"start_at = {start_at}\n"
    if cinematic != "IntroCinematic":
        out += f'cinematic = NodePath("{cinematic}")\n'
    if remove:
        out += "remove = Array[NodePath]([%s])\n" % ", ".join(f'NodePath("{p}")' for p in remove)
    if settings:
        out += "settings = {\n" + ",\n".join(
            f'"{path}": {{\n' + ",\n".join(f'"{k}": {value(v)}' for k, v in props.items()) + "\n}"
            for path, props in settings.items()) + "\n}\n"
    out += "\n"
    if film:
        place, ship, shots = film
        out += (f'[node name="ShipCinematic" type="Node3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {place[0]}, {place[1]}, {place[2]})\n'
                f'script = ExtResource("ship_cine")\nship = NodePath("{ship}")\nduration = {duration + 5}\nfade_out = {duration + 4}\n'
                'title_time = Vector2(-2, -1)\nskip_hint = false\n\n'
                '[node name="Shots" type="Node3D" parent="ShipCinematic"]\n\n')
        out += "".join(shot("ShipCinematic/Shots", *s[:3], **s[3]) if len(s) > 3 else shot("ShipCinematic/Shots", *s) for s in shots)
    path = os.path.join(ROOT, "scenes/trailer", f"seq_{name}.tscn")
    open(path, "w", encoding="utf-8").write(out)
    print(os.path.relpath(path, ROOT))


def plan(name, transform, start, end=None, **props):
    return (name, transform, start, dict(props, end=end) if end else props) if not end else (name, transform, start, dict(props, end=end))


# --- Séquence 2 : les airs ----------------------------------------------------------

# 2a. Au-dessus de la ville, au soir : l'Osprey et ses deux DAP d'escorte (générique).
sequence("02a_city", "res://scenes/ui/opening_credits.tscn", 17.0, cinematic="Cinematic",
         settings={"Cinematic": {"skip_hint": False}})

# 2b. Le quadrirotor en stationnaire au-dessus du plateau et du Mantis posé,
# au crépuscule (fin de la cinématique de « Zone Mantis »).
sequence("02b_quad", "res://scenes/levels/mantis_lz/mantis_lz.tscn", 4.0, start_at=12.75,
         settings={"IntroCinematic": {"skip_hint": False, "title_time": "Vector2(-2, -1)"}})

# 2c. Le Mantis M-7 arrive du sud, passe au-dessus de la caméra, se met en
# stationnaire et se pose (renforts avancés : 1 s au lieu de 360).
sequence("02c_mantis", "res://scenes/levels/mantis_lz/mantis_lz.tscn", 22.0,
         remove=["IntroCinematic"], cinematic="ShipCinematic",
         settings={"NavigationRegion3D/Mantis7": {"arrival_time": 1.0}},
         film=((30, 0, -45), "../NavigationRegion3D/Mantis7", [
             ("Approche", look(80, 3, 35, 0, 40, 110), 0, {"end": (-4, 1, 3), "fov": 34, "aim": 1, "end_fov": 42, "smooth_move": False, "cut_to_black": False}),
             ("Passage", look(-90, 4, -10, 0, 20, 30), 7.5, {"end": (6, 2, -4), "fov": 40, "aim": 1}),
             ("Pose", look(62, 2, -72, 0, 6, 0), 13.5, {"end": (-6, 0, 4), "fov": 44, "aim": 1, "aim_offset": "Vector3(0, 5, 0)"}),
         ]))
