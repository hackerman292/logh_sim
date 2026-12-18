# Galactic Warfare

## Design brief

Single-player, turn-based galactic strategy and tactical fleet command on Windows PC first. The player chooses the Imperial Army or Free Alliance Nations and faces the other faction. Original art and setting draw on the scale and political atmosphere of space opera. The first milestone is a design proposal awaiting visual approval.

## Experience and loop

Inspect the galaxy, allocate supplies and assemble fleets, issue movement orders, resolve encounters, review losses and territorial changes, then advance the strategic turn. At an engagement choose simulation or personal command. Return the same surviving units and resource changes to the galaxy in either mode. A campaign ends when one faction controls the opposing capital and holds it for two strategic turns. Losing all command-capable fleets and shipyards is an additional defeat condition.

## Factions

The Imperial Army fields resilient, slow formations centered on battleships and command ships. Defensive coordination rewards staying together, while repositioning costs time. The Free Alliance Nations favor reconnaissance, cruisers and carrier coordination, with better movement and weaker sustained protection. Balance by equal deployment budgets and test matched scenarios across maps. Neither faction receives universal stat bonuses.

## Ships and fleets

Capital roles include battleship, dreadnought, flagship and battlecruiser. Combat roles include cruiser, heavy cruiser, destroyer and frigate. Support roles include carrier, fuel transport, ammunition transport, repair tender and reconnaissance vessel. Fighter groups include interceptors, bombers, heavy fighters and reconnaissance craft.

Each data definition has hull, shields, armour, speed, manoeuvrability, abstract attack strength and range, accuracy, fuel, ammunition, fighter capacity, detection and upkeep. Optional capabilities determine repair, resupply, reconnaissance and carrier operations. Battleships trade movement for durability and range. Interceptors excel against fighter groups and are vulnerable to heavy attacks. Transport capacity and operating range constrain deployments. Fighters are grouped for tactical orders and counted individually in losses.

Fleets have persistent IDs, a commander, an inventory, a formation and an order queue. Players can create, split, merge and rename fleets at compatible locations. Commanders grant bounded coordination bonuses. Transfers preserve ship IDs and supplies. Fleet strength estimates show composition and readiness.

## Galaxy

A seeded generator places systems in a bounded 2D area, builds a connected route graph, then adds a limited number of extra links. Assign opposing capitals at well-separated graph distances. Populate systems with planets, moons, stations, resource sites and checkpoints using configurable tables. Each body has an ID, owner, position, resource yield, defence, garrison and optional facilities. Validate connectivity and starting access to resources before accepting a map.

Strategic turns resolve movement along links, supply consumption, encounters, production and repairs. Systems under threat display a warning when known. Capturing a system requires defeating its defending fleet and garrison. Stations can be built or upgraded using credits and materials. Fuel routes require connected friendly supply sources. Inspect at galaxy, system and body scales. Initial prototype uses fixed facilities and a small seeded map.

## Tactical combat

The battlefield is a bounded plane with a tilted camera. Both sides have command points. Each round contains command selection, movement, combat, damage resolution and resource updates. Orders reserve points and show cost and predicted range. Movement is limited by speed and fuel. Resolve attacks against valid targets using range, accuracy, protection, shields and hull. Seeded randomness controls hits and critical events. Cooldowns and ammunition limit repeated attacks. Directional bonuses reward flanking within bounded limits. Fighter interception reduces incoming fighter pressure. Retreat requires reaching an exit zone and spending an order.

Formations apply explicit trade-offs. Line offers balanced coverage. Defensive improves nearby support protection at reduced speed. Wedge concentrates attacks with exposed flanks. Encirclement rewards pressure from multiple directions but requires space. Interception improves response against fighter groups. Carrier protection improves nearby carrier defence. Flanking trades cohesion for repositioning. Check class eligibility and actual spacing before applying bonuses.

Automatic resolution runs the same battle rules without the interactive presentation, using AI orders and a round limit. The report records starting forces, destroyed and damaged ships, fighter losses, ammunition spent, survivors and outcome. Record ordered events and seed for a later replay viewer. On timeout, use objective control and remaining readiness, with a draw if tied.

## AI

