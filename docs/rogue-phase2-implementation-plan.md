# Rogue Phase 2 Implementation Plan

**Goal:** Implement and verify the approved Rogue loadout in an isolated local QA scene.

**Architecture:** Reuse the existing Phase 1 character controller, Phase 2 terrain, HUD assets and fixtures. Add Rogue-specific input, status and effect behavior without changing Warrior's scene. Use approved native sheets and a review-aware manifest.

**Tech stack:** Godot 4.7.2, GDScript, existing 64 × 64 sprite sheets.

**Spec:** [Rogue Phase 2 integration draft](<C:/Users/Valhaimerd/Desktop/resources/docs/Integrations/ROGUE-PHASE2-INTEGRATION-DRAFT.md>) (approved 17 November 2026). Values and open collision policies are temporary QA fixtures.

## Tasks

1. Add a failing scene/asset smoke test, then import the selected Rogue native assets and five icons with hashes and review flags. Create `res://tests/fixtures/class_qa/RogueSkillQA.tscn`, retaining the original Warrior scene and existing Phase 1 body offsets. Provide the current movement, dash, revive, camera and controls.
2. Test and implement held two-dagger attacks: shared release phase across body variants, aim at release, independent physics, terrain and one-way contact, no duplicate release, crouch and post-release recovery. Attach release, flight, impact and embedded visuals.
3. Test and implement Swipe tap/drag, grounded movement, terrain stops, one hit per enemy and temporary eligible-damage invulnerability. Keep it separate from shared dash and its cooldown.
4. Test and implement Shock Powder tap/drag, target selection, committed throw, independent gravity-driven sack and single impact stun. Use actual status lifetimes for the existing white stun indicator.
5. Test and implement nearest-pointer target validation and Shadowstep safe arrival/root; implement Mutilate collision-aware dash, strike, conditional once-per-cast heal and effects. Invalid selections cost nothing; locked targets are revalidated.
6. Test and implement Coated Blades for actual eligible dagger, Swipe and Mutilate hits; use a QA proc gate, recipient-owned poison state and world-space fading skulls. Exercise status refresh/expiry and regeneration suppression with fixtures.
7. Apply late skill buffering, cancel/focus/down rules, applicable shared progress bar and HUD feedback. Run focused and Warrior/Phase 1 regression checks, inspect the running scene where practical, and document all provisional values and unverified art/phone/network behavior.
