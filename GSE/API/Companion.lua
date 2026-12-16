local _, GSE = ...

-- What the GSE Companion app sends. The Companion bridge addon only hands GSE
-- what arrived (GSECompanionData, written by the app) and the table it keeps
-- for the app to read back (GSECompanionBridgeDB): GSE decides what to do with
-- each entry, including whether its own Auto Accept Companion Updates setting
-- imports them straight away.
--
-- The bridge's table records, for the app:
--   processed[_id]  one-shot queue entries (install, delete, reinstall,
--                   setPlatformID) GSE has dealt with.
--   imported[key]   incoming content GSE has imported or dismissed, by
--                   identity (type:name:checksum) -- the app's _ids can change
--                   between syncs; a new checksum surfaces again.

local DB -- the bridge's table; nil when the bridge isn't installed
local received = false

GSE.Companion = GSE.Companion or {}

local function IsProcessed(id)
    return id ~= nil and DB ~= nil and DB.processed[id] == true
end

local function MarkProcessed(id)
    if id and DB then DB.processed[id] = true end
end

-- The app speaks the website's names ("gseVariable", "gseMacro"); GSE speaks
-- "variable", "macro", "sequence".
local function normalizeContentType(ct)
    if ct == "gseVariable" then return "variable" end
    if ct == "gseMacro" then return "macro" end
    return ct or "sequence"
end

local function identityKey(item)
    if type(item) ~= "table" then return nil end
    local name = item.name
    if type(name) ~= "string" or name == "" then return nil end
    return normalizeContentType(item.contentType) .. ":" .. name .. ":" .. (item.checksum or "")
end

local function IsImported(item)
    local key = identityKey(item)
    return key ~= nil and DB ~= nil and DB.imported[key] == true
end

local function MarkImported(item)
    local key = identityKey(item)
    if key and DB then DB.imported[key] = true end
end

GSE.CompanionMarkImported = MarkImported
GSE.CompanionIsImported = IsImported
GSE.CompanionIdentityKey = identityKey

-- The class a sequence is filed under; `hint` first. Returns id, classid.
local function findSequence(name, hint)
    local id, foundClass
    if hint then id, foundClass = GSE.FindSequenceId(name, hint) end
    if not id then id, foundClass = GSE.FindSequenceId(name, nil, true) end
    return id, foundClass
end

-- A variable's or macro's bodies, one per version, in either shape: the
-- versioned shape keeps them in Versions (as an array or keyed 1..n), the
-- flat one at the top.
local function bodiesOf(element, field)
    if type(element) ~= "table" then return nil end
    local versions = element.Versions
    if type(versions) ~= "table" then return { element[field] } end
    local out = {}
    for i = 1, 64 do
        local v = versions[i] or versions[tostring(i)]
        if v == nil then break end
        out[i] = type(v) == "table" and v[field] or nil
    end
    return out
end

local SELECTION = { "Default", "Raid", "PVP", "Mythic", "MythicPlus", "Dungeon", "Heroic",
    "Party", "Arena", "Timewalking", "Scenario" }

-- What a player reads about it, edited on the website as much as in game:
-- an edit to either alone has to come down. Compared only when both copies
-- carry MetaData: a flat one (an older Mod or server) keeps its notes
-- elsewhere, and would differ on every sync.
local DESCRIPTION = { "Notes", "Helplink" }

-- Same bodies, version by version, the same version selection, and the same
-- notes and help link. b is the incoming copy.
local function sameElement(a, b, field)
    local x, y = bodiesOf(a, field), bodiesOf(b, field)
    if not x or not y or #x ~= #y or #x == 0 then return false end
    for i = 1, #x do
        if type(x[i]) ~= "string" or x[i] ~= y[i] then return false end
    end
    local ma = type(a.MetaData) == "table" and a.MetaData or {}
    local mb = type(b.MetaData) == "table" and b.MetaData or {}
    for _, k in ipairs(SELECTION) do
        local va, vb = ma[k], mb[k]
        if k == "Default" then va, vb = va or 1, vb or 1 end
        if tonumber(va) ~= tonumber(vb) then return false end
    end
    if type(a.MetaData) == "table" and type(b.MetaData) == "table" then
        for _, k in ipairs(DESCRIPTION) do
            if (ma[k] or "") ~= (mb[k] or "") then return false end
        end
    end
    return true
