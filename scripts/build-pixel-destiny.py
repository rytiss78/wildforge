"""Author the first pixel-Destiny model wave for Wildforge (PLAN-hd-pixel.md task 3).

Chunky, flat-shaded, low-poly models in the Destiny visual language: hard
silhouettes, clean armor shapes, one glowing Light accent each. Geometry is
faceted on purpose (per-face normals, duplicated verts) so the pixel textures
and the HD-pixel look read at game resolution. Textures come from the
pixeldestiny pack (nearest samplers). Conventions follow build-style-models.py.
"""
import json
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "native/assets/pixeldestiny/models"
OUT.mkdir(parents=True, exist_ok=True)
TAU = math.tau


def rgb_lin(h):
    vals = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in vals]


class Asset:
    def __init__(self, name):
        self.name = name
        self.doc = {"asset": {"version": "2.0", "generator": "Wildforge pixel-destiny wave"},
                    "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [],
                    "materials": [], "accessors": [], "bufferViews": [], "buffers": [],
                    "images": [{"uri": f"../{t}.png"} for t in ("pd_metal", "pd_armor", "pd_rock", "pd_veil")],
                    "textures": [{"source": i, "sampler": 0} for i in range(4)],
                    "samplers": [{"magFilter": 9729, "minFilter": 9728, "wrapS": 10497, "wrapT": 10497}]}
        self.data = bytearray()
        self.materials = {}
        self.triangles = 0

    def material(self, color, texture=None, emissive=None):
        key = (color, texture, tuple(emissive) if emissive else None)
        if key not in self.materials:
            mat = {"name": f"PD_{color}_{texture}_{emissive}", "doubleSided": False,
                   "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1] if texture else rgb_lin(color) + [1],
                                            "metallicFactor": 0, "roughnessFactor": 1}}
            if texture is not None:
                mat["pbrMetallicRoughness"]["baseColorTexture"] = {"index": texture}
            if emissive:
                mat["emissiveFactor"] = rgb_lin(emissive)
            self.materials[key] = len(self.doc["materials"])
            self.doc["materials"].append(mat)
        return self.materials[key]

    def accessor(self, values, kind, component=5126):
        flat = [x for row in values for x in row] if kind != "SCALAR" else values
        while len(self.data) % 4:
            self.data.append(0)
        start = len(self.data)
        fmt = "f" if component == 5126 else "I"
        self.data.extend(struct.pack("<" + fmt * len(flat), *flat))
        vi = len(self.doc["bufferViews"])
        self.doc["bufferViews"].append({"buffer": 0, "byteOffset": start, "byteLength": len(self.data) - start})
        acc = {"bufferView": vi, "componentType": component, "count": len(values), "type": kind}
        if kind == "VEC3":
            acc["min"] = [min(v[i] for v in values) for i in range(3)]
            acc["max"] = [max(v[i] for v in values) for i in range(3)]
        self.doc["accessors"].append(acc)
        return len(self.doc["accessors"]) - 1

    def node(self, name, parent=None, translation=None):
        n = len(self.doc["nodes"])
        entry = {"name": name}
        if translation:
            entry["translation"] = list(translation)
        self.doc["nodes"].append(entry)
        if parent is None:
            self.doc["scenes"][0]["nodes"].append(n)
        else:
            self.doc["nodes"][parent].setdefault("children", []).append(n)
        return n

    def solid(self, name, quads, color, texture=None, parent=None, emissive=None, uvs=None):
        """Flat-shaded solid: every quad/triangle gets duplicated verts and a
        per-face normal, so facets stay hard (the pixel look). `uvs` optionally
        supplies per-fan-triangle uv triples (radial textures need real centers)."""
        verts, uvs_out, tris = [], [], []
        for qi, quad in enumerate(quads):
            n = len(quad)
            for i in range(1, n - 1):
                tri = (0, i, i + 1)
                a, b, c = quad[tri[0]], quad[tri[1]], quad[tri[2]]
                tri_uvs = uvs[qi][i - 1] if uvs else ((0, 0), (1, 0), (1, 1))
                for k, p in enumerate((a, b, c)):
                    verts.append(p)
                    uvs_out.append(tri_uvs[k])
                tris.append((len(verts) - 3, len(verts) - 2, len(verts) - 1))
        # per-face normals over duplicated verts
        normals = [[0.0, 0.0, 0.0] for _ in verts]
        for t in tris:
            a, b, c = (verts[i] for i in t)
            nx, ny, nz = (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1]), \
                         (b[2] - a[2]) * (c[0] - a[0]) - (b[0] - a[0]) * (c[2] - a[2]), \
                         (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            for v in t:
                normals[v][0] += nx
                normals[v][1] += ny
                normals[v][2] += nz
        prim = {"attributes": {"POSITION": self.accessor(verts, "VEC3"),
                               "NORMAL": self.accessor(normals, "VEC3"),
                               "TEXCOORD_0": self.accessor(uvs_out, "VEC2")},
                "indices": self.accessor([x for t in tris for x in t], "SCALAR", 5125),
                "material": self.material(color, texture, emissive)}
        self.doc["meshes"].append({"name": name, "primitives": [prim]})
        n = self.node(name, parent)
        self.doc["nodes"][n]["mesh"] = len(self.doc["meshes"]) - 1
        self.triangles += len(tris)
        return n

    def save(self):
        self.doc["buffers"] = [{"byteLength": len(self.data)}]
        js = json.dumps(self.doc, separators=(",", ":")).encode()
        while len(js) % 4:
            js += b" "
        while len(self.data) % 4:
            self.data.append(0)
        total = 12 + 8 + len(js) + 8 + len(self.data)
        with (OUT / (self.name + ".glb")).open("wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, total))
            f.write(struct.pack("<II", len(js), 0x4E4F534A))
            f.write(js)
            f.write(struct.pack("<II", len(self.data), 0x004E4942))
            f.write(self.data)
        return {"asset": self.name, "triangles": self.triangles, "bytes": total}


def box(asset, name, c, s, color, texture=None, parent=None, emissive=None):
    x, y, z = c
    hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2
    p = [(x - hx, y - hy, z - hz), (x + hx, y - hy, z - hz), (x + hx, y + hy, z - hz), (x - hx, y + hy, z - hz),
         (x - hx, y - hy, z + hz), (x + hx, y - hy, z + hz), (x + hx, y + hy, z + hz), (x - hx, y + hy, z + hz)]
    quads = [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]]
    return asset.solid(name, [[p[i] for i in q] for q in quads], color, texture, parent, emissive)


def wedge(asset, name, c, s, color, texture=None, parent=None):
    """Sloped-top slab (pauldron / shoulder plate)."""
    x, y, z = c
    hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2
    p = [(x - hx, y - hy, z - hz), (x + hx, y - hy, z - hz), (x + hx, y + hy, z - hz), (x - hx, y + hy, z - hz),
         (x - hx, y - hy, z + hz), (x + hx, y - hy, z + hz), (x + hx, y + hy * .3, z + hz), (x - hx, y + hy * .3, z + hz)]
    quads = [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]]
    return asset.solid(name, [[p[i] for i in q] for q in quads], color, texture, parent)


