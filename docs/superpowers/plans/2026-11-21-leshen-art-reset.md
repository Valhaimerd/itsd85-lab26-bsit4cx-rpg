# Leshen Artwork Reset Plan

**Status:** Cleanup authorized and implemented on 21 November 2026. No replacement artwork was generated or approved. See `docs/leshen-control-arena.md` and the authoritative Leshen integration record for current status.

**Goal:** Remove the current Leshen body artwork and portrait, preserve standalone effects and sound candidates, and mark the written design and integration records for a fresh visual revision.

**Scope confirmed by the user:** Remove idle and every body action, including walking; remove the separate boss portrait; retain effects that do not contain Leshen's body; retain sounds for review; keep the two-map test arena but disable Leshen until redesigned.

## Inventory and boundaries

- The authoritative resources workspace contains 15 body sets: idle, move V3, charge V2, jump V2, downward claw, thorn throw, root cast, scream rise, scream loop, scream descent V3, grounded scream V2, dramatic death V2, and the three entrance phases Awaken/Rise/Settle. Each has an original generated PNG, rendered PNG and animated GIF: **45 files** under `monster definitions/Stage 1 Boss/Leshen/`, excluding `Effects/`.
- The Godot project contains **15 matching rendered body PNGs** under `assets/monsters/leshen/`, plus their associated import metadata. Remove only the body sheets and their associated generated import metadata, not the entire directory. A SHA-256 scan found those same 15 as exact body-sheet duplicates in the project; repeat the inventory immediately before deletion.
- Delete the portrait source at `resources/icons and layouts/UI Assets/In Game HUD/Leshen Boss Portrait Source.png` and its identical project copy at `assets/ui/hud/Leshen Boss Portrait Source.png`, plus the project's associated import metadata. The portrait contains Leshen's head and upper body. Remove its live HUD reference safely.
- Preserve all body-free `Leshen/Effects/` sources, rendered sheets, GIFs and records: claw swipe, branch flight and both embedded-branch versions, root warning V2 and root eruption V1, charge debris, scream debris V2, death debris and entrance leaves. Preserve corresponding imported effects in Godot. Their existing review flags remain; compatibility with a future body and palette must be reassessed.
- Preserve the Leshen sound candidates, including the source recordings and imported PCM copy. Their mapping remains provisional and needs a listening review.
- Preserve the written boss concept, attack roles, source-approval rules, 192 x 248 body cell exception, detached-effect cell sizes and the separately agreed 140-native-pixel jump target. The old idle's occupied bounds, coordinates, samples, palette and look are historical observations only, not a future identity reference or palette.
- Do not delete unrelated game art, panel backgrounds, user-provided reference illustrations, unrelated monsters or other character assets. Inspect any additional exact duplicate or derived image before classifying it; do not assume every image with `Leshen` in its name contains the rejected body. Do not create an archive of deleted body imagery unless the user later asks for one.

## Task 1: Inventory and preserve independent assets

**Files:** The resources Leshen folder; `assets/monsters/leshen/`; `assets/audio/leshen/`; the two portrait paths above.

- [x] List the exact existing body-image files, portrait copies and matching `.import` files. Check that the 45 resource body files and 15 Godot body sheets still match the current inventory. Search both workspaces for references and exact copies; classify any additional generated body images before deletion.
- [x] Record a hash inventory of all standalone effect files and sounds so their preservation can be checked after cleanup. Do not rely only on folder names if an image could contain body artwork.
- [x] Remove the 45 body images and the 15 Godot body sheets with only their own import metadata. Remove the two confirmed portrait images and the portrait's import metadata. Preserve effect and sound files byte-for-byte. Do not delete historical text records or unrelated files as a side effect of removing asset directories.

## Task 2: Remove live dependencies without breaking other scenes

**Files:** `scenes/Main.tscn`, `scenes/LeshenControlArena.tscn`, `scripts/leshen_control_arena.gd`, `scripts/leshen_controlled.gd`, `scripts/ui/warrior_encounter_qa.gd`, and related Leshen scene tests.

