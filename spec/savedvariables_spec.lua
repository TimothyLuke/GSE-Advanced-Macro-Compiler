-- GSE's saved variables on the GSE table (GSE/API/SavedVariables.lua). 12.2's
-- `## PrivateSavedVariables: 1` loads them into GSE's private addon table;
-- clients without it keep them global, so GSE takes them from there as it
-- loads and puts them back at logout. Which it is comes from where WoW put
-- them, never from the client's version.
--
-- Run: busted spec/savedvariables_spec.lua   /   lua5.1 spec/run51.lua
describe("GSE's saved variables", function()
  local GLOBALS = { "GetBuildInfo", "WOW_PROJECT_ID", "WOW_PROJECT_MAINLINE", "CreateFrame",
    "GSEOptions", "GSEStore", "GSE_C" }
  local saved, frame

  -- toc and project are the client's; GSE must not go by them.
  local function load(toc, globals, private, project)
    saved = {}
    for _, name in ipairs(GLOBALS) do saved[name] = _G[name] end
    _G.GetBuildInfo = function() return "12.2.0", "1", "Dec 1 2026", toc end
    _G.WOW_PROJECT_MAINLINE, _G.WOW_PROJECT_ID = 1, project or 1
    _G.CreateFrame = function()
      frame = { events = {} }
      function frame:RegisterEvent(event) self.events[event] = true end
      function frame:SetScript(_, fn) self.onEvent = fn end
      return frame
    end
    for name, value in pairs(globals or {}) do _G[name] = value end
    local gse = {}
    for name, value in pairs(private or {}) do gse[name] = value end
    assert(loadfile("GSE/API/SavedVariables.lua"))("GSE", gse)
    return gse
  end

  local function restore()
    for _, name in ipairs(GLOBALS) do _G[name] = saved[name] end
  end

  it("takes them from the global environment where WoW put them, and puts them back at logout", function()
    local options = { debug = true }
    local gse = load(120107, { GSEOptions = options })
    assert.are.equal(options, gse.GSEOptions)
    assert.is_false(gse.IsSavedVariablePrivate("GSEOptions"))
    assert.is_true(frame.events.PLAYER_LOGOUT)
    -- A table GSE replaced, and one it set for the first time, are saved.
    gse.GSEOptions = { debug = false }
    gse.GSEStore = { v = 1 }
    frame.onEvent(frame, "PLAYER_LOGOUT")
    assert.are.equal(gse.GSEOptions, _G.GSEOptions)
    assert.are.equal(gse.GSEStore, _G.GSEStore)
    restore()
  end)

  it("leaves them on the GSE table where 12.2 put them, and none in the global environment", function()
    local store = { v = 1 }
    local gse = load(120200, {}, { GSEStore = store, GSE_C = {} })
    assert.are.equal(store, gse.GSEStore)
    assert.is_true(gse.IsSavedVariablePrivate("GSEStore"))
    frame.onEvent(frame, "PLAYER_LOGOUT")
    assert.is_nil(_G.GSEStore)
    assert.is_nil(_G.GSE_C)
    restore()
  end)

  it("leaves them on the GSE table on a Classic client that has the directive", function()
    -- 1.60.x (WOW_PROJECT_ID not mainline, TOC 16001) will get it at some point.
    local store = { v = 1 }
    local gse = load(16001, {}, { GSEStore = store }, 14)
    assert.are.equal(store, gse.GSEStore)
    assert.is_true(gse.IsSavedVariablePrivate("GSEStore"))
    frame.onEvent(frame, "PLAYER_LOGOUT")
    assert.is_nil(_G.GSEStore)
    restore()
  end)

  it("still takes one from the global environment on 12.2, where WoW put it there", function()
    local char = { Updates = {} }
    local gse = load(120200, { GSE_C = char })
    assert.are.equal(char, gse.GSE_C)
    assert.is_false(gse.IsSavedVariablePrivate("GSE_C"))
    restore()
  end)

  for _, client in ipairs({ { 50504, 1 }, { 120200, 1 }, { 16001, 14 } }) do
    it("saves one with nothing saved yet both ways, on TOC " .. client[1], function()
      -- No sign which way this client works: keep it on the GSE table and put
      -- it in the global environment, so WoW saves it either way.
      local gse = load(client[1], {}, {}, client[2])
      assert.is_nil(gse.IsSavedVariablePrivate("GSEOptions"))
      gse.GSEOptions = { debug = true }
      frame.onEvent(frame, "PLAYER_LOGOUT")
      assert.are.equal(gse.GSEOptions, rawget(gse, "GSEOptions"))
      assert.are.equal(gse.GSEOptions, _G.GSEOptions)
      restore()
    end)
  end

  it("are every name GSE.toc saves, and the TOC turns the directive on", function()
    local fh = assert(io.open("GSE/GSE.toc", "rb"))
    local toc = fh:read("*a"):gsub("\r\n", "\n")
    fh:close()
    assert.truthy(toc:find("\n## PrivateSavedVariables: 1\n", 1, true))
    local declared = {}
    for list in toc:gmatch("\n## SavedVariables[%a]*: ([^\n]+)") do
      for name in list:gmatch("%S+") do declared[#declared + 1] = name end
    end
    local gse = load(120107, {})
    table.sort(declared)
    local names = {}
    for _, name in ipairs(gse.SavedVariableNames) do names[#names + 1] = name end
    table.sort(names)
    assert.are.same(declared, names)
    -- First in the TOC: nothing reads them before they are on the GSE table.
    assert.truthy(toc:find("\nAPI\\SavedVariables.lua\n", 1, true) < toc:find("\nembeds.xml\n", 1, true))
    restore()
  end)
end)
