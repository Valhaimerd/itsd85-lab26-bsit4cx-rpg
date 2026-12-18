extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://scenes/qa/monsters/mobs/set1/set1mobs.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(4)
 a.player.test_health=10
 a.player.mode="ghost"
 var old_player=a.player
 var old_monster=a.monster_owner
 var old_audio=old_monster.idle_audio
 var old_effect=Node2D.new()
 old_effect.set_meta("monster_effect_owner",old_monster.get_instance_id())
 a.add_child(old_effect)
 var old_routes=a.platform_routes
 var old_generation: int=a.navigation_map.generation
 var e=InputEventKey.new()
 e.physical_keycode=KEY_M
 e.pressed=true
 Input.parse_input_event(e)
 for i in range(4): await process_frame
 if a.active_map != 1 or a.selected_monster != 4 or a.player.test_health != 100 or a.player.mode != "alive" or is_instance_valid(old_player):
  push_error("map reset or hotkey failed"); quit(1); return
 if is_instance_valid(old_monster) or is_instance_valid(old_audio) or is_instance_valid(old_effect):
  push_error("Map switch kept the old monster, audio or effect"); quit(1); return
 if a.platform_routes == null or a.platform_routes == old_routes or a.navigation_map.generation == old_generation:
  push_error("Map 2 did not replace Map 1 routes and navigation"); quit(1); return
 for i in range(10):
  a._select_monster(i)
  if a.monster_owner.routes != a.platform_routes or a.monster_owner.navigator.navigation != a.navigation_map:
   push_error("wrong navigation for monster %d" % i); quit(1); return
  if absf(a.monster_owner.global_position.x-a.monster_spawn.x)>2: push_error("wrong monster spawn %d" % i); quit(1); return
  if i==0 and a.monster_owner.allow_arena_detour: push_error("old detour enabled"); quit(1); return
 a._select_monster(0)
 a._switch_map()
 await process_frame
 if a.active_map != 0 or a.selected_monster != 0 or a.platform_routes == null: push_error("return switch failed"); quit(1); return
 print("ARENA_MAP_SWITCH_ALL_MONSTERS_OK")
 a.queue_free()
 await process_frame
 quit()
