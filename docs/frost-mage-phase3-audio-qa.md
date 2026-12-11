# Frost Mage Phase 3 audio QA

Run `res://tests/fixtures/class_qa/FrostMageSkillQA.tscn` as the current scene. The [sound manifest](frost-mage-phase3-sound-manifest.json) records all 15 imported sound sources and their hashes.

Grounded footsteps, jump, landing, dash, down and self-revival use the shared action events. Staff swings play on attack and staff hits on confirmed contact. Spell formation starts with preparation and stops on release or interruption. A valid cast plays the release cue. Icicle and Ice Lance sound on their terminal impact. Each non-terminal Ice Lance enemy hit plays the Icicle impact sound. Frost Nova sounds when released.

Each Blizzard starts its own cloud sound. When that storm expires, its sound fades over 0.3 seconds. The falling ice cue plays on impacts with up to two simultaneous instances across the scene. Existing shards can continue to make impact sounds after the cloud expires. Chilling, Frozen and Winter's Chill have no dedicated cues.

The mappings use the shared SFX bus at provisional −6 dB. Final loudness, the Blizzard cloud fade, falling ice cadence and playback on target devices require listening review.

Use WASD to move, J to attack, Shift to dash, Z/X/C/V for skills, Q to cancel and E to revive an ally. H applies damage, R resets, T downs the grounded mage, Y revives her while downed, U enters ghost state and I toggles dummy patrol.

Camera-distance audio uses a provisional linear fade over 1,800 world units from the camera view center. Camera zoom does not affect the distance. Cast and movement cues originate at the character, impact cues use their world impact positions, and Blizzard cloud audio stays at the placed storm. Final distance tuning and listening review remain open.
