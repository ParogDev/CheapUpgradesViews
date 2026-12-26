-- The stat weights of each view, per class and spec, in Cheap Upgrades' units: the view's power stat = 1, a
-- percent stat (hit, crit, haste) = what 1% is worth at level 60 (Cheap Upgrades scales those down below 60).
--
-- What gear gives in WoW Forever, and what reaches these weights (client strings and item data of build
-- 1.60.1; Cheap Upgrades' Engine.ItemStats):
--   "Increases damage and healing done by magical spells and effects by up to 7"      SPELL_POWER 7, HEALING 7
--   "Increases healing done by up to 18 and damage done by up to 6 for all magical
--    spells and effects" (18 is the whole healing bonus, not 12 on top of the 6)      SPELL_POWER 6, HEALING 18
--   "Increases healing done by magical spells and effects by up to 68"                HEALING 68
--   "Increases damage done by Shadow spells and effects by up to 28"                  SHADOW_DAMAGE_DONE 28
-- So a view counts one of the two and gives the other 0: Healing ranks a piece by its whole healing bonus,
-- Damage by its whole damage bonus, and a "damage and healing" piece is never counted twice.
--
-- The rule the tables keep (Logic.problems checks it): Intellect and Spirit stay at or under 0.5, so a piece
-- with no spell power or healing rarely wins a slot. Cheap Upgrades' own healer tables put Intellect at 2 per
-- point of healing and spell power at 0, which fills the list with Intellect and Spirit greens.
--
-- Sources, all level 60 figures (nobody publishes levelling weights):
--   wowsims/forever priest presets (github.com/wowsims/forever, ui/specs/priest/dps/presets.ts and
--   healer/presets.ts), given per rating point there; 14 crit, 10 hit and 10 haste rating are 1%:
--     Shadow (measured in pre-raid gear)  spell damage 1, Shadow 1, Int 0.26, MP5 0.01, no Spirit,
--                                         1% hit 12, 1% crit 13.9, 1% haste -0.9
--     Smite                               spell damage 1, Holy 0.81, Shadow 0.19, Int 0.58, Spirit 0.57,
--                                         MP5 1.46, 1% hit 3.7, 1% crit 4.5, 1% haste 4.3
--     Discipline, single target           healing 1, Int 0.2, Spirit 0.15, MP5 0.4, 1% crit 9.8, 1% haste 1.5
--     Holy, single target                 healing 1, Int 0.35, Spirit 0.3, MP5 0.6, 1% crit 4.2, 1% haste 5
--   timesaver.gg WoW Forever priest stat pages:
--     Shadow Int 0.45, Spirit 0.40, MP5 1, 1% hit 12, 1% crit 10; "Spirit and Spell Power first" while levelling
--     Discipline Int 0.60, Spirit 0.50, MP5 1; Holy Int 0.60, Spirit 0.40, MP5 1.2
-- Choices made here, not measured:
--   Intellect, Spirit and MP5 sit between the two sources, with Intellect and Spirit under the 0.5 ceiling.
--   A Discipline or Holy priest's damage counts Holy and Shadow gear at half each: one levelling guide plays
--   Smite, Shadow Word: Pain and the wand, another Mind Blast, Shadow Word: Pain and the wand.
--   Shadow's Healing view has no source and copies Discipline's.
local _, ns = ...

local Data = {}
ns.Data = Data

-- Raise this when a table below changes: profiles already made in Cheap Upgrades are then rewritten.
Data.VERSION = 1

local SMITE = {
	SPELL_POWER = 1,
	HEALING = 0,
	HOLY_DAMAGE_DONE = 0.5,
	SHADOW_DAMAGE_DONE = 0.5,
	INTELLECT = 0.4,
	SPIRIT = 0.4,
	MP5 = 1.4,
	HIT = 3.7,
	CRIT = 4.5,
	HASTE = 4.3,
	RANGED_DPS = 1,
	STAMINA = 0.2,
	ARMOR = 0.01,
}

local DISC_HEALING = {
	HEALING = 1,
	SPELL_POWER = 0,
	INTELLECT = 0.35,
	SPIRIT = 0.3,
	MP5 = 0.7,
	CRIT = 9.8,
	HASTE = 1.5,
	RANGED_DPS = 0.3,
	STAMINA = 0.15,
	ARMOR = 0.002,
}

Data.classes = {
	PRIEST = {
		DISC = { damage = SMITE, healing = DISC_HEALING },
		HOLY = {
			damage = SMITE,
			healing = {
				HEALING = 1,
				SPELL_POWER = 0,
				INTELLECT = 0.4,
				SPIRIT = 0.35,
				MP5 = 0.9,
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
				HIT = 12,
				CRIT = 11,
				HASTE = 0,
				RANGED_DPS = 1,
				STAMINA = 0.2,
				ARMOR = 0.01,
			},
			healing = DISC_HEALING,
		},
	},
}
