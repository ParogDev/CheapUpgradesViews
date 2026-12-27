# Cheap Upgrades Views

Two buttons for [Cheap Upgrades](https://www.curseforge.com/wow/addons/cheap-upgrades) on WoW: Forever, Damage and Healing. Priest only for now.

Cheap Upgrades' Discipline and Holy tables value a point of Intellect at twice a point of healing and give spell power no value. While you level, that fills the list with Intellect and Spirit greens. This addon adds two sets of weights per priest spec and lets you switch between them in the Cheap Upgrades window.

Caster gear in Forever carries one of these lines, and each view reads them differently:

| Line on the item | Suffixes that roll it | Damage view counts | Healing view counts |
|---|---|---|---|
| "Increases damage and healing ... by up to 7" | of Magic, the Sorcerer, the Elder, the Channeler | 7 | 7 |
| "Increases healing done by up to 18 and damage done by up to 6" | of Healing, the Physician, the Hierophant, the Prophet | 6 | 18 |
| "Increases healing done ... by up to 68" | | 0 | 68 |
| "Increases damage done by Shadow spells ... by up to 28" | of Shadow Wrath | 28 for Shadow, 14 for Discipline and Holy | 0 |
| "Increases damage done by Holy spells ... by up to 28" | of Holy Wrath | 0 for Shadow, 14 for Discipline and Holy | 0 |

The healing-first line gives both. Its healing number is usually about three times its damage number, so those pieces lead the Healing view and trail in Damage.

In both views Intellect and Spirit weigh at most half a point of power. A piece with no damage or healing bonus, such as "of the Owl", "of the Eagle" or "of the Whale", rarely wins a slot.

This is an unofficial add-on to someone else's addon. It doesn't change Cheap Upgrades' files. It saves its weights as ordinary Cheap Upgrades profiles and picks one for you.

## Use

Open Cheap Upgrades. Two buttons sit right of the "Weights:" line, Damage and Healing. Click one and the list, the tooltips and the bag badges follow it for all three specs. Click the lit button again to go back to Cheap Upgrades' own weights. Going back leaves a profile of your own alone if a spec has one chosen.

The spec buttons still do their job. They decide whose talents and hit cap count. The view decides the role.

Chat commands do the same: `/cuv damage`, `/cuv healing`, `/cuv off`, and `/cuv` for the state.

## The weights

They show up in Settings > Cheap Upgrades > Stat weights as "View: Damage" and "View: Healing", and you can edit them there. Your edits stay until a new version of this addon ships changed tables.

The numbers come from the wowsims/forever priest presets and the timesaver.gg priest stat pages. Both publish level 60 figures, and only the Shadow preset says it was measured. Nobody publishes levelling weights, so where the sources disagree I picked a value between them and kept Intellect and Spirit low on purpose. `Data.lua` lists each source figure and each choice.

Known limits:

- Cheap Upgrades' default pick is "most upgrade per gold". A cheap piece with no spell power can still be the pick when it is a small upgrade over what you wear. Rich mode shows the biggest upgrade instead.
- The buttons depend on how Cheap Upgrades builds its window (tested with 0.18.21). If an update moves things, the buttons go missing and `/cuv` keeps working.

## Install

Copy the folder to `Interface\AddOns\CheapUpgradesViews` in your `_forever_` game folder and restart the game. Needs Cheap Upgrades.

## Licence

MIT. Cheap Upgrades belongs to its own authors and is not part of this repository.
