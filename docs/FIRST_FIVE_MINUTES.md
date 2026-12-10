# Opening-five-minutes usability pass

December 10, 2026. Opening copy explains the actual sequence: follow purple
checkpoints, stop at addresses, exit, take and aim, throw into orange targets,
then finish at the gold depot after both deliveries. Checkpoint signs are short
`CHECKPOINT n/4` labels. Recovery remains taught when a spill actually happens.

The objective ribbon wraps before shrinking, retaining at least 90% of its
designed main type size. Normal objectives fit within two lines. The secondary
hint is larger (80% of the body size, with a 75% floor). No objectives fade out or
become ellipses. No extra tutorial modal is added.

The larger, short briefing sits beside Start rather than underneath all settings,
and includes camera drag/reset instructions. Touch action labels now invalidate
their drawing cache when their meaning changes while the player is stationary.
Borrowed-vehicle arrivals highlight Exit at the harvest/farm stops, while merely
being parked elsewhere does not recommend dismounting.

## Automated coverage

- `tools/browser_boarding.cjs`: two sequential parcel deliveries with real
  exit/aim/throw/enter input, short next actions, at least 13 CSS pixels for
  primary text, at most two primary lines, camera drag and reset.
- `tools/browser_winding.cjs`: actual gas/brake input and physical ramp launch,
  more than one second of airtime, and dispatch guidance. Its delivery fixture
  freezes the truck before moving it after the longer jump.
- `tools/browser_seasonal.cjs`: accept farm work, collect the delivery reward
  once, inspect the inventory and return the borrowed turkey using real menus.
- Native winding and seasonal regressions exercise actual road travel and
  on-foot traversal. Browser location fixtures isolate interaction/layout
  checks; they do not prove an unfamiliar player can find those locations.

All browser scenarios run at 390x680, 844x390, 768x1024 and 1280x720.
These are emulated CSS viewports, not tests on physical phones/tablets.

The two-delivery/camera checks and the seasonal contract passed all four layouts
in this pass. The final larger-font revision was checked again at 390x680.
The pre-polish verified rollback build is `e325a31b0258`.

## First-time-player review still required

Ask someone unfamiliar with FedUp to start fresh without coaching. Observe:

1. Can they identify gas/brake and reach both addresses using the route cues?
2. Do they stop, exit, take a parcel, aim, throw and re-enter without guessing?
3. Can they distinguish an orange receiving target from a purple checkpoint
   and understand why the final gold depot is not yet ready?
4. Can they discover camera drag/reset and choose a ramp or its road bypass?
5. From the eligible post-Market checkpoint, can they find Turkey Trail, accept
   work, deliver the harvest and return the borrowed vehicle?

Record pauses, mistaken actions, text they miss and any explanation they need.
No real first-time-player observations have been collected in this automated pass.
Check primary readability on a physical phone before treating that criterion as
user-approved. The unrestricted handling trial remains available for feedback.

## Deferred

Short objective text should eventually be authored as mission data. Existing
structured arrival instructions already do this; legacy prefix-based wording
adapters remain for older jobs/story states. This pass does not migrate every
mission or add a new gameplay system.