end

-- Resolve one entry of the import dialog's deletes phase. action is "Delete"
-- or "Ignore"; either way the entry is done with. Only "Delete" removes the
-- local content (out of combat).
function GSE.CompanionConfirmDelete(entryId, contentType, name, classid, action)
    if not entryId or not name then return end
    local ct = normalizeContentType(contentType)
    if action == "Delete" then
        if ct == "sequence" then
            local id, foundClass = findSequence(name, tonumber(classid))
            if id then
                GSE.EnqueueOOC({ action = "deletesequence", id = id, sequencename = name, classid = foundClass })
            end
        elseif ct == "variable" then
            GSE.EnqueueOOC({ action = "deletevariable", variablename = name })
        elseif ct == "macro" then
            GSE.EnqueueOOC({ action = "deletemacro", macroname = name })
        end
    end
    MarkProcessed(entryId)
    if GSE.PendingBridgeDeletes then
        for idx, d in ipairs(GSE.PendingBridgeDeletes) do
            if d._id == entryId then
                table.remove(GSE.PendingBridgeDeletes, idx)
                break
            end
        end
    end
end

-- Saving content cancels a pending Companion delete of the same name and type:
-- the save always wins, and the player isn't asked to confirm deleting what
-- they just saved.
function GSE.CompanionCancelPendingDelete(contentType, name)
    if not name or name == "" then return end
    local ct = normalizeContentType(contentType)
    local cancelled = 0
    if GSE.PendingBridgeDeletes then
        local kept = {}
        for _, d in ipairs(GSE.PendingBridgeDeletes) do
            if d.contentType == ct and d.name == name then
                if d._id then MarkProcessed(d._id) end
                cancelled = cancelled + 1
            else
                table.insert(kept, d)
            end
        end
        GSE.PendingBridgeDeletes = kept
    end
    return cancelled
end

-- The LastUpdated stamp (YYYYMMDDHHMMSS) of a decoded element, at the top or
-- in MetaData. nil when there is none.
local function readLastUpdated(decoded)
    if type(decoded) ~= "table" then return nil end
    if type(decoded.LastUpdated) == "string" or type(decoded.LastUpdated) == "number" then
        return tostring(decoded.LastUpdated)
    end
    if type(decoded.MetaData) == "table" then
        local lu = decoded.MetaData.LastUpdated
        if type(lu) == "string" or type(lu) == "number" then return tostring(lu) end
    end
    return nil
end

-- The local copy's LastUpdated, or nil when there is no local copy or stamp.
local function localLastUpdated(contentType, name)
    if not name or name == "" then return nil end
    local ct = normalizeContentType(contentType)
    if ct == "sequence" then
        local seq = GSE.FindSequence(name)
        if type(seq) == "table" then return readLastUpdated(seq) end
    elseif ct == "variable" then
        local vars = GSE.Store("variable")
        if vars and vars[name] then
            local ok, decoded = GSE.DecodeMessage(vars[name])
            if ok then return readLastUpdated(decoded) end
        end
    elseif ct == "macro" then
        local macs = GSE.Store("macro")
        if macs and type(macs[name]) == "table" then return readLastUpdated(macs[name]) end
    end
    return nil
end

-- True only when both copies carry a stamp and the local one is later: with
-- either missing, a redundant dialog beats silently swallowing content.
-- The stamps sort as strings.
local function isLocalNewer(contentType, name, incomingDecoded)
    local incomingLu = readLastUpdated(incomingDecoded)
    if not incomingLu then return false end
    local localLu = localLastUpdated(contentType, name)
    if not localLu then return false end
    return localLu > incomingLu
end

