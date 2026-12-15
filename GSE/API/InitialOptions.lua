local _, GSE = ...
local Statics = GSE.Static
if type(GSE.DebugProfile) == "function" then GSE.DebugProfile("End Patrons") end
-- These are overridden when the saved variables are loaded in

local MODERN_CUSTOM_COLOR_DEFAULT = {r = 0.00, g = 0.44, b = 0.87}

function GSE.resetMacroResetModifiers()
    GSE.GSEOptions.MacroResetModifiers = {}
    GSE.GSEOptions.MacroResetModifiers["LeftButton"] = false
    GSE.GSEOptions.MacroResetModifiers["RightButton"] = false
    GSE.GSEOptions.MacroResetModifiers["MiddleButton"] = false
    GSE.GSEOptions.MacroResetModifiers["Button4"] = false
    GSE.GSEOptions.MacroResetModifiers["Button5"] = false
    GSE.GSEOptions.MacroResetModifiers["LeftAlt"] = false
    GSE.GSEOptions.MacroResetModifiers["RightAlt"] = false
    GSE.GSEOptions.MacroResetModifiers["Alt"] = false
    GSE.GSEOptions.MacroResetModifiers["LeftControl"] = false
    GSE.GSEOptions.MacroResetModifiers["RightControl"] = false
    GSE.GSEOptions.MacroResetModifiers["Control"] = false
    GSE.GSEOptions.MacroResetModifiers["LeftShift"] = false
    GSE.GSEOptions.MacroResetModifiers["RightShift"] = false
    GSE.GSEOptions.MacroResetModifiers["Shift"] = false
    GSE.GSEOptions.MacroResetModifiers["LeftAlt"] = false
    GSE.GSEOptions.MacroResetModifiers["RightAlt"] = false
    GSE.GSEOptions.MacroResetModifiers["AnyMod"] = false
end

