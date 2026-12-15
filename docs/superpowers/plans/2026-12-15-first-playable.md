# First Playable Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One playable loop in Godot: draw dice, assign them to checks, roll, pass/fail, lose HP, sudden death, next encounter.

**Architecture:** Game rules live in plain `RefCounted` GDScript classes with no scene dependencies (`Die`, `Rules`, `RunState`, `Encounter`), tested headless by a tiny custom test runner. One UI scene (`main.tscn`) wires them together. Randomness always comes from an injected `RandomNumberGenerator` so tests can seed it.

**Tech Stack:** Godot 4.8, GDScript. No addons.

**Spec:** `docs/superpowers/specs/2026-12-15-crashor20-design.md` (build order steps 1–3 only)

## Global Constraints

- Godot binary: `/Applications/Godot.app/Contents/MacOS/Godot` (referred to as `$GODOT` below).
- Test command: `$GODOT --headless --path . -s tests/run_tests.gd` — exit code 0 = all pass.
- A die is a list of faces (`Array[int]`); never assume faces are `1..n`.
- Crit = rolled value equals the die's current highest face → that die counts double.
- Fumble = rolled value is 1 → the check auto-fails.
- Sudden death: at 0 HP, 3 rolls of a chosen die; any roll equal to its highest face → revive at 1 HP. Once per run.
- Out of scope this iteration: shop, stats (modifier is always 0 but the parameter exists), map, relics, art.

Numbers chosen by the builder (spec leaves them open): max HP 10, failed check costs 2 HP, hand size 5, 2–3 checks per encounter, DC 6–16. Starting bag: d4, d6, d6, d8, d10, d12, d20, d20.

## Review Focus

1. Edited die whose highest face appears more than once (`[1,20,20]`) — every 20 is a crit.
2. Die with no `1` face (`[2,3,20]`) — can never fumble.
3. Check with no dice assigned — fails, total 0, no crash.
4. Bag smaller than hand size — draw the whole bag, no crash.
5. Second time HP hits 0 — no death save offered, run is over.

---

### Task 1: Project, test runner, Die

**Files:**
- Create: `project.godot`, `.gitignore`
- Create: `scripts/die.gd`
- Create: `tests/t.gd`, `tests/run_tests.gd`, `tests/test_die.gd`

**Interfaces:**
- Produces: `class_name Die extends RefCounted`
  - `var faces: Array[int]`
  - `static func standard(sides: int) -> Die` — faces `1..sides`
  - `func roll(rng: RandomNumberGenerator) -> int` — uniform pick from `faces`
  - `func max_face() -> int`
  - `func is_crit(value: int) -> bool` — `value == max_face()`
  - `func is_fumble(value: int) -> bool` — `value == 1`
  - `func label() -> String` — `"d%d" % faces.size()`
- Produces: test convention — every `tests/test_*.gd` extends `RefCounted`; each `test_*` method calls `T.eq(actual, expected, msg)` / `T.ok(cond, msg)`, static helpers in `tests/t.gd` (`class_name T`, static failure counter). `run_tests.gd` loads each file, calls each `test_` method, prints failures, `quit(1)` if any failed.

- [ ] **Step 1:** Create `project.godot` (config_version=5, name "CrashOr20", main scene `res://scenes/main.tscn` — scene is added in Task 5) and `.gitignore` containing `.godot/`.
- [ ] **Step 2:** Write `tests/t.gd` (helpers + failure counter) and `tests/run_tests.gd` (`extends SceneTree`, `_init()` scans `res://tests/` for `test_*.gd`).
- [ ] **Step 3: Write failing tests** in `tests/test_die.gd`:
  - `test_standard_d6_faces`: `Die.standard(6).faces == [1,2,3,4,5,6]`, `label() == "d6"`
  - `test_roll_only_returns_faces`: die `[2,3,20]`, 200 rolls with `rng.seed = 1`, every result in faces
  - `test_crit_uses_highest_face`: die `[1,20,20]` → `is_crit(20)`, not `is_crit(1)`; `Die.standard(4).is_crit(4)`
  - `test_no_one_face_never_fumbles`: die `[2,3,20]`, 200 rolls, none `is_fumble`
