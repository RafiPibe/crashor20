# Throw Loop — Design (chunk 1 of 3)

Replaces the "assign dice to 2–3 checks" turn from the first playable. Builds on `2026-12-15-crashor20-design.md`; everything not mentioned here stays as it is.

## Intent

One check per encounter, Balatro-style: pick dice from your hand and throw them in a few throws to reach a DC. The decision every throw: which dice to spend now, which to save, and what to reroll.

## Decided by the user

- One check per encounter.
- The player picks dice and throws those.
- A die used in an encounter can't be used again in that encounter (unless a future shop buff allows it). All dice come back when the encounter ends.
- Dice get buffs from the shop (chunk 2).

## The encounter (proposals, numbers tunable)

- **Hand:** 7 dice drawn from the bag at the start of the encounter (whole bag if smaller).
- **Throw:** select 1–5 dice from the hand, throw them. Their total adds to **progress**. Thrown dice leave the hand for the rest of the encounter; the hand refills to 7 from the unused part of the bag.
- **Reroll (discard):** select dice from the hand, put them back, draw replacements from the unused bag. Nothing is rolled. Rerolled dice are *not* spent — they can be drawn again.
- **Limits:** 3 throws and 2 rerolls per encounter.
- **Crit:** a die rolling its highest face counts double (unchanged).
- **Fumble:** a natural 1 counts as 0 for that die only. *(Change from the first playable, where a 1 failed the whole check — too harsh with 5 dice per throw.)*
- **Win:** progress ≥ DC. Remaining throws → bonus gold (gold is tracked now, spent in chunk 2).
- **Lose:** after the last throw with progress < DC, take `ceil((DC − progress) / 5)` damage.
- **Out of dice:** if the hand is empty before throws run out, the encounter ends as if the last throw happened.
- **Wave ends immediately** when progress reaches the DC (like a Balatro blind); overshoot from that throw still counts toward the score.
- **Death save:** unchanged (3 rolls of a chosen bag die, highest face revives at 1 HP, once per run).
- **Starting bag:** grows to 10 so a 7-dice hand still leaves draws: d4, d4, d6, d6, d6, d8, d8, d10, d12, d20.

## Rounds and waves (decided by the user: Balatro-style)

- A **round** is 3 **waves**: Wave 1, Wave 2, Boss. Each wave is one encounter as described above (one DC, 3 throws, 2 rerolls).
- **Dice come back after every wave**: each wave starts from the full bag.
- **Round score** = the sum of every wave's final progress in that round. Shown on an end-of-round screen with the gold earned. It is a score, not a pass/fail gate.
- **Gold:** each unused throw in a won wave pays gold (proposal: 1 gold per throw). Rerolls pay nothing.
- A **lost wave** costs HP (formula above) and the round continues with the next wave.
- **DC per wave** (proposal, Balatro-like ×1 / ×1.5 / ×2): round *r* base `B = 20 + 12·(r−1)`; Wave 1 = B, Wave 2 = round(1.5·B), Boss = 2·B. Round 1 → 20 / 30 / 40; round 2 → 32 / 48 / 64.
- The Boss wave has no curse yet (curses come with relics); it is just the highest DC.
- After the round summary: next round (the shop goes here in chunk 2).

## Architecture change

The roll logic moves out of `scripts/main.gd` (deferred review item). `Encounter` owns the hand, the bag draw pile, spent dice, throws/rerolls left and progress, and exposes `throw(indices, rng)` and `reroll(indices, rng)`. `main.gd` only displays and forwards clicks. This is where shop buffs and relics will hook in.

The old multi-check code (`checks`, `Rules.resolve` against one DC per check) is removed, not kept alongside.

## Non-goals for this chunk

Shop, buffs (including "reuse a die"), relics, bosses, stats, art. The UI stays plain Godot controls until chunk 3 (Figcraft).

## Settled

- Only unused throws pay gold; rerolls don't (user).
