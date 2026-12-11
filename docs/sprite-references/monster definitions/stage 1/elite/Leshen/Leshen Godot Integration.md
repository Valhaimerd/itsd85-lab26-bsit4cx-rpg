# Leshen Godot integration

> **Leshen reset notice (21 November 2026):** This is a historical project copy. All prior Leshen body sheets, idle and portrait were deleted; claims below that they remain available or approved are superseded. Standalone effects and sounds remain. Read the authoritative resources workspace `monster definitions/Stage 1 Boss/Leshen/Leshen Godot Integration.md` for current status. Other monsters are unaffected.

The user-approved idle, walk, charge and jump sources are exported but **review required**. Read the [visual plan](<../Leshen Visual Design.md>), [attack plan](<../Leshen Attack Design.md>) and [monster integration guide](<../../../Monster Godot Integration Guide.md>) before implementation. Workspace paths are not Godot `res://` paths.

The user approved the latest walk and charge sources on 14 November. Their source, native sheets and GIFs were saved, and superseded walk and charge files were removed at the user's request. The new exports remain review-required.

The approved walk, charge, jump, downward claw, thorn throw, root cast, airborne scream and dramatic death exports remain **review required**: inspection at native scale shows a persistent translucent background haze, the eye is too small to confidently verify in every pose, and leg alternation remains uncertain. Real-time playback, transitions and Godot runtime remain untested.

The [15 November consistency review](<../Leshen Consistency Review.md>) compares every available body sheet against the idle, identifies a substantial descent-to-idle discrepancy and records preliminary color-screening limits. Use the idle as the identity, palette and scale baseline for future corrections and effects.

The airborne sequence plays rise once, loops the sustained scream, then plays descent once before idle. The death sequence plays the grounded scream once, then plays the silent collapse once. Each approved export contains eight 192 x 248 frames at a provisional 120 ms per frame. Review the airborne transitions before use: the visible lower bound moves from y184 at the end of rise to y213 at loop entry, and descent ends at y220 versus idle at about y206. These are visible bounds, not pivots. See the [visual plan](<../Leshen Visual Design.md>) for the intended poses.

| Approved source | Review-required native sheet | Export record |
| --- | --- | --- |
| Revised jump 3 | [PNG](<Jump/RENDERED_LESHEN_JUMP_V2.png>) | [record](<Jump/Leshen Jump JUMP_V2 Export.md>) |
| Downward claw 4 | [PNG](<Downward Claw Swipe/RENDERED_LESHEN_DOWNWARD_CLAW_SWIPE.png>) | [record](<Downward Claw Swipe/Leshen Downward Claw Swipe DOWNWARD_CLAW_SWIPE Export.md>) |
| Thorn throw 5 | [PNG](<Thorn Throw/RENDERED_LESHEN_THORN_THROW.png>) | [record](<Thorn Throw/Leshen Thorn Throw THORN_THROW Export.md>) |
| Root cast 6 | [PNG](<Root Cast/RENDERED_LESHEN_ROOT_CAST.png>) | [record](<Root Cast/Leshen Root Cast ROOT_CAST Export.md>) |
| Airborne rise | [PNG](<Scream Rise/RENDERED_LESHEN_SCREAM_RISE.png>) | [record](<Scream Rise/Leshen Scream Rise SCREAM_RISE Export.md>) |
| Airborne loop | [PNG](<Scream Loop/RENDERED_LESHEN_SCREAM_LOOP.png>) | [record](<Scream Loop/Leshen Scream Loop SCREAM_LOOP Export.md>) |
| Airborne descent | [PNG](<Scream Descent/RENDERED_LESHEN_SCREAM_DESCENT.png>) | [record](<Scream Descent/Leshen Scream Descent SCREAM_DESCENT Export.md>) |
| Grounded scream | [PNG](<Grounded Scream/RENDERED_LESHEN_GROUNDED_SCREAM.png>) | [record](<Grounded Scream/Leshen Grounded Scream GROUNDED_SCREAM Export.md>) |
| Silent dramatic death | [PNG](<Dramatic Death/RENDERED_LESHEN_DRAMATIC_DEATH_V2.png>) | [record](<Dramatic Death/Leshen Dramatic Death DRAMATIC_DEATH_V2 Export.md>) |

| Action | Native sheet | Playback | Record |
| --- | --- | --- | --- |
| Idle | [PNG](<Idle/RENDERED_LESHEN_IDLE.png>) | Eight 192 x 248 frames, indices 0-7; GIF preview loops at 150 ms per frame, provisional. | [Idle export](<Idle/Leshen Idle Export.md>) |
| Walk | [PNG](<Move/RENDERED_LESHEN_MOVE_V3.png>) | Eight frames; GIF loops at 100 ms per frame, provisional. | [Walk export](<Move/Leshen Move MOVE_V3 Export.md>) |
| Charge | [PNG](<Charge/RENDERED_LESHEN_CHARGE_V2.png>) | Eight frames; GIF loops at 100 ms per frame, provisional. | [Charge export](<Charge/Leshen Charge CHARGE_V2 Export.md>) |
| Jump V2 | [PNG](<Jump/RENDERED_LESHEN_JUMP_V2.png>) | Eight frames; GIF plays once at 100 ms per frame, provisional. | [Jump export](<Jump/Leshen Jump JUMP_V2 Export.md>) |

The latest walk and charge have eight distinct native frames each, but that does not establish a smooth cycle. A jump pose may visibly rise within the cell; check against physics-driven movement. Physics and gameplay own motion; charge, jump and attack transitions need verified assets and runtime rules. Idle's occupied height is about 142 pixels at alpha >=128; its bounds are not a foot pivot. Review loop motion, transparency, appearance beside the player, anchors and Godot behavior. No runtime tests have been performed.

## Locomotion loop continuity (14 November 2026)

For future or revised looping movement, walking, running, blocking walks and recurring charge cycles, use distinct successive phases throughout the loop: do not copy the first pose as the final frame. The final pose should advance smoothly into the first at the same direction and cadence. For legged creatures, track each anatomical leg across contacts, support, lift and swing; alternate the leading leg and maintain believable foot contact, including across the seam. Adapt the principle to multi-legged, hovering and other locomotion without inventing legs. Keep an anchor and scale appropriate to the action. Inspect the actual loop for several repetitions at its intended speed; frame uniqueness alone does not establish smooth motion. Review existing loops as candidates for later fixes without modifying approved pixels, playback or registrations until a separately approved revision passes its checks. One-shot moves and intentional holds follow their own lifecycle.