- [ ] **Step 4:** Run `$GODOT --headless --path . -s tests/run_tests.gd`. Expected: errors / exit 1 (Die missing).
- [ ] **Step 5:** Implement `scripts/die.gd` per Interfaces.
- [ ] **Step 6:** Run tests. Expected: all pass, exit 0.
- [ ] **Step 7:** Commit `feat: godot project, test runner, Die`.

### Task 2: Check resolution rules

**Files:**
- Create: `scripts/rules.gd`, `tests/test_rules.gd`

**Interfaces:**
- Consumes: `Die`
- Produces: `class_name Rules extends RefCounted`
  - `static func resolve(dice: Array[Die], rolls: Array[int], dc: int, modifier: int = 0) -> Dictionary`
  - Returns `{ "total": int, "passed": bool, "fumbled": bool, "crits": int }`
  - total = Σ (roll × 2 if crit else roll) + modifier. passed = `total >= dc and not fumbled and dice.size() > 0`.

- [ ] **Step 1: Write failing tests:**
  - `test_sum_meets_dc`: d6+d6 rolls `[3,4]`, dc 7 → total 7, passed
  - `test_crit_doubles_that_die`: d6+d4 rolls `[6,2]` → total 14, crits 1
  - `test_fumble_auto_fails`: d20+d20 rolls `[20,1]`, dc 5 → fumbled, not passed (total still 41)
  - `test_no_dice_fails`: `resolve([], [], 1)` → total 0, not passed
  - `test_modifier_added`: d6 roll `[3]`, modifier 2 → total 5
- [ ] **Step 2:** Run tests. Expected: FAIL (Rules missing).
- [ ] **Step 3:** Implement `Rules.resolve`.
- [ ] **Step 4:** Run tests. Expected: all pass.
- [ ] **Step 5:** Commit `feat: check resolution with crits and fumbles`.

### Task 3: RunState — HP and sudden death

**Files:**
- Create: `scripts/run_state.gd`, `tests/test_run_state.gd`

**Interfaces:**
- Consumes: `Die`
- Produces: `class_name RunState extends RefCounted`
  - `const MAX_HP := 10`, `const FAIL_DAMAGE := 2`
  - `var hp: int = MAX_HP`, `var bag: Array[Die]`, `var death_save_used := false`, `var encounters_cleared := 0`
  - `static func new_run() -> RunState` — starting bag d4, d6, d6, d8, d10, d12, d20, d20
  - `func take_damage(n: int) -> void` — clamps at 0
  - `func is_down() -> bool` — `hp == 0`
  - `func can_death_save() -> bool` — `is_down() and not death_save_used`
  - `func death_save(die: Die, rng: RandomNumberGenerator) -> Array[int]` — sets `death_save_used = true`, rolls 3 times, sets `hp = 1` if any roll is a crit; returns the 3 rolls
  - `func is_dead() -> bool` — `is_down() and death_save_used`

- [ ] **Step 1: Write failing tests:**
  - `test_damage_clamps_at_zero`: take 15 → hp 0, `is_down()`
  - `test_death_save_success_revives`: die `[5,5,5]` (always crit) → hp 1, `death_save_used`, not dead
  - `test_death_save_failure_kills`: die `[1,2]`; in the test, find the first seed in 0..100 whose three `randi_range(0,1)` draws are all 0, call `death_save` with that seed → returns `[1,1,1]`, hp 0, `is_dead()`.
  - `test_death_save_once_per_run`: after a successful save, `take_damage(5)` → `can_death_save()` false, `is_dead()` true
- [ ] **Step 2:** Run tests. Expected: FAIL.
- [ ] **Step 3:** Implement `RunState`. `Die.roll` must use `rng.randi_range(0, faces.size()-1)` so the failure test's seed search matches.
- [ ] **Step 4:** Run tests. Expected: all pass.
- [ ] **Step 5:** Commit `feat: run state with HP and once-per-run death save`.

