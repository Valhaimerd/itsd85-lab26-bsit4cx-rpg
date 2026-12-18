# Set 1 Boss

Open `res://scenes/qa/monsters/boss/set1/set1boss.tscn` and run the current scene. It uses the two Set 1 maps with one Fire Mage and one Leshen. Stage 1 and the arena share the boss controller and its sensing, attack contact, and pursuit rules. The arena shows the full fight from either control view. The maps retain their own terrain and spawn points. The dated tuning and verification notes below describe earlier builds.

## Controls

- `1` selects Fire Mage and `2` selects Leshen. The inactive actor remains a damageable, gravity-driven target. Fire Mage's skill effects and cooldowns continue while Leshen is controlled.
- `M`: change map and reset both actors; `R`: reset both actors on the current map. The selected actor is retained.
- **3** toggles half or full health for phase tests. **4** toggles autonomous AI. **5** cycles the official Stage 1 scenarios and resets both actors. AI starts off.
- Leshen: `A/D` move, `W` jump, `P` plus `A/D` charge, `J` claw, `K` branch, `L` root cast, `I` airborne scream (rise, 1.5-second loop, descent), `G` grounded scream, `B` grand entrance, and `H` defeat preview.
- Fire Mage retains its QA movement, attack, dash and Z/X/C/V skills. Arena-reserved keys suppress the fixture's conflicting debug controls.

Leshen starts in Dim at 600 HP, with 14 claw, 10 thorn, and 20 root damage. Dark and Pitch Black use the same HP, damage scaling, and half-health phase threshold as Stage 1. Manual and autonomous Root Eruption place warnings on eligible terrain. Each cluster's hitbox follows its eruption frames. Damage and the two-second root require spike contact and apply at most once per player per cast. The entrance blocks damage and AI until Settle completes. Autonomous pursuit activates after 30 seconds and refreshes the sampled player position every 10 seconds. Projectile flight and emitted effects continue after a control switch. Reset removes them.

The controller copies 16 current, approved native body sheets into `res://assets/monsters/leshen/`, with 192 x 248 body cells and unchanged pixels. It uses idle V2, walk V5, charge V3, jump V3, fall V1, claw V2, throw V2, aligned root cast V2, scream rise/loop V2 and descent V4, grounded scream and death V3, and entrance awaken/rise/settle V2. Existing 64 x 64 effect sheets are separate. Jump, fall, claw, thorn throw and root cast run at their restored 1.0x rate of 15 FPS. Walk and grounded scream use 7.5 FPS (0.5x its original 15 FPS). Other body actions remain at 10.5 FPS and idle at approximately 4.67 FPS (70% of their previous rates). Detached Leshen effects and the branch flight loop also use 70% of their previous animation rates. The root-cast contact pose still holds through the separate warning and eruption timers. These runtime rates are provisional; review GIF timing and artwork files remain unchanged. Audio alignment and action readability at the new rates need live review.

The selected AoE sound, three named entrance sounds, claw, ranged and scream recordings are connected as provisional cues. The airborne Scream.wav cue uses a 1.7x amplitude multiplier (about +4.61 dB); the grounded scream sound is unchanged. The converted impact candidate plays on confirmed damage, not misses. The defeat uses the grounded scream followed by a silent collapse; the separate death recording remains unassigned. Footsteps play only during grounded charge at provisional 0.34-second intervals, with 2.0x original amplitude; ordinary walking is silent. Jump, landing and charge have no separate cues. Boss music is unassigned. These sounds have not been auditioned or synchronized during live playback.

## Provisional action registration

