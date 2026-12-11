# Hunyuan Monk

**Authors: c4_angel, spark_gs_gs**

**Visual design: 果子狸**

**Version: v5.1**

**Supported languages: Simplified Chinese / English**

To translate the mod or add a new language, see [docs/adding-a-language.md](docs/adding-a-language.md).

## Class Overview

Hunyuan Monk: Monks are warriors who seek perfection through contemplation as well as action. They are versatile fighters, especially skilled at unarmed combat without armor. As they grow, Hunyuan monks learn to diversify their unarmed strikes or to strengthen other aspects of their bodies, making themselves more valuable in battle.

<!-- English screenshot: save it as docs/hunyuan_skill_ui_en.png; the <img> below picks it up automatically. -->
<img src="docs/hunyuan_skill_ui_en.png" width="1280" alt="Hunyuan Monk skill point panel (English)">

#### Class Features:

- Cannot wear any armor and loses the monk's innate Magic Resistance
- Cannot use Stealth or Detect Traps
- Can only attack unarmed; cannot use any weapon or equip an off-hand weapon
- Base attacks per round with fists: 1; gains 1/2 attack per round every 3 levels, reaching 4 attacks at level 18
- Fist damage improves with level: 1-8 damage at level 1, +1 maximum damage every 2 levels and +1 minimum damage every 4 levels (for example, 1-9 at level 2 and 2-10 at level 4)
- Fists count as silver and cold iron weapons at level 1 and as +1 weapons at level 3; their enchantment bonus increases by 1 at levels 6, 10, 15, 21 and 28, with matching bonuses to hit and damage
- +2 bonus to Saving Throws vs. Spells
- Movement speed +2, plus a further +1 every 4 levels
- Armor Class improves with level: base AC 7, improving by 1 every 2 levels, with an additional +1 bonus to AC against crushing, slashing and piercing attacks every 4 levels
- Level 1: Gains Spirit Projection: for 2 rounds you become incorporeal, unable to act and immune to all damage, regenerating 5 hit points per second
- Level 2: Gains Hunyuan Training: one skill point every 2 levels, spent on Hunyuan Movement Arts, Hunyuan Inner Arts or Hunyuan Fist Arts
- Level 3: Gains Deflect Missiles: +1 AC against ranged weapons, plus a further +1 every 3 levels
- Level 5: Immunity to all diseases, slow and haste
- Level 8: +1 attack speed, plus a further +1 at level 12
- Level 9: Immunity to charm
- Level 11: Immunity to poison
- Level 20: Immunity to non-magical weapons
- Level 24: +1/2 attack per round
- Level 30: +1/2 attack per round

#### Hunyuan Movement Arts:

Every 6 levels a Hunyuan monk may train one rank of Hunyuan Movement Arts. Each rank adds one daily use of one of the following stances, chosen when the art is used. A first-rank art lasts 1 turn; each additional rank extends the duration by 5 rounds. Up to 5 ranks can be learned. Using one stance while another is active replaces its effect.

- Iron Shirt: Improves resistance to enemy weapon attacks. Each rank of Hunyuan Movement Arts temporarily adds 10% physical damage resistance.
- Essence Aegis: Improves resistance to enemy magic. Each rank of Hunyuan Movement Arts temporarily adds 15% non-physical damage resistance.
- Tiangang Aura: Strengthens you and all allies within 60 feet. Each rank grants you and your allies +1 to hit and +2 damage, and immunity to fear and morale failure. Allies who move more than a round away from the monk lose the effect.

#### Hunyuan Inner Arts:

Inner arts follow the movement of the heart. Four inner arts can be learned, and a Hunyuan monk must learn them in order.

