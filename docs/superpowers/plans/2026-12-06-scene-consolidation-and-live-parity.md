# Scene consolidation and live parity

Use Main for the complete menu, selection, Solo and LAN flows. Stage1Entry owns loading and retry. Stage1QA owns Ancient Forest gameplay. Each remaining QA scene keeps one repeatable test purpose and uses live code for common behavior. Preserve resource IDs, combat rules, approved assets, save formats, LAN authority, and the authored QA layouts.

| Order | Entry point | Purpose |
| --- | --- | --- |
| 1 | Main, Stage1Entry, Stage1QA | Live play, loading and Ancient Forest |
| 2 | ClassSkillQA | Single-class practice on neutral terrain with dummies |
| 3 | ClassTerrainQA | Class movement and skills on the forest test terrain |
| 4 | GameTerrainQA | Controlled fights against regular monsters and Leshen |
| 5 | MonsterAIArena | Regular monster sensing and traversal across two repeatable maps |
| 6 | LeshenControlArena | Direct boss controls and boss AI checks on those repeatable maps |

## 1. Retire Forest Monster QA

- [x] Trace the scene, script, UID and shared assets across runtime, tests, documents and exports. Keep the runtime catalog, lineup, effects, sounds and class lineup.
- [x] Verify Mushroom Folk's five action scales and vertical offsets, then put those values in its existing controller. Check that no live caller still preloads the retired scene script.
- [x] Remove the obsolete Monster AI Arena K hotkey and hint. No controller creates its AttackPreview node. Continue using the actual monster controllers for autonomous attacks.
- [x] Close the clean ForestMonsterQA tab in the editor. Move the scene, its script and UID, and the unused attack preview script and UID to a recoverable archive outside the import tree. Record original paths and hashes.

- [x] Audit the resaved Encounter HUD wrapper and duplicate Options Preview. Archive both after confirming the stage instantiates the HUD script and the settings regression uses the root options fixture.

## 2. Bring the class arenas onto the live HUD settings

- [x] Exercise the overlay from the actual Stage 1 and three class arenas. Check initial saved opacity and control size, both signals, and launcher alignment after resize.
- [x] Give the existing in-game overlay one HUD binding and launcher layout. Use this binding from Stage1QA, the standalone Warrior fixture, Class Skill QA and the terrain builder used by Class Terrain and Game Terrain. Remove the duplicated launcher positioning functions. Keep the QA encounter panels and controls available.
- [x] Run the focused HUD test, mobile movement and Stage 1 menu fixtures. Inspect the rendered desktop and phone-sized layout.

## 3. Bring class channel lights onto the live implementation

- [x] Exercise Fire Breath and Arcane Beam in both class arenas and Stage 1. Check sample counts, ray clipping, beam ownership, interruption and class-switch cleanup.
- [x] Share the live Fire Breath and Arcane Beam sampler among those scenes. Use beam-owned anchors and preserve its wall-impact light offset. Release old samples when a channel ends or loses its segment. Keep arena terrain and ambient settings local.
- [x] Verify Game Terrain uses the catalog's monster names and reserved Leshen index, and update its controls label to match its implemented combat and navigation.

## 4. Record and verify the result

- [x] Update the architecture map, testing guide, monster transfer guide and current integration references. Mark historical entries as such where needed.
- [x] Verify retired resources are absent from project inputs. Import the cleaned project and run focused regressions, Smoke, Gameplay and LAN with the documented rendered fallback. Record actual results and device limits.

## Verification

Godot 4.7.2 passed the clean import and Smoke suite, all 13 Gameplay checks, and rendered LAN on Windows with both host and guest. Focused checks passed for Mushroom Folk combat, Game Terrain monster selection and Rogue targeting, class switching and terrain parity, the root options fixture, shared HUD settings, Stage 1 menu, mobile movement HUD, channel lighting, and terrain skill lighting.

Rendered HUD assertions covered 1280 × 720, 960 × 432, and 800 × 600. The 1280 × 720 Ancient Forest and 960 × 432 Class Skill QA captures showed the menu aligned with the party row. These are Windows viewport checks. Physical Android testing is outside this run.

All seven archived files matched their recorded hashes. The resource audit found no retired path or UID in authored runtime and test inputs. New documentation links resolved. Some focused checks produced Godot resource diagnostics during shutdown after their assertions passed.