For in-arena review, walk and jump use 96%, fall uses 90%, thorn throw uses 90%, charge uses 80.75%, root cast uses 93.5%, and all three grand-entrance phases use 85% of the idle display scale. Entrance phase registration is based on visible lower bounds, not confirmed foot pivots; the phase joins and cocoon proportions need live review. Scream rise and loop use 95%, and descent uses 90%, of idle display scale; this is a compromise between the previous 100% and 90% trials and needs live review. The loop has a scene offset toward the rise endpoint; descent begins with that offset and interpolates to its idle landing registration. These offsets are based on visual bounds, not verified anatomical pivots, and the joins need playback review in both directions. Descent alone uses a scene shader to discard pixels with alpha below 32/255, removing the measured low-alpha near-white layer without changing the PNG. Fine transparent edges and the visual join still require live review. These action scales are constant within each sheet. Their vertical registrations use visible bounds as provisional alignment, not verified anatomical pivots. This is not a verified anatomical pivot, and charge pose may affect silhouette measurements. Nearest filtering remains enabled, although non-integer display scaling can yield uneven pixel widths. The approved PNGs, frame order and playback are unchanged. Check attack hand/effect placement, ground contact, charge seam and transitions live. Claw retains its original scale; the fall uses a gradual scene-only vertical offset from -168.075 to -196.2 scene units, plus a horizontal offset that eases to zero, to bring its initial head position closer to jump frame 8 and keep its final lower bound at the ground. These bounds are not anatomical pivots; jump-to-fall and landing transitions need visual review. The death animation uses scene-only per-frame vertical offsets to place its later collapse frames near the ground, including a 28 scene-unit adjustment between frames 4 and 5; this may create a visible jump and must be reviewed during playback. Check the rise-to-loop and descent-to-idle joins and the collapse contact in motion. No palette correction has been applied, and color consistency remains unverified.

## Verification and limits

On 21 November 2026, `res://tests/leshen_control_arena.gd` passed headlessly on Godot 4.7.2. It checked both actors, removal of enemy dummies, selection, Fire Mage and ongoing damage to Leshen, claw and branch damage, a branch surviving a control switch, root warning/hold/recovery and single damage, held-attack gating, map change, reset, map-2 movement, entrance and defeat state transitions, and a 280.0 scene-unit jump apex (140 native pixels at 2x). `arena_remade_map.gd`, `fire_phase2_behavior.gd`, and `fire_mage_visual_combat.gd` passed; the last reported resource-in-use warnings on shutdown. The separate existing `monster_arena_map_switch.gd` failed because it expects no map-2 route graph, while the unchanged shared arena builder currently builds route graphs for both maps.

The scene was launched in the Godot editor: both characters were visible on both maps, selection and map switching were observed, and a root cast reduced Fire Mage's displayed health on map 1. A full live animation, audio and playability review was not completed. In particular, check sprite anchors, haze, animation joins, hand and projectile alignment, effects, sound tails, collider fit, one-way platforms and narrow pits in both maps. The tall collider may prevent traversal; no universal traversal is claimed. The named artwork remains review-required. Gameplay and visual integration do not change source approval or silently repair artwork.

The descent timing was adjusted so the final pose arrives at the takeoff ground height instead of hovering until idle. The headless check measures the final pose using its visible lower bound; this is not an anatomical pivot, and visual playback remains to be reviewed.

Jump plays through before fall begins when Leshen remains airborne; if jump finishes while still rising, its final pose holds until descent. Landing interrupts either airborne animation and restores grounded locomotion. Physics continues independently of animation.

Grounded scream applies a progressive scene-only registration ending at 22 scene units horizontally (mirrored by facing) and 2 units upward, based on its final visible bounds compared with idle. It also affects the grounded scream before death. The transition and foot contact require visual review; source art remains unchanged.

Airborne scream rise, loop and descent share a 15.4-scene-unit backward offset, mirrored by facing, based on the average visible pixels near the idle and descent feet. Existing relative phase offsets and vertical lift are retained; the transition requires visual review.

Walk movement speed is 250 scene units per second. Charge retains its 1.65x multiplier for 412.5 scene units per second. Charge debris is positioned 16 scene units lower based on its visible groundward bounds. Footstep synchronization and dust alignment need live review.

The branch is released from a provisional hand-relative point (88 horizontal, -180 vertical scene units) and travels straight toward the Fire Mage position sampled at release. The path does not home. Hand attachment, trajectory and effect alignment need visual review.

