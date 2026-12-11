# Troll AI and Rending Cleave: arena QA plan

**Status:** Approved and implemented as an initial arena QA prototype, with user revisions below.

## Existing resources

Monster AI Arena key 8 currently uses a manual attack preview. Troll has idle (8 frames at 150 ms), move (8 at 100 ms), attack (12 at 100 ms), death (10 at 100 ms), jump (8 at 100 ms), an approved eight-frame cleave effect, and separate idle, attack, impact and death audio. The existing preview advances during the strike; body and effect placement need live review. The roster's approved comparison height is 69 native pixels, or 1.5 times Fire Mage's 46-pixel height. Preserve the selected sheets and existing per-action QA scaling.

## Proposed behavior for discussion

- Give Troll 50 QA HP, move speed 117 scene units/s (65% of Fire Mage), six-tile forward and two-tile nearby detection, last-seen search, damage-source alert, roaming and the existing 70-native-pixel jump. Reuse the shared navigation prototype with collision probes based on Troll's own large body; do not claim that its pathing is universal or complete.
- Treat Troll as an aggressive melee bruiser. Pursue a living player; attack when the player's collider edge reaches a forward trigger approximately three quarters of the strike's reach. Use a provisional hitbox measured against the actual sprite in the arena, not the image cell. Solid walls block the trigger and strike.
- Stop and flash subtly for 0.3 seconds, then commit to the existing 1.2-second attack facing the locked direction. On active frames 6–7, advance 0.2 native tile (12.8 native pixels) using normal collision-aware physics, and play the existing cleave effect at the striking arms. A wall blocks the step. Do not track the player after commitment.
- Use an approximately 1.9-native-tile forward strike, one native tile tall, positioned against the hands at the active frames. Each eligible player can be hit once, including when both arms overlap. Deal 19 QA HP and apply collision-aware horizontal knockback up to 1.5 native tiles (provisional strong knockback). No stun or secondary status. Start a three-second cooldown after the animation completes.
- Play idle, attack and death sounds at their events; play the impact cue once on a confirmed player hit. A missed strike still shows the cleave but does not play its target-hit sound. Stop and play death once at zero HP; an interrupted attack must not deal a later hit.
- Ignore downed and ghost players and reacquire living players. Handle reset, map switch, sustained damage and existing test status lifetimes. Keep production multiplayer authority out of this local QA prototype.

## Verification when approved

Test selection and reset, speed, hitbox and scale, detection, last-seen pursuit, large-body jump and pit drop/return, ramps, solid walls, one-way platforms and firewalls on both maps. Test warning and facing lock, arm-aligned effect in both directions, forward step and wall stopping, hitbox edges, miss/behind/walls, one hit per player, knockback with terrain, cooldown, death interruption and sounds. Use live visual/audio review alongside headless checks. Map 2 has no generated route graph and existing traversal is prototype-only.


Initial implementation uses key 8 and 1.5 native tiles of strong knockback over 0.4 seconds, a provisional interpretation of very strong. Headless combat confirmed 19 damage and 192 scene units of movement in open space. Live sprite/effect alignment, sounds, collision boundaries, touch interactions, full pathing and multi-target behavior remain unverified. Resource warnings occurred in an earlier test run.


Forest Monster QA comparison: the arena attack now travels 32 scene units (16 native pixels) forward between 0.5 and 0.7 seconds. Previously its velocity calculation produced only 5.12 scene units despite targeting 25.6. The cleave effect is attached to the sprite with the same scaled offset and follows the step; it renders above the body. Attack and impact cues remain separate, and reset clears Troll knockback. Headless tests checked exact open-floor step, effect attachment, damage and knockback; the combat test reported resource warnings at shutdown. Visual alignment, movement against walls, sound mix and other terrain cases still require live testing.


Latest user adjustment: Troll's body and receiving collider are 63x63 native pixels (126x126 scene units). The fist-centered forward strike was approximated from the annotated image as a body-relative 128x112 scene-unit rectangle that moves with Troll; the trigger is 50% of its horizontal reach. Its attack step now covers 20 native pixels in 0.2 seconds, and the attached swipe offset was moved toward the fist. Knockback is 0.8 times its previous value, 153.6 scene units in open space. Headless tests passed for step, effect attachment, damage and push distance; a test emitted resource-in-use shutdown warnings. Live fist alignment, mirrored placement, body fit and terrain checks remain unverified.


Troll's trigger was reduced to half the strike reach, with a closer approach threshold. Headless combat verified approach, hit and full open-space knockback; shutdown emitted resource warnings.


Troll attack cooldown is now 1 second after the attack animation, superseding the earlier 3-second proposal. The attack-step regression passed.


Troll's attack step is now 24 native pixels (48 scene units), superseding the earlier 20-pixel value. Headless step and effect-attachment test passed.


Troll's attack step is now 30 native pixels (60 scene units), superseding earlier values. Headless step and effect-attachment test passed.


The swipe effect moved 6 native pixels forward relative to the Troll's facing. Headless attachment/step test passed; live placement remains to be reviewed.


Troll death playback is 0.5x original. A headless death-speed check passed with resource warnings on shutdown.


Attack initiation now requires player feet within 48 scene units vertically of the monster, preventing attacks at a full higher platform. Existing platform traversal then pursues the elevated target. A headless Map 1 ledge scenario verified both Troll and Moss reached the higher one-way platform without early attack; same-level combat tests passed. Other positions and Map 2 remain unverified.

