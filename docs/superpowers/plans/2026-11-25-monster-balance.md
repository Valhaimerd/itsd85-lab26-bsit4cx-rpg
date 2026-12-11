# Ancient Forest Monster Balance Implementation Plan

> **For implementation:** Use the Superpowers executing-plans workflow after review. The steps track work for the complete balance pass.

**Goal.** Apply the new HP, base movement speeds, and attack damage for the ten regular monsters and Leshen. Match the chosen Mushroom Folk poison rules and Leshen's Phase 2 cooldowns.

**Approach.** Use the existing Godot controllers shared by Stage 1 and the combat arenas. Keep the balance values with their current owners. Use the existing spawn, pathing, attack, and status lifecycles when verifying changes.

**Baseline.** Godot 4.7.2 and GDScript. See the [audited monster stats](C:/Users/Valhaimerd/.codex/visualizations/2026/11/24/01a20e10-0ff2-7a71-aa6b-7b78f1e071fc/monster-raw-stats.md). The balance values and behaviors were approved and implemented on 25 November 2026.

## Requested balance

Speeds are Godot scene units per second. Damage is raw HP before player defenses. The movement values apply to ordinary locomotion and to traversal already derived from base movement. Skill-specific movement uses its existing rules, including Boar's charge, Wisp's float and projectile speeds. Leshen's charge uses the existing **1.65×** multiplier on the new base.

| Monster | Base HP | Base movement | Main attack | Raw damage |
| --- | ---: | ---: | --- | ---: |
| Wolf | 35 | 120 | Bite | 8 |
| Boar | 60 | 90 | Tusk Charge | 10 |
| Treant | 50 | 110 | Branch Sweep | 10 |
| Giant Spider | 30 | 80 | Web Shot | 6 |
| Wisp | 25 | 95 | Spark | 8 |
| Mushroom Folk | 25 | 150 | Spore Burst | 9 |
| Golem | 90 | 80 | Ground Slam | 22 |
| Troll | 70 | 85 | Club Sweep | 18 |
| Moss Monster | 75 | 85 | Vine Whip | 14 |
| Goblin | 25 | 160 | Stick Swing | 6 |
| Leshen | 800 | 250 | Claw, Thorn Throw, Root Eruption | 14 / 10 / 20 |

## Approved decisions

1. **Leshen's phase threshold and fight length.** Keep the Phase 2 threshold at **50% HP**, which is **400 HP** with the new max. The former **50 HP** literal would delay Phase 2 until the last **6.25%** of the fight. At 800 HP, the boss takes **67** unbuffed 12-damage hits or **100** unbuffed 8-damage hits. The four scheduled regular species drop from **4,250 to 3,305** total HP across Stage 1, while the final wave rises from **500 to 1,100 HP** including Leshen. Keep the requested 800 HP for the first solo playtest and check whether the final wave has the intended length.
2. **Leshen's Phase 2 cadence.** Give claw and thorn separate timers. Preserve **2 s** between repeats of the same skill. Claw completion also sets a **2 s** minimum on the thorn timer. Thorn completion sets a **1 s** minimum on the claw timer. Start these timers at action completion. Respect any longer existing timer and honor claw's timer during charge so the requested close-range delay applies there too. The charge can still deliver a claw when the timer is ready. Applying only the cross-skill delays would let Leshen repeat a single move as soon as its normal recovery allows.
3. **Mushroom poison.** Interpret “same from the Rogue” as **1 HP per second for 3 s per application**, with separate tick schedules and independent expiry. A single burst deals **12 total** if all poison ticks land, compared with today's **14**. Two Mushroom Folk can overlap their poison. This replaces the former single refreshing timer.
4. **Slower traversal.** Boar (**115.5 → 90**) and Giant Spider (**115.5 → 80**) are scheduled in Stage 1. Lower base movement also shortens jumps that derive horizontal speed from it. Test pit and platform access using their requested speeds. If a required route fails, first check route selection and spawn eligibility for that species.

## Implementation tasks

### 1. Regular HP, movement and damage

**Files.** The ten `scripts/monster_*_ai.gd` controllers listed in the stats audit, plus `scripts/monster_spider_web.gd` and their combat tests.

- [x] Extend `tests/monster_qa_health_sounds.gd` to assert all ten spawn HP and movement values through the shared monster manager or arena selection. Use relative HP for nonlethal and kill checks, and keep exact expected values for the stat assertions. Check that switching and respawning restore base HP. Run before editing and confirm the current values fail the new assertions.
- [x] Apply the 10 regular HP, movement and damage rows in their owning controllers. Initialize each species after its parent setup where it overrides a value. Give Boar its own movement value and replace the direct inherited `SPEED` reads in chase and jump code. Set Spider Web's default damage to **6** and set Wisp Spark's explicit override to **8**. Apply Mushroom's poison in Task 2.
- [x] Update the existing hit assertions across the ten species. Exercise hits, misses, one-hit-per-target behavior, and status delivery through the real attack paths. Check Boar retains **320** free charge travel. Run `stage1_wolf_pit_route.gd`, `boar_pit_pursuit.gd`, `boar_climb.gd`, `spider_last_seen_climb.gd`, and the Stage 1 encounter paths.

### 2. Mushroom Folk poison

**Files.** `scripts/monster_mushroom_ai.gd`, `scripts/monster_qa_player_poison.gd`, `tests/mushroom_combat.gd`, and `tests/mushroom_status_reset.gd`.

