# Character Selection skill icon details

**Goal** · Make the right-side skill card easy to scan and give players an explicit way to look up every icon on the selected skill. This proposal applies to all 40 skills in solo and LAN Character Selection.

## Compact skill card

- Remove the visible caption above each stat reading. Keep the icon and its value together on one line wherever possible. Keep meaningful units, qualifiers, and durations such as 12 / arrow, +50% • 10 s, 1.5 s, and 8–12 s. Keep short nonnumeric readings such as Repel when they describe the effect.
- Keep the three borderless columns in their existing order. Retain the current palette, with red for enemy effects, green for ally and self benefits, and gold for neutral readings and the existing Berserker drawback. Keep the skill title, art, category chips, and short description.
- Put a visible **Details** button in the upper-right corner of the skill card, aligned with the skill title. Start around 88 × 40 logical pixels and use the current thin copper border, dark panel, and clear focus outline. Reserve space for it in the header so long names and category chips can wrap cleanly with no overlap.
- Keep the current five-tier positions and 66-pixel skill buttons. Use the freed space to give readings and the description breathing room. Berserker, Divine Oath, and Penance should show all their compact readings without scrolling at the supported landscape sizes. Retain the existing overflow path for wrapped descriptions or future skills.
- Keep the full reading in its hover tooltip and accessibility name after removing the visible caption. The Details button gives touch and keyboard players the same information.

## Details for the selected skill

Recommend a centered, dismissible panel styled after Monster Details. Title it with the selected skill and keep the skill icon and a visible Close control in the header. List one row for each compact reading, in the same order. Each row shows its icon, full effect name with the recipient when relevant, and the same value. Use short condition text only where it helps explain a trigger, such as a cooldown starting after the buff ends.

Give recurring stat types distinct glyphs and reuse each glyph across skills. Use a sword with motion marks for basic attack speed, an hourglass for cast time, a plain sword for damage, and a clock for cooldown. Use fast-forward chevrons for action speed when it applies more broadly than basic attacks, and keep the movement icon recognizable. Reuse the current drawing style and add small glyphs only for the distinct meanings the existing cards need.

Berserker accelerates both basic attack playback and hit delivery. Label it Basic attack speed. Its cast time measures the preparation needed to activate the buff.

| Icon in the card | Explanation in Details | Value |
| --- | --- | --- |
| Sword | Melee damage · Self | +50% • 10 s |
| Sword with motion marks | Basic attack speed · Self | +40% • 10 s |
| Heart | Extra healing per eligible hit · Self | +1 HP / hit |
| Chevrons | Movement speed · Self | +100% • 2 s |
| Shield | Damage taken increases · Self drawback | +30% • 10 s |
| Hourglass | Cast time | 1.5 s |
| Clock | Cooldown begins after the buff ends | 16 s |

Some readings use the same icon and value format with different scopes. Details should distinguish target range from impact radius, damage per hit from damage per volley, and a shield grant from its cap and duration. Show “Enemy”, “Ally”, “Self”, or the appropriate combined scope in the row text where needed. Keep explicitly distinct effects as separate rows even when they share an icon. A per-skill list gives every icon its meaning in context.

## Behavior and layout

- Open Details for the currently inspected skill. Closing returns focus to the Details button and preserves the selected class, skill, and compact card position. The button should work with click, tap, and the existing confirm input. Support the Close button and the existing cancel action, including Escape where mapped.
- Fit the panel within Character Selection’s existing safe bounds. Keep the title and Close button visible. Let the row list scroll vertically if it exceeds the available height, with large enough click or touch targets and built-in focus navigation. Mouse wheel, touch drag, and keyboard or controller direction should reach the final row.
- While the panel is open, keep underlying controls out of the pointer and focus path. In LAN keep the selection timer running and dismiss Details on countdown, loading, or leaving selection. Give existing selection notices and loading overlays priority, and restore focus only to a control that is still enabled and visible.

## Implementation and verification

1. **Simplify the inline card.** Update _build_skill_details(), _skill_reading(), and _inspect() in scripts/ui/character_selection_preview.gd. Render the reading value without the Caption label and preserve the tooltip and accessibility text. Place Details in the header and adapt the remaining space for long titles and chip rows.
2. **Add the skill Details panel.** Reuse Character Selection’s existing popup layer, backdrop, and styling. Use the focus handling in scripts/ui/map_selection_preview.gd as the reference for restoring focus. Build the scrollable rows from the same scripts/ui/character_skill_details.gd entry as the compact card and use scripts/ui/combat_stat_icon.gd for each glyph and tint. Add distinct speed glyphs and map the existing basic attack and action speed readings to them. Expand abbreviated row labels for Details where needed. Record Berserker’s self scope and drawback explicitly in its Details text, since its current data uses a neutral tint for that reading.
3. **Exercise the real selection flow.** Update tests/character_selection_responsive_test.gd to verify all 40 compact cards show icons and values without captions, keep accessible names, and match the Details rows in content and order. Move the existing Berserker overflow check to an overflowing Details panel at a small safe-area bound. Check tests/character_selection_popup_test.gd for existing notice and loading behavior and tests/lan_selection_flow_test.gd for timer, countdown dismissal, and Ready on host and guest.
4. **Render and check both views.** Review Berserker for distinct basic attack speed and cast time icons and the drawback, Divine Oath and Penance for mixed recipients, Throw Weapon for range notation, and Circle of Healing for header fit. Verify at standard, wide, 960 × 540, and inset safe-area bounds, including resizing while Details is open. Check click, tap emulation, keyboard focus and Escape, and controller navigation where available. Run Smoke and LAN selection verification and record physical-device checks separately.

## Implementation results

All 40 compact cards show icon and value readings. The Details panel reuses the selected skill’s data and shows full labels, recipients, and triggers. Attack speed uses a sword with motion marks, action speed uses fast-forward arrows, and cast time keeps the hourglass.

The responsive test verified all 40 cards, matching popup rows, focus return, narrow safe-area fit, keyboard cancel, and keyboard and controller scrolling. The separate popup and LAN selection fixtures passed notice priority, Ready, timer updates, and countdown dismissal. Rendered checks covered 1343 × 720, 1584 × 720, and 960 × 540, plus an inset smaller safe area. Mouse wheel and touch-emulated drag reached the overflowing rows. Physical touch and controller confirmation remain unverified.

Smoke passed in the live workspace using its existing import cache. Fresh import and Smoke passed in a disposable copy with editor plugins disabled and the obsolete Stage 1 backup omitted. The first disposable import with the editor plugins enabled ended with a Windows access violation after asset reimport.

The LAN suite’s selection, session, and authority fixtures passed. Its first end-to-end run timed out before selection and a retry reached the result on both peers before the guest missed the brief lobby transition. A disposable ENet fixture opened Details for the host and guest, verified countdown dismissal, and passed the complete stage loopback on both peers with a short test-only pause before the next map opened. Godot reported cleanup warnings on peer shutdown.
