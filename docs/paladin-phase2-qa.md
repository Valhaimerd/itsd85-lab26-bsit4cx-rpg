# Paladin Phase 2 local QA

17 November 2026. Open `res://tests/fixtures/class_qa/PaladinSkillQA.tscn` and press F6 to run the current scene. This isolated prototype reuses the expanded arena, existing Phase 1 controller, two high-health enemy dummies and downed ally. Two blue living-ally test targets show health and Divine Oath time. It does not establish production combat, final balance or multiplayer. Provisional sound mappings are in the [Phase 3 audio record](paladin-phase3-audio-qa.md). Approved imported art, paths and SHA-256 hashes are recorded in [paladin-phase2-manifest.json](paladin-phase2-manifest.json).

## Controls

- WASD or movement joystick: movement, jump and crouch. Hold J or attack joystick for repeating mace attacks; Shift or Dash dashes; the shared dash recharges for 2 seconds after it starts, with a countdown on its button. An unavailable dash does not cancel an active cast or channel.
- Tap Z or the Guard button to raise the shield; it stays raised after release. Tap again or Cancel to lower it. After raising, drag the Guard button left or right to redirect it without lowering; movement alone does not change its facing. Move forward/backward at reduced speed while raised. H applies frontal test damage and B applies rear test damage.
- Hold X / Purge Heal, drag toward an enemy or aim with arrow keys, and release after the mace is raised. The cast glow follows the head of the held mace. An invalid, out-of-range, lost or early-release target produces no hit or heal. The mace strike is direct and the Paladin heals only on a successful hit.
- Hold C / Divine Oath, select Paladin or an ally by drag or arrow keys, and release after raising. The pulse follows the held mace head. A caster-centered circle shows the selection range, and the blast-radius circle follows the highlighted recipient's body center. With no selection it targets Paladin. An invalid explicit selection cancels. The hammer lands on the surface directly beneath the recipient, who gets a time-limited glint and buff.
- Tap V / Battle Banner for a following back-mounted banner with a moving healing area. Q or Cancel Skill cancels current targeting. Hold E / Revive near the downed ally. R resets fixture health, target status, cooldowns, Banner and Oath. T, Y and U test self-down, self-revival and ghost; I toggles dummy patrol.

## Temporary QA values

- Guard: 0.4-second raise/lower (twice the former animation speed), 50% movement speed while active, 70% frontal damage reduction and no reduction from behind; gravity remains active. After raising, shield direction can be changed with a left/right Guard drag. Protection ends on a second tap, cancellation or interruption. These are test values, not final balance.
- Purge Heal has a 500-unit selector range, a 0.3-second cast, and a 4-second cooldown. A confirmed hit deals 10 damage, stuns for 0.5 seconds, and heals the Paladin by 5 HP.
- Divine Oath has a 500-unit selector range and a 0.4-second cast. It targets the chosen living ally or the Paladin when no ally is selected. The hammer falls for 0.35 seconds and deals one 14-damage hit with a 1-second stun to enemies within 120 units. The recipient gains 10% direct damage and takes 20% less damage for 8 seconds. The 12-second cooldown begins when the applied buff ends.
- Battle Banner stays active for 12 seconds, followed by a 16-second cooldown. It heals each living ally in range for 4 HP every 2 seconds. Four approved silver particle variants spawn on independently staggered 0.45–0.8-second intervals throughout the moving support area and follow Paladin. The corrected Banner loop and disappearance are registered in their exported sheets and GIFs. Measured offsets align appearance, loop and disappearance. This fixture leaves Banner active through Paladin's downed state until expiry.
- Vanguard: the first eligible successful basic melee hit always applies a 1-second QA stun and starts a 6-second per-Paladin cooldown. Hits during cooldown cannot trigger Vanguard; a miss does not consume it; no extra hit, shield bonus or damage reduction is added.
- Single pending skill accepts a valid late press/hold during the final 0.2 seconds of a recoverable action. Latest eligible request replaces the previous one, held skills must remain held to start, and a Banner tap can be retained. The skill rechecks eligibility before start and targets at release and delivery. Cancel and focus loss clear the queue.

## Verification and limitations

Headless `paladin_vanguard_dash_banner_highlight.gd`, `shared_dash_cooldown.gd`, `paladin_rogue_visual_corrections.gd`, `paladin_phase2_behavior.gd`, `paladin_phase2_skills.gd` and `paladin_phase2_controls.gd` cover early cancellation, Guard protection and facing, Purge valid/invalid delivery, self and ally Oath, Banner healing/range/expiry, Vanguard and late buffered inputs. Archer Rain, Rogue control and Warrior control regression tests were also run. Tests also cover attack-joystick direction changes at swing boundaries, both sped-up releases, range circles and Banner transition anchors. A running Godot session was inspected for idle, Guard and Banner appearance. This is not a complete art or gameplay review: attachment alignment, all frame transitions, aim in every direction, buff readability, physical touch/safe areas, real enemy status, production authority and networking need additional testing. The silver hammer source is mostly opaque; no pixels were repainted. Provisional sound mapping and audio review limits are documented in the Phase 3 record above.

Follow the workspace [Paladin Phase 2 plan](<C:/Users/Valhaimerd/Desktop/resources/docs/Integrations/PALADIN-PHASE2-INTEGRATION-DRAFT.md>) and [Paladin integration guide](<../../../../../Users/Valhaimerd/Desktop/resources/character definitions/Paladin/Paladin Godot Integration.md>).
## Current ally-support behavior

Divine Oath's hammer deals 14 base area damage. The chosen recipient gains 10% direct damage and 20% reduction against ordinary incoming stage hits for 8 seconds. The hammer cancels safely if its target leaves before contact. Battle Banner moves with Paladin and gives allies in its area 20% movement speed, 25% action speed, and 4 HP every 2 seconds over its 12-second active duration.

## Mace formation and Divine Oath contact

The [asset manifest](paladin-phase2-manifest.json) records mace head positions for the eight active hold frames in native pixel coordinates from the cell's top-left edge. It also records the optical pivot and scale of each formation. Purge Heal and Divine Oath share the hold clip and track those positions through frame changes and facing flips. Their silvery cast light reaches 12 scene units from the mace head.

Divine Oath's preview, damage radius, and burst light share the selected recipient's body center. The 0.35-second hammer follows the supporting terrain or one-way platform beneath the recipient. The ground-contact sprite and sound use that surface. The hammer underside and impact sprite's lower edge use measured native contact offsets. The cast still commits one damage and stun event, and the buff goes to the selected recipient.

[Mace and cast fixture](../tests/paladin_phase2_skills.gd) checks mirrored formation placement, timing, and valid and invalid casts. [Oath grounding fixture](../tests/paladin_oath_grounding.gd) checks flat ground, overhead terrain, the pit floor, and a raised recipient above a lower one-way platform.

