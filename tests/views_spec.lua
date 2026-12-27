local mock = require("tests.wow_mock")

local function loadPure()
	local ns = {}
	assert(loadfile("Data.lua"))("CheapUpgradesViews", ns)
	assert(loadfile("Logic.lua"))("CheapUpgradesViews", ns)
	return ns.Logic, ns.Data
end

describe("the weight tables", function()
	local Logic, Data
	before_each(function()
		Logic, Data = loadPure()
	end)

	it("keep the rules: power 1, the other role 0, mana stats small", function()
		assert.same({}, Logic.problems(Data.classes))
	end)

	it("cover Discipline, Holy and Shadow with both views", function()
		for _, spec in ipairs({ "DISC", "HOLY", "SHADOW" }) do
			for _, view in ipairs(Logic.VIEWS) do
				assert.is_table(Data.classes.PRIEST[spec][view], spec .. " " .. view)
			end
		end
	end)

	it("rank a piece with power above a bigger Intellect piece without any", function()
		for spec, views in pairs(Data.classes.PRIEST) do
			local bare = { INTELLECT = 10, SPIRIT = 0 }
			-- "damage and healing" gear counts as both stats, the way Cheap Upgrades reads it
			local powered = { INTELLECT = 1, SPELL_POWER = 6, HEALING = 6 }
			for _, view in ipairs(Logic.VIEWS) do
				assert.is_true(Logic.score(views[view], powered) > Logic.score(views[view], bare), spec .. " " .. view)
			end
		end
	end)

	it("tell a healing piece from a damage piece", function()
		for spec, views in pairs(Data.classes.PRIEST) do
			-- "healing 22 and damage 8" against "damage and healing 12" at about the same item level
			local healer = { HEALING = 22, SPELL_POWER = 8 }
			local caster = { HEALING = 12, SPELL_POWER = 12 }
			assert.is_true(Logic.score(views.healing, healer) > Logic.score(views.healing, caster), spec)
			assert.is_true(Logic.score(views.damage, caster) > Logic.score(views.damage, healer), spec)
		end
	end)

	it("count each kind of line once, by the view's own bonus", function()
		local function power(weights, stats)
			local only = {}
			for _, stat in ipairs({ "SPELL_POWER", "HEALING", "SHADOW_DAMAGE_DONE", "HOLY_DAMAGE_DONE" }) do
				only[stat] = weights[stat]
			end
			return Logic.score(only, stats)
		end
		-- the stats Cheap Upgrades reads from each line (its Engine.ItemStats)
		local both = { SPELL_POWER = 7, HEALING = 7 } -- "damage and healing by up to 7"
		local healFirst = { SPELL_POWER = 6, HEALING = 18 } -- "healing by up to 18 and damage by up to 6"
		local scepter = { HEALING = 68, SHADOW_DAMAGE_DONE = 28 } -- a healing line and a Shadow damage line
		for spec, views in pairs(Data.classes.PRIEST) do
			assert.same(7, power(views.damage, both), spec)
			assert.same(7, power(views.healing, both), spec)
			assert.same(6, power(views.damage, healFirst), spec)
			assert.same(18, power(views.healing, healFirst), spec)
			assert.same(68, power(views.healing, scepter), spec)
		end
		assert.same(28, power(Data.classes.PRIEST.SHADOW.damage, scepter))
		assert.same(14, power(Data.classes.PRIEST.DISC.damage, scepter))
	end)

	it("reports a table that breaks a rule", function()
		local bad = { PRIEST = { DISC = { damage = { SPELL_POWER = 1, HEALING = 0, INTELLECT = 2, SPIRIT = 0.3 } } } }
		local problems = Logic.problems(bad)
		assert.is_true(#problems >= 2) -- Intellect too high, and no healing table
		assert.truthy(table.concat(problems, "\n"):find("INTELLECT must be above 0 and at most 0.5", 1, true))
		assert.truthy(table.concat(problems, "\n"):find("PRIEST.DISC healing: no weights", 1, true))
	end)
end)

describe("Logic.plan", function()
	local Logic
	local specs = { DISC = { damage = { SPELL_POWER = 1 }, healing = { HEALING = 1 } } }
	before_each(function()
		Logic = loadPure()
	end)

	it("creates what is missing, refreshes on a new data version, else keeps", function()
		local have = { ["DISC/View: Healing"] = true }
		local plan = Logic.plan(specs, function(spec, name)
			return have[spec .. "/" .. name] == true
		end, { DISC = { healing = 1 } }, 1)
		assert.same("create", plan[1].action)
		assert.same("damage", plan[1].view)
		assert.same("keep", plan[2].action)
		plan = Logic.plan(specs, function()
			return true
		end, { DISC = { healing = 1 } }, 2)
		assert.same("update", plan[1].action) -- never recorded: the name is ours, it is brought up to date
		assert.same("update", plan[2].action)
	end)

	it("maps profile names back to views", function()
		assert.same("damage", Logic.viewOfProfile("View: Damage"))
		assert.same("healing", Logic.viewOfProfile("View: Healing"))
		assert.is_nil(Logic.viewOfProfile("My Shadow"))
	end)
end)

describe("with Cheap Upgrades", function()
	local ns, cu
	local function load(class, saved)
		mock.install(class, "DISC")
		ns = mock.loadAddon(".", saved)
		mock.pump()
		cu = _G.CheapUpgrades
	end

	it("makes two profiles per priest spec at login and leaves the weights in use alone", function()
		load("PRIEST")
		assert.same(6, #cu.db.profiles.PRIEST)
		assert.is_nil(cu.chardb.profile)
		assert.same(0, cu.evaluations)
		assert.is_nil(ns.status)
		assert.same({ create = 6, update = 0, keep = 0 }, ns.synced.counts)
		assert.same("off", ns.db.selftest.view)
		assert.same(ns.Data.VERSION, ns.db.applied.PRIEST.SHADOW.damage)
	end)

	it("switches every spec to the view, and back off", function()
		load("PRIEST")
		SlashCmdList.CHEAPUPGRADESVIEWS("healing")
		assert.same({ DISC = "View: Healing", HOLY = "View: Healing", SHADOW = "View: Healing" }, cu.chardb.profile)
		assert.same(1, cu.evaluations)
		assert.same("healing", ns.currentView())
		SlashCmdList.CHEAPUPGRADESVIEWS("damage")
		assert.same("damage", ns.currentView())
		SlashCmdList.CHEAPUPGRADESVIEWS("off")
		assert.same({}, cu.chardb.profile)
		assert.is_nil(ns.currentView())
	end)

	it("going off leaves a profile of your own on another spec chosen", function()
		load("PRIEST")
		SlashCmdList.CHEAPUPGRADESVIEWS("healing")
		cu.Profiles:SetActive("SHADOW", "My Shadow")
		SlashCmdList.CHEAPUPGRADESVIEWS("off")
		assert.same({ SHADOW = "My Shadow" }, cu.chardb.profile)
		-- the lit button pressed again goes the same way
		cu.Profiles:SetActive("DISC", "View: Damage")
		mock.openWindow()
		ns.buttons[1]._OnClick()
		assert.same({ SHADOW = "My Shadow" }, cu.chardb.profile)
	end)

	it("names in chat what broke when a switch fails", function()
		load("PRIEST")
		cu.Evaluate = function()
			error("Evaluate fell over")
		end
		mock.chat = {}
		SlashCmdList.CHEAPUPGRADESVIEWS("healing")
		assert.same(1, #mock.chat)
		assert.truthy(mock.chat[1]:find("could not switch the view", 1, true))
		assert.truthy(mock.chat[1]:find("Evaluate fell over", 1, true))
		assert.same("setView", ns.selftest.lastError.where)
	end)

	it("keeps weights edited by hand until the data version moves on", function()
		load("PRIEST")
		local p = cu.Profiles:Get("PRIEST", "DISC", "View: Damage")
		p.weights.INTELLECT = 0.9
		local saved = ns.db
		local profiles = cu.db.profiles
		load("PRIEST", saved)
		cu.db.profiles = profiles
		ns.sync()
		assert.same(0.9, cu.Profiles:Get("PRIEST", "DISC", "View: Damage").weights.INTELLECT)
		saved.applied.PRIEST.DISC.damage = ns.Data.VERSION - 1
		ns.sync()
		assert.same(
			ns.Data.classes.PRIEST.DISC.damage.INTELLECT,
			cu.Profiles:Get("PRIEST", "DISC", "View: Damage").weights.INTELLECT
		)
		assert.same(1, cu.evaluations)
	end)

	it("puts two buttons after the Weights line and marks the view in use", function()
		load("PRIEST")
		local line = mock.openWindow()
		assert.same(2, #ns.buttons)
		assert.same(line, ns.buttons[1]._point[2])
		assert.same(line:GetParent(), ns.buttons[1]:GetParent())
		ns.buttons[2]._OnClick()
		assert.same("healing", ns.currentView())
		assert.is_true(ns.buttons[2]._locked)
		assert.is_false(ns.buttons[1]._locked)
		ns.buttons[2]._OnClick() -- the view in use, pressed again: off
		assert.is_nil(ns.currentView())
		cu.altMode = true
		cu:RefreshUI()
		assert.is_false(ns.buttons[1]._shown)
	end)

	it("waits, without calling the buttons absent, while the window was never opened", function()
		load("PRIEST")
		cu:RefreshUI() -- Cheap Upgrades redraws at login, before it has built its window
		assert.is_nil(ns.buttons)
		assert.truthy(ns.buttonNote:find("waiting", 1, true))
		assert.is_nil(ns.buttonNote:find("absent", 1, true))
		mock.openWindow()
		assert.same(2, #ns.buttons)
	end)

	it("says so when the window has no Weights line", function()
		load("PRIEST")
		_G.CheapUpgradesFrame = mock.frames[1]
		cu:RefreshUI()
		assert.is_nil(ns.buttons)
		assert.truthy(ns.buttonNote:find("absent", 1, true))
	end)

	it("does nothing for a class without tables, and names why", function()
		load("WARRIOR")
		assert.is_nil(cu.db.profiles.WARRIOR)
		assert.truthy(ns.status:find("no Damage / Healing views for WARRIOR", 1, true))
		SlashCmdList.CHEAPUPGRADESVIEWS("damage")
		assert.is_nil(cu.chardb.profile)
	end)

	it("names the broken link when Cheap Upgrades is not loaded", function()
		load(nil)
		assert.truthy(ns.status:find("CheapUpgrades global absent", 1, true))
		assert.truthy(ns.buttonNote:find("absent", 1, true))
		assert.same("off", ns.db.selftest.view)
	end)
end)
