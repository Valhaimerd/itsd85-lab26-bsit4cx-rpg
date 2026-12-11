extends RefCounted
## Base skill readings for Character Selection, grouped in CharacterCatalog slot order.
## Sources are the matching class skill controllers and their designated projectile scripts.

const STATS = preload("res://scripts/character_base_stats.gd")
const ICON = preload("res://scripts/ui/combat_stat_icon.gd").Kind

enum Recipient { NEUTRAL, ENEMY, SELF, ALLY }

# Each skill has categories, a short description, and a list of readings.
# Reading order is icon, recipient, caption, value.
const DETAILS := {
    &"warrior": [
        # Throw Weapon
        [["Atk"],
         "Hurl your axe farther and harder the longer you wind up.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "8–16"],
            [ICON.RANGE, Recipient.NEUTRAL, "Travel (units)", "300–600"],
            [ICON.CAST, Recipient.NEUTRAL, "Full charge", "1 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "2 s"],
        ]],
        # Wild Charge
        [["Buff", "Protect"],
         "Run faster and take less damage.", [
            [ICON.MOVEMENT, Recipient.SELF, "Self move speed", "240 • 6 s"],
            [ICON.SHIELD, Recipient.SELF, "Self damage taken", "−25% • 6 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "12 s"],
        ]],
        # Berserker
        [["Buff", "Heal"],
         "Trade defense for faster, harder swings that heal you on hit.", [
            [ICON.ATTACK, Recipient.SELF, "Self melee damage", "+50% • 10 s"],
            [ICON.ATTACK_SPEED, Recipient.SELF, "Basic attack speed", "+40% • 10 s"],
            [ICON.HEALTH, Recipient.SELF, "Extra healing per eligible hit", "+1 HP / hit"],
            [ICON.MOVEMENT, Recipient.SELF, "Self move speed", "+100% • 2 s"],
            [ICON.SHIELD, Recipient.NEUTRAL, "Increased damage taken · Self drawback", "+30% • 10 s"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "1.5 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown begins after the buff ends", "16 s"],
        ]],
        # Killing Spree
        [["Buff", "Heal"],
         "Melee hits restore health and build up the damage of later swings.", [
            [ICON.ATTACK, Recipient.SELF, "Self melee damage", "+5% / stack"],
            [ICON.STACKS, Recipient.SELF, "Self stack cap", "5 stacks"],
            [ICON.COOLDOWN, Recipient.SELF, "Stack interval", "0.5 s"],
            [ICON.COOLDOWN, Recipient.SELF, "Stack duration", "5 s"],
            [ICON.HEALTH, Recipient.SELF, "Self healing", "1 HP / hit"],
            [ICON.COOLDOWN, Recipient.SELF, "Heal interval", "0.1 s"],
        ]],
        # Whirlwind
        [["Atk", "Protect"],
         "Spin with your axe, hitting nearby enemies and taking less damage.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "5 / 0.35 s"],
            [ICON.SHIELD, Recipient.SELF, "Self damage taken", "−10%"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Max spin · Use again to stop early", "5.25 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown after spin", "6 s"],
        ]],
    ],
    &"rogue": [
        # Shock Powder
        [["Debuff"],
         "Stun enemies with powder you can throw or scatter at your feet.", [
            [ICON.STUN, Recipient.ENEMY, "Enemy stun", "2 s"],
            [ICON.RANGE, Recipient.NEUTRAL, "Impact radius", "120 units"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "12 s"],
        ]],
        # Shadowstep
        [["Mobility", "Debuff"],
         "Teleport behind an enemy and root it. Can cast in midair.", [
            [ICON.ROOT, Recipient.ENEMY, "Enemy root", "2 s"],
            [ICON.RANGE, Recipient.NEUTRAL, "Target range", "240 units"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "7 s"],
        ]],
        # Mutilate
        [["Atk", "Heal", "Mobility"],
         "Dash into striking range from the ground or midair. A hit heals you, and a finishing blow heals more.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "18"],
            [ICON.HEALTH, Recipient.SELF, "Self healing", "4 HP / hit"],
            [ICON.HEALTH, Recipient.SELF, "Self heal on kill", "8 HP"],
            [ICON.RANGE, Recipient.NEUTRAL, "Target range", "240 units"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "12 s"],
        ]],
        # Coated Blades
        [["Atk", "Debuff"],
         "Your hits can leave enemies poisoned, slowly draining their health.", [
            [ICON.POISON, Recipient.ENEMY, "Enemy poison", "1 / s • 3 s"],
            [ICON.POISON, Recipient.ENEMY, "Poison chance", "40%"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Roll interval per enemy", "0.5 s"],
        ]],
        # Swipe
        [["Atk", "Mobility", "Protect"],
         "Slash enemies in your path as you dash, briefly avoiding damage.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "14"],
            [ICON.RANGE, Recipient.SELF, "Self dash limit", "130 units"],
            [ICON.SHIELD, Recipient.SELF, "Self immunity", "0.17 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "3 s"],
        ]],
    ],
    &"archer": [
        # Power Shot
        [["Atk", "Buff", "Debuff"],
         "Prepare arrows that mark enemies and make your next shots against them hit harder.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy arrow damage", "9–18 / arrow"],
            [ICON.STACKS, Recipient.SELF, "Self prepared arrows", "5 • 15 s"],
            [ICON.ATTACK, Recipient.ENEMY, "Bow vulnerability", "+5% / stack"],
            [ICON.STACKS, Recipient.ENEMY, "Enemy mark cap", "5 stacks"],
            [ICON.COOLDOWN, Recipient.ENEMY, "Enemy mark duration", "5 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "10 s"],
        ]],
        # Barrage
        [["Atk"],
         "Fire a quick volley of arrows in the direction you aim.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "12 / arrow"],
            [ICON.STACKS, Recipient.NEUTRAL, "Volley size", "3 arrows"],
            [ICON.CAST, Recipient.NEUTRAL, "Base preparation", "0.6 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "8 s"],
        ]],
        # Rain of Arrows
        [["Atk"],
         "Shower a chosen area with arrows from above.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "10 / arrow"],
            [ICON.STACKS, Recipient.NEUTRAL, "Volley size", "15 arrows"],
            [ICON.RANGE, Recipient.NEUTRAL, "Target range", "720 units"],
            [ICON.RANGE, Recipient.NEUTRAL, "Landing radius", "130 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Base preparation", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "20 s"],
        ]],
        # Rhythm
        [["Buff"],
         "Hit with regular arrows or Power Shot to draw faster and ready volleys sooner.", [
            [ICON.CAST, Recipient.SELF, "Self charge time", "−10% / stack"],
            [ICON.STACKS, Recipient.SELF, "Self stack cap", "3 stacks"],
            [ICON.COOLDOWN, Recipient.SELF, "Self stack duration", "5 s"],
        ]],
        # Kick
        [["Atk", "Debuff"],
         "Kick nearby enemies back while on the ground.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "6"],
            [ICON.MOVEMENT, Recipient.ENEMY, "Enemy knockback", "15 units"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Ammo recovery", "4 s / arrow"],
        ]],
    ],
    &"paladin": [
        # Purge Heal
        [["Atk", "Debuff", "Heal"],
         "Strike a chosen enemy to stun it and restore your health.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "%d" % STATS.PURGE_HEAL_DAMAGE],
            [ICON.STUN, Recipient.ENEMY, "Enemy stun", "%s s" % STATS.PURGE_HEAL_STUN_SECONDS],
            [ICON.HEALTH, Recipient.SELF, "Self healing", "5 HP"],
            [ICON.RANGE, Recipient.NEUTRAL, "Target range", "500 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "%s s" % STATS.PURGE_HEAL_CAST_SECONDS],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "%d s" % STATS.PURGE_HEAL_COOLDOWN_SECONDS],
        ]],
        # Divine Oath
        [["Atk", "Buff", "Protect", "Debuff"],
         "Call down a hammer that stuns nearby enemies and blesses you or a chosen ally.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy area damage", "14"],
            [ICON.STUN, Recipient.ENEMY, "Enemy stun", "1 s"],
            [ICON.ATTACK, Recipient.ALLY, "Direct damage · Chosen ally or self", "+10% • 8 s"],
            [ICON.SHIELD, Recipient.ALLY, "Damage taken · Chosen ally or self", "−20% • 8 s"],
            [ICON.RANGE, Recipient.NEUTRAL, "Target range", "500 units"],
            [ICON.RANGE, Recipient.NEUTRAL, "Impact radius", "120 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "%s s" % STATS.DIVINE_OATH_CAST_SECONDS],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Hammer fall", "0.35 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "12 s"],
        ]],
        # Battle Banner
        [["Heal", "Buff"],
         "Carry a banner that heals nearby allies and helps them move and act faster.", [
            [ICON.MOVEMENT, Recipient.ALLY, "Move speed", "+20%"],
            [ICON.ACTION_SPEED, Recipient.ALLY, "Action speed", "+25%"],
            [ICON.HEALTH, Recipient.ALLY, "Party healing", "4 HP / 2 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Aura duration", "12 s"],
            [ICON.RANGE, Recipient.NEUTRAL, "Aura size (units)", "576 × 370"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown after aura", "16 s"],
        ]],
        # Vanguard
        [["Debuff"],
         "Your next basic hit stuns its target when Vanguard is ready.", [
            [ICON.STUN, Recipient.ENEMY, "Enemy stun", "2 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Proc cooldown", "6 s"],
        ]],
        # Guard
        [["Protect"],
         "Raise your shield to reduce damage from the direction you face.", [
            [ICON.SHIELD, Recipient.SELF, "Self frontal damage", "−70%"],
            [ICON.CAST, Recipient.NEUTRAL, "Shield raise", "0.2 s"],
        ]],
    ],
    &"priest": [
        # Penance
        [["Atk", "Protect"],
         "Bolts damage enemies and shield allies or self. Up to four grants per Priest per target. Eligible impacts refresh the shield.", [
            [ICON.ATTACK, Recipient.ENEMY, "Area damage per impact", "%d" % STATS.PENANCE_DAMAGE],
            [ICON.SHIELD, Recipient.ALLY, "Base shield per impact", "+%d" % STATS.PENANCE_ABSORPTION],
            [ICON.SHIELD, Recipient.ALLY, "Shield cap per Priest", "%d" % STATS.PENANCE_MAX_ABSORPTION],
            [ICON.COOLDOWN, Recipient.ALLY, "Shield duration", "%d s" % STATS.PENANCE_ABSORPTION_SECONDS],
            [ICON.RANGE, Recipient.NEUTRAL, "Bolt travel limit", "1024 units"],
            [ICON.RANGE, Recipient.NEUTRAL, "Impact radius", "86.6 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.CAST, Recipient.NEUTRAL, "Max channel", "3.2 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "8–12 s"],
        ]],
        # Circle of Healing
        [["Heal"],
         "Send out a pulse that heals you and nearby allies.", [
            [ICON.HEALTH, Recipient.ALLY, "Ally/self healing", "15% max HP"],
            [ICON.RANGE, Recipient.NEUTRAL, "Heal radius", "180 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "16 s"],
        ]],
        # Barrier
        [["Protect", "Debuff"],
         "Raise a barrier that repels enemies and protects allies inside from direct hits.", [
            [ICON.SHIELD, Recipient.ALLY, "Ally/self protection", "Direct hits • 8 s"],
            [ICON.MOVEMENT, Recipient.ENEMY, "Enemy displacement", "Repel"],
            [ICON.RANGE, Recipient.NEUTRAL, "Field radius", "180 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown after field", "20 s"],
        ]],
        # Healing Focus
        [["Buff"],
         "Your healing can make later heals and shields stronger on the same target.", [
            [ICON.HEALTH, Recipient.ALLY, "Ally/self healing", "+10% / stack"],
            [ICON.SHIELD, Recipient.ALLY, "Shield absorption", "+10% / stack"],
            [ICON.STACKS, Recipient.ALLY, "Ally/self stack cap", "3 stacks"],
            [ICON.COOLDOWN, Recipient.ALLY, "Ally/self buff time", "8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Shared proc interval", "0.2 s"],
        ]],
        # Radiant Burst
        [["Atk", "Heal"],
         "Heal yourself or an ally, or strike an enemy with a burst of light.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "%d" % STATS.RADIANT_BURST_DAMAGE],
            [ICON.HEALTH, Recipient.ALLY, "Ally/self healing", "10 HP"],
            [ICON.RANGE, Recipient.NEUTRAL, "Target range", "500 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.7 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "2 s"],
        ]],
    ],
    &"fire_mage": [
        # Fire Breath
        [["Atk"],
         "Unleash a fan of fire that pushes enemies back and leaves them burning.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "4 / 0.25 s"],
            [ICON.FIRE, Recipient.ENEMY, "Enemy burn", "1 / s • 8 s"],
            [ICON.RANGE, Recipient.NEUTRAL, "Fan reach", "360 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Fan duration", "4 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown after fan", "6 s"],
        ]],
        # Meteor
        [["Atk"],
         "Call down meteors that scorch enemies around each impact.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy area damage", "16 / impact"],
            [ICON.FIRE, Recipient.ENEMY, "Enemy burn", "1 / s • 8 s"],
            [ICON.STACKS, Recipient.NEUTRAL, "Volley size", "3 meteors"],
            [ICON.RANGE, Recipient.NEUTRAL, "Target range", "720 units"],
            [ICON.RANGE, Recipient.NEUTRAL, "Impact radius", "130 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "12 s"],
        ]],
        # Wall of Flames
        [["Atk", "Debuff"],
         "Raise walls of fire that burn enemies and block their path.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "4 / 0.25 s"],
            [ICON.FIRE, Recipient.ENEMY, "Enemy burn", "1 / s • 8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Wall duration", "8 s / wall"],
            [ICON.STACKS, Recipient.NEUTRAL, "Placement limit", "4 walls • 6 s"],
            [ICON.RANGE, Recipient.NEUTRAL, "Target range", "720 units"],
            [ICON.CAST, Recipient.NEUTRAL, "First cast", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "12 s"],
        ]],
        # Scorching Flames
        [["Debuff"],
         "Fire hits can make enemies take more damage from your later fire spells.", [
            [ICON.FIRE, Recipient.ENEMY, "Fire vulnerability", "+10% / stack"],
            [ICON.FIRE, Recipient.ENEMY, "Vulnerability chance", "35%"],
            [ICON.STACKS, Recipient.ENEMY, "Enemy stack cap", "5 stacks"],
            [ICON.COOLDOWN, Recipient.ENEMY, "Enemy debuff time", "5 s"],
        ]],
        # Fireball
        [["Atk"],
         "Launch a fireball that explodes and leaves nearby enemies burning.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy area damage", "%d" % STATS.FIREBALL_DAMAGE],
            [ICON.FIRE, Recipient.ENEMY, "Enemy burn", "1 / s • 8 s"],
            [ICON.RANGE, Recipient.NEUTRAL, "Impact radius", "48 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "2 s"],
        ]],
    ],
    &"frost_mage": [
        # Frost Nova
        [["Atk", "Debuff"],
         "Send out a burst of frost that damages and freezes nearby enemies.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy area damage", "15"],
            [ICON.FREEZE, Recipient.ENEMY, "Enemy freeze", "2 s"],
            [ICON.RANGE, Recipient.NEUTRAL, "Impact radius", "240 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "8 s"],
        ]],
        # Ice Lance
        [["Atk", "Debuff"],
         "Charge a piercing lance to hit harder. Enemies freeze shortly after it hits.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "14–28"],
            [ICON.FREEZE, Recipient.ENEMY, "Enemy freeze", "2 s"],
            [ICON.COOLDOWN, Recipient.ENEMY, "Freeze delay", "0.8 s"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast plus full charge", "0.8 s + 1 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "8 s"],
        ]],
        # Blizzard
        [["Atk", "Debuff"],
         "Summon a storm that rains down ice shards, hurting and slowing enemies they hit.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "4 / shard"],
            [ICON.MOVEMENT, Recipient.ENEMY, "Enemy slow", "50% • 3 s"],
            [ICON.RANGE, Recipient.NEUTRAL, "Target range", "650 units"],
            [ICON.RANGE, Recipient.NEUTRAL, "Area size (units)", "320 × 160"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Storm duration", "18 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown after storm", "12 s"],
        ]],
        # Winter's Chill
        [["Debuff"],
         "Frost Nova, Ice Lance, and Blizzard can make your next Icicle freeze its target.", [
            [ICON.FREEZE, Recipient.ENEMY, "Enemy freeze", "2 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Proc cooldown", "10 s"],
        ]],
        # Icicle
        [["Atk", "Debuff"],
         "Fire a shard of ice that slows the enemy it hits.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "%d" % STATS.ICICLE_DAMAGE],
            [ICON.MOVEMENT, Recipient.ENEMY, "Enemy slow", "50% • 3 s"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "2 s"],
        ]],
    ],
    &"arcane_mage": [
        # Arcane Missiles
        [["Atk"],
         "Send a volley of magic missiles that home in on a chosen enemy.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "4 / missile"],
            [ICON.STACKS, Recipient.NEUTRAL, "Volley size", "Up to 12"],
            [ICON.RANGE, Recipient.NEUTRAL, "Target range", "896 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown after volley", "8 s"],
        ]],
        # Arcane Beam
        [["Atk"],
         "Channel a beam that damages enemies in its path. Solid terrain stops it.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "2 / 0.25 s"],
            [ICON.RANGE, Recipient.NEUTRAL, "Beam reach", "896 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.CAST, Recipient.NEUTRAL, "Max channel", "5 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown after beam", "12 s"],
        ]],
        # Burst Blink
        [["Atk", "Mobility"],
         "Teleport and blast enemies around your starting point and destination.", [
            [ICON.ATTACK, Recipient.ENEMY, "Damage per blast", "12"],
            [ICON.RANGE, Recipient.SELF, "Self blink limit", "330 units"],
            [ICON.RANGE, Recipient.NEUTRAL, "Impact radius", "86.6 units"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown", "5 s"],
        ]],
        # Fissile Magic
        [["Atk"],
         "Arcane hits can trigger an explosion that damages nearby enemies.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy area damage", "8"],
            [ICON.RANGE, Recipient.NEUTRAL, "Impact radius", "100 units"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Proc cooldown", "3 s"],
        ]],
        # Arcane Blast
        [["Atk"],
         "Strike a chosen enemy with a focused burst of arcane energy.", [
            [ICON.ATTACK, Recipient.ENEMY, "Enemy damage", "%d" % STATS.ARCANE_BLAST_DAMAGE],
            [ICON.RANGE, Recipient.NEUTRAL, "Target range", "650 units"],
            [ICON.CAST, Recipient.NEUTRAL, "Cast", "0.8 s"],
            [ICON.COOLDOWN, Recipient.NEUTRAL, "Cooldown after recovery", "2 s"],
        ]],
    ],
}

static func for_slot(class_id: StringName, slot: int) -> Array:
    var skills: Array = DETAILS.get(class_id, [])
    return skills[slot] if slot >= 0 and slot < skills.size() else []
