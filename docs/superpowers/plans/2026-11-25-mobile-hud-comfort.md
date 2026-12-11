# Mobile HUD Comfort and Archer Aim Implementation Plan

**Status** · Implemented and verified in Godot. Physical two-thumb tuning pending. · 25 November 2026

**Goal** · Make downward attack and skill drags easier to reach on a landscape phone and make Archer's bow steadier during fine aiming.

**Approach** · Reuse the shared Godot skill HUD, its artwork, and its pointer ownership. Place the attack cluster from the movement joystick's final edge gaps. Tune the bow's touch aim in the Archer HUD, then use the existing aim path in solo and LAN play.

## Layout

All sizes are per side in the HUD's 1280 × 720 design space. Scale sizes and offsets through the existing HUD transform.

| Control | Current | Proposed | Change |
| --- | ---: | ---: | ---: |
| Movement joystick | 221 | 187.85 | 15% smaller |
| Attack joystick | 195 | 214.50 | 10% larger |
| Skill, kick, Dash and Revive buttons | 101.40 | 91.26 | 10% smaller |

- Keep the movement joystick centered where it is today, subject to keeping it inside the display safe area. Preserve its current **75.4 HUD units** of effective input travel and its movement, jump and crouch thresholds. The thumb graphic can travel a shorter distance to fit the smaller base.
- Match the **Movement left gap** to the **Attack right gap**, measured from the final outer frames to the safe-area edges. Give both frames the same bottom gap. At 1280 × 720 with no insets, the proposed final left and right gaps are **101.58** units, the bottom gap is **120.58**, and Attack moves from **(1025, 465)** to approximately **(963.93, 384.93)** at its top-left corner. The Attack center rises about **70** units.
- Move the whole right-side cluster with Attack. Preserve the current weapon and tier I–III order on the arc. Keep **Revive, Dash, weapon or Kick** in that left-to-right order. Keep at least 10 HUD units between neighboring touch frames at the reference size. Reuse the common smaller button size for Dash and Revive so they still match the skills.
- Move the frame, touch bounds, icon, highlight, cooldown, and attached indicators together. Check Archer's ammo and recharge text, Fire Mage's placement-window indicators, and the Revive hold ring. Keep the separate Cancel Skill control available during holds.

## Archer bow aim

The current attack stick measures the angle from its center. Archer then normalizes the input, so lowering vector strength alone leaves twitchy changes in direction once the input passes the dead zone. The larger stick provides more thumb travel. The following first-playtest values address small angle changes near center.

- Start with an **18 HUD-unit center dead zone**, up from about 13.3 units on the current attack stick. While a bow gesture is active, moving back inside the dead zone holds the last valid aim. A new touch starts from facing until it supplies a valid direction. Clearing the gesture resets its stored aim.
- Smooth the angle toward the drag direction with a **45 ms time constant** and frame-time compensation. Use the shortest angular path across the wrap point. Keep the full directional range, including straight down and shallow downward shots to either side.
- Apply this to Archer's touch and mouse-pointer bow draw, hold and release, including Power Shot arrows. The ballistic guide and the released arrow use the same settled direction. Keep keyboard aim, the bow's existing draw and early-release rules, charge, ammo, and projectile physics. Barrage and Rain of Arrows gain the new button placement and extra screen clearance for downward drags. Their individual skill-wheel mapping stays as designed.
- In LAN play, filter the input on the device that owns the pointer and let the host resolve the shot. Carry the final settled bow direction in the existing reliable release input if the last movement update can be missed. Keep one filter pass. Canceling or losing focus clears the gesture without carrying an aim into the next shot.

## Implementation and checks

### 1. Resize and align the shared HUD

**Files** · `scripts/ui/warrior_skill_hud.gd`, `scripts/ui/archer_skill_hud.gd` and `scripts/ui/fire_mage_skill_hud.gd` as needed for attached labels. Extend `tests/mobile_movement_hud_test.gd` and retain `tests/stage1_hud_test.gd` coverage.

