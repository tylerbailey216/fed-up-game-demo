# Misplaced Manifest ? Phase 1 review

Lost Package Recovery is the default for Delivery Mayhem. The previous delivery campaign remains available through **Delivery career / Seasonal jobs** with its existing save paths.

## Play

Use **Launch Demo.cmd** or open the Pages demo. Select **Start Recovery**. The career menu also offers a switch back to recovery. Zen Drive remains separate.

- Use Space for gas, Shift for braking, and WASD or arrows for screen-relative steering. On a touchscreen use the stick and pedals. Drag across the scene to orbit. G or a stationary VIEW hold recenters. C or a VIEW tap switches distance.
- Search the gold areas in any order. Drive close to the taped cartons to collect them. The white square on the map is the FedUp bay. The final package or a dry spell brings up a stronger search hint. There is no countdown.
- At zero energy the first wreck spills only the cargo aboard. Walk over the boxes and return to the van. Use X or the prompted button for repairs when no cargo spilled. The existing one-spill rule applies to later damage.
- With all eight, drive into the gold bay. Grounded vans stop automatically and stay locked for a 0.8 second hold, then take a clear docking position. The report credits one fleet completion per receipt. Release gas, then use Enter, a new controller confirmation or a tap on Next Shift for a fresh assignment. Space cannot dismiss the report.

## Implementation

- `scripts/main.gd`, `menu_art.gd`, `dashboard_options.gd` select recovery or the original career. The original ordered route, launch targets, dispatch, employment and seasonal code remains available in the career mode. Zen and multiplayer have no new rules.
- `fixed_arcade_camera.gd`, `touch_controls.gd` and `arcade_world.gd` smooth the displayed bearing, view distance and framing. A short hold prevents building fades from toggling at edges. Only rendering materials and attached signs change. Static collision remains enabled.
- `lost_package_recovery.gd`, `recovery_manifest.gd`, `cargo_gameplay.gd` and `arcade_run.gd` handle site selection, vehicle pickups, shared wreck recovery and a locked dock pose. The manifest specializes the existing delivery ledger. The eight slots are unique within the shift ID. No additional pickups are generated after a spill.
- `winding_world.gd` adds open work areas at both existing ramps. `player_guidance.gd`, `cockpit.gd`, `compact_dashboard.gd` and `delivery_report.gd` present the search, hints and tally.

## Checks and limits

Run Godot with `--headless --fixed-fps 60 -- --recovery-test`. The test checks 64 seeded draws, the 24 site clearances and pickup approaches, camera damping and material restoration, spill identity, actual moving pickup, early and moving dock rejection, receipt and lock behavior, replay and empty-wreck recovery. Several steps deliberately reposition the van or spilled bodies to isolate those behaviors.

With build/recovery served on 127.0.0.1 port 18768, use `node tools/browser_recovery.cjs` with the project's Playwright install or FEDUP_PLAYWRIGHT pointing to the Playwright module. Localhost capture mode uses the deterministic seed and repositions the van for review. It never grants packages or bypasses the docking hold. Review PNGs are in `build/review`. The standard query does not enable capture controls.

All pickups in this phase are ordinary cartons. Mailbox-specific stops and multiplayer stealing are outside the trial. The 5?8 minute target still needs an unassisted human playthrough. Emulated touch checks cannot establish physical device performance. Review whether a driver can find all eight, see the van around the towers, recover from a collision and understand the report without coaching.


## Local verification on December 18

Passed the native recovery scenario, including occupied center fallback, and the Godot Web export and Chrome sequence. The landscape and portrait touch fixtures used the same relative drag and settled at about 89 degrees. The desktop test also entered the ordinary prototype without the capture switch.

Existing release boot, winding, career, Turkey Trail, inventory, gamepad, camera obstruction, city Zen and open-road Zen tests passed. The first fleet run hit an imposed frame cutoff. Its uncapped rerun passed all five vehicle laps and the receipt and unlock checks. The prototype originally kept receipts in memory. Normal releases use the fleet save, while automated and localhost capture sessions remain isolated.
