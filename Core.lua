-- Addon entry: SavedVariables, the selftest contract, the link to Cheap Upgrades, the two view buttons and /cuv.
-- Cheap Upgrades is someone else's addon: this file only uses its profiles (CheapUpgrades.Profiles: Get, Create,
-- SetActive), asks it to work its lists out again (CheapUpgrades:Evaluate) and puts two buttons next to the
-- "Weights:" line of its window. It never changes Cheap Upgrades' own code or tables.
local ADDON, ns = ...

CheapUpgradesViews = ns

local Logic = ns.Logic
local Data = ns.Data

ns.VERSION = "0.1.1"
local LOGIN_DELAY = 2 -- seconds after login, so Cheap Upgrades has finished its own start

local function print(line)
	DEFAULT_CHAT_FRAME:AddMessage("|cff33bbffCU Views|r " .. line)
end

local selftest = {}
ns.selftest = selftest

local function version()
	local ok, v = pcall(C_AddOns.GetAddOnMetadata, ADDON, "Version")
	if not ok or type(v) ~= "string" or v:find("@", 1, true) then
		return ns.VERSION
	end
	return v
end

function ns.initDB(saved)
	local db = type(saved) == "table" and saved or {}
	db.applied = type(db.applied) == "table" and db.applied or {}
	db.selftest = db.selftest or {}
	ns.db = db
	CheapUpgradesViewsDB = db
	return db
end

