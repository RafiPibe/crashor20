# Quest Ledger UI — Design

Source of truth for look: `design/crashor20-ledger.figcraft` (frames "Ledger — wave", "Ledger — complete", "Ledger — page flip"). Approved by the user 2026-12-15.

## Direction
An adventurer's field journal: iron-gall ink on rag paper, a leather strap, red sealing wax. Worn, candlelit, quietly dramatic. Pixel art, not a Balatro copy.

## Rules change (user decision)
- Hand size 4, at most 3 dice per throw (was 7 / 5). Bag stays 10. Throws 3, rerolls 2.
- DC formula unchanged. Simulated greedy win rate: DC 20 100%, 30 96%, 40 80%, 64 22% — fine until the shop exists.

## Encounters (wave titles, per user request)
Each wave slot has one fixed encounter for now:

| Slot | Title | Flavor | Caption | Plate |
|---|---|---|---|---|
| Wave 1 | The Rotten Bridge | A rope bridge sways over a black drop. Cross before the ropes give out. | Plate I · The chasm | `res://assets/plates/bridge.png` |
| Wave 2 | The Drowned Door | Brackish water seeps under an iron door. Force it open before the tide comes in. | Plate II · The flooded passage | `res://assets/plates/door.png` |
| Boss | The Warden | A hulking jailer bars the last gate. Break him or be broken. | Plate III · The Warden's gate | `res://assets/plates/warden.png` |

## Rendering
- Native 640×360, window 1280×720, stretch mode `viewport`, aspect `keep`, integer scaling, nearest filtering.
- One font: Micro 5 (OFL, `assets/fonts/`), no antialiasing. It is drawn on an 11px grid, so design sizes map to crisp sizes: 8/12 → 11, 16/24 → 22, 32 → 33, 40 → 44 (`Ink.px`). Replaced Pixelify Sans, whose off-grid outlines made 2 and 8 look alike at small sizes. Normal case, no tracking.
- Square corners, 4px grid.

## Palette
Desk `#17110d` · cover `#3a2418` / rim `#24150e` · strap `#21150e` · paper `#e9dcbf` · gutter `#d6c59e` / fold `#b8a47c` · hairline `#c9b791` · ink `#2b1d14` · ink-2 `#6b5442` · muted `#9a8468` · faint `#cbb98f` · die face `#f4ecd8` · wax `#a3302a` / rim `#6e1f1b` · health `#8a4a3a` · coin `#b08a2a`. Wax red is the only accent.

## Layout (640×360 coordinates)
- Cover 24,12 592×272 (2px rim, 4px hard drop shadow). Page L 32,20 284×256; page R 324,20 284×256; gutter 312,20 16×256 with a 2px fold at x=319.
- Left page, x=52, width 244: header 8px muted at y=36 ("Round 1 · Wave 2 of 3", boss: "Round 1 · Boss"); title bold 24 at y=48; flavor 12 ink-2 at y=80 (wraps, line height 16); hairline y=124; "Difficulty" 8 at 52,136 and "DC 30" bold 32 wax at 52,144; "Progress" 8 at 180,136, value bold 32 at 180,144, "/ 30" 16 muted after it; tally at 52,186 (244×24); hairline y=216; stats row labels 8 muted at y=228, values at y=240: Throws pips x=52, Rerolls pips x=116 (8×8, 4px apart, filled ink = remaining, empty = 1px muted outline), Health heart + "9/10" bold 12 at x=180, Gold coin + value bold 12 at x=244.
- Right page, x=344: caption 8 muted y=36; plate 244×124 ink frame at 344,48 with the 236×116 plate image inset 4px; "Last throw" 8 muted y=184; rolled dice 32×32 at y=200, 48px apart, each slightly rotated (alternate −6°/+8°), die label 8 under each at y=244 (crit in wax with "· crit ×2", fumble muted "· fumble"); score "+17" bold 32 at 504,200 with "added to progress" 8 muted under it. Before the first throw: "Pick up to 3 dice and throw." 12 ink-2 at y=200.
- Strap 0,292 640×68, 1px cover-colour top line. Hand tiles 40×40 centred, 12px apart, at y=304 (selected: die-face fill, 2px wax border, lifted to y=300 with 4px hard shadow; unselected: paper fill, 2px ink border). "N in bag" 8 muted right of the hand. Throw = 56px wax-seal circle at 456,296 with a 1px inner ring and bold 12 die-face text. Reroll = 12px underlined hairline-colour text link at 528,318.

## Tally (signature)
Groups of five: four 2×14 verticals 5px apart plus a 2px diagonal slash; groups 40px apart. One mark = `unit` points, `unit = ceil(dc / 30)`; marks = `ceil(dc / unit)`; inked = `min(progress, dc) / unit` (floor). Inked marks ink, the rest faint. When unit > 1 show "1 mark = N" 8 muted right-aligned under the tally.

## Phase states
- WAVE: as above.
- WAVE_END won: "Complete" stamp (wax) over the left page; reward line on the right page at 344,262 in coin colour: "N throws unused · +N gold" (singular "throw" for 1). Hand tiles dimmed to 35%; the seal reads "Turn" and calls `next()`; Reroll hidden.
- WAVE_END lost (survived): "Failed" stamp in health colour; reward line "Short by X · −Y health" in health colour; death-save rolls listed under it if any ("Death save d20: 3, 20 crit, 7"). Seal "Turn".
- DEATH_SAVE: "Down" stamp in health colour; right page text under the plate: "Sudden death. Pick a die and roll it 3 times. Any max face revives you at 1 health." Strap shows every bag die as a tile (no seal) — clicking one calls `do_death_save(i)`.
- ROUND_END: left page shows "Round N complete" title, "Score X" and "Gold Y"; seal "Next" → `next()`.
- OVER: "Fallen" stamp in health colour; left page "Reached round N · score X"; death-save rolls if any; seal "Again" → `new_run()`.

Stamp: 216×68, 4px border + 1px inner border inset 8px, bold 40 text, translucent paper fill `#e9dcbfd9`, rotated −8°, centred on the left page.

## Motion
- Dice roll: each rolled die is thrown up from the strap (110px below), spins 540° to rest and bounces in over 0.5s (0.08s stagger), its face flicking through random faces of that die until it settles on the real roll; a crit pops to 1.25× and back. The score fades in after the last die.
- Stamp slam: scale 1.4 → 1.0 in 0.12s (no bounce), rotation −10° → −8°, then a 2px shake for 0.1s.
- Page flip (on `next()` into a new wave or round): a paper leaf hinged at the gutter (x=320) scales x from 1 to −1 over 0.5s ease-in-out with a shadow strip following its edge; page contents swap at the midpoint.
- Input is ignored while an animation plays. Out of the scene tree (tests) everything is instant.

## Die shapes
Every die tile (hand, rolled, death save) is drawn as its die's silhouette: d4 triangle (label sits low), d6 square, d8 diamond, d10 and d100 kite with faint facet lines, d12 pentagon, d20 hexagon with a faint inner triangle. Unknown face counts fall back to the square. Selected/crit: die-face fill, 2px wax outline; otherwise paper fill, 2px ink outline. A lifted hand die casts a black shadow of its own shape 4px below.
