# Moss Monster AI and Vine Snare — arena QA plan

**Status:** Gameplay recommendations approved with revised speed and cooldown. Implementation remains pending. No new artwork is authorized.

## Existing resources and established visual

Arena key 9 currently uses a manual attack preview. The lineup contains eight idle frames at 150 ms, eight move frames at 100 ms, twelve attack frames at 100 ms, nine death frames at 100 ms, and eight jump frames at 100 ms. Existing provisional action scales and colors are in Forest Monster QA. The roster uses a 69-native-pixel target height, 1.5 times Fire Mage. Attack uses the selected V3-derived body and a separate eight-frame vine effect; idle, attack, impact and death audio are mapped in the project.

The user previously specified that the vine appears in place at the tip of the fully extended finger, not from the hand early or tracking it during retraction. Forest Monster QA spawns the vine on body frame 7 (zero-based), and leaves it world-positioned. Preserve this behavior and review the actual effect anchor, both facings, scale and frame timing in live gameplay. The vine export and action transitions remain review-required. Do not change approved assets.

## Approved first QA design

- A slow midrange controller: 90 scene units/s (50% of Fire Mage), 50 QA HP, the shared six-tile forward / two-tile nearby awareness, living-player eligibility, last-seen investigation and damage-source alert. Use 70-native-pixel jump and prototype terrain traversal with collision-size-aware checks. Large-body pathing and Map 2 remain incomplete.
- Approach a detected player, stop within vine trigger range and face them. Recommend a subtle 0.3-second warning, then commit the 1.2-second body animation and facing. Spawn the existing vine at the extended finger on body frame 7; do not rotate or chase the target once committed. Begin a six-second cooldown after animation finishes.
- Recommend a narrow forward lash, rather than a wide invisible rectangle. Start with a 3-native-tile maximum reach and 0.45-tile width from the fingertip, subject to matching the existing effect's visible footprint. A trigger of half that forward reach is a proposal; player collider edges count. Solid walls stop the strike and each eligible player can be hit once per attack.
- Propose 11 QA damage and a 0.55-second root. Root blocks player movement, jumping and dash but allows attacks and other skills; gravity and external knockback remain active. After root ends grant 2.5 seconds of root reapplication protection; further hits during protection still deal damage. Do not invent pull or stun.
- Root needs a clear player-attached indicator. A suitable nature root effect has not been approved; propose a temporary existing Rogue root indicator in the arena only, after confirming its source and suitability, or a simple QA label until a final visual is chosen. Remove it on expiry, down/ghost, reset and map switch.
- Play idle, attack and death sounds at their events, and impact only on a confirmed valid hit. A miss still shows the vine. Death before the vine release cancels the attack; existing target root ends by its own lifecycle after a hit. Multiplayer authority is future work.

## Checks after approval

Test both directions, fingertip anchor at frame 7 and fixed world placement during hand retraction, projectile/strike extent vs visible vine, target hitbox edge, walls, misses, one hit per target, warning, cooldown, damage and sound. Test root movement restriction while attacks remain usable, gravity/knockback, immunity, down/ghost and reset. Check 50 HP and death interruptions, both maps, pits, platforms and large-body jump; inspect visuals and listen to audio. The reach, size, root indicator and timings are QA proposals, not final balance.

## Initial arena implementation

Key 9 uses Moss Monster AI at 90 scene units/s with existing animations, frame-7 fixed-world vine placement, 11 QA damage, 0.55-second root, 2.5-second immunity and six-second cooldown. Root has a temporary label and is applied to the arena Fire Mage. Crouch-dodge is deferred by user direction. Headless checks confirmed a hit, active root, movement restriction and immunity. The current root correction restores player horizontal position after normal movement; interactions with collision, external knockback, touch controls and midair jump need further work and verification. Vine art-to-hitbox extent, terrain occlusion, other targets, audio and navigation across both maps also require live testing. No artwork was changed.


Vine effect now plays at 13 FPS (1.3x the previous 10 FPS) and spawns 5 native pixels higher. Moss pauses on extended-hand attack frame 7 until the vine finishes, then resumes body recovery; the six-second cooldown follows completion. The damage window remains the first 0.3 seconds of the vine, not the full visual hold. Headless tests verified hit/root, hold, world-space vine, resume and cooldown; live visual alignment remains unverified.


Vine effect was raised another 4 native pixels, for 9 total above its earlier position. Headless synchronization passed; live alignment remains unverified.


Moss body/receiving collision uses the inherited 63x63-native-pixel rectangle. A hand rectangle and vine rectangle now share one hit record per target; either deals 11 damage and applies root during the active window. The inherited large-body jump and one-way drop-return logic passed headless Map 1 block and pit tests, although the precise reported live position was not reproduced. The firewall jump-clearance query now samples the actual body offset instead of Treant's. Headless hand/root and no-double-hit tests passed with a resource warning on shutdown; visual hitbox placement and other routes remain unverified.


Vine artwork is now stretched 1.3x horizontally around its fingertip origin, without changing its vertical scale. Vine hit reach is multiplied by 1.3; hand and vine remain separate damage regions with one shared hit record. The single attack trigger rectangle spans 75% of their combined forward length. Headless hit, root and animation synchronization tests passed; live effect-to-hitbox alignment and both facing directions remain unverified. The hand test emitted resource-in-use shutdown warnings.


Correction: the earlier 384-scene-unit vine hit range was an unmeasured design proposal and greatly exceeded the visible sprite. The revised reach uses the sheet's widest visible frame from x=3 to x=60 (57 source pixels), multiplied by the actual effect scale and 1.3 horizontal stretch. The trigger remains 75% of the combined hand and measured vine range. Headless hit/root tests passed; live range and mirroring still require visual checking. One test emitted shutdown resource warnings.


Moss attack body plays at 1.4x, vine at 1.2x its prior 13 FPS (15.6 FPS), and cooldown is 3 seconds after recovery. During the held pose the vine hit length follows the visible x-extent of each source frame; the hand remains a separate hit region with shared hit tracking. Headless checks confirmed no early hit before the vine reaches a target, hit at extension, body synchronization and root; some tests reported shutdown resource warnings. Live visual fit and both facing directions remain unverified.


Moss death playback is 0.5x original. Vine playback is 1.6x its original 10 FPS (16 FPS), replacing the earlier 15.6 FPS. Headless death and vine synchronization checks passed; the death test reported shutdown resource warnings.


Vine playback is now 1.8x original, or 18 FPS, superseding 16 FPS. Headless synchronization passed.


Attack initiation now requires player feet within 48 scene units vertically of the monster, preventing attacks at a full higher platform. Existing platform traversal then pursues the elevated target. A headless Map 1 ledge scenario verified both Troll and Moss reached the higher one-way platform without early attack; same-level combat tests passed. Other positions and Map 2 remain unverified.



**21 November update:** Moss root lasts 2 seconds, replacing the earlier 0.55-second QA duration. The 2.5-second post-root immunity remains. Headless root restriction, expiry and immunity checks passed; shutdown reported resources still in use. Live gameplay remains unverified.
