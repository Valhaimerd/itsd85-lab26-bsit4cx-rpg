# Character idle lineup: integration record

17 November 2026. `res://tests/fixtures/class_qa/CharacterIdleLineup.tscn` is a separate visual QA scene based on the original flat test scene's floor and boundaries. It contains no Leshen, gameplay controller, skills or sounds. The existing `res://scenes/Main.tscn` and Paladin test remain separate. This scene is not a production character-selection scene.

Each listed PNG is an unmodified copy of the selected workspace `RENDERED` idle sheet, or an existing matching project copy in Paladin's case. Every sheet contains eight 64 × 64 horizontal cells; the scene plays cells 0–7 at 6 FPS in a loop. The static scene uses nearest filtering, a common 2× display scale and the same cell-relative registration. Recorded source approvals do not waive native QA: Rogue, Archer and Paladin are explicitly marked for review in the lineup. All classes still need subjective in-engine animation and grounding review. Paladin's native eye visibility, Rogue's palette/loop and Archer's bowstring are known review concerns.

| Class | Workspace source relative to `character definitions/` | Godot resource | SHA-256 |
| --- | --- | --- | --- |
| Warrior | `Warrior/Idle/RENDERED_WARRIOR_DOUBLEAXE_IDLE.png` | `res://assets/characters/warrior/RENDERED_WARRIOR_DOUBLEAXE_IDLE.png` | `9fb9b5e7ec80d103c9940c79972382e60dea9366299237a951267e05d2006e86` |
| Rogue | `Rogue/Idle/RENDERED_ROGUE_DUALDAGGERS_IDLE.png` | `res://assets/characters/rogue/RENDERED_ROGUE_DUALDAGGERS_IDLE.png` | `9b130eeca0688442780d17ec54232db0aeaac7054cf9b8316b7076dfabd63b5a` |
| Archer | `Archer/Idle/RENDERED_ARCHER_BOW_IDLE_V10.png` | `res://assets/characters/archer/RENDERED_ARCHER_BOW_IDLE_V10.png` | `062a3a40fe33f85f10e81ca218d35b7b35ec93d5d20266f90f92ef0657c9ad22` |
| Paladin | `Paladin/Idle/RENDERED_PALADIN_MACESHIELD_IDLE.png` | `res://assets/characters/paladin/RENDERED_PALADIN_MACESHIELD_IDLE.png` | `55001885a9910da553a984d6a587ba96ecf8f4e90fc5899ec4800ac1a494fe32` |
| Priest | `Priest/Idle/RENDERED_PRIEST_STAFF_IDLE_V3.png` | `res://assets/characters/priest/RENDERED_PRIEST_STAFF_IDLE_V3.png` | `ec244256a6d1a0c544dc5d7ff9b2a03feeddc392788685031f9d95a8290ec278` |
| Fire Mage | `Fire Mage/Idle/RENDERED_FIREMAGE_STAFF_IDLE_COLOR_V2.png` | `res://assets/characters/fire_mage/RENDERED_FIREMAGE_STAFF_IDLE_COLOR_V2.png` | `cdb85c904faae3cd1ffa0030599e528f5b86c039931413da204a6f8f7b9f9ebc` |
| Frost Mage | `Frost Mage/Idle/RENDERED_FROSTMAGE_STAFF_IDLE.png` | `res://assets/characters/frost_mage/RENDERED_FROSTMAGE_STAFF_IDLE.png` | `f7ede8088ebe97cf77ee3224e5e7cb265b4bf11c08aec2276b6c4941fc347a91` |
| Arcane Mage | `Arcane Mage/Idle/RENDERED_ARCANEMAGE_STAFF_IDLE_V18.png` | `res://assets/characters/arcane_mage/RENDERED_ARCANEMAGE_STAFF_IDLE_V18.png` | `5e42bb44eeab002d2fe5570b4fcf957a2207fd742b6c83b833d9e7a3d6395558` |

The animation registries and the eight class-specific guides in the workspace's `character definitions/` remain the authority for source selection, approval, action-specific timing, review and identity. Byte-identical dated guide snapshots are available in [character-integration-reference](character-integration-reference/README.md); their workspace-relative asset links must be followed from the originals. The hashes above establish only the selected project copies at this test, not general production approval. No idle or other asset was repainted, resized or re-exported. The seven newly imported files and existing Paladin idle were verified byte-for-byte against their workspace sources.

## Test and known limits

On Godot 4.7.2, the scene ran through the connected editor at a 1280 × 720 desktop viewport. The test `godot --path . --script res://tests/character_idle_lineup_smoke.gd` verified the floor, absence of Leshen, selected textures, frame regions, 6 FPS looping, common registration and all eight frames observed for each class. `res://tests/character_idle_lineup_live.png` records the live editor-run view. This does not establish subjective motion quality, real-phone performance, action transitions or gameplay readiness.

All sprites use the same cell-root alignment. Alpha-bound inspection found the lowest visible pixel at native row 58 in all sampled frames except Paladin frames 2–4, whose lowest visible pixel is row 57. This creates a possible one-native-pixel visual gap at those frames; the lowest visible pixel is not necessarily anatomical foot contact. Review it in real playback; do not silently change the source or adjust per frame to hide it. Portrait cropping, choosing a controllable character and all later action/skill/audio phases remain unimplemented.
