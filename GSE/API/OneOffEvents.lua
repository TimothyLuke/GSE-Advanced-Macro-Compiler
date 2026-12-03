local _, GSE = ...
local Statics = GSE.Static

local L = GSE.L

if not GSE_C then
    GSE_C = {}
end
if not GSE_C.Updates then
    GSE_C.Updates = {}
end

function GSE.PerformOneOffEvents()
    if GSE.isEmpty(GSEOptions.Updates) then
        GSEOptions.Updates = {}
    end
    -- A dual-spec client's profiles are kept by spec group, 1 for Primary and
    -- 2 for Secondary (#2225); they were kept by the class, and on WoW Forever
    -- before 3.3.39 by its class-level specialisation, which that update left
    -- behind. Every class's are moved here, once for the account -- the
    -- profiles are shared by every character -- before anything below reads a
    -- setting a profile carries.
    if GSE.isEmpty(GSEOptions.Updates["profileSpecGroups"]) then
        GSE.MoveProfilesToSpecGroups()
        GSEOptions.Updates["profileSpecGroups"] = true
    end
    if GSE.isEmpty(GSEOptions.Updates["profileSpecIndex"]) and GSE.MoveProfilesToSpecIndex() then
        GSEOptions.Updates["profileSpecIndex"] = true
    end

    if GSE.isEmpty(GSEOptions.msClickRate) then
        GSEOptions.msClickRate = 250
    end

    if GSE.isEmpty(GSEOptions.Updates) then
        GSEOptions.Updates = {}
    end
    -- A sequence's button shows its first step's icon, at rest as when running:
    -- the picked base icons are gone, and what was saved for them with them.
    GSEOptions.SequenceBaseIcons = nil
    -- The Tracker is gone (a fuller one is a separate addon): so are its
    -- settings, layouts and positions.
    GSEOptions.SequenceIconFrame = nil
    -- GSE no longer sets WoW's key up/down CVar; a press runs one step either way.
    GSEOptions.CvarActionButtonState = nil
    if GSE.isEmpty(GSEOptions.Updates["3200"]) then
        GSE3Storage = nil
        GSEOptions.Updates["3200"] = true
    end

    if GSE.isEmpty(GSE_C.Updates["3201"]) then
        local char = UnitFullName("player")
        local realm = GetRealmName()
        if GSE_C and GSE_C["KeyBindings"] and GSE_C["KeyBindings"][char .. "-" .. realm] then
            local tab = GSE_C["KeyBindings"][char .. "-" .. realm]
            GSE_C["KeyBindings"][char .. "-" .. realm] = nil
            GSE_C["KeyBindings"] = tab
        end
        GSE_C.Updates["3201"] = true
    end
    if GSE.isEmpty(GSE_C.Updates["3202"]) then
        -- Drop the old "All" loadout from every spec. This was an elseif chain
        -- that cleared one spec at most, and for spec "2" cleared spec "3"'s
        -- -- an error on a character with no spec 3, before the flag below was
        -- set, so it failed again on every login.
        for _, specBinds in pairs(type(GSE_C.KeyBindings) == "table" and GSE_C.KeyBindings or {}) do
            if type(specBinds) == "table" and type(specBinds.LoadOuts) == "table" then
                specBinds.LoadOuts.All = nil
            end
        end
        GSE_C.Updates["3202"] = true
    end
    if GSE.isEmpty(GSE_C.Updates["3212"]) then
        if GSE_C["ActionBarBinds"] and GSE_C["ActionBarBinds"]["Loadouts"] then
            GSE_C["ActionBarBinds"]["LoadOuts"] = GSE.CloneSequence(GSE_C["ActionBarBinds"]["Loadouts"])
            GSE_C["ActionBarBinds"]["Loadouts"] = nil
        end
        GSE_C.Updates["3212"] = true
    end

    -- actionBarOverridePopup is account-wide and on unless the player turns it
    -- off (GSE.InstallProfileSettings); nothing turns it off for them.
    if GSE.isEmpty(GSE_C.Updates["3218"]) then
        if GSE_C["ActionBarBinds"] then
            for k, v in pairs(GSE_C["ActionBarBinds"]["Specialisations"]) do
                for i, j in pairs(v) do
                    GSE_C["ActionBarBinds"]["Specialisations"][k][i] = {["Sequence"] = j, ["Bind"] = i}
                end
            end
            for k, v in pairs(GSE_C["ActionBarBinds"]["LoadOuts"]) do
                for i, j in pairs(v) do
                    for m, l in pairs(j) do
                        GSE_C["ActionBarBinds"]["LoadOuts"][k][i][m] = {["Sequence"] = l, ["Bind"] = m}
                    end
                end
            end
        end
        GSE_C.Updates["3218"] = true
    end


    if GSE.isEmpty(GSEOptions.Updates["showMiniMap"]) then
        if GSE.isEmpty(GSEOptions.showMiniMap) then
            GSEOptions.showMiniMap = {
                hide = true
            }
        end
        GSEOptions.Updates["showMiniMap"] = true
    end

    if GSE.isEmpty(GSEOptions.Updates["MacroResetModifiers"]) then
        if GSE.isEmpty(GSEOptions.MacroResetModifiers) then
            GSEOptions.MacroResetModifiers = {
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
        GSEOptions.Updates["MacroResetModifiers"] = true
    end

    if GSE.isEmpty(GSEOptions.Updates["3304"]) then
        GSEOptions.shownew = true
        GSEOptions.Updates["3304"] = true
    end

    if GSE.isEmpty(GSEOptions.Updates["3310"]) then
        GSEOptions.shownew = true
        GSEOptions.Updates["3310"] = true
    end

    -- What's New is the GSE Action Bar now: show it once more.
    if GSE.isEmpty(GSEOptions.Updates["3336"]) then
        GSEOptions.shownew = true
        GSEOptions.Updates["3336"] = true
    end

    -- Back-fill the modifier-pause toggles for users who upgraded into a
    -- GSEOptions table that pre-dates these keys. SetDefaultOptions() only
    -- fires on fresh installs (gated on DebugModules), so without this
    -- the three flags stay nil for existing users. Storage.lua's stamp
    -- already coerces nil → false at the secure-attribute level, but
    -- normalising to a literal boolean here means the Options UI getters
    -- and any future read sees a real value too.
    if GSE.isEmpty(GSEOptions.Updates["modifierPause"]) then
        if GSEOptions.ShiftPause == nil then GSEOptions.ShiftPause = false end
        if GSEOptions.AltPause   == nil then GSEOptions.AltPause   = false end
        if GSEOptions.CtrlPause  == nil then GSEOptions.CtrlPause  = false end
        GSEOptions.Updates["modifierPause"] = true
    end

end

GSE.DebugProfile("OneOffEvents")
