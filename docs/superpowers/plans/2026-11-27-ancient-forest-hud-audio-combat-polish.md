# Ancient Forest HUD, audio, and combat polish

Use the executing-plans workflow after approval. The work can be implemented and verified in six steps. Keep the existing Stage 1 encounter, HUD, skill detail data, audio players, and displacement helpers as the owners.

## 1. Give pursuit text room in both encounter panels

**Owner** · [warrior_encounter_qa.gd](../../../scripts/ui/warrior_encounter_qa.gd)

The wave label uses 14 px and sits just above the bar. The boss panel uses a 10 px HP value and places its pursuit line at y104, near the lower decoration. The coordinates below are starting points in the panel's existing 500-unit layout. Validate the rendered glyphs and art before locking the offsets.

| Panel | Proposed layout |
| --- | --- |
| Regular wave | Put the wave timer beside the title, for example “WAVE 1 / 8 • 04:00”. Keep this row above the pursuit line. Set pursuit text to 18 px, with a reserved row around y73–96. Lower the bezel and fill together by about 10–12 units. Keep the enemy count centered inside the bar and aim for a visible gap of 4–6 units above the bezel. |
| Leshen | Raise the name, bezel, and enemy count. Start with title y24, bezel y48, bar interior y53 with 20–22 units of height, count y76 at 17–18 px, and pursuit y100 at 18 px. Center HP digits at 16 px to start. Increase them to the largest size that leaves about 1–2 units of clearance at the inner bar edges, including the outline. Match the bezel height to the larger fill. Use singular count text when one enemy remains. Put the boss wave timer beside the enemy count, for example “10 enemies remaining • 16:00”. |

- [ ] Keep the layout state specific to Stage 1's encounter panel. Lay out the bezel, fill, labels, and portrait together so the new heights persist after cinematic return and when switching between wave and boss panels.
- [ ] Check [stage1_wave_enemy_bar.gd](../../../tests/stage1_wave_enemy_bar.gd) and [lan_boss_panel_test.gd](../../../tests/lan_boss_panel_test.gd). Capture regular and boss countdown and pursuit at 960 × 540 and a wide desktop size. Compare text clearance, double-digit enemy counts, maximum HP digits, singular counts, HUD opacity, and safe-area fit in a narrow landscape view.

## 2. Adjust wave cues and playable footsteps

**Owners** · [stage1_cinematic.gd](../../../scripts/stage1_cinematic.gd) and [warrior_qa_audio.gd](../../../scripts/warrior_qa_audio.gd)

Treat “by 30%” as relative to the live gain. Wave Start goes from 1.20 to 1.56. Wave End goes from 1.00 to 1.30. Wave Growl and Wave Active play at their source gain (1.00) on SFX. The boost and limiter apply to Wave Start and Wave End. Preserve the one-second Start-to-Growl cue timing.

- [ ] Apply the gains with a cue-only limiter routed to SFX so the existing SFX volume and mute still control both cues. The decoded Start and End peak at about +2.26 and +1.85 dBFS with the proposed gains at unity bus volume. Use the Godot hard limiter at a −1 dBFS ceiling. Capture the overlapping opening cues together at maximum SFX to check their summed peak. Add the bus and effect once across retries. Preserve source recordings.
- [ ] Apply a 0.70 multiplier to the shared player cue named “footstep”. All eight playable classes use this player. Calculate the base footstep level once per volume update, including the non-spatial path and the camera distance/fade path. At zero distance the existing −6 dB footstep becomes about −9.10 dB. Keep jump, land, dash, skill, and monster cues on their existing levels.
- [ ] Extend [stage1_wave_audio_test.gd](../../../tests/stage1_wave_audio_test.gd) and [terrain_camera_distance_audio.gd](../../../tests/terrain_camera_distance_audio.gd). Check all eight registered footstep cues, an unrelated cue, spatial falloff, the SFX settings, and existing host/guest playback.

## 3. Let pursuit take effect when Leshen loses sight

**Owners** · [leshen_boss_ai.gd](../../../scripts/leshen_boss_ai.gd), [stage1_encounter.gd](../../../scripts/stage1_encounter.gd), and [monster_navigator.gd](../../../scripts/monster_navigator.gd)

The current encounter supplies Leshen with valid pursuit samples. His AI only consults them in its roam branch, below up to ten seconds of last-seen memory. In the real final-wave scene, a headless probe held him at an exhausted last-seen point with no sight of the player. Over 65 physics ticks he stood still despite a live sample at (960, 1280). Clearing memory made him request that sample and walk about 165 scene units in 40 ticks.

