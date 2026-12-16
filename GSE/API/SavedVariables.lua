local _, GSE = ...

-- ---------------------------------------------------------------------------
-- Saved variables, on the GSE table
--
-- WoW 12.2 (Midnight) adds `## PrivateSavedVariables: 1`: an addon's saved
-- variables are loaded into, and saved from, its private addon table -- this
-- one, `...` -- instead of the global environment, so no other addon can read
-- or change them. GSE.toc sets it. Clients without it ignore it and keep them
-- global. Which clients have it is not tied to a version: Classic flavours
-- (1.60.x and the rest) will get it at some point, so GSE does not guess from
-- GetBuildInfo. It looks where WoW put each one.
--
-- So all of GSE reads and writes them on the GSE table only: GSE.GSEOptions,
-- GSE.GSEStore, GSE.GSE_C and the rest. Where WoW put one in the global
-- environment instead, GSE takes it from there as it loads (this file is
-- first, and LoadSavedVariablesFirst has them loaded before it) and puts it
-- back at logout, so WoW saves what GSE has, even a table GSE replaced.
--
-- A name with no value either way (nothing saved yet) gives no sign. GSE
-- keeps it on the GSE table and also puts it in the global environment at
-- logout, so WoW saves it whichever way this client works. From the next
-- load on it is found where WoW put it.
-- ---------------------------------------------------------------------------
local NAMES = {
    -- SavedVariables
    "GSEOptions", "GSEStore", "GSESequences", "GSESpellCache", "GSEVariables", "GSEMacros",
    "GSEPlatformIDs", "GSEVariablePlatformIDs", "GSEMacroPlatformIDs", "GSESupportReports",
    "GSEDeltas", "GSERepackQueue",
    -- SavedVariablesPerCharacter
    "GSE_C", "GSELegacyLibraryBackup",
}
GSE.SavedVariableNames = NAMES

-- name -> "global" where WoW put it in the global environment, "private"
-- where it put it on the GSE table, nil where nothing is saved yet.
local found = {}
for _, name in ipairs(NAMES) do
    if rawget(GSE, name) ~= nil then
        found[name] = "private"
    elseif _G[name] ~= nil then
        found[name] = "global"
        GSE[name] = _G[name]
    end
end

--- Whether WoW keeps the saved variable `name` on the GSE table (12.2's
--- PrivateSavedVariables): true or false where it had a value at load, nil
--- where nothing was saved yet and this client has not shown which.
function GSE.IsSavedVariablePrivate(name)
    if found[name] == "private" then
        return true
    elseif found[name] == "global" then
        return false
    end
end

--- Put the saved variables WoW keeps in the global environment back there,
--- from the GSE table, so WoW saves what GSE has. Those not known to be
--- private go there too; private ones stay off it.
function GSE.WriteBackSavedVariables()
    for _, name in ipairs(NAMES) do
        if found[name] ~= "private" then
            _G[name] = GSE[name]
        end
    end
end

-- At login too, so the global copy is current for the session, and at
-- logout (and /reload), just before WoW writes them out.
local saver = CreateFrame("Frame")
saver:RegisterEvent("PLAYER_LOGIN")
saver:RegisterEvent("PLAYER_LOGOUT")
saver:SetScript("OnEvent", GSE.WriteBackSavedVariables)
