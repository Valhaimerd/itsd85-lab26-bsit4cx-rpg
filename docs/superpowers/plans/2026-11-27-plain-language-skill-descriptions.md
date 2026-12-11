# Plain-language skill descriptions implementation plan

**Goal** · Give every Character Selection skill a short description of what it does, and make movement-speed readings easier to scan.

**Copy style** · Start with the action or its effect. Use plain words and aim for a single sentence. A second short sentence is useful when it explains a meaningful consequence, such as a finishing blow healing more. Reserve numerical values, durations, stack counts, and timing for the readings and the Details panel.

## Proposed descriptions

### Warrior

| Skill | Proposed description |
| --- | --- |
| Throw Weapon | Hurl your axe farther and harder the longer you wind up. |
| Wild Charge | Run faster and take less damage. |
| Berserker | Trade defense for faster, harder swings that heal you on hit. |
| Killing Spree | Melee hits restore health and build up the damage of later swings. |
| Whirlwind | Spin with your axe, hitting nearby enemies and taking less damage. |

### Rogue

| Skill | Proposed description |
| --- | --- |
| Shock Powder | Stun enemies with powder you can throw or scatter at your feet. |
| Shadowstep | Teleport behind an enemy and stop it from moving. |
| Mutilate | Rush an enemy and strike to heal yourself. A finishing blow restores more health. |
| Coated Blades | Your hits can leave enemies poisoned, slowly draining their health. |
| Swipe | Slash enemies in your path as you dash, briefly avoiding damage. |

### Archer

| Skill | Proposed description |
| --- | --- |
| Power Shot | Prepare arrows that mark enemies and make your next shots against them hit harder. |
| Barrage | Fire a quick volley of arrows in the direction you aim. |
| Rain of Arrows | Shower a chosen area with arrows from above. |
| Rhythm | Hit with regular arrows or Power Shot to draw faster and ready volleys sooner. |
| Kick | Kick nearby enemies back while on the ground. |

### Paladin

| Skill | Proposed description |
| --- | --- |
| Purge Heal | Strike a chosen enemy to stun it and restore your health. |
| Divine Oath | Call down a hammer that stuns nearby enemies and blesses you or a chosen ally. |
| Battle Banner | Carry a banner that heals nearby allies and helps them move and act faster. |
| Vanguard | Your next basic hit stuns its target when Vanguard is ready. |
| Guard | Raise your shield to reduce damage from the direction you face. |

### Priest

| Skill | Proposed description |
| --- | --- |
| Penance | Channel radiant bolts that burst on impact, hurting enemies and shielding nearby allies. |
| Circle of Healing | Send out a pulse that heals you and nearby allies. |
| Barrier | Raise a barrier that repels enemies and protects allies inside from direct hits. |
| Healing Focus | Your healing can make later heals and shields stronger on the same target. |
| Radiant Burst | Heal yourself or an ally, or strike an enemy with a burst of light. |

### Fire Mage

| Skill | Proposed description |
| --- | --- |
| Fire Breath | Unleash a fan of fire that pushes enemies back and leaves them burning. |
| Meteor | Call down meteors that scorch enemies around each impact. |
| Wall of Flames | Raise walls of fire that burn enemies and block their path. |
| Scorching Flames | Fire hits can make enemies take more damage from your later fire spells. |
| Fireball | Launch a fireball that explodes and leaves nearby enemies burning. |

### Frost Mage

| Skill | Proposed description |
| --- | --- |
| Frost Nova | Send out a burst of frost that damages and freezes nearby enemies. |
| Ice Lance | Charge a piercing lance to hit harder. Enemies freeze shortly after it hits. |
| Blizzard | Summon a storm that rains down ice shards, hurting and slowing enemies they hit. |
| Winter's Chill | Frost Nova, Ice Lance, and Blizzard can make your next Icicle freeze its target. |
| Icicle | Fire a shard of ice that slows the enemy it hits. |

### Arcane Mage

| Skill | Proposed description |
| --- | --- |
| Arcane Missiles | Send a volley of magic missiles that home in on a chosen enemy. |
| Arcane Beam | Channel a beam that damages enemies in its path. Solid terrain stops it. |
| Burst Blink | Teleport and blast enemies around your starting point and destination. |
| Fissile Magic | Arcane hits can trigger an explosion that damages nearby enemies. |
| Arcane Blast | Strike a chosen enemy with a focused burst of arcane energy. |

## Movement-speed display

| Display | Current example | Proposed example |
| --- | --- | --- |
| Wild Charge in the compact card and Details | 240 units/s • 6 s | 240 • 6 s |
| Monster Details move-speed row | 110 units/s | 110 |
| Character Selection base movement speed | 180 | 180 |

Keep speed bonuses such as +20%, the duration suffix in 6 s, and units on distances. Use the existing values and labels for accessibility. This is a display change to the two places that currently print an absolute speed with a suffix.

## Implementation after copy approval

### Update the Character Selection copy

- [x] Replace the 40 description strings in scripts/ui/character_skill_details.gd with the approved wording in class and slot order. Use the existing description field, which scripts/ui/character_selection_preview.gd already renders below the compact readings.
- [x] Remove the units/s suffix from the Wild Charge reading in scripts/ui/character_skill_details.gd. The existing renderer feeds that reading to both the compact card and the Details panel.
- [x] Use existing Details rows for important behavior that would otherwise disappear from the UI. Good candidates include Whirlwind’s early stop, Penance’s shield refresh and grant cap per Priest, and Arcane Blast’s cooldown starting after recovery. Keep these explanations close to the relevant reading. Read the matching controllers before expanding a row.
- [x] Extend the existing character_selection_responsive_test.gd fixture to check all descriptions for active, nonempty copy without numeric text and to assert the exact Wild Charge reading in both displays. Render representative long descriptions at standard and compact landscape sizes and check line breaks and the description divider.

### Shorten the Monster Details speed row

- [x] In _monster_details_stats() in scripts/ui/map_selection_preview.gd, keep the current decimal formatting and trailing-zero trim. Display that value with the existing Move speed label and icon.
- [x] Extend tests/map_selection_preview_test.gd with a check for a whole-number speed from the roster. Use a test-only fractional speed to check that decimal trimming still works. Run it alongside tests/character_selection_responsive_test.gd with the project’s Godot console executable.

## Verification

All forty live strings match the approved wording. Character Selection and Map Selection fixtures passed, including the compact and expanded Wild Charge value and the fractional Monster Details speed check. Rendered cards fit at 1280 × 720 and 960 × 540. Smoke passed using the existing import cache.