- [ ] Reproduce an expired wave with Leshen out of sight, stale memory, and an exhausted search. Cover a reachable sample at a different elevation. Bring this case into an existing Leshen or Stage 1 fixture following [leshen_roaming.gd](../../../tests/leshen_roaming.gd).
- [ ] Give a usable wave sample priority over last-seen searching when Leshen lacks a visible combat target and is free to move. Reuse the sampled-goal navigator and its safe approach, detour, and retry rules. When no sample can supply a usable goal, resume the normal search or roam. Keep attack tells, scream, charge, recovery, cinematic locks, and committed traversal ahead of pursuit. Keep ordinary visibility and attack range checks for combat.
- [ ] Verify the 30-second clock and frozen 10-second samples through pursuit, split-party route choice, P1 down or disconnect, and recovery on the summit lip. Verify continuous movement over successive route steps and the correct requested destination. Check that normal combat resumes on sight and that existing add pursuit still works in solo and on the LAN host.

## 4. Keep each stat on one line and apply knockback immunity

### Skill Details

**Owners** · [character_skill_details.gd](../../../scripts/ui/character_skill_details.gd) and [character_selection_preview.gd](../../../scripts/ui/character_selection_preview.gd)

- [ ] In both the compact card and the Details popup, keep each icon reading on one line. Shorten the visible caption and preserve any rules players need in the human-readable skill description or accessible tooltip. Replace the popup's fixed 132-unit value reservation with value-width sizing and right alignment. Keep three compact columns where the readings fit. Use two on narrow layouts only if measured width requires it. The description may wrap.
- [ ] For Penance, use short rows such as “Base shield per impact” with “+4”, “Shield cap per Priest” with “12”, and “Shield duration” with “3 s”. Use the appropriate recipient indicators throughout. Explain the four-grant limit and timer refresh on eligible impacts in the description or full tooltip.
- [ ] For Burst Blink, show “12” on the compact card and “Damage per blast” with “12” in Details. State in the description that the skill blasts both ends of the teleport. The live skill applies 12 per blast. Keep qualifiers that change other readings, such as per hit, per missile, and cooldown after recovery, in a compact form or in their Details captions.
- [ ] Extend [character_selection_responsive_test.gd](../../../tests/character_selection_responsive_test.gd) for actual line counts and text fit across the roster. Check narrow and wide presets, the longest timer/rate values, icon meaning, and readable touch access to the full rules.

### Knockback immunity

**Owners** · [forest_monster_catalog.gd](../../../scripts/forest_monster_catalog.gd), [monster_wolf_ai.gd](../../../scripts/monster_wolf_ai.gd), and [class_hit_knockback.gd](../../../scripts/class_hit_knockback.gd)

- [ ] Register Troll, Golem, and Moss Monster by stable species ID in the shared factory and expose the existing immunity predicate on regular actors. Leshen already implements that predicate. Keep Treant and the other regular monsters pushable.
- [ ] Apply immunity to forced enemy displacement. The shared push helpers, Holy Barrier, and Fire Wall already consult the predicate. Audit Fire Breath and other direct position writes for the same gate. Follow Leshen's existing Fire Wall overlap rule. Initial placement is invalid if it would overlap an immune enemy, while an existing wall may still deal eligible damage. Allow intended self-movement, attack lunges, route traversal, and damage and status effects to work under their usual rules.
- [ ] Extend [stage1_leshen_knockback_immunity.gd](../../../tests/stage1_leshen_knockback_immunity.gd) with all four immune enemies, a pushable control, stacked skill pushes, Fire Breath, Fire Wall, and Holy Barrier. Separate external movement from AI movement in the checks. Confirm host positions and damage agree with LAN guests.

## 5. Rebalance Purge Heal, Divine Oath, and Penance

**Owners** · [character_base_stats.gd](../../../scripts/character_base_stats.gd), [paladin_skill_qa.gd](../../../scripts/paladin_skill_qa.gd), [priest_skill_qa.gd](../../../scripts/priest_skill_qa.gd), and [character_skill_details.gd](../../../scripts/ui/character_skill_details.gd)

| Skill | Requested values |
| --- | --- |
| Purge Heal | **0.3 s cast**, **0.5 s stun**, **4 s cooldown** |
| Divine Oath | **0.4 s cast** |
| Penance | **5 damage per bolt impact**, **4 base shield per impact**, **12 shield cap per recipient per Priest** |

