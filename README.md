# GreenCooling 3D (`v0.1-3d` — Branch `3d`)

> **Download Android 10+ APK (`arm64-v8a`, GL Compatibility):**  
> [GreenCooling 3D `v0.1-3d` APK](https://github.com/zayangrtxu/greencooling/releases/tag/v0.1-3d) (`greencooling-3d-v0.1-debug.apk`, tested for Redmi Note 9S / Android 10)

## What's New in GreenCooling 3D (`v0.1-3d`)

- **2D ↔ 3D Bridge & Zone-Effectiveness Placement:** Keep the 2D financial/management map as the gateway. Selecting an infrastructure, vehicle or unified robotics action from the left panel displays *"Sélectionner la zone d'intervention"* and highlights eligible plots across Levels 1, 2 and 3 with a gentle opacity pulse. Tapping a Level 3 plot with a selected action places an isometric 3D preview (deducting credit and marking the building **inoperative** if placed outside its effective deposit/zone); tapping a Level 3 plot without a selected action projects you instantaneously into the 3D world. A **bright blinking red dot** tracks your 3D position on the 2D map, and the `←` arrow exits 3D and steps back up through all plot levels.
- **Traversable Low-Poly 3D Territory (Android 10 Fluid):** Seamless low-poly 3D terrain matching the 2D plots with relief, pedology, shallow streams/ponds traversable without bridges, natural mineral/oil deposits proportional to rarity, animated NPCs, migrating citizens, driving logistics trucks, flying aircraft, autonomous solar 3D sand-sintering printers, and argan pastures with perched goats.
- **Vehicles, Buildings & One Active Simulator at a Time:** Tap any vehicle to pilot it (excavator, supercar, velomobile cockpit & *Tour d'Europe en vélomobile*, logistics truck, defense tank with rotating turret & cannon, ambulance helicopter, fighter jet, airliner, bicycle, skis) or tap any building to visit its interior (CRV Stock Exchange live carbon/dividends, Maritime Port manifest, convertible Solar Foundry, BCIG seasonal weather windows, CNED, Work-Sharing Center, plastic-waste incinerator camp heating, urban gardens, rural farms).
- **Mobile Twin-Stick Controls + Gamepad/Keyboard:** Bottom-right virtual joystick for variable-speed movement, bottom-left virtual pad for turret aim/fire, altitude, pitch and tools, plus Gamepad & Keyboard/Mouse support, health/stamina bars, 3 graphics quality presets (**Fluide**, **Optimal**, **Réaliste**), seasons & day/night temperature, starry night sky, weather transitions (Charney effect, biotic pumps, flying rivers), war & desert locust events, 3D spatialized audio, and a shared 4-station FM radio.

---
# GreenCooling

**[Play in browser](https://zayangrtxu.github.io/greencooling/)** (portrait, works on phones) · **[Download the Android APK (v0.6)](https://github.com/zayangrtxu/greencooling/releases/tag/v0.6)**
The game source code is truncated due to grok usage limitations. It's temporary.
🎉 **Positive Grok for Builders offer, big projects in preparation!**

**v0.5**: Full real-time engine (10 real minutes = 1 in-game day, discreet top-right clock with sun/moon icon, human-like AI opponent, Next Turn button removed); 10 gauges per faction (5 strategic + 5 economic/social) plus red Opponent Camp panel displaying the opposing faction's 5 strategic markers; 3-layer nested cartographic maps (8 primary octagons → 5 secondary → 5 terminal plots with topography, agronomy, pedology, biotope, hydrology, oil wells, and hostile tanks) with 5-second ALERTS strategic overlay on all 3 layers; 10 distinct RG (RoleGame) characters per faction in a scrollable left column; 100 tasks across 10 textured categories (including dune skiing, oil wells, cheap/high-profit non-ecological tasks, military trucks & fighter planes, and CHX ↔ Consumerix CSX exchange); scrollable queue with Red Cancel / Green Launch confirmations, dissolution animation, slot regeneration, and permanently reusable tasks; citizen migration & capital-shift animations; Easy-mode monkey helper tooltips; title-screen territory art & solar radiance glow on the selected difficulty; complete translations (en/fr/it/ja/pt/es); signed debug APK (arm64-v8a) and Web build.

**v0.3**: English in-game text; aerial map of edge-to-edge octagonal territories with 13 terrain profiles (erg, reg, wadi, oasis, sahel, coast, wetland, mountain, plain, city, valley, bocage, forest) and discreet procedural textures; imaginary place names (northern-sounding for the Septentrionaux, desert-sounding for the Tropicaux); clear land/sea contrast with a coastline; procedural images for the cooperation-success and failure endings; Web build and debug APK (arm64-v8a, Android 5+, tested headless only).
> A grok bot architecture to sensibilise about phosphorus and climate emergency by creating and imaging solutions.
> Please check my X account for more informations.
> But also soon :
> An ecological management and strategy game for **Android** (Godot 4.3, GDScript): green the Sahara through agro-ecology, close the phosphorus loop in the face of the phosphorus crisis (#phosphoruscrisis), and get two opposing factions to cooperate. The Android version is a starter for future, more immersive PC and console versions.

*Version française : [README.fr.md](README.fr.md)*

*Prototype v0.2, playable end to end. Graphics are drawn by code; both music tracks are generated procedurally.*

## Concept

**GreenCooling** builds on the "green cooling" idea: bare soil reflects sunlight and sustains drought (the albedo feedback studied by Jule Charney in 1975), while a re-greened territory restarts water vapour, rain and fertility. The player is placed in an alternative future where phosphorus-shortage wars are avoided through the **agro-ecological development of the Sahara** and of Europe.

It is an **educational** game: it teaches ecology through hands-on situations and simplified scientific parameters, facing climate, agricultural, financial and conflict threats.

Two playable factions, one planet:

| Faction | Logic | Goal |
|---|---|---|
| **Septentrionaux** (Northerners, Europe) | sobriety, free time, industrial sovereignty | cut emissions, make material and energy sobriety desirable (velomobiles, culture, bulk shopping, repairability) |
| **Tropicaux** (Tropicals, Sahara) | green growth, new carbon and phosphorus offset territories | regenerate degraded land, close the phosphorus loop (dry toilets, compost), reach Charney stages and the biotic pump |

The in-game currency is **Carbon-Hydrix**.

**Cooperation is the core of the game.** Many tasks need a *lever* that only the opposing faction can provide: without less coastal fishing, argan trees lack the seabirds that bring phosphorus back from the sea; without a skills-transfer agreement, the solar plant breaks down. You win only when both factions reach their goals. Five gauges (taxes, public order, rebellion, world-war risk, capital) remind you that one bad decision can tip everything over.

**Every failure teaches.** When a task fails, the game explains why ("Your date palms died: you needed a biotic-pump corridor first"). Successes unlock **discovery notes** from a climate and ecology timeline, 1824 to 2022.

## Current state: v0.2

### New in v0.2

- **No character is highlighted.** The 10 game bots (Well Master, Dune Gardener, Gentle Bulldozer, Compost Chief, Solar Builder, Sand Diplomat, Green Seed-Ball Brigade, Argan Shepherd, Wind School, Velomobile Factory) appear equally in the scrolling left column, in both factions.
- **A varied range of technical site means.** 16 means are defined in `data/means.json`, each with a stock:
  - Tropicals: drills, water trucks, earthmoving machines, site crews, tree nurseries, seeding drones, aerial seed-ball launchers, composting workshops;
  - Northerners: earthmoving machines, site crews, robots, repair workshops, logistics trucks, velomobile workshops, digital studios, cultural teams.

  A task can only start if the means it needs (`means` field in `data/tasks.json`) are free; they stay busy while the task runs or remains failed.
- **Three difficulty levels on the title screen: Easy / Medium / Hard** (Facile / Moyen / Difficile). They mainly set how often and how hard random events hit: 22 % / 40 % / 62 % event chance per turn, severity caps 1 / 2 / 3. The Gulf Stream shutdown only happens in Hard.
- **Options button** on the title screen and in game: save / load (one slot, JSON in `user://`), music on/off, back to main menu.
- **Light background music** during play: **Celtic harp for the Northerners, Celtic flute for the Tropicals**, switching with the faction. Both tracks (mono 22 050 Hz, about 36 to 40 s, looped) are **procedurally synthesised** by `tools/generate_music.py` (Python + NumPy): Karplus-Strong plucked strings in D Dorian arpeggios for the harp, sine waves plus breath noise and vibrato on a 6/8 air for the flute. No recordings, no external assets, no third-party attribution needed.
- **Settings for mid-range Android phones**, with the Xiaomi Redmi Note 9S (1080x2400, 20:9) as reference: `gl_compatibility` renderer (desktop and mobile), portrait, `canvas_items` stretch with `expand` aspect (20:9 screens get a taller play area without cut UI), large touch targets, and an `export_presets.cfg` for Android (arm64-v8a, min SDK 24, target SDK 34, Gradle build) **without any signing secret**.

### Inherited from v0.1

- Title screen, then choice of faction, mode (**Free**: switch faction mid-game while the other side is played automatically; **Fixed**) and beginner hints.
- Stylised map (Sahara or Europe) with **2 × 8 octagonal territories**. Colours: **pink** = being managed, **blue** = Charney stage reached, **light/dark** tint = economy, **green/grey** = soil quality.
- Popup per territory: Carbon-Hydrix value (Tropicals) or cultural value (Northerners), relief view, 3 task slots with progress bars, cost, technical means, duration, completion order and dependence on the other faction.
- **Next turn** button: task progress, economy, random events (drought, El Niño, hurricane, fire, pandemic, trade conflict over fossil resources; positive: Tour of Europe by velomobile, falling CO2 emissions, generous monsoon), gauge drift.
- **ALERTS** button: followed IPCC scenario (SSP), colour-coded alert list and alert map layer; tapping a territory shows a 3-line tip for 3 s; back to the main layer on an off-territory tap or after 5 s idle.
- **Failure lessons** after every lost task.
- Endings: **retirement** in the restored paradise ("You see, this used to be a desert, and look at the paradise it has become! We must protect it.") or **game over** if rebellion or world-war risk reaches 100.

### Known limits

- The debug APK has not yet been tested on a physical phone.
- Music has not been listened to on a device yet; tests are automated and headless.
- Balancing is rough: out of 200 automated AI-vs-AI games, 67 wins, 38 losses, 95 undecided.
- Not implemented yet: multiple-choice diplomacy, fund transfers, per-bot units, detailed photogrammetry map of a territory.

## Specification summary

### Intent

- A **simple Android game**, the starting point of a more immersive **PC and console** project, then of an **ecology-learning metaverse** set in an alternative reality: another way to approach climate, finance and agriculture management.
- **Learn ecology** to answer planetary, agricultural, financial and conflict threats.
- Imagine a **future without phosphorus-shortage wars**, thanks to the agro-ecological development of the Sahara and Europe, extended to the whole world in version 2.
- The player embodies a **hero** with a job and a career up to **retirement**.
- Engine: **Godot**. Currency: **Carbon-Hydrix**.

### Founding principles

- Two linked threats: desertification and the depletion of phosphate rock (a shortage projected around 2045, #phosphoruscrisis: this is a **projection**, not a historical fact).
- Climate side: trigger the Charney effect ("Green Cooling"): plant cover lowers albedo and turns heat into evapotranspiration, which can restart rainfall.
- Soil side: close the phosphorus and nitrogen loops in self-sufficient villages: **dry toilets**, thermophilic compost (up to 80 °C), legumes, mycorrhizae.
- Two tracks: **emergency first** (no luxury: "taking the emergency seriously feeds hope"), then **post-crisis comfort** ("luxury feeds comfort and well-being").
- Building with **glass bricks**, without a dedicated prototype.
- Water: no desalination and no earth-tube condensation in the inner Sahara; boreholes, cisterns and, in the long run, biotic pumps.
- **Pacifist** line: any military role is limited to economic emergency halt, supply logistics and public order. "**Reforestation grenades**" are **aerially dropped seed balls** and nothing else.
- Rigour and respect: sourced facts kept apart from projections, no stereotypes of origin or religion, no colonial polemics.

### Game loop

One turn is one year, from 2027 to 2045 (the projected shortage date). Each turn: read the other faction's expectations, pick a territory, assign tasks in the right order, resolution (success, or explained failure), consequences (gauges, events), diplomacy and finance, next turn. You only win by cooperating.

### The two factions and their levers

- **Northerners** (Europe map, cultural value): cut CO2 and make material and energy sobriety desirable. Levers: fewer product references, freed working time, energy sobriety, fusion research, robots; device **modularity**; amateur **repairability**; **comfort**; **bulk** shops and reusable packaging; **transfer of non-recyclable waste to Sahara reforestation camps** (incinerator heating); **remote schooling**; **organised campsites**; **culture and talent**; **velomobile factories**; less coastal fishing (requested by the Tropicals for argan trees).
- **Tropicals** (Sahara map, Carbon-Hydrix value): regenerate degraded land and create agro-ecological phosphorus offset areas before 2045. Levers: **water** (boreholes, cisterns, biotic pumps); **earthworks** (terraces, small dykes, catchment grids); **nurseries** (free tubes, salt-tolerant species); **compost**; **aerial seed balls**; **date palms** (including bioethanol); **argan trees** with controlled tree pasture; **cereals and legumes**; **dry toilets** to recover phosphorus.
- Each lever has a cost, effects and an expectation in return from the other faction.

### Bots as cooperation levers

Each bot has a tab, an icon in the scrolling left column, a central problem, levers offered to the other faction and, later, its own units. No bot is highlighted.

### Territories, tasks and consequences

- The map is split into **octagonal territories**. A tap opens a **popup**: value, beginner tips and a queue of **task slots**.
- Several tasks can run in parallel but must **finish in order** (for example borehole and grid, acacia hedge, dry toilets, then planting). Cost follows the scale of the task.
- A task is lost if it does not deliver what the other faction expects, or if it hinders the player's own sites.
- Consequence gauges: taxes, public order, rebellion, world-war risk, capital. If rebellion or world-war risk hits the critical threshold, both factions lose.

### Map, layers and ALERTS

- Main layer: **pink** (territory being managed) and **blue** (Charney stages reached, biotic pumps, regular hydrology), with economy (light/dark) and soil (grey/green) tints.
- **Alert layer**: same territories, coloured by unmet critical thresholds.
- **ALERTS** button: IPCC scenario (SSP) and colour-coded climate or cultural problems. Tapping a territory shows a 3-line tip for **3 seconds**, grounded in real studies but never giving the exact answer. Back to the map on an off-territory tap or after **5 seconds** idle.
- Planned detailed view: photogrammetric relief, wadis, water points; for the Northerners, public spaces (roads, car parks, forests, farm plots) to redevelop through multiple-choice decisions.

### Modes, difficulty and events

- **Free** and **Fixed** modes; **Easy / Medium / Hard** difficulty setting event frequency and severity.
- Climate events by severity: droughts, floods, fires, El Niño and La Niña, cyclic hurricanes, pandemics, trade conflicts; **Gulf Stream shutdown in Hard only**.
- Positive events: **Tour of Europe by velomobile**, **falling CO2 emissions**, generous monsoon.

### Diplomacy, finance, ranks

- **Diplomacy** as multiple-choice arrangements between decision makers, following the project's rules (for example, training before skills transfer).
- **Finance**: fund transfers sized by project earnings and estimated damage.
- Score, **ranks**, beginner tips.

### Learning by failure

Every failure explains afterwards what went wrong and what was needed, and unlocks a discovery note. Before acting, hints stay empirical and never give the answer. Planned: "Retry with a hint" and partial rewards.

### Hero, jobs and career

- On mobile: a profile (free name, faction, starting job), a badge and a level.
- Six mobile jobs: nursery grower, hydrologist, earthworks operator, composter, solar builder, diplomat.
- Career: apprentice, technician, team leader, site manager, retiree.
- Retirement ending: if both factions' goals are met without rebellion or war, the grandparent and grandchildren look at the re-greened landscape. Otherwise, a game-over screen with the list of lessons.

### Discovery notes

Small cards unlocked by successes or explained failures, kept in a notebook, drawn from a **timeline of climate and ecology discoveries** (24 milestones, from Fourier in 1824 to Kunming-Montreal in 2022, including Cordell et al. on phosphorus in 2009). The full navigable timeline is reserved for PC and console.

### Lightweight on Android

Content in JSON files, graphics drawn by code, short music loops: the game must stay light and run on common Android phones.

## Run

1. Install [Godot 4.3+](https://godotengine.org/download) (standard build, not .NET).
2. Open the folder in Godot (Import, `project.godot`) and press F5, or run `godot --path .`
3. Headless checks:
   ```
   godot --headless --path . --import
   godot --headless --path . --script res://tests/smoke_ui.gd
   godot --headless --path . --script res://tests/simulate.gd
   ```

## Export for Android

The provided `export_presets.cfg` targets Android (arm64-v8a, min SDK 24, target SDK 34, Gradle build, portrait) and contains no signing secret. Install JDK 17, the Android SDK and the Godot 4.3 export templates, set them in *Editor Settings > Export > Android*, create a debug keystore, then *Project > Export > Android*.

## Roadmap

- **v0.2 (current)**: game loop, two factions, ALERTS, failure lessons, discovery notes, three difficulty levels, technical means, save/load, generated music.
- **v0.3 and next (Android)**: APK export and phone tests; English in-game text; map with edge-to-edge territories, imaginary place names and textures; ending images; balancing; multiple-choice diplomacy; fund transfers; per-bot units; multiple save slots; detailed photogrammetry map; ranks; light hero and jobs.
- **Android V2**: world map, more jobs and levers.
- **PC and console**: embodied hero, deeper career, full timeline.
- **Immersive metaverse**: alternative reality, whole world.

### Future updates

What could not be done in this version because of the project's economic constraints:

- video;
- graphic design;
- small figurines and miniatures;
- gameplay improvements;
- testing and bug fixes;
- balancing the response levels of the different factions;
- refined scientific details presented in a more playful, less text-heavy way (funny animations);
- textures;
- immersive images in windows, pop-ups and menus;
- multiplayer mode;
- making the whole game more pleasant.

Production strategy:

- heavy files (images, videos) will be generated at the very end of development, to save computing time and avoid energy-hungry server workloads;
- 3D will be introduced progressively: a new 3D branch of the Android game will be created once the 2D version is finalised;
- the Android version will then serve as the base for the PC and console versions, each on its own branch, possibly under different names.

Fixes planned for the next versions:

- add the remaining languages (Chinese, Hindi, Arabic, Bengali) to reach the 10 most spoken languages, with proper fonts and right-to-left/complex script shaping;
- translate the long texts (lessons, event descriptions, discovery notes, endings) in every language;
- test the APK and the Web version on real phones (Xiaomi Redmi Note 9S first) and fix text overflow;
- fill the empty map cell currently shown as sea;
- add a project/app icon;
- listen to and polish the generated music and selection sounds;
- update the "Known limits" section (still partly written for v0.2);
- balance the game (simulations still give many undecided games);
- release builds signed for distribution instead of debug builds.

Note: in-game values are **gameplay orders of magnitude**, not scientific projections. Discovery notes rely on historical milestones, some of which are still to be double-checked before wide release.

## License

MIT, see [LICENSE](LICENSE). Author: zayangrtxu.

## v0.4

- Fixed: the difficulty buttons on the title screen are now one exclusive choice.
- New: gentle procedural title music, selection beeps on every button (toggle "Sounds" in Options).
- New: language selector (title screen and Options): English, French, Italian, Japanese, Portuguese, Spanish. Long lesson/event texts still fall back to English. Chinese, Hindi, Arabic and Bengali are planned.
- Japanese uses a subset of Noto Sans JP (SIL Open Font License 1.1).
