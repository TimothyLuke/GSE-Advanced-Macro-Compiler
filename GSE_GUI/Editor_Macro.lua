local _, ns = ...
ns.deferred = ns.deferred or {}

local function setup()
local GSE = ns.GSE
local Statics = GSE.Static
local UI = GSE.UI
local L = GSE.L

if GSE.isEmpty(GSE.GUI) then GSE.GUI = {} end

local DecodeMacroEditorText = GSE.DecodeMacroEditorText
local StoreMacroEditorText = GSE.StoreMacroEditorText

local function SetEditBoxLabelGap(widget, gap)
    if not (widget and widget.label and widget.editBox and widget.frame) then return end
    local labelHeight = widget.label:GetStringHeight()
    if not labelHeight or labelHeight <= 0 then labelHeight = 12 end
    local g = gap or (UI.NativeStyle and UI.NativeStyle.labelBoxGap) or 2
    widget.editBox:ClearAllPoints()
    widget.editBox:SetPoint("TOPLEFT", widget.frame, "TOPLEFT", 4, -(labelHeight + g))
    widget.editBox:SetPoint("RIGHT", widget.frame, "RIGHT", -4, 0)
end

local function SetMultiLineLabelGap(widget, gap)
    if not (widget and widget.label and widget.scrollBG and widget.frame) then return end
    local labelHeight = widget.labelHeight or widget.label:GetStringHeight()
    if not labelHeight or labelHeight <= 0 then labelHeight = 12 end
    local scrollBarReserve = widget.scrollBarReserve or 24
    local g = gap or (UI.NativeStyle and UI.NativeStyle.labelBoxGap) or 2
    widget.scrollBG:ClearAllPoints()
    widget.scrollBG:SetPoint("TOPLEFT", widget.frame, "TOPLEFT", 0, -(labelHeight + g))
    widget.scrollBG:SetPoint("BOTTOMRIGHT", widget.frame, "BOTTOMRIGHT", -scrollBarReserve, 0)
end

local function SetMultiLineContentPadding(widget, padding)
    if not (widget and widget.scrollBG and widget.scrollFrame) then return end
    padding = padding or 2
    widget.leftOffset = padding
    widget.rightOffset = padding
    widget.verticalOffset = padding
    widget.scrollFrame:ClearAllPoints()
    widget.scrollFrame:SetPoint("TOPLEFT", widget.scrollBG, "TOPLEFT", padding, -padding)
    widget.scrollFrame:SetPoint("BOTTOMRIGHT", widget.scrollBG, "BOTTOMRIGHT", -padding, padding)
end

local function SetMacroTextCounter(widget, text)
    if text == nil and widget and widget.GetText then
        text = widget:GetText()
    end
    if GSE.GUI and GSE.GUI.SetMacroCountText then
        -- Show the COMPILED body length so the indicator matches the over-limit
        -- trigger (UpdateMacroLimitState) and what WoW enforces on the slot.
        -- Fall back to the raw typed length only if the compiled-length helper
        -- isn't loaded (e.g. a partial install).
        local lenMacro = (GSE.GUI.GetCompiledMacroBodyLength and GSE.GUI.GetCompiledMacroBodyLength(text or ""))
            or GSE.GetMacroEditorTextLength(text or "")
        GSE.GUI.SetMacroCountText(widget, lenMacro)
    end
    if GSE.GUI and GSE.GUI.UpdateMacroLimitState then
        GSE.GUI.UpdateMacroLimitState(widget, text)
    end
end

local function ConfigureMacroFieldLabel(widget)
    if widget and widget.label and widget.label.SetFontObject then widget.label:SetFontObject(GameFontNormalSmall) end
end

-- The Save button under the Notes - Help page's box, with its gap (as the
-- variable editor's).
local NOTES_SAVE_ROW_HEIGHT = 34

-- ---------------------------------------------------------------------------
-- The macro being edited: a draft, as a variable or sequence is
-- ---------------------------------------------------------------------------
-- The store table a WoW macro slot's macro lives in: the account level, or
-- this character's bucket. `create` makes the bucket when it is missing.
local function macroSource(slot, create)
    local stored = GSE.Store("macro")
    if slot > GSE.GetMaxAccountMacros() then
        local charKey = GSE.CharacterMacroBucketKey()
        if create and GSE.isEmpty(stored[charKey]) then stored[charKey] = {} end
        return stored[charKey] or {}
    end
    return stored
end