def cyl(asset, name, c, r, h, seg=6, color=None, texture=None, parent=None, axis="z", emissive=None):
    pts = []
    for i in range(seg):
        a = TAU * i / seg
        pts.append((math.cos(a) * r, math.sin(a) * r))
    quads = []
    for i in range(seg):
        j = (i + 1) % seg
        if axis == "z":
            quads.append([(c[0] + pts[i][0], c[1] + pts[i][1], c[2] - h / 2), (c[0] + pts[j][0], c[1] + pts[j][1], c[2] - h / 2),
                          (c[0] + pts[j][0], c[1] + pts[j][1], c[2] + h / 2), (c[0] + pts[i][0], c[1] + pts[i][1], c[2] + h / 2)])
        else:  # axis x: ring in y-z plane
            quads.append([(c[0] - h / 2, c[1] + pts[i][0], c[2] + pts[i][1]), (c[0] - h / 2, c[1] + pts[j][0], c[2] + pts[j][1]),
                          (c[0] + h / 2, c[1] + pts[j][0], c[2] + pts[j][1]), (c[0] + h / 2, c[1] + pts[i][0], c[2] + pts[i][1])])
    for sgn in (-1, 1):
        if axis == "z":
            cap = [(c[0] + pts[i][0], c[1] + pts[i][1], c[2] + sgn * h / 2) for i in range(seg)]
        else:
            cap = [(c[0] + sgn * h / 2, c[1] + pts[i][0], c[2] + pts[i][1]) for i in range(seg)]
        quads.append(cap if sgn > 0 else list(reversed(cap)))
    return asset.solid(name, quads, color or "808090", texture, parent, emissive)


