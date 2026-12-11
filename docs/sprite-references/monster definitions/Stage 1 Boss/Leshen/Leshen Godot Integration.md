# Leshen Godot integration

## Manual control arena restored — 21 November 2026

The separate Godot project now has a playable manual QA scene at `res://scenes/LeshenControlArena.tscn`. It contains one Fire Mage and one manually controlled Leshen across the two Monster AI Arena maps, with no active enemy dummies. Press 1/2 to select an actor, M to change maps, and R to reset. This is a test controller, not autonomous boss AI. The project-side `docs/leshen-control-arena.md` records the actual keys, copied asset names, provisional timing, audio, checks and remaining review.

Leshen's approved current native sheets are now copied to `res://assets/monsters/leshen/` without pixel changes. Their source approvals do not certify their artwork, transitions or combat behavior for production. The following older descriptions of the arena as disabled or the new body sheets as not integrated are historical and superseded by this status. The new scene uses the aligned root-cast derivative, holds its contact pose through the warning and eruption, and uses the separately approved fall transition. All runtime placement, animation joins, effects, art and audio still require live review.

## Current status — body redesign required (21 November 2026)

The user approved [bright-yellow-eye idle V2](<Idle/Leshen Idle Yellow Eye V2 Export.md>) on 21 November 2026. Its source and native export are the visual identity reference for future Leshen actions. The user now requests idle as the only visual reference for the current walk generation, superseding the earlier walk V4 exception. The new V2 exports are review-required for haze, overall color stability, real-time playback and Godot; its GIF preserves native yellow-eye pixels exactly. The superseded walk V4 (historical record removed) files were removed at the user’s request. After watching its GIF, the user accepted the leg movement but reported no body movement; a replacement needs coordinated body motion and separate source approval. Its requested GIF timing is 200 ms per frame after source approval; existing V4 timing is unchanged.

The user requests 200 ms per frame for **all upcoming Leshen action GIFs except idle**, after each source is approved, solely to review the frames. This preview timing does not prescribe or change actual game implementation. Do not retime existing approved files. Future action sources must have no surrounding glow or background halo; use the approved idle as identity and lighting reference without reproducing its haze. Continue the documented automatic generation-review-revision loop while useful progress is possible, reporting unresolved defects and preserving the exact-source approval gate.

The user approved the grand-entrance remake plan: a tall cocoon of Leshen's own folded limbs and moss cloak, the eye lighting during Awaken, unfolding with raised arms in Rise while his feet remain rooted, then settling slowly to idle. Three separate one-shot sheets are planned. The user approved and exported [Awaken V2](<Grand Entrance/Awaken/Leshen Grand Entrance AWAKEN_V2 Export.md>), which remains review-required for apparent scale, eye timing and playback. Its endpoint may serve as Rise's pose/alignment reference, while idle V2 remains the appearance and palette reference. The user permits one generation attempt per sheet; this overrides automatic retries for the new entrance. The former entrance artwork was deleted, and no new phase is integrated. Sound synchronization, phase joins, runtime timing and encounter behavior remain unverified. See the [current visual plan](<../Leshen Visual Design.md>).

The user approved and exported [Rise V2](<Grand Entrance/Rise/Leshen Grand Entrance RISE_V2 Export.md>). At alpha 128 its first frame ends at y222 versus Awaken V2's last at y205 (exclusive native bounds); the Awaken-to-Rise join may visibly jump and needs review. These are visible bounds, not pivots. The user permitted Rise's endpoint as Settle's pose reference. No entrance phase has been integrated.

The user approved and exported [Settle V2](<Grand Entrance/Settle/Leshen Grand Entrance SETTLE_V2 Export.md>), generated from Rise's endpoint and the approved idle. Its final alpha-128 visible bounds are `(52,51,130,220)` versus idle's `(58,63,134,205)`; apparent scale and the final join need review. Arm continuity, Rise-to-Settle, playback, sound and Godot behavior remain unverified; Settle is not integrated.

