# Misplaced Manifest | Collision, Progression & Narrative V3

[Campaign V4](CAMPAIGN_V4.md) advances Misplaced Manifest through either three logged H-17 leads or three ignored calls and their recovery assignments. Both lead to dismissal and independent work. Keep the counters separate, preserve the original orb and retain the H-17 supplier mystery. This supersedes the repeating cooperative recall in V3.

The [baseline inventory](V3_NARRATIVE_INVENTORY.csv) indexes candidate dialogue, UI labels, objective fragments and transitions by file, function and line at 4cf1022. It includes historical mode strings and internal tokens for comparison. Static extraction can include non-visible labels and cannot reproduce every assembled runtime sentence. The table below traces the normal campaign.

| Chapter | Entry and objective | Result |
| --- | --- | --- |
| The Missing Manifest | Start in the assigned van. Search the marked areas and dock with eight. | The scanner sees an extra signal. Dispatch opens from the report. |
| The Unregistered Shipment | Answer or fast-forward. Drive into the H-17 marker at Public Lane and Cross Town. The grounded van locks within seven metres, holds through the reveal and report, and releases on Next Shift. This stop gives no second fleet credit. | The sealed orb rises and pulses. Log the signal and store the orb. Later recalls acknowledge the existing orb. |
| The Dispatch Problem | Ignore before answering. Search Construction Cleanup, Rush Hour Recovery and Last Call in sequence across three ignores. | More roadwork sites and traffic change the search. The third successful assignment triggers employment review regardless of medals. |
| The Dumpster Discovery | Return the uniform on foot. Investigate H-17 if the original orb is missing. | Take it or leave it. An existing orb remains yours. Market Shop pays $25 once for its separate walk-back job. |
| The Signal and Seasonal Work | Equip the original orb after Market Shop to investigate the transmitter. Return it or keep it. Turkey Trail is available after the shop job. | A temporary turkey loan supports one harvest recovery. Dock to earn a separate orb once and return the turkey. Shared paperwork and a three-note signal leave the supplier unidentified. |

## Recovery rules

A distinct impact uses closing speed divided by 20 m/s, clamped to 0.18 through 1. Below 0.35 a bump costs 0 to 2 energy. From 0.35 to below 0.70 a bonk costs 5 to 12. At 0.70 and above a crash costs 15 to 30. Scraping stays one episode. Only zero energy disables the vehicle. The first disable can spill the current load once. Found counts distinct pickups. Secured and loose track the same IDs through repair. Each ordinary search has eight IDs. Harvest has one.

The bay locks immediately for at least 0.8 seconds. If all three positions are occupied, the van waits for clearance. No credit is issued until a clear position is available. The receipt contains the medal, mission and elapsed search time. Each fleet mission records its best time and best medal independently on this device. Harvest keeps its own seasonal receipt.

- Gold requires at most 10 total energy lost and at most two registered impacts.
- Silver requires at most 45 total energy lost if Gold was missed.
- Bronze covers every other successful dock, including a repaired wreck.

Repairs restore usable energy while preserving total loss. Time never affects eligibility. Ratings grant no extra money or ownership. The numerical cutoffs are initial tuning values.

## Compatibility and verification

The old egg key, object ID, interaction token and reveal state are compatibility details. The historic creature and boss tests stay isolated. Dispatch retains its original strict tests only in the legacy route fixtures. Missing recovery records default to empty.

Run Godot headless at 60 fixed FPS with --recovery-test and --manifest-career-test separately. These checks reposition the vehicle to isolate pickup, blocked docking, rating and story transitions. The browser test uses local capture mode and mobile viewport emulation. Physical phone and controller feel still need human playtesting.
