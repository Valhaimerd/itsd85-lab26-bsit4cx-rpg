# Dodge immunity

Use this rule for every skill that lets a player evade an attack. A dodge spends the attack's contact with that player. The same swing or projectile cannot hit that player when protection ends, even if the player leaves and re-enters its path.

For example, a Wolf bite touches a dashing player at 0.12 s. The bite still overlaps at 0.20 s, after the window ends. Both samples belong to the same bite, so neither damages the player. A different attack first touching at 0.20 s can land.

## Current abilities

| Ability | Dodge from committed start | Movement at normal speed | Cooldown |
| --- | --- | --- | --- |
| Shared Dash, all classes | First 0.17 s | 0.25 s, up to 125 units | 2 s from launch |
| [Rogue Swipe](rogue-phase2-qa.md) | First 0.17 s | 0.25 s, up to 130 units | 3 s, separate from Dash |

The action must still be active and the player alive. The start is inclusive and the end exclusive. Aiming gives no protection. Cancellation, interruption and early completion end protection immediately. Use elapsed physics time. Battle Banner can speed up Swipe's motion without advancing the dodge clock faster.

## Resolve each contact once

The attacker owns contact history. The player owns the dodge window. In LAN play the host runs both decisions using the normal input and combat simulation. Clients present the resulting health, shields, statuses and effects.

1. Check the attack phase, target eligibility, geometry and terrain. A blocked or out-of-range attempt spends no contact. Keep detection, aggro, body collision and hurtboxes active during a dodge.
2. For each eligible player, check the attack's own hit list. Record the player's instance ID on the first valid overlap, **before** resolving damage. One-shot attacks can use their existing event flag. Never clear a hit list on dodge expiry, on leaving the shape or on a new animation frame.
3. Call [StageDamage.try_hit](../scripts/stage_damage.gd) once. A false result rejects the hit and all effects that depend on it. A true result permits on-hit effects even if armor, a damage multiplier or absorption leaves HP unchanged. Never infer success from the HP delta.
4. Clear the list on a new attack or an explicitly independent hit, such as the next pulse of a multi-hit spell. One sweep sampled over many frames is one hit. Several shapes belonging to that hit share the list. End the list with the attack, including cancellation, despawn or reset.

Example for a regular monster with a persistent melee hitbox, inside its loop over validated contacts. Here `hit_ids` is a dictionary owned by that attack.

```gdscript
var victim_id := actor.get_instance_id()
if hit_ids.has(victim_id):
    continue
hit_ids[victim_id] = true
if not preload("res://scripts/stage_damage.gd").try_hit(actor, damage, true):
    continue
var root_status = actor.get_node_or_null("MossRoot")
if root_status:
    root_status.apply_root(1.0)
```

Pass `false` as the third argument for a boss. A hostile status-only hit can pass zero damage. Keep any status, knockback, hit sound, hit flash or attached impact visual after the successful contact check. A swing or launch cue still plays when the monster attacks.

### Projectiles

For each movement segment, find the nearest blocking terrain and process eligible player crossings before it in travel order. Each projectile owns an `evaded_ids` dictionary for its entire flight. On a rejected contact, remember that player, skip all impact behavior and continue through the remaining segment in the same physics step. Another player behind the dodger can still be hit. Keep the normal wall response, lifetime and impact behavior. If projectiles are pooled in future, clear their history only on a new launch.

See [Spider Web and Wisp Spark](../scripts/monster_spider_web.gd) and [Leshen Thorn](../scripts/monsters/bosses/leshen/leshen_arena_projectile.gd).

## Which effects pass through

| Event during a dodge | Result |
| --- | --- |
| New hostile melee, projectile, area or boss contact | No damage, shield consumption, new poison, slow, root, stun, freeze, push or hit feedback. |
| Existing poison or control | Existing timers continue. Poison ticks keep their damage rules. Starting a dodge does not cleanse a status. |
| Healing, Penance, Battle Banner, other friendly effects and Health Orbs | Resolve through their normal recipient and pickup rules. Keep friendly projectiles able to connect. |
| Terrain and movement | Keep normal collisions, gravity and platform rules. Define any future hazard's eligibility explicitly. |
| Rogue Mutilate and Shadowstep | Mutilate's 0.20 s damage protection still allows contact. Shadowstep's 0.30 s target loss affects targeting. Neither grants this dodge. |

## Add a new immunity

1. Choose the intended rule. For a complete dodge, add an independently tunable duration to [character base stats](../scripts/character_base_stats.gd) and define the committed start, early exits and end time in the skill record.
2. Extend [the shared actor's is_dodging()](../scripts/characters/shared/character_action_qa.gd) for a shared action. For a class skill, follow [Rogue Swipe](../scripts/characters/rogue/rogue_skill_qa.gd) and delegate all other actions to `super.is_dodging()`. Reset elapsed time on every commit and tie protection to the live action. Leave damage, status, targeting and pickup systems independent of skill names.
3. Use the same duration in [the skill card, tooltip and Details](../scripts/ui/character_skill_details.gd). Explain hit effects and projectile bypass. Keep immunity to damage alone, resistance to specific controls and loss of targeting separate.
4. Extend the tests below. Check immediately before and after expiry, early cancellation, an already active poison stack, a second player, a fresh attack and a fully absorbed hit. For a new attack include sustained overlap and re-entry. For a projectile include two players and a wall in the same movement step.

## Regression checks

Run the [runtime verification suites](testing-and-release.md) from the Godot project.

| Suite | Checks |
| --- | --- |
| Smoke | [Skill readings and Details](../tests/character_selection_responsive_test.gd) |
| Gameplay | [Action timing and cancellation](../tests/dodge_windows.gd), [melee and boss contacts](../tests/dodge_contacts.gd), [projectile travel](../tests/dodge_projectiles.gd) |
| Lan | [Host handling of guest dodge, shields, healing, buffs and pickups](../tests/dodge_party.gd) plus the suite's separate host and guest session |
