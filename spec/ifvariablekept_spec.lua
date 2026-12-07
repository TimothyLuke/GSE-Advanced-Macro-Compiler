-- An If block's condition is Lua, not chat text.
--
-- GSE.UnEscapeTable removes WoW text markup from every string of a sequence,
-- in place: colour codes, links, textures, and "{...}" for raid target icons.
-- A condition that holds a table lost it -- "ipairs({1978, 13549})" came back
-- as "ipairs()" -- and the If then took its False branch every time. The
-- import compare window, Raw Edit, an Embed and the Export window all run it.
--
-- Run: busted spec/ifvariablekept_spec.lua   /   lua5.1 spec/run51.lua
describe("removing text markup from a sequence", function()
  local CONDITION = "=(function()\n    for _, id in ipairs({1978, 13549}) do\n"
    .. "        if C_SpellBook.IsSpellInSpellBook(id) then return true end\n"
    .. "    end\n    return false\nend)()"

  setup(function()
    require("../spec/mockGSE")
    require("../GSE/API/Statics")
    require("../GSE/API/StringFunctions")
  end)

  local function version()
    return {
      Actions = {
        {
          Type = "If",
          Variable = CONDITION,
          [1] = {{Type = "Action", macro = "/s {star} |cffff0000Kill|r"}},
          [2] = {},
        },
      },
    }
  end

  it("leaves an If block's condition as it was written", function()
    local v = GSE.UnEscapeTable(version())
    assert.equals(CONDITION, v.Actions[1].Variable)
  end)

  it("leaves it alone on a nested If too", function()
    local v = version()
    v.Actions[1][1][2] = {Type = "If", Variable = CONDITION, [1] = {}, [2] = {}}
    GSE.UnEscapeTable(v)
    assert.equals(CONDITION, v.Actions[1][1][2].Variable)
  end)

  it("still removes markup everywhere else", function()
    local v = GSE.UnEscapeTable(version())
    assert.equals("/s  Kill", v.Actions[1][1][1].macro)
  end)

  it("still removes it from a Variable that is not an If block's", function()
    local t = GSE.UnEscapeTable({Type = "Action", Variable = "|cffff0000x|r {star}"})
    assert.equals("x ", t.Variable)
  end)
end)
