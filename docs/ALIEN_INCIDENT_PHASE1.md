# Alien Egg Incident: Phase 1 review build

This extension lives inside Delivery Mayhem. It is feature gated with `--incident`
or browser `?story=alien-egg`, on `feature/alien-egg-incident`. Ordinary Mayhem and
Zen do not start narrative events. This preview is not a replacement public demo.

## Playable sequence

Complete the existing route and stop at the collection bay. The dispatch report
appears, followed by an urgent radio call. NEXT advances the seven exchanges;
SKIP CALL accepts the same recall immediately. Driving resumes with the familiar
screen-relative controls. Follow the gold recall marker and GPS to Public Lane /
Cross Town, stop beside the parcel, and watch the box/egg/cracks/hatchling reveal.
The Phase 1 completion panel returns to the dispatch report. Replay clears the
story, props and objective and begins a fresh delivery.

The delivered manifest and its credited receipt remain intact during recall.
The recall is not another package pickup, does not spawn additional loose cargo,
and cannot award a duplicate delivery. Delivered cargo remains protected while
the normal vehicle's physical collisions still operate. Changing vehicles is
held until the recall ends. Walking and re-entering remain available on recall.
Radio/reveal panels stop driving and release held input. The drive-back has no
modal panel. Existing fixed camera bearing, touch controls and world markers stay
in use; the camera never rotates the player's movement reference. The hatching
uses a closer distance at that same bearing, faces the actual model toward the
camera, and cuts away the parked truck drawing while retaining its solid footprint.
Large world labels hide for this close view. The regular view returns afterward.

## Art direction and provenance

`assets/source/story/alien-egg-incident-reference.png` is a byte-for-byte copy of
the user-provided `D:/FedUp Driver/FedUP Alien Egg Incident Asset Sheet.png`.
The reference remains intact and excluded from the browser runtime export.
No new AI image generation is used in this milestone.

`alien_parcel.gd` authors the FedUp carton, alien warning label, tan/purple-spotted
egg, cracked egg and revealed hatchling. `alien_creature.gd` is editable actual
3D geometry: stocky juvenile proportions, yellow eyes, pink/orange surface spots,
cream belly plates, antennae, pointed claws, dorsal knobs and a segmented tail.
Head, jaw, arms and feet are separate rig pivots. The spots follow the body surface
instead of protruding as spherical warts. Materials share the fleet's cel bands
and ink. The original driver and NPC artwork are unchanged.

`tools/alien_art_review.gd` renders front, three-quarter, side, rear, elevated and
underside views, four parcel stages, and three adult phase poses. The adult has
different authored proportions from the juvenile. Its exposed amber belly and
head/jaw poses preview future encounter phases. These are art-review assets,
not implemented combat, giant-city growth, damage registration or a boss victory.
Full stomp/swipe/roar/containment actions and final art approval remain future work.

The radio panel uses the established fonts, purple/cream/gold palette and existing
menu theme. The supervisor is a text/radio speaker; no placeholder human portrait
replaces a missing approved character design. Dedicated supervisor/driver reaction
portraits and optional voiced dialogue are still needed for the later cinematic pass.

## Launch and safe saves

Use `Launch Alien Incident Preview.cmd` for native PC; it prepares imports through
the existing launcher. For a browser, serve `build/web` and open `?story=alien-egg`.
For example: `python -m http.server 8766 --bind 127.0.0.1 --directory build/web`.
Then visit `http://127.0.0.1:8766/?story=alien-egg`.

`python tools/save_state.py --preview --message "..."` runs the existing full
regressions plus `--incident-test`, commits on the feature branch, exports the
browser build, mirrors to `D:/FedUp Driver/previews/alien-egg-incident`, and pushes
that same branch. It does not push main or deploy Pages. Preview state is recorded
separately in `docs/preview-state-status.json` and `docs/preview-sync-status.json`.
The normal save command refuses public publication from a feature branch; its
watcher waits on non-main branches. The existing D: stable folder and public Pages
build remain the last approved release. Review this slice before merging or
implementing the three-strike boss encounter and vehicle weapons.

## Verification

`--incident-test` drives the real perimeter route and recall return with direction
input, tests full/skip dialogue, hatching, receipt/manifest identity, return to report,
and replay reset. Ambient NPC contacts are isolated for repeatable path checks.
`tools/browser_incident.cjs` uses real call buttons and physically drives back in
browser layouts; only its delivery-completion fixture accelerates setup. QA flags
are isolated, use ephemeral career data, and never load in ordinary play.
