# Warrior Phase 3 audio QA

Run `res://tests/fixtures/class_qa/WarriorSkillQA.tscn` as the current scene. This is a local QA mapping of existing candidates, not final sound selection or mixing. The [sound manifest](warrior-phase3-sound-manifest.json) records source paths, hashes, Godot paths and import conversion for each of the 14 cues. The original workspace sounds are unchanged. No cue has been auditioned as part of this mapping.

| Cue | QA trigger |
| --- | --- |
| Footstep | Grounded moving Warrior, at walk or Wild Charge run frames 1 and 5; contact-frame timing is provisional. |
| Jump / landing | Actual takeoff / a transition from airborne to grounded. |
| Dash | Entry into the dash transition. |
| Down / revival | Warrior's accepted self-down / successful self-revival QA event. T requires grounded Warrior; Y requires the downed state. The test Rogue ally does not play Warrior's revival sound. |
| Axe swing / hit | Swing plays at the basic attack delivery point even on a miss; hit plays only after confirmed enemy contact. |
| Throw release / impact | Projectile spawn / first enemy or solid-terrain contact, including after cast recovery or interruption. |
| Whirlwind loop / hit | Loop runs during the held channel and stops on release, cancel, dash, down, preview or scene exit; hit follows each confirmed Whirlwind damage event. |
| Wild Charge / Berserker | Play once immediately when the accepted cast begins, including when a buffered cast actually starts. Canceling or interrupting the wind-up stops the associated cue; completing the cast does not replay it. |

Killing Spree intentionally has no cue. No additional sound is assigned to ghost mode or an interrupted ally revival. T/Y/U and the other action-preview shortcuts are shown in Warrior's QA HUD; they are debug controls, not final game bindings.

All cues use the `SFX` bus with a provisional -6 dB per-player level and up to 12 concurrent one-shots. The Whirlwind WAV is duplicated at runtime and configured to loop over its full length; seam, tail and fade quality need listening review. This QA uses non-positional playback for the one controlled character, not production spatial audio or network replication. The test options overlay's separate preview buses are not a production settings integration.

Six source WAVs use WAVE_FORMAT_EXTENSIBLE PCM, which Godot 4.7.2 rejected. Their project copies use standard PCM headers with identical sample bytes, channel count, sample rate and bit depth; the manifest records both hashes. Remaining files, including the two IEEE-float down/revive files, are copied unchanged. All 14 imported streams loaded with nonempty data and durations in headless Godot; actual audible quality and final mix have not been evaluated.

`res://tests/warrior_audio_qa.gd` checks asset loading, SFX bus and mute routing, movement cues, miss versus hit, Whirlwind start/stop and hit, throw release/contact, sound at cast start without replay on completion, interruption, down/revive, and displayed debug shortcuts. The live Warrior QA scene previously launched successfully and received a simulated Whirlwind press and release. These checks do not establish audible quality, speaker output, phone playback, loop smoothness, final loudness, spatial behavior or multiplayer synchronization. Some older QA scripts quit while sounds are still active and may print Godot shutdown resource warnings despite passing their assertions.

Camera-distance audio uses a provisional linear fade over 1,800 world units from the camera view center. Camera zoom does not affect the distance. Cast and movement cues originate at the character, impact cues use their world impact positions, and Blizzard cloud audio stays at the placed storm. Final distance tuning and listening review remain open.
