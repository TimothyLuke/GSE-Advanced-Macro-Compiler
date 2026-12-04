local _, ns = ...
ns.deferred = ns.deferred or {}

local function setup()
local GSE = ns.GSE
local Statics = GSE.Static
local UI = GSE.UI
local L = GSE.L

if GSE.isEmpty(GSE.GUI) then GSE.GUI = {} end

local MIN_FIELD_WIDTH = 160
local CONFIG_CONTENT_LEFT_PADDING = GSE.GUI.CONTENT_PADDING and (GSE.GUI.CONTENT_PADDING + 10) or 30
local MAX_FIELD_WIDTH = 190
local DROPDOWN_VISUAL_WIDTH_OFFSET = 15
local INLINE_ROW_HEIGHT = 30
local INLINE_CONTROL_Y_OFFSET = 2
local METADATA_LABEL_WIDTH = 130
local METADATA_SINGLE_COLUMN_LABEL_WIDTH = 170
local METADATA_VERSION_ROW_INDENT = 10
local FIELD_SPACER = 30
local FORM_SIDE_PADDING = 24
local FIELD_COLUMN_EXTRA_WIDTH = 12
local CENTER_COLUMN_HALF_GAP = 5
local METADATA_SECTION_GAP = 8
local METADATA_HEADER_HEIGHT = 24
-- Three rows: box chrome 24 (scroll inset 14 top, 10 bottom, measured) + data
-- top padding 12 + 3 x 16-high rows + 2 bottom padding. Scrolls beyond that;
-- the same height as the macro and variable pages' Used by Sequences box.
local DEPENDENCY_WINDOW_HEIGHT = 86
local DEPENDENCY_NAME_WIDTH = 190
local DEPENDENCY_TYPE_WIDTH = 45
local DEPENDENCY_AUTHOR_WIDTH = 170
local DEPENDENCY_DATE_WIDTH = 130
local DEPENDENCY_DATE_LEFT_OFFSET = 25
local DEPENDENCY_COLUMN_GAP_WIDTH = 8
local DEPENDENCY_TABLE_LEFT = 10
local DEPENDENCY_HEADER_TOP = -4
local DEPENDENCY_HEADER_HEIGHT = 15
-- Must clear the header band drawn on the box frame (DEPENDENCY_HEADER_TOP 4
-- + DEPENDENCY_HEADER_HEIGHT 15) -- at 8 the first row overlapped the column
-- titles. The scroll content already starts inset below the frame top, so the
-- padding needed here is less than the band's full 19.
local DEPENDENCY_DATA_TOP_PADDING = 12
-- The header block (Author / Help Link / Notes): label beside a fixed box.
local HEADER_ROW_HEIGHT = 26
local HEADER_LABEL_WIDTH = 70
local HEADER_FIELD_WIDTH = 360
-- The drag icon stands right of the Sequence Name and Author boxes, a square
-- as tall as the two together: two rows and the gap between them, less what a
-- row keeps clear above and below its box. Its real size comes off the boxes
-- (placeSequenceDragIcon); this is the room the rows keep for it.
local HEADER_ROW_GAP = 2
local HEADER_FLOW_GAP = 6
local HEADER_ICON_SIZE = 2 * HEADER_ROW_HEIGHT + HEADER_ROW_GAP - 4
local HEADER_ICON_GAP = 12
-- Narrowest the two boxes shrink to on a page too narrow for them and the icon.
local HEADER_FIELD_MIN_WIDTH = 200
-- Gap between the two columns (Specialization / Disable Sequence, PvE / PvP).
local METADATA_COLUMN_GAP = 24
-- Narrowest a version dropdown may shrink to keep PvE and PvP side by side.
local MIN_COLUMN_DROPDOWN_WIDTH = 130
local NOTES_HELP_LINES = 19
-- Height of the read-only rendered notes panel. Matched to the editable box it
-- stands in for -- NativeUI's SetNumLines(n) is n * 16 + frameContentTop(28) --
-- so the tab keeps the same shape whether the sequence carries website notes
-- or locally typed help.
local NOTES_RENDERED_HEIGHT = (NOTES_HELP_LINES * 16) + 28
local NOTES_RENDERED_SIDE_ALLOWANCE = 60
-- Grey (WoW's "poor" quality colour) for the read-only hint beside the heading,
-- so it reads as a state note and not as part of the author's own text.
local NOTES_READONLY_HINT_COLOUR = "|cFF9D9D9D"

local GUIDrawMetadataEditor

local function T(key)
    local value = L[key]
    if value == nil or value == true then return key end
    return value
end

local function inlineFieldRow(labelText, control, labelWidth)
    local row = UI:Create("SimpleGroup")
    row:SetLayout("Flow")
    row:SetFullWidth(true)
    row:SetHeight(INLINE_ROW_HEIGHT)
    if row.SetFlowGap then row:SetFlowGap(8) end
    if row.SetFlowPadding then row:SetFlowPadding(0, 0, 0, 0) end

    local label = UI:Create("Label")
    label:SetText(labelText)
    label:SetWidth(labelWidth or METADATA_LABEL_WIDTH)
    row:AddChild(label)
    if control.SetFlowOffset then control:SetFlowOffset(0, INLINE_CONTROL_Y_OFFSET) end
    row:AddChild(control)
    return row
end

local function versionValue(metadata, key)
    local value = metadata and metadata[key]
    if GSE.isEmpty(value) then value = metadata and metadata.Default or 1 end
    return tostring(value)
end

local function metadataContentWidth(editframe, container)
    local width = editframe and editframe.metadataContentWidth or 0
    if width <= 0 then
        width = container and container.frame and container.frame.GetWidth and container.frame:GetWidth() or 0
    end
    if width <= 0 and editframe then
        local treeWidth = editframe.treeContainer and editframe.treeContainer.GetTreeWidth and editframe.treeContainer:GetTreeWidth() or 0
        width = (editframe.Width or 700) - treeWidth - 72
    end

    return width
end

local function formFieldWidth(editframe, container)
    local width = metadataContentWidth(editframe, container)
    local available = math.floor((width - FIELD_SPACER - FORM_SIDE_PADDING) / 2)
    local centerAligned = math.floor(width / 2) - CENTER_COLUMN_HALF_GAP - METADATA_LABEL_WIDTH - 8
    return math.min(MAX_FIELD_WIDTH, math.max(MIN_FIELD_WIDTH, math.min(available, centerAligned)))
end

local function disableTextWrap(widget)
    local fontString = widget and (widget.text or widget.label)
    if fontString and fontString.SetWordWrap then fontString:SetWordWrap(false) end
end

local function addDependencyLine(container, text)
    local label = UI:Create("Label")
    label:SetFullWidth(true)
    if label.SetColor then label:SetColor(1, 1, 1, 1) end
    disableTextWrap(label)
    label:SetText(text)
    container:AddChild(label)
end

local function dependencyColumnLabel(text, width, justify)
    local label = UI:Create("Label")
    label:SetText(text or "")
    label:SetWidth(width)
    if label.SetHeight then label:SetHeight(16) end
    if label.SetColor then label:SetColor(1, 1, 1, 1) end
    if label.SetJustifyH then label:SetJustifyH(justify or "LEFT") end
    disableTextWrap(label)
    return label
end

local function trimDependencyColon(text)
    return tostring(text or ""):gsub(":%s*$", "")
end

local function formatDependencyTimestamp(timestamp)
    if GSE.isEmpty(timestamp) or not GSE.DecodeTimeStamp then return "" end
    local ok, updated = pcall(GSE.DecodeTimeStamp, tostring(timestamp))
    if not ok or type(updated) ~= "table" then return "" end
    return updated.month .. "/" .. updated.day .. "/" .. updated.year .. " " .. updated.hour .. ":" .. updated.minute
end

GSE.GUI.FormatDependencyTimestamp = formatDependencyTimestamp

local function storedVariableInfo(name)
    if GSE.isEmpty(GSE.Store("variable")) or GSE.isEmpty(GSE.Store("variable")[name]) then return nil end

    local stored = GSE.Store("variable")[name]
    if type(stored) == "table" then return stored end
    if not GSE.DecodeMessage then return nil end

    local ok, success, decoded = pcall(function() return GSE.DecodeMessage(stored) end)
    if ok and success and type(decoded) == "table" then return decoded end
    return nil
end

local function isStoredMacroNode(node)
    return GSE.IsStoredMacroNode(node)
end

local function currentCharacterMacroBucket()
    return GSE.CharacterMacroBucketKey and GSE.CharacterMacroBucketKey() or nil
end

local function storedMacroInfo(name)
    if GSE.isEmpty(GSE.Store("macro")) then return nil end
    if isStoredMacroNode(GSE.Store("macro")[name]) then return GSE.Store("macro")[name] end

    local currentBucket = currentCharacterMacroBucket()
    if currentBucket and type(GSE.Store("macro")[currentBucket]) == "table" and isStoredMacroNode(GSE.Store("macro")[currentBucket][name]) then
        return GSE.Store("macro")[currentBucket][name]
    end

    for _, bucket in pairs(GSE.Store("macro")) do
        if type(bucket) == "table" and isStoredMacroNode(bucket[name]) then
            return bucket[name]
        end
    end
    return nil
end

local function addDependencyRow(container, name, dependencyType, author, updated, hideAuthor, hideType)
    local row = UI:Create("SimpleGroup")
    row:SetLayout("Flow")
    row:SetFullWidth(true)
    -- 16 fits the single line of GameFont text; 22 + list gap read as
    -- double-spaced rows.
    row:SetHeight(16)
    if row.SetFlowPadding then row:SetFlowPadding(0, 0, 0, 0) end
    if row.SetFlowGap then row:SetFlowGap(DEPENDENCY_COLUMN_GAP_WIDTH) end
    if row.SetFlowVAlign then row:SetFlowVAlign("MIDDLE") end
    row:AddChild(dependencyColumnLabel(name, DEPENDENCY_NAME_WIDTH))
    if not hideType then
        row:AddChild(dependencyColumnLabel(dependencyType, DEPENDENCY_TYPE_WIDTH, "CENTER"))
    end
    if not hideAuthor then
        row:AddChild(dependencyColumnLabel(author, DEPENDENCY_AUTHOR_WIDTH))
    end
    if not (hideType and hideAuthor) then
        -- Spacer + its trailing flow gap must equal DEPENDENCY_DATE_LEFT_OFFSET so the
        -- date cell lines up under the header (which adds the raw offset, no extra gap).
        row:AddChild(dependencyColumnLabel("", DEPENDENCY_DATE_LEFT_OFFSET - DEPENDENCY_COLUMN_GAP_WIDTH))
    end
    row:AddChild(dependencyColumnLabel(updated, DEPENDENCY_DATE_WIDTH))
    container:AddChild(row)
end

local function addDependencyVariableRow(container, name)
    local variable = storedVariableInfo(name)
    local exists = variable ~= nil
    local displayName = exists and name or ("|cFFFF0000" .. name .. " (!)|r")
    local author = exists and (variable.Author or (variable.MetaData and variable.MetaData.Author) or "") or ""
    local updated = exists and formatDependencyTimestamp(variable.LastUpdated or (variable.MetaData and variable.MetaData.LastUpdated)) or ""

    addDependencyRow(container, displayName, "V", author, updated)
end

local function addDependencyMacroRow(container, name)
    local slot = GetMacroIndexByName and GetMacroIndexByName(name)
    local onChar = slot and slot > 0
    local macro = storedMacroInfo(name)
    local displayName = name
    if not onChar then
        displayName = macro and ("|cFFFFFF00" .. name .. " (stored)|r") or ("|cFFFF0000" .. name .. " (!)|r")
    end
    local author = macro and (macro.Author or (macro.MetaData and macro.MetaData.Author) or "") or ""
    local updated = macro and formatDependencyTimestamp(macro.LastUpdated or (macro.MetaData and macro.MetaData.LastUpdated)) or ""

    addDependencyRow(container, displayName, "M", author, updated)
end

local function addDependencyHeaderColumn(frame, text, left, width, justify)
    if not frame then return end
    local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("TOPLEFT", frame, "TOPLEFT", left, DEPENDENCY_HEADER_TOP + 1)
    label:SetWidth(width)
    label:SetHeight(DEPENDENCY_HEADER_HEIGHT)
    label:SetJustifyH(justify or "LEFT")
    label:SetJustifyV("MIDDLE")
    if label.SetWordWrap then label:SetWordWrap(false) end
    label:SetText(text)
end

local function applyDependencyHeader(dependencyBox, hideAuthor, hideType)
    if not (dependencyBox and dependencyBox.frame) then return end
    local frame = dependencyBox.frame

    local tint = frame:CreateTexture(nil, "BACKGROUND")
    tint:SetPoint("TOPLEFT",  frame, "TOPLEFT",  5, DEPENDENCY_HEADER_TOP)
    tint:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, DEPENDENCY_HEADER_TOP)
    tint:SetHeight(DEPENDENCY_HEADER_HEIGHT)
    tint:SetColorTexture(0.42, 0.42, 0.42, 0.28)

    local typeLeft   = DEPENDENCY_TABLE_LEFT + DEPENDENCY_NAME_WIDTH + DEPENDENCY_COLUMN_GAP_WIDTH
    local authorLeft = hideType
        and typeLeft
        or  (typeLeft + DEPENDENCY_TYPE_WIDTH + DEPENDENCY_COLUMN_GAP_WIDTH)
    local dateLeft   = authorLeft
        + (hideAuthor and 0 or (DEPENDENCY_AUTHOR_WIDTH + DEPENDENCY_COLUMN_GAP_WIDTH))
        + ((hideType and hideAuthor) and 0 or DEPENDENCY_DATE_LEFT_OFFSET)

    addDependencyHeaderColumn(frame, T("Name"), DEPENDENCY_TABLE_LEFT, DEPENDENCY_NAME_WIDTH)
    if not hideType then
        addDependencyHeaderColumn(frame, T("Type"), typeLeft, DEPENDENCY_TYPE_WIDTH, "CENTER")
    end
    if not hideAuthor then
        addDependencyHeaderColumn(frame, T("Author"), authorLeft, DEPENDENCY_AUTHOR_WIDTH)
    end
    addDependencyHeaderColumn(frame, T("Date Last Updated"), dateLeft, DEPENDENCY_DATE_WIDTH)