Leshen has a provisional four-rectangle damage area based on the user-marked head, torso and legs, mirrored with facing and separate from the terrain collider. Projectile raycasts can hit this area, but Fire Mage QA area and melee routines still use broad bounding or distance checks rather than the exact union; per-pose fit and all combat paths require further work and live review.

Claw damage uses a provisional mirrored four-point area following the user-marked reach, checked once against the Fire Mage collider. The claw effect is 1.5x its former display size and provisionally positioned at the extended hand; gameplay collision and art attachment require visual review.

Current timing override: all Leshen animations use 0.8x original speed, superseding earlier per-action 0.5x and 1.0x settings.

Airborne scream plays rise, a 1.5-second loop and descent from one press; switching control does not cancel the sequence. Nine debris instances spawn once at the marked body locations at scream start, scaled to 0.7x their previous size. Claw effect moved 20 scene units lower. Visual density and timing need live review.

The claw effect starts approximately 0.3 seconds before the strike, 20 scene units below its previous position, at 1.2x its previous effect playback speed. Damage remains tied to the strike frame. Visual timing and hand alignment require live review.

Latest presentation: claw effect begins 0.1 seconds before strike. Branch flight and impact are 1.3x their former sizes; impact is rotated to the incoming trajectory. Scream debris emits once per marked location at 0.08-second intervals, falling under visual-only quadratic acceleration without collision. Gameplay and visual alignment require live review.

The root cast uses 64-scene-unit horizontal spacing (two positions per 128-unit tile width), independent of the map grid. A headless check verifies two stacked one-way platforms and an off-grid origin; slope, TileMap multi-layer collision, gaps, readability and live effects still require review. Each cast damages the test target at most once.

The nine scream debris bursts now begin when the raised scream loop starts rather than during the ascent. They remain staggered and fall without collision; check the drawn points against the moving body in live playback.

Root queries include a one-scene-unit boundary tolerance for physics margins, include exposed pit floors underneath one-way platforms and ignore surfaces buried inside solid terrain. Headless checks cover the bridge and pit floor at the measured body margin and a stacked platform at the three-tile upper boundary. Live rendering and multi-layer TileMap behavior still need review.

Root eruptions deal damage at most once per target per cast and apply MossRoot for 2 seconds; the thorn projectile applies it for 1 second. MossRoot retains its existing 2.5-second post-root immunity and does not refresh an active root. A claw hit applies collision-aware knockback over 0.4 seconds, targeting 64 scene units (32 native pixels), shortened by obstacles. Root warning and eruption visuals are 1.3x their previous display scale with provisional ground anchors. Automated arena checks cover damage deduplication, root durations and knockback setup; live effect and wall interaction review remains.

Root placement rejects a location when a 104-by-110-scene-unit clearance region above it overlaps solid terrain, preventing enlarged warning/spike effects from appearing inside pit walls. This is a conservative approximation: some near-edge locations may be skipped. Valid stacked platforms and the exposed pit floor remain test-covered; inspect actual effect fit in play.

Walk animation is 9.6 FPS (20% below its prior rate), and charge is 8.4 FPS (30% below its prior rate). These changes do not alter movement velocity or footstep intervals.

Correction: root warning and eruption visuals use their original display sizes and 1.3x their previous playback rate (10.4 FPS at the current global rate). The body hold matches the shorter eruption, and the clearance region follows the restored footprint. Earlier notes about 1.3x root visual size are superseded.

Root eruption visuals use 0.72x their prior display size so two approximately 29-native-pixel-wide clusters can fit across a 64-native-pixel tile. Warning size and gameplay spacing remain unchanged; the terrain-clearance region is reduced to 56 by 62 scene units to fit the smaller spikes. Ground alignment and pit readability need live review.

Earlier per-cluster tuning used a provisional 58-by-63-scene-unit rectangle at the effect peak.

Leshen and Troll knockback use a quadratic ease-out over their existing 0.4-second durations; Golem stun knockback uses the same curve over its existing 0.15 seconds. Open-space distances remain 64, 153.6 and 102.4 scene units respectively. Terrain can stop movement early. Headless combat and an easing-distance check passed; live feel and wall/ledge behavior require review.

