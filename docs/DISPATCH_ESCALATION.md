# Dispatch choices: first assignment review

Review branch only; the stable public demo is unchanged. Baseline rollback:
`c3b8f216f265d0ce64c407fae490852583b4dd06` (verified progression preview
`61190bcaad0b`). The public rollback remains `6965314ddd62`.

Launch `Launch Dispatch Preview.cmd`, or use `?prototype=dispatch` on the
review browser export. This is an extension of Delivery Mayhem, not another
gameplay mode. Normal launches keep the previously approved story behavior.

Native launch prepares the external drive's local asset cache before opening the
game. Its console displays preparation progress, and a per-project startup lock
prevents two launcher instances importing the same cache simultaneously. First
preparation can take several minutes; subsequent launches reuse that cache.
The Windows save workflow runs the actual launcher with `-StartupCheck`, covering
both cache preparation and game startup. Its headless check uses ephemeral progress.

After completing the normal delivery, Answer opens the existing conversation.
Fast-forward accepts recall immediately without incrementing ignores. Ignore
deliberately starts one Performance Plan assignment. One tap is sufficient.

The four purple gates relocate along the same drivable perimeter and use 80%
of their original footprint, including the actual crossing trigger. The gold
collection bay relocates but keeps full clearance for the fleet. There are 20
pedestrians and 12 traffic vehicles, using existing artwork and behavior.
Driving, walking, camera and Zen controls are unchanged.

Complete the full manifest and route, stop in the gold bay, and meet all three
requirements: at most five meaningful pedestrian contacts, at most five vehicle
contacts, and a lowest energy of at least 60%. Contacts require player approach
and movement; stationary truck contacts do not count. One victim cannot count
again until separated and a three-second cooldown has elapsed. Reactions remain
nonlethal for every species. Package-recovery repairs do not erase peak damage.

Failed review cannot issue a receipt. Its Retry button creates a new job for the
same assignment without another ignore. Successful review issues the existing
single receipt, records its job ID and performance, then offers the alien recall.
Only the first ignored assignment is implemented. After it, Ignore is unavailable
and the call explains that later escalation is future work. No termination,
uniform disposal, persistent egg branch or full career simulation is implemented.

`user://fedup_dispatch_preview.cfg` atomically saves the ignore count, pending
assignment, attempt count and completed/failed performance records. Reopening a
pending assignment restarts that assignment as a new attempt, never a fresh ignore;
it does not promise exact mid-route position restoration. Fleet preview progress
uses `fedup_dispatch_fleet_preview.cfg`, separate from stable player saves.
If that preview save is absent, existing stable fleet progress is imported so
previously earned vehicles remain available; preview writes never modify it.

Verification: `--dispatch-test` covers separate call choices, duplicate taps,
bounded population, episode deduplication, failure/retry, repair-resistant energy,
save/load, receipt deduplication and a physically driven lap through the relocated
gates (ambient NPCs isolated for that deterministic route test). Browser QA uses
real single taps on desktop, phone portrait/landscape and tablet layouts. Browser
completion fixtures accelerate setup; they are not evidence of human playtesting.