The planned downward claw now includes a committed forward step and fully extended downward reach, superseding the earlier planted-feet recommendation. Reuse the existing detached claw effect as a candidate; its attachment, timing and layering remain unverified. The visible step does not determine gameplay displacement or attack range. See the [current body action plan](<../Leshen Visual Design.md>).

The user approved and exported [downward claw body V2](<Downward Claw Swipe/Leshen Downward Claw Swipe DOWNWARD_CLAW_SWIPE_V2 Export.md>). Its eight-frame, 200 ms-per-frame GIF is a one-shot review preview, not gameplay timing. Body transitions, anatomy, the separate claw effect's contact and layering, and Godot behavior remain review-required; no arena integration is recorded.

The user approved and exported [grounded scream V3](<Grounded Scream/Leshen Grounded Scream GROUNDED_SCREAM_V3 Export.md>) and [dramatic death V3](<Dramatic Death/Leshen Dramatic Death DRAMATIC_DEATH_V3 Export.md>). Their one-shot GIFs use 200 ms per frame for review only. The scream-to-collapse handoff differs in pose and horizontal bounds; the collapse's later visible bounds are above its initial ground line. Actual attachment, final hold, sound, effect synchronization, runtime playback and Godot integration remain review-required. Do not silently alter approved frames.

The user approved and exported [walk V5](<Move/Leshen Move MOVE_V5 Export.md>), generated using the idle alone. Its eight-frame GIF loops at 200 ms per frame. Leg alternation, ground contact, playback seam, material color consistency and Godot behavior remain review-required; the sprite has not been integrated into the arena. The superseded V4 files were removed.

The user approved and exported [charge V3](<Charge/Leshen Charge CHARGE_V3 Export.md>), generated using the idle alone. Its eight-frame GIF loops at 200 ms per frame. The first-frame visible silhouette is 158 native pixels high versus idle's 142; pose and antlers affect the measurement. Scale, leg alternation, contacts, playback seam, color and Godot behavior remain review-required. Charge V3 has not been integrated into the arena.

The user approved the first generated thorn throw, now exported as [thorn throw V2](<Thorn Throw/Leshen Thorn Throw THORN_THROW_V2 Export.md>). Its eight-frame GIF plays once at 200 ms per frame, with a planned release on frame 5. Its first-frame visible silhouette is 158 native pixels high and ends at y211, versus idle's approximately 142 pixels and y204; these bounds are not pivots. Apparent scale, idle transitions, release-hand alignment, effect color, real-time playback and Godot behavior remain review-required. This action is not yet integrated in the arena.

The user approved [airborne scream rise V2](<Scream Rise/Leshen Scream Rise SCREAM_RISE_V2 Export.md>), exported as eight frames at a one-shot review rate of 200 ms each. Its final pose is the approved transition reference for the scream loop, while idle remains the identity reference. Mid-sequence eyes appear darker; visibility, color, transition, playback and Godot behavior remain review-required. Do not double-apply its drawn vertical movement with gameplay movement.

The user approved [airborne scream loop V2](<Scream Loop/Leshen Scream Loop SCREAM_LOOP_V2 Export.md>), exported as eight frames looping at a 200 ms-per-frame review rate. Rise's final native alpha bounds `(17,25,164,182)` differ from loop frame 1's `(37,43,172,194)`; these include the silhouette and are not pivots. Transition, eye brightness, playback and Godot behavior remain review-required. The approved loop may provide a pose reference for descent.

The user approved [airborne scream descent V4](<Scream Descent/Leshen Scream Descent SCREAM_DESCENT_V4 Export.md>), exported as eight frames playing once at a 200 ms-per-frame review rate. Its entry bounds are `(35,40,173,191)` compared with loop V2's final `(37,43,172,194)`; its last bounds `(54,48,141,214)` differ from idle's `(58,63,134,205)`. These are silhouette bounds, not pivots. Apparent scale, both joins, eye/color consistency, real-time playback, sound timing and Godot behavior remain review-required. Do not apply the drawn vertical motion twice.

