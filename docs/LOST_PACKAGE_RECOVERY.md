# Misplaced Manifest

Misplaced Manifest is the Delivery Mayhem career. Keep dispatch, employment, the story arc, inventory, progression and every current and future seasonal job in this one campaign. Never split them into separate menu modes. Recover eight packages and auto-dock to reach Dispatch. Turkey Trail uses a one-parcel harvest manifest and its own permanent orb receipt. Preserve existing saves, employer loans, Zen and historical test fixtures.

## Play

Use **Launch Demo.cmd** or open the Pages demo. Select **Start Recovery** or continue your existing career. Zen Drive remains separate.

- Use Space for gas, Shift for braking, and WASD or arrows for screen-relative steering. On a touchscreen use the stick and pedals. Drag across the scene to orbit. G or a stationary VIEW hold recenters. C or a VIEW tap switches distance.
- Search the gold areas in any order. Drive close to the taped cartons to collect them. The white square on the map is the FedUp bay. The final package or a dry spell brings up a stronger search hint. There is no countdown.
- At zero energy the first wreck spills only the cargo aboard. Walk over the boxes and return to the van. Use X or the prompted button for repairs when no cargo spilled. The existing one-spill rule applies to later damage.
- With all eight, enter the gold bay. The grounded van locks for at least 0.8 seconds while checking for a clear position. Release gas, then select **Dispatch**. Answer for the Public Lane recall and intact power orb reveal. Ignore to receive a new search in a different part of town. Damage and collisions affect the [V3 medal](MANIFEST_V3.md). Three ignored calls and three successful assignments lead to employment review.
- Continue on foot to return the uniform, work for Market Shop, investigate the violet signal and find Turkey Trail. Recover the harvest parcel with the borrowed turkey, dock for the bonus, then return the vehicle. See [seasonal jobs](SEASONAL_JOBS.md).

## Implementation

- The normal game uses the existing fleet, dispatch and career files. The old ordered route and launch targets remain available to regression fixtures. Seasonal vehicle loans resume from the saved contract. In-progress search positions reset when reloading.
- `fixed_arcade_camera.gd`, `touch_controls.gd` and `arcade_world.gd` smooth the displayed bearing, view distance and framing. A short hold prevents building fades from toggling at edges. Only rendering materials and attached signs change. Static collision remains enabled.
- `lost_package_recovery.gd`, `recovery_manifest.gd`, `cargo_gameplay.gd` and `arcade_run.gd` handle site selection, vehicle pickups, shared wreck recovery and a locked dock pose. The manifest specializes the existing delivery ledger. The eight slots are unique within the shift ID. No additional pickups are generated after a spill.
- `winding_world.gd` adds open work areas at both existing ramps. `player_guidance.gd`, `cockpit.gd`, `compact_dashboard.gd` and `delivery_report.gd` present the search, hints and tally.

## Checks and limits
Run Godot with `--headless --fixed-fps 60 -- --manifest-career-test` for the combined career. The test repositions vehicles and uses ledger calls for the Market Shop steps.

Run Godot with `--headless --fixed-fps 60 -- --recovery-test`. The test checks 64 seeded draws, the 24 site clearances and pickup approaches, camera damping and material restoration, spill identity, actual moving pickup, early and moving dock rejection, receipt and lock behavior, replay and empty-wreck recovery. Several steps deliberately reposition the van or spilled bodies to isolate those behaviors.

With build/recovery served on 127.0.0.1 port 18768, use `node tools/browser_recovery.cjs` with the project's Playwright install or FEDUP_PLAYWRIGHT pointing to the Playwright module. Localhost capture mode uses the deterministic seed and repositions the van for review. It never grants packages or bypasses the docking hold. Review PNGs are in `build/review`. The standard query does not enable capture controls.

The initial shift uses ordinary cartons. An unassisted human playthrough is still needed to measure search time and readability. Emulated touch checks cannot establish physical device performance.


## Local verification on December 18

Passed the native recovery scenario, including occupied center fallback, and the Godot Web export and Chrome sequence. The landscape and portrait touch fixtures used the same relative drag and settled at about 89 degrees. The desktop test also entered the ordinary prototype without the capture switch.

Existing release boot, winding, career, Turkey Trail, inventory, gamepad, camera obstruction, city Zen and open-road Zen tests passed. The first fleet run hit an imposed frame cutoff. Its uncapped rerun passed all five vehicle laps and the receipt and unlock checks. The prototype originally kept receipts in memory. Normal releases use the fleet save, while automated and localhost capture sessions remain isolated.
