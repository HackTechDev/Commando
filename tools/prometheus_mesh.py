#!/usr/bin/env python3
"""Convertit la maquette STL du vaisseau Prometheus en maillages du jeu.

Source : `../CommandoAsset/vehicles/prometheus/prometheus1.stl` (un seul bloc
de 649 000 triangles, posé sur ses pieds, z vers le haut, axe du vaisseau
tourné de 60° dans le plan horizontal). Le jeu veut les deux configurations
(posé, en vol) et la bascule de l'une à l'autre (`PrometheusModel`) :

1. remise dans l'axe (`YAW`), nez vers -x, centré, sol à z = 0 ;
2. découpe en pièces mobiles (repère de la maquette) : les quatre bras
   (lames en flèche qui portent les nacelles), les quatre nacelles autour de
   leur rotule, les jambes de chaque nacelle, la plateforme ventrale, et le
   reste (`hull`) ;
3. faces jamais vues de l'extérieur retirées, pièce par pièce (tampon
   d'identifiants rendu sous `VIEWS` directions) ;
4. peinture d'après les photos de la maquette (blanc cassé, panneaux noir
   olive, bandes et repères jaunes) en couleurs de sommets ;
5. mise à l'échelle et au repère du jeu (X le long, nez vers -X ; Y haut),
   chaque pièce relative à son pivot ; normales lissées sous `SMOOTH_ANGLE`.

Sortie : `build/prometheus_mesh/<partie>.bin` (sommets : positions, normales,
couleurs ; triangles indexés), que `tools/godot/prometheus_mesh.gd` range en
ressources `assets/models/prometheus/<partie>.res`. Usage :

    tools/prometheus_mesh.py [chemin du STL]
    $G --headless --path . --script tools/godot/prometheus_mesh.gd
"""

from __future__ import annotations

import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_STL = ROOT.parent / "CommandoAsset/vehicles/prometheus/prometheus1.stl"
OUT = ROOT / "build/prometheus_mesh"

# Remise dans l'axe : rotation (degrés) autour de z.
YAW = 60.0
# Jeu : 1 unité de la maquette = SCALE m (111 m de long).
SCALE = 20.0
# Nacelles (repère de la maquette remis dans l'axe) : rotule (x, z) au bout
# du bras, à |y| > POD_SPLIT ; étendue en x de chaque nacelle.
PODS = [(-0.45, 1.02, (-1.08, 0.12)), (1.76, 1.03, (1.21, 2.42))]
POD_Y = 1.66
POD_SPLIT = 1.10
# Bras : de la coque (|y| = ARM_ROOT, pivot de la bascule latérale, à la
# hauteur de la rotule) à la nacelle, dans la tranche z de ARM_Z.
ARM_ROOT = 0.78
ARM_Z = (0.55, 1.30)
ARM_HALF = 0.75
# Jambes : sous LEG_TOP, hors du bloc central de la tuyère (demi-côtés).
LEG_TOP = 0.62
NOZZLE_HALF = (0.19, 0.17)
# Plateforme ventrale (abaissée jusqu'au sol) : x0, x1, demi-largeur, haut.
LIFT = (-0.05, 1.05, 0.44, 0.43)
# Visibilité : directions, pas du tampon (unités de la maquette).
VIEWS = 64
PIXEL = 0.0035
SMOOTH_ANGLE = 35.0
# Peinture : découpes successives au plus, arête minimale (unités).
PAINT_STEPS = 4
PAINT_EDGE = 0.012

# Peinture (d'après les photos).
WHITE = np.array([0.74, 0.75, 0.73])
DARK = np.array([0.13, 0.14, 0.11])
YELLOW = np.array([0.86, 0.70, 0.12])
GREY = np.array([0.55, 0.56, 0.55])


def load_stl(path: Path) -> np.ndarray:
    data = path.read_bytes()
    count = struct.unpack_from("<I", data, 80)[0]
    dt = np.dtype([("n", "<f4", 3), ("v", "<f4", (3, 3)), ("a", "<u2")])
    return np.frombuffer(data, dtype=dt, count=count, offset=84)["v"].astype(np.float64)


def align(tri: np.ndarray) -> np.ndarray:
    r = np.radians(YAW)
    rot = np.array([[np.cos(r), -np.sin(r), 0.0], [np.sin(r), np.cos(r), 0.0], [0.0, 0.0, 1.0]])
    tri = tri @ rot.T
    p = tri.reshape(-1, 3)
    lo, hi = p.min(axis=0), p.max(axis=0)
    return tri - np.array([(lo[0] + hi[0]) * 0.5, (lo[1] + hi[1]) * 0.5, lo[2]])