Charge dust is displayed at 1.5x its previous size; its provisional vertical anchor was adjusted to preserve ground contact. Live alignment remains to be reviewed.

`3` toggles living Leshen between 400 HP and 800 HP for phase testing. Use reset to revive Leshen. Press `4` to toggle the initial autonomous AI prototype; selecting `2` turns AI off for manual Leshen control.

Initial AI prototype: key 4 toggles AI. Headless smoke coverage checks toggle, initial detection, an attack hit and phase transition. Route drops, blocked-path recovery, live attack timings, multiplayer, root-box behavior across multiple players and the encounter timer edge cases are not yet verified or fully implemented. Treat this as a QA prototype, not a finished boss AI.

AI pursuit detects insufficient progress over 0.7 seconds, clears its route and attempts a jump with a 1.2-second retry limit. A headless test verifies traversing a low solid obstacle; actual platform-edge, drop and blocked-route cases still need live review.

AI can drop through a one-way platform when the target is below and a lower surface is found within 300 scene units; the collision exception is removed after landing or AI deactivation. Thorn projectiles ignore one-way platforms but collide with solid terrain. A headless test covers one pit drop, one-way passage and solid-ground collision; wider route layouts and live play remain unverified.

AI attack positioning is grounded-only. During airborne movement, Leshen retains his current horizontal movement instead of reversing to back away; positioning and attack choices resume after landing. Headless AI coverage checks that a close target cannot trigger an airborne reversal.

AI attack priority is root (phase 2 and close), charge (phase 2), thorn, then claw when eligible; charge permits claw when its cooldown is ready. Phase 2 claws and thorns each have a 2-second repeat cooldown. Claw completion holds thorn for at least 2 seconds, and thorn completion holds claw for at least 1 second. Available attacks are selected before backing away. Claw checks two overlapping polygons as one strike and deals damage once; the second is a provisional close-range area based on the user sketch. Headless checks cover priority and close-range damage; actual area fit and timing need live review.

The AI no longer backs away to position claw attacks; it selects eligible attacks from its present position and pursues when necessary.

During charge, Leshen follows the last visible target direction instead of AStar waypoints and does not use the ordinary progress-based jump. A grounded forward obstacle or a gap with a detected landing can trigger a jump; a gap without a detected landing stops forward motion. Platform drops remain supported. Headless coverage checks stale reverse waypoints and unrelated route/attack checks; charged traversal, slope edges and live chase behavior need further review.

## Root cast trigger and animation update

The phase-2 AI root trigger is a circle with radius 176 scene units (88 native pixels), centered 128 scene units above Leshen’s feet. The player collider touching the circle qualifies, on either side; detection and line of sight still apply. The trigger controls when Leshen chooses the attack. Spike contact determines damage. The root-cast body animation runs at 10.8 FPS, 10% below its previous 12 FPS. Warning and eruption playback and the hold timers are unchanged. The circle is an estimate of the user sketch and needs live visual review.

## Roaming and awareness update

With AI enabled and no detected or remembered target, Leshen chooses a reachable graph point within three tiles of his current position and walks at 60% speed, with an eight-second trip limit and a random 1–3 second pause. Detection interrupts roaming; no-player roaming does not begin an encounter. The idle grounded-scream chance remains 2% per second during stationary pauses. All-around awareness is two tiles in radius; the seven-tile forward detection rectangle and sight rules remain. The existing graph is arena-specific, and its routes and live movement still need playtesting. Headless checks cover roaming on both maps, speed, timeout, detection and scream interruption, awareness boundary and combat priorities.

## Encounter opener update

A newly detected encounter begins with a stationary grounded scream before pursuit or attacks. Reacquisition while last-seen memory remains does not restart the scream; detection after memory expires starts a new opener. An opener detected airborne or during a committed action waits until it can play. The encounter clock starts at detection. Grounded scream now plays at 9.6 FPS, 20% below its prior runtime speed, for idle and combat use as well. Headless checks cover the opener, pursuit, reacquisition and animation speed; live audiovisual review is pending.

## Platform-to-hill chase correction

