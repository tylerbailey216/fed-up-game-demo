# Package hand-toss prototype

This is an isolated review build on `feature/package-launch`, not a stable release.
Rollback: tag `rollback/pre-package-launch-20261206`, commit `692fd6be8acaac4b9eda8d9e93ba2cc7686ad676`, stable build `6965314ddd62`.

## Play

Run `Launch Package Prototype.cmd`. For an exported browser build, append `?prototype=hand-toss` to its local preview URL. Normal launch retains the stable rules. Prototype career progress is ephemeral and does not overwrite the player's saved unlocks.

Choose The Original. Drive the usual purple route. Stop in the gold bay, use EXIT / WALK (X on desktop), then TAKE & AIM (F). Direction and power sliders adjust the predicted flight. THROW (Enter) launches; CANCEL (Escape) returns the parcel to the manifest. Orange marks 101 Parcel Ave, across from the collection depot by the pocket park. The suggested staging bay does not constrain a skilled player's throw: aiming is also available beside the truck within 22 metres of the address. Only a descending parcel hitting the matching receiving pad confirms delivery in green. After a miss, walk over the box to recover it, return to the truck, and retry. Finish the original route and gold-bay stop to issue the existing single receipt and advance the existing alien sequence.

The first slice assigns manifest package 0 to one address; the rest of the existing load retains collection-bay completion. There is no new district or gameplay mode. Existing driver carry poses are reused. A newly drawn frame-by-frame throwing animation is not claimed or generated.

## Contract and safety

`delivery_ledger.gd` owns package IDs, destination IDs, and mutually exclusive states: aboard â†’ ready â†’ in_flight â†’ delivered or missed â†’ aboard. Preparation can be cancelled. Wrong addresses and repeated delivery/receipt calls are rejected. Staging never calls deliver. Existing receipt/fleet award logic remains authoritative for career credit.

The projectile is a bounded analytic ballistic flight with world collision sweeps, rather than an unconstrained rigid body. Preview uses the same gravity and launch solution, with sampled world sweeps; a moving obstruction may enter the flight after preview. Misses become stationary walk-over pickups, so traffic cannot carry them away. Unsafe wall/roof/moving-vehicle impacts return the missed pickup to the launcher's reachable ground position. Only one prototype parcel and preview mesh exist. Pausing stops flight. Menus cancel an armed aim; reset clears the projectile. Crash spill preserves an already airborne, missed, or delivered package and only spawns packages actually marked lost.

`package_launcher.gd` declares truck hand toss, semi catapult, tank parcel cannon, sleigh aerial drop and turkey rear launcher. Only truck hand toss is implemented. Future profiles must supply origin, destination, trajectory, collision and recovery semantics without replacing ledger ownership or screen-relative movement.

## Deferred district

After play approval, add three destinations within one small extension of Delivery Mayhem: an unobstructed porch, a recessed entrance requiring a lateral approach, and a raised receiving platform requiring power adjustment. Each must be completable with the starter truck. Preserve purple route checkpoints, suggested gold staging and orange address targets. No additional gameplay selector is needed.

## Proposed career structure â€” documentation only

Introduce a separately versioned career save with migrations and transactional events. Keep fleet unlock migration compatible with existing saves. Suggested fields:

```json
{
  "schema_version": 1,
  "career_id": "stable-id",
  "revision": 0,
  "player": {"position": [], "district_id": "", "on_foot": false},
  "vehicles": {"vehicle-instance-id": {"model_id": "truck", "status": "available", "energy": 100, "district_id": ""}},
  "employment": {"employer_id": "fedup", "role": "driver", "status": "active"},
  "wallet": {"balance_minor_units": 0, "applied_transaction_ids": []},
  "jobs": {"job-id": {"manifest": {}, "destinations": {}, "receipt_id": null}},
  "encounters": {"encounter-id": {"branch_id": "", "stage": "", "applied_event_ids": []}}
}
```

Vehicle loss must be an explicit persistent event, distinct from current recoverable zero-energy disable. Losing a vehicle must leave an accessible on-foot continuation and preserve package identity. Employment changes and money require idempotent transaction IDs; branching encounters reference durable IDs rather than scene-node paths. Save atomically with backup and schema validation; never store physics nodes. No money, firing, permanent vehicle loss or full career runtime is implemented here.

## Verification boundary

Native package tests cover wrong addresses, single receipt, miss/recovery/rethrow, staging non-credit and crash-state coexistence. Browser tests use actual aim/slider/throw taps at portrait phone, landscape phone, tablet and desktop sizes. QA setup moves the truck and worker to the staging area; it is not evidence of a manually driven route. Existing route/Zen/fleet/incident regression suites remain separate. Physical iOS and Android testing and a human assessment of aiming fun are still required before promotion. Public publication requires user approval.
