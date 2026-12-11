# Arcane Mage Phase 3 audio QA

Run `res://tests/fixtures/class_qa/ArcaneMageSkillQA.tscn` as the current scene. The [sound manifest](arcane-mage-phase3-sound-manifest.json) lists the 15 imported sounds and their sources.

Grounded footsteps, jump, landing, dash, down and self-revival use the shared action events. The staff swing plays on attack and the impact follows a confirmed hit. Prepared spells play formation during preparation and release when committed. Early cancellation stops formation.

Arcane Blast sounds at the selected target. Arcane Missiles sound at each contact, limited to two simultaneous impact voices. Already-launched missiles retain their impact sounds after an interruption. Arcane Beam plays its channel sound when preparation finishes and fades it over 0.3 seconds on release or interruption. Fissile Magic sounds at the secondary explosion. Burst Blink sounds at the departure point on a successful blink.

World sounds use the active camera view center for distance attenuation, independently of zoom. The 1,800-world-unit range and −6 dB base gain are provisional. Listening review is needed for impact overlap, the Beam fade and overall mix.

Use WASD to move, J to attack, Shift to dash, Z/X/C/V for skills, Q to cancel and E to revive an ally. H applies damage, R resets, T downs the grounded mage, Y revives him while downed, U enters ghost state and I toggles dummy patrol.
