# Paladin Phase 3 audio QA

Run `res://tests/fixtures/class_qa/PaladinSkillQA.tscn` as the current scene. The [sound manifest](paladin-phase3-sound-manifest.json) records the 14 documented sound candidates, source and Godot paths, hashes and any PCM-header conversion. Original workspace files are unchanged. These are provisional mappings; no final listening or mix approval is implied.

Footsteps play at provisional grounded walking frames 1 and 5; jump, landing, dash, self-down and successful self-revival use their actual QA state events. Mace swing plays at the attack release even if it misses, and mace impact plays only on confirmed enemy contact. Guard plays on shield-raise start. Purge Heal plays on its successful strike. Divine Oath's cast cue starts on valid release after preparation; the impact cue plays when the hammer lands. An early canceled or invalid Oath plays neither cue. Vanguard has no dedicated sound.

Battle Banner plays its entrance cue and theme once when activated. The theme does not repeat while the banner remains active and stops if the banner is reset or expires before the cue finishes. Entrance/theme overlap and final levels need a listening review. All cues use the `SFX` bus, a provisional -6 dB player level and the shared cap of 12 concurrent one-shots. This isolated QA uses non-positional playback and does not implement production audio synchronization or the final options integration. WAV import normalization is not automatically enabled.

The HUD shows H/B for front/rear damage, R reset, T self-down, Y self-revive, U ghost and I toggle dummy patrol. T requires ground; Y/U require downed state. E holds nearby ally revival; brackets and P provide animation previews. These are debug controls, not final bindings.

`tests/paladin_audio_qa.gd` verifies the 14 imported streams, shortcut bindings, swing versus hit, Guard, Purge, Oath early cancellation and impact, the one-shot Banner theme and down/revive. Existing Paladin behavior and other-class audio checks provide regression coverage. Some older tests quit with sounds active and print resource warnings despite passing assertions. Audible quality, final sound levels, phone playback, spatial mixing and multiplayer are unverified.

Camera-distance audio uses a provisional linear fade over 1,800 world units from the camera view center. Camera zoom does not affect the distance. Cast and movement cues originate at the character, impact cues use their world impact positions, and Blizzard cloud audio stays at the placed storm. Final distance tuning and listening review remain open.
