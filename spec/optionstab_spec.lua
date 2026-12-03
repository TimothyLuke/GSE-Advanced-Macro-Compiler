-- The Editor's Options tab opens WoW's Options at GSE's page. With Options
-- open already, behind the Editor, the click did nothing to see: the panel
-- was told to open, which it was. It is now brought forward. Opening, WoW
-- layers the panel itself, and GSE leaves that alone (GSE_Options,
-- GSE.OpenRegisteredOptionsPanel).
--
-- Read as text (line endings normalised): the file does not load here.
local function readSource(path)
  local fh = assert(io.open(path, "r"))
  local src = fh:read("*a")
  fh:close()
  return (src:gsub("\r\n", "\n"):gsub("\r", "\n"))
end

describe("the Editor's Options tab", function()
  local editor = readSource("GSE_GUI/Editor.lua")
  local compile = loadstring or load

  it("brings WoW's Options forward when it is open already, and only then", function()
    local list = assert(editor:match("\nlocal function editorTabList%(%)\n(.-)\nend\n"), "editorTabList not found")
    local body = assert(list:match('{ key = "options", icon = Statics%.Icons%.Options, text = L%["Options"%],\n'
      .. "            click = function%(%)\n(.-)\n            end },"), "the Options tab's click not found")
    local raised, opens = 0, true
    local panel = {
      shown = false,
      IsShown = function(self) return self.shown end,
      Raise = function() raised = raised + 1 end,
    }
    local env = setmetatable({
      _G = { SettingsPanel = panel },
      GSE = { OpenOptionsPanel = function() return opens end },
    }, { __index = _G })
    local click = assert(compile("return function()\n" .. body .. "\nend"))
    setfenv(click, env)
    click = click()

    click()
    assert.are.equal(0, raised, "not open: WoW opens and layers it")
    panel.shown = true
    click()
    assert.are.equal(1, raised, "open already: brought forward")
    opens = false
    click()
    assert.are.equal(1, raised, "Options would not open (in combat): nothing raised")
    opens = true
    env._G = {}
    click()
    assert.are.equal(1, raised, "a client with no Settings panel")
  end)
end)
