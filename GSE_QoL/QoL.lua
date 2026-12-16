local _, addon = ...
-- Folded into GSE by the patron build: GSE.Module gives the QoL module its own
-- namespace. Loaded as the GSE_QoL addon instead (a development install), it
-- has the addon table of its own.
local ns = addon.Module and addon.Module("QoL") or addon
ns.deferred = ns.deferred or {}

local function setup()
local GSE = ns.GSE
local Statics = GSE.Static
local L = GSE.L

-- ============================================================================
-- Macro Insertion Toolbar moved to the GSE_MacroToolbar addon.
-- This file now contains the native icon picker, OnBuildIconMenu, Patron
-- sequence checksum stamper, and the Skyriding Bind Bar (Retail only).
-- See GSE_MacroToolbar/MacroToolbar.lua for the toolbar code.
-- ============================================================================


-- Native WoW icon picker, owned by GSE.
--
-- Pattern lifted from Jaliborc/BagBrother config/panels/ruleEdit.lua Ã¢â‚¬â€
-- the only public addon I found that successfully creates a STANDALONE
-- popup from IconSelectorPopupFrameTemplate (rather than borrowing
-- Blizzard's MacroPopupFrame, which is hard-coupled to MacroFrame and
-- silently does nothing when shown without it). Critical bits the
-- earlier "obvious" implementation missed:
--   * Explicit SetSize Ã¢â‚¬â€ the template's XML <Size> doesn't reliably
--     apply to a CreateFrame'd virtual template instance.
--   * Explicit SetPoint on `IconSelector` inside `BorderBox`. Without
--     this the icon grid has no anchor, so even though the popup is
--     "showing" you see nothing render.
--   * iconDataProvider + SetSelectionsDataProvider + SelectedCallback
--     wired ONCE at frame creation, not per-show. The template mixin
--     already provides GetIconByIndex/GetNumIcons/GetIndexOfIcon as
--     dataProvider proxies, so we don't redefine them.
--   * No OnShow / OnHide override needed Ã¢â‚¬â€ the template's own OnShow
--     handles event registration; we just position once.
local iconPickerCallback = nil
local iconPickerFrame = nil
-- The picker's search (by name or ID); defined below getPlayerSpells.
local filterIcons

local function buildIconPickerFrame()
    if iconPickerFrame then return iconPickerFrame end
    if not IconSelectorPopupFrameTemplateMixin then return nil end

    local f = CreateFrame("Frame", "GSE_IconSelectorPopupFrame", UIParent, "IconSelectorPopupFrameTemplate")
    f:Hide()

    -- Shown in a GSE window, like the rest of the addon: GSE title bar, X to
    -- close, GSE skin. Blizzard's grid and filter sit in its content; the
    -- macro popup's own border, backdrop and Cancel are hidden below. The
    -- window is kept for the session (never released to the widget pool).
    local window = GSE.UI:Create("Frame")
    window:SetTitle(L["Choose an Icon"])
    window.frame:SetFrameStrata("DIALOG")
    window.frame:ClearAllPoints()
    window.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    window:SetCallback("OnClose", function()
        iconPickerCallback = nil
        window.frame:Hide()
    end)
    f.gseWindow = window
    f:SetParent(window.content)
    f:ClearAllPoints()
    f:SetAllPoints(window.content)
    f:SetFrameStrata("DIALOG")
    if f.BG then f.BG:Hide() end
    if f.BorderBox then
        for _, key in ipairs({"TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
            "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center"}) do
            if f.BorderBox[key] then f.BorderBox[key]:Hide() end
        end
        if f.BorderBox.CancelButton then f.BorderBox.CancelButton:Hide() end
    end

    -- Strip the macro-name workflow Blizzard's template assumes Ã¢â‚¬â€ the
    -- name editbox, its header label, the "Currently Selected" preview
    -- on the right, and the Okay button itself are all geared toward
    -- creating/editing a named macro. We just want "click an icon Ã¢â€ â€™
    -- return it." Hide them all and skip the Okay-button confirm step.
    if f.BorderBox then
        if f.BorderBox.IconSelectorEditBox    then f.BorderBox.IconSelectorEditBox:Hide() end
        if f.BorderBox.EditBoxHeaderText      then f.BorderBox.EditBoxHeaderText:Hide() end
        if f.BorderBox.SelectedIconArea       then f.BorderBox.SelectedIconArea:Hide() end
        if f.BorderBox.OkayButton             then f.BorderBox.OkayButton:Hide() end
    end

    -- Initialise the icon data provider ONCE. Methods GetIconByIndex /
    -- GetNumIcons / GetIndexOfIcon are inherited from
    -- IconSelectorPopupFrameTemplateMixin and auto-proxy through this.
    f.iconDataProvider = CreateAndInitFromMixin(
        IconDataProviderMixin, IconDataProviderExtraType.None)

    -- The name-entry section above is hidden, so the "Choose an Icon" header
    -- and the icon-type filter move up into its place (Blizzard's template
    -- has them at -79 and -68, below it) and the grid goes under them. With
    -- only the grid moved up, the header and filter sat over its first rows.
    if f.BorderBox then
        if f.BorderBox.IconSelectionText then
            f.BorderBox.IconSelectionText:ClearAllPoints()
            f.BorderBox.IconSelectionText:SetPoint("LEFT", f.BorderBox, "TOPLEFT", 4, -14)
        end
        if f.BorderBox.IconTypeDropdown then
            f.BorderBox.IconTypeDropdown:ClearAllPoints()
            f.BorderBox.IconTypeDropdown:SetPoint("TOPRIGHT", f.BorderBox, "TOPRIGHT", 0, 0)
        end
    end
    -- The icon grid needs an explicit anchor, under the header and filter.
    -- Its template strata (HIGH) is reset to the window's, or the window's
    -- own background would hide it.
    f.IconSelector:ClearAllPoints()
    f.IconSelector:SetPoint("TOPLEFT", f.BorderBox, "TOPLEFT", 0, -34)
    f.IconSelector:SetFrameStrata("DIALOG")
    f.IconSelector:SetSelectionsDataProvider(
        GenerateClosure(f.GetIconByIndex, f),
        GenerateClosure(f.GetNumIcons,    f))

    -- Search along the bottom (filterIcons): a spell ID or icon file ID, or
    -- part of a spell name. No match turns the text red and leaves every icon
    -- showing; empty shows every icon again.
    local allIcons = {GenerateClosure(f.GetIconByIndex, f), GenerateClosure(f.GetNumIcons, f)}
    local search = CreateFrame("EditBox", nil, f, "SearchBoxTemplate")
    search:SetSize(220, 20)
    search:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 8, 4)
    if search.Instructions then search.Instructions:SetText(L["Search by name or ID"]) end
    local pending
    search:HookScript("OnTextChanged", function(self)
        if pending then pending:Cancel() end
        pending = C_Timer.NewTimer(0.25, function()
            local list = filterIcons(f, self:GetText())
            if list and #list > 0 then
                f.IconSelector:SetSelectionsDataProvider(function(i) return list[i] end, function() return #list end)
            else
                f.IconSelector:SetSelectionsDataProvider(allIcons[1], allIcons[2])
            end
            f.IconSelector:UpdateSelections()
            if list and #list == 0 then
                self:SetTextColor(1, 0.25, 0.25)
            else
                self:SetTextColor(1, 1, 1)
            end
        end)
    end)
    f.gseSearch = search

    -- Single-click commit: as soon as the user picks an icon, fire the
    -- callback and hide. The window's X dismisses without a selection.
    -- No Okay-button round-trip.
    f.IconSelector:SetSelectedCallback(function(_, icon)
        if iconPickerCallback and icon then
            local cb = iconPickerCallback
            iconPickerCallback = nil
            cb(icon)
        end
        window.frame:Hide()
    end)

    -- The window: the grid (494 x 361) under the 34 header row, the 28
    -- search row under it, plus the window's own chrome round its content,
    -- measured from the window.
    window.frame:SetSize(600, 500)
    local chromeW = window.frame:GetWidth() - window.content:GetWidth()
    local chromeH = window.frame:GetHeight() - window.content:GetHeight()
    window.frame:SetSize(494 + chromeW, 34 + 361 + 6 + 28 + chromeH)

    iconPickerFrame = f
    return f
end

local function ShowNativeIconPicker(callback)
    local f = buildIconPickerFrame()
    if not f then
        GSE.Print("|cffff6666GSE QoL:|r icon picker template unavailable.", "Error")
        return
    end
    iconPickerCallback = callback
    -- Scroll the grid to its top on each open so it renders cleanly.
    -- Wrapped in pcall because the icon data provider can lazy-init
    -- and throw on the first show after a /reload Ã¢â‚¬â€ when invoked from
    -- inside a context-menu callback the menu system swallows errors
    -- silently and the user just sees nothing happen.
    local ok, err = pcall(function()
        if f.IconSelector and f.iconDataProvider and f.iconDataProvider:GetNumIcons() > 0 then
            f.IconSelector:SetSelectedIndex(1)
            f.IconSelector:ScrollToSelectedIndex()
        end
    end)
    if not ok then
        GSE.Print("|cffff6666GSE QoL:|r icon picker init failed: " .. tostring(err), "Error")
    end
    f.gseWindow.frame:Show()
    f:Show()
    if f.gseSearch then f.gseSearch:SetText("") end
end
if GSE.WagoAnalytics then
    GSE.WagoAnalytics:Switch("Patron", true)
end

-- Editor capability: allow more than one editor window open at once.
GSE.CanMultiWindow = function() return true end

-- Editor capability: show the Raw Edit button.
GSE.CanRawEdit = function() return true end

-- Appended to the icon context menu in the editor for QoL users.
GSE.OnBuildIconMenu = function(rootDescription, lbl, sequence, version, keyPath)
    rootDescription:CreateDivider()
    rootDescription:CreateButton(L["Choose any icon..."], function()
        ShowNativeIconPicker(function(iconID)
            lbl:SetText("|T" .. iconID .. ":0|t")
            sequence.Versions[version].Actions[keyPath].Icon = iconID
            sequence.Versions[version].Actions[keyPath].IconUserSelected = true
        end)
    end)
end

-- Stamp the checksum onto the locally saved sequence on every save.
local function onSequenceSaved(_, id)
    if not GSE.ComputeSequenceChecksum then return end
    local _, classid = GSE.SequenceEnvelope(id)
    local seq = classid ~= nil and GSE.Library[classid] and GSE.Library[classid][id]
    if seq and seq.MetaData then
        seq.MetaData.Checksum = GSE.ComputeSequenceChecksum(seq)
        -- The checksum is computed from the body, so it is recovered on the
        -- next load; protected content keeps its sealed blob instead.
        GSE.StoreSequenceBody(classid, id, seq)
    end
end
-- A listener of its own: AceEvent keeps ONE handler per message per object,
-- so several modules registering the same message on GSE silently replaced
-- each other -- only the last to load ran.
LibStub("AceEvent-3.0"):Embed({}):RegisterMessage(Statics.Messages.SEQUENCE_UPDATED, onSequenceSaved)

-- MS Click Timing options, added to GSE's General options page (Options.lua calls
-- this hook when present). Used for PAUSE block calculations.
local function ClampNumber(value, minimum, maximum, fallback)
    value = tonumber(value) or fallback or minimum
    if value < minimum then value = minimum end
    if maximum and value > maximum then value = maximum end
    return math.floor(value + 0.5)
