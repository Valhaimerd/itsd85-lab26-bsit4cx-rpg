# Golem AI and seismic slam: initial QA proposal

**Status:** Planning only. The user requested horizontal knockback, a one-second stun, and reuse of Paladin's stun halo. All other numeric and behavioral choices below are recommendations awaiting the user's decision. This plan does not authorize implementation or artwork generation.

## Current references

Monster AI Arena key 7 currently uses a manual attack preview rather than autonomous Golem combat. Existing Golem assets include idle (8 frames at 150 ms), move (8 at 100 ms), attack (14 at 100 ms), death (10 at 100 ms), jump (8 at 100 ms), an eight-frame seismic impact sheet and separate idle, attack, impact and death audio. Animation sizes and ground offsets are the existing Forest Monster QA values and require visual review. The existing attack design proposes a slow fist slam with active frames 7–8 and a ground impact area; its values are draft, not approved balance.

Paladin's shared stun halo is `res://assets/characters/paladin/skills/RENDERED_PALADIN_MACESHIELD_STUN_LOOP_WHITE_V1.png`, ten 64×64 frames at 100 ms looping. Existing QA enemy code attaches the halo to a stunned enemy; it is not a complete player stun system. Player control interruption, knockback physics and lifecycle must be implemented and verified separately for the arena.

## Confirmed direction

- A confirmed Golem slam pushes eligible players horizontally away from the impact and stuns them for one second. Reuse the existing Paladin halo on the affected player for the stun duration.
- Keep player bodies passable through monster bodies, and let solid terrain constrain knockback. No hit, stun, halo or impact-hit sound on a miss or through solid walls.

## Proposed QA behavior — not yet approved

- Reuse the shared six-tile forward/two-tile nearby perception, living-player eligibility, last-seen search, damage-source alert, roaming, 70-native-pixel jump and existing prototype navigation. Give Golem 50 QA HP and walk speed of 60% of the character's 180 scene units/s (108 scene units/s). Preserve the approved roster scale, own collider and Golem sounds.
- Recommend a stationary 0.3-second subtle warning, followed by the existing 1.4-second slam, locking facing at attack start. Spawn the existing stone effect at the fist/ground contact and apply damage only on the impact frames (approximately 0.6–0.8 seconds after animation start); record actual alignment and timing during testing. Start a 3-second cooldown after the animation.
- Propose a 1.3-tile attack-trigger reach measured by eligible player hitbox edge; apply a 1.6-tile ground impact radius centered 0.55 tiles ahead of Golem, checking walls and connected ground. These are provisional inherited draft values, not measurements from the screenshot. Hit each eligible player once per slam, including players on either side of the impact if within the allowed grounded area.
- Propose 25 QA HP damage, plus 0.8 native tile of collision-aware horizontal knockback over a short physics-driven interval. The player cannot move, jump or use attacks, dash, skills or revive while stunned, but gravity, knockback and damage still work. Show the halo above the player, then remove it on expiry, downed/ghost, reset or map switch. Repeated stuns refresh one timer and halo rather than stack.
- If Golem dies before impact, cancel the slam. After a confirmed hit, the player's stun and knockback are independent of Golem. No production networking or final balancing is assumed.

## Acceptance checks

Verify the arena's two maps and switches, selection, 50 HP/death, animation and sound cues; approach, last-seen search, jumps, ledges, slopes, one-way platforms and firewall. Check attack trigger hitbox edges, both sides, ground elevation and gaps, solid-wall blocking, hit once per target, miss and interruption. Verify knockback against walls and ledges, 1-second disabled controls while physics and damage remain active, repeated stun refresh, halo attachment/cleanup, down/ghost/reset and simultaneous actors. Inspect live scale and frame-specific fist-to-effect placement and listen to the audio; document any unverified behavior and the existing navigation limitations.

## Initial arena implementation, 21 November 2026

