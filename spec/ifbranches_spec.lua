-- An If block with a branch left out, opened in the Editor.
--
-- An If holds its True branch at [1] and its False branch at [2]. The Editor
-- always makes both. A sequence made outside it can leave one out: the SLG
-- Sequencer writes no [2] at all when the False branch has nothing in it. The
-- compiler takes that (no False branch, nothing compiled), but drawing the
-- block went through both with ipairs and stopped the page:
--
--   GSE_GUI/Editor.lua:6509: bad argument #1 to 'ipairs' (table expected, got
--   nil)   -- WoW Forever, 2026-12-05, SLG-DRD-LVL-BAL-ST, the Starfire If
--
-- Editor.lua cannot be loaded here, so this lifts the helper out of the shipped
-- file and runs it -- change it there and this fails.
--
-- Run: busted spec/ifbranches_spec.lua   /   lua5.1 spec/run51.lua
local function editorSource()
    local fh = assert(io.open("GSE_GUI/Editor.lua", "r"), "cannot open GSE_GUI/Editor.lua")
    local src = fh:read("*a")
    fh:close()
    return (src:gsub("\r\n", "\n"):gsub("\r", "\n"))
end

local src = editorSource()
local block = src:match("(local function ensureIfBranches.-\nend)\n")
assert(block, "ensureIfBranches not found in Editor.lua")
local ensureIfBranches = assert((loadstring or load)(block .. "\nreturn ensureIfBranches"))()

describe("an If block with a branch left out", function()
    local function action(macro) return {Type = "Action", type = "macro", macro = macro} end

    it("is given an empty False branch", function()
        local block = {Type = "If", Variable = '=C_SpellBook.IsSpellInSpellBook("Starfire")', [1] = {action("/cast Starfire")}}
        ensureIfBranches(block)
        assert.are.same({}, block[2])
        assert.are.equal("/cast Starfire", block[1][1].macro, "the True branch is as it was")
    end)

    it("is given an empty True branch", function()
        local block = {Type = "If", Variable = "=true", [2] = {action("/cast Wrath")}}
        ensureIfBranches(block)
        assert.are.same({}, block[1])
        assert.are.equal("/cast Wrath", block[2][1].macro)
    end)

    it("leaves a block that has both alone", function()
        local yes, no = {action("/cast Starfire")}, {action("/cast Wrath")}
        local block = {Type = "If", Variable = "=true", [1] = yes, [2] = no}
        ensureIfBranches(block)
        assert.are.equal(yes, block[1])
        assert.are.equal(no, block[2])
    end)

    it("is done before the Editor draws either branch", function()
        local drawing = src:match("elseif action%.Type == Statics%.Actions%.If then\n(.-)elseif action%.Type == Statics%.Actions%.Embed then")
        assert(drawing, "the If block's drawing code was not found in Editor.lua")
        local ensured = drawing:find("ensureIfBranches(action)", 1, true)
        local trueLoop = drawing:find("ipairs(action[1])", 1, true)
        local falseLoop = drawing:find("ipairs(action[2])", 1, true)
        assert(ensured and trueLoop and falseLoop, "the drawing code does not have the call and both loops")
        assert.is_true(ensured < trueLoop and ensured < falseLoop)
    end)
end)
