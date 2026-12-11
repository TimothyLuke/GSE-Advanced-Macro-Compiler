local _, GSE = ...

-- GSE helper functions that genuinely add behavior — NOT thin wrappers
-- around WoW APIs. WoW APIs are called directly at the call site.
-- Ace3 mixin (AceEvent / AceComm via Init.lua) provides
-- :RegisterEvent / :SendMessage / :RegisterComm etc.
--
-- This file contains:
--   * GSE.SafeSecureCmdOptionParse: pcall + UI-error suppression around
--     SecureCmdOptionParse, with a non-secure preview fallback path.
--   * GSE.GetSpellInfo / GSE.GetSpellCooldown: cross-version shape
--     normalizers that unify Vanilla's multi-return signature with
--     Retail's table return so call sites can use one shape on all
--     supported game versions.
--   * GSE.GetMaxAccountMacros / GSE.GetMaxCharacterMacros: cross-version
--     resolvers for the macro caps. WoW 12.1 moved these onto
--     Constants.MacroConsts; the old global upvalues are deprecated. Prefer
--     the namespaced values, fall back to the globals on older clients.

--- Maximum number of account-wide (global) macros the client allows.
--- Reads Constants.MacroConsts.MAX_ACCOUNT_MACROS (WoW 12.1+) and falls
--- back to the deprecated MAX_ACCOUNT_MACROS global on older clients.
function GSE.GetMaxAccountMacros()
    return (Constants and Constants.MacroConsts and Constants.MacroConsts.MAX_ACCOUNT_MACROS) or MAX_ACCOUNT_MACROS
end

--- Maximum number of per-character macros the client allows.
--- Reads Constants.MacroConsts.MAX_CHARACTER_MACROS (WoW 12.1+) and falls
--- back to the deprecated MAX_CHARACTER_MACROS global on older clients.
function GSE.GetMaxCharacterMacros()
    return (Constants and Constants.MacroConsts and Constants.MacroConsts.MAX_CHARACTER_MACROS) or MAX_CHARACTER_MACROS
end

local function getPreviewMacroOptionCandidate(options)
    for segment in tostring(options or ""):gmatch("([^;]+)") do
        local candidate = GSE.GetMacroClauseTarget(segment)
        if candidate ~= "" then return candidate end
    end
end

-- WoW reports a condition it does not know ("Unknown macro option: X") as a
-- chat system message sent while SecureCmdOptionParse runs (measured on
-- Forever: CHAT_MSG_SYSTEM inside the call). Kept here so the check that set
-- it off can say which sequence it was reading (GSE.NoteMacroOptionError).
local unknownOptionPrefix = type(ERR_UNKNOWN_MACRO_OPTION_S) == "string"
    and ERR_UNKNOWN_MACRO_OPTION_S:match("^(.-)%%s") or "Unknown macro option:"
local parsing, caughtOption = false, nil
if CreateFrame then
    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("CHAT_MSG_SYSTEM")
    watcher:SetScript("OnEvent", function(_, _, text)
        if not parsing or type(text) ~= "string" then return end
        if _G.issecretvalue and _G.issecretvalue(text) then return end
        if text:find(unknownOptionPrefix, 1, true) then caughtOption = text end
    end)
end

