#!/usr/bin/env python3
"""Convertit la maquette STL du Mantis (« The Betty ») en maillages du jeu.

Source : `../CommandoAsset/vehicles/mantis/The_Betty.stl` (un seul bloc de
65 000 triangles, en configuration de vol, z vers le haut, nez vers y = 0).
Le jeu veut l'appareil posé, centré sur sa soute, nez vers -X ; la soute
jouable (28 × 11 m, plancher à 4,8 m au-dessus des turbines, ascenseur à
l'arrière, porte tribord) est construite en code par
`scripts/props/mantis.gd` et doit tenir dedans :

1. ailes rabattues : les ailes tombantes du vol remontent presque à plat ;
2. caisson abaissé : le caisson arrière, haut perché sur la maquette, est
   étiré vers le bas de `DROP` ; ce qui pend dessous (les deux turbines, les
   petits ailerons arrière et le carénage entre eux) descend d'autant ;
3. mise à l'échelle et au repère du jeu (`SCALE`, soute de x = -10 à 18) ;
4. soute, porte et puits de l'ascenseur évidés ;
5. découpe : le dessus de la soute et de la tête, où est la cabine de
   pilotage (effacés en coupe, `upper`), les deux
   panneaux-moteurs (`panel_left`, `panel_right`, autour de leur
   articulation, ils pivotent au décollage) et le reste (`hull`) ;
   normales lissées sous `SMOOTH_ANGLE`.

Sortie : `build/mantis_mesh/<partie>.bin` (nombre de sommets, positions,
normales en float32), que `tools/godot/mantis_mesh.gd` range en ressources
`assets/models/mantis/<partie>.res`. Usage :

    tools/mantis_mesh.py [chemin du STL]
    $G --headless --path . --script tools/godot/mantis_mesh.gd
"""

from __future__ import annotations

import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_STL = ROOT.parent / "CommandoAsset/vehicles/mantis/The_Betty.stl"
OUT = ROOT / "build/mantis_mesh"

# Repère de la maquette.
AXIS_X = 37.5        # plan de symétrie
GROUND_Z = 6.0       # dessous des nacelles : posé au sol
TOP_Z = 26.5         # au-dessus, rien n'est étiré
BOX_UNDER_Z = 14.5   # dessous du caisson arrière (les turbines pendent dessous)
DROP = 4.6           # descente du dessous du caisson
# Jeu : 1 unité de la maquette = SCALE m ; y = HOLD_REAR_Y au fond de la soute.
SCALE = 1.1
HOLD_REAR_Y = 44.0
# Soute et ouvertures (repère du jeu, voir mantis.gd).
HOLD = (-10.0, 18.0, 5.5)            # x0, x1, demi-largeur intérieure
FLOOR_TOP = 4.8
CEILING, CUT_HEIGHT = FLOOR_TOP + 5.2, FLOOR_TOP + 2.6
WALL = 0.5
DOOR = (7.0, 1.6, 2.4)               # x, largeur, hauteur (flanc +Z), comme mantis.gd
LIFT = (10.4, 18.0, 4.5)             # puits de l'ascenseur : x0, x1, demi-largeur
# Cabine de pilotage, dans la tête (creuse) : son dessus, au-dessus de
# CUT_HEIGHT, s'efface en coupe avec celui de la soute (x0, x1, demi-largeur).
HEAD = (-27.0, -10.0, 6.9)
# Ailes : pivot à l'emplanture, relevées de WING_LIFT degrés.
WING_PIVOT = (9.0, 8.0)              # |dx|, z
WING_LIFT = 32.0
# Élargissements du caisson arrière.
KEEL_WIDEN = 1.5
REAR_WIDEN = 1.2
SMOOTH_ANGLE = 35.0
# Panneaux-moteurs (repère du jeu) : coupés au bout des bras, à |Z| =
# PANEL_SPLIT ; maillages relatifs à leur articulation (côté +Z), qui
# pivote autour de Z dans mantis.gd (`PANEL_HINGE`).
PANEL_SPLIT = 20.4
PANEL_HINGE = (-11.3, 13.8, 20.4)