Key 7 now uses a Golem AI derived from the existing prototype, with 108 scene-unit speed, 50 QA HP, a 0.3-second warning, 1.4-second slam, 3-second cooldown, 25 QA damage, horizontal knockback and a one-second player stun with Paladin halo. A sampled ground check and wall ray restrict the slam. The existing impact visual and Golem cues are connected. A headless test observed one hit and an active stun; shutdown produced resource-in-use warnings. Full ground connectivity, input blocking including touch controls, knockback against walls and ledges, multi-target behavior, map switching and live VFX/audio have not been verified. The shared pathing and hard-coded collision/impact placement remain provisional.


## User-drawn collision and impact revision

Golem's body/hurt rectangle is 116 by 116 scene units (one tile is 128). The illustrated ground-level circle is approximated by a 100-scene-unit radius centered 46 scene units forward at the fist. The trigger uses a 50-scene-unit circle, or half of that radius, and checks player collider edges. The 64-pixel effect canvas is scaled uniformly to the circle diameter, bottom-aligned to the floor at the fist. Transparent margins and varying frame bounds mean visible particles do not necessarily reach every edge. The new circular hit test allows airborne players; solid-wall occlusion remains, and the earlier connected-ground sampling is no longer applied. Headless checks cover body dimensions, effect canvas scale/ground alignment and a successful hit. Actual fist alignment, visual footprint and all terrain cases still need live review.


The impact effect is lowered by 8 scene units to compensate for transparent space below the dust; actual placement still needs live visual review. The Golem impact sound plays once at the ground impact even on a miss, rather than once per target. Headless hit and miss-cue tests passed; the miss test emitted resource-in-use shutdown warnings.


Golem's obstacle probe now reaches beyond its 58-scene-unit half-width instead of stopping at the inherited 25-unit Wolf probe; overhead checking starts above its own body. A headless Map 1 test verified a jump and landing onto a one-tile solid block from the neighboring ledge, and the combat test still passes. Both runs emitted resource-in-use shutdown warnings. Other map geometry and firewall trajectory checks remain unverified.


Follow-up on pit jump: the configured jump uses a 140-scene-unit (70-native-pixel) ballistic height against a 128-scene-unit (64-native-pixel) step, leaving only 12 scene units of theoretical clearance. Two headless Map 1 tests placed Golem on the pit floor with Fire Mage above; both landed on the one-way bridge. These cases do not reproduce the reported failure. The inherited traversal logic still uses fixed Wolf-sized probes, position and destination thresholds, and the route graph is limited; other positions, occluded targets, and visual sprite motion remain unverified. No change was made to the approved jump height.


Pit bridge return: after a drop, the large body could retain its temporary one-way-platform collision exception because the shallow pit does not fully clear the body. Golem now restores that platform collision as it starts jumping upward, preserving the 70-native-pixel jump. A headless test reproduced the issue by applying the post-drop exception on the pit floor, then verified landing on the bridge after the fix; block-jump and combat regression tests also passed. The checks reported resource-in-use warnings on shutdown. A live full drop-and-return cycle remains to be reviewed.


Golem's attack trigger radius is now half of its damage radius (50 versus 100 scene units). Approach distance was adjusted so it can reach the smaller trigger. Headless combat passed, with resource warnings on shutdown.


Golem death animation now plays at 0.7 times its prior rate; other actions stay at 1.0. A headless death/reset test passed and reported resource-in-use warnings on shutdown. Live playback remains unverified.


Death speed was halved again from 0.7 to 0.35 times the original playback rate. Headless death/reset passed with resource-in-use shutdown warnings.


Correction: the user intended Golem death playback at 0.5 times the original speed, superseding the earlier 0.35 interpretation. The headless death/reset test passed with resource-in-use shutdown warnings.



**21 November update:** Golem knockback covers the existing 102.4 scene units over 0.15 seconds instead of 0.35, subject to terrain collision. The one-second stun is unchanged. Fire Mage camera tracking continues during stun. Headless checks passed for the faster open-space displacement, camera movement and the existing hit/stun; live gameplay and wall/ledge cases remain unverified.
