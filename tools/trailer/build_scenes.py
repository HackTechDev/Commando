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


def sequence(name, level, duration, settings=None, remove=(), start_at=0.0, cinematic="IntroCinematic", film=None, actions=()):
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
    if actions:
        out += "actions = [%s]\n" % ", ".join(
            "[%s, \"%s\", \"%s\", [%s]]" % (t, path, method, ", ".join(value(a) for a in args)) for t, path, method, args in actions)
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


# --- Séquence 3 : l'infiltration -----------------------------------------------------

# 3a. Nuit sur le port d'« Eaux noires » : le semi-rigide de la patrouille,
# phare allumé, longe le bassin (filmé en jeu, en vision nocturne).
sequence("03a_boat", "res://scenes/levels/harbor/harbor.tscn", 10.0,
         remove=["IntroCinematic"], cinematic="ShipCinematic",
         film=((0, 0, 0), "../Enemies/BoatPatrol", [
             ("Quai", look(-6, 1.0, 9.0, -20, 0, 38), 0, {"end": (3, 0, 0), "fov": 24, "aim": 1, "aim_offset": "Vector3(0, 0.8, 0)", "cut_to_black": False}),
             ("Ras", look(14, 0.7, 31, 0, 0, 38), 5.0, {"end": (-1, 0, 1), "fov": 30, "aim": 1, "aim_offset": "Vector3(0, 0.8, 0)"}),
         ]))

# 3b. « Enlèvement », filmé en jeu comme une cinématique (sans interface) :
# l'équipe s'accroupit et progresse dans les herbes jusqu'à la caisse.
sequence("03b_tactical", "res://scenes/levels/snatch/snatch.tscn", 14.0,
         remove=["IntroCinematic"], cinematic="ShipCinematic",
         actions=[
             (0.0, "Units/Alpha", "toggle_posture", [1]),
             (0.1, "Units/Bravo", "toggle_posture", [1]),
             (0.2, "Units/Charlie", "toggle_posture", [1]),
             (0.4, "Units/Alpha", "move_to", ["Vector3(-22, 0, 24)", False]),
             (0.8, "Units/Bravo", "move_to", ["Vector3(-24, 0, 26)", False]),
             (1.2, "Units/Charlie", "move_to", ["Vector3(-26, 0, 28)", False]),
             (7.0, "Units/Alpha", "move_to", ["Vector3(-19, 0, 17)", False]),
             (7.4, "Units/Bravo", "move_to", ["Vector3(-21, 0, 19)", False]),
             (7.8, "Units/Charlie", "move_to", ["Vector3(-23, 0, 21)", False]),
         ],
         film=((0, 0, 0), "../Units/Alpha", [
             ("Herbes", look(-24, 0.5, 36, -32, 0.8, 34), 0, {"end": (1, 0, -1), "fov": 34, "aim": 1, "aim_offset": "Vector3(0, 0.7, 0)", "cut_to_black": False}),
             ("Caisse", look(-17, 0.5, 21, -21, 0.8, 19), 7.5, {"end": (0.5, 0, 0.5), "fov": 42, "aim": 1, "aim_offset": "Vector3(0, 0.7, 0)"}),
         ]))

# 3c. Descente en corde sur le pont de l'aéroglisseur (« Tête de pont »),
# du stationnaire jusqu'au dernier opérateur à sa place.
sequence("03c_rope", "res://scenes/levels/beachhead/beachhead.tscn", 12.0, start_at=9.2,
         settings={"IntroCinematic": {"skip_hint": False, "title_time": "Vector2(-2, -1)"}})


# --- Séquence 4 : le Prometheus --------------------------------------------------------

# Sa vraie arrivée (« Pont du Prometheus », de nuit, en vision nocturne),
# filmée par des plans propres au trailer : il grossit à l'horizon pendant
# que la caméra resserre, puis, au temps fort du premier morceau (120,3 s,
# à 14,3 s de la séquence), passe au-dessus de la caméra ; il pivote en
# stationnaire jusqu'à la fin du morceau.
sequence("04_prometheus", "res://scenes/levels/prometheus_raid/prometheus_raid.tscn", 32.2,
         remove=["ShipCinematic"], cinematic="ShipCinematic",
         film=((-120, 0, 120), "../NavigationRegion3D/Prometheus", [
             ("Horizon", look(-60, 2, 40, -280, 60, 0), 0, {"end": (5, 0.3, -2), "fov": 40, "aim": 1, "end_fov": 22, "smooth_move": False, "cut_to_black": False}),
             ("Survol", look(-12, 1.5, -12, -30, 30, 0), 14.3, {"end": (2, 0, 2), "fov": 64, "aim": 1, "cut_to_black": False}),
             ("Ventre", look(32, 1.4, 36, 0, 20, 0), 21.5, {"end": (-6, 0.2, 2), "fov": 58, "aim": 1, "aim_offset": "Vector3(0, -4, 0)"}),
             ("Pivot", look(95, 4, -70, 0, 20, 0), 27.0, {"end": (-8, 2, 6), "fov": 40, "aim": 1}),
         ]))