The user approved and exported [jump V3](<Jump/Leshen Jump JUMP_V3 Export.md>), an eight-frame one-shot at 200 ms per frame. The separately approved [fall transition V1](<Fall/Leshen Fall FALL_V1 Export.md>) also plays once at 200 ms per frame. The planned final-pose hold, early-landing interruption and user-requested in-game join correction are not implemented or tested. Limbs, local vertical movement, colors, timing, entry, physics and Godot behavior remain review-required. Jump V3 frame 8 was the scoped pose/alignment reference; idle V2 remains the appearance reference.

The revised root-cast plan calls for a planted two-arm raise followed by a crouch and both hands digging into the ground, with the contact pose held throughout the simultaneous root eruptions and retraction. The user approved and exported the [12-frame cast V2](<Root Cast/Leshen Root Cast ROOT_CAST_V2 Export.md>), then requested aligned native and GIF derivatives to correct leftward foot drift. The aligned derivatives are current review candidates; the superseded unaligned sheet and GIF were removed; the original source remains. They remain review-required for scale, hand contact, recovery, color and playback. The proposed game-controlled hold on frame 7 is not implemented; the review GIF alone does not demonstrate the hold or prescribe runtime timing. Separate crack warnings appear at multiple valid ground positions on both sides. The existing AoE attack sound is the selected audio candidate; no scream is added. Reuse the preserved warning V2 and eruption V1 only after reviewing their terrain alignment, timing and readability. Exact target count, positions, warning duration, audio synchronization, terrain occlusion and gameplay rules remain undecided. The user limits root-cast work to one generation attempt per sheet. Cast V2 is not integrated in Godot. See the [visual design](<../Leshen Visual Design.md>) and [attack design](<../Leshen Attack Design.md>).

Walk and charge are continuous movement loops: begin with a stride already in progress, not an idle pose, and check each adjacent phase and the final-to-first seam. Idle remains the appearance reference; check transitions to and from idle separately. Other actions keep their existing idle-matching rules.

The original idle was recovered exactly, then its source, native sheet, GIF and Godot copy were deleted at the user's request. The remaining old body-action sets and portrait remain deleted. The bright-yellow-eye V2 is the sole current visual reference.

The original idle files and historical export record were removed. Use the approved bright-yellow-eye V2 source and its matching native sheet as the current visual identity reference. Its recorded 142-pixel visible first-frame height, 192 x 248 cell and 150 ms GIF timing describe the recovered artwork; they are not blanket instructions to rescale future poses. V2 contains translucent haze and still needs real-time playback review. The user now requests no additional visual reference for the current walk revision; do not add website or other character images. Written design and technical contracts still apply.

The Stage 1 boss concept and selected action roles remain in the [visual design](<../Leshen Visual Design.md>) and [attack design](<../Leshen Attack Design.md>). Retain 192 x 248 body cells, 64 x 64 detached-effect cells and the user's 140-native-pixel gameplay jump target. No other body action is currently exported. Future tweaks or actions require a separately requested generation and exact-source approval before replacing or exporting artwork.

### Preserved standalone effects

All body-free effect source images, native sheets and GIFs remain unchanged with their previous review status: [claw accent](<Effects/Downward Claw/Downward Claw V1 Export.md>), [branch flight](<Effects/Thorn Branch Flight/Thorn Branch Flight V1 Export.md>), [embedded branch V2](<Effects/Embedded Thorn Branch/Embedded Thorn Branch V2 Export.md>) and retained V1, [root warning V2](<Effects/Root Warning/Root Warning V2 Export.md>), [root eruption V1](<Effects/Root Eruption/Root Eruption V1 Export.md>), charge, scream and death debris, and entrance leaves. See the [effects review](<Effects/Leshen Phase 2 Effects Review.md>) and [additional effects record](<Effects/Leshen Additional Effects V1 Export.md>). Recheck their colors, scale, anchors, timing and transitions against V2 idle and separately approved actions. The reset does not authorize changes to these effects.

### Preserved sounds

