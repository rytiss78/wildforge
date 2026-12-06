# New model designs — Junkyard Planet trio

Version 1.0 · December 6, 2026. Designs for the first glb upgrade pass over **Junkyard
Planet (biome 6)**, the only biome whose creature roster is still procedural-only.
Governing rules: [art-direction.md](art-direction.md) §2 (value hierarchy), §6
(proportions, in-house only, side-by-side win test), §7 (readability checks).
Implementation: [scripts/blender/pilot_junkyard.py](../../scripts/blender/pilot_junkyard.py).

## 1. Why this gap

`CreatureBook.entry()` asks for `creature_<biome>_<slot>` under `res://assets/style3d/`
for all ten slots of all seven biomes. The shipped family covers biomes 0–5, slots 0–6
(42 files). Slots 7–9 (the humanoid mutants) and **every slot of biome 6** fall back to
the procedural `CartoonBook` builders because no glb exists
(`actor_rig.gd:38` returns false on a missing file). Junkyard Planet was added October 27
procedural-first and never received the glb pass the other six biomes got.

Three slots are chosen for the first pass because they are the most-read silhouettes of
the hardest biome and the three procedural builds share one weakness: at the gameplay
camera their main mass fuses into a single blob (same defect the December 6 crowd
captures noted for ordinary crowds).

| Slot | Species | Role · weight · height | Weakness in the procedural build |
|---|---|---|---|
| 0 | Trashcan Stan | chaser · 34 · 1.45 m | bin + lid + three stub legs read as one teal lump; stalk eyes too small to find |
| 4 | Bolt Bug | skitterer, flying · 14 · 1.2 m | a speck at combat range: thin wire legs and pale wings disappear |
| 6 | Lamp Lurker | stalker · 12 · 2.6 m | a bare pole is near-invisible until it is already close |

## 2. Shared design rules (from the art bible)

- **Plush-toy proportions, silhouette first.** Each model must be identifiable from a
  flat single-colour render at 4 m (§7.2) and differ from its biome neighbours in at
  least two of shape, base colour, accent (§7.3). Junkyard neighbours are Tank Tortoise
  (low, wide, green) and Bulldozer Bruno (huge, yellow, horizontal); the new designs are
  therefore **vertical, narrow and notched** (Stan), **a horizontal T over thin legs**
  (Bolt Bug), and **a bent question-mark with a caged head** (Lamp Lurker).
- **Value against rust.** Junkyard ground stays below 0.17 linear rust-brown (§2). All
  three keep mid-to-bright painted bodies (teal, steel + lime, cyan) so they sit above
  the ground band, with dark `2b2a2c` steel as the crease value, never pure black.
- **The glass health orb stays exposed.** Every design cages or rims the orb rather than
  burying it: health readability is gameplay, not decoration. Orb = `GlassCore` ellipsoid
  on a `CoreSocket` pivot with the two gilt rims, exactly as the shipped beetles.
- **In-house only** (§6). These are authored in `pilot_junkyard.py` on the existing
  `forge.py` / `pilot.py` helper stack (bmesh cages, creases, subdivision, baked cavity
  and top-down light). No bought or downloaded assets, no new pipeline.

## 3. Design 1 — `creature_6_0`, Trashcan Stan (chaser)

**Silhouette:** an upright dented tin, lid hinged open at the back, two stalk eyes rising
above the rim. The open lid notch is the identifying shape at distance.

| Part | Primitive | Notes |
|---|---|---|
| BinShell | lathe, 10 segments, rings z .16→1.02 | waist creases at rings 1 and 3 give the dent; `3fd0c9` |
| BinRim | torus at z .62, major .45 | `23857f`; name carries `Rim` so it gets the flat metal surface |
| CoreSocket + core | pivot (0,.72,0), orb .40 | rims .21 offset, .27 major; the orb is the bin's window |
| Lid | `Lid` pivot at the back rim (0,−.34,1.06), slab outline extruded .06, pivot rotated +.55 rad about x | `23857f` under-face, `3fd0c9` top |
| Teeth | two zigzag slabs, lid underside down, rim up | `f4ecd8`; the grin reads from the front |
| Stalk eyes | tube (±.16,1.02,−.1)→(±.26,1.42,−.16) + sclera ellipsoid + iris | stalks `ff9a3c`, sclera `f4ecd8`, iris `2b2bff` — twice the procedural size |
| Legs | three tubes to cone feet, two front one back | `ff9a3c` with `8a4a2a` boots; longer than procedural for verticality |
| Banana peel | three thin lime slabs on the open lid | keeps the October gag, `c9e85a` |

Authored height ≈1.5 m (gameplay hit height 1.45). Against the rust ground the teal body
sits one full value band above scenery; the orange stalks are the only warm accent, so
the eye pair finds instantly in a crowd.

## 4. Design 2 — `creature_6_4`, Bolt Bug (flying skitterer)

**Silhouette:** a horizontal T — one wide two-blade wing bar over a caged plug body —
with six tucked wire legs. The T is the shape that survives combat range; the procedural
build's spread spider legs were the part that vanished.

