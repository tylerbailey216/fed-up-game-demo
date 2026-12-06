# Alien family and first reveal — December 6 review

## Verified current scope

Four alien civilian identities (A–D) have production directional walking and reaction artwork in `data/citizens.json`. Civilian E remains a supplied concept. These ordinary citizens retain the same nonlethal collision/recovery rules as humans. They are not elemental bosses.

The new supplied species sheet defines **ten** hatchling concepts: neutral, fire, water, electric, toxic, psychic, ice, earth, shadow and light. Only the neutral hatchling is implemented as an incident creature. Do not count concept-sheet sample poses as finished twelve-frame runtime atlases.

## Preserved source references

Byte-for-byte copies under `assets/source/story/`:

- `hex-egg-hand-drawn-reference.jpg`: user's black hex-shell hand drawing.
- `alien-species-family-reference.png`: supplied digitized family/egg reference.
- `alien-reveal-storyboard-reference.png`: supplied four-beat reveal storyboard.

The generated/reference sheets remain references; the hand-drawn source is credited separately. This update creates editable 3D geometry and reuses registered driver artwork; it does not generate new raster images.

## Comparison and implemented correction

Before this pass, `alien_parcel.gd` used a cream ellipsoid with round purple spots. The fixed camera focused on the creature at distance 12 and explicitly hid the vehicle during hatching/reveal. The driver had no visible reaction staging. This explains the apparent disappearance of the truck.

The review branch now uses a black spherical shell with actual six-sided violet insets, matching shell fragments, larger yellow eyes/pink antenna tips, a central segmented crest and a gold shoulder gemstone. It remains a real-time 3D interpretation, with less painted contour detail than the supplied illustration; no claim of pixel-identical reproduction.

The 7.2-second in-world reveal establishes the delivered carton, exposes the hex egg, shows a cracking beat and reveals the hatchling. The player's selected vehicle stays where it stopped and remains visible. The existing uniformed driver drawing appears beside it; no vehicle substitution or duplicate playable actor occurs. Fixed street-aligned camera bearing and ordinary controls are preserved. The scene frames both vehicle and parcel and uses short captions, then explains the return-to-dispatch action. The package was previously delivered: the scene does not falsely suggest a second cargo spill from the current vehicle.

## Species design and next-stage work

The subsequent [first neutral containment encounter](NEUTRAL_CONTAINMENT.md) now implements three gemstone hits and one-time prestige. Descriptions below of unimplemented combat describe this original reveal milestone. Elemental species, moving exposure/attack patterns and full career changes remain future work.

Egg glow follows species/skin color. Specific gemstone colors in the supplied sheet are authoritative complementary contrast colors, not a mathematical RGB inversion. Do not use color alone: retain location, shape and species motifs.

| Family | Egg/power | Gem placement and color |
|---|---|---|
| Neutral | Violet / neutral | Shoulder / yellow |
| Fire | Red-orange / fire | Forehead / cyan |
| Water | Blue / water | Eye / orange |
| Electric | Yellow / electricity | Chest / purple |
| Toxic | Green / toxic | Belly / pink |
| Psychic | Pink / psychic | Palms / green |
| Ice | Cyan / ice | Back / red |
| Earth | Orange / earth | Tail base / blue |
| Shadow | Violet / shadow | Back / white |
| Light | Gold / light | Tail base / purple |

Towering forms should become distinct nonhumanoid elemental monsters, not enlarged civilians. Preserve species color, markings and gemstone identity through transformation. Fire may become a blazing mass with no humanoid anatomy. Three valid gemstone strikes defeat a boss; unrelated body hits do not count. Exposure windows and body movement determine difficulty, with a clear hit/remaining-strikes signal.

Future prestige should award once per unique defeated encounter through an idempotent receipt. Modest prestige unlocks opportunities for specialist operators, engineers and scientists; it does not automatically change employment or grant every career. No boss combat, prestige awards, specialized careers, or new elemental walking NPCs are claimed by this visual/story milestone.

## Release boundary

The user approved publication on December 6. The reveal and on-foot continuation were published in build `51cd6ba382fc`; the subsequent neutral containment milestone is documented separately above. Native incident regression drives the real route/recall, verifies unchanged receipt and selected vehicle, visible driver/vehicle, timed reveal and replay cleanup. Browser checks inspect desktop, phone portrait/landscape and tablet framing.
