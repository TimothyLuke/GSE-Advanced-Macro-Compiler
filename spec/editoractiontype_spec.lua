-- The Type row on an Action block (Macro, Spell, Item, Pet, Toy).
--
-- Picking a type on a block with nothing typed writes that type with an empty
-- text ("") and redraws. The redraw reads the type back through
-- inferActionType (GSE_GUI/Editor.lua, in GSE.CreateSpellEditBox). It drew an
-- empty spell block as a macro, so on an empty block Spell went straight back
-- to Macro and could not be picked (Larry, 2026-12-05). A spell block that
-- never had a spell at all (nil) is still drawn as a macro.
--
-- Editor.lua cannot be loaded here, so this lifts the function out of its text.
describe("the type an Action block is drawn as", function()
  local fh = assert(io.open("GSE_GUI/Editor.lua", "r"))
  local src = fh:read("*a"):gsub("\r\n", "\n"):gsub("\r", "\n")
  fh:close()
  local s = assert(src:find("local function inferActionType(targetAction)", 1, true), "inferActionType not found")
  local e = assert(src:find("local inferredType = inferActionType(storedAction)", s, true))
  local code = src:sub(s, e - 1) .. "\nreturn inferActionType\n"

  local env = { GSE = { isEmpty = function(v) return v == nil or v == "" end } }
  local chunk
  if loadstring then
    chunk = assert(loadstring(code, "inferActionType"))
    setfenv(chunk, env)
  else
    chunk = assert(load(code, "inferActionType", "t", env))
  end
  local infer = chunk()

  it("keeps Spell when it was just picked on a block with nothing typed", function()
    assert.are.equal("spell", infer({ type = "spell", spell = "" }))
  end)

  it("keeps the other types picked on an empty block too", function()
    assert.are.equal("item", infer({ type = "item", item = "" }))
    assert.are.equal("pet", infer({ type = "pet", action = "" }))
    assert.are.equal("toy", infer({ type = "toy", toy = "" }))
    assert.are.equal("macro", infer({ type = "macro", macro = "" }))
  end)

  it("draws a spell block that never had a spell as a macro", function()
    assert.are.equal("macro", infer({ type = "spell" }))
  end)

  it("keeps a spell block that has its spell", function()
    assert.are.equal("spell", infer({ type = "spell", spell = "Wrath" }))
  end)

  it("works the type out from the field that is filled when none is saved", function()
    assert.are.equal("macro", infer({ macro = "/cast Wrath" }))
    assert.are.equal("item", infer({ item = "Healthstone" }))
    assert.are.equal("pet", infer({ action = "Claw" }))
    assert.are.equal("toy", infer({ toy = "Hearthstone" }))
    assert.are.equal("spell", infer({ spell = "Wrath" }))
    assert.are.equal("macro", infer({}))
  end)
end)
