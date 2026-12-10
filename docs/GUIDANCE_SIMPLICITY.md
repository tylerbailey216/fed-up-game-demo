# Guidance simplicity pass

The persistent Mayhem objective now shows one short next task, with the current
navigation marker and distance beneath it. The route planner, delivery state,
camera, controls, story choices and reward ledger remain authoritative.

Road breadcrumbs say NEXT TURN (purple on the purple route) when their distance
is to an intermediate turn rather than the receiving address. Turkey Trail uses
the same convention for its existing road legs, then names the receiving desk.

Nearby action badges say what the action does: HAND OVER PARCEL, ENTER TURKEY,
INSPECT ORB. Touch badges are directly tappable and no longer prepend unrelated
TAP INSPECT wording. Keyboard badges retain their key. Existing gold animated
action borders remain. Desktop controls show the available contextual action;
gas/brake and movement hints remain visible.

Orb inventory guidance names the Pause > Orb Inventory > Equip path. A settled
disabled truck offers EXIT VEHICLE before the collection task. The first orb
also populates inventory in preview sessions without depending on a disk save.
Opening inventory has no world arrow: an already collected orb no longer sends
the player back toward the dumpster. The signal marker returns when equipped.

Successful throws, recovered parcels, the market payment, stored/returned orbs,
and the harvest reward have brief three-second confirmations independent of the
next task. Confirmations do not grant rewards. Package messages now use the
existing timestamped notification method so events can be presented once.

Detailed contract terms remain in the existing job and Dispatch panels. This
pass does not add a job-board mechanic, rebuild the depot, introduce auto-drive,
or replace navigation with a second route system.

Validation: winding route tests retain real driving and package delivery/recovery;
additional assertions cover concise objectives and action labels. The seasonal
browser flow checks desktop, phone landscape/portrait and tablet, including
reward-toast expiry without replacing the return objective. Existing career,
Dispatch, fleet and Zen checks are included in the saved-state release suite.
