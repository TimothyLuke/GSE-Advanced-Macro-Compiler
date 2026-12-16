local _, GSE = ...
local Statics = GSE.Static

local L = GSE.L

if not GSE.GSE_C then
    GSE.GSE_C = {}
end
if not GSE.GSE_C.Updates then
    GSE.GSE_C.Updates = {}
end

function GSE.PerformOneOffEvents()
    if GSE.isEmpty(GSE.GSEOptions.Updates) then
        GSE.GSEOptions.Updates = {}
    end
    -- A dual-spec client's profiles are kept by spec group, 1 for Primary and
    -- 2 for Secondary (#2225); they were kept by the class, and on WoW Forever
    -- before 3.3.39 by its class-level specialisation, which that update left
    -- behind. Every class's are moved here, once for the account -- the
    -- profiles are shared by every character -- before anything below reads a
    -- setting a profile carries.
    if GSE.isEmpty(GSE.GSEOptions.Updates["profileSpecGroups"]) then
        GSE.MoveProfilesToSpecGroups()
        GSE.GSEOptions.Updates["profileSpecGroups"] = true
    end
    if GSE.isEmpty(GSE.GSEOptions.Updates["profileSpecIndex"]) and GSE.MoveProfilesToSpecIndex() then
        GSE.GSEOptions.Updates["profileSpecIndex"] = true
    end

    if GSE.isEmpty(GSE.GSEOptions.msClickRate) then
        GSE.GSEOptions.msClickRate = 250
    end

    if GSE.isEmpty(GSE.GSEOptions.Updates) then
        GSE.GSEOptions.Updates = {}
    end
    -- A sequence's button shows its first step's icon, at rest as when running:
    -- the picked base icons are gone, and what was saved for them with them.
    GSE.GSEOptions.SequenceBaseIcons = nil
    -- The Tracker is gone (a fuller one is a separate addon): so are its
    -- settings, layouts and positions.
    GSE.GSEOptions.SequenceIconFrame = nil
    -- GSE no longer sets WoW's key up/down CVar; a press runs one step either way.
    GSE.GSEOptions.CvarActionButtonState = nil
    if GSE.isEmpty(GSE.GSEOptions.Updates["3200"]) then
        GSE3Storage = nil
        GSE.GSEOptions.Updates["3200"] = true
    end

    if GSE.isEmpty(GSE.GSE_C.Updates["3201"]) then
        local char = UnitFullName("player")
        local realm = GetRealmName()
        if GSE.GSE_C and GSE.GSE_C["KeyBindings"] and GSE.GSE_C["KeyBindings"][char .. "-" .. realm] then
            local tab = GSE.GSE_C["KeyBindings"][char .. "-" .. realm]
            GSE.GSE_C["KeyBindings"][char .. "-" .. realm] = nil
            GSE.GSE_C["KeyBindings"] = tab
        end
        GSE.GSE_C.Updates["3201"] = true
    end
    if GSE.isEmpty(GSE.GSE_C.Updates["3202"]) then
        -- Drop the old "All" loadout from every spec. This was an elseif chain
        -- that cleared one spec at most, and for spec "2" cleared spec "3"'s
        -- -- an error on a character with no spec 3, before the flag below was
        -- set, so it failed again on every login.
        for _, specBinds in pairs(type(GSE.GSE_C.KeyBindings) == "table" and GSE.GSE_C.KeyBindings or {}) do
            if type(specBinds) == "table" and type(specBinds.LoadOuts) == "table" then
                specBinds.LoadOuts.All = nil
            end
        end
        GSE.GSE_C.Updates["3202"] = true
    end
    if GSE.isEmpty(GSE.GSE_C.Updates["3212"]) then
        if GSE.GSE_C["ActionBarBinds"] and GSE.GSE_C["ActionBarBinds"]["Loadouts"] then
            GSE.GSE_C["ActionBarBinds"]["LoadOuts"] = GSE.CloneSequence(GSE.GSE_C["ActionBarBinds"]["Loadouts"])
            GSE.GSE_C["ActionBarBinds"]["Loadouts"] = nil
        end
        GSE.GSE_C.Updates["3212"] = true
    end

    -- actionBarOverridePopup is account-wide and on unless the player turns it
    -- off (GSE.InstallProfileSettings); nothing turns it off for them.
    if GSE.isEmpty(GSE.GSE_C.Updates["3218"]) then
        if GSE.GSE_C["ActionBarBinds"] then
            for k, v in pairs(GSE.GSE_C["ActionBarBinds"]["Specialisations"]) do
                for i, j in pairs(v) do
                    GSE.GSE_C["ActionBarBinds"]["Specialisations"][k][i] = {["Sequence"] = j, ["Bind"] = i}
                end
            end
            for k, v in pairs(GSE.GSE_C["ActionBarBinds"]["LoadOuts"]) do
                for i, j in pairs(v) do
                    for m, l in pairs(j) do
                        GSE.GSE_C["ActionBarBinds"]["LoadOuts"][k][i][m] = {["Sequence"] = l, ["Bind"] = m}
                    end
                end
            end
        end
        GSE.GSE_C.Updates["3218"] = true
    end


    if GSE.isEmpty(GSE.GSEOptions.Updates["showMiniMap"]) then
        if GSE.isEmpty(GSE.GSEOptions.showMiniMap) then
            GSE.GSEOptions.showMiniMap = {
                hide = true
            }
        end
        GSE.GSEOptions.Updates["showMiniMap"] = true
    end

    if GSE.isEmpty(GSE.GSEOptions.Updates["MacroResetModifiers"]) then
        if GSE.isEmpty(GSE.GSEOptions.MacroResetModifiers) then
            GSE.GSEOptions.MacroResetModifiers = {
                ["LeftButton"] = false,
                ["RighttButton"] = false,
                ["MiddleButton"] = false,
                ["Button4"] = false,
                ["Button5"] = false,
                ["LeftAlt"] = false,
                ["RightAlt"] = false,
                ["Alt"] = false,
                ["LeftControl"] = false,
                ["RightControl"] = false,
                ["Control"] = false,
                ["LeftShift"] = false,
                ["RightShift"] = false,
                ["Shift"] = false,
                ["AnyMod"] = false,
            }
        end
        GSE.GSEOptions.Updates["MacroResetModifiers"] = true
    end

    if GSE.isEmpty(GSE.GSEOptions.Updates["3304"]) then
        GSE.GSEOptions.shownew = true
        GSE.GSEOptions.Updates["3304"] = true
    end

    if GSE.isEmpty(GSE.GSEOptions.Updates["3310"]) then
        GSE.GSEOptions.shownew = true
        GSE.GSEOptions.Updates["3310"] = true
    end

    -- What's New is the GSE Action Bar now: show it once more.
    if GSE.isEmpty(GSE.GSEOptions.Updates["3336"]) then
        GSE.GSEOptions.shownew = true
        GSE.GSEOptions.Updates["3336"] = true
    end

    -- Back-fill the modifier-pause toggles for users who upgraded into a
    -- GSE.GSEOptions table that pre-dates these keys. SetDefaultOptions() only
    -- fires on fresh installs (gated on DebugModules), so without this
    -- the three flags stay nil for existing users. Storage.lua's stamp
    -- already coerces nil → false at the secure-attribute level, but
    -- normalising to a literal boolean here means the Options UI getters
    -- and any future read sees a real value too.
    if GSE.isEmpty(GSE.GSEOptions.Updates["modifierPause"]) then
        if GSE.GSEOptions.ShiftPause == nil then GSE.GSEOptions.ShiftPause = false end
        if GSE.GSEOptions.AltPause   == nil then GSE.GSEOptions.AltPause   = false end
        if GSE.GSEOptions.CtrlPause  == nil then GSE.GSEOptions.CtrlPause  = false end
        GSE.GSEOptions.Updates["modifierPause"] = true
    end

end

GSE.DebugProfile("OneOffEvents")