function GSE.SetDefaultOptions()
    GSE.GSEOptions.saveAllMacrosLocal = true
    GSE.GSEOptions.initialised = true
    GSE.GSEOptions.deleteOrphansOnLogout = false
    GSE.GSEOptions.debug = false
    GSE.GSEOptions.sendDebugOutputToChat = nil
    GSE.GSEOptions.sendDebugOutputToChatWindow = false
    GSE.GSEOptions.sendDebugOutputToDebugOutput = false
    GSE.GSEOptions.setDefaultIconQuestionMark = true
    GSE.GSEOptions.TitleColour = "|cFFFF0000"
    GSE.GSEOptions.AuthorColour = "|cFF00D1FF"
    GSE.GSEOptions.CommandColour = "|cFF00FF00"
    GSE.GSEOptions.NormalColour = "|cFFFFFFFF"
    GSE.GSEOptions.EmphasisColour = "|cFFFFFF00"
    GSE.GSEOptions.KEYWORD = "|cff88bbdd"
    GSE.GSEOptions.UNKNOWN = "|cffff6666"
    GSE.GSEOptions.CONCAT = "|cffcc7777"
    GSE.GSEOptions.NUMBER = "|cffffaa00"
    GSE.GSEOptions.STRING = "|cff888888"
    GSE.GSEOptions.COMMENT = "|cff55cc55"
    GSE.GSEOptions.EQUALS = "|cffccddee"
    GSE.GSEOptions.STANDARDFUNCS = "|cff55ddcc"
    GSE.GSEOptions.WOWSHORTCUTS = "|cffddaaff"
    GSE.GSEOptions.overflowPersonalMacros = false
    -- Editor spell translation; see GSE.ShouldTranslateLive(). false (default) =
    -- translate/colour live as you type while editing; true = always defer to
    -- focus-loss, to reduce editor lag on older machines. Exposed as the "Delayed
    -- Spell Translations" checkbox under Options > Tools & Diagnostics. Read live
    -- by the editor, so no reload is needed.
    GSE.GSEOptions.DelayedSpellTranslations = false
    -- Legacy flag for the old AceGUI parser (GSE.GUIParseText); superseded by
    -- DelayedSpellTranslations above and otherwise unused.
    GSE.GSEOptions.RealtimeParse = false
    GSE.GSEOptions.ActiveSequenceVersions = {}
    GSE.GSEOptions.DisabledSequences = {}
    GSE.GSEOptions.DebugModules = {}
    GSE.GSEOptions.shownew = true
    -- Announce a manual sequence reset in chat. Off by default (#1991): the
    -- user pressed the reset themselves, so the message is noise unless they
    -- are actively checking whether a reset binding fires.
    GSE.GSEOptions.AnnounceMacroReset = false

    GSE.GSEOptions.DebugModules[Statics.DebugModules["Translator"]] = false
    GSE.GSEOptions.DebugModules[Statics.DebugModules["Editor"]] = false
    GSE.GSEOptions.DebugModules[Statics.DebugModules["Viewer"]] = false
    GSE.GSEOptions.DebugModules[Statics.DebugModules["Storage"]] = false
    GSE.GSEOptions.DebugModules[Statics.DebugModules[Statics.SourceTransmission]] = false
    GSE.GSEOptions.DebugModules[Statics.DebugModules["API"]] = false
    GSE.GSEOptions.DebugModules[Statics.DebugModules["GUI"]] = false
    GSE.GSEOptions.DebugModules[Statics.DebugModules["Versions"]] = false
    GSE.GSEOptions.DebugModules[Statics.DebugModules["Startup"]] = false

    GSE.GSEOptions.filterList = {}
    GSE.GSEOptions.filterList[Statics.Spec] = true
    GSE.GSEOptions.filterList[Statics.Class] = true
    GSE.GSEOptions.filterList[Statics.All] = true
    GSE.GSEOptions.filterList[Statics.Global] = true
    GSE.GSEOptions.autoCreateMacroStubsClass = true
    GSE.GSEOptions.autoCreateMacroStubsGlobal = false
    GSE.GSEOptions.resetOOC = true
    GSE.GSEOptions.DefaultDisabledMacroIcon = "Interface\\Icons\\INV_MISC_BOOK_08"
    GSE.GSEOptions.CreateGlobalButtons = false
    GSE.GSEOptions.HideLoginMessage = false
    GSE.GSEOptions.DebugPrintModConditionsOnKeyPress = false
    GSE.GSEOptions.showGSEUsers = false
    GSE.GSEOptions.showGSEoocqueue = true
    GSE.GSEOptions.UseVerboseExportFormat = false
    GSE.GSEOptions.DefaultImportAction = "MERGE"
    GSE.GSEOptions.DefaultHumanReadableExportFormat = true
    GSE.GSEOptions.PromptSample = true
    GSE.GSEOptions.msClickRate = 250
    GSE.GSEOptions.showMiniMap = {
        hide = true
    }
    GSE.GSEOptions.showCurrentSpells = true
    -- forgetLastSequenceOnLogout: when true, PLAYER_LOGOUT wipes the editor's
    -- "where was I" state (GSE.GSEOptions.frameLocations.sequenceeditor's
    -- lastSequencePath / lastSequencePathByClass / lastNodeByArea) so the next session
    -- opens the editor fresh instead of reopening the last node. Off keeps the
    -- existing restore behaviour. Within a session the state is still tracked,
    -- so closing and reopening the editor still returns you to where you were.
    GSE.GSEOptions.forgetLastSequenceOnLogout = false
    -- EditorFullTree and HideEditorTabs: the full tree and the Editor's
    -- tabs, both on. This function runs for a new install and for
    -- /gse resetoptions, which is why the tabs are put back here too. An
    -- install from before the tabs has no value for either, and no value
    -- means the same -- the full tree and the tabs (GSE_GUI, Editor.lua,
    -- GSE.GUI.EditorTreeWhole and GSE.GUI.EditorTabsHidden) (Timothy,
    -- 2026-12-01).
    GSE.GSEOptions.EditorFullTree = true
    GSE.GSEOptions.HideEditorTabs = nil
    -- FocusHighlightTint: master toggle for the 10%-opacity rail-color fill
    -- on the currently-focused block. When false, only the proc-pulsed
    -- border lines remain; when true, the block's empty areas (outside the
    -- macro edit box, which has its own opaque backdrop) get a soft tint
    -- in the rail color. Independent from FocusHighProc / Brightness — the
    -- tint is constant, not animated.
    GSE.GSEOptions.FocusHighlightTint = true
    -- FocusHighProc: proc-style animation TYPE on the four border lines around
    -- the focused Loop/Action block in the editor. Each type bakes its own
    -- alpha range, cycle duration and smoothing curve so users can pick a
    -- distinct visual feel rather than just an intensity. Valid values:
    -- "OFF", "PULSE" (default, matches the original baseline pulse),
    -- "FLASH" (sharp fast), "THROB" (slow heavy), "BREATHE" (slow gentle),
    -- "STROBE" (very fast). Border colors are hard-coded per action type and
    -- are NOT changed by this option.
    GSE.GSEOptions.FocusHighProc = "PULSE"
    -- FocusHighProcBrightness: dimming intensity modifier applied on top of
    -- whichever proc TYPE is selected above. Shifts the low-alpha bound of
    -- the animation — LOW raises it (subtler swing), MEDIUM uses the type's
    -- baseline, HIGH lowers it (more dramatic swing). Final low alpha is
    -- clamped to [0.05, 0.95] so no combination can render the border fully
    -- invisible or freeze it solid. Valid values: "LOW", "MEDIUM" (default),
    -- "HIGH". Has no effect when FocusHighProc is "OFF".
    GSE.GSEOptions.FocusHighProcBrightness = "MEDIUM"
    GSE.GSEOptions.OOCQueueDelay = 7
    GSE.resetMacroResetModifiers()
    GSE.GSEOptions.frameLocations = {
        sequenceeditor = {height = 800, width = 800, treeWidth = 165}
    }
    GSE.GSEOptions.SyncWoWMacros = false
    -- Skin selection: GSE.GSEOptions.SkinMode ("NATIVE"/"MODERN"/"ADDON"); the
    -- default is AUTO, represented by leaving it unset (nil). See the migration
    -- below and GSE/Utils/Appearance.lua:GSE.GetEffectiveSkinMode.
    GSE.GSEOptions.UseModernClassColors = false
    GSE.GSEOptions.UseModernCustomColor = false
    GSE.GSEOptions.ModernCustomColor = {
        r = MODERN_CUSTOM_COLOR_DEFAULT.r,
        g = MODERN_CUSTOM_COLOR_DEFAULT.g,
        b = MODERN_CUSTOM_COLOR_DEFAULT.b
    }
    -- Modifier-held "pause" toggles. When enabled, holding the matching
    -- modifier while pressing the GSE sequence button sends an empty
    -- macro and does NOT advance the step — letting the user stall the
    -- rotation without breaking it.
    GSE.GSEOptions.ShiftPause = false
    GSE.GSEOptions.AltPause = false
    GSE.GSEOptions.CtrlPause = false
