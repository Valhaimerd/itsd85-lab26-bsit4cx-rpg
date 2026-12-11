# Mushroom Folk AI and poison burst: initial QA plan

**Status:** Implemented as an initial Monster AI Arena prototype on 21 November 2026. Existing assets are reused; no artwork was changed. The historical baseline below describes the pre-implementation preview.

## Existing state

Key 6 in Monster AI Arena currently displays a manual attack preview without autonomous AI, HP, actual burst damage or player poison. The existing lineup contains idle (6 frames at 150 ms), movement (8/100 ms), attack (12/100 ms), death (8/100 ms) and jump (8/100 ms). The spore burst visual and Mushroom Folk idle, attack, impact and death sounds already exist. Their Godot runtime alignment and timing need review.

The user wants a deceptively fast pursuer. Its initial QA movement should be 0.9× normal character movement, or 162 scene units/s based on the current 180-unit/s controller; jump height remains a separate rule. This is a prototype value, not final balance.

## Confirmed burst and poison

- On eligible hitbox contact, immediately stop moving and start the existing stationary spore attack, without a 0.3-second warning. Use a circular damage area approximately 32 native pixels (64 scene units) in radius, centered 32 native pixels above its feet; solid terrain blocks damage. Start an eight-second cooldown after the attack animation completes.
- A confirmed target hit deals 8 QA damage and applies poison for three seconds, ticking 2 QA damage at each full second. A repeated application refreshes the poison rather than multiplying independent damage. The exact refresh behavior when multiple sources are active must be implemented and tested.
- Reuse the approved Rogue Coated Blades poison skull around the affected player, not the caster. Existing Rogue integration describes staggered skull particles that drift and finish after emissions stop; confirm actual Godot asset, scale, placement, lifetime and compatibility without changing approved pixels. Poison gameplay, target status and visual emission are separate.

## Confirmed detection, trigger and interruption

- Use six-tile forward/two-tile nearby perception, solid-wall sight blocking, last-seen investigation, valid damage-source alert and far-only roaming bias, with 50 QA HP and 70-native-pixel jumps. Shared pathing is a prototype and must be checked using Mushroom Folk's own collision dimensions and faster speed.
- Approach a visible living player, then stop and idle approximately 10 native pixels (20 scene units) between the closest edges of their body hitboxes. Attack when an eligible player's hitbox touches or overlaps Mushroom Folk's hitbox, provided the cooldown has expired. If the player remains outside contact, wait rather than close the gap; if the player moves away, resume pursuit and restore the gap. Damage each living player whose collision box intersects the burst once per attack. Keep visual VFX scale and gameplay radius explicit and visually aligned without changing its approved art. Resolve active frames and body/effect anchoring against the actual 12-frame animation.
- Stop poison ticks and new emissions when the player becomes downed or ghost, while already spawned visual particles finish. Clear the interrupted status on down or ghost so recovery cannot resume old poison; reset also clears it. Death before the burst cancels it; after confirmed hit, poison persists independently of Mushroom Folk until expiration or explicit interruption.

## Validation after implementation

Test fast approach without tunneling or excessive jitter; both-map blocks, ledges, slopes, one-way platforms and fire walls; 70-pixel jump; visible versus last-seen pursuit; and death/reset. Test trigger and radial hit boundaries using player collider edges, above/below and solid-wall occlusion, multiple players and one hit per burst. Verify poison tick schedule, refresh, expiry, down/ghost transitions, visual cleanup and attribution. Test ten-native-pixel waiting distance, immediate contact trigger, contact during cooldown, VFX, audio events, cooldown, attack interruption and player/map/monster switching; inspect actual gameplay and sound. Existing generic dynamic navigation and network authority remain incomplete.

While waiting at the player-spacing threshold, Mushroom Folk pauses its idle animation on the current frame. Movement and attack resume playback. The headless combat test verifies the pause and attack resumption; live appearance remains unverified.

The latest annotated sketch changes the burst from the earlier 1¼-tile proposal: the illustrated circle is approximately half a tile in radius and centered above the cap. The cap and stem have separate rectangular receiving and contact shapes. The unedited burst sheet uses a centered canvas scaled to match the circle diameter; visible pixels occupy a varying, asymmetric portion of that canvas. Fire Mage attacks that use a single rectangular enemy bound still approximate the combined shapes. Headless tests verified collision shape dimensions, effect placement/scale, contact attack, damage and poison. Live visual placement remains unverified.