- Wave-Treading Step: First inner art. Your movement becomes unpredictable, making you harder to hit. +3 Armor Class and permanent protection from critical hits.
- Cloudform Art: Second inner art. You evade area spells more effectively: +5 to Breath Weapon saving throws, +2 to Saving Throws vs. Spells and +20% Magic Resistance. Requires level 8.
- Five Qi Convergence: Third inner art. Your wounds heal faster: regenerate 1 hit point every 2 seconds and gain +20 maximum hit points. Requires level 16.
- Focused Essence: Ultimate inner art. Only a Hunyuan monk who has seen many battles and reached level 24 may learn it. You become immune to all mind-affecting effects and your critical hit range increases by 2.

#### Hunyuan Fist Arts:

Reduce the base damage of your unarmed strikes to learn one of the following 7 fist arts; your strikes gain the corresponding effect. Each art has 5 ranks. Elemental arts reduce the fist's crushing damage by 2 per rank, add 1d4 damage of the corresponding type and grant +1 to hit per rank. Physical arts reduce the fist's crushing damage by 2 per rank, add 1d3 damage of the corresponding type and grant +1 to hit per rank.

- Ice Soul: Cold damage. Each hit has a 5%/8%/13%/21%/34% chance to slow the target for 6/9/12/15/18 seconds.
- Blazing Flame: Fire damage. Deals splash damage equal to the fist's own damage to enemies within 15 feet of the target. Affected enemies also suffer -5% fire resistance for 2 rounds.
- Thunder Peal: Lightning damage. Each hit has a 5%/8%/13%/21%/34% chance to stun the target for 2/3/4/5/6 seconds.
- Bone Erosion: Acid damage. Each hit has a 5%/8%/13%/21%/34% chance to permanently lower the target's AC by 1.
- Iron Cleave: Slashing damage. Powerful blows that are hard to withstand; at full rank they can deal tremendous damage. Each hit has a 5%/8%/13%/21%/34% chance to fatigue the target for 18 seconds. At rank 5, a 15% chance to maximize damage for the next 1.5 seconds and deal an extra 1d10 damage.
- Heart Piercer: Piercing damage. Precise strikes that leave the target flustered; at full rank they can cause bleeding. Each hit has a 5%/8%/13%/21%/34% chance to increase the target's chance to miss for 6/9/12/15/18 seconds. At rank 5, a 15% chance to cause bleeding for 2 damage per second for 5 seconds.
- Wind Flurry: No added damage. Sacrifices power for faster strikes. Each hit has an 8%/11%/14%/17%/20% chance to haste you for 4 seconds. At rank 3 the haste becomes Improved Haste. At rank 5, the base damage lost by learning Wind Flurry is reduced.

## High-Level Abilities:

- Weakness Sense: Sense the weaknesses of your enemies to increase your own damage. Each selection increases Hunyuan Fist Arts damage by 8%; can be taken 10 times.
- Hunyuan Reclamation: Recover the crushing damage lost to Hunyuan Fist Arts. Each selection adds 3 points of base crushing damage; can be taken 10 times.
- Greater Movement: Can only be learned after reaching rank 5 of Hunyuan Movement Arts. Its effects are stronger and its duration increases to 5 turns.
	- Iron Shirt: Resistance to all physical damage increases to 65%, and each round you gain one chance to become completely immune to physical damage.
	- Golden Bell: Complete immunity to all non-physical damage.
	- Tiangang Aura: You and your allies gain +3 minimum melee and ranged damage and 1/2 extra attack per round.
- Hunyuan Tempest: While active, the Hunyuan monk unleashes a meteoric flurry of blows, doubling attacks per round and movement speed. Lasts 36 seconds at level 20, increasing by 18 seconds for every 10 levels thereafter.
- Skyrend Palm: 5 ranks total. Each hit has a 20%/40%/60%/80%/100% chance to gain one stack of Qiankun Coalescence; at 4 stacks, your next hit unleashes Skyrend Strike: base unarmed damage +60%/70%/80%/90%/100%, damage added by Hunyuan Fist Arts +10%/20%/30%/40%/50% (stacking with Weakness Sense) and critical hit chance +35%. Coalescence lasts 3 rounds and is refreshed by each successful application; if you fail to gain another stack or unleash Skyrend Strike within that time, all accumulated stacks are lost.

