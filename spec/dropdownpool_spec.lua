-- A dropdown from the widget pool comes out as it was built (Larry,
-- 2026-11-29). The Export window's third dropdown showed no label, sat off its
-- row, listed the sequences and macros of earlier opens beside its variables,
-- and several dropdowns across the addon showed their text centred.
--
-- One cause: the pool keeps the fields a widget is built with (list, order,
-- multiselect...) and cannot see what was done to its frames (label hidden by
-- the compact style, text centred by the Button Bindings rows), and the
-- dropdown had no reset of its own. So the next user of the widget got all of
-- it.
--
-- The GUI files cannot be loaded here, so this reads the pieces as text.
describe("a pooled dropdown", function()
  local function readSource(path)
    local fh = assert(io.open(path, "r"))
    local src = fh:read("*a")
    fh:close()
    return (src:gsub("\r\n", "\n"):gsub("\r", "\n"))
  end
  local native = readSource("GSE_GUI/NativeUI.lua")

  -- createDropdown, and inside it the reset the pool runs.
  local function dropdownSource()
    local s = assert(native:find("local function createDropdown()", 1, true), "createDropdown not found")
    local e = assert(native:find("\nlocal function createComboBox()", s, true), "end of createDropdown not found")
    return native:sub(s, e)
  end
  local function resetSource()
    local dropdown = dropdownSource()
    local s = assert(dropdown:find("widget.__gseResetState = function()", 1, true), "the dropdown has no pool reset")
    local e = assert(dropdown:find("\n    end\n", s, true), "end of the reset not found")
    return dropdown:sub(s, e)
  end

  it("is reset by the pool on release and on reuse", function()
    -- The pool's own hook: both call sites run a widget's __gseResetState.
    local _, calls = native:gsub("__gseResetState then pcall%(", "")
    assert.are.equal(2, calls)
  end)

  it("comes out with no items of its last use", function()
    local reset = resetSource()
    assert.truthy(reset:find("widget.list, widget.order = {}, {}", 1, true))
    assert.truthy(reset:find("widget.disabledItems, widget.buttonTextMap = {}, {}", 1, true))
    assert.truthy(reset:find("widget.value = nil", 1, true))
    assert.truthy(reset:find("widget.multiselect = false", 1, true))
  end)

  it("comes out with its label showing, opening the menu it was built with", function()
    local reset = resetSource()
    assert.truthy(reset:find("hideDropdownList()", 1, true))
    assert.truthy(reset:find("widget.useDropdownList = false", 1, true))
    -- compact = false: the label shows and the box sits under it.
    assert.truthy(reset:find("if not applyNativeDropdownStyle(false) then applyDropdownStyle(false) end", 1, true))
    assert.truthy(reset:find("widget.height, widget.explicitHeight = nil, nil", 1, true))
    assert.truthy(reset:find("widget:SetDisabled(false)", 1, true))
  end)

  it("comes out with its text on the left, on either kind of box", function()
    local reset = resetSource()
    assert.truthy(reset:find('UIDropDownMenu_JustifyText(widget.nativeDropdown, "LEFT")', 1, true))
    assert.truthy(reset:find("pinButtonTextLeft()", 1, true))
    local dropdown = dropdownSource()
    local s = assert(dropdown:find("local function pinButtonTextLeft()", 1, true))
    local pin = dropdown:sub(s, assert(dropdown:find("\n    end\n", s, true)))
    assert.truthy(pin:find('text:SetJustifyH("LEFT")', 1, true))
  end)

  it("a combo box keeps the list it is built with", function()
    assert.truthy(resetSource():find("widget:SetMaxVisibleItems(widget.builtMaxVisibleItems)", 1, true))
    local s = assert(native:find("local function createComboBox()", 1, true))
    local combo = native:sub(s, assert(native:find("\nlocal function createTabGroup()", s, true)))
    assert.truthy(combo:find("widget.builtMaxVisibleItems = 20", 1, true))
  end)

  -- The guard: dropdown text is left justified everywhere. Nothing outside the
  -- widget sets a dropdown's justification, and the widget only sets LEFT.
  it("no file centres a dropdown's text", function()
    local files = {
      "GSE_GUI/Editor.lua", "GSE_GUI/Editor_Keybind.lua", "GSE_GUI/Editor_Macro.lua",
      "GSE_GUI/Editor_Metadata.lua", "GSE_GUI/Editor_Tree.lua", "GSE_GUI/Editor_Variable.lua",
      "GSE_GUI/Export.lua", "GSE_GUI/Import.lua", "GSE_GUI/MacroCompare.lua",
      "GSE_GUI/Transmission.lua", "GSE_GUI/Skin.lua", "GSE_Options/Options.lua",
    }
    for _, path in ipairs(files) do
      assert.is_nil(readSource(path):find("UIDropDownMenu_JustifyText", 1, true), path .. " justifies a dropdown itself")
    end
    for justification in native:gmatch('UIDropDownMenu_JustifyText%([^,]+, "(%u+)"') do
      assert.are.equal("LEFT", justification)
    end
    -- The Button Bindings rows centred theirs by hand on the widget's own
    -- button as well.
    assert.is_nil(readSource("GSE_GUI/Editor_Keybind.lua"):find("sequenceText", 1, true))
  end)

  it("the Export window's Variables dropdown opens GSE's own list, as the two beside it", function()
    local export = readSource("GSE_GUI/Export.lua")
    for _, name in ipairs({ "SequenceDropDown", "MacroDropDown", "VariableDropDown" }) do
      assert.truthy(export:find("if " .. name .. ".SetMaxVisibleItems then " .. name .. ":SetMaxVisibleItems(20) end", 1, true),
        name .. " opens Blizzard's menu, which is under the Export window")
    end
  end)
end)