def load_stl(path: Path) -> np.ndarray:
    data = path.read_bytes()
    count = struct.unpack_from("<I", data, 80)[0]
    dt = np.dtype([("n", "<f4", 3), ("v", "<f4", (3, 3)), ("a", "<u2")])
    return np.frombuffer(data, dtype=dt, count=count, offset=84)["v"].astype(np.float64)


def smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def fold_wings(tri: np.ndarray) -> np.ndarray:
    c = tri.mean(axis=1)
    dx = c[:, 0] - AXIS_X
    wing = (c[:, 1] > 18.0) & (c[:, 1] < 42.0) & (c[:, 2] < 8.6) & (np.abs(dx) > 10.9)
    out = tri.copy()
    for side in (-1.0, 1.0):
        m = wing & (np.sign(dx) == side)
        p = out[m]
        px = AXIS_X + side * WING_PIVOT[0]
        rx, rz = p[..., 0] - px, p[..., 2] - WING_PIVOT[1]
        a = np.radians(WING_LIFT) * side
        p[..., 0] = px + rx * np.cos(a) - rz * np.sin(a)
        p[..., 2] = WING_PIVOT[1] + rx * np.sin(a) + rz * np.cos(a)
        out[m] = p
    return out


def widen_keel(tri: np.ndarray) -> np.ndarray:
    """Élargit le bas du caisson arrière (quille étroite) et son extrémité,
    pour qu'ils enveloppent les flancs de la soute."""
    p = tri.reshape(-1, 3).copy()
    dx = p[:, 0] - AXIS_X
    region = smoothstep(27.0, 29.5, p[:, 1]) * (1.0 - smoothstep(46.0, 48.0, p[:, 1]))
    region *= np.abs(dx) < 8.0
    # Pas les turbines, sous l'avant du caisson : elles gardent leur galbe.
    region *= ~((p[:, 1] < 34.0) & (p[:, 2] < BOX_UNDER_Z + 0.1))
    keel = 1.0 + (KEEL_WIDEN - 1.0) * (1.0 - smoothstep(16.5, 18.5, p[:, 2]))
    rear = 1.0 + (REAR_WIDEN - 1.0) * smoothstep(37.0, 40.0, p[:, 1])
    factor = 1.0 + (np.maximum(keel, rear) - 1.0) * region
    p[:, 0] = AXIS_X + dx * factor
    return p.reshape(-1, 3, 3)


def lower_box(tri: np.ndarray) -> np.ndarray:
    """Abaisse le caisson arrière de `DROP` : au-dessus de son dessous, la
    coque est étirée (le dos reste en place) ; dessous, turbines, ailerons et
    carénage descendent d'un bloc. Pas les nacelles, ni l'avant (épaules et
    poste de pilotage, déjà bas)."""
    p = tri.reshape(-1, 3).copy()
    dx = np.abs(p[:, 0] - AXIS_X)
    z = p[:, 2]
    w = smoothstep(24.6, 25.2, p[:, 1]) * (1.0 - smoothstep(46.5, 49.5, p[:, 1]))
    w *= 1.0 - smoothstep(8.4, 9.6, dx)
    k = (TOP_Z - (BOX_UNDER_Z - DROP)) / (TOP_Z - BOX_UNDER_Z)
    stretched = np.where(z < TOP_Z, TOP_Z - (TOP_Z - z) * k, z)
    # Sous le caisson, seul ce qui y est accroché descend (turbines et
    # ailerons, au-dessus de z = 10,6) : pas les nacelles ni le dessous des
    # épaules.
    hanging = z > 10.6
    moved = np.where(z >= BOX_UNDER_Z, stretched, np.where(hanging, z - DROP, z))
    p[:, 2] = z + (moved - z) * w
    return p.reshape(-1, 3, 3)


