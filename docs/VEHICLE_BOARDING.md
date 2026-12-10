# Vehicle boarding and delivery arrival

The same existing X/touch interaction now names its vehicle: EXIT VAN, ENTER
VAN, EXIT TURKEY, ENTER TURKEY, and equivalent fleet labels. Portrait labels use
two readable lines. Available actions have the existing gold animated outline.
Desktop and controller instructions name the relevant key or physical button.

At 101 Parcel Avenue, arrival guidance works even if a route checkpoint was
missed: stop beside the address, exit, take the parcel from the van, aim, throw,
then re-enter. These are instructions for existing actions, not automatic
completion. Nearby arrival guidance no longer depends solely on route index.

Purple checkpoints still record ordered route progress. The final gold bay is
the depot return point: after parcels are delivered and checkpoints cleared,
stop there to close the run and receive the existing receipt/Dispatch sequence.
Orange targets receive thrown parcels. Neither passing a checkpoint nor entering
the gold bay substitutes for landing a parcel at its correct address.
The on-foot dashboard shows delivered-address progress during normal deliveries;
the fixed spill-recovery counter appears only when cargo has actually spilled.
Secondary purple arrows and their floating checkpoint captions quiet down during
an active delivery/boarding step, then resume when the driver re-enters. The
checkpoint footprint and trigger remain intact throughout.

World signs now explain those three roles. The parcel panel no longer calls a
gold bay a staging zone, which confused it with the final collection bay.

Verification includes real exit/aim/throw/re-entry input at the first address on
desktop, portrait phone, landscape phone and tablet. The browser arrival fixture
positions only the initial parked van; it does not advance checkpoints, teleport
packages, or credit a delivery. Native winding tests cover actual driving and
both parcel destinations; the saved-state suite retains final-bay requirements.