def torus(asset, name, c, R, r, major=8, minor=6, color=None, emissive=None, parent=None):
    quads = []
    for i in range(major):
        a0, a1 = TAU * i / major, TAU * (i + 1) / major
        for j in range(minor):
            b0, b1 = TAU * j / minor, TAU * (j + 1) / minor
            corners = []
            for a, b in ((a0, b0), (a1, b0), (a1, b1), (a0, b1)):
                rr = R + r * math.cos(b)
                # Ring stands in the X-Y plane so the portal faces the viewer.
                corners.append((c[0] + rr * math.cos(a), c[1] + rr * math.sin(a), c[2] + r * math.sin(b)))
            quads.append(corners)
    return asset.solid(name, quads, color or "c47f24", None, parent, emissive)


def disc(asset, name, c, r, seg=8, color=None, emissive=None, parent=None, texture=None):
    quads, fan_uvs = [], []
    center = [(c[0], c[1], c[2] + .001)]
    for i in range(seg):
        a0, a1 = TAU * i / seg, TAU * (i + 1) / seg
        quads.append([center[0], (c[0] + r * math.cos(a0), c[1] + r * math.sin(a0), c[2]),
                      (c[0] + r * math.cos(a1), c[1] + r * math.sin(a1), c[2])])
        fan_uvs.append([[ (.5, .5), (.5 + .5 * math.cos(a0), .5 + .5 * math.sin(a0)),
                         (.5 + .5 * math.cos(a1), .5 + .5 * math.sin(a1)) ]])
    return asset.solid(name, quads, color or "3fc4cc", texture, parent, emissive, uvs=fan_uvs)


def guardian():
    a = Asset("pd_guardian")
    root = a.node("guardian")
    for sgn in (-1, 1):
        box(a, f"boot{sgn}", (sgn * .13, .09, .02), (.18, .18, .28), "2f4560", 0, root)
        box(a, f"shin{sgn}", (sgn * .13, .45, 0), (.14, .5, .16), "2f4560", 0, root)
        box(a, f"thigh{sgn}", (sgn * .13, .84, 0), (.17, .34, .2), "1d2c40", 0, root)
        box(a, f"arm{sgn}", (sgn * .36, 1.12, 0), (.12, .52, .14), "2f4560", 0, root)
        wedge(a, f"pauldron{sgn}", (sgn * .35, 1.5, 0), (.26, .22, .32), "c2c4d2", 1, root)
    box(a, "pelvis", (0, 1.04, 0), (.4, .2, .24), "808090", 1, root)
    box(a, "torso", (0, 1.34, 0), (.46, .44, .26), "c2c4d2", 1, root)
    box(a, "chest_light", (0, 1.44, .14), (.3, .07, .02), "f2b23e", None, root, "ffd27a")
    box(a, "backpack", (0, 1.36, -.2), (.3, .34, .12), "2f4560", 0, root)
    box(a, "helmet", (0, 1.72, 0), (.24, .26, .24), "c2c4d2", 1, root)
    box(a, "visor", (0, 1.72, .13), (.16, .06, .02), "3fc4cc", None, root, "8aeef0")
    return a.save()


def fallen():
    a = Asset("pd_fallen")
    root = a.node("fallen")
    for sgn in (-1, 1):
        box(a, f"leg{sgn}", (sgn * .1, .28, 0), (.08, .56, .1), "354066", 0, root)
        box(a, f"foot{sgn}", (sgn * .1, .04, .03), (.12, .08, .2), "232742", 0, root)
    box(a, "torso", (0, .78, 0), (.3, .42, .22), "4a6584", 2, root)
    box(a, "skirt", (0, .56, 0), (.34, .14, .26), "99243c", None, root)
    box(a, "head", (0, 1.08, 0), (.2, .2, .2), "354066", 2, root)
    disc(a, "eye", (0, 1.08, .11), .06, 8, None, "ff8a94", root)
    cyl(a, "cannon", (.26, .92, .12), .07, .34, 6, "5c1626", None, root, "z")
    cyl(a, "cannon_ring", (.26, .92, .3), .09, .06, 6, None, None, root, "z", "e87a2e")
    box(a, "back_plate", (0, .86, -.16), (.26, .3, .08), "c47f24", None, root)
    return a.save()


