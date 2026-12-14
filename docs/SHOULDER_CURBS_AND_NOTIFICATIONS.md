# Shoulder camera, curb feedback and notifications ? December 14

L1/LB and R1/RB continuously rotate the camera left/right while held. They no longer invoke view cycling or upright recovery. This works while driving and walking in current Mayhem and Zen; menus, pause, story panels and package aiming block orbit. Right-stick Mayhem orbit and mouse/touch camera controls are preserved. C / VIEW (or R3 on controllers with stick clicks) still changes viewing distance; upright recovery retains its existing keyboard/touch access. Historical arcade fixtures retain fixed bearing.

Raised-sidewalk wheel probes now apply a bounded speed reduction at actual height transitions. Each axle crossing produces stronger pitch/roll suspension and a short, damped body bounce, including when reversing back off the sidewalk. The solid footprint and bevel geometry are unchanged. There is no added damage or forced rollover at ordinary speeds. Existing high-speed curb launches and rigid-body landing/tumble physics remain active. The effect uses existing model transforms and sound, with no new assets or additional ray casts.

Brief notification banners now paint after the dashboard and navigation elements. Desktop banners occupy the clear strip below the objective ribbon, above the lower control/instrument panels. Compact layouts retain the clear strip above the lower deck. The same layout applies across PC, phone and tablet.

## Checks

The native D-pad checks now cover both shoulder directions, unchanged view distance, pause suppression and on-foot orbit in Mayhem and Zen. The physical curb test additionally requires measurable speed resistance and visible body bounce at ordinary speeds; existing return-over-curb and high-speed landing tests remain required. `tools/browser_hud_feedback.cjs` connects a standard browser gamepad, holds L1, and captures a visible notification on four layouts in `.cache/feedback-controller-*.png`.

The user approved publishing all recent inventory, post-spill damage, D-pad and current polish work. Previous public rollback: `c3406ca` / build `ed81424ae390`. Previous verified local preview: `6022a09` / build `3001698ae489`.

While D: is unavailable, the public release uses the normal save validations with explicit `--defer-external`. It publishes and verifies the online build, records `published_external_pending`, and leaves the external mirror pending. This flag cannot be combined with watch or preview mode; preview-only `--local-only` protections remain intact.
