-- The stat weights of each view, per class and spec, in Cheap Upgrades' units: the view's power stat = 1, a
-- percent stat (hit, crit, haste) = what 1% is worth at level 60 (Cheap Upgrades scales those down below 60
-- and raises Intellect a little for the spell crit it gives at low level).
--
-- The rule the tables keep (Logic.problems checks it): a view lives on its power stat. Spell power for Damage,
-- healing for Healing, the other one counts nothing, and Intellect and Spirit stay at or under 0.5 so a piece
-- with no spell power or healing rarely wins a slot. Cheap Upgrades' own healer tables put Intellect at 2 per
-- point of healing and spell power at 0, which fills the list with Intellect and Spirit greens.
--
-- Where the numbers come from (level 60 figures; no source publishes levelling weights):
--   wowsims/forever presets (github.com/wowsims/forever, ui/specs/priest):
--     Shadow  SP 1, Shadow 1, Int 0.26, hit 1.2 and crit 0.99 per rating (12 and 13.9 per 1%), haste about 0
--     Smite   SP 1, Holy 0.81, Shadow 0.19, Int 0.58, Spirit 0.57, MP5 1.46
--     Disc    healing 1, Int 0.2, Spirit 0.15, MP5 0.4, crit 0.7 per rating (9.8 per 1%)
--     Holy    healing 1, Int 0.35, Spirit 0.3, MP5 0.6, haste 0.5 and crit 0.3 per rating (5 and 4.2 per 1%)
--   timesaver.gg WoW Forever priest stat pages: Shadow Int 0.45, Spirit 0.40, MP5 1, 1% hit 12, 1% crit 10;
--     Discipline Int 0.60, Spirit 0.50, MP5 1; Holy Int 0.60, Spirit 0.40, MP5 1.2
--   Cheap Upgrades' own solo simulation for Shadow: 1% hit 11.3, 1% crit 10.9, wand DPS 1.
-- Choices made here, not measured: Intellect and Spirit sit between the sources and under the 0.5 ceiling; a
-- Discipline or Holy priest's damage is taken as half Holy (Smite, Holy Fire) and half Shadow (Shadow Word:
-- Pain, Mind Blast), since the levelling guides disagree on the mix; haste is 5 per 1% (the sources run from
-- 0 to 16); Shadow's Healing view has no source and copies Discipline's with less crit.
local _, ns = ...

local Data = {}
ns.Data = Data

-- Raise this when a table below changes: profiles already made in Cheap Upgrades are then rewritten.
Data.VERSION = 1

Data.classes = {
	PRIEST = {
		DISC = {
			damage = {
				SPELL_POWER = 1,
				HEALING = 0,
				HOLY_DAMAGE_DONE = 0.5,
				SHADOW_DAMAGE_DONE = 0.5,
				INTELLECT = 0.3,
				SPIRIT = 0.4,
				MP5 = 1.4,
				HIT = 11,
				CRIT = 10,
				HASTE = 5,
				RANGED_DPS = 1,
				STAMINA = 0.2,
				ARMOR = 0.01,
			},
			healing = {
				HEALING = 1,
				SPELL_POWER = 0,
				INTELLECT = 0.35,
				SPIRIT = 0.3,
				MP5 = 1,
				CRIT = 9.8,
				HASTE = 5,
				RANGED_DPS = 0.3,
				STAMINA = 0.15,
				ARMOR = 0.002,
			},
		},
		HOLY = {
			damage = {
				SPELL_POWER = 1,
				HEALING = 0,
				HOLY_DAMAGE_DONE = 0.5,
				SHADOW_DAMAGE_DONE = 0.5,
				INTELLECT = 0.3,
				SPIRIT = 0.4,
				MP5 = 1.4,
				HIT = 11,
				CRIT = 10,
				HASTE = 5,
				RANGED_DPS = 1,
				STAMINA = 0.2,
				ARMOR = 0.01,
			},
			healing = {
				HEALING = 1,
				SPELL_POWER = 0,
				INTELLECT = 0.4,
				SPIRIT = 0.35,
				MP5 = 1,
				CRIT = 4.2,
				HASTE = 5,
				RANGED_DPS = 0.3,
				STAMINA = 0.15,
				ARMOR = 0.002,
			},
		},
		SHADOW = {
			damage = {
				SPELL_POWER = 1,
				HEALING = 0,
				SHADOW_DAMAGE_DONE = 1,
				INTELLECT = 0.3,
				SPIRIT = 0.4,
				MP5 = 1,
				HIT = 11.3,
				CRIT = 10.9,
				HASTE = 5,
				RANGED_DPS = 1,
				STAMINA = 0.2,
				ARMOR = 0.01,
			},
			healing = {
				HEALING = 1,
				SPELL_POWER = 0,
				INTELLECT = 0.35,
				SPIRIT = 0.3,
				MP5 = 1,
				CRIT = 6,
				HASTE = 5,
				RANGED_DPS = 0.3,
				STAMINA = 0.15,
				ARMOR = 0.002,
			},
		},
	},
}