end

-- The version rows are NOT listed here any more. They are built from
-- GSE.GetContextVersionDisplay(), which is derived from the same key list the
-- runtime resolves against, because the hand-maintained table this replaced had
-- drifted away from it: it offered a PVESolo row for a context GSE does not
-- have, and had no row at all for Mythic, Heroic or Party, which GSE does
-- honour. A sequence carrying one of those was unreadable and uneditable here,
-- and refused to let its version be deleted while naming a row that was not on
-- the screen (#2023). Labels come from the same place, so the row you are told
-- to change is the row you can see.
local pveVersionConfigs, pvpVersionConfigs = {}, {}
for _, entry in ipairs(GSE.GetContextVersionDisplay()) do
    local cfg = {key = entry.key, label = T(entry.label), tip = T(entry.tip)}
    table.insert(entry.section == "PVP" and pvpVersionConfigs or pveVersionConfigs, cfg)
end

-- The Specialization/Class ID choices, laid out as the tree shows classes:
-- Global, then each class with its icon in its colour and its own specs under
-- it, classes and specs alphabetical. Keyed by id, not name: Holy is both a
-- Paladin and a Priest spec, and a name key kept only one of them. A
-- one-spec-per-class client's class-level spec (WoW Forever's 1486) is its
-- class's row, so it is left out; specChoiceValue maps it there. onlyClass,
-- when given, limits it to that class and its specs (0: Global alone). Returns
-- the list, its order, and the closed box's text (no indent).
local SPEC_ICON_SIZE = 16
local SPEC_INDENT = "    "
local function specChoices(onlyClass)
    GSE.GetSpecNames() -- builds Statics.SpecIDList
    local list, order, button = {}, {}, {}
    local function add(id, icon, text, colour, indent)
        local shown = colour and WrapTextInColorCode(text, colour) or text
        if icon then shown = "|T" .. icon .. ":" .. SPEC_ICON_SIZE .. ":" .. SPEC_ICON_SIZE .. "|t " .. shown end
        list[id], button[id] = (indent and SPEC_INDENT or "") .. shown, shown
        order[#order + 1] = id
    end
    local classes, specsOf = {}, {}
    for id, name in pairs(Statics.SpecIDList) do
        if id > 0 and id <= 13 then
            classes[#classes + 1] = {id = id, name = name}
        elseif id > 13 then
            local classID = GSE.GetClassIDforSpec(id)
            if classID > 0 and name ~= Statics.SpecIDList[classID] then
                specsOf[classID] = specsOf[classID] or {}
                table.insert(specsOf[classID], {id = id, name = name})
            end
        end
    end
    local byName = function(a, b) return GSE.AlphabeticalTableSortAlgorithm(a.name, b.name) end
    table.sort(classes, byName)
    if onlyClass == nil or onlyClass == 0 then add(0, nil, Statics.SpecIDList[0]) end
    for _, class in ipairs(classes) do
        if onlyClass == nil or onlyClass == class.id then
            local _, classFile = GetClassInfo(class.id)
            local colour = classFile and C_ClassColor and C_ClassColor.GetClassColor(classFile)
            colour = colour and colour:GenerateHexColor()
            local classIcon = GSE.GetClassIcon(class.id)
            add(class.id, classIcon, class.name, colour)
            table.sort(specsOf[class.id] or {}, byName)
            for _, spec in ipairs(specsOf[class.id] or {}) do
                add(spec.id, GSE.GetSpecIcon(spec.id) or classIcon, spec.name, colour, true)
            end
        end
    end
    return list, order, button
end
GSE.GUI.SpecChoices = specChoices

-- The list entry a stored SpecID shows as: itself, or (a class-level spec, or
-- an id this client does not list) its class.
local function specChoiceValue(list, specID)
    specID = tonumber(specID) or 0
    if list[specID] then return specID end
    return GSE.GetClassIDforSpec(specID)
end

-- Fill a Specialization/Class ID dropdown and select specID on it.
local function setSpecChoices(dropdown, specID)
    local list, order, button = specChoices()
    dropdown:SetList(list, order)
    if dropdown.SetButtonTextMap then dropdown:SetButtonTextMap(button) end
    dropdown:SetValue(specChoiceValue(list, specID))
end

-- The widest of texts drawn in fontObject, rounded up. One probe; each call
-- sets the font it measures in.
local labelProbe
local function widestText(fontObject, texts)
    labelProbe = labelProbe or UIParent:CreateFontString(nil, "ARTWORK")
    labelProbe:SetFont(fontObject:GetFont())
    local widest = 0
    for _, text in ipairs(texts) do
        labelProbe:SetText(text)
        widest = math.max(widest, labelProbe:GetStringWidth() or 0)
    end
    return math.ceil(widest)
end

-- Widest of the metadata row labels in the Label widget's font (GameFontNormal),
-- so a narrow page can shrink the label column without wrapping a label.
local function longestLabelWidth()
    local texts = {T("Specialization/Class ID"), T("Default Version")}
    for _, cfg in ipairs(pveVersionConfigs) do texts[#texts + 1] = cfg.label end
    for _, cfg in ipairs(pvpVersionConfigs) do texts[#texts + 1] = cfg.label end
    return widestText(GameFontNormal, texts) + 6
end

local function dependencyData(editframe)
    local raw = editframe.Sequence.MetaData and editframe.Sequence.MetaData.Dependencies
    local deps = raw
    -- Hide placeholder macro names (e.g. "Need Stuff Here", the default block text)
    -- by building a filtered copy. Existing sequences with stale deps still display
    -- correctly without needing to recompute and re-save them.
    if raw and type(raw.Macros) == "table" and GSE.PlaceholderMacroNames then
        local filtered = {}
        for _, m in ipairs(raw.Macros) do
            if not GSE.PlaceholderMacroNames[m] then
                table.insert(filtered, m)
            end
        end
        if #filtered ~= #raw.Macros then
            deps = { Variables = raw.Variables, Sequences = raw.Sequences, Macros = filtered }
        end
    end
    local hasDeps = deps and
        ((type(deps.Variables) == "table" and #deps.Variables > 0) or
         (type(deps.Sequences) == "table" and #deps.Sequences > 0) or
         (type(deps.Macros)    == "table" and #deps.Macros    > 0))
    local usedBy = GSE.GetSequenceDependents(editframe.SequenceID or editframe.SequenceName) or {}
    return deps, hasDeps, usedBy
end

local function addDependencyLabels(editframe, container, deps, hasDeps, usedBy, includeHeading)
    if not (hasDeps or #usedBy > 0) then return end

    if includeHeading ~= false then
        local depHeading = UI:Create("Heading")
        depHeading:SetText(L["Dependencies"])
        depHeading:SetFullWidth(true)
        disableTextWrap(depHeading)
        container:AddChild(depHeading)
    end

    if hasDeps then
        if deps.Macros and #deps.Macros > 0 then
            for _, mname in ipairs(deps.Macros) do
                addDependencyMacroRow(container, mname)
            end
        end

        if deps.Variables and #deps.Variables > 0 then
            for _, vname in ipairs(deps.Variables) do
                addDependencyVariableRow(container, vname)
            end
        end

        if deps.Sequences and #deps.Sequences > 0 then
            addDependencyLine(container, L["Embeds Sequences:"])
            for _, sname in ipairs(deps.Sequences) do
                -- An Embed names what it embeds; any class will do.
                local exists = GSE.FindSequenceId(sname, nil, true) ~= nil
                addDependencyLine(container, (exists and "  " or "  |cFFFF0000") .. sname .. (exists and "" or " (!)|r"))
            end
        end
    end

    if #usedBy > 0 then
        addDependencyLine(container, L["Embedded by:"])
        for _, entry in ipairs(usedBy) do
            addDependencyLine(container, "  " .. entry.name .. " (" .. L["Class"] .. " " .. entry.classid .. ")")
        end
    end
end

local function addMetadataSpacer(container, height)
    local spacer = UI:Create("Spacer")
    spacer:SetHeight(height or METADATA_SECTION_GAP)
    container:AddChild(spacer)
end

local function nudgeWidgetScrollBar(scrollWidget, yOffset)
    local scrollbar = scrollWidget and scrollWidget.scrollbar
    if not (scrollbar and scrollbar.GetNumPoints and scrollbar.GetPoint and scrollbar.ClearAllPoints and scrollbar.SetPoint) then return end

    local points = {}
    for pointIndex = 1, scrollbar:GetNumPoints() do
        local point, relativeTo, relativePoint, pointXOffset, yPointOffset = scrollbar:GetPoint(pointIndex)
        points[#points + 1] = {
            point = point,
            relativeTo = relativeTo,
            relativePoint = relativePoint,
            xOffset = pointXOffset or 0,
            yOffset = (yPointOffset or 0) - (yOffset or 0)
        }
    end

    scrollbar:ClearAllPoints()
    for _, pointData in ipairs(points) do
        if pointData.relativeTo then
            scrollbar:SetPoint(pointData.point, pointData.relativeTo, pointData.relativePoint, pointData.xOffset, pointData.yOffset)
        else
            scrollbar:SetPoint(pointData.point, pointData.xOffset, pointData.yOffset)
        end
    end
end

local function metadataColumn(width, height)
    local column = UI:Create("SimpleGroup")
    column:SetLayout("List")
    column:SetWidth(width)
    if height then column:SetHeight(height) end
    if column.SetListPadding then column:SetListPadding(0, 0, 0, 0) end
    if column.SetListGap then column:SetListGap(0) end
    return column
end

local function metadataHeading(text, width)
    local heading = UI:Create("Heading")
    heading:SetText(text)
    heading:SetWidth(width)
    heading:SetHeight(METADATA_HEADER_HEIGHT)
    disableTextWrap(heading)
    return heading
end

-- PvE | PvP rows' width watchers (ours, not pooled), one per row frame.
local versionRowWatchers = setmetatable({}, {__mode = "k"})
-- PvE | PvP side by side in one full-width row, each column half of the row's
-- real width (the container stretches after layout, so a width worked out
-- while drawing comes out short). Below minWidth the columns keep minWidth and
-- the Flow wraps the second under the first. onSplit(columnWidth), when
-- given, runs after each split. Returns a function that splits the row at its
-- current width.
local function addVersionColumns(container, leftColumn, rightColumn, minWidth, onSplit)
    local row = UI:Create("SimpleGroup")
    row:SetLayout("Flow")
    row:SetFullWidth(true)
    if row.SetFlowGap then row:SetFlowGap(METADATA_COLUMN_GAP) end
    if row.SetFlowPadding then row:SetFlowPadding(0, 0, 0, 0) end
    row:AddChild(leftColumn)
    row:AddChild(rightColumn)
    container:AddChild(row)

    local lastWidth
    local function split(rowWidth)
        if not (rowWidth and rowWidth > 0) then return end
        local width = math.max(minWidth, math.floor((rowWidth - METADATA_COLUMN_GAP) / 2))
        if width == lastWidth then return end
        lastWidth = width
        leftColumn:SetWidth(width)
        rightColumn:SetWidth(width)
        if onSplit then onSplit(width) end
        -- SetWidth re-lays only the row. If the first pass wrapped PvP under
        -- PvE, the page still holds that taller row and leaves a gap below it.
        if row.parent and row.parent.DoLayout then row.parent:DoLayout() end
    end
    local watcher = versionRowWatchers[row.frame]
    if not watcher then
        watcher = CreateFrame("Frame")
        versionRowWatchers[row.frame] = watcher
    end
    watcher:SetParent(row.frame)
    watcher:ClearAllPoints()
    watcher:SetAllPoints(row.frame)
    watcher:SetScript("OnSizeChanged", function(_, w) split(w) end)
    row:SetCallback("OnRelease", function()
        watcher:SetScript("OnSizeChanged", nil)
        watcher:ClearAllPoints()
        watcher:SetParent(UIParent)
    end)
    return function() split(row.frame:GetWidth()) end
end

-- The width a column's version dropdown comes out at: its row is the column
-- less the row indent, and the dropdown fills that after its label and the
-- row's 8 gap. The centred rows above use it so all the dropdowns match.
local function columnDropdownWidth(columnWidth, labelWidth)
    return math.max(MIN_COLUMN_DROPDOWN_WIDTH, columnWidth - METADATA_VERSION_ROW_INDENT - labelWidth - 8)
end

-- A PvE / PvP column's rows keep the label width the page was drawn with
-- while their dropdowns have their full width.  A narrower column takes the
-- width off the labels first, down to the widest of the columns' own labels,
-- and only then off the dropdowns, down to MIN_COLUMN_DROPDOWN_WIDTH.  Worked
-- out from the column's width each time the row is split, not once as the
-- page is drawn: a page drawn wide kept its wide labels and dropdowns as the
-- narrowest a column could be, and the labels were as wide as "Specialization
-- /Class ID", which is on no column's row; so the window at its smallest
-- wrapped PvP under PvE (Larry, 2026-12-04).
local VERSION_DROPDOWN_FULL_WIDTH = MAX_FIELD_WIDTH + DROPDOWN_VISUAL_WIDTH_OFFSET
-- Widest of the two columns' own labels, in the Label widget's font.
local function versionLabelMinWidth()
    local texts = {}
    for _, cfg in ipairs(pveVersionConfigs) do texts[#texts + 1] = cfg.label end
    for _, cfg in ipairs(pvpVersionConfigs) do texts[#texts + 1] = cfg.label end
    return widestText(GameFontNormal, texts) + 6
end
-- The narrowest a column can be: the row indent, that label, the row's 8 gap
-- and the narrowest dropdown.
local function versionColumnMinWidth(minLabelWidth)
    return METADATA_VERSION_ROW_INDENT + minLabelWidth + 8 + MIN_COLUMN_DROPDOWN_WIDTH
end
-- The width of the rows' labels in a column this wide.
local function versionLabelWidth(columnWidth, fullLabelWidth, minLabelWidth)
    local room = columnWidth - METADATA_VERSION_ROW_INDENT - 8 - VERSION_DROPDOWN_FULL_WIDTH
    return math.max(minLabelWidth, math.min(fullLabelWidth, room))
end
-- Set on the rows of both columns (inlineFieldRow: the label is the row's
-- first child, and the row is laid out again as its width is set).
local function fitVersionLabels(rows, width)
    for _, row in ipairs(rows) do
        local label = row.children and row.children[1]
        if label and label.SetWidth then label:SetWidth(width) end
    end
end

local function addDependencyWindow(editframe, container, deps, hasDeps, usedBy)
    -- Build dynamic heading: strip "Requires " prefix from labels since we add it once ourselves
    local hasMacros = deps and deps.Macros    and #deps.Macros    > 0
    local hasVars   = deps and deps.Variables and #deps.Variables > 0
    local headingText = T("Dependencies")
    if hasMacros or hasVars then
        local parts = {}
        local function stripRequires(s)
            return (trimDependencyColon(s):gsub("^[Rr]equires%s+", ""))
        end
        if hasMacros then parts[#parts+1] = stripRequires(T("Requires Macros:"))    end
        if hasVars   then parts[#parts+1] = stripRequires(T("Requires Variables:")) end
        headingText = headingText .. " " .. "Required" .. ": " .. table.concat(parts, ", ")
    end
    local depHeading = UI:Create("Label")
    depHeading:SetText(headingText)
    depHeading:SetFullWidth(true)
    if depHeading.SetJustifyV then depHeading:SetJustifyV("BOTTOM") end
    if depHeading.label and depHeading.frame then
        depHeading.label:ClearAllPoints()
        depHeading.label:SetPoint("TOPLEFT", depHeading.frame, "TOPLEFT", 2, 0)
        depHeading.label:SetPoint("BOTTOMRIGHT", depHeading.frame, "BOTTOMRIGHT", 0, 0)
    end
    disableTextWrap(depHeading)
    container:AddChild(depHeading)

    local dependencyBox = UI:Create("InlineGroup")
    dependencyBox:SetTitle(" ")
    dependencyBox:SetFullWidth(true)
    dependencyBox:SetHeight(DEPENDENCY_WINDOW_HEIGHT)
    dependencyBox:SetLayout("Fill")
    if dependencyBox.SetListPadding then dependencyBox:SetListPadding(0, 0, 0, 0) end
    if dependencyBox.title then dependencyBox.title:SetText("") end
    applyDependencyHeader(dependencyBox)

    local dependencyScroll = UI:Create("ScrollFrame")
    dependencyScroll:SetFullWidth(true)
    dependencyScroll:SetFullHeight(true)
    dependencyScroll:SetLayout("List")
    -- No scrollbar: the box holds three rows; the mouse wheel scrolls past that.
    if dependencyScroll.SetScrollBarEnabled then dependencyScroll:SetScrollBarEnabled(false) end
    if dependencyScroll.SetListPadding then dependencyScroll:SetListPadding(2, DEPENDENCY_DATA_TOP_PADDING, 4, 2) end
    if dependencyScroll.SetListGap then dependencyScroll:SetListGap(0) end

    addDependencyLabels(editframe, dependencyScroll, deps, hasDeps, usedBy, false)

    dependencyBox:AddChild(dependencyScroll)
    container:AddChild(dependencyBox)
    return dependencyBox
end

-- The sequence's icon, top right of the Config tab row. Dragging it onto any
-- action button puts the sequence on that button (GSE.BeginSequenceDrag in
-- GSE/API/Events.lua). One per editor, reused by it: it is re-parented onto
-- each tab row and taken back off when the row is released, so it never rides
-- along on a recycled widget.
local DRAG_ICON_SIZE = 28
-- "Drag / Me" badge right of the big icon: text padding, and the gap
-- between the icon and it.
local DRAG_BADGE_PAD_X = 7
local DRAG_BADGE_PAD_Y = 4
local DRAG_BADGE_GAP = 2
-- Its text is the size of a button's (Larry, 2026-12-04: "increase Text Size
-- to size of a button text"): GameFontNormal, the NormalFont of Blizzard's
-- UIPanelButtonTemplate on every client.
local DRAG_BADGE_FONT = GameFontNormal
-- The badge's text is two lines (Larry, 2026-12-04: "move the Drag me to the
-- right side of the icon stacked"): the width of the wider, and the room the
-- badge takes right of the icon.
local function dragBadgeTextWidth()
    local lines = {}
    for line in string.gmatch(L["Drag\nMe"], "[^\n]+") do lines[#lines + 1] = line end
    return widestText(DRAG_BADGE_FONT, lines)
end
local function dragBadgeRoom()
    return DRAG_BADGE_GAP + dragBadgeTextWidth() + DRAG_BADGE_PAD_X * 2
end
-- Every editor's own icon (editframe.sequenceDragIcon), for what follows a
-- bar button or the overrides across all of them.
local dragIcons = setmetatable({}, {__mode = "k"})

-- Blizzard's action button art (ActionButtonTemplate on Retail, Forever and
-- Classic Era): a 45x45 icon under a 46x45 frame and mouseover glow anchored
-- TOPLEFT, with the icon masked to the frame's rounded corners. Scaled here to
-- whatever size the icon is drawn at. A client without the atlas shows the
-- plain icon.
local BUTTON_ART_SIZE, BUTTON_ART_FRAME_WIDTH = 45, 46
-- The icon mask is 64x64 centred on the 45x45 icon (measured on Forever's
-- ActionButton1); sized to the icon instead, its transparent margin shrank the
-- icon and left a dark ring inside the frame.
local BUTTON_ART_MASK_SIZE = 64
local function hasAtlas(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

-- Once the sequence is on an action button, the icon mirrors that button: its
-- frame and skin (whatever bar addon or skin drew it), its icon as it changes
-- while the sequence runs, its proportions, and its key label. Each piece is
-- copied from the matching piece of the bar button and scaled to the icon's
-- size; anchors to the bar button (or its text overlay) become anchors to the
-- icon, anchors to the bar button's icon become anchors to ours.
-- Only a button actually drawing the sequence counts: an override can point at
-- a slot that shows nothing (an empty slot whose icon is hidden, seen on
-- Forever), and mirroring that drew an empty frame.
local function barButtonFor(id)
    for name, seq in pairs(GSE.ButtonOverrides or {}) do
        local b = seq == id and _G[name]
        if b and b.icon and b:IsVisible() and b.icon:IsShown() and b.icon:GetTexture() then return b end
    end
end

local KEY_NUDGE_X = 2
local function barHotKey(b)
    return (b.TextOverlayContainer and b.TextOverlayContainer.HotKey) or b.HotKey
end

local function copyTextureLook(dst, src)
    local atlas = src.GetAtlas and src:GetAtlas()
    if atlas then dst:SetAtlas(atlas) else dst:SetTexture(src:GetTexture()) end
    dst:SetTexCoord(src:GetTexCoord())
    dst:SetVertexColor(src:GetVertexColor())
    dst:SetAlpha(src:GetAlpha())
    if src.GetBlendMode then dst:SetBlendMode(src:GetBlendMode()) end
end

local function placeLike(icon, dst, src, b, scale)
    dst:ClearAllPoints()
    local n = src.GetNumPoints and src:GetNumPoints() or 0
    for i = 1, n do
        local point, rel, relPoint, x, y = src:GetPoint(i)
        local target = (rel == b.icon) and icon.texture or icon
        dst:SetPoint(point, target, relPoint, (x or 0) * scale, (y or 0) * scale)
    end
    if n == 0 then dst:SetPoint("CENTER") end
    if n < 2 and dst.SetSize then dst:SetSize(src:GetWidth() * scale, src:GetHeight() * scale) end
end

local function setIconMask(icon, on)
    local mask = icon.mask
    if not mask or icon.maskOn == on then return end
    if on then icon.texture:AddMaskTexture(mask) else icon.texture:RemoveMaskTexture(mask) end
    icon.maskOn = on
end

local function mirrorHotKey(icon, b, scale)
    local hk, mine = barHotKey(b), icon.hotKey
    local text = hk and hk:IsShown() and hk:GetText()
    if not text or text == "" or text == RANGE_INDICATOR then mine:Hide() return end
    local file, fontSize, flags = hk:GetFont()
    if file then mine:SetFont(file, math.max(8, (fontSize or 10) * scale), flags or "") end
    mine:SetTextColor(hk:GetTextColor())
    mine:SetJustifyH(hk:GetJustifyH())
    mine:SetText(text)
    mine:SetSize(0, 0) -- sized to its text
    -- Place the drawn glyph, not the label's box: on the bar the box (10px tall
    -- for a 12pt font) is not where the key is drawn. Measure the glyph's right
    -- and top edges from the live bar button's corner and scale those gaps.
    local bRight, bTop = b:GetRight(), b:GetTop()
    local left, right, top, bottom = hk:GetLeft(), hk:GetRight(), hk:GetTop(), hk:GetBottom()
    mine:ClearAllPoints()
    if bRight and bTop and left and right and top and bottom then
        local sw, sh = hk:GetStringWidth() or 0, hk:GetStringHeight() or 0
        local jh, jv = hk:GetJustifyH(), hk:GetJustifyV()
        local glyphRight = (jh == "LEFT" and left + sw) or (jh == "CENTER" and (left + right + sw) / 2) or right
        local glyphTop = (jv == "TOP" and top) or (jv == "BOTTOM" and bottom + sh) or ((top + bottom + sh) / 2)
        -- KEY_NUDGE_X: a visual nudge on top of the measured gap, set by eye.
        mine:SetPoint("TOPRIGHT", icon, "TOPRIGHT",
            -(bRight - glyphRight) * scale - KEY_NUDGE_X, -(bTop - glyphTop) * scale)
    else
        placeLike(icon, mine, hk, b, scale)
        mine:SetSize(0, 0)
    end
    mine:Show()
end

-- Blizzard's default look, for a sequence not on any button yet.
local function applyDefaultLook(icon, size)
    icon:SetSize(size, size)
    icon.texture:SetTexCoord(0, 1, 0, 1)
    if icon.mask then
        icon.mask:SetAtlas("UI-HUD-ActionBar-IconFrame-Mask")
        icon.mask:ClearAllPoints()
        icon.mask:SetPoint("CENTER", icon.texture, "CENTER")
        local maskSize = size * BUTTON_ART_MASK_SIZE / BUTTON_ART_SIZE
        icon.mask:SetSize(maskSize, maskSize)
        setIconMask(icon, true)
    end
    local frameWidth = size * BUTTON_ART_FRAME_WIDTH / BUTTON_ART_SIZE
    icon.frameArt:ClearAllPoints()
    icon.glow:ClearAllPoints()
    icon.glow:SetVertexColor(1, 1, 1)
    icon.glow:SetAlpha(1)
    if hasAtlas("UI-HUD-ActionBar-IconFrame") then
        icon.frameArt:SetAtlas("UI-HUD-ActionBar-IconFrame")
        icon.frameArt:SetVertexColor(1, 1, 1)
        icon.frameArt:SetAlpha(1)
        icon.frameArt:SetBlendMode("BLEND")
        icon.frameArt:SetPoint("TOPLEFT")
        icon.frameArt:SetSize(frameWidth, size)
        icon.frameArt:Show()
        icon.glow:SetAtlas("UI-HUD-ActionBar-IconFrame-Mouseover")
        icon.glow:SetBlendMode("BLEND")
        icon.glow:SetPoint("TOPLEFT")
        icon.glow:SetSize(frameWidth, size)
    else
        icon.frameArt:Hide()
        icon.glow:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
        icon.glow:SetBlendMode("ADD")
        icon.glow:SetAllPoints()
    end
    icon.hotKey:Hide()
end

local function applyMirrorLook(icon, b, size)
    local bw, bh = b:GetWidth(), b:GetHeight()
    if not (bw and bh and bh > 0) then return false end
    local scale = size / bh
    icon:SetSize(bw * scale, size)
    -- The bar button's crop, not its picture: that changes as the sequence
    -- steps, and this icon always shows the first step's.
    icon.texture:SetTexCoord(b.icon:GetTexCoord())
    -- The mask the bar button is showing.  Forever's gamepad buttons hide
    -- IconMask for one of their own, round or square (CircleMask, SquareMask:
    -- Blizzard_GamepadActionBars, ActionBarButton.lua); copying the hidden
    -- IconMask cut the icon to a small rounded square inside the round frame.
    local barMask
    for _, key in ipairs({"CircleMask", "SquareMask", "IconMask"}) do
        local candidate = b[key]
        if candidate and candidate.IsShown and candidate:IsShown() then
            barMask = candidate
            break
        end
    end
    if icon.mask and barMask then
        -- A mask only takes its shape: no colour, blend or coords to copy.
        local maskAtlas = barMask.GetAtlas and barMask:GetAtlas()
        local maskFile = not maskAtlas and barMask.GetTexture and barMask:GetTexture()
        if maskAtlas then icon.mask:SetAtlas(maskAtlas) elseif maskFile then icon.mask:SetTexture(maskFile) end
        placeLike(icon, icon.mask, barMask, b, scale)
        setIconMask(icon, true)
    else
        setIconMask(icon, false)
    end
    local normal = b.GetNormalTexture and b:GetNormalTexture()
    if icon.frameArt then
        if normal and normal:IsShown() and (normal:GetAtlas() or normal:GetTexture()) then
            copyTextureLook(icon.frameArt, normal)
            placeLike(icon, icon.frameArt, normal, b, scale)
            icon.frameArt:Show()
        else
            icon.frameArt:Hide()
        end
    end
    local highlight = b.GetHighlightTexture and b:GetHighlightTexture()
    if icon.glow and highlight and (highlight:GetAtlas() or highlight:GetTexture()) then
        copyTextureLook(icon.glow, highlight)
        placeLike(icon, icon.glow, highlight, b, scale)
    end
    mirrorHotKey(icon, b, scale)
    return scale
end

-- Live updates from the mirrored button: WoW sets its key label when the
-- binding changes. Hooked once per button; every editor's icon mirroring it
-- follows.
local hookedBarButtons = {}
local function followBarButton(b)
    if hookedBarButtons[b] then return end
    hookedBarButtons[b] = true
    local hk = barHotKey(b)
    if hk then
        hooksecurefunc(hk, "SetText", function()
            for icon in pairs(dragIcons) do
                if icon.mirrorOf == b then mirrorHotKey(icon, b, icon:GetHeight() / b:GetHeight()) end
            end
        end)
    end
end

local function setDragIconSize(icon, size)
    icon.lastSize = size
    local b = icon.sequenceId and barButtonFor(icon.sequenceId)
    local scale = b and applyMirrorLook(icon, b, size)
    if scale then
        icon.mirrorOf = b
        followBarButton(b)
    else
        icon.mirrorOf = nil
        applyDefaultLook(icon, size)
        scale = size / BUTTON_ART_SIZE
    end
    -- The GSE watermark, as on an override button.
    GSE.PlaceGSEWatermark(icon.watermark, icon, scale)
end

-- The icon the drag icon shows: the first step's, as on a button.
local function dragIconTexture(id)
    return GSE.GetSequenceStartIcon(id) or Statics.Icons.GSE_Logo_Dark
end

-- Putting a sequence on a button, or taking it off, changes what each
-- editor's icon mirrors. One listener for them all: AceEvent keeps one
-- handler per message per object.
LibStub("AceEvent-3.0"):Embed({}):RegisterMessage(Statics.Messages.ACTIONBAR_OVERRIDES_UPDATED, function()
    C_Timer.After(0, function()
        for icon in pairs(dragIcons) do
            if icon:IsShown() and icon.lastSize then setDragIconSize(icon, icon.lastSize) end
        end
    end)
end)

local function attachSequenceDragIcon(editframe, hostRow)
    local sequenceDragIcon = editframe.sequenceDragIcon
    if not sequenceDragIcon then
        -- An editor is a new frame each time it opens, and WoW never frees a
        -- frame: an icon whose editor has closed goes to this one.
        local open = {}
        for _, e in ipairs(GSE.GUI.editors or {}) do open[e] = true end
        for icon in pairs(dragIcons) do
            if not open[icon.owner] then
                if icon.owner then icon.owner.sequenceDragIcon = nil end
                sequenceDragIcon = icon
                break
            end
        end
    end
    if sequenceDragIcon then
        sequenceDragIcon.owner, editframe.sequenceDragIcon = editframe, sequenceDragIcon
    else
        -- One per editor, so two editors open on Configuration both have one.
        sequenceDragIcon = CreateFrame("Button", nil, UIParent)
        editframe.sequenceDragIcon = sequenceDragIcon
        sequenceDragIcon.owner = editframe
        dragIcons[sequenceDragIcon] = true
        sequenceDragIcon.texture = sequenceDragIcon:CreateTexture(nil, "ARTWORK")
        sequenceDragIcon.texture:SetAllPoints()
        -- The default look needs Blizzard's action button atlases; a mirrored
        -- look copies whatever the bar button has, so the pieces always exist.
        if sequenceDragIcon.CreateMaskTexture and hasAtlas("UI-HUD-ActionBar-IconFrame-Mask") then
            sequenceDragIcon.mask = sequenceDragIcon:CreateMaskTexture()
            sequenceDragIcon.mask:SetAllPoints(sequenceDragIcon.texture)
        end
        sequenceDragIcon.frameArt = sequenceDragIcon:CreateTexture(nil, "OVERLAY")
        sequenceDragIcon.glow = sequenceDragIcon:CreateTexture(nil, "HIGHLIGHT")
        sequenceDragIcon.hotKey = sequenceDragIcon:CreateFontString(nil, "OVERLAY",
            _G.NumberFontNormalSmallGray and "NumberFontNormalSmallGray" or "GameFontNormalSmall")
        sequenceDragIcon.hotKey:SetDrawLayer("OVERLAY", 7)
        sequenceDragIcon.hotKey:Hide()
        -- "Drag / Me" badge right of the Config page's icon
        -- (placeSequenceDragIcon shows it). A child frame so it draws over the
        -- icon's frame art; it takes no mouse, so dragging still grabs the icon.
        local badge = CreateFrame("Frame", nil, sequenceDragIcon)
        badge.text = badge:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        badge.text:SetPoint("CENTER", 0, 0)
        badge.text:SetJustifyH("CENTER")
        badge.text:SetText(L["Drag\nMe"])
        badge:Hide()
        sequenceDragIcon.dragLabel = badge
        sequenceDragIcon.watermark = GSE.CreateGSEWatermark(sequenceDragIcon)
        sequenceDragIcon:RegisterForDrag("LeftButton")
        sequenceDragIcon:SetScript("OnDragStart", function(self)
            if self.sequenceId then GSE.BeginSequenceDrag(self.sequenceId) end
        end)
        sequenceDragIcon:SetScript("OnDragStop", function()
            GSE.FinishSequenceDrag()
        end)
        -- The editor's own tooltip, placed as every other field's on the page.
        sequenceDragIcon:SetScript("OnEnter", function(self)
            -- The badge turns red and grows 12% while the mouse is over the icon.
            if self.dragLabel and self.dragLabel.text then
                local face, size, flags = DRAG_BADGE_FONT:GetFont()
                self.dragLabel.text:SetFont(face, size * 1.12, flags or "")
                self.dragLabel.text:SetTextColor(1, 0.2, 0.2)
            end
            GSE.CreateToolTip(L["Put on an Action Button"], self.sequenceId
                and (L["Drag this onto any action button to put the sequence on it. The button's slot must be empty, and you must be out of combat."]
                    .. "\n\n" .. L["A sequence shows the icon of its first step."])
                or L["Only a saved sequence for this character's class can be put on an action button."],
                self.editframe)
        end)
        sequenceDragIcon:SetScript("OnLeave", function(self)
            if self.dragLabel and self.dragLabel.text then
                self.dragLabel.text:SetFont(DRAG_BADGE_FONT:GetFont())
                self.dragLabel.text:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
            end
            GSE.ClearTooltip(self.editframe)
        end)
    end
    local id = editframe.SequenceID
    -- Draggable only when the sequence has a live button: saved, and of this
    -- character's class.
    local live = id and _G[id] and GSE.SequencesExec and GSE.SequencesExec[id] and true or false
    sequenceDragIcon.sequenceId = live and id or nil
    sequenceDragIcon.editframe = editframe
    sequenceDragIcon.texture:SetTexture(live and dragIconTexture(id) or Statics.Icons.GSE_Logo_Dark)
    sequenceDragIcon.texture:SetDesaturated(not live)
    sequenceDragIcon:SetParent(hostRow.frame)
    sequenceDragIcon:SetFrameLevel(hostRow.frame:GetFrameLevel() + 5)
    setDragIconSize(sequenceDragIcon, DRAG_ICON_SIZE)
    sequenceDragIcon.dragLabel:Hide()
    sequenceDragIcon:ClearAllPoints()
    sequenceDragIcon:SetPoint("TOPRIGHT", hostRow.frame, "TOPRIGHT", -FORM_SIDE_PADDING, 0)
    sequenceDragIcon:Show()
    hostRow:SetCallback("OnRelease", function()
        sequenceDragIcon:Hide()
        sequenceDragIcon:SetParent(UIParent)
        sequenceDragIcon:ClearAllPoints()
        if sequenceDragIcon.area then sequenceDragIcon.area:ClearAllPoints() end
    end)
end

-- The icon stands right of the Sequence Name and Author boxes (nameBox,
-- authorBox: the two edit boxes), a square as tall as the two together
-- (Larry, 2026-11-29). The area frame (ours, not pooled) runs from the top of
-- the one box to the bottom of the other, so the icon takes its size from
-- them, whatever height a skin gives a box.
-- Right of the icon, level with its middle: the badge, a gap between them.
local function fitIcon(icon, h)
    if not (h and h > 0) then h = HEADER_ICON_SIZE end
    setDragIconSize(icon, math.max(DRAG_ICON_SIZE, math.floor(h + 0.5)))
end
local function placeSequenceDragIcon(editframe, nameBox, authorBox)
    local sequenceDragIcon = editframe and editframe.sequenceDragIcon
    if not (sequenceDragIcon and nameBox and authorBox) then return end
    -- Each editor's icon has its own area.
    local sequenceDragArea = sequenceDragIcon.area
    if not sequenceDragArea then
        sequenceDragArea = CreateFrame("Frame")
        sequenceDragArea:SetScript("OnSizeChanged", function(_, _, h) fitIcon(sequenceDragIcon, h) end)
        sequenceDragIcon.area = sequenceDragArea
    end
    -- The badge only when the icon can be dragged: otherwise it is the GSE
    -- logo, not a sequence.
    local live = sequenceDragIcon.sequenceId ~= nil
    -- The badge right of the icon, sized to its text: as wide as its wider
    -- line, as tall as the two.
    local badge = sequenceDragIcon.dragLabel
    badge.text:SetFont(DRAG_BADGE_FONT:GetFont())
    badge:SetSize(dragBadgeTextWidth() + DRAG_BADGE_PAD_X * 2,
        math.ceil(badge.text:GetStringHeight()) + DRAG_BADGE_PAD_Y * 2)
    badge:ClearAllPoints()
    badge:SetPoint("LEFT", sequenceDragIcon, "RIGHT", DRAG_BADGE_GAP, 0)
    badge:SetShown(live)
    sequenceDragArea:SetParent(sequenceDragIcon:GetParent())
    sequenceDragArea:ClearAllPoints()
    sequenceDragArea:SetPoint("TOPLEFT", nameBox, "TOPRIGHT", HEADER_ICON_GAP, 0)
    sequenceDragArea:SetPoint("BOTTOMLEFT", authorBox, "BOTTOMRIGHT", HEADER_ICON_GAP, 0)
    sequenceDragArea:SetWidth(1)
    -- Its last parent was a pooled frame, which hides what it did not make.
    sequenceDragArea:Show()
    sequenceDragIcon:ClearAllPoints()
    sequenceDragIcon:SetPoint("TOPLEFT", sequenceDragArea, "TOPLEFT", 0, 0)
    -- OnSizeChanged does not fire when the area comes out the same size as last
    -- time, and attachSequenceDragIcon has just set the icon back to its small
    -- size.
    fitIcon(sequenceDragIcon, sequenceDragArea:GetHeight())
end

-- "Disable Sequence", centred at the bottom of the Config page. A real child
-- of that row, released with it; sized to its label (the widget's
-- frame is only the check square) so the text fits.
local function createDisableSequenceCheckbox(editframe)
    local disableSequence = UI:Create("CheckBox")
    disableSequence:SetLabel(T("Disable Sequence"))
    disableSequence:SetHeight(24)
    disableSequence:SetValue(editframe.Sequence.MetaData.Disabled)
    disableSequence:SetCallback(
        "OnValueChanged",
        function(obj, event, key)
            editframe.Sequence.MetaData.Disabled = key
        end
    )
    disableSequence:SetCallback(
        "OnEnter",
        function()
            GSE.CreateToolTip(T("Disable Sequence"), T("Do not compile this Sequence at startup."), editframe)
        end
    )
    disableSequence:SetCallback(
        "OnLeave",
        function()
            GSE.ClearTooltip(editframe)
        end
    )
    local labelWidth = disableSequence.text and disableSequence.text:GetStringWidth() or 0
    disableSequence:SetWidth(math.ceil((disableSequence.checkbg and disableSequence.checkbg:GetWidth() or 24) + labelWidth))
    -- The label is anchored to the box's vertical centre, but the font's glyphs
    -- do not centre on the square's art; offset tuned in game until the text
    -- sits centred on the box. The widget is pooled, so put the widget's own
    -- anchor back on release.
    local text, check = disableSequence.text, disableSequence.checkbg
    if text and check then
        text:ClearAllPoints()
        text:SetPoint("LEFT", check, "RIGHT", 0, 2)
        disableSequence:SetCallback("OnRelease", function()
            text:ClearAllPoints()
            text:SetPoint("LEFT", check, "RIGHT", 0, 0)
        end)
    end
    return disableSequence
end

-- An edit box for a headerFieldRow: compact, its label beside it rather than
-- above, and the row's height -- not the 48 an EditBox keeps for a label above
-- it, as the row centres on its tallest child and 48 pushed the line 13 low.
local function compactEditBox(width)
    local box = UI:Create("EditBox")
    box:SetLabel("")
    if box.SetCompactNoLabel then box:SetCompactNoLabel(true) end
    box:SetWidth(width)
    box:SetHeight(HEADER_ROW_HEIGHT)
    box:DisableButton(true)
    return box
end

local function addSequenceNameEditor(editframe, container, width)
    local nameeditbox = compactEditBox(width)
    nameeditbox:SetText(editframe.SequenceName or editframe.OrigSequenceName or "")
    nameeditbox:SetCallback("OnTextChanged", function()
        local sequenceName = nameeditbox:GetText() or ""
        if GSE.UnEscapeString then
            sequenceName = GSE.UnEscapeString(sequenceName)
        end
        editframe.SequenceName = sequenceName
        editframe.newname = sequenceName ~= (editframe.OrigSequenceName or "")
    end)
    nameeditbox:SetCallback("OnEnter", function()
        GSE.CreateToolTip(
            T("Sequence Name"),
            T(
                "The name of your sequence.  This name has to be unique and can only be used for one object.\nYou can copy this entire sequence by changing the name and choosing Save."
            ),
            editframe
        )
    end)
    nameeditbox:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)
    editframe.nameeditbox = nameeditbox
    container:AddChild(nameeditbox)
    return nameeditbox
end

local function addAuthorEditor(editframe, container, width)
    local authoreditbox = compactEditBox(width)
    authoreditbox:SetCallback(
        "OnEnter",
        function()
            GSE.CreateToolTip(T("Author"), T("The author of this sequence."), editframe)
        end
    )
    authoreditbox:SetCallback(
        "OnLeave",
        function()
            GSE.ClearTooltip(editframe)
        end
    )
    if not GSE.isEmpty(editframe.Sequence.MetaData.Author) then
        authoreditbox:SetText(editframe.Sequence.MetaData.Author)
    end
    authoreditbox:SetCallback(
        "OnTextChanged",
        function(obj, event, key)
            editframe.Sequence.MetaData.Author = key
        end
    )
    container:AddChild(authoreditbox)
    return authoreditbox
end

-- The rule itself (which host, what replaces it) lives in Storage.lua with
-- the load-time heal; this box only applies it as you type.
local HELPLINK_DEFAULT = GSE.HelplinkDefault
local helplinkAllowed = GSE.HelplinkAllowed

-- The Help Link box, compact beside its headerFieldRow label, bound to meta
-- (a sequence's, variable's or macro's MetaData). onCommit, when given, runs
-- after each accepted change.
local function addHelpLinkEditor(editframe, container, width, meta, tip, onCommit)
    local helplinkeditbox = compactEditBox(width)
    helplinkeditbox:SetCallback(
        "OnEnter",
        function()
            GSE.CreateToolTip(T("Help Link"), tip, editframe)
        end
    )
    helplinkeditbox:SetCallback(
        "OnLeave",
        function()
            GSE.ClearTooltip(editframe)
        end
    )

    -- An empty link is allowed and stays empty: writing the default into it
    -- just by drawing the box changed what was stored, which for a variable or
    -- macro is a new revision to upload. Only a blocked link is replaced.
    if not GSE.isEmpty(meta.Helplink) and not helplinkAllowed(meta.Helplink) then
        meta.Helplink = HELPLINK_DEFAULT
    end
    helplinkeditbox:SetText(meta.Helplink or "")
    helplinkeditbox:SetCallback(
        "OnTextChanged",
        function(obj, event, key)
            if not helplinkAllowed(key) then
                -- SetText re-fires this callback with the default, which
                -- passes, so there is no loop.
                meta.Helplink = HELPLINK_DEFAULT
                helplinkeditbox:SetText(HELPLINK_DEFAULT)
                return
            end
            meta.Helplink = key
        end
    )
    if onCommit then helplinkeditbox:SetCallback("OnEditFocusLost", onCommit) end
    container:AddChild(helplinkeditbox)
end

-- Links in a note. The server's rendering is plain escape-coded text, which a
-- FontString draws but cannot click; every http(s) address in it is wrapped
-- in a gseurl hyperlink (blue), and clicking one opens a popup with the
-- address selected for Ctrl+C -- WoW cannot open a browser itself.
local NOTES_LINK_COLOUR = "|cff4fb8ff"

local function notesLink(url, label)
    return NOTES_LINK_COLOUR .. "|Hgseurl:" .. url .. "|h" .. (label or url) .. "|h|r"
end

local function linkifyNotes(text)
    text = tostring(text or "")
    -- Named links first, parked behind placeholders so the bare-address pass
    -- below does not find their addresses again inside the link code.
    local parked = {}
    local function park(url, label)
        parked[#parked + 1] = notesLink(url, label)
        return "\1" .. #parked .. "\1"
    end
    -- [Ko-Fi](https://ko-fi.com/...) as gse.tools renders it: the name in a
    -- colour code, then the address in brackets. The name becomes the link.
    text = text:gsub("|c%x%x%x%x%x%x%x%x([^|]-)|r%s*%((https?://[^%s%)|]+)%)", function(label, url)
        return park(url, label)
    end)
    -- The same, if any arrives as raw Markdown.
    text = text:gsub("%[([^%]]+)%]%((https?://[^%s%)|]+)%)", function(label, url)
        return park(url, label)
    end)
    -- Every other bare address.
    text = text:gsub("(https?://[^%s|%)%]\"'<>]+)", function(url)
        -- Sentence punctuation after an address is not part of it.
        local trail = url:match("[%.,;:!%?]+$") or ""
        if trail ~= "" then url = url:sub(1, #url - #trail) end
        return notesLink(url) .. trail
    end)
    return (text:gsub("\1(%d+)\1", function(n) return parked[tonumber(n)] end))
end

StaticPopupDialogs["GSE_COPY_NOTES_LINK"] = {
    text = T("Copy this link with Ctrl+C:"),
    button1 = CLOSE or "Close",
    hasEditBox = true,
    editBoxWidth = 360,
    OnShow = function(self, data)
        local editBox = self.editBox or (self.GetEditBox and self:GetEditBox())
        if not editBox then return end
        editBox:SetText(data or "")
        editBox:HighlightText()
        editBox:SetFocus()
        -- Typing over it would lose the address; put it back.
        editBox:SetScript("OnTextChanged", function(box, userInput)
            if userInput then
                box:SetText(data or "")
                box:HighlightText()
            end
        end)
    end,
    OnHide = function(self)
        local editBox = self.editBox or (self.GetEditBox and self:GetEditBox())
        if editBox then editBox:SetScript("OnTextChanged", nil) end
    end,
    EditBoxOnEnterPressed = function(self) self:GetParent():Hide() end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- The note is drawn in a frame of our own laid over the body label rather than
-- in the label itself: a hyperlink is only clickable in a frame with its
-- hyperlinks and mouse enabled, and the label is pooled -- switching those on
-- would ride along to whatever the label is used for next. A child frame the
-- pool did not create is hidden on reuse; this one is cached per label frame
-- and shown again when the notes panel takes that label.
local notesTextFrames = setmetatable({}, {__mode = "k"})

local function notesTextFrame(body)
    local host = body.frame
    local entry = notesTextFrames[host]
    if not entry then
        local frame = CreateFrame("Frame", nil, host)
        frame:SetAllPoints(host)
        frame:EnableMouse(true)
        frame:SetHyperlinksEnabled(true)
        local fontString = frame:CreateFontString(nil, "ARTWORK")
        fontString:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
        fontString:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
        fontString:SetJustifyH("LEFT")
        fontString:SetJustifyV("TOP")
        fontString:SetWordWrap(true)
        frame:SetScript("OnHyperlinkClick", function(_, link)
            local url = type(link) == "string" and link:match("^gseurl:(.+)$")
            if url then StaticPopup_Show("GSE_COPY_NOTES_LINK", nil, nil, url) end
        end)
        frame:SetScript("OnHyperlinkEnter", function(self, link)
            local url = type(link) == "string" and link:match("^gseurl:(.+)$")
            if not url then return end
            GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
            GameTooltip:SetText(T("Click to copy this link"))
            GameTooltip:AddLine(url, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        frame:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)
        entry = {frame = frame, text = fontString}
        notesTextFrames[host] = entry
    end
    entry.frame:Show()
    return entry
end

-- Read-only rendered notes. The text is already WoW escape sequences, so a
-- FontString shows the author's headings, emphasis and links as formatting --
-- an EditBox would print the raw |cFFffff00... codes, which is the whole
-- reason this replaces the editable box rather than just disabling it.
--
-- The label is given an explicit width BEFORE its text: Label:SetText measures
-- GetStringHeight at the frame's current width, and the list layout reads that
-- height back rather than re-measuring, so a full-width label would be sized
-- for the placeholder width and clip its last lines.
-- `label` is the field name; the read-only hint is appended here so the three
-- editors that show notes cannot drift apart on wording or colour.
local function addRenderedNotesPanel(container, label, text, options)
    local gap        = (UI.NativeStyle and UI.NativeStyle.labelBoxGap) or 2
    local boxHeight  = (options and options.height) or NOTES_RENDERED_HEIGHT
    local width      = options and options.width or 0
    if width <= 0 then
        width = container and container.frame and container.frame.GetWidth and container.frame:GetWidth() or 0
    end
    width = math.max(120, width - NOTES_RENDERED_SIDE_ALLOWANCE)

    local wrapper = UI:Create("SimpleGroup")
    wrapper:SetLayout("List")
    wrapper:SetFullWidth(true)
    if wrapper.SetListPadding then wrapper:SetListPadding(0, 0, 0, 0) end
    if wrapper.SetListGap     then wrapper:SetListGap(gap) end

    if not GSE.isEmpty(label) then
        local headingLabel = UI:Create("Label")
        headingLabel:SetText(
            label .. "   " .. NOTES_READONLY_HINT_COLOUR ..
                T("Read only - these notes are edited on gse.tools") .. Statics.StringReset
        )
        headingLabel:SetFullWidth(true)
        if headingLabel.SetFontObject then headingLabel:SetFontObject(GameFontNormalSmall) end
        if headingLabel.SetHeight then headingLabel:SetHeight(20) end
        if headingLabel.SetJustifyV then headingLabel:SetJustifyV("BOTTOM") end
        if headingLabel.label and headingLabel.frame then
            headingLabel.label:ClearAllPoints()
            headingLabel.label:SetPoint("TOPLEFT",     headingLabel.frame, "TOPLEFT",     2, 0)
            headingLabel.label:SetPoint("BOTTOMRIGHT", headingLabel.frame, "BOTTOMRIGHT", 0, 0)
        end
        disableTextWrap(headingLabel)
        wrapper:AddChild(headingLabel)
    end

    local box = UI:Create("InlineGroup")
    box:SetTitle(" ")
    box:SetFullWidth(true)
    box:SetHeight(boxHeight)
    box:SetLayout("Fill")
    if box.title then box.title:SetText("") end
    if box.SetListPadding then box:SetListPadding(0, 0, 0, 0) end
    -- The action-block teal rail down the left edge, set on purpose. It used to
    -- show only when the box happened to be a recycled block frame.
    if box.SetLeftBorderColor then box:SetLeftBorderColor(0.00, 0.784, 0.784, 1, 3) end

    local scroll = UI:Create("ScrollFrame")
    scroll:SetFullWidth(true)
    scroll:SetFullHeight(true)
    scroll:SetLayout("List")
    if scroll.SetScrollBarEnabled then scroll:SetScrollBarEnabled(true) end
    if scroll.SetListPadding then scroll:SetListPadding(6, 6, 6, 6) end
    if scroll.SetListGap then scroll:SetListGap(0) end
    nudgeWidgetScrollBar(scroll, 3)

    local body = UI:Create("Label")
    -- Gold base text, set explicitly: the server's rendering marks emphasis in
    -- white, and it only stands out against a gold base. SetFontObject alone
    -- came out gold on a recycled label and white on a fresh one, so the same
    -- note looked styled one time and flat the next.
    local bodyFont = GameFontNormal
    if body.SetFontObject then body:SetFontObject(bodyFont) end
    local bodyText = body.label or body.text
    if bodyText and bodyText.SetFont and bodyFont and bodyFont.GetFont then
        local file, size, flags = bodyFont:GetFont()
        if file then bodyText:SetFont(file, size, flags or "") end
    end
    if body.SetColor and bodyFont and bodyFont.GetTextColor then
        body:SetColor(bodyFont:GetTextColor())
    end
    body:SetWidth(width)
    if bodyText and bodyText.SetWordWrap then bodyText:SetWordWrap(true) end
    text = linkifyNotes(text)
    -- The label only holds the space; the overlay draws the note, links and all.
    body:SetText("")
    local overlay = notesTextFrame(body)
    if bodyFont and bodyFont.GetFont then
        local file, size, flags = bodyFont:GetFont()
        if file then overlay.text:SetFont(file, size, flags or "") end
        overlay.text:SetTextColor(bodyFont:GetTextColor())
    end
    overlay.text:SetText(text)
    -- Height from a ruler, not from the label: a Label sizes itself to its own
    -- measurement when its text is set, and until the layout anchors it that
    -- measurement is one line -- which clipped the note to an ellipsis, every
    -- time on a tab swap. A detached FontString given the same font and the
    -- known width measures the wrapped text correctly straight away.
    local rulerText = GSE.GUI.NotesRuler
    if not rulerText then
        rulerText = UIParent:CreateFontString(nil, "ARTWORK")
        rulerText:Hide()
        GSE.GUI.NotesRuler = rulerText
    end
    if bodyText and bodyText.GetFont then
        local file, size, flags = bodyText:GetFont()
        if file then rulerText:SetFont(file, size, flags or "") end
    end
    rulerText:SetWordWrap(true)
    rulerText:SetWidth(width)
    rulerText:SetText(text)
    local measured = rulerText:GetStringHeight()
    if measured and measured > 0 and body.SetHeight then body:SetHeight(math.ceil(measured) + 4) end
    scroll:AddChild(body)

    box:AddChild(scroll)
    wrapper:AddChild(box)
    container:AddChild(wrapper)

    return wrapper, box
end

local function drawMetadataTab(editframe, container)
    -- Settings for contexts this client lacks have no row; they go on Save.
    GSE.DropUnusedContextVersions(editframe.Sequence.MetaData)
    -- Default frame size = 700 w x 500 h
    local fieldWidth = formFieldWidth(editframe, container)
    local dropdownWidth = fieldWidth + DROPDOWN_VISUAL_WIDTH_OFFSET
    local contentWidth = metadataContentWidth(editframe, container)
    local labelWidth = math.min(
        METADATA_SINGLE_COLUMN_LABEL_WIDTH,
        math.max(METADATA_LABEL_WIDTH, contentWidth - dropdownWidth - FIELD_COLUMN_EXTRA_WIDTH - 12)
    )
    local columnExtraWidth = FIELD_COLUMN_EXTRA_WIDTH
    -- Two columns (PvE | PvP, Specialization | Disable Sequence). When the page
    -- is too narrow for the full sizes, shrink the label column down to the
    -- longest label, then the dropdowns down to MIN_COLUMN_DROPDOWN_WIDTH,
    -- before giving up and letting the Flow rows wrap the second column below.
    -- The two rows size their height from the real layout, so either way the
    -- section below starts right after them.
    -- The page's full-width rows span the content width less the side paddings
    -- the editor applies (CONFIG_CONTENT_LEFT_PADDING each side); PvE and PvP
    -- each take half of that.
    local pageWidth = contentWidth - 2 * CONFIG_CONTENT_LEFT_PADDING
    local halfColumnWidth = math.floor((pageWidth - METADATA_COLUMN_GAP) / 2)
    local columnRoom = halfColumnWidth - METADATA_VERSION_ROW_INDENT - 8 - columnExtraWidth
    if labelWidth + dropdownWidth > columnRoom then
        local longest = longestLabelWidth()
        labelWidth = math.max(longest, math.min(labelWidth, columnRoom - dropdownWidth))
        dropdownWidth = math.max(MIN_COLUMN_DROPDOWN_WIDTH, math.min(dropdownWidth, columnRoom - labelWidth))
    end
    local fieldColumnWidth = labelWidth + 8 + dropdownWidth + columnExtraWidth


    local speciddropdown = UI:Create("Dropdown")
    speciddropdown:SetLabel(T("Specialization/Class ID"))
    speciddropdown:SetWidth(dropdownWidth)
    if speciddropdown.SetDropdownStyle then speciddropdown:SetDropdownStyle(true) end
    speciddropdown:SetCallback(
        "OnValueChanged",
        function(obj, event, key)
            local sid = tonumber(key) or 0
            editframe.Sequence.MetaData.SpecID = sid
            editframe.ClassID = GSE.GetClassIDforSpec(sid)
        end
    )
    speciddropdown:SetCallback(
        "OnEnter",
        function()
            GSE.CreateToolTip(
                T("Specialization/Class ID"),
                T("What class or spec is this sequence for?  If it is for all classes choose Global."),
                editframe
            )
        end
    )
    speciddropdown:SetCallback(
        "OnLeave",
        function()
            GSE.ClearTooltip(editframe)
        end
    )
    setSpecChoices(speciddropdown, editframe.Sequence.MetaData.SpecID)


    -- Specialization and Default Version: centred on the page, one above the other.
    local specRow = inlineFieldRow(T("Specialization/Class ID"), speciddropdown, labelWidth)
    if specRow.SetFlowHAlign then specRow:SetFlowHAlign("CENTER") end
    container:AddChild(specRow)

    local defaultdropdown = UI:Create("Dropdown")
    defaultdropdown:SetLabel(T("Default Version"))
    defaultdropdown:SetWidth(dropdownWidth)
    if defaultdropdown.SetDropdownStyle then defaultdropdown:SetDropdownStyle(true) end

    defaultdropdown:SetList(editframe.GetVersionList())
    defaultdropdown:SetValue(tostring(editframe.Sequence.MetaData.Default))
    defaultdropdown:SetCallback(
        "OnValueChanged",
        function(obj, event, key)
            editframe.Sequence.MetaData.Default = tonumber(key)
        end
    )
    defaultdropdown:SetCallback(
        "OnEnter",
        function()
            GSE.CreateToolTip(
                T("Default Version"),
                T("The version of this sequence that will be used where no other version has been configured."),
                editframe
            )
        end
    )
    defaultdropdown:SetCallback(
        "OnLeave",
        function()
            GSE.ClearTooltip(editframe)
        end
    )
    local defaultRow = inlineFieldRow(T("Default Version"), defaultdropdown, labelWidth)
    if defaultRow.SetFlowHAlign then defaultRow:SetFlowHAlign("CENTER") end
    container:AddChild(defaultRow)
    -- 8 between Default Version and the PvE / PvP headings.
    addMetadataSpacer(container, 8)

    -- The rows of both columns: their labels are fitted to the column.
    local versionRows = {}
    local function versionDropdown(cfg)
        local dd = UI:Create("Dropdown")
        dd:SetLabel(cfg.label)
        dd:SetWidth(dropdownWidth)
        if dd.SetDropdownStyle then dd:SetDropdownStyle(true) end
        dd:SetList(editframe.GetVersionList())
        dd:SetValue(versionValue(editframe.Sequence.MetaData, cfg.key))
        local metaKey = cfg.key
        dd:SetCallback(
            "OnValueChanged",
            function(obj, event, key)
                if editframe.Sequence.MetaData.Default == tonumber(key) then
                    editframe.Sequence.MetaData[metaKey] = nil
                else
                    editframe.Sequence.MetaData[metaKey] = tonumber(key)
                    -- PVP also mirrors editframe.PVP (original behaviour)
                    if metaKey == "PVP" then
                        editframe.PVP = tonumber(key)
                    end
                end
            end
        )
        dd:SetCallback(
            "OnEnter",
            function()
                GSE.CreateToolTip(cfg.label, cfg.tip, editframe)
            end
        )
        dd:SetCallback(
            "OnLeave",
            function()
                GSE.ClearTooltip(editframe)
            end
        )
        -- The dropdown runs to the right edge of its half of the page.
        if dd.SetFlowFillRemaining then dd:SetFlowFillRemaining(true) end
        local row = inlineFieldRow(cfg.label, dd, labelWidth)
        if row.SetFlowOffset then row:SetFlowOffset(METADATA_VERSION_ROW_INDENT, 0) end
        versionRows[#versionRows + 1] = row
        return row
    end

    -- PvE and PvP side by side.
    local headerBlock = METADATA_HEADER_HEIGHT + 10
    local pveHeight = headerBlock + #pveVersionConfigs * INLINE_ROW_HEIGHT
    local columnWidth = math.max(fieldColumnWidth, halfColumnWidth)
    local pveColumn = metadataColumn(columnWidth, pveHeight)
    local pveHeading = metadataHeading(T("PvE"), columnWidth)
    pveHeading:SetFullWidth(true)
    pveColumn:AddChild(pveHeading)
    addMetadataSpacer(pveColumn, 10)
    for _, cfg in ipairs(pveVersionConfigs) do
        pveColumn:AddChild(versionDropdown(cfg))
    end

    local pvpRowsHeight = headerBlock + #pvpVersionConfigs * INLINE_ROW_HEIGHT
    local pvpColumn = metadataColumn(columnWidth, pvpRowsHeight)
    local pvpHeading = metadataHeading(T("PvP"), columnWidth)
    pvpHeading:SetFullWidth(true)
    pvpColumn:AddChild(pvpHeading)
    addMetadataSpacer(pvpColumn, 10)
    for _, cfg in ipairs(pvpVersionConfigs) do
        pvpColumn:AddChild(versionDropdown(cfg))
    end

    local minLabelWidth = versionLabelMinWidth()
    local splitColumns = addVersionColumns(container, pveColumn, pvpColumn, versionColumnMinWidth(minLabelWidth), function(width)
        local rowLabelWidth = versionLabelWidth(width, labelWidth, minLabelWidth)
        fitVersionLabels(versionRows, rowLabelWidth)
        local ddWidth = columnDropdownWidth(width, rowLabelWidth)
        speciddropdown:SetWidth(ddWidth)
        defaultdropdown:SetWidth(ddWidth)
    end)

    if GSE.GUI.DrawElementCollections and editframe.SequenceID then
        GSE.GUI.DrawElementCollections(container, "sequence", editframe.SequenceID, editframe.ClassID)
    end

    local deps, hasDeps, usedBy = dependencyData(editframe)
    addDependencyWindow(editframe, container, deps, hasDeps, usedBy)

    -- Disable Sequence, centred at the bottom of the page, 8 below Dependencies.
    addMetadataSpacer(container, 8)
    local disableRow = UI:Create("SimpleGroup")
    disableRow:SetLayout("Flow")
    disableRow:SetFullWidth(true)
    if disableRow.SetFlowPadding then disableRow:SetFlowPadding(0, 0, 0, 0) end
    if disableRow.SetFlowHAlign then disableRow:SetFlowHAlign("CENTER") end
    disableRow:AddChild(createDisableSequenceCheckbox(editframe))
    container:AddChild(disableRow)
    splitColumns()
end

-- Notes written on gse.tools arrive as markdown in MetaData.Notes, and the
-- server renders them to WoW escape sequences into MetaData.Help on every
-- write. So Notes means "this text came from the website" and Help is the
-- rendering to show. Returns the text to render, or nil when the sequence has
-- no website notes. Read-only in that case: an in-game edit only changes Help,
-- and the server rebuilds Help from the untouched Notes on the next sync.
local function websiteNotesText(sequence)
    local meta = sequence and sequence.MetaData
    if not meta or GSE.isEmpty(meta.Notes) then return nil end
    -- Fall back to the markdown source if a record arrives without a rendering.
    if not GSE.isEmpty(meta.Help) then return meta.Help end
    return meta.Notes
end

-- Help Information: the GSE.Tools notes read-only when opts.readOnly carries
-- them, else opts.meta[opts.key] to type into. height is the room for the box
-- and its label: the editable box is lines * 16 + 28 with its label, the
-- read-only panel's label and gap take HELP_PANEL_LABEL_HEIGHT above its box.
local HELP_PANEL_LABEL_HEIGHT = 22
local HELP_MIN_LINES = 6
-- Returns the widget drawn and a function that gives it a new height, for the
-- page to follow the window as it is resized.
local function addHelpInformationBox(editframe, container, height, opts)
    if opts.readOnly then
        local function boxHeight(h) return math.max(HELP_MIN_LINES * 16 + 28, h) - HELP_PANEL_LABEL_HEIGHT end
        local wrapper, box = GSE.GUI.CreateReadOnlyNotesPanel(container, T("Help Information"), opts.readOnly,
            {height = boxHeight(height), editframe = editframe})
        return wrapper, function(h)
            box:SetHeight(boxHeight(h))
            if box.DoLayout then box:DoLayout() end
            if wrapper.DoLayout then wrapper:DoLayout() end
        end
    end
    local meta, key = opts.meta, opts.key
    local helpeditbox = UI:Create("MultiLineEditBox")
    helpeditbox:SetLabel(T("Help Information"))
    -- Explicit SetFont: a recycled widget's font was restored with SetFont,
    -- which SetFontObject does not override.
    if helpeditbox.label and helpeditbox.label.SetFont then
        helpeditbox.label:SetFont(GameFontNormalSmall:GetFont())
    end
    local function fit(h) helpeditbox:SetNumLines(math.max(HELP_MIN_LINES, math.floor((h - 28) / 16))) end
    fit(height)
    helpeditbox:SetFullWidth(true)
    helpeditbox:DisableButton(true)
    helpeditbox:SetText(meta[key] or "")
    helpeditbox:SetCallback("OnTextChanged", function(_, _, text)
        meta[key] = text
    end)
    if opts.onCommit then helpeditbox:SetCallback("OnEditFocusLost", opts.onCommit) end
    if opts.helpTip then
        helpeditbox:SetCallback("OnEnter", function()
            GSE.CreateToolTip(T("Help Information"), opts.helpTip, editframe)
        end)
        helpeditbox:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)
    end
    container:AddChild(helpeditbox)
    return helpeditbox, fit
end

-- Widest header label in its font (GameFontNormalSmall), so no label wraps.
local function headerLabelWidth()
    local texts = {T("Sequence Name"), T("Author"), T("Help Link")}
    return math.max(HEADER_LABEL_WIDTH, widestText(GameFontNormalSmall, texts) + 4)
end

-- One "Label  [field]" line of the header block: a small label right-aligned
-- beside the box, the row centred on the page.
local function headerFieldRow(container, labelText, labelWidth)
    local row = UI:Create("SimpleGroup")
    row:SetLayout("Flow")
    row:SetFullWidth(true)
    row:SetHeight(HEADER_ROW_HEIGHT)
    if row.SetFlowGap then row:SetFlowGap(HEADER_FLOW_GAP) end
    if row.SetFlowPadding then row:SetFlowPadding(0, 0, 0, 0) end
    if row.SetFlowHAlign then row:SetFlowHAlign("CENTER") end
    if row.SetFlowVAlign then row:SetFlowVAlign("CENTER") end
    local label = UI:Create("Label")
    label:SetText(labelText)
    label:SetWidth(labelWidth or HEADER_LABEL_WIDTH)
    if label.SetJustifyH then label:SetJustifyH("RIGHT") end
    -- Text centred in the label box, level with the text in the field beside it.
    if label.SetJustifyV then label:SetJustifyV("MIDDLE") end
    -- An explicit SetFont: a recycled Label comes back with its font set by
    -- SetFont, which SetFontObject does not override.
    local fs = label.label or label.text
    if fs and fs.SetFont and GameFontNormalSmall then
        local face, size, flags = GameFontNormalSmall:GetFont()
        if face then fs:SetFont(face, size, flags or "") end
    end
    row:AddChild(label)
    container:AddChild(row)
    return row
end

-- The Configuration page: Sequence Name and Author at the top, then the
-- settings. Help Link and Help Information have their own page and tree node
-- (GUIDrawNotesEditor).
GUIDrawMetadataEditor = function(editframe, container)
    if container.SetListPadding then container:SetListPadding(CONFIG_CONTENT_LEFT_PADDING, 5, CONFIG_CONTENT_LEFT_PADDING, CONFIG_CONTENT_LEFT_PADDING) end

    local header = UI:Create("SimpleGroup")
    header:SetLayout("List")
    header:SetFullWidth(true)
    if header.SetListGap then header:SetListGap(HEADER_ROW_GAP) end
    if header.SetListPadding then header:SetListPadding(0, 0, 0, 0) end
    local labelWidth = headerLabelWidth()
    -- Each row is label, box, then the icon's room, centred as one: the icon
    -- stands in that room, right of both boxes, and its badge right of it. A
    -- page too narrow for it all takes the width off the boxes, and a row
    -- never wraps.
    local iconRoom = HEADER_ICON_GAP + HEADER_ICON_SIZE + dragBadgeRoom()
    local pageWidth = metadataContentWidth(editframe, container) - 2 * CONFIG_CONTENT_LEFT_PADDING
    local boxWidth = math.max(HEADER_FIELD_MIN_WIDTH,
        math.min(HEADER_FIELD_WIDTH, pageWidth - labelWidth - HEADER_FLOW_GAP - iconRoom))
    local function fieldRow(labelText, addEditor)
        local row = headerFieldRow(header, labelText, labelWidth)
        row.flowNoWrap = true
        local box = addEditor(editframe, row, boxWidth)
        local room = UI:Create("Spacer")
        -- The row's own gap stands between the box and this.
        room:SetWidth(iconRoom - HEADER_FLOW_GAP)
        room:SetHeight(1)
        row:AddChild(room)
        return box
    end
    local nameBox = fieldRow(T("Sequence Name"), addSequenceNameEditor)
    local authorBox = fieldRow(T("Author"), addAuthorEditor)
    container:AddChild(header)
    -- The drag icon's frame is owned here and released with this block.
    attachSequenceDragIcon(editframe, header)
    placeSequenceDragIcon(editframe, nameBox.editbox, authorBox.editbox)

    addMetadataSpacer(container, 16)
    drawMetadataTab(editframe, container)
end

-- Under the Help Link row: the 8 spacer and the list gaps, plus 18 so the box
-- stops clear of the pane's bottom edge (at 8 it sat right on it).
local NOTES_PAGE_CHROME = 8 + 3 * 2 + 18

--- The Notes - Help page of a sequence, variable or macro: the Help Link, then
--- Help Information filling the rest of the pane, so long notes read as a page
--- rather than four lines at a time. opts:
---   meta      the element's MetaData (Helplink and the notes live here)
---   key       the MetaData field the editable box writes ("Help" or "Notes")
---   readOnly  the GSE.Tools notes to show read-only instead, or nil
---   linkTip   the Help Link tooltip; helpTip the Help Information one
---   onCommit  run after an edit (a macro marks its draft "Save pending")
---   height    the room this page has, from its first row down
-- The page is laid out for the pane's height when it is drawn, so after the
-- window was resized the box kept the old size: too tall, its bottom ran under
-- the footer.  One hook per editor: while a Notes - Help page shows, its box
-- is given the pane's new height on the next frame of every size change, so
-- it follows the window as it is dragged.  editframe.notesFit is the page's
-- own fitter, dropped when its box is released.
local function fitNotesOnResize(editframe)
    if editframe.notesResizeHooked or not (editframe.frame and editframe.frame.HookScript) then return end
    editframe.notesResizeHooked = true
    local queued = false
    editframe.frame:HookScript("OnSizeChanged", function()
        if queued or not editframe.notesFit then return end
        queued = true
        C_Timer.After(0, function()
            queued = false
            if editframe.notesFit then editframe.notesFit() end
        end)
    end)
end

function GSE.GUI.DrawNotesPage(editframe, container, opts)
    fitNotesOnResize(editframe)
    addHelpLinkEditor(editframe, headerFieldRow(container, T("Help Link"), headerLabelWidth()),
        HEADER_FIELD_WIDTH, opts.meta, opts.linkTip, opts.onCommit)
    addMetadataSpacer(container, 8)
    local height = (opts.height or 0) - HEADER_ROW_HEIGHT - NOTES_PAGE_CHROME
    if height <= 0 then height = NOTES_RENDERED_HEIGHT + HELP_PANEL_LABEL_HEIGHT end
    local widget, fit = addHelpInformationBox(editframe, container, height, opts)
    -- The pane grows and shrinks by exactly what the window does, so the room
    -- now is the room drawn plus the window's change since.  (Reading the
    -- pane's own height here gave a different figure from the one the page
    -- was drawn with, and the box jumped short the moment a resize began.)
    local drawnAt = editframe.frame and editframe.frame.GetHeight and editframe.frame:GetHeight()
    editframe.notesFit = nil
    if not widget then return end
    -- The box fills the pane and scrolls its own text: one scroll bar, the
    -- box's.  The pane's comes back when the page goes (OnRelease, below).
    local outer = editframe.scrollContainer
    if outer and outer.SetScrollBarEnabled then
        outer:SetScrollBarEnabled(false)
        if outer.SetScroll then outer:SetScroll(0) end
    end
    local notesFit
    widget:SetCallback("OnRelease", function()
        if notesFit and editframe.notesFit == notesFit then editframe.notesFit = nil end
        if outer and outer.SetScrollBarEnabled then outer:SetScrollBarEnabled(true) end
    end)
    if not (fit and drawnAt and opts.height and opts.height > 0) then return end
    notesFit = function()
        local room = height + (editframe.frame:GetHeight() - drawnAt)
        if room <= 0 then return end
        fit(room)
        if container.DoLayout then container:DoLayout() end
    end
    editframe.notesFit = notesFit
end

-- A sequence's Notes - Help page: it edits Help, read-only when GSE.Tools
-- notes arrived (websiteNotesText).
local function GUIDrawNotesEditor(editframe, container)
    if container.SetListPadding then container:SetListPadding(CONFIG_CONTENT_LEFT_PADDING, 5, CONFIG_CONTENT_LEFT_PADDING, CONFIG_CONTENT_LEFT_PADDING) end
    local pane = editframe.GetScrollAreaHeight and editframe.GetScrollAreaHeight() or 0
    GSE.GUI.DrawNotesPage(editframe, container, {
        meta = editframe.Sequence.MetaData,
        key = "Help",
        readOnly = websiteNotesText(editframe.Sequence),
        linkTip = T("Website or forum URL where a player can get more information or ask questions about this sequence."),
        helpTip = T("Notes and help on how this sequence works.  What things to remember.  This information is shown in the sequence browser."),
        height = pane - 5 - CONFIG_CONTENT_LEFT_PADDING,
    })
end

-- ---------------------------------------------------------------------------
-- Variables and macros: scope, versions and version selection
-- ---------------------------------------------------------------------------
-- A variable or macro is scoped and versioned as a sequence is (MetaData.SpecID,
-- Versions, MetaData.Default and the context overrides). These draw the same
-- controls the sequence Configuration tab does, bound to any such element, so
-- the three editors look and behave alike.

local ELEMENT_LABEL_WIDTH = 150
local ELEMENT_DROPDOWN_WIDTH = 250
-- The centred Default Version dropdown, as wide as the Config page's fields.
local ELEMENT_DEFAULT_DROPDOWN_WIDTH = MAX_FIELD_WIDTH + DROPDOWN_VISUAL_WIDTH_OFFSET

-- { ["1"] = "1 - Label", ... } for a version dropdown.
local function elementVersionList(element)
    local list, order = {}, {}
    for i, v in ipairs(element.Versions or {}) do
        local key = tostring(i)
        list[key] = (type(v) == "table" and not GSE.isEmpty(v.Label)) and (key .. " - " .. v.Label) or key
        order[#order + 1] = key
    end
    return list, order
end

--- The scope picker: Global, a class, or a spec. `suggestion`, when given, is
--- { specID, reason } -- a scope the element's users all share -- offered for the
--- author to take with one click; nothing is ever moved without them. Returns
--- the dropdown, for DrawElementVersionConfig to size with its columns.
function GSE.GUI.DrawElementScope(editframe, container, element, suggestion, onChange)
    element.MetaData = element.MetaData or {}
    local dd = UI:Create("Dropdown")
    dd:SetWidth(ELEMENT_DEFAULT_DROPDOWN_WIDTH)
    if dd.SetDropdownStyle then dd:SetDropdownStyle(true) end
    setSpecChoices(dd, element.MetaData.SpecID)
    dd:SetCallback("OnValueChanged", function(_, _, key)
        element.MetaData.SpecID = tonumber(key) or 0
        if onChange then onChange() end
    end)
    dd:SetCallback("OnEnter", function()
        GSE.CreateToolTip(T("Specialization/Class ID"),
            T("What class or spec is this for?  If it is for all classes choose Global.  It is only loaded for that class."),
            editframe)
    end)
    dd:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)
    -- Centred, with the label and dropdown widths of the Default Version row
    -- below it, so the two line up as on the sequence Configuration page.
    local scopeRow = inlineFieldRow(T("Specialization/Class ID"), dd, longestLabelWidth())
    if scopeRow.SetFlowHAlign then scopeRow:SetFlowHAlign("CENTER") end
    container:AddChild(scopeRow)

    local current = tonumber(element.MetaData.SpecID) or 0
    if suggestion and suggestion.specID and suggestion.specID ~= current then
        local row = UI:Create("SimpleGroup")
        row:SetLayout("Flow")
        row:SetFullWidth(true)
        if row.SetFlowGap then row:SetFlowGap(8) end
        local hint = UI:Create("Label")
        hint:SetText(suggestion.reason)
        hint:SetWidth(360)
        local use = UI:Create("Button")
        use:SetText(string.format(T("Use %s"), Statics.SpecIDList[suggestion.specID] or tostring(suggestion.specID)))
        use:SetWidth(160)
        use:SetCallback("OnClick", function()
            element.MetaData.SpecID = suggestion.specID
            if onChange then onChange() end
        end)
        row:AddChild(hint)
        row:AddChild(use)
        container:AddChild(row)
    end
    return dd
end

--- "From collections: A, B" -- the collections an element came through
--- (collection provenance, GSE.ElementCollections). Nothing when there are none.
function GSE.GUI.DrawElementCollections(container, kind, ref, classid)
    local cols = GSE.ElementCollections and GSE.ElementCollections(kind, ref, classid)
    if not cols then return end
    local names = {}
    for key, name in pairs(cols) do
        names[#names + 1] = name or key
    end
    table.sort(names)
    local text = UI:Create("Label")
    text:SetText(table.concat(names, ", "))
    text:SetWidth(ELEMENT_DROPDOWN_WIDTH + 200)
    container:AddChild(inlineFieldRow(T("From collections"), text, ELEMENT_LABEL_WIDTH))
end

--- The top of a variable's or macro's version page, as on a sequence's: the
--- version's label and Delete Version. Versions are chosen and added in the
--- tree. `onChange()` runs after the label or the versions change;
--- `onDeleted(index)` after a delete, with the version to show now.
function GSE.GUI.DrawElementVersionHeader(editframe, container, element, index, onChange, onDeleted)
    local row = UI:Create("SimpleGroup")
    row:SetLayout("Flow")
    row:SetFullWidth(true)
    if row.SetFlowGap then row:SetFlowGap(8) end
    if row.SetFlowVAlign then row:SetFlowVAlign("BOTTOM") end

    local version = element.Versions[index]
    local label = UI:Create("EditBox")
    label:SetLabel(T("Version") .. " " .. T("Name"))
    label:SetWidth(250)
    label:DisableButton(true)
    label:SetText(editframe.BuildVersionLabel(tostring(index), version.Label, true))
    label:SetCallback("OnTextChanged", function(_, _, text)
        version.Label = (text ~= "") and text or nil
    end)
    label:SetCallback("OnEditFocusLost", function()
        if onChange then onChange() end
        -- The tree shows the label too.
        if editframe.ManageTree then editframe.ManageTree() end
    end)

    local del = UI:Create("Button")
    del:SetText(T("Delete Version"))
    del:SetWidth(150)
    del:SetDisabled(#element.Versions < 2)
    del:SetCallback("OnClick", function()
        if #element.Versions < 2 then return end
        -- Refused, not repointed, while anything selects it -- as for a sequence.
        local blocking = GSE.VersionReferencesInUse(element.MetaData, index)
        if #blocking > 0 then
            editframe:SetStatusText(string.format(T("Version %d is still selected for: %s"),
                index, table.concat(blocking, ", ")))
            return
        end
        GSE.UI.ShowConfirmDialog({
            owner       = editframe,
            title       = T("Delete Version"),
            message     = T("Are you sure you want to Delete")
                .. "\n\n|cFFFFFFFF" .. tostring(element.MetaData.Name or "")
                .. " \226\128\148 " .. T("Version") .. " " .. tostring(index) .. "|r\n\n"
                .. "|cFFFF3030" .. T("This Action Cannot be Undone!") .. "|r",
            width       = 360,
            height      = 190,
            confirmText = T("Delete"),
            cancelText  = T("Cancel"),
            onConfirm   = function()
                GSE.ShiftVersionReferencesAfterDelete(element.MetaData, index)
                table.remove(element.Versions, index)
                if onChange then onChange() end
                onDeleted(math.min(index, #element.Versions))
            end,
        })
    end)
    del:SetCallback("OnEnter", function()
        GSE.CreateToolTip(T("Delete Version"), T("Delete this version."), editframe)
    end)
    del:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)

    -- The row aligns frame bottoms; the label box's frame runs 12 below its box.
    if del.SetFlowOffset then del:SetFlowOffset(0, 10) end
    row:AddChild(label)
    row:AddChild(del)
    container:AddChild(row)
end

--- Which version runs where: Default, then the PvE and PvP context overrides.
--- A context set to the Default version is cleared, as the sequence editor does.
--- `onChange()`, when given, runs after any of them changes.
--- scopeDropdown, optional: DrawElementScope's dropdown, sized with the
--- version dropdowns so the centred rows line up.
function GSE.GUI.DrawElementVersionConfig(editframe, container, element, onChange, scopeDropdown)
    element.MetaData = element.MetaData or {}
    local meta = element.MetaData
    -- Settings for contexts this client lacks have no row; they go on Save.
    GSE.DropUnusedContextVersions(meta)
    local list, order = elementVersionList(element)

    -- Laid out as the sequence Configuration page: Default Version centred,
    -- then PvE | PvP side by side, each dropdown running to its column's edge.
    local labelWidth = longestLabelWidth()
    local function dropdown(labelText, tip, value, set, fill)
        local dd = UI:Create("Dropdown")
        dd:SetWidth(ELEMENT_DEFAULT_DROPDOWN_WIDTH)
        if dd.SetDropdownStyle then dd:SetDropdownStyle(true) end
        dd:SetList(list, order)
        dd:SetValue(value)
        dd:SetCallback("OnValueChanged", function(_, _, key)
            set(tonumber(key))
            if onChange then onChange() end
        end)
        dd:SetCallback("OnEnter", function() GSE.CreateToolTip(labelText, tip, editframe) end)
        dd:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)
        if fill and dd.SetFlowFillRemaining then dd:SetFlowFillRemaining(true) end
        return inlineFieldRow(labelText, dd, labelWidth)
    end

    local defaultRow = dropdown(T("Default Version"), T("The version used where no other version has been configured."),
        tostring(meta.Default or 1), function(n) meta.Default = n end)
    if defaultRow.SetFlowHAlign then defaultRow:SetFlowHAlign("CENTER") end
    container:AddChild(defaultRow)
    -- 8 between Default Version and the PvE / PvP headings.
    addMetadataSpacer(container, 8)

    local headerBlock = METADATA_HEADER_HEIGHT + 10
    local columnHeight = headerBlock + math.max(#pveVersionConfigs, #pvpVersionConfigs) * INLINE_ROW_HEIGHT
    local minLabelWidth = versionLabelMinWidth()
    local minWidth = versionColumnMinWidth(minLabelWidth)
    local columns, versionRows = {}, {}
    for i, section in ipairs({{T("PvE"), pveVersionConfigs}, {T("PvP"), pvpVersionConfigs}}) do
        local column = metadataColumn(minWidth, columnHeight)
        local heading = metadataHeading(section[1], minWidth)
        heading:SetFullWidth(true)
        column:AddChild(heading)
        addMetadataSpacer(column, 10)
        for _, cfg in ipairs(section[2]) do
            local key = cfg.key
            local row = dropdown(cfg.label, cfg.tip, versionValue(meta, key), function(n)
                meta[key] = (n ~= tonumber(meta.Default)) and n or nil
            end, true)
            if row.SetFlowOffset then row:SetFlowOffset(METADATA_VERSION_ROW_INDENT, 0) end
            versionRows[#versionRows + 1] = row
            column:AddChild(row)
        end
        columns[i] = column
    end
    local defaultDropdown = defaultRow.children and defaultRow.children[2]
    addVersionColumns(container, columns[1], columns[2], minWidth, function(width)
        local rowLabelWidth = versionLabelWidth(width, labelWidth, minLabelWidth)
        fitVersionLabels(versionRows, rowLabelWidth)
        local ddWidth = columnDropdownWidth(width, rowLabelWidth)
        if defaultDropdown then defaultDropdown:SetWidth(ddWidth) end
        if scopeDropdown then scopeDropdown:SetWidth(ddWidth) end
    end)()
end

function GSE.GUI.SetupMetadata(editframe)
    editframe.GUIDrawMetadataEditor = function(container)
        GUIDrawMetadataEditor(editframe, container)
    end
    editframe.GUIDrawNotesEditor = function(container)
        GUIDrawNotesEditor(editframe, container)
    end
end

-- Shared: the read-only rendered notes panel, for the macro and variable
-- editors. `text` must already be WoW escape sequences (the server renders the
-- markdown: MetaData.Notes -> MetaData.Help for sequences, comments ->
-- commentsHelp for macros and variables).
--
-- The panel measures the note's height at its width, so it needs the real
-- content width. options.editframe, when given, supplies it the way the
-- sequence page does (metadataContentWidth); otherwise the container's current
-- width is used, which is still 0 on a page that has not been laid out yet.
function GSE.GUI.CreateReadOnlyNotesPanel(container, label, text, options)
    options = options or {}
    if not options.width and options.editframe then
        options.width = metadataContentWidth(options.editframe, container)
    end
    return addRenderedNotesPanel(container, label, text, options)
end

-- Shared: lets Editor_Variable (and others) build the same styled dependency box.
-- rows = list of {name, depType, author, updated} tables.
-- heading = string already built by caller.
function GSE.GUI.CreateDependencyWindow(container, heading, rows, options)
    local hideAuthor = options and options.hideAuthor
    local hideType   = options and options.hideType
    local gap        = (UI.NativeStyle and UI.NativeStyle.labelBoxGap) or 2
    -- Shorter default than the metadata window so it doesn't overrun the bottom
    -- of the editor frame. Sized for the column header + ~3 rows; scrolls beyond.
    local boxHeight  = (options and options.height) or 86
    -- Optional right inset so callers can align the panel with boxes above that
    -- reserve a scrollbar gutter (e.g. the macro page's editable boxes).
    local rightInset = options and options.rightInset

    -- Wrapper keeps heading flush against the box regardless of parent listGap
    local wrapper = UI:Create("SimpleGroup")
    wrapper:SetLayout("List")
    wrapper:SetFullWidth(true)
    if wrapper.SetListPadding then wrapper:SetListPadding(0, 0, 0, 0) end
    if wrapper.SetListGap     then wrapper:SetListGap(gap) end
    if rightInset and wrapper.SetListRightInset then wrapper:SetListRightInset(rightInset) end

    local depLabel = UI:Create("Label")
    depLabel:SetText(heading)
    depLabel:SetFullWidth(true)
    if depLabel.SetFontObject then depLabel:SetFontObject(GameFontNormal) end
    if depLabel.SetHeight then depLabel:SetHeight(20) end
    if depLabel.SetJustifyV then depLabel:SetJustifyV("BOTTOM") end
    if depLabel.label and depLabel.frame then
        depLabel.label:ClearAllPoints()
        depLabel.label:SetPoint("TOPLEFT",     depLabel.frame, "TOPLEFT",     2, 0)
        depLabel.label:SetPoint("BOTTOMRIGHT", depLabel.frame, "BOTTOMRIGHT", 0, 0)
    end
    disableTextWrap(depLabel)
    wrapper:AddChild(depLabel)

    local depBox = UI:Create("InlineGroup")
    depBox:SetTitle(" ")
    depBox:SetFullWidth(true)
    depBox:SetHeight(boxHeight)
    depBox:SetLayout("Fill")
    if depBox.title then depBox.title:SetText("") end
    if depBox.SetListPadding then depBox:SetListPadding(0, 0, 0, 0) end
    applyDependencyHeader(depBox, hideAuthor, hideType)

    local depScroll = UI:Create("ScrollFrame")
    depScroll:SetFullWidth(true)
    depScroll:SetFullHeight(true)
    depScroll:SetLayout("List")
    -- No scrollbar, as on the Configuration page; the mouse wheel scrolls.
    if depScroll.SetScrollBarEnabled then depScroll:SetScrollBarEnabled(false) end
    if depScroll.SetListPadding then depScroll:SetListPadding(2, DEPENDENCY_DATA_TOP_PADDING, 4, 2) end
    if depScroll.SetListGap then depScroll:SetListGap(0) end

    for _, row in ipairs(rows) do
        addDependencyRow(depScroll, row.name, row.depType, row.author or "", row.updated or "", hideAuthor, hideType)
    end

    depBox:AddChild(depScroll)
    wrapper:AddChild(depBox)
    container:AddChild(wrapper)
end
end
table.insert(ns.deferred, setup)