-- The stored macro a WoW macro slot holds, or nil.
local function storedMacro(name, slot)
    return macroSource(slot)[name]
end

-- The macro being edited, kept on the editframe as a draft -- as a variable
-- is (Editor_Variable.lua) -- so its Configuration, version and Notes - Help
-- pages share edits, and nothing reaches the store or WoW until Save. `node`
-- is the WoW macro as the tree found it: { value = slot, name, icon, text }.
--
-- draft.element is a copy of what GSE keeps for it, in the current shape
-- (GSE.UpgradeMacro); one GSE does not keep yet is made from its WoW text and
-- stored on its first Save. A sealed (protected) macro has no source: its
-- draft holds only its WoW text (draft.sealed, draft.text).
--
-- Kept from page to page only while it holds unsaved changes (draft.dirty).
-- Unlike a variable, a macro can also be changed outside GSE -- in WoW's own
-- macro window -- and a clean draft kept from earlier would hide that, then
-- write the old text back on the next Save.
local function macroDraft(editframe, node)
    local draft = editframe.macroDraft
    if draft and draft.dirty and draft.name == node.name and draft.slot == node.value then
        -- The page's node, which a rename on Save renames too.
        draft.node = node
        return draft
    end
    draft = {name = node.name, slot = node.value, icon = node.icon, uncompiled = {}, node = node}
    local stored = storedMacro(node.name, node.value)
    if type(stored) == "table" and type(stored.GSEProtected) == "string" then
        draft.sealed = true
        draft.text = node.text
    else
        local element
        if GSE.IsStoredMacroNode(stored) then
            element = GSE.CloneSequence(stored)
        else
            element = GSE.NewMacroNode(node.name, node.icon, node.text, node.value)
        end
        draft.element = GSE.UpgradeMacro(element, node.name)
    end
    editframe.macroDraft = draft
    return draft
end

-- A change made on any of the macro's pages: it waits for Save.
local function markPending(editframe, draft)
    draft.dirty = true
    editframe:SetStatusText(L["Save pending for "] .. (draft.pendingName or draft.name))
end

-- A managed version's text as typed, compiled to what WoW is given. The page
-- keeps what was typed in draft.uncompiled until this runs (on focus loss,
-- Enter, live as typed when real-time parsing is on, and at Save).
local function compileManagedVersion(draft, version, displayText)
    version.text = DecodeMacroEditorText(GSE.CompileMacroText(displayText, Statics.TranslatorMode.String))
    draft.uncompiled[version] = nil
end

