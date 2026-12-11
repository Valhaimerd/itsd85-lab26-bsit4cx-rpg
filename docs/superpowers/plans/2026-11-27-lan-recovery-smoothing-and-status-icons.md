# LAN recovery, movement, and status icon implementation plan

**Goal** · Keep Ancient Forest playable after P1 is downed, smooth player movement on joiner screens, and show active buffs and monster debuffs in the top-right status strip. Generate the new artwork before changing gameplay or the HUD.

**Approach** · Keep simulation on the host. Use a short buffer of host snapshots for guest presentation, and derive each status display from the host's state for the recipient. Keep the 16 × 16 artwork in the project's existing icon pipeline.

## Findings

- The debugger stopped in `stage1_encounter.gd:190` while `refresh_party_targets()` passed a previously freed manager to a typed `Node2D` parameter. A disposable Godot probe reproduced the exact error by freeing a manager still referenced by `managers`. The method's validity guard sits after type checking. Defeated managers can free themselves, and the encounter currently prunes the list when appending a new manager. The probe isolated the reference failure. The exact in-match sequence involving P1 still needs a regression.
- LAN sends player snapshots every 50 ms. Guests ease toward the latest received position each render frame and assign animation frame and progress on receipt. That exposes delivery cadence to the rendered motion. The receiver and guest camera update on separate callbacks. Measure both the replicated actor and the guest's own camera before pinning down each contributor to the reported jitter.
- The local HUD derives most status icons from the local class fields. Party rows carry health, class, and downed state without active effects. The owner skill snapshot includes Oath and a subset of class fields, but lacks a complete recipient view of other casters' protection and of player-side monster debuffs. Existing world-effect replicas follow a separate path.
- The live Kick and Bow Arrow are already 16 × 16. At alpha 128, Kick occupies a 12 × 10 bounding box with 58 visible pixels. Bow Arrow occupies a 12 × 11 box with 44. Archer's Power Shot and Barrage reach both axes of the 16 × 16 canvas and provide scale references.

## 1 · Artwork first

Sources for the active Archer slots are under `icons and layouts/Skills/Icons/Archer/` in the resources workspace. The runtime locations are `assets/ui/phase2/Archer/Kick.png` and `assets/ui/phase2/Archer/Bow Arrow.png`. The exact-source entries live in `docs/archer-phase2-manifest.json`.

- [x] **First batch — Kick and Bow Arrow.** Generate one detailed square transparent source per icon. Kick depicts an Archer boot driving forward, with one bold amber motion sweep. Bow Arrow depicts a single broadheaded arrow aimed diagonally up-right, with distinct fletching and a strong shaft. Use the current icons as subject references and Power Shot and Barrage as scale and contrast references. Use broad shaded forms that survive reduction. Keep each silhouette clear over the existing HUD and ammo count.
- [x] **Second batch — missing monster status art.** Start with Poison (a bright green venom drop with a dark center) and Web Slow (an off-white web with a strong central junction). Generate Root (a dense bind of mossy forest roots) and Stun (a gold impact star) in the same batch, as requested. Divine Oath, Battle Banner, Penance, and Barrier have existing live icons to reuse. Check existing source drawings and approved gameplay states before naming any further icon.
- [x] **Native export.** After explicit generation, show each full-size source for approval. After approval of the exact image, preserve the original bytes, crop transparent excess with recorded padding, and reduce to a transparent 16 × 16 RGBA PNG. Compare hard-alpha, palette-controlled exports at 1× and integer enlargement on the actual dark HUD. Start with an opaque bounding box at least 14 × 14 and a 15–16 px longest axis. Keep enough interior transparency to identify a boot, arrow, or web. The occupancy target describes the outer silhouette, so useful transparent space remains.
- [x] **Review and handoff.** Check heavy edge clusters, clear silhouette, no cut tips, no fringe, and visual contrast with the other slots. Reject details that collapse into noise. Archive prior versions through the current asset process, record exact source and rendered hashes, and update the active copy records only after approval. Review Kick with its live ammo count and Bow Arrow in the existing draw/aim state. The project still uses the same gameplay action, input and projectile art.

## 2 · Keep the encounter running when P1 goes down

**Files** · `scripts/stage1_encounter.gd`, `scripts/game_terrain_monsters.gd` for manager ownership, and the existing LAN authority and ENet fixtures.

- [x] Add a failing fixture for a defeated manager leaving while P1 is down and another player is targetable. Reproduce the post-despawn refresh independently so the test catches the stale reference. Check the boss and regular-monster paths. Capture errors as well as exit code.
- [x] Prune managers on exit and verify instance validity before calling the typed retarget method. Use lifecycle cleanup that also works across countdown, active wave, break and scene shutdown. Preserve the encounter's error when an undefeated required spawn is unexpectedly removed.
- [ ] Test that the surviving guest can move, attack, finish the wave and revive P1 through the existing rules. Check the ghost/recovery path and that a full-party wipe still produces defeat. Cover the same down/revive sequence for a non-host player and confirm stale manager references stay gone on Retry.

## 3 · Smooth joiner presentation

**Files** · `scripts/multiplayer/lan_match.gd`, the existing player camera entry points it calls, and LAN presentation/loopback fixtures.