The user likes the existing sounds. All source recordings and Godot copies remain unchanged, including the three entrance clips and the existing action, scream, death and impact recordings. Their playback timing and mapping must be rechecked once new action animations exist. Footsteps, jump, landing and charge remain intentionally silent; boss music is unassigned. No new sound work is requested by this reset.

### Godot scene status

The separate `res://scenes/LeshenControlArena.tscn` retains both maps and Fire Mage. Leshen remains unavailable in this scene, and `2` cannot select an invisible or placeholder character; restoring the asset has not re-enabled the controller. `M` switches maps and `R` resets. The former Leshen comparison sprite was removed from `Main.tscn`; the Warrior encounter QA portrait area is empty. This is not an autonomous boss encounter. See `C:/Dev/ITSD85-Game/itsd-85-game/docs/leshen-control-arena.md` for current scene controls and validation.

### Next artwork step

The user approved the brighter-yellow-eye, no-leather idle V2, walk V5, charge V3 and thorn throw V2. Preserve the current approved sets; the new exports need playback and integration review. The old idle files were deleted at the user's request.

## Historical integration record — superseded and deleted assets

Everything in the section below is preserved as history. Prior approval claims, links to body artwork, idle-reference instructions and former scene behavior are superseded by the current status above. Those body files and the portrait have been deleted; the earlier descriptions do not authorize restoration.

<details>
<summary>Show superseded integration history</summary>

# Leshen Godot integration

## Manual Godot test scene (21 November 2026)

The separate Godot project now has `scenes/LeshenControlArena.tscn`, a manual two-map QA scene with one Fire Mage and one controllable Leshen. Keys 1 and 2 select the active character; M changes maps. The inactive character remains a damageable target. The scene includes provisional claw, straight branch, warned root cast, charge, jump, airborne and grounded scream, entrance and defeat previews. The jump measured 280.1 scene units, approximately 140 native pixels at the scene's 2x scale, in headless tests on both maps. Combat values, collider and action cues are test-only. See `C:/Dev/ITSD85-Game/itsd-85-game/docs/leshen-control-arena.md` for controls, checks, candidate sound mapping and remaining limitations. This manual scene does not implement a production boss encounter or autonomous Leshen AI, and does not clear the artwork's review-required status. Audio listening, full traversal and comprehensive real-time transition review remain open.

The user-approved idle, walk, charge and jump sources are exported but **review required**. Read the [visual plan](<../Leshen Visual Design.md>), [attack plan](<../Leshen Attack Design.md>) and [monster integration guide](<../../Monster Godot Integration Guide.md>) before implementation. Workspace paths are not Godot `res://` paths.

The user approved the latest walk and charge sources on 14 November. Their source, native sheets and GIFs were saved, and superseded walk and charge files were removed at the user's request. The new exports remain review-required.

The approved walk, charge, jump, downward claw, thorn throw, root cast, airborne scream and dramatic death exports remain **review required**: inspection at native scale shows a persistent translucent background haze, the eye is too small to confidently verify in every pose, and leg alternation remains uncertain. Real-time playback, transitions and Godot runtime remain untested.

The [15 November consistency review](<../Leshen Consistency Review.md>) compares every available body sheet against the idle, identifies a substantial descent-to-idle discrepancy and records preliminary color-screening limits. Use the idle as the identity, palette and scale baseline for future corrections and effects. The [Phase 1 body and entrance review](<Leshen Phase 1 Body Review.md>) and [Phase 2 effects review](<Effects/Leshen Phase 2 Effects Review.md>) record more recent still-frame findings. Both phases remain in progress; follow the [three-phase correction plan](<Leshen Three-Phase Correction Plan.md>) and retain all open playback, attachment, color and runtime checks.

The user approved scream descent V2 on 16 November, then requested its removal and regeneration because the transition was still misaligned. The V2 files were removed; its historical review (historical record removed) remains. The original descent was subsequently removed at the user’s request.

The user approved scream descent V3 (historical record removed) on 16 November. The exported source remains **review required**, with the idle endpoint offset, haze and exact color consistency unresolved. V3 is now the remaining descent set after the user requested deletion of the original; it is still not production-ready.