def split(tri: np.ndarray) -> dict[str, np.ndarray]:
    """Pièces (repère de la maquette) : `hull`, `lift`, et pour chaque
    nacelle `arm_<i>`, `pod_<i>`, `legs_<i>` (i : 0 avant tribord, 1 avant
    bâbord, 2 arrière tribord, 3 arrière bâbord ; tribord = +y de la
    maquette, -Z du jeu)."""
    c = tri.mean(axis=1)
    used = np.zeros(len(tri), bool)
    parts: dict[str, np.ndarray] = {}
    for k, (px, _pz, (x0, x1)) in enumerate(PODS):
        for s, side in enumerate((1.0, -1.0)):
            i = k * 2 + s
            y = c[:, 1] * side
            pod = (y > POD_SPLIT) & (c[:, 0] > x0) & (c[:, 0] < x1) & ~used
            dx, dy = c[:, 0] - px, y - POD_Y
            legs = pod & (c[:, 2] < LEG_TOP) & ~((np.abs(dx) < NOZZLE_HALF[0]) & (np.abs(dy) < NOZZLE_HALF[1]))
            arm = (y > ARM_ROOT) & (y <= POD_SPLIT) & (np.abs(c[:, 0] - px) < ARM_HALF) \
                & (c[:, 2] > ARM_Z[0]) & (c[:, 2] < ARM_Z[1]) & ~used
            parts[f"legs_{i}"] = tri[legs]
            parts[f"pod_{i}"] = tri[pod & ~legs]
            parts[f"arm_{i}"] = tri[arm]
            used |= pod | arm
    lift = (c[:, 0] > LIFT[0]) & (c[:, 0] < LIFT[1]) & (np.abs(c[:, 1]) < LIFT[2]) & (c[:, 2] < LIFT[3]) & ~used
    parts["lift"] = tri[lift]
    used |= lift
    parts["hull"] = tri[~used]
    return parts


def fibonacci(n: int) -> np.ndarray:
    k = np.arange(n) + 0.5
    phi = np.arccos(1.0 - 2.0 * k / n)
    theta = np.pi * (1.0 + 5.0 ** 0.5) * k
    return np.stack([np.cos(theta) * np.sin(phi), np.sin(theta) * np.sin(phi), np.cos(phi)], axis=1)


def visible(tri: np.ndarray) -> np.ndarray:
    """Triangles vus de l'extérieur sous au moins une des `VIEWS`
    directions (tampon d'identifiants, échantillons répartis sur chaque
    triangle selon sa surface apparente)."""
    rng = np.random.default_rng(7)
    seen = np.zeros(len(tri), bool)
    center = tri.reshape(-1, 3).mean(axis=0)
    t = tri - center
    for d in fibonacci(VIEWS):
        up = np.array([0.0, 0.0, 1.0]) if abs(d[2]) < 0.9 else np.array([1.0, 0.0, 0.0])
        u = np.cross(up, d)
        u /= np.linalg.norm(u)
        v = np.cross(d, u)
        sx, sy, depth = t @ u / PIXEL, t @ v / PIXEL, t @ d
        sx -= sx.min()
        sy -= sy.min()
        w = int(sx.max()) + 2
        area = np.abs((sx[:, 1] - sx[:, 0]) * (sy[:, 2] - sy[:, 0]) - (sx[:, 2] - sx[:, 0]) * (sy[:, 1] - sy[:, 0])) * 0.5
        n = np.clip(np.ceil(area * 2.0).astype(int), 4, 4000)
        idx = np.repeat(np.arange(len(tri)), n)
        a, b = rng.random(len(idx)), rng.random(len(idx))
        flip = a + b > 1.0
        a[flip], b[flip] = 1.0 - a[flip], 1.0 - b[flip]
        # Premier échantillon de chaque triangle : son centre.
        first = np.r_[0, np.cumsum(n)[:-1]]
        a[first], b[first] = 1.0 / 3.0, 1.0 / 3.0
        c0 = 1.0 - a - b
        px = (sx[idx, 0] * c0 + sx[idx, 1] * a + sx[idx, 2] * b).astype(np.int64)
        py = (sy[idx, 0] * c0 + sy[idx, 1] * a + sy[idx, 2] * b).astype(np.int64)
        dz = depth[idx, 0] * c0 + depth[idx, 1] * a + depth[idx, 2] * b
        pixel = py * w + px
        # Le plus proche de l'observateur (profondeur la plus grande vers +d).
        order = np.lexsort((-dz, pixel))
        ps = pixel[order]
        front = np.r_[True, ps[1:] != ps[:-1]]
        seen[idx[order][front]] = True
    return seen


