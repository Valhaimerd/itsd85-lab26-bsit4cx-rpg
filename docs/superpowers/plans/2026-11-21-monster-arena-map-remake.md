# Monster AI Arena — two 25-tile test layouts

Status: proposed design only. Preserve the current arena scene, Fire Mage, monster selection, controls and map switching; no implementation yet. Both layouts are collision-only with readable tile boundaries, based on the Ancient Forest reference, not textured production art. Each has exactly 25 horizontal tiles indexed 0–24. One tile is 64 native pixels (128 scene units at the arena's current 2x scale). The normal jump remains 70 native pixels; a one-tile rise is 64, leaving only 6 native pixels nominal clearance before physics/rounding/shape effects. Test actual landings rather than assuming clearance.

Coordinates use baseline ground top y=0; negative heights are above ground, positive below. The table is a design schematic, not a verified navigation graph. Fill solid terrain below each listed surface and use solid boundaries at the outer map edges. Ramps connect stated elevations without gaps.

## Map 1 — pit and low hill

| Columns | Proposed collision |
| --- | --- |
| 0–4 | Flat solid ground at y=0; Fire Mage and monster start on separate clear tiles here. |
| 5–7 | Three-tile-wide pit, solid floor at y=+1 tile; one-way bridge at y=0 spans the opening. The bridge supports landing and permits jumping up from below and player drop-through. |
| 8–10 | Flat ground at y=0, providing a clear landing and approach. |
| 11–13 | Solid walkable hill: one-tile 45-degree up ramp, one-tile crest at y=-1, one-tile down ramp. |
| 14–17 | Flat ground at y=0; optional one-way ledge spanning columns 15–16 at y=-1 for vertical traversal. |
| 18–20 | Low solid step at y=-1 with one-way side ledges at y=0 extending into neighboring flat areas, or omit this feature if it blocks safe movement; no hidden walls. |
| 21–24 | Flat ground at y=0 with room to turn. |

## Map 2 — varied approaches

| Columns | Proposed collision |
| --- | --- |
| 0–3 | Flat solid ground at y=0; clear start positions. |
| 4–6 | Walkable solid hill: one-tile up ramp, one-tile crest at y=-1, one-tile down ramp. |
| 7–10 | Flat solid ground; two-tile one-way ledge over columns 8–9 at y=-1. |
| 11–14 | Four-tile-wide pit, solid floor y=+1; one-way bridge at y=0. Include at least one safe drop/return position away from both pit walls. |
| 15–17 | Flat ground with one-way ledge over columns 16–17 at y=-1, allowing a second offset jump test. |
| 18–20 | Three-cell-wide solid obstacle top at y=-1 with sufficient clearance and accessible one-way ledges on both sides; revise during physics validation if unreachable. |
| 21–24 | Flat ground, with a small one-tile ramp/crest only if a verified route remains in both directions. |

## Large-body pit and safety

The test pit has one-tile vertical interior between solid floor and bridge underside, not two stacked platforms. It deliberately tests 63x63-native-pixel monsters: floor-to-bridge underside clearance is tight, so one-way bridge thickness must not consume the chamber's standing height. If the 1-native-pixel margin is insufficient in Godot, retain the requested floor/bridge height difference and adjust one-way collision thickness/position or shape margin only after measurement; do not silently increase pit depth or shrink hitboxes. Always provide a clear solid floor, no kill void, and sufficient horizontal width for the body to jump and land. Bridge is one-way and permits jumping upward, landing from above, and intentional drop-through. Test drop then return, collision-exception cleanup and repeated attempts for both 63x63 monsters, plus Fire Mage.

All elevations within the normal route must have usable ascent and descent; ramps, walkable tops and one-way platforms must have enough headroom and supported landing width for the relevant monster. Avoid relying on the 6-pixel jump margin without a runtime check. Prevent pits, platform ends or solids from trapping the player; add steps, ramps or a reset route when needed. Monster-specific route generation remains a separate implementation; no guarantee of universal pathing.

## Validation after approval

Keep M map switch and 1–9/0 selection, reset both actors and spawn the selected monster in the active layout. Verify exact width, collision positions, slopes and one-way behavior; player traversal in both directions, every pit drop/exit and camera boundaries; then run representative small, large and slow monster profiles, in particular Troll/Moss and Golem. Test actual play and capture screenshots at key regions. Reproduce both direct platform jumps and drop-then-return, unreachable goals, fire wall, collision walls and map/monster switching. Save observed failures rather than claiming every monster can traverse after a geometry-only test. Graph generation, dynamic navigation and mobile performance remain separate work.

## Initial rebuild

The two approved V2 25-column layouts are constructed in MonsterAIArena using 128-scene-unit cells and one-cell 45-degree slopes. One-way platforms use one-scene-unit physics thickness with an 8-scene-unit visual for readability; pit height is one tile. Map switching resets both actors and preserves selection. The old Map 1 route points and center-specific firewall detour are disabled because they describe removed terrain; local navigation remains. Headless tests verified platform counts, generated candidate discovery, and simulated post-drop pit exits for Wolf, Golem, Troll and Moss on both maps. Map 1 initial area was inspected with a live screenshot; full maps and user-controlled drop sequences remain unverified.

Reusable pathing gaps remain open: existing experimental graph found 134 and 140 candidates but no cross-map route for Wolf or Golem profiles on either layout. It is not connected to monsters. Do not claim map-wide navigation is complete; slope, offset jump and route execution must be implemented and tested before activation.


Update: one shared manually authored route graph per new layout is active for all ten monsters. Wolf and Golem executed hill and raised-ledge routes headlessly on both maps, and simulated pit returns for four profiles passed. Graph connectivity is not proof of safe execution on every route. Automatic generation remains disconnected; arbitrary maps, full routes, live audio/visual checks and dynamic firewall detours remain unverified. One-way platform visuals now use the Class Skill QA orange while retaining thin one-way collision for pit clearance.