def cabal():
    a = Asset("pd_cabal")
    root = a.node("cabal")
    for sgn in (-1, 1):
        box(a, f"leg{sgn}", (sgn * .22, .32, 0), (.24, .64, .26), "2f4560", 0, root)
        box(a, f"foot{sgn}", (sgn * .22, .06, .04), (.3, .12, .34), "1d2c40", 0, root)
        box(a, f"arm{sgn}", (sgn * .58, 1.12, 0), (.22, .72, .26), "4a6584", 0, root)
        box(a, f"fist{sgn}", (sgn * .58, .66, 0), (.28, .3, .3), "354066", 2, root)
    box(a, "torso", (0, 1.2, 0), (.82, .82, .46), "7392b0", 2, root)
    box(a, "chest_plate", (0, 1.28, .26), (.6, .5, .06), "c2c4d2", 1, root)
    box(a, "visor", (0, 1.78, .16), (.2, .08, .02), "f2b23e", None, root, "ffe08a")
    box(a, "head", (0, 1.8, .02), (.3, .26, .28), "4a6584", 0, root)
    box(a, "back_plate", (0, 1.3, -.3), (.6, .6, .1), "99243c", None, root)
    return a.save()


def portal():
    a = Asset("pd_portal")
    root = a.node("portal")
    torus(a, "ring", (0, 1.3, 0), 1.1, .12, 8, 6, None, "f2b23e", root)
    disc(a, "veil", (0, 1.3, .02), .98, 8, None, "3fc4cc", root, 3)
    for sgn in (-1, 1):
        box(a, f"pylon{sgn}", (sgn * 1.35, .5, 0), (.24, 1.0, .3), "2f4560", 0, root)
        box(a, f"pylon_cap{sgn}", (sgn * 1.35, 1.05, 0), (.3, .12, .36), "c47f24", None, root)
    return a.save()


def gem(a, name, c, r, color, parent=None):
    """Faceted octahedron (the glass health core, pixel-style)."""
    top = (c[0], c[1] + r, c[2])
    bot = (c[0], c[1] - r, c[2])
    ring = [(c[0] + r * math.cos(TAU * i / 4), c[1], c[2] + r * math.sin(TAU * i / 4)) for i in range(4)]
    quads = [[top, ring[(i + 1) % 4], ring[i]] for i in range(4)]
    quads += [[bot, ring[i], ring[(i + 1) % 4]] for i in range(4)]
    return a.solid(name, quads, color, None, parent)


# Master palette families from docs/hd-pixel-style.md (step 1..5).
FAMILIES = {
    "void": ["0b0b16", "16182b", "232742", "354066", "4d5b8c"],
    "steel": ["101826", "1d2c40", "2f4560", "4a6584", "7392b0"],
    "teal": ["0e2f33", "14545c", "1f8a94", "3fc4cc", "8aeef0"],
    "gold": ["3a2410", "7a4a16", "c47f24", "f2b23e", "ffe08a"],
    "ember": ["331109", "6b2410", "b04517", "e87a2e", "ffc069"],
    "crimson": ["2a0a12", "5c1626", "99243c", "d8455c", "ff8a94"],
    "verdant": ["0f2416", "1d4a2a", "357a44", "5cae62", "a3dd8f"],
    "violet": ["1a0f2e", "33205c", "553a8c", "7f5fbd", "b79ae0"],
    "bone": ["26262e", "4a4a55", "808090", "c2c4d2", "f2f4fa"],
}

