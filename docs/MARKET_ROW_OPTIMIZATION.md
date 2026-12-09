# Market Row rendering candidate — December 8, 2026

This pass preserves the accepted block composition and targets rendering work.
It is a preview candidate, not a verified physical-tablet frame-rate fix.
Reference: build `84e2a974df57`, commit `0cd29cceac931292c1a306a3d746dbdbd0d6ce3d`.

## Changes

- Each shop's extra merchandise, trim and rooftop detail now shares its existing
  facade draw. There is still one independently hideable visual group per shop.
- Market Row's ground trim and pavement colours join the street-furniture batch
  instead of creating separate material batches across the world.
- Identical position, normal and colour vertices are indexed. The four resulting
  scenery meshes store 23,224 vertices rather than 40,896 duplicated vertices
  (43.2% fewer). This is a vertex-count result, not a measured total-memory saving;
  index buffers also use memory.
- Colliders and terrain/camera-cover metadata remain independent of rendering.
  No props, characters, signs, planting, collision shapes or triangles were
  deliberately removed. Controls, camera and gameplay are unchanged.

## Visual and gameplay checks

The winding route, real parcel hit/miss/recovery, ramps and Market Row approach
checks pass for all five vehicles. Storefront footprint and pavement-height tests
pass. The verified save workflow runs the broader regression suite before saving.

Matched production-camera captures cover desktop, phone portrait/landscape and
tablet. Inspect `market-row-optimized-{width}x{height}.png` alongside the prior
review. Camera position, rotation, bearing and FOV match. A tablet pixel comparison
found 679 differing pixels out of 786,432 (0.086%); visual inspection retains the
same storefronts and streetscape. Small rasterization differences are not a claim
of pixel-identical output.

## Measurements and limits

The stable structural result in the tablet view is **269 → 256 draw calls**.
Submitted primitives are 68,393 → 68,201; batching also changes coarse frustum
culling of the existing material groups. New geometry telemetry reports four
scenery meshes and the vertex counts above.

All samples below use 768 × 1024 in headless desktop Chrome, frozen simulation,
the production Play camera, two-second warmup and 360 animation frames. Tests
and exports were stopped for these samples. They do not represent a physical
tablet or a moving gameplay benchmark.

| Sample, chronological order | Mean frame interval | p95 |
| --- | --- | --- |
| Reference, current workspace export before changes | 25.68 ms | 41.4 ms |
| Optimized, first four-layout pass | 40.39 ms | 108.5 ms |
| Optimized, tablet repeat | 36.60 ms | 59.3 ms |
| Reference again, saved D: build | 37.35 ms | 49.5 ms |

The unchanged reference itself shifted from 25.68 to 37.35 ms. Consequently these
samples do **not** establish an FPS improvement, eliminate a possible timing
regression, or justify a smooth-tablet claim. They demonstrate substantial
test-machine variability. The repeat optimized mean is close to the later
reference, with a worse p95. Retain this limitation when reviewing the candidate.
The earlier run overlapping native physics tests was discarded and is not used
in the comparison.

Raw data: `market-row-reference-initial.json`, `market-row-reference.json`,
`market-row-optimized-layouts.json`, `market-row-optimized.json`. The first file
is the clean initial reference; the latest reference file comes from the saved
D: preview at port 8768. Browser captures report no script/page errors. Browser
memory monitoring returns unsupported zero, not a real memory measurement.

The next performance gate is a quiet, repeated moving-scene comparison on the
actual phone/tablet before expanding this kit across town. Desktop presentation
polish also remains separate; this pass does not redesign the HUD.

## Reproduction and saved state

Serve the candidate Web export at localhost:8767 and the saved reference Web
export at localhost:8768. Keep the saved reference intact while measuring:

```
node tools/browser_market_review.cjs reference --tablet --url=http://127.0.0.1:8768/
node tools/browser_market_review.cjs optimized --tablet
```

For all four layouts omit `--tablet`. Geometry telemetry is QA-only. The normal
game does not retain duplicate reference render meshes.

Save with `tools/save_state.py --preview --preview-name market-row-phase1`.
The candidate mirrors to `D:\FedUp Driver\previews\market-row-phase1` and its
GitHub preview branch. Consult `preview-state-status.json` for the actual build
ID and copy result. The public stable demo remains separate pending release.
