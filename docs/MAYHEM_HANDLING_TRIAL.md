# Mayhem handling trial - December 10

Reversible trial requested by the user. Previous verified release: `67ec887641b1`.

The winding district no longer uses the 10 m/s cruise limiter. Full gas continues
accelerating; braking, fuel, collisions, grass resistance and sharp-turn slowdown
remain active. Historical auto-drive fixtures and Zen driving retain their rules.
This is deliberately an unrestricted handling experiment, not a promised final balance.

Express ramps add 6 m/s at takeoff (minimum 16 m/s incoming) and launch upward
at 8-11 m/s. Flight, collision, tumble and landing still use the rigid body.
There is no forced landing animation or automatic upright correction.

Drag the clear gameplay view horizontally to rotate the elevated camera on touch.
On desktop drag the clear scene with the mouse. G restores the default bearing;
C / VIEW retains the near/wide toggle. Truck and walking directions follow the
current screen bearing. Elevation remains stable. Zen cameras are unchanged.

Each new winding run chooses four ordered checkpoint positions from safe road
corridors. The second uses the Market pullout, and the final uses the return road
rather than the original congested west street. Winding traffic runs in an offset
lane, leaving a passing lane. Traffic remains physical and can still cross a gate;
it is not teleported away or made intangible. Checkpoint captions draw above cars.

The optional Exit control remains available, but its prominent contextual cue only
recommends exiting at a relevant delivery stop (or disabled-vehicle recovery).

Tests cover exceeding the former limiter, brake priority, camera/walking bearing,
run variation, real-input road traversal with accelerator modulation, package
delivery/recovery, and an actual ramp pass with more than one second of airtime.