-- Save the draft: write it to the store and queue the WoW macro's update.
-- A name typed on the Configuration page is applied here, as a variable's
-- is. Returns true when queued.
local function saveMacro(editframe, draft)
    local saveName = draft.pendingName or draft.name
    if GSE.isEmpty(saveName) then return false end
    local slot = GetMacroIndexByName(draft.name)
    if not slot or slot == 0 then
        editframe:SetStatusText(string.format(L["There is no macro named %s."], draft.name))
        return false
    end
    if draft.element then
        for version, text in pairs(draft.uncompiled) do compileManagedVersion(draft, version, text) end
    end
    -- What WoW is given has to fit a macro: every version, as a sequence's
    -- Save checks every block, since any of them may be the one that runs.
    local texts = draft.sealed and {draft.text} or {}
    if draft.element then
        for _, v in ipairs(draft.element.Versions) do texts[#texts + 1] = v.text or "" end
    end
    for _, text in ipairs(texts) do
        if GSE.GetMacroEditorTextLength(text or "") > 255 then
            GSE.Print(L["This macro is over 255 characters. Shorten it before saving."], "ERROR")
            return false
        end
    end

    local source = macroSource(draft.slot, true)
    if saveName ~= draft.name then
        -- The stored macro is keyed by its WoW name: it moves with the rename,
        -- and cannot move onto another one. WoW renames no macro in combat.
        if source[saveName] ~= nil or GetMacroIndexByName(saveName) > 0 then
            editframe:SetStatusText(string.format(L["A macro named %s already exists."], saveName))
            return false
        end
        if InCombatLockdown() then
            GSE.Print(L["A macro cannot be renamed in combat."], L["Macros"])
            return false
        end
        EditMacro(slot, saveName)
        source[draft.name] = nil
        -- Clear the platform-id sidecar entry under the old name so the next
        -- Companion sync mints a fresh server identity. See Editor_Variable /
        -- Editor sequence rename for the v4<->v5 bouncing pattern this prevents.
        if GSE.Store("macroPid") then GSE.Store("macroPid")[draft.name] = nil end
        -- The page and the draft follow the macro to its new name (and its
        -- slot, should WoW have moved it), so the next draw finds this draft.
        draft.name = saveName
        draft.slot = GetMacroIndexByName(saveName) or draft.slot
        if draft.node then draft.node.name, draft.node.value = saveName, draft.slot end
        editframe:SetOpenElement("macro", saveName)
    end
    draft.pendingName = nil
    -- "Save pending for" names what is coming back: the editor reads it as
    -- this window's save and says "Saved" when the update arrives.
    markPending(editframe, draft)
    draft.dirty = nil

    if draft.sealed then
        -- Only the WoW macro itself can be changed.
        GSE.EnqueueOOC({["action"] = "updatemacro",
            ["node"] = {name = saveName, icon = draft.icon, text = draft.text}})
        return true
    end
    local element = draft.element
    element.name, element.MetaData.Name = saveName, saveName
    element.icon = element.icon or draft.icon
    element.value = draft.slot
    local stored = GSE.CloneSequence(element)
    source[saveName] = stored
    GSE.EnqueueOOC({["action"] = "updatemacro", ["node"] = stored})
    return true
end

-- Delete the macro, from GSE and from WoW, once confirmed. `container` is the
-- page on the right, cleared if it showed the macro that went. Shared with
-- the tree's right-click Delete.
local function confirmDeleteMacro(editframe, mname, container)
    GSE.UI.ShowConfirmDialog({
        owner       = editframe,
        title       = L["Delete Macro"],
        message     = L["Are you sure you want to Delete"]
            .. "\n\n|cFFFFFFFF" .. tostring(mname) .. "|r\n\n"
            .. L["This will Delete the Macro from GSE and from WoW."]
            .. "\n\n|cFFFF3030" .. L["This Action Cannot be Undone!"] .. "|r",
        width       = 360,
        height      = 220,
        confirmText = L["Delete"],
        cancelText  = L["Cancel"],
        onConfirm   = function()
            -- WoW will not delete a macro in combat; leave GSE's copy too, so
            -- the two do not drift apart.
            if InCombatLockdown() then
                GSE.Print(L["A macro cannot be deleted in combat."], L["Macros"])
                return
            end
            -- By name: the slot may have moved while the dialog was up.
            local current = GetMacroIndexByName(mname)
            if current and current > 0 then DeleteMacro(current) end
            GSE.DeleteMacro(mname)
            if editframe.macroDraft and editframe.macroDraft.name == mname then
                editframe.macroDraft = nil
            end
            -- Slots after it have shifted, and the page on the right may be
            -- the macro that just went.
            if editframe.loaded and container then
                container:ReleaseChildren()
                editframe.loaded = nil
            end
            if editframe.ManageTree then editframe.ManageTree() end
        end,
    })
end

-- Save, centred on its own row, as on a variable's pages; `extra`, when
-- given, is another button beside it.
local function addSaveRow(editframe, container, draft, extra)
    local buttonRow = UI:Create("SimpleGroup")
    buttonRow:SetLayout("Flow")
    buttonRow:SetFullWidth(true)
    if buttonRow.SetFlowHAlign then buttonRow:SetFlowHAlign("CENTER") end
    if buttonRow.SetFlowPadding then buttonRow:SetFlowPadding(0, 0, 0, 0) end
    if buttonRow.SetFlowGap then buttonRow:SetFlowGap(10) end
    local savebutton = UI:Create("Button")
    savebutton:SetText(L["Save"])
    savebutton:SetWidth(150)
    savebutton:SetCallback("OnClick", function()
        if saveMacro(editframe, draft) and editframe.ManageTree then editframe.ManageTree() end
    end)
    savebutton:SetCallback("OnEnter", function()
        GSE.CreateToolTip(L["Save"], L["Save the changes made to this macro."], editframe)
    end)
    savebutton:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)
    buttonRow:AddChild(savebutton)
    if extra then buttonRow:AddChild(extra) end
    container:AddChild(buttonRow)
end

-- A macro's versions, for its tree nodes: the draft's while it is being
-- edited (so an unsaved New Version shows), else the stored ones. One GSE
-- does not keep yet has the one version its draft will make it; a sealed one
-- has none.
local function macroVersions(editframe, name, slot)
    local draft = editframe.macroDraft
    if draft and draft.dirty and draft.name == name and draft.slot == slot then
        return draft.element and draft.element.Versions or nil
    end
    local element = storedMacro(name, slot)
    if type(element) == "table" and type(element.GSEProtected) == "string" then return nil end
    if type(element) == "table" and type(element.Versions) == "table" then return element.Versions end
    return {{}}
