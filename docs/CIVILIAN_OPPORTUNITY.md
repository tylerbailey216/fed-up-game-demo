# Career foundation and first independent opportunity

Review branch: feature/civilian-opportunity. The stable public demo is not replaced by this preview.

After termination, return the uniform at the dumpster as before. Follow the gold MARKET SHOP marker nearby. Press X or touch INSPECT, then ACCEPT JOB / $25. Walk over the marked parcel, return to the shop, and choose HAND OVER PARCEL / COLLECT $25. The marker returns to the shop; its completed dialogue confirms payment. Exploration continues. The egg can be taken or left independently of this job.

This uses the established walking artwork, illustrated fleet-material primitives and existing branded dialogue theme. No new generated character artwork. Same code and controls on desktop, phone and tablet; Mayhem driving, Zen and the alien recall remain unchanged.

Career save schema 2 migrates the existing employment, uniform and egg fields and adds occupation, balance, contacts, contract states, reward receipts, vehicle qualifications, personal vehicles and temporary vehicle loans. Missing fields use safe defaults. Existing fleet and prestige files remain authoritative and unmodified. Qualified company vehicles are copied into the qualification record without treating them as personal property. Termination revokes company access; qualification history remains. The access query supports personal ownership and loans as a foundation; actual military loans and personal vehicle acquisition are not playable in this milestone.

Independent contract states: not accepted -> accepted -> carrying -> completed. Pickup requires walking over the parcel. Acceptance, pickup and reward persist immediately; completed state and its receipt prevent a second $25 award. This contract never awards a fleet delivery receipt or consumes FedUp cargo. No timed failure or parcel physics can make this one-item job unrecoverable. Reloads restore the job and object state, with the existing on-foot starting position; exact player coordinates are not saved.

Three planning categories: corporate employment, independent work, institutional contracts. These are opportunities within the ongoing story, not additional game modes. Alien events cross all three. A future military logistics contract should share objective code with employment-dependent introductions, issuer, payment and equipment permissions. It is not implemented here. Future careers require a story entry, meaningful activity, consequence/reward and return to the world.

Validation: career regression traverses shop/parcel/return using actual screen-relative walking input, checks idempotence, ownership versus permission and saved reward state. Browser smoke checks actual single-click/tap acceptance and handover, panel fitting and pickup on desktop, portrait/landscape phone and tablet. Browser fixtures place the character at interaction points; the native test covers traversal.