end
GSE.OnBuildClickTimingOptions = function(optionsCategory)
    do
        local layout = SettingsPanel:GetLayout(optionsCategory)
        layout:AddInitializer(Settings.CreateElementInitializer("SettingsListSectionHeaderTemplate", {["name"] = "MS Click Timing", ["tooltip"] = "Used for PAUSE Block Calculations"}))
    end

    if GSE.isEmpty(GSE.GSE_C) then GSE.GSE_C = {} end
    do
        local function GetValue()
            GSE.GSE_C.msClickRate = ClampNumber(GSE.GSE_C.msClickRate, 100, 1000, 250)
            return GSE.GSE_C.msClickRate
        end
        local function SetValue(value)
            GSE.GSE_C.msClickRate = ClampNumber(value, 100, 1000, 250)
        end
        local setting = Settings.RegisterProxySetting(optionsCategory, "charmsClickRate", Settings.VarType.Number, "This Character - MS Click Rate", 250, GetValue, SetValue)
        local options = Settings.CreateSliderOptions(100, 1000, 1)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
        Settings.CreateSlider(optionsCategory, setting, options, L["The milliseconds being used in key click delay."])
    end

    do
        local function GetValue()
            GSE.GSEOptions.msClickRate = ClampNumber(GSE.GSEOptions.msClickRate, 100, 1000, 250)
            return GSE.GSEOptions.msClickRate
        end
        local function SetValue(value)
            GSE.GSEOptions.msClickRate = ClampNumber(value, 100, 1000, 250)
        end
        local setting = Settings.RegisterProxySetting(optionsCategory, "msClickRate", Settings.VarType.Number, "Global Default - MS Click Rate", 250, GetValue, SetValue)
        local options = Settings.CreateSliderOptions(100, 1000, 1)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
        Settings.CreateSlider(optionsCategory, setting, options, L["The milliseconds being used in key click delay."])
    end
end

