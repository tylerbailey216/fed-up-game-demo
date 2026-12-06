# Opportunity progression review build

This milestone is isolated on `feature/vehicle-progression`. Run `Launch Progression Preview.cmd` or use `?prototype=progression` on the local browser preview. It is not published over the stable demo. The previous hand-toss preview remains at commit `5ef917231a94d52742a177a254ec98b2918a93ab`; stable public build remains `6965314ddd62`.

## Playable first opportunity

New careers begin with The Original and Gobble Express. One completed delivery **discovers** Long Haul; it no longer grants ownership in this preview. Inspect Long Haul in the garage for its clue and qualification requirements. The garage offers two assignments inside the existing Delivery Mayhem map, not new gameplay modes:

- **Freight Orientation:** a loan semi using the normal route. Completion or returning to the menu expires the trial. It never permanently owns the semi. The orientation omits the alien encounter so the loan cannot carry into a different story assignment.
- **Heavy Freight Qualification:** The Original drives the purple route and hand-tosses parcel 01 onto its matching orange address. Finish the collection-bay stop with no missed throws and no more than 20 total peak energy damage. Repairing the truck cannot erase damage from this assessment. A miss or excessive damage turns the attempt into practice; finish, then retry from the garage. Completion issues the existing one receipt and permanently grants Long Haul. Wrong vehicles, uncredited jobs and repeated job IDs cannot qualify.

Tank at three deliveries, sleigh at five, and the default turkey remain unchanged. No new artwork, movement, camera, vehicle performance, economy or career branches are introduced. The dedicated hand-toss animation remains future artwork; existing carry poses are reused.

## States and configurable conditions

`fleet_progress.gd` exposes undiscovered, discovered, trial, and owned states. Ownership and temporary mission permission are separate: `choose()` requires permanent access, while `can_use(vehicle, mission)` permits a trial only in its designated current mission. Trial grants are session-only and never written to saves. The runtime vehicle override exists only for Freight Orientation.

`data/vehicle_opportunities.json` declares discovery and unlock conditions, clues, trial assignment IDs and qualification limits. The condition evaluator supports deliveries, completed contracts, story milestones, skill facts and discoveries. Independent facts can arrive in any order. Only Heavy Freight has playable new content; the other condition types are extension points, not implemented quests.

## Saves and migration

Review progression uses `user://fedup_progression_preview.cfg`, separate from `user://fedup_fleet.cfg`. On first load it imports an existing legacy save without writing to it. Schema 1 migration grants permanent access to **every** vehicle qualified under the old catalog thresholds, including the turkey. Schema 2 stores owned/discovered IDs, completed contracts, credited contract jobs, facts, receipts and any active qualification. Existing owners are not required to requalify. New legacy-style tank/sleigh/default unlocks are also recorded as permanent ownership for future migrations.

Writes use a temporary config and rename, with error reporting through the existing garage. A config parse/read failure does not overwrite the unreadable save. Browser progress remains device/origin-local, not account synchronization. Native files and browser saves do not transfer automatically. Trials expire on reload; an active qualification can restart with a fresh job. Review QA is ephemeral and never reads or writes real progress.

## Verification

`--progression-test` checks discovery, mission-scoped trials, ownership, independent event ordering, failed attempts, retries, duplicate jobs, legacy migration at 0/1/3/5 deliveries, V2 reload and garage restrictions. A real ballistic landing and collection-bay receipt exercise the runtime qualification hook; route placement in this fixture is not a claim of human route playtesting. Existing real-input route, fleet, alien, Zen and package tests remain separate.

`tools/browser_progression.cjs` uses actual card/action taps at phone portrait, phone landscape, tablet and desktop sizes. Its explicit `?qa=progression` setup supplies an intro receipt and completion positioning, then checks a real semi trial scene, expiry, denied ownership and a real starter-truck qualification scene. Physical phones and human assessment of challenge difficulty remain required before promotion. Stable publication requires review.
