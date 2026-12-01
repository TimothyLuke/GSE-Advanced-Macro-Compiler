-- An editor is two windows: the main window and, docked on its left, the tree
-- panel. WoW brings forward only the window that was clicked, and a click on
-- anything inside a window -- a box, a button, the pane, a tab -- never
-- reaches the window's own OnMouseDown. So a click on the Editor left its
-- tree behind whatever lay over them (WoW's Options), and the tree's in/out
-- arrow, which was drawn one strata up, showed through that window.
--
-- What draws over what between the two windows is not their frame levels.
-- Measured in game (WoW Forever, 2026-12-01): with the arrow hidden under the
-- tree's edge and with it showing, the levels read the same -- window 1, tree
-- panel 2, the tree's highest piece 511, the window's 532, the arrow 603. WoW
-- draws each window whole, in the order they were last brought forward.
--
-- Read as text (line endings normalised): neither file loads here.
local function readSource(path)
  local fh = assert(io.open(path, "r"))
  local src = fh:read("*a")
  fh:close()
  return (src:gsub("\r\n", "\n"):gsub("\r", "\n"))
end

describe("an editor's window and its tree come forward together", function()
  local editor = readSource("GSE_GUI/Editor.lua")
  local native = readSource("GSE_GUI/NativeUI.lua")
  local compile = loadstring or load

  it("finds the editor a click landed in, from whatever is under the mouse", function()
    local body = assert(editor:match("\nlocal function editorUnderMouse%(%)\n(.-)\nend\n"), "editorUnderMouse not found")
    local function frame(parent, forbidden)
      return { GetParent = function() return parent end, IsForbidden = function() return forbidden == true end }
    end
    local window, tree = frame(nil), frame(nil)
    local editframe = { frame = window, treeContainer = { navWindowFrame = tree } }
    local other = frame(nil)
    local under
    local env = setmetatable({
      GSE = { GUI = { editors = { editframe } } },
      _G = { GetMouseFoci = function() return { under } end },
    }, { __index = _G })
    local find = assert(compile("return function()\n" .. body .. "\nend"))
    setfenv(find, env)
    find = find()
    under = frame(frame(frame(window)))
    assert.are.equal(editframe, find(), "a box three deep in the window")
    under = window
    assert.are.equal(editframe, find(), "the window itself")
    under = frame(tree)
    assert.are.equal(editframe, find(), "a row of its tree")
    under = frame(other)
    assert.is_nil(find(), "another window lying over it")
    under = frame(window, true)
    assert.is_nil(find(), "a frame GSE may not read")
    under = nil
    assert.is_nil(find(), "nothing under the mouse")
    env._G = { GetMouseFocus = function() return frame(window) end }
    assert.are.equal(editframe, find(), "a client with the older call")
  end)

  it("hears the click for the whole screen, and sets the order again after WoW's own", function()
    -- An event a client does not have is an error to register.
    assert.truthy(editor:find('if pcall(watcher.RegisterEvent, watcher, "GLOBAL_MOUSE_DOWN") then\n', 1, true))
    -- Now, and again in the frame's update: WoW brings the clicked window
    -- forward itself after the event, which left a clicked tree over its
    -- window and the arrow.
    assert.truthy(editor:find("            SetActiveEditor(editframe)\n"
      .. "            clicked = editframe\n"
      .. '            self:SetScript("OnUpdate", settle)\n', 1, true))
    assert.truthy(editor:find('            self:SetScript("OnUpdate", nil)\n'
      .. "            local editframe = clicked\n"
      .. "            clicked = nil\n"
      .. "            if editframe and editframe.frame:IsShown() then SetActiveEditor(editframe) end\n", 1, true))
  end)

  it("brings both forward on a tab's click, and the window last over a docked tree", function()
    assert.truthy(editor:find("        SetActiveEditor(editframe)\n        def.click(editframe)\n", 1, true))
    assert.truthy(editor:find("    if tree and tree:IsShown() and not tree.GSESideDetached and editframe.frame.Raise then\n"
      .. "        editframe.frame:Raise()\n", 1, true))
  end)

  -- The arrow is its window's child in the window's strata: under whatever is
  -- over the Editor. The docked tree's edge lies over the arrow's place, so
  -- the tree is brought forward under its window whenever it is opened. A
  -- floating tree stays over the window, as it was.
  it("keeps the tree's arrow in its window, and the docked tree under that window", function()
    local body = assert(native:match("\n    local function windowOverTree%(%)\n(.-)\n    end\n"), "windowOverTree not found")
    local raised = {}
    local nav = { shown = true, winShown = true }
    local navWindow = {
      IsShown = function() return nav.shown end,
      Raise = function() raised[#raised + 1] = "tree" end,
    }
    local win = {
      IsShown = function() return nav.winShown end,
      Raise = function() raised[#raised + 1] = "window" end,
    }
    local run = assert(compile("local navWindow, getEditorFrame, frame = ...\nreturn function()\n" .. body .. "\nend"))(
      navWindow, function() return win end, nil)
    run()
    assert.are.same({ "tree", "window" }, raised, "docked: the window is brought forward last")
    raised = {}
    navWindow.GSESideDetached = true
    run()
    assert.are.same({}, raised, "floating: left as it is, over the window")
    navWindow.GSESideDetached = false
    nav.shown = false
    run()
    assert.are.same({}, raised, "the tree hidden")
    nav.shown, nav.winShown = true, false
    run()
    assert.are.same({}, raised, "the window hidden")

    assert.is_nil(native:find("STRATA_ABOVE", 1, true), "no strata above the window's")
    local sync = assert(native:match("\n    local function syncChevronStrata%(%)\n(.-)\n    end\n"))
    assert.truthy(sync:find("chevronFrame:SetParent(win)", 1, true))
    assert.truthy(sync:find("chevronFrame:SetFrameStrata(s)", 1, true))
    assert.is_nil(sync:find("SetParent(UIParent)", 1, true))
    -- When: the tree opened by its arrow (now, and once it is up), and shown
    -- by anything else.
    assert.truthy(native:find("        windowOverTree()\n        C_Timer.After(0, windowOverTree)\n", 1, true))
    assert.truthy(native:find('    navWindow:HookScript("OnShow", function()\n'
      .. "        syncChevronStrata()\n"
      .. "        windowOverTree()\n", 1, true))
    -- The tree stays a window that comes forward, docked too: turned off for
    -- a docked tree, a click on the main window left the tree behind WoW's
    -- Options.
    assert.is_nil(native:find("navWindow:SetToplevel(false)", 1, true))
  end)
end)
