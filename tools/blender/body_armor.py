"""Armure de l'opérateur (tenue Multicam), en low poly : gilet pare-balles, protection
pelvienne, protection d'entrejambe et col balistique, d'après la vidéo de référence
(`CommandoAsset/videos` : tenue Multicam vue de face).

À lancer avec Blender, sans interface ; relançable (la scène est vidée à chaque fois) :

    B=$HOME/GRAPH3D/blender-5.2.1-linux-x64/blender
    $B -b --python tools/blender/body_armor.py

Entrée : `tools/blender/body_armor_fit.json`, cotes du buste relevées dans le jeu
(`tools/godot/body_armor_fit.gd`). Sortie : `assets/models/body_armor/body_armor.glb`,
quatre objets (Vest, PelvicGuard, GroinGuard, NeckGuard) et trois matériaux (Camo, Strap,
Hardware), que `SoldierModel` remplace par les siens.

Tout est construit dans le repère du torse de `SoldierModel` (Y vers le haut, avant en -Z,
origine aux hanches), converti au dernier moment vers celui de Blender (Z vers le haut) :
l'export glTF le ramène au repère de Godot. La protection d'entrejambe a son origine à la
charnière, sous la boucle du ceinturon : le jeu la fait pivoter quand une cuisse se lève.

Chaque pièce est une coque posée sur le corps : face visible et bords chanfreinés qui
rejoignent le corps, sans face cachée dessous (sauf le rabat, qui se soulève). Facettes à
plat ; coutures et sangles passent par la couleur (faces en matériau Strap).
"""

import json
import math
import os

import bmesh
import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FIT = os.path.join(ROOT, "tools", "blender", "body_armor_fit.json")
OUT = os.path.join(ROOT, "assets", "models", "body_armor", "body_armor.glb")

CAMO, STRAP, HARDWARE = 0, 1, 2
MATERIALS = [
    ("Camo", (0.55, 0.5, 0.37, 1.0)),
    ("Strap", (0.24, 0.22, 0.17, 1.0)),
    ("Hardware", (0.05, 0.05, 0.05, 1.0)),
]
## Enfoncement des bords dans le corps (cache la jointure).
SINK = 0.002

with open(FIT) as f:
    FITDATA = json.load(f)
ROWS = FITDATA["rows"]
PLATE_FRONT_Z = FITDATA["plate_front_z"]
PLATE_BACK_Z = FITDATA["plate_back_z"]
CURVE = FITDATA["plate_curve"]


# --- Cotes du corps -------------------------------------------------------------------------

def _row_pair(y):
    if y <= ROWS[0]["y"]:
        return ROWS[0], ROWS[0], 0.0
    for a, b in zip(ROWS, ROWS[1:]):
        if a["y"] <= y <= b["y"]:
            return a, b, (y - a["y"]) / (b["y"] - a["y"])
    return ROWS[-1], ROWS[-1], 0.0


def half(y):
    a, b, t = _row_pair(y)
    return a["half"] + (b["half"] - a["half"]) * t


def _depth(row, key, x):
    u = max(-1.0, min(1.0, x / max(row["half"], 1e-4)))
    k = (u + 1.0) * 6.0
    i = min(int(k), 11)
    return row[key][i] + (row[key][i + 1] - row[key][i]) * (k - i)


def body(y, x, key):
    """Avant (key="front") ou arrière ("back") du torse, z à (x, y) ; x ramené dans la largeur."""
    a, b, t = _row_pair(y)
    return _depth(a, key, x) + (_depth(b, key, x) - _depth(a, key, x)) * t


def inside(p):
    h = half(p.y)
    if abs(p.x) >= h:
        return False
    return body(p.y, p.x, "front") < p.z < body(p.y, p.x, "back")


def contour(origin, direction):
    """Point où le rayon `origin` + t·`direction` sort du torse."""
    d = direction.normalized()
    t = 0.0
    while inside(origin + d * (t + 0.004)) and t < 0.5:
        t += 0.004
    lo, hi = t, t + 0.004
    for _ in range(12):
        mid = (lo + hi) * 0.5
        if inside(origin + d * mid):
            lo = mid
        else:
            hi = mid
    return origin + d * lo


