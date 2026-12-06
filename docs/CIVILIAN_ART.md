# Civilian driver artwork provenance

Approved by the user on December 6, 2026: create matching civilian artwork with AI assistance clearly documented.

The original character design and hand-drawn identity belong to the user. Original uniformed files remain unchanged. The civilian expansion is **AI-assisted artwork**, generated with the built-in OpenAI image-generation tool, then registered deterministically. It must not be described as exclusively hand-drawn or exclusively procedural.

## Shipping files

`assets/art/presentation/worker-civilian-walk-{front,back,left,right}.png`: four transparent 1536×1024 atlases, six columns by two rows, twelve distinct drawn walking frames per direction. Metadata: `data/worker_civilian_walk.json`.

Reference inputs: corresponding `worker-walk-{direction}.png` original uniformed animation atlases. Front generated first; subsequent directions also referenced the generated civilian front to preserve the wardrobe. Clothing: violet open hoodie, cream shirt, indigo trousers, original brown boots; short black hair replaces the cap. No company marks.

## Generation prompts

Front prompt:

> Use case: identity-preserve. Production game sprite sheet EDIT of reference, not concept art. Make a civilian outfit for the SAME established FedUp driver. Keep EXACT twelve distinct walking poses, front-facing camera, 6 columns x 2 rows in the same order, original face identity, warm golden tan skin, compact chibi head/body proportions, eyes, tiny smile, hands and brown boots. Replace cap with short tidy black hair; remove all company uniform, badge and logos. Wear a plain deep-violet zip hoodie (unzipped over warm cream T-shirt), dark indigo plain trousers, and keep original brown boots. Thick clean black ink outlines and flat cel-shaded warm colors, same artist/style as the reference. Preserve the articulated gait with actual opposite arm/leg motion in each frame; do not repeat one pose. Strict orthographic FRONT facing viewer in every frame. Each full character centered in its equal cell with ample transparent gutters, fixed scale throughout, consistent boot ground baseline per row. Canvas landscape 1536x1024, 6x2 layout, each cell 256x512. Transparent background, NO smoky background, no ground, shadows, labels, grids, text, boxes or other props. Preserve quality and complete silhouettes; change wardrobe only, no new character.

Other directions used this template, replacing DIRECTION with `BACK view facing away from viewer`, `LEFT-facing side view`, or `RIGHT-facing side view`:

> Use case: identity-preserve. Production FedUp civilian WALK animation sprite atlas, not concept art. Image 1 is the exact edit target: preserve its twelve distinct articulated walking poses, body proportions, skin, hands, boots, direction and 6-column by 2-row order. Image 2 is the approved matching civilian FRONT outfit/style reference. Change only Image 1's uniform/cap to the SAME plain deep-violet open zip hoodie with cream T-shirt, dark indigo trousers, brown original boots, and short tidy black hair as Image 2. NO cap, company markings, logos, badge, printed text. Strict DIRECTION in every frame, retaining Image 1's camera angle. No front/back/angle changes between poses. Bold clean black contours, simple flat cel shading, same compact cartoon character identity and drawing finish, same hoodie hood and cuff details across all twelve frames and across the outfit reference. Real opposite foot/arm gait changes, not twelve copies. Full body fits each equal cell, fixed character scale, matching boot ground baseline within each row. Canvas 1536x1024, 6 columns x2 rows (cells256x512). All backgrounds genuinely transparent with clean alpha, no backdrop, ground, cast shadows, borders, labels, grids or props. Preserve original illustration and smooth drawn animation quality.

## Processing and runtime

`python tools/register_worker_walk.py --prefix worker-civilian-walk --output data/worker_civilian_walk.json --reference data/worker_walk.json` extracts alpha-component bounds and ground pivots without changing source pixels. Original reference heights retain consistent world scale. Runtime selects actual drawn frames; it does not stretch individual frames or substitute whole-sprite rocking for a gait. Native, phone and tablet use the same files and state logic.

Generation outputs were copied from `C:/Users/Admin/.codex/generated_images/01a1ddc4-bd7b-7543-916c-ae92ad2a4860/`: front `exec-c62177ec-5bb7-44f3-8b12-6be6044904de.png`; back `exec-2e036560-716e-4786-99d9-ae37af757842.png`; left `exec-77deef60-a544-4c63-a1e5-04dd895a4c66.png`; right `exec-5fea0784-709a-4365-8ef7-0ce3eabf708d.png`.