end

-- ---------------------------------------------------------------------------
-- buildMacroMenu()  →  "Macros" tree node
-- ---------------------------------------------------------------------------
local function buildMacroMenu(editframe)
    local maxAccountMacros = GSE.GetMaxAccountMacros()
    local maxmacros = maxAccountMacros + GSE.GetMaxCharacterMacros() + 2
    local tree = {
        value = "Macro",
        text = L["Macros"],
        icon = Statics.Icons.Macros,
        children = {
            {
                value = "A",
                text = L["Account Macros"],
                icon = Statics.Icons.Account,
                children = {}
            },
            {
                value = "P",
                text = L["Character Macros"],
                icon = Statics.Icons.Personal,
                children = {}
            }
        }
    }

    for macid = 1, maxmacros do
        local mname, micon = GetMacroInfo(macid)
        if mname then
            local node = {
                text = mname,
                value = macid,
                icon = micon,
                children = GSE.GUI.ElementTreeNodes(editframe, macroVersions(editframe, mname, macid))
            }
            if macid <= maxAccountMacros then
                table.insert(tree.children[1].children, node)
            else
                table.insert(tree.children[2].children, node)
            end
        end
    end

    -- Alphabetical within each group. The loop above walks WoW's macro slots,
    -- which is creation order, and a node's value is its slot id -- so sorting
    -- what is displayed leaves what each node points at alone.
    local function byName(a, b)
        return GSE.AlphabeticalTableSortAlgorithm(a.text or "", b.text or "")
    end
    table.sort(tree.children[1].children, byName)
    table.sort(tree.children[2].children, byName)
    return tree
end