def smooth(a, b, v):
    t = max(0.0, min(1.0, (v - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


# --- Construction ---------------------------------------------------------------------------

def to_blender(p):
    return Vector((p.x, -p.z, p.y))


class Part:
    """Maillage d'une pièce, en coordonnées du torse, faces orientées vers l'extérieur."""

    def __init__(self, name, origin=Vector()):
        self.name = name
        self.origin = origin
        self.bm = bmesh.new()

    def face(self, points, outward, material):
        verts = [self.bm.verts.new(to_blender(p - self.origin)) for p in points]
        f = self.bm.faces.new(verts)
        f.material_index = material
        f.normal_update()
        if f.normal.dot(to_blender(outward)) < 0.0:
            f.normal_flip()
        return f

    def grid(self, pts, outward, material):
        """Nappe de quadrilatères (coupés en deux triangles) : `pts[i][j]`, `outward(i, j)`
        vecteur extérieur, `material(i, j)` de la case (i, j)."""
        for i in range(len(pts) - 1):
            for j in range(len(pts[0]) - 1):
                a, b, c, d = pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]
                m = material(i, j)
                out = outward(i, j)
                # Diagonale la plus courte : facettes régulières.
                if (a - c).length <= (b - d).length:
                    self.face([a, b, c], out, m)
                    self.face([a, c, d], out, m)
                else:
                    self.face([a, b, d], out, m)
                    self.face([b, c, d], out, m)

    def box(self, center, size, material, skip=()):
        """Pavé ; `skip` : faces omises parmi +x -x +y -y +z -z (collées à une autre pièce)."""
        hx, hy, hz = size.x / 2, size.y / 2, size.z / 2
        c = center
        sides = {
            "+x": ([(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)], Vector((1, 0, 0))),
            "-x": ([(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)], Vector((-1, 0, 0))),
            "+y": ([(-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)], Vector((0, 1, 0))),
            "-y": ([(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)], Vector((0, -1, 0))),
            "+z": ([(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)], Vector((0, 0, 1))),
            "-z": ([(-1, -1, -1), (-1, 1, -1), (1, 1, -1), (1, -1, -1)], Vector((0, 0, -1))),
        }
        for key, (corners, out) in sides.items():
            if key in skip:
                continue
            pts = [c + Vector((sx * hx, sy * hy, sz * hz)) for sx, sy, sz in corners]
            self.face(pts[:3], out, material)
            self.face([pts[0], pts[2], pts[3]], out, material)

    def build(self, materials):
        mesh = bpy.data.meshes.new(self.name)
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=1e-5)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for m in materials:
            mesh.materials.append(m)
        for poly in mesh.polygons:
            poly.use_smooth = False
        obj = bpy.data.objects.new(self.name, mesh)
        obj.location = to_blender(self.origin)
        bpy.context.scene.collection.objects.link(obj)
        return obj


def shell(part, cols, rows, point, normal, thickness, material, border_material=STRAP):
    """Coque posée sur le corps : `point(c, r)` sur la surface d'appui, `normal(c, r)` vers
    l'extérieur ; les rangées et colonnes du bord (premières et dernières) s'enfoncent
    dans le corps, les autres sont à `thickness(c, r)` : bords chanfreinés."""
    pts = []
    nc, nr = len(cols), len(rows)
    for i, c in enumerate(cols):
        line = []
        for j, r in enumerate(rows):
            p = point(c, r)
            n = normal(c, r)
            edge = i in (0, nc - 1) or j in (0, nr - 1)
            line.append(p + n * (-SINK if edge else thickness(c, r)))
        pts.append(line)

    def mat(i, j):
        if i in (0, nc - 2) or j in (0, nr - 2):
            return border_material
        return material(cols[i], rows[j])

    part.grid(pts, lambda i, j: normal(cols[i], rows[j]), mat)
    return pts


# --- Gilet ----------------------------------------------------------------------------------

## Plan de la plaque (avant : z négatif), galbé comme le buste, qui rentre vers les flancs.
def plate_plane(x, z0, facing):
    ax = abs(x)
    return z0 - facing * (x * x * CURVE + max(0.0, ax - 0.135) * 1.3)


def front_base(x, y):
    plane = plate_plane(x, PLATE_FRONT_Z, -1.0)
    skin = body(y, x, "front") - 0.012
    z = plane + (skin - plane) * smooth(0.5, 0.575, y)
    return min(z, body(y, x, "front") - 0.006)


def back_base(x, y):
    plane = plate_plane(x, PLATE_BACK_Z, 1.0)
    skin = body(y, x, "back") + 0.012
    z = plane + (skin - plane) * smooth(0.5, 0.58, y)
    return max(z, body(y, x, "back") + 0.006)


def front_top(x):
    ax = abs(x)
    return 0.538 + 0.04 * smooth(0.03, 0.1, ax) - 0.055 * smooth(0.125, 0.168, ax)


def back_top(x):
    ax = abs(x)
    return 0.548 + 0.03 * smooth(0.03, 0.1, ax) - 0.05 * smooth(0.13, 0.172, ax)


## Épaisseur des panneaux ; la plaque dépasse de 1 cm (chanfrein tout autour).
FRONT_SOFT, FRONT_PLATE = 0.018, 0.028
BACK_SOFT, BACK_PLATE = 0.016, 0.026
BACK_WEBBING = (0.28, 0.34, 0.40, 0.46)


def build_vest(materials):
    vest = Part("Vest")
    # Rangées : y absolus en bas, proportion de la hauteur du haut (échancré) en haut.
    def rows_to(top_fn, lows, highs):
        return [("abs", y) for y in lows] + [("top", s) for s in highs]

    def y_of(x, r, top_fn):
        kind, v = r
        if kind == "abs":
            return v
        return 0.5 + (top_fn(x) - 0.5) * v if v < 1.5 else top_fn(x) - (v - 1.5)

    # Plaque avant.
    fx = [-0.168, -0.156, -0.135, -0.12, -0.06, 0.0, 0.06, 0.12, 0.135, 0.156, 0.168]
    frows = rows_to(front_top, [0.196, 0.208, 0.232, 0.26, 0.275, 0.35, 0.42, 0.49, 0.5], [0.55, 1.512, 1.5])

    def fpoint(x, r):
        y = y_of(x, r, front_top)
        return Vector((x, y, front_base(x, y)))

    def fthick(x, r):
        y = y_of(x, r, front_top)
        return FRONT_PLATE if abs(x) <= 0.1201 and 0.2749 <= y <= 0.4901 else FRONT_SOFT

    def fmat(x, r):
        y = y_of(x, r, front_top)
        # Deux rangées de sangles sous la plaque.
        return STRAP if y in (0.208, 0.26) and abs(x) < 0.15 else CAMO

    shell(vest, fx, frows, fpoint, lambda x, r: Vector((0, 0, -1)), fthick, fmat)

    # Plaque arrière, rangées de sangles.
    bx = [-0.172, -0.16, -0.14, -0.125, -0.06, 0.0, 0.06, 0.125, 0.14, 0.16, 0.172]
    lows = [0.198, 0.21, 0.24, 0.255]
    for y in BACK_WEBBING:
        lows += [y, y + 0.018]
    lows += [0.53]
    brows = rows_to(back_top, lows, [0.55, 1.512, 1.5])

    def bpoint(x, r):
        y = y_of(x, r, back_top)
        return Vector((x, y, back_base(x, y)))

    def bthick(x, r):
        y = y_of(x, r, back_top)
        return BACK_PLATE if abs(x) <= 0.1251 and 0.2549 <= y <= 0.5301 else BACK_SOFT

    def bmat(x, r):
        y = y_of(x, r, back_top)
        return STRAP if y in BACK_WEBBING and abs(x) < 0.13 else CAMO

    shell(vest, bx, brows, bpoint, lambda x, r: Vector((0, 0, 1)), bthick, bmat)
    # Poignée de traction en haut du dos.
    top = back_top(0.0) - 0.03
    vest.box(Vector((0.0, top, back_base(0.0, top) + BACK_PLATE + 0.011)), Vector((0.1, 0.022, 0.022)), HARDWARE, skip=("-z",))

    # Ceinture (cummerbund) sur les flancs, du bord du panneau avant à celui du dos.
    for side in (-1.0, 1.0):
        angles = [58.0, 64.0, 80.0, 90.0, 100.0, 116.0, 122.0]
        ys = [0.196, 0.208, 0.262, 0.318, 0.33]

        def cdir(a):
            r = math.radians(a)
            return Vector((side * math.sin(r), 0.0, -math.cos(r)))

        def cpoint(a, y):
            return contour(Vector((0.0, y, 0.01)), cdir(a)) + cdir(a) * 0.004

        def cmat(a, y):
            return STRAP if y == 0.262 else CAMO

        shell(vest, angles, ys, cpoint, lambda a, y: cdir(a), lambda a, y: 0.014, cmat)

    # Bretelles larges par-dessus les trapèzes, du haut du panneau avant à celui du dos.
    for side in (-1.0, 1.0):
        xs = [side * x for x in (0.058, 0.07, 0.13, 0.142)]
        thetas = [-64.0, -58.0, -35.0, -10.0, 12.0, 35.0, 58.0, 64.0]

        def sdir(t):
            r = math.radians(t)
            return Vector((0.0, math.cos(r), math.sin(r)))

        def spoint(x, t):
            return contour(Vector((x, 0.46, 0.012)), sdir(t))

        shell(vest, xs, thetas, spoint, lambda x, t: sdir(t), lambda x, t: 0.016, lambda x, t: CAMO)

    return vest.build(materials)


# --- Col balistique -------------------------------------------------------------------------

def build_neck(materials):
    neck = Part("NeckGuard")
    n = 16
    rings = []
    for k in range(n + 1):
        phi = 2.0 * math.pi * k / n
        d = Vector((math.sin(phi), 0.0, -math.cos(phi)))
        f = max(0.0, math.cos(phi))
        drop = 0.072 * smooth(0.3, 1.0, f)

        def at(rx, rz, y):
            return Vector((d.x * rx, y, d.z * rz + 0.005))

        y_top = 0.676 - drop
        y_bot = 0.548
        rings.append([
            at(0.146, 0.13, y_bot),                          # bas extérieur, sur les épaules
            at(0.12, 0.112, (y_bot + y_top) * 0.5 + 0.006),  # renflement
            at(0.098, 0.096, y_top),                         # haut extérieur
            at(0.08, 0.079, y_top - 0.006),                  # haut intérieur
            at(0.077, 0.076, 0.572),                         # intérieur, derrière le cou
        ])

    def outward(i, j):
        phi = 2.0 * math.pi * (i + 0.5) / n
        d = Vector((math.sin(phi), 0.0, -math.cos(phi)))
        return [d, d, Vector((0, 1, 0)), -d][j]

    neck.grid(rings, outward, lambda i, j: STRAP if j == 2 else CAMO)

    # Bavette en pointe sur le haut du gilet, sous le bord avant du col.
    def width(y):
        return 0.07 * smooth(0.47, 0.56, y) ** 0.7

    us = [-1.0, -0.82, -0.4, 0.0, 0.4, 0.82, 1.0]
    ys = [0.47, 0.48, 0.49, 0.5, 0.52, 0.545, 0.57, 0.58]

    def vest_outer(x, y):
        plate = abs(x) <= 0.1201 and 0.2749 <= y <= 0.4901
        return front_base(x, y) - (FRONT_PLATE if plate else FRONT_SOFT)

    def bpoint(u, y):
        x = u * max(width(y), 0.004)
        return Vector((x, y, vest_outer(x, y) - 0.001))

    shell(neck, us, ys, bpoint, lambda u, y: Vector((0, 0, -1)), lambda u, y: 0.014, lambda u, y: CAMO)
    # Face de la bavette à y = 0,535 (écusson d'équipe, `SoldierModel.ARMOR_BIB_PATCH`).
    print("bavette : z = %.4f à y = 0,535" % (vest_outer(0.0, 0.535) - 0.001 - 0.014))
    return neck.build(materials)


# --- Protection pelvienne -------------------------------------------------------------------

## Cerceau d'appui sous le ceinturon (ceinture de `SoldierModel` : 2,4 cm sur le corps).
BELT_Y = 0.05


def hip_dir(side, a):
    r = math.radians(a)
    return Vector((side * math.sin(r), 0.0, -math.cos(r)))


def hip_point(side, a, y):
    base = contour(Vector((0.0, BELT_Y, 0.01)), hip_dir(side, a))
    flare = 0.07 * (BELT_Y - y)
    return Vector((base.x, y, base.z)) + hip_dir(side, a) * (0.026 + flare)


def build_pelvic(materials):
    pelvic = Part("PelvicGuard")
    # Panneaux de hanche : le bas remonte vers l'avant, où la cuisse se lève.
    for side in (-1.0, 1.0):
        angles = [38.0, 44.0, 60.0, 80.0, 100.0, 116.0, 122.0]

        def bottom(a):
            return -0.092 + 0.072 * smooth(80.0, 40.0, a)

        rows = [0.0, 0.08, 0.45, 0.92, 1.0]

        def ppoint(a, s):
            y = BELT_Y + (bottom(a) - BELT_Y) * s
            return hip_point(side, a, y)

        shell(pelvic, angles, rows, ppoint, lambda a, s: hip_dir(side, a), lambda a, s: 0.016, lambda a, s: CAMO)
    # Panneau arrière, sur les fessiers.
    angles = [140.0, 146.0, 163.0, 180.0, 197.0, 214.0, 220.0]
    rows = [0.0, 0.1, 0.55, 0.9, 1.0]

    def rpoint(a, s):
        return hip_point(1.0, a, BELT_Y + (-0.072 - BELT_Y) * s)

    shell(pelvic, angles, rows, rpoint, lambda a, s: hip_dir(1.0, a), lambda a, s: 0.016, lambda a, s: CAMO)
    return pelvic.build(materials)


# --- Protection d'entrejambe ----------------------------------------------------------------

## Charnière : sous la boucle du ceinturon, un peu derrière sa face avant.
GROIN_HINGE = Vector((0.0, 0.05, -0.128))
GROIN_LENGTH = 0.215


def build_groin(materials):
    groin = Part("GroinGuard", GROIN_HINGE)
    h = GROIN_HINGE
    us = [-1.0, -0.84, -0.42, 0.0, 0.42, 0.84, 1.0]
    ss = [0.0, 0.06, 0.3, 0.58, 0.84, 0.95, 1.0]

    def width(s):
        w = 0.078 + (0.044 - 0.078) * s
        return w * (1.0 - 0.38 * smooth(0.88, 1.0, s))  # coins du bas abattus

    def point(u, s):
        x = u * width(s)
        return h + Vector((x, -GROIN_LENGTH * s, x * x * 2.2))

    def thick(u, s):
        return 0.018

    def mat(u, s):
        # Deux pattes d'attache en haut, couleur des sangles.
        return STRAP if s < 0.3 and abs(u) > 0.35 and abs(u) < 0.9 else CAMO

    shell(groin, us, ss, point, lambda u, s: Vector((0, 0, -1)), thick, mat)
    # Dos du rabat (vu quand il se soulève).
    pts = [[point(u, s) + Vector((0, 0, SINK)) for s in ss] for u in us]
    groin.grid(pts, lambda i, j: Vector((0, 0, 1)), lambda i, j: CAMO)
    return groin.build(materials)


# --- Scène et export ------------------------------------------------------------------------

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials = []
    for name, color in MATERIALS:
        m = bpy.data.materials.new(name)
        m.diffuse_color = color
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = color
        bsdf.inputs["Roughness"].default_value = 0.9
        materials.append(m)
    objects = [build_vest(materials), build_pelvic(materials), build_groin(materials), build_neck(materials)]
    total = 0
    for obj in objects:
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        total += tris
        print("%-12s %5d triangles" % (obj.name, tris))
    print("%-12s %5d triangles" % ("total", total))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=OUT, export_format="GLB", export_yup=True, export_apply=True,
        export_normals=True, export_materials="EXPORT", export_cameras=False, export_lights=False,
    )
    print("écrit :", OUT)


main()
