"""Cinématique d'ouverture recopiée d'une carte à une autre (ou écrite à part : `install`).

`copy_intro(source, cible, place, lignes)` reprend le nœud `IntroCinematic`
d'une carte (trajet, plans de caméra, réglages), le pose en `place` (une
`Transform3D` en texte : sa rampe, côté +Z local, vers l'équipe) et
remplace les répliques. Les ressources nécessaires (scripts, sous-titres)
sont ajoutées ; une ancienne cinématique de la cible est remplacée.
Ensuite, on ajuste plans et répliques dans l'éditeur ou par script, et on
vérifie par un rendu (pas de décor devant les caméras ni sur le trajet).
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SCRIPTS = {
    "intro": "res://scripts/levels/intro_cinematic.gd",
    "cine_key": "res://scripts/levels/cinematic_key.gd",
    "cine_shot": "res://scripts/levels/cinematic_shot.gd",
    "cine_line": "res://scripts/resources/cinematic_line.gd",
}


def _file(scene):
    return os.path.join(ROOT, scene.replace("res://", ""))


def _uid(path):
    uid_file = _file(path) + ".uid"
    return open(uid_file).read().strip() if os.path.exists(uid_file) else ""


def _block(text):
    """Le nœud IntroCinematic et ses descendants (jusqu'au nœud suivant hors de lui)."""
    start = text.index('[node name="IntroCinematic"')
    rest = re.finditer(r'\n\[node [^\n]*\]', text[start + 1:])
    end = len(text)
    for m in rest:
        found = re.search(r' parent="([^"]*)"', m.group(0))
        parent = found.group(1) if found else ""
        if not parent.startswith("IntroCinematic"):
            end = start + 1 + m.start()
            break
    return start, end


def _mirror(block):
    """Le bloc en miroir gauche-droite (x local inversé) : trajet, plans,
    cibles ; le nœud lui-même (sa place) est réglé à part."""
    def tf(m):
        v = [float(x) for x in m.group(1).split(",")]
        a, b, c, d, e, f, g, h, i, x, y, z = v
        out = [a, -b, -c, -d, e, f, -g, h, i, -x, y, z]
        return "Transform3D(%s)" % ", ".join(("%g" % n) if n != 0 else "0" for n in out)
    def vec(m):
        x, y, z = (float(n) for n in m.group(2).split(","))
        return "%s = Vector3(%g, %g, %g)" % (m.group(1), -x if x else 0, y, z)
    block = re.sub(r"Transform3D\(([^)]*)\)", tf, block)
    return re.sub(r"(aim_offset|aim_end_offset) = Vector3\(([^)]*)\)", vec, block)


def copy_intro(source, target, place, lines, mirror=False, **settings):
    """`lines` : [(début, fin, texte)] ; `mirror` : trajet et plans en
    miroir gauche-droite ; `settings` : propriétés du nœud (`title_text`,
    `ending`…, en texte tscn)."""
    src = open(_file(source), encoding="utf-8").read()
    s0, s1 = _block(src)
    block = re.sub(r" unique_id=\d+", "", src[s0:s1]).rstrip("\n") + "\n"
    block = re.sub(r'(\[node name="IntroCinematic" type="Node3D" parent="\."\]\n)transform = [^\n]*\n', r"\1", block, count=1)
    if mirror:
        block = _mirror(block)
    head = '[node name="IntroCinematic" type="Node3D" parent="."]\n'
    end = block.index("\n\n", len(head)) + 1 if "\n\n" in block else len(block)
    kept = [line for line in block[len(head):end].splitlines(True) if line.split(" = ")[0] not in settings]
    props = f"transform = {place}\n" + "".join(kept) + "".join(f"{key} = {value}\n" for key, value in settings.items())
    block = head + props + block[end:]
    install(target, block, lines)
    print(os.path.relpath(_file(target), ROOT), ": cinématique reprise de", os.path.basename(source))


def install(target, block, lines):
    """Pose le bloc `block` (texte tscn du nœud IntroCinematic et de ses
    enfants) dans la cible, avec ses répliques et les scripts voulus."""
    dst = open(_file(target), encoding="utf-8").read()
    ids = ", ".join(f'SubResource("cine_line_{i + 1}")' for i in range(len(lines)))
    block = re.sub(r"subtitles = Array\[ExtResource\(\"cine_line\"\)\]\(\[[^\]]*\]\)", f'subtitles = Array[ExtResource("cine_line")]([{ids}])', block)
    # Ancienne cinématique et anciennes répliques de la cible.
    if '[node name="IntroCinematic"' in dst:
        d0, d1 = _block(dst)
        dst = dst[:d0] + dst[d1:].lstrip("\n")
    dst = re.sub(r'\[sub_resource type="Resource" id="cine_line_\d+"\]\n(?:[^\[\n][^\n]*\n)*\n?', "", dst)
    # Scripts.
    for ident, path in SCRIPTS.items():
        if f'id="{ident}"' not in dst:
            uid = _uid(path)
            uid_text = ' uid="%s"' % uid if uid else ""
            line = f'[ext_resource type="Script"{uid_text} path="{path}" id="{ident}"]\n'
            last = list(re.finditer(r"^\[ext_resource [^\n]*\n", dst, re.M))[-1]
            dst = dst[:last.end()] + line + dst[last.end():]
    # Répliques, avant le premier nœud.
    subs = "".join(f'[sub_resource type="Resource" id="cine_line_{i + 1}"]\nscript = ExtResource("cine_line")\nstart = {a}\nend = {b}\ntext = "{t}"\n\n'
                   for i, (a, b, t) in enumerate(lines))
    first = dst.index("\n[node ") + 1
    dst = dst[:first] + subs + dst[first:]
    # Le nœud, juste avant le HUD.
    hud = dst.index('[node name="HUD"')
    dst = dst[:hud] + block + "\n" + dst[hud:]
    dst = re.sub(r"\[gd_scene load_steps=\d+ ", "[gd_scene ", dst)
    open(_file(target), "w", encoding="utf-8").write(dst)


def edit_shot(target, name, transform=None, origin=None, **props):
    """Retouche un plan (`IntroCinematic/Shots/<name>`) de la cible :
    `transform` entier, ou seulement sa place (`origin`, repère du nœud)."""
    path = _file(target)
    text = open(path, encoding="utf-8").read()
    head = f'[node name="{name}" type="Camera3D" parent="IntroCinematic/Shots"]\n'
    i = text.index(head) + len(head)
    j = text.index("\n[", i)
    body = text[i:j]
    if transform:
        body = re.sub(r"^transform = [^\n]*", f"transform = {transform}", body, flags=re.M)
    if origin:
        body = re.sub(r"^(transform = Transform3D\((?:[^,]*,){9})[^)]*\)",
                      lambda m: m.group(1) + " %g, %g, %g)" % origin, body, flags=re.M)
    for key, value in props.items():
        if re.search(rf"^{key} = ", body, re.M):
            body = re.sub(rf"^{key} = [^\n]*", f"{key} = {value}", body, flags=re.M)
        else:
            body = body.rstrip("\n") + f"\n{key} = {value}\n"
    open(path, "w", encoding="utf-8").write(text[:i] + body + text[j:])


if __name__ == "__main__":
    sys.exit("à importer depuis un script de carte (tools/intro/…)")
