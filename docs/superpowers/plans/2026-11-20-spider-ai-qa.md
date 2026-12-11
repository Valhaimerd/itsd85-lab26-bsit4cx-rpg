# Giant Spider AI and Web: QA plan

**Status:** Initial QA implementation. The user approved the detection, positioning, warning, targeting, projectile, damage, slow, terrain and retreat rules below. No implementation or artwork generation is implied by this plan.

## State when planning began

Monster AI Arena key 4 currently uses a manually triggered animation/effect preview; it does not implement autonomous spider AI, physical projectile collision, real damage, health or death. Its current projectile tween and proximity check are presentation only. Wolf, Boar and Treant have provisional AI, but the generated navigation graph is not connected and alternate routes remain limited.

The existing lineup has idle 8 frames at 150 ms, move 8 at 100 ms, attack 10 at 100 ms, death 9 at 100 ms and jump 8 at 100 ms. The selected exported artwork and web flight/impact assets need actual playback/attachment review. The sound manifest contains idle, attack, impact and death cues. Do not generate or change approved artwork as part of implementation.

## Approved initial QA behavior

- Give Spider 50 temporary HP and the common six-tile forward/two-tile nearby perception, solid-terrain line of sight, living-target eligibility, last-seen investigation, hit-time damage-source alert, and far-only roaming bias. Use a 70-native-pixel jump and the current attack-trigger edge-overlap pattern. Measure Spider's own collider and apply physics-aware terrain movement; the shared pathing is still a prototype.
- Seek a firing position about 2–4 current tiles from a visible player. Pause and show the subtle 0.3-second warning before the attack. On release, aim once at the player's then-current position and launch a single straight, non-homing web. Finish the existing attack animation and start a three-second cooldown after it ends. Verify release against the actual frame sequence.
- On confirmed contact with an eligible player, apply 10 test damage and a 35% movement slow for two seconds. The web must use real swept collision, stop on solid terrain and pass through one-way platforms. Play the existing impact effect and sound only on confirmed target contact; preserve the existing separate flight visual and attack cue.
- At zero health cancel any unlaunched attack and warning, stop AI, play the existing death animation and sound once, and retain a corpse until reset. Test downed/ghost eligibility and map/monster switching.

## Approved projectile and positioning details

- Web speed: 4 tiles per second, lifetime 1.2 seconds. A launched web persists through owner death but is removed when the arena/map is reset. Stop at the first eligible target or solid collision, or on expiry.
- When within two tiles, retreat only over a safe route; otherwise hold position and fire. Do not force a retreat into a wall or off unsafe ground. Ranged positioning must not reveal a hidden target's live position.
- Use the strongest active movement slow without multiplying slow effects. Show a subtle web effect for its two-second lifetime; confirm existing player status infrastructure and assets before choosing an implementation.

## Implementation and verification

Resolve the precise collider and projectile anchor from actual sprites and preview assets. Confirm whether the player has an existing slow/status system, whether web can use an existing appropriate status effect, and whether sound ownership allows a launched projectile to outlive its owner without cutting audio. These are engineering checks, not claims of current functionality.

Use a physical projectile with frame-rate-independent collision. Check both directions and angled shots, fast crossing, one-way platforms, solid walls and fire walls, hits, misses, expiration and single-hit behavior. Test owner death before/after release, player down/ghost, status application/expiry/interaction, map switching and cleanup. Test detection, memory and collision-aware traversal on both maps, including pit, ledges, slopes and unreachable terrain. Inspect actual animation and effect placement and listen to sounds in the running game; record any pathing or shutdown warnings and unverified cases.


## Implementation record

Key 4 now selects the autonomous Spider. Its QA body is a provisional 70-by-45 scene-unit rectangle; the web starts 36 units ahead and 32 above its feet. The projectile travels at 512 scene units/s for up to 1.2 seconds, uses a swept point against terrain and player rectangles, and remains after its owner dies. Fire Mage in this arena receives a QA-only strongest-slow component and subtle web visual. Monster/map switches remove active projectiles; map switches recreate the player and slow state.

Headless tests verified a hit after Spider death, attack/impact/death sound events, 35% slow and expiry, solid-wall blocking, one-way-platform passage, and Wolf/Treant regressions. Some tests reported resource warnings at shutdown. Body and projectile alignment, sound mix, angled and moving-target collisions, safe retreat on varied terrain, multiple slow sources and both-map pathing still need live or dedicated testing; the shared navigation remains incomplete.


## Retreat, cooldown and hitbox revision

Spider now prioritizes its warning and attack when ready; after the animation its cooldown is six seconds. During cooldown, if its retreat is blocked by a wall, it first attempts a drop through a one-way floor with ground beneath. Otherwise, it attempts a jump only when overhead and elevated retreat clearance are available; it stays grounded if trapped. These are local checks, not complete route planning.

The web slow visual uses the sixth impact frame at 65% opacity. Spider has separate approximate abdomen (72×64) and mirrored head (36×44) receiving shapes, based on the marked screenshot; the 100×64 foot-anchored terrain movement collider is separate. Fire Mage area attacks use the combined receiving bounds. Actual alignment requires visual review.

Headless tests verified attack priority, six-second cooldown, selected visual frame and hitbox shapes, a blocked-platform drop, a blocked-ceiling no-jump case and a jump after ceiling removal, plus web/terrain and Wolf/Treant regressions. A test reported a resource-in-use shutdown warning. These tests do not establish all escape routes or visual/audio quality.