-- The local variable or macro already is what came in: importing would change
-- nothing. Sequences are left to the timestamp and checksum.
local function localContentMatchesIncoming(contentType, name, incomingDecoded)
    if type(incomingDecoded) ~= "table" or not name or name == "" then return false end
    local ct = normalizeContentType(contentType)
    if ct == "variable" then
        local vars = GSE.Store("variable")
        if not vars or not vars[name] then return false end
        local ok, localDecoded = GSE.DecodeMessage(vars[name])
        if not ok or type(localDecoded) ~= "table" then return false end
        return sameElement(localDecoded, incomingDecoded, "funct")
    elseif ct == "macro" then
        local macs = GSE.Store("macro")
        local mine = macs and macs[name]
        if type(mine) ~= "table" then return false end
        -- A managed macro is its source (managedMacro); anything else its text.
        local field = (mine.Managed or incomingDecoded.Managed) and "managedMacro" or "text"
        return sameElement(mine, incomingDecoded, field)
    end
    return false
end

GSE.Companion.readLastUpdated = readLastUpdated
GSE.Companion.localLastUpdated = localLastUpdated
GSE.Companion.isLocalNewer = isLocalNewer
GSE.Companion.localContentMatchesIncoming = localContentMatchesIncoming
GSE.Companion.findSequence = findSequence

-- A bare variable or macro as a one-element COLLECTION, so it goes through the
-- import dialog the way a sequence does.
local function wrapStandaloneAsCollection(encoded, contentType, name)
    if not encoded or not name or name == "" then return nil end
    local ok, decoded = GSE.DecodeMessage(encoded)
    if not ok or type(decoded) ~= "table" then return nil end
    local payload = { Sequences = {}, Variables = {}, Macros = {}, ElementCount = 1 }
    if contentType == "variable" then
        decoded.objectType = "VARIABLE"
        decoded.name = decoded.name or name
        payload.Variables[name] = decoded
    elseif contentType == "macro" then
        decoded.objectType = "MACRO"
        decoded.name = decoded.name or name
        payload.Macros[name] = decoded
    else
        return nil
    end
    return GSE.EncodeMessage({ type = "COLLECTION", payload = payload })
end

-- The node for (contentType, name) in an encoded COLLECTION: a variable lives
-- under payload.Variables, a macro under payload.Macros.
local function collectionNode(encodedCol, contentType, name)
    if not encodedCol or not name or name == "" then return nil end
    local ok, col = GSE.DecodeMessage(encodedCol)
    if not ok or type(col) ~= "table" or col.type ~= "COLLECTION" or type(col.payload) ~= "table" then
        return nil
    end
    local bucket = (contentType == "variable" and col.payload.Variables)
        or (contentType == "macro" and col.payload.Macros)
        or col.payload.Sequences
    return type(bucket) == "table" and bucket[name] or nil
end

local function enqueueIncoming(item, sequencesField)
    GSE.IncomingQueue = GSE.IncomingQueue or {}
    table.insert(GSE.IncomingQueue, {
        _id = item._id,
        contentType = item.contentType or "sequence",
        name = item.name or "",
        author = item.author or "",
        source = item.source or "gsecompanion",
        checksum = item.checksum or "",
        sequences = sequencesField,
    })
end

local function companionPrint(text)
    GSE.Print("|cff00ccffGSE Companion:|r " .. text)
end