# --- Séquence 5 : le sol -------------------------------------------------------------
# Ouvre le second morceau (outro.ogg), qui repart d'un début calme. Les
# cinématiques ajoutées ont leur nœud à l'origine : plans en coordonnées de
# la carte.

def board(vehicle, start=0.1):
    """Actions : l'équipe monte dans `vehicle` (Alpha au volant)."""
    return [(start, vehicle, "seat", ["@Units/Alpha", 0]),
            (start, vehicle, "seat", ["@Units/Bravo", -1]),
            (start, vehicle, "seat", ["@Units/Charlie", -1])]


# 5a. Au crépuscule, sous la pluie : les voitures du « Quartier sous la pluie ».
sequence("05a_traffic", "res://scenes/levels/rainy_district/rainy_district.tscn", 11.0,
         remove=["IntroCinematic"], cinematic="ShipCinematic",
         film=((0, 0, 0), "../Decor/Car1", [
             ("Trottoir", look(4, 0.9, -5.5, -10, 0.6, 1.7), 0, {"end": (-3, 0.1, 0), "fov": 46, "aim": 1, "aim_offset": "Vector3(0, 0.7, 0)", "cut_to_black": False}),
             ("Avenue", look(14, 1.2, -1.5, 30, 0.6, 1.7), 5.5, {"end": (4, -1, 0), "fov": 40, "aim": 1, "aim_offset": "Vector3(0, 0.7, 0)"}),
         ]))

# 5b. « Enlèvement » : l'équipe saute dans le Sabre, qui fonce sur la piste.
sequence("05b_sabre", "res://scenes/levels/snatch/snatch.tscn", 12.0,
         remove=["IntroCinematic"], cinematic="ShipCinematic",
         actions=board("NavigationRegion3D/Sabre") + [(0.6, "NavigationRegion3D/Sabre", "drive_to", ["Vector3(6, 0, 2)"])],
         film=((0, 0, 0), "../NavigationRegion3D/Sabre", [
             ("Depart", look(-18, 7, 24, -38, 1, 38), 0.8, {"end": (2, -2, -3), "fov": 46, "aim": 1, "aim_offset": "Vector3(0, 1, 0)", "cut_to_black": False}),
         ]))

# 5c. « Passage en force » : le Mrap traverse la mine de la piste et encaisse.
sequence("05c_mrap", "res://scenes/levels/breakthrough/breakthrough.tscn", 13.0,
         remove=["IntroCinematic"], cinematic="ShipCinematic",
         actions=board("NavigationRegion3D/Mrap") + [(0.6, "NavigationRegion3D/Mrap", "drive_to", ["Vector3(8, 0, -6)"])],
         film=((0, 0, 0), "../NavigationRegion3D/Mrap", [
             ("Approche", look(-22, 1.2, 36, -40, 1, 40), 0, {"end": (2, 0, -1), "fov": 48, "aim": 1, "aim_offset": "Vector3(0, 1.5, 0)", "cut_to_black": False}),
             ("Mine", look(9, 1.0, 11, -2, 1, 3), 5.0, {"end": (-1, 0, 1), "fov": 52, "aim": 1, "aim_offset": "Vector3(0, 1.5, 0)"}),
         ]))

# 5d. « Rouleau compresseur » : le Viper, blindé lourd à coupole, s'ébranle.
sequence("05d_viper", "res://scenes/levels/steamroller/steamroller.tscn", 8.5,
         remove=["IntroCinematic"], cinematic="ShipCinematic",
         actions=board("NavigationRegion3D/Viper") + [(0.6, "NavigationRegion3D/Viper", "drive_to", ["Vector3(-8, 0, 0)"])],
         film=((0, 0, 0), "../NavigationRegion3D/Viper", [
             ("Masse", look(-4, 1.5, 58, -34, 3, 34), 0, {"end": (-2, 0.2, 2), "fov": 38, "aim": 1, "aim_offset": "Vector3(0, 3, 0)", "cut_to_black": False}),
             ("Route", look(-4, 0.8, 14, -24, 3, 24), 6.0, {"end": (1, 0, -2), "fov": 46, "aim": 1, "aim_offset": "Vector3(0, 3, 0)"}),
         ]))

