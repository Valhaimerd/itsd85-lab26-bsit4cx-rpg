# Character Rebalance Implementation Plan

**Goal** · Apply the 26 November character balance adjustments to solo and LAN combat, character selection, and the relevant HUD displays.

**Architecture** · Keep shared base stats in `character_base_stats.gd`. Use the existing class controllers for skill timing and hit delivery, the shared knockback helper for displacement, and host-owned player state for LAN buffs.

**Execution workflow** · Use Superpowers executing-plans. Run the focused regression for each task before proceeding to the combined checks.

**Tech stack** · Godot 4.7.2 and GDScript.

## Implemented decisions

- **Staff basics** deal 6 damage and push 12 native pixels. The 27 November follow-up extends the original Priest and Fire Mage adjustment to Frost and Arcane Mage.
- **Archer's 14-pixel push** applies to basic and Power Shot arrows. Barrage and Rain retain their existing push. Power Shot's five-stack cap refers to the marks on each target. The five prepared shots and the 5% damage bonus per existing mark stay in effect.
- **Rhythm** cuts full-charge and skill preparation time by 10%, 20%, or 30%. Preserve the existing basic bow-draw speed bonus. Speed up Barrage and Rain's draw and release animations and their final animation recovery. Keep their launch intervals and projectile timing at the existing rates.
- **Killing Spree and Berserker healing** each contribute 1 HP on the same eligible hit event, with one shared 0.1 s heal gate. Keep Killing Spree's damage stacks on their existing 0.5 s gate. A swing or Whirlwind tick that hits several enemies heals once.
- **Divine Oath** replaces the old +25% self basic bonus with +10% direct basic and skill damage for the chosen recipient, including self-casts. Keep the existing 8 s duration and 20% incoming-damage reduction. Apply the outgoing bonus once even if two Oaths overlap. Fixed poison and burn ticks, healing, and shields stay at their existing values.

## Task 1 · Shared stats and class-specific basics

**Files** · `scripts/character_base_stats.gd`, `scripts/priest_skill_qa.gd`, `scripts/fire_mage_skill_qa.gd`, `scripts/frost_mage_skill_qa.gd`, the existing character selection stat consumer, and the Stage 1 combat tests.

- [x] Update the expected starting and max HP in `tests/stage1_character_balance.gd` to `[120, 90, 100, 130, 100, 100, 100, 100]` in selection order. Update Rogue's Mutilate fixture to begin below the new cap so the test still proves the full 8 HP killing heal, and check a separate capped heal.
- [x] Set Warrior's basic axe damage to 14 and Paladin's mace damage to 8. Use 6 damage and 12 native pixels of push for all four staff classes, including Arcane's inherited staff hit.
- [x] Set Icicle to 13 damage and Fireball to 14 through the existing shared constants. Retain their status effects and hit areas. Archer's charge display and Paladin's Purge Heal display follow the shared values set in Tasks 3 and 4.
- [x] Exercise hits on a damageable target through the real combat methods. Assert all four staff classes push 24 scene units on open ground. Verify walls and Leshen's immunity still constrain displacement. Assert selection and Stage 1 agree on health and damage.

## Task 2 · Warrior skills and hit healing

**Files** · `scripts/warrior_skill_qa.gd`, `tests/stage1_character_balance.gd`, and Warrior status text in `scripts/ui/warrior_skill_hud.gd`.

- [x] Set Whirlwind to **5 damage per tick** at the existing 0.35 s interval. Set Throw Weapon to **8–16** across the existing charge range. Keep its 300–600 unit travel range and release timing.
- [x] Set the full Berserker wind-up to **1.5 s** at normal action speed. Keep the existing start and loop clips aligned with the cast-progress bar and interruption rules. The 10 s buff and its existing cooldown still begin at their normal lifecycle points.
- [x] In `_hit_enemy()`, evaluate every eligible target and aggregate accepted hits before applying heal or stack effects. Have `_hit_one_enemy()` report acceptance and use the same starting damage multiplier for all targets in one swing or tick. A successful axe swing, Whirlwind tick, or Throw Weapon impact can trigger the heal. Use the existing real-time timer path with a 0.1 s healing interval and preserve the separate 0.5 s stack interval. Clamp the heal to max HP.
- [x] Test a miss, rejected hit, two enemies hit by one attack, accepted attacks inside and outside the 0.1 s window, and the max HP cap. Check +1 HP without Berserker and +2 HP while it is active, including at stack cap. Check normal-speed completion at 1.5 s, cancellation before completion, and damage at both throw charge endpoints.