end

if GSE.isEmpty(GSE.GSEOptions) then
    GSE.GSEOptions = {}
end

if not GSE.GSEOptions.DebugModules then
    GSE.SetDefaultOptions()
end

-- Developer Debug is a developer-only facility. Its toggles (Enable Mod Debug
-- Mode, the chat/store debug-output options and per-module debug) live in a
-- Settings subcategory that is only built when GSE.Developer is set -- and that
-- flag is set ONLY by the version-string check in Init.lua (unpackaged dev
-- checkout). A normal user therefore has no UI to turn any of these on, so a
-- persisted debug flag can only be a leftover from a prior developer/Patron
-- build. Left alone it spams heavy logging and nags the GameMenu "Developer
-- Debug settings are active" warning. Force the whole set off on every load
-- unless this build is genuinely a developer build.
if not GSE.Developer then
    GSE.GSEOptions.debug = false
    GSE.GSEOptions.sendDebugOutputToChatWindow = false
    GSE.GSEOptions.sendDebugOutputToDebugOutput = false
    if type(GSE.GSEOptions.DebugModules) == "table" then
        for moduleName in pairs(GSE.GSEOptions.DebugModules) do
            GSE.GSEOptions.DebugModules[moduleName] = false
        end
    end
end

-- Skin selection migration. The old boolean GSE.GSEOptions.UseModernSkin (and the
-- even older GSE.GSEOptions.UseElvUISkin before it) is superseded by the tri-state
-- GSE.GSEOptions.SkinMode ("NATIVE" / "MODERN" / "ADDON"; nil = AUTO = installed UI
-- addon skin if present, else native). Resolution lives in
-- GSE/Utils/Appearance.lua:GSE.GetEffectiveSkinMode.
if GSE.GSEOptions.SkinMode == nil then
    if GSE.GSEOptions.UseModernSkin == true then
        -- Preserve users who had explicitly enabled the Modern skin.
        GSE.GSEOptions.SkinMode = "MODERN"
    end
    -- UseModernSkin false/nil (and the legacy UseElvUISkin path) leaves SkinMode
    -- nil = AUTO, which keeps "installed provider wins if present" behaviour.
