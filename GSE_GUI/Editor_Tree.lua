local _, ns = ...
ns.deferred = ns.deferred or {}

local function setup()
local GSE = ns.GSE
local Statics = GSE.Static
local UI = GSE.UI
local L = GSE.L

if GSE.isEmpty(GSE.GUI) then GSE.GUI = {} end

-- Single padding value for all sides of every editor section panel.
-- Change this one number to adjust Config/Notes/Macros/Variables/Keybindings/AO/Skyriding.
GSE.GUI.CONTENT_PADDING = 20
local CONFIG_CONTENT_LEFT_PADDING = GSE.GUI.CONTENT_PADDING

-- ── Tree grouping ───────────────────────────────────────────────────────────
-- GSEOptions.editorTreeGrouping: "type" (Sequences / Variables / Macros, the
-- default), "class" (each class holds its sequences, variables and macros
-- together) or "collection" (what came through each collection). A grouped
-- tree puts a group node on top whose value starts with GROUP_PREFIX, and
-- under it each element's node carries its by-type path as its value -- so
-- the path below the group is exactly the by-type path, and every handler
-- works on it once the group segment is dropped (splitElementPath).
local GROUP_PREFIX = "GROUP:"
-- A class folder inside an area of the By Type tree (Variables > Paladin). Like
-- a group, it is only where the tree draws an element, not part of its path.
local FOLDER_PREFIX = "FOLDER:"

local function treeGrouping()
    local g = GSEOptions and GSEOptions.editorTreeGrouping
    if g == "class" or g == "collection" then return g end
    return "type"
end

