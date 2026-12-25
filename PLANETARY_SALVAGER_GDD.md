# Scrap Town — Game Design & Implementation Specification

**Version 0.3 · Scrap Town design direction**

**My Plot** opens by default. **The First Block** is a separate salvage job that ends at the gate. The [README](README.md) and [developer guide](docs/DEVELOPMENT.md) describe the playable build. The [game identity](#game-identity) sets the direction for the full game. Earlier wreck milestones are design history.

## 1. Vision

The player arrives in an abandoned industrial town with a small mobile recycling factory, a manual wrench and screwdriver. From the ramp they can pick their first job. Take the sign off a post, strip a parked car or open a workshop and see what is inside. Each load helps upgrade the tools and factory that will take apart larger structures.

**Anything in town that can reasonably be dismantled is potential salvage.** In this single-player, 3D first-person incremental game, a stripped street tells the story of the player's progress as clearly as the growing factory does.

### Design pillars
- **Tactile salvage.** Aim at recognizable fasteners and uncover the next layer of a machine as each part comes off.
- **Visible progress.** The player can see where they have worked, from a missing appliance door to a street stripped down to its frames.
- **Incremental growth.** Better tools and automation make familiar jobs easier.
- **A persistent home.** The mobile factory carries the player's workshop, personal belongings and upgrades between colonies.
- **Relaxed play.** Let players set their own pace without combat, hunger or deadlines. Make stock easy to see and handle in the workshop.

### Game identity

**Every day, the colony becomes emptier while your workshop becomes more alive.**

You are a human salvage contractor working alone on the industrial frontier. Sol Corporation holds a monopoly across the settled worlds. It owns and supplies the buildings, vehicles, tools and every household appliance. When it declares a colony a failure, the residents are evacuated. The corporation hires you to recover what they left behind.

You also owe that corporation credits for the ship and its mobile workshop. Each contract brings you closer to owning them outright. When you set a motor on the shelf, you face a choice. Keep it to build equipment for the next job, or sell it after departure to pay down the debt?

#### A familiar world on an unfamiliar planet

At first glance, the settlement could be a mining town on Earth. A truck sits outside a repair shop. A microwave on a kitchen shelf still shows the time. Beyond the roofs, an alien landscape stretches to the horizon. Keep the technology practical and retrofuturistic, with cream enamel, heavy steel, orange controls and faded corporate posters.

The player learns who owns the town by taking it apart. Sol's rising sun and SOL wordmark appear on its products. Appliances share cream enamel, charcoal framing and orange controls, while retaining recognizable shapes and functions. Open a microwave after working on a washer and recognize the motherboard and its mounting points. Standard parts, interchangeable devices and modular steel buildings all follow the corporation's manufacturing standards.

#### The workshop is a second home

The mobile factory is the one familiar place the player takes to every job. Recovered materials can go into a better tool or a radio. Both choices count as progress. A personal upgrade can earn its place simply because the player enjoys coming home to it.

Let the player make the space their own over time. Possible comforts include a coffee machine, a better chair, warm lamps, a plant or a small keepsake from each colony. Leave the half-dismantled appliance where the player put it and the mug on the bench beside it.

#### Solitude

Give the player room to feel alone. No loneliness meter or obligatory sleep and meal routines. On the walk back at dusk, the player passes rows of dark houses. A song drifts around the corner before the workshop comes into view. Its windows are the only ones lit, and the player remembers leaving the lights on.

Use the [workshop radio](#workshop-radio-and-solitude) to make that return audible. Away from the workshop, leave space for the wind, the player's footsteps and the sound of their tools.

#### Open storytelling ideas

- **A machine with a past.** Under an appliance cover, inspection stickers from three different colonies suggest that the same machine has made this trip before.
- **What counts as failure?** An intact neighborhood and a corporate closure notice could leave players wondering whether the colony was uninhabitable or simply unprofitable. The corporation's motives remain open.

## 2. Core gameplay loop

1. Arrive at a failed colony, park the mobile workshop and choose what to recover.
2. Undo fasteners to expose the next layer. Separate metal scrap from valuable components.
3. Shred and smelt scrap. Carry batches of iron ingots to the shelves. Store valuable components intact.
4. Craft with recovered stock or keep it for sale. Continue salvaging until ready to depart.
5. Choose **Leave Planet** to open the [departure menu](#departure-menu). Sell selected cargo, buy fuel or equipment and put credits toward the ship and workshop debt.
6. Take another contract or spend fuel to revisit a planet. The colony retains the work already done.

These are the [full-game economy rules](#salvage-and-crafting). The [playable build](README.md#the-first-block) still uses Metal and Circuits.

## 3. World and mobile factory

### World
Build recognizable streets, homes, service yards and industrial sites with room to park the crawler and carry loads back to its ramp. A truck outside a fenced workshop, a kitchen inside a house and a tank beside a factory should each offer several places to start. Keep the low-poly silhouettes, warm desert tones, cool industrial machinery and orange interaction accents.

### What can be salvaged

The same rule applies outdoors, indoors and inside larger assemblies. These examples illustrate how a player might break each object down.

| Town objects | Possible salvage |
|---|---|
| Houses and metal shacks | Doors, wall panels, roofing and supporting beams |
| Abandoned cars and trucks | Wheels, doors, body panels, engines and frames |
| Streetlights and road signs | Lamp heads, sign plates, brackets and posts |
| Fences and gates | Gate leaves, hinges, fence sections and uprights |
| Furniture and appliances | Shelves, table legs, appliance casings and motors |
| Garages and workshops | Shutters, workbenches, tools and machinery |
| Electrical infrastructure | Cable runs, junction boxes, transformers and poles |
| Warehouses and factories | Racking, loading doors, production machinery and structural frames |
| Water towers and industrial tanks | Pipes, valves, tank sections and support legs |

### Appliance expansion and older device rework

**[Shared components](docs/APPLIANCE_CATALOG.md#shared-pump-and-heating-element).** The washer and dishwasher share a pump. All five appliances use the same heating element.

**Current appliances.** The washer, dryer, dishwasher and electric oven are 1 m cubes. The countertop oven measures 1 × 0.5 × 0.66 m. All five share fastener sizes and a motherboard. The dryer's door hinges on the right. The dryer has no pump. Lift off the washer or dryer lid to reach the heater at the back. The dishwasher keeps its motor, pump and heater behind the rear panel to leave room for dishes. Both ovens have rear heater access. Only the full-size electric oven has burners. All five machines are available in First Block and My Plot.

**Direction for future work.** Expand the range of household appliances found in the colony and bring older device implementations up to the current appliance standard. The goal is for each machine to feel like a recognizable object with its own teardown, while shared corporate components make skills carry over between machines.

- Give each appliance a readable exterior, a believable internal layout and more than one place to begin when its construction allows it. Covers, doors and access panels should reveal the parts they protect.
- Reuse shared components where they make sense, including their recognizable size and mounting patterns. Give each appliance distinctive parts and dependencies that explain what it does; avoid making every machine the same teardown with a different shell.
- Let the player remove fasteners, lift individual full-size parts, carry or place the remaining assembly, and store intact valuable components. Metal loads go to the Shredder; valuable components remain intact for storage and crafting.
- For older devices, retain their identity and provide a clear dismantling route while bringing their construction, interaction, component handling and feedback into line with the newer appliances. Preserve part identities and existing save progress when an old design is already in use.
- Place new and revised devices where players can approach their service sides and understand what blocks the next part. Make them available in My Plot when supported, and fit them naturally into future homes, workshops and industrial sites.

Future appliances and their rollout order remain open. Define the parts and yields for each new device, then check the route, balance and save compatibility in play. See the [device construction standard](docs/DEVICE_STANDARD.md) for illustrated examples and current yields.

### Town salvage rules

- **Give every plausible object a removal path.** A road sign still comes apart even if it helps the player navigate. A cabinet inside a workshop is salvage even if the player leaves the building standing.
- **Keep small details with their assembly.** A handle can come away with a door. A sign plate can come off separately from its post. Once the assembly is gone, its trim, lights, labels and collision must go with it.
- **Make restrictions understandable and temporary.** Show which fastener, supporting load or tool requirement blocks removal. For example, take down a streetlight's lamp head before removing its pole. A dismantlable object must never stay permanently decorative because the starting wrench cannot handle it.
- **Preserve each load.** Dropping, carrying, shelving and reloading a part preserve its identity. Only metal scrap goes to the Shredder. Dismantling ends when a valuable component comes free.
- **Leave a lasting change.** A missing gate opens a route. An empty workshop stays empty. Removing a support must never leave a roof, cable or tank floating above the ground.

### Factory layout
Suggested initial dimensions: approximately 12 m long by 6 m wide, one accessible deck, with a rear ramp. The following is a conceptual floor plan, not a required exact geometry:

```text
                  FRONT / TRAVEL DIRECTION
          +--------------------------------+
          | Upgrades       | Navigation     |
          | Drone bay      | Refinery kit   |
          |--------------------------------|
          | Iron ingots    | Components     |
          | Sleeper        | Radio          |
          |--------------------------------|
          | 02  Smelter    | Workbench      |
          |                |                |
          +---------- REAR RAMP ------------+
          01  Shredder     COLONY
```

The Shredder sits at ground level beside the foot of the rear ramp. The loading bed points out into the yard and takes a 1 × 3 m wall sheet flat, short edge first. From the ramp, the Smelter is inside on the left and the Workbench is on the right. Keep the ramp and central aisle clear for carrying loads between the yard, stations and shelves.

### Workshop storage

The shelves inside the mobile workshop are the player's physical inventory. Walking down the aisle should reveal how much iron is in stock and which components are available for crafting or sale. Use the existing modular shelving system as the starting point.

| Stock | How the player handles it |
| --- | --- |
| Iron ingots | Collect several at once from the Smelter and stack them in visible rows on workshop shelves. |
| Motors, motherboards and other valuable components | Place each part individually at its original size. Pick it up again when needed. |
| Personal belongings | Keep tools, decorations and souvenirs aboard between contracts, separate from cargo selected for sale. |

**[Playable storage](README.md#workshop-storage).** The player carries up to five iron ingots per trip. Three shelves each hold 120 ingots in four rows of six stacks, five high. First Block saves both racks. Upgrades can draw Metal directly from the Smelter and the rack.

The opposite rack has three shared shelves for intact components. **One unit (1 U) is 5 cm**, the width of a motherboard standing on edge. [Component dimensions](docs/DEVICE_STANDARD.md#shared-components) use whole units. Each shelf spans 40 U (2 m). A washer motor takes 6 U. Every component snaps to the same 1 U grid across and into the shelf. Motherboards stand on edge without dividers. The wheel moves parts in 1 U steps through the usable depth of 15 U on the upper shelves and 21 U on the bottom shelf, which fits the industrial motor.

Later, the player can craft an upgrade that moves finished ingots from the Smelter to storage automatically. Dedicated holders and personal belongings remain future work.

### Workshop radio and solitude

**[Playable radio](README.md#workshop-radio).** The workshop radio comes installed in My Plot. In First Block the player can build it with recovered materials at the Workbench. Frontier FM and Orbit AM play original music. The existing workshop has an open ramp. Solid walls and closed doors in the sound path muffle the broadcast. A closable workshop door and spoken broadcasts remain ideas for later.

The player should be able to hear the workshop before they can see it. Music comes from physical sources in the world. There is no continuous background score. Out of earshot, the player hears wind, footsteps, tools and the occasional creak of loose metal.

The radio plays from its position in the workshop. Use these distances from the speaker as initial listening targets at normal volume, with the door open and a clear path outside. Blend smoothly between ranges and tune them by ear during playtesting.

| Listening position | What the player hears |
| --- | --- |
| Inside the workshop | Clear, warm music with a distinct direction |
| Outside, within 5 m | Music carries clearly through the doorway |
| 5–10 m | Music blends with the machinery and wind |
| 10–25 m | The song sounds faint and slightly muffled |
| 25–40 m | Only occasional phrases rise above the wind |
| Beyond 40 m | The radio fades out completely |

The volume knob changes how far the music carries. Closing the workshop door or walking behind a building muffles the sound. Opening the door brings back the higher notes. The broadcast keeps advancing while the player is away, even beyond audible range. The player can switch the radio off completely.

**Possible stations.** Corporate ads and announcements, old songs from Earth, frontier folk and blues, an emergency frequency with intermittent automated messages, and recordings of local broadcasts made before the evacuation.

**Listening playtest.** Leave a song playing and walk past the last audible notes. Carry a salvaged motor back along a route that hides the workshop from view. Listen for the first hint of music and try to locate the workshop by ear. At the entrance, open and close the door. The sound should change while the song continues uninterrupted.

### Travel in the original wreck prototype
For MVP, the player selects the unlocked destination from the navigation console. Use a short fade/loading transition, optionally with track motion and engine audio, then load the next site. Keep the factory and player progression. Spawn the player inside the factory. Continuous driving, moving-platform physics, and seamless terrain streaming are explicitly deferred.

## 4. Player and harvesting

### Controls (PC)
| Input | Action |
|---|---|
| WASD | Move |
| Mouse | Look |
| Space | Jump |
| Shift | Sprint |
| Hold left mouse | Unscrew the targeted bolt or work on a wreck part |
| E | Pick up a component, collect output or use a station |
| G | Drop the carried component |
| Escape | Pause or close station UI |

Use a centered camera raycast, default range 3 m, and a small crosshair. Only the nearest valid collider may be targeted; no harvesting through walls. Mouse is captured during gameplay and released while station menus are open. UI interaction must not trigger harvesting.

### Original wreck and backpack rules
The following durability and direct collection rules apply to the original wrecks and loose bundles. Town components follow the physical salvage rules in section 3.

A wreck is assembled from individually authored detachable meshes and colliders, not an arbitrary voxel destruction system. Each part has a stable ID, durability, required tool tier, resource yield, and optional prerequisite part IDs. Example: remove two armor plates to access the battery behind them. Dependencies must be acyclic.

Part states: locked → available → being harvested → removed. Locked parts explain why they cannot be harvested. Release input or look away to stop work; partial damage persists. When durability reaches zero, atomically grant the configured loot once, disable the collider, remove the mesh, and expose any newly available parts. Do not use physics debris as authoritative loot. Cosmetic debris and sparks may be pooled.

When the backpack cannot hold the full yield, block completion (show Backpack full) until space is available. Do not discard loot or duplicate it. Loose salvage uses the same inventory rules.

### Tool progression
- The basic manual wrench removes town fasteners and works on tier-1 wrecks at 10 durability damage per second. It remains available for bolts after the powered cutter unlocks.
- Tier 2: powered cutter, 25 damage/sec, access to reinforced parts.
- Tier 3 (post-MVP): plasma extractor, 70 damage/sec, greater range and advanced parts.

Provide sound, sparks, a short completion effect and a clear progress bar. No screen shake by default; optional small feedback only.

## 5. Economy and upgrades

### Salvage and crafting

**Confirmed full-game design.** Each recovered part follows one of two paths.

| Category | Examples | Processing | Uses |
| --- | --- | --- | --- |
| Metal scrap | Sheets, beams, appliance casings and structural frames | Shredder → metal shreds → Smelter → physical iron ingots | Craft with the ingots or sell them after departure. |
| Valuable components | Electric motors, motherboards, transformers, compressors and magnetrons | Remove the part from its host and keep it intact. | Use the whole component in a recipe or sell it intact after departure. |

**A valuable component is the final unit of salvage.** The player still unbolts a motor from a washer or unscrews a motherboard from a microwave. Neither part can be dismantled further, shredded or smelted. The [Workbench](README.md#workbench-crafting) shows each recipe and its source parts. Crafting consumes the selected parts and ingots once. A motor fitted to a machine is no longer available for sale.

#### Scrap yields

Each removable wall sheet gives **40 scrap**, including a 1 × 3 m sheet. A solid appliance panel gives **10 scrap** and a panel with a cutout gives **5 scrap**. On the four 1 m appliances, each door and control panel gives 5 scrap and each frame gives 15. Washer and dryer drums give 10 scrap each. Other metal loads use their recipe's size and weight grade. The Smelter queues one iron ingot for every **20 scrap** and retains the remainder across deliveries. The First Block saves the remainder. Show the yield before dismantling and show saved scrap at the Smelter.

#### Illustrative recipes

These examples show why a player might keep a component. Ingredients and quantities are provisional.

| Craftable item | Example inputs |
| --- | --- |
| Radio | Motherboard, speaker, iron ingot |
| Electric wrench | Motor, battery, iron ingots |
| Conveyor belt | Motors and iron ingots |
| Automated ingot storage | Motors, motherboard, iron ingots |
| Workshop refrigerator | Compressor, motherboard, iron ingots |

### Departure menu

**Sales unlock only after the player leaves the planet.** For the first version, selecting **Leave Planet** ends the surface visit and opens a single trading menu. The transition needs no flight sequence or explorable station. While still on the surface, the player can review cargo and its estimated value. Estimates never award credits.

| Menu action | Result |
| --- | --- |
| Sell cargo | Choose iron ingots and intact components to sell for credits. Unsold stock stays on the shelves. Personal belongings and installed equipment stay aboard. |
| Buy supplies | Spend credits on fuel, equipment and other available goods. |
| Repay debt | Put credits toward the outstanding balance owed to the corporation for the ship and workshop. |
| Choose destination | Take a new contract or return to an earlier planet. Returning costs fuel. Missing parts, partially dismantled structures and other work left behind persist. |

The starting debt, repayment terms, prices and shop catalogue remain open. Fuel is purchasable in the menu. Fuel pricing, consumption and travel costs are deferred for a later discussion.

**Current build.** Three scrap stacks and one intact battery box fund the ratchet and powered cutter. First Block ends its demo objective at the gate. Planetary trading remains planned.

### Original wreck prototype economy

The following conversion rules, prices and starting budget document the earlier wreck prototype. Use the full-game rules above for colony salvage and trade.

Start with just two raw resources (Scrap, Electronics), two refined resources (Metal, Circuits), and one site objective token (Recovered Core). The backpack holds raw resources only; refined resources are stored in the factory. Core tokens are tracked separately and cannot be accidentally spent.

Deposit transfers all carried raw resources into factory storage. Refinery operates automatically: 1 Scrap → 1 Metal; 1 Electronics → 1 Circuit. Base processing is 2 units/sec total, with deterministic queue order (Scrap first, then Electronics). Process fractional elapsed time correctly; preserve queue and accumulator in saves. No power or fuel costs in MVP.

#### Initial balance (tunable, not playtested)
| Upgrade | Cost | Effect |
|---|---|---|
| Cutter speed I | 20 Metal | +50% base tool damage |
| Backpack I | 15 Metal | Capacity 20 → 40 |
| Refinery I | 25 Metal, 5 Circuits | Throughput 2 → 5 units/sec |
| Powered cutter | 45 Metal, 10 Circuits | Unlock tier 2; base damage 25/sec |
| Salvage drone | 60 Metal, 15 Circuits | Hauls or disassembles according to the equipped attachment |
| Backpack II | 50 Metal, 10 Circuits | Capacity 40 → 80; requires Backpack I |

Speed I remains effective after cutter replacement. Upgrades are one-time purchases and must be applied only after checking prerequisites and all costs. The drone is optional for site completion. Upgrade effects must be visible (tool model change, storage crates, running machinery, physical drone or dock).

#### Example first site budget
| Part type | Count | Durability each | Yield each | Tier |
|---|---:|---:|---|---:|
| Outer plates | 30 | 20 | 5 Scrap | 1 |
| Frame segments | 12 | 40 | 6 Scrap | 1 |
| Cable modules | 12 | 15 | 2 Electronics | 1 |
| Reinforced housings | 8 | 65 | 8 Scrap | 2 |
| Control modules | 4 | 35 | 4 Electronics | 2 |
| Core | 1 | 80 | 1 Recovered Core | 2 |

First site has 222 Scrap and 24 Electronics accessible at tier 1 before dependencies; ensure level layout actually permits these parts to be accessed with the starting tool. The powered cutter must always be attainable without automation. Drone cost is optional; show guidance to prioritize powered cutter if needed. The core is accessible only after designated housing and control modules are removed. A core grants destination access, not a consumable travel cost.

## 6. Automation

### Drone mechanics

**Full-game plan.** The player has one drone throughout the game. Its equipped main component gives it one job at a time.

- **Haul** — Carry scrap or intact components, one object at a time.
- **Tools** — Disassemble objects using a tool the installed CPU supports. Stop when a valuable component is free.

| Component slot | What it controls |
| --- | --- |
| Main component | Which attachment is equipped and therefore which job the drone performs |
| CPU | Maximum tool level the drone can use |
| Battery | How long the drone can work between charges |
| Engine | Movement speed |
| Antenna | Operating range from the factory |

When the battery runs low, the drone automatically returns to the factory to recharge.

### Existing automation constraints

Respect part dependencies and use the same atomic completion path as manual harvesting. A part can have only one active worker. Player interaction can preempt the drone. Stop and release reservations before unloading a site. Do not regenerate depleted wrecks.

Other post-MVP ideas include automated cutting arms, magnetic cranes, factory-mounted extractors, specialized processing modules, and recovered technology that changes factory capabilities.

## 7. Progression and content

| Stage | Wreck | Factory evolution | New mechanic |
|---|---|---|---|
| 1 | Industrial town and abandoned mining hauler | Small tracked workshop | Manual disassembly and recycling |
| 2 | Crashed cargo shuttle | Expanded industrial crawler | Reinforced components and the salvage drone |
| 3 | Mining platform | Heavy extraction rig | Large component lifting |
| 4 | Colossal machine / starship | Mobile megafactory | Mass disassembly |
| 5 | Alien megastructure | Advanced mobile refinery | Exotic technology |

Only stages 1–2 are needed for the prototype. Site 2 can be a small graybox test wreck with a different silhouette. Future core modules may unlock new factory chassis or harvesting capabilities. Prestige is not required; do not introduce resets until the base loop is validated.

## 8. UI and visual direction

Minimalist HUD: small center crosshair; backpack capacity and raw counts; contextual target name, durability bar, and locked reason; unobtrusive collection notifications. Station menus show current level, next effect, price, prerequisites and purchase button. Refinery UI shows pending materials and production rate. Navigation UI shows site name, completion and locked/unlocked state. Avoid permanent large upgrade panels or mobile-game-style currencies on screen.

Use primitive meshes and simple materials initially. Wrecks must read as recognizable engineered objects with outer shells, inner frames, cables and modules. Prioritize good scale, lighting, silhouette, and feedback over detailed textures. Distinguish harvestable and locked parts with subtle outlines plus text, not color alone.

## 9. Technical implementation proposal

Target Godot 4.x, GDScript, desktop PC. If an existing repository uses a compatible version or established architecture, preserve it. Otherwise create a clean Godot project. Use typed GDScript and signals. Avoid monolithic main scripts.

```text
project.godot
scenes/
  main.tscn
  player/player.tscn
  factory/mobile_factory.tscn
  factory/processing_station.tscn
  factory/refinery.tscn
  factory/upgrade_station.tscn
  factory/navigation_console.tscn
  sites/site_01.tscn
  sites/site_02.tscn
  salvage/salvage_part.tscn
  automation/salvage_drone.tscn
  ui/hud.tscn
scripts/
  player/first_person_controller.gd
  player/salvage_tool.gd
  salvage/salvage_part.gd
  salvage/salvage_manager.gd
  factory/refinery.gd
  factory/upgrade_station.gd
  automation/drone.gd
  systems/game_state.gd
  systems/save_manager.gd
  systems/site_manager.gd
data/
  parts/
  upgrades/
  sites/
tests/
  README.md
```

Use Resource definitions for part, upgrade and site data. Keep runtime mutable state separate from definitions. GameState owns inventory, upgrades, unlocked sites and progress. SiteManager owns active site lifecycle. SalvageManager coordinates part lookup, dependency checks and worker reservations. Use signals for inventory_changed, part_removed, upgrade_purchased, core_recovered and site_changed. UI observes state and does not directly edit balances.

### Save system
For the full game, preserve the workshop's physical stock, personal belongings, crafted equipment, credits, outstanding debt, fuel and each planet's salvage state. A reload must preserve completed trades without paying for the same cargo twice.

**Original prototype save scope.**
Versioned local save under user://. Store current site ID, per-site removed part IDs and partial durability, raw backpack, factory raw/refined balances, refinery queue/accumulator, purchased upgrade IDs, recovered core IDs and unlocked sites. Derive upgrade effects from purchased IDs on load rather than stacking them again. Restore player at a safe factory spawn. Save after purchases, travel, core recovery and periodically during play. Write to a temporary file before replacing the previous save; retain a backup. Validate loaded data and handle invalid saves without crashing. No offline production in MVP.

### Performance
Aim for smooth 60 FPS on a reasonable desktop, not a measured guarantee. Avoid rigid bodies for every wreck component, per-part polling, and continuous expensive navigation queries. Use static colliders, event-driven dependencies, pooled cosmetic effects and simple drone paths. Profile before optimizing; record hardware and measured results when available.

## 10. Implementation milestones

**M1 — First-person graybox:** player controller, accessible factory interior, site 1, basic HUD and interactable parts. Verify movement, collisions, camera and targeting.

**M2 — Complete manual loop:** part dependencies, durability, finite backpack, Shredder drop-off, refinery and resource UI. Player can harvest, deposit, and refine without duplication or loss.

**M3 — Upgrades:** physical upgrade terminal, all essential tool and backpack upgrades, visible model changes, core extraction. Validate that the starting economy is sufficient.

**M4 — Travel and persistence:** navigation console, site 2, save/load, persistent factory progression, no regenerated wrecks on revisit. Travel must work even without the drone.

**M5 — Automation and polish:** one drone, feedback, sound placeholders, pause menu, performance pass, and regression tests.

Do not implement all milestones simultaneously. Finish and validate each before proceeding.

## 11. Acceptance criteria

- The player arrives in the abandoned industrial town with a basic wrench and an accessible mobile recycling factory.
- A player can remove a sign plate, leave its post standing, return after a reload and remove the post. No label, light or invisible obstacle remains.
- A player can strip the contents of a workshop independently of its shell, then dismantle the shell in a supported order.
- Salvaged metal can be shredded and smelted into physical iron ingots. The player can carry a batch and stack it on workshop shelves before unlocking automation.
- A recovered motor or motherboard stays intact. The player can craft with it or sell it after departure. Neither path can also pay out raw materials.
- No sale is possible on the surface. Leaving opens the trading menu, where the player can sell selected stock, buy fuel and equipment and repay debt. Unsold cargo remains aboard.
- Returning to a planet costs fuel and preserves previous salvage work.
- Player can walk out, target a plate, harvest it, and see the physical part disappear.
- Locked internal parts cannot be harvested before their dependencies are removed.
- Releasing input stops damage, and looking through an obstruction cannot harvest hidden objects.
- Full backpack prevents loot loss; every part yields resources at most once.
- Depositing and refining conserve materials according to the recipe.
- Insufficient funds prevent purchases. Successful purchases charge once, including comfort upgrades with no production bonus.
- Player can unlock the powered cutter, remove the first core, and travel to site 2 from a fresh game without cheats.
- Save/reload preserves resources, upgrades, core status, partial damage and removed parts; revisiting a site does not restore harvested components.
- Drone and player cannot receive duplicate rewards when targeting the same part.
- UI opens/closes correctly and does not cause accidental harvesting.
- Project starts without blocking script errors; report actual automated and manual test results, including any untested cases.

## 12. Instructions to Codex

Read this entire specification before writing code. Treat MVP sections as requirements and post-MVP sections as future ideas. Inspect the repository and existing project conventions first. If empty, initialize the proposed Godot project. Start with M1, using primitive placeholder assets and a recognizable mining hauler wreck. Do not require downloaded assets, paid plugins, or external services.

For each milestone: implement a working slice, run available parser/headless checks and tests, fix failures, and document changes, controls, test results and known limitations in README.md. Where a graphical manual test cannot be executed, state that explicitly rather than claiming success. Do not redesign the core loop or add unrequested systems. Keep balance values data-driven and easy to tune.

## 13. Design decisions awaiting approval

The abandoned industrial town, the small mobile recycling factory, the starting wrench and the town-wide salvage rule are confirmed design choices. The working title, tracked chassis, dry alien landscape, engine, resource balance, upgrade stations, travel transitions and no-combat approach remain prototype defaults for playtest feedback.
