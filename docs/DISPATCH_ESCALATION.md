# Dispatch choices: three-assignment escalation review

Approved for publication on December 6. Ordinary Delivery Mayhem now includes
the three-assignment dispatch flow, with no special link required. Baseline rollback:
`9a29db0b2b8df287338bd2708f1d0a81d119e12e` (verified first-assignment preview
`30ce90749a0e`, including the tested Windows launcher correction). The public rollback remains `6965314ddd62`.

Launch `Launch Dispatch Preview.cmd`, or use `?prototype=dispatch` on the
review browser export. This is an extension of Delivery Mayhem, not another
gameplay mode. The explicit preview launcher retains isolated review saves.
Ordinary launches use the existing stable fleet save and `fedup_dispatch.cfg` for
story progress, preserving earned vehicle access. Historical QA fixtures retain
their original expectations unless dispatch is explicitly under test.

Native launch prepares the external drive's local asset cache before opening the
game. Its console displays preparation progress, and a per-project startup lock
prevents two launcher instances importing the same cache simultaneously. First
preparation can take several minutes; subsequent launches reuse that cache.
The Windows save workflow runs the actual launcher with `-StartupCheck`, covering
both cache preparation and game startup. Its headless check uses ephemeral progress.

After completing the normal delivery, Answer opens the existing conversation.
Fast-forward accepts recall immediately without incrementing ignores. Ignore
deliberately starts the next harder assignment. One tap is sufficient.

The four purple gates relocate along the same drivable perimeter for each run.
The gold collection bay relocates but keeps full clearance for the fleet.

| Assignment | Route-gate footprint | Pedestrians | Traffic | Minimum energy |
| --- | --- | --- | --- | --- |
| Performance Improvement Plan | 80% | 20 | 12 | 60% |
| Corporate Efficiency Initiative | 70% | 24 | 14 | 70% |
| Final Written Warning | 60% | 28 | 16 | 80% |

The per-zone population budget rises only for these assignments; normal city/Zen
budgets are unchanged. Cars spawn with clearance from the player and other cars.
If no safe position exists, density is capped rather than overlapping vehicles.
Existing artwork, nonlethal behavior, driving, walking and cameras are preserved.

Complete the full manifest and route, stop in the gold bay, and meet all three
requirements: at most five meaningful pedestrian contacts, at most five vehicle
contacts, and the assignment's minimum energy throughout the run. Contacts require player approach
and movement; stationary truck contacts do not count. One victim cannot count
again until separated and a three-second cooldown has elapsed. Reactions remain
nonlethal for every species. Package-recovery repairs do not erase peak damage.

Failed review cannot issue a receipt. Its Retry button creates a new job for the
same assignment without another ignore. Successful review issues the existing
single receipt, records its job ID and performance, then offers Dispatch again. Answer or fast-forward can accept the alien recall
after either of the first two assignments. The second ignore warns that employment
is at risk; before the third ignore the call explicitly warns of mandatory review.

After the third successful assignment, Ignore is unavailable. The mandatory
supervisor review can be fast-forwarded only to its final acknowledgment; it cannot
open recall or start a fourth assignment. This milestone ends at a clearly labeled
review checkpoint, with `review_pending` saved for the next career milestone.
No termination, uniform disposal, persistent egg branch or full career simulation
is implemented. Players retain their fleet and existing Zen access.

`user://fedup_dispatch_preview.cfg` atomically saves the ignore count, pending
assignment, attempt count and completed/failed performance records. Reopening a
pending assignment restarts that assignment as a new attempt, never a fresh ignore;
it does not promise exact mid-route position restoration. Fleet preview progress
uses `fedup_dispatch_fleet_preview.cfg`, separate from stable player saves.
If that preview save is absent, existing stable fleet progress is imported so
previously earned vehicles remain available; preview writes never modify it.

Verification: `--dispatch-test` covers separate call choices, duplicate taps,
bounded population, episode deduplication, failure/retry, repair-resistant energy,
save/load, receipt deduplication and physically driven laps through all three sets of relocated
gates (ambient NPCs isolated for that deterministic route test). Browser QA uses
real single taps on desktop, phone portrait/landscape and tablet layouts. Browser
completion fixtures accelerate setup; they are not evidence of human playtesting.
