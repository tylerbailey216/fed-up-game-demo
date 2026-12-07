# Controller support

Godot's standardized gamepad layout is used for 8BitDo, Xbox, PlayStation and other mapped controllers. Hardware and browser support vary; this is not a claim that every physical model has been tested. For 8BitDo on Windows, XInput mode is recommended when available. Connect before launching; browser games may require a button press while the game has focus before exposing a controller.

- Left stick / D-pad: screen-relative direction in Mayhem and on foot. Zen uses left/right steering, right trigger acceleration and left trigger brake/reverse.
- Right/left triggers: gas/brake in the winding Mayhem district.
- West face button (Xbox X / PlayStation Square): interact, inspect, enter/exit truck.
- North face button (Xbox Y / PlayStation Triangle): take package and aim.
- South face button (Xbox A / PlayStation Cross): confirm menus; launch while aiming.
- East face button: cancel/back.
- Right shoulder: camera view distance in Mayhem, view switching in Zen.
- Left shoulder: upright recovery.
- Left-stick click: sprint on foot.
- Start/Menu: pause. Back/Select: options.

Menus use Godot's native focus navigation and accept behavior. Package aiming sliders retain native directional UI adjustment. Keyboard, touch and existing movement physics are preserved. Right-stick orbit and custom remapping are not implemented in this initial mapping.

Validation: `Godot_v4.5.1-stable_win64_console.exe --headless --path . --script scripts/gamepad_tests.gd` checks standardized axis mappings and mode switching. Physical Bluetooth/controller verification remains necessary.