GSE.OnTreeContextMenuExtras = function(rootDescription, ctx)
    rootDescription:CreateButton(
        string.format(L["Open %s in New Window"], ctx.sequencename),
        function()
            local targetGroup = ctx.group
            local depth = ctx.unique[1] == "VARIABLES" and 2 or 3
            if #ctx.unique == depth then
                targetGroup = ctx.group .. "\001config"
            elseif ctx.unique[#ctx.unique] == "newversion" then
                targetGroup = ctx.group:gsub("newversion$", "config")
            end
            local editor = GSE.CreateEditor()
            editor.ManageTree()
            editor:Show()
            C_Timer.After(0, function()
                if GSE.GUI.SelectEditorTreePath then
                    GSE.GUI.SelectEditorTreePath(editor, targetGroup)
                end
            end)
        end
    )
end

-- Player spellbook enumeration for the Tab spell list. The pre-#1914 QoL
-- kept an event-refreshed playerSpells cache; enumerating on demand at
-- menu-open time is fast enough (one pass over the spellbook) and cannot
-- go stale, so the cache and its AceEvent plumbing were not restored.
--
-- Two spellbook APIs, and the choice is made per FUNCTION rather than per
-- table. Checking `C_SpellBook` alone is not enough: TBC Classic Anniversary
-- and MoP Classic expose C_SpellBook while missing parts of it — the same
-- trap that produced ~179 errors per save in #1925, see the comment on
-- spellIDIsInSpellBook in GSE/API/translator.lua. A client with a partial
-- C_SpellBook needs the legacy path, so require every function the modern
-- loop actually calls before choosing it.
local function getPlayerSpells()
    local spells, seen = {}, {}
    local function add(name)
        -- Dedupe by name. Classic lists one entry per RANK, and a macro wants
        -- the name only — /cast <name> already picks the highest rank known.
        if name and name ~= "" and not seen[name] then
            seen[name] = true
            spells[#spells + 1] = name
        end
    end

    local numSkillLines = C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines
    local skillLineInfo = C_SpellBook and C_SpellBook.GetSpellBookSkillLineInfo
    local modernItemInfo = C_SpellBook and C_SpellBook.GetSpellBookItemInfo

    if numSkillLines and skillLineInfo and modernItemInfo then
        -- Retail and any Classic client with the full modern API. Skill line 1
        -- is General; the pre-#1914 list started at 2 and that is kept -- it is
        -- mostly Hero's Path, Warbands, Mobile Banking and the like, which are
        -- noise in a macro's spell list. Single-Button Assistant is the one
        -- thing worth having from that area and it is not a spellbook row at
        -- all; it is added by name below.
        for tab = 2, numSkillLines() do
            local lineinfo = skillLineInfo(tab)
            if not lineinfo then break end
            local offset = lineinfo.itemIndexOffset or 0
            for i = 1, lineinfo.numSpellBookItems or 0 do
                local spellinfo = modernItemInfo(i + offset, 0)
                if spellinfo and spellinfo.name and not spellinfo.isPassive and not spellinfo.isOffSpec then
                    add(spellinfo.name)
                end
            end
        end
    elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        -- Classic: tabs instead of skill lines, every lookup takes a book type,
        -- and passive/offspec live behind separate calls rather than fields on
        -- an info table. Before this, Classic fell through the C_SpellBook
        -- guard and the menu offered an empty Insert Spell list.
        local bookType = BOOKTYPE_SPELL or "spell"
        for tab = 2, GetNumSpellTabs() do
            local _, _, offset, numSlots, _, offSpecID = GetSpellTabInfo(tab)
            -- offSpecID is Cata+ only; nil on older clients, 0 for the active
            -- spec. Anything else is another spec's book and is skipped, which
            -- is what isOffSpec does on the modern path.
            if offset and numSlots and (offSpecID == nil or offSpecID == 0) then
                for i = offset + 1, offset + numSlots do
                    -- "FUTURESPELL" is a not-yet-learned row shown greyed out;
                    -- only "SPELL" is castable. A client without the info call
                    -- still lists names rather than nothing.
                    local itemType = GetSpellBookItemInfo and GetSpellBookItemInfo(i, bookType)
                    local passive = IsPassiveSpell and IsPassiveSpell(i, bookType)
                    if (itemType == nil or itemType == "SPELL") and not passive then
                        add((GetSpellBookItemName(i, bookType)))
                    end
                end
            end
        end
    end

    -- Racials live in the General skill line, which the walk above skips
    -- because the rest of it (Hero's Path, Warbands, Mobile Banking...) is
    -- noise in a macro's spell list. Nothing in the API marks a spell as
    -- racial, so the ones for the player's race are named by id -- by ID and
    -- not by name, because a name test would only work in English.
    local RACE_RACIALS = {
        Human = {59752}, Dwarf = {20594}, NightElf = {58984}, Gnome = {20589},
        Draenei = {59544, 59545, 59543, 59542, 59547, 59548, 28880, 121093, 370626, 416250},
        Worgen = {68992}, Pandaren = {107079}, KulTiran = {287712},
        DarkIronDwarf = {265221}, VoidElf = {256948}, LightforgedDraenei = {255647},
        Mechagnome = {312924}, Orc = {20572, 33697, 33702}, Scourge = {7744},
        Tauren = {20549}, Troll = {26297}, BloodElf = {202719, 50613, 25046, 69179,
            80483, 155145, 129597, 232633, 28730},
        Goblin = {69070}, Nightborne = {260364}, HighmountainTauren = {255654},
        MagharOrc = {274738}, ZandalariTroll = {291944}, Vulpera = {312411},
        Dracthyr = {357214}, EarthenDwarf = {436344}, Haranir = {1237885},
    }
    -- Not "UnitRace and UnitRace(...)": `and` yields a SINGLE value, so the
    -- second return -- the race token this table is keyed on -- was dropped
    -- and no racial ever matched.
    local raceToken
    if UnitRace then raceToken = select(2, UnitRace("player")) end
    for _, spellID in ipairs(raceToken and RACE_RACIALS[raceToken] or {}) do
        -- Known-only: a race with several racials (Draenei, Blood Elf) has just
        -- one in this character's book, and the rest would be uncastable.
        if not IsSpellKnown or IsSpellKnown(spellID) then
            local info = GSE.GetSpellInfo and GSE.GetSpellInfo(spellID)
            add(info and info.name)
        end
    end

    -- Single-Button Assistant is not a spellbook row -- it is its own action
    -- type, surfaced only through C_AssistedCombat -- so no walk of the book
    -- can find it however many skill lines it covers. It is castable by name
    -- (/cast Single-Button Assistant), which is exactly what this menu
    -- inserts, so add it from the API that owns it.
    if C_AssistedCombat and C_AssistedCombat.GetActionSpell then
        local ok, assistID = pcall(C_AssistedCombat.GetActionSpell)
        if ok and assistID then
            local info = GSE.GetSpellInfo and GSE.GetSpellInfo(assistID)
            add(info and info.name)
        end
    end

    table.sort(spells)
    return spells
end

filterIcons = function(f, text)
    text = strtrim(text or "")
    if text == "" then return nil end
    local list, seen = {}, {}
    local function add(icon)
        if icon and not seen[icon] then
            seen[icon] = true
            list[#list + 1] = icon
        end
    end
    local function spellIcon(spell)
        return (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spell))
            or (GetSpellTexture and GetSpellTexture(spell))
    end
    -- A number: the spell with that ID and the icon file with that ID. Text:
    -- every spell in the player's book whose name contains it (any case).
    local id = tonumber(text)
    if id then
        add(spellIcon(id))
        if f.GetIndexOfIcon and f:GetIndexOfIcon(id) then add(id) end
    else
        add(spellIcon(text))
        local lower = text:lower()
        for _, name in ipairs(getPlayerSpells()) do
            if name:lower():find(lower, 1, true) then add(spellIcon(name)) end
        end
    end
    return list
end

--- The Action block's Type, read LIVE from the action table so the menu
--- reflects the radio buttons as they are now, not as they were when the
--- block was drawn. Mirrors inferActionType in Editor.lua.
local function actionTypeOf(action)
    if type(action) ~= "table" then return "spell" end
    if action.type and action.type ~= "" then return action.type end
    if not GSE.isEmpty(action.toy) then return "toy" end
    if not GSE.isEmpty(action.item) then return "item" end
    if not GSE.isEmpty(action.pet) then return "pet" end
    if not GSE.isEmpty(action.spell) then return "spell" end
    return "macro"
end

-- The pet bar slot holding a pet spell, by ID or by name (a command such as
-- Attack sits there as a token naming a global).
local function petBarSlotOf(spell)
    if not GetPetActionInfo then return nil end
    for slot = 1, NUM_PET_ACTION_SLOTS or 10 do
        local name, _, isToken, _, _, _, spellID = GetPetActionInfo(slot)
        if isToken then name = _G[name] end
        if (spellID and spellID == spell.spellID) or (name and name == spell.name) then return slot end
    end
end

-- Tab spell list for the Action block (restores the pre-#1914 Patron
-- feature lost when the Macro Insertion Toolbar moved to GSE_MacroToolbar).
-- Spell field: pick a spell (stores via the field's own handlers) or a
-- variable. Macro commands box: insert the spell name / variable at the
-- cursor; the box's OnTextChanged owns storage, nothing else is written.
GSE.OnEditorSpellTab = function(widget, menuOwner, apply, action)
    local editBox = widget and (widget.editBox or widget.editbox)
    if not editBox then return end
    editBox:SetScript("OnTabPressed", function()
        MenuUtil.CreateContextMenu(editBox, function(ownerRegion, rootDescription)
            if actionTypeOf(action) == "pet" then
                -- The pet's spellbook, every ability by name: the field
                -- stores its spell ID (GSE.PetActionValue), which the compiler
                -- casts by name, on the pet bar or not. One on the bar says
                -- which slot, "Claw (Slot#4)" (Larry, 2026-12-06).
                rootDescription:CreateTitle(L["Pet Ability"])
                for _, spell in ipairs(GSE.GetPetSpells()) do
                    local slot = petBarSlotOf(spell)
                    local label = slot and (spell.name .. " (Slot#" .. slot .. ")") or spell.name
                    rootDescription:CreateButton(label, function() apply(spell.name) end)
                end
            else
                rootDescription:CreateTitle(L["Insert Spell"])
                for _, v in ipairs(getPlayerSpells()) do
                    rootDescription:CreateButton(v, function() apply(v) end)
                end
            end
            rootDescription:CreateTitle(L["Insert GSE Variable"])
            for k, _ in pairs(GSE.Store("variable")) do
                rootDescription:CreateButton(k, function() apply([[=GSE.V["]] .. k .. [["]()]]) end)
            end
        end)
    end)
end

-- Unit tokens for the Action block's Unit Name field. BARE tokens, not the
-- @-prefixed conditional form: the value goes straight to the secure button as
-- SetAttribute("unit", v) (Storage.lua:2587), which is Blizzard's unit
-- attribute. "@target" is macro-conditional syntax and is not valid here.
-- Grouped to match the Conditionals flyouts. raid1-40 is deliberately not
-- listed in full -- it would bury the useful entries; raid1-5 covers the
-- common case and anything past that is typed.
--
-- `types` filters the group by the Action block's Type. A pet ability has no
-- use for arena/boss units, a toy is cast on yourself, and an item is usually
-- used on a friendly target -- so the menu only offers what suits the type
-- rather than every token Blizzard would technically accept. nil = all types.
local TAB_UNITS = {
    { "Self",      { "player" } },
    { "Pet",       { "pet", "pettarget" },
                   types = { spell = true, pet = true, macro = true } },
    { "Target",    { "target", "targettarget", "focus", "focustarget" },
                   types = { spell = true, item = true, pet = true, macro = true } },
    { "Mouseover", { "mouseover", "mouseovertarget" },
                   types = { spell = true, item = true, pet = true, macro = true } },
    { "Party",     { "party1", "party2", "party3", "party4",
                     "party1target", "party2target", "party3target", "party4target" },
                   types = { spell = true, item = true, macro = true } },
    { "Raid",      { "raid1", "raid2", "raid3", "raid4", "raid5" },
                   types = { spell = true, item = true, macro = true } },
    { "Arena",     { "arena1", "arena2", "arena3" },
                   types = { spell = true, macro = true } },
    { "Boss",      { "boss1", "boss2", "boss3", "boss4" },
                   types = { spell = true, macro = true } },
}
-- No "none" entry: a one-item flyout is clutter and the Clear action below
-- already empties the field. An empty field means no unit attribute at all,
-- which is what "none" was standing in for.

-- Tab menu for the Action block's Unit Name field (Patron). Sibling of
-- GSE.OnEditorSpellTab: same signature plus the action, same contract --
-- `apply` receives the chosen token and the field's own OnTextChanged owns
-- storage.
GSE.OnEditorUnitTab = function(widget, menuOwner, apply, action)
    local editBox = widget and (widget.editBox or widget.editbox)
    if not editBox then return end
    editBox:SetScript("OnTabPressed", function()
        local atype = actionTypeOf(action)
        MenuUtil.CreateContextMenu(editBox, function(ownerRegion, rootDescription)
            rootDescription:CreateTitle(L["Insert Unit"])
            for _, group in ipairs(TAB_UNITS) do
                if not group.types or group.types[atype] then
                    -- Every group is a flyout, even a single-token one: the
                    -- category name is what the author scans for, so keeping
                    -- the shape uniform is worth more than saving a click.
                    local sub = rootDescription:CreateButton(group[1])
                    for _, token in ipairs(group[2]) do
                        sub:CreateButton(token, function()
                            apply(token)
                            return MenuResponse.Close
                        end)
                    end
                end
            end
            rootDescription:CreateDivider()
            rootDescription:CreateButton(L["Clear"], function()
                apply("")
                return MenuResponse.Close
            end)
        end)
    end)
end

-- ---------------------------------------------------------------------------
-- Tab autofill menu for the macro-commands box (Patron). Five top-level
-- categories with flyouts: Commands / Conditionals / Spells / Macros /
-- GSE Variables. Static lists are authored by Larry; Spells, Macros and
-- Variables are live. Insertion is caret-aware (see insertSmart).
-- ---------------------------------------------------------------------------
local TAB_COMMANDS = {
    "/cast", "/castsequence", "/use", "/stopmacro", "/stopcasting", "/cancelaura",
    "/cancelform", "/targetenemy", "/targetlasttarget", "/cleartarget", "/focus",
    "/startattack", "/stopattack", "/petattack", "/petfollow", "/petpassive", "/ping",
}
local TAB_RESET_VALUES = { "combat", "target", "5", "10", "15", "20", "30", "45", "60" }
-- Whole lines people write over and over in sequences: inserted exactly as
-- written, as their own row.
local TAB_BOILERPLATES = {
    "/cast [@cursor]",
    "/cast [@mouseover,combat][@targettarget,combat][combat]",
    "/cast [@player]",
    "/cast [harm,@mouseover,exists]",
    "/cast [harm] Single-Button Assistant",
    "/cast [help,@focus,exists,combat][combat]",
    "/cast [help,@focus,nodead,exists]",
    "/cast [help,@mouseover,exists]",
    "/cast [nomounted]",
    "/cast [nostealth] Stealth",
    "/castsequence [harm,@mouseover,exists]",
    "/castsequence [help,@mouseover,exists]",
    "/cqs",
    "/petattack [harm,combat]",
    "/ping [harm,@target,exists,group:scenario] attack",
    "/startattack",
    "/stopmacro",
    "/stopmacro [@playertarget,noexists][channeling]",
    "/stopmacro [channeling]",
    "/targetenemy [noharm][dead]",
    "/use [@pet,dead]",
    "/use [combat]",
    "/use [nopet,nodead] Call Pet",
}
local TAB_CONDITIONALS = {
    { "Modifiers", {
        "mod", "mod:alt", "mod:ctrl", "mod:ctrlalt", "mod:shift", "mod:shiftalt",
        "mod:shiftctrl", "nomod",
    }},
    { "Combat", {
        "channeling", "combat", "flying", "indoors", "mounted", "nochanneling", "nocombat",
        "noflying", "nomounted", "nostealth", "outdoors", "pvpcombat", "stealth",
        "swimming",
    }},
    { "Target", {
        "@arena1", "@arena2", "@arena3", "@boss1", "@boss2", "@cursor", "@focus",
        "@focustarget", "@mouseover", "@mouseovertarget", "@none", "@party1", "@party2",
        "@party3", "@party4", "@pet", "@pettarget", "@player", "@target", "@targettarget",
        "dead", "exists", "harm", "help", "nodead", "noexists", "noharm", "nohelp",
        "noparty", "noraid", "party", "raid",
    }},
    { "Character", {
        "advflyable", "canexitvehicle", "flyable", "form:0", "form:1", "form:2", "form:3",
        "form:4", "form:5", "form:6", "group:party", "group:raid", "group:scenario",
        "known:ID", "nogroup", "nopet", "pet", "spec:1", "spec:2", "spec:3", "spec:4",
        "stance:0", "stance:1", "stance:2", "stance:3",
    }},
}

-- Names of GSE-managed in-game macros (the editor's Macros section).
local function getManagedMacroNames()
    local names, seen = {}, {}
    local isMacroNode = GSE.IsStoredMacroNode
    if type(GSE.Store("macro")) == "table" then
        for k, v in pairs(GSE.Store("macro")) do
            if isMacroNode(v) then
                if not seen[k] then seen[k] = true; names[#names + 1] = k end
            elseif type(v) == "table" then -- per-character bucket
                for k2, v2 in pairs(v) do
                    if isMacroNode(v2) and not seen[k2] then seen[k2] = true; names[#names + 1] = k2 end
                end
            end
        end
    end
    table.sort(names)
    return names
end

-- Tab line builder. Shared by the sequence editor's macro block and by the
-- Macro editor's boxes; `opts` carries the two differences between them:
--   opts.macroMode  the gates read the CURRENT LINE instead of the whole box.
--                   A block holds one line's worth and may BE a macro name or a
--                   variable; a WoW macro is a stack of lines that legitimately
--                   opens with #showtooltip, and whole-box gating greys the
--                   entire menu out the moment such a line exists.
--   opts.variables  offer GSE variables. A managed macro is compiled through
--                   GSE.CompileMacroText, which evaluates a leading "=" -- an
--                   unmanaged box is raw WoW macro text and is not.
local function attachMacroLineBuilder(widget, menuOwner, opts)
    opts = opts or {}
    local macroMode      = opts.macroMode and true or false
    local offerVariables = macroMode and (opts.variables and true or false) or true
    -- Tolerant on purpose: the Macro editor's original hook was called with the
    -- editbox itself, and resolving only widget.editBox would turn Tab into a
    -- silent no-op for any caller that still passes one.
    local editBox = widget and (widget.editBox or widget.editbox
        or (widget.SetScript and widget.GetText and widget))
    if not editBox then return end
    editBox:SetScript("OnTabPressed", function()
        -- Line-builder session. The bracket group is NEVER left open in the text:
        -- every conditional pick rewrites the whole group in place ([a] -> [a,b]),
        -- so the text is always valid and no menu-close event is needed (Blizzard
        -- menus release/re-acquire unpredictably during navigation and refresh --
        -- probe-proven -- so nothing here depends on their lifecycle).
        local buildMenu -- forward declaration: pickCommand reopens the menu with it
        -- Every gate-changing pick reopens the menu, and MenuUtil.CreateContextMenu
        -- anchors at the MOUSE -- so each reopen re-anchored under the row just
        -- clicked and the menu walked across the screen. Blizzard's manager takes
        -- an explicit anchor (MenuManagerMixin:OpenMenu, public via the proxy), so
        -- pin the menu under the macro box for the whole build session. Falls back
        -- to the cursor-anchored path if any piece is missing on older flavours.
        local function openMenu()
            local mgr = Menu and Menu.GetManager and Menu.GetManager()
            if mgr and mgr.OpenMenu and AnchorUtil and AnchorUtil.CreateAnchor
                and MenuUtil.CreateRootMenuDescription and Menu.PopulateDescription then
                local mixin = editBox.menuMixin
                    or (MenuVariants and MenuVariants.GetDefaultContextMenuMixin
                        and MenuVariants.GetDefaultContextMenuMixin())
                local desc = MenuUtil.CreateRootMenuDescription(mixin)
                Menu.PopulateDescription(buildMenu, editBox, desc)
                mgr:OpenMenu(editBox, desc, AnchorUtil.CreateAnchor("TOPLEFT", editBox, "BOTTOMLEFT", 0, -2))
                return
            end
            MenuUtil.CreateContextMenu(editBox, buildMenu)
        end
        -- Start every session on DECODED text: colour codes injected by repaints
        -- between sessions make raw offsets lie (splices landed inside escape
        -- sequences and shredded them). Strip the codes, remap the caret to its
        -- visible position, and run all session math on plain text; colouring
        -- returns after the session via the normal repaint paths.
        local function stripCodes(t)
            t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            t = t:gsub("|c%x*$", ""):gsub("|$", "")
            return t
        end
        local rawText = editBox:GetText() or ""
        local caretPos = (editBox.GetCursorPosition and editBox:GetCursorPosition()) or #rawText
        local decoded = (GSE.DecodeMacroEditorText and GSE.DecodeMacroEditorText(rawText)) or stripCodes(rawText)
        -- The session's anchor is the caret's LINE INDEX (0-based), not a byte
        -- offset. Byte offsets die the moment anything rewrites the box under
        -- the open menu -- probe-proven: the macro editor's deferred compile
        -- fired mid-session (143 -> 131 chars) and a cursor of 77 silently
        -- slid off "/cast [combat]" onto the "/petattack" line. Newlines
        -- survive recolouring AND compile normalisation, so the line number is
        -- stable; every read below re-derives fresh offsets from it.
        local sessionLine
        if decoded ~= rawText then
            -- Only the caret's LINE matters here: the session snaps to the
            -- line END right after this. Visible-character remapping across
            -- formats is fragile (any markup beyond |c..|r that decoding
            -- strips -- links, textures -- makes the counted offset overshoot
            -- and fall off the end, which is how picks landed on the box's
            -- LAST line). Newlines survive every encode/decode untouched, so
            -- count them instead: same line index in both texts, always.
            local _, lineIndex = rawText:sub(1, caretPos):gsub("\n", "")
            sessionLine = lineIndex
            local mapped = 0
            for _ = 1, lineIndex do
                local nl = decoded:find("\n", mapped + 1, true)
                if not nl then mapped = #decoded break end
                mapped = nl
            end
            -- ...and keep the caret on the COLUMN it was on. It used to snap
            -- to the line's end because the session builds there, but moving
            -- someone's caret when they press Tab is the more surprising half
            -- of that trade. Count the visible characters before the caret
            -- within its own line -- line-scoped, so the whole-text remap the
            -- note above rejects is not in play -- and clamp to the line end,
            -- which absorbs any markup stripped by decoding that would
            -- otherwise overshoot.
            local lineStart = mapped
            local rawLineStart = 0
            for _ = 1, lineIndex do
                local nl = rawText:find("\n", rawLineStart + 1, true)
                if not nl then rawLineStart = #rawText break end
                rawLineStart = nl
            end
            local visibleCol = #stripCodes(rawText:sub(rawLineStart + 1, caretPos))
            local lineEndNl = decoded:find("\n", lineStart + 1, true)
            local lineEnd = (lineEndNl and lineEndNl - 1) or #decoded
            mapped = math.min(lineStart + visibleCol, lineEnd)
            editBox:SetText(decoded)
            if editBox.SetCursorPosition then editBox:SetCursorPosition(mapped) end
            caretPos = mapped
            widget.gseRecolourToken = (widget.gseRecolourToken or 0) + 1
        end
        if not sessionLine then
            local _, n = rawText:sub(1, caretPos):gsub("\n", "")
            sessionLine = n
        end
        local cursor = caretPos
        -- the builder always appends to the caret's LINE END (rule of thumb:
        -- Commands > Conditionals > Reset > Spells; a parked mid-line caret
        -- must not scatter picks into the middle of the line)
        local groupTokens = {}
        local groupStart, groupLen = nil, 0
        local resetStart, resetLen, resetValues = nil, 0, {}
        local condBase -- canonical slot for a new group: right after the command

        -- Editor.lua's focus-loss commit repaint would inject colour codes and
        -- shift these raw offsets; suppress it with a rolling deadline that
        -- self-expires shortly after the last pick.
        local function touchSession()
            editBox.gseTabSessionUntil = GetTime() + 2
        end
        touchSession()

        -- A repaint can sneak colour codes back into the box mid-session
        -- (probe-proven: 47 plain chars -> 95 coloured between two picks), so
        -- EVERY session read runs on decoded text and every splice writes
        -- decoded text back -- the session is colour-proof by construction.
        local function plainFull()
            local f = editBox:GetText() or ""
            return (f:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
        end
        -- "Need Stuff Here" is the new-block placeholder, not content.
        local rawBox = decoded
        -- Block-only: "Need Stuff Here" is the empty-block placeholder, and the
        -- branch it drives in splice() REPLACES the whole box. A WoW macro must
        -- never take that path, however its text happens to read.
        local boxIsPlaceholder = (not macroMode)
            and tostring(rawBox):match("^%s*Need Stuff Here%s*$") ~= nil
        -- The placeholder is not a row of content: report the row as EMPTY so a
        -- command lands IN it rather than on a new line under it (the splice
        -- replaces the placeholder outright, which would leave that newline
        -- stranded at the top of the block).
        local currentLineText -- assigned below, once lineBounds exists
        -- The session's row, by line index -- byte-offset backscans went stale
        -- whenever the box was rewritten under the menu (see sessionLine).
        local function rowBeforeCaret()
            if boxIsPlaceholder then return "" end
            return currentLineText and currentLineText() or ""
        end

        -- One undo step per pick: the text IS the state (adoptClause re-derives
        -- everything from it), so snapshotting text + caret is enough to walk
        -- back a misclick.
        local history = {}
        local function pushHistory()
            history[#history + 1] = {
                -- decoded: cursor offsets are plain-text offsets, so a snapshot
                -- that still held colour codes would restore a shifted caret
                text = plainFull(),
                cursor = cursor,
                line = sessionLine,
                placeholder = boxIsPlaceholder,
            }
        end
        -- Splice `text` in at [at, at+replacing) via SetText: Insert() depends on
        -- the live caret and the box is unfocused while the menu is up.
        local function splice(at, replacing, text)
            touchSession()
            pushHistory()
            if boxIsPlaceholder then
                editBox:SetText(text)
                boxIsPlaceholder = false
                cursor = #text
            else
                local full = plainFull()
                at = math.max(0, math.min(at, #full))
                editBox:SetText(full:sub(1, at) .. text .. full:sub(at + replacing + 1))
                cursor = at + #text
            end
            if editBox.SetCursorPosition then editBox:SetCursorPosition(cursor) end
            -- cancel the debounced live repaint the SetText just scheduled
            widget.gseRecolourToken = (widget.gseRecolourToken or 0) + 1
        end
        local function resetGroup() groupTokens = {}; groupStart, groupLen = nil, 0 end
        -- splice()'s own trailing token-bump exists to invalidate a STALE
        -- debounce queued by an EARLIER edit (so it can't paint a now-wrong
        -- "liveText" over this pick) -- but it also cancels the repaint our
        -- own SetText just queued, so the box never recoloured once a pick
        -- produced usable text. Waiting for a natural OnEditFocusLost to do it
        -- instead does not work: the box already lost focus once, when the Tab
        -- menu first opened, and nothing gives it focus back -- there is no
        -- second focus-loss event left to fire the commit repaint. The session
        -- is colour-proof by construction (every read re-decodes), so it is
        -- safe to repaint explicitly, reopened-menu picks included.
        local function commitRecolour()
            if GSE.GUI and GSE.GUI.RefreshMacroEditorColoredText then
                GSE.GUI.RefreshMacroEditorColoredText(widget, plainFull(), true)
            end
        end
        local function undoLast()
            local prev = table.remove(history)
            if not prev then return MenuResponse.Refresh end
            touchSession()
            editBox:SetText(prev.text)
            cursor = prev.cursor
            sessionLine = prev.line or sessionLine
            boxIsPlaceholder = prev.placeholder
            if editBox.SetCursorPosition then editBox:SetCursorPosition(cursor) end
            widget.gseRecolourToken = (widget.gseRecolourToken or 0) + 1
            -- every gate can change on an undo, so rebuild the menu
            C_Timer.After(0, openMenu)
            return MenuResponse.Close
        end
        -- Bounds of the session's line, re-derived from the LIVE text on every
        -- read: [startPos, endPos] plus the text itself. sessionLine is clamped
        -- to the last real line, so a rewrite that removed lines cannot walk
        -- the anchor off the end.
        local function lineBounds()
            local full = plainFull()
            local startPos, walked = 1, 0
            while walked < sessionLine do
                local nl = full:find("\n", startPos, true)
                if not nl then break end
                startPos = nl + 1
                walked = walked + 1
            end
            local nl = full:find("\n", startPos, true)
            local endPos = (nl and nl - 1) or #full
            return startPos, endPos, full
        end
        -- True end of the session's row: ,nil and ; must land at the END of
        -- the line regardless of where the visible caret sits.
        local function lineEndPos()
            local _, endPos = lineBounds()
            return endPos
        end
        currentLineText = function()
            local startPos, endPos, full = lineBounds()
            return full:sub(startPos, endPos)
        end
        -- Keep the caret where the author left it, clamped into this line.
        -- ,nil and ';' still use lineEndPos() explicitly -- they belong at the
        -- row's end wherever the caret is -- but a spell now lands at the
        -- caret, so the session must not move it first.
        do
            local startPos, endPos = lineBounds()
            cursor = math.max(startPos - 1, math.min(cursor, endPos))
        end
        -- A blank line is a row the author chose, and it is buildable: a spell
        -- pick supplies the "/cast", and Command/Boilerplate already insert
        -- inline on an empty row via rowBeforeCaret(). Session start used to
        -- snap off a blank line onto the last line with content, which put the
        -- pick at the end of the row ABOVE the caret.
        -- Re-derive the clause state from the LIVE text -- the text is the single
        -- source of truth. Tracked offsets go stale the moment a pick ends a
        -- clause (a spell or ';' clears the group) or the author types between
        -- picks, which is how a second conditional ended up in its own bracket
        -- instead of merging into the one already on the line. Run at session
        -- start AND before every conditional/reset pick so the canonical order
        -- (Command > Conditionals > Reset > Spells) always holds: an existing
        -- [group] is merged into, an existing reset= extended, and a new group
        -- opens right after the command (or the "; ") -- never after the spells.
        local function adoptClause()
            groupTokens, groupStart, groupLen = {}, nil, 0
            resetStart, resetLen, resetValues = nil, 0, {}
            condBase = nil
            local endPos = lineEndPos()
            local line = currentLineText()
            local lineStart0 = endPos - #line
            local ci, cj = line:find("^%s*/%S+%s?")
            if cj then condBase = lineStart0 + cj end
            -- a ';' starts a new clause with its own group + reset=: adopt only
            -- the tail after the LAST ';' so a re-Tab keeps building the clause
            -- in progress instead of merging into an earlier one.
            local base = line:find(";[^;]*$") or 0
            if base > 0 then
                condBase = lineStart0 + base + #(line:sub(base + 1):match("^%s*") or "")
            end
            local tail = line:sub(base + 1)
            local gi, gj = tail:find("%[.-%]")
            if gi then
                local seg = tail:sub(gi + 1, gj - 1)
                if tail:sub(gj + 1, gj + 1) == " " then gj = gj + 1 end
                groupStart = lineStart0 + base + gi - 1
                groupLen = gj - gi + 1
                for tok in seg:gmatch("[^,]+") do
                    groupTokens[#groupTokens + 1] = tok:match("^%s*(.-)%s*$")
                end
            end
            local ri, rj = tail:find("reset=%S+")
            if ri then
                local vals = tail:sub(ri + 6, rj)
                if tail:sub(rj + 1, rj + 1) == " " then rj = rj + 1 end
                resetStart = lineStart0 + base + ri - 1
                resetLen = rj - ri + 1
                for v in vals:gmatch("[^/]+") do resetValues[#resetValues + 1] = v end
            end
        end
        adoptClause()

        -- Command: inline on an empty row, otherwise a new row. Starts a fresh line build.
        local function pickCommand(cmd)
            resetGroup()
            resetStart, resetLen, resetValues = nil, 0, {}
            local row = rowBeforeCaret()
            if row:match("^%s*$") then splice(lineEndPos(), 0, cmd .. " ")
            else
                splice(lineEndPos(), 0, "\n" .. cmd .. " ")
                sessionLine = sessionLine + 1 -- the build moved onto the new row
            end
            -- Refresh does not reliably re-run the root generator (probe-proven),
            -- so gates like Reset would stay stale: close and reopen for a full
            -- regeneration instead.
            condBase = cursor
            commitRecolour()
            C_Timer.After(0, openMenu)
            return MenuResponse.Close
        end
        -- Boiler plate: a whole ready-made line, inserted verbatim. Same
        -- placement rule as a command pick (inline on an empty row, otherwise a
        -- new row); the menu reopens so the line can be built on further.
        local function pickBoilerplate(text)
            resetGroup()
            resetStart, resetLen, resetValues = nil, 0, {}
            local row = rowBeforeCaret()
            if row:match("^%s*$") then splice(lineEndPos(), 0, text)
            else
                splice(lineEndPos(), 0, "\n" .. text)
                sessionLine = sessionLine + 1 -- the build moved onto the new row
            end
            commitRecolour()
            C_Timer.After(0, openMenu)
            return MenuResponse.Close
        end
        -- Conditional: rewrite the group in place, always closed: [a] -> [a,b] -> [a,b,c]
        local function pickConditional(token)
            adoptClause()
            -- Conditionals belong BEFORE reset=: if a reset segment already
            -- exists, open the group at its start and push it right.
            if not groupStart then groupStart = condBase or resetStart or lineEndPos() end
            -- Same-family colon tokens collapse into WoW's multi-value form:
            -- picking spec:1 then spec:2 yields spec:1/2 (an OR), never
            -- spec:1,spec:2 (an AND that could not be true). Applies to any
            -- prefix:value family (spec/form/stance/mod/group/known...).
            local prefix, value = token:match("^([^:]+):(.+)$")
            local collapsed = false
            if prefix then
                for i, existing in ipairs(groupTokens) do
                    if existing == prefix or existing:match("^([^:]+):") == prefix then
                        -- dedupe: picking the same value twice adds it once
                        local values = existing:match("^[^:]+:(.+)$") or ""
                        local dupe = false
                        for v in (values .. "/"):gmatch("([^/]+)/") do
                            if v == value then dupe = true break end
                        end
                        if not dupe then
                            groupTokens[i] = existing:find(":") and (existing .. "/" .. value)
                                or (existing .. ":" .. value)
                        end
                        collapsed = true
                        break
                    end
                end
            end
            if not collapsed then groupTokens[#groupTokens + 1] = token end
            local segment = "[" .. table.concat(groupTokens, ",") .. "] "
            splice(groupStart, groupLen, segment)
            local delta = #segment - groupLen
            groupLen = #segment
            if resetStart and resetStart >= groupStart then
                resetStart = resetStart + delta
            end
            -- keep the build caret at the END of the line (after any reset=)
            cursor = resetStart and (resetStart + resetLen) or (groupStart + groupLen)
            if editBox.SetCursorPosition then editBox:SetCursorPosition(cursor) end
            return MenuResponse.Refresh
        end
        -- reset= (castsequence only): its own tracked segment, values collapse
        -- into one reset= token with "/" and dedupe, e.g. reset=combat/target/5.
        local function pickReset(value)
            adoptClause()
            for _, v in ipairs(resetValues) do if v == value then return MenuResponse.Refresh end end
            local firstReset = not resetStart
            -- canonical slot: reset= sits AFTER the [group] (or the command /
            -- the "; " that opened this clause) and BEFORE the spells -- never
            -- at the caret, which may sit past spells already on the clause.
            if not resetStart then
                resetStart = (groupStart and (groupStart + groupLen)) or condBase or lineEndPos()
            end
            -- only ONE number is valid in a reset=; a second numeric pick
            -- REPLACES the existing number instead of adding another
            local replaced = false
            if tonumber(value) then
                for i, v in ipairs(resetValues) do
                    if tonumber(v) then resetValues[i] = value; replaced = true; break end
                end
            end
            if not replaced then resetValues[#resetValues + 1] = value end
            local segment = "reset=" .. table.concat(resetValues, "/") .. " "
            splice(resetStart, resetLen, segment)
            resetLen = #segment
            if firstReset then
                -- the ,nil gate depends on reset= being present; a plain Refresh
                -- does not re-run the root generator, so reopen for a fresh build
                commitRecolour()
                C_Timer.After(0, openMenu)
                return MenuResponse.Close
            end
            return MenuResponse.Refresh
        end
        -- True when the text after the LAST ';' ends with a spell name --
        -- the shared test for "does a ', ' separator / a ';' belong here".
        -- ';' starts a fresh clause, so only the tail after it counts.
        local function clauseEndsWithSpell(line)
            local clause = line:gsub("%s+$", "")
            if clause == "" or not clause:find("/", 1, true) then return false end
            local tail = (clause:match("[^;]*$") or ""):gsub("^%s+", ""):gsub("%s+$", "")
            return tail ~= ""
                and tail:match("/%S+$") == nil          -- not just the command
                and tail:match("%]$") == nil            -- not ending on a bracket group
                and tail:match("reset=%S*$") == nil     -- not ending on reset=
                and tail:match(",%s*nil$") == nil       -- not after a ,nil ender
        end
        -- Comma-separated spells are /castsequence syntax and nothing else.
        -- Every other command takes ONE action per clause, so a comma there
        -- does not mean two casts -- it makes one spell name that cannot
        -- exist. The translator draws the same line: it splits a castsequence
        -- on its commas and resolves each element (a bad one comes back in
        -- GSE.GSEOptions.UNKNOWN, which is how the author finds out), and does no
        -- such thing for any other command. So a comma the menu adds anywhere
        -- else is text the author gets no warning about.
        --
        -- One action per CLAUSE, not per row: ';' is an else, so
        -- "/cast [mod] Spella; Spellb" holds two spells legitimately. That is
        -- what joins a spell to a non-castsequence row that already has one.
        local function isCastSequenceRow(row)
            return row:match("^%s*/castsequence") ~= nil
        end
        -- An empty [] group closes the line's conditions: it lands at the END of
        -- the bracket run ("[stuff,stuff][]"), or opens one on a bare command
        -- ("/cast []"). A run already ending in [] is left alone.
        local function pickEmptyGroup()
            adoptClause()
            if not groupStart then
                splice(condBase or resetStart or lineEndPos(), 0, "[] ")
                return MenuResponse.Refresh
            end
            local full = plainFull()
            local pos, last = groupStart + 1, nil
            while true do
                local i, j = full:find("^%s*%[[^%]]*%]", pos)
                if not i then break end
                last = j
                pos = j + 1
            end
            if not last then return MenuResponse.Refresh end
            if full:sub(last - 1, last) == "[]" then return MenuResponse.Refresh end
            splice(last, 0, "[]")
            return MenuResponse.Refresh
        end
        -- Spell: lands AT THE CARET, wherever the caret is -- the same
        -- contract as pasting, and for the same reason. The caret is the one
        -- statement the author makes about where text goes, so the pick does
        -- not second-guess it: it does not hop out of a word it was left
        -- inside, and it does not fall back to the line end from inside a
        -- bracket group. Splitting a word is safe to allow because the editor
        -- already says so: the translator resolves a castsequence element by
        -- element, so both halves come back in GSE.GSEOptions.UNKNOWN -- "Bra" and
        -- "vo" go red, which is true, and the author fixes it. A pick that
        -- quietly ignores the caret produces no such signal.
        -- The line end is the fallback only when there is no caret on this row
        -- to honour, and a trailing ", nil" ender keeps the last word on the
        -- row. Joining to text that is already a spell uses the syntax the
        -- row's command actually has: ", " on a /castsequence, and "; " -- the
        -- else -- on anything else, because one clause casts one thing. Ends
        -- the session.
        local function pickSpell(name)
            local endPos = lineEndPos()
            local startPos = lineBounds()
            local line = currentLineText()
            local insertAt = endPos
            local clause = line
            local nilS = line:find(",%s*nil%s*$")
            if nilS then
                insertAt = endPos - (#line - nilS + 1)
                clause = line:sub(1, nilS - 1)
            end
            -- The caret is on this row, so that is where the spell goes.
            local listRow = isCastSequenceRow(line)
            local joiner = listRow and ", " or "; "
            local trailing = ""
            if cursor >= startPos - 1 and cursor < insertAt then
                insertAt = cursor
                clause = line:sub(1, cursor - startPos + 1)
                local after = line:sub(cursor - startPos + 2)
                -- Text after the caret needs its own separator, or the pick
                -- runs into whatever follows it.
                local nextChar = after:match("^%s*(.)")
                if nextChar and nextChar ~= "," and nextChar ~= ";" then
                    -- Only once there is a command to be a clause OF: with the
                    -- caret in front of the command word there is nothing for
                    -- a ';' to be the else of.
                    trailing = clause:find("/", 1, true) and joiner or " "
                end
            end
            -- Inside a condition the separator is a comma, because that is what
            -- a comma means there: a condition holds conditionals separated by
            -- commas. A ';' would not make a bad spell name, it would end the
            -- clause -- the row is split into alternatives on ';' before the
            -- brackets are read, so "[com; Pick; bat] Foo" is three clauses
            -- with "[com" left unterminated. "[com, Pick, bat] Foo" stays one
            -- condition that simply fails, which is the mistake shown in place.
            -- This picks the separator; it does NOT move the insert, which
            -- stays where the author put it.
            if joiner == "; " and select(2, clause:gsub("%[", "")) > select(2, clause:gsub("%]", "")) then
                joiner = ", "
                if trailing == "; " then trailing = ", " end
            end
            -- Supply the separator ourselves: the compile that can rewrite the
            -- box mid-session TRIMS trailing spaces, so "ends with a space"
            -- cannot be assumed ("/cast [combat]" + pick gave "[combat]Spell").
            local sep = ""
            if line:match("^%s*$") then
                -- Blank ROW. Tested on the line and not on the text before the
                -- caret: now that a caret at column 0 inserts there rather than
                -- at the line end, testing `clause` would prepend a second
                -- "/cast" to a row that already had one.
                -- A bare spell name is not a macro line, so give it the
                -- command the way a hand-typed line would start.
                sep = "/cast "
            elseif clause:match(",%s*$") or clause:match("%s$") then
                -- already separated -- a mid-line drop lands right after the
                -- comma of the item before it
                sep = ""
            elseif clauseEndsWithSpell(clause) then
                sep = joiner
            elseif clause ~= "" then
                sep = " "
            end
            local text = sep .. name .. trailing
            splice(insertAt, 0, text)
            -- Leave the caret just after what was inserted, so a run of picks
            -- builds left to right instead of jumping to the row's end.
            cursor = insertAt + #text
            if trailing ~= "" then cursor = cursor - #trailing end
            if editBox.SetCursorPosition then editBox:SetCursorPosition(cursor) end
            resetGroup()
            commitRecolour()
            -- the ';' and ', nil' gates change once a spell lands; a plain
            -- Refresh does not re-run the root generator, so reopen fresh
            C_Timer.After(0, openMenu)
            return MenuResponse.Close
        end

        -- Block-content rules (a block is EITHER macro text OR a lone macro
        -- name / lone variable call) are evaluated per build inside buildMenu,
        -- from the live text -- see the live* locals there.

        local function greyed(parent, label, why)
            local b = parent:CreateButton("|cFF808080" .. label .. "|r", function() end)
            if b.SetEnabled then b:SetEnabled(false) end
            if b.SetTooltip then
                b:SetTooltip(function(tooltip)
                    GameTooltip_SetTitle(tooltip, label)
                    GameTooltip_AddNormalLine(tooltip, why)
                end)
            end
            return b
        end
        local NAME_ONLY = L["Must be alone in the block - clear the block first."]
        local TEXT_ONLY = L["The block holds a macro name or variable - it must stay alone."]

        local function pickSemicolon()
            -- no space before the ; -- swallow any trailing spaces first
            local endPos = lineEndPos()
            local full = editBox:GetText() or ""
            local wsStart = endPos
            while wsStart > 0 and full:sub(wsStart, wsStart) == " " do wsStart = wsStart - 1 end
            splice(wsStart, endPos - wsStart, "; ")
            -- a ; starts a new clause on the same command: fresh group + reset,
            -- and new conditionals/reset= belong right after the "; "
            resetGroup()
            resetStart, resetLen, resetValues = nil, 0, {}
            condBase = cursor
            commitRecolour()
            -- the ';'/', nil' gates change (new clause is empty); Refresh does
            -- not re-run the root generator, so reopen for a fresh build
            C_Timer.After(0, openMenu)
            return MenuResponse.Close
        end
        local function pickNil()
            splice(lineEndPos(), 0, ", nil")
            editBox.gseTabSessionUntil = 0
            commitRecolour()
            return MenuResponse.Close
        end

        buildMenu = function(ownerRegion, rootDescription)
            -- Block-state rules are evaluated FRESH on every build: the menu is
            -- reopened mid-session (command picks) and a session that started on
            -- an empty block must not leave Macros/Variables open after the
            -- author has built a line into it.
            -- Block mode reads the whole box because a block IS one line's
            -- worth. Macro mode reads the current line: a WoW macro's other
            -- lines are none of this row's business, and its "macro name or
            -- variable" rules do not exist there at all (a #showtooltip line
            -- would otherwise read as a name and grey the whole menu out).
            local live = macroMode and currentLineText()
                or (editBox:GetText() or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            local liveIsPlaceholder = (not macroMode) and live:match("^%s*Need Stuff Here%s*$") ~= nil
            local liveHasText = not live:match("^%s*$") and not liveIsPlaceholder
            local liveFirst = live:match("^%s*(.)")
            local liveIsNameOrVar = (not macroMode) and liveHasText and liveFirst ~= "/"
            -- A fresh line must start with a command before conditionals/spells
            -- can land on it (macros/variables are the whole-block case).
            local NEEDS_CMD = L["Start the line with a command first."]
            local rowHasCmd = currentLineText():match("^%s*/%S") ~= nil

            -- Macros / GSE Variables live at the BOTTOM of the menu; they must
            -- be ALONE in the block, so they are emitted on both paths.
            local function addNameEntries()
                if macroMode then
                    -- These land as their OWN LINE rather than replacing the box.
                    -- No Macros section: a managed-macro name is a block-only
                    -- construct (a block may BE a macro name), meaningless as a
                    -- line of WoW macro text.
                    local function insertLine(content)
                        local blankRow = currentLineText():match("^%s*$") ~= nil
                        splice(lineEndPos(), 0, (blankRow and "" or "\n") .. content)
                        if not blankRow then sessionLine = sessionLine + 1 end
                        editBox.gseTabSessionUntil = 0
                        commitRecolour()
                        return MenuResponse.Close
                    end
                    if offerVariables then
                        local vars = rootDescription:CreateButton(L["GSE Variables"])
                        for k, _ in pairs(GSE.Store("variable") or {}) do
                            vars:CreateButton(k, function() return insertLine([[=GSE.V["]] .. k .. [["]()]]) end)
                        end
                    end
                elseif liveHasText then
                    greyed(rootDescription, L["Macros"], NAME_ONLY)
                    greyed(rootDescription, L["GSE Variables"], NAME_ONLY)
                else
                    local function setWhole(content)
                        touchSession()
                        editBox:SetText(content)
                        if editBox.SetCursorPosition then editBox:SetCursorPosition(#content) end
                        widget.gseRecolourToken = (widget.gseRecolourToken or 0) + 1
                        editBox.gseTabSessionUntil = 0
                        return MenuResponse.Close
                    end
                    local macros = rootDescription:CreateButton(L["Macros"])
                    for _, name in ipairs(getManagedMacroNames()) do
                        macros:CreateButton(name, function() return setWhole(name) end)
                    end
                    local vars = rootDescription:CreateButton(L["GSE Variables"])
                    for k, _ in pairs(GSE.Store("variable") or {}) do
                        vars:CreateButton(k, function() return setWhole([[=GSE.V["]] .. k .. [["]()]]) end)
                    end
                end
            end

            -- Undo sits at the top: a misclick is fixed without leaving the menu.
            if #history > 0 then
                rootDescription:CreateButton(L["Undo Last"], undoLast)
            else
                greyed(rootDescription, L["Undo Last"], L["Nothing to undo yet."])
            end
            rootDescription:CreateDivider()

            -- Boiler plates: whole lines, so no command is needed on the row first.
            if liveIsNameOrVar then
                greyed(rootDescription, L["Boiler Plates"], TEXT_ONLY)
            else
                local plates = rootDescription:CreateButton(L["Boiler Plates"])
                for _, text in ipairs(TAB_BOILERPLATES) do
                    plates:CreateButton(text, function() return pickBoilerplate(text) end)
                end
            end

            if liveIsNameOrVar then
                -- the block holds a macro name / variable: nothing else may join it
                greyed(rootDescription, L["Commands"], TEXT_ONLY)
                greyed(rootDescription, L["Conditionals"], TEXT_ONLY)
                greyed(rootDescription, L["Reset"], TEXT_ONLY)
                greyed(rootDescription, L["Spells"], TEXT_ONLY)
                greyed(rootDescription, ";", TEXT_ONLY)
                greyed(rootDescription, ", nil", TEXT_ONLY)
                addNameEntries()
                return
            end

            local cmds = rootDescription:CreateButton(L["Commands"])
            for _, c in ipairs(TAB_COMMANDS) do
                cmds:CreateButton(c, function() return pickCommand(c) end)
            end

            if rowHasCmd then
                local conds = rootDescription:CreateButton(L["Conditionals"])
                for _, group in ipairs(TAB_CONDITIONALS) do
                    local sub = conds:CreateButton(group[1])
                    for _, token in ipairs(group[2]) do
                        sub:CreateButton(token, function() return pickConditional(token) end)
                    end
                end
                conds:CreateButton("[]", function() return pickEmptyGroup() end)
            else
                greyed(rootDescription, L["Conditionals"], NEEDS_CMD)
            end

            -- Reset: only meaningful on a /castsequence line.
            if rowBeforeCaret():find("/castsequence", 1, true) then
                local resets = rootDescription:CreateButton(L["Reset"])
                for _, v in ipairs(TAB_RESET_VALUES) do
                    resets:CreateButton("reset=" .. v, function() return pickReset(v) end)
                end
            else
                greyed(rootDescription, L["Reset"], L["Only valid after a /castsequence command."])
            end

            if rowHasCmd then
                local spells = rootDescription:CreateButton(L["Spells"])
                for _, v in ipairs(getPlayerSpells()) do
                    spells:CreateButton(v, function() return pickSpell(v) end)
                end
            else
                greyed(rootDescription, L["Spells"], NEEDS_CMD)
            end

            -- ; ends the current clause and starts a new one on the same
            -- command (its own conditionals/reset), at the end of the line.
            local clause = currentLineText():gsub("%s+$", "")
            if clauseEndsWithSpell(clause) then
                rootDescription:CreateButton(";", function() return pickSemicolon() end)
            else
                greyed(rootDescription, ";", L["Only valid after a spell."])
            end

            -- ,nil line-ender: the sequence sticks on nil until the reset fires,
            -- so the spell(s) cast once per reset. Valid only at the end of a
            -- /castsequence clause that has its OWN reset= (';' starts a fresh
            -- clause) and already ends with a spell.
            local row = currentLineText()
            local tailHasReset = (row:match("[^;]*$") or ""):find("reset=", 1, true) ~= nil
            local isCastseq = isCastSequenceRow(row)
            if isCastseq and tailHasReset and clauseEndsWithSpell(row) then
                rootDescription:CreateButton(", nil", function() return pickNil() end)
            elseif not (isCastseq and tailHasReset) then
                greyed(rootDescription, ", nil", L["Requires a reset= on the line."])
            else
                greyed(rootDescription, ", nil", L["Only valid after a spell."])
            end

            addNameEntries()
        end
        openMenu()
    end)
end

-- The sequence editor's macro block: whole-box gating, no /click list (a
-- sequence embeds another sequence with an Embed block, not a click).
GSE.OnEditorMacroBlockTab = function(widget, menuOwner)
    attachMacroLineBuilder(widget, menuOwner)
end

-- Editor Tab-completion menus: press Tab in an editor field to insert a GSE
-- variable / test case (boolean field) or a variable / sequence (managed macro).
GSE.OnEditorBooleanTab = function(editBox, menuOwner, apply)
    editBox:SetScript("OnTabPressed", function()
        MenuUtil.CreateContextMenu(editBox, function(ownerRegion, rootDescription)
            rootDescription:CreateTitle(L["Insert GSE Variable"])
            for k, _ in pairs(GSE.Store("variable")) do
                rootDescription:CreateButton(k, function() apply([[=GSE.V["]] .. k .. [["]()]]) end)
            end
            rootDescription:CreateTitle(L["Insert Test Case"])
            rootDescription:CreateButton("True", function() apply([[= true]]) end)
            rootDescription:CreateButton("False", function() apply([[= false]]) end)
        end)
    end)
end
-- The Macro editor's boxes get the same builder, line-scoped. `opts.variables`
-- for the managed box only -- see the compile note on attachMacroLineBuilder.
GSE.OnEditorMacroTab = function(widget, menuOwner, opts)
    attachMacroLineBuilder(widget, menuOwner, {
        macroMode = true,
        variables = opts and opts.variables or false,
    })
end

-- Skyriding Bind Bar for Retail
--
-- Every part of this block hands a snippet to the restricted environment: the
-- Execute in UpdateVehicleBar, the _onattributechanged body below, and
-- RegisterAttributeDriver firing that body. WoW Forever (1.60.x) shipped
-- without loadstring_untainted, so each died with "attempt to call a nil
-- value"; this block was excluded there until Blizzard fixed it in
-- 1.60.1.70009 (confirmed in-game 2026-09-25). Forever runs it like retail.
if GSE.GameMode >= 11 then
    -- Native Blizzard Settings subcategory. Lifted from the master-branch
    -- pattern that was overwritten by the AceGUI removal pass — register a
    -- vertical layout subcategory and add native button initializers, one
    -- per vehicle slot. CreateSettingsButtonInitializer + SettingsPanel are
    -- standard Blizzard APIs (11.0+); the panel rebuilds each open from
    -- the initializer data so the displayed text always reflects what
    -- was saved.
    -- Prefer the subcategory pre-registered by GSE/Options/Options.lua
    -- (createBlizzOptions) so this page sits ABOVE Tools & Diagnostics. Fall
    -- back to registering our own (lands last) if it isn't there for any reason.
    local skyOptions = GSE.SkyridingOptionsCategory or Settings.RegisterVerticalLayoutSubcategory(
        Settings.GetCategory(GSE.MenuCategoryID),
        L["Skyriding / Vehicle Keybinds"]
    )

    do
        local layout = SettingsPanel:GetLayout(skyOptions)
        layout:AddInitializer(Settings.CreateElementInitializer("SettingsListSectionHeaderTemplate", {
            name = L["Skyriding / Vehicle Keybinds"],
            tooltip = "Override bindings for Skyriding, Vehicle, Possess and Override Bars",
        }))
    end

    local slotInits = {}

    local function onKeyDown(self, key)
        if key == "LCTRL" or key == "RCTRL" or key == "LALT" or key == "RALT" or
           key == "LSHIFT" or key == "RSHIFT" or key == "LMETA" or key == "RMETA" then
            return
        end
        local slotIndex = self.gseSlot
        local binding
        if key == "ESCAPE" then
            if GSE.isEmpty(GSE.GSEOptions.SkyRidingBinds) then GSE.GSEOptions.SkyRidingBinds = {} end
            GSE.GSEOptions.SkyRidingBinds[tostring(slotIndex)] = nil
            binding = L["Not Bound"]
        else
            local mods = ""
            if IsControlKeyDown() then mods = "CTRL-" .. mods end
            if IsAltKeyDown()     then mods = "ALT-"  .. mods end
            if IsShiftKeyDown()   then mods = "SHIFT-".. mods end
            binding = mods .. key
            if GSE.isEmpty(GSE.GSEOptions.SkyRidingBinds) then GSE.GSEOptions.SkyRidingBinds = {} end
            GSE.GSEOptions.SkyRidingBinds[tostring(slotIndex)] = binding
        end
        if GSE.UpdateVehicleBar then GSE.UpdateVehicleBar() end
        self:SetText(binding)
        self:SetScript("OnKeyDown", nil)
        self:EnableKeyboard(false)
        if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(true) end
        -- Keep initializer data in sync so the panel shows the current
        -- binding when re-opened. Without this the row text reverts to the
        -- initial value supplied at register time (typically "Not Bound").
        local init = slotInits[slotIndex]
        if init and init.GetData then
            local data = init:GetData()
            if data then data.buttonText = binding end
        end
    end

    for i = 1, 12 do
        local slotIndex = i
        local layout = SettingsPanel:GetLayout(skyOptions)
        local init = CreateSettingsButtonInitializer(
            L["Skyriding Button"] .. " " .. i,
            (GSE.GSEOptions.SkyRidingBinds and GSE.GSEOptions.SkyRidingBinds[tostring(i)]) or L["Not Bound"],
            function(btnArg)
                if not btnArg then return end
                local btn = btnArg
                btn.gseSlot = slotIndex
                btn:SetText(L["Press a key..."])
                if btn.SetPropagateKeyboardInput then btn:SetPropagateKeyboardInput(false) end
                btn:EnableKeyboard(true)
                btn:SetScript("OnKeyDown", onKeyDown)
            end,
            "",
            false
        )
        slotInits[i] = init
        layout:AddInitializer(init)
    end


    -- Vehicle/Skyriding/PetBattle binding handler. When the player enters a
    -- vehicle, possess bar, override bar, Skyriding (bonusbar:5), or a pet
    -- battle, redirect each configured key to ACTIONBUTTON<n> as a priority
    -- override -- which beats GSE's base sequence binding and falls back to
    -- it automatically when ClearBindings() runs on dismount/exit.
    -- ACTIONBUTTON<n> already does the right thing for whatever bar is
    -- currently active, so no actionpage / intermediate-button indirection
    -- is needed.
    local VehicleBar = CreateFrame("Frame", nil, nil, "SecureHandlerAttributeTemplate")
    VehicleBar:Hide()


    local function resolveMainBarButton(i)
        if _G["BT4Button" .. i] then return "BT4Button" .. i end
        if _G["DominosActionButton" .. i] then return "DominosActionButton" .. i end
        if _G["ElvUI_Bar1Button" .. i] then return "ElvUI_Bar1Button" .. i end
        return "ActionButton" .. i
    end

    -- Compile the user's SkyRidingBinds map into VehicleKeybind inside the
    -- restricted environment. Called once at init and again whenever the
    -- user changes a bind in Options.
    function GSE.UpdateVehicleBar()
        local tableval = {}
        if GSE.isEmpty(GSE.GSEOptions.SkyRidingBinds) then
            GSE.GSEOptions.SkyRidingBinds = {}
        end
        local tablevals = false
        for k, v in pairs(GSE.GSEOptions.SkyRidingBinds) do
            table.insert(tableval, k .. "\001" .. v)
            tablevals = true
        end
        -- Resolve frame names for all 12 slots. Always populated, even
        -- when the user has no binds yet, so the secure environment has
        -- a consistent VehicleButtonName table to read from.
        local nameTable = {}
        for i = 1, 12 do
            table.insert(nameTable, tostring(i) .. "\001" .. resolveMainBarButton(i))
        end
        local executionString
        if tablevals then
            executionString =
                "VehicleKeybindTable = newtable([=======[" ..
                string.join("]=======],[=======[", unpack(tableval)) ..
                    "]=======])" ..
                        [[
                VehicleKeybind = newtable()
                for _,v in ipairs(VehicleKeybindTable) do
                    local x, y = strsplit("\001",v)
                    VehicleKeybind[tonumber(x)] = y
                end

                ]]
        else
            executionString = "VehicleKeybind = newtable()\n"
        end
        executionString = executionString ..
            "VehicleButtonNameTable = newtable([=======[" ..
            string.join("]=======],[=======[", unpack(nameTable)) ..
                "]=======])" ..
                    [[
            VehicleButtonName = newtable()
            for _,v in ipairs(VehicleButtonNameTable) do
                local x, y = strsplit("\001",v)
                VehicleButtonName[tonumber(x)] = y
            end
            ]]
        VehicleBar:Execute(executionString)
    end

    GSE.UpdateVehicleBar()

    if not IsLoggedIn() then
        local plf = CreateFrame("Frame")
        plf:RegisterEvent("PLAYER_LOGIN")
        plf:SetScript("OnEvent", function(self)
            self:UnregisterAllEvents()
            if GSE.UpdateVehicleBar then GSE.UpdateVehicleBar() end
        end)
    end

    VehicleBar:SetAttribute(
        -- Leading underscore matters. The secure infrastructure only fires
        -- the underscore-prefixed snippet; the plain name is a silent no-op
        -- (regression at a32c1c64 "Second Cut removing AceGUI Dependency",
        -- restored 2026-06-01). Do not drop the underscore again.
        "_onattributechanged",
        [[
  if name == "vehicletype" then
    if value == "vehicle" then        -- Vehicles / Possess / Override / Skyriding
      for i = 1, 12 do
        if VehicleKeybind[i] and VehicleButtonName[i] then
          self:SetBinding(true, VehicleKeybind[i], "CLICK "..VehicleButtonName[i]..":LeftButton")
        end
      end
    elseif value == "petbattle" then  -- Pet battle
      for i = 1, 6 do
        if VehicleKeybind[i] and VehicleButtonName[i] then
          self:SetBinding(true, VehicleKeybind[i], "CLICK "..VehicleButtonName[i]..":LeftButton")
        end
      end
    elseif value == "none" then       -- Back to normal, drop our overrides
      self:ClearBindings()
    end
  end
]]
    )

    RegisterAttributeDriver(
        VehicleBar,
        "vehicletype",
        "[vehicleui][possessbar][overridebar][bonusbar:5] vehicle; [petbattle] petbattle; none"
    )
end
end
table.insert(ns.deferred, setup)
