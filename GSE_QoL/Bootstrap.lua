local _, addon = ...
-- Folded into GSE by the patron build: GSE.Module gives the QoL module its own
-- namespace. Loaded as the GSE_QoL addon instead (a development install), it
-- has the addon table of its own.
local ns = addon.Module and addon.Module("QoL") or addon
ns.deferred = ns.deferred or {}

-- Folded into GSE, GSE.StartModule (GSE/API/Init.lua) calls it once GSE has
-- loaded. As the GSE_QoL addon, GSE calls GSE_QoL_Initialize on its
-- ADDON_LOADED instead.
function ns.Initialize(gse)
    if ns.GSE then return end
    ns.GSE = gse
    local queue = ns.deferred
    ns.deferred = nil
    for _, fn in ipairs(queue) do
        fn()
    end
end

if not addon.Module then
    GSE_QoL_Initialize = ns.Initialize
end
