-- Minimal WoW client globals so the addon loads under busted, plus a stand-in for Cheap Upgrades' profiles.
-- Dumb tables, not a client; the real check is the in-game reload.
local M = {}

local function newFrame(_, _, parent)
	local f = { _events = {}, _children = {}, _parent = parent, _shown = true }
	function f:RegisterEvent(e)
		self._events[e] = true
	end
	function f:SetScript(k, fn)
		self["_" .. k] = fn
	end
	function f:GetChildren()
		return unpack(self._children)
	end
	function f:GetParent()
		return self._parent
	end
	function f:SetShown(on)
		self._shown = on and true or false
	end
	function f:LockHighlight()
		self._locked = true
	end
	function f:UnlockHighlight()
		self._locked = false
	end
	function f:SetText(t)
		self._text = t
	end
	function f:SetPoint(...)
		self._point = { ... }
	end
	function f.SetSize() end
	function f.SetNormalFontObject() end
	function f.SetHighlightFontObject() end
	if parent then
		parent._children[#parent._children + 1] = f
	end
	M.frames[#M.frames + 1] = f
	return f
end

-- A stand-in for Cheap Upgrades: profiles per class, the profile in use per spec, and a window whose panel
-- holds the marked "Weights:" line.
local function newCheapUpgrades(class, specKey)
	local cu = { db = { profiles = {} }, chardb = {}, evaluations = 0, altMode = false }
	local function list(c)
		cu.db.profiles[c] = cu.db.profiles[c] or {}
		return cu.db.profiles[c]
	end
	cu.Profiles = {
		Get = function(_, c, spec, name)
			for _, p in ipairs(list(c or class)) do
				if p.spec == spec and p.name == name then
					return p
				end
			end
		end,
		Create = function(self, spec, name, weights, c)
			assert(not self:Get(c, spec, name), "the real one would rename a duplicate")
			local p = { name = name, spec = spec, weights = weights, schoolBase = weights.SPELL_POWER }
			table.insert(list(c or class), p)
			return p
		end,
		SetActive = function(_, spec, name)
			cu.chardb.profile = cu.chardb.profile or {}
			cu.chardb.profile[spec] = name
		end,
	}
	function cu:GetClass()
		return class
	end
	function cu:GetSpec()
		return { key = M.specKey or specKey }
	end
	function cu:Evaluate()
		self.evaluations = self.evaluations + 1
	end
	function cu:RefreshUI() end
	return cu
end

function M.install(class, specKey)
	M.frames = {}
	M.timers = {}
	M.chat = {}
	M.specKey = nil
	_G.CreateFrame = newFrame
	_G.DEFAULT_CHAT_FRAME = {
		AddMessage = function(_, line)
			M.chat[#M.chat + 1] = line
		end,
	}
	_G.SlashCmdList = {}
	_G.WOW_PROJECT_ID = 18
	_G.GetBuildInfo = function()
		return "1.60.1", "70938", "Dec 1 2026", 16001
	end
	_G.C_AddOns = {
		GetAddOnMetadata = function(name)
			if name == "CheapUpgradesViews" then
				return "@project-version@"
			end
			return "0.18.21"
		end,
	}
	_G.date = function(fmt)
		return os.date(fmt)
	end
	_G.C_Timer = {
		After = function(_, fn)
			M.timers[#M.timers + 1] = fn
		end,
	}
	_G.GameTooltip =
		{ SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
	_G.hooksecurefunc = function(t, name, post)
		local orig = t[name]
		t[name] = function(...)
			orig(...)
			post(...)
		end
	end
	_G.CheapUpgrades = class and newCheapUpgrades(class, specKey) or nil
	_G.CheapUpgradesFrame = nil
	_G.CheapUpgradesAHFrame = nil
	_G.CheapUpgradesViews = nil
	_G.CheapUpgradesViewsDB = nil
	return M
end

-- Cheap Upgrades' window as it is built on first use: frame > panel > the marked line.
function M.openWindow()
	local window = newFrame()
	local panel = newFrame(nil, nil, window)
	local line = newFrame(nil, nil, panel)
	line.isWeightsLine = true
	_G.CheapUpgradesFrame = window
	M.line = line
	_G.CheapUpgrades:RefreshUI()
	return line
end

-- Loads the addon in TOC order with (ADDON_NAME, namespace) as varargs, then fires ADDON_LOADED and
-- PLAYER_LOGIN the way the client does.
function M.loadAddon(dir, saved)
	local ns = {}
	for _, f in ipairs({ "Data.lua", "Logic.lua", "Core.lua" }) do
		local chunk, err = loadfile(dir .. "/" .. f)
		assert(chunk, err)
		chunk("CheapUpgradesViews", ns)
	end
	_G.CheapUpgradesViewsDB = saved
	M.fire("ADDON_LOADED", "CheapUpgradesViews")
	M.fire("PLAYER_LOGIN")
	M.ns = ns
	return ns
end

function M.fire(event, ...)
	for _, f in ipairs(M.frames) do
		if f._OnEvent and (f._events[event] or event == "ADDON_LOADED") then
			f._OnEvent(f, event, ...)
		end
	end
end

-- Runs queued timers until none are left or `limit` ran.
function M.pump(limit)
	local n = 0
	while #M.timers > 0 and n < (limit or 100) do
		local fn = table.remove(M.timers, 1)
		fn()
		n = n + 1
	end
	return n
end

return M
