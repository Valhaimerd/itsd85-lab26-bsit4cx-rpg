# Character Selection skill detail cards

**Goal** · Make the selected skill’s effects easy to scan while keeping all five skill rows visible. This proposal covers the right-hand panel in solo and LAN Character Selection.

## Proposed layout

- Use the existing dark leather panel and stepped copper trim. Keep the selected skill icon at the top left, with the skill title and its category chips to the right. Give each chip a thin, subdued outline comparable to the skill slot frame. Let the chips use a second line when the header needs it.
- Grow the card from 128 to about 239 logical pixels high. Start with 78-pixel tier rows and 6-pixel gaps, down from 86-pixel rows and 18-pixel gaps. At the 1280 × 720 reference size the card spans y25–264, the first tier begins at y272, and the last row ends at y686 inside the right column. Keep the 66-pixel skill buttons, five row labels, empty slots, and stepped selection and focus frames.
- Below the header, use three equal, left-aligned invisible columns. Fill them left to right with small icons and readings in the style of Monster Details. Give the readings consistent spacing and no individual frames. Put one subtle divider above a short description that explains the input, target, or condition.
- Keep the panel in the current safe-area-scaled layout. Use one card root for the header, grid, and description, so resizing moves them together. Wrap long readings within their columns and put the qualifier on a second line where needed. Keep the card height stable when switching skills. If a real card exceeds the space budget at readable sizes, scroll its metrics and description together within the card, with all five tiers visible and the header fixed.

## Category chips

| Chip | When to use it |
| --- | --- |
| Atk | The skill directly deals damage, including repeated hits or damage over time. |
| Buff | The skill improves a stat, action, or future attack. Label the actual recipient or marked target in its effects. |
| Debuff | The skill reduces an enemy’s effectiveness or restricts movement or actions. Slow, root, stun, freeze, and vulnerability fit here. |
| Heal | The skill restores HP to the caster or allies. |
| Protect | The skill absorbs damage, blocks attacks, or grants damage reduction. |
| Mobility | Repositioning is a core part of the skill, such as a dash or teleport. |

Show every category that materially describes the skill. A skill can carry several chips, such as Atk + Protect for Penance or Heal + Buff for Battle Banner. Divine Oath can show Atk, Buff, Protect, and Debuff because its hammer stuns. Passive and Weapon remain row labels. Timing and activation type belong in the readings or description when they help the player.

## What a reading shows

| Reading | Display rule |
| --- | --- |
| Damage or healing | Show the base amount or range with its unit and cadence when relevant. Examples include 12 / arrow, 5 HP on hit, and 4 HP / 2 s. |
| Range or area | Label what is measured in world units. Distinguish target distance, projectile travel limit, aura dimensions, and impact radius. |
| Timing | Identify cast, charge, channel, cooldown, proc interval, or ammo recovery separately. Include the cooldown start point in the detail text when it matters. |
| Status | Give each distinct effect its own icon and value, with a duration when applicable. For example, Slow 30% • 2 s. A control effect without a percentage can show Stun 1 s. |
| Stacks or conditional values | Show the per-stack effect, cap, or rate limit when it changes the result. Use the description to explain refresh, gating, and target conditions. |

- Tint both the icon and text soft red for effects applied to enemies, including damage, control, and vulnerability. Use green for benefits to allies or self and warm gold for neutral mechanics such as cast time, reach, and cooldown. Starting colors on the existing dark leather are red #F49B96, green #B8DB9F, and gold #F4D5A0. Check their legibility against the actual texture.
- Use short labels or qualifiers where an icon or a number can be read two ways. Keep recipient labels visible on mixed-target cards. Give every reading a full tooltip and accessibility name, such as “Enemy movement slow, 30 percent for 2 seconds”, so the meaning survives without tint or hover.
- Show only applicable, verified readings. Preserve the short explanation for behavior that does not reduce to one number. Use the same base-value rules across all classes and call out skill-specific modifiers, such as Rhythm, where the player needs them.

### Examples from the current game

The bracketed names stand for icons. Each column contains one reading per line. These rows illustrate priority and grouping.

| Penance · Atk + Protect | | |
| --- | --- | --- |
| [Damage] 6 / impact · Enemy | [Shield] +5 / impact · Ally/self | [Shield cap] 20 · Ally/self |
| [Duration] 3 s · Ally/self | [Channel] Up to 3.2 s | [Cooldown] 8–12 s |

Penance’s description can explain the four-grant limit per Priest, refresh on qualifying impact, and the Healing Focus bonus. The caster can also receive the shield under the current impact rules. Its cooldown varies with channel time. Confirm the bolt travel limit and impact radius independently before adding either range reading.

| Battle Banner · Heal + Buff | | |
| --- | --- | --- |
| [Move speed] +20% · Ally | [Action speed] +25% · Ally | [Heal] 4 HP / 2 s · Ally |
| [Duration] 12 s | [Cooldown] 16 s | |

Battle Banner’s description can say the aura follows the Paladin, benefits allies inside, and starts cooling down when it ends. Any range reading should describe the actual moving area or its dimensions. The current hit area is rectangular.

| Throw Weapon · Atk | | |
| --- | --- | --- |
| [Damage] 8–16 · Enemy | [Travel limit] 300–600 units | [Full charge] 1 s |
| [Cooldown] 2 s | | |

Throw Weapon’s description can say holding increases damage and reach, and terrain can stop the projectile early. The travel number is the configured limit. Keep any release delay distinct from charge time.

## Gaps to close

