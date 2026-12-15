local _, GSE = ...

LibStub("AceEvent-3.0"):Embed(GSE)
LibStub("AceComm-3.0"):Embed(GSE)

GSE.L = LibStub("AceLocale-3.0"):GetLocale("GSE")
GSE.Static = {}

GSE.WagoAnalytics = LibStub("WagoAnalytics"):Register("kGr0YY6y")

GSE.VersionString = C_AddOns.GetAddOnMetadata("GSE", "Version")

--@debug@
if GSE.VersionString:find("version") then
    GSE.VersionString = "3.3.00-development"
    GSE.Developer = true
end
--@end-debug@

GSE.MediaPath = "Interface\\Addons\\GSE\\Media"
GSE.Pause = {}
GSE.OutputQueue = {}
GSE.IncomingQueue = {}
GSE.DebugOutput = ""
GSE.SequenceDebugOutput = ""
GSE.GUI = {}
GSE.V = {}
GSE.BooleanVariables = {}
GSE.PlayerEntered = false
GSE.WagoAnalytics:Switch("Patron", false)
local L = GSE.L
local Statics = GSE.Static
local GNOME = "|cFFFFFFFFGS|r|cFF00FFFFE|r"

-- Initialisation Functions
--- Checks for nil or empty string.
function GSE.isEmpty(s)
    return s == nil or s == ""
end