- [ ] Record render positions and displayed animation across steady walking, reversing, slopes, run-to-stop and a dropped or late sample. Exercise the guest's own avatar and another player as seen by the guest. Measure cadence and render spacing at 30, 60 and a high refresh rate.
- [x] Use a small, capped per-player history keyed by host simulation time and epoch. Start around two normal updates (about 100 ms) behind for teammates, and tune the local guest toward one update (about 50 ms) if the result remains stable and responsive. Interpolate between samples on a monotonic render timeline. Hold the latest valid pose during a longer gap. Retain epoch rejection, and reset history on spawn, respawn, discontinuous relocation, disconnect and Retry.
- [x] Let locomotion loops advance smoothly on the same displayed timeline, with phase corrected without rewinding at every packet. Use authoritative transitions for attacks, turns, jumps, dashes, knockback, down and revive. Reconcile the follow camera and aim with the displayed local guest position. Keep hit, collision, movement eligibility, skill execution and HP on the host.
- [ ] Compare displacement variation and visible backwards steps before and after with uneven packet delivery. Check facing and feet on slopes, the local guest's input delay and aim, animation timing, effects attached to the avatar, first-frame reveal, and the camera through cinematics. Run real ENet host/guest and physical LAN tests when devices are available.

## 4 · Show buffs and debuffs on the affected player

**Files** · `scripts/multiplayer/lan_match.gd`, `scripts/ui/warrior_skill_hud.gd`, `scripts/ui/party_status_display.gd`, the existing class/status components, and the approved status icon registry.

- [x] Build a per-recipient presentation view on the host using stable IDs, active durations, stacks where meaningful, and a source when needed. Reuse actual gameplay state. For Oath use the affected body. For Barrier use the current protection area. For Penance read positive, unexpired absorption from the caster's state for that recipient, including immediate depletion. For Battle Banner use the same active area and ally eligibility as its healing. Check entry and exit, overlapping providers and caster departure.
- [x] Read live monster-applied Root (Leshen and Moss Monster), Stun (Golem), Poison (Mushroom Folk), and Web Slow (Giant Spider) from existing player components. Show the count of active poison stacks and derive remaining time from them. Preserve the player status rules for immunity, slow strength, duration and damage. Retain existing local skill buffs and stacks.
- [x] Send the compact view through existing authoritative actor synchronization and reject stale epochs and attempts. Use reliable start/clear only if testing shows the snapshot cadence misses a status users need to see. Use the local player's existing top-right status strip within the safe area. Reuse the current press-and-hold detail interaction. Map icon IDs to local assets and provide a labeled fallback for an active effect pending artwork. Check existing attached world effects against scope so replication neither duplicates them nor reveals hidden characters through terrain.
- [ ] Verify both directions over ENet: a guest caster buffing P1 and P1 buffing a guest. Test an affected third character, recipient mismatches, dispel or natural expiry where supported, shield depletion, area exit, down/revive and Retry. Confirm actual monster debuffs appear for the affected host and guest and coexist with buffs. Check top-right strip spacing and touch controls on wide and narrow landscape screens. Update the stage/asset records and use the existing LAN build revision check if the wire format changes.

## Implementation record

Archer Kick and Bow Arrow V3 are approved and exported. Their source hashes, reduction settings and prior V2 exports are recorded in the Archer Phase 2 manifest. Each 16 × 16 artwork touches all four sides while retaining transparency. The HUD still switches the icon on bow draw and hold and keeps the live ammo count.

Poison, Root, Stun and the cleaner revised Web Slow source were approved and exported. All four are 16 × 16 with visible bounds from 14 × 16 to 16 × 16. The conversion expands Poison horizontally by 17% within its crop to meet that footprint. The [status icon manifest](../../stage1-status-icons-manifest.json) records the exact source and native hashes. The top-right strip uses nearest-neighbor filtering and shows timers and applicable stack counts.

The guest's pose buffer uses 75 ms for the local avatar and 100 ms for teammates. Simulated render tests cover 30, 60 and 120 FPS with uneven arrival and a missing sample. World movement, damage and combat outcomes remain host-authoritative. The peer build identifier is `ancient-forest-lan-5`.

The original freed manager reproduced the debugger error before the encounter guard changed. The authority fixture covers both a freed tracked manager and a freed boss reference. It also covers selected Oath, host Penance targeting and shield depletion, and entering and leaving Barrier. The LAN fixture exercises guest Penance on P1, Root, two Poison stacks, Web Slow, P1 revival, a full wipe and successful Retry. The clean-copy Smoke and Gameplay suites passed. The final live LAN suite and a rendered 960 × 540 Windows host/guest loopback passed. Windows HUD fixtures verified all six new icons, nearest-neighbor filtering, the Archer slot swap, status timers and press-and-hold details. An earlier rendered loopback missed a guest Priest cast at the default window size. Live import still reports the editor-restored QA backup's missing script. Physical-device motion and audio still need a device pass.

## Verification order

Approve and export the icon art first. Implement and verify each runtime task independently. Run the project's Smoke, Gameplay and LAN suites plus `warrior_party_status_test.gd`, `mobile_movement_hud_test.gd` and `stage1_camera_test.gd` for the display and control changes. Extend the two-process LAN fixture for the downed-P1 and recipient-effect scenarios. Record physical-device results separately from loopback evidence.
