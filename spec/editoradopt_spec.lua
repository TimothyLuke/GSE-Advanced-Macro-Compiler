-- The sequence open in the Editor, changed somewhere else (#2296).
--
-- The Editor works on its own copy of a sequence. A merge of an import adds a
-- version to the stored sequence and moves its default, and the Editor kept
-- its old copy: the tree showed the added version, a click on it went back to
-- Configuration, and Configuration showed the old default -- until a /reload
-- (WoW Forever, 2026-12-05, SLG-DRD-LVL-BAL-ST).
--
-- With nothing unsaved the Editor now loads the stored sequence again and
-- draws the open page from it. With something unsaved it keeps its copy and
-- says the view is behind, as it did.
--
-- The Editor's files cannot be loaded here, so this lifts the function out of
-- the shipped file and runs it -- change it there and this fails.
--
-- Run: busted spec/editoradopt_spec.lua   /   lua5.1 spec/run51.lua
local function source(path)
    local fh = assert(io.open(path, "r"), "cannot open " .. path)
    local src = fh:read("*a")
    fh:close()
    return (src:gsub("\r\n", "\n"):gsub("\r", "\n"))
end

local tree = source("GSE_GUI/Editor_Tree.lua")
local block = tree:match("\n(function GSE%.GUI%.AdoptRemoteSequence.-\nend)\n")
assert(block, "GSE.GUI.AdoptRemoteSequence not found in Editor_Tree.lua")

describe("the open sequence, changed somewhere else", function()
    local fake, loaded, selected, timers

    before_each(function()
        loaded, selected, timers = {}, {}, {}
        fake = {GUI = {}}
        fake.SameSequenceContent = function(a, b) return a.text == b.text end
        fake.SequenceEnvelope = function(id, classid) return (id == "id-frost" and classid == 1) and {} or nil end
        fake.GUILoadEditor = function(_, key) loaded[#loaded + 1] = key end
        fake.GUI.SelectEditorTreePath = function(_, path) selected[#selected + 1] = path end
        local env = setmetatable({
            GSE = fake,
            C_Timer = {After = function(_, fn) timers[#timers + 1] = fn end},
        }, {__index = _G})
        setfenv(assert(loadstring(block)), env)()
    end)

    local function editor(page)
        return {
            ClassID = 1, OrigClassID = 1, SequenceID = "id-frost",
            Sequence = {text = "as loaded"}, LoadedSequence = {text = "as loaded"},
            treeContainer = {status = {selected = page or "Sequences\0011\0011,62,id-frost\001config"}},
        }
    end
    local function runTimers() for _, fn in ipairs(timers) do fn() end end

    it("loads the stored sequence again when nothing is unsaved", function()
        local frame = editor()
        assert.is_true(fake.GUI.AdoptRemoteSequence(frame))
        assert.are.same({"1,0,id-frost"}, loaded)
    end)

    it("draws the open page again, after the tree is rebuilt", function()
        local frame = editor("Sequences\0011\0011,62,id-frost\0012")
        fake.GUI.AdoptRemoteSequence(frame)
        assert.are.same({}, selected, "not before the caller has rebuilt the tree")
        runTimers()
        assert.are.same({"Sequences\0011\0011,62,id-frost\0012"}, selected)
    end)

    it("keeps the working copy when something is unsaved", function()
        local frame = editor()
        frame.Sequence.text = "edited"
        assert.is_false(fake.GUI.AdoptRemoteSequence(frame))
        runTimers()
        assert.are.same({}, loaded)
        assert.are.same({}, selected)
    end)

    it("keeps the working copy when the page in the pane is not this sequence's", function()
        -- The page holds the tables of the copy that would be replaced.
        local frame = editor("VARIABLES\001SomeVariable")
        assert.is_false(fake.GUI.AdoptRemoteSequence(frame))
        assert.are.same({}, loaded)
    end)

    it("keeps the working copy of a sequence that was never loaded from the store", function()
        local frame = editor()
        frame.LoadedSequence = nil
        assert.is_false(fake.GUI.AdoptRemoteSequence(frame))
        assert.are.same({}, loaded)
    end)

    it("keeps the working copy when the sequence is no longer stored under its class", function()
        local frame = editor()
        frame.OrigClassID = 2
        assert.is_false(fake.GUI.AdoptRemoteSequence(frame))
        assert.are.same({}, loaded)
    end)

    describe("is wired into the Editor", function()
        local editorSrc = source("GSE_GUI/Editor.lua")

        it("remembers what it loaded", function()
            local loader = editorSrc:match("\nfunction GSE%.GUILoadEditor.-\nend\n")
            assert.is_truthy(loader:find("editor.LoadedSequence = GSE.CloneSequence(sequence)", 1, true))
        end)

        it("tries the reload before it says the view is behind", function()
            local handler = editorSrc:match("function editframe:remoteSequenceUpdated.-\n    end\n")
            local adopt = handler:find("elseif not GSE.GUI.AdoptRemoteSequence(editframe) then", 1, true)
            local behind = handler:find("This view is now behind the current sequence", 1, true)
            assert.is_truthy(adopt)
            assert.is_true(adopt < behind)
        end)

        it("takes its own save as what is loaded", function()
            local handler = editorSrc:match("function editframe:remoteSequenceUpdated.-\n    end\n")
            local _, count = handler:gsub("editframe%.LoadedSequence = GSE%.CloneSequence%(editframe%.Sequence%)", "")
            assert.are.equal(2, count, "the save, and the save under a new name")
        end)
    end)
end)
