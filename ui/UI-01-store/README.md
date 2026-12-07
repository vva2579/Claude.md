# UI-01: Store UI (gamepass / developer products), low-poly theme

Brief (user): 5 store UIs in the same low-poly theme; appealing and colorful,
"especially colorful in the right places but not feel overwhelming".
Reference screenshots: scrollable gamepass/product shops with tabs, section
pills, value-tier cards ("Good / Great / Most Value") and green Robux buttons.

| Result | Name | Layout | Color amount |
|---|---|---|---|
| result-1 | Frost Crystal | no panel; tabs; featured banner + side deals; 3 gamepass cards; 4 gem tiers | high (every card colored) |
| result-2 | Meadow Modal | framed modal, violet header; single column; 2 wide passes; coin + spin tiers | high on cards, neutral panel |
| result-3 | Ember Forge | framed modal, left tab column; featured banner; gamepass list rows; coin tiers | medium (accents only on rows) |
| result-4 | Candy Pastel | light cream modal, pink header; 3x2 pastel pass grid; coin tiers | high but pastel |
| result-5 | Midnight | no panel; hero carousel; 2x2 dark pass cards; bundles | low (icons, stripes, buttons only) |

Each result folder: `StoreUI.client.luau` (standalone LocalScript, paste into
StarterPlayerScripts), `preview.png`, `preview-scrolled.png`, `preview-phone.png`.
Sources: `_src/result-N.luau` + shared `_kit/LowPolyKit.luau`;
rebuild with `node _kit/build.mjs N` (needs `npm install` in `ui/_emulator`).
Figma: https://www.figma.com/design/Dioq4Y4JMX9otiViIxswAR (page "UI-01 Store").
