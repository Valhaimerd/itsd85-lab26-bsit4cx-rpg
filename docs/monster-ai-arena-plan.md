# Monster AI arena: fixture and current behavior

Monster world sounds use the active local camera's view center for the same provisional linear 1,800-world-unit fade as class skills. Wolf idle and attack sounds follow their sources; hit sounds follow the recipient. Camera panning changes the mix, while zoom does not. This QA mix still needs an audible device test.

The arena is a collision-layout and character-state fixture for future AI work. One 64-native-pixel tile is 128 scene units because the character is rendered at 2×. It contains a two-tile pit with a drop-through bridge and solid floor one cell below, three solid cells in the raised obstacle with one-way ledges on both sides, and a hill.

1. Verify all ten selection keys replace the preceding monster and use the established 2× size and grounded offset. Keep Wisp hovering.
2. Verify Fire Mage can enter downed, ghost and normal states using the displayed keys and can move with WASD.
3. Exercise the real double-crouch interaction on the pit bridge and both upper ledges, land on solid ground and jump back through the bridge. Keep solid walls non-droppable.
4. Verify the arena's hill and collision grid, and check both the starting view and the raised obstacle in Godot screenshots.
5. Wolf and Boar use autonomous QA controllers. The other eight monsters use manually triggered attack previews; they do not yet have autonomous AI. Map each monster's documented behavior, effects and sounds before claiming its AI is implemented.

The map is a test fixture; temporary dimensions and values do not establish final level design or enemy balance.

Verification: `res://tests/monster_ai_arena_layout.gd` checks all ten replacements and scales, hill traversal, double-crouch drops through all three ledges, and downed/ghost/normal controls. `N` returns the player directly to normal even from ghost; `Y` plays revival from downed. The pit jump-through has also been exercised in a separate physics check. Desktop obstacle layout was visually checked; touch and phone testing remain outstanding.

Wolf and Boar have provisional autonomous detection, pursuit, last-seen search, roaming, attack and death behavior. Both use a one-second jump-retry limit; actual time to find and execute a jump depends on route and clearance. Wolf uses its contact-confirmed bite effect and sound. Boar has a 0.3-second warning, a committed 320-scene-unit charge over 0.5 seconds, and a three-second cooldown after its 1.5-second attack animation. It continues off ledges under gravity but stops against solid obstacles. A single dust puff appears at attack start. Map switching resets the actors; the manual Map 1 graph and local Map 2 traversal are not general-purpose pathfinding. See the Boar QA plan and Monster AI and Combat Integration Playbook for details and limits.

All ten selected monsters have their mapped idle sounds in the arena. While idle, checks occur once per second at 2%; after an attack finishes, the chance is 40% during the one-second window following a four-second delay. Sounds do not overlap with a previous idle sound from that monster, but separate checks can trigger successive sounds after playback ends. Wolf and Boar trigger this window from their AI attacks. The remaining eight monsters have manual attack previews rather than autonomous attacks.


## Current QA health and sounds

Wolf and Boar start with 50 temporary HP and return to 50 when respawned by a monster or map switch. Their idle, attack, confirmed impact and death cues are connected. Their idle component uses the 2% per second idle check and the scheduled post-attack chance described above. `tests/monster_qa_health_sounds.gd` checks initial health, damage, death cue once, idle cue playback and respawn; bite and charge tests check attack and impact cues. The other eight selections are preview fixtures without health or death behavior in this arena, though the sound manifest contains death assets for them. Audible mix and timing still need live listening.


Treant now also has an initial autonomous QA controller on key 3, with 50 HP and its own stationary branch sweep. See the Treant QA plan for verified behavior and remaining limits.


Giant Spider now has initial autonomous QA behavior on key 4, with a physical web and temporary slow. See the Spider QA plan for verified cases and remaining gaps.


## Hidden fixture cleanup

The embedded Fire Mage fixture previously hid its two test enemies but left them in the enemy group, so area skills could still target them. The arena now disables those fixtures and the hidden ally, removes enemy-group membership and collision, and removes the embedded fixture’s original boundary walls along with its other old terrain. Nodes needed by the inherited fixture remain present but inactive. The arena’s own terrain and selected monster remain active. `tests/monster_arena_hidden_fixtures.gd` verifies this before and after map switch and confirms Fireball status is applied only to the selected monster; some headless runs reported resource warnings at shutdown. A FIRE label can also belong to the visible selected monster and is drawn above it.

Map 2 no longer has the single-tile one-way platform immediately to the right of the three-tile raised block at column 21. Its shared graph uses a fall from the ledge and a jump in the reverse direction; map 1 is unchanged. Graph connectivity is checked headlessly; live traversal needs review.
