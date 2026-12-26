-- Pure rules, no client calls: which views exist, what their Cheap Upgrades profiles are called, which profiles
-- need making or refreshing, and the checks the weight tables must pass. Tested under busted.
local _, ns = ...

local Logic = {}
ns.Logic = Logic

-- A view is a role: what the list should make you better at. The spec buttons in Cheap Upgrades keep deciding
-- whose talents count; the view decides whether spell power or healing is the stat that matters.
Logic.VIEWS = { "damage", "healing" }
Logic.LABEL = { damage = "Damage", healing = "Healing" }
-- The stat a view lives on, and the one it counts for nothing.
Logic.POWER = { damage = "SPELL_POWER", healing = "HEALING" }
Logic.OTHER = { damage = "HEALING", healing = "SPELL_POWER" }
-- The name of a view's profile in Cheap Upgrades (Settings > Stat weights, and the "Weights:" line of its window).
Logic.PROFILE = { damage = "View: Damage", healing = "View: Healing" }

function Logic.viewOfProfile(name)
	for _, view in ipairs(Logic.VIEWS) do
		if Logic.PROFILE[view] == name then
			return view
		end
	end
	return nil
end

function Logic.copy(weights)
	local out = {}
	for stat, value in pairs(weights) do
		out[stat] = value
	end
	return out
end

-- What to do for every spec and view of a class.
--   specs:   Data.classes[class], { SPEC = { damage = {...}, healing = {...} } }
--   has:     function(specKey, profileName) -> true when Cheap Upgrades holds that profile
--   applied: { SPEC = { damage = <data version written>, ... } } from our SavedVariables
-- A profile that is missing is created. One that exists is rewritten only when our data version moved on, so
-- weights changed by hand in Cheap Upgrades stay until the next data version.
function Logic.plan(specs, has, applied, version)
	local out = {}
	local keys = {}
	for specKey in pairs(specs or {}) do
		keys[#keys + 1] = specKey
	end
	table.sort(keys)
	for _, specKey in ipairs(keys) do
		for _, view in ipairs(Logic.VIEWS) do
			local weights = specs[specKey][view]
			if weights then
				local name = Logic.PROFILE[view]
				local action
				if not has(specKey, name) then
					action = "create"
				elseif (applied and applied[specKey] and applied[specKey][view]) ~= version then
					action = "update"
				else
					action = "keep"
				end
				out[#out + 1] = { spec = specKey, view = view, name = name, weights = weights, action = action }
			end
		end
	end
	return out
end

-- A plain weighted sum, the way Cheap Upgrades counts a level 60 item with no caps in play. Enough to test what
-- the tables promise; the real score is Cheap Upgrades' own.
function Logic.score(weights, stats)
	local total = 0
	for stat, amount in pairs(stats) do
		total = total + amount * (weights[stat] or 0)
	end
	return total
end

-- Largest weight a point of Intellect or Spirit may have next to the view's power stat (= 1). With it, 10 points
-- of a mana stat on a piece with no spell power or healing never beat 1 point plus 6 power on another.
Logic.MANA_STAT_CEILING = 0.5

-- The rules every table must keep. Returns a list of sentences, empty when all hold.
function Logic.problems(classes)
	local out = {}
	for class, specs in pairs(classes or {}) do
		for specKey, views in pairs(specs) do
			for _, view in ipairs(Logic.VIEWS) do
				local where = ("%s.%s %s"):format(class, specKey, view)
				local w = views[view]
				if type(w) ~= "table" then
					out[#out + 1] = where .. ": no weights"
				else
					if w[Logic.POWER[view]] ~= 1 then
						out[#out + 1] = where .. ": " .. Logic.POWER[view] .. " must be 1"
					end
					if w[Logic.OTHER[view]] ~= 0 then
						out[#out + 1] = where .. ": " .. Logic.OTHER[view] .. " must be 0"
					end
					for _, stat in ipairs({ "INTELLECT", "SPIRIT" }) do
						local v = w[stat]
						if type(v) ~= "number" or v <= 0 or v > Logic.MANA_STAT_CEILING then
							out[#out + 1] = ("%s: %s must be above 0 and at most %g"):format(
								where,
								stat,
								Logic.MANA_STAT_CEILING
							)
						end
					end
					for stat, v in pairs(w) do
						if type(v) ~= "number" or v ~= v or v < 0 or v > 1000 then
							out[#out + 1] = where .. ": " .. tostring(stat) .. " is not a usable number"
						end
					end
				end
			end
		end
	end
	table.sort(out)
	return out
end
