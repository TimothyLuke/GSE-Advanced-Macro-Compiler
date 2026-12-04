-- An If block's check is run once, when the sequence compiles, and picks the
-- branch that is compiled in. A check that errors takes the False branch.
--
-- WoW's C_SpellBook.IsSpellInSpellBook takes a spell ID and errors on a name
-- (WoW Forever, 2026-12-04, a level 10 hunter who knows Serpent Sting: "bad
-- argument #1 to '?' ... Usage: local isInSpellBook =
-- C_SpellBook.IsSpellInSpellBook(spellID [, spellBank, includeOverrides])").
-- So =C_SpellBook.IsSpellInSpellBook("Serpent Sting") was false for every
-- spell, said nothing, and the sequence started on its third block. Inside a
-- check that function now takes a name too, and a check that errors says so.
--
-- Run: busted spec/ifblockcheck_spec.lua   /   lua5.1 spec/run51.lua
describe("an If block's check", function()
  local Statics
  local printed
  local SERPENT_STING, AIMED_SHOT = 13549, 19434

  setup(function()
    require("../spec/mockGSE")
    require("../GSE/API/Statics")
    require("../GSE/API/InitialOptions")
    require("../GSE/API/StringFunctions")
    require("../GSE/API/CharacterFunctions")
    require("../GSE/API/Storage")
    require("../GSE/API/translator")
    Statics = GSE.Static
    GSE.GetGCD = function() return 1.5 end
    GSE.GetClickRate = function() return 100 end
    GSE.GetSpellId = function() return nil end
  end)

  before_each(function()
    printed = {}
    GSE.Print = function(message, title) printed[#printed + 1] = { message = message, title = title } end
    -- Debug output goes through GSE.Print in the mock; it is not chat.
    GSE.PrintDebugMessage = function() end
    -- The client: it has the spell a character knows by name (the rank
    -- known), and nothing for a name not learned yet.
    GSE.GetSpellInfo = function(spell)
      if spell == "Serpent Sting" or spell == SERPENT_STING then return { spellID = SERPENT_STING } end
      return nil
    end
    -- WoW's own: a spell ID only, an error for anything else.
    C_SpellBook.IsSpellInSpellBook = function(spellID)
      if type(spellID) ~= "number" then
        error("bad argument #1 to '?' (Usage: local isInSpellBook = C_SpellBook.IsSpellInSpellBook(spellID))")
      end
      return spellID == SERPENT_STING
    end
  end)

  local function A(macro) return { Type = Statics.Actions.Action, type = "macro", macro = macro } end

  -- The macro text of what an If compiles to: its True branch "yes", its
  -- False branch "no".
  local function branch(check)
    local compiled = GSE.processAction({
      Type = Statics.Actions.Loop, StepFunction = Statics.Sequential, Repeat = 1,
      { Type = Statics.Actions.If, Variable = check, [1] = { A("yes") }, [2] = { A("no") } },
    }, {}, nil)
    local out = {}
    for _, v in ipairs(GSE.FlattenTable(compiled) or {}) do out[#out + 1] = v.macrotext or v.macro end
    return table.concat(out, ",")
  end

  it("takes a spell's name in C_SpellBook.IsSpellInSpellBook", function()
    assert.are.equal("yes", branch('=C_SpellBook.IsSpellInSpellBook("Serpent Sting")'), "a spell the character knows")
    assert.are.equal("no", branch('=C_SpellBook.IsSpellInSpellBook("Aimed Shot")'), "a spell not learned yet")
    assert.are.same({}, printed, "neither is an error")
  end)

  it("still takes a spell ID, as a number or as text, and hands the other arguments on", function()
    assert.are.equal("yes", branch("=C_SpellBook.IsSpellInSpellBook(" .. SERPENT_STING .. ")"))
    assert.are.equal("yes", branch('=C_SpellBook.IsSpellInSpellBook("' .. SERPENT_STING .. '")'))
    assert.are.equal("no", branch("=C_SpellBook.IsSpellInSpellBook(" .. AIMED_SHOT .. ")"))
    local got
    C_SpellBook.IsSpellInSpellBook = function(...) got = { ... } return true end
    assert.are.equal("yes", branch('=C_SpellBook.IsSpellInSpellBook("Serpent Sting", 1, false)'))
    assert.are.same({ SERPENT_STING, 1, false }, got)
  end)

  it("leaves the rest of C_SpellBook, and WoW's own function, as they are", function()
    C_SpellBook.Marker = function() return true end
    assert.are.equal("yes", branch("=C_SpellBook.Marker()"), "another function of C_SpellBook")
    assert.is_false(pcall(C_SpellBook.IsSpellInSpellBook, "Serpent Sting"), "WoW's own still takes an ID only")
    C_SpellBook.Marker = nil
  end)

  it("says in chat when a check errors, once for each check and error", function()
    assert.are.equal("no", branch("=NoSuchFunction()"), "an error is the False branch")
    assert.are.equal(1, #printed)
    assert.are.equal("Sequence Compile Error", printed[1].title)
    assert.truthy(printed[1].message:find("NoSuchFunction()", 1, true), "names the check")
    assert.truthy(printed[1].message:find("False branch", 1, true))
    assert.truthy(printed[1].message:find("attempt to call", 1, true), "and the error")
    -- Sequences recompile often: the same failure is said once.
    assert.are.equal("no", branch("=NoSuchFunction()"))
    assert.are.equal(1, #printed)
    assert.are.equal("no", branch("=AnotherMissing()"))
    assert.are.equal(2, #printed, "another check is said")
  end)

  it("says a check that is not Lua too, and nothing for one that is only false", function()
    assert.are.equal("no", branch("=this is not lua"))
    assert.are.equal(1, #printed)
    assert.are.equal("no", branch("=false"))
    assert.are.equal("yes", branch("=true"))
    assert.are.equal(1, #printed)
  end)
end)
