-- The GSE Action Bar (GSE_Actionbar): a character's GSE keybinds move onto the
-- bar's buttons -- each key bound in WoW's Key Bindings to a button, and the
-- button given a Button Binding to the sequence the key ran, per spec and per
-- talent loadout.
--
-- Run: busted spec/actionbarmigration_spec.lua   /   lua5.1 spec/run51.lua
describe("GSE Action Bar keybind migration", function()
  local SPECS = { [1] = 65, [2] = 66, [3] = 70 }   -- Paladin: Holy, Protection, Retribution
  local bindings, saved, printed, inCombat
  local ns

  setup(function()
    require("../spec/mockGSE")
    require("../GSE/API/Statics")
    require("../GSE/API/InitialOptions")
    require("../GSE/API/StringFunctions")
    require("../GSE/API/CharacterFunctions")
    require("../GSE/API/Storage")
    require("../GSE/API/Profiles")
    -- Strings read as their own keys, as enUS does.
    setmetatable(GSE.L, { __index = function(_, k) return k end })
    require("../GSE_Actionbar/Bootstrap")
    require("../GSE_Actionbar/Migration")
    -- The mock hands GSE itself to a submodule as its namespace.
    ns = GSE
  end)

  before_each(function()
    GSE.GameMode = 12
    _G.WOW_PROJECT_MAINLINE, _G.WOW_PROJECT_ID = 1, 1
    _G.UnitClass = function() return "Paladin", "PALADIN", 2 end
    _G.UnitGUID = nil
    _G.GetSpecialization = function() return 3 end
    _G.GetNumSpecializations = function() return #SPECS end
    _G.C_SpecializationInfo = {
      GetSpecialization = function() return 3 end,
      GetSpecializationInfo = function(i) return SPECS[i] end,
    }
    _G.GSEStore = nil
    GSE.LoadStore()
    _G.GSEOptions = { Updates = { profileSpecIndex = true } }
    GSE.NormalizeBindKey = function(key) return (key:gsub("Button4", "BUTTON4")) end
    printed = {}
    GSE.Print = function(text) printed[#printed + 1] = text end
    inCombat = false
    _G.InCombatLockdown = function() return inCombat end
    -- WoW's binding table: key -> command.
    bindings, saved = {}, nil
    _G.GetBindingAction = function(key) return bindings[key] or "" end
    _G.GetBindingKey = function(command)
      local keys = {}
      for key, bound in pairs(bindings) do if bound == command then keys[#keys + 1] = key end end
      table.sort(keys)
      return keys[1], keys[2]
    end
    _G.SetBinding = function(key, command) bindings[key] = command; return true end
    _G.GetCurrentBindingSet = function() return 1 end
    _G.SaveBindings = function(set) saved = set end
  end)

  local function loginAs(binds)
    _G.GSE_C = { Updates = { profiles = true }, KeyBindings = binds or {}, ActionBarBinds = {} }
  end

  it("binds each key to a button and gives the button the key's sequence", function()
    GSEStore.profile = { [2] = { [3] = { KeyBindings = { ["F"] = "seqA", ["CTRL-1"] = "seqB" } } } }
    loginAs()
    assert.is_true(ns.MigrateKeybinds())
    -- Keys in order: CTRL-1 then F.
    assert.are.equal("CLICK GSEButton1:LeftButton", bindings["CTRL-1"])
    assert.are.equal("CLICK GSEButton2:LeftButton", bindings["F"])
    local overrides = GSEStore.profile[2][3].ActionBarBinds
    assert.are.same({ Bind = "GSEButton1", Sequence = "seqB" }, overrides.GSEButton1)
    assert.are.same({ Bind = "GSEButton2", Sequence = "seqA" }, overrides.GSEButton2)
    assert.are.equal(1, saved, "saved into the set WoW is using")
    assert.is_true(GSE_C.Updates.actionBarKeys)
  end)

  it("gives a key one button across specs, bound per spec to that spec's sequence", function()
    GSEStore.profile = { [2] = {
      [1] = { KeyBindings = { ["F"] = "seqHoly" } },
      [3] = { KeyBindings = { ["F"] = "seqRet" } },
    } }
    loginAs()
    ns.MigrateKeybinds()
    assert.are.equal("CLICK GSEButton1:LeftButton", bindings["F"])
    assert.are.equal("seqHoly", GSEStore.profile[2][1].ActionBarBinds.GSEButton1.Sequence)
    assert.are.equal("seqRet", GSEStore.profile[2][3].ActionBarBinds.GSEButton1.Sequence)
  end)

  it("puts a talent loadout's keys on the loadout's own Button Bindings", function()
    GSEStore.profile = { [2] = { [3] = { KeyBindings = { ["F"] = "seqA" } } } }
    loginAs({ ["3"] = { LoadOuts = { ["111"] = { ["G"] = "seqL", ["F"] = "seqF" } } } })
    ns.MigrateKeybinds()
    assert.are.equal("CLICK GSEButton1:LeftButton", bindings["F"])
    assert.are.equal("CLICK GSEButton2:LeftButton", bindings["G"])
    local loadout = GSE_C.ActionBarBinds.LoadOuts["3"]["111"]
    assert.are.equal("seqF", loadout.GSEButton1.Sequence)
    assert.are.equal("seqL", loadout.GSEButton2.Sequence)
    assert.is_nil(GSEStore.profile[2][3].ActionBarBinds.GSEButton2, "a loadout key is not the spec's")
  end)

  it("reuses the button a key already has, and the one another character gave it", function()
    GSEStore.profile = { [2] = { [3] = { KeyBindings = { ["F"] = "seqA", ["G"] = "seqB" } } } }
    bindings["G"] = "CLICK GSEButton7:LeftButton"
    GSEOptions.ActionBar = { KeyButtons = { F = 4 } }
    loginAs()
    ns.MigrateKeybinds()
    assert.are.equal("CLICK GSEButton4:LeftButton", bindings["F"])
    assert.are.equal("CLICK GSEButton7:LeftButton", bindings["G"])
    assert.are.equal(7, GSEOptions.ActionBar.KeyButtons.G)
  end)

  it("leaves a Button Binding set since alone, and the keybinds where they were", function()
    GSEStore.profile = { [2] = { [3] = { KeyBindings = { ["F"] = "seqA" },
      ActionBarBinds = { GSEButton1 = { Bind = "GSEButton1", Sequence = "seqMine" } } } } }
    loginAs()
    ns.MigrateKeybinds()
    assert.are.equal("seqMine", GSEStore.profile[2][3].ActionBarBinds.GSEButton1.Sequence)
    assert.are.same({ ["F"] = "seqA" }, GSEStore.profile[2][3].KeyBindings, "kept for the bar turned off")
  end)

  it("says which keys found no free button", function()
    local binds = {}
    for i = 1, 26 do binds[string.format("K%02d", i)] = "seq" .. i end
    GSEStore.profile = { [2] = { [3] = { KeyBindings = binds } } }
    loginAs()
    ns.MigrateKeybinds()
    assert.are.equal("CLICK GSEButton24:LeftButton", bindings["K24"])
    assert.are.equal("", GetBindingAction("K25"))
    assert.truthy(printed[#printed]:find("K25, K26", 1, true))
  end)

  it("waits out combat, and runs once", function()
    GSEStore.profile = { [2] = { [3] = { KeyBindings = { ["F"] = "seqA" } } } }
    loginAs()
    inCombat = true
    assert.is_false(ns.MigrateKeybinds())
    assert.is_nil(bindings["F"])
    inCombat = false
    assert.is_true(ns.MigrateKeybinds())
    bindings["F"] = nil
    assert.is_true(ns.MigrateKeybinds())
    assert.is_nil(bindings["F"], "never again")
  end)

  -- #2287: Retail read as a dual-spec client looked for every specialisation's
  -- keys under one "Primary", found none, and was flagged done.
  describe("Retail's second pass, once (#2287)", function()
    local function alreadyMoved()
      _G.GSE_C = { Updates = { profiles = true, actionBarKeys = true }, KeyBindings = {}, ActionBarBinds = {} }
    end

    it("adds the keys the first pass missed and leaves what is there", function()
      GSEOptions.ActionBar = { KeyButtons = { F9 = 2 } }
      bindings["F9"] = "CLICK GSEButton2:LeftButton"
      GSEStore.profile = { [2] = { [2] = { KeyBindings = { F9 = "seqProt", F11 = "seqWoG" },
        ActionBarBinds = { GSEButton2 = { Bind = "GSEButton2", Sequence = "seqMine" } } } } }
      alreadyMoved()
      assert.is_false(ns.KeybindsMigrated())
      assert.is_true(ns.MigrateKeybinds())
      local overrides = GSEStore.profile[2][2].ActionBarBinds
      assert.are.equal("seqMine", overrides.GSEButton2.Sequence, "set since: it stays")
      assert.are.equal("CLICK GSEButton1:LeftButton", bindings["F11"])
      assert.are.equal("seqWoG", overrides.GSEButton1.Sequence)
      assert.is_true(GSE_C.Updates.actionBarKeysBySpec)
      assert.is_true(ns.KeybindsMigrated())
      overrides.GSEButton1 = nil
      assert.is_true(ns.MigrateKeybinds())
      assert.is_nil(overrides.GSEButton1, "never a third time")
    end)

    it("waits until the profiles are on their specialisation's index", function()
      GSEOptions.Updates.profileSpecIndex = nil
      GSEStore.profile = { [2] = { [70] = { KeyBindings = { F = "seqRet" } } } }
      alreadyMoved()
      assert.is_false(ns.MigrateKeybinds())
      assert.is_nil(GSE_C.Updates.actionBarKeysBySpec)
      GSEStore.profile[2][3], GSEStore.profile[2][70] = GSEStore.profile[2][70], nil
      GSEOptions.Updates.profileSpecIndex = true
      assert.is_true(ns.MigrateKeybinds())
      assert.are.equal("seqRet", GSEStore.profile[2][3].ActionBarBinds.GSEButton1.Sequence)
    end)

    it("a character's first pass on Retail is its only one", function()
      GSEStore.profile = { [2] = { [3] = { KeyBindings = { F = "seqA" } } } }
      loginAs()
      ns.MigrateKeybinds()
      assert.is_true(GSE_C.Updates.actionBarKeys)
      assert.is_true(GSE_C.Updates.actionBarKeysBySpec)
    end)

    it("no other client has one", function()
      _G.WOW_PROJECT_ID = 2
      GSEStore.profile = { [2] = { [1] = { KeyBindings = { F = "seqA" } } } }
      alreadyMoved()
      assert.is_true(ns.KeybindsMigrated())
      assert.is_true(ns.MigrateKeybinds())
      assert.is_nil(bindings["F"])
      assert.is_nil(GSE_C.Updates.actionBarKeysBySpec)
    end)
  end)

  it("normalises a stored mouse button to its binding name", function()
    GSEStore.profile = { [2] = { [3] = { KeyBindings = { ["Button4"] = "seqA" } } } }
    loginAs()
    ns.MigrateKeybinds()
    assert.are.equal("CLICK GSEButton1:LeftButton", bindings["BUTTON4"])
  end)
end)

describe("the GSE Action Bar's switch", function()
  setup(function()
    require("../spec/mockGSE")
    require("../GSE/API/Statics")
    require("../GSE/API/CharacterFunctions")
  end)

  local loaded, installed, enableState
  before_each(function()
    loaded, installed, enableState = false, true, 2
    _G.UnitName = function() return "Tester" end
    _G.C_AddOns = {
      IsAddOnLoaded = function(name) return loaded and name == "GSE_Actionbar" end,
      DoesAddOnExist = function(name) return installed and name == "GSE_Actionbar" end,
      GetAddOnEnableState = function(name) return name == "GSE_Actionbar" and enableState or 0 end,
    }
  end)

  it("is on with the setting, before the bar has loaded as after", function()
    _G.GSEOptions = { ActionBarEnabled = true }
    loaded = false
    assert.is_true(GSE.ActionBarEnabled())
    assert.is_false(GSE.ActionBarActive())
    loaded = true
    assert.is_true(GSE.ActionBarActive())
    _G.GSEOptions = { ActionBarEnabled = false }
    assert.is_false(GSE.ActionBarEnabled(), "turned off, though WoW still has it loaded")
  end)

  it("is off where the module is missing or turned off in WoW's AddOns list, whatever GSE's setting", function()
    _G.GSEOptions = { ActionBarEnabled = true }
    installed = false
    assert.is_false(GSE.ActionBarInstalled())
    assert.is_false(GSE.ActionBarEnabled())
    installed, enableState = true, 0
    assert.is_false(GSE.ActionBarInstalled())
    assert.is_false(GSE.ActionBarEnabled())
    enableState = 2
    assert.is_true(GSE.ActionBarInstalled())
    assert.is_true(GSE.ActionBarEnabled())
  end)
end)

-- The bar's buttons have no action slot. Given an ID, GSE's overrides read it
-- as slot N of WoW's own bar, yielded the button to whatever sat there, showed
-- that slot's icon and ran nothing.
describe("GSE Action Bar buttons", function()
  local function readSource(path)
    local fh = assert(io.open(path, "r"))
    local src = fh:read("*a")
    fh:close()
    return (src:gsub("\r\n", "\n"):gsub("\r", "\n"))
  end

  it("take no ID, and the overrides look for no slot behind them", function()
    assert.is_nil(readSource("GSE_Actionbar/ActionBar.lua"):find("SetID(", 1, true))
    local events = readSource("GSE/API/Events.lua")
    local s = assert(events:find("local function getButtonEffectiveSlot(btn)", 1, true))
    local guard = events:find("if btn.gseActionBarButton then return nil end", s, true)
    assert.truthy(guard and guard < events:find("btn:GetAttribute(\"action\")", s, true))
  end)

  it("keep the secure click: its template comes after ActionButtonTemplate's flyout OnClick", function()
    local src = readSource("GSE_Actionbar/ActionBar.lua")
    assert.truthy(src:find('"ActionButtonTemplate, SecureActionButtonTemplate"', 1, true))
  end)

  it("wrap OnClick before the right-click menu hooks it: wrapping sets the script and drops earlier hooks", function()
    local src = readSource("GSE_Actionbar/ActionBar.lua")
    local wrap = src:find("ns.SetupActionButton(button)", 1, true)
    local menu = src:find('button:HookScript("OnClick", GSE.ActionButtonMenuHandler)', 1, true)
    assert.truthy(wrap and menu and wrap < menu)
  end)

  it("are listed in WoW's Key Bindings one section per bar", function()
    local xml = readSource("GSE_Actionbar/Bindings.xml")
    for bar = 1, 2 do
      local _, count = xml:gsub('category="BINDING_HEADER_GSEBAR' .. bar .. '"', "")
      assert.are.equal(12, count)
      -- The first and last of the bar's twelve buttons are in its section.
      for _, index in ipairs({ (bar - 1) * 12 + 1, bar * 12 }) do
        assert.truthy(xml:find('name="CLICK GSEButton' .. index .. ':LeftButton" category="BINDING_HEADER_GSEBAR' .. bar .. '"', 1, true))
      end
    end
    -- Set by GSE, which loads first: WoW reads them as the bar loads, before
    -- the bar's deferred setup runs.
    assert.truthy(readSource("GSE/API/Statics.lua"):find('_G["BINDING_HEADER_GSEBAR" .. bar] =', 1, true))
  end)
end)
