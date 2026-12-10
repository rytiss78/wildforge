# Wildforge

**Grow strange. Fight hard. Start again.**

A cartoon survival roguelite where a duck, a white sports car and a pickle are perfectly reasonable heroes. Drop onto floating islands full of weird creatures, grab unpredictable upgrades and become outrageously overpowered before the monsters catch you. Solo or with up to three friends.

**[Download Build 35 for Windows](https://github.com/rytiss78/wildforge/releases/tag/build-35)** · [Play with friends](native/docs/coop.md) · [Share an idea or report a bug](https://github.com/rytiss78/wildforge/issues)

![The remade fight on the first island](docs/screenshots/hdpixel/fight.jpg)

## New: the HD-pixel remake

The game is being remade in an HD-pixel look inspired by Destiny 2 — authored 3D assets, never a screen filter. Heroes, creatures, weapons and bosses keep their own shapes (the mole is still a mole) but are rebuilt with chunky faceted low-poly shading, pixel-grained terrain and palette-locked textures in every biome, dense grass fields, stormy biome fog and horizon silhouettes. The menus became a modern dark landing page with a cinematic backdrop, a display-type title and a character card grid, and the weapon icons are an authored 85-icon pixel pack.

![The remade menu: landing-page hero, card grid, cinematic backdrop](docs/screenshots/hdpixel/menu.jpg)

![Clover Woods remade: pixel ground, faceted trees, dense field](docs/screenshots/hdpixel/clover.jpg)

![Candy Hell remade: stormy sky, ember field](docs/screenshots/hdpixel/candy.jpg)

## Your hero. Your chaos.

Choose from 20 ridiculous heroes, each with a trick of their own on **V**. Digby Mole digs straight through the island and pops up under the enemies. Count Duck steals life. Sir Loaf dashes with a bang. Florist turns footsteps into a dangerous blooming garden. Admiral Bubbles brings a bathtub to the battlefield.

![Hero select, remade](docs/screenshots/hdpixel/heroes.jpg)

Carry four weapons at once from a pool of 85: guns, blades, flowers, turrets and four screen-filling spells. When two hands aren't enough, grow a third arm. Level up four stat cards and pile up chest items without limit. Rank a weapon up with its catalyst and it **evolves** into a gilded new form. Mutations of fire, poison, frost, storm and stranger things combine with your spells into named synergies like Firestorm and Supercell.

![Choosing your next power, with pixel weapon icons](docs/screenshots/hdpixel/treasure.jpg)

## Find trouble somewhere new

Each run crosses seven floating maps of six minutes each, one biome per map: **Clover Woods, Puffcap Marsh, Moon Craters, Cloudwilds, Junkyard Planet, Candy Hell and Starfall Space**. Every biome has its own creatures and its own fight mechanic: healing clover rings, poison spore fog, slippery ice, wind gusts, lava vents, gravity rifts and falling scrap crushers.

![Clover Woods, remade](docs/screenshots/hdpixel/clover.jpg)

Sixty original cartoon creatures, ten per biome, from Trashcan Stan to Two-Torso Terry, babble at you in their own gibberish. Elites come shielded, splitting, blinking or berserk, and the crowds get big.

## The Grand Noggin

At the end waits the Red Moon and its final boss: a giant floating head whose two glass eyes are its health. Mid-fight it stops and demands a **performance**. Dodge every wave of marks and the crowd cheers BRAVO, cracking its eyes open for double damage; get hit once and it's BOO, and the Noggin heals. Beat it to start an endless Eclipse, and to feed your pet.

## Bring friends

Survive solo or team up with up to three friends, over the internet with an invite code or on the same Wi-Fi. Share XP and chests, pick your own cards, rescue a downed friend with an arrow code, and join a run already in progress. Done choosing before your friend? Play Block Drop until they are. [Co-op setup](native/docs/coop.md)

Pick your pet with your hero, and chase 91 achievements; the hardest gift big mustaches.

## Jump in

Download the Windows ZIP, extract the whole folder and run **Wildforge.exe**. No store account or installation is needed. Keyboard and mouse or an Xbox controller both work. Everyone in a co-op party needs the same build.

**This is a development alpha.** Balance so far comes from automated playtests, not people, and co-op has not yet been tested between two machines over a real internet connection. Some providers put homes behind a shared address (carrier-grade NAT) where no port can be opened; the game says so, and a friend can host instead. Your ideas shape what comes next: [tell us what you loved, what broke or what would be fun](https://github.com/rytiss78/wildforge/issues).



<details>
<summary><strong>For builders: source, tools and controls</strong></summary>

Agents: start with [AGENTS.md](AGENTS.md). Hermes has a [quick start](HERMES.md); the [Godot workflow and troubleshooting guide](native/docs/godot-workflow.md) covers commands, test evidence, screenshots and safe local exports. Current work and known gaps are in [PLAN.md](PLAN.md).

The game uses Godot **4.7.2**. Open `native/project.godot`, allow the initial import and run the main scene. Node.js is used by the content scripts and the agent workflow. All runtime game assets are included; local tool installations and generated caches are excluded.

For Windows packaging, place the console editor at `tools/godot/Godot_v4.7.2-stable_win64_console.exe` and the release template at `tools/godot/templates/windows_release_x86_64.exe`. `scripts/fetch-export-template.py` can obtain the templates. Python and voice models are needed only when regenerating assets.

```powershell
node scripts/agent-workflow.mjs build
node scripts/agent-workflow.mjs test-build
./scripts/package-release.ps1 -BuildNumber 35 -BuildDirectory <staged build directory>
```

Published downloads use sequential build numbers. The current release is `Wildforge 1.16.0 — Build 35`, tag `build-35`, archive `Wildforge-1.16.0-Windows.zip` (with `godot_wry.dll` and its license, needed beside the executable for the video panel). Each package includes `build-info.json` with the source commit and artifact hashes, and a SHA-256 checksum file.

**Controls:** WASD / left stick moves; mouse / right stick looks; Space / A jumps; Shift / RT dashes; V / LT hero trick; C / L3 rope; Ctrl / B slams; E / X interacts; B / Y opens your build; Escape / Menu pauses. Weapons attack automatically. Walk over an island's edge to go underneath.

Achievements, scores and settings save locally in `%APPDATA%/Godot/app_userdata/Wildforge/career.json`. [Asset origins](native/assets/README.md)

</details>