### Task 4: Encounter generation and hand draw

**Files:**
- Create: `scripts/encounter.gd`, `tests/test_encounter.gd`

**Interfaces:**
- Consumes: `Die`, `RunState`
- Produces: `class_name Encounter extends RefCounted`
  - `const HAND_SIZE := 5`
  - `var checks: Array[Dictionary]` — each `{ "name": String, "stat": String, "dc": int }`
  - `var hand: Array[Die]`
  - `static func generate(run: RunState, rng: RandomNumberGenerator) -> Encounter` — 2–3 checks picked from a small const list of names (e.g. "Pick the lock"/DEX, "Force the door"/STR, "Spot the trap"/WIS, "Recall the rune"/INT, "Bluff the guard"/CHA, "Endure the poison"/CON), DC `randi_range(6, 16)`; hand = up to `HAND_SIZE` distinct dice drawn from a shuffled copy of `run.bag`

- [ ] **Step 1: Write failing tests:**
  - `test_check_count_and_dc_range`: 50 seeds → 2 ≤ checks ≤ 3, every dc in 6..16
  - `test_hand_size`: new run → hand size 5, every die is in `run.bag`, no die twice
  - `test_small_bag_draws_all`: bag of 2 dice → hand size 2
- [ ] **Step 2:** Run tests. Expected: FAIL.
- [ ] **Step 3:** Implement `Encounter.generate`.
- [ ] **Step 4:** Run tests. Expected: all pass.
- [ ] **Step 5:** Commit `feat: encounter generation and hand draw`.

### Task 5: Playable main scene

**Files:**
- Create: `scenes/main.tscn`, `scripts/main.gd`

**Interfaces:**
- Consumes: everything above.

Behavior (UI is plain Control nodes, no art):
- Top bar: `HP x/10`, encounters cleared.
- Checks row: one panel per check showing name, stat, DC, and the dice assigned to it.
- Hand row: one Button per die (`label()`). Click a die to select it, click a check panel to assign it; click an assigned die to send it back to the hand.
- **Roll** button: rolls every assigned die (one shared `RandomNumberGenerator`, randomized), shows each roll (mark crits and fumbles), resolves each check with `Rules.resolve`, applies `FAIL_DAMAGE` per failed check, then shows **Next** (new `Encounter`) or the sudden-death panel.
- Sudden-death panel (when `can_death_save()`): pick any die from the bag, roll 3×, show results, revive or game over.
- Game-over panel: encounters cleared + **New run** button.

- [ ] **Step 1:** Build `main.tscn` + `main.gd`.
- [ ] **Step 2:** Run `$GODOT --headless --path . --quit-after 60`. Expected: no `SCRIPT ERROR` / `ERROR` lines in output.
- [ ] **Step 3:** Play it via the Godot MCP (`run_project`, `get_debug_output`) or the editor: clear one encounter, fail a check on purpose, reach 0 HP, use the death save, reach game over, start a new run. No errors in debug output.
- [ ] **Step 4:** Run the test suite again. Expected: all pass.
- [ ] **Step 5:** Commit `feat: playable encounter loop` and push: `git push -u origin main`.

---

## Deferred to next iteration (from reviews)

- **Before relics:** move roll orchestration (`roll_all`: roll → resolve → damage → phase) and dice assignment out of `scripts/main.gd` into the rules layer (e.g. `Encounter.roll` / `Encounter.resolve`), so relics can hook between roll and resolve.
- **Shop:** `Die.label()` misleads after face edits (a d6 with a 20 still says "d6"); "remove face" must never leave a die with 0 faces (`roll`/`max_face` crash); decide crit-vs-fumble when the highest face is 1.
- Test gaps: below-DC-without-fumble in Rules, same-seed determinism for Encounter, empty bag, negative `take_damage`.
