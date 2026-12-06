-- An override's proc glow and assisted highlight are frames of GSE's own.
--
-- Blizzard's alert manager and assisted-highlight call, run from an addon,
-- leave the button's alert state and frames written by that addon. Blizzard's
-- own button Update reads them, and every button updated after it in the same
-- pass has its protected SetAttribute blocked in combat (#2297). The same goes
-- for running a Blizzard-made button's Update from GSE. So: GSE's own frames,
-- from Blizzard's templates, kept in GSE's tables with nothing written on the
-- button; and no Update call on a frame Blizzard made.
local function readSource(path)
  local fh = assert(io.open(path, "r"))
  local src = fh:read("*a")
  fh:close()
  return (src:gsub("\r\n", "\n"):gsub("\r", "\n"))
end

local function between(src, startText, endText)
  local s = src:find(startText, 1, true)
  assert(s, "start not found: " .. startText)
  local e = src:find(endText, s, true)
  assert(e, "end not found: " .. endText)
  return src:sub(s, e - 1)
end

local function compile(code, name, env)
  if loadstring then
    local chunk = assert(loadstring(code, name))
    setfenv(chunk, env)
    return chunk
  end
  return assert(load(code, name, "t", env))
end

local events = readSource("GSE/API/Events.lua")

-- The file with its comments taken out, so a call named in a comment is not a call.
local function codeOnly(src)
  local lines = {}
  for line in (src .. "\n"):gmatch("(.-)\n") do
    lines[#lines + 1] = (line:gsub("%-%-.*$", ""))
  end
  return table.concat(lines, "\n")
end

local function fakeAnim()
  local anim = { played = 0, stopped = 0 }
  function anim:Play() self.played = self.played + 1 end
  function anim:Stop() self.stopped = self.stopped + 1 end
  return anim
end

local function fakeFrame(template, parent)
  local frame = { template = template, parent = parent, shown = false, ProcStartAnim = fakeAnim() }
  frame.Flipbook = { Anim = fakeAnim() }
  function frame.Flipbook:SetSize(w, h) self.size = { w, h } end
  function frame:SetSize(w, h) self.size = { w, h } end
  function frame:SetPoint(...) self.point = { ... } end
  function frame:SetFrameLevel(level) self.level = level end
  function frame:Show() self.shown = true end
  function frame:Hide() self.shown = false end
  return frame
end

local function fakeButton(width, height)
  local button = {}
  function button:GetSize() return width, height end
  function button:GetWidth() return width end
  return button
end

-- What the button holds, to show nothing is written on it.
local function keys(tbl)
  local out = {}
  for key in pairs(tbl) do out[#out + 1] = tostring(key) end
  table.sort(out)
  return table.concat(out, ",")
end

local function loadFrames(hasTemplate, mainBar)
  local made = {}
  local env = {
    setmetatable = setmetatable, pcall = pcall, error = error,
    _G = { MainActionBar = mainBar },
    CreateFrame = function(_, _, parent, template)
      made[#made + 1] = template
      if not hasTemplate then error("Couldn't find inherited node: " .. template) end
      return fakeFrame(template, parent)
    end,
  }
  local alertCode = between(events, "local overrideAlertFrames = ", "-- The proc glow's art")
  local assistCode = between(events, "local overrideAssistFrames = ", "local function applyOverrideAssist")
  compile(alertCode .. "\nshow, hide, alertFrame = showOverrideAlert, hideOverrideAlert, overrideAlertFrame\n"
    .. assistCode .. "\nassistFrame = overrideAssistFrame\n", "overrideglow", env)()
  return env, made
end

describe("an override's proc glow", function()
  it("is GSE's own frame from the bar's alert template, sized as the bar's", function()
    local env, made = loadFrames(true)
    local button = fakeButton(45, 40)
    local before = keys(button)
    env.show(button)
    local frame = env.alertFrame(button)
    assert.are.same({ "ActionButtonSpellAlertTemplate" }, made)
    assert.are.equal(button, frame.parent)
    assert.is_true(frame.shown)
    assert.are.equal(1, frame.ProcStartAnim.played)
    assert.are.same({ 45 * 1.4, 40 * 1.4 }, frame.size)
    assert.are.equal(before, keys(button))
  end)

  it("is made once and comes down again", function()
    local env, made = loadFrames(true)
    local button = fakeButton(45, 45)
    env.show(button)
    env.hide(button)
    local frame = env.alertFrame(button)
    assert.is_false(frame.shown)
    assert.are.equal(1, frame.ProcStartAnim.stopped)
    env.show(button)
    assert.are.equal(1, #made)
    assert.is_true(frame.shown)
  end)

  it("taking down a glow that was never shown makes nothing", function()
    local env, made = loadFrames(true)
    env.hide(fakeButton(45, 45))
    assert.are.equal(0, #made)
  end)

  it("does nothing, once, on a client with no alert template", function()
    local env, made = loadFrames(false)
    local button = fakeButton(45, 45)
    env.show(button)
    env.show(button)
    env.hide(button)
    assert.is_nil(env.alertFrame(button))
    assert.are.equal(1, #made)
  end)
end)

describe("an override's assisted highlight", function()
  it("is GSE's own frame from Blizzard's template, in proportion to the button", function()
    local bar = {}
    function bar:GetEndCapsFrameLevel() return 9 end
    local env, made = loadFrames(true, bar)
    local button = fakeButton(36, 36)
    local before = keys(button)
    local frame = env.assistFrame(button, true)
    assert.are.same({ "ActionBarButtonAssistedCombatHighlightTemplate" }, made)
    assert.are.equal(button, frame.parent)
    assert.are.equal(8, frame.level)
    assert.are.same({ 36 * 66 / 45, 36 * 66 / 45 }, frame.Flipbook.size)
    assert.are.equal(before, keys(button))
    assert.are.equal(frame, env.assistFrame(button, true))
    assert.are.equal(1, #made)
  end)

  it("is not made until it is shown, and not at all with no template", function()
    local env, made = loadFrames(true)
    assert.is_nil(env.assistFrame(fakeButton(45, 45)))
    assert.are.equal(0, #made)
    local none, madeNone = loadFrames(false)
    assert.is_nil(none.assistFrame(fakeButton(45, 45), true))
    assert.are.equal(1, #madeNone)
  end)
end)

describe("GSE's action bar code", function()
  local code = codeOnly(events)

  it("never calls Blizzard's alert manager or its assisted-highlight setter", function()
    assert.is_nil(code:find("ShowAlert", 1, true))
    assert.is_nil(code:find("HideAlert", 1, true))
    assert.is_nil(code:find("SetAssistedHighlightFrameShown", 1, true))
    assert.is_nil(code:find(".SpellActivationAlert", 1, true))
    assert.is_nil(code:find(".AssistedCombatHighlightFrame", 1, true))
  end)

  it("never runs the Update of a frame Blizzard made", function()
    local count = 0
    for _ in code:gmatch("button%.Update, button%)") do count = count + 1 end
    assert.are.equal(1, count)
    local guarded = between(code, "local blizzardMade = ", "local icon = button.icon")
    assert.is_truthy(guarded:find("if not blizzardMade then", 1, true))
    assert.is_truthy(guarded:find("pcall(button.Update, button)", 1, true))
    assert.is_truthy(guarded:find("pcall(ActionButton_Update, button)", 1, true))
    for _ in code:gmatch("pcall%(ActionButton_Update") do count = count + 1 end
    assert.are.equal(2, count)
  end)
end)
