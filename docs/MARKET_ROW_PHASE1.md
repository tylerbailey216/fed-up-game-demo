# Market Row renovation review — December 7, 2026

Preview branch: `preview/market-row-phase1`. Stable rollback: commit
`507aad1ca35abfac1a122729faba6191e14ca4d4`, build `9fcbb534c730`.
This is a visual-review candidate, not an approved public release.

Open [the before/after gallery](MARKET_ROW_REVIEW.html) for matching desktop,
phone portrait/landscape and tablet views. PNGs and raw measurement JSON are
included alongside this report.

## Audit and scope

The existing 202 Market Row pullout had large grass fields, disconnected sidewalk
strips and almost no storefront identity or nearby pedestrian activity. The
repeated buildings farther along the route did not establish this destination.
The fixed production camera and existing HUD remain unchanged: the frontage is
visible below the objective ribbon, and the road and orange target stay clear.
Portrait shows a smaller portion of the block without stretching or changing
the camera bearing. The three shops can be explored along the existing footway.

Only Market Row is renovated. Three neighboring shops now frame the north side;
a cafe/bus-stop terrace frames the south side. Approximately 1,692 square metres
of the block's former grass base are replaced with three pavement patches,
including space beneath the shops and terrace. Planting is concentrated in
planters rather than broad lawns. The wider map still has unfinished green space;
this is the template block, not a city-wide completion claim.

The five `activity example` JPEGs on D: informed density, grouping and visual
variety only. They are not copied, cropped, embedded or shipped. All new geometry
is deterministic code using the existing FedUp palette, bundled lettering and
toon materials. No new generative artwork or character redesign was introduced.

## Reusable kit

`scripts/environment_kit.gd` batches vertex-coloured geometry with shared materials.
`scripts/market_row.gd` composes the block and storefront identities:

| Asset | Current use |
| --- | --- |
| Configurable storefront | Parcel & Post, Orbit Coffee, Quick Fix |
| Planter / flowers | 20 street planters plus rooftop planting |
| Bench | 2, including shelter seating |
| Vending machine | 2 |
| Mailbox | 1 |
| Lamp | 2 |
| Coffee cart | 1 |
| Cafe table with stools | 2 |
| Bus shelter | 1 |
| Beveled terrace | 1, shared 0.16 m sidewalk solver |
| Flush urban pavement | 3 patches, 0.012 m top height |

Decorations add no physics bodies. Shop walls retain their original independent
solid footprints when their visuals cut away. New walk surfaces use real shared
curb geometry; pavement colliders explicitly identify their terrain so they do
not emit grass effects. The existing road deck, receiving platform and launch
approach are preserved. Two existing humans and two existing aliens are routed
along the frontage; population and approved character artwork are unchanged.

## Verification

The winding regression physically drives truck, semi, tank, sleigh and turkey
through the launch approach and route. All five pass. Tests also check intact
hidden shop footprints, terrace height, pavement terrain classification, and no
decorative colliders. Existing real hand-toss hit, miss, walk-over recovery and
second-address completion checks pass, as do the winding ramp checks.

Matched headless Chrome captures use production Play cameras at truck position
(158, 0.2, 35). Position, rotation, bearing 0 and FOV 64 match exactly before and
after at each viewport. Simulation is frozen to isolate scenery rendering.
Each sample covers 120 animation frames after a two-second warmup on this PC;
these are short desktop browser measurements, not physical-phone benchmarks.

| Viewport | Mean ms before / after | p95 ms before / after | Draw calls before / after | Primitives before / after |
| --- | --- | --- | --- | --- |
| 1280 × 720 | 18.06 / 18.80 | 21.5 / 25.0 | 188 / 231 | 58,543 / 72,807 |
| 390 × 680 | 17.80 / 18.84 | 19.9 / 21.1 | 226 / 265 | 43,065 / 57,241 |
| 844 × 390 | 19.89 / 18.26 | 28.3 / 22.5 | 233 / 273 | 56,347 / 70,587 |
| 768 × 1024 | 19.43 / 24.53 | 24.4 / 29.8 | 226 / 269 | 54,129 / 68,393 |

Tablet rendering has a measurable cost in this sample (about 41 versus 51 FPS
from mean frame interval); do not interpret this as unchanged performance or
a guaranteed mobile frame rate. Browser memory monitoring returned unsupported
zero values and is not reported as actual memory use. Physical-device play and
longer moving-scene profiling remain review follow-ups before scaling the kit
across the town. Browser capture reported no script/page errors.

## Review and reproduction

Review the shop palette/signage, roof silhouettes, street furniture density and
paved-ground extent. New scenery awaits visual approval; no interiors or new
interactions are included. Existing character and vehicle artwork is preserved.

After a Web export, serve `build/web` on localhost port 8767 and run:

```
node tools/browser_market_review.cjs before
node tools/browser_market_review.cjs after
```

The QA-only `market=before` query disables the decorator; normal gameplay always
uses the renovated block. `tools/market_row_review.gd` is an optional native
capture utility, not used for the delivered browser measurements.

The verified preview save workflow mirrors to
`D:\FedUp Driver\previews\market-row-phase1` and pushes the preview branch.
It intentionally leaves the stable D: root and public Pages build untouched
until visual review approves publication. Check `preview-state-status.json`
for the actual save result rather than treating this document as sync evidence.
