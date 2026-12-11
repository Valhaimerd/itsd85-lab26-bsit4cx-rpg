# Reusable terrain navigation — first two gaps

Status: planning only. This proposal covers automatic routes and body-aware route execution for existing grounded monsters. It does not authorize implementation or artwork.

## Gap 1: derive routes from the map

Extend the existing surface sampler and graph builder instead of drawing per-monster routes. Start with the arena's StaticBody2D rectangles, polygon ramps and tagged one-way platforms; identify walkable surfaces, headroom and supported landing points. Generate walk/slope, 70-native-pixel jump, fall and drop-through links from each applicable movement profile. Validate actual body clearance and landing support along candidate arcs; omit unsafe or unsupported transitions. Use the existing AStar2D graph. Add a debug view of surfaces, links, selected route and failed transitions. Future TileMap adapters remain separate work; do not claim all possible maps work.

Generate only after map collision is ready and rebuild after a map switch or permanent terrain change. Use reusable movement profiles with actual collision dimensions, speed, jump height and gravity; share a graph only when profiles produce compatible links. Do not substitute Wisp's special float rules or change monster combat, speed, detection or jump heights.

## Gap 2: execute and recover with large bodies

Connect the generated graph first to Wolf, then test a large-body monster (Golem) before enabling it for others. A route must use collision-aware walking, ramps, jumps and one-way drops, keeping a transition stable until landing or a genuine failure; no teleporting, jump boosting or repeated direction switching. Restore one-way collision correctly after drop-through. If blocked or landing fails, mark the transition temporarily unavailable, replan with bounded retries and pause if no safe route exists. Maintain last-seen pursuit and avoid tracking hidden players. Temporary Fire Mage walls require contact-first evaluation, safe jumps or alternative routes; if dynamic rerouting is not ready, keep existing behavior and mark the limitation.

## Verification and rollout

In both arena layouts test Wolf then Golem and Boar: pit drop/return, offset and stacked platforms, block jumps, slopes, headroom, dead ends, unreachable targets and collision walls. Test other profiles, including Troll and Moss, before enabling them. Demonstrate actual movement and landing, not just generated graph paths; exercise both directions, selected-monster/map resets, and existing combat. Add a third rearranged collision-only layout as an acceptance test if existing maps are insufficient. Verify dynamic obstacles and replan on appearance/removal separately. Keep manual Map 1 routes and existing fallback until the replacement passes these checks; report unsupported map shapes and unresolved routes. Measure startup and physics cost before mobile use. Production multiplayer, moving platforms and destruction are outside this first scope.

The arena maps were rebuilt on the 25-cell approved layouts. The obsolete Map 1 graph is disabled on these maps. Initial headless diagnostics found no cross-map path for either Wolf or Golem using the current experimental graph, so the generated graph remains disconnected; neither automatic map-wide routing nor generalized failure recovery is complete. Local traversal remains available. The new one-tile pit return passed simulated post-drop tests for Wolf, Golem, Troll and Moss on both maps.