# (asset id, armor family, silhouette variant, glow family). The variant picks
# the helmet crest so each hero keeps a readable signature; the family carries
# the hero's color identity per the style bible.
HEROES = [
    ("hero_pipe_wrench", "steel", "crest", "gold"),
    ("count_duck", "gold", "plume", "ember"),
    ("hero_sweet_potato", "ember", "none", "gold"),
    ("hero_marble_bust_01", "bone", "crest", "teal"),
    ("hero_street_rat", "violet", "horns", "gold"),
    ("hero_hamburger_buns", "ember", "wide", "gold"),
    ("hero_florist", "verdant", "plume", "gold"),
    ("hero_teapot", "bone", "horns", "teal"),
    ("hero_octopus", "teal", "antenna", "gold"),
    ("hero_astronaut", "bone", "none", "teal"),
    ("hero_cactus", "verdant", "horns", "gold"),
    ("hero_book", "violet", "crest", "gold"),
    ("hero_snail", "verdant", "antenna", "gold"),
    ("hero_bee", "gold", "none", "gold"),
    ("hero_sushi", "bone", "crest", "crimson"),
    ("hero_mushroom", "crimson", "none", "gold"),
    ("hero_clock", "gold", "crest", "teal"),
    ("hero_icecream", "teal", "plume", "gold"),
    ("hero_bathtub", "bone", "wide", "teal"),
    ("hero_peacock", "teal", "crest", "gold"),
    ("hero_toaster", "steel", "none", "ember"),
    ("hero_ninja", "void", "none", "crimson"),
    ("hero_smoker", "void", "horns", "ember"),
    ("hero_alcoholic", "verdant", "wide", "gold"),
    ("hero_white-supra", "bone", "wide", "crimson"),
    ("hero_mole", "ember", "horns", "gold"),
    ("hero_clutch", "void", "crest", "teal"),
]


def hero_rig(asset, family, variant, glow):
    """Rigged pixel-Destiny hero: empty Body/Leg*/Arm*/Head joints in the
    StyleModel contract (walk swing, weapon HandSocket1, glass health core),
    armor plates in the hero's palette family, one emissive Light accent."""
    fam = FAMILIES[family]
    g = FAMILIES[glow]
    a = Asset("pd_" + asset)
    root = a.node(asset)
    body = a.node("Body", root)
    wide = variant == "wide"
    for sgn, idx in ((-1, 0), (1, 1)):
        leg = a.node("Leg%d" % idx, body, (sgn * .13, .92, 0))
        box(a, "thigh", (0, -.14, 0), (.17, .3, .2), fam[2], None, leg)
        box(a, "shin", (0, -.44, 0), (.14, .38, .16), fam[2], None, leg)
        box(a, "boot", (0, -.74, .03), (.18, .18, .26), "2f4560" if family != "steel" else fam[1], None, leg)
        arm = a.node("Arm%d" % idx, body, (sgn * .36, 1.42, 0))
        box(a, "upper", (0, -.14, 0), (.12, .3, .14), fam[2], None, arm)
        box(a, "fore", (0, -.4, 0), (.11, .26, .13), fam[1], None, arm)
        box(a, "fist", (0, -.58, 0), (.13, .14, .15), "808090", None, arm)
        pw = .34 if wide else .26
        wedge(a, "pauldron", (0, .04, 0), (pw, .2, .32), fam[4] if family != "bone" else "c2c4d2", None, arm)
        a.node("HandSocket1", arm, (0, -.64, -.06))
    box(a, "pelvis", (0, 1.0, 0), (.4, .2, .24), "808090", None, body)
    box(a, "torso", (0, 1.28, 0), (.46, .44, .26), fam[3], None, body)
    box(a, "chest_light", (0, 1.38, .14), (.3, .06, .02), g[3], None, body, g[4])
    box(a, "backpack", (0, 1.3, -.18), (.3, .34, .12), fam[1], None, body)
    gem(a, "GlassCore", (0, 1.28, .16), .09, "f2b23e", body)
    head = a.node("Head", body, (0, 1.62, 0))
    box(a, "helmet", (0, .1, 0), (.24, .26, .24), fam[3], None, head)
    box(a, "visor", (0, .1, .13), (.16, .06, .02), g[3], None, head, g[4])
    if variant == "crest":
        box(a, "crest", (0, .3, -.02), (.05, .16, .22), fam[4], None, head)
    elif variant == "horns":
        for sgn in (-1, 1):
            box(a, "horn", (sgn * .14, .24, 0), (.05, .12, .08), fam[4], None, head)
    elif variant == "antenna":
        box(a, "antenna", (0, .32, 0), (.03, .16, .03), fam[4], None, head)
        gem(a, "antenna_tip", (0, .42, 0), .035, g[3], head)
    elif variant == "plume":
        box(a, "plume", (0, .28, -.08), (.06, .14, .16), g[3], None, head)
    return a.save()