local function guard(where, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		selftest.lastError = { where = where, error = tostring(err), at = date("%Y-%m-%d %H:%M:%S") }
		ns.status = where .. " failed: " .. tostring(err)
	end
	return ok
end

-- ---------------------------------------------------------------------------------------------------------
-- The link to Cheap Upgrades. Returns nil when it holds, or the sentence that names where it broke.
-- ---------------------------------------------------------------------------------------------------------
function ns.brokenLink()
	local cu = _G.CheapUpgrades
	if type(cu) ~= "table" then
		return "CheapUpgrades global absent: Cheap Upgrades is not loaded"
	end
	if type(cu.db) ~= "table" or type(cu.chardb) ~= "table" then
		return "CheapUpgrades.db or .chardb absent: Cheap Upgrades has not finished loading"
	end
	local p = cu.Profiles
	if type(p) ~= "table" then
		return "CheapUpgrades.Profiles absent: Cheap Upgrades changed how it keeps stat weights"
	end
	for _, fn in ipairs({ "Get", "Create", "SetActive" }) do
		if type(p[fn]) ~= "function" then
			return "CheapUpgrades.Profiles." .. fn .. " absent: Cheap Upgrades changed how it keeps stat weights"
		end
	end
	for _, fn in ipairs({ "GetClass", "GetSpec", "Evaluate" }) do
		if type(cu[fn]) ~= "function" then
			return "CheapUpgrades." .. fn .. " absent: Cheap Upgrades changed its functions"
		end
	end
	return nil
end

-- The views of the class you play, or nil with the reason (a class without tables is "not now", not broken).
function ns.specs()
	local broken = ns.brokenLink()
	if broken then
		return nil, nil, broken
	end
	local class = _G.CheapUpgrades:GetClass()
	local specs = class and Data.classes[class]
	if not specs then
		return nil, class, "no Damage / Healing views for " .. tostring(class) .. " yet (priest only)"
	end
	return specs, class, nil
end

-- ---------------------------------------------------------------------------------------------------------
-- Profiles: make the views' profiles in Cheap Upgrades, refresh them when our tables changed.
-- ---------------------------------------------------------------------------------------------------------
function ns.sync()
	local specs, class, why = ns.specs()
	ns.class = class
	if not specs then
		ns.status = why
		return false
	end
	local cu = _G.CheapUpgrades
	local profiles = cu.Profiles
	ns.db.applied[class] = type(ns.db.applied[class]) == "table" and ns.db.applied[class] or {}
	local applied = ns.db.applied[class]
	local plan = Logic.plan(specs, function(specKey, name)
		return profiles:Get(class, specKey, name) ~= nil
	end, applied, Data.VERSION)
	local counts = { create = 0, update = 0, keep = 0 }
	for _, step in ipairs(plan) do
		if step.action == "create" then
			local made = profiles:Create(step.spec, step.name, Logic.copy(step.weights), class)
			if type(made) ~= "table" or made.name ~= step.name then
				error(
					("Cheap Upgrades saved the profile for %s %s as '%s', not '%s'"):format(
						step.spec,
						step.view,
						tostring(type(made) == "table" and made.name),
						step.name
					)
				)
			end
		elseif step.action == "update" then
			local p = profiles:Get(class, step.spec, step.name)
			p.weights = Logic.copy(step.weights)
			-- the spell power its school weights go with (Cheap Upgrades' Profiles.SchoolFactor)
			p.schoolBase = step.weights.SPELL_POWER
		end
		applied[step.spec] = applied[step.spec] or {}
		applied[step.spec][step.view] = Data.VERSION
		counts[step.action] = counts[step.action] + 1
	end
	ns.synced = { at = date("%Y-%m-%d %H:%M:%S"), class = class, dataVersion = Data.VERSION, counts = counts }
	ns.status = nil
	-- a rewritten profile may be the one in use: the lists are worked out again
	if counts.update > 0 then
		cu:Evaluate()
	end
	return true
end

-- ---------------------------------------------------------------------------------------------------------
-- The view in use
-- ---------------------------------------------------------------------------------------------------------
-- The view of the spec Cheap Upgrades' window shows: "damage", "healing", or nil (its own weights, or a profile
-- of yours).
function ns.currentView()
	if ns.brokenLink() then
		return nil
	end
	local cu = _G.CheapUpgrades
	local spec = cu:GetSpec()
	local chosen = spec and type(cu.chardb.profile) == "table" and cu.chardb.profile[spec.key]
	return chosen and Logic.viewOfProfile(chosen) or nil
end

-- view: "damage", "healing", or nil for Cheap Upgrades' own weights. Every spec of the class follows, so the
-- window, tooltips and bag badges all show the same role whichever spec button is pressed. Going back (nil)
-- only lets go of the specs that are on a view: a profile of your own on another spec stays chosen.
function ns.setView(view)
	local specs, _, why = ns.specs()
	if not specs then
		ns.status = why
		print(why)
		return false
	end
	if view ~= nil and not Logic.PROFILE[view] then
		print("unknown view '" .. tostring(view) .. "': damage, healing or off")
		return false
	end
	if not ns.synced then
		ns.sync()
	end
	local cu = _G.CheapUpgrades
	local chosen = type(cu.chardb.profile) == "table" and cu.chardb.profile or {}
	for specKey in pairs(specs) do
		if view ~= nil then
			cu.Profiles:SetActive(specKey, Logic.PROFILE[view])
		elseif Logic.viewOfProfile(chosen[specKey]) then
			cu.Profiles:SetActive(specKey, nil)
		end
	end
	cu:Evaluate()
	ns.updateButtons()
	return true
end

-- setView for a click or /cuv: an error inside it is named in chat, not only kept in the selftest.
local function switch(view)
	if guard("setView", ns.setView, view) then
		return true
	end
	print("could not switch the view: " .. selftest.lastError.error)
	return false
end

-- ---------------------------------------------------------------------------------------------------------
-- The two buttons, right of the "Weights:" line in Cheap Upgrades' window
-- ---------------------------------------------------------------------------------------------------------
local TIPS = {
	damage = 'Ranks gear by its damage bonus: the full number on "damage and healing" gear, the smaller second '
		.. 'number on "healing and damage" gear, and school damage your spec uses. '
		.. "Intellect and Spirit count little, so a piece with no damage bonus rarely wins.",
	healing = 'Ranks gear by its healing bonus: the full number on "damage and healing" gear, and the larger '
		.. 'first number on "healing and damage" gear. '
		.. "Intellect and Spirit count little, so a piece with no healing bonus rarely wins.",
}

-- selftest.buttons while the window has never been opened: "not now", where "absent: ..." means a broken link
local WAITING = "waiting for Cheap Upgrades' window to open"

local function findWeightsLine(root, depth)
	if type(root) ~= "table" or type(root.GetChildren) ~= "function" or depth < 0 then
		return nil
	end
	for _, child in ipairs({ root:GetChildren() }) do
		if child.isWeightsLine then
			return child
		end
		local hit = findWeightsLine(child, depth - 1)
		if hit then
			return hit
		end
	end
	return nil
end

local function makeButton(parent, view)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(64, 18)
	b:SetNormalFontObject("GameFontNormalSmall")
	b:SetHighlightFontObject("GameFontHighlightSmall")
	b:SetText(Logic.LABEL[view])
	b.view = view
	b:SetScript("OnClick", function()
		-- pressing the view in use goes back to Cheap Upgrades' own weights
		switch(ns.currentView() ~= view and view or nil)
	end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(Logic.LABEL[view] .. " view")
		GameTooltip:AddLine(TIPS[view], 1, 1, 1, true)
		GameTooltip:AddLine("Click again for Cheap Upgrades' own weights.", 0.7, 0.7, 0.7, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	return b
end

function ns.attachButtons()
	if ns.buttons then
		return true
	end
	-- Cheap Upgrades builds its window on first use, and redraws (our hook) before that: nothing to look in yet
	if not _G.CheapUpgradesFrame and not _G.CheapUpgradesAHFrame then
		ns.buttonNote = WAITING
		return false
	end
	local line = findWeightsLine(_G.CheapUpgradesFrame, 3) or findWeightsLine(_G.CheapUpgradesAHFrame, 3)
	if not line then
		ns.buttonNote = 'absent: the "Weights:" line was not found in Cheap Upgrades\' window (/cuv still works)'
		return false
	end
	local parent = line:GetParent()
	local prev = line
	ns.buttons = {}
	for _, view in ipairs(Logic.VIEWS) do
		local b = makeButton(parent, view)
		b:SetPoint("LEFT", prev, "RIGHT", prev == line and 10 or 2, 0)
		ns.buttons[#ns.buttons + 1] = b
		prev = b
	end
	ns.buttonNote = 'right of the "Weights:" line'
	return true
end

function ns.updateButtons()
	if not ns.buttons then
		return
	end
	local specs = ns.specs()
	local cu = _G.CheapUpgrades
	-- the other-characters tab shows an alt's weights: the views are for the character you play
	local show = specs ~= nil and not (type(cu) == "table" and cu.altMode)
	local current = show and ns.currentView() or nil
	for _, b in ipairs(ns.buttons) do
		b:SetShown(show)
		if b.view == current then
			b:LockHighlight()
		else
			b:UnlockHighlight()
		end
	end
end

-- Runs after every redraw of Cheap Upgrades' window.
function ns.onRefresh()
	if guard("attachButtons", ns.attachButtons) then
		guard("updateButtons", ns.updateButtons)
	end
end

function ns.hookWindow()
	local cu = _G.CheapUpgrades
	if type(cu) ~= "table" or type(cu.RefreshUI) ~= "function" then
		ns.buttonNote = "absent: CheapUpgrades.RefreshUI not found, no buttons (/cuv still works)"
		return false
	end
	hooksecurefunc(cu, "RefreshUI", ns.onRefresh)
	ns.buttonNote = WAITING
	return true
end

-- ---------------------------------------------------------------------------------------------------------
-- selftest
-- ---------------------------------------------------------------------------------------------------------
function selftest.snapshot(phase)
	local okB, buildVersion, buildNumber, _, interface = pcall(GetBuildInfo)
	local okV, cuVersion = pcall(C_AddOns.GetAddOnMetadata, "CheapUpgrades", "Version")
	ns.db.selftest = {
		phase = phase,
		version = version(),
		build = okB and (tostring(buildVersion) .. "." .. tostring(buildNumber)) or "GetBuildInfo failed",
		interface = okB and interface or nil,
		project = WOW_PROJECT_ID,
		loadedAt = selftest.loadedAt,
		savedAt = date("%Y-%m-%d %H:%M:%S"),
		-- the broken link or the reason there is nothing to do, nil when the profiles are in place
		status = ns.status,
		cheapUpgradesVersion = okV and cuVersion or nil,
		class = ns.class,
		view = ns.currentView() or "off",
		dataVersion = Data.VERSION,
		dataProblems = Logic.problems(Data.classes),
		synced = ns.synced,
		buttons = ns.buttonNote,
		lastError = selftest.lastError,
	}
	return ns.db.selftest
end

-- ---------------------------------------------------------------------------------------------------------
-- /cuv
-- ---------------------------------------------------------------------------------------------------------
function ns.statusLines()
	local view = ns.currentView()
	local out = {
		("Cheap Upgrades Views %s: %s"):format(
			version(),
			view and (Logic.LABEL[view] .. " view") or "off (Cheap Upgrades' own weights or your profile)"
		),
	}
	if ns.status then
		out[#out + 1] = "  " .. ns.status
	end
	out[#out + 1] = "  /cuv damage | healing | off"
	return out
end

SLASH_CHEAPUPGRADESVIEWS1 = "/cuv"
SlashCmdList.CHEAPUPGRADESVIEWS = function(msg)
	local cmd = (type(msg) == "string" and msg or ""):match("^%s*(%S*)"):lower()
	if cmd == "damage" or cmd == "healing" then
		if switch(cmd) and ns.currentView() == cmd then
			print(Logic.LABEL[cmd] .. " view.")
		end
	elseif cmd == "off" then
		if switch(nil) then
			print("off: Cheap Upgrades' own weights.")
		end
	else
		for _, line in ipairs(ns.statusLines()) do
			print(line)
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------
-- Wiring
-- ---------------------------------------------------------------------------------------------------------
local frame = CreateFrame("Frame")
ns.frame = frame
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", function(_, event, ...)
	if event == "ADDON_LOADED" then
		if ... == ADDON then
			ns.initDB(CheapUpgradesViewsDB)
		end
	elseif event == "PLAYER_LOGIN" then
		selftest.loadedAt = date("%Y-%m-%d %H:%M:%S")
		guard("hookWindow", ns.hookWindow)
		C_Timer.After(LOGIN_DELAY, function()
			guard("sync", ns.sync)
			guard("snapshot", selftest.snapshot, "login")
		end)
		guard("snapshot", selftest.snapshot, "login")
	elseif event == "PLAYER_LOGOUT" then
		guard("snapshot", selftest.snapshot, "logout")
	end
end)
