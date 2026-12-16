-- What the GSE Companion app sends (GSE/API/Companion.lua). The bridge addon
-- only hands it over; GSE decides, and Auto Accept is GSE's own setting.
--
-- Run: busted spec/companion_spec.lua   /   lua5.1 spec/run51.lua
describe("GSE and what the Companion sends", function()
  local GLOBALS = { "C_Timer", "CreateFrame", "IsLoggedIn", "InCombatLockdown" }
  local saved, gse, timers, printed, shown, stored

  local function runTimers()
    local due = timers
    timers = {}
    for _, fn in ipairs(due) do fn() end
  end

  -- A COLLECTION, "encoded" as the table itself.
  local function collection(kind, name, body)
    return { type = "COLLECTION", payload = { Sequences = {}, Variables = {}, Macros = {}, [kind] = { [name] = body } } }
  end

  before_each(function()
    saved = {}
    for _, name in ipairs(GLOBALS) do saved[name] = _G[name] end
    timers, printed, shown, stored = {}, {}, 0, {}
    _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    _G.CreateFrame = function()
      return { RegisterEvent = function() end, UnregisterEvent = function() end,
        UnregisterAllEvents = function() end, SetScript = function() end }
    end
    _G.IsLoggedIn = function() return true end
    _G.InCombatLockdown = function() return false end
    gse = {
      GSEOptions = {},
      Print = function(text) printed[#printed + 1] = text end,
      DecodeMessage = function(v) return type(v) == "table", v end,
      EncodeMessage = function(v) return v end,
      Store = function() return {} end,
      FindSequence = function() return nil end,
      FindSequenceId = function() return nil end,
      StoreEncodedSequence = function(name) stored[#stored + 1] = name; return true end,
      AddSequenceToCollection = function(name) stored[#stored + 1] = name end,
      UpdateVariable = function(_, name) stored[#stored + 1] = name end,
      ImportMacro = function(m) stored[#stored + 1] = m.name end,
      SetStoredPlatformID = function() return true end,
      CheckGUI = function() end,
      ShowIncomingQueue = function() shown = shown + 1 end,
      EnqueueOOC = function() end,
    }
    assert(loadfile("GSE/API/Companion.lua"))("GSE", gse)
  end)

  after_each(function()
    for _, name in ipairs(GLOBALS) do _G[name] = saved[name] end
  end)

  local function receive(data, db)
    db = db or {}
    gse.ReceiveCompanionData(data, db)
    runTimers() -- after entering the world
    runTimers() -- the import or the dialog
    return db
  end

  local install = {
    incomingQueue = { { _id = "a1", contentType = "gseVariable", name = "Burst", checksum = "c1",
      sequences = { Burst = collection("Variables", "Burst", { funct = "return 1" }) } } },
  }

  it("asks in the dialog when GSE's Auto Accept is off", function()
    local db = receive(install)
    assert.are.equal(1, shown)
    assert.are.equal(0, #stored)
    assert.are.equal(1, #gse.IncomingQueue)
    assert.is_nil(db.imported["variable:Burst:c1"], "not imported until the player accepts")
  end)

  it("imports straight away when GSE's own Auto Accept is on, and tells the app", function()
    gse.GSEOptions.CompanionAutoAccept = true
    local db = receive(install)
    assert.are.equal(0, shown)
    assert.are.same({ "Burst" }, stored)
    assert.is_true(db.imported["variable:Burst:c1"])
  end)

  it("still asks about deletes with Auto Accept on", function()
    gse.GSEOptions.CompanionAutoAccept = true
    local db = receive({ queue = { { _id = "d1", action = "delete", contentType = "gseMacro", name = "Pull" } } })
    assert.are.equal(1, shown)
    assert.is_true(db.processed.d1)
    assert.are.same({ _id = "d1", contentType = "macro", name = "Pull", classid = 0 }, gse.PendingBridgeDeletes[1])
  end)

  it("skips what it already imported, and goes through the data only once", function()
    local db = { imported = { ["variable:Burst:c1"] = true } }
    receive(install, db)
    assert.are.equal(0, shown)
    gse.ReceiveCompanionData(install, db)
    assert.are.equal(0, #timers)
  end)

  it("records a platform id without asking", function()
    local db = receive({ queue = { { _id = "p1", action = "setPlatformID", contentType = "sequence",
      name = "Opener", platformid = "abc" } } })
    assert.is_true(db.processed.p1)
    assert.are.equal(0, shown)
  end)
end)
