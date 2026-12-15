# CrashOr20 — Design (v0)

Working title: **CrashOr20**. A dice roguelike in the spirit of Balatro, with D&D-style checks.

## Intent

A full commercial-quality game (Steam target). The hook: a bag of polyhedral dice (d4, d6, d8, d10, d12, d20, d100) that you throw at D&D-style skill checks, then reshape face-by-face in the shop to build a broken run.

## Goals

- Every turn has a real decision: which dice go on which check.
- Dice are editable objects: the shop changes individual faces, so builds feel personal.
- D&D flavor throughout: DCs, stats, crits, natural 1s, advantage, death saves.

## Non-goals (for now)

- Multiplayer, online features.
- 3D physics dice. Start with 2D dice and tweens; 3D is a later polish pass.
- Story or campaign. Runs are self-contained.

## Anti-goals

- Becoming a regular turn-based RPG combat game. Checks are puzzles, not HP slugfests.
- Pure luck. If a run is lost, the player should usually be able to point at a choice.

## Approaches (engine)

| Option | Trade-off | Status |
|---|---|---|
| Web (TS + Vite) | Fastest prototype, but a real release would mean porting later | Rejected: user wants a real engine |
| **Godot 4 + GDScript** | Free, strong 2D/UI and tweens, exports to Steam/mobile/web | **Picked** |
| Unity | Large ecosystem, heavy for a UI-driven 2D game | Rejected |

GDScript over C#: simpler setup, no .NET export issues, most Godot tutorials use it. *(my call)*

## Core loop

1. **Encounter** shows 2–4 checks, each with a skill, a stat tag and a DC.
   Example: `Pick the lock — DEX — DC 18`.
2. Player **draws a hand** of dice from their bag (default 5).
3. Player **assigns** one or more dice to each check. Unassigned dice are unused this turn.
4. **Roll.** Check total = sum of its dice + stat modifier. Total ≥ DC → pass.
5. **Pass:** gold + XP. **Fail:** lose HP.
6. Clear all checks → next room. Rooms: checks, shop, rest, boss.

## Dice

- A die is a **list of faces**, e.g. a d6 is `[1,2,3,4,5,6]`. Faces can be edited.
- **Crit:** rolling the die's highest face. Effect: that die's value is doubled. *(my call, tune later)*
- **Fumble:** rolling a natural 1. Effect: that check auto-fails unless a relic says otherwise. *(my call)*
- **Advantage / disadvantage:** roll the die twice, keep higher / lower.
- **Open — d6 with a carved-in 20:** does a 20 on an edited d6 count as a crit? Proposal: yes, crit = whatever the die's current highest face is. That makes face-carving a crit strategy.
- **Open — d100:** normal die, or special "percentile" rules? Proposal: normal die at first, revisit in playtest.

## Shop

- Buy dice, sell dice.
- **Face edits:** "change a random face to 20", "change a selected face to 5", "+1 to every face", "remove lowest face", etc.
- Relics (Balatro's jokers): passive rule-benders. Examples: *Halfling Luck* (reroll natural 1s once), *Rogue Expertise* (+5 DEX checks), *Bardic Inspiration* (add a d6 after seeing a roll).

## Stats

Six stats (STR, DEX, CON, INT, WIS, CHA) as flat modifiers to checks of that tag. Raised by XP between rooms.

## HP and sudden death

- Failed checks reduce HP.
- At 0 HP: **sudden death.** The player gets 3 rolls; rolling the die's **highest face** on any of them revives at 1 HP.
- Proposal: the player picks which die from their bag to roll, so a d4 (25% per roll) or a face-edited die becomes a deliberate safety net. *(my call)*
- **Open:** can sudden death trigger more than once per run? Proposal: once per run, refreshed by a rare relic.

## Build order

1. Godot project + dice data model (faces, roll, crit, fumble) with a small test.
2. One encounter screen: draw hand, assign dice to checks, roll, resolve. No art.
3. HP + sudden death.
4. Shop with face edits.
5. Run map (sequence of rooms) and a boss.
6. Relics, stats, balancing. Then art, sound, juice.

## Left to the builder

Exact numbers (DCs, HP, gold, prices), UI layout, file structure in Godot.
