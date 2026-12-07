# Winding delivery district — first connected slice

The December 6 user request supersedes the prior pedal-free Mayhem design for this new district. Screen-relative directional steering, fixed street bearing, viewing-distance choices and the 10 m/s speed cap remain. PC: WASD/arrows choose direction, Space accelerates, Shift brakes. Touch: direction stick plus GAS/BRAKE. Brake overrides a held accelerator; releasing gas coasts down. Opposite direction still requests a forward U-turn, not reverse. Walking and Zen simulator controls are unchanged.

## World and deliveries

The established block remains connected and playable. A winding east-side street connects Parcel Avenue to Cross Town, with a Market Row side intersection, two receiving addresses, construction on a shoulder, four additional existing alien citizens and two reference vehicles. Population remains bounded. No new mode is added.

The main curved asphalt is a continuous mesh with lane dashes and edge lines. Continuous chamfered sidewalk geometry shares the existing curb height and collision semantics and is batched into one visual/collider rather than many per-section draws. The original block, storefront artwork, citizens, vehicles, materials and tree meshes are reused. Layout references are `example road 1.jpeg` and `example road 2.jpeg`; no raster artwork was generated or replaced for this pass.

101 Parcel Avenue and 202 Market Row are actual receiving targets using the shared `delivery_target.gd` and hand-toss ballistics. Package IDs 0 and 1 extend the existing twelve-package manifest; the remaining load stays aboard. Staging markers provide guidance and do not award delivery credit. Both assigned packages must land correctly before the final collection receipt can issue. Missed parcels retain the existing walk-over recovery flow. The starter truck, semi, tank, sleigh and turkey currently all use the driver's hand toss; specialized launchers are future work.

## Optional ramps

Two 1.2 m high, 12 m long ramps sit in separate shoulder lanes, facing opposite directions for outbound/return use. Both have a clear ground bypass and marked landing room. The ramp toe is buried to avoid an exposed collision lip. At approach speed above 7 m/s, the crest transfers motion into the existing rigid-body stunt system using the actual ramp grade; horizontal/vertical launch speed remains energy bounded. Slow traversal does not force a stunt. Braking in flight uses the new BRAKE action, not the accelerator's Space binding. Normal collision/landing recovery remains intact.

## Validation and limits

`--winding-test` drives every sampled bend with real inputs for all five vehicle types, verifies gas/brake precedence, physically delivers both starter parcels and drives the optional ramp into actual airborne motion. Only fixture setup between independent tests repositions vehicles. Legacy rectangular-block tests retain their original auto-drive fixtures, and remain in the full suite. Ordinary release boot explicitly verifies the winding world, manual pedals and two targets.

`tools/browser_winding.cjs` checks PC, phone portrait/landscape and tablet, including held GAS plus BRAKE with real multitouch. Captures review camera framing and the shared illustrated HUD. This is a connected prototype district, not the full residential-to-industrial opening campaign. Further environmental storytelling, richer road furniture and vehicle-specific delivery launchers remain future work. It is not a physical-phone performance guarantee.
