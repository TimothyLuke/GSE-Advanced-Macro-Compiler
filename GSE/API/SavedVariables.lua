local _, GSE = ...

-- ---------------------------------------------------------------------------
-- Saved variables, on the GSE table
--
-- WoW 12.2 (Midnight) adds `## PrivateSavedVariables: 1`: an addon's saved
-- variables are loaded into, and saved from, its private addon table -- this
-- one, `...` -- instead of the global environment, so no other addon can read
-- or change them. GSE.toc sets it. Every other client (Classic, Mists,
-- Forever, and retail before 12.2) ignores it and keeps them global.
--
-- So all of GSE reads and writes them on the GSE table only: GSE.GSEOptions,
-- GSE.GSEStore, GSE.GSE_C and the rest. Where WoW put one in the global
-- environment instead, GSE takes it from there as it loads (this file is
-- first, and LoadSavedVariablesFirst has them loaded before it) and puts it
-- back at logout, so WoW saves what GSE has, even a table GSE replaced.
--
-- A name with no value either way, on a client that has the directive (12.2
-- retail and later), is taken to be private: the first login there.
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

local _, _, _, tocVersion = GetBuildInfo()
local PRIVATE_CLIENT = WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and (tonumber(tocVersion) or 0) >= 120200

-- name -> true for those WoW keeps in the global environment on this client.
local public = {}
for _, name in ipairs(NAMES) do
    if rawget(GSE, name) == nil and (_G[name] ~= nil or not PRIVATE_CLIENT) then
        public[name] = true
        GSE[name] = _G[name]
    end
end

--- Whether WoW keeps the saved variable `name` on the GSE table (12.2's
--- PrivateSavedVariables) rather than in the global environment.
function GSE.IsSavedVariablePrivate(name)
    return not public[name]
end

--- Put the saved variables WoW keeps in the global environment back there,
--- from the GSE table, so WoW saves what GSE has. Private ones stay off it.
function GSE.WriteBackSavedVariables()
    for _, name in ipairs(NAMES) do
        if public[name] then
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
