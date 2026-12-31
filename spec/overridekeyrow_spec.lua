-- The key bound to an action button does not run the button's click snippet:
-- Blizzard's ActionButtonDown/Up call the secure click directly. The snippet
-- is what sends a mouse click to the row pinned to the page the button is on
-- (*clickbutton-gse<page>), so a key reads only the button's own type and
-- clickbutton.
--
-- A row pinned to a stance sets neither; the re-evaluation that does ran
-- after a login, a slot change and a stance change, but not after the
-- overrides were rebuilt. Seen on WoW Forever, 2026-11-29: a warrior in
-- Battle Stance put a sequence on a main-bar button; the button stayed type
-- "action" with no clickbutton, and its key did nothing while a mouse click
-- ran the sequence -- through the fight and after it, until a reload.
--
-- Rebuilding the overrides now ends with that same re-evaluation, so a button
-- is left as a login leaves it. Read as text (line endings normalised): the
-- file does not load here.
local function readSource(path)
  local fh = assert(io.open(path, "r"))
  local src = fh:read("*a")
  fh:close()
  return (src:gsub("\r\n", "\n"):gsub("\r", "\n"))
end

describe("action button override: a button's key after the overrides are rebuilt", function()
  local events = readSource("GSE/API/Events.lua")

  -- reevaluateOverrideButtonState as Events.lua has it, on one button whose
  -- override is seqA. opts: type the button has, runs (a row runs on this
  -- page), foreign (a real action is in the slot).
  local function reevaluate(opts)
    local calls = {}
    local attributes = { ["gse-button"] = "seqA", type = opts.type, ["gse-eff-action"] = 0 }
    local button = {
      GetAttribute = function(_, key) return attributes[key] end,
      SetAttribute = function(_, key, value) attributes[key] = value end,
    }
    local env = {
      _G = { ActionButton1 = button },
      GSE = {
        ActionBarSlotHasForeignAction = function() return opts.foreign or false end,
        ButtonOverrideSequence = function() return opts.runs and "seqA" or nil end,
      },
      getButtonEffectiveSlot = function() return 5 end,
      secureYieldGSEButton = function() calls[#calls + 1] = "yield" end,
      secureArmGSEButton = function(_, sequence) calls[#calls + 1] = "arm " .. tostring(sequence) end,
    }
    local s = assert(events:find("local function reevaluateOverrideButtonState(buttonName, sequence)", 1, true))
    local _, e = events:find("\nend\n", s, true)
    local code = events:sub(s, e) .. "\nreturn reevaluateOverrideButtonState"
    local chunk
    if loadstring then
      chunk = assert(loadstring(code))
      setfenv(chunk, env)
    else
      chunk = assert(load(code, "reevaluateOverrideButtonState", "t", env))
    end
    chunk()("ActionButton1", "seqA")
    return calls
  end

  it("arms a button whose row is pinned to this page and was left a plain action button", function()
    assert.are.same({ "arm seqA" }, reevaluate({ type = "action", runs = true }))
  end)

  it("leaves a button alone that already clicks", function()
    assert.are.same({}, reevaluate({ type = "click", runs = true }))
  end)

  it("yields where no row runs on this page", function()
    assert.are.same({ "yield" }, reevaluate({ type = "click", runs = false }))
  end)

  it("yields to a real action in the slot", function()
    assert.are.same({ "yield" }, reevaluate({ type = "click", runs = true, foreign = true }))
  end)

  it("runs when the overrides are rebuilt, not only on a login, slot or stance change", function()
    local s = assert(events:find("local function LoadOverrides(force)", 1, true))
    local e = assert(events:find("\nfunction GSE.ReloadOverrides(force)", s, true))
    local load = events:sub(s, e)
    local rows = assert(load:find("            overrideActionButton(v, force, pinned[v.Bind])\n", 1, true))
    local again = assert(load:find("        reevaluateAllOverrideButtons()\n", rows, true))
    assert.truthy(load:find("        repaintStanceRows()\n", again, true))
  end)
end)