The user approved a separate grounded scream V2 source on 15 November. Its source, native sheet and GIF export record (historical record removed) are **review required**: idle material-color accuracy and transitions remain unverified. The user requested removal of the older set on 18 November; V2 is the remaining set but has not passed review. No other correction preview was approved by this action.

The user separately approved the root effect sources. Warning V1 was difficult to see on dark terrain; its assets and historical export record were removed at the user’s request. The approved [warning V2 export](<Effects/Root Warning/Root Warning V2 Export.md>) is more visible on tested synthetic backgrounds but remains **review required** for actual terrain, alignment and playback. The [eruption V1 export](<Effects/Root Eruption/Root Eruption V1 Export.md>) remains **review required** for color, playback and alignment. Each uses 64 x 64 frames; the warning plays once and should hold its last frame until the eruption starts, while the eruption plays once. Exact anchors, terrain and body synchronization, and Godot behavior remain unverified.

The approved [thorn branch flight V1](<Effects/Thorn Branch Flight/Thorn Branch Flight V1 Export.md>) and [downward claw accent V1](<Effects/Downward Claw/Downward Claw V1 Export.md>) are exported and **review required**. The branch has four looping frames; the claw accent has eight one-shot frames, including a transparent final frame. Their provisional GIF timing is 100 ms per frame. Release-hand alignment, body layering, color matching, real-time playback and Godot behavior have not been tested. The user also approved and exported five [impact and debris effects](<Effects/Leshen Additional Effects V1 Export.md>); all remain **review required**.

The airborne sequence plays rise once, loops the sustained scream, then plays descent once before idle. The death sequence plays the grounded scream once, then plays the silent collapse once. Each approved export contains eight 192 x 248 frames at a provisional 120 ms per frame. Review the airborne transitions before use: the visible lower bound moves from y184 at the end of rise to y213 at loop entry, and the V3 descent ends at y210 versus idle at about y206; the removed original ended at y220. These are visible bounds, not pivots. See the [visual plan](<../Leshen Visual Design.md>) for the intended poses.

| Approved source | Review-required native sheet | Export record |
| --- | --- | --- |
| Revised jump 3 | [PNG](<Jump/RENDERED_LESHEN_JUMP_V2.png>) | record (historical record removed) |
| Downward claw 4 | [PNG](<Downward Claw Swipe/RENDERED_LESHEN_DOWNWARD_CLAW_SWIPE.png>) | record (historical record removed) |
| Thorn throw 5 | [PNG](<Thorn Throw/RENDERED_LESHEN_THORN_THROW.png>) | record (historical record removed) |
| Root cast 6 | [PNG](<Root Cast/RENDERED_LESHEN_ROOT_CAST.png>) | record (historical record removed) |
| Airborne rise | [PNG](<Scream Rise/RENDERED_LESHEN_SCREAM_RISE.png>) | record (historical record removed) |
| Airborne loop | [PNG](<Scream Loop/RENDERED_LESHEN_SCREAM_LOOP.png>) | record (historical record removed) |
| Airborne descent V3 | [PNG](<Scream Descent/RENDERED_LESHEN_SCREAM_DESCENT_V3.png>) | record (historical record removed) |
| Grounded scream V2 | [PNG](<Grounded Scream/RENDERED_LESHEN_GROUNDED_SCREAM_V2.png>) | record (historical record removed) |
| Silent dramatic death | [PNG](<Dramatic Death/RENDERED_LESHEN_DRAMATIC_DEATH_V2.png>) | record (historical record removed) |

| Action | Native sheet | Playback | Record |
| --- | --- | --- | --- |
| Idle | [PNG](<Idle/RENDERED_LESHEN_IDLE.png>) | Eight 192 x 248 frames, indices 0-7; GIF preview loops at 150 ms per frame, provisional. | Idle export (historical record removed) |
| Walk | [PNG](<Move/RENDERED_LESHEN_MOVE_V3.png>) | Eight frames; GIF loops at 100 ms per frame, provisional. | Walk export (historical record removed) |
| Charge | [PNG](<Charge/RENDERED_LESHEN_CHARGE_V2.png>) | Eight frames; GIF loops at 100 ms per frame, provisional. | Charge export (historical record removed) |
| Jump V2 | [PNG](<Jump/RENDERED_LESHEN_JUMP_V2.png>) | Eight frames; GIF plays once at 100 ms per frame, provisional. | Jump export (historical record removed) |