| Part | Primitive | Notes |
|---|---|---|
| MetalCage | three vertical bar tubes at 90°/210°/330°, z .35→1.0, r .035 | leaves the orb exposed between bars; `5b5f63` steel |
| MetalCap / MetalNut | lathe cap z 1.0→1.15, torus nut at z .62 | `8f8f8f`; machined flat surfaces |
| CoreSocket + core | pivot (0,.55,0), orb .28 | rims .15 / .19 |
| Spark terminal | cone (0,1.15,0)→(0,1.28,0) | `b6ff3a`, the lime accent |
| Wings | two grid_shell blades, span ±.18→±1.03, chord .34→.15, dihedral +.10 | `e6fbff` with a `9ab8c4` edge ridge |
| Lens eye | one ellipsoid (.16,.10,.12) at (0,.72,−.20) + dark rim torus | `7dfffb`; a single big eye reads where two small ones did not |
| Legs | six short tubes tucked under the cage, cone feet | `5b5f63`; motion carries the skitter, not the silhouette |

Authored height ≈1.28 m. Cool white wings against the mustard sun keep it readable as a
dark T against the bright sky band when it swoops.

## 5. Design 3 — `creature_6_6`, Lamp Lurker (stalker)

**Silhouette:** a bent question-mark — pedestal, kinked pole, caged lantern head — with a
coiled cable tail. The kink and the cage give mass the bare pole lacked.

| Part | Primitive | Notes |
|---|---|---|
| Pedestal | lathe z 0→.22, rings .5→.3 | `2b8ad6` |
| Pole | two tubes with an ellipsoid elbow at (0,1.4,.15) | `4fd0ff`; lower to (0,1.4,.15), upper to (0,2.0,−.15) |
| Cable tail | three tube segments curling back and down | `2b2a2c`; fills the empty space behind the pole |
| MetalCage | top and bottom tori at z 2.15 / 1.75 plus four bar tubes | `5b5f63`; cages the orb like a lantern |
| MetalCap | cone (0,2.44,−.15)→(0,2.60,−.15) | `2b8ad6`; authored tip 2.6 m = the slot's height override |
| CoreSocket + core | pivot (0,1.95,−.15), orb .30 | rims .16 / .21 |
| Bulb eye | ellipsoid (.18,.14,.10) at (0,1.95,−.42) + socket torus | `fff36a`; one bulb, twice the procedural size |
| Grin | zigzag slab under the eye | `2b2a2c` |
| Legs | two stubby tubes to wide cone feet | `4fd0ff` / `2b2a2c`; a wide stance so the tall shape does not tip-read |

Authored height 2.6 m, matching the slot override. The cyan pole is the coolest value in
the biome, so it separates from the warm scrap crowd even at 25 m.

## 6. Win test and rollout

The art bible is explicit: a new model must **beat the shipped model side by side at the
gameplay camera before replacing it** (§6). Rollout, in order:

1. `blender -b --factory-startup -P scripts/blender/pilot_junkyard.py -- <staging folder>`
   writes `creature_6_0.glb`, `creature_6_4.glb`, `creature_6_6.glb` into the folder.
   Nothing in `native/assets/` changes yet.
2. Extend `model_review.gd` with a Junkyard row (shipped procedural roster reference is
   the in-game capture; the glb pair is loaded from `WILDFORGE_PILOT_DIR` exactly like the
   October beetle trio) and run `model-review`. Acceptance:
   - orb present on every pilot model (`core_material != null`),
   - silhouette identifiable in the flat gameplay-camera cell,
   - the three read as three distinct shapes in one frame.
3. Only then copy the winners into `native/assets/style3d/`, commit, run `check`, and
   capture `crowd-review` / `journey-review` on a Junkyard seed to confirm the crowd blob
   note improves rather than trades one defect for another.
4. If a design loses, it stays in the staging folder and this doc records why; the
   procedural build keeps the slot. No slot, stat or behaviour changes anywhere in this
   pass — it is a model-only upgrade, exactly as §6 scopes it.

### 6.1 Win-test result — December 6, 2026: all three pilots lose

The review harness grew the Junkyard rows (commit `ba1993f`: pilots height-matched to
what the procedural rig actually draws, crowd cells at 6 m, per-pilot orb assertions).
Two pilot iterations were rendered and inspected at the gameplay camera:

- **Iteration 1** (as designed): Stan read as a plain lidded pot with no visible face,
  Bolt Bug's horizontal wing bar read as a puddle at combat range, Lamp Lurker's pole
  was a speck with a lantern glint.
- **Iteration 2** (readability pass): two-tone bin shell + larger rim teeth and stalk
  eyes (Stan), body raised on longer legs with dihedral wings and a bigger orb cage
  (Bolt Bug), heavier pole, wider cage and larger lantern head (Lurker). Checks stayed
  green (`orb_junk_0/4/6` true) but the silhouettes still lost.

Verdict per rollout step 4: **the procedural builds keep slots 0, 4 and 6.** At the
gameplay camera the procedural rigs win on value contrast (white/teal stripes and dark
face bands read where the painted pilots fuse into one mass), and the pilots' extra
geometry (lid, cage bars, wing edges) collapses into silhouette noise at 4–10 m while
the rigs' chunky stacked masses do not. The pilots stay in the staging folder
(`.build-staging/junkyard-pilot-2026-12/`) as the starting point for a future art pass
that reworks value hierarchy before shape; nothing was copied into `native/assets/`.

Evidence: model-review run `.build-staging/agent-workflow/2026-12-06T13-43-15-864Z-model-review`
(`MODEL_REVIEW` checks all true, sheet `model-sheet.png` sha256 `ec855539…` after
iteration 2), inspected in full-sheet captures plus per-cell crops
(`.build-staging/scratch/z-*.png`, scratch only).

## 7. Non-goals

- No changes to `CreatureBook`, spawn weights, stats or behaviours.
- No replacement of the humanoid mutants (slots 7–9) in this pass; they need their own
  rig contract review first.
- No new biome, no new slot, no purchased assets.