--- Split a string into an array based on the delimiter specified.
function GSE.split(source, delimiters)
    local elements = {}
    local pattern = "([^" .. delimiters .. "]+)"
    local _ =
        string.gsub(
        source,
        pattern,
        function(value)
            elements[#elements + 1] = value
        end
    )
    return elements
end

local gameversion, _, _, _, _, buildType = GetBuildInfo()
local majorVersion = GSE.split(gameversion, ".")

-- GSE.GameMode gates API AVAILABILITY, not content. Every `GameMode > x` test
-- in GSE is asking "does this client have the APIs introduced at x" -- the
-- empowered-cast events, the Settings menu API, C_SpecializationInfo. Until now
-- the expansion major answered that, because content and API generation always
-- advanced together.
--
-- Forever breaks that: vanilla-era content (1.60.x) on Retail's API surface.
-- Taken at face value its major is 1, which is Classic Era, so every retail
-- path would switch off and every classic path would switch on -- the whole
-- ruleset inverted. It reports 12 instead, the generation whose APIs it
-- actually has, and all 40-odd existing tests are then correct unedited.
--
-- 12 is deliberately a fixed value and not "whatever retail is now". When The
-- Last Titan introduces APIs at 13, a `>= 13` test must be FALSE on Forever
-- until Forever ships them; reporting 12 gets that right for free. Picking an
-- ordinal ABOVE retail was the obvious-looking alternative and is wrong -- it
-- burns a number retail will itself reach (13 is already announced).
--
-- This deliberately does NOT carry identity. A sequence's flavour is its TOC
-- (MetaData.TOC, stamped from GetBuildInfo's tocversion, which is unaffected by
-- this), so Forever stays distinguishable from Midnight everywhere that
-- matters without GameMode having to encode two different facts in one integer.
-- Anything asking "am I on Forever?" reads GSE.IsForever below, not this.
--
-- Vanilla stopped at 1.12 and Classic Era is 1.15.x, so major 1 at a minor of
-- 60 or above is Forever and nothing else. Keyed on the version rather than the
-- product/install folder on purpose: Forever currently ships on the shared
-- classic test product (wow_classic_beta), which is not its own product and
-- will move.
local FOREVER_MAJOR, FOREVER_MIN_MINOR = 1, 60
local FOREVER_API_GENERATION = 12

local gameMode = tonumber(majorVersion[1])
local minorVersion = tonumber(majorVersion[2])
-- The one "am I on WoW Forever?" check. Everything with Forever specifics
-- reads this; nothing else works it out again.
GSE.IsForever = gameMode == FOREVER_MAJOR and minorVersion ~= nil and minorVersion >= FOREVER_MIN_MINOR
if GSE.IsForever then
    gameMode = FOREVER_API_GENERATION
end

GSE.GameMode = gameMode

--- Flavour key for a TOC, for asking "are these two TOCs the same flavour".
--
-- GSE.GameMode answers that for the RUNNING client and only for API gating.
-- This answers it for an arbitrary stamped TOC -- a sequence's MetaData.TOC
-- against the client's -- which is a different question with a different input,
-- so it gets its own helper rather than a second reading of GameMode.
--
-- It exists because comparing TOCs at math.floor(toc / 10000) stopped being
-- enough. That yields the major, and Forever shares Classic Era's major: a
-- Forever sequence (16001) and an Era sequence (11509) both reduced to 1, so
-- loading one on the other raised no "not designed for this version" warning
-- despite opposite rulesets. The minor separates them -- Era is 1.15.x, Forever
-- 1.60.x -- using the same constants as the GameMode mapping above, so the rule
-- lives in exactly one place in the Mod.
--
-- Both TOC shapes divide the same way: major = floor(toc / 10000) gives 11 for
-- 110005 and 1 for 11509, and minor = floor(toc / 100) % 100 gives 0 and 15.
--
-- Returns an OPAQUE key. Compare two of them with == ; do not order it, parse
-- it, or store it -- Forever's key is deliberately not a number, so it cannot
-- collide with a major that retail will itself reach one day.
-- Returns nil for a missing or unparseable TOC; callers treat nil as "unknown",
-- which differs from every real key and so warns.
function GSE.TOCFlavour(toc)
    toc = tonumber(toc)
    if not toc or toc <= 0 then
        return nil
    end
    local tocMajor = math.floor(toc / 10000)
    local tocMinor = math.floor(toc / 100) % 100
    if tocMajor == FOREVER_MAJOR and tocMinor >= FOREVER_MIN_MINOR then
        return "forever"
    end
    return "exp" .. tocMajor
end

-- GSE binds no keys to sequences itself. WoW's controller update -- Forever
-- first, then Retail at 12.1.7 -- stopped honouring keybinds made with
-- SetBindingClick that no Bindings.xml declares, and GSE works one way on
-- every client (#2235), Classic included. A sequence reaches a key only
-- through an action button: any bar's (Button Bindings), or the GSE Action
-- Bar's, whose buttons are declared bindings (GSE/Bindings.xml). Keys a character
-- had bound before move onto the GSE Action Bar (Events.lua,
-- enableActionBarForKeybinds; GSE/Actionbar/Migration.lua).

--- This function takes a version String and returns a version number.
function GSE.ParseVersion(version)
    -- If it contains alpha or beta replace with the current version.  This will prevent notifying about test builds.
    if string.match(version, "alpha") or string.match(version, "beta") then
        version = GSE.VersionString
    end
    local parts = GSE.split(version, "-")
    local numbers = GSE.split(parts[1], ".")
    local returnVal
    if GSE.isEmpty(numbers) and type(version) == "number" then
        returnVal = version
    else
        if #numbers > 1 then
            returnVal = (tonumber(numbers[1]) * 1000) + (tonumber(numbers[2]) * 100) + (tonumber(numbers[3]))
        else
            returnVal = tonumber(version)
        end
    end
    return tonumber(returnVal)
end

GSE.VersionNumber = GSE.ParseVersion(GSE.VersionString)

--- When the Addon loads, printing is paused until after every other mod has loaded.
--    This method prints the print queue.
function GSE.PerformPrint()
    for k, v in ipairs(GSE.OutputQueue) do
        print(GNOME .. ": " ..v)
        GSE.OutputQueue[k] = nil
    end
end

--- Prints <code>filepath</code>to the chat handler.  This accepts an optional
--    <code>title</code> to be prepended to that message.
function GSE.Print(message, title)
    -- Store this for later on.
    if not GSE.isEmpty(title) then
        message = GSE.GSEOptions.CommandColour .. title .. Statics.StringReset .. " " .. message
    end
    table.insert(GSE.OutputQueue, message)
    if GSE.PrintAvailable then
        GSE.PerformPrint()
    end
end

--- Send the message string to an output source.
--    If <code>GSE.GSEOptions.sendDebugOutputGSE.DebugOutput</code> then the output will
--    be appended to variable <code>GSE.DebugOutput</code>
--    If <code>GSE.GSEOptions.sendDebugOutputToChat</code> then the output will
--    be sent to variable <code>GSE.Print</code>
--    The Title is stripped for intermod debug output via GSE.DebugOutput
local function determinationOutputDestination(message, title)
    local wroteDebugOutput = false
    if GSE.UnsavedOptions.DebugSequenceExecution then
        GSE.DebugOutput = GSE.DebugOutput .. message .. "\n"
        wroteDebugOutput = true
    elseif GSE.GSEOptions.sendDebugOutputToDebugOutput then
        GSE.DebugOutput = GSE.DebugOutput .. message .. "\n"
        wroteDebugOutput = true
    end
    if GSE.GSEOptions.sendDebugOutputToChatWindow then
        GSE.Print(message, title)
    end
    if
        wroteDebugOutput and type(GSE.GUIUpdateOutput) == "function" and GSE.GUIDebugFrame and
            type(GSE.GUIDebugIsOpenOrMinimized) == "function" and GSE.GUIDebugIsOpenOrMinimized() and not GSE.GUIDebugPaused and
            not GSE.DebugOutputFlushing
     then
        GSE.DebugOutputFlushing = true
        pcall(GSE.GUIUpdateOutput)
        GSE.DebugOutputFlushing = nil
    end
end

--- Prints <code>message</code>to the chat handler.  This accepts an optional
--    <code>module</code> that is used to identify whether debugging for that module
--    is currently enabled.
function GSE.PrintDebugMessage(message, module)
    if GSE.isEmpty(module) then
        module = "GS-Core"
    end
    local DebugModules, Debug, CommandColour, AuthorColour = {}, true, "|cFF00FF00", "|cFF00D1FF"
    if GSE.isEmpty(GSE.GSEOptions) then
        DebugModules[module] = false
    else
        DebugModules[module] = GSE.GSEOptions.DebugModules[module]
        Debug = GSE.GSEOptions.debug
        if GSE.GSEOptions.AuthorColour then
            AuthorColour = GSE.GSEOptions.AuthorColour
            CommandColour = GSE.GSEOptions.CommandColour
        end
    end
    if module == Statics.SequenceDebug then
        determinationOutputDestination(message, GNOME .. ":|r " .. AuthorColour .. L["<SEQUENCEDEBUG> |r "])
    elseif Debug and module ~= Statics.SequenceDebug and DebugModules[module] == true then
        determinationOutputDestination(
            (GSE.isEmpty(module) and GNOME or GNOME .. ": " .. CommandColour .. module) ..
                "|r " .. AuthorColour .. L["<DEBUG> |r "] .. message
        )
    end
end

--@debug@
--- Monotonic wall-clock milliseconds, for timing UI phases. Source builds only:
-- everything that calls it is stripped from a packaged build too.
-- NOT debugprofilestop(): that counter is relative to the last
-- debugprofilestart(), which is a shared global any addon may call -- a
-- profiler reset from BigWigs or DBM mid-measurement silently shrinks the
-- result, which is how a 24-second editor open first measured as 576ms.
-- GetTimePreciseSec is monotonic and per-session; fall back on older clients.
function GSE.NowMs()
    if GetTimePreciseSec then return GetTimePreciseSec() * 1000 end
    return debugprofilestop()
end
--@end-debug@

function GSE.DebugProfile(event)
    local currentTimeStop = debugprofilestop()
    if GSE.ProfileStop then
        GSE.WagoAnalytics:SetCounter("Init_" .. event, currentTimeStop - GSE.ProfileStop)
    end
    GSE.ProfileStop = currentTimeStop
end

GSE.CurrentGCD = 1.5
GSE.RecorderActive = false

-- Macro Mode Status
GSE.PVPFlag = false
GSE.inRaid = false
GSE.inMythic = false
GSE.inDungeon = false
GSE.inHeroic = false
GSE.inParty = false

-- initialise debugprofilestart
GSE.DebugProfile("init")

-- ---------------------------------------------------------------------------
-- Modules and addons
--
-- GSE's modules (Utils, Options, LDB, Help, Action Bar: API/Modules.lua) are
-- folders of this addon, and take its table from `...`. Addons apart from
-- this one -- GSE_GUI, and GSE_QoL and GSE_Companion where they are addons --
-- get GSE's table on their ADDON_LOADED instead, through a global
-- `<name>_Initialize`.
-- ---------------------------------------------------------------------------
local SUBMODULES = {
    GSE_GUI = true,
    GSE_QoL = true,
    GSE_Companion = true,
}

local function pushGSEInto(addon)
    if not SUBMODULES[addon] then return end
    -- GSE_QoL folded in as a module: a GSE_QoL addon left installed beside it
    -- is turned off (GSE.RetireOldAddOns), and gets nothing meanwhile.
    if addon == "GSE_QoL" and GSE.HasModule and GSE.HasModule("QoL") then return end
    local initFn = _G[addon .. "_Initialize"]
    if type(initFn) == "function" then
        initFn(GSE)
    end
end

-- If a submodule somehow loaded before main GSE (TOC dependencies should
-- prevent this, but cover the case anyway), push GSE into it now.
for name in pairs(SUBMODULES) do
    if C_AddOns.IsAddOnLoaded(name) then
        pushGSEInto(name)
    end
end

-- AceEvent dispatches as `self:method(eventname, ...payload)`, so the loaded
-- addon name is the second positional, not the first. Define the method
-- BEFORE registering: AceEvent (via CallbackHandler) checks that self[method]
-- is callable at registration time and errors if the slot is still nil.
function GSE:ADDON_LOADED(_, addon)
    if addon == "GSE" then
        GSE.StartStartupModules()
        GSE.RetireOldAddOns()
        return
    end
    if not SUBMODULES[addon] then return end
    pushGSEInto(addon)
end
GSE:RegisterEvent("ADDON_LOADED")
