extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var manager=load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
 manager.initial_class = 0
 root.add_child(manager)
 await process_frame
 manager.switch_class(3)
 var qa=manager.active
 await create_timer(0.3).timeout
 Input.action_press("qa_skill_weapon")
 await create_timer(0.08).timeout
 Input.action_release("qa_skill_weapon")
 await create_timer(0.55).timeout
 assert(qa.guard_active)
 Input.action_press("qa_skill_weapon")
 await create_timer(0.08).timeout
 Input.action_release("qa_skill_weapon")
 await create_timer(0.5).timeout
 assert(not qa.guard_active and qa.active_slot == -1)
 Input.action_press("qa_skill_weapon")
 await create_timer(0.07).timeout
 Input.action_release("qa_skill_weapon")
 await create_timer(0.5).timeout
 assert(qa.guard_active)
 Input.action_press("qa_skill_weapon")
 await create_timer(0.05).timeout
 qa.set_skill_aim(0,Vector2(-50,0),Vector2.ZERO)
 await create_timer(0.1).timeout
 Input.action_release("qa_skill_weapon")
 await create_timer(0.1).timeout
 assert(qa.guard_active and qa.guard_facing == -1)
 qa.cancel_skill()
 await create_timer(0.5).timeout
 assert(not qa.guard_active and qa.active_slot == -1)
 qa._start_banner()
 qa._spawn_banner_particle(1)
 var particles=[]
 for c in qa.get_children():
  if c is AnimatedSprite2D and String(c.animation).begins_with("banner_particle_"): particles.append(c)
 assert(particles.size()>0)
 var pos=particles[0].global_position
 qa.body.global_position.x += 50
 assert(particles[0].global_position == pos)
 manager.switch_class(4)
 await process_frame
 qa=manager.active
 qa._start_barrier()
 await create_timer(0.3).timeout
 assert(get_nodes_in_group("priest_barrier_lights").size()==1)
 var barrier_light = get_nodes_in_group("priest_barrier_lights")[0]
 assert(barrier_light.texture.get_width() == 128 and barrier_light.texture.get_height() == 128)
 await create_timer(0.25).timeout
 assert(barrier_light.texture.get_width() == 128 and barrier_light.texture.get_height() == 128)
 assert(barrier_light.energy > 0.0)
 assert(qa.barrier_visuals.size()==2)
 qa._end_barrier()
 await create_timer(0.7).timeout
 assert(get_nodes_in_group("priest_barrier_lights").is_empty())
 print("PALADIN_PRIEST_REVISION_OK")
 manager.queue_free()
 await process_frame
 quit()
