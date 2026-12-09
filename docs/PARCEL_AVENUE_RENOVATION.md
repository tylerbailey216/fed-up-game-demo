# Parcel Avenue renovation extension - December 9, 2026

This milestone extends the Market Row kit into the first delivery neighborhood.
Rollback: commit `dca088c9f2d4b274075fb2812f3c2cd8f156c4fb`, build `8860c8afdf35`.
The user requested publishing completed milestones alongside the local version.
`save-state-status.json` is the authority for completed release verification.

Open [the matching before/after gallery](PARCEL_AVENUE_REVIEW.html).

## Scope and composition

Four existing buildings retain their positions, dimensions and solid footprints:
Corner Market, Spin Cycle, Star Barber and Paws & Parcels. Window merchandise,
washer circles, a barber pole, a paw emblem and restrained rooftop details give
them distinct identities. The existing pedestrian routes pass their frontage.

Those buildings sit behind the fixed driving camera at the first delivery stop.
Two low shops, North Side Deli and Lost & Found, therefore frame the opposite
side of the street. A low Parcel News stand occupies the empty outside corner.
New footprints are clear of the road and shoulder; the optional jump lane,
receiving platform and approach remain intact. Cutaway walls retain solid
collision independently of their visual roots.

Three flush paved patches replace broad lawn with frontage and a rear service
court. Two beveled sidewalk strips use the existing 0.16 m surface solver.
Paving colliders explicitly identify as sidewalk, preventing grass tire effects
on visibly paved ground. Decorative furniture has no added collision bodies.

## Reusable assets and provenance

`scripts/parcel_avenue.gd` composes the existing `environment_kit.gd` and building
renderer. Seven facade batches retain individual cutaways; one indexed scenery
batch carries the base trim, pavement and street furniture. The shared sidewalk
solver owns its separate surface meshes. The eight-batch count describes this
extension's facade/scenery meshes, not the entire scene's draw calls.

The block uses eight street planters, four roof planters, two lamps, two benches,
two mailboxes, two vending machines and three produce crates. Shop signs reuse
bundled typography. Washer, paw and barber details use deterministic geometry.
No new generated image, texture or character artwork is introduced. Existing
human and alien artwork and population counts are preserved.

## Verification

Matched captures use truck position (112, 0.2, 87), the production Play camera,
fixed bearing zero and FOV 64 at each viewport. The QA fixture freezes simulation;
it does not claim that the captured vehicle was manually driven there. Each
rendering sample records 120 animation frames after warmup. Browser timings on
this PC are not physical-phone or tablet benchmarks.

Additional frontage captures use (126, 0.2, 122) and the same production camera
to show the four rear shop identities. They are supplementary views, not the
matched road comparison.

| View | Mean ms before / after | p95 ms before / after | Draw calls before / after |
| --- | --- | --- | --- |
| Desktop 1280 x 720 | 17.76 / 24.85 | 22.0 / 34.0 | 242 / 250 |
| Phone 390 x 680 | 17.29 / 31.86 | 22.2 / 43.3 | 239 / 242 |
| Phone 844 x 390 | 18.68 / 20.96 | 27.2 / 35.8 | 265 / 273 |
| Tablet 768 x 1024 | 21.50 / 22.57 | 27.8 / 29.8 | 254 / 257 |

These short sequential samples show added rendering cost, especially in the
portrait phone sample. They do not establish a sustained frame rate or a
physical-device performance guarantee. Raw JSON is retained beside the images.

The winding regression checks all five fleet approaches and actual package
launch, miss/recovery and successful receipt behavior. Extension checks cover
new footprint clearance, preserved hidden-wall collision, beveled sidewalk
height, paved-terrain classification, the eight-batch budget and absence of
decorative colliders. The full release workflow must pass before publication.

This is one adjacent block, not a city-wide renovation. Interiors and new shop
interactions are outside this milestone. Camera, controls, characters, story,
fleet progression and mission rules remain unchanged.