- [x] Update the layout test to assert sizes, the movement center, equal outside and bottom gaps, and non-overlapping touch frames. Replace its old absolute right-cluster coordinates with the new geometric assertions. Point its class checks to the current `tests/fixtures/class_qa/` scenes.
- [x] Build the right cluster in the shared HUD as a single translated group. Use Attack-center offsets `(-192.5, 62.5)`, `(-168.5, -60.5)`, and `(-65.5, -163.5)` for the weapon, tier I, and tier II centers. Put tier III's center 187.5 units above Attack's center and its right edge 20 units beyond Attack's right edge at the reference size. Keep the Dash and Revive frames 10 units apart horizontally. Derive the group position from the final move frame and safe rectangle in the same HUD coordinates used for input. Check 16:9, wide 20:9, narrower landscape, and a simulated bottom or side inset.
- [x] Verify two simultaneous pointer IDs, upward jump and downward crouch, drag past the frame while owned, release of either thumb independently, and Dash, Revive and Cancel Skill hit areas. Verify every class uses the new group and keeps its own slot labels.

### 2. Tune bow aim and verify the release

**Files** · `scripts/ui/warrior_skill_hud.gd` and `scripts/ui/archer_skill_hud.gd` for the pointer input. Inspect the bow-release path in `scripts/archer_skill_qa.gd` and the existing release edge in `scripts/multiplayer/lan_match.gd` for the final sample. Extend `tests/archer_phase2_pointer.gd` and use the existing bow ballistics and LAN tests.

- [x] Exercise tiny touch jitter, held aim returning through center, steep and shallow downward aim, a turn across the angle wrap, rapid release, focus loss, and a fresh gesture. Check draw-before-release cancellation and keyboard aim. Validate the same response at different render rates.
- [x] Feed the local trajectory and actual release from the settled direction. In a host/guest test, verify that a guest's final filtered direction drives exactly one host-authoritative arrow even when a last motion sample is missed.
- [x] Run the mobile HUD, Archer pointer and ballistics, stage HUD and LAN authority checks with Godot 4.7.2. Expected markers include `MOBILE_MOVEMENT_HUD_OK`, `ARCHER_PHASE2_POINTER failures: 0`, and `LAN_MATCH_AUTHORITY failures: 0`.
- [ ] Playtest on a physical landscape phone with both thumbs. Check downward basic and Power Shot arrows, Barrage and Rain of Arrows below the player, and simultaneous movement plus an attack or skill. Verify the enlarged Attack target, the smaller skill row and room below the right thumb. Tune the proposed 18-unit and 45 ms values from this test before settling them.

## Verification notes

- The 26 November retune makes Attack **182.325** HUD units per side and the matching skill, Dash and Revive buttons **95.823** units per side. The right cluster's outer edges move 10 HUD units closer to the bottom and right safe edges at the reference size. Insets limit the shift where needed. The Attack center remains the skill arc's anchor as the stick shrinks.
- The Cancel Skill frame, label and hitbox can shift together when safe insets move the attack cluster into their normal location. Added coverage for two asymmetric insets and Android-canceled touch events.
- A camera drag can start in the space above the movement stick or in the existing right-side area. Movement, camera, and combat controls track their own fingers. Releasing the camera finger returns the view to the player. The left area follows the display safe bounds and excludes visible party rows.
- Host simulation holds a drawn bow through an out-of-order motion packet and uses the reliable release's last displayed aim. The simulated reorder regression and a two-process LAN test with the Archer HUD both passed. Some headless runs reported Godot texture or shutdown resource diagnostics.
- The signed ARM64 Android debug build contains the updated HUD and LAN scripts. Version code 2 is installed on the connected phone. [Android Debug v2 APK](<C:/Dev/ITSD85-Game/builds/Dark Bebu RPG - Android Debug v2.apk>)

## Revised combat cluster, 26 November

Skill 2 and Skill 3 sit above Attack. Skill 1 sits above Weapon Skill on the left, with Dash farther left and Revive on the right. The Paint revision moves the combat group right and down and sets the Dash, Weapon Skill and Revive bottoms 11 HUD units below Attack. The layout keeps the controls within the landscape safe area and reserves Revive space while hidden. Cancel Skill fits above the group when space allows. The charge bar moves below the group when its usual position overlaps the controls.

Godot previews at 1565 × 718 and 1056 × 480 verified placement. Touch checks covered safe areas, downward Attack aim, camera pan and skill selection. A physical phone playtest remains pending.

On 27 November, the shared combat cluster gained 7 HUD pixels of right and bottom clearance at the reference scale. A follow-up added another 14 HUD pixels at the right edge, raising the minimum right safe-area gap to 33. The rendered HUD regression passed across the reference layout, alternate aspect ratios, and simulated display insets.
