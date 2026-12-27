# Wildforge

**[Download the latest Windows build](https://github.com/rytiss78/wildforge/releases/latest)** · [Co-op setup](native/docs/coop.md) · [Report a bug or suggest an idea](https://github.com/rytiss78/wildforge/issues)

You have six minutes on a floating island. Pick a hero, chase down treasure and find the gate before the Eclipse closes in. Go solo or bring up to three friends. If the path gets crowded, walk over the edge and keep running on the underside.

![A bell warden and its glass-hearted pack in Clover Woods](docs/screenshots/build-36/island-cast-0.png)

## Build 40 · The Eclipse

Enemies move 30% faster. Each regular island has five free card shrines. Stay inside for nine seconds to earn a choice. Leaving early resets the charge. [Windows installation and release notes](native/docs/build40-release.md)

## Build 39 · Starwater

Pick your hero and pet on a floating island, see friends arrive in the lobby and compare your best runs. Read the [Windows installation instructions and release notes](native/docs/build39-release.md).

## Build 38 · Wildcasts

Turn a dash, a gold pickup streak or a ground slam into a spell. Choose two Wildcasts and upgrade them together at level 8. See the [installation instructions and release notes](native/docs/build38-release.md).

## Build 37 · Wildfire

Follow the flame from the muzzle, see damage above each weapon and keep every item in view as your collection grows. Read the [Windows installation instructions and release notes](native/docs/build37-release.md).

## Build 36 · Glass Horizon

The seven islands have new skies, creatures, wardens and treasure chests. Look through a creature's glass shell to see how much health it has left. The same trick works on your hero, even when you're looking at their back.

![Count Duck crossing the copper meadow toward the warden](docs/screenshots/build-36/forge-scene.png)

### Take the long way around

Start in **Clover Woods**, cross the blue currents of **Cobalt Spires**, then look up in **Mirror Vale**. The silver planet overhead reflects the battle below. On **Prism Glacier**, leave room to slide when the wind picks up.

| Mirror Vale | Prism Glacier |
| --- | --- |
| ![A giant mirror hangs above the pines](docs/screenshots/build-36/sky-2.png) | ![An ice warden and its pack between glowing pyramids](docs/screenshots/build-36/island-cast-3.png) |

Lightning lights up the scrapyard in **Thunder Dump**. In **Starwater**, the galaxy stretches across the shallows. In **Whisper Fields**, watch for moving grass. A flattened patch might hide a chest.

| Thunder Dump | Whisper Fields |
| --- | --- |
| ![A branching strike lights the metal floor](docs/screenshots/build-36/strike-0.png) | ![Creatures emerging from the tall grass](docs/screenshots/build-36/island-cast-5.png) |

![Starwater reflects a spiral galaxy between volcanic rocks](docs/screenshots/build-36/sky-4.png)

### Pick a hero and a pet

Choose from 20 heroes. Count Duck steals life, Digby Mole tunnels through the island and Admiral Bubbles brings a bathtub. Press **V** to use your hero's trick. Carry up to four weapons, combine mutations and match a weapon to its catalyst to unlock its evolution. Raise all six wisps to their maximum level to unlock **Aster**, a fairy with their combined abilities.

### The Red Moon

Face the Grand Noggin on a sheet of glass in moving space. Watch the stars drain from the astronaut's visor as its health falls. Survive the performance, defeat the boss and see how long you can last in endless Eclipse.

![The final boss rises over the borderless glass arena](docs/screenshots/build-36/colossus-intro.png)

## Play on Windows

1. Download the Windows ZIP from [Releases](https://github.com/rytiss78/wildforge/releases/latest) and extract the entire folder.
2. Run **Wildforge.exe**. Keep the PCK and DLL beside it.
3. For co-op, use the same build on every computer. Share XP and chests, choose your own upgrades and rescue downed teammates. Play Block Drop while you wait for a friend to pick a card.

Wildforge is in alpha. Internet co-op still needs more testing across separate networks. If your provider uses carrier-grade NAT, a friend with a reachable connection may need to host.

| Action | Keyboard and mouse | Xbox controller |
| --- | --- | --- |
| Move / Look | WASD / Mouse | Left / Right stick |
| Jump / Dash | Space / Shift | A / RT |
| Hero trick / Rope | V / C | LT / L3 |
| Slam / Interact | Ctrl / E | B / X |
| View build / Pause | B / Esc | Y / Menu |

Weapons fire automatically. Progress and settings save locally in `%APPDATA%/Godot/app_userdata/Wildforge/career.json`.

<details>
<summary><strong>Build from source</strong></summary>

Start with [AGENTS.md](AGENTS.md). Hermes has a [quick start](HERMES.md); the [Godot workflow and troubleshooting guide](native/docs/godot-workflow.md) covers commands, test evidence, screenshots and safe local exports. Current work and known gaps are in [PLAN.md](PLAN.md).

The game uses Godot **4.7.2**. Open `native/project.godot`, allow the initial import and run the main scene. Node.js is used by the content scripts and the agent workflow. All runtime game assets are included; local tool installations and generated caches are excluded.

For Windows packaging, place the console editor at `tools/godot/Godot_v4.7.2-stable_win64_console.exe` and the release template at `tools/godot/templates/windows_release_x86_64.exe`. `scripts/fetch-export-template.py` can obtain the templates. Python and voice models are needed only when regenerating assets.

```powershell
node scripts/agent-workflow.mjs build
node scripts/agent-workflow.mjs test-build
./scripts/package-release.ps1 -BuildNumber 36 -BuildDirectory <staged build directory>
```

The Windows package includes the game, its data pack, the video panel DLL and license, and a build manifest with the source commit and artifact hashes. Each release includes a separate SHA-256 checksum.

[Asset origins](native/assets/README.md)

</details>