Strategic AI scores expansion, defence, supply needs and threats before assigning fleets. Tactical AI evaluates legal orders, prioritizes achievable objectives, protects support ships and avoids wasteful attacks. Easy uses a small candidate set, Normal evaluates immediate outcomes, Hard adds a short lookahead, and Expert coordinates several fleets and anticipates threats. All use the same rules and resources. Log decisions for test scenarios.

## Interface and sound

The galaxy screen combines a navigable map, system inspector, fleet list and end-turn control. Tactical view shows selected units, legal destinations, target previews, command points and an event log. Provide multi-selection, keyboard shortcuts, pauseable animations and accessible faction markers alongside color. Reports link back to surviving fleets. Audio uses separate buses for music, interface, engines and combat. Trigger cues from events with distance and concurrency limits, with independent volume controls.

## Rendering

Use a 3D scene with a constrained, tilted orthographic camera and modest perspective option. Simulation coordinates remain two-dimensional. Map units onto the scene plane with small cosmetic height offsets. Use original low-poly meshes with layered surfaces, directional lighting, restrained emissive accents and class-specific silhouettes. Render planets as spheres with atmospheric rims, with distant stars and nebula layers providing parallax. Allow pan, zoom and bounded rotation. Draw selection and range overlays in world space and labels in screen space.

Visual effects subscribe to resolved events. Animate movement, shield impacts, abstract energy effects and destruction with pooled particles. Use mesh detail levels, spatially grouped instances and reduced effects at distance. Profile on a defined reference machine before setting fleet-size targets. Maintain clear silhouettes at tactical zoom.

## Technology and architecture

Recommend Godot 4 stable with typed GDScript, 3D rendering and Control-based UI. Use Blender for original meshes and glTF 2.0 export. Store definitions in versioned Godot Resources or JSON with validation. Git tracks sources and small exports, with Git LFS for large binaries if needed. Pin the chosen engine release at project setup.

Separate the simulation from scenes and nodes. Domain objects include Faction, Spacecraft with capability data, Galaxy, StarSystem, CelestialBody, Fleet, Formation, Commander and Unit. Compose role capabilities for capital, support, combat and fighter behavior. BattleEngine coordinates TurnManager, DamageCalculator and CombatResolver. StrategicAI and TacticalAI use a shared DecisionEngine interface. A seeded random service owns randomness. Commands enter through validation and emit immutable events. Persistence stores versioned snapshots and seeds.

Presentation adapters include SpacecraftRenderer, BattlefieldRenderer, GalaxyRenderer, ParticleEffectManager, CameraController, AnimationManager and AudioManager. They consume snapshots and events without changing simulation state. Organize directories as domain, simulation, ai, data, presentation, audio, persistence and tests. Keep simulation tests runnable headlessly.

## Asset pipeline

Approve silhouettes and palettes first. Produce one low-detail mesh per faction battleship, then check both at gameplay zoom under the same light. Model class variants with distinct proportions, UV and bake surface detail, author restrained materials, export glTF and inspect in Godot. Add detail levels, engine glow anchors and effect attachment points. Record scale, orientation, material slots and provenance in an asset manifest. Expand only after the first pair is approved.

## Milestones and acceptance

1. Design and visual approval. Review this document and the schematic board.
2. Tactical prototype. Two factions, a small roster, movement, attacks, formations, AI, camera and basic 2.5D meshes. Complete a battle and verify seeded outcomes and resource accounting.
3. Strategic slice. Seeded galaxy, fleet movement, supply, capture, simulation and reports. Verify save/load and shared outcomes.
4. Expansion. Add facilities, support operations, difficulty levels and more ship classes. Test balance and rendering under increasing fleet sizes.
5. Polish. Expand approved art, audio, accessibility and replay. Profile and fix regressions before release.

At each milestone run domain tests, AI scenarios and a playable smoke test. Test invalid orders, resource conservation, map connectivity, deterministic replay and save compatibility. Record performance at representative zoom levels. Publish completed work, known issues and the next stage before expanding scope.

## Initial scope decisions

Windows desktop and single-player are proposed defaults. The prototype omits multiplayer, campaign narrative and complete ship coverage. Full strategic facilities and replay viewing follow the tactical prototype. These choices remain open for review.
