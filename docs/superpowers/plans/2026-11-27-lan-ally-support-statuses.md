# LAN ally-targeted skills and status effects plan

**Goal** · Verify that each class skill affecting another player delivers its intended benefit, shows the correct feedback on the recipient's HUD, and cleans up when the benefit ends.

**Scope** · Audit the current eight-class catalog. Focus on Paladin and Priest abilities that directly give a teammate a buff, protection, or a heal that can trigger Healing Focus. Shared revive and wave-clear healing are encounter mechanics. Self-buffs and changes to enemies are outside this pass.

## Current skill inventory

| Skill | What another player receives | Current evidence |
| --- | --- | --- |
| **Paladin · Battle Banner** | A moving 12-second aura. A living teammate inside gains +20% movement speed, +25% action speed, and 4 HP every 2 seconds while eligible. The recipient's Banner slot tracks area membership. | Four-player host probe observed both multipliers and a 4 HP pulse. The outside ally received neither. Leaving removed the icon and speed bonus. Slot text currently mentions the healing area only. |
| **Paladin · Divine Oath** | An 8-second status on the selected ally when the hammer lands. It grants +10% direct damage and 20% incoming damage reduction on the ordinary stage damage path. | Host probe and existing LAN authority test confirmed selected-only application. A base 10 outgoing hit became 11, and a 10 incoming hit cost 8 HP. The slot was absent before impact and on the bystander. Full guest-caster target-and-release delivery needs a rendered test. |
| **Priest · Penance** | Qualifying impact gives an ally 5 base absorption, stacking to four grants and 20 points from one Priest. Each hit refreshes the 3-second status. The recipient sees the icon and both players see the shield in the recipient's party health row. | Existing rendered ENet test confirmed a real bolt hit, +5 shield, +3 after two damage, and a cleared health segment on depletion. Priest QA covers the cap, duration refresh, expiry, and Healing Focus bonus. |
| **Priest · Barrier** | An 8-second fixed area. Living allies inside are protected against ordinary stage hits while the bubble lasts. | Host probe confirmed 0 HP lost inside and 10 HP lost after leaving for the same direct hit. The icon followed the protection area. A poison tick still dealt 1 HP inside through the separate damage-over-time path. |
| **Priest · Radiant Burst** | An immediate targeted heal to the selected ally. A positive heal can grant that recipient Healing Focus. The heal uses HP and visual feedback. The ongoing status is Healing Focus. | Actual delivery method healed an injured Warrior by 10 HP and applied Focus. Existing LAN party test covers a teammate's HP, and rendered loopback covers guest cast feedback. Targeted guest-to-guest delivery and full-health timing need dedicated coverage. |
| **Priest · Circle of Healing** | An immediate area heal of 15% of each eligible recipient's max HP before modifiers. Positive healing can grant Healing Focus through the Priest's shared gate. | The probe healed a 120-HP Warrior by 18 and a 100-HP Archer by 15. Only the first processed recipient gained Focus because a shared 0.2-second gate limits the simultaneous awards. |
| **Priest · Healing Focus** | Each stack from a Priest improves that Priest's healing and new Penance absorption for the recipient by 10%. The stack count caps at three, and a qualifying positive heal refreshes its 8-second duration. | Host probe confirmed recipient state and timer. Priest QA covers full overheal, absorption alone, and shield contribution. Needs an end-to-end guest HUD test that checks stack and expiry. |

The other six classes have self-buffs or effects applied to enemies in the current catalog. Examples include Warrior's Berserker, Archer's Rhythm and Power Shot marks, Rogue's poison and root, and the mages' damage or control effects. Paladin's Purge Heal restores the Paladin's own HP after an enemy hit. Guard and Vanguard have no teammate status.

The host probe used real Stage 1 actor and encounter logic in one process. It exercised a real timed Banner tick, Oath landing, heal delivery, and damage handling. Its owner payload checks inspect the data prepared for guests. Existing two-process Penance evidence comes from the rendered LAN fixture.

## 1 · Lock down Battle Banner and Divine Oath first

**Files** · `scripts/paladin_skill_qa.gd`, `scripts/character_action_qa.gd`, `scripts/player_status_icons.gd`, `tests/lan_match_authority_test.gd` and the ENet LAN fixture.