The latest walk and charge have eight distinct native frames each, but that does not establish a smooth cycle. A jump pose may visibly rise within the cell; check against physics-driven movement. Physics and gameplay own motion; charge, jump and attack transitions need verified assets and runtime rules. Idle's occupied height is about 142 pixels at alpha >=128; its bounds are not a foot pivot. Review loop motion, transparency, appearance beside the player, anchors and Godot behavior. The idle has been displayed beside the Paladin in a Godot comparison scene, but that visual preview does not validate enemy gameplay, transitions or the other actions.

## Encounter and combat handoff

Leshen is the **Stage 1 boss**, not one of the ten regular enemies. The stage controller starts its boss encounter after the ordinary waves under the actual game rules. Route its selected entrance sequence into idle; the appearance must use Leshen's own entrance rather than the ordinary monsters' fade-and-leaf effect. Boss entry trigger, player control, targetability and attack activation during the entrance are not yet selected; do not apply the regular-monster fade activation rule automatically. The entrance remains review-required and is not implemented as a boss scene.

| Action / component | Event ownership and presentation |
| --- | --- |
| Idle, walk, charge, jump | Select the existing body sheets in the table above. Gameplay controls movement, facing, gravity and ground contact. Charge is a separate occasional mobility action, not an extra attack or an implied impact. Jump uses the recorded source; hold or transition based on actual airborne/landing behavior. |
| Downward claw | The authoritative attack has an anticipation, downward swing and recovery. The approved [claw accent](<Effects/Downward Claw/RENDERED_LESHEN_CLAW_SWIPE_V1.png>) is eight 64 x 64 frames, one-shot at a provisional 100 ms/frame; attach and time it against the actual hand. It is decorative and creates no extra hit. |
| Thorn throw | Spawn one independent gameplay branch at the validated release event. The approved [branch flight](<Effects/Thorn Branch Flight/RENDERED_LESHEN_BRANCH_FLIGHT_V1.png>) has four 64 x 64 frames, looping at a provisional 100 ms/frame. Gameplay controls path, collision and expiry. The [embedded impact](<Effects/Embedded Thorn Branch/RENDERED_LESHEN_BRANCH_IMPACT_V1.png>) is an approved-source review candidate; its scale and attachment need review. |
| Root cast | Place warnings at actual selected valid ground locations. The [warning V2 sheet](<Effects/Root Warning/RENDERED_LESHEN_ROOT_WARNING_V2.png>) has four 64 x 64 frames, once at provisional 100 ms/frame; hold its last frame until that location's eruption. The [eruption V1 sheet](<Effects/Root Eruption/RENDERED_LESHEN_ROOT_ERUPTION_V1.png>) has eight 64 x 64 frames, once at provisional 100 ms/frame. V1 warning assets were removed at the user’s request. Terrain alignment, occurrence count, warning time and damage rules remain unverified. A visual instance does not add an independent hit. |
| Airborne scream | Play rise once, sustain the separate scream loop while the actual state requires it, then descent once; compare transition poses and anchors. Its gameplay trigger, movement, duration and any damage or status are undecided. |
| Defeat | On confirmed boss defeat, stop or resolve attacks according to the selected interruption policy and count the defeat once. Play the selected grounded scream, then the silent dramatic collapse. The V2 grounded scream is the remaining approved-source review candidate; its earlier version was removed at the user’s request. Corpse, sound tails and remaining projectile behavior need decisions. |

