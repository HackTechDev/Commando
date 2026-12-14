"""Redimensionne un modèle 3D Blender (agrandir ou réduire), et l'allège au besoin.

À lancer avec Blender, sans interface ; les options viennent après « -- » :

    B=$HOME/GRAPH3D/blender-5.2.1-linux-x64/blender
    $B -b modele.blend --python tools/blender/resize_model.py -- --info
    $B -b modele.blend --python tools/blender/resize_model.py -- --scale 0.5 --out petit.blend
    $B -b modele.blend --python tools/blender/resize_model.py -- --length 82 --out modele.glb
    $B -b modele.blend --python tools/blender/resize_model.py -- --length 82 --ratio 0.1 --out modele.glb

Taille (une seule des deux options) :
    --scale F      multiplie toutes les dimensions par F (0.5 : deux fois plus petit, 2 : deux fois plus grand) ;
    --length L     met la plus grande dimension du modèle à L mètres (le facteur est calculé).
Le redimensionnement se fait autour d'un point (`--pivot`) : `origin` (origine de la scène, par défaut),
`center` (centre du modèle) ou `base` (milieu du dessous : le modèle reste posé au même endroit).

Allègement (facultatif) :
    --ratio R      ne garde qu'environ la part R des faces (0.1 : dix fois moins), sur les maillages
                   de plus de `--min-faces` faces (2000 par défaut) ; modificateur « Decimate » ajouté
                   en fin de pile, appliqué à l'enregistrement.

Sortie :
    --out FICHIER  .blend (copie, l'original n'est pas touché), .glb ou .gltf (glTF pour Godot,
                   modificateurs appliqués, lumières et caméras exclues) ; sans --out, rien n'est écrit.
    --info         affiche seulement les dimensions et le nombre de faces.

Les dimensions et faces comptent les modificateurs (miroir, etc.), comme le rendu.
"""

import argparse
import sys

import bpy
from mathutils import Matrix, Vector


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="resize_model.py", description="Redimensionne un modèle Blender.")
    size = parser.add_mutually_exclusive_group()
    size.add_argument("--scale", type=float, help="facteur d'échelle (0.5 : moitié, 2 : double)")
    size.add_argument("--length", type=float, help="plus grande dimension voulue, en mètres")
    parser.add_argument("--pivot", choices=["origin", "center", "base"], default="origin",
                        help="point fixe du redimensionnement (défaut : origin)")
    parser.add_argument("--ratio", type=float, help="part des faces à garder (0 < R < 1)")
    parser.add_argument("--min-faces", type=int, default=2000, help="maillages allégés au-delà de ce nombre de faces")
    parser.add_argument("--out", help="fichier de sortie : .blend, .glb ou .gltf")
    parser.add_argument("--info", action="store_true", help="affiche les dimensions et les faces, sans rien changer")
    args = parser.parse_args(argv)
    if args.scale is not None and args.scale <= 0.0:
        parser.error("--scale doit être positif")
    if args.length is not None and args.length <= 0.0:
        parser.error("--length doit être positive")
    if args.ratio is not None and not 0.0 < args.ratio < 1.0:
        parser.error("--ratio doit être entre 0 et 1 (exclus)")
    if args.out and not args.out.lower().endswith((".blend", ".glb", ".gltf")):
        parser.error("--out : extension .blend, .glb ou .gltf attendue")
    return args


def mesh_objects() -> list:
    return [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.hide_render]


def bounds() -> tuple:
    """Boîte englobante (min, max) du modèle, modificateurs compris, dans le repère de la scène."""
    depsgraph = bpy.context.evaluated_depsgraph_get()
    low = Vector((float("inf"),) * 3)
    high = Vector((float("-inf"),) * 3)
    for obj in mesh_objects():
        evaluated = obj.evaluated_get(depsgraph)
        for corner in evaluated.bound_box:
            point = evaluated.matrix_world @ Vector(corner)
            low = Vector(map(min, low, point))
            high = Vector(map(max, high, point))
    return low, high


def face_count() -> int:
    depsgraph = bpy.context.evaluated_depsgraph_get()
    total = 0
    for obj in mesh_objects():
        evaluated = obj.evaluated_get(depsgraph)
        total += len(evaluated.data.polygons)
    return total


def report(title: str) -> None:
    low, high = bounds()
    size = high - low
    print("%s : %.2f × %.2f × %.2f m (X × Y × Z), plus grande dimension %.2f m, %d faces"
          % (title, size.x, size.y, size.z, max(size), face_count()))


def pivot_point(kind: str) -> Vector:
    if kind == "origin":
        return Vector((0.0, 0.0, 0.0))
    low, high = bounds()
    center = (low + high) * 0.5
    if kind == "base":
        center.z = low.z
    return center


def resize(factor: float, pivot: Vector) -> None:
    """Met tout le modèle à l'échelle `factor` autour de `pivot` : seuls les objets
    sans parent bougent, les enfants les suivent."""
    transform = Matrix.Translation(pivot) @ Matrix.Scale(factor, 4) @ Matrix.Translation(-pivot)
    for obj in bpy.context.scene.objects:
        if obj.parent is None:
            obj.matrix_world = transform @ obj.matrix_world
        # Portée des lumières : elle suit la taille du modèle.
        if obj.type == "LIGHT" and hasattr(obj.data, "shadow_soft_size"):
            obj.data.shadow_soft_size *= factor
    bpy.context.view_layer.update()


def decimate(ratio: float, min_faces: int) -> int:
    """Ajoute un « Decimate » en fin de pile aux gros maillages ; renvoie leur nombre."""
    depsgraph = bpy.context.evaluated_depsgraph_get()
    count = 0
    for obj in mesh_objects():
        faces = len(obj.evaluated_get(depsgraph).data.polygons)
        if faces <= min_faces:
            continue
        modifier = obj.modifiers.new(name="Allègement", type="DECIMATE")
        modifier.decimate_type = "COLLAPSE"
        # Les petits maillages au-dessus du seuil gardent au moins `min_faces` faces.
        modifier.ratio = max(ratio, min_faces / faces)
        count += 1
    bpy.context.view_layer.update()
    return count


def save(path: str) -> None:
    if path.lower().endswith(".blend"):
        bpy.ops.wm.save_as_mainfile(filepath=path, copy=True)
    else:
        bpy.ops.export_scene.gltf(
            filepath=path,
            export_format="GLB" if path.lower().endswith(".glb") else "GLTF_SEPARATE",
            export_apply=True,
            export_lights=False,
            export_cameras=False,
            use_visible=False,
            use_renderable=True,
        )
    print("Enregistré :", path)


def main() -> None:
    args = parse_args()
    report("Avant")
    if args.info:
        return
    factor = args.scale
    if args.length is not None:
        low, high = bounds()
        factor = args.length / max(high - low)
    if factor is not None and abs(factor - 1.0) > 1e-9:
        print("Facteur d'échelle : %.4f (pivot : %s)" % (factor, args.pivot))
        resize(factor, pivot_point(args.pivot))
    if args.ratio is not None:
        print("Allègement à %.0f %% : %d maillages" % (args.ratio * 100.0, decimate(args.ratio, args.min_faces)))
    report("Après")
    if args.out:
        save(args.out)
    else:
        print("Pas de --out : rien n'est écrit.")


main()
