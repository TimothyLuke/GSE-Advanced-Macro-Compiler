-- A plugin pack's update, merged into what is already installed (#2296).
--
-- A pack registers with GSE.RegisterAddon, and GSE imports its sequences the
-- first time it sees the pack and whenever the pack's version changes. A
-- sequence that is installed already is merged unless the player picks
-- something else. Three things went wrong:
--
--   * Merge added every incoming version, also one identical to a version the
--     sequence had, so each pack update left another copy.
--   * Merge left the default on the oldest version, so the button kept playing
--     what the update was meant to replace. The update's versions are on top
--     now, in the update's order, with its default the default; what it left
--     behind follows, named "Old-...".
--   * A pack that gives no version was "first seen" at every login, and
--     imported all its sequences again each time.
--
-- Run: busted spec/pluginmerge_spec.lua   /   lua5.1 spec/run51.lua
describe("a plugin pack's update", function()
  local printed

  setup(function()
    require("../spec/mockGSE")
    require("../GSE/API/Statics")
    require("../GSE/API/InitialOptions")
    require("../GSE/API/StringFunctions")
    require("../GSE/API/CharacterFunctions")
    require("../GSE/API/Storage")

    GSE.ComputeSequenceDependencies = function() end
    GSE.SnapshotDependentMacros = function() end
    GSE.SanitizeSequenceEditorMarkup = function() return false end
    GSE.EncodeMessage = GSE.EncodeMessage or function(t) return "!GSE3!" .. tostring(t[1]) end
    GSE.IsProtectedAtRest = GSE.IsProtectedAtRest or function() return false end
    if not GSE.SendMessage then GSE.SendMessage = function() end end
    _G.GetServerTime = _G.GetServerTime or function() return 1700000000 end
    require("../GSE_Utils/Utils")

    -- Plugins.lua ends by putting its three-function proxy in the global GSE.
    -- The rest of the suite needs the real table back there.
    local real = GSE
    require("../GSE/API/Plugins")
    rawset(_G, "GSE", real)
  end)

  before_each(function()
    _G.GSEStore = nil; GSE.LoadStore()
    _G.GSERepackQueue = {}
    GSE.Library = {[1] = {}}
    GSE.PendingSealedImports = nil
    printed = {}
    GSE.Print = function(message) printed[#printed + 1] = message end
    GSE.PrintDebugMessage = function() end
  end)

  local function version(macro) return {Actions = {{Type = "Action", type = "macro", macro = macro}}} end
  local function sequence(default, ...)
    return {MetaData = {Name = "FROST", Default = default, SpecID = 1}, Versions = {...}}
  end
  -- Installed as the pack first shipped it: one version, the default.
  local function install(...)
    GSE.PutSequenceBody(1, "id-frost", "FROST", "!GSE3!FROST")
    GSE.Library[1]["id-frost"] = sequence(1, ...)
    return GSE.Library[1]["id-frost"]
  end
  local function merge(incoming) GSE.OOCPerformMergeAction("MERGE", 1, "id-frost", incoming) end
  local function said(text)
    for _, message in ipairs(printed) do
      if tostring(message):find(text, 1, true) then return true end
    end
    return false
  end

  describe("merged into the installed sequence", function()
    it("adds nothing when the sequence has not changed", function()
      local stored = install(version("/cast Frostbolt"))
      merge(sequence(1, version("/cast Frostbolt")))
      assert.are.equal(1, #stored.Versions)
      assert.are.equal(1, stored.MetaData.Default)
      assert.is_true(said("No changes were made to FROST"))
      assert.is_false(said("Extra Sequence Versions"))
    end)

    -- WoW Forever, 2026-12-05: SLG-DRD-LVL-BAL-ST imported, /reload, imported
    -- again with Merge -- and it gained a second copy. On disk the stored
    -- version was the imported one to the letter; in memory GSE had since
    -- given every block its icon.
    it("adds nothing when the stored version differs only in what GSE itself adds", function()
      local stored = install({Actions = {
        {Type = "Action", type = "macro", macro = "/cast Frostbolt", Icon = 135846},
        {Type = "Action", type = "macro", macro = "/cast Ice Lance", Icon = 135844, IconUserSelected = true},
        {Type = "If", Variable = "=true", [1] = {{Type = "Action", type = "macro", macro = "/cast Blizzard", Icon = 135857}}, [2] = {}},
      }})
      merge(sequence(1, {Actions = {
        {Type = "Action", type = "macro", macro = "/cast Frostbolt"},
        {Type = "Action", type = "macro", macro = "#showtooltip Ice Lance\n/cast Ice Lance"},
        {Type = "If", Variable = "=true", [1] = {{Type = "Action", type = "macro", macro = "/cast Blizzard"}}},
      }}))
      assert.are.equal(1, #stored.Versions)
      assert.is_true(said("No changes were made to FROST"))
    end)

    -- A version in use is compiled, and a version saved in the Editor has
    -- been through its blocks: both gain fields that hold nothing.
    it("adds nothing when the stored version differs only in fields that hold nothing", function()
      local stored = install({
        InbuiltVariables = {Combat = false},
        Actions = {{Type = "Action", type = "macro", macro = "/cast Frostbolt", unit = ""}},
      })
      merge(sequence(1, version("/cast Frostbolt")))
      assert.are.equal(1, #stored.Versions)
      assert.is_true(said("No changes were made to FROST"))
    end)

    it("still tells a field that is set apart from one that is not", function()
      local stored = install({InbuiltVariables = {Combat = true}, Actions = {{Type = "Action", type = "macro", macro = "/cast Frostbolt"}}})
      merge(sequence(1, version("/cast Frostbolt")))
      assert.are.equal(2, #stored.Versions)
    end)

    it("still tells a changed line under the same icon apart", function()
      local stored = install({Actions = {{Type = "Action", type = "macro", macro = "/cast Frostbolt", Icon = 135846}}})
      merge(sequence(1, {Actions = {{Type = "Action", type = "macro", macro = "/cast [harm] Frostbolt", Icon = 135846}}}))
      assert.are.equal(2, #stored.Versions)
    end)

    it("adds a changed version and makes it the default", function()
      local stored = install(version("/cast Frostbolt"))
      merge(sequence(1, version("/cast Ice Lance")))
      assert.are.equal(2, #stored.Versions)
      assert.are.equal(1, stored.MetaData.Default, "the button plays what the update brought")
      assert.are.equal("/cast Ice Lance", stored.Versions[1].Actions[1].macro, "the update is version 1")
      assert.are.equal("/cast Frostbolt", stored.Versions[2].Actions[1].macro, "what was here moved down")
      assert.is_true(said("Extra Sequence Versions of FROST have been added."))
    end)

    describe("names the versions the update left behind", function()
      local function labelled(label, macro)
        local v = version(macro)
        v.Label = label
        return v
      end

      it("with Old- in front", function()
        local stored = install(labelled("Burst", "/cast Frostbolt"))
        merge(sequence(1, labelled("Burst", "/cast Ice Lance")))
        assert.are.equal("Burst", stored.Versions[1].Label, "the update keeps its own name")
        assert.are.equal("Old-Burst", stored.Versions[2].Label)
      end)

      it("by where an unnamed version was", function()
        local stored = install(version("/cast Frostbolt"), version("/cast Blizzard"))
        merge(sequence(1, version("/cast Ice Lance")))
        assert.is_nil(stored.Versions[1].Label)
        assert.are.equal("Old-Default", stored.Versions[2].Label, "it was version 1")
        assert.are.equal("Old-Version 2", stored.Versions[3].Label, "it was version 2")
      end)

      it("as unnamed when its name is not text", function()
        local stored = install(labelled(7, "/cast Frostbolt"))
        merge(sequence(1, version("/cast Ice Lance")))
        assert.are.equal("Old-Default", stored.Versions[2].Label)
      end)

      it("but not a version the update still brings", function()
        local stored = install(labelled("Single", "/cast Frostbolt"), labelled("Area", "/cast Blizzard"))
        merge(sequence(1, labelled("Single", "/cast Ice Lance"), labelled("Area", "/cast Blizzard")))
        assert.are.equal("Single", stored.Versions[1].Label)
        assert.are.equal("Area", stored.Versions[2].Label)
        assert.are.equal("Old-Single", stored.Versions[3].Label)
      end)

      it("once, however many updates follow", function()
        local stored = install(labelled("Burst", "/cast Frostbolt"))
        merge(sequence(1, labelled("Burst", "/cast Ice Lance")))
        merge(sequence(1, labelled("Burst", "/cast Blizzard")))
        assert.are.equal(3, #stored.Versions)
        assert.are.equal("Burst", stored.Versions[1].Label)
        assert.are.equal("Old-Burst", stored.Versions[2].Label)
        assert.are.equal("Old-Burst", stored.Versions[3].Label)
        assert.are.equal("/cast Blizzard", stored.Versions[1].Actions[1].macro)
      end)

      it("and not at all when the update changed nothing", function()
        local stored = install(labelled("Burst", "/cast Frostbolt"), labelled("Mine", "/cast Blizzard"))
        merge(sequence(1, labelled("Burst", "/cast Frostbolt")))
        assert.are.equal("Burst", stored.Versions[1].Label)
        assert.are.equal("Mine", stored.Versions[2].Label)
      end)
    end)

    describe("with a context that names a version", function()
      local function plays(stored, context) return stored.Versions[stored.MetaData[context]].Actions[1].macro end

      it("moves it from a replaced version to the update's version of that number", function()
        local stored = install(version("/cast Frostbolt"), version("/cast Blizzard"))
        stored.MetaData.Party, stored.MetaData.Raid = 1, 2
        merge(sequence(1, version("/cast Ice Lance"), version("/cast Cone of Cold")))
        assert.are.equal("/cast Ice Lance", plays(stored, "Party"))
        assert.are.equal("/cast Cone of Cold", plays(stored, "Raid"))
      end)

      it("keeps it on a version the update has no version of that number for", function()
        -- Version 2 is the player's own; the update has one version.
        local stored = install(version("/cast Frostbolt"), version("/cast Blizzard"))
        stored.MetaData.Raid = 2
        merge(sequence(1, version("/cast Ice Lance")))
        assert.are.equal("/cast Blizzard", plays(stored, "Raid"))
        assert.are.equal(3, stored.MetaData.Raid)
      end)

      it("keeps it on a version the update still brings, wherever that is now", function()
        local stored = install(version("/cast Frostbolt"), version("/cast Blizzard"))
        stored.MetaData.Raid = 2
        merge(sequence(1, version("/cast Blizzard"), version("/cast Ice Lance")))
        assert.are.equal("/cast Blizzard", plays(stored, "Raid"))
        assert.are.equal(1, stored.MetaData.Raid)
      end)
    end)

    it("does not pile up when the same update is merged again", function()
      local stored = install(version("/cast Frostbolt"))
      merge(sequence(1, version("/cast Ice Lance")))
      merge(sequence(1, version("/cast Ice Lance")))
      merge(sequence(1, version("/cast Ice Lance")))
      assert.are.equal(2, #stored.Versions)
      assert.are.equal(1, stored.MetaData.Default)
      assert.are.equal("/cast Ice Lance", stored.Versions[1].Actions[1].macro)
    end)

    it("follows the incoming default when only another version changed", function()
      -- The pack ships a default and an alternative; the update changed the
      -- alternative. The default it names is version 1, which is here already.
      local stored = install(version("/cast Frostbolt"), version("/cast Blizzard"))
      stored.MetaData.Default = 2
      merge(sequence(1, version("/cast Frostbolt"), version("/cast Cone of Cold")))
      assert.are.equal(3, #stored.Versions)
      assert.are.equal(1, stored.MetaData.Default)
      assert.are.equal("/cast Frostbolt", stored.Versions[1].Actions[1].macro)
      assert.are.equal("/cast Cone of Cold", stored.Versions[2].Actions[1].macro, "the update's second version")
      assert.are.equal("/cast Blizzard", stored.Versions[3].Actions[1].macro, "what the update left behind")
    end)

    it("puts the update's versions on top in the update's order, its default the default", function()
      local stored = install(version("/cast Frostbolt"), version("/cast Blizzard"))
      merge(sequence(2, version("/cast Frostbolt"), version("/cast Cone of Cold")))
      assert.are.equal(3, #stored.Versions)
      assert.are.equal("/cast Frostbolt", stored.Versions[1].Actions[1].macro)
      assert.are.equal("/cast Cone of Cold", stored.Versions[2].Actions[1].macro)
      assert.are.equal("/cast Blizzard", stored.Versions[3].Actions[1].macro)
      assert.are.equal(2, stored.MetaData.Default)
    end)

    it("puts several new versions on top, the old ones under them", function()
      local stored = install(version("/cast Frostbolt"), version("/cast Blizzard"))
      stored.MetaData.Raid = 2
      merge(sequence(1, version("/cast Ice Lance"), version("/cast Cone of Cold")))
      assert.are.equal(4, #stored.Versions)
      assert.are.equal("/cast Ice Lance", stored.Versions[1].Actions[1].macro)
      assert.are.equal("/cast Cone of Cold", stored.Versions[2].Actions[1].macro)
      assert.are.equal("/cast Frostbolt", stored.Versions[3].Actions[1].macro)
      assert.are.equal("/cast Blizzard", stored.Versions[4].Actions[1].macro)
      assert.are.equal(1, stored.MetaData.Default)
      assert.are.equal(2, stored.MetaData.Raid, "Raid plays the update's version 2")
    end)

    it("takes an update that names no default as running its first version", function()
      local stored = install(version("/cast Blizzard"))
      merge(sequence(nil, version("/cast Frostbolt"), version("/cast Ice Lance"), version("/cast Blizzard")))
      assert.are.equal(3, #stored.Versions)
      assert.are.equal(1, stored.MetaData.Default)
      assert.are.equal("/cast Frostbolt", stored.Versions[1].Actions[1].macro)
      assert.are.equal("/cast Ice Lance", stored.Versions[2].Actions[1].macro)
      assert.are.equal("/cast Blizzard", stored.Versions[3].Actions[1].macro)
    end)
  end)

  -- The Editor asks this of its working copy and what it loaded: the same
  -- means nothing is unsaved. An icon the player picked is an edit, so here
  -- the icons count.
  describe("compared for the Editor", function()
    it("is the same with only fields that hold nothing between them", function()
      local a = sequence(1, {Actions = {{Type = "If", Variable = "=true", [1] = {}, [2] = {}}}})
      local b = sequence(1, {Actions = {{Type = "If", Variable = "=true", [1] = {}}}, InbuiltVariables = {Combat = false}})
      assert.is_true(GSE.SameSequenceContent(a, b))
    end)

    it("is not the same once an icon is picked", function()
      local a = sequence(1, {Actions = {{Type = "Action", type = "macro", macro = "/cast Frostbolt"}}})
      local b = sequence(1, {Actions = {{Type = "Action", type = "macro", macro = "/cast Frostbolt", Icon = 135846, IconUserSelected = true}}})
      assert.is_false(GSE.SameSequenceContent(a, b))
    end)

    it("is not the same once a #showtooltip line is edited", function()
      local a = sequence(1, version("#showtooltip Frostbolt\n/cast Frostbolt"))
      local b = sequence(1, version("/cast Frostbolt"))
      assert.is_false(GSE.SameSequenceContent(a, b))
    end)

    it("is not the same once the default is moved or a version is added", function()
      assert.is_false(GSE.SameSequenceContent(sequence(1, version("/cast A"), version("/cast B")), sequence(2, version("/cast A"), version("/cast B"))))
      assert.is_false(GSE.SameSequenceContent(sequence(1, version("/cast A")), sequence(1, version("/cast A"), version("/cast B"))))
    end)
  end)

  describe("registered with GSE.RegisterAddon", function()
    local imports
    before_each(function()
      _G.GSEOptions = _G.GSEOptions or {}
      GSEOptions.AddInPacks = nil
      GSE.AddInPacks = nil
      imports = 0
      GSE.LoadPluginSequences = function() imports = imports + 1 end
    end)
    local function register(packVersion)
      return GSE.RegisterAddon("SOL Pack", packVersion, {"FROST"}, {FROST = "!GSE3!FROST"})
    end

    it("imports a pack the first time it is seen", function()
      assert.is_true(register("1.0"))
      assert.are.equal(1, imports)
    end)

    it("does not import again while the version is the same", function()
      register("1.0")
      assert.is_false(register("1.0"))
      assert.are.equal(1, imports)
    end)

    it("imports again when the version changes", function()
      register("1.0")
      assert.is_true(register("1.1"))
      assert.are.equal(2, imports)
      assert.are.equal("1.1", GSEOptions.AddInPacks["SOL Pack"].Version)
    end)

    it("imports a pack that gives no version once, not at every login", function()
      assert.is_true(register(nil))
      assert.is_false(register(nil))
      assert.is_false(register(""))
      assert.are.equal(1, imports)
    end)

    it("stops the every-login import for a pack already stored with no version", function()
      -- What such a pack left behind before: registered, version never stored.
      GSEOptions.AddInPacks = {["SOL Pack"] = {Name = "SOL Pack"}}
      assert.is_false(register(nil))
      assert.are.equal(0, imports)
    end)

    it("imports when a pack that had no version starts giving one", function()
      register(nil)
      assert.is_true(register("1.0"))
      assert.are.equal(2, imports)
    end)
  end)
end)