- [x] Build a host-authority scenario with a Paladin, a recipient inside the effect, and a third character outside. For Banner, compare HP, actual movement and action timing, and the status timer independently. Move the caster past a stationary ally as well as the ally across the boundary. Check the next healing pulse, expiry, and caster downing or disconnect. Preserve the present behavior during downing unless a gameplay change is approved.
- [x] For Oath, use the real aiming and release input to target a teammate. Check that the waiting hammer gives no early buff, and that the recipient gains the icon and both modifiers after contact. Check a selected ally that leaves range before delivery, becomes downed before contact, or disconnects. Keep the valid self-target fallback and test reapplication and expiry.
- [x] Compare the same observations with the Paladin as host and as joiner. Keep one untouched teammate as a control. Update Banner's existing status text to describe speed as well as healing, and make the Oath reduction explicit if the damage checks confirm it.

## 2 · Verify Priest effects and different sources of damage

**Files** · `scripts/priest_skill_qa.gd`, `scripts/multiplayer/lan_match.gd`, `scripts/player_status_icons.gd`, `tests/priest_phase2_qa.gd` and the LAN fixtures.

- [x] Reuse Penance's verified host/guest health-bar scenario. Add checks for refresh, expiry, cast on a third recipient, and shield behavior when an already-shielded party member enters or leaves Barrier. Verify the shield amount and the recipient's icon separately.
- [x] Exercise Barrier from host and guest. Test a hit immediately inside and outside the boundary, party movement across the boundary, expiry, and cleanup on caster down/disconnect. Verify that leaving or losing protection clears the status. Capture direct-hit and poison-tick behavior separately. The proposal is to preserve the current damage categories while confirming the intended handling of poison before any balance change.
- [x] Cast Radiant Burst on a selected injured teammate and Circle on two injured teammates plus an outside control. Assert actual HP changes, Healing Focus recipient, stack count, duration, and the effect of subsequent heals and absorption. Check full HP, recipient range, and that a downed or ghost player receives no new effect. Preserve the existing shared Focus gate and make its multi-recipient outcome explicit in the tests.

## 3 · Verify the recipient HUD in rendered LAN

**Files** · `tests/lan_loading_readiness_test.gd`, `tests/lan_party_rules_test.gd`, `scripts/ui/warrior_skill_hud.gd`, `scripts/ui/party_status_display.gd`, and `docs/testing-and-release.md`.

- [x] Test a caster, an affected player, and a bystander over ENet. The recipient's top-right strip should show the correct icon, timer and applicable stacks. The source and bystander should see the corresponding HP or shield change in the party row. Test the existing world effects under normal visibility.
- [x] Confirm the status disappears at the gameplay boundary or on expiry, including reapplication, downing, departure, and a new attempt. Cover a Banner, Oath, or Barrier overlapped with Penance and Healing Focus, and retain the current HUD safe-area layout.
- [x] Start with the smallest failing fixture for any mismatch. Reuse the current recipient snapshot and icons if they carry the required state. Run Priest and Paladin QA, LAN authority and rendered host/guest verification. Record actual device checks separately from loopback results.

## Implementation record

Battle Banner's status details and selection preview now include the two speed bonuses. Divine Oath's text includes its incoming damage reduction. The hammer resolves its target through a weak reference and cancels safely if the recipient leaves before impact. Barrier now removes its collider and protection when the Priest goes down, matching the loss of ally protection in LAN.

The party rules fixture covers Banner membership, healing and speed, Oath reapplication, expiry and target departure, Circle's shared Focus gate, overheal, Barrier boundaries, poison ticks, Penance depletion, and caster departure. The real LAN fixture adds a caster, recipient and bystander, checks the visible icon and timer, reads HP from the displayed party rows, and verifies Oath's attached world glint. The current Healing Focus gate and poison damage path are retained.

Windows rendered loopback passed for Paladin and Priest as both host and guest casters, with a third player acting as the bystander in each run. The standard LAN suite, Priest QA, Paladin skill and behavior QA, and the Windows character selection and party HUD checks passed. The rendered checks ran on one Windows machine. Physical devices remain unverified.

## Suggested order

1. Battle Banner and Divine Oath, where the recipient status has multiple gameplay effects.
2. Barrier and its interaction with an existing Penance shield.
3. Radiant Burst, Circle of Healing, and Healing Focus together, followed by the full recipient HUD regression.