- [x] Remove the old Leshen comparison sprite, idle texture reference and now-unused frame resources from `Main.tscn`. Keep the Paladin, camera, floor, UI and unrelated scene content intact.
- [x] Keep the Leshen control arena and both existing maps. Keep Fire Mage usable; show a clear message that Leshen is unavailable pending redesign. Make `2` safely report that status instead of spawning a missing texture or invisible damage target. Keep `1`, `M` and `R` functional. Remove or disable the old body-dependent controller, action mappings and tests so they cannot load deleted assets or misrepresent Leshen as playable. Preserve the body-free effect files and sound files, without automatically attaching them to a placeholder.
- [x] Remove the deleted portrait load from `warrior_encounter_qa.gd` and leave its portrait area empty; keep the boss panel, health display and other encounter QA behavior functional.
- [x] Search project scenes, scripts, resource files and tests for removed filenames and UIDs. Remove live dependencies, rather than allowing missing resources or re-creating the old character from cached imports.

## Task 3: Flag and reconcile design documents

**Files:** `resources/monster definitions/Stage 1 Boss/Leshen Visual Design.md`, `Leshen Attack Design.md`, `Leshen Consistency Review.md`, `Leshen/Leshen Godot Integration.md`, `Leshen/Leshen Three-Phase Correction Plan.md`, `Leshen/Leshen Phase 1 Body Review.md`, the body export records, applicable effect records and shared integration guides; Godot's `docs/leshen-control-arena.md`, copied sprite-reference documents and the previous arena plan.

- [x] Mark the visual design as **revision required; no approved body or idle exists**. Retain the general skull-faced, antlered forest guardian and selected action concepts as concept, while flagging colors, palette, scale comparison, anatomy and full cross-action consistency for a new design pass.
- [x] Replace active instructions that treat the deleted idle as canonical or its sampled colors as an approved palette. Mark previous comparisons, body exports, correction plans and old source approvals as historical/deleted, not as available assets. Reconcile affected shared guides and copied Godot references so no active route points to deleted files.
- [x] Mark retained effects and sounds as available but still review-required. Their colors, attachments, timing and compatibility with the eventual new body must be checked; the reset does not approve recoloring or new artwork.
- [x] Update arena documentation to say Leshen is disabled, note the retained Fire Mage and two maps, and preserve previously measured jump information as a historical test result rather than proof of a current playable boss.
- [x] Document the next design sequence: agree on visual direction and exact palette, document the new identity and action requirements, then generate only on an explicit request. Each source needs its own approval before saving or exporting. No new art is authorized by the cleanup.

## Task 4: Verify

- [x] Compare all preserved effect and sound hashes with the pre-deletion inventory. Confirm the targeted body and portrait files are absent from both workspaces and inspect exact-match search results.
- [x] Open and run `Main.tscn` and the retained test arena. Check Fire Mage movement, both maps, reset, selection of disabled Leshen, and the separate Warrior encounter HUD without a portrait. Confirm no missing-resource or script errors.
- [x] Update or replace body-dependent scene tests to assert the disabled state, preserved maps and Fire Mage behavior. Run appropriate Godot headless checks and record any existing unrelated failures separately.
- [x] Search active documentation for references to the deleted body/portrait files and for claims of an approved Leshen idle; historical records must clearly identify removed assets. Report the final inventory and any unresolved references accurately.

## Completion evidence — 21 November 2026

Removed 45 resource body images, 15 matching Godot sheets, two portrait copies, and their associated import metadata and matching cache entries. The 61 recorded preserved effect and sound files matched their SHA-256 values; the inventory is `docs/leshen-reset-preserved-hashes.json`. The current Leshen integration record has nine local links, all resolving. No active scene, script or test references the removed body sheets or portrait.

Headless tests passed for `leshen_control_arena.gd`, `arena_remade_map.gd`, `fire_mage_visual_combat.gd` and `warrior_phase2_smoke.gd`; the latter two emitted resource-in-use warnings at shutdown. Godot live checks opened the arena, `Main.tscn` and Warrior QA, including map switch, Fire Mage movement, disabled selection and the empty boss portrait. The body artwork and portrait require a new design; sounds and body-free effects remain.
