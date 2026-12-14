# On-foot camera and browser input correction ? December 14

The previous Mayhem worker used `no_depth_test=true`, so the complete full-color character painted over buildings and vehicles at any distance. It now uses ordinary depth testing. The elevated camera sweeps its existing near-plane sphere against world collision and tests the worker's lower, middle and upper sight lines. It can shorten or adjust elevation beside an obstruction while retaining the requested horizontal bearing and screen-relative controls. Building, canopy and parked-vehicle artwork and collision remain intact. Ordinary visual occlusion is not replaced with an x-ray character; decorative overhangs can still cover objects beneath them.

The recovery banner explicitly says **TAP OR CLICK TO RIGHT TRUCK** across input devices. Its existing click/tap action invokes upright recovery only after the truck settles. L1/R1 are reserved for camera orbit; U remains a keyboard alternative. No stale shoulder instruction remains in vehicle-access copy or the desktop action hint.

Browser camera input now supplements Godot's mapped shoulder actions with the standard browser Gamepad API shoulder slots. An 8BitDo device without a standard mapping uses the same raw shoulder fallback. If such an unmapped 8BitDo exposes its shoulder as Godot Back/Guide, that press is not also translated into an inventory shortcut. Native mappings remain unchanged. The fallback requires browser focus and respects menu, pause, aiming and story-panel camera guards. Unknown nonstandard controllers continue to use Godot mappings rather than guessing raw button identities.

The loading shell checks `version.json` without cache before starting. A stale HTML build redirects once to the current versioned URL; if that still serves stale HTML it gives an explicit reload message instead of silently starting old controls. Saves are not deleted. Existing tabs need a reload to receive this loader change.

Read-only `window.fedupRuntime` diagnostics describe the actual normal startup world, camera bearing and controller count. `window.fedupController` reports browser controller mapping and pressed raw slots for troubleshooting. Neither provides state-changing commands.

## Verification

`scripts/camera_obstruction_tests.gd` exercises three tall buildings at four bearings, correct depth, solid-world sight lines for the worker's head/body/feet, intact scenery and banner activation. The previous fixed-camera regression now checks real visibility rather than accepting an always-on-top sprite. These checks are included in verified save validation and Pages CI.

`tools/browser_camera_recovery.cjs` starts the full game without QA flags, checks L1/R1 while driving and walking, tests raw 8BitDo shoulder input without Godot mapping, then separately checks recovery-banner clicks/taps and a tall-building occlusion fixture on desktop and phone. Captures are `.cache/recovery-click-*.png` and `.cache/worker-occlusion-*.png`. `tools/browser_build_freshness.cjs` injects stale HTML build metadata and verifies that startup reloads the matching current version.

The preceding public build `392ab4c44e22` / commit `12e18549` remains the rollback reference. The user's actual wireless controller must still be reviewed after this update; automated tests simulate its standard and unmapped browser cases.