-- One incoming item: skip what is already imported, newer here, or the same;
-- queue the rest for the import dialog. Returns true when it was queued.
local function takeIncoming(item)
    item.contentType = normalizeContentType(item.contentType)
    -- force is a one-shot gesture (Browse > Install / Reinstall): show it even
    -- if imported or dismissed before. The data file is not GSE's to rewrite,
    -- so honour it the first time this _id is seen, then mark the _id.
    local honourForce = item.force and not IsProcessed(item._id)
    if honourForce then
        local key = identityKey(item)
        if key and DB then DB.imported[key] = nil end
        MarkProcessed(item._id)
    end
    if not honourForce and IsImported(item) then return false end
    local ct = item.contentType

    if not honourForce then
        local incomingDecoded
        if item.sequences then
            for _, encodedCol in pairs(item.sequences) do
                incomingDecoded = collectionNode(encodedCol, ct, item.name)
                if incomingDecoded then break end
            end
        elseif (ct == "variable" or ct == "macro") and item.encoded then
            local ok, decoded = GSE.DecodeMessage(item.encoded)
            if ok then incomingDecoded = decoded end
        end
        if incomingDecoded then
            if isLocalNewer(ct, item.name, incomingDecoded) then
                MarkImported(item)
                companionPrint(string.format(
                    "Local %s |cFFFFFF00%s|r is newer than the website's copy — skipped (your edit will sync back when WoW closes).",
                    ct, tostring(item.name or "?")))
                return false
            elseif localContentMatchesIncoming(ct, item.name, incomingDecoded) then
                MarkImported(item)
                companionPrint(string.format("Local %s |cFFFFFF00%s|r already matches the website's copy — skipped.",
                    ct, tostring(item.name or "?")))
                return false
            end
        end
    end

    local sequencesField
    if item.sequences then
        -- An install of any type carries a self-describing COLLECTION.
        sequencesField = item.sequences
    elseif (ct == "variable" or ct == "macro") and item.encoded and item.name then
        local wrapped = wrapStandaloneAsCollection(item.encoded, ct, item.name)
        if wrapped then sequencesField = { [item.name] = wrapped } end
    end
    if not sequencesField then return false end
    enqueueIncoming(item, sequencesField)
    return true
end

-- Import everything queued, without the dialog.
local function autoImport()
    local imported = 0
    for _, item in ipairs(GSE.IncomingQueue or {}) do
        for _, encoded in pairs(item.sequences or {}) do
            local ok, collection = GSE.DecodeMessage(encoded)
            if ok and collection and collection.type == "COLLECTION" and collection.payload then
                local p = collection.payload
                for name, seq in pairs(p.Sequences or {}) do
                    if type(seq) == "string" then
                        if GSE.StoreEncodedSequence(name, seq) then imported = imported + 1 end
                    elseif type(seq) == "table" then
                        GSE.AddSequenceToCollection(name, seq)
                        imported = imported + 1
                    end
                end
                for name, varData in pairs(p.Variables or {}) do
                    if type(varData) == "string" then
                        if GSE.StoreEncodedVariable(name, varData) then imported = imported + 1 end
                    elseif type(varData) == "table" then
                        varData.objectType = nil
                        GSE.UpdateVariable(varData, name)
                        imported = imported + 1
                    end
                end
                for name, macData in pairs(p.Macros or {}) do
                    if type(macData) == "string" then
                        if GSE.StoreEncodedMacro(name, macData) then imported = imported + 1 end
                    elseif type(macData) == "table" then
                        macData.objectType = nil
                        macData.name = macData.name or name
                        GSE.ImportMacro(macData)
                        imported = imported + 1
                    end
                end
            end
        end
        MarkImported(item)
    end
    GSE.IncomingQueue = {}
    companionPrint("Auto-imported " .. imported .. " update(s).")
end

local function showDialog(pendingInstalls, pendingDeletes, quiet)
    -- GSE_GUI is load-on-demand: load it so ShowIncomingQueue exists.
    GSE.CheckGUI()
    if GSE.ShowIncomingQueue then
        if not quiet then
            companionPrint(pendingInstalls .. " import(s) and " .. pendingDeletes ..
                " delete(s) queued — review in the dialog. Imports show first; deletes follow once imports are done.")
        end
        GSE.ShowIncomingQueue()
    else
        GSE.Print("|cffff6666GSE Companion:|r Incoming items detected but the Incoming Queue UI is unavailable. " ..
            "Make sure GSE_GUI is loaded, then /reload.")
    end
end

