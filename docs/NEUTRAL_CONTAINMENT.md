# First neutral containment encounter

December 6, 2026. Continues ordinary Delivery Mayhem after the answered-call hatchling reveal. Choose **INVESTIGATE GROWTH / GEM ENCOUNTER**, or retain **BACK TO DISPATCH** to leave without fighting. No new gameplay mode is added.

## Implemented slice

- A two-second transition introduces a separately authored nonhumanoid crawling monster: broad jaw, large yellow eyes, pink antennae/crest, radial ground tendrils and a yellow shoulder gemstone. New editable cel-shaded geometry uses existing fleet materials; it is not a stretched civilian sprite or merely an enlarged hatchling.
- The fixed street-aligned camera frames the encounter, driver and selected vehicle. Ordinary driving/walking controls and Zen Drive are unchanged. Vehicle reset, flight hotkeys and garage transfer are blocked during containment; pause and viewing distance remain available.
- Tap/click **TOSS GEM** beside the shoulder. The driver hand-tosses a practice parcel using `package_launcher.gd` ballistics. A swept segment-to-gem distance test prevents fast projectiles skipping the target. The third unique gemstone hit contains the creature. Body contacts, invalid shot identities and repeat callbacks cannot score.
- One practice parcel flies at a time. Misses replenish that practice round. Delivery cargo, destination state, delivery receipts and vehicle ownership are not used as ammunition and cannot gain credit through containment.
- Withdrawal restores the existing dispatch report with no victory reward. Partial encounter damage is not saved; retry starts at three required hits.
- A first victory grants one prestige and discovers a specialist contact. `user://fedup_prestige.cfg` persists encounter receipts, deriving prestige from their count. Replaying `neutral-first-containment` cannot farm additional prestige. The clue does not represent a playable new employer, job, license or career branch.

## Limits and next work

This slice uses assisted stationary gemstone targeting and a three-hit counter. It does not yet implement attack patterns, player injury, timed weak-point exposure, elemental powers, multiple species, or full career employment. All selected vehicles use the driver's hand toss for this sequence; vehicle-specific launchers remain separate work. The creature is comically contained rather than killed. Ordinary alien pedestrians remain nonhostile, nonlethal citizens.

The art remains a real-time 3D interpretation with simpler contours than the supplied illustrated sheet. Original references and character artwork remain intact. No new raster artwork or generative-image calls were made for this encounter; geometry and UI are procedural and deterministic.

## Validation

`--boss-test` tests real ballistic misses and three real gemstone contacts, duplicate/body rejection, unchanged delivery accounting, persistent one-time prestige and cleanup. Browser `tools/browser_boss.cjs` uses actual mouse/touch buttons at 390×680, 844×390, 768×1024 and 1280×720; the opt-in QA fixture only places the scene at the reveal, then real input begins growth and throws every parcel. This does not establish physical-device frame rate or a completed combat design.