# 5e. « Vallée des marcheurs » : le pick-up armé ennemi fait sa ronde.
sequence("05e_technical", "res://scenes/levels/walker_valley/walker_valley.tscn", 9.0,
         remove=["IntroCinematic"], cinematic="ShipCinematic",
         film=((0, 0, 0), "../Enemies/Technical", [
             ("Ronde", look(19, 1.0, -26, 25, 1, 0), 0, {"end": (0, 0, -3), "fov": 46, "aim": 1, "aim_offset": "Vector3(0, 1.2, 0)", "cut_to_black": False}),
         ]))


# --- Séquence 6 : l'assaut -----------------------------------------------------------

# 6a. « Vallée des marcheurs » : l'hexapode, l'équipe à bord, se met en marche.
sequence("06a_hexapod", "res://scenes/levels/walker_valley/walker_valley.tscn", 13.0,
         remove=["IntroCinematic"], cinematic="ShipCinematic",
         actions=board("NavigationRegion3D/Hexapod") + [(0.6, "NavigationRegion3D/Hexapod", "drive_to", ["Vector3(0, 0, -6)"])],
         film=((0, 0, 0), "../NavigationRegion3D/Hexapod", [
             ("Pattes", look(5, 0.5, 14, 0, 3, 32), 0, {"end": (-1, 0, 2), "fov": 50, "aim": 1, "aim_offset": "Vector3(0, 2.5, 0)", "cut_to_black": False}),
             ("Flanc", look(15, 2.0, 10, 0, 3, 20), 6.5, {"end": (0, 0, -4), "fov": 44, "aim": 1, "aim_offset": "Vector3(0, 2.5, 0)"}),
         ]))

# 6b. « Tête de pont » : l'aéroglisseur fonce vers la plage, le Mrap et le DAP
# sur son pont (avancé avec sa cargaison pour accoster dans le plan).
sequence("06b_hovercraft", "res://scenes/levels/beachhead/beachhead.tscn", 16.0,
         remove=["IntroCinematic"], cinematic="ShipCinematic",
         settings={"NavigationRegion3D/Hovercraft": {"position": "Vector3(0, 0, 66)"},
                   "NavigationRegion3D/Mrap": {"position": "Vector3(0, 7.6, 43)"},
                   "NavigationRegion3D/Dap": {"position": "Vector3(0, 14.6, 74.9)"}},
         actions=board("NavigationRegion3D/Hovercraft") + [(0.6, "NavigationRegion3D/Hovercraft", "drive_to", ["Vector3(0, 0, 6)"])],
         film=((0, 0, 0), "../NavigationRegion3D/Hovercraft", [
             ("Vague", look(-48, 3, 48, 0, 6, 55), 0, {"end": (0, 0, -8), "fov": 38, "aim": 1, "aim_offset": "Vector3(0, 5, 0)", "cut_to_black": False}),
             ("Plage", look(55, 12, -20, 0, 6, 25), 8.0, {"end": (-3, 0, 1), "fov": 44, "aim": 1, "aim_offset": "Vector3(0, 5, 0)"}),
         ]))

# 6c. Renforts ennemis : un Osprey aux couleurs de l'ennemi se pose et
# débarque ses soldats (« Tête de pont », renforts appelés d'emblée).
sequence("06c_reinforcements", "res://scenes/levels/beachhead/beachhead.tscn", 22.0,
         remove=["IntroCinematic"], cinematic="ShipCinematic",
         settings={"Enemies/Reinforcements": {"delay": 0.1, "announce": False, "technical": False, "aircraft": 1, "count": 5, "start_objective": ""}},
         actions=[(0.0, "Enemies/Reinforcements", "trigger", [])],
         film=((0, 0, 0), "../Enemies/Reinforcements", [
             ("Arrivee", look(38, 1.4, -166, 20, 12, -185), 0, {"end": (-2, 0, 2), "fov": 50, "aim": 1, "aim_offset": "Vector3(0, 6, 0)", "cut_to_black": False}),
             ("Rampe", look(6, 1.2, -170, 20, 2, -185), 11.0, {"end": (1, 0, 1), "fov": 46, "aim": 1, "aim_offset": "Vector3(0, 2, 0)"}),
         ]))