Attack selection, cooldown, numerical damage, health, collision, reach, multi-target hit rules, status resistance, facing lock and interruption remain to be chosen and tested. The game owns target eligibility and attack-instance deduplication. Animation, effects and audio are presentation of authoritative events; they do not themselves deal damage or signal another wave clear. Root warning/eruption positions and the held/released branch must be checked against the actual arena and body animation.

The user approved [airborne scream debris V2](<Effects/Airborne Scream Debris/Airborne Scream Debris V2 Export.md>) on 16 November. Its source and exports remain **review required**: the upper leaf barely descends, the final frame needs a separate fade, and exact colors and playback are unverified. The older V1 assets were removed at the user’s request; V2 remains review-required.

The user approved [embedded thorn branch V2](<Effects/Embedded Thorn Branch/Embedded Thorn Branch V2 Export.md>) on 18 November. The source and native/GIF exports are **review required**: width appears closer to flight, but exact color, contact anchoring and playback remain unverified. V1 remains listed until V2 passes review; the final-frame fade requires separate implementation.

### Impact and debris handoff

The following approved-source exports are **review required**. Each native sheet has eight horizontal 64 x 64 cells, indices 0–7; its GIF plays once at a provisional 100 ms/frame. The lifecycle below is planned, not implemented. Use the linked [export record](<Effects/Leshen Additional Effects V1 Export.md>) for source and GIF paths, measurements and checks. Workspace paths are not Godot `res://` paths.

| Effect | Review-required native sheet | Known limitation |
| --- | --- | --- |
| Embedded branch | [PNG](<Effects/Embedded Thorn Branch/RENDERED_LESHEN_BRANCH_IMPACT_V1.png>) | Last frame holds; fade requires separate opacity control. The branch is shorter than the flight envelope; check continuity. |
| Charge debris | [PNG](<Effects/Charge Debris/RENDERED_LESHEN_CHARGE_DEBRIS_V1.png>) | Native PNG retains faint later frames; GIF alpha threshold removes frames 6 and 7. |
| Airborne scream debris V2 | [PNG](<Effects/Airborne Scream Debris/RENDERED_LESHEN_SCREAM_DEBRIS_V2.png>) | Separate opacity fade required. The upper leaf barely descends; individual trajectories, colors and playback remain under review. |
| Death debris | [PNG](<Effects/Death Debris/RENDERED_LESHEN_DEATH_DEBRIS_V1.png>) | Check the scatter against actual body contact and terrain. |
| Entrance leaves | [PNG](<Effects/Entrance Leaves/RENDERED_LESHEN_ENTRANCE_LEAVES_V1.png>) | Optional; check placement and timing against the entrance. |

| Visual | Planned trigger and lifecycle |
| --- | --- |
| Embedded thorn branch | On the authoritative projectile collision, attach the visible branch to the struck target or terrain. Follow a moving target, hold briefly and fade, then clean up; do not create a second damage event. The approved source holds its colors; drive the visual's opacity separately. |
| Charge dust and leaves | Emit small independent world-space effects behind the moving feet while charge is active. Stop new emission when charge ends; existing instances finish and clean up. Charge is not automatically damaging. |
| Airborne scream debris | Start emitting sparse leaves and bark during ascent, continue while the airborne scream is sustained, and stop before descent. Existing instances finish independently. The V2 source holds visible pieces; fade their opacity separately. Its upper leaf barely descends and requires review. No damage or status is implied. |
| Death debris | Spawn a restrained, one-shot scatter at the actual body-collapse ground contact, then let it finish and clean up. Do not create an additional hit or defeat event. |
| Entrance leaves | Optionally emit loose leaves during the selected awakening or rise motion, then let existing instances finish. This remains a separate visual from the entrance body and does not determine targetability or encounter activation. |

Review visual contact, layering, facing, interruption, particle density and cleanup against the actual approved assets and arena. Each precomposed debris sheet is one visual instance; it does not make its individual leaf and bark shapes independently controllable. Actual event markers, fade durations and Godot runtime behavior remain unverified.