-- A tree path's segments, the group segment of a grouped tree and any class
-- folder dropped.
local function splitElementPath(path)
    local parts = {("\001"):split(path or "")}
    if parts[1] and parts[1]:sub(1, #GROUP_PREFIX) == GROUP_PREFIX then table.remove(parts, 1) end
    for i = #parts, 1, -1 do
        if parts[i]:sub(1, #FOLDER_PREFIX) == FOLDER_PREFIX then table.remove(parts, i) end
    end
    return parts
end

-- A tree path with the group segment of a grouped tree and any class folder
-- dropped.
local function stripGroup(path)
    if type(path) ~= "string" then return path end
    return table.concat(splitElementPath(path), "\001")
end

--- A class folder for an area of the By Type tree: the class's name in its
--- colour and its icon, or Global for class 0. Sort a list of them with
--- GSE.GUI.SortClassFolders.
function GSE.GUI.ClassFolder(classid)
    local text, sortName
    if classid == 0 then
        text, sortName = L["Global"], L["Global"]
    else
        local classinfo, classfile = GetClassInfo(classid)
        local color = classfile and C_ClassColor and C_ClassColor.GetClassColor(classfile)
        sortName = classinfo or ("Class " .. tostring(classid))
        text = (color and classinfo) and WrapTextInColorCode(classinfo, color:GenerateHexColor()) or sortName
    end
    return {
        value = FOLDER_PREFIX .. tostring(classid),
        text = text,
        icon = classid ~= 0 and GSE.GetClassIcon(classid) or nil,
        children = {},
        gseClassID = classid,
        gseSortName = sortName,
    }
end

--- Classes alphabetically, Global last -- the order of the sequence tree.
function GSE.GUI.SortClassFolders(folders)
    table.sort(folders, function(a, b)
        if a.gseClassID == 0 then return false end
        if b.gseClassID == 0 then return true end
        return GSE.AlphabeticalTableSortAlgorithm(a.gseSortName or "", b.gseSortName or "")
    end)
end

local function SmoothEditorScrollFrame(scrollWidget)
    if not scrollWidget or scrollWidget.gseSmoothMouseWheel then return end
    scrollWidget.gseSmoothMouseWheel = true
end

GSE.GUI.SmoothEditorScrollFrame = SmoothEditorScrollFrame

local function ReportMacroOptionWarningsForText(text)
    if type(text) ~= "string" or text == "" then return end
    if GSE.DecodeMacroEditorText then text = GSE.DecodeMacroEditorText(text) end
    if GSE.UnEscapeString then text = GSE.UnEscapeString(text) end
    if type(text) ~= "string" or string.sub(text, 1, 1) ~= "/" then return end

    local lines = GSE.SplitMeIntoLines and GSE.SplitMeIntoLines(text) or {}
    for _, line in ipairs(lines) do
        local rest = string.match(line or "", "^%s*/%a+%s+(.*)")
        if rest and rest ~= "" and GSE.SafeSecureCmdOptionParse then
            GSE.SafeSecureCmdOptionParse(rest, false)
        end
    end
end

local function ReportMacroOptionWarningsForActionList(actions)
    if type(actions) ~= "table" then return end
    for _, action in ipairs(actions) do
        if type(action) == "table" then
            ReportMacroOptionWarningsForText(action.macro)
            if action.Type == Statics.Actions.Loop then
                ReportMacroOptionWarningsForActionList(action)
            elseif action.Type == Statics.Actions.If then
                ReportMacroOptionWarningsForActionList(action[1])
                ReportMacroOptionWarningsForActionList(action[2])
            end
        end
    end
end

local function ReportMacroOptionWarningsForSequence(sequence)
    if type(sequence) ~= "table" or type(sequence.Versions) ~= "table" then return end
    for _, versionData in pairs(sequence.Versions) do
        if type(versionData) == "table" then
            ReportMacroOptionWarningsForActionList(versionData.Actions)
        end
    end
end

local RESOURCE_LINKS = {
    {
        title = "GSE Tools - Official GSE Sequence Repository",
        icon = "Interface\\Addons\\GSE_GUI\\Assets\\GSE-Logo.png",
        url = "https://gse.tools"
    },
    {
        title = "TimothyLuke's GitHub - GSE Addon Repository / Issues",
        icon = Statics.Icons.Github,
        iconOffsetX = 2,
        url = "https://github.com/TimothyLuke/GSE-Advanced-Macro-Compiler"
    },
    {
        title = "GSE Official Addon / Tools / CompApp",
        icon = "Interface\\Addons\\GSE_GUI\\Assets\\discord.png",
        iconOffsetX = -3,
        url = "https://discord.com/invite/yUS9R4ZXZA"
    },
    {
        title = "GSE United - User/Creator Discord Community",
        icon = Statics.Icons.GSEUnited,
        iconSize = 58,
        rowHeight = 58,
        iconOffsetX = -10,
        contentOffsetX = -12,
        url = "https://discord.gg/gseunited"
    },
        {
        title = "GSE United - Website",
        icon = Statics.Icons.GSEUnited,
        iconSize = 58,
        rowHeight = 58,
        iconOffsetX = -10,
        contentOffsetX = -12,
        url = "https://gseunited.com"
    },{
        title = "Oak - YouTube",
        icon = Statics.Icons.Oak,
        url = "https://www.youtube.com/@oakensoul"
    },
    {
        title = "GSE Addon Patreon",
        icon = Statics.Icons.Patreon,
        rowOffsetY = 3,
        contentOffsetX = 0,
        url = "https://www.patreon.com/TimothyLuke"
    }
}

local resourcesFrame
local RESOURCE_GOLD = {1, 0.82, 0, 1}
local RESOURCE_BUTTON_TEXT = "|cFFFFFFFFGS|r|cFF00FFFFE|r|cFFFFFFFF:|r |cFFFFD100Resources|r"
local RESOURCE_BUTTON_WIDTH = 145
-- Width/height give the row's Flow layout (icon + URL box + Copy button) enough
-- room not to wrap the Copy button onto a second line, accounting for the
-- popup's border insets. Pair with RESOURCE_BODY_WIDTH below if adjusting.
local RESOURCE_FRAME_WIDTH = 640
local RESOURCE_FRAME_HEIGHT = 480
local RESOURCE_ROW_HEIGHT = 53
local RESOURCE_ICON_SIZE = 46
local RESOURCE_BODY_WIDTH = 278
local RESOURCE_COPY_WIDTH = 64
local RESOURCE_ROW_OFFSET_X = 8
local RESOURCE_ROW_STACK_LIFT = 10
local RESOURCE_ROW_FLOW_GAP = 2
local RESOURCE_COPY_OFFSET_Y = -8
local EDITOR_FOOTER_BUTTON_GAP = 6

local function SetResourceFrameTextColor(text, color)
    if not (text and text.SetTextColor and color) then return end
    if GSE.IsEllesmereUILoaded and GSE.IsEllesmereUILoaded() then
        text:SetTextColor(1, 1, 1, 1)
    else
        text:SetTextColor(unpack(color))
    end
end

local function GetResourceEditBox(editBox)
    if not editBox then return nil end
    return editBox.editBox or editBox.editbox or editBox
end

local function CopyResourceLink(editBox, link)
    local copied = false
    if C_Clipboard and C_Clipboard.SetClipboard then
        copied = pcall(function() C_Clipboard.SetClipboard(link) end)
    elseif SetClipboard then
        copied = pcall(function() SetClipboard(link) end)
    end

    local nativeEditBox = GetResourceEditBox(editBox)
    if nativeEditBox then
        nativeEditBox:SetFocus()
        nativeEditBox:HighlightText()
    end

    if resourcesFrame and resourcesFrame.SetStatusText then
        resourcesFrame:SetStatusText(copied and "Link copied." or "Link selected. Press Ctrl+C to copy.")
    end
end

local function SetResourceVersionTextHover(hovered)
    if not (resourcesFrame and resourcesFrame.statustext) then return end
    if resourcesFrame.statustext.GetFont and resourcesFrame.statustext.SetFont then
        if not resourcesFrame.versionTextBaseFont then
            local fontFile, fontSize, fontFlags = resourcesFrame.statustext:GetFont()
            if fontFile and fontSize then resourcesFrame.versionTextBaseFont = {fontFile, fontSize, fontFlags} end
        end
        if resourcesFrame.versionTextBaseFont then
            resourcesFrame.statustext:SetFont(
                resourcesFrame.versionTextBaseFont[1],
                hovered and math.floor((resourcesFrame.versionTextBaseFont[2] * 1.14) + 0.5) or resourcesFrame.versionTextBaseFont[2],
                resourcesFrame.versionTextBaseFont[3]
            )
            return
        end
    end
    if resourcesFrame.statustext.SetScale then resourcesFrame.statustext:SetScale(hovered and 1.08 or 1) end
end

local function UpdateResourceVersionHitBox()
    if not (resourcesFrame and resourcesFrame.versionHitBox and resourcesFrame.statustext) then return end
    local textWidth = resourcesFrame.statustext.GetStringWidth and resourcesFrame.statustext:GetStringWidth() or 0
    local textHeight = resourcesFrame.statustext.GetStringHeight and resourcesFrame.statustext:GetStringHeight() or 0
    resourcesFrame.versionHitBox:ClearAllPoints()
    resourcesFrame.versionHitBox:SetSize(math.max(1, math.ceil(textWidth)), math.max(12, math.ceil(textHeight) + 6))
    resourcesFrame.versionHitBox:SetPoint("CENTER", resourcesFrame.statustext, "CENTER", 0, 0)
end

-- Generic: wire a FontString so double-clicking it opens the version copy
-- popup. Mirrors the popup's hover/tooltip behavior using the FontString's
-- own font (not the resourcesFrame globals) so it works on any host frame.
local function AttachVersionLinkHitBox(parentFrame, statusText)
    if not (parentFrame and statusText) then return nil end
    local hitBox = CreateFrame("Button", nil, parentFrame)
    hitBox:RegisterForClicks("LeftButtonUp")
    hitBox:EnableMouse(true)

    local baseFont
    local function setHover(hovered)
        if not (statusText.GetFont and statusText.SetFont) then return end
        if not baseFont then
            local f, s, x = statusText:GetFont()
            if f and s then baseFont = {f, s, x} end
        end
        if baseFont then
            statusText:SetFont(baseFont[1], hovered and math.floor((baseFont[2] * 1.14) + 0.5) or baseFont[2], baseFont[3])
        end
    end

    local function resize()
        local w = statusText.GetStringWidth  and statusText:GetStringWidth()  or 0
        local h = statusText.GetStringHeight and statusText:GetStringHeight() or 0
        hitBox:ClearAllPoints()
        hitBox:SetSize(math.max(1, math.ceil(w)), math.max(12, math.ceil(h) + 6))
        hitBox:SetPoint("CENTER", statusText, "CENTER", 0, 0)
    end

    hitBox:SetScript("OnMouseDown", function(self)
        local now = GetTime and GetTime() or 0
        if now - (self.lastClick or 0) <= 0.35 then
            self.lastClick = 0
            if GSE.GUIShowVersionCopyWindow then GSE.GUIShowVersionCopyWindow() end
            return
        end
        self.lastClick = now
    end)
    hitBox:SetScript("OnEnter", function(self)
        setHover(true); resize()
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
        GameTooltip:SetText("GSE Version")
        GameTooltip:AddLine("Double-click: Copy version", 1, 1, 1)
        GameTooltip:Show()
    end)
    hitBox:SetScript("OnLeave", function()
        setHover(false); resize()
        if GameTooltip then GameTooltip:Hide() end
    end)

    if hitBox.SetFrameLevel and parentFrame.GetFrameLevel then
        hitBox:SetFrameLevel((parentFrame:GetFrameLevel() or 0) + 80)
    end
    resize()
    hitBox.Resize = resize
    return hitBox
end
GSE.GUI.AttachVersionLinkHitBox = AttachVersionLinkHitBox

local function EnsureResourceVersionHitBox()
    if not (resourcesFrame and resourcesFrame.frame and resourcesFrame.statustext) then return end
    resourcesFrame.statustext:ClearAllPoints()
    resourcesFrame.statustext:SetPoint("BOTTOMLEFT", resourcesFrame.frame, "BOTTOMLEFT", 14, 21)
    resourcesFrame.statustext:SetPoint("TOPRIGHT", resourcesFrame.frame, "BOTTOMRIGHT", -14, 47)
    resourcesFrame.statustext:SetJustifyH("CENTER")
    resourcesFrame.statustext:SetJustifyV("MIDDLE")

    if not resourcesFrame.versionHitBox then
        resourcesFrame.versionHitBox = CreateFrame("Button", nil, resourcesFrame.frame)
        resourcesFrame.versionHitBox:RegisterForClicks("LeftButtonUp")
        resourcesFrame.versionHitBox:EnableMouse(true)
        resourcesFrame.versionHitBox:SetScript(
            "OnMouseDown",
            function()
                local now = GetTime and GetTime() or 0
                if now - (resourcesFrame.lastVersionClick or 0) <= 0.35 then
                    resourcesFrame.lastVersionClick = 0
                    if GSE.GUIShowVersionCopyWindow then GSE.GUIShowVersionCopyWindow() end
                    return
                end
                resourcesFrame.lastVersionClick = now
            end
        )
        resourcesFrame.versionHitBox:SetScript(
            "OnEnter",
            function(self)
                SetResourceVersionTextHover(true)
                UpdateResourceVersionHitBox()
                if not GameTooltip then return end
                GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
                GameTooltip:SetText("GSE Version")
                GameTooltip:AddLine("Double-click: Copy version", 1, 1, 1)
                GameTooltip:Show()
            end
        )
        resourcesFrame.versionHitBox:SetScript(
            "OnLeave",
            function()
                SetResourceVersionTextHover(false)
                UpdateResourceVersionHitBox()
                if GameTooltip then GameTooltip:Hide() end
            end
        )
    end

    UpdateResourceVersionHitBox()
    if resourcesFrame.versionHitBox.SetFrameLevel and resourcesFrame.frame.GetFrameLevel then
        resourcesFrame.versionHitBox:SetFrameLevel((resourcesFrame.frame:GetFrameLevel() or 0) + 80)
    end
    resourcesFrame.versionHitBox:Show()
end

local function PrepareResourceEditBox(editBox)
    local nativeEditBox = GetResourceEditBox(editBox)
    if not nativeEditBox then return end

    nativeEditBox:SetAutoFocus(false)
    nativeEditBox:SetFontObject(ChatFontNormal or GameFontHighlightSmall)
    nativeEditBox:SetCursorPosition(0)
    nativeEditBox:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    nativeEditBox:SetScript("OnEscapePressed", function(self)
        self:HighlightText(0, 0)
        self:ClearFocus()
    end)
    nativeEditBox:SetScript("OnMouseUp", function(self)
        self:SetFocus()
        self:HighlightText()
    end)
end

local function CreateResourceRow(parent, resource, index)
    local row = UI:Create("SimpleGroup")
    local rowHeight = resource.rowHeight or RESOURCE_ROW_HEIGHT
    row:SetFullWidth(true)
    row:SetHeight(rowHeight)
    row:SetFlowOffset(RESOURCE_ROW_OFFSET_X, (((index or 1) - 1) * RESOURCE_ROW_STACK_LIFT) + (resource.rowOffsetY or 0))
    row:SetLayout("Flow")
    row:SetFlowPadding(0, 0, 0, 0)
    row:SetFlowGap(RESOURCE_ROW_FLOW_GAP)
    row:SetFlowVAlign("CENTER")

    local icon = UI:Create("Icon")
    icon:SetImage(resource.icon)
    local iconSize = resource.iconSize or RESOURCE_ICON_SIZE
    icon:SetImageSize(iconSize, iconSize)
    icon:SetHoverImageSize(iconSize, iconSize)
    icon:SetFlowOffset(resource.iconOffsetX or 0, resource.iconOffsetY or 0)
    icon:SetHoverLocked(true)
    if icon.SetElvUISubduedIcon then icon:SetElvUISubduedIcon(false) end
    if icon.SetElvUIIconBackgroundShown then icon:SetElvUIIconBackgroundShown(false) end
    row:AddChild(icon)

    local contentOffsetX = resource.contentOffsetX or 0
    local contentOffsetY = resource.contentOffsetY or 0

    local body = UI:Create("SimpleGroup")
    -- Fill the space between the icon and the right-pinned Copy button so the
    -- URL box adapts to the popup's real content width (UI-scale independent).
    -- RESOURCE_BODY_WIDTH stays as the fallback width before the flow lays out.
    body:SetWidth(RESOURCE_BODY_WIDTH)
    body:SetFlowFillRemaining(true)
    body:SetHeight(rowHeight)
    body:SetFlowOffset(contentOffsetX, contentOffsetY)
    body:SetLayout("List")
    body:SetListPadding(0, 1, 0, 0)
    body:SetListGap(2)

    local title = UI:Create("Label")
    title:SetText(resource.title)
    title:SetFullWidth(true)
    title:SetHeight(20)
    title:SetFontObject(GameFontNormal)
    title:SetJustifyH("LEFT")
    title:SetJustifyV("MIDDLE")
    if GSE.IsEllesmereUILoaded and GSE.IsEllesmereUILoaded() then
        title:SetColor(1, 1, 1, 1)
    else
        title:SetColor(unpack(RESOURCE_GOLD))
    end
    if title.text and title.text.SetWordWrap then title.text:SetWordWrap(false) end
    body:AddChild(title)

    local editBox = UI:Create("EditBox")
    editBox:SetCompactNoLabel(true)
    editBox:SetFullWidth(true)
    editBox:SetHeight(26)
    editBox:SetText(resource.url)
    PrepareResourceEditBox(editBox)
    body:AddChild(editBox)

    row:AddChild(body)

    local copyButton = UI:Create("Button")
    copyButton:SetText("Copy")
    copyButton:SetWidth(RESOURCE_COPY_WIDTH)
    copyButton:SetHeight(24)
    -- Pin Copy to the row's right edge. Right-aligned flow children skip the
    -- wrap check, so Copy can never spill onto the next row's icon. The body
    -- (flowFillRemaining) reserves this width, so the two never overlap. X
    -- offset is fixed (not contentOffsetX) so every row's Copy lines up.
    copyButton:SetFlowRightAlign(true)
    copyButton:SetFlowOffset(0, contentOffsetY + RESOURCE_COPY_OFFSET_Y)
    copyButton:SetCallback("OnClick", function() CopyResourceLink(editBox, resource.url) end)
    row:AddChild(copyButton)

    parent:AddChild(row)
end

local function ReleaseEditorFooterButtons(editframe)
    if editframe and editframe.SetFooterShown then editframe:SetFooterShown(false) end
end

local function PositionEditorFooterButtons(editframe)
    if editframe and editframe.SetFooterShown then editframe:SetFooterShown(true) end
end

-- Render the resource rows (and optional subtitle) into any AceGUI container.
-- Used by ShowResourcesPopup AND by the Settings panel's Resources canvas so
-- both surfaces present identical content from one source.
local function DrawResourcesContent(container, opts)
    if not (container and container.AddChild) then return end
    opts = opts or {}
    local showSubtitle = opts.showSubtitle
    if showSubtitle == nil then showSubtitle = true end

    if showSubtitle then
        local subtitle = UI:Create("Heading")
        subtitle:SetText("Copy and Paste Links")
        subtitle:SetFullWidth(true)
        subtitle:SetHeight(22)
        subtitle:SetFontObject(GameFontHighlightSmall)
        subtitle:SetJustifyH("CENTER")
        subtitle:SetJustifyV("MIDDLE")
        container:AddChild(subtitle)
    end

    for index, resource in ipairs(RESOURCE_LINKS) do
        CreateResourceRow(container, resource, index)
    end
end

GSE.GUI.DrawResourcesContent = DrawResourcesContent
-- Also expose the popup dimensions so external callers can size their own
-- container to match the popup's "as a group" footprint.
GSE.GUI.RESOURCE_FRAME_WIDTH  = RESOURCE_FRAME_WIDTH
GSE.GUI.RESOURCE_FRAME_HEIGHT = RESOURCE_FRAME_HEIGHT

local function ShowResourcesPopup(owner)
    if not resourcesFrame then
        resourcesFrame = UI:Create("Frame")
        resourcesFrame:SetTitle("Resources")
        resourcesFrame:SetSize(RESOURCE_FRAME_WIDTH, RESOURCE_FRAME_HEIGHT)
        resourcesFrame:SetLayout("List")
        -- Left/right content padding for THIS popup only (the editor/debugger
        -- windows are unaffected). 20 each side, restoring the earlier margin.
        resourcesFrame:SetListPadding(20, 12, 20, 8)
        resourcesFrame:SetListGap(8)
        resourcesFrame:SetResizable(false)
        -- TOOLTIP strata sits above the Blizzard Settings panel
        -- (FULLSCREEN_DIALOG); frameLevel 200 lifts the popup above other
        -- TOOLTIP-strata frames like the GSE menu so it isn't obscured.
        UI.MakePopup(resourcesFrame.frame, {frameLevel = 200})

        if resourcesFrame.titletext then
            SetResourceFrameTextColor(resourcesFrame.titletext, RESOURCE_GOLD)
        end

        DrawResourcesContent(resourcesFrame)
    end

    resourcesFrame:SetStatusText("GSE: " .. tostring(GSE.VersionString or ""))
    resourcesFrame:ClearAllPoints()
    -- Position the Resources popup near screen centre, nudged 15px right of
    -- centre, regardless of which frame opened it.
    resourcesFrame:SetPoint("CENTER", UIParent, "CENTER", 15, 0)
    resourcesFrame:Show()
    EnsureResourceVersionHitBox()
end

GSE.GUI.ShowResourcesPopup = ShowResourcesPopup

local function GetSequenceEditorOptions()
    if not GSEOptions then return nil end
    if GSE.isEmpty(GSEOptions.frameLocations) then GSEOptions.frameLocations = {} end
    if GSE.isEmpty(GSEOptions.frameLocations.sequenceeditor) then
        GSEOptions.frameLocations.sequenceeditor = {}
    end
    return GSEOptions.frameLocations.sequenceeditor
end

local function SequenceEditorPathExists(path)
    if GSE.isEmpty(path) then return false end
    local unique = splitElementPath(path)
    if unique[1] ~= "Sequences" or #unique < 4 then return false end

    local elements = GSE.split(unique[3] or "", ",")
    local classid = tonumber(elements[1])
    local id = elements[3]
    if not classid or GSE.isEmpty(id) then return false end
    if not GSE.SequenceEnvelope(id, classid) then return false end

    local key = unique[#unique]
    if key == "config" or key == "notes" then return true end
    local version = tonumber(key)
    if not version then return false end

    GSE.EnsureSequenceLoaded(classid, id)
    local loadedSeq = GSE.Library[classid] and GSE.Library[classid][id]
    return loadedSeq and loadedSeq.Versions and loadedSeq.Versions[version] ~= nil
end

local function SaveLastSequenceEditorPath(group, unique)
    if unique[1] ~= "Sequences" or #unique < 4 or unique[#unique] == "newversion" then return end
    local opts = GetSequenceEditorOptions()
    if not opts then return end
    opts.lastSequencePath = group
    -- Remembered per class as well. The single path above belongs to whichever
    -- class was used last, and the editor drops it when this character's tree
    -- cannot show it -- so logging in on another character landed on New
    -- Sequence. Kept per class, each one comes back to where it left off, and a
    -- Shaman's sequence is never opened on a Demon Hunter.
    local elements = GSE.split(unique[3] or "", ",")
    local pathClass = tonumber(elements[1])
    if pathClass then
        opts.lastSequencePathByClass = opts.lastSequencePathByClass or {}
        opts.lastSequencePathByClass[pathClass] = group
    end
end

-- A version that is not saved yet is not somewhere to come back to (Tim on
-- #2263): the Editor reopens on the last saved page it was on, and the page is
-- remembered once the version is saved (the Save button calls this again).
-- editframe.SavedVersions is how many versions the saved sequence has.
local function rememberSequencePage(editframe, group, unique, id)
    local version = tonumber(unique[#unique])
    if version and editframe.SequenceID == id and version > (editframe.SavedVersions or version) then
        editframe.unsavedPage = { group, unique }
        return
    end
    editframe.unsavedPage = nil
    SaveLastSequenceEditorPath(group, unique)
end

--- The Editor is closing: versions added and never saved leave the tree with
--- it. New Version shows them from GSE.Library, which outlives the Editor.
function GSE.GUI.DropUnsavedVersions(editframe)
    local versions = editframe.Sequence and editframe.Sequence.Versions
    local classid, id = tonumber(editframe.OrigClassID or editframe.ClassID), editframe.SequenceID
    if not (versions and editframe.SavedVersions and #versions > editframe.SavedVersions) then return end
    if not (classid and id and GSE.Library[classid]) then return end
    GSE.Library[classid][id] = nil
    GSE.EnsureSequenceLoaded(classid, id)
end

--- The open sequence was changed somewhere else: an import, a merge, another
--- window. With nothing unsaved here the Editor takes the stored sequence as
--- its working copy again and draws the open page from it, so a version a
--- merge added opens and the Configuration page shows the default it moved
--- (#2296: both waited for a /reload). With something unsaved it keeps what it
--- has, and the caller says the view is behind, as before. True when it
--- reloaded.
function GSE.GUI.AdoptRemoteSequence(editframe)
    local classid, id = tonumber(editframe.OrigClassID or editframe.ClassID), editframe.SequenceID
    if not (classid and id and editframe.Sequence and editframe.LoadedSequence) then return false end
    -- The page in the pane holds the tables of the copy about to be replaced,
    -- so it is only replaced when that page can be drawn again.
    local status = editframe.treeContainer and (editframe.treeContainer.status or editframe.treeContainer.localstatus)
    local selected = status and status.selected
    if not (selected and selected:find(tostring(id), 1, true)) then return false end
    if not GSE.SameSequenceContent(editframe.Sequence, editframe.LoadedSequence) then return false end
    if not GSE.SequenceEnvelope(id, classid) then return false end
    -- The key a tree node carries is class, spec, id; the loader reads class and id.
    GSE.GUILoadEditor(editframe, classid .. ",0," .. id)
    C_Timer.After(0, function()
        GSE.GUI.SelectEditorTreePath(editframe, selected)
    end)
    return true
end

function GSE.GUI.GetLastSequenceEditorPath()
    local opts = GetSequenceEditorOptions()
    local path = opts and opts.lastSequencePath
    -- Builds before #2036 wrote the Global class node as the string "GLOBAL";
    -- it is the classid, 0, now. Rewrite a path saved by one of those so the
    -- first session after upgrading still lands on the node it names. Drop this
    -- once those saved variables have aged out.
    if path then
        local migrated = path:gsub("^Sequences\001GLOBAL\001", "Sequences\0010\001")
        if migrated ~= path then
            path = migrated
            opts.lastSequencePath = path
        end
    end
    if SequenceEditorPathExists(path) then return path end
    if opts then opts.lastSequencePath = nil end
    return nil
end

--- The last sequence opened on `classid`, or nil. Asked when the most recent
--- sequence belongs to a class this character's tree cannot show.
function GSE.GUI.GetLastSequenceEditorPathForClass(classid)
    classid = tonumber(classid)
    local opts = GetSequenceEditorOptions()
    local byClass = opts and opts.lastSequencePathByClass
    if not (classid and byClass) then return nil end
    local path = byClass[classid]
    if SequenceEditorPathExists(path) then return path end
    byClass[classid] = nil
    return nil
end

-- Drop everything the editor remembers about where the user last was: the
-- sequence path used by GSE.ShowSequences, the per-class paths behind it, and
-- the last node of the Variables, Macros and Bindings areas
-- (GSE.GUI.GetLastAreaNode). They all live in the same saved-variable table and are
-- written as you click around, so forgetting means clearing every one of them
-- -- leaving the per-class table behind would reopen on the next login exactly
-- what the option asked to forget. Called from PLAYER_LOGOUT when
-- GSEOptions.forgetLastSequenceOnLogout is set; the state is still kept during
-- the session, so only the next login sees a fresh editor.
function GSE.GUI.ForgetLastSequenceEditorNode()
    local opts = GetSequenceEditorOptions()
    if not opts then return end
    opts.lastSequencePath = nil
    opts.lastSequencePathByClass = nil
    opts.lastNodeByArea = nil
    -- Retired: the area/key/classid trio the old RestoreLastNode read.
    opts.lastArea = nil
    opts.lastKey = nil
    opts.lastClassId = nil
end

function GSE.GUI.SelectEditorTreePath(editor, path)
    if not (editor and editor.treeContainer and path) then return end
    editor.forceTreeSelection = true
    editor.treeContainer:SelectByValue(path)
end

-- The open mode each non-sequence area reopens through: GSE.ShowVariables,
-- GSE.ShowMacros, GSE.ShowKeyBindings. Each area remembers its own last node,
-- as Sequences do (SaveLastSequenceEditorPath), and its Show* selects it, so
-- every area comes back on the page it was left on, in the tree as well as
-- the pane.
local AREA_OPEN_MODE = {VARIABLES = "variables", Macro = "macros", KEYBINDINGS = "keybindings"}
-- Pages that create something are not a place to come back to, as New
-- Sequence is not.
local AREA_NEW_NODE = {VARIABLES = "NEWVARIABLES"}
-- How deep a node is that opens a page of its own: a variable's or a macro's
-- Configuration, Notes - Help or version. A node above it opens none (the
-- area's own, New Variable) or passes the click on to one that does, which is
-- then the one remembered. The area's own node was remembered: a click on
-- "Variables" left the sequence in the pane, and after a /reload the editor
-- came back on Variables with an empty pane (Larry, 2026-11-23).
local AREA_PAGE_DEPTH = {VARIABLES = 3, Macro = 4}
local function isAreaPage(unique)
    return #unique >= (AREA_PAGE_DEPTH[unique[1]] or 1)
end

local function SaveLastAreaNode(unique)
    local area = unique[1]
    local opts = GetSequenceEditorOptions()
    if not (opts and AREA_OPEN_MODE[area]) then return end
    if not isAreaPage(unique) then return end
    opts.openMode = AREA_OPEN_MODE[area]
    if unique[2] and unique[2] == AREA_NEW_NODE[area] then return end
    -- Nor is New Version: coming back to it would make another.
    if unique[#unique] == "newversion" then return end
    opts.lastNodeByArea = opts.lastNodeByArea or {}
    opts.lastNodeByArea[area] = table.concat(unique, "\001")
end

-- Whether `path` is a node of the tree as built: the stored node is gone once
-- its variable or macro is deleted, its talent loadout removed, or Keybindings
-- are switched off.
local function treeHasPath(nodes, path, prefix)
    for _, node in ipairs(nodes or {}) do
        local value = prefix and (prefix .. "\001" .. tostring(node.value)) or tostring(node.value)
        if value == path then return true end
        if node.children and path:sub(1, #value + 1) == value .. "\001"
            and treeHasPath(node.children, path, value) then
            return true
        end
    end
    return false
end

--- The node `area` was last left on, if this editor's tree still has it.
function GSE.GUI.GetLastAreaNode(editor, area)
    local opts = GetSequenceEditorOptions()
    local path = opts and opts.lastNodeByArea and opts.lastNodeByArea[area]
    if not path then return nil end
    -- A node that opens no page, remembered by an older build.
    if not isAreaPage(splitElementPath(path)) then
        opts.lastNodeByArea[area] = nil
        return nil
    end
    local tree = editor and editor.treeContainer
    local treePath = tree and tree.gseTreePath and tree.gseTreePath(path) or path
    if tree and treeHasPath(tree.tree, treePath) then return path end
    opts.lastNodeByArea[area] = nil
    return nil
end

--- Whether `area` was left on a page of its own (GSE.GUI.GetLastAreaNode
--- without the tree, which is not built yet when the editor is reopened).
function GSE.GUI.HasLastAreaPage(area)
    local opts = GetSequenceEditorOptions()
    local path = opts and opts.lastNodeByArea and opts.lastNodeByArea[area]
    return path ~= nil and isAreaPage(splitElementPath(path))
end

-- ---------------------------------------------------------------------------
-- Right-click context menus, keyed by tree "area" (unique[1])
-- ---------------------------------------------------------------------------

local function isBrokenSeq(classid, id)
    local cid = tonumber(classid)
    if not cid or GSE.isEmpty(id) then return false end
    for _, c in ipairs(GSE.CorruptSequences or {}) do
        if tonumber(c.classid) == cid and c.id == id then return true end
    end
    local libSeq = GSE.Library[cid] and GSE.Library[cid][id]
    return libSeq ~= nil and GSE.IsSequenceStructurallyBroken(libSeq)
end

local function onRightClick_Sequences(editframe, container, group, unique, classid, id)
    -- The tree node carries the id; what the user reads is the label.
    local sequencename = GSE.SequenceName(id, tonumber(classid))
    MenuUtil.CreateContextMenu(
        editframe.frame,
        function(ownerRegion, rootDescription)
            -- ponytail: a flagged corrupt/broken seq can't be edited/duplicated/
            -- exported (those call FindSequence -> DecodeMessage on broken data and
            -- crash). Offer Delete only.
            if not GSE.isEmpty(id) and isBrokenSeq(classid, id) then
                rootDescription:CreateTitle(L["Corrupt Sequence"])
                rootDescription:CreateButton(L["Delete"], function()
                    editframe.GUIDeleteSequence(classid, id)
                    if editframe.ManageTree then editframe.ManageTree() end
                end)
                return
            end
            rootDescription:CreateTitle(L["Sequence Editor"])
            rootDescription:CreateButton(L["New"], function()
                if editframe.loaded then
                    container:ReleaseChildren()
                    editframe.loaded = nil
                end
                local rightContainer = UI:Create("SimpleGroup")
                rightContainer:SetFullWidth(true)
                rightContainer:SetLayout("List")
                GSE.GUILoadEditor(editframe)
                container:AddChild(rightContainer)
            end)
            if not GSE.isEmpty(id) and not GSE.isEmpty(sequencename) then
                local rcSeq = GSE.GetSequence(id, tonumber(classid))
                -- Protected/foreign content (noExport) is not owned by this user,
                -- so it cannot be copied — the Duplicate option is shown greyed out.
                local isProtected = rcSeq and rcSeq.MetaData and rcSeq.MetaData.noExport
                local dupButton = rootDescription:CreateButton(L["Duplicate"], function()
                    UI.ShowInputDialog({
                        owner      = editframe,
                        title      = L["Duplicate"],
                        prompt     = L["Enter NEW Name for the Duplicated Sequence:"],
                        note       = L["-sequence will receive a new gse.tools id-"],
                        default    = sequencename .. "Copy",
                        acceptText = L["Create"],
                        maxLetters = 60,
                        onAccept   = function(name)
                            GSE.GUIDuplicateSequence(editframe, classid, id, name)
                        end,
                    })
                end)
                if dupButton and dupButton.SetEnabled then
                    dupButton:SetEnabled(not isProtected)
                end
                if not isProtected then
                    rootDescription:CreateButton(L["Export"], function()
                        GSE.GUIExport(classid, id, "SEQUENCE")
                    end)
                end
                rootDescription:CreateButton(L["Send"], function()
                    GSE.GUIShowTransmissionGui(sequencename, editframe)
                end)
                if GSE.OnTreeContextMenuExtras then
                    GSE.OnTreeContextMenuExtras(rootDescription, {sequencename = sequencename, id = id, group = group, unique = unique})
                end
                rootDescription:CreateButton(L["Chat Link"], function()
                    GSE.UI.ShowLinkDialog({
                        owner      = editframe,
                        title      = L["Chat Link"],
                        prompt     = L["Copy this Link and Paste into a Chat Window."],
                        link       = GSE.SequenceChatPattern(sequencename, classid),
                        buttonText = CLOSE,
                        note       = L["Text selected. Press Ctrl+C to Copy"],
                    })
                end)
            end
            rootDescription:CreateButton(L["Bindings"], function()
                GSE.ShowKeyBindings(editframe)
            end)
            if not GSE.isEmpty(id) then
                rootDescription:CreateButton(L["Delete"], function()
                    editframe.GUIDeleteSequence(classid, id)
                end)
            end
        end
    )
end

local function addShareButtons(editframe, rootDescription, kind, name, group, unique)
    local shareable = GSE.IsShareableElement(kind, name)
    local sendButton = rootDescription:CreateButton(L["Send"], function()
        GSE.GUIShowTransmissionGui(kind .. ":" .. name, editframe)
    end)
    if sendButton and sendButton.SetEnabled then sendButton:SetEnabled(shareable) end
    if GSE.OnTreeContextMenuExtras then
        GSE.OnTreeContextMenuExtras(rootDescription, {sequencename = name, group = group, unique = unique})
    end
    local linkButton = rootDescription:CreateButton(L["Chat Link"], function()
        GSE.UI.ShowLinkDialog({
            owner      = editframe,
            title      = L["Chat Link"],
            prompt     = L["Copy this Link and Paste into a Chat Window."],
            link       = GSE.ElementChatPattern(kind, name),
            buttonText = CLOSE,
            note       = L["Text selected. Press Ctrl+C to Copy"],
        })
    end)
    if linkButton and linkButton.SetEnabled then linkButton:SetEnabled(shareable) end
end

local function onRightClick_VARIABLES(editframe, container, group, unique, key)
    MenuUtil.CreateContextMenu(
        editframe.frame,
        function(ownerRegion, rootDescription)
            rootDescription:CreateTitle(L["Variable Editor"])
            rootDescription:CreateButton(L["New"], function()
                GSE.GUINewVariablePrompt(editframe)
            end)
            -- The Variables heading and New Variable: nothing to act on.
            if GSE.isEmpty(key) or key == "NEWVARIABLES" or GSE.Store("variable")[key] == nil then return end
            local varOk, varDecoded = GSE.DecodeMessage(GSE.Store("variable")[key])
            local isProtected = not varOk or GSE.IsProtectedAtRest(GSE.Store("variable")[key], varDecoded)
                or (type(varDecoded) == "table" and varDecoded.noExport) and true or false
            local dupButton = rootDescription:CreateButton(L["Duplicate"], function()
                UI.ShowInputDialog({
                    owner      = editframe,
                    title      = L["Duplicate"],
                    prompt     = L["Enter NEW Name for the Duplicated Variable:"],
                    default    = key .. "Copy",
                    acceptText = L["Create"],
                    maxLetters = 60,
                    onAccept   = function(name)
                        GSE.GUIDuplicateVariable(editframe, key, name)
                    end,
                })
            end)
            if dupButton and dupButton.SetEnabled then dupButton:SetEnabled(not isProtected) end
            if not isProtected then
                rootDescription:CreateButton(L["Export"], function()
                    GSE.GUIExport(nil, key, "VARIABLE")
                end)
            end
            addShareButtons(editframe, rootDescription, "variable", key, group, unique)
            rootDescription:CreateButton(L["Delete"], function()
                -- Asked first, as a sequence's and a macro's Delete are.
                GSE.UI.ShowConfirmDialog({
                    owner       = editframe,
                    title       = L["Delete Variable"],
                    message     = L["Are you sure you want to Delete"]
                        .. "\n\n|cFFFFFFFF" .. tostring(key) .. "|r\n\n"
                        .. L["This will Delete the Variable and all Versions."]
                        .. "\n\n|cFFFF3030" .. L["This Action Cannot be Undone!"] .. "|r",
                    width       = 360,
                    height      = 220,
                    confirmText = L["Delete"],
                    cancelText  = L["Cancel"],
                    onConfirm   = function()
                        GSE.DeleteVariable(key)
                        -- Its unsaved edits go with it, as the Configuration
                        -- page's Delete Variable drops them; left, a new
                        -- variable of the same name would open on them.
                        local draft = editframe.variableDraft
                        if draft and (draft.name == key or draft.storedKey == key) then
                            editframe.variableDraft = nil
                        end
                        if editframe.loaded then
                            container:ReleaseChildren()
                            editframe.loaded = nil
                        end
                        editframe.ManageTree()
                    end,
                })
            end)
        end
    )
end

local function storedMacroNode(name)
    local store = GSE.Store("macro")
    if type(store) ~= "table" then return nil end
    if GSE.IsStoredMacroNode(store[name]) then return store[name] end
    local bucket = store[GSE.CharacterMacroBucketKey()]
    local node = type(bucket) == "table" and bucket[name] or nil
    return GSE.IsStoredMacroNode(node) and node or nil
end

local function onRightClick_Macro(editframe, container, group, unique, slot)
    slot = tonumber(slot)
    local mname = slot and GetMacroInfo(slot)
    MenuUtil.CreateContextMenu(
        editframe.frame,
        function(ownerRegion, rootDescription)
            rootDescription:CreateTitle(L["Macro Editor"])
            rootDescription:CreateButton(L["New"], function()
                GSE.GUINewMacroPrompt(editframe)
            end)
            if not mname then return end
            local node = storedMacroNode(mname)
            -- Sealed, or protected content: not this player's to copy.
            local isProtected = node ~= nil
                and (type(node.GSEProtected) == "string" or GSE.IsProtectedContent(node))
            local dupButton = rootDescription:CreateButton(L["Duplicate"], function()
                UI.ShowInputDialog({
                    owner      = editframe,
                    title      = L["Duplicate"],
                    prompt     = L["Enter NEW Name for the Duplicated Macro:"],
                    default    = mname:sub(1, 12) .. "Copy",
                    acceptText = L["Create"],
                    maxLetters = 16,
                    onAccept   = function(name)
                        GSE.GUIDuplicateMacro(editframe, mname, name)
                    end,
                })
            end)
            if dupButton and dupButton.SetEnabled then dupButton:SetEnabled(not isProtected) end
            if not isProtected then
                rootDescription:CreateButton(L["Export"], function()
                    GSE.GUIExport(nil, mname, "MACRO")
                end)
            end
            addShareButtons(editframe, rootDescription, "macro", mname, group, unique)
            -- The same confirm and delete as the Configuration page's Delete Macro.
            rootDescription:CreateButton(L["Delete"], function()
                editframe.confirmDeleteMacro(mname, container)
            end)
        end
    )
end

-- A collection's group node (the "collection" grouping): act on everything it
-- brought at once. `key` as in GSE.KnownCollections.
local function onRightClick_Collection(editframe, key)
    local info = GSE.KnownCollections and GSE.KnownCollections()[key]
    if not info then return end
    MenuUtil.CreateContextMenu(
        editframe.frame,
        function(ownerRegion, rootDescription)
            rootDescription:CreateTitle(info.name or key)
            rootDescription:CreateButton(L["Export this Collection"], function()
                GSE.GUIExportCollection(key)
            end)
            rootDescription:CreateButton(L["Remove this Collection's Elements"], function()
                GSE.UI.ShowConfirmDialog({
                    owner       = editframe,
                    title       = L["Remove this Collection's Elements"],
                    message     = string.format(L["Delete everything that came only through %s? Anything another collection also brought is kept, and only forgets %s."],
                        "|cFFFFFFFF" .. tostring(info.name or key) .. "|r", tostring(info.name or key))
                        .. "\n\n|cFFFF3030" .. L["This Action Cannot be Undone!"] .. "|r",
                    width       = 380,
                    height      = 230,
                    confirmText = L["Delete"],
                    cancelText  = L["Cancel"],
                    onConfirm   = function()
                        local deleted, released = GSE.RemoveCollection(key, true)
                        GSE.Print(string.format(L["%s: %d deleted, %d kept for other collections."],
                            tostring(info.name or key), deleted, released), L["Collections"])
                        if editframe.ManageTree then editframe.ManageTree() end
                    end,
                })
            end)
            rootDescription:CreateButton(L["Forget this Collection"], function()
                GSE.RemoveCollection(key, false)
                if editframe.ManageTree then editframe.ManageTree() end
            end)
        end
    )
end

-- ---------------------------------------------------------------------------
-- Left-click handlers, keyed by area
-- ---------------------------------------------------------------------------

local SECTION_HEADER_HEIGHT  = 40   -- space above the grey line
local SECTION_HEADER_LEFT    = 10   -- right shift
local SECTION_ICON_SIZE      = 28   -- icon size
local SECTION_FONT_HEIGHT    = 30   -- text row height
local SECTION_HEADER_TOP     = 10   -- container top padding for any grey-line section header

-- help: a function. The row then has a ? at its right end that runs it, for
-- a page whose help is otherwise a tab's flyout, which goes with the tabs
-- (Larry, 2026-11-24: "add a ? Icon incase the user has the tabs off").
local function addSectionDivider(container, title, icon, help)
    if title then
        -- Account for container top padding so content centres in the full visible space
        local containerTop = GSE.GUI.CONTENT_PADDING or 20
        local totalSpace   = containerTop + SECTION_HEADER_HEIGHT
        local top = math.max(0, math.floor(totalSpace / 2 - SECTION_FONT_HEIGHT / 2) - containerTop)

        local headerRow = UI:Create("SimpleGroup")
        headerRow:SetFullWidth(true)
        headerRow:SetHeight(SECTION_HEADER_HEIGHT)
        headerRow:SetLayout("Flow")
        if headerRow.SetFlowGap     then headerRow:SetFlowGap(10) end
        if headerRow.SetFlowPadding then headerRow:SetFlowPadding(SECTION_HEADER_LEFT, top, 0, 0) end

        if icon then
            local titleIcon = UI:Create("Icon")
            titleIcon:SetImage(icon)
            titleIcon:SetImageSize(SECTION_ICON_SIZE, SECTION_ICON_SIZE)
            if titleIcon.SetHoverImageSize then titleIcon:SetHoverImageSize(SECTION_ICON_SIZE, SECTION_ICON_SIZE) end
            titleIcon:SetWidth(SECTION_ICON_SIZE + 2)
            titleIcon:SetHeight(SECTION_FONT_HEIGHT)
            if titleIcon.SetHoverLocked then titleIcon:SetHoverLocked(true) end
            headerRow:AddChild(titleIcon)
        end

        local heading = UI:Create("Heading")
        heading:SetText(title)
        heading:SetWidth(400)
        heading:SetHeight(SECTION_FONT_HEIGHT)
        if heading.SetJustifyH then heading:SetJustifyH("LEFT") end
        if heading.SetJustifyV then heading:SetJustifyV("MIDDLE") end
        if heading.SetColor    then heading:SetColor(1, 1, 1, 1) end
        if heading.frame then
            local fs = heading.frame.GetFontString and heading.frame:GetFontString()
            if not fs then fs = heading.label or heading.text end
            if fs and fs.SetFont then
                local face, size, flags = GameFontNormalHuge:GetFont()
                if face then fs:SetFont(face, size or 16, flags) end
            end
        end
        headerRow:AddChild(heading)
        if help then
            local helpIcon = UI:Create("Icon")
            helpIcon:SetImage(Statics.Icons.Help)
            helpIcon:SetImageSize(SECTION_ICON_SIZE, SECTION_ICON_SIZE)
            helpIcon:SetWidth(SECTION_ICON_SIZE + 2)
            helpIcon:SetHeight(SECTION_FONT_HEIGHT)
            helpIcon:SetCallback("OnEnter", function(widget)
                GameTooltip:SetOwner(widget.frame, "ANCHOR_RIGHT")
                GameTooltip:SetText(L["Help"], 1, 1, 1)
                GameTooltip:Show()
            end)
            helpIcon:SetCallback("OnLeave", function() GameTooltip:Hide() end)
            helpIcon:SetCallback("OnClick", function()
                GameTooltip:Hide()
                help()
            end)
            -- At the row's right end, as far in as the title is at the left.
            -- The help page's way back is drawn on this spot (Editor.lua,
            -- PAGE_CORNER_ICON): move one, move the other.
            helpIcon.flowRightAlign = true
            helpIcon.flowXOffset = -SECTION_HEADER_LEFT
            headerRow:AddChild(helpIcon)
        end
        container:AddChild(headerRow)
    end

    local divider = UI:Create("SimpleGroup")
    divider:SetFullWidth(true)
    divider:SetHeight(1)
    local line = divider.frame and divider.frame:CreateTexture(nil, "ARTWORK")
    if line then
        line:SetAllPoints(divider.frame)
        line:SetColorTexture(1, 1, 1, 0.22)
    end
    container:AddChild(divider)
end


-- Add a scrollable content area as a child of the tree-group's right pane
-- and return the inner ScrollFrame for callers to add page content into.
-- This is used by the Variables / Macros / Keybindings click handlers — none
-- of which had a scroll wrapper before. With MIN_EDITOR_HEIGHT now 500 (was
-- 800), their content can easily exceed the visible height; adding the
-- scroll here keeps everything reachable. Sequences already has its own
-- staticHeader+scrollcontainer pattern in onClick_Sequences so it isn't
-- routed through this helper.
local function makeScrollableRightPane(container)
    -- Outer Fill wrapper takes the whole right pane.
    local outer = UI:Create("SimpleGroup")
    outer:SetFullWidth(true)
    outer:SetFullHeight(true)
    outer:SetLayout("Fill")

    -- ScrollFrame inside the wrapper holds the page content. AceGUI's
    -- ScrollFrame uses List layout for children by default and engages
    -- scrollbars automatically when content height exceeds the frame.
    local scroll = UI:Create("ScrollFrame")
    -- No per-area SetScrollStep here: inherit the live, Options-driven scroll
    -- speed (NativeUI SCROLL_STEP, set by the "Editor Scroll Speed" slider).
    -- A hardcoded step (was 96) pinned self.scrollStep, so the slider — which
    -- only updates the global SCROLL_STEP — had no effect on this pane.
    if scroll.SetListPadding then
        scroll:SetListPadding(CONFIG_CONTENT_LEFT_PADDING, SECTION_HEADER_TOP, CONFIG_CONTENT_LEFT_PADDING, CONFIG_CONTENT_LEFT_PADDING)
    end
    outer:AddChild(scroll)
    scroll:SetFullWidth(true)
    scroll:SetFullHeight(true)

    container:AddChild(outer)
    SmoothEditorScrollFrame(scroll)
    return scroll
end


-- ---------------------------------------------------------------------------
-- InitEditorFooterButtons(editframe)
-- Creates footer buttons ONCE and registers them with AddFooterChild.
-- Guarded by editframe.footerInitialized so repeat calls are no-ops.
-- onClick_Sequences must NEVER call AddFooterChild itself — only SetFooterShown.
-- ---------------------------------------------------------------------------
local function InitEditorFooterButtons(editframe)
    if editframe.footerInitialized then return end
    editframe.footerInitialized = true

    local editOptionsbutton = UI:Create("Button")
    editOptionsbutton:SetText(L["Options"])
    editOptionsbutton:SetWidth(100)
    if editOptionsbutton.SetElvUIBackgroundShown then editOptionsbutton:SetElvUIBackgroundShown(true) end
    editOptionsbutton:SetCallback("OnClick", function() GSE.OpenOptionsPanel(editframe) end)
    editOptionsbutton:SetCallback("OnEnter", function()
        GSE.CreateToolTip(L["Options"], L["Opens the GSE Options window"], editframe)
    end)
    editOptionsbutton:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)

    local resourcesButton = UI:Create("Button")
    resourcesButton:SetText(RESOURCE_BUTTON_TEXT)
    resourcesButton:SetWidth(RESOURCE_BUTTON_WIDTH)
    if resourcesButton.SetElvUIBackgroundShown then resourcesButton:SetElvUIBackgroundShown(true) end
    resourcesButton:SetCallback("OnClick", function() GSE.GUI.ShowResourcesPopup(editframe) end)
    resourcesButton:SetCallback("OnEnter", function()
        GSE.CreateToolTip("Resources", "All GSE Support, Tools, Sequences, Community, Patreon Links.", editframe)
    end)
    resourcesButton:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)

    local transbutton = UI:Create("Button")
    transbutton:SetText(L["Send"])
    transbutton:SetWidth(100)
    if transbutton.SetElvUIBackgroundShown then transbutton:SetElvUIBackgroundShown(true) end
    transbutton:SetCallback("OnClick", function()
        GSE.GUIShowTransmissionGui(editframe.SequenceID, editframe)
    end)
    transbutton:SetCallback("OnEnter", function()
        GSE.CreateToolTip(
            L["Send"],
            L["Send this sequence to another GSE player who is on the same server as you are."],
            editframe
        )
    end)
    transbutton:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)

    local savebutton = UI:Create("Button")
    savebutton:SetText(L["Save"])
    savebutton:SetWidth(100)
    if savebutton.SetElvUIBackgroundShown then savebutton:SetElvUIBackgroundShown(true) end
    savebutton:SetCallback(
        "OnClick",
        function()
            if editframe.RefreshMacroLimitSaveState and not editframe:RefreshMacroLimitSaveState() then
                GSE.Print(
                    L["One or more MacroBlocks are over 255 characters. Shorten them before saving."],
                    "ERROR"
                )
                return
            end
            if GSE.isEmpty(editframe.invalidPause) then
                local _, _, _, tocversion = GetBuildInfo()
                editframe.Sequence.MetaData.ManualIntervention = true
                editframe.Sequence.MetaData.GSEVersion = GSE.VersionNumber
                editframe.Sequence.MetaData.EnforceCompatability = true
                editframe.Sequence.MetaData.TOC = tocversion
                editframe.SequenceName = GSE.UnEscapeString(editframe.SequenceName or "")
                editframe.save = true
                ReportMacroOptionWarningsForSequence(editframe.Sequence)
                local queued = editframe.GUIUpdateSequenceDefinition(
                    editframe.ClassID,
                    editframe.SequenceName,
                    editframe.Sequence
                )
                if queued then
                    -- Saved: a new version is somewhere to come back to now.
                    editframe.SavedVersions = #editframe.Sequence.Versions
                    local page = editframe.unsavedPage
                    if page then rememberSequencePage(editframe, page[1], page[2], editframe.SequenceID) end
                    if GSE.ProcessOOCQueue and not (InCombatLockdown and InCombatLockdown()) then
                        C_Timer.After(0, function()
                            if not (InCombatLockdown and InCombatLockdown()) then
                                GSE:ProcessOOCQueue()
                            end
                        end)
                    end
                    editframe:SetStatusText(L["Save pending for "] .. editframe.SequenceName)
                    editframe.newname = nil
                else
                    editframe.save = nil
                end
            else
                GSE.Print(
                    L["Error processing Custom Pause Value.  You will need to recheck your sequences."],
                    "ERROR"
                )
            end
        end
    )
    savebutton:SetCallback("OnEnter", function()
        GSE.CreateToolTip(L["Save"], L["Save the changes made to this sequence"], editframe)
    end)
    savebutton:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)
    editframe.SaveButton = savebutton

    -- Export reads editframe.ClassID / editframe.SequenceID at click time so it
    -- always reflects the currently-loaded sequence, not a stale init-time closure.
    local exportbutton = UI:Create("Button")
    exportbutton:SetText(L["Export"])
    exportbutton:SetWidth(100)
    if exportbutton.SetElvUIBackgroundShown then exportbutton:SetElvUIBackgroundShown(true) end
    exportbutton:SetCallback("OnClick", function()
        local sequence = editframe.SequenceID and GSE.GetSequence(editframe.SequenceID)
        if sequence and sequence.MetaData and sequence.MetaData.noExport then
            if editframe.SetStatusText then editframe:SetStatusText(L["This sequence is unable to be exported."]) end
            return
        end
        GSE.GUIExport(editframe.ClassID, editframe.SequenceID, "SEQUENCE")
    end)
    exportbutton:SetCallback("OnEnter", function()
        GSE.CreateToolTip(L["Export"], L["Export this sequence."], editframe)
    end)
    exportbutton:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)

    local debugbutton = UI:Create("Button")
    debugbutton:SetText(L["Debug"])
    debugbutton:SetWidth(100)
    if debugbutton.SetElvUIBackgroundShown then debugbutton:SetElvUIBackgroundShown(true) end
    debugbutton:SetCallback("OnClick", function()
        if GSE.GUIDebugFrame and GSE.GUIDebugFrame.IsShown and GSE.GUIDebugFrame:IsShown() then
            if GSE.GUICloseDebugWindow then
                GSE.GUICloseDebugWindow()
            else
                GSE.GUIDebugFrame:Hide()
            end
            return
        end
        if GSE.GUIShowDebugWindow then GSE.GUIShowDebugWindow() end
    end)
    debugbutton:SetCallback("OnEnter", function()
        GSE.CreateToolTip(L["Debug"], L["Open or close the sequence debugger."], editframe)
    end)
    debugbutton:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)

    local recordbutton = UI:Create("Button")
    recordbutton:SetText(L["Record"])
    recordbutton:SetWidth(100)
    if recordbutton.SetElvUIBackgroundShown then recordbutton:SetElvUIBackgroundShown(true) end
    recordbutton:SetCallback("OnClick", function()
        if GSE.GUIRecordFrame then GSE.GUIRecordFrame:Show() end
    end)
    recordbutton:SetCallback("OnEnter", function()
        GSE.CreateToolTip(L["Record"], L["GSE: Record your rotation to a sequence."], editframe)
    end)
    recordbutton:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)

    local delbutton = UI:Create("Button")
    delbutton:SetText(L["Delete Sequence"])
    delbutton:SetWidth(130)
    if delbutton.SetElvUIBackgroundShown then delbutton:SetElvUIBackgroundShown(true) end
    delbutton:SetCallback("OnClick", function()
        local cid = editframe.ClassID
        editframe.GUIDeleteSequence(cid, editframe.SequenceID)
        editframe.ManageTree()
    end)
    delbutton:SetCallback("OnEnter", function()
        GSE.CreateToolTip(L["Delete Sequence"], L["Delete this sequence.  This is not able to be undone."], editframe)
    end)
    delbutton:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)

    editframe.PositionEditorFooterButtons = PositionEditorFooterButtons
    if editframe.SetFooterHeight then editframe:SetFooterHeight(52) end
    if editframe.SetFooterBottomOffset then editframe:SetFooterBottomOffset(30) end
    if editframe.SetFooterContentGap then editframe:SetFooterContentGap(6) end
    if editframe.SetFooterGap then editframe:SetFooterGap(EDITOR_FOOTER_BUTTON_GAP) end
    if editframe.SetFooterRowGap then editframe:SetFooterRowGap(4) end
    if editframe.SetFooterAlignment then editframe:SetFooterAlignment("CENTER") end
    -- Reset to a fresh table so AddFooterChild never inserts into sectionFooterChildrenCache
    -- if ShowSectionFooter ran before this initializer.
    editframe.footerChildren = {}
    if editframe.AddFooterChild then
        editframe:AddFooterChild(savebutton, 1)
        editframe:AddFooterChild(delbutton, 1)
        editframe:AddFooterChild(exportbutton, 1)
        editframe:AddFooterChild(editOptionsbutton, 1)
        editframe:AddFooterChild(resourcesButton, 1)
        editframe:AddFooterChild(transbutton, 2)
        editframe:AddFooterChild(recordbutton, 2)
        editframe:AddFooterChild(debugbutton, 2)
    end
    -- Cache the sequence button set so ShowSequenceFooter / ShowSectionFooter
    -- can swap footerChildren without ever creating or destroying widgets.
    editframe.sequenceFooterChildrenCache = editframe.footerChildren
end

-- ---------------------------------------------------------------------------
-- InitSectionFooterButtons(editframe)
-- Creates the section-page footer (Resources button, centered) ONCE.
-- Guarded by editframe.sectionFooterInitialized.
-- ---------------------------------------------------------------------------
local function InitSectionFooterButtons(editframe)
    if editframe.sectionFooterInitialized then return end
    editframe.sectionFooterInitialized = true

    local resourcesButton = UI:Create("Button")
    resourcesButton:SetText(RESOURCE_BUTTON_TEXT)
    resourcesButton:SetWidth(RESOURCE_BUTTON_WIDTH)
    if resourcesButton.SetElvUIBackgroundShown then resourcesButton:SetElvUIBackgroundShown(true) end
    resourcesButton:SetCallback("OnClick", function() GSE.GUI.ShowResourcesPopup(editframe) end)
    resourcesButton:SetCallback("OnEnter", function()
        GSE.CreateToolTip("Resources", "All GSE Support, Tools, Sequences, Community, Patreon Links.", editframe)
    end)
    resourcesButton:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)

    -- Register directly with the footer frame so layoutFooterChildren can position it,
    -- but store in a SEPARATE cache — never mixed into sequenceFooterChildrenCache.
    resourcesButton.footerRow = 1
    resourcesButton.parent = editframe
    if editframe.footer and resourcesButton.frame then
        resourcesButton.frame:SetParent(editframe.footer)
    end
    editframe.sectionFooterChildrenCache = { resourcesButton }
end

-- ---------------------------------------------------------------------------
-- ShowSequenceFooter / ShowSectionFooter
-- Swap footerChildren between the two cached sets, then trigger layout.
-- NEVER call AddFooterChild after init — that appends and causes duplicates.
-- ---------------------------------------------------------------------------
local function HideFooterCache(cache)
    if not cache then return end
    for _, child in ipairs(cache) do
        if child.frame then child.frame:Hide() end
    end
end

local function ShowSequenceFooter(editframe)
    InitEditorFooterButtons(editframe)
    HideFooterCache(editframe.sectionFooterChildrenCache)
    editframe.footerChildren = editframe.sequenceFooterChildrenCache
    if editframe.SetFooterShown then editframe:SetFooterShown(true) end
    if editframe.DoFooterLayout then editframe:DoFooterLayout() end
end

local function ShowSectionFooter(editframe)
    InitSectionFooterButtons(editframe)
    HideFooterCache(editframe.sequenceFooterChildrenCache)
    editframe.footerChildren = editframe.sectionFooterChildrenCache
    if editframe.SetFooterHeight then editframe:SetFooterHeight(52) end
    if editframe.SetFooterBottomOffset then editframe:SetFooterBottomOffset(30) end
    if editframe.SetFooterContentGap then editframe:SetFooterContentGap(6) end
    if editframe.SetFooterGap then editframe:SetFooterGap(EDITOR_FOOTER_BUTTON_GAP) end
    if editframe.SetFooterRowGap then editframe:SetFooterRowGap(4) end
    if editframe.SetFooterAlignment then editframe:SetFooterAlignment("CENTER") end
    if editframe.SetFooterShown then editframe:SetFooterShown(true) end
    if editframe.DoFooterLayout then editframe:DoFooterLayout() end
end

local function onClick_KEYBINDINGS(editframe, container, group, unique)
    if not unique then return end

    -- GSE binds no keys itself, so there is no chooser and there are no
    -- keybind pages: the Bindings node, and a Keybindings node saved by an
    -- older build, land on the current spec's Button Bindings.
    if #unique == 1 or unique[2] == "KB" then
        if editframe.treeContainer and editframe.treeContainer.SelectByValue then
            editframe.forceTreeSelection = true
            editframe.treeContainer:SelectByValue(GSE.GUI.BindingsPath("AO", GSE.CurrentSpecKey()))
        end
        return
    end

    -- An area or its class node has no page of its own: open the spec the
    -- player is in.  The tree is area > class > spec > loadout.  A path from
    -- before the class level (a last-open node saved by an older build) has
    -- no class there, and lands here too.
    if #unique == 2 or #unique == 3 or (#unique > 3 and unique[3] ~= tostring(GSE.GetCurrentClassID())) then
        if editframe.treeContainer and editframe.treeContainer.SelectByValue then
            editframe.forceTreeSelection = true
            editframe.treeContainer:SelectByValue(GSE.GUI.BindingsPath(unique[2], GSE.CurrentSpecKey()))
        end
        return
    end

    ShowSectionFooter(editframe)

    -- The tree stops at spec, and at the spec's talent loadouts.  Paths are
    -- KEYBINDINGS \001 <KB|AO> \001 <class> \001 <spec> [\001 <loadout>]
    -- (GSE.GUI.BindingsPath): every client has a node per spec
    -- (GSE.BindingSpecs).  Everything below a scope is a row on the panel, so
    -- there is nothing deeper to parse.
    local kbtype = unique[2]
    local specialization, loadout = unique[4], unique[5]

    local function makeRightContainer(withDivider)
        -- Build a scrollable wrapper inside the right pane. The scroll engages
        -- automatically if the keybind form (which can include many rows for
        -- spec + button combinations) exceeds the editor's visible height.
        local rc = makeScrollableRightPane(container)
        if withDivider then
            addSectionDivider(rc, withDivider.title, withDivider.icon, withDivider.help)
        end
        return rc
    end

    if kbtype == "AO" and specialization then
        if editframe.loaded then container:ReleaseChildren(); editframe.loaded = nil end
        -- The keybind guide, while GSE's help is turned on: reachable here
        -- with the tabs off, where the Bindings tab's ? is not.
        local help = GSE.HelpEnabled() and function() GSE.GUI.OpenEditorPage(editframe, "help") end or nil
        -- The key, as its row in the tree has (Larry, 2026-11-24).
        local rc = makeRightContainer({title = L["Button Bindings"] or "Button Bindings", icon = Statics.Icons.Keybindings, help = help})
        editframe.showKeybind(nil, nil, specialization, loadout, "AO", rc)
        editframe.loaded = true
        editframe:SetTitle("GSE: " .. (L["Button Bindings"] or "Button Bindings"))
    end
end

-- The corrupt-sequence panels' fonts, shared by every one of them: all text at
-- GSE's Huge size, the "GSE Addon" header half again as big, same face.
--
-- Applied with SetFont, never SetFontObject -- the same way addSectionDivider
-- sizes its title. Labels are pooled, and resetForReuse hands one back with its
-- original font set explicitly; an explicit font outranks SetFontObject, so on a
-- recycled label the bigger font silently did nothing. It only ever showed on a
-- freshly built one, which is why it looked right once and then went away.
local function CorruptPanelFonts()
    local file, size, flags = GameFontNormalHuge:GetFont()
    size = size or 20
    return {header = {file, math.floor(size * 1.5), flags}, text = {file, size, flags}}
end

-- A version node the loaded sequence does not have. New Version shows its node
-- from GSE.Library before any Save, so the node -- and the last page remembered
-- for it -- outlives an Editor closed, or moved to another sequence, without
-- saving. Drawing it indexed a nil version. Put the tree back on what is saved
-- and open the sequence's Configuration instead. True when it did.
local function leaveMissingVersion(editframe, classid, id, path, key)
    local versions = editframe.Sequence and editframe.Sequence.Versions
    if versions and versions[tonumber(key)] then return false end
    classid = tonumber(classid)
    if classid and GSE.Library[classid] then
        GSE.Library[classid][id] = nil
        GSE.EnsureSequenceLoaded(classid, id)
    end
    if editframe.ManageTree then editframe.ManageTree() end
    local configPath = table.concat(path, "\001") .. "\001config"
    C_Timer.After(0, function()
        GSE.GUI.SelectEditorTreePath(editframe, configPath)
    end)
    return true
end

local function onClick_Sequences(editframe, container, group, unique, path, key, classid, id)
    if #unique < 3 then return end
    -- A sequence page: updates are matched by SequenceID/SequenceName again.
    if editframe.SetOpenElement then editframe:SetOpenElement(nil, nil) end
    -- The node carries the id; the label is for the user.
    local sequencename = GSE.SequenceName(id, tonumber(classid)) or tostring(id)
    -- ponytail: never load a corrupt/broken seq into the editor — the decode
    -- crashes (Serialisation DecodeMessage on unreadable data). Surface it and
    -- stop; use right-click -> Delete to remove it.
    if not GSE.isEmpty(id) and isBrokenSeq(classid, id) then
        -- Say so in the editor rather than in chat, and offer the two ways out.
        ReleaseEditorFooterButtons(editframe)
        container:ReleaseChildren()
        editframe.loaded = nil
        local function closePanel()
            container:ReleaseChildren()
            editframe.loaded = nil
            if editframe.ManageTree then editframe.ManageTree() end
        end
        local rc = makeScrollableRightPane(container)
        addSectionDivider(rc, L["Corrupt Sequence"], "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
        -- The same lines /gse checksequencesforerrors prints for this sequence.
        -- One that failed to decode is not in the Library to check; it gets the
        -- text the load-time corrupt-sequence popup shows for it.
        local cid = tonumber(classid)
        local seq = cid and GSE.Library[cid] and GSE.Library[cid][id]
        local lines, issues = {}, {}
        if seq and GSE.CheckSequenceStructure then
            lines[1] = string.format(L["Issues found in '%s' (class library %d):"], tostring(sequencename), cid)
            for _, issue in ipairs(GSE.CheckSequenceStructure(cid, sequencename, seq)) do
                lines[#lines + 1] = "  - " .. issue
                issues[#issues + 1] = issue
            end
        else
            lines[1] = string.format(L["GSE_CORRUPT_SEQUENCE_TEXT"], tostring(sequencename), cid or 0)
        end

        -- The panel lays the same words out to read at a glance. It is cut from
        -- the translated message at the quoted name rather than retyped, so it
        -- keeps following whatever the scan says; a translation that does not
        -- quote the name that way just stays on one line.
        local panelLabels = {}   -- re-measured once shown; see below
        local header = UI:Create("Label")
        header:SetFullWidth(true)
        if header.SetFont then header:SetFont(unpack(CorruptPanelFonts().header)) end
        if header.SetJustifyH then header:SetJustifyH("CENTER") end
        header:SetText(Statics.GSEString .. " Addon")
        -- Sized once the panel has laid out, to centre the block on the panel.
        local centreSpacer = UI:Create("Spacer")
        if centreSpacer.SetFullWidth then centreSpacer:SetFullWidth(true) end
        centreSpacer:SetHeight(1)
        rc:AddChild(centreSpacer)
        rc:AddChild(header)
        panelLabels[#panelLabels + 1] = header

        local quoted = "'" .. tostring(sequencename) .. "'"
        local headline = lines[1]:gsub(":%s*$", "")
        local body = headline
        local qStart, qEnd = headline:find(quoted, 1, true)
        if seq and qStart then
            local before = headline:sub(1, qStart - 1):gsub("%s+$", "")
            local after = headline:sub(qEnd + 1):gsub("^%s+", "")
            body = GSEOptions.CommandColour .. "Error" .. Statics.StringReset .. " " .. before
                .. "\n|cFFFFFFFF" .. quoted .. "|r\n" .. after
        end
        for _, issue in ipairs(issues) do
            body = body .. "\n\n- " .. issue .. " -"
        end
        local message = UI:Create("Label")
        message:SetFullWidth(true)
        if message.SetFont then message:SetFont(unpack(CorruptPanelFonts().text)) end
        if message.SetJustifyH then message:SetJustifyH("CENTER") end
        message:SetText(body)
        rc:AddChild(message)
        panelLabels[#panelLabels + 1] = message
        -- ...and in chat too, printed the way the scan prints them.
        GSE.Print(lines[1], "Error")
        for i = 2, #lines do GSE.Print(lines[i]) end
        -- A missing spec is fixable right here: offer the spec rather than make
        -- Delete the only way out. Tested with the tree's own rule -- would the
        -- same sequence, given a spec, still be broken? -- so the picker shows
        -- only when choosing one actually fixes it.
        local specFixes = seq and type(seq.MetaData) == "table" and GSE.isEmpty(seq.MetaData.SpecID)
            and not GSE.IsSequenceStructurallyBroken({MetaData = {SpecID = 0}, Versions = seq.Versions, Macros = seq.Macros})
        if specFixes then
            local pickLabel = UI:Create("Label")
            pickLabel:SetFullWidth(true)
            if pickLabel.SetFont then pickLabel:SetFont(unpack(CorruptPanelFonts().text)) end
            if pickLabel.SetJustifyH then pickLabel:SetJustifyH("CENTER") end
            pickLabel:SetText(L["Pick a Spec"])
            rc:AddChild(pickLabel)
            panelLabels[#panelLabels + 1] = pickLabel
            local specRow = UI:Create("SimpleGroup")
            specRow:SetFullWidth(true)
            specRow:SetLayout("Flow")
            if specRow.SetFlowHAlign then specRow:SetFlowHAlign("CENTER") end
            local specPicker = UI:Create("Dropdown")
            specPicker:SetLabel("")
            specPicker:SetWidth(250)
            if specPicker.SetDropdownStyle then specPicker:SetDropdownStyle(true) end
            -- What a sequence stored under class `cid` can take without moving
            -- class: that class and its specs, or Global for class 0 -- the
            -- editor's Specialization/Class ID list, cut to the class.
            local specList, specOrder, specButton = GSE.GUI.SpecChoices(cid)
            specPicker:SetList(specList, specOrder)
            if specPicker.SetButtonTextMap then specPicker:SetButtonTextMap(specButton) end
            specPicker:SetCallback("OnValueChanged", function(_, _, key)
                local sid = tonumber(key)
                if not sid then return end
                seq.MetaData.SpecID = sid
                seq.LastUpdated = GSE.GetTimestamp()
                -- Saved the way the editor's Save does it: queued, so the
                -- write and recompile land out of combat.
                GSE.EnqueueOOC({action = "Replace", id = id, sequencename = sequencename, sequence = seq, classid = cid})
                closePanel()
            end)
            specRow:AddChild(specPicker)
            rc:AddChild(specRow)
            local orLabel = UI:Create("Label")
            orLabel:SetFullWidth(true)
            if orLabel.SetFont then orLabel:SetFont(unpack(CorruptPanelFonts().text)) end
            if orLabel.SetJustifyH then orLabel:SetJustifyH("CENTER") end
            orLabel:SetText(L["Or"])
            rc:AddChild(orLabel)
            panelLabels[#panelLabels + 1] = orLabel
        end
        local buttons = UI:Create("SimpleGroup")
        buttons:SetFullWidth(true)
        buttons:SetLayout("Flow")
        if buttons.SetFlowHAlign then buttons:SetFlowHAlign("CENTER") end
        local deleteButton = UI:Create("Button")
        deleteButton:SetText(L["Delete"])
        deleteButton:SetWidth(150)
        deleteButton:SetCallback("OnClick", function()
            editframe.GUIDeleteSequence(classid, id, closePanel)
        end)
        buttons:AddChild(deleteButton)
        -- Repair only when it can actually fix something here; otherwise
        -- Delete is the only way out and is the only button shown.
        local canRepair = false
        for _, issue in ipairs(issues) do
            if GSE.IsAutoFixableSequenceIssue and GSE.IsAutoFixableSequenceIssue(issue) then
                canRepair = true
            end
        end
        if canRepair then
            local repairButton = UI:Create("Button")
            repairButton:SetText(L["Repair"])
            repairButton:SetWidth(150)
            repairButton:SetCallback("OnClick", function()
                GSE.ScanMacrosForErrors()
                closePanel()
            end)
            buttons:AddChild(repairButton)
        end
        rc:AddChild(buttons)
        -- Centre the block vertically on the whole panel, title area included.
        -- Measured a frame later, once layout has landed, and straight from the
        -- geometry: the panel is the viewport's top to bottom, the block is the
        -- header's top to the buttons' bottom, measured with the spacer at 1px.
        -- The spacer grows by how far the block sits above centre -- one direct
        -- computation, not a loop chasing its own result.
        C_Timer.After(0, function()
            -- Clicked away already: these widgets may be back in the pool.
            if centreSpacer.parent ~= rc or not rc.scrollframe then return end
            -- Re-measure every label now that it is on screen at full width.
            -- A label sizes itself when its text is set, and one fresh out of
            -- the pool gets that text before it is shown or widened -- the big
            -- font could then measure as a single line, and the rest of the
            -- message was cut off behind "...". Depended on the pool, so only
            -- sometimes.
            for _, label in ipairs(panelLabels) do label:SetText(label:GetText()) end
            if rc.DoLayout then rc:DoLayout() end
            -- Centre a frame later again, once the re-measured layout has landed.
            C_Timer.After(0, function()
                if centreSpacer.parent ~= rc or not rc.scrollframe then return end
                local viewTop = rc.scrollframe:GetTop()
                local viewBottom = rc.scrollframe:GetBottom()
                local blockTop = header.frame:GetTop()
                local blockBottom = buttons.frame:GetBottom()
                if not (viewTop and viewBottom and blockTop and blockBottom) then return end
                -- Where the block's top has to be for its middle to sit on the
                -- panel's middle; the 1px spacer grows by the difference.
                local wantTop = (viewTop + viewBottom) / 2 + (blockTop - blockBottom) / 2
                centreSpacer:SetHeight(math.max(1, math.floor(1 + blockTop - wantTop)))
                if rc.DoLayout then rc:DoLayout() end
            end)
        end)
        editframe.loaded = true
        editframe:SetTitle("GSE: " .. L["Corrupt Sequence"])
        return
    end
    rememberSequencePage(editframe, group, unique, id)
    ReleaseEditorFooterButtons(editframe)

    -- The native widget layer has no widget pool, so stale child frames must be
    -- cleared even if a prior draw failed before setting loaded.
    container:ReleaseChildren()
    editframe.loaded = nil

    -- Helper that returns the right pane's actual usable height. Querying
    -- the AceGUI container's content frame gives us a number that matches
    -- the real visible area regardless of which frame template the editor
    -- uses (ButtonFrameTemplate on retail = ~70 px chrome; BasicFrameTemplate
    -- WithInset on MoP / Classic = ~85-95 px chrome). A fixed offset can't
    -- satisfy both; the prior 70 worked on retail but cut MoP content off.
    -- The PANE_BOTTOM_MARGIN trims inner-pane padding so the content frame
    -- doesn't overflow the editor's bottom chrome (sub-panels were rendering
    -- ~20 px past the visible area before this margin was applied).
    local PANE_BOTTOM_MARGIN = 20
    local function getScrollAreaHeight()
        local pane = (container and container.content) or (container and container.frame)
        if pane and pane.GetHeight then
            local h = pane:GetHeight()
            if h and h > 100 then return math.max(80, h - PANE_BOTTOM_MARGIN) end
        end
        -- Conservative fallback (slightly larger than the old -70 so MoP
        -- doesn't clip if the query fails entirely).
        return math.max(80, (editframe.Height or 760) - 85 - PANE_BOTTOM_MARGIN)
    end
    editframe.GetScrollAreaHeight = getScrollAreaHeight

    local basecontainer = UI:Create("SimpleGroup")
    basecontainer:SetLayout("List")
    basecontainer:SetFullWidth(true)
    basecontainer:SetHeight(getScrollAreaHeight())
    local staticHeaderContainer = UI:Create("SimpleGroup")
    staticHeaderContainer:SetFullWidth(true)
    staticHeaderContainer:SetHeight(0)
    staticHeaderContainer:SetLayout("List")

    local scrollcontainer = UI:Create("SimpleGroup")
    scrollcontainer:SetFullWidth(true)
    scrollcontainer:SetHeight(getScrollAreaHeight())
    scrollcontainer:SetLayout("Fill")
    editframe.scrollStatus = {}
    local contentcontainer = UI:Create("ScrollFrame")
    -- No per-area SetScrollStep here: inherit the live, Options-driven scroll
    -- speed (NativeUI SCROLL_STEP, set by the "Editor Scroll Speed" slider).
    -- A hardcoded step (was 96) pinned self.scrollStep, so the slider — which
    -- only updates the global SCROLL_STEP — had no effect on the block list.
    scrollcontainer:AddChild(contentcontainer)
    contentcontainer:SetFullWidth(true)
        contentcontainer:SetFullHeight(true)
        contentcontainer:SetStatusTable(editframe.scrollStatus)
    editframe.scroller = scrollcontainer
    editframe.scrollContainer = contentcontainer
    editframe.staticHeaderContainer = staticHeaderContainer
    editframe.baseContainer = basecontainer   -- needed by OnSizeChanged to update height on resize
    editframe.staticHeaderHeight = 0
    editframe.SetStaticHeaderHeight = function(_, height)
        height = tonumber(height) or 0
        editframe.staticHeaderHeight = height
        staticHeaderContainer:SetHeight(height)
        scrollcontainer:SetHeight(math.max(80, getScrollAreaHeight() - height))
        if contentcontainer.DoLayout then contentcontainer:DoLayout() end
        if scrollcontainer.DoLayout then scrollcontainer:DoLayout() end
        if basecontainer.DoLayout then basecontainer:DoLayout() end
    end
    SmoothEditorScrollFrame(contentcontainer)
    container:AddChild(basecontainer)
    basecontainer:AddChild(staticHeaderContainer)
    basecontainer:AddChild(scrollcontainer)
    -- Switching sequences loads the new one (GUILoadEditor sets SequenceID and
    -- SequenceName); staying on the same one keeps a name being edited.

    -- Navigate to sequence-level node -> auto-select config.
    -- Defer SelectByValue to the next frame so that Button_OnClick's Expand_OnClick
    -- fires on the still-valid frame before RefreshTree recycles the button pool.
    if unique[1] == "Sequences" and #unique == 3 then
        C_Timer.After(0, function()
            container:ReleaseChildren()
            editframe.treeContainer:SelectByValue(group .. "\001config")
        end)
        return
    elseif key == "config" or key == "notes" then
        -- Configuration, or the Notes - Help page: the same pane, set up alike.
        if editframe.staticHeaderContainer then editframe.staticHeaderContainer:ReleaseChildren() end
        if editframe.SetStaticHeaderHeight then editframe:SetStaticHeaderHeight(0) end
        -- Pull content flush to the top of the content pane for config
        if container.SetListPadding then container:SetListPadding(0, 0, 0, 0) end
        if editframe.SequenceID ~= id then
            GSE.GUILoadEditor(editframe, path[#path])
        end
        local treeWidth = editframe.treeContainer and editframe.treeContainer.GetTreeWidth and editframe.treeContainer:GetTreeWidth() or 0
        -- Chrome allowance (editor borders + scrollbar) is ~50, not 80; the extra 30
        -- left the content container narrower than its pane, padding the right side.
        local configContentWidth = math.max(620, (editframe.Width or 800) - treeWidth - 50)
        editframe.metadataContentWidth = configContentWidth
        if contentcontainer.SetWidth then contentcontainer:SetWidth(configContentWidth) end
        if contentcontainer.SetListGap then contentcontainer:SetListGap(2) end
        if key == "notes" then
            editframe.GUIDrawNotesEditor(contentcontainer)
        else
            editframe.GUIDrawMetadataEditor(contentcontainer)
        end
        editframe.metadataContentWidth = nil
        -- Apply padding AFTER draw — GUIDrawMetadataEditor resets it internally
        -- Match GUIDrawMetadataEditor's own padding exactly (Editor_Metadata line ~896:
        -- left=right=30, top=5) so the area stays put and left/right padding are equal
        -- whether drawn here on entry or re-drawn on tab switch.
        if contentcontainer.SetListPadding then contentcontainer:SetListPadding(CONFIG_CONTENT_LEFT_PADDING + 10, 5, CONFIG_CONTENT_LEFT_PADDING + 10, CONFIG_CONTENT_LEFT_PADDING + 10) end
        if contentcontainer.DoLayout then contentcontainer:DoLayout() end
        editframe:SetTitle(L["Sequence Editor"] .. ": " .. sequencename .. " ("
            .. (key == "notes" and L["Notes - Help"] or L["Configuration"]) .. ")")
        ShowSequenceFooter(editframe)   -- full editor buttons (Save/Delete/Export/...) on the config page
        if editframe.RefreshMacroLimitSaveState then editframe:RefreshMacroLimitSaveState() end
    elseif key == "newversion" then
        if editframe.SequenceID ~= id then
            GSE.GUILoadEditor(editframe, path[#path])
        end
        ShowSequenceFooter(editframe)
        if editframe.RefreshMacroLimitSaveState then editframe:RefreshMacroLimitSaveState() end
        local newVersion = GSE.CloneSequence(editframe.Sequence.Versions[editframe.Sequence.MetaData.Default])
        table.insert(editframe.Sequence.Versions, newVersion)
        local newVersionIndex = #editframe.Sequence.Versions

        -- Mirror the new version into the Library display cache so the tree shows
        -- the node immediately, before any Save (GSESequences is only written on
        -- explicit Save). Same approach as the version drag-reorder handler above.
        local numericClassID = tonumber(classid)
        if numericClassID then
            GSE.EnsureSequenceLoaded(numericClassID, id)
            local libSeq = GSE.Library[numericClassID] and GSE.Library[numericClassID][id]
            if libSeq and libSeq.Versions then
                table.insert(libSeq.Versions, GSE.CloneSequence(newVersion))
            end
        end

        editframe.GUIDrawMacroEditor(contentcontainer, newVersionIndex, table.concat(path, "\001"))

        -- Recompute the Save gate for the version we just drew. The refresh
        -- higher up in this branch ran BEFORE the insert, so it measured the
        -- previously selected version: if that one was over the macro-length
        -- limit, the brand-new version — a copy of Default, comfortably under
        -- it — inherited a disabled Save button, and nothing re-evaluated it
        -- until the author happened to edit macro text. GUIDrawMacroEditor
        -- does not refresh this itself.
        if editframe.RefreshMacroLimitSaveState then
            editframe:RefreshMacroLimitSaveState(newVersionIndex)
        end
        editframe:SetTitle(
            L["Sequence Editor"] .. ": " .. sequencename .. " (" .. L["New"] .. " " .. L["Version"] .. ")"
        )

        -- Rebuild the tree so the new version node appears right away, then select
        -- it (deferred to avoid re-entering this handler) so it becomes the active
        -- node for editing. Saving later persists it normally.
        if editframe.ManageTree then editframe.ManageTree() end
        local newVersionPath = table.concat(path, "\001") .. "\001" .. tostring(newVersionIndex)
        C_Timer.After(0, function()
            GSE.GUI.SelectEditorTreePath(editframe, newVersionPath)
        end)
    else
        if editframe.SequenceID ~= id then
            GSE.GUILoadEditor(editframe, path[#path])
        end
        if leaveMissingVersion(editframe, classid, id, path, key) then return end
        if container.SetListPadding then container:SetListPadding(nil, nil, nil, nil) end
        ShowSequenceFooter(editframe)
        if editframe.RefreshMacroLimitSaveState then editframe:RefreshMacroLimitSaveState() end
        editframe.GUIDrawMacroEditor(contentcontainer, key, table.concat(path, "\001"))
        local version = editframe.Sequence and editframe.Sequence.Versions and editframe.Sequence.Versions[tonumber(key) or key]
        local versionName = version and version.Label
        if GSE.isEmpty(versionName) then
            versionName = tostring(key) == "1" and L["Default"] or L["Version"]
        end
        editframe:SetTitle(
            L["Sequence Editor"] .. ": " .. sequencename .. " (v" .. key .. ":" .. versionName .. ")"
        )
    end
    -- All onClick_Sequences pages (config + versions) now use the full editor
    -- footer, so position the buttons on every path.
    PositionEditorFooterButtons(editframe)
    editframe.loaded = true
end

--- A sequence's, variable's or macro's own pages in the tree: Configuration
--- and Notes - Help. A fresh table each call: the tree keeps what it is given.
function GSE.GUI.ElementPageNodes()
    return {
        { text = L["Configuration"], value = "config", icon = Statics.ActionsIcons.Settings },
        { text = L["Notes - Help"], value = "notes", icon = Statics.ActionsIcons.View },
    }
end

--- A variable's or macro's children in the tree, as a sequence has them: its
--- pages, a node per version, and New Version. `versions` is nil for an
--- element with none to edit (a sealed macro), which gets its pages only.
function GSE.GUI.ElementTreeNodes(editframe, versions)
    local nodes = GSE.GUI.ElementPageNodes()
    if type(versions) ~= "table" then return nodes end
    for i, v in ipairs(versions) do
        nodes[#nodes + 1] = {
            value = i,
            text = editframe.BuildVersionLabel(tostring(i), type(v) == "table" and v.Label or nil)
        }
    end
    nodes[#nodes + 1] = { text = L["New"] .. " " .. L["Version"], value = "newversion", icon = Statics.ActionsIcons.Add }
    return nodes
end

-- The room a Notes - Help page has in makeScrollableRightPane under its
-- section divider: the pane less the scroll padding, header and divider.
local function notesPageHeight(container)
    local pane = container and container.frame and container.frame:GetHeight() or 0
    return pane - SECTION_HEADER_TOP - CONFIG_CONTENT_LEFT_PADDING - SECTION_HEADER_HEIGHT - 1
end

-- " (Notes - Help)", " (v2:Label)" or "" after a variable's or macro's name
-- in the editor's title, as a sequence's version pages are titled.
local function elementPageTitle(editframe, page, version, versions)
    if page == "notes" then return " (" .. L["Notes - Help"] .. ")" end
    if not version then return "" end
    local v = type(versions) == "table" and versions[version]
    return " (v" .. version .. ":" .. editframe.BuildVersionLabel(tostring(version), type(v) == "table" and v.Label or nil, true) .. ")"
end

local function onClick_VARIABLES(editframe, container, group, unique, key)
    if #unique <= 1 then return end
    ShowSectionFooter(editframe)
    if key == "NEWVARIABLES" then
        GSE.GUINewVariablePrompt(editframe)
        return
    end
    -- The variable itself opens on its Configuration page, as a sequence does.
    if #unique == 2 then
        C_Timer.After(0, function() editframe.treeContainer:SelectByValue(group .. "\001config") end)
        return
    end
    local name, page = unique[2], key
    -- New Version: a copy of the Default version, opened on its own node, as
    -- for a sequence. It is part of the unsaved variable until Save.
    if page == "newversion" then
        local index = editframe.newVariableVersion(name)
        if editframe.ManageTree then editframe.ManageTree() end
        C_Timer.After(0, function()
            GSE.GUI.SelectEditorTreePath(editframe, "VARIABLES\001" .. name .. "\001" .. index)
        end)
        return
    end
    local version = tonumber(page)
    if page ~= "config" and page ~= "notes" and not version then return end
    if editframe.loaded then container:ReleaseChildren(); editframe.loaded = nil end
    -- Wrap the variable form in a ScrollFrame so it remains reachable when
    -- the editor is sized small. Padding is set on the inner scroll pane,
    -- so we no longer need it on the outer container.
    local scrollPane = makeScrollableRightPane(container)
    addSectionDivider(scrollPane, L["Variables"] or "Variables", Statics.Icons.Variables)
    if page == "notes" then
        editframe.showVariableNotes(name, scrollPane, notesPageHeight(container))
    elseif version then
        version = editframe.showVariableVersion(name, scrollPane, version)
    else
        editframe.showVariable(name, scrollPane)
    end
    editframe:SetTitle("GSE: " .. (L["Variables"] or "Variables") .. ": " .. (name or "")
        .. elementPageTitle(editframe, page, version, editframe.variableVersions(name)))
    editframe.loaded = true
end

local function getFirstMacroPath(scope)
    local maxAccountMacros = GSE.GetMaxAccountMacros()
    local maxmacros = maxAccountMacros + GSE.GetMaxCharacterMacros() + 2
    local function findInRange(parent, firstSlot, lastSlot)
        for macid = firstSlot, lastSlot do
            local mname = GetMacroInfo(macid)
            if mname then return "Macro\001" .. parent .. "\001" .. macid end
        end
    end

    if scope == "A" then
        return findInRange("A", 1, maxAccountMacros)
    elseif scope == "P" then
        return findInRange("P", maxAccountMacros + 1, maxmacros)
    end

    return findInRange("A", 1, maxAccountMacros) or findInRange("P", maxAccountMacros + 1, maxmacros)
end

local function onClick_Macro(editframe, container, group, unique, key)
    if unique[2] == "NEWMACRO" then
        GSE.GUINewMacroPrompt(editframe)
        return
    end
    if #unique < 3 then
        local firstMacroPath = getFirstMacroPath(unique[2])
        if firstMacroPath then editframe.treeContainer:SelectByValue(firstMacroPath .. "\001config") end
        return
    end
    -- The macro itself opens on its Configuration page, as a sequence does.
    if #unique == 3 then
        C_Timer.After(0, function() editframe.treeContainer:SelectByValue(group .. "\001config") end)
        return
    end
    if #unique ~= 4 then return end
    local page = key
    ShowSectionFooter(editframe)
    local macroID = tonumber(unique[3])
    if not macroID then return end
    local mname, micon, matext = GetMacroInfo(macroID)
    if not mname then return end
    local elementPath = table.concat({"Macro", unique[2], unique[3]}, "\001")
    -- New Version: a copy of the Default version, opened on its own node, as
    -- for a sequence. It is part of the unsaved macro until Save, as for a variable.
    if page == "newversion" then
        local index = editframe.newMacroVersion(mname, macroID, micon, matext)
        if not index then return end
        if editframe.ManageTree then editframe.ManageTree() end
        C_Timer.After(0, function()
            GSE.GUI.SelectEditorTreePath(editframe, elementPath .. "\001" .. index)
        end)
        return
    end
    local version = tonumber(page)
    if page ~= "config" and page ~= "notes" and not version then return end
    -- The macro as WoW holds it. The editor reads what GSE keeps for it (its
    -- versions and metadata) from the store itself.
    local node = {
        value = macroID,
        name = mname,
        icon = micon,
        text = matext
    }
    if editframe.loaded then container:ReleaseChildren(); editframe.loaded = nil end
    -- Scroll wrapper keeps the macro view (header + buttons + edit box) usable
    -- when the editor frame is sized small.
    local scrollPane = makeScrollableRightPane(container)
    if page == "notes" then
        editframe.showMacroNotes(node, scrollPane, notesPageHeight(container))
    elseif version then
        version = editframe.showMacroVersion(node, scrollPane, version, elementPath)
    else
        editframe.showMacro(node, scrollPane)
    end
    editframe:SetTitle("GSE: " .. (L["Macros"] or "Macros") .. ": " .. (mname or "")
        .. elementPageTitle(editframe, page, version, editframe.macroVersions(mname, macroID)))
    editframe.loaded = true
end

-- ---------------------------------------------------------------------------
-- The grouped trees (see treeGrouping). `classtree` is what ManageTree built
-- for the by-type tree: classtree[classid][specid] = { sequence nodes }.
-- Returns the group nodes, and the by-type path -> grouped path map that
-- SelectByValue uses to find an element in them.
-- ---------------------------------------------------------------------------
local function classLabel(k)
    if k == 0 then return L["Global"], L["Global"] end
    local classinfo, classfile = GetClassInfo(k)
    local color = classfile and C_ClassColor and C_ClassColor.GetClassColor(classfile)
    local text = classinfo or ("Class " .. tostring(k))
    if color and classinfo then text = WrapTextInColorCode(classinfo, color:GenerateHexColor()) end
    return text, classinfo or ("Class " .. tostring(k))
end

local function copyNode(n)
    local c = { value = n.value, text = n.text, icon = n.icon }
    if n.children then
        c.children = {}
        for i, ch in ipairs(n.children) do c.children[i] = copyNode(ch) end
    end
    return c
end

-- Bindings with one area in it is one row, not a row inside a row (Larry,
-- 2026-11-24: "fold them into one row - use the Keybind Icon"): the area's
-- name, Button Bindings, under the Bindings' own key icon. That is every
-- client now, where GSE binds no keys itself and Keybindings is left out
-- (buildKeybindMenu). The row's value is both levels' ("KEYBINDINGS\001AO"),
-- so every path under it is what it was, and a node saved by its path -- the
-- last one open, what was expanded -- is still found.
local function foldBindings(bindings)
    local area = bindings and bindings.children and #bindings.children == 1 and bindings.children[1]
    if not area then return bindings end
    return { value = bindings.value .. "\001" .. area.value, text = area.text, icon = bindings.icon,
        children = area.children }
end

-- `bindings`: the Bindings node (buildKeybindMenu), for the class grouping,
-- which puts it in the player's class's group.  It is this character's
-- class's, so inside that group it drops its own class level: each area
-- node's value carries the class instead (AO\001<class>), which keeps every
-- path the same as the by-type tree's once the group is dropped.
local function buildGroupedTree(editframe, grouping, classtree, bindings)
    -- Every element, with its by-type path as its node value.
    local seqs, vars, macs = {}, {}, {}
    local seqByKey, varByName, macByName = {}, {}, {}
    for cid, specs in pairs(classtree) do
        for _, list in pairs(specs) do
            for _, n in ipairs(list) do
                local elements = GSE.split(n.value, ",")
                local id = elements[3]
                -- key: "classid,spec,id,disable", for the by-type tree's order.
                local e = { classid = cid, node = n, key = n.value, sort = GSE.SequenceName(id, cid) or tostring(id) }
                n.value = "Sequences\001" .. tostring(cid) .. "\001" .. n.value
                seqs[#seqs + 1] = e
                seqByKey[tostring(cid) .. "|" .. tostring(id)] = e
            end
        end
    end
    for name in pairs(GSE.Store("variable") or {}) do
        local classid = GSE.ElementScopeClass("variable", name) or 0
        if GSE.GUI.TreeShowsVariable(classid) then
            local e = { classid = classid, sort = name,
                node = { value = "VARIABLES\001" .. name, text = name, icon = Statics.Icons.Variables,
                         children = GSE.GUI.ElementTreeNodes(editframe, editframe.variableVersions(name)) } }
            vars[#vars + 1] = e
            varByName[name] = e
        end
    end
    local maxAccount = GSE.GetMaxAccountMacros()
    for slot = 1, maxAccount + GSE.GetMaxCharacterMacros() + 2 do
        local mname, micon = GetMacroInfo(slot)
        if mname and not macByName[mname] then
            local e = { classid = GSE.ElementScopeClass("macro", mname) or 0, sort = mname,
                node = { value = "Macro\001" .. (slot <= maxAccount and "A" or "P") .. "\001" .. slot,
                         text = mname, icon = micon or Statics.Icons.Macros,
                         children = GSE.GUI.ElementTreeNodes(editframe, editframe.macroVersions(mname, slot)) } }
            macs[#macs + 1] = e
            macByName[mname] = e
        end
    end
    local byName = function(a, b) return GSE.AlphabeticalTableSortAlgorithm(a.sort or "", b.sort or "") end
    -- Sequences in the by-type tree's order: class, then spec, then name.
    local bySequenceKey = function(a, b) return GSE.SequenceKeyOrder(a.key, b.key) end
    table.sort(seqs, bySequenceKey)
    table.sort(vars, byName)
    table.sort(macs, byName)

    local groups, pathOf = {}, {}
    local function addTo(group, e)
        local node = copyNode(e.node)
        table.insert(group.children, node)
        pathOf[e.node.value] = pathOf[e.node.value] or (group.value .. "\001" .. e.node.value)
    end

    if grouping == "class" then
        local byClass = {}
        local function groupFor(cid)
            if not byClass[cid] then
                local text, sortName = classLabel(cid)
                byClass[cid] = { value = GROUP_PREFIX .. "class:" .. cid, text = text,
                    icon = cid > 0 and GSE.GetClassIcon(cid) or nil, children = {}, gseSortName = sortName }
                groups[#groups + 1] = byClass[cid]
            end
            return byClass[cid]
        end
        -- Sequences, then variables, then macros, each by name.
        for _, list in ipairs({ seqs, vars, macs }) do
            for _, e in ipairs(list) do addTo(groupFor(e.classid), e) end
        end
        if bindings then
            local cid = GSE.GetCurrentClassID()
            local group = groupFor(cid)
            for _, area in ipairs(bindings.children or {}) do
                local byType = "KEYBINDINGS\001" .. area.value
                local classNode = area.children and area.children[1]
                area.value = area.value .. "\001" .. tostring(cid)
                area.children = classNode and classNode.children or {}
                local grouped = group.value .. "\001KEYBINDINGS\001" .. area.value
                -- The area and its class node are one node here.
                pathOf[byType] = grouped
                pathOf[byType .. "\001" .. tostring(cid)] = grouped
            end
            pathOf["KEYBINDINGS"] = group.value .. "\001KEYBINDINGS"
            table.insert(group.children, foldBindings(bindings))
        end
        table.sort(groups, function(a, b)
            if a.value == GROUP_PREFIX .. "class:0" then return false end
            if b.value == GROUP_PREFIX .. "class:0" then return true end
            return GSE.AlphabeticalTableSortAlgorithm(a.gseSortName or "", b.gseSortName or "")
        end)
    else
        local placed = {}
        for key, info in pairs(GSE.KnownCollections and GSE.KnownCollections() or {}) do
            local group = { value = GROUP_PREFIX .. "col:" .. key, text = info.name or key,
                icon = Statics.Icons.Import, children = {}, gseSortName = info.name or key }
            local members = {}
            for id, cid in pairs(info.sequence) do
                local e = seqByKey[tostring(cid) .. "|" .. tostring(id)]
                if e then members[#members + 1] = e end
            end
            table.sort(members, bySequenceKey)
            local more = {}
            for name in pairs(info.variable) do if varByName[name] then more[#more + 1] = varByName[name] end end
            table.sort(more, byName)
            for _, e in ipairs(more) do members[#members + 1] = e end
            more = {}
            for name in pairs(info.macro) do if macByName[name] then more[#more + 1] = macByName[name] end end
            table.sort(more, byName)
            for _, e in ipairs(more) do members[#members + 1] = e end
            for _, e in ipairs(members) do
                addTo(group, e)
                placed[e] = true
            end
            if #group.children > 0 then groups[#groups + 1] = group end
        end
        table.sort(groups, function(a, b) return GSE.AlphabeticalTableSortAlgorithm(a.gseSortName, b.gseSortName) end)
        local rest = { value = GROUP_PREFIX .. "col:", text = L["Not from a collection"], children = {} }
        for _, list in ipairs({ seqs, vars, macs }) do
            for _, e in ipairs(list) do if not placed[e] then addTo(rest, e) end end
        end
        if #rest.children > 0 then groups[#groups + 1] = rest end
    end
    return groups, pathOf
end

-- ── The tree per tab ────────────────────────────────────────────────────────
--
-- Each of the Editor's tabs (Editor.lua, GSE.GUI.CreateEditorTabs) shows its
-- own part of the tree: Editor the sequences, Variables the variables, Macros
-- the macros, Bindings the bindings. The top of the tree is the tab's own
-- "New" row. Import is a tab, not a row here (Larry, 2026-11-23).
-- The whole tree (GSE.GUI.EditorTreeWhole: asked for, or the tabs are off)
-- is not cut down: it is as it was before the tabs, and with the tabs off
-- it has its Import row too (Timothy, 2026-11-24).
local TAB_OF_AREA = { NewSequence = "sequences", Sequences = "sequences", KEYBINDINGS = "bindings",
    VARIABLES = "variables", Macro = "macros" }
local function areaOf(value)
    return (tostring(value):match("^([^\001]*)"))
end

--- The tab a tree path is on, or nil for one that is no tab's.
function GSE.GUI.TabOfTreePath(path)
    if type(path) ~= "string" then return nil end
    return TAB_OF_AREA[areaOf(stripGroup(path))]
end

-- The tree as built, cut down to a tab: its New row, then the tab's own
-- part -- its top node in the by-type tree, or in a grouped tree each
-- group with the members that are the tab's.
local function narrowTreeToTab(tree, tab)
    local head, body = {}, {}
    if tab == "variables" then
        head[1] = { value = "VARIABLES\001NEWVARIABLES", text = L["New Variable"], icon = Statics.ActionsIcons.Add }
    elseif tab == "macros" then
        head[1] = { value = "Macro\001NEWMACRO", text = L["New Macro"], icon = Statics.ActionsIcons.Add }
    end
    for _, node in ipairs(tree) do
        local value = tostring(node.value)
        if value == "NewSequence" then
            if tab == "sequences" then table.insert(head, 1, node) end
        elseif value == "VARIABLES\001NEWVARIABLES" then
            -- A grouped tree's own New Variable row: the head has it.
        elseif value:sub(1, #GROUP_PREFIX) == GROUP_PREFIX then
            local kept = {}
            for _, child in ipairs(node.children or {}) do
                if TAB_OF_AREA[areaOf(child.value)] == tab then kept[#kept + 1] = child end
            end
            if #kept > 0 then
                node.children = kept
                body[#body + 1] = node
            end
        elseif TAB_OF_AREA[areaOf(value)] == tab then
            if value == "VARIABLES" then
                -- Its New Variable row is at the top of the tree now.
                for i = #(node.children or {}), 1, -1 do
                    if node.children[i].value == "NEWVARIABLES" then table.remove(node.children, i) end
                end
            end
            body[#body + 1] = node
        end
    end
    for _, node in ipairs(body) do head[#head + 1] = node end
    return head
end

--- Ask for a name and make a WoW macro of it, an account macro while there is
--- room for one, else this character's. It opens on its Configuration page.
--- `element`, when given, is the stored macro GSE keeps for it (a duplicate's
--- copy), filed where the new slot's macros are kept before the page opens.
function GSE.GUICreateNewMacro(editor, name, icon, body, preferCharacter, element)
    name = strtrim(name or "")
    if name == "" then return end
    if InCombatLockdown() then
        GSE.Print(L["A macro cannot be made in combat."])
        return
    end
    local account, character = GetNumMacros()
    local accountFull = (account or 0) >= GSE.GetMaxAccountMacros()
    local characterFull = (character or 0) >= GSE.GetMaxCharacterMacros()
    if accountFull and characterFull then
        GSE.Print(L["There is no room for another macro."])
        return
    end
    local perCharacter = accountFull or (preferCharacter and not characterFull) or false
    local slot = CreateMacro(name, icon or "INV_Misc_QuestionMark", body or "", perCharacter)
    if not slot then return end
    if element then
        element.value = slot
        local store = GSE.Store("macro")
        if perCharacter then
            local charKey = GSE.CharacterMacroBucketKey()
            if GSE.isEmpty(store[charKey]) then store[charKey] = {} end
            store = store[charKey]
        end
        store[name] = element
    end
    if editor.ManageTree then editor.ManageTree() end
    GSE.GUI.SelectEditorTreePath(editor, table.concat({ "Macro", perCharacter and "P" or "A", tostring(slot), "config" }, "\001"))
end

function GSE.GUIDuplicateMacro(editor, sourceName, newName)
    newName = strtrim(newName or "")
    local slot = GetMacroIndexByName(sourceName or "")
    if newName == "" or not slot or slot == 0 then return end
    local existing = GetMacroIndexByName(newName)
    if existing and existing > 0 then
        GSE.Print(string.format(L["Macro Name %s is in Use. Please choose a different name."], newName), "ERROR")
        return
    end
    local _, icon, body = GetMacroInfo(slot)
    -- What GSE keeps for it comes too -- every version, its author, scope,
    -- notes and whether GSE manages it -- as a variable's Duplicate copies the
    -- whole variable. Sealed or protected content is not this player's to copy.
    local element
    local stored = storedMacroNode(sourceName)
    if stored then
        if type(stored.GSEProtected) == "string" or GSE.IsProtectedContent(stored) then return end
        element = GSE.UpgradeMacro(GSE.CloneSequence(stored), sourceName)
        element.name, element.icon = newName, icon
        element.MetaData.Name = newName
        -- A new macro, not the original under another name: no server
        -- identity or origin to share with it (see GSE.GUIDuplicateVariable).
        element.MetaData.PlatformID, element.MetaData.OriginKey = nil, nil
        element.PlatformID = nil
        element.LastUpdated = GSE.GetTimestamp()
    end
    -- WoW is given what the original holds now: the same version runs in both.
    GSE.GUICreateNewMacro(editor, newName, icon, body, slot > GSE.GetMaxAccountMacros(), element)
end

function GSE.GUIDuplicateVariable(editor, sourceName, newName)
    newName = strtrim(newName or "")
    local stored = GSE.Store("variable")[sourceName]
    if newName == "" or stored == nil then return end
    if GSE.Store("variable")[newName] ~= nil then
        GSE.Print(string.format(L["Variable Name %s is in Use. Please choose a different name."], newName), "ERROR")
        return
    end
    local ok, decoded = GSE.DecodeMessage(stored)
    if not ok or type(decoded) ~= "table" or GSE.IsProtectedAtRest(stored, decoded) or decoded.noExport then return end
    local clone = GSE.UpgradeVariable(GSE.CloneSequence(decoded), sourceName)
    clone.MetaData.Name = newName
    clone.MetaData.PlatformID = nil
    clone.MetaData.OriginKey = nil
    clone.LastUpdated = GSE.GetTimestamp()
    GSE.UpdateVariable(clone, newName)
    for _, v in ipairs(GSE.GUI.editors) do
        if v.ManageTree then v.ManageTree() end
    end
    GSE.GUI.SelectEditorTreePath(editor, "VARIABLES\001" .. newName)
end

function GSE.GUINewMacroPrompt(editor)
    GSE.UI.ShowInputDialog({
        owner      = editor,
        title      = L["New"] .. " " .. L["Macro"],
        prompt     = L["Enter a name for the new macro:"],
        acceptText = L["Create"],
        maxLetters = 16,
        onAccept   = function(name) GSE.GUICreateNewMacro(editor, name) end,
    })
end

-- ---------------------------------------------------------------------------
-- ManageTree(editframe)
-- Builds the full sequence tree and wires up OnGroupSelected.
-- ---------------------------------------------------------------------------
local function ManageTree(editframe)
    local treeContainer = editframe.treeContainer

    -- Build sequence sub-tree
    local tree = {
        {
            value = "NewSequence",
            text = L["New Sequence"],
            icon = Statics.ActionsIcons.Add
        }
    }

    local classtree = {}
    local seenSeq = {}
    local names = GSE.GetSequenceNames()

    -- Version children are built ONLY for the sequence the user is looking at.
    --
    -- Building them for every sequence meant calling GSE.EnsureSequenceLoaded --
    -- i.e. GSE.DecodeMessage, decompress + deserialise -- once per sequence, so
    -- opening the editor decompressed the whole filtered library to populate
    -- children that are not drawn unless a node is expanded. Measured on a real
    -- library: 874 ms of a 1490 ms open, and most of its +39 MB.
    --
    -- A node still gets its Configuration and New Version children, so it still
    -- draws an expand toggle; expanding fires OnGroupExpanded (registered below)
    -- which rebuilds the tree with that one sequence loaded.
    local treeStatus = treeContainer.status or treeContainer.localstatus
    -- By-type paths, whichever grouping drew the tree: a grouped node's path
    -- is its group plus the by-type path.
    local expandedGroups = {}
    for path, open in pairs((treeStatus and treeStatus.groups) or {}) do
        if open then expandedGroups[stripGroup(path)] = true end
    end
    local selectedPath = stripGroup((treeStatus and treeStatus.selected) or "")
    -- Which case are we in? LoadStorage decompresses only Global and the
    -- current class at login, so EnsureSequenceLoaded is free for those. Under
    -- the All-classes filter, foreign classes are enumerated straight from the
    -- compressed store and every one of them WOULD be decompressed here.
    -- `loads` counts the ones this build actually had to decompress.
--@debug@
    local treeSequences, treeLoads = 0, 0
--@end-debug@
    local specIconCache = {}
    local function versionsWanted(nodePath)
        if expandedGroups[nodePath] then return true end
        -- The restore path selects a version node directly, so its parent must
        -- carry version children or the selection has nothing to land on.
        if selectedPath == nodePath then return true end
        return selectedPath:sub(1, #nodePath + 1) == nodePath .. "\001"
    end

    -- Hoisted out of the loop: this used to be an anonymous function built
    -- fresh for every sequence, so a large library allocated one closure per
    -- sequence per tree build purely to give pcall something to call.
    local function buildSequenceNode(k)
        local elements = GSE.split(k, ",")
        local tclassid = tonumber(elements[1])
        local specid = tonumber(elements[2])
        local nodePath = "Sequences\001" .. tostring(tclassid) .. "\001" .. k
        local wantVersions = versionsWanted(nodePath)
        if tclassid and GSE.isEmpty(classtree[tclassid]) then
            classtree[tclassid] = {}
        end
        if specid and GSE.isEmpty(classtree[tclassid][specid]) then
            classtree[tclassid][specid] = {}
        end
        -- The node's value carries the id; its text is the label.
        local label = GSE.SequenceName(elements[3], tclassid) or tostring(elements[3])
        local node = {
            value = k,
            text = label,
            children = GSE.GUI.ElementPageNodes()
        }

        -- Cached per specid: an API call per sequence, for a value that only
        -- ever depends on the spec.
        local icon = specIconCache[specid]
        if icon == nil then
            -- GSE.GetSpecIcon: on WoW Forever, from the talent trees.
            icon = GSE.GetSpecIcon(specid) or GSE.GetClassIcon(tclassid) or false
            specIconCache[specid] = icon
        end
        node.icon = icon or nil

        -- Only force the decompress when this node's versions are actually
        -- going to be drawn. Otherwise take the sequence if it happens to be in
        -- memory already, and leave it alone if it is not.
        if wantVersions and not (GSE.Library[tclassid] and GSE.Library[tclassid][elements[3]]) then
            --@debug@
            treeLoads = treeLoads + 1
            --@end-debug@
            GSE.EnsureSequenceLoaded(tclassid, elements[3])
        end
        local loadedSeq = GSE.Library[tclassid] and GSE.Library[tclassid][elements[3]]
        -- ponytail: flag ONLY when the record is actually in the Library and
        -- structurally broken (the real corruption). loadedSeq==nil is NOT proof
        -- of corruption -- a sequence not yet decoded is not loaded either -- so
        -- flagging on nil would false-flag a healthy seq. A flagged node gets red text + flag icon and no version /
        -- "New Version" children (a click can't re-enter the broken editor);
        -- right-click -> Delete still works (keyed by class+name, not Versions).
        if loadedSeq and GSE.IsSequenceStructurallyBroken(loadedSeq) then
            node.text = "|cFFFF3030" .. label .. " |r"
            node.icon = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew"  -- swap for any flag texture
        else
            -- Build version children for ANY sequence already in memory. The
            -- expensive half of laziness is the decompress above (still gated
            -- on wantVersions); assembling children for a record already in the
            -- Library is a few table inserts. Gating the children on the tree
            -- path too left a just-created sequence showing Configuration and
            -- New Version with nothing between them, because it is neither
            -- expanded nor selected at the moment ManageTree runs.
            if loadedSeq then
                for i, j in ipairs(loadedSeq.Versions) do
                    table.insert(node.children, {
                        value = i,
                        text = editframe.BuildVersionLabel(tostring(i), j.Label)
                    })
                end
            end
            table.insert(node.children, {
                text = L["New"] .. " " .. L["Version"],
                value = "newversion",
                icon = Statics.ActionsIcons.Add
            })
        end
        table.insert(classtree[tclassid][specid], node)
        seenSeq[tclassid .. "|" .. tostring(elements[3])] = true
    end

    for k, _ in GSE.pairsByKeys(names, GSE.SequenceKeyOrder) do
      --@debug@
      treeSequences = treeSequences + 1
      --@end-debug@
      -- ponytail: isolate each sequence so one corrupt record can't blank the whole tree
      local ok, err = pcall(buildSequenceNode, k)
      if not ok then
          GSE.PrintDebugMessage("Skipped malformed sequence '" .. tostring(k) .. "': " .. tostring(err), "EDITOR")
      end
    end


    -- ponytail: also surface load-corrupt seqs (the decode-broken ones behind the
    -- corrupt-sequence popup) in the tree, red-flagged + deletable, so a user who
    -- Skips/dismisses the popup can still find and remove them. They live in
    -- GSE.CorruptSequences, not the Library, so the loop above never sees them.
    for _, corrupt in ipairs(GSE.CorruptSequences or {}) do
        local cid, cid2, cname = tonumber(corrupt.classid), corrupt.id, corrupt.name or tostring(corrupt.id)
        if cid and cid2 and not seenSeq[cid .. "|" .. tostring(cid2)] then
            seenSeq[cid .. "|" .. tostring(cid2)] = true
            classtree[cid] = classtree[cid] or {}
            classtree[cid][0] = classtree[cid][0] or {}
            table.insert(classtree[cid][0], {
                value = cid .. ",0," .. cid2 .. ",0",
                text = "|cFFFF3030" .. tostring(cname) .. " |r",
                icon = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew",
                children = {
                    { text = L["Configuration"], value = "config", icon = Statics.ActionsIcons.Settings }
                }
            })
        end
    end

    local grouping = treeGrouping()
    editframe.treeGroupedPaths = nil
    if grouping ~= "type" then
        -- By class, Bindings sits in the player's class's group; by
        -- collection it has none to go in, and stays where By Type has it.
        local bindings = editframe.buildKeybindMenu()
        local groups, pathOf = buildGroupedTree(editframe, grouping, classtree, grouping == "class" and bindings or nil)
        table.insert(tree, { value = "VARIABLES\001NEWVARIABLES", text = L["New Variable"],
            icon = Statics.ActionsIcons.Add })
        for _, g in ipairs(groups) do table.insert(tree, g) end
        if grouping ~= "class" and bindings then table.insert(tree, foldBindings(bindings)) end
        editframe.treeGroupedPaths = pathOf
    else
        local subtree = {
            value = "Sequences",
            text = L["Sequences"],
            icon = Statics.Icons.Sequences,
            children = {}
        }
        for k, v in pairs(classtree) do
            local tnode = {}
            if k > 0 then
                local classinfo, classfile = GetClassInfo(k)
                -- A class this client does not have -- a Demon Hunter or Evoker
                -- sequence on a Classic client, or a bad class id -- has no info and
                -- no colour. :GenerateHexColor() on that nil threw after every
                -- sequence was built and before SetTree, so the list came up blank.
                local color = classfile and C_ClassColor and C_ClassColor.GetClassColor(classfile)
                local text = classinfo or ("Class " .. tostring(k))
                if color and classinfo then
                    text = WrapTextInColorCode(classinfo, color:GenerateHexColor())
                end
                tnode = {
                    value = k,
                    text = text,
                    icon = GSE.GetClassIcon(k),
                    children = {}
                }
                -- Sorted on the plain name: `text` is wrapped in the class colour.
                tnode.gseSortName = classinfo or ("Class " .. tostring(k))
            elseif k == 0 then
                -- value is the classid, 0, NOT the string "GLOBAL" it used to be.
                -- Node values are what AceGUI concatenates into a node's path, and
                -- every other producer and consumer of these paths -- the version
                -- children built above, the OnGroupExpanded rebuild below -- spells
                -- segment 2 as a number. "GLOBAL" agreed with none of them, so no
                -- Global sequence ever matched its own path and none of them ever
                -- showed a version (#2036). Only `text` is user-facing.
                tnode = {
                    value = k,
                    text = L["Global"],
                    children = {}
                }
                tnode.gseSortName = L["Global"]
            end
            for _, j in pairs(v) do
                for _, h in ipairs(j) do
                    table.insert(tnode.children, h)
                end
            end
            table.insert(subtree.children, tnode)
        end

        -- Classes in alphabetical order rather than class-id order, with Global
        -- last: it is not a class, and it reads as the catch-all at the end rather
        -- than sitting between Evoker and Hunter.
        table.sort(subtree.children, function(a, b)
            if a.value == 0 then return false end
            if b.value == 0 then return true end
            return GSE.AlphabeticalTableSortAlgorithm(a.gseSortName or "", b.gseSortName or "")
        end)

        table.insert(tree, subtree)
        -- nil where the editor has no Bindings area (buildKeybindMenu).
        local bindings = editframe.buildKeybindMenu()
        if bindings then table.insert(tree, foldBindings(bindings)) end
        local variables, variablePaths = editframe.buildVariablesMenu()
        table.insert(tree, variables)
        -- "VARIABLES\001<name>" -> its place in its class folder.
        editframe.treeGroupedPaths = variablePaths
        table.insert(tree, editframe.buildMacroMenu())
    end

    -- Callers select an element by its by-type path ("VARIABLES\001Name",
    -- "Sequences\001<class>\001<key>\001<version>"); in a grouped tree that
    -- element sits under a group, so translate the longest known prefix.
    if not treeContainer.gseGroupedSelect then
        local raw = treeContainer.SelectByValue
        -- By-type path to the path the built tree has it under.
        treeContainer.gseTreePath = function(path)
            local map = editframe.treeGroupedPaths
            -- A path from another grouping (the selection kept across a
            -- switch) drops its group and is found again from its by-type part.
            if type(path) == "string" and path:sub(1, #GROUP_PREFIX) == GROUP_PREFIX then
                local grouping = treeGrouping()
                local kind = grouping == "class" and "class:" or "col:"
                if grouping == "type" or not map
                        or path:sub(#GROUP_PREFIX + 1, #GROUP_PREFIX + #kind) ~= kind then
                    path = stripGroup(path)
                end
            end
            if map and type(path) == "string" and path:sub(1, #GROUP_PREFIX) ~= GROUP_PREFIX then
                local parts = {("\001"):split(path)}
                for n = #parts, 1, -1 do
                    local grouped = map[table.concat(parts, "\001", 1, n)]
                    if grouped then
                        if n < #parts then grouped = grouped .. "\001" .. table.concat(parts, "\001", n + 1) end
                        path = grouped
                        break
                    end
                end
            end
            return path
        end
        treeContainer.SelectByValue = function(self, path, ...)
            -- A node of another tab, or one picked while the Keybind or Import
            -- page is up: the Editor turns to the node's tab first.
            local tab = GSE.GUI.TabOfTreePath(path)
            if tab and (tab ~= (editframe.editorTab or "sequences") or editframe.editorPage) and GSE.GUI.SetEditorTab then
                GSE.GUI.SetEditorTab(editframe, tab)
            end
            return raw(self, treeContainer.gseTreePath(path), ...)
        end
        treeContainer.gseGroupedSelect = true
    end
    -- A click on any row of Bindings goes to that row's page, whether the
    -- row is open, or already the selected one, or a page of the Editor's
    -- own (Help) is up over it; its +/- box opens and closes it (Larry,
    -- 2026-11-24: "single clicking any of Bindings Tree should bring the user
    -- back to that level on the page").
    treeContainer.rowClickSelects = function(path) return GSE.GUI.TabOfTreePath(path) == "bindings" end
    if not GSE.GUI.EditorTreeWhole() then
        tree = narrowTreeToTab(tree, editframe.editorTab or "sequences")
    elseif GSE.GUI.EditorTabsHidden() then
        -- No tab to import from: the row the tree had, under New Sequence.
        local at = 1
        for i, node in ipairs(tree) do
            if node.value == "NewSequence" then at = i + 1 end
        end
        table.insert(tree, at, { value = "Import", text = L["Import"], icon = Statics.Icons.Import })
    end
    treeContainer:SetTree(tree)
    --@debug@
    editframe.lastTreeSequences, editframe.lastTreeLoads = treeSequences, treeLoads
    --@end-debug@
    -- A sequence node is built without its version children (see versionsWanted
    -- above). When one is expanded, rebuild the tree so that ONE sequence gets
    -- loaded and its versions appear. Only for sequence nodes -- a 4-segment
    -- path is a version, 2 is a class -- and only on expand, not collapse.
    treeContainer:SetCallback(
        "OnGroupExpanded",
        function(container, event, path, expanded)
            if not (expanded and path) then return end
            local parts = splitElementPath(path)
            if parts[1] ~= "Sequences" or #parts ~= 3 then return end
            if not tonumber(parts[2]) then return end
            -- Rebuild unconditionally. The first cut of this skipped the rebuild
            -- when the sequence was already in GSE.Library, on the reasoning
            -- that a loaded sequence must already have had its versions drawn.
            -- That is false, and backwards: LoadStorage loads the CURRENT class
            -- at login, so every sequence you actually use took the skip and
            -- expanded to Configuration + New Version with no versions between
            -- them. What decides whether versions were built is versionsWanted
            -- -- i.e. whether the node was expanded -- and it was not, which is
            -- exactly why we are here. The rebuild is cheap now.
            --
            -- The click handler sets status.groups BEFORE firing this, so the
            -- rebuild sees the node as expanded and builds its versions.
            if editframe.ManageTree then editframe.ManageTree() end
        end
    )
    -- A sequence row dragged out of the tree goes on to an action button, the
    -- same as dragging the icon on its Config tab (GSE.BeginSequenceDrag).
    -- Only sequence rows (Sequences > class > "classid,specid,id"); versions,
    -- variables, macros and headings do nothing.
    treeContainer:SetCallback(
        "OnButtonDragOut",
        function(_, _, value)
            local parts = splitElementPath(value)
            if parts[1] ~= "Sequences" or #parts ~= 3 then return end
            local seqid = GSE.split(parts[3], ",")[3]
            if seqid then GSE.BeginSequenceDrag(seqid) end
        end
    )
    treeContainer:SetCallback("OnButtonDragOutEnd", function() GSE.FinishSequenceDrag() end)
    treeContainer:SetCallback(
        "OnButtonDrop",
        function(container, event, srcValue, dstValue)
            -- Parse the uniquevalue paths (segments separated by \001)
            local srcParts = splitElementPath(srcValue)
            local dstParts = splitElementPath(dstValue)

            -- Both must be Sequences > class > sequence > numeric version index
            if srcParts[1] ~= "Sequences" or dstParts[1] ~= "Sequences" then return end
            if #srcParts ~= 4 or #dstParts ~= 4 then return end

            local srcIdx = tonumber(srcParts[4])
            local dstIdx = tonumber(dstParts[4])
            -- config ("config") and New Version ("newversion") are non-numeric; reject them
            if not srcIdx or not dstIdx or srcIdx == dstIdx then return end

            -- Must be the same sequence node (srcParts[2] and [3] must match dstParts)
            if srcParts[2] ~= dstParts[2] or srcParts[3] ~= dstParts[3] then return end

            -- Resolve classid and sequence id from the sequence key "classid,specid,id"
            local elements = GSE.split(srcParts[3], ",")
            local classid = tonumber(elements[1])
            local seqid = elements[3]
            if not classid or not seqid then return end

            -- GUILoadEditor decodes a fresh copy into editframe.Sequence, separate from
            -- GSE.Library.  We must modify editframe.Sequence (the working copy the Save
            -- button will persist) rather than auto-saving — reorder is a pending edit.
            -- We also update the Library copy so ManageTree() shows the new order in the
            -- tree (Library is an in-memory display cache; GSESequences is only written
            -- on explicit Save).
            local isLoadedSeq = tostring(editframe.ClassID) == tostring(classid)
                and editframe.SequenceID == seqid
                and not GSE.isEmpty(editframe.Sequence)

            if not isLoadedSeq then return end  -- only reorder the currently open sequence

            local seq = editframe.Sequence
            if not seq.Versions then return end
            local vers = seq.Versions
            if srcIdx < 1 or srcIdx > #vers or dstIdx < 1 or dstIdx > #vers then return end

            -- Capture the current tree selection so we can restore it after the reorder.
            local treeStatus = container.status or container.localstatus
            local currentSelected = treeStatus and treeStatus.selected

            -- Reorder: remove source and insert at destination
            local moved = table.remove(vers, srcIdx)
            table.insert(vers, dstIdx, moved)

            -- Remap a single version index through the move.
            local function remapVersionIndex(v)
                if not v then return v end
                if v == srcIdx then
                    return dstIdx
                elseif srcIdx < dstIdx and v > srcIdx and v <= dstIdx then
                    return v - 1
                elseif srcIdx > dstIdx and v >= dstIdx and v < srcIdx then
                    return v + 1
                end
                return v
            end

            -- Update all MetaData fields that hold a version index.
            -- Context keys that equal Default are stored as nil; re-apply that rule
            -- after remapping (mirrors the editor's OnValueChanged logic).
            seq.MetaData.Default = remapVersionIndex(seq.MetaData.Default)
            local contextKeys = {
                "Raid", "Arena", "Mythic", "MythicPlus", "PVP",
                "Heroic", "Dungeon", "Timewalking", "Party", "Scenario",
            }
            for _, k in ipairs(contextKeys) do
                local remapped = remapVersionIndex(seq.MetaData[k])
                if remapped == seq.MetaData.Default then
                    seq.MetaData[k] = nil
                else
                    seq.MetaData[k] = remapped
                end
            end

            -- Mirror the reorder into the Library copy so ManageTree() draws the
            -- correct order.  This does NOT persist to GSESequences.
            GSE.EnsureSequenceLoaded(classid, seqid)
            local libSeq = GSE.Library[classid] and GSE.Library[classid][seqid]
            if libSeq and libSeq.Versions then
                local libMoved = table.remove(libSeq.Versions, srcIdx)
                table.insert(libSeq.Versions, dstIdx, libMoved)
                libSeq.MetaData.Default = seq.MetaData.Default
                for _, k in ipairs(contextKeys) do
                    libSeq.MetaData[k] = seq.MetaData[k]
                end
            end

            -- Rebuild the tree, then re-select the previously selected node so the
            -- right panel redraws automatically via OnGroupSelected.  If the selection
            -- was a numeric version of this sequence, remap its index to the new position.
            editframe.ManageTree()

            if currentSelected then
                local newSelected = currentSelected
                local selParts = splitElementPath(currentSelected)
                if selParts[1] == "Sequences" and #selParts == 4
                        and selParts[2] == srcParts[2] and selParts[3] == srcParts[3] then
                    local selIdx = tonumber(selParts[4])
                    if selIdx then
                        selParts[4] = tostring(remapVersionIndex(selIdx))
                        newSelected = table.concat(selParts, "\001")
                    end
                end
                container:SelectByValue(newSelected)
            end
        end
    )
    -- The whole tree's Import row (tabs turned off). OnClick as well as the
    -- selection below: a row already selected is not selected again.
    treeContainer:SetCallback(
        "OnClick",
        function(container, event, group)
            if group == "Import" and GSE.ShowImport then GSE.ShowImport() end
        end
    )
    treeContainer:SetCallback(
        "OnGroupSelected",
        function(container, event, group, ...)
            local unique = splitElementPath(group)
            local key = unique[#unique]
            local elements, classid, seqid
            local area = unique[1]


            if area == "Sequences" then
                if unique[3] then
                    elements = GSE.split(unique[3], ",")
                    if #elements >= 3 then
                        classid = elements[1]
                        seqid = elements[3]
                    end
                end
            end

            local forceTreeSelection = editframe.forceTreeSelection
            editframe.forceTreeSelection = nil
            local mbutton = forceTreeSelection and nil or GetMouseButtonClicked()

            local groupSeg = group and group:match("^([^\001]*)") or ""
            if mbutton == "RightButton" and #unique == 0
                and groupSeg:sub(1, #GROUP_PREFIX + 4) == GROUP_PREFIX .. "col:" and #groupSeg > #GROUP_PREFIX + 4 then
                onRightClick_Collection(editframe, groupSeg:sub(#GROUP_PREFIX + 5))
            elseif mbutton == "RightButton" then
                -- Dispatch table for right-click by area
                -- KEYBINDINGS has no per-bind leaves any more (both areas are
                -- panels), so there is nothing a right-click could act on.
                if area == "Sequences" then
                    onRightClick_Sequences(editframe, container, group, unique, classid, seqid)
                elseif area == "VARIABLES" then
                    -- The variable, whether on it or on one of its pages.
                    onRightClick_VARIABLES(editframe, container, group, unique, unique[2])
                elseif area == "Macro" then
                    -- The headings and New Macro offer New alone.
                    onRightClick_Macro(editframe, container, group, unique, unique[3])
                end
            elseif mbutton == "LeftButton" and IsShiftKeyDown() then
                if classid and seqid then
                    GSE.UI.ShowLinkDialog({
                        owner      = editframe,
                        title      = L["Chat Link"],
                        prompt     = L["Copy this Link and Paste into a Chat Window."],
                        -- Other players' clients ask for it by name.
                        link       = GSE.SequenceChatPattern(GSE.SequenceName(seqid, tonumber(classid)) or seqid, classid),
                        buttonText = CLOSE,
                        note       = L["Text selected. Press Ctrl+C to Copy"],
                    })
                else
                    local kind, name
                    if area == "VARIABLES" and unique[2] ~= "NEWVARIABLES" then
                        kind, name = "variable", unique[2]
                    elseif area == "Macro" and tonumber(unique[3]) then
                        kind, name = "macro", (GetMacroInfo(tonumber(unique[3])))
                    end
                    if kind and name and GSE.IsShareableElement(kind, name) then
                        GSE.UI.ShowLinkDialog({
                            owner      = editframe,
                            title      = L["Chat Link"],
                            prompt     = L["Copy this Link and Paste into a Chat Window."],
                            link       = GSE.ElementChatPattern(kind, name),
                            buttonText = CLOSE,
                            note       = L["Text selected. Press Ctrl+C to Copy"],
                        })
                    end
                end
            else
                -- A node picked by hand draws its page over a page of the
                -- Editor's own (Import, Help), which is then no longer up:
                -- left as up, asking for that page again did nothing. The
                -- tree's own tab lights again.
                if editframe.editorPage then
                    editframe.editorPage = nil
                    local open = editframe.editorTab or "sequences"
                    for tabKey, button in pairs(editframe.tabButtons or {}) do button:SetTabChecked(tabKey == open) end
                end
                -- Reopen in the area last used, on the node last used in it.
                -- openMode otherwise stays whatever first opened the editor.
                if area == "Sequences" then
                    local seOpts = GetSequenceEditorOptions()
                    if seOpts then seOpts.openMode = "sequences" end
                else
                    SaveLastAreaNode(unique)
                end

                -- Left-click dispatch table
                if area == "NewSequence" then
                    GSE.GUILoadEditor(editframe)
                elseif area == "KEYBINDINGS" then
                    local path = unique
                    onClick_KEYBINDINGS(editframe, container, group, unique)
                elseif area == "Sequences" then
                    local path = GSE.CloneSequence(unique)
                    table.remove(path, #path)
                    onClick_Sequences(editframe, container, group, unique, path, key, classid, seqid)
                elseif area == "VARIABLES" then
                    onClick_VARIABLES(editframe, container, group, unique, key)
                elseif area == "Macro" then
                    onClick_Macro(editframe, container, group, unique, key)
                elseif area == "Import" then
                    GSE.ShowImport()
                else
                    editframe:SetTitle(L["Sequence Editor"])
                end
            end
        end
    )
end

-- ---------------------------------------------------------------------------
-- Public installer
-- ---------------------------------------------------------------------------
function GSE.GUI.SetupTree(editframe)
    editframe.ManageTree = function()
        -- Timed because the tree rebuild is O(sequences) and runs on open and on
        -- most edits, so it is the first thing to rule in or out when someone
        -- reports the editor being slow to appear. PrintDebugMessage -- NOT
        -- GSE.Print, which prints unconditionally and would put this in every
        -- user's chat -- so it is silent unless debug + the Editor module are on.
        --@debug@
        local startedAt = GSE.NowMs()
        --@end-debug@
        ManageTree(editframe)
        -- `decompressed` is the count this build had to pull out of the
        -- compressed store. It should stay at or near zero: version children are
        -- built lazily precisely so the tree stops decompressing the library.
        -- A number that climbs with the library size means that has regressed.
        --@debug@
        GSE.PrintDebugMessage(
            string.format("ManageTree: %.0f ms, %d sequences, %d decompressed",
                GSE.NowMs() - startedAt,
                editframe.lastTreeSequences or 0, editframe.lastTreeLoads or 0),
            Statics.DebugModules["Editor"]
        )
        --@end-debug@
    end
end

-- Expose section header helper for reuse outside Editor_Tree
GSE.GUI.AddSectionHeader = function(container, title, icon)
    local pad = GSE.GUI.CONTENT_PADDING or 20
    if container.SetListPadding then
        container:SetListPadding(pad, SECTION_HEADER_TOP, pad, pad)
    end
    addSectionDivider(container, title, icon)
end
end
table.insert(ns.deferred, setup)