def to_game(tri: np.ndarray) -> np.ndarray:
    """Maquette (x, y, z) -> jeu (X, Y, Z) : X le long (nez vers -X), Y haut."""
    out = np.empty_like(tri)
    out[..., 0] = (tri[..., 1] - HOLD_REAR_Y) * SCALE + HOLD[1]
    out[..., 1] = (tri[..., 2] - GROUND_Z) * SCALE
    out[..., 2] = (tri[..., 0] - AXIS_X) * SCALE
    return out


def inside(c: np.ndarray, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> np.ndarray:
    return (c[:, 0] > x0) & (c[:, 0] < x1) & (c[:, 1] > y0) & (c[:, 1] < y1) & (c[:, 2] > z0) & (c[:, 2] < z1)


def carve_boxes() -> list[tuple[float, float, float, float, float, float]]:
    """Volumes à vider (x0, x1, y0, y1, z0, z1) : soute, puits de
    l'ascenseur (du sol au plancher) et porte."""
    x0, x1, half = HOLD
    return [
        (x0 + 0.05, x1 - 0.05, FLOOR_TOP + 0.05, CEILING - 0.05, -half + 0.05, half - 0.05),
        (LIFT[0] - 0.05, LIFT[1] + 0.05, -1.0, FLOOR_TOP + 0.1, -LIFT[2] - 0.1, LIFT[2] + 0.1),
        (DOOR[0], DOOR[0] + DOOR[1], FLOOR_TOP - 0.3, FLOOR_TOP + DOOR[2], half - 0.1, half + 6.0),
    ]


def subdivide(tri: np.ndarray, zone: tuple[float, ...], edge: float) -> np.ndarray:
    """Découpe en quatre, jusqu'à des arêtes de moins de `edge`, les
    triangles qui touchent `zone` : la découpe et la séparation suivent alors
    les bords des volumes au lieu des grandes faces de la maquette."""
    done = []
    work = tri
    while len(work):
        lo, hi = work.min(axis=1), work.max(axis=1)
        touches = (hi[:, 0] > zone[0]) & (lo[:, 0] < zone[1]) & (hi[:, 1] > zone[2]) & (lo[:, 1] < zone[3]) & (hi[:, 2] > zone[4]) & (lo[:, 2] < zone[5])
        # Entièrement dedans : rien à découper.
        touches &= ~((lo[:, 0] > zone[0]) & (hi[:, 0] < zone[1]) & (lo[:, 1] > zone[2]) & (hi[:, 1] < zone[3]) & (lo[:, 2] > zone[4]) & (hi[:, 2] < zone[5]))
        longest = np.max(np.linalg.norm(work - work[:, [1, 2, 0]], axis=2), axis=1)
        split = touches & (longest > edge)
        done.append(work[~split])
        t = work[split]
        a, b, c = t[:, 0], t[:, 1], t[:, 2]
        ab, bc, ca = (a + b) * 0.5, (b + c) * 0.5, (c + a) * 0.5
        work = np.concatenate([np.stack(v, axis=1) for v in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))])
    return np.concatenate(done)


def carve(tri: np.ndarray) -> np.ndarray:
    for box in carve_boxes():
        tri = subdivide(tri, box, 0.4)
    keep = np.ones(len(tri), bool)
    c = tri.mean(axis=1)
    for box in carve_boxes():
        keep &= ~inside(c, *box)
    return tri[keep]