## Changelog

- v5.1 2026.12
  - Added multi-language support: tra is the single translation source, panel UI strings are also resolved to strrefs and injected into M_C4MKT.lua at install time, and a new English tra (lang/english) is included.
  - Fixed skill point panel window lifecycle issues: a leftover panel and a stale character pointer could crash the game; the panel is now cleaned up when the session is destroyed.
- v5.0 2026.11
  - **Note**: This version requires EEex. It was developed against EEex v1.3.1; the minimum working version still needs testing, but v1.2.0 or later is recommended.
  - Added the skill point UI, which shows remaining and spent points more clearly.
  - Moved the core mechanics from global scripts to EEex, reducing script-side load and stutter when combined with other script-heavy mods.
  - Adjusted some ability descriptions.
  - Fixed a few small issues introduced in the previous version.
- v4.5 2026.11
  - **Note**: This is the last version that does not require ***EEex***; later versions rebuild the skill system with ***EEex***.
  - Fixed scripts not working during the SoD campaign in EET.
  - Fixed occasional errors in daily ability uses.
  - Vajra Palm rank 5: the maximum-damage window now starts on the next hit and lasts 1.5 seconds (23 ticks).
  - Mantis Fist: haste duration 6 s -> 4 s.
- v4.4 2024.09
  - The overall goal was to make as many abilities useful as possible, modestly improve early-game power and cover some fatal mid-game weaknesses.
  - Fixed a bug that prevented Greater Movement Arts from being learned in the non-Enhanced Edition build.
  - Ability changes:
    * Added 3 physical fist arts so that, in an Improved Anvil setup, rank 1 Blazing Flame is not the only useful fist and the other fists are not pure downsides that leave skill points with nothing worth spending on.
    * Adjusted the values of the 2nd, 3rd and 4th inner arts so they are worth their high-level requirements.
    * Adjusted the duration of Hunyuan Tempest to indirectly make the other HLAs more attractive.
    * Adjusted Skyrend Palm values: expected damage per point was too low (under 1 point); removed its fixed maximum damage.
    * Added silver and cold iron tags to fists, avoiding the awkward case where some monsters are immune and the monk cannot use weapons.
    * Base AC 9 -> 7, Hunyuan Reclamation 2 -> 3, Weakness Sense 5% -> 8%.
- v4.3 2018.10.06
  - Fixed a bug that could grant skill points more than once.
  - Improved the mod packaging format.
- v4.2 2018.09.16
  - Removed redundant code that could prevent Movement Arts ranks from updating.
- v4.1 2018.09.10
  - Updated fl#add_kit_ee.
  - Fixed a bug where Wave-Treading Step's AC bonus did not apply.
  - Added small icons and descriptions for the Movement Arts.
- v4 2018.07.22
  - This version drops support for the original games and targets the Enhanced Editions only.
  - Reworked some abilities and their application using EE mechanics, without affecting the game's built-in monk class or kits.
  - Fixed attacks per round stacking incorrectly in previous versions.
  - Ability changes:
    * Tiangang Aura radius increased to 60 feet.
    * Wave-Treading Step now creates an irremovable hood that protects against critical hits.
    * Removed two physical damage fist arts from Hunyuan Fist Arts: Panther Fang Thrust and Gale Slash.
    * Standardized fist art effects to chance-based: 5%/8%/13%/21%/34% at ranks 1-5.
- v3.0 2018.01.30
  - On the Enhanced Editions the mod now adds a kit instead of replacing the kitless monk.
  - Installing on the Enhanced Editions no longer affects the fist effects of other monk kits.
  - Changed how some abilities apply so they work in both the original game and the Enhanced Editions.
  - Added component 2: patches monk-specific equipment that grants bonuses to unarmed hit and damage; install it after any mod that adds new items.
  - Changed some ability effects; refer to the class and training descriptions in game for the exact values.
- v2.0 2017.05.13
  - Rebuilt almost every ability.