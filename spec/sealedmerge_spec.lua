-- A Merge into a sealed (!GSE3!+) sequence, from the import window or a plugin
-- pack. GSE never writes sealed content in the clear, so the merge used to
-- stay in memory only: the sealed body was put back as it was, a repack
-- request was left for the Companion, and the next time the Editor opened the
-- sequence it read the sealed body again and the merged versions were gone
-- (Forever, an SLG Hunter sequence, 2026-12-06).
--
-- A merge is now kept the way an edit to sealed content is: the sealed body
-- stays as the base and what the merge changed is stored beside it as a delta
-- fork (GSE.GSEDeltas), which the Editor and every load path rebuild it from.
--
-- Run: busted spec/sealedmerge_spec.lua   /   lua5.1 spec/run51.lua
describe("a Merge into a sealed sequence", function()
  local SEALED = "!GSE3!+1SEALEDBLOBSTANDIN"
  local saved = {}
  local blobs

  local function version(macro)
    return {Actions = {{Type = "Action", type = "macro", macro = macro}}}
  end
  -- What the sealed blob holds: protected content gse.tools sent, keyed by
  -- its PlatformID. A fresh copy each time, as a real decode is.
  local function sealedBody(withPid)
    return {MetaData = {Name = "FROST", Default = 1, SpecID = 1, noExport = true,
      PlatformID = withPid ~= false and "pid-frost" or nil}, Versions = {version("/cast Frostbolt")}}
  end
  local pidOnBlob

  setup(function()
    require("../spec/mockGSE")
    require("../GSE/API/Statics")
    require("../GSE/API/InitialOptions")
    require("../GSE/API/StringFunctions")
    require("../GSE/API/CharacterFunctions")
    require("../GSE/API/Storage")
    saved.SeedDeltaFork = GSE.SeedDeltaFork
    require("../GSE/API/SequenceDelta")

    GSE.ComputeSequenceDependencies = function() end
    GSE.SnapshotDependentMacros = function() end
    GSE.SanitizeSequenceEditorMarkup = function() return false end
    GSE.EnsureSequenceLoaded = function() end
    if not GSE.SendMessage then GSE.SendMessage = function() end end
    _G.GetServerTime = _G.GetServerTime or function() return 1700000000 end
    require("../GSE/Utils/Utils")

    -- The sealed blob decodes to its body; anything else decodes as the mock does.
    saved.DecodeMessage = GSE.DecodeMessage
    GSE.DecodeMessage = function(data)
      if data == SEALED then return true, {"FROST", sealedBody(pidOnBlob)} end
      return saved.DecodeMessage(data)
    end
    -- CBOR and Base64 stand-ins: a delta is kept by a token, as a string.
    saved.C_EncodingUtil = _G.C_EncodingUtil
    _G.C_EncodingUtil = {
      SerializeCBOR = function(t) blobs[#blobs + 1] = t; return "cbor#" .. #blobs end,
      EncodeBase64 = function(s) return s end,
      DecodeBase64 = function(s) return s end,
      DeserializeCBOR = function(s) return blobs[tonumber(s:match("^cbor#(%d+)$"))] end,
    }
  end)

  teardown(function()
    GSE.DecodeMessage = saved.DecodeMessage
    GSE.SeedDeltaFork = saved.SeedDeltaFork
    _G.C_EncodingUtil = saved.C_EncodingUtil
  end)

  before_each(function()
    blobs = {}
    pidOnBlob = true
    GSE.GSEStore = nil; GSE.LoadStore()
    GSE.GSERepackQueue = {}
    GSE.GSEDeltas = {}
    GSE.Library = {[1] = {}}
    GSE.Print = function() end
    GSE.PrintDebugMessage = function() end
  end)

  -- Installed sealed, loaded into the Library as the load path does.
  local function install()
    GSE.PutSequenceBody(1, "id-frost", "FROST", SEALED)
    GSE.Library[1]["id-frost"] = sealedBody(pidOnBlob)
    return GSE.Library[1]["id-frost"]
  end
  local function incoming(macro)
    return {MetaData = {Name = "FROST", Default = 1, SpecID = 1, noExport = true, PlatformID = "pid-frost"},
      Versions = {version(macro)}}
  end
  -- What the Editor shows when the sequence is clicked: the stored body, with
  -- its delta fork applied (GSE.GUILoadEditor).
  local function reopen()
    local env = GSE.SequenceEnvelope("id-frost", 1)
    local _, decoded = GSE.DecodeMessage(env.Body)
    return GSE.ApplyStoredDeltaFork(decoded[2], env.Body) or decoded[2], env.Body
  end
  local function macros(sequence)
    local out = {}
    for i, v in ipairs(sequence.Versions) do out[i] = v.Actions[1].macro end
    return out
  end

  it("keeps the merged versions when the sequence is opened again", function()
    install()
    GSE.OOCPerformMergeAction("MERGE", 1, "id-frost", incoming("/cast Ice Lance"))
    local shown, body = reopen()
    assert.are.same({"/cast Frostbolt", "/cast Ice Lance"}, macros(shown))
    assert.are.equal(SEALED, body, "the sealed body is never rewritten")
    assert.is_nil(GSE.GSERepackQueue["sequence:1:FROST"], "nothing left for the Companion")
  end)

  it("keeps an earlier edit and adds the merge on top of it", function()
    local stored = install()
    stored.Versions[1].Actions[1].macro = "/cast Frostbolt(edited)"
    assert.is_true(GSE.SeedDeltaFork(SEALED, stored, "sequence"))
    GSE.OOCPerformMergeAction("MERGE", 1, "id-frost", incoming("/cast Ice Lance"))
    assert.are.same({"/cast Frostbolt(edited)", "/cast Ice Lance"}, macros((reopen())))
  end)

  it("still asks the Companion when there is no PlatformID to keep a fork by", function()
    pidOnBlob = false
    install()
    local merging = incoming("/cast Ice Lance")
    merging.MetaData.PlatformID = nil
    GSE.OOCPerformMergeAction("MERGE", 1, "id-frost", merging)
    assert.are.equal("merge-needs-repack", GSE.GSERepackQueue["sequence:1:FROST"].reason)
    assert.are.equal(SEALED, (select(2, reopen())))
  end)

  -- #2336: the author renamed a sequence, then sent it again: same PlatformID,
  -- new name. The sealed copy used to wait in a table under its new name while
  -- Replace looked under the stored one, missed it, and left the old body.
  -- It now travels on the body the import hands over.
  local function importRenamed()
    local RENAMED = "!GSE3!+1RENAMEDBLOBSTANDIN"
    local decode, add = GSE.DecodeMessage, GSE.AddSequenceToCollection
    local handed
    GSE.DecodeMessage = function(data)
      if data == RENAMED then return true, {"FROST-ST", sealedBody()} end
      return decode(data)
    end
    GSE.AddSequenceToCollection = function(_, body) handed = body end
    GSE.PutSequenceBody(1, "pid-frost", "FROST", SEALED)
    local result = GSE.ImportSerialisedSequence(RENAMED)
    GSE.DecodeMessage, GSE.AddSequenceToCollection = decode, add
    assert.are.equal("review", result)
    return handed, RENAMED
  end

  it("Replace stores the sealed copy of a sequence its author renamed", function()
    local body, RENAMED = importRenamed()
    GSE.OOCPerformMergeAction("REPLACE", 1, "pid-frost", body)
    local env = GSE.SequenceEnvelope("pid-frost", 1)
    assert.are.equal(RENAMED, env.Body)
    assert.are.equal("FROST", env.Name, "the label it already had")
    assert.is_nil(next(GSE.GSERepackQueue), "nothing left for the Companion")
    assert.is_nil(GSE.Library[1]["pid-frost"].SealedImport, "not kept on the sequence")
  end)

  it("Merge does not store the incoming sealed copy, or keep it on the sequence", function()
    local body = importRenamed()
    GSE.Library[1]["pid-frost"] = sealedBody()
    GSE.OOCPerformMergeAction("MERGE", 1, "pid-frost", body)
    assert.are.equal(SEALED, GSE.SequenceEnvelope("pid-frost", 1).Body)
    assert.is_nil(body.SealedImport)
    assert.is_nil(GSE.Library[1]["pid-frost"].SealedImport)
  end)
end)
