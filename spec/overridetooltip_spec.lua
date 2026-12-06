-- The tooltip on an action button that runs a sequence (GSE/API/Events.lua,
-- showGSEButtonTooltip) is the tooltip of the spell the sequence is on, and
-- where that step has no spell (a macro step), the sequence's name. A
-- sequence's button is called by the sequence's id, so the name is looked up:
-- the id itself was shown (Larry, 2026-11-22, Burning Crusade: "mouse over
-- tooltip is showing the code name").
--
-- Events.lua cannot be loaded here, so this reads the function as text.
describe("the tooltip on a sequence's action button", function()
  local fh = assert(io.open("GSE/API/Events.lua", "r"))
  local src = fh:read("*a"):gsub("\r\n", "\n"):gsub("\r", "\n")
  fh:close()
  local tooltip = assert(src:match("\nlocal function showGSEButtonTooltip%(btn%)\n(.-)\nend\n"), "showGSEButtonTooltip not found")

  it("names the sequence by its name, not its id, where the step has no spell", function()
    assert.truthy(tooltip:find("GameTooltip:SetText(GSE.SequenceName(seqName) or seqName, 1, 1, 1)", 1, true))
    assert.is_nil(tooltip:find("GameTooltip:SetText(seqName, 1, 1, 1)", 1, true), "the id is shown")
    assert.truthy(tooltip:find('GameTooltip:AddLine(L["GSE Sequence"], 0.6, 0.6, 0.6)', 1, true))
  end)
end)

-- Something else on the client can run the button's hover again from inside
-- the tooltip being built (#2298: C stack overflow on hovering any override).
-- One build at a time, and the flag comes down when a build errors.
describe("building the tooltip on a sequence's action button", function()
  local fh = assert(io.open("GSE/API/Events.lua", "r"))
  local src = fh:read("*a"):gsub("\r\n", "\n"):gsub("\r", "\n")
  fh:close()
  local s = assert(src:find("local buildingOverrideTooltip = false", 1, true), "guard not found")
  local e = assert(src:find("\n-- Keep override icons in full colour", s, true))
  local code = src:sub(s, e) .. "\nreturn showOverrideTooltip\n"

  local function guarded(build)
    local env = { pcall = pcall, error = error, showGSEButtonTooltip = build }
    local chunk
    if loadstring then
      chunk = assert(loadstring(code, "overridetooltip"))
      setfenv(chunk, env)
    else
      chunk = assert(load(code, "overridetooltip", "t", env))
    end
    return chunk()
  end

  it("a hover that comes back in from inside the build starts no second build", function()
    local builds, show = 0, nil
    show = guarded(function(btn)
      builds = builds + 1
      show(btn) -- what another addon's tooltip hook does
    end)
    show({})
    assert.are.equal(1, builds)
    show({})
    assert.are.equal(2, builds)
  end)

  it("a build that errors passes the error on and does not block the next", function()
    local builds, fail = 0, true
    local show = guarded(function()
      builds = builds + 1
      if fail then error("boom", 0) end
    end)
    local ok, err = pcall(show, {})
    assert.is_false(ok)
    assert.are.equal("boom", err)
    fail = false
    show({})
    assert.are.equal(2, builds)
  end)

  it("every caller goes through the guard", function()
    local direct = 0
    for _ in src:gmatch("\n%s+showGSEButtonTooltip%(") do direct = direct + 1 end
    assert.are.equal(0, direct)
    local viaGuard = 0
    for _ in src:gmatch("\n%s+showOverrideTooltip%(self%)") do viaGuard = viaGuard + 1 end
    assert.are.equal(2, viaGuard)
  end)
end)
