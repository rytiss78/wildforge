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

    def node(self, name, parent=None):
        n = len(self.doc["nodes"])
        self.doc["nodes"].append({"name": name})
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


def main():
    stats = [guardian(), fallen(), cabal(), portal()]
    for s in stats:
        print(s)


if __name__ == "__main__":
    main()