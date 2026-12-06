# Alien Egg Incident: integrated Delivery Mayhem sequence

The isolated [dispatch escalation review](DISPATCH_ESCALATION.md) adds a deliberate
Ignore choice and three escalating repeat assignments. It is not published over
the stable demo. Fast-forward still accepts recall without an ignore penalty.

As of December 1, the implemented alien incident is part of ordinary Delivery
Mayhem and the public demo. No preview selection, special link or extra mode is
required. Zen Drive retains its existing relaxed gameplay. The old `--incident`
argument and launcher remain compatibility aliases, not separate modes.

## Playable sequence

Complete the existing route and stop at the collection bay. An urgent radio call
continues the same run before the final dispatch report. NEXT advances the seven exchanges;
FAST-FORWARD / ACCEPT RECALL accepts the same recall immediately. Driving resumes with the familiar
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

Use `Launch Demo.cmd`, or the ordinary public Pages link, and start a Delivery
Mayhem route. Complete the delivery to begin the incident. Native, phone and tablet
use the same sequence. The former special launcher/link still works as an alias.

On main, `python tools/save_state.py --message "..."` runs the full regressions,
including incident and mode-transfer checks, exports and mirrors `D:/FedUp Driver`,
then verifies the matching public Pages build. The earlier isolated feature preview
was for review only; it is no longer the destination for normal arcade play.
The giant-growth encounter and vehicle weapons remain future implementation work.

## Verification

`--incident-test` drives the real perimeter route and recall return with direction
input, tests full/skip dialogue, hatching, receipt/manifest identity, return to report,
and replay reset. Ambient NPC contacts are isolated for repeatable path checks.
`tools/browser_incident.cjs` uses real call buttons and physically drives back in
browser layouts; only its delivery-completion fixture accelerates setup. QA flags
are isolated, use ephemeral career data, and never load in ordinary play.