## Visible target at another height

Spider no longer selects an elevation-changing pursuit route or obstacle jump solely to level with a visible target. If sight is lost, existing last-seen investigation resumes. Its solid-block probe now reaches beyond the wider body. Headless checks cover visible targets above and below a one-way bridge, a last-seen block climb, and the earlier escape and combat regressions. Navigation around arbitrary blocked formations remains unverified.


## Reported stuck encounter and editor error: investigation plan

The user reported Spider stuck beside the raised solid block and an editor compile error at `monster_spider_ai.gd:25`, `Identifier not found: maintain_visible_level`. The parent script currently declares that member on disk. This is consistent with the editor retaining an older parent script, as occurred earlier, but the screenshot alone does not prove the cause. First preserve any unsaved editor changes, inspect the active editor script version and diagnostics, refresh/reload the parent and child in dependency order, and run the actual arena from the editor. If the error persists, identify the real script-resolution problem rather than assuming a cache issue. Verify by selecting Spider, not just by a headless parse.

Reproduce the screenshot by moving the real player rather than injecting a remembered position. Record sight, target eligibility, last-seen position/time, route waypoint, floor/contact state, jump clearance and retry at the point of failure. The existing `spider_last_seen_climb.gd` manually seeds the last-seen position and tests one approach, so its pass does not establish that detection, memory and planning work end to end in the reported case.

While the player is visible, Spider should hold its elevation and use its ranged attack/spacing rules. When sight is lost, Spider should investigate only the last position actually seen or reported by a valid damage event; it must not track the player’s hidden current location. Determine whether the player was ever observed on the upper block: if not, arriving at the earlier position and searching is expected, though getting stuck is not. If the destination was seen or legitimately alerted, choose a feasible approach and jump using Spider’s actual 100-by-64 terrain collider, 70-native-pixel jump, takeoff and landing clearance. Do not blindly jump into undersides or spend seconds oscillating; after bounded attempts, replan to another reachable surface or stop and search. The current manual graph and closest-node logic do not guarantee such paths or a route around arbitrary geometry.

Acceptance: reproduce both directions on the actual two maps; verify blocked versus clear sight, hidden target movement, damage alert, player above/below on one-way platforms, landing and no repeated blocked jumps. Exercise Wolf/Boar/Treant regressions because the parent controller is shared. Run from the connected editor after refresh, inspect live movement and logs, and document route limitations and shutdown warnings. No fix is authorized by this planning entry alone.


## Proposed attack-range revision (awaiting user decisions)

The user suspects the rectangular attack trigger prevents Spider from firing at a visible player above or below, and requests an attack range shaped like perception but one tile shorter. Current attack eligibility is a forward rectangle with vertical limits (-192 to +64 scene units), unlike its six-tile forward circle plus two-tile nearby awareness. Proposed: use a five-tile forward circular range and a one-tile all-around range, preserving player-hitbox edge overlap, solid line-of-sight blocking and the existing attack warning. Confirm whether the nearby portion should instead remain two tiles.

The current web travels 512 scene units/s for 1.2 s (614.4 units, 4.8 current tiles), while five tiles are 640 scene units from the detection origin; muzzle offset and target hitbox affect actual reach. Proposed: extend travel to cover the full firing range at the current speed; establish lifetime from actual muzzle-to-target distance and cap rather than assuming center distance. Confirm projectile travel change. Test visible targets above/below, boundary overlap and diagonals, one-way platforms, blocked solid terrain and target movement; do not treat a clear detection ray as proof the projectile can hit. Reproduce the reported stuck case separately using real sight and last-seen transitions, and verify editor reload behavior.


## User clarification: attack range

The user wants the attack range to retain the existing perception shape and vertical extent while reducing only its forward horizontal length by one current tile. Proposed interpretation for review: preserve the six-tile perception circle and two-tile nearby awareness, and clip the forward portion of the attack region at five tiles horizontally rather than shrinking the circle itself. Player-hitbox edge contact remains eligible. The user did not decide whether projectile lifetime or speed should change. Measure whether a real web can reach every eligible target, especially at vertical and diagonal extremes, and flag any mismatch before choosing a projectile change. This remains planning, not an implementation record.


## User clarification: web lifetime

Remove the separate projectile travel-distance limit. A launched web travels at its current speed for up to eight seconds, or until it hits an eligible target or solid wall. It passes through one-way platforms, persists after Spider dies, and is removed when the arena/map is reset. This supersedes the earlier proposed 1.2-second lifetime. The change is planned and not yet implemented.


## Attack range and lifetime implementation

Spider attack eligibility now uses the existing six-tile forward circle clipped at five tiles horizontally, plus the existing two-tile nearby circle, with player collider edge overlap. The separate detection and solid line-of-sight checks still apply. Web lifetime is eight seconds at the existing 512-scene-unit/s speed, with no additional distance cap; valid hits, walls and map/monster switching still remove it. Headless tests cover mirrored horizontal boundaries, vertical reach, lifetime, solid and one-way surfaces, and shooting a visible player above while staying on the same level. One run reported a shutdown resource warning. The separately reported stuck/last-seen behavior and live visual playtest are not resolved by these range tests.


The user reduced Spider web speed to 0.9 times its previous value: 460.8 scene units/s. Its eight-second lifetime remains unchanged.
