# Misplaced Manifest ? Phase 1 review

This is a local experiment on feature/lost-package-recovery based on f8d3743. No changes to the release or online demo are required.

## Play

Open **Launch Misplaced Manifest.cmd** in this checkout. It uses the bundled Godot 4.5.1 with the user flag `--recovery`. **Launch Demo.cmd** still selects the existing game. For the exported browser build, run `python -m http.server 18768 --bind 127.0.0.1 --directory build/recovery` from the project and open [the local prototype](http://127.0.0.1:18768/?recovery). Leave out the query string for the usual game.

- Use Space for gas, Shift for braking, and WASD or arrows for screen-relative steering. On a touchscreen use the stick and pedals. Drag across the scene to orbit. G or a stationary VIEW hold recenters. C or a VIEW tap switches distance.
- Search the gold areas in any order. Drive close to the taped cartons to collect them. The white square on the map is the FedUp bay. The final package or a dry spell brings up a stronger search hint. There is no countdown.
- At zero energy the first wreck spills only the cargo aboard. Walk over the boxes and return to the van. Use X or the prompted button for repairs when no cargo spilled. The existing one-spill rule applies to later damage.
- With all eight, slow to a stop inside the bay for 0.8 seconds. Next Shift rerolls the manifest. The prototype credits one fleet completion per receipt in memory, with no lasting career, seasonal, orb or fleet rewards.

## Implementation

- `scripts/main.gd`, `menu_art.gd`, `dashboard_options.gd` and the dedicated launcher select the local experiment. The original ordered route, launch targets, dispatch, employment and seasonal code remains available outside the experiment. Zen and multiplayer have no new rules.
- `fixed_arcade_camera.gd`, `touch_controls.gd` and `arcade_world.gd` smooth the displayed bearing, view distance and framing. A short hold prevents building fades from toggling at edges. Only rendering materials and attached signs change. Static collision remains enabled.
- `lost_package_recovery.gd`, `recovery_manifest.gd`, `cargo_gameplay.gd` and `arcade_run.gd` handle site selection, vehicle pickups, shared wreck recovery and a locked dock pose. The manifest specializes the existing delivery ledger. The eight slots are unique within the shift ID. No additional pickups are generated after a spill.
- `winding_world.gd` adds open work areas at both existing ramps. `player_guidance.gd`, `cockpit.gd`, `compact_dashboard.gd` and `delivery_report.gd` present the search, hints and tally.

## Checks and limits

Run Godot with `--headless --fixed-fps 60 -- --recovery-test`. The test checks 64 seeded draws, the 24 site clearances and pickup approaches, camera damping and material restoration, spill identity, actual moving pickup, early and moving dock rejection, receipt and lock behavior, replay and empty-wreck recovery. Several steps deliberately reposition the van or spilled bodies to isolate those behaviors.

With the server running, use `node tools/browser_recovery.cjs` with the project's Playwright install or FEDUP_PLAYWRIGHT pointing to the Playwright module. Localhost capture mode uses the deterministic seed and repositions the van for review. It never grants packages or bypasses the docking hold. Review PNGs are in `build/review`. The standard query does not enable capture controls.

All pickups in this phase are ordinary cartons. Mailbox-specific stops and multiplayer stealing are outside the trial. The 5?8 minute target still needs an unassisted human playthrough. Emulated touch checks cannot establish physical device performance. Review whether a driver can find all eight, see the van around the towers, recover from a collision and understand the report without coaching.


## Local verification on December 18

Passed the native recovery scenario, including occupied center fallback, and the Godot Web export and Chrome sequence. The landscape and portrait touch fixtures used the same relative drag and settled at about 89 degrees. The desktop test also entered the ordinary prototype without the capture switch.

Existing release boot, winding, career, Turkey Trail, inventory, gamepad, camera obstruction, city Zen and open-road Zen tests passed. The first fleet run hit an imposed frame cutoff. Its uncapped rerun passed all five vehicle laps and the receipt and unlock checks. No multiplayer or public deployment was attempted.
