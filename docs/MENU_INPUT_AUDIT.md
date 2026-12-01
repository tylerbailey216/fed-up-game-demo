# Menu input audit — November 30December 1 follow-up: the garage now explicitly returns to a stopped main-menustate instead of merely hiding itself. Its buttons read START ROUTE (START ZENDRIVE in Zen) and BACK TO MAIN MENU. The main Start Route action starts the loadedvehicle directly; it no longer silently reopens the garage. Mouse/touch testsexercise initial Start Route, Escape, and returning from a garage over live play.Alien Egg Incident now continues ordinary Delivery Mayhem after delivery; it isno longer separated from the public arcade build.The garage is visibly unavailable during an unfinished route/recall; its blockedaction never resumes gameplay. Resume Drive is the explicit continuation action.

The shared menu controls use Godot's GUI mouse/touch emulation once, rather than a second custom touch activation path. Exact first taps on HUD switches and mute worked in the browser reproduction; this audit did not establish a universal double-activation bug.

Confirmed issues and corrections:

- Phone settings switches were about 16 CSS pixels high and footer buttons about 20 CSS pixels high. Settings buttons, switches, sliders and tabs now have at least 44 CSS pixels of usable height; panel width and height adapt to the screen. Scrollable content remains accessible in landscape.
- Settings lacked a full-screen input barrier. A branded dim backdrop now blocks the main menu and world underneath, without dismissing settings accidentally.
- Vehicle controls previously offered no persistent on/off feedback. Ignition, lights, hazards, signals, parking brake and cruise now reflect their actual state. Momentary actions remain momentary.
- Settings now save when returning to the main menu as well as when closing normally.
- Returning from settings before a first drive keeps the Start label; Resume appears only after driving has begun.
- Settings release gameplay inputs immediately; the touch handler checks modal state at event time, avoiding a stale frame of gameplay input.
- Switches activate on release. Scroll containers allow 12 CSS pixels of finger movement before scrolling takes over, preserving deliberate scroll gestures while tolerating small movement during a tap.

Validation: tools/browser_menus.cjs exercises actual browser touch or mouse events, including 2 by 3 CSS pixel finger movement, repeated on/off changes, tabs, mute, slider position, locked and available rides, confirm, main menu, in-game settings, Escape, pause and resume. It checks portrait phone, landscape phone, tablet and desktop. The browser fixtures isolate career progress. Separate existing garage-return and story-panel tests cover the report and optional preview dialog paths. Native save-state regression checks remain required before mirroring.

The automated browser coverage uses Chrome touch emulation; physical iOS Safari is not directly exercised. Shared menu fixes can ship to the stable branch independently of the optional Alien Egg Incident preview.