1. **The current panel has descriptions only.** CharacterCatalog provides the 40 class/slot names and icon lookup. Character Selection stores a short description per skill. Several descriptions omit timing, range, and effect strength. Audit all 40 against the active Stage 1 execution paths. Keep shared balance values tied to their source when possible.
2. **Some values are easy to misread as totals.** Barrage’s 12 is per arrow. Penance’s +5 is per qualifying impact and its 20 is a per-Priest cap. Divine Oath’s +10% direct damage and −20% damage taken last 8 s on the recipient, while its 14 damage and 1 s stun apply to enemies in the hammer area. The 0.64 s cast and 0.35 s hammer fall are separate parts of delivery. Confirm each row’s unit, recipient, and trigger in gameplay.
3. **Skills may have multiple modes or geometry.** Check Shock Powder tap versus throw, Fireball impact versus burn, Blizzard and Rain of Arrows area versus aim range, Ice Lance charge versus delayed freeze, Arcane Beam tick and channel time, and Radiant Burst damage versus heal. Prefer a short qualifier over displaying unrelated values as one range. Inspect any visual or QA-only numbers against the actual gameplay hit tests.
4. **The existing stat icon helper has five shapes.** CombatStatIcon supplies health, movement, attack, cooldown, and magic and already accepts a tint. Reuse it in the Character Selection style. Verify Root, Stun, and Poison art against the corresponding effect. Web Slow is spider-specific, so use a generic slow readout for player slows. For missing meanings such as range, cast, shield, stacks, action speed, or control without matching art, use concise text alongside a suitable shared icon or add only the small matching stat glyphs needed for clarity.
5. **Long cards and narrow screens need proof.** The existing resize test checks descriptions and slot containment, but only a subset of descriptions is checked and the new grid adds minimum widths. Review the longest skill name, most chips, longest multi-effect card, and sparse passive at the smallest view. Use readable wrapped labels and make any overflow reachable on touch, keyboard, and controller.

## Implementation and verification

### 1. Inventory the current skill data

- [x] Use scripts/character_catalog.gd as the canonical class/slot list. Cross-check scripts/character_base_stats.gd and each class’s active skill controller. For every entry record the source of the displayed amounts and timing and note any conditional values.
- [x] Add selection-only skill detail data in a small catalog-adjacent file, scripts/ui/character_skill_details.gd, keyed by stable class ID and slot. Each entry carries categories, a short description, and only the applicable readings. Each reading identifies its icon, meaning, recipient, and value, with any duration or scope needed for formatting. Preserve current skill icon lookup through CharacterCatalog. Reuse available balance constants. Where a value needs to be shared, prefer naming its existing constant without moving controller behavior.
- [x] Check category and recipient coverage for all eight classes and five slots. Record any reading intentionally omitted because a stable, player-facing value could not be established. Keep calculations, skill execution, status HUD behavior, and networking at their existing entry points.

### 2. Build the right column

- [x] In scripts/ui/character_selection_preview.gd, replace the fixed detail title and paragraph with the card header, category chip row, three-column grid, and description. Rebuild the displayed content from the selected class and slot on inspection. A class change resets to Tier I as it does now.
- [x] Retain the existing stepped slot style, control sizes, key/controller focus, and one-click or tap skill inspection. Apply the vertical dimensions inside the right column layout and preserve its safe-area behavior. Keep card contents out of the focus order except where interaction is required to read overflow.
- [x] Reuse scripts/ui/combat_stat_icon.gd and the existing skill icon textures. Add new stat kinds only where reuse and short semantic labels would be ambiguous. Keep nearest filtering for imported pixel art and preserve the map detail icons’ existing appearance.

### 3. Verify at real selection entry points

- [x] Extend tests/character_selection_responsive_test.gd to inspect all 40 skills at each existing test bound. Move the existing balance assertions from description snippets to the matching readings. Verify three columns, correct category and effect recipients, no empty metric widgets, no inherited values when switching cards, usable text bounds, and preservation of all 15 framed slots and their focus behavior.
- [x] Check 1280 × 720, 1584 × 720, 960 × 720, and the current inset safe-area fixture. Render at the screenshot’s approximate 1343 × 720 and a phone-like landscape resolution. Open Penance, Divine Oath, Battle Banner, Throw Weapon, and a sparse passive. Resize while a skill is selected and confirm wrapping, colors, border weight, and legibility at normal gameplay scale.
- [x] Walk through skill inspection and Ready in solo, LAN host, and LAN guest. Verify mouse, touch or touch emulation, keyboard, and controller navigation as available and record each result. Run the character-selection fixture and tools/verify-project.ps1 with the Smoke suite and project Godot binary from docs/testing-and-release.md. Record device-only checks separately if they cannot be run.

## Implementation results

The card is 250 logical pixels tall after rendered tuning. The five 78-pixel tier rows have 6-pixel gaps and retain their 66-pixel buttons. The card uses verified live skill values and the existing combat stat icon style, including tinted silhouettes from the approved Root, Stun, and Poison icons.

The responsive fixture passed for all 40 cards across standard, wide, compact, phone-like, and inset safe-area bounds. It also verified mouse inspection, keyboard inspection and scrolling, controller focus movement, and solo Ready. The LAN suite passed host and guest inspection, Ready, and the ENet loopback. Rendered checks passed at 1343 × 720 and 960 × 540. A separate touch-emulation check passed on overflowing card content. Physical touch and controller confirmation remain unverified.

The live workspace Smoke suite passed with import skipped. The live import encountered scenes/Stage1QAbackup.tscn, which still references the archived ancient_forest_map_backup.gd. A disposable copy excluding that obsolete scene passed a fresh import and the full Smoke suite.