- [x] Replace the old refresh assertion with a staggered application test. Apply stack A at **0 s** and stack B at **0.5 s**. A ticks at **1, 2, 3 s** and B ticks at **1.5, 2.5, 3.5 s**. Assert **6 HP** total from both and **9 HP** direct burst damage in the combat test. Check expiry, downed/ghost cleanup, and map reset.
- [x] Keep the player poison component and its existing damage and visual entry points. Track a remaining duration and next tick per application, following the enemy poison cadence. Keep one skull emission stream while any stack is active. Clear every stack when the player leaves the living state or the fixture resets. Apply poison after Spore Burst's existing hit checks.
- [x] Run both Mushroom tests and the existing Rogue poison regression so player-facing and monster-facing poison are verified.

### 3. Leshen stats and Phase 2

**Files.** `scripts/leshen_controlled.gd`, `scripts/leshen_boss_ai.gd`, `scripts/leshen_control_arena.gd`, `scripts/ui/warrior_encounter_qa.gd`, and the Leshen and Stage 1 tests. Thorn already deals 10 in `scripts/leshen_arena_projectile.gd`.

- [x] Extend `tests/leshen_ai_attack_priority.gd` to check Phase 1 above **400 HP**, Phase 2 at **400 HP** when the current action allows it, and the two cooldown directions after attack completion. With root and charge triggers held off, verify at point-blank range that claw cannot begin within **1 s** after a throw finishes. Verify the same gate when charge becomes active. Verify repeated claw, repeated throw and longer existing timers follow the proposed cadence.
- [x] Set Leshen's max HP to **800**, movement to **250**, claw damage to **14**, and both autonomous and manual root damage to **20**. Use half of `MAX_HEALTH` for the phase trigger and the arena's half-health shortcut. Bind both live and tracked Leshen health displays to the same max so they start at **800 / 800**.
- [x] Remove the Phase 2 shared timer. Use the existing `claw_cd` and `thorn_cd` variables for both phases, using Phase 1's existing assignments and the proposed Phase 2 assignments. Preserve the normal recovery and the ability to claw during charge when its cooldown has elapsed. Keep root and charge priority.
- [x] Update health and damage fixtures in `leshen_control_arena.gd`, `leshen_damage_alert.gd`, `stage1_leshen_knockback_immunity.gd`, and references to `shared_cd` in the boss test suite. Verify phase behavior, projectile damage, damage bounds, solo HUD, both wave-15 defeat orders, and quit-stage cleanup.

### 4. Verification and balance record

- [x] Run the relevant Godot headless tests from the project root. Example command: `godot --headless --path . --max-fps 60 --script res://tests/stage1_encounter_flow.gd`. Also run with `-- adds-first`, `-- failure`, and `-- quit-stage`. Check success markers and diagnostics for each run.
- [x] Play or simulate a normal final wave with the new max HP and a melee and ranged loadout. Record fight length, ability cadence near the boss, and reachable Stage 1 spawn routes. Keep timing observations separate from automated assertions.
- [x] Update the raw stats file and relevant integration notes with applied values and actual verification results after implementation.


## Verification results

Godot 4.7.2 headless checks passed for spawn and respawn HP, base speeds, damage and status delivery for all ten species. Boar traveled 320 scene units during its unobstructed charge. Both Mushroom tests and the separate monster-facing Rogue poison test passed. Leshen's control and AI tests covered 800 HP and 250 movement, the 400 HP boundary during an action, manual and autonomous root damage, thorn, claw, repeat and cross-skill cooldowns, charge gating, and existing longer timers. The arena also verifies damage bounds and facing mirroring with an embedded arrow visual present. The solo boss bar, QA tracking bar and Map Details combat values passed their checks.

The opening, both Wave 15 defeat orders, failure and Quit Stage passed. Wolf exited the Stage 1 left pit and wide hollow. Boar climbed a 128-unit platform and dropped into the arena pit without reversing. Giant Spider climbed to its last-seen platform with the player untargetable elsewhere. Treant reached the solid ledge at the same 128-unit elevation. The arena tests use current terrain coordinates. Several otherwise passing headless tests reported shutdown resource warnings. The [navigation integration record](../../monster-reusable-navigation.md) covers the generated route profiles and spawn checks.

### Input-driven final-wave samples

Each scripted player entered Wave 15 near the summit with normal HP and used its actual basic attack, movement and aim inputs. Both runs spawned all eight adds. The scripts used a fixed seed and prioritized Leshen. Times are simulated seconds after the entrance ends.

| Loadout | Outcome | Boss cadence near the player |
| --- | --- | --- |
| Warrior | Phase 2 at 18.33 s. Leshen defeated at 35.65 s. Player down at 81.85 s with seven adds remaining. | Phase 1 claws began about 4 s apart. Phase 2 root began at 19.48 s, claws at 24.05 and 27.05 s, thorn at 30.05 s and claw at 32.03 s. |
| Archer | Player down at 19.08 s with eight adds remaining. Leshen had 736.6 HP. | Thorn began at 1.17 s. Close claws began at 2.75 s, then about every 4 s through 18.75 s. |

These samples reflect basic scripted inputs, including minimal evasion, and the chosen starting position. A live solo clear and human playtesting of fight length remain open.