def face_normals(tri: np.ndarray) -> np.ndarray:
    n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def panel_shade(c: np.ndarray, cell: float = 0.09) -> np.ndarray:
    """Légère variation par plaque (±4 %), comme les panneaux de coque."""
    q = np.floor(c / cell).astype(np.int64)
    h = (q[:, 0] * 73856093) ^ (q[:, 1] * 19349663) ^ (q[:, 2] * 83492791)
    return 0.96 + 0.08 * ((h % 1000) / 1000.0)


def paint_hull(c: np.ndarray, n: np.ndarray) -> np.ndarray:
    """Livrée de la vue de dessus et de profil des photos (repère de la
    maquette, nez vers -x, tribord +y), aux points `c` de normale `n`."""
    x, y, z = c[:, 0], c[:, 1], c[:, 2]
    ay = np.abs(y)
    col = np.tile(WHITE, (len(c), 1))
    top = n[:, 2] > 0.35
    # Nez : dessus et haut des flancs noir olive (le menton reste clair),
    # chevron jaune qui suit le bord d'attaque.
    nose = (x < -1.20) & (z > 0.78)
    col[nose] = DARK
    col[nose & (np.abs(x - (-2.40 + 0.55 * ay)) < 0.03)] = YELLOW
    # Cockpit : grand repère jaune ; barre en T jaune derrière (tribord).
    col[(x > -2.24) & (x < -1.63) & (ay < 0.34) & (z > 1.2) & top] = YELLOW
    col[(x > -1.55) & (x < -1.32) & (y > 0.10) & (y < 0.36) & (z > 1.2) & top] = YELLOW
    # Bande dorsale noire, du nez jusqu'aux nacelles avant, bout arrondi ;
    # barre jaune en travers sur ses flancs, repère jaune à bâbord.
    reach = np.where(x > -0.10, 0.36 * np.sqrt(np.clip(1.0 - ((x + 0.10) / 0.25) ** 2, 0.0, 1.0)), 0.36)
    spine = (x >= -1.20) & (x < 0.15) & (ay < reach) & (z > 1.25)
    col[spine] = DARK
    col[spine & (np.abs(x + 0.35) < 0.03) & ~top] = YELLOW
    col[(x > -0.95) & (x < -0.85) & (y < -0.28) & (y > -0.42) & (z > 1.2) & top] = YELLOW
    # Plateau creux du milieu du dos, sombre.
    col[(x > 0.45) & (x < 1.25) & (ay < 0.21) & (z > 1.0) & top] = DARK
    # Arrière du dos noir jusqu'à la queue, sauf les deux trappes arrondies.
    aft = (x > 1.55) & (ay < 0.58) & (z > 1.0) & top
    hatch = (((x - 1.90) / 0.24) ** 2 + ((ay - 0.16) / 0.11) ** 2) < 1.0
    col[aft & ~hatch] = DARK
    return col


def paint_pod(c: np.ndarray, n: np.ndarray, px: float, py: float) -> np.ndarray:
    """Nacelle posée (entrée d'air en haut) : dôme noir dans son capot
    clair, barré d'une bande jaune (verticale en vol) ; repères jaunes au
    bout de la tuyère."""
    col = np.tile(WHITE, (len(c), 1))
    dx, dy = c[:, 0] - px, c[:, 1] - py
    r = np.hypot(dx, dy)
    # Dôme : la calotte au-dessus du capot (sans condition d'orientation,
    # sinon son bord s'effrange sur les flancs).
    dome = (c[:, 2] > 1.25) & (r < 0.34)
    col[dome] = DARK
    col[dome & (np.abs(dy - 0.06 * np.sign(py)) < 0.035)] = YELLOW
    col[(c[:, 2] < 0.30) & (r > 0.25)] = YELLOW
    return col


def paint(tri: np.ndarray, rule) -> tuple[np.ndarray, np.ndarray]:
    """Couleurs par triangle selon `rule(points, normales)`. Les triangles
    dont les coins tombent dans des couleurs différentes sont découpés en
    quatre (jusqu'à `PAINT_EDGE`) : les limites de la livrée suivent alors
    leur tracé au lieu des grandes faces de la maquette."""
    for _ in range(PAINT_STEPS):
        n = face_normals(tri)
        corners = [rule(tri[:, k], n) for k in range(3)]
        mixed = np.any(np.abs(corners[0] - corners[1]) + np.abs(corners[1] - corners[2]) > 0.01, axis=1)
        longest = np.max(np.linalg.norm(tri - tri[:, [1, 2, 0]], axis=2), axis=1)
        split = mixed & (longest > PAINT_EDGE)
        if not split.any():
            break
        t = tri[split]
        a, b, c = t[:, 0], t[:, 1], t[:, 2]
        ab, bc, ca = (a + b) * 0.5, (b + c) * 0.5, (c + a) * 0.5
        tri = np.concatenate([tri[~split]] + [np.stack(v, axis=1) for v in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))])
    c = tri.mean(axis=1)
    return tri, rule(c, face_normals(tri)) * panel_shade(c)[:, None]


