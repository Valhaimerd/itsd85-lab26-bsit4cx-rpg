# Fire Mage Phase 3 audio QA

Open `res://tests/fixtures/class_qa/FireMageSkillQA.tscn` and press **F6** to run the current scene. The [sound manifest](fire-mage-phase3-sound-manifest.json) records all 14 WAV sources, their Godot paths and hashes, and the four PCM header conversions. The scene uses the shared SFX bus at its provisional −6 dB gain.

| Action | When to listen |
| --- | --- |
| Movement and recovery | Grounded walk frames 1 and 5, jump takeoff, landing, dash start, collapse and successful self-revival each have a cue. |
| Staff attack | The swing sounds even on a miss. A confirmed enemy hit adds the staff impact. |
| Spell preparation and release | Formation starts when preparation begins. Releasing or canceling stops it. A valid prepared cast plays one release cue. |
| Fireball | The explosion sounds once at the first enemy or terrain contact. A projectile that expires in flight stays silent. |
| Fire Breath | The 9.75-second source plays once from fan release. Playback fades out over 0.3 seconds when the four-second fan ends or is interrupted. Flame particles and damage ticks do not retrigger it. |
| Meteor | Each of the three meteors sounds when it lands. Committed meteors can still sound after the caster starts another action. |
| Wall of Flames | The first successful wall plays the prepared release and wall sound. Each quick follow-up plays just the wall sound. Rejected placements, sparks and damage ticks stay silent. |

Burning and Scorching Flames have no dedicated recording. Listen for the balance between the staff strike and hit, the Fire Breath cutoff on dash, and overlap between the three Meteor impacts. These are local QA mappings pending listening review.

Use **WASD** to move, jump and crouch, **J** to strike, **Shift** to dash, **Z/X/C/V** for the four spells, **Q** to cancel and **E** to revive a nearby ally. **T** downs the grounded mage, **Y** revives her while downed, and **U** enters ghost state while downed. **H** applies damage, **I** toggles dummy patrol, **O** launches a hostile projectile, and **R** resets the fixture and stops active sound tails.

Run `godot --headless --script res://tests/fire_mage_audio_qa.gd` from the project root to check the imported streams and playback events. Run this audio test at real time so the mixer and gameplay clocks advance together.

Camera-distance audio uses a provisional linear fade over 1,800 world units from the camera view center. Camera zoom does not affect the distance. Cast and movement cues originate at the character, impact cues use their world impact positions, and Blizzard cloud audio stays at the placed storm. Final distance tuning and listening review remain open.
