# Cheap Upgrades Views

Two buttons for [Cheap Upgrades](https://www.curseforge.com/wow/addons/cheap-upgrades) on WoW: Forever, Damage and Healing. Priest only for now.

Cheap Upgrades' Discipline and Holy tables value a point of Intellect at twice a point of healing and give spell power no value. While you level, that fills the list with Intellect and Spirit greens. This addon adds two sets of weights per priest spec and lets you switch between them in the Cheap Upgrades window.

- Damage counts spell power. Healing-only bonuses count nothing.
- Healing counts healing power, including the healing on "healing and damage" pieces. Those carry about three times more healing than damage, so they win here and lose in Damage.
- In both, Intellect and Spirit weigh at most half a point of power. A piece with no spell power or healing rarely wins a slot.

This is an unofficial add-on to someone else's addon. It doesn't change Cheap Upgrades' files. It saves its weights as ordinary Cheap Upgrades profiles and picks one for you.

## Use

Open Cheap Upgrades. Two buttons sit right of the "Weights:" line, Damage and Healing. Click one and the list, the tooltips and the bag badges follow it for all three specs. Click the lit button again to go back to Cheap Upgrades' own weights.

The spec buttons still do their job. They decide whose talents and hit cap count. The view decides the role.

Chat commands do the same: `/cuv damage`, `/cuv healing`, `/cuv off`, and `/cuv` for the state.

## The weights

They show up in Settings > Cheap Upgrades > Stat weights as "View: Damage" and "View: Healing", and you can edit them there. Your edits stay until a new version of this addon ships changed tables.

The numbers come from the wowsims/forever priest presets, the timesaver.gg priest stat pages and Cheap Upgrades' own Shadow simulation. All three publish level 60 figures. Nobody publishes levelling weights, so where the sources disagree I picked a value between them and kept Intellect and Spirit low on purpose. `Data.lua` lists each source figure and each choice.

Known limits:

- Cheap Upgrades' default pick is "most upgrade per gold". A cheap piece with no spell power can still be the pick when it is a small upgrade over what you wear. Rich mode shows the biggest upgrade instead.
- The buttons depend on how Cheap Upgrades builds its window (tested with 0.18.21). If an update moves things, the buttons go missing and `/cuv` keeps working.

## Install

Copy the folder to `Interface\AddOns\CheapUpgradesViews` in your `_forever_` game folder and restart the game. Needs Cheap Upgrades.

## Licence

MIT. Cheap Upgrades belongs to its own authors and is not part of this repository.
