# Throw Loop Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the multi-check turn with Balatro-style waves: pick dice, throw up to 3 times (2 rerolls) to reach one DC; 3 waves per round; round score and gold.

**Architecture:** New pure-logic class `Wave` (one wave's hand, draw pile, throws, rerolls, progress) plus new scoring helpers in `Rules` and round progression in `RunState`. `main.gd` is rewritten to only display and forward clicks. Old multi-check code (`Encounter`, `Rules.resolve`, `FAIL_DAMAGE`, `encounters_cleared`) is deleted in the last task, so the suite stays green after every task.

**Tech Stack:** Godot 4.8, GDScript, custom headless test runner (`tests/run_tests.gd`, `T.eq` / `T.ok`, every test ends with `T.done()`; engine errors fail the run).

**Spec:** `docs/superpowers/specs/2026-12-15-throw-loop-design.md` (on top of `2026-12-15-crashor20-design.md`)

## Global Constraints

- Godot: `/Applications/Godot.app/Contents/MacOS/Godot` (`$GODOT`). After adding a `class_name` file: `$GODOT --headless --path . --import`. Tests: `$GODOT --headless --path . -s tests/run_tests.gd` → exit 0, output pristine.
- All randomness through an injected `RandomNumberGenerator`; shuffles use `Encounter._shuffled`-style Fisher–Yates with `rng.randi_range` (move the helper into `Wave`).
- Hand 7; throw 1–5 dice; 3 throws, 2 rerolls per wave.
- Crit (roll == die's highest face) → that die scores double. Fumble (roll == 1) → that die scores 0. If both apply, fumble wins.
- A thrown die is spent for the rest of the wave; all dice return at the next wave (each wave starts from the full bag).
- Wave ends immediately when progress ≥ DC; overshoot counts toward the score.
- Lost wave damage: `ceil((DC − progress) / 5)`. Gold on a won wave: 1 per unused throw. Rerolls pay nothing.
- DC: base `B = 20 + 12·(round − 1)`; Wave 1 = `B`, Wave 2 = `B * 3 / 2`, Boss = `2 * B`. Round 1 → 20/30/40, round 2 → 32/48/64.
- Wave names: `"Wave 1"`, `"Wave 2"`, `"Boss"`.
- Starting bag (10): d4, d4, d6, d6, d6, d8, d8, d10, d12, d20.
- Death save unchanged (3 rolls of a chosen bag die, max face → 1 HP, once per run).
- Out of scope: shop, buffs, relics, boss curses, stats, art.

## Review Focus

1. Invalid throw/reroll input (0 dice, 6 dice, a repeated index, out-of-range index, no throws/rerolls left, wave already over) → no change, no crash. Tested in Task 2.
2. Draw pile runs dry: hand refills only as far as the pile allows; a reroll with an empty pile leaves the die in hand; empty hand with throws left ends the wave. Tested in Task 2.
3. DC hit on the first throw → wave over, won, 2 gold. Tested in Task 2.
4. Death save mid-round, survived → the round continues with the next wave, not a new round. Tested in Task 4 smoke test.
5. Round over after the Boss → round score shown, next round starts at Wave 1 with the higher DC and round score reset. Tested in Task 3 and Task 4.

---

### Task 1: Scoring helpers

**Files:**
- Modify: `scripts/rules.gd` (add functions; keep `resolve` for now)
- Test: `tests/test_rules.gd` (add tests; keep existing)

**Interfaces:**
- Consumes: `Die.is_crit(v)`, `Die.is_fumble(v)`, `Die.from_faces`, `Die.standard`
- Produces (static, on `Rules`):
  - `score_die(die: Die, value: int) -> int`
  - `score_throw(dice: Array[Die], rolls: Array[int]) -> int` — sum of `score_die`; asserts equal sizes
  - `shortfall_damage(dc: int, progress: int) -> int` — 0 when `progress >= dc`
  - `wave_dc(round_num: int, wave_index: int) -> int` — `wave_index` is 0, 1, 2

- [ ] **Step 1: Write failing tests** in `tests/test_rules.gd`:
  - `test_score_die`: d6: 4 → 4, 6 → 12, 1 → 0; `from_faces([1,1])`: 1 → 0 (fumble wins); `from_faces([2,3,20])`: 20 → 40, 2 → 2
  - `test_score_throw`: d6, d4, d20 with rolls `[6, 1, 7]` → 12 + 0 + 7 = 19; empty → 0
  - `test_shortfall_damage`: (20, 20) → 0; (20, 25) → 0; (20, 17) → 1; (20, 15) → 1; (20, 14) → 2; (40, 0) → 8
  - `test_wave_dc`: (1,0) 20, (1,1) 30, (1,2) 40, (2,0) 32, (2,1) 48, (2,2) 64
- [ ] **Step 2:** Run tests. Expected: failures on the 4 new tests.
- [ ] **Step 3:** Implement the four functions.
- [ ] **Step 4:** Run tests. Expected: all pass.
- [ ] **Step 5:** Commit `feat: throw scoring, shortfall damage, wave DC`.

### Task 2: Wave

**Files:**
- Create: `scripts/wave.gd`, `tests/test_wave.gd`

**Interfaces:**
- Consumes: Task 1 `Rules.score_throw`, `Rules.shortfall_damage`; `Die`
- Produces: `class_name Wave extends RefCounted`
  - `const HAND_SIZE := 7`, `const MAX_THROW := 5`, `const THROWS := 3`, `const REROLLS := 2`
  - `var dc: int`, `var name: String`, `var hand: Array[Die]`, `var draw_pile: Array[Die]`, `var spent: Array[Die]`, `var throws_left := THROWS`, `var rerolls_left := REROLLS`, `var progress := 0`, `var last_throw: Dictionary` (`{dice: Array[Die], rolls: Array[int], score: int}`, empty before the first throw)
  - `static func start(bag: Array[Die], dc: int, name: String, rng: RandomNumberGenerator) -> Wave` — shuffles a copy of `bag` into `draw_pile`, draws up to `HAND_SIZE`; never mutates `bag`
  - `func throw(indices: Array[int], rng: RandomNumberGenerator) -> Dictionary` — valid = not over, `throws_left > 0`, 1..`MAX_THROW` distinct in-range hand indices; invalid → return `{}` and change nothing. Valid: roll each selected die (in `indices` order), `score = Rules.score_throw`, `progress += score`, `throws_left -= 1`, move dice from `hand` to `spent`, refill `hand` to `HAND_SIZE` from `draw_pile`, set and return `last_throw`
  - `func reroll(indices: Array[int], rng: RandomNumberGenerator) -> bool` — valid = not over, `rerolls_left > 0`, ≥1 distinct in-range indices; invalid → `false`, no change. Valid: `rerolls_left -= 1`; for each selected die, if `draw_pile` is non-empty replace it in place with `draw_pile.pop_back()` and push the old die to the front of `draw_pile` (so it isn't drawn straight back); if empty, leave it. Return `true`
  - `func is_won() -> bool` — `progress >= dc`
  - `func is_over() -> bool` — `is_won() or throws_left == 0 or hand.is_empty()`
  - `func damage() -> int` — `Rules.shortfall_damage(dc, progress)` if `is_over()` else 0
  - `func gold() -> int` — `throws_left` if `is_won()` else 0
  - `rng` is unused by `reroll` today; keep the parameter (buffs will need it)

- [ ] **Step 1: Write failing tests** in `tests/test_wave.gd` (use seeded rngs; build bags with `Die.standard` / `Die.from_faces`):
  - `test_start_draws_seven`: 10-die bag → hand 7, draw_pile 3, bag still 10 and unchanged order
  - `test_small_bag`: 3-die bag → hand 3, draw_pile 0
  - `test_throw_scores_and_spends`: bag of 10 `from_faces([5])` dice (always 5, a crit → 10 each), dc 100; `throw([0,1], rng)` → score 20, progress 20, throws_left 2, spent 2, hand 7, draw_pile 1
  - `test_invalid_throws_change_nothing`: `[]`, `[0,1,2,3,4,5]`, `[0,0]`, `[9]` each → `{}`, progress 0, throws_left 3, hand 7
  - `test_wins_on_first_throw`: `from_faces([5])` bag, dc 20, throw 2 dice → `is_won`, `is_over`, `gold() == 2`, `damage() == 0`; a further `throw` → `{}`
  - `test_lose_after_three_throws`: bag of 10 `from_faces([3])` (3 is its max face → crit → scores 6), dc 100; three single-die throws → progress 18, `is_over`, not won, `damage() == 17`, `gold() == 0`
  - `test_reroll_swaps_and_limits`: 10-die bag of distinct objects; remember `hand[0]`; `reroll([0])` → true, `hand[0]` is a different object, old die is in `draw_pile`, rerolls_left 1; second reroll true; third → false
  - `test_reroll_empty_pile_keeps_die`: 3-die bag; `reroll([0])` → true, hand unchanged, rerolls_left 1
  - `test_empty_hand_ends_wave`: 2-die bag `from_faces([1])`, dc 50; `throw([0,1])` → hand empty, `is_over`, throws_left 2, `damage() == 10`, `gold() == 0`
- [ ] **Step 2:** `--import`, run tests. Expected: `test_wave.gd` fails to load.
- [ ] **Step 3:** Implement `scripts/wave.gd`.
- [ ] **Step 4:** Run tests. Expected: all pass.
- [ ] **Step 5:** Commit `feat: wave with throws, rerolls, progress`.

### Task 3: Round progression in RunState

**Files:**
- Modify: `scripts/run_state.gd`
- Test: `tests/test_run_state.gd`

**Interfaces:**
- Consumes: Task 1 `Rules.wave_dc`; Task 2 `Wave` (`start`, `progress`, `damage()`, `gold()`)
- Produces (on `RunState`):
  - `const WAVE_NAMES := ["Wave 1", "Wave 2", "Boss"]`
  - `var gold := 0`, `var round_num := 1`, `var wave_index := 0`, `var round_score := 0`
  - starting bag per Global Constraints (10 dice)
  - `func start_wave(rng: RandomNumberGenerator) -> Wave` — `Wave.start(bag, Rules.wave_dc(round_num, wave_index), WAVE_NAMES[wave_index], rng)`
  - `func finish_wave(w: Wave) -> void` — asserts `w.is_over()`; `take_damage(w.damage())`, `gold += w.gold()`, `round_score += w.progress`, `wave_index += 1`
  - `func round_complete() -> bool` — `wave_index == 3`
  - `func start_next_round() -> void` — asserts `round_complete()`; `round_num += 1`, `wave_index = 0`, `round_score = 0`
  - Keep `FAIL_DAMAGE` and `encounters_cleared` for now (deleted in Task 4).

- [ ] **Step 1: Write failing tests** in `tests/test_run_state.gd`:
  - `test_starting_bag`: 10 dice, labels in order `d4 d4 d6 d6 d6 d8 d8 d10 d12 d20`, all distinct objects
  - `test_start_wave_uses_round_dc`: new run → `start_wave` dc 20, name "Wave 1"; set `wave_index = 2`, `round_num = 2` → dc 64, name "Boss"
  - `test_finish_won_wave`: run with bag replaced by 10 `from_faces([5])`; `start_wave`, throw 2 dice → won; `finish_wave` → gold 2, round_score 20, hp 10, wave_index 1
  - `test_finish_lost_wave`: bag of 10 `from_faces([3])`, dc 20 via `start_wave`; three single-die throws (progress 18) → `finish_wave` → hp 9, gold 0, round_score 18
  - `test_round_rollover`: finish three waves → `round_complete()`; `start_next_round()` → round_num 2, wave_index 0, round_score 0, gold kept
- [ ] **Step 2:** Run tests. Expected: new tests fail.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run tests. Expected: all pass (old tests still pass; fix any old test that asserted the old 8-die bag).
- [ ] **Step 5:** Commit `feat: rounds of three waves with score and gold`.

### Task 4: New play screen; delete the old turn

**Files:**
- Rewrite: `scripts/main.gd`, `tests/test_main_smoke.gd`
- Delete: `scripts/encounter.gd` (+ `.uid`), `tests/test_encounter.gd` (+ `.uid`)
- Modify: `scripts/rules.gd` (delete `resolve`), `tests/test_rules.gd` (delete `resolve` tests), `scripts/run_state.gd` (delete `FAIL_DAMAGE`, `encounters_cleared`)

**Interfaces:**
- Consumes: Tasks 1–3.
- Produces (public methods on `main.gd`, used by buttons and the smoke test): `toggle(hand_index: int)`, `throw_selected()`, `reroll_selected()`, `next()`, `do_death_save(bag_index: int)`, `new_run()`; state `run: RunState`, `wave: Wave`, `selected: Array[int]`, `phase`, `rng`.

Phases: `WAVE` (selecting/throwing), `WAVE_END` (result + Next), `DEATH_SAVE`, `ROUND_END` (round summary + Next round), `OVER` (+ New run).

Screen (plain Controls, built in code like today):
- Top bar: `Round N · <wave name> · DC X` | `Progress P / X` | `Throws T · Rerolls R` | `HP h/10` | `Gold g`.
- Last throw: each die's label and roll, tagged CRIT / FUMBLE, and the throw's score.
- Hand: one toggle button per die (selected ones visibly marked). Disabled outside `WAVE`.
- Buttons: **Throw** (enabled when 1–5 selected and throws left), **Reroll** (enabled when ≥1 selected and rerolls left).
- When the wave is over: `throw_selected` calls `run.finish_wave(wave)`, then → `DEATH_SAVE` if `run.can_death_save()`, `OVER` if `run.is_dead()`, else `WAVE_END`. `WAVE_END` shows Won/Lost, damage taken, gold earned; **Next** → `ROUND_END` if `run.round_complete()` else `run.start_wave`.
- `DEATH_SAVE` as today; surviving → `WAVE_END` (so the round continues).
- `ROUND_END`: round number, round score, total gold; **Next round** → `start_next_round()` + `start_wave`.
- `OVER`: round reached, last round score, **New run**.

- [ ] **Step 1:** Rewrite `tests/test_main_smoke.gd` (instantiate `scenes/main.tscn`, call `_ready()` as the current smoke test does; deterministic setup by replacing `m.run.bag` with `from_faces` dice and re-starting the wave; unconditional asserts; every test ends with `T.done()`):
  - `test_win_wave_then_next`: `[5]` bag → toggle 0,1 → throw → phase `WAVE_END`, gold 2 → `next()` → phase `WAVE`, `run.wave_index == 1`, `wave.dc == 30`
  - `test_full_round_then_next_round`: win three waves → phase `ROUND_END`, `round_score > 0` → `next()` → round 2, `wave.dc == 32`, round_score 0
  - `test_death_save_continues_round`: hp 1, bag `[3]` (always crit for the save), lose a wave → `DEATH_SAVE` → `do_death_save(0)` → hp 1, phase `WAVE_END` → `next()` → `wave_index == 1` (same round)
  - `test_second_down_is_game_over`: `death_save_used = true`, hp 1, lose a wave → phase `OVER` → `new_run()` → round 1, wave 0, hp 10
  - `test_invalid_actions_ignored`: throw with nothing selected → nothing changes; select 6 dice → Throw does nothing
- [ ] **Step 2:** Run tests. Expected: smoke tests fail.
- [ ] **Step 3:** Rewrite `scripts/main.gd`; delete the old code listed under Files.
- [ ] **Step 4:** `--import`, run the full suite (expected all pass, pristine), then `$GODOT --path . --quit-after 120` boot check with no ERROR lines.
- [ ] **Step 5:** Commit `feat: wave-based play screen, remove multi-check turn`.

---

## Deferred to next iteration (from reviews)

- **Design decision pending:** with a 10-die bag and 5 dice per throw, two throws empty the hand, so the 3-throw limit and "save dice for later" rarely matter (simulation: most losses from round 2 on are the hand running out). Options: smaller `MAX_THROW` (3–4), bigger bag, or smaller hand.
- Rerolling more dice than the draw pile holds can draw a just-rerolled die back; refuse when `indices.size() > draw_pile.size()`.
- Shop must add new `Die` instances (`Wave` removes thrown dice by object identity).
- Give each wave a named check as its title (e.g. "Break the seal — DC 20"), requested by the user.
- Test gaps: failed-death-save smoke test, OVER screen content, boss → save → ROUND_END, round-score accumulation, reroll invalid-input cases.
