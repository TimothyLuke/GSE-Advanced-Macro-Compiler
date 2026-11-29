-- The PvP rows of the Configuration page (Larry, 2026-11-29): World PvP,
-- Battleground, Arena. Every PvP situation is one of the three.
--
-- Before, one PVP row stood for both "in a battleground" and "flagged in the
-- world", a zone change cleared the flag of a character still flagged, and an
-- arena with a PVP version but no Arena one picked no version at all.
--
-- Now: Arena and Battleground each run their own version, and fall back to the
-- PVP (World PvP) one, then Default. A sequence with only PVP set runs as it
-- did in a battleground.
describe("PvP contexts", function()
  setup(function()
    require("../spec/mockGSE")
    require("../GSE/API/Statics")
    require("../GSE/API/InitialOptions")
    require("../GSE/API/StringFunctions")
    require("../GSE/API/CharacterFunctions")
    require("../GSE/API/Storage")
  end)

  local FLAGS = { "inArena", "inBattleground", "PVPFlag", "inRaid", "inParty", "inScenario",
    "inMythic", "inMythicPlus", "inHeroic", "inDungeon", "inTimeWalking" }
  local saved = {}
  before_each(function()
    for _, flag in ipairs(FLAGS) do saved[flag] = GSE[flag]; GSE[flag] = nil end
    GSE.IsForever = nil
    assert(loadfile("GSE/API/Storage.lua"))("GSE", GSE)
  end)
  after_each(function()
    for _, flag in ipairs(FLAGS) do GSE[flag] = saved[flag] end
  end)

  -- GSE.UpdateZoneFlags and the UNIT_FACTION handler as Events.lua has them,
  -- run with stand-ins for the game.
  local function zoneFlags(instanceType, flagged)
    local fh = assert(io.open("GSE/API/Events.lua", "r"))
    local src = fh:read("*a"):gsub("\r\n", "\n"):gsub("\r", "\n")
    fh:close()
    local s = assert(src:find("local function inPvP()", 1, true), "inPvP not found")
    local e = assert(src:find("\nfunction GSE:ZONE_CHANGED_NEW_AREA()", s, true), "end of the zone flags not found")
    local compile = loadstring or load
    local chunk = assert(compile(
      "local GSE, Statics, GetInstanceInfo, UnitIsPVP, IsInGroup = ...\n" .. src:sub(s, e)))
    local world = { ReloadSequences = function() end, PrintDebugMessage = function() end }
    chunk(world, { DebugModules = {} },
      function() return "name", instanceType, 0 end,
      function() return flagged end,
      function() return false end)
    return world
  end

  describe("which version runs", function()
    it("a Battleground version in a battleground", function()
      GSE.inBattleground, GSE.PVPFlag = true, true
      assert.equals(3, GSE.GetActiveVersion({ Default = 1, PVP = 2, Battleground = 3, Arena = 4 }))
    end)

    it("an Arena version in an arena", function()
      GSE.inArena, GSE.PVPFlag = true, true
      assert.equals(4, GSE.GetActiveVersion({ Default = 1, PVP = 2, Battleground = 3, Arena = 4 }))
    end)

    it("the World PvP version when flagged in the world", function()
      GSE.PVPFlag = true
      assert.equals(2, GSE.GetActiveVersion({ Default = 1, PVP = 2, Battleground = 3, Arena = 4 }))
    end)

    it("a battleground with no version of its own falls back to World PvP", function()
      GSE.inBattleground, GSE.PVPFlag = true, true
      assert.equals(2, GSE.GetActiveVersion({ Default = 1, PVP = 2 }))
    end)

    it("an arena with no version of its own falls back to World PvP", function()
      GSE.inArena, GSE.PVPFlag = true, true
      assert.equals(2, GSE.GetActiveVersion({ Default = 1, PVP = 2 }))
    end)

    it("Default when no PvP version is set at all", function()
      GSE.inBattleground, GSE.PVPFlag = true, true
      assert.equals(1, GSE.GetActiveVersion({ Default = 1 }))
    end)

    it("PvP outranks Raid and Party, as before", function()
      GSE.inBattleground, GSE.PVPFlag, GSE.inRaid, GSE.inParty = true, true, true, true
      assert.equals(3, GSE.GetActiveVersion({ Default = 1, Battleground = 3, Raid = 5, Party = 6 }))
    end)
  end)

  describe("the rows", function()
    it("are World PvP, Battleground and Arena", function()
      local rows = {}
      for _, entry in ipairs(GSE.GetContextVersionDisplay()) do
        if entry.section == "PVP" then rows[#rows + 1] = entry.key .. "=" .. entry.label end
      end
      assert.same({ "PVP=World PvP", "Battleground=Battleground", "Arena=Arena" }, rows)
    end)

    it("are World PvP and Battleground on Forever, which has no arenas", function()
      GSE.IsForever = true
      assert(loadfile("GSE/API/Storage.lua"))("GSE", GSE)
      local rows = {}
      for _, entry in ipairs(GSE.GetContextVersionDisplay()) do
        if entry.section == "PVP" then rows[#rows + 1] = entry.label end
      end
      GSE.IsForever = nil
      assert(loadfile("GSE/API/Storage.lua"))("GSE", GSE)
      assert.same({ "World PvP", "Battleground" }, rows)
    end)

    it("a version a Battleground row points at cannot be deleted from under it", function()
      local inUse = GSE.VersionReferencesInUse({ Default = 1, Battleground = 3 }, 3)
      assert.same({ "Battleground" }, inUse)
    end)
  end)

  describe("the flags", function()
    it("a battleground sets Battleground and PvP", function()
      local w = zoneFlags("pvp", false)
      w.UpdateZoneFlags()
      assert.is_true(w.inBattleground)
      assert.is_false(w.inArena)
      assert.is_true(w.PVPFlag)
    end)

    it("an arena sets Arena and PvP", function()
      local w = zoneFlags("arena", false)
      w.UpdateZoneFlags()
      assert.is_true(w.inArena)
      assert.is_false(w.inBattleground)
      assert.is_true(w.PVPFlag)
    end)

    it("flagged in the world is PvP alone, and a zone change keeps it", function()
      local w = zoneFlags("none", true)
      w.UpdateZoneFlags()
      assert.is_true(w.PVPFlag)
      assert.is_false(w.inBattleground)
      assert.is_false(w.inArena)
    end)

    it("not flagged, not in an instance: none of them", function()
      local w = zoneFlags("none", false)
      w.UpdateZoneFlags()
      assert.is_false(w.PVPFlag)
    end)

    it("a flag change in a battleground does not drop PvP", function()
      local w = zoneFlags("pvp", false)
      w.UpdateZoneFlags()
      w:UNIT_FACTION()
      assert.is_true(w.PVPFlag)
    end)
  end)
end)
