# Galactic Warfare

A playable Godot 4 tactical prototype with a small strategic map. Choose the Imperial Army or Free Alliance Nations, deploy your fleet through connected systems, and command or simulate an engagement.

## Run

Open `project.godot` in Godot 4.8 or later and press F6/F5 to run the main scene. The downloaded Godot 4.8 Windows executable is also available locally under `.tools`, which Git ignores.

From this directory in PowerShell

```powershell
& '.\.tools\Godot_v4.8-stable_win64.exe' --path '.'
```

## Play

1. Choose a faction on the command screen.
2. Select a connected system and deploy, or advance the strategic turn. The opposing fleet moves toward yours.
3. When fleets meet, choose a personal command battle or automatic simulation.
4. In battle, click a friendly ship to select it. Shift-click adds or removes ships.
5. Click a destination in Move mode or select Attack and click an enemy in range. Right-click provides a shortcut. Orders cost one command point per ship and can be replaced before resolution.
6. Press Enter or select End turn to resolve orders. Press X to cancel selected orders. F cycles line, wedge and defensive placement for group moves.
7. Scroll to zoom, drag with the middle button to pan, use Q/E to rotate the camera, and P to switch projection. M and A select order modes.
8. Review the engagement report and return to the galaxy. Capture the opposing home system to win the campaign.

## Prototype scope

The galaxy has eight systems with a connected route network and one fleet per faction. Map positions, an extra route and resource values vary by seed. Resource values are informational at this stage. The strategic opponent advances along a shortest route toward the player. A decisive defeat ends the campaign.

The tactical roster contains battleships, cruisers and reconnaissance ships. Ships use original procedural 3D geometry on a 2D simulation plane. The battle engine supports shields, armour, ammunition, cooldowns, range, accuracy and flanking. Tactical AI uses the same order validation as the player. The battle ends after a fleet is destroyed or after 30 rounds, when remaining hull and shields decide the result. The prototype has basic effects and no audio, save/load, construction, supply networks, fighter groups or full campaign economy yet.

## Structure

- `domain/ship_catalog.gd` holds data-driven ship definitions.
- `simulation/` contains the battle engine, unit state, tactical AI and galaxy model.
- `presentation/` contains the 3D scene, ship geometry, camera, interface and galaxy view.
- `scenes/` contains the entry scene.
- `tests/` contains headless checks and a graphical capture harness.
- `docs/` contains captured previews.

The simulation owns state and seeded combat randomness. Presentation consumes events and snapshots. The current renderer uses Godot's Compatibility renderer for broad desktop support.

## Tests

With a Godot console executable on PATH, run from the project directory

```powershell
godot --headless --path . --script res://tests/battle_test.gd
godot --headless --path . --script res://tests/campaign_test.gd
godot --headless --path . --script res://tests/presentation_test.gd
```

The visual capture harness requires a graphical session

```powershell
godot --path . --script res://tests/visual_check.gd
```

It writes command-selection, galaxy and tactical screenshots to `docs/`.

## Next milestone

Expand strategic facilities and supply management, persist fleet losses and resource state, and add save/load. Then introduce carrier groups and support roles, improve tactical AI and balance, and replace prototype meshes with approved production art.