## Task 3 · Archer damage, ammunition, and Rhythm

**Files** · `scripts/character_base_stats.gd`, `scripts/archer_skill_qa.gd`, `scripts/ui/warrior_skill_hud.gd`, and existing Archer combat and HUD tests. The Archer HUD already reads `AMMO_RECHARGE_SECONDS`.

- [x] Set basic and Power Shot charge damage to **9–18** and push to **14 native pixels**. Keep separate base damage by arrow kind so Barrage hits for **12** and Rain still hits for **10** before marks. Selection shows 18 for a fully charged arrow. Keep projectile direction, speed and terrain behavior.
- [x] Change ammunition recharge to **one arrow per 4 s**, up to 16. Increase the mark limit to **five** for both first application and refresh. Marked targets can take up to 25% more bow damage, and the triggering hit uses the mark count already present. Set Barrage's cooldown to **8 s** through the existing commit/recovery path.
- [x] Use Rhythm's existing three-stack count in the basic hold and both skill preparations. Advance normalized charge progress using the current stack count so gaining or losing a stack mid-action changes the rate without jumping progress. At zero and three stacks, Barrage preparation takes 0.60 and 0.42 s, and Rain takes 0.80 and 0.56 s at normal action speed. Apply the same duration scale to skill draw/release playback and final recovery. Keep the existing 0.25 s Barrage and 0.35 s Rain launch intervals at normal action speed, and the existing Rain ground-job timing. Use the same progress and remaining-time calculations for release, cancellation, buffering, and the HUD. Compose the skill timing with Battle Banner's existing action-speed handling once.
- [x] Extend `archer_requested_adjustments.gd`, `archer_bow_origin_recharge.gd`, and the Stage 1 balance test. Verify 9 and 18 damage with actual zero- and full-charge projectiles, 28 scene units of push, three 12-damage Barrage arrows, Rain's existing base damage, five-stack marks and refresh, and the 4 s ammo HUD countdown. Update the older Archer fixture that still expects three prepared Power Shot arrows to the live count of five.
- [x] Verify zero through three Rhythm stacks for basic charge, both skill preparations, animation playback, and final recovery. Include a stack that expires mid-cast, an early release, and a dash interruption. Rerun the existing volley audio and lower-platform Rain tests.

## Task 4 · Paladin casts, Divine Oath, and Arcane Blast cooldown

**Files** · `scripts/paladin_skill_qa.gd`, `scripts/character_base_stats.gd`, `scripts/character_action_qa.gd`, `scripts/fire_mage_skill_qa.gd`, `scripts/warrior_skill_qa.gd`, `scripts/multiplayer/lan_match.gd`, `scripts/ui/warrior_skill_hud.gd`, `scripts/arcane_mage_skill_qa.gd`, and the corresponding tests.

- [x] Shorten Purge Heal and Divine Oath's mace raise from **0.8 to 0.64 s**, synchronized with the cast animation and progress bar. Use a distinct baseline for the existing recovery speed and impact timing so shortening the raise does not shorten recovery or the hammer's drop. Preserve target validation and Guard/dash interruption.
- [x] Set Purge Heal to **10 damage** and **5 HP** self-heal on an accepted hit. The 1 s stun remains. Set the Oath hammer's base damage to **14** and retain its impact timing, targeting area and stun.
- [x] Apply the **1.10** outgoing multiplier at hit resolution using the existing self-Oath timer and the selected LAN recipient's timer. Reuse the shared combat-hit path where possible. Route Fire Mage's direct hits through it and cover Warrior's direct branches while preserving the fixture's slow argument. Remove the hard-coded boosted Paladin mace value so an 8-damage mace hit deals 8.8 while Oath is active. Use the existing host-owned duration and include the selected recipient's remaining time in the owner HUD state. Keep self and ally applications from doubling the outgoing multiplier.
- [x] Test self-cast and a LAN ally cast. Check valid and invalid targets, canceled casts, no bonus before impact or after expiry, +10% on a basic and a skill, no bonus for a bystander, and no double bonus on overlapping Oaths. Check the recipient still gets the existing defense, and Purge heals exactly 5 HP before the health cap.
- [x] Change Arcane Blast's cooldown to **2 s** at the existing recovery boundary. Extend the Stage 1 check to confirm the cooldown is zero during recovery and 2 s when recovery completes.

