# Goblin AI and stick swing — arena QA plan

**Status:** Planning only. The proposed gameplay values below have not been approved. No new artwork or implementation is authorized by this plan alone.

## Existing resources

Arena key 0 currently shows a manual Goblin attack preview. Goblin has eight-frame idle (150 ms/frame), move, attack, death and jump (100 ms/frame) sheets; its selected jump is an idle-matched V2 derivative. An eight-frame detached stick-swing effect and distinct idle, attack, impact and death sounds are available. The established roster target is 34.5 native pixels tall, 3/4 of Fire Mage's height. Existing Forest Monster QA offsets and scales are provisional and should be reused and checked in game; the actual body/weapon must guide collision, not the 128-pixel sheet cell. The attack design leaves Goblin gameplay values undecided.

## Proposed first QA design

- A quick, simple close-range pursuer: 144 scene units/s (80% of Fire Mage's 180), 50 QA HP, 70-native-pixel jump, and shared six-tile forward/two-tile nearby perception, living-player targeting, last-seen search, damage-source alert and roaming. Reuse existing movement and terrain logic, with a body collider sized to the visible Goblin and obstacle probes sized to that collider. Navigation and Map 2 are still prototype quality.
- On a valid player hitbox edge reaching a short forward trigger, stop and flash subtly for 0.3 seconds; face-lock, then perform the existing 0.8-second stationary stick swing. No extra step, projectile, root or stun. Trigger length about three quarters of the actual strike reach; inspect and set a provisional rectangle from the stick's visible swing rather than blindly using a tile or effect cell.
- During the stick's actual active frames, use a forward strike hitbox synchronized with the weapon; walls block it. Hit each living player at most once per attack, for 9 QA damage and light collision-aware horizontal knockback of 0.25 native tile. Begin a 3-second cooldown after the animation. These values are proposed, not existing approved behavior.
- Attach the existing swing effect along the stick at the validated active-frame cue; ensure it follows the body and mirrors correctly. Play attack audio at start, impact only for a confirmed hit, idle using existing shared timing, and death once at zero health. Preserve the selected existing scale and avoid editing artwork.
- Ignore downed/ghost players, cancel an unlanded attack if defeated, and reset monster and effects on map change or selection. Local QA only; no production networking assumptions.

## Verification when approved

Test movement speed, sprite size and facing; block/platform/pit/slope and fire-wall traversal; warnings, visible stick-to-effect alignment and mirrored reach; attack range edge, walls, miss and behind-target; one hit per attack, damage, collision-aware knockback, cooldown, death interruption and audio. Test map switch and reset. Review visually and audibly in-game; document any limitations including the manually authored Map 1 graph and missing Map 2 graph.

## Initial implementation

Key 0 selects autonomous Goblin with 144 scene units/s, 50 QA HP, 0.3-second warning, 0.8-second swing, 9 damage, 32-scene-unit collision-aware push and 3-second cooldown. Provisional strike is 76 scene units forward, trigger 75% thereof; active 0.4–0.6 seconds. Existing swing, idle, attack, hit and death assets are reused. Headless tests passed for pursuit/hit/cooldown, block jump, miss impact suppression, death and map reset. Troll and Moss combat regressions passed with resource warnings at shutdown. Exact stick effect alignment, real-time sound, firewall and wider pathing, collisions, multiplayer and touchscreen remain unverified.


Goblin now begins its attack immediately upon trigger without the 0.3-second warning, and cooldown is 1 second after animation. Headless attack and miss/cooldown checks passed.


Goblin's attack no longer applies knockback. Damage and timing remain unchanged; headless combat passed.


User sketch adjustment: body rectangle 44x62 scene units; forward attack rectangle 44x40 scene units beginning 20 units in front and 52 units above the feet, mirrored with facing. Swing effect shifted toward stick and starts at 0.3 seconds, the fourth frame of an 8-frame 10 FPS attack; the hit window is 0.3–0.5 seconds. Headless hit and miss checks passed. Values are approximated from screenshots; live alignment in both directions remains unverified.


Goblin swing effect scale is 1.5x its previous size; its position and gameplay hitbox remain unchanged. Headless combat passed; live visual alignment remains unverified.


Swing effect moved 4 native pixels toward Goblin, mirrored by facing. Headless combat passed; live alignment remains unverified.


Swing effect now begins with the attack animation, superseding the fourth-frame effect cue; the damage window remains 0.3–0.5 seconds. The effect moved another 2 native pixels toward the body. Headless hit and miss checks passed; live alignment remains unverified.