def plain(base: np.ndarray):
    return lambda c, _n: np.tile(base, (len(c), 1))


def to_game(tri: np.ndarray, pivot: np.ndarray) -> np.ndarray:
    """Maquette (x, y, z) -> jeu (X, Y, Z) = (x, z, -y) * SCALE, relatif à
    `pivot` (repère de la maquette)."""
    t = tri - pivot
    out = np.empty_like(t)
    out[..., 0] = t[..., 0] * SCALE
    out[..., 1] = t[..., 2] * SCALE
    out[..., 2] = -t[..., 1] * SCALE
    return out


def smooth_normals(tri: np.ndarray) -> np.ndarray:
    face = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    area = np.linalg.norm(face, axis=1, keepdims=True)
    unit = face / np.maximum(area, 1e-12)
    corners = tri.reshape(-1, 3)
    _, vid = np.unique(np.round(corners, 3), axis=0, return_inverse=True)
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
        same = (n @ n.T) > cos_lim
        summed = same.astype(np.float64) @ face[faces]
        length = np.linalg.norm(summed, axis=1, keepdims=True)
        normals[group] = np.where(length > 1e-12, summed / np.maximum(length, 1e-12), n)
    return normals


def write(name: str, tri: np.ndarray, colors: np.ndarray) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # Godot : faces avant dans le sens horaire vu de l'extérieur (le repère
    # du jeu garde l'orientation de la maquette).
    tri = tri[:, [0, 2, 1]]
    normals = smooth_normals(tri).reshape(-1, 3)
    pos = tri.reshape(-1, 3)
    col = np.repeat(np.clip(colors, 0.0, 1.0), 3, axis=0)
    # Sommets indexés : mêmes position, normale et couleur.
    key = np.concatenate([np.round(pos, 3), np.round(normals, 2), np.round(col, 2)], axis=1)
    _, first, inverse = np.unique(key, axis=0, return_index=True, return_inverse=True)
    inverse = inverse.reshape(-1)
    with open(OUT / f"{name}.bin", "wb") as f:
        f.write(struct.pack("<II", len(first), len(inverse)))
        f.write(pos[first].astype("<f4").tobytes())
        f.write(normals[first].astype("<f4").tobytes())
        f.write(col[first].astype("<f4").tobytes())
        f.write(inverse.astype("<u4").tobytes())
    lo, hi = pos.min(axis=0), pos.max(axis=0)
    print(f"{name}: {len(tri)} triangles, {len(first)} sommets, {np.round(lo, 2)} .. {np.round(hi, 2)}")


def main() -> None:
    src = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_STL
    tri = align(load_stl(src))
    parts = split(tri)
    debug = {}
    for name, part in parts.items():
        # Visibilité en cache (longue à calculer) tant que la découpe ne
        # change pas.
        cache = OUT / f"visible_{name}.npy"
        keep = np.load(cache) if cache.exists() else None
        if keep is None or len(keep) != len(part):
            keep = visible(part)
            OUT.mkdir(parents=True, exist_ok=True)
            np.save(cache, keep)
        part = part[keep]
        if name == "hull":
            part, colors = paint(part, paint_hull)
            pivot = np.zeros(3)
        elif name == "lift":
            part, colors = paint(part, plain(WHITE))
            pivot = np.array([(LIFT[0] + LIFT[1]) * 0.5, 0.0, LIFT[3]])
        else:
            i = int(name.split("_")[1])
            px, pz, _ = PODS[i // 2]
            side = 1.0 if i % 2 == 0 else -1.0
            hinge = np.array([px, side * POD_Y, pz])
            if name.startswith("pod"):
                part, colors = paint(part, lambda c, n, px=px, py=side * POD_Y: paint_pod(c, n, px, py))
                pivot = hinge
            elif name.startswith("legs"):
                part, colors = paint(part, plain(GREY))
                pivot = hinge
            else:
                part, colors = paint(part, plain(WHITE))
                pivot = np.array([px, side * ARM_ROOT, pz])
        debug[name] = (part, colors)
        write(name, to_game(part, pivot), colors)
    np.savez_compressed(OUT / "debug.npz", **{f"{k}_tri": v[0] for k, v in debug.items()}, **{f"{k}_col": v[1] for k, v in debug.items()})


if __name__ == "__main__":
    main()
