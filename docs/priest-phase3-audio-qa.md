# Priest Phase 3 audio QA

Run `res://tests/fixtures/class_qa/PriestSkillQA.tscn` as the current scene. The [sound manifest](priest-phase3-sound-manifest.json) records the 14 documented sound candidates, source and Godot paths, hashes and any PCM-header conversion. Original workspace sounds are unchanged. These are provisional mappings; listening and final mixing remain open.

Footsteps play at provisional grounded walk frames 1 and 5; jump, landing, dash, self-down and successful self-revival follow their QA events. Basic staff swing plays at attack release even on a miss; staff impact follows a confirmed enemy hit. No separate Healing Focus cue was found.

Formation plays when an accepted spell begins preparation and stops on cancellation, release, or the start of Penance's channel. For Radiant Burst, Circle of Healing and Barrier, the release cue plays on valid release after preparation. Penance plays the release cue once on its first bolt rather than once per bolt. Radiant Burst uses Holy Blast at each valid target delivery, including self and full-health allies; an enemy cue requires a confirmed hit. Each Penance bolt contact uses Penance's impact cue; a lifetime miss has no impact. Circle and Barrier use their respective cues when the pulse or barrier is delivered. Released bolts remain independent of channel interruption.

All cues use the `SFX` bus with provisional -6 dB gain and up to 12 simultaneous one-shots. Several spell clips are longer than the QA animations and Penance bolts can overlap, so pacing, volume, overlap and possible trimming need listening review. WAV import normalization is not enabled automatically. The scene does not establish production settings, mobile playback or multiplayer synchronization.

The HUD shows O for Barrier probe projectiles, L for damaging living allies, H for self-damage, R reset, T down, Y self-revive, U ghost and I dummy patrol. E holds nearby ally revival. T requires ground; Y/U require downed state. Brackets and P provide animation previews. These are QA controls, not final bindings.

`tests/priest_audio_qa.gd` verifies all imported streams, non-function-key bindings, swing versus hit, formation/cancellation, valid release, Radiant recipient sounds, Penance channel and impact, Circle, Barrier, debug reset and ally damage, and down/revive. Existing Priest, Frost and Arcane checks provide regression coverage. Some older tests quit with audio still playing and report shutdown resource warnings despite passing assertions. The mappings have not been auditioned and final loudness, tails, overlapping sounds and device playback remain unverified.

Camera-distance audio uses a provisional linear fade over 1,800 world units from the camera view center. Camera zoom does not affect the distance. Cast and movement cues originate at the character, impact cues use their world impact positions, and Blizzard cloud audio stays at the placed storm. Final distance tuning and listening review remain open.