# Enemy palette per biome (style-bible families): Clover woods, marsh, moon,
# clouds, candy hell, starfall, junkyard.
BIOME_FAM = ["verdant", "teal", "bone", "steel", "ember", "violet", "steel"]
BIOME_GLOW = ["gold", "teal", "gold", "teal", "ember", "violet", "ember"]


def enemy_rig(biome, index):
    """Rigged pixel-Destiny enemy: walkers (fallen shape), the heavy spitter
    (index 6, cabal shape with a cannon), flyers get wing plates. Same joint
    contract as the heroes; the glass core is the health orb like every
    creature in the game."""
    fam = FAMILIES[BIOME_FAM[biome]]
    g = FAMILIES[BIOME_GLOW[biome]]
    a = Asset("pd_enemy_%d_%d" % (biome, index))
    root = a.node("enemy")
    body = a.node("Body", root)
    heavy = index == 6
    flyer = index in (3, 4)
    hip = .62 if heavy else .5
    for sgn, idx in ((-1, 0), (1, 1)):
        leg = a.node("Leg%d" % idx, body, (sgn * (.2 if heavy else .11), hip, 0))
        box(a, "thigh", (0, -.14, 0), (.2 if heavy else .12, .26, .22 if heavy else .14), fam[2], None, leg)
        box(a, "shin", (0, -.38, 0), (.16 if heavy else .1, .26, .18 if heavy else .12), fam[1], None, leg)
        box(a, "foot", (0, -.52, .03), (.2 if heavy else .12, .1, .24 if heavy else .16), "232742", None, leg)
        arm = a.node("Arm%d" % idx, body, (sgn * (.44 if heavy else .3), hip + (.62 if heavy else .42), 0))
        box(a, "upper", (0, -.12, 0), (.14 if heavy else .1, .24, .16 if heavy else .12), fam[2], None, arm)
        box(a, "fore", (0, -.32, 0), (.12 if heavy else .09, .2, .14 if heavy else .1), fam[1], None, arm)
        if heavy:
            box(a, "fist", (0, -.46, 0), (.2, .2, .22), "354066", None, arm)
        else:
            box(a, "claw", (0, -.44, 0), (.1, .12, .12), g[3], None, arm)
        a.node("HandSocket1", arm, (0, -.5 if heavy else -.46, -.06))
    torso_h = .5 if heavy else .34
    box(a, "pelvis", (0, hip + .06, 0), (.42 if heavy else .26, .16, .26 if heavy else .18), "808090", None, body)
    box(a, "torso", (0, hip + .06 + torso_h * .5 + .08, 0), (.7 if heavy else .34, torso_h, .4 if heavy else .22), fam[3], None, body)
    box(a, "chest_light", (0, hip + .3 + torso_h * .5, (.2 if heavy else .12)), (.3 if heavy else .18, .05, .02), g[3], None, body, g[4])
    box(a, "back_plate", (0, hip + .3, -(.14 if heavy else .1)), (.4 if heavy else .2, .26, .06), "99243c" if heavy else fam[1], None, body)
    if heavy:
        cyl(a, "cannon", (.34, hip + .5, .14), .09, .4, 6, "5c1626", None, body, "z")
        cyl(a, "cannon_ring", (.34, hip + .5, .34), .11, .06, 6, None, None, body, "z", "e87a2e")
    head_y = hip + .06 + torso_h + .16
    head = a.node("Head", body, (0, head_y, 0))
    box(a, "helmet", (0, 0, 0), (.3 if heavy else .2, .22 if heavy else .18, .28 if heavy else .2), fam[2], None, head)
    disc(a, "eye", (0, 0, (.15 if heavy else .11)), .05 if heavy else .04, 8, None, "ff8a94" if heavy else g[4], head)
    if flyer:
        for sgn in (-1, 1):
            wedge(a, "wing", (sgn * .34, hip + .5, -.12), (.4, .06, .3), fam[4], None, body)
    gem(a, "GlassCore", (0, hip + .3 + torso_h * .5, (.2 if heavy else .13)), .07 if heavy else .06, "f2b23e", body)
    return a.save()


def main():
    stats = [guardian(), fallen(), cabal(), portal()]
    stats += [hero_rig(*h) for h in HEROES]
    stats += [enemy_rig(b, i) for b in range(7) for i in range(7)]
    for s in stats:
        print(s)


if __name__ == "__main__":
    main()