def split_upper(tri: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    x0, x1, half = HOLD
    h0, h1, head = HEAD
    tri = subdivide(tri, (x0 - WALL - 0.6, x1 + 0.6, CUT_HEIGHT - 0.01, CUT_HEIGHT + 0.01, -half - WALL - 1.2, half + WALL + 1.2), 0.4)
    tri = subdivide(tri, (h0, h1, CUT_HEIGHT - 0.01, CUT_HEIGHT + 0.01, -head, head), 0.4)
    c = tri.mean(axis=1)
    upper = (c[:, 0] > x0 - WALL - 0.6) & (c[:, 0] < x1 + 0.6) & (np.abs(c[:, 2]) < half + WALL + 1.2) & (c[:, 1] > CUT_HEIGHT)
    upper |= (c[:, 0] > h0) & (c[:, 0] < h1) & (np.abs(c[:, 2]) < head) & (c[:, 1] > CUT_HEIGHT)
    return tri[~upper], tri[upper]


def split_panels(tri: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Coque, panneau bâbord (-Z) et tribord (+Z), ces deux-là autour de leur
    articulation."""
    for side in (-1.0, 1.0):
        z0, z1 = sorted((side * (PANEL_SPLIT - 0.01), side * (PANEL_SPLIT + 0.01)))
        tri = subdivide(tri, (-20.0, -6.0, 4.1, 30.0, z0, z1), 1.0)
    c = tri.mean(axis=1)
    # Pas les bouts d'aile, plus bas et plus en arrière.
    panels = (np.abs(c[:, 2]) > PANEL_SPLIT) & (c[:, 0] < -6.0) & ((c[:, 1] > 4.1) | (np.abs(c[:, 2]) > 27.0))
    parts = [tri[~panels]]
    for side in (-1.0, 1.0):
        panel = tri[panels & (c[:, 2] * side > 0.0)]
        hinge = np.array([PANEL_HINGE[0], PANEL_HINGE[1], side * PANEL_HINGE[2]])
        parts.append(panel - hinge)
    return parts[0], parts[1], parts[2]


def smooth_normals(tri: np.ndarray) -> np.ndarray:
    face = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    area = np.linalg.norm(face, axis=1, keepdims=True)
    unit = face / np.maximum(area, 1e-12)
    corners = tri.reshape(-1, 3)
    keys = np.round(corners, 4)
    _, vid = np.unique(keys, axis=0, return_inverse=True)
    vid = vid.reshape(-1)
    fid = np.repeat(np.arange(len(tri)), 3)
    order = np.argsort(vid, kind="stable")
    bounds = np.flatnonzero(np.diff(vid[order])) + 1
    normals = np.repeat(unit, 3, axis=0)
    cos_lim = np.cos(np.radians(SMOOTH_ANGLE))
    for group in np.split(order, bounds):
        if len(group) < 2:
            continue
        faces = fid[group]
        n = unit[faces]
        weights = face[faces]
        same = (n @ n.T) > cos_lim
        summed = same.astype(np.float64) @ weights
        length = np.linalg.norm(summed, axis=1, keepdims=True)
        normals[group] = np.where(length > 1e-12, summed / np.maximum(length, 1e-12), n)
    return normals


def write(name: str, tri: np.ndarray) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # Godot : faces avant dans le sens horaire vu de l'extérieur.
    normals = smooth_normals(tri).reshape(-1, 3, 3)
    pos = tri[:, [0, 2, 1]].reshape(-1, 3).astype("<f4")
    nrm = normals[:, [0, 2, 1]].reshape(-1, 3).astype("<f4")
    with open(OUT / f"{name}.bin", "wb") as f:
        f.write(struct.pack("<I", len(pos)))
        f.write(pos.tobytes())
        f.write(nrm.tobytes())
    lo, hi = pos.min(axis=0), pos.max(axis=0)
    print(f"{name}: {len(tri)} triangles, {np.round(lo, 2)} .. {np.round(hi, 2)}")


def main() -> None:
    src = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_STL
    tri = load_stl(src)
    tri = fold_wings(tri)
    tri = widen_keel(tri)
    tri = lower_box(tri)
    tri = to_game(tri)
    tri = carve(tri)
    hull, upper = split_upper(tri)
    hull, left, right = split_panels(hull)
    write("hull", hull)
    write("upper", upper)
    write("panel_left", left)
    write("panel_right", right)


if __name__ == "__main__":
    main()