- [ ] Give Purge Heal and Divine Oath separate cast durations. Both currently read the shared 0.64 s constant. Use the chosen skill's timing for mace raise animation, charge progress, release, and cancellation. Keep Divine Oath's separate 0.35 s hammer fall. Purge Heal still deals 10 damage and restores 5 HP to the Paladin on a confirmed hit. Apply its cooldown through the existing recovery and cooldown flow.
- [ ] Update the shared Penance constants and use them in combat and both skill detail views. Every bolt impact deals 5 area damage once per affected enemy. Start with 4 shield per eligible ally or self and clamp to 12 per recipient per Priest. Retain the independent four-grant limit and the refreshing 3-second duration. At base strength, three grants reach 12. A fourth can replenish shield consumed earlier. After four grants, eligible impacts can still refresh the timer during the same shield window.
- [ ] Treat 4 as the base Penance grant. Healing Focus currently adds 10% per stack before applying the cap. One stack gives a 4.4-point grant, and the cap still limits any effect from that Priest to 12.
- [ ] Extend [paladin_phase2_skills.gd](../../../tests/paladin_phase2_skills.gd) and [priest_phase2_qa.gd](../../../tests/priest_phase2_qa.gd). Assert the two cast completion points, Purge Heal's stun and cooldown, the 5-damage splash, the 4/8/12 shield sequence, the fourth-grant refill after damage, the refresh-only behavior after the fourth grant, and expiration at 3 seconds.
- [ ] Update [character_selection_responsive_test.gd](../../../tests/character_selection_responsive_test.gd), [lan_match_authority_test.gd](../../../tests/lan_match_authority_test.gd), and the [LAN ally support fixture](../../../tests/fixtures/lan_ally_support.gd). Check the new single-line values and real host and guest shield readings. Verify that Divine Oath's faster cast still buffs the selected recipient and that Penance absorption consumes damage before HP.

## 6. Add the wave timer

**Owners** · [stage1_encounter.gd](../../../scripts/stage1_encounter.gd), [warrior_encounter_qa.gd](../../../scripts/ui/warrior_encounter_qa.gd), and [lan_match.gd](../../../scripts/multiplayer/lan_match.gd)

| Wave | Starts at | Placement |
| --- | --- | --- |
| Regular | **04:00** | Beside the wave count in the title row. |
| Final boss wave | **16:00** | Beside the remaining-enemies count, below Leshen's HP bar. |

- [ ] Initialize the timer to 240 seconds for each regular wave and 960 seconds for the final boss wave in every difficulty. Count only playable wave time. The regular timer starts when the wave becomes active. The final timer begins after the entrance cinematic and resumes after the death cinematic if adds remain. Freeze the timer during actual gameplay pauses and hide it during wave breaks and results.
- [ ] Keep the 30-second pursuit countdown and 10-second pursuit refresh independent. Show the wave timer and its adjoining count on one line, with a bullet separator and a consistent MM:SS format. At 00:00, lose the stage if the current wave still has to be cleared.
- [ ] Check the existing wave-clear condition before resolving expiry. If the wave is still active at 00:00, use the encounter's defeat path once and show “Time expired.” on the existing Stage Failed result. This also applies when Leshen is defeated and the final adds are still alive. The host publishes the same defeated result to all LAN players. Keep the existing Retry flow and initialize a fresh timer on replay.
- [ ] Replicate whole seconds from the host using the existing LAN panel snapshot. Check both panel layouts, the initial guest presentation, and restoration after boss cinematics. Use ceiling rounding so the display begins at 04:00 or 16:00 and reaches zero at actual expiry. Keep the wave number and remaining count readable at narrow widths, including during pursuit.
- [ ] Extend [stage1_wave_enemy_bar.gd](../../../tests/stage1_wave_enemy_bar.gd), [stage1_wave_audio_test.gd](../../../tests/stage1_wave_audio_test.gd), and [lan_boss_panel_test.gd](../../../tests/lan_boss_panel_test.gd) with starting values, minute rollover, expiry defeat in regular and final waves, cinematics, final adds, a clear already resolved at expiry, and reset on both next wave and retry. Verify both timer placements and the shared time-expired result in rendered host and guest play using [lan_loading_readiness_test.gd](../../../tests/lan_loading_readiness_test.gd).

## Decisions and remaining checks

- **Leshen wording.** The recommended plan treats “boss is not affected” as a bug report. If it was a request to exempt Leshen, have pursuit apply to the final-wave adds and keep Leshen's normal AI. This choice changes step 3.
- **Footstep scope.** “All characters” covers the eight playable classes. Leshen's separate charge footsteps are an enemy cue under this interpretation.
- **Mix and layout tuning.** The gain multipliers are relative. The limiter prevents overly loud peaks from the boosted cues, so the result will vary slightly by clip. Final HUD offsets and HP font size require rendered checks against the bezel and frame.
- Run the relevant focused fixtures, then Gameplay and rendered LAN from [Testing and release](../../testing-and-release.md). Record actual results in the existing encounter, navigation, and testing docs.

