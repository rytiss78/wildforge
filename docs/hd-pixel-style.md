# Wildforge HD Pixel — style bible

December 9, 2026 · companion to [PLAN-hd-pixel.md](../PLAN-hd-pixel.md)
Look: HD pixelated graphics inspired by Destiny 2 (HD-2D split: pixel world, sharp HUD).

## 1. Pixel scale (the one scale for the whole game)

- Internal world buffer = window ÷ 4, rounded down to even pixels:
  1920×1080 → 480×270 · 1440×810 → 360×202 · 1280×720 → 320×180.
- Upscale: nearest-neighbor only. No linear filtering, no MSAA on the world buffer,
  no automatic anti-aliasing anywhere in pixel art.
- HUD and menus render sharp at full resolution on top (HD-2D split). If a future
  decision pixelates the HUD too, icons still follow the same 4× grid.
- All pixel textures (icons, later decals) are authored at 1 buffer-pixel = 1 art pixel.

## 2. Master palette

Ramps are hue-shifted (cool in shadow, warm in highlight), per the pixel-art rule:
shadows drift toward blue/violet, highlights toward yellow/orange. 5 steps per family.

| Family | Use | 1 (shadow) | 2 | 3 | 4 | 5 (highlight) |
| --- | --- | --- | --- | --- | --- | --- |
| Void | deep shadow, night, outlines | `#0b0b16` | `#16182b` | `#232742` | `#354066` | `#4d5b8c` |
| Steel | armor, metal, platforms | `#101826` | `#1d2c40` | `#2f4560` | `#4a6584` | `#7392b0` |
| Teal | shields, energy, water-ish | `#0e2f33` | `#14545c` | `#1f8a94` | `#3fc4cc` | `#8aeef0` |
| Gold | Light accents, glass orbs, loot | `#3a2410` | `#7a4a16` | `#c47f24` | `#f2b23e` | `#ffe08a` |
| Ember | fire, tracers, explosions | `#331109` | `#6b2410` | `#b04517` | `#e87a2e` | `#ffc069` |
| Crimson | enemies, danger, damage | `#2a0a12` | `#5c1626` | `#99243c` | `#d8455c` | `#ff8a94` |
| Verdant | Clover Woods, plants | `#0f2416` | `#1d4a2a` | `#357a44` | `#5cae62` | `#a3dd8f` |
| Violet | nebulae, magic, Eclipse | `#1a0f2e` | `#33205c` | `#553a8c` | `#7f5fbd` | `#b79ae0` |
| Bone | white armor, HUD text, snow | `#26262e` | `#4a4a55` | `#808090` | `#c2c4d2` | `#f2f4fa` |

Neutral connectors for smoke/grays: `#14141c`, `#3c3c48`, `#6c6c7a`, `#a8a8b4`, `#e4e4ec`.

Rules:
- 8–16 colors per subject; reuse families before adding a color.
- Sky gradients: dither with ONE ordered style per surface (Bayer 4×4), never mixed
  dither styles in one piece.
- Sprite edges stay hard — never anti-alias to transparency (halo rule).
- Outlines are selective (selout): light-facing edges use the family's step 4–5,
  shadow edges step 1–2. Light comes from the top-left.

## 3. Destiny 2 reference rules (what we borrow, not what we copy)

1. **Scale contrast:** tiny hero against huge skies, planets and architecture on the
   horizon. The per-biome `SkyLook` skies already do this; keep them, grade them to
   the palette (cool violet shadows, warm gold light side).
2. **Glow language:** emissive reads through bloom — glass health orbs, portal
   rings, tracer fire, super energy. Bloom threshold above mid-gray so terrain
   stays matte and only Light glows.
3. **Light trails:** fast shots and dashes smear briefly along their direction
   (short directional smear in the post shader), Destiny-style comet tails.
4. **Clean silhouettes:** subjects read by shape first; armor = Bone/Steel with a
   single Gold accent line; enemies carry Crimson; the hero keeps one bright rim.
5. **Color script per frame:** cool ambient fill + warm emissive key. Shadows of
   everything drift toward Void/Violet; highlights toward Gold/Bone.
6. **Sharp UI:** thin 1–2 px lines, generous spacing, no dark plates behind vitals
   (matches the existing show-don't-tell HUD).

## 4. Anti-patterns (from the pixel-art skill, enforced in review)

- Mixed pixel scales, upscaled half-sets, blurry nearest (linear filtering) — fail.
- Pillow shading (uniform edge darkening) — fail; use selout with top-left light.
- Dither noise everywhere — one ordered style per surface.
- 1-px-wide appendages in sprite work — minimum 2 px.
- Insufficient contrast between ramp steps (<20% lightness) — fail at 1× zoom.

## 5. Verification hooks

- `style-review` (8 rendered captures) is the iteration loop for this bible.
- `capture-ui` for the HUD pass; `biome-review` for the per-biome sweep.
- Every look change gets a before/after capture pair in `.build-staging/agent-workflow/`.