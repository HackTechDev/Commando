"""Décor de ville ajouté à une carte existante, sans toucher au reste.

`DecorKit` décrit le décor (rues, trottoirs, pelouses, immeubles, voitures
garées ou qui circulent, passants, lampadaires, arbres, mobilier urbain) ;
`apply()` l'insère dans la scène. Tout ce qu'il ajoute vit sous trois
nœuds (`NavigationRegion3D/City` pour ce qui arrête la marche et entre dans
la navigation, `City` pour le décor sans collision, `CityLamps`) et dans
des ressources `dk_*` : relancer le script remplace le décor précédent.

Repère de `mapkit` : x vers l'est, z vers le sud, cap en degrés (0 = nord).
Textures : chemins relatifs au dossier externe (`assets/TEXTURES.md`).
"""
import math
import os
import re

from mapkit import ROOT, tf

PREFIX = "dk_"
CONTAINERS = ("NavigationRegion3D/City", "City", "CityLamps")


class DecorKit:
    def __init__(self, scene):
        self.path = os.path.join(ROOT, scene.replace("res://", ""))
        self.ext = {}
        self.subs = {}
        self.nav = []
        self.decor = []
        self.lamps = []
        self.instances = {}
        self.count = {}
        self.ground = None
        self.camera_bounds = None

    # --- Ressources -------------------------------------------------------------

    def script(self, path):
        ident = PREFIX + os.path.splitext(os.path.basename(path))[0]
        self.ext[ident] = ("Script", path)
        return f'ExtResource("{ident}")'

    def sub(self, ident, text):
        ident = PREFIX + ident
        if ident not in self.subs:
            self.subs[ident] = text.replace("@", ident)
        return f'SubResource("{ident}")'

    def color_mat(self, name, color, emission=None, metallic=0.0, rough=0.9):
        extra = f"\nmetallic = {metallic}" if metallic else ""
        if emission:
            extra += f"\nemission_enabled = true\nemission = Color({emission[0]}, {emission[1]}, {emission[2]}, 1)\nemission_energy_multiplier = 1.5"
        return self.sub("mat_" + name, f'[sub_resource type="StandardMaterial3D" id="@"]\nalbedo_color = Color({color[0]}, {color[1]}, {color[2]}, 1)\nroughness = {rough}{extra}\n')

    def tex_mat(self, texture, scale=0.25, tint=(1, 1, 1)):
        name = "tex_" + re.sub(r"[^a-z0-9]", "_", texture.lower())
        name += "_%d" % int(scale * 100)
        if tint != (1, 1, 1):
            name += "_%d%d%d" % tuple(int(c * 9) for c in tint)
        return self.sub(name, f'[sub_resource type="StandardMaterial3D" id="@"]\nalbedo_color = Color({tint[0]}, {tint[1]}, {tint[2]}, 1)\nroughness = 0.95\n'
                        f'uv1_scale = Vector3({scale}, {scale}, {scale})\nuv1_triplanar = true\nuv1_world_triplanar = true\ntexture_filter = 5\n'
                        f'metadata/albedo_source = "{texture}"\n')

    def box_mesh(self, material):
        key = material.split('"')[1][len(PREFIX):]
        return self.sub("box_" + key, f'[sub_resource type="BoxMesh" id="@"]\nmaterial = {material}\n')

    def name(self, base):
        self.count[base] = self.count.get(base, 0) + 1
        return f"{base}{self.count[base]}"

    # --- Formes -----------------------------------------------------------------

    def box(self, x, z, sx, sy, sz, material, y=0.0, facing=0.0, base="Box", parent="City"):
        """Pavé de décor (sans collision) posé à `y` : largeur `sx` (x local),
        hauteur `sy`, profondeur `sz`."""
        a = math.radians(facing)
        c, s = math.cos(a), math.sin(a)
        self.instance(self.box_mesh(material), (c * sx, 0, -s * sz, 0, sy, 0, s * sx, 0, c * sz), (x, y + sy / 2, z))

    def instance(self, mesh, rows, origin):
        """Une instance de `mesh` dans le décor regroupé (`MultiMesh`) :
        `rows`, la base ligne par ligne ; `origin`, la position."""
        self.instances.setdefault(mesh, []).append((rows, origin))

    def solid(self, x, z, sx, sy, sz, material, y=0.0, facing=0.0, base="Block"):
        """Pavé solide (arrête la marche, la vue et les balles, comme un mur)."""
        a = math.radians(facing)
        c, s = math.cos(a), math.sin(a)
        r = lambda v: f"{round(v, 4):g}"
        name = self.name(base)
        shape = self.sub(f"shape_{sx:g}_{sy:g}_{sz:g}".replace(".", "_"), f'[sub_resource type="BoxShape3D" id="@"]\nsize = Vector3({sx:g}, {sy:g}, {sz:g})\n')
        self.nav.append(f'[node name="{name}" type="StaticBody3D" parent="NavigationRegion3D/City"]\n'
                        f'transform = Transform3D({r(c)}, 0, {r(-s)}, 0, 1, 0, {r(s)}, 0, {r(c)}, {x:g}, {y + sy / 2:g}, {z:g})\ncollision_layer = 2\ncollision_mask = 0')
        self.nav.append(f'[node name="Shape" type="CollisionShape3D" parent="NavigationRegion3D/City/{name}"]\nshape = {shape}')
        self.nav.append(f'[node name="Mesh" type="MeshInstance3D" parent="NavigationRegion3D/City/{name}"]\n'
                        f'transform = Transform3D({sx:g}, 0, 0, 0, {sy:g}, 0, 0, 0, {sz:g}, 0, 0, 0)\nmesh = {self.box_mesh(material)}')

    def strip(self, a, b, width, material, y=0.012, base="Strip"):
        """Bande plate de `a` à `b` (x, z), prolongée d'une demi-largeur."""
        (x1, z1), (x2, z2) = a, b
        length = math.hypot(x2 - x1, z2 - z1) + width
        facing = math.degrees(math.atan2(x2 - x1, -(z2 - z1)))
        self.box((x1 + x2) / 2, (z1 + z2) / 2, width, 0.02, length, material, y=y, facing=facing, base=base)

    # --- Ville ------------------------------------------------------------------

    def road(self, a, b, width=8.0, dashes=True, sidewalk=3.0):
        """Rue : chaussée, ligne médiane en tirets, trottoirs de part et d'autre."""
        asphalt = self.tex_mat("tex_ctp1/asphalt_b_1.jpg", 0.2, (0.62, 0.62, 0.64))
        pave = self.tex_mat("tex_ctp1/tiles_g_1.jpg", 0.4, (0.85, 0.85, 0.82))
        self.strip(a, b, width, asphalt, y=0.014, base="Road")
        (x1, z1), (x2, z2) = a, b
        length = math.hypot(x2 - x1, z2 - z1)
        ux, uz = (x2 - x1) / length, (z2 - z1) / length
        nx, nz = -uz, ux
        if sidewalk > 0:
            off = width / 2 + sidewalk / 2
            for k in (-1, 1):
                self.strip((x1 + nx * off * k, z1 + nz * off * k), (x2 + nx * off * k, z2 + nz * off * k), sidewalk, pave, y=0.01, base="Sidewalk")
                # Bordure.
                kerb = width / 2 + 0.1
                self.strip((x1 + nx * kerb * k, z1 + nz * kerb * k), (x2 + nx * kerb * k, z2 + nz * kerb * k), 0.22, self.color_mat("kerb", (0.62, 0.61, 0.58)), y=0.02, base="Kerb")
        if dashes:
            paint = self.color_mat("paint", (0.88, 0.86, 0.78))
            facing = math.degrees(math.atan2(ux, -uz))
            t = 3.0
            while t < length - 2.0:
                self.box(x1 + ux * t, z1 + uz * t, 0.18, 0.02, 2.4, paint, y=0.02, facing=facing, base="Dash")
                t += 6.0

    def crosswalk(self, x, z, facing, width=8.0, depth=3.0):
        """Passage piéton : bandes blanches en travers de la chaussée
        (`facing` : sens de la rue)."""
        paint = self.color_mat("paint", (0.88, 0.86, 0.78))
        a = math.radians(facing)
        ux, uz = math.cos(a), math.sin(a)
        n = int(width / 1.0)
        for i in range(n):
            o = -width / 2 + 0.5 + i
            if i % 2 == 0:
                self.box(x + ux * o, z + uz * o, 0.5, 0.02, depth, paint, y=0.021, facing=facing, base="Zebra")

    def area(self, x, z, sx, sz, texture, scale=0.25, tint=(1, 1, 1), y=0.008):
        """Surface plate (pelouse, parking, place) centrée en (x, z)."""
        self.box(x, z, sx, 0.02, sz, self.tex_mat(texture, scale, tint), y=y, base="Area")

    def parking_lines(self, x, z, count, facing=0.0, spacing=2.8, length=5.0):
        """Places de parking côte à côte (lignes au sol), alignées sur x local."""
        paint = self.color_mat("paint", (0.88, 0.86, 0.78))
        a = math.radians(facing)
        ux, uz = math.cos(a), math.sin(a)
        for i in range(count + 1):
            o = (i - count / 2) * spacing
            self.box(x + ux * o, z + uz * o, 0.14, 0.02, length, paint, y=0.022, facing=facing, base="Bay")

    def building(self, x, z, size, height=3.2, doors=(), windows=(), facing=0, texture="tex_ctp1/bricks_g_1.jpg", wall=(0.72, 0.66, 0.6), roof=(0.33, 0.3, 0.28)):
        """Bâtiment où l'on entre (`Building`). Portes (côté, décalage)."""
        script = self.script("res://scripts/props/building.gd")
        door_text = ", ".join(f"Vector3({d[0]}, {d[1]}, {d[2] if len(d) > 2 else 0})" for d in doors)
        window_text = ", ".join(f"Vector2({w[0]}, {w[1]})" for w in windows)
        self.nav.append(f'[node name="{self.name("Shop")}" type="Node3D" parent="NavigationRegion3D/City"]\ntransform = {tf(x, z, facing)}\nscript = {script}\n'
                        f'size = Vector2({size[0]:g}, {size[1]:g})\nwall_height = {height:g}\ndoors = Array[Vector3]([{door_text}])\n'
                        f'windows = Array[Vector2]([{window_text}])\nwall_color = Color({wall[0]}, {wall[1]}, {wall[2]}, 1)\n'
                        f'wall_texture = "{texture}"\nroof_color = Color({roof[0]}, {roof[1]}, {roof[2]}, 1)')

    def tower(self, x, z, storeys, size=(14, 10), doors=(), windows=(), facing=0, texture="tex_ctp1/concrete_g_1.jpg", wall=(0.62, 0.6, 0.56)):
        """Immeuble à étages (`Tower`), où l'on peut monter."""
        script = self.script("res://scripts/props/tower.gd")
        door_text = ", ".join(f"Vector3({d[0]}, {d[1]}, {d[2] if len(d) > 2 else 0})" for d in doors)
        window_text = ", ".join(f"Vector2({w[0]}, {w[1]})" for w in windows)
        self.nav.append(f'[node name="{self.name("Block")}" type="Node3D" parent="NavigationRegion3D/City"]\ntransform = {tf(x, z, facing)}\nscript = {script}\n'
                        f'storeys = {storeys}\nsize = Vector2({size[0]:g}, {size[1]:g})\ndoors = Array[Vector3]([{door_text}])\n'
                        f'windows = Array[Vector2]([{window_text}])\nwall_color = Color({wall[0]}, {wall[1]}, {wall[2]}, 1)\nwall_texture = "{texture}"')

    def highrise(self, x, z, sx, sz, height, texture="tex_ctp1/concrete_g_4.jpg", tint=(1, 1, 1), glass=(0.16, 0.2, 0.26), floor=3.4, facing=0.0, solid=True):
        """Immeuble de toile de fond : un bloc texturé, des bandeaux de
        fenêtres à chaque étage, un toit et des édicules. Solide (bloc de
        collision) s'il est à portée des unités."""
        wall = self.tex_mat(texture, 0.25, tint)
        if solid:
            self.solid(x, z, sx, height, sz, wall, facing=facing, base="Highrise")
        else:
            self.box(x, z, sx, height, sz, wall, facing=facing, base="Highrise")
        pane = self.color_mat("glass_%d%d%d" % tuple(int(c * 50) for c in glass), glass, metallic=0.5, rough=0.25)
        y = floor * 0.45
        while y + 1.4 < height - 0.6:
            self.box(x, z, sx + 0.08, 1.4, sz + 0.08, pane, y=y, facing=facing, base="Band")
            y += floor
        roof = self.color_mat("roof", (0.3, 0.3, 0.3))
        self.box(x, z, sx + 0.3, 0.4, sz + 0.3, roof, y=height, facing=facing, base="Cornice")
        hut = self.color_mat("hut", (0.5, 0.49, 0.46))
        self.box(x + sx * 0.2, z - sz * 0.15, min(4, sx * 0.3), 2.4, min(3, sz * 0.3), hut, y=height, facing=facing, base="RoofHut")
        self.box(x - sx * 0.25, z + sz * 0.2, 1.6, 1.2, 1.6, self.color_mat("hvac", (0.62, 0.63, 0.64), metallic=0.4), y=height, facing=facing, base="Hvac")

    def lamp(self, x, z):
        """Lampadaire (`StreetLamp`) : mât, crosse, ampoule, lumière."""
        post = self.sub("lamp_post", '[sub_resource type="CylinderMesh" id="@"]\nmaterial = ' + self.color_mat("lamp_metal", (0.22, 0.23, 0.24), metallic=0.6, rough=0.5) + '\ntop_radius = 0.06\nbottom_radius = 0.1\nheight = 4.6\nradial_segments = 8\n')
        bulb_mat = self.sub("bulb_mat", '[sub_resource type="StandardMaterial3D" id="@"]\nalbedo_color = Color(1, 0.85, 0.55, 1)\nemission_enabled = true\nemission = Color(1, 0.8, 0.5, 1)\nemission_energy_multiplier = 3.0\n')
        bulb = self.sub("bulb", f'[sub_resource type="SphereMesh" id="@"]\nmaterial = {bulb_mat}\nradius = 0.2\nheight = 0.3\n')
        name = self.name("Lamp")
        self.lamps.append(f'[node name="{name}" type="Node3D" parent="CityLamps"]\ntransform = {tf(x, z)}')
        self.lamps.append(f'[node name="Post" type="MeshInstance3D" parent="CityLamps/{name}"]\ntransform = {tf(0, 0, y=2.3)}\nmesh = {post}')
        self.lamps.append(f'[node name="Bulb" type="MeshInstance3D" parent="CityLamps/{name}"]\ntransform = {tf(0, 0, y=4.55)}\nmesh = {bulb}')
        self.lamps.append(f'[node name="Light" type="OmniLight3D" parent="CityLamps/{name}"]\ntransform = {tf(0, 0, y=4.4)}\n'
                          'light_color = Color(1, 0.8, 0.52, 1)\nlight_energy = 2.2\nomni_range = 10.0\nomni_attenuation = 1.4')


    def lamp_row(self, a, b, step=16.0, avoid=()):
        """Lampadaires de `a` à `b`, sauf à moins de r m d'un point
        (x, z, r) d'`avoid` (caméra de cinématique, par exemple)."""
        (x1, z1), (x2, z2) = a, b
        length = math.hypot(x2 - x1, z2 - z1)
        n = max(1, int(length / step))
        for i in range(n + 1):
            t = i / n
            x, z = x1 + (x2 - x1) * t, z1 + (z2 - z1) * t
            if not any(math.hypot(x - ax, z - az) < r for ax, az, r in avoid):
                self.lamp(x, z)

    def tree(self, x, z, scale=1.0, kind=0):
        """Arbre (décor) : tronc et houppier en boules."""
        bark = self.tex_mat("tex_ctp1/bark_b_1.jpg", 0.6)
        trunk = self.sub("trunk", f'[sub_resource type="CylinderMesh" id="@"]\nmaterial = {bark}\ntop_radius = 0.14\nbottom_radius = 0.22\nheight = 1.0\nradial_segments = 8\n')
        greens = [(0.25, 0.42, 0.2), (0.3, 0.46, 0.22), (0.22, 0.36, 0.2)]
        leaves = self.tex_mat("tex_nature/hedge001.jpg", 0.5, greens[kind % 3])
        crown = self.sub("crown_%d" % (kind % 3), f'[sub_resource type="SphereMesh" id="@"]\nmaterial = {leaves}\nradius = 1.0\nheight = 1.7\nradial_segments = 10\nrings = 6\n')
        h = 3.0 * scale
        a = math.radians((x * 37 + z * 11) % 360)
        c, sn = math.cos(a), math.sin(a)
        self.instance(trunk, (1, 0, 0, 0, h, 0, 0, 0, 1), (x, h / 2, z))
        for dx, dy, dz, s in [(0, 1.0, 0, 1.6), (0.7, 0.6, 0.4, 1.1), (-0.6, 0.7, -0.4, 1.2)]:
            s *= scale
            ox, oz = (dx * c - dz * sn) * scale, (dx * sn + dz * c) * scale
            self.instance(crown, (s, 0, 0, 0, s, 0, 0, 0, s), (x + ox, h + dy * scale, z + oz))

    def cypress(self, x, z, scale=1.0):
        """Cyprès (décor) : tronc court, houppier en fuseau."""
        bark = self.tex_mat("tex_ctp1/bark_b_1.jpg", 0.6)
        trunk = self.sub("trunk", f'[sub_resource type="CylinderMesh" id="@"]\nmaterial = {bark}\ntop_radius = 0.14\nbottom_radius = 0.22\nheight = 1.0\nradial_segments = 8\n')
        leaves = self.tex_mat("tex_nature/hedge001.jpg", 0.5, (0.2, 0.3, 0.18))
        crown = self.sub("crown_cypress", f'[sub_resource type="SphereMesh" id="@"]\nmaterial = {leaves}\nradius = 1.0\nheight = 2.0\nradial_segments = 10\nrings = 8\n')
        self.instance(trunk, (1, 0, 0, 0, 1.2 * scale, 0, 0, 0, 1), (x, 0.6 * scale, z))
        self.instance(crown, (0.9 * scale, 0, 0, 0, 3.6 * scale, 0, 0, 0, 0.9 * scale), (x, 4.6 * scale, z))

    def palm(self, x, z, scale=1.0):
        """Palmier (décor) : stipe haut, palmes en disque."""
        bark = self.tex_mat("tex_ctp1/bark_b_1.jpg", 0.6, (0.8, 0.7, 0.55))
        trunk = self.sub("trunk", f'[sub_resource type="CylinderMesh" id="@"]\nmaterial = {bark}\ntop_radius = 0.14\nbottom_radius = 0.22\nheight = 1.0\nradial_segments = 8\n')
        leaves = self.tex_mat("tex_nature/hedge001.jpg", 0.5, (0.35, 0.5, 0.22))
        crown = self.sub("crown_palm", f'[sub_resource type="SphereMesh" id="@"]\nmaterial = {leaves}\nradius = 1.0\nheight = 2.0\nradial_segments = 12\nrings = 6\n')
        h = 5.5 * scale
        self.instance(trunk, (0.8, 0, 0, 0, h, 0, 0, 0, 0.8), (x, h / 2, z))
        self.instance(crown, (2.1 * scale, 0, 0, 0, 0.9 * scale, 0, 0, 0, 2.1 * scale), (x, h, z))

    def stone_wall(self, a, b, height=1.3, thickness=0.5):
        """Mur de pierre bas (abri, arrête la marche) de `a` à `b`."""
        (x1, z1), (x2, z2) = a, b
        length = math.hypot(x2 - x1, z2 - z1)
        facing = math.degrees(math.atan2(z2 - z1, x2 - x1))
        self.solid((x1 + x2) / 2, (z1 + z2) / 2, length, height, thickness, self.tex_mat("tex_ctp1/rocks_w_1.jpg", 0.5, (0.85, 0.8, 0.7)), facing=facing, base="StoneWall")

    def hill(self, x, z, radius, height, plateau=6.0, texture="tex_nature/dirt002.png", color=(0.58, 0.55, 0.44)):
        """Colline de toile de fond (`Hill`), hors de la navigation."""
        script = self.script("res://scripts/props/hill.gd")
        self.decor.append(f'[node name="{self.name("Hill")}" type="Node3D" parent="City"]\ntransform = {tf(x, z)}\nscript = {script}\n'
                          f'radius = {radius:g}\nplateau = {plateau:g}\nheight = {height:g}\ncolor = Color({color[0]}, {color[1]}, {color[2]}, 1)\ntexture = "{texture}"')

    def pole(self, x, z, facing=0.0):
        """Poteau électrique en bois et sa traverse."""
        wood = self.color_mat("pole", (0.35, 0.27, 0.2))
        self.box(x, z, 0.25, 8.0, 0.25, wood, base="Pole")
        self.box(x, z, 2.4, 0.18, 0.18, wood, y=7.3, facing=facing, base="Pole")

    def container(self, x, z, facing=0.0, level=0, color=(0.6, 0.2, 0.15), length=6.0):
        """Conteneur maritime (solide), posé au niveau `level` d'une pile."""
        name = "container_%d%d%d" % tuple(int(c * 9) for c in color)
        mat = self.sub("mat_" + name, f'[sub_resource type="StandardMaterial3D" id="@"]\nalbedo_color = Color({color[0]}, {color[1]}, {color[2]}, 1)\nroughness = 0.8\nmetallic = 0.3\n'
                       'uv1_scale = Vector3(0.5, 0.5, 0.5)\nuv1_triplanar = true\nuv1_world_triplanar = true\ntexture_filter = 5\nmetadata/albedo_source = "tex_ctp1/metal_g_3.jpg"\n')
        self.solid(x, z, length, 2.6, 2.44, mat, y=level * 2.6, facing=facing, base="Container")

    def tank(self, x, z, radius, height, color=(0.72, 0.72, 0.7)):
        """Cuve cylindrique (solide : bloc carré inscrit pour la collision)."""
        mat = self.color_mat("tank_%d%d%d" % tuple(int(c * 9) for c in color), color, metallic=0.5, rough=0.5)
        mesh = self.sub("tank_mesh_%d" % int(radius * 10), f'[sub_resource type="CylinderMesh" id="@"]\nmaterial = {mat}\ntop_radius = {radius}\nbottom_radius = {radius}\nheight = 1.0\nradial_segments = 24\n')
        self.instance(mesh, (1, 0, 0, 0, height, 0, 0, 0, 1), (x, height / 2, z))
        hidden = self.color_mat("tank_core", color)
        self.solid(x, z, radius * 1.4, height, radius * 1.4, hidden, base="TankCore")

    def bench(self, x, z, facing=0):
        wood = self.color_mat("wood", (0.45, 0.3, 0.18))
        iron = self.color_mat("iron", (0.18, 0.18, 0.19), metallic=0.5)
        a = math.radians(facing)
        bx, bz = -math.sin(a) * 0.25, math.cos(a) * 0.25
        self.box(x, z, 1.8, 0.08, 0.45, wood, y=0.42, facing=facing, base="Bench")
        self.box(x + bx, z + bz, 1.8, 0.45, 0.07, wood, y=0.5, facing=facing, base="Bench")
        for o in (-0.75, 0.75):
            self.box(x + math.cos(a) * o, z + math.sin(a) * o, 0.07, 0.42, 0.45, iron, facing=facing, base="Bench")

    def bin(self, x, z):
        self.box(x, z, 0.5, 0.9, 0.5, self.color_mat("bin", (0.2, 0.32, 0.22), metallic=0.3), base="Bin")

    def dumpster(self, x, z, facing=0):
        self.solid(x, z, 2.0, 1.3, 1.1, self.color_mat("dumpster", (0.18, 0.34, 0.26), metallic=0.3), facing=facing, base="Dumpster")

    def planter(self, x, z, sx=2.4, sz=1.0, facing=0):
        """Jardinière (bac de béton et haie basse) : solide, à hauteur d'abri."""
        self.solid(x, z, sx, 0.55, sz, self.tex_mat("tex_ctp1/concrete_g_5.jpg", 0.5), facing=facing, base="Planter")
        self.box(x, z, sx - 0.2, 0.45, sz - 0.2, self.tex_mat("tex_nature/hedge001.jpg", 0.8, (0.6, 0.8, 0.55)), y=0.55, facing=facing, base="Hedge")

    def shelter(self, x, z, facing=0):
        """Abribus : toit, paroi vitrée, banc."""
        a = math.radians(facing)
        bx, bz = -math.sin(a) * 0.7, math.cos(a) * 0.7
        frame = self.color_mat("iron", (0.18, 0.18, 0.19), metallic=0.5)
        glass = self.color_mat("shelter_glass", (0.55, 0.65, 0.7), metallic=0.3, rough=0.2)
        self.box(x, z, 3.6, 0.12, 1.7, frame, y=2.4, facing=facing, base="Shelter")
        self.box(x + bx, z + bz, 3.5, 2.3, 0.05, glass, y=0.1, facing=facing, base="Shelter")
        for o in (-1.75, 1.75):
            self.box(x + math.cos(a) * o + bx, z + math.sin(a) * o + bz, 0.08, 2.4, 0.08, frame, facing=facing, base="Shelter")
        self.box(x + math.cos(a) * 1.75, z + math.sin(a) * 1.75, 0.05, 2.0, 1.2, self.color_mat("poster", (0.75, 0.45, 0.2), emission=(0.3, 0.15, 0.05)), y=0.3, facing=facing, base="Poster")
        self.bench(x + bx * 0.5, z + bz * 0.5, facing)

    def kiosk(self, x, z, facing=0, color=(0.2, 0.35, 0.25)):
        """Kiosque à journaux : solide, auvent."""
        self.solid(x, z, 2.6, 2.4, 2.0, self.color_mat("kiosk_%d%d%d" % tuple(int(c * 9) for c in color), color), facing=facing, base="Kiosk")
        self.box(x, z, 3.2, 0.15, 2.6, self.color_mat("awning", (0.7, 0.18, 0.15)), y=2.45, facing=facing, base="Awning")

    def awning(self, x, z, width, facing, color=(0.7, 0.18, 0.15), y=2.6):
        """Auvent de boutique contre une façade (`facing` : vers la rue)."""
        a = math.radians(facing)
        self.box(x + math.sin(a) * 0.7, z - math.cos(a) * 0.7, width, 0.1, 1.4, self.color_mat("awning_%d%d%d" % tuple(int(c * 9) for c in color), color), y=y, facing=facing, base="Awning")

    def sign(self, x, z, width, facing, color=(0.15, 0.3, 0.6), y=3.0):
        """Enseigne lumineuse plaquée sur une façade."""
        self.box(x, z, width, 0.7, 0.12, self.color_mat("sign_%d%d%d" % tuple(int(c * 9) for c in color), color, emission=tuple(c * 0.6 for c in color)), y=y, facing=facing, base="Sign")

    def hydrant(self, x, z):
        self.box(x, z, 0.28, 0.7, 0.28, self.color_mat("hydrant", (0.7, 0.12, 0.1), metallic=0.3), base="Hydrant")

    def bollards(self, a, b, step=1.6):
        (x1, z1), (x2, z2) = a, b
        n = max(1, int(math.hypot(x2 - x1, z2 - z1) / step))
        for i in range(n + 1):
            t = i / n
            self.box(x1 + (x2 - x1) * t, z1 + (z2 - z1) * t, 0.18, 0.9, 0.18, self.color_mat("iron", (0.18, 0.18, 0.19), metallic=0.5), base="Bollard")

    def parked_car(self, x, z, facing, seed):
        """Voiture garée (`TrafficCar` sans tracé) : solide, abrite."""
        script = self.script("res://scripts/props/traffic_car.gd")
        self.nav.append(f'[node name="{self.name("Parked")}" type="AnimatableBody3D" parent="NavigationRegion3D/City"]\n'
                        f'transform = {tf(x, z, facing)}\nscript = {script}\nlook_seed = {seed}')

    def traffic(self, loop, count, lane=2.0, radius=5.0, cruise=7.0):
        """Voitures qui roulent en boucle (voir `MapBuilder.traffic`)."""
        from mapkit import MapBuilder
        m = MapBuilder.__new__(MapBuilder)
        m._ext, m._ext_ids, m._count, m.decor = [], {}, dict(self.count), []
        m.traffic(loop, count, lane=lane, radius=radius, cruise=cruise)
        self.count["Car"] = m._count.get("Car", 0)
        script = self.script("res://scripts/props/traffic_car.gd")
        for text in m.decor:
            self.decor.append(re.sub(r'ExtResource\("[^"]*"\)', script, text).replace('parent="Decor"', 'parent="City"'))

    def passersby(self, points, count, loop=False, dress="casual", speed=1.3):
        from mapkit import MapBuilder
        m = MapBuilder.__new__(MapBuilder)
        m._ext, m._ext_ids, m._count, m.decor = [], {}, dict(self.count), []
        m.passersby(points, count, loop=loop, dress=dress, speed=speed)
        self.count["Passerby"] = m._count.get("Passerby", 0)
        script = self.script("res://scripts/props/passerby.gd")
        for text in m.decor:
            self.decor.append(re.sub(r'ExtResource\("[^"]*"\)', script, text).replace('parent="Decor"', 'parent="City"'))

    def bush(self, x, z, sx=3.0, sz=2.4):
        """Buisson où cacher un corps (`HidingSpot`)."""
        script = self.script("res://scripts/props/hiding_spot.gd")
        self.decor.append(f'[node name="{self.name("Bush")}" type="Node3D" parent="City"]\ntransform = {tf(x, z)}\nscript = {script}\nsize = Vector2({sx:g}, {sz:g})')

    def crate(self, x, z, y=0.0, dirty=False):
        scene = PREFIX + "crate"
        self.ext[scene] = ("PackedScene", "res://scenes/props/crate.tscn")
        skin = '\nskin = "tex_base/ecrate_drty-fmtl3.jpg"' if dirty else ""
        self.nav.append(f'[node name="{self.name("Crate")}" parent="NavigationRegion3D/City" instance=ExtResource("{scene}")]\ntransform = {tf(x, z, y=y)}{skin}')

    def low_wall(self, x, z, facing=0):
        scene = PREFIX + "low_wall"
        self.ext[scene] = ("PackedScene", "res://scenes/props/low_wall.tscn")
        self.nav.append(f'[node name="{self.name("LowWall")}" parent="NavigationRegion3D/City" instance=ExtResource("{scene}")]\ntransform = {tf(x, z, facing)}')

    # --- Écriture ---------------------------------------------------------------

    def apply(self):
        text = open(self.path, encoding="utf-8").read()
        head, _, body = text.partition("\n[node ")
        body = "[node " + body
        # Ancien décor : ressources dk_* et nœuds des conteneurs.
        head = re.sub(r'\[ext_resource [^\n]*id="%s[^"]*"\]\n' % PREFIX, "", head)
        head = re.sub(r'\[sub_resource [^\n]*id="%s[^"]*"\]\n(?:[^\[\n][^\n]*\n|\n(?!\[))*' % PREFIX, "", head)
        blocks = re.split(r"\n(?=\[node )", body)
        keep = []
        for block in blocks:
            m = re.match(r'\[node name="([^"]*)"[^\n]*?(?: parent="([^"]*)")?', block)
            parent = re.search(r' parent="([^"]*)"', block.split("\n", 1)[0])
            parent = parent.group(1) if parent else ""
            full = (parent + "/" + m.group(1)) if parent and parent != "." else m.group(1)
            if any(full == c or full.startswith(c + "/") for c in CONTAINERS):
                continue
            keep.append(block.rstrip("\n"))
        # Ressources nouvelles.
        ext_lines = "".join(f'[ext_resource type="{t}" path="{p}" id="{i}"]\n' for i, (t, p) in self.ext.items())
        last_ext = list(re.finditer(r'^\[ext_resource [^\n]*\n', head, re.M))[-1]
        head = head[:last_ext.end()] + ext_lines + head[last_ext.end():]
        multimesh_subs = self._multimesh_subs()
        head = head.rstrip("\n") + "\n\n" + "\n".join(list(self.subs.values()) + multimesh_subs)
        nodes = ['[node name="City" type="Node3D" parent="NavigationRegion3D"]'] + self.nav
        nodes += ['[node name="City" type="Node3D" parent="."]'] + self._multimeshes(head) + self.decor
        nodes += ['[node name="CityLamps" type="Node3D" parent="."]'] + self.lamps
        # Insertion avant les unités (le décor et la navigation existent déjà).
        index = next(i for i, b in enumerate(keep) if b.startswith('[node name="Units"'))
        keep = keep[:index] + nodes + keep[index:]
        body = "\n\n".join(keep) + "\n"
        if self.ground:
            body = self._resize_ground(head, body)
            head = self._head
        if self.camera_bounds:
            x0, z0, x1, z1 = self.camera_bounds
            body = re.sub(r'(\[node name="CameraRig"[^\n]*\n(?:[^\[\n][^\n]*\n)*?)bounds = AABB\([^)]*\)', lambda mm: mm.group(1) + f"bounds = AABB({x0}, 0, {z0}, {x1 - x0}, 0, {z1 - z0})", body, count=1)
        text = re.sub(r"\[gd_scene load_steps=\d+ ", "[gd_scene ", head.rstrip("\n") + "\n\n" + body)
        open(self.path, "w", encoding="utf-8").write(text)
        print(os.path.relpath(self.path, ROOT), len(self.nav), "nœuds solides,", len(self.decor), "de décor,", len(self.lamps) // 4, "lampadaires")

    def _multimesh_subs(self):
        """Un `MultiMesh` par maillage : toutes ses instances."""
        subs = []
        for i, (mesh, items) in enumerate(self.instances.items()):
            values = []
            for rows, origin in items:
                for k in range(3):
                    values += [rows[k * 3], rows[k * 3 + 1], rows[k * 3 + 2], origin[k]]
            buffer = ", ".join(f"{round(v, 4):g}" for v in values)
            subs.append(f'[sub_resource type="MultiMesh" id="{PREFIX}multimesh_{i}"]\ntransform_format = 1\ninstance_count = {len(items)}\n'
                        f'mesh = {mesh}\nbuffer = PackedFloat32Array({buffer})\n')
        return subs

    def _multimeshes(self, _head):
        return [f'[node name="Meshes{i}" type="MultiMeshInstance3D" parent="City"]\nmultimesh = SubResource("{PREFIX}multimesh_{i}")'
                for i in range(len(self.instances))]

    def _resize_ground(self, head, body):
        """Sol de navigation agrandi à `ground` (x, z) m."""
        sx, sz = self.ground
        head = re.sub(r'(\[sub_resource type="BoxShape3D" id="ground_shape"\]\nsize = )Vector3\([^)]*\)', lambda m: m.group(1) + f"Vector3({sx}, 1, {sz})", head)
        head = re.sub(r'(\[sub_resource type="BoxMesh" id="ground_mesh"\]\n(?:[^\[\n][^\n]*\n)*?size = )Vector3\([^)]*\)', lambda m: m.group(1) + f"Vector3({sx}, 1, {sz})", head)
        self._head = head
        return body
