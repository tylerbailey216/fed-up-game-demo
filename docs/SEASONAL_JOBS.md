# Misplaced Manifest seasonal jobs

## Locked direction

New Delivery Mayhem players start with their assigned FedUp van. Vehicle opportunities come from employers and contracts encountered in the world. The old garage, fleet illustrations and earned unlock records remain intact; Zen retains its sandbox garage. Mayhem no longer offers the opening vehicle-selection step or general vehicle selection from the pause menu. No new gameplay mode is added.

Seasonal employers unknowingly receive contained extraterrestrial power sources as promotional employee bonuses. The black shells and glowing elemental hexagons remain intact; nothing hatches. The recurring **H-17 / TRANSIT** paperwork stamp links the original incident carton and the farm's bonus stock. It is a clue, not the supplier's identity or a conspiracy explanation. No new boss, research career or supplier resolution is implemented.

## Turkey Trail in the career

After the independent Market Shop parcel assignment pays $25, Turkey Trail Farm offers one harvest delivery. Returning the original power source now guides the player toward the farm; exploring there earlier also works after that market assignment. Visitors without the qualification can inspect the desk for the requirement.

The farm sits beyond the southwest neighborhood. Its connected paved lane runs south from the existing west intersection and then west to the farm. It deliberately uses the farm setback exception; urban storefronts retain their connected sidewalk rule. The red barn, cream trim, purple doors, pumpkin produce counters, fence and shipping crate use existing approved geometry/material conventions. No character drawings or raster artwork are replaced.

1. Walk to the gold-marked farm desk; X / INSPECT opens the job offer.
2. Accept the contract. A confirmed loading transition issues the existing Gobble Express as a **temporary farm loan** and positions it in the farm staging lane.
3. Follow the gold search area into town. Drive close to the missing harvest parcel to recover it.
4. Enter the gold FedUp bay with the parcel aboard. Automatic docking submits the harvest manifest. The earlier Market Harvest Desk handoff remains only in regression fixtures.
5. One valid receipt earns one violet power orb. Select **Return Turkey**, follow the return route and inspect the farm desk to return the vehicle. The reward remains in inventory.

The turkey retains its approved model, rig, colors and seated rider. Its one-item recovery manifest uses the harvest job ID. The receipt grants no fleet delivery or extra Market Shop payment.

If stuck, pause and choose **Return to farm / retry borrowed vehicle**. An unfinished assignment can be retried under the same ID. A finished assignment remains credited.

## Inventory and receipts

Career schema 3 adds uniquely identified orb records, a selected orb and separate seasonal delivery receipts. Existing original-orb saves migrate using the preserved legacy key, with no deletion of fleet qualifications, money or prior receipts. Inventory can cycle between owned orbs, equip one, store it or forfeit it. This milestone implements violet effects only: faster walking and cooling above 100 F while the vehicle runs. Stored, forfeited or returned objects have no equipped effect.

`turkey-trail-harvest-001` is one unique qualifying assignment, with one allocated promotional reward. Completion atomically persists its receipt and `turkey-trail-harvest-001-orb-001`. Replaying, reopening or submitting the same receipt cannot mint another orb. A genuinely new future assignment needs a distinct job ID. Money, personal ownership, loans, fleet receipts, prestige and orb rewards remain separate. Forfeiting a seasonal orb does not renew its reward entitlement.

## Deliberate limits

The demo farm contract is open year-round and its offer says so. Annual calendar openings, archive/replay access, Winter Wonderland, Platinum Beach, jet skis and additional contracts remain future work. No calendar or water-physics implementation is implied. The current playable loop ends after this single farm assignment and return, with clear inventory/exploration guidance.

## Validation

`--seasonal-test --winding` walks to the actual farm, accepts through its interaction, reloads the loan, drives all outbound and return legs with direction/gas/brake input, dismounts for the handoff, remounts, returns the loan and verifies save/load plus duplicate/wrong-job rejection. The test does not teleport through the delivery route.

`tools/browser_seasonal.cjs` checks the assigned-van opening, actual single-click/tap offer/accept/handoff/inventory/return buttons, two-orb selection, responsive panel bounds and scene transitions at 390x680, 844x390, 768x1024 and 1280x720. Its explicit `?qa=seasonal` fixture positions actors for layout checks only; the native regression provides the physical route evidence. Headless checks are not physical-phone/controller performance measurements.

## December 18 return guidance

Returning Gobble Express closes the farm route. The nearby desk offers an optional Job Summary.
An equipped original orb still points to the violet signal, and a discarded original remains recoverable.
With neither objective active, the HUD offers inventory and free exploration. No additional employer is active yet.

The native seasonal test checks the completed route with the original source returned.
The browser test equips the original orb before the handoff back to the farm and checks the visible objective.

## Winter Wonderland

Choose Winter Wonderland in Mission Archive, or stop within 10 m of the snow gate near Turkey Trail and select Start Winter Job. The gate works during ordinary recovery, while exploring on foot after returning the turkey, and in Free Play. Finish an active Turkey Trail loan before switching at the gate. Starting another job replaces an unfinished run. The winter loan and mission use an isolated snapshot. The player can return to their saved story through Exit Replay. The six reindeer and Santa's sleigh stay with this job.

Drive near five street packages and fly over three roof packages, including the house above Market Row. Standard recovery shifts use eight roadside packages. Climbing remains optional.

Line up with a street ramp and hold Gas. Skewed launches use stunt physics. Straight launches cruise at 16 m. Land with V or Land over an open street. The harness keeps moving in flight. The white flakes, blue light and supplied bells follow the occupied sleigh. The gate has its own year-round snowfall.

At zero energy, follow the named markers to all six deer, walk over loose boxes and repair beside the stopped sleigh. Only cargo already secured spills. Return to the depot with the full manifest. The winter regression covers both ramp angles, roof passes, landing, breakdown, recovery and the final receipt.

## Mount themes

Gobble Express plays Chicken Run and Santa's sleigh plays Holiday Sprinkle. Both MP3s were provided by the project owner. The music follows the master volume and loops while mounted, including at a stop or in flight. Dismounting, a breakdown or leaving the job stops the theme. Remounting starts the song from the beginning.

For another ride, import its track under assets/audio and map the vehicle ID to its resource path in MOUNT_THEMES in scripts/game_audio.gd. Vehicles without an entry keep their existing sounds.
