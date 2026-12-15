local _, GSE = ...
local L = GSE.L

-- ---------------------------------------------------------------------------
-- Modules
--
-- Utils, Options, LDB, Help and Action Bar were addons of their own until
-- WoW 12.2 capped how many addons load. They are folders of this addon now
-- (GSE/Utils, GSE/Options, ...), and their files take GSE's table from the
-- addon's own `...` as every other GSE file does.
--
-- Utils, LDB and Options run as they load, like the rest of GSE (GSE.GSEOptions
-- is there by then: LoadSavedVariablesFirst). Help and the Action Bar were
-- LoadOnDemand, so their setup waits: each file queues it on its module's
-- table, GSE.Module(name), and GSE.StartModule runs the queue -- Help the
-- first time help is asked for (GSE.CheckHelp), the Action Bar while it is
-- turned on (Events.lua, loadActionBar). The Action Bar's files also share
-- that table for their own helpers (Actionbar/Bootstrap.lua).
--
-- GSE_QoL is a module too in the patron build, which adds its files to GSE's
-- TOC; it starts once GSE has loaded (GSE.StartStartupModules). It can still
-- load as an addon of its own (a development install), when it gets GSE's
-- table on its ADDON_LOADED instead (Init.lua), so it keeps its Bootstrap.lua
-- and ns.Initialize.
-- ---------------------------------------------------------------------------
GSE.Modules = {}

--- The table of the GSE module `name`, made the first time it is asked for:
--- its files' queued setup (deferred), and whatever else they share.
function GSE.Module(name)
    local ns = GSE.Modules[name]
    if not ns then
        ns = { deferred = {} }
        GSE.Modules[name] = ns
    end
    return ns
end

--- Whether the GSE module `name` is part of this install.
function GSE.HasModule(name)
    return GSE.Modules[name] ~= nil
end

--- Whether the GSE module `name` has started (GSE.StartModule).
function GSE.ModuleStarted(name)
    local ns = GSE.Modules[name]
    return ns ~= nil and ns.started == true
end

--- Start the GSE module `name` -- run its queued setup, in TOC order -- unless
--- it has. Returns whether it has started.
function GSE.StartModule(name)
    local ns = GSE.Modules[name]
    if not ns then return false end
    if not ns.started then
        ns.started = true
        if type(ns.Initialize) == "function" then
            -- GSE_QoL, whose own Bootstrap runs its queue.
            ns.Initialize(GSE)
        else
            local queue = ns.deferred or {}
            ns.deferred = nil
            for _, fn in ipairs(queue) do
                fn()
            end
        end
    end
    return true
end

-- Started once GSE has loaded.
local STARTUP_MODULES = { "QoL" }

--- Start the modules that wait for GSE to have loaded (Init.lua,
--- ADDON_LOADED): QoL, where it is one.
function GSE.StartStartupModules()
    for _, name in ipairs(STARTUP_MODULES) do
        GSE.StartModule(name)
    end
end

-- The addons GSE was split into until 12.2. Left in the AddOns folder by an
-- install over the old one, they would load beside the modules that replaced
-- them; GSE turns them off and says so (GSE.RetireOldAddOns).
local RETIRED_ADDONS = { "GSE_Utils", "GSE_Options", "GSE_LDB", "GSE_Help", "GSE_Actionbar" }

--- Turn off the addons GSE was split into until 12.2 where they are still
--- installed and on, and say in chat that their folders can go. GSE_QoL too,
--- when this install has it as a module. Returns the names turned off.
function GSE.RetireOldAddOns()
    local names = {}
    for _, name in ipairs(RETIRED_ADDONS) do names[#names + 1] = name end
    if GSE.HasModule("QoL") then names[#names + 1] = "GSE_QoL" end
    local found = {}
    for _, name in ipairs(names) do
        local exists
        if C_AddOns.DoesAddOnExist then
            exists = C_AddOns.DoesAddOnExist(name)
        else
            local _, _, _, _, reason = C_AddOns.GetAddOnInfo(name)
            exists = reason ~= "MISSING"
        end
        if exists and C_AddOns.GetAddOnEnableState(name, UnitName("player")) ~= 0 then
            C_AddOns.DisableAddOn(name)
            found[#found + 1] = name
        end
    end
    if #found > 0 then
        GSE.Print(string.format(L["These addons are part of GSE now and have been turned off. Delete their folders from your AddOns folder: %s"], table.concat(found, ", ")))
    end
    return found
end
