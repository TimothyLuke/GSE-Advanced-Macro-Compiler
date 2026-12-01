-- The Configuration page's drag icon (Larry, 2026-11-29): right of the
-- Sequence Name and Author boxes, a square as tall as the two boxes together.
-- It used to fill a slot under the PvP versions.
--
-- The editor's files cannot be loaded here, so this reads the pieces as text.
describe("the Configuration page's drag icon", function()
  local fh = assert(io.open("GSE_GUI/Editor_Metadata.lua", "r"))
  local src = fh:read("*a"):gsub("\r\n", "\n"):gsub("\r", "\n")
  fh:close()

  local function body(startText, endText)
    local s = assert(src:find(startText, 1, true), startText .. " not found")
    return src:sub(s, assert(src:find(endText, s, true), "end of " .. startText .. " not found"))
  end

  it("runs from the top of the name box to the bottom of the author box, right of them", function()
    local place = body("local function placeSequenceDragIcon(editframe, nameBox, authorBox)", "\nend\n")
    assert.truthy(place:find('sequenceDragArea:SetPoint("TOPLEFT", nameBox, "TOPRIGHT", HEADER_ICON_GAP, 0)', 1, true))
    assert.truthy(place:find('sequenceDragArea:SetPoint("BOTTOMLEFT", authorBox, "BOTTOMRIGHT", HEADER_ICON_GAP, 0)', 1, true))
    assert.truthy(place:find('sequenceDragIcon:SetPoint("TOPLEFT", sequenceDragArea, "TOPLEFT", 0, 0)', 1, true))
    -- A square of that height.
    assert.truthy(src:find("sequenceDragArea:SetScript(\"OnSizeChanged\", function(_, _, h) fitIcon(sequenceDragIcon, h) end)", 1, true))
  end)

  it("has its room kept in both rows, which centre with it and never wrap", function()
    local page = body("GUIDrawMetadataEditor = function(editframe, container)", "\nend\n")
    assert.truthy(page:find("row.flowNoWrap = true", 1, true))
    assert.truthy(page:find("room:SetWidth(iconRoom - HEADER_FLOW_GAP)", 1, true))
    assert.truthy(page:find("placeSequenceDragIcon(editframe, nameBox.editbox, authorBox.editbox)", 1, true))
    -- A narrow page takes the width off the boxes.
    assert.truthy(page:find("math.min(HEADER_FIELD_WIDTH, pageWidth - labelWidth - HEADER_FLOW_GAP - iconRoom)", 1, true))
  end)

  it("has no slot under the PvP versions any more", function()
    assert.is_nil(src:find("dragSlot", 1, true))
    assert.is_nil(src:find("DRAG_SLOT_MIN_HEIGHT", 1, true))
    assert.is_nil(src:find("centreSequenceDragIcon", 1, true))
  end)
end)
