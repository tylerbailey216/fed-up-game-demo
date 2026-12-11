# Inventory UI V1 — review build

The existing career inventory now uses direct orb cards, a selected-item detail view, visible active effects, equip/store actions, and confirmed forfeiture. One equipped orb remains the limit. This is a presentation milestone; no additional abilities, rewards, shops, or career branches were added.

## Art and layout

Cards share a single 192 × 192 transparent render of the approved `alien_parcel.gd` black shell and violet hex plates. The existing model is rendered once; no new generated artwork or external image service is used. Existing Bangers and Barlow fonts, violet plates, gold borders, and the action marquee match the rest of FedUp. Portrait uses stacked actions; short landscape uses one action row. Current two-orb collections need no scrolling.

## Save compatibility

The schema-3 `orbs.items`, `selected`, and seasonal receipt fields remain the only ledger. Browsing now changes selection without equipping or storing items. Actual equipped item state determines the original orb's story signal. Legacy boolean-only original-orb ownership migrates to the existing item record. A seasonal orb stays equipped after the original source is returned and survives reload. Unique reward receipts remain intact after forfeiture. Original-orb forfeiture retains the existing dumpster recovery behavior; seasonal forfeiture is permanent and its confirmation explains this.

The inventory blocks the gameplay HUD behind it, disables driver physics and vehicle input, and restores controls on close. Escape/Tab and controller B back out of confirmation first, then close the inventory. Selecting and equipping remain separate actions. Main buttons, cards, and close are keyboard/controller focusable.

## Verification

- `scripts/inventory_ledger_tests.gd`: legacy equipment migration, independent selection, store, original return, seasonal equipment reload, unique receipts, forfeiture, duplicate-reward prevention.
- `scripts/career_tests.gd`: existing uniform/market/source continuation plus inventory, safe confirmation cancellation, equip feedback and controller B restoring walking.
- `tools/browser_inventory.cjs`: actual clicks/taps at 390×680, 844×390, 768×1024 and 1280×720; direct selection, equip/store, confirmation/cancel, confirmed forfeiture, duplicate reward guard, keyboard movement isolation, panel bounds, touch close/desktop Escape. QA seeds two existing reward records through ledger methods; this fixture does not claim to play through the complete farm route.
- Existing phone seasonal browser test also passes through actual acceptance/handoff/remount and uses direct orb selection.
- Screenshots: `inventory-v1-*.png` and `inventory-confirm-*.png` alongside this file.

Browser tests emulate phone/tablet viewports; a physical touchscreen/controller usability review remains useful. The public stable demo stays unchanged while these screenshots and the separate inventory preview are reviewed.

## Future extension, not runtime features

A future item view can group ledger-backed entries into Power Orbs, Personal Belongings, and Equipment. No empty categories or alternate ledger were added now. Keep money, contracts, vehicle access and prestige in their existing independent records. Add an explicit item metadata registry and scrolling/pagination when more item types actually exist.

Recommended next milestone after approval: Economy V1, ordinary delivery wages and one existing repair/rental service. Further employers and orb types follow that foundation.