local function process(data)
    if type(data) ~= "table" then return end
    local hasQueue = type(data.queue) == "table" and #data.queue > 0
    local hasIncoming = type(data.incomingQueue) == "table" and #data.incomingQueue > 0
    if not hasQueue and not hasIncoming then return end

    -- Only what is in the data file now: nothing stale carries over.
    GSE.IncomingQueue = {}
    local pendingInstalls = 0

    for _, item in ipairs(hasIncoming and data.incomingQueue or {}) do
        if takeIncoming(item) then pendingInstalls = pendingInstalls + 1 end
    end

    local deletes = {}
    for _, entry in ipairs(hasQueue and data.queue or {}) do
        if not IsProcessed(entry._id) then
            entry.contentType = normalizeContentType(entry.contentType)
            local ct = entry.contentType
            if entry.action == "delete" then
                table.insert(deletes, entry)
                MarkProcessed(entry._id)
            elseif entry.action == "setPlatformID" then
                -- Bookkeeping only: the id goes in the element's envelope, the
                -- body is never touched. Marked done only when it landed -- a
                -- class not logged into yet retries next load.
                local kind = (ct == "variable" or ct == "macro") and ct or "sequence"
                if GSE.SetStoredPlatformID(kind, entry.name, entry.platformid, entry.classid) == true then
                    MarkProcessed(entry._id)
                end
            elseif entry.action == "install" or entry.action == "reinstall" then
                local sequencesField
                if entry.sequences then
                    sequencesField = entry.sequences
                elseif entry.encoded and entry.name then
                    local wrapped = wrapStandaloneAsCollection(entry.encoded, ct, entry.name)
                    if wrapped then sequencesField = { [entry.name] = wrapped } end
                end
                if sequencesField then
                    enqueueIncoming(entry, sequencesField)
                    pendingInstalls = pendingInstalls + 1
                end
                MarkProcessed(entry._id)
            end
        end
    end

    -- Deletes always wait for the player, whatever Auto Accept says. The class
    -- is found now, not when Delete is clicked.
    if #deletes > 0 then
        GSE.PendingBridgeDeletes = GSE.PendingBridgeDeletes or {}
        for _, d in ipairs(deletes) do
            local classid = tonumber(d.classid) or 0
            if d.contentType == "sequence" and classid == 0 then
                local _, foundClass = findSequence(d.name)
                if foundClass then classid = foundClass end
            end
            table.insert(GSE.PendingBridgeDeletes, {
                _id = d._id, contentType = d.contentType, name = d.name, classid = classid,
            })
        end
    end

    local pendingDeletes = GSE.PendingBridgeDeletes and #GSE.PendingBridgeDeletes or 0
    if pendingInstalls == 0 and pendingDeletes == 0 then return end
    C_Timer.After(1, function()
        local auto = pendingInstalls > 0 and GSE.GSEOptions.CompanionAutoAccept
        if auto then
            -- Auto Accept covers installs only.
            autoImport()
            if pendingDeletes > 0 then showDialog(0, pendingDeletes, true) end
        else
            showDialog(pendingInstalls, pendingDeletes)
        end
    end)
end

GSE.Companion.process = process

--- The Companion bridge hands over what the app sent and the table it keeps
--- for the app. GSE goes through it once, after entering the world and out of
--- combat.
function GSE.ReceiveCompanionData(data, bridgeDB)
    if received then return end
    received = true
    if type(bridgeDB) == "table" then
        bridgeDB.processed = bridgeDB.processed or {}
        bridgeDB.imported = bridgeDB.imported or {}
        DB = bridgeDB
    end
    local f = CreateFrame("Frame")
    local function run(delay)
        f:UnregisterAllEvents()
        C_Timer.After(delay, function() process(data) end)
    end
    f:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_ENTERING_WORLD" and InCombatLockdown() then
            self:UnregisterEvent("PLAYER_ENTERING_WORLD")
            self:RegisterEvent("PLAYER_REGEN_ENABLED")
        else
            run(event == "PLAYER_REGEN_ENABLED" and 1 or 3)
        end
    end)
    if IsLoggedIn and IsLoggedIn() then
        if InCombatLockdown() then f:RegisterEvent("PLAYER_REGEN_ENABLED") else run(3) end
    else
        f:RegisterEvent("PLAYER_ENTERING_WORLD")
    end
end
