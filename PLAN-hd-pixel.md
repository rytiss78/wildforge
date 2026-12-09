# Wildforge HD Pixel Remake — Destiny 2 look

**Goal (user, December 9):** "remake game in HD pixelated graphic inspired by Destiny 2", using the new Godot, web-design and pixel-art skills.
**Reading of scope:** keep Wildforge's gameplay, data, co-op and saves untouched; rebuild the *presentation* — the world renders as HD pixel art and the look borrows Destiny 2's visual language. The December 8 model revert (`ddfe198`) left the art direction open; this plan is the new direction.

**Architecture (corrected December 9, user: "dont just make pixelated overlay.. make new textures and model in pixelated destiny 2 style"):** the pixel look must live in the assets, not in a screen filter. New pixel-art texture packs (authored at low resolution with the master palette, nearest sampling) replace the illustrated textures on world geometry, and new chunky low-poly models with hard silhouettes are built in the Destiny visual language (clean armor shapes, gold Light accents, glowing cores). Models go through the existing authored-GLB pipeline (`scripts/build-style-models.py` conventions, Python writer, nearest samplers); textures through a new PIL authoring script. The low-res SubViewport blit (`pixel_view.gd`) is demoted to an optional companion toggle, never the primary mechanism.

**Tech stack:** Godot 4.7.2 bundled engine (`tools/godot/...console.exe`), GDScript, `.gdshader` (Forward Plus), existing workflow `node scripts/agent-workflow.mjs` (style-review, capture-ui, biome-review, build).

## Global constraints

- One pixel scale for the whole game (internal buffer resolution fixed per output size); no mixed scales (pixel-art skill: mixed pixel scales are an instant tell).
- Nearest-neighbor sampling only for the pixel buffer and all pixel textures; no automatic anti-aliasing on pixel art; MSAA off for the world buffer.
- Every sprite/icon edge stays hard — no alpha-anti-aliasing against backgrounds (halo rule).
- One palette master (docs/hd-pixel-style.md); ramps hue-shifted cool in shadow, warm in highlight; 8–16 colors per subject.
- Visual-only changes: no gameplay, save, protocol or co-op field changes; `tests/enemy-fields.json` untouched.
- The modern website-like design language (frontend-design / popular-web-designs skills) applies to **menus only** (user, December 9). The in-game HUD keeps its current show-don't-tell thin-line style and is not restyled.
- Code → commit → build rules of AGENTS.md apply; docs/plan may stay dirty.
- Validate with the bundled console exe and `scripts/agent-workflow.mjs`; UI/render changes need fresh rendered screenshots inspected with eyes.

## File map

| File | Role |
| --- | --- |
| `docs/hd-pixel-style.md` | Style bible: palette, pixel scale, light direction, Destiny reference rules (Phase 1) |
| `native/shaders/pixel_upscale.gdshader` | Nearest upscale + optional pixel-grid/crt-free clean edges (Phase 2) |
| `native/shaders/pixel_grade.gdshader` | Bloom-lite, light-trail smear, hue-shift grade, vignette on the pixel buffer (Phase 3) |
| `native/scripts/pixel_view.gd` | World SubViewport host, resize handling, Settings toggle (Phase 2) |
| `native/scripts/style_lab.gd` + `style_lab.tscn` | Iteration scene for look dev (already exists; extend) |
| `native/shaders/cartoon_creature.gdshader`, `terrain.gdshader`, `hero_surface.gdshader` | Quantized palette snap later (Phase 4) |
| `native/scripts/hud.gd` + icon art | Sharp Destiny-style HUD lines, pixel icons (Phase 5) |

## Tasks

- [x] **1 · Style bible.** `docs/hd-pixel-style.md`: internal resolution choice (window ÷ 4, 4× default), master palette families (void/steel/teal/gold/ember/crimson/verdant/violet/bone, hue-shifted ramps), light direction top-left, selout rule, one ordered Bayer-4 dither per surface. Swatch rows rendered in `native/assets/pixeldestiny/pd-sheet.png`.
- [x] **2 · Pixel texture pack.** `scripts/make-pixel-textures.py` (PIL): 9 textures at true pixel size in `native/assets/pixeldestiny/` (grass 64, rock 64, metal 64 panels+gold trim+rivets, foliage 64 alpha, sky 16×96, orb 32, armor 64, ember 32, veil 32) + `pd-sheet.png` contact sheet. Sheet inspected at 1× and 3× zoom; rock re-noised (cells 11, threshold .68) to stop the water-like blobbing. Evidence: `.build-staging/pd-texture-sheet.png` inspected December 9.
- [x] **3 · Pixel Destiny models, first wave.** `scripts/build-pixel-destiny.py` (self-contained GLB writer): pd_guardian 192 tris / 1.85 m bone armor + teal visor + gold chest line, pd_fallen 144 tris / 1.18 m crimson eye + cannon, pd_cabal 156 tris / 1.93 m plated torso + gold visor, pd_portal 152 tris / 2.52 m gold torus + radial teal veil (pd_veil texture, real fan UVs) + pylons. Probe `--pd-models` exit 0, `PD_MODELS` heights verified; sheet inspected: `.build-staging/pd-model-sheet.png` (run `.build-staging/scratch/pd-models-2026-12-09T22-25-23`).
- [ ] **4 · Wire the slice into one biome.** Swap Clover Woods ground/props to the pixel textures and the new models behind a style gate; keep old art as fallback. Check: `biome-review` + `style-review`, inspected; old captures stay as the A/B pair.
- [ ] **5 · Optional pixel-buffer companion.** `pixel_view.gd` stays available as a Settings toggle for users who want the crunchy render on top of the new art; not the primary look. Check: toggle off/on captures identical geometry, pixels only from the buffer.
- [ ] **5b · Menu UI pass (menus only).** Modern website-like design for the main/pause/merchant/build menus (frontend-design + popular-web-designs skills); in-game HUD untouched. Check: `capture-ui` menu captures inspected at 720p/1080p.
- [ ] **6 · Sweep, playtest, build.** Expand textures/models biome by biome, `biome-review` across all seven biomes + Red Moon, `bot-playtest` short batch, then `build`; visual inspection of the exported executable.

## Open questions

- [?] Should the HUD also be pixelated (fully retro) or stay sharp (HD-2D)? Plan assumes sharp HD-2D split; easy to flip.
- [?] Pixel size: 4× (480×270) chosen as the HD-pixel default; 6× (320×180) is the chunkier fallback if 4× reads too high-res.
- [?] Do creatures stay 3D-mesh (posterized shading) or become billboard sprites? Plan keeps 3D meshes (no asset regeneration, co-op safe); sprites are a later possible wave.

## Log

- **December 9:** Plan written after the new skills landed (pixel-art, pixel-art-sprites, godot-code-gen, frontend-design). Existing state verified: Build 34 head `eca521d`, working tree had pre-existing PLAN.md/README.md edits (not touched beyond the pointer line), model-remake direction open per PLAN.md. `style_lab.tscn` + `style-review` identified as the iteration loop.
- **December 9 (later):** Tasks 1–3 done. `node scripts/agent-workflow.mjs check` green after the new scripts (`2026-12-09T20-34-47-508Z-check`). Model probe fixed two real bugs found by inspection: portal torus lay edge-on (rebuilt in X-Y plane) and the radial veil fan UVs indexed a flat pair (wrapped per-quad triple in `disc()`). Remaining: wire slice (4), companion toggle verification (5), menu pass (5b), sweep+build (6).