end

if GSE.GSEOptions.UseModernClassColors == nil then
    GSE.GSEOptions.UseModernClassColors = false
end

if GSE.GSEOptions.UseModernCustomColor == nil then
    GSE.GSEOptions.UseModernCustomColor = false
end

if GSE.GSEOptions.UseModernCustomColor == true then
    GSE.GSEOptions.UseModernClassColors = false
end

if type(GSE.GSEOptions.ModernCustomColor) ~= "table" then
    GSE.GSEOptions.ModernCustomColor = {
        r = MODERN_CUSTOM_COLOR_DEFAULT.r,
        g = MODERN_CUSTOM_COLOR_DEFAULT.g,
        b = MODERN_CUSTOM_COLOR_DEFAULT.b
    }
end

-- NOTE: The skin accessors (GSE.ShouldUseModernSkin / ShouldUseModernClassColors
-- / ShouldUseModernCustomColor / GetModernCustomColor / SetModernCustomColor /
-- ShouldUseElvUISkin) and the entire UI-scale + frame-positioning subsystem
-- (GSE.GetUIScale / SetUIScale / GetMenuUIScale / SetMenuUIScale /
-- ApplyScaleToFrame / ApplyMenuScaleToFrame / RegisterUIScaleFrame /
-- RegisterMenuUIScaleFrame / ApplyUIScale / ApplyMenuUIScale /
-- SetFrameScreenPoint / ClampFrameToScreen) used to live here. They are
-- front-end only -- the macro engine never calls them -- so they now live in
-- GSE/Utils/Appearance.lua, the lowest shared front-end addon. Core retains only
-- the saved-variable defaults + migration above.

