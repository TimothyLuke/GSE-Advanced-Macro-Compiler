-- The Configuration page's PvE | PvP columns stay side by side at the
-- window's smallest size (Larry, 2026-12-04: "adjust spacing so this doesnt
-- wrap at the windows smallest size").
--
-- They wrapped for two reasons. The narrowest a column could be was worked
-- out once, as the page was drawn, from the label and dropdown widths of that
-- moment: a page drawn wide kept those, and the window made narrow wrapped
-- PvP under PvE with room for both. And the labels were never narrower than
-- "Specialization/Class ID", which is on no column's row.
--
-- The editor's files cannot be loaded here: the sums are run from the source,
-- the wiring is read as text.
describe("the Configuration page's PvE and PvP columns", function()
  local fh = assert(io.open("GSE_GUI/Editor_Metadata.lua", "r"))
  local src = fh:read("*a"):gsub("\r\n", "\n"):gsub("\r", "\n")
  fh:close()
  local compile = loadstring or load

  local function number(name)
    -- In parentheses: assert hands back its message as well, and tonumber
    -- would take that as the base.
    return tonumber((assert(src:match("\nlocal " .. name .. " = (%d+)\n"), name .. " not found")))
  end
  local function fn(name, args)
    local body = assert(src:match("\nlocal function " .. name .. "%(" .. args .. "%)\n(.-)\nend\n"), name .. " not found")
    return body
  end

  local INDENT, MIN_DROPDOWN = number("METADATA_VERSION_ROW_INDENT"), number("MIN_COLUMN_DROPDOWN_WIDTH")
  local FULL_DROPDOWN = number("MAX_FIELD_WIDTH") + number("DROPDOWN_VISUAL_WIDTH_OFFSET")
  local GAP = number("METADATA_COLUMN_GAP")
  local prelude = "local METADATA_VERSION_ROW_INDENT, MIN_COLUMN_DROPDOWN_WIDTH, VERSION_DROPDOWN_FULL_WIDTH = ...\n"
  local labelWidth = assert(compile(prelude .. "return function(columnWidth, fullLabelWidth, minLabelWidth)\n"
    .. fn("versionLabelWidth", "columnWidth, fullLabelWidth, minLabelWidth") .. "\nend"))(INDENT, MIN_DROPDOWN, FULL_DROPDOWN)
  local columnMin = assert(compile(prelude .. "return function(minLabelWidth)\n"
    .. fn("versionColumnMinWidth", "minLabelWidth") .. "\nend"))(INDENT, MIN_DROPDOWN, FULL_DROPDOWN)
  local dropdownWidth = assert(compile(prelude .. "return function(columnWidth, labelWidth)\n"
    .. fn("columnDropdownWidth", "columnWidth, labelWidth") .. "\nend"))(INDENT, MIN_DROPDOWN, FULL_DROPDOWN)

  it("takes the width off the labels first, then off the dropdowns", function()
    local full, min = 170, 90
    -- Room for the full label and the full dropdown: both.
    local wide = INDENT + full + 8 + FULL_DROPDOWN + 40
    assert.are.equal(full, labelWidth(wide, full, min))
    assert.is_true(dropdownWidth(wide, full) >= FULL_DROPDOWN)
    -- Narrower: the dropdown keeps its full width, the label gives.
    local mid = INDENT + 120 + 8 + FULL_DROPDOWN
    assert.are.equal(120, labelWidth(mid, full, min))
    assert.are.equal(FULL_DROPDOWN, dropdownWidth(mid, 120))
    -- Narrower than the widest label allows: the label stops, the dropdown gives.
    local narrow = INDENT + min + 8 + 150
    assert.are.equal(min, labelWidth(narrow, full, min))
    assert.are.equal(150, dropdownWidth(narrow, min))
    -- At the narrowest a column can be, the dropdown is at its narrowest.
    assert.are.equal(MIN_DROPDOWN, dropdownWidth(columnMin(min), labelWidth(columnMin(min), full, min)))
  end)

  it("fits both columns in the page at the window's smallest size", function()
    -- The page is never narrower than this (Editor_Tree.lua), less the
    -- paddings each side the page's rows are inside.
    local tree = assert(io.open("GSE_GUI/Editor_Tree.lua", "r"))
    local treeSrc = tree:read("*a")
    tree:close()
    local smallest = tonumber(assert(treeSrc:match("local configContentWidth = math%.max%((%d+),")))
    local padding = tonumber(assert(src:match("CONFIG_CONTENT_LEFT_PADDING = GSE%.GUI%.CONTENT_PADDING and %(GSE%.GUI%.CONTENT_PADDING %+ 10%) or (%d+)")))
    local row = smallest - 2 * padding
    -- The widest label the two columns can have and still sit side by side.
    local half = math.floor((row - GAP) / 2)
    local widestLabelThatFits = half - INDENT - 8 - MIN_DROPDOWN
    -- The columns' own labels are short ("Delves/Scenarios" is the longest);
    -- "Specialization/Class ID", which the columns were sized by, did not fit.
    assert.is_true(widestLabelThatFits >= 110, "room for a label of " .. widestLabelThatFits)
    assert.is_true(2 * columnMin(widestLabelThatFits) + GAP <= row)
  end)

  it("is worked out from the columns' own labels, each time the row is split", function()
    local min = fn("versionLabelMinWidth", "")
    assert.truthy(min:find("for _, cfg in ipairs(pveVersionConfigs) do texts[#texts + 1] = cfg.label end", 1, true))
    assert.truthy(min:find("for _, cfg in ipairs(pvpVersionConfigs) do texts[#texts + 1] = cfg.label end", 1, true))
    assert.is_nil(min:find("Specialization", 1, true), "a label that is on no column's row")
    -- Both pages: a sequence's, and a macro's or variable's.
    local _, sequencePage = src:gsub("addVersionColumns%(container, pveColumn, pvpColumn, versionColumnMinWidth%(minLabelWidth%), function%(width%)\n"
      .. "        local rowLabelWidth = versionLabelWidth%(width, labelWidth, minLabelWidth%)\n"
      .. "        fitVersionLabels%(versionRows, rowLabelWidth%)\n"
      .. "        local ddWidth = columnDropdownWidth%(width, rowLabelWidth%)\n", "")
    assert.are.equal(1, sequencePage)
    local _, elementPage = src:gsub("addVersionColumns%(container, columns%[1%], columns%[2%], minWidth, function%(width%)\n"
      .. "        local rowLabelWidth = versionLabelWidth%(width, labelWidth, minLabelWidth%)\n"
      .. "        fitVersionLabels%(versionRows, rowLabelWidth%)\n"
      .. "        local ddWidth = columnDropdownWidth%(width, rowLabelWidth%)\n", "")
    assert.are.equal(1, elementPage)
    assert.truthy(src:find("    local minWidth = versionColumnMinWidth(minLabelWidth)\n", 1, true))
    -- Every row of both columns is fitted.
    local _, rows = src:gsub("versionRows%[#versionRows %+ 1%] = row\n", "")
    assert.are.equal(2, rows)
  end)
end)
