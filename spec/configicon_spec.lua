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

  -- Larry, 2026-12-04: "move the Drag me to the right side of the icon
  -- stacked": Drag over Me, each centred on the other.
  it("has its badge right of it, two centred lines, with room kept for it in the rows", function()
    assert.truthy(src:find('badge.text:SetJustifyH("CENTER")\n        badge.text:SetText(L["Drag\\nMe"])\n', 1, true))
    local place = body("local function placeSequenceDragIcon(editframe, nameBox, authorBox)", "\nend\n")
    assert.truthy(place:find('badge:SetPoint("LEFT", sequenceDragIcon, "RIGHT", DRAG_BADGE_GAP, 0)', 1, true))
    assert.is_nil(place:find('"BOTTOM"', 1, true) and place:find('badge:SetPoint("TOP"', 1, true), "not under the icon")
    -- As wide as its wider line: the two are measured apart.
    assert.truthy(place:find("badge:SetSize(dragBadgeTextWidth() + DRAG_BADGE_PAD_X * 2,", 1, true))
    local width = body("local function dragBadgeTextWidth()", "\nend\n")
    assert.truthy(width:find('for line in string.gmatch(L["Drag\\nMe"], "[^\\n]+") do', 1, true))
    -- Larry, 2026-12-04: "increase Text Size to size of a button text".
    -- A button's text is GameFontNormal (UIPanelButtonTemplate's NormalFont).
    assert.truthy(src:find("\nlocal DRAG_BADGE_FONT = GameFontNormal\n", 1, true))
    assert.truthy(width:find("return widestText(DRAG_BADGE_FONT, lines)", 1, true), "measured in the font it is drawn in")
    assert.truthy(place:find("badge.text:SetFont(DRAG_BADGE_FONT:GetFont())", 1, true))
    assert.truthy(src:find('badge.text = badge:CreateFontString(nil, "OVERLAY", "GameFontNormal")\n', 1, true))
    local icon = body("local function attachSequenceDragIcon(editframe, hostRow)", "\nend\n")
    assert.is_nil(icon:find("GameFontNormalSmall:GetFont()", 1, true), "hover and leave use the badge's font too")
    -- The rows keep its room, so they stay centred and a narrow page takes
    -- the width off the boxes.
    local page = body("GUIDrawMetadataEditor = function(editframe, container)", "\nend\n")
    assert.truthy(page:find("local iconRoom = HEADER_ICON_GAP + HEADER_ICON_SIZE + dragBadgeRoom()", 1, true))
    local notes = assert(io.open("GSE/Localization/ModL_enUS.lua", "r"))
    local text = notes:read("*a"):gsub("\r\n", "\n")
    notes:close()
    assert.truthy(text:find('\nL["Drag\\nMe"] = true\n', 1, true))
    assert.is_nil(text:find("DRAG ME!", 1, true), "the old one-line text")
  end)

  it("has no slot under the PvP versions any more", function()
    assert.is_nil(src:find("dragSlot", 1, true))
    assert.is_nil(src:find("DRAG_SLOT_MIN_HEIGHT", 1, true))
    assert.is_nil(src:find("centreSequenceDragIcon", 1, true))
  end)
end)
