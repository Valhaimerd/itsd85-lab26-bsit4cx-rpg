# Dark Bebu RPG

**ITSD 85 Lab 26 · Team RPG · BSIT 4Cx · Android**

**Pitch.** A player or local party enters Ancient Forest to survive waves of enemies and defeat Leshen. The eight classes offer choices between melee, ranged attacks, defense, healing, and spellcasting.

**Player and controls.** The game targets players who enjoy cooperative action and experimenting with class roles. Move, jump, attack, aim, and use the class’s skills with landscape touch controls. HUD opacity and control size can be adjusted.

**Core loop.** Choose a scenario and class, ready up, fight each wave, and defeat the boss and final threats. Ordinary waves allow 2 minutes 30 seconds and the final wave allows 16 minutes. A separate thirty-second pursuit cycle changes enemy behavior. A wave clear restores a portion of player health. The result offers a retry or exit.

| Scenario | Waves | Regular enemy types | Regular live cap | Boss HP |
|---|---:|---:|---:|---:|
| Dim | 8 | 5 | 4 | 600 |
| Dark | 12 | 7 | 5 | 800 |
| Pitch Black | 15 | 10 | 6 | 1,000 |

**Win and loss.** Clear the encounter before the wave clock expires. An expired clock or party defeat ends the attempt. Dim opens Dark, then Dark opens Pitch Black. Replaying a lower tier preserves the highest clear. The current release implements three selectable scenarios, with Dim available initially and the other two unlocked by clears. The brief calls for five levels.

**Modes.** Solo simulates locally. In same-network cooperative play, the host selects an accessible scenario and owns combat, timing, and persistent unlocks. Guests join by room discovery or local IPv4 address.

**Presentation.** Pixel-art characters, forest platforms, directional lighting, wave announcements, music, and class-specific effects support combat. Darker tiers reduce visibility and expand the roster. The project includes separate developer practice arenas.