--- Safely call SecureCmdOptionParse, optionally suppressing the UI error
--- message frame's "Unknown macro option:" output during the parse.
--- When suppressUIErrors is set we route through a non-secure preview
--- candidate extractor that doesn't talk to the real parser — preview
--- code shouldn't trigger UI errors regardless of macro contents.
function GSE.SafeSecureCmdOptionParse(options, suppressUIErrors)
    if not SecureCmdOptionParse or type(options) ~= "string" then return nil end
    if suppressUIErrors then
        return getPreviewMacroOptionCandidate(options)
    end
    if not suppressUIErrors then
        parsing, caughtOption = true, nil
        local ok, result, target = pcall(SecureCmdOptionParse, options)
        parsing = false
        if caughtOption and GSE.NoteMacroOptionError then GSE.NoteMacroOptionError(caughtOption, options) end
        caughtOption = nil
        if ok then return result, target end
        return nil
    end

    local errorFrame = UIErrorsFrame
    local originalAddMessage
    local hadUIErrorMessageEvent
    if errorFrame and errorFrame.AddMessage then
        local unknownMacroOptionPrefix =
            type(ERR_UNKNOWN_MACRO_OPTION_S) == "string" and
            (ERR_UNKNOWN_MACRO_OPTION_S:match("^(.-)%%s") or ERR_UNKNOWN_MACRO_OPTION_S) or
            "Unknown macro option:"
        originalAddMessage = errorFrame.AddMessage
        local function filteredAddMessage(self, text, ...)
            if
                type(text) == "string" and unknownMacroOptionPrefix and unknownMacroOptionPrefix ~= "" and
                    text:find(unknownMacroOptionPrefix, 1, true)
             then
                return
            end
            return originalAddMessage(self, text, ...)
        end
        local replaced = pcall(function() errorFrame.AddMessage = filteredAddMessage end)
        if not replaced then originalAddMessage = nil end
    end
    if errorFrame and errorFrame.IsEventRegistered and errorFrame.UnregisterEvent then
        local ok, registered = pcall(errorFrame.IsEventRegistered, errorFrame, "UI_ERROR_MESSAGE")
        hadUIErrorMessageEvent = ok and registered
        if hadUIErrorMessageEvent then
            pcall(errorFrame.UnregisterEvent, errorFrame, "UI_ERROR_MESSAGE")
        end
    end

    local ok, result, target = pcall(SecureCmdOptionParse, options)

    if hadUIErrorMessageEvent and errorFrame and errorFrame.RegisterEvent then
        pcall(errorFrame.RegisterEvent, errorFrame, "UI_ERROR_MESSAGE")
    end
    if originalAddMessage and errorFrame then
        pcall(function() errorFrame.AddMessage = originalAddMessage end)
    end

    if ok then return result, target end
    return nil
end

--- Cross-version normalizer for spell info. Vanilla / TBC / Cata return
--- (name, rank, iconID, castTime, minRange, maxRange, spellID, originalIconID)
--- as multi-return from the global GetSpellInfo. Retail's C_Spell.GetSpellInfo
--- returns a table. This always returns the table shape so call sites stay
--- uniform across game versions.
local function lookupSpellInfo(spell)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, spellInfo = pcall(C_Spell.GetSpellInfo, spell)
        if ok and spellInfo then
            return spellInfo
        end
    end
    if GetSpellInfo then
        local name, rank, iconID, castTime, minRange, maxRange, spellID, originalIconID = GetSpellInfo(spell)
        if name then
            return {
                name = name,
                rank = rank,
                iconID = iconID,
                castTime = castTime,
                minRange = minRange,
                maxRange = maxRange,
                spellID = spellID,
                originalIconID = originalIconID or iconID
            }
        end
    end
    return nil
end

function GSE.GetSpellInfo(spell)
    local info = lookupSpellInfo(spell)
    if info or type(spell) ~= "string" then
        return info
    end
    -- A ranked spell as compiled, "Frostbolt(Rank 1)" (see "Spell ranks" in
    -- translator.lua). Icon and tooltip lookups read compiled macro text, so
    -- they pass these straight in; answer for the spell itself.
    local name = GSE.SplitSpellRank and GSE.SplitSpellRank(spell)
    if name then
        return lookupSpellInfo(tonumber(name) or name)
    end
    return nil
end

--- Cross-version normalizer for spell cooldown. Same rationale as
--- GSE.GetSpellInfo — converts Vanilla's multi-return shape to Retail's
--- table shape so call sites can read .startTime/.duration uniformly.
function GSE.GetSpellCooldown(spell)
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, cooldownInfo = pcall(C_Spell.GetSpellCooldown, spell)
        if ok and cooldownInfo then
            return cooldownInfo
        end
    end
    if GetSpellCooldown then
        local startTime, duration, isEnabled, modRate = GetSpellCooldown(spell)
        return {startTime = startTime, duration = duration, isEnabled = isEnabled, modRate = modRate}
    end
    return nil
end

--- Returns true when EllesmereUI is loaded in any form. Same dual-signal
--- detection the action-bar override code uses (Events.lua + Utils.lua look
--- for EABButton1; the framework also exposes _G.EllesmereUI). Either signal
--- means the EUI suite is active and GSE should defer to its skin/look.
function GSE.IsEllesmereUILoaded()
    if type(_G.EllesmereUI) == "table" then return true end
    if _G.EABButton1 then return true end
    return false
end