-- Migrate editor dimensions from old flat keys to frameLocations.sequenceeditor.
do
    if GSE.isEmpty(GSE.GSEOptions.frameLocations) then
        GSE.GSEOptions.frameLocations = {}
    end
    if GSE.isEmpty(GSE.GSEOptions.frameLocations.sequenceeditor) then
        GSE.GSEOptions.frameLocations.sequenceeditor = {}
    end
    local se = GSE.GSEOptions.frameLocations.sequenceeditor
    if GSE.GSEOptions.editorHeight and GSE.isEmpty(se.height) then
        se.height = GSE.GSEOptions.editorHeight
        GSE.GSEOptions.editorHeight = nil
    end
    if GSE.GSEOptions.editorWidth and GSE.isEmpty(se.width) then
        se.width = GSE.GSEOptions.editorWidth
        GSE.GSEOptions.editorWidth = nil
    end
    if GSE.GSEOptions.editorTreeWidth and GSE.isEmpty(se.treeWidth) then
        se.treeWidth = GSE.GSEOptions.editorTreeWidth
        GSE.GSEOptions.editorTreeWidth = nil
    end
    -- Ensure defaults are always stored explicitly so the sliders always
    -- reflect a real saved value rather than a scattered fallback.
    if GSE.isEmpty(se.height)    then se.height    = 800 end
    if GSE.isEmpty(se.width)     then se.width     = 800 end
    if se.width < 800 then se.width = 800 end
    if GSE.isEmpty(se.treeWidth) then se.treeWidth = 165 end
    if se.treeWidth < 165 then se.treeWidth = 165 end
    if se.treeWidth > 300 then se.treeWidth = 300 end
end

GSE.OOCQueue = {}
GSE.UnsavedOptions = {}
GSE.UnsavedOptions["DebugSequenceExecution"] = false
GSE.TranslatorLanguageTables = {}
GSE.AdditionalLanguagesAvailable = false

local Translator = GSE.TranslatorLanguageTables

Translator[Statics.TranslationKey] = {}
Translator[Statics.TranslationHash] = {}
Translator[Statics.TranslationShadow] = {}

GSE.PrintAvailable = false
GSE.StandardAddInPacks = {}
GSE.UsedSequences = {}
GSE.SequencesExec = {}
GSE.UnsavedOptions["PartyUsers"] = {}
GSE.UnsavedOptions["GUI"] = false

if type(GSE.DebugProfile) == "function" then GSE.DebugProfile("InitialOptions") end


-- ── Debugger UI Scale ────────────────────────────────────────────────────────
local GSE_DEBUGGER_SCALE_DEFAULT = 1
local GSE_DEBUGGER_SCALE_MIN     = 0.5
local GSE_DEBUGGER_SCALE_MAX     = 2.0
local GSE_DEBUGGER_SCALE_ROUND   = 100

local function ClampDebugScale(value)
    value = tonumber(value) or GSE_DEBUGGER_SCALE_DEFAULT
    if value < GSE_DEBUGGER_SCALE_MIN then value = GSE_DEBUGGER_SCALE_MIN end
    if value > GSE_DEBUGGER_SCALE_MAX then value = GSE_DEBUGGER_SCALE_MAX end
    return math.floor((value * GSE_DEBUGGER_SCALE_ROUND) + 0.5) / GSE_DEBUGGER_SCALE_ROUND
end

function GSE.GetDebugUIScale()
    return ClampDebugScale(GSE.GSEOptions and GSE.GSEOptions.debugUIScale)
end

function GSE.SetDebugUIScale(value)
    if not GSE.GSEOptions then GSE.GSEOptions = {} end
    GSE.GSEOptions.debugUIScale = ClampDebugScale(value)
    if GSE.ApplyDebugUIScale then GSE.ApplyDebugUIScale() end
end

function GSE.ApplyDebugScaleToFrame(frame)
    if not (frame and frame.SetScale) then return end
    frame:SetScale(ClampDebugScale(GSE.GetDebugUIScale()))
end

function GSE.RegisterDebugUIScaleFrame(frame)
    if not frame then return end
    GSE.DebugUIScaleFrames = GSE.DebugUIScaleFrames or setmetatable({}, {__mode = "k"})
    GSE.DebugUIScaleFrames[frame] = true
    GSE.ApplyDebugScaleToFrame(frame)
end

function GSE.ApplyDebugUIScale()
    if GSE.DebugUIScaleFrames then
        for frame in pairs(GSE.DebugUIScaleFrames) do
            if frame and frame.SetScale then
                GSE.ApplyDebugScaleToFrame(frame)
            else
                GSE.DebugUIScaleFrames[frame] = nil
            end
        end
    end
end