## Task 5 · Update the character selection preview

**Files** · `scripts/ui/character_selection_preview.gd`, `scripts/character_base_stats.gd`, `tests/character_selection_responsive_test.gd`, and `tests/lan_selection_flow_test.gd`.

- [x] Keep the four existing attribute cards wired to the shared base stats used by combat. Verify every class against the following selection values.

| Class | HP | Movement Speed | Magic Damage | Physical Damage |
| --- | ---: | ---: | ---: | ---: |
| Warrior | 120 | 180 | 0 | 14 |
| Rogue | 90 | 180 | 0 | 6 |
| Archer | 100 | 180 | 0 | 18 |
| Paladin | 130 | 180 | 10 | 8 |
| Priest | 100 | 180 | 10 | 6 |
| Fire Mage | 100 | 180 | 14 | 6 |
| Frost Mage | 100 | 180 | 13 | 6 |
| Arcane Mage | 100 | 180 | 14 | 6 |

- [x] Explain Archer's **9–18** basic damage range and full-charge value in the physical damage card's tooltip and accessibility text. Keep the visible value at **18** to match the existing card format.
- [x] Refresh the inspected skill descriptions. Cover Warrior's Whirlwind, Throw Weapon, Berserker and Killing Spree. Cover Archer's ammo timing, Power Shot, Barrage, Rain of Arrows and Rhythm. Show Purge Heal's damage and healing, Divine Oath's recipient bonus, and the Fireball, Icicle and Arcane Blast changes. Use shared values for numbers already available in `character_base_stats.gd` and keep descriptions short enough for the existing panel.
- [x] Extend `character_selection_responsive_test.gd` to assert all 32 displayed values, Archer's charge explanation, and the name and updated description when an affected skill is inspected. Check text fit at the smallest existing preview size and switch classes to catch stale stats or skill details. Exercise the common preview through the solo and LAN selection flows.

## Task 6 · Integration and regression checks

- [x] Update the relevant player-facing skill descriptions and the current balance documentation to match verified results. Preserve earlier approved balance documents as history.
- [x] Run the targeted Godot checks from the project root. Confirm each process exits successfully and reaches its pass marker or reports zero failed checks.

```powershell
$godot = 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
$checks = @(
    'character_selection_available_ui_test',
    'character_selection_responsive_test',
    'lan_selection_flow_test',
    'stage1_character_balance',
    'stage1_class_combat_test',
    'game_terrain_class_knockback',
    'game_terrain_caster_knockback',
    'stage1_leshen_knockback_immunity',
    'archer_requested_adjustments',
    'archer_bow_origin_recharge',
    'archer_volley_release_audio',
    'archer_rain_lower_platform',
    'paladin_phase2_behavior',
    'paladin_attack_swipe_and_cast',
    'paladin_oath_grounding',
    'lan_match_authority_test'
)
foreach ($check in $checks) {
    & $godot --headless --path . --quit-after 3600 --script "res://tests/$check.gd"
    if ($LASTEXITCODE -ne 0) { throw "Godot check failed: $check" }
}
```

- [x] Smoke-test the normal character-selection-to-Ancient-Forest flow in solo and a LAN host/guest match. Check visible HP caps, the Archer charge and ammo UI, Oath on the selected guest, and host-owned damage. Check touch or controller input if available and report any runtime coverage limits.

## Implementation verification

Godot 4.7.2 passed a clean import, the Smoke, Gameplay, and LAN suites, and Windows OpenGL compatibility rendering of character selection. The focused checks covered the new HP and damage values, knockback and Leshen immunity, Warrior hit healing and cast timing, Archer ammunition and Rhythm timing, Paladin cast timing, and Divine Oath on a selected LAN recipient. Windows and headless selection checks exercised all eight stat cards and the revised skill text at the supported preview sizes.

The stronger Archer hit moves the Treant about 28 scene units on the ramp. The slope fixture now measures pursuit after the push ends, with the target still outside attack range. Two editor-resaved copies of retired scenes were archived outside the import tree.

Physical Android input and Wi-Fi or hotspot play remain unverified for this balance pass.