Pursuit executes a nearby graph drop waypoint even when the target is level with Leshen on another surface. The same one-way platform and landing checks apply. The Map 1 platform-to-hill regression passes headlessly; other routes and live play remain to be reviewed. Solid terrain can block sight, in which case Leshen follows the last-seen position until memory expires.

Leshen’s attack warning uses a 0.50 white blend and nine peaks within the existing 0.3-second telegraph. Forest monsters using the shared warning pulse peak at 0.30 with their existing cadence. Headless checks cover pulse strength, timing and material restoration.

Same-level pursuit now favors the visible or last-seen destination when a short ground probe finds support ahead; missing support or a level change uses the route graph. Wall-contact jumping remains in place. The ground probe is local, and full-map safety and movement need live testing.

Leshen now samples drop positions and checks full body-width clearance before passing through a rectangular one-way platform, repositioning first if needed. No-clearance attempts are delayed before retrying. Headless checks cover entry and exit from both edges of Map 1’s single-tile pit and an equivalent constructed pit on Map 2; arbitrary geometry and live play remain unverified.

The defeat sequence now plays `Death.wav` when the collapse animation begins, after the grounded scream. A headless check verifies the transition; live audio review is pending.

Direct hits from an eligible living attacker alert AI-controlled Leshen to that attacker’s position at impact, even without line of sight. They can start the encounter and grounded-scream opener, while committed actions finish normally. Ongoing burn-status damage does not refresh the position. Source-less direct test hits assume the arena’s single player; multiple-player attribution and live behavior remain unverified.

Leshen now physically collides with Fire Mage firewalls. At contact during pursuit, charge or roaming, his own body shape and jump trajectory are checked against the wall and terrain; he jumps if clear or waits and rechecks if blocked. He resumes when the wall disappears. Headless tests cover contact, damage, open crossing, charge, low ceiling, wall removal and Wolf compatibility; arbitrary layouts and live play remain unverified.

Map 2 no longer has the single-tile one-way platform immediately to the right of the three-tile raised block at column 21. Its shared graph uses a fall from the ledge and a jump in the reverse direction; map 1 is unchanged. Graph connectivity is checked headlessly; live traversal needs review.

When sight is blocked and Leshen reaches the last-seen position, he can investigate one nearby graph point in his approach direction before memory expires. This avoids oscillating at the same point and may provide a view into an adjacent pit without reading a hidden player position. Headless tests cover Map 2’s raised-platform-to-pit route and a last-seen ledge search; live play and other layouts remain unverified.

A both-map graph audit checks all directed pairs of the 33 Leshen graph points per map. Ten representative physical pursuit cases and the map 2 bridge/ledge and pit cases passed headlessly. During last-seen pursuit Leshen faces the remembered position, without reading a hidden live position. These checks do not certify every route or replace live testing with moving players.

Leshen now keeps his current facing when a visible or remembered target is within 12 scene units horizontally of his center, avoiding rapid left/right flips during close bridge and pit alignment. He still turns when the target moves beyond that band; movement, attack cooldowns and drop rules are unchanged. Headless checks cover the close-facing oscillation, thorn-to-drop transition and narrow pits; live animation feel needs review.

Route-directed jumps now wait until Leshen is within 50 scene units horizontally of the jump waypoint and check immediate head clearance. Headless tests cover walking across each map’s hill in both directions without a jump, plus one necessary raised-platform jump on each map. Wall and firewall jumps remain separate. Live slope and moving-target behavior still need review.

Leshen commits to an already-started safe alignment on a one-way platform before choosing another attack; this prevents newly ready attacks from repeatedly interrupting the drop. The alignment is canceled if the remembered target moves away, the route becomes invalid, or it times out. Existing committed actions finish normally. Headless checks cover both sides on both QA maps and target-movement cancellation; live play and arbitrary layouts remain to be checked.

Fireball flight now sweeps an estimated circular head against enemies, including overlaps at the beginning of a physics step, while preserving solid terrain blocking and one-way platform exclusions. The aiming guide uses the same collision calculation. Its radius is an approximation for QA; artwork, blast radius and damage are unchanged.
