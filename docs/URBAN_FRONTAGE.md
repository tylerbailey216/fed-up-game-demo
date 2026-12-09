# Street-facing storefront correction - December 9, 2026

Ordinary Mayhem shops previously stood behind grass or an oversized paved court.
Parcel Avenue now follows the winding street, with each front door facing the
road and a continuous paved sidewalk connection. The previous stable rollback
is build `047499550de3`, commit `e481479dd8008defb23f66911e36426890f749f5`.

[Review the matching before/after views](URBAN_FRONTAGE_REVIEW.html).
The before images are retained from that verified milestone. Both captures use
the same production camera, viewport and truck position (112, 0.2, 87).

## Placement rule and scope

`urban_frontage.gd` places ordinary shops against the road footway. Its default
front is 10.4 m from the road center: 7 m of half-road, 2.9 m of sidewalk and a
0.5 m threshold. Corner clearance may require a small retreat. This layout's
seven Parcel Avenue thresholds span 0.5-1.25 m beyond the old sidewalk edge;
new paved surface connects the whole distance. The former distant row, broad
service court and scattered corner newsstand are replaced by a compact frontage.

Market Row moves 0.9 m toward its footway, and its widened sidewalk meets the
shop walls. The older arcade grid's inner buildings fill more of their plots,
the outer shops move inward and rotate toward the streets, and six Tower Row
shops form a close street-facing row. Their short entrance aprons join existing
walks. Four distant background buildings retain their scenic positions but no
longer advertise accessible shops. A few trees move out of the new footprints.

Existing Parcel Avenue citizens follow the relocated frontage. Population,
character art, animation, vehicle controls, fixed camera bearing and mission
rules are preserved. Orange targets, their approach lanes, ramps and both
story/shop interactions remain in place. The first target has a connected paved
delivery pocket instead of an approach across grass.

This correction covers arcade storefront groups. Zen's geographically derived
building polygons and unrelated story-site geometry are preserved. Waterfront,
military, farm, secured or other deliberately spacious sites may use a documented
`setback_exempt` identity and reason. This is an exception for a site's purpose,
not the default for ordinary retail. The policy is also recorded in AGENTS.md.

## Geometry, collision and artwork

Placement transforms the facade, independent wall collider and base trim
together. Camera-cutaway bounds rotate with the building and include roof
decoration; hiding a facade never removes its solid footprint. Short entrance
aprons use the existing 0.16 m beveled sidewalk solver, with actual sidewalk
terrain metadata. Static street furniture remains decorative, not new physics.

Moving the old curb-test grass sites into the remaining park/roadside lawn
exposed a genuine slow-speed hull snag on internal sidewalk triangle edges.
Arcade straight and curved sidewalks now use closed convex beveled sections,
with the same visible top heights, slopes and buried bases. Vehicle contact
margin, controls and solid-building collision are unchanged. Geographic Zen
sidewalk collision retains its previous implementation. Tests retain both
screen axes, oblique approaches, stopped returns, tire spray, suspension,
zero-damage checks and a real solid-wall stop; their grass sites moved because
the former sites are now legitimate shop footprints. No assertions were removed.

The isolated eight-direction input test keeps cardinal probes on the street
and uses clear shipping grass for its diagonal probes. A Linux CI failure in
the turkey's diagonal probe prompted this separation from junction geometry;
distance, direction, heading, speed and braking assertions remain, with a new
zero-collision assertion. Actual fleet laps still drive all street intersections,
and the separate curb suite checks contact behavior without fixture-only gaps.

The seven facade batches and one scenery batch are retained. Parcel Avenue's
stored vertices fall from 28,424 to 19,968 as broad pavement and surplus detail
are removed. Existing toon materials, lettering, storefront identities and
artwork are reused; no new raster or generative artwork is introduced.

## Verification

`tools/frontage_audit.gd` checks every ordinary grid storefront has a footway,
samples actual sidewalk-to-door collision, tests Market Row's widened walk,
checks angled shop walls against their colliders, rejects overlapping buildings
and protected target footprints, and caps Parcel Avenue setbacks. It runs in
the local verified-save workflow and GitHub's release workflow.

The winding regression repeats footprint clearance, hidden-wall and connected
paving checks for all five vehicles while retaining actual route, throw,
miss/recovery, receipt and ramp tests. The full release suite must pass before
upload. `save-state-status.json` records final matching local/D:/live verification.

Responsive browser captures cover desktop, portrait/landscape phone and tablet.
Raw samples are in `market-row-parcel-close.json`. Short headless samples are
not physical-device benchmarks and do not establish an FPS improvement.