-- ---------------------------------------------------------------------------
-- showMacro(editframe, node, container, index)
--
-- `node` is the WoW macro as the tree found it: { value = slot, name, icon,
-- text }. The page edits the macro's draft (macroDraft) on its Configuration
-- page (`index` nil) or that version's page; Save writes the draft to the
-- store and puts in the macro book whatever the version that runs now
-- compiles to (GSE.MacroText). A macro runs by its WoW name, so editing a
-- version that does not run now changes nothing in game.
--
-- A sealed (protected) macro has no source to show: it gets its WoW text only.
-- ---------------------------------------------------------------------------
local function showMacro(editframe, node, container, index)
    -- Section header — uses the GSE macro asset icon, not the individual macro's WoW icon
    if GSE.GUI.AddSectionHeader then
        GSE.GUI.AddSectionHeader(container, L["Macros"] or "Macros", GSE.Static.Icons.Macros)
    end

    local draft = macroDraft(editframe, node)
    local element = draft.element
    local sealed = draft.sealed

    -- `index` nil: the Configuration page. A number: that version's page.
    local onConfig = index == nil
    local selected = tonumber(index) or 1
    if element and not element.Versions[selected] then selected = 1 end
    local version = element and element.Versions[selected]
    local managed = element and element.Managed or false
    editframe.activeMacroName = node.name
    editframe:SetOpenElement("macro", node.name)

    local function pending() markPending(editframe, draft) end
    local function redraw()
        if container.ReleaseChildren then container:ReleaseChildren() end
        showMacro(editframe, node, container, index and selected)
        editframe.loaded = true
        if container.DoLayout then container:DoLayout() end
        if editframe.scroller and editframe.scroller.DoLayout then editframe.scroller:DoLayout() end
        if editframe.treeContainer and editframe.treeContainer.DoLayout then editframe.treeContainer:DoLayout() end
        if editframe.DoLayout then editframe:DoLayout() end
    end

    -- The macro's text: the version being edited, or a sealed macro's WoW text.
    local function drawMacroText()
        if managed then
            local managedMacro = UI:Create("MultiLineEditBox")
            managedMacro:SetLabel(L["Macro"])
            ConfigureMacroFieldLabel(managedMacro)
            SetMultiLineLabelGap(managedMacro, 2)
            SetMultiLineContentPadding(managedMacro, 2)
            -- Text typed since the last compile is shown as typed.
            local managedtext = draft.uncompiled[version]
            if not managedtext then
                local authored = version.managedMacro or version.text or ""
                -- A version's ranked casts compile as written (see "Spell ranks" in translator.lua).
                managedtext = DecodeMacroEditorText(GSE.WithSpellRanks(version.Ranks, GSE.CompileMacroText,
                    authored, Statics.TranslatorMode.Current))
            end
            managedMacro:SetText(managedtext)
            managedMacro:SetNumLines(7)
            managedMacro:SetFullWidth(true)
            SetMacroTextCounter(managedMacro, managedtext)

            managedMacro:SetCallback(
                "OnTextChanged",
                function(self, _, text, userInput)
                    SetMacroTextCounter(managedMacro, text)
                    -- WoW fires again, untyped, with the text the page put in
                    -- once the box is shown (see editIsStale in Editor.lua):
                    -- that is no edit. A Tab-builder insert is new text, so it is.
                    if userInput == false and text == managedtext then return end
                    managedtext = nil
                    pending()
                    -- The authored macro (spell IDs) is kept as typed; what it
                    -- compiles to waits for focus loss, Enter or Save unless
                    -- real-time parsing is on, keeping typing responsive.
                    version.managedMacro = StoreMacroEditorText(text, Statics.TranslatorMode.ID)
                    -- Stored as IDs; the version remembers which casts had a rank
                    -- written (see "Spell ranks" in translator.lua).
                    version.Ranks = GSE.GetRankedSpellIDs(text, version.Ranks, version.managedMacro)
                    draft.uncompiled[version] = text
                    if GSE.ShouldTranslateLive() then compileManagedVersion(draft, version, text) end
                end
            )

            managedMacro:SetCallback(
                "OnEditFocusLost",
                function()
                    -- Opening the Tab line builder takes focus off the box, so this
                    -- fires at the START of a build. Compiling then would compile
                    -- half-built text on every pick; retry once the session's
                    -- deadline passes instead. The session zeroes the deadline on
                    -- a terminal pick, so the usual path is one short hop, and
                    -- re-reading GetText() then picks up everything the builder
                    -- wrote. (Save compiles whatever is still waiting.)
                    local eb = managedMacro.editBox or managedMacro.editbox
                    local until_ = (eb and eb.gseTabSessionUntil) or 0
                    if until_ > GetTime() then
                        C_Timer.After((until_ - GetTime()) + 0.1, function()
                            if (eb.gseTabSessionUntil or 0) > GetTime() then return end
                            if draft.uncompiled[version] then
                                compileManagedVersion(draft, version, draft.uncompiled[version])
                            end
                        end)
                        return
                    end
                    if draft.uncompiled[version] then
                        compileManagedVersion(draft, version, draft.uncompiled[version])
                    end
                end
            )

            managedMacro:SetCallback(
                "OnEnterPressed",
                function(self, _, text)
                    compileManagedVersion(draft, version, text)
                end
            )

            -- Tab line builder. Pass the WIDGET, not its editbox -- the builder
            -- resolves widget.editBox. Variables are offered here and not on the
            -- unmanaged page below: a managed macro's text is compiled through
            -- GSE.CompileMacroText, which evaluates a leading "=".
            if GSE.OnEditorMacroTab then
                GSE.OnEditorMacroTab(managedMacro, editframe.frame, {variables = true})
            end

            -- Push the Macro box down 3px (negative y = down) for a little breathing
            -- room below Help Information.
            if managedMacro.SetFlowOffset then managedMacro:SetFlowOffset(0, -3) end
            container:AddChild(managedMacro)
        else
            local macro = UI:Create("MultiLineEditBox")
            macro:SetLabel(L["Macro"])
            ConfigureMacroFieldLabel(macro)
            SetMultiLineLabelGap(macro, 2)
            SetMultiLineContentPadding(macro, 2)
            local shownText = DecodeMacroEditorText(sealed and draft.text or (version and version.text) or "")
            macro:SetText(shownText)
            macro:SetNumLines(7)
            macro:SetFullWidth(true)
            SetMacroTextCounter(macro)
            macro:SetCallback("OnTextChanged", function(self, _, text, userInput)
                SetMacroTextCounter(macro, text)
                -- The engine's untyped re-fire of the text put in is no edit
                -- (as on the managed page above).
                if userInput == false and text == shownText then return end
                shownText = nil
                pending()
                local stored = StoreMacroEditorText(text, Statics.TranslatorMode.String)
                if sealed then
                    -- Sealed: only the WoW macro itself can be changed.
                    draft.text = stored
                elseif version then
                    version.text = stored
                end
            end)
            -- Same builder as the managed page, minus GSE variables: this text goes
            -- to the in-game macro as written, so a "=GSE.V[...]()" line would never
            -- be evaluated.
            if GSE.OnEditorMacroTab then
                GSE.OnEditorMacroTab(macro, editframe.frame)
            end
            -- Push the Macro box down 3px (negative y = down) to match the managed page.
            if macro.SetFlowOffset then macro:SetFlowOffset(0, -3) end
            container:AddChild(macro)
        end
    end

    if not onConfig then
        -- A version's page, as on a sequence or variable: its label and Delete
        -- Version, then its text, then Save. Versions are chosen and added in
        -- the tree.
        if element and GSE.GUI.DrawElementVersionHeader then
            GSE.GUI.DrawElementVersionHeader(editframe, container, element, selected, pending, function(shown)
                if editframe.ManageTree then editframe.ManageTree() end
                GSE.GUI.SelectEditorTreePath(editframe, editframe.macroElementPath .. "\001" .. shown)
            end)
        end
        drawMacroText()
        addSaveRow(editframe, container, draft)
        return selected
    end

    -- The Configuration page: the macro, where it loads, which version runs
    -- where, Save / Delete Macro, and what uses it.
    local manageGSE = UI:Create("CheckBox")
    manageGSE:SetType("radio")
    manageGSE:SetLabel(L["Manage Macro with GSE"])
    manageGSE:SetTriState(false)
    manageGSE:SetValue(managed and true or false)

    local headerGroup = UI:Create("SimpleGroup")
    headerGroup:SetFullWidth(true)
    headerGroup:SetLayout("Flow")
    -- Top-align the icon with the Macro Name field (top of the stack to its right).
    if headerGroup.SetFlowVAlign then headerGroup:SetFlowVAlign("TOP") end
    if headerGroup.SetFlowGap    then headerGroup:SetFlowGap(12) end

    local nameeditbox = UI:Create("EditBox")
    nameeditbox:SetLabel(L["Macro Name"])
    ConfigureMacroFieldLabel(nameeditbox)
    SetEditBoxLabelGap(nameeditbox, 2)
    nameeditbox:SetWidth(250)
    -- Fit the field to label+box (default frame is controlHeight*2=48, leaving ~12px
    -- dead space below the box). Trimming it pulls the Author field up.
    if nameeditbox.SetHeight then nameeditbox:SetHeight(36) end
    nameeditbox:DisableButton(true)
    nameeditbox:SetText(draft.pendingName or draft.name)
    -- Applied on Save, as a variable's new name is.
    nameeditbox:SetCallback(
        "OnTextChanged",
        function(self, _, text)
            local typed = (not GSE.isEmpty(text) and text ~= draft.name) and text or nil
            -- Only a real change waits for Save, not WoW re-firing what was put in.
            if typed == draft.pendingName then return end
            draft.pendingName = typed
            pending()
        end
    )
    nameeditbox:SetCallback(
        "OnEnter",
        function()
            GSE.CreateToolTip(
                L["Macro Name"],
                L[
                    "The name of your macro.  This name has to be unique and can only be used for one object.\nYou can copy this entire macro by changing the name and choosing Save."
                ],
                editframe
            )
        end
    )
    nameeditbox:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)

    -- Author — shown on the first macro page even before "Manage Macro with GSE" is
    -- checked; every stored macro carries one in MetaData.
    local authoreditbox = UI:Create("EditBox")
    authoreditbox:SetLabel(L["Author"])
    ConfigureMacroFieldLabel(authoreditbox)
    SetEditBoxLabelGap(authoreditbox, 2)
    authoreditbox:SetWidth(250)
    authoreditbox:DisableButton(true)
    authoreditbox:SetCallback("OnEnter", function()
        GSE.CreateToolTip(L["Author"], L["The author of this Macro."], editframe)
    end)
    authoreditbox:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)
    if element then
        if GSE.isEmpty(element.MetaData.Author) then
            element.MetaData.Author = GSE.GetCharacterName()
        end
        authoreditbox:SetText(element.MetaData.Author)
        authoreditbox:SetCallback(
            "OnTextChanged",
            function(obj, event, key)
                if key == element.MetaData.Author then return end
                element.MetaData.Author = key
                pending()
            end
        )
    else
        authoreditbox:SetText("")
        authoreditbox:SetDisabled(true)
    end

    local iconpicker = UI:Create("Icon")
    iconpicker:SetImageSize(80, 80)
    iconpicker.frame:RegisterForDrag("LeftButton")
    iconpicker.frame:SetScript(
        "OnDragStart",
        function()
            -- The macro as WoW names it now, not a rename still waiting for Save.
            local macroIndex = GetMacroIndexByName(draft.name)
            if macroIndex and macroIndex ~= 0 then
                PickupMacro(draft.name)
            end
        end
    )
    iconpicker:SetImage(node.icon)
    iconpicker:SetCallback(
        "OnEnter",
        function()
            GSE.CreateToolTip(
                L["Macro Icon"],
                L["Drag this icon to your action bar to use this macro. You can change this icon in the /macro window."],
                editframe
            )
        end
    )
    iconpicker:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)
    -- Nudge the icon up 5px so its top lines up with the Macro Name field top.
    if iconpicker.SetFlowOffset then iconpicker:SetFlowOffset(0, 5) end
    -- Name + Author stacked to the right of the icon. Both boxes share the column's
    -- left edge, so they align with no manual indent.
    local fieldsColumn = UI:Create("SimpleGroup")
    fieldsColumn:SetLayout("List")
    fieldsColumn:SetWidth(260)
    if fieldsColumn.SetListGap     then fieldsColumn:SetListGap(8) end
    if fieldsColumn.SetListPadding then fieldsColumn:SetListPadding(0, 0, 0, 0) end
    fieldsColumn:AddChild(nameeditbox)
    fieldsColumn:AddChild(authoreditbox)
    -- Nudge both fields up 5; then a little extra per field (Name +2, Author +5).
    if fieldsColumn.SetFlowOffset then fieldsColumn:SetFlowOffset(0, 5) end
    if nameeditbox.SetFlowOffset   then nameeditbox:SetFlowOffset(0, 1) end
    if authoreditbox.SetFlowOffset then authoreditbox:SetFlowOffset(0, 4) end
    -- Nudge the "Manage Macro with GSE" checkbox right 2px (positive x = right).
    if manageGSE.SetFlowOffset     then manageGSE:SetFlowOffset(2, 0) end

    headerGroup:AddChild(iconpicker)
    headerGroup:AddChild(fieldsColumn)
    if element then container:AddChild(manageGSE) end
    container:AddChild(headerGroup)

    manageGSE:SetCallback(
        "OnValueChanged",
        function(self, _, value)
            if not element then return end
            element.Managed = value or nil
            element.icon, element.value = node.icon, node.value
            -- Every version gets an authored form (spell IDs) and the text it
            -- compiles to, so either kind of page can show any version.
            for _, v in ipairs(element.Versions) do
                draft.uncompiled[v] = nil
                -- Taking over a version still in spell names: the last point its
                -- written ranks can be read (see "Spell ranks" in translator.lua).
                if not v.managedMacro then v.Ranks = GSE.GetRankedSpellIDs(v.text or "") end
                v.managedMacro = GSE.TranslateString(v.managedMacro or v.text or "", Statics.TranslatorMode.ID)
                v.text = GSE.UnEscapeString(GSE.WithSpellRanks(v.Ranks, GSE.TranslateString,
                    v.managedMacro, Statics.TranslatorMode.Current))
            end
            pending()
            C_Timer.After(0.01, function() redraw() end)
        end
    )

    local scopeDropdown
    if element then
        -- Scope: which class or spec loads it. It still runs by its WoW name.
        if GSE.GUI.DrawElementScope then
            scopeDropdown = GSE.GUI.DrawElementScope(editframe, container, element,
                GSE.SuggestElementScope and GSE.SuggestElementScope("macro", draft.name),
                function() pending(); redraw() end)
        end
        if GSE.GUI.DrawElementCollections then
            GSE.GUI.DrawElementCollections(container, "macro", draft.name)
        end
    end

    -- A sealed macro has no versions: its text is shown here.
    if not element then drawMacroText() end

    -- Which version runs where: Default and the context overrides.
    if element and GSE.GUI.DrawElementVersionConfig then
        local configGap = UI:Create("Spacer")
        configGap:SetHeight(8)
        container:AddChild(configGap)
        GSE.GUI.DrawElementVersionConfig(editframe, container, element, pending, scopeDropdown)
    end

    -- Save and Delete Macro, as a variable's Save and Delete Variable.
    local deleteRowButton = UI:Create("Button")
    deleteRowButton:SetText(L["Delete Macro"])
    deleteRowButton:SetWidth(150)
    deleteRowButton:SetCallback("OnClick", function()
        confirmDeleteMacro(editframe, draft.name, container)
    end)
    deleteRowButton:SetCallback("OnEnter", function()
        GSE.CreateToolTip(L["Delete Macro"], L["This will Delete the Macro from GSE and from WoW."], editframe)
    end)
    deleteRowButton:SetCallback("OnLeave", function() GSE.ClearTooltip(editframe) end)
    addSaveRow(editframe, container, draft, deleteRowButton)

    -- "Used by Sequences" panel at the bottom of every macro page — lists the
    -- sequences that embed this macro. Same styled table as the variable page.
    if GSE.GUI.CreateDependencyWindow and GSE.GetMacroDependents then
        local heading = (L["Used by Sequences"] or "Used by Sequences") .. ":"
        local fmt     = GSE.GUI.FormatDependencyTimestamp or function() return "" end
        local rows = {}
        for _, entry in ipairs(GSE.GetMacroDependents(draft.name)) do
            local seq     = GSE.Library and GSE.Library[entry.classid] and GSE.Library[entry.classid][entry.id]
            local author  = seq and (seq.Author or (seq.MetaData and seq.MetaData.Author)) or ""
            local updated = seq and fmt(seq.LastUpdated or (seq.MetaData and seq.MetaData.LastUpdated)) or ""
            rows[#rows+1] = { name = entry.name, author = author, updated = updated }
        end
        -- Full width, flush with the Configuration rows above it.
        GSE.GUI.CreateDependencyWindow(container, heading, rows, { hideAuthor = false, hideType = true })
    end
end

-- The macro's Notes - Help page: its Help Link, and Help Information
-- (MetaData.Notes, read-only once GSE.Tools has rendered Help), with a Save as
-- on its other pages. A sealed macro has no notes to edit. height: the room
-- the page has.
local function showMacroNotes(editframe, node, container, height)
    if GSE.GUI.AddSectionHeader then
        GSE.GUI.AddSectionHeader(container, L["Macros"] or "Macros", GSE.Static.Icons.Macros)
    end
    local draft = macroDraft(editframe, node)
    editframe.activeMacroName = node.name
    editframe:SetOpenElement("macro", node.name)
    if not draft.element then
        local note = UI:Create("Label")
        note:SetText(L["Tick Manage Macro with GSE on its Configuration page to give this macro notes."])
        note:SetFullWidth(true)
        container:AddChild(note)
        return
    end
    local meta = draft.element.MetaData
    GSE.GUI.DrawNotesPage(editframe, container, {
        meta = meta,
        key = "Notes",
        readOnly = not GSE.isEmpty(meta.Help) and meta.Help or nil,
        linkTip = L["Website or forum URL where a player can get more information or ask questions about this macro."],
        onCommit = function() markPending(editframe, draft) end,
        height = height - NOTES_SAVE_ROW_HEIGHT,
    })
    addSaveRow(editframe, container, draft)
end

-- ---------------------------------------------------------------------------
-- Public installer
-- ---------------------------------------------------------------------------
function GSE.GUI.SetupMacro(editframe)
    editframe.showMacroNotes = function(node, container, height)
        showMacroNotes(editframe, node, container, height)
    end
    editframe.showMacro = function(node, container)
        showMacro(editframe, node, container)
    end
    -- elementPath: the macro's node in the tree, for selecting a version.
    editframe.showMacroVersion = function(node, container, index, elementPath)
        editframe.macroElementPath = elementPath
        return showMacro(editframe, node, container, index)
    end
    editframe.macroVersions = function(name, slot) return macroVersions(editframe, name, slot) end
    -- New Version: a copy of the Default version, at the end of the draft, as
    -- for a variable: part of the unsaved macro until Save. Returns its index,
    -- or nil for a sealed macro.
    editframe.newMacroVersion = function(name, slot, icon, text)
        local draft = macroDraft(editframe, {value = slot, name = name, icon = icon, text = text})
        local element = draft.element
        if not element then return nil end
        -- Copy what the Default version compiles to now, not before its last edit.
        for version, typed in pairs(draft.uncompiled) do compileManagedVersion(draft, version, typed) end
        local default = tonumber(element.MetaData.Default) or 1
        local copy = GSE.CloneSequence(element.Versions[default] or element.Versions[1] or {})
        copy.Label = nil
        table.insert(element.Versions, copy)
        markPending(editframe, draft)
        return #element.Versions
    end
    editframe.confirmDeleteMacro = function(name, container)
        confirmDeleteMacro(editframe, name, container)
    end
    editframe.buildMacroMenu = function() return buildMacroMenu(editframe) end
end
end
table.insert(ns.deferred, setup)