The user supplied three entrance sounds: [Awaken](<../../../sounds/Enemies/Elite/Entrance Awaken.wav>) (2.613 s), [Rise](<../../../sounds/Enemies/Elite/Entrance Rise.wav>) (4.043 s), and [Settle](<../../../sounds/Enemies/Elite/Entrance Settle.wav>) (2.286 s). Their names correspond to the three entrance phases. Awaken and Settle were converted losslessly from FLAC to PCM WAV; their originals are archived under `sounds/old/Enemies/Elite/`. Preserve the clips and test their onset, overlap, tails and synchronization against the actual entrance; the sound durations differ from the provisional animation previews. Seven other WAV candidates exist under [sounds/Enemies/Elite](<../../../sounds/Enemies/Elite/>): AOE Attack, Claw Attack, Death, Impact all attacks, Ranged Attack, Scream Ground and Scream. Their names do not establish selected assignments or event timing; audition and resolve each role before connecting it. The user selected silence for footsteps, jump, landing and charge. Boss music remains unassigned. Route audio from actual events, distinguish misses from confirmed hits, and test interruption, ownership, tails and cleanup; sound must not create damage. These workspace links are not imported `res://` paths. No audio audition, playback or combat event hookup is established here.

Before calling the boss implementation ready, test entrance-to-idle, idle/movement/jump transitions, each attack's warning/active/recovery, ground placement, branch release and collisions, interruption/defeat, root warning hold, audio ownership, scene cleanup, pause/retry and host/client synchronization. Test all review-required artwork and visual joins at actual size and playback; do not silently repaint or resize. The current Godot comparison scene shows the idle only and does not implement this encounter.

## Grand entrance (15 November 2026)

The user approved and exported the three entrance sources. Play **Awaken → Rise → Settle → idle** once as the planned sequence; the GIF preview uses eight 192 x 248 frames per phase at an average 8 FPS, provisional. The actual event trigger and gameplay behavior remain undecided. All three native sheets and GIFs are **review required**: the eye is already lit at the opening, pose and registration differences remain at the joins, alpha haze is visible, and smooth playback, color consistency and Godot behavior have not been tested. Do not silently repair or resize approved frames.

| Phase | Native sheet | GIF preview |
| --- | --- | --- |
| Awaken | [PNG](<Grand Entrance/Awaken/RENDERED_LESHEN_GRAND_ENTRANCE_AWAKEN.png>) | [GIF](<Grand Entrance/Awaken/ANIMATE_LESHEN_GRAND_ENTRANCE_AWAKEN.gif>) |
| Rise | [PNG](<Grand Entrance/Rise/RENDERED_LESHEN_GRAND_ENTRANCE_RISE.png>) | [GIF](<Grand Entrance/Rise/ANIMATE_LESHEN_GRAND_ENTRANCE_RISE.gif>) |
| Settle | [PNG](<Grand Entrance/Settle/RENDERED_LESHEN_GRAND_ENTRANCE_SETTLE.png>) | [GIF](<Grand Entrance/Settle/ANIMATE_LESHEN_GRAND_ENTRANCE_SETTLE.gif>) |

The historical export record for the removed entrance files was deleted. Paths here are workspace-relative, not Godot `res://` paths. Use the approved idle as identity and scale reference; review the three joins at common scale, plus interruption and playback, before integration. The three entrance sounds are listed above; their synchronization and Godot implementation remain unverified.

## Locomotion loop continuity (14 November 2026)

For future or revised looping movement, walking, running, blocking walks and recurring charge cycles, use distinct successive phases throughout the loop: do not copy the first pose as the final frame. The final pose should advance smoothly into the first at the same direction and cadence. For legged creatures, track each anatomical leg across contacts, support, lift and swing; alternate the leading leg and maintain believable foot contact, including across the seam. Adapt the principle to multi-legged, hovering and other locomotion without inventing legs. Keep an anchor and scale appropriate to the action. Inspect the actual loop for several repetitions at its intended speed; frame uniqueness alone does not establish smooth motion. Review existing loops as candidates for later fixes without modifying approved pixels, playback or registrations until a separately approved revision passes its checks. One-shot moves and intentional holds follow their own lifecycle.

</details>
