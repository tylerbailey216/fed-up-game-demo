# Desktop presentation — December 9, 2026

Preview continuation of Market Row. The goal is to bring desktop Mayhem closer
to the illustrated mobile presentation the user prefers, while preserving the
existing cockpit, characters, scenery, movement and camera bearing.

## Changes

- `desktop_dashboard.gd` draws an illustrated lower-right instrument housing:
  live mph, RPM, fuel, gear, temperature, range, turn signals and headlight status.
  Important engine/fuel/temperature warnings remain visible.
- It reuses `cockpit_illustrated_v2.png` at its native aspect, the existing
  instrument renderer, Barlow lettering and the original gold/purple ink frames.
  No new raster or generative artwork is introduced.
- Keyboard instructions are larger and grouped in a lower control card. A
  connected controller adds a physical-position control hint. These are labels;
  bindings and controller-to-Windows behavior are not changed by this pass.
- On foot, the instrument area presents recovery progress or a nearby delivery
  action. Unspilled cargo says LOAD SECURED instead of implying lost packages.
- Desktop Take & Aim and aiming controls occupy the right column, leaving the
  worker, keyboard guide and central trajectory visible. Their actual buttons,
  slider logic, manifest and throw physics are preserved.
- Upright recovery occupies the instrument area, with gauges suppressed while
  its action is visible. The keyboard guide remains unobstructed.
- The expanded map sits below the objective ribbon. World-space HUD distance
  badges are hidden over it; its own route/destination markers remain visible.
- View/GPS shortcuts and recovery actions now share the drawing's letterbox
  offset on ultrawide desktop windows. GPS changes request an immediate redraw,
  including when vehicle physics is frozen for review.

The desktop-specific renderer runs only outside the cab in noncompact Mayhem.
The full desktop cockpit and mobile layout keep their established render paths.
The shared gauge renderer's optional tick-count parameter defaults to its
original 20; the new desktop RPM dial uses 25 for conventional 0–5 labels.

## Review

Open [the visual gallery](DESKTOP_PRESENTATION_REVIEW.html). The driving comparison
uses the same Market Row camera as the previously verified optimization preview
`bb5cee0d5842`. Additional captures show on-foot, aiming, expanded GPS and recovery.
The recovery capture uses a QA state fixture to inspect layout; it does not
claim that an upright truck physically rolled over in that screenshot.

Headless Chrome checks cover 1280×720, 1920×1080, 1920×800 ultrawide and a
390×680 phone control view. Desktop checks use actual keyboard M/F/Escape/X and
mouse clicks on View, GPS, Take & Aim and Cancel; they wait for the real game
state changes. Phone retains its normal render path. Physical-controller and
physical-device performance verification remain separate from these UI checks.

Capture JSON contains short frame samples as a by-product, not a controlled
before/after performance experiment. This pass does not establish an FPS gain.
The earlier tablet timing uncertainty documented in MARKET_ROW_OPTIMIZATION.md
remains applicable. Run the full verified save workflow before treating this
candidate as a saved release; consult preview-state-status.json for its result.

## Reproduction and release

After exporting Web, serve build/web at localhost:8767:

```
node tools/browser_market_review.cjs desktop --desktop
```

The existing preview branch and D: preview folder remain the combined review
candidate: `preview/market-row-phase1` and
`D:\FedUp Driver\previews\market-row-phase1`. Public Pages and the stable D:
root were separate during review. The user authorized milestone publication on
December 9; `save-state-status.json` records whether release and matching live
verification have completed. No additional gameplay mode is added.
