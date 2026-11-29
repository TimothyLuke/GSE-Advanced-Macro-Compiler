-- A sequence put on an action button before it had compiled gave the button
-- nothing to click: the sequence's own button did not exist yet. Nothing put
-- it on afterwards, so the action button ran nothing until the overrides were
-- next rebuilt -- combat ending, a reload (seen on WoW Forever, 2026-11-29: a
-- new sequence assigned from the right-click menu two seconds before its
-- compile cast nothing for a whole fight).
--
-- The first compile now rebuilds the overrides when a button holds the
-- sequence. Read as text (line endings normalised): neither file loads here.
local function readSource(path)
  local fh = assert(io.open(path, "r"))
  local src = fh:read("*a")
  fh:close()
  return (src:gsub("\r\n", "\n"):gsub("\r", "\n"))
end

describe("action button override: a sequence compiled after it was put on", function()
  local events = readSource("GSE/API/Events.lua")
  local storage = readSource("GSE/API/Storage.lua")

  -- GSE.ArmOverridesFor as Events.lua has it; returns how often it rebuilt.
  local function arm(sequenceName, overrides, states)
    local rebuilt = 0
    local GSE = { ButtonOverrides = overrides, ButtonOverrideStates = states }
    local s = assert(events:find("function GSE.ArmOverridesFor(sequenceName)", 1, true))
    local _, e = events:find("\nend\n", s, true)
    local code = events:sub(s, e)
    local env = { GSE = GSE, pairs = pairs, LoadOverrides = function() rebuilt = rebuilt + 1 end }
    local chunk
    if loadstring then
      chunk = assert(loadstring(code))
      setfenv(chunk, env)
    else
      chunk = assert(load(code, "ArmOverridesFor", "t", env))
    end
    chunk()
    GSE.ArmOverridesFor(sequenceName)
    return rebuilt
  end

  it("rebuilds once when a button holds the sequence", function()
    assert.are.equal(1, arm("seq", { ActionButton1 = "seq", ActionButton2 = "seq" }, {}))
  end)

  it("rebuilds when only a stance, form or stealth row holds it", function()
    assert.are.equal(1, arm("seq", { ActionButton1 = "other" }, { ActionButton1 = { ["7"] = "seq" } }))
  end)

  it("leaves the overrides alone when no button holds it", function()
    assert.are.equal(0, arm("seq", { ActionButton1 = "other" }, { ActionButton1 = { ["7"] = "other" } }))
    assert.are.equal(0, arm("seq", nil, nil))
  end)

  it("is called on a sequence's first compile only", function()
    local s = assert(storage:find("function GSE.OOCUpdateSequence(id, sequence)", 1, true))
    local e = assert(storage:find("\nend\n", s, true))
    assert.truthy(storage:sub(s, e):find(
      "    local firstCompile = _G[name] == nil\n"
        .. "    GSE.CreateGSE3Button(compiledTemplate, name, combatReset, label)\n", 1, true))
    assert.truthy(storage:sub(s, e):find(
      "    if firstCompile and _G[name] and GSE.ArmOverridesFor then\n"
        .. "        GSE.ArmOverridesFor(name)\n", 1, true))
  end)

  -- An import's own compile request never reaches the queue: GSE.EnqueueOOC
  -- drops an UpdateSequence behind the MergeSequence queued for the same
  -- sequence. So the queue compiles what a merge stored, as it does for a
  -- Replace (seen on WoW Forever, 2026-11-29: an imported sequence had no
  -- button for 81 seconds, until a target change reloaded every sequence).
  it("compiles a sequence as its import is stored", function()
    local s = assert(events:find('            elseif v.action == "MergeSequence" then\n', 1, true))
    local e = assert(events:find('            elseif v.action == "FinishReload" then\n', s, true))
    local merge = events:sub(s, e)
    assert.truthy(merge:find(
      "local id = GSE.OOCPerformMergeAction(v.mergeaction, v.classid, v.id, v.newSequence, v.newname)\n", 1, true))
    assert.truthy(merge:find("stored.Versions[GSE.GetActiveSequenceVersion(id)]", 1, true))
    assert.truthy(merge:find("GSE.OOCUpdateSequence(id, macroVersion)", 1, true))
  end)
end)
