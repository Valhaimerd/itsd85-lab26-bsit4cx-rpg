# Character balance implementation

The 25 November balance approval applies to the eight playable classes. Use the approved section of [character raw stats](C:/Users/Valhaimerd/.codex/visualizations/2026/11/24/01a20e10-0ff2-7a71-aa6b-7b78f1e071fc/character-raw-stats.md) for the numerical targets. The user confirmed the 6-second Wall of Flames placement window, Barrier's 8-second field followed by a 20-second cooldown, and Rain of Arrows' 130-scene-unit radius centered on the selected ground point. Rain arrows can land at that elevation or on eligible surfaces below it. The balance sheet records the implementation decisions for Mutilate healing, Banner, Arcane Missiles and interruptions.

- [x] Add gameplay checks. Instantiate all Stage 1 actors and verify the approved health caps, animation timing, dash interruption, skill delivery and cooldown triggers. Exercise poison stacks and floor selection in the real combat paths.
- [x] Update shared actor health, basic attack timing, cooldown lifecycle, interrupt priority and formation audio. Follow max HP through the HUD, health orbs and reset. Test the regular stage entry and an interrupted cast.
- [x] Apply Warrior and Rogue changes. Reuse combat hit and movement helpers, add two-sided perception via the existing occlusion path, and keep Shadowstep's detection check separate from damage eligibility. Verify projectile travel limits, passive procs and post-strike immunity.
- [x] Apply Archer and Paladin changes. Use the same Rain eligibility for previews and actual projectile collisions. Use the existing Banner bounds for healing and speed at the recipient, with normal time for effects and cooldowns.
- [x] Apply the four caster changes. Keep effect-owned cooldown timers separate from recovery. Check release audio, exact tick cadence, cast/volley/field end and cleared action state.
- [x] Run the focused Godot tests and applicable regressions. Record results and any coverage limits. The existing pre-balance audit remains a historical snapshot.

The changes were applied in the supplied Godot project directory. Existing sprite sheets and audio files are reused.

## Verification

Godot 4.7.2 headless checks covered all eight Stage 1 actors, max HP and orb recovery, basic attack delivery and rates, skill cooldown boundaries, dash and Guard interrupts, projectile travel caps, formation audio lifetime at release, and Whirlwind's rear perception with terrain occlusion. The Rain tests exercised circular damage, overhead terrain, and 15 ground impacts. The follow-up lower-platform check confirmed that arrows pass through an overhead platform to land on the selected lower ground. The poison test exercised separate tick schedules on Wolf, Wisp, and Leshen and preserved Giant Spider immunity. Fire Breath checks confirmed six native pixels of push per accepted hit and Leshen's knockback immunity.

Stage 1 controls, HUD, instant skills, class initialization, Rogue targeting, Barrier terrain, and projectile perception passed. The main menu through Ancient Forest was exercised through failure and wave 15 clear in both boss/add defeat orders. Several probes emitted shutdown resource diagnostics. Live visual and sound playback and online party behavior were outside the headless checks.

A live Godot MCP smoke test launched the main scene from the editor and activated each class through Ancient Forest's stage initializer. All eight started at their approved HP and max HP. The Archer reported a 130-unit Rain radius and the Priest reported an 8-second Barrier duration. The launch and activation checks logged no new project errors.
