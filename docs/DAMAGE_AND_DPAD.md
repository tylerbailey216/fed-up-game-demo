# Damage recovery and digital-pad driving ? December 14

## Implemented behavior

Mayhem collision damage resumes after the first spilled load has been recovered. The old `spilled` guard incorrectly made a recovered vehicle immune for the rest of its run. Damage is now suspended only during initial recovery, at zero energy, and after completion. The original fixed-quota spill remains a single event.

If energy is exhausted again, the secured load stays secured. The player exits, approaches the vehicle and uses the highlighted **Repair vehicle** action (X / controller West / touch action). Repair restores energy without adding packages, changing the manifest or granting delivery credit. A fresh separated collision can damage the vehicle again. Zen retains its peaceful service rules.

A physical D-pad now has vehicle-relative driving controls in both current modes:

- Left / Right: turn the vehicle, with progressive digital steering in Mayhem.
- Up: accelerate. A / right trigger remain available for gas.
- Down: brake; in Zen, hold through a stop to reverse. Mayhem remains forward-only.
- On foot: D-pad remains screen-relative walking.

Mayhem analog sticks and touch retain their existing screen-relative direction controls. Moving the left analog stick switches out of digital steering; the right stick retains camera control. D-pad steering does not change when the camera rotates. Historical auto-drive arcade fixtures retain their original bindings.

## Verification

`scripts/cargo_damage_tests.gd` recovers the original spill, drives the real truck into a wall repeatedly, checks renewed visible damage, a second disable and the repair interaction, and checks the same manifest/quota survives. `scripts/dpad_mode_tests.gd` exercises D-pad-only input in Mayhem and Zen, both turn directions, braking, Zen reverse, camera independence, analog takeover and on-foot movement. The existing raw pedal regression still checks trigger/A acceleration. These checks run in the verified save workflow and CI.

`tools/browser_repeat_damage.cjs` checks the actual repair input on desktop, phone portrait/landscape and tablet. Its QA-only fixture advances damage/recovery states; native tests provide the physical-impact coverage. Captures are diagnostic `.cache/repair-*.png` files.

Human review with the player's specific Bluetooth controller remains useful for steering feel. No controller firmware or operating-system remapping is changed.
