-- WoW reports a condition it does not know ("Unknown macro option: X") as a
-- chat system message sent while SecureCmdOptionParse runs. GSE runs that
-- parser for a button's icon (GSE.UpdateIcon), so it can say which sequence
-- the message came from; the Editor's tree shows that one yellow, and its
-- version, until a compile comes back clean.
describe(
  "Unknown macro option marks its sequence",
  function()
    local onEvent, saved
    local function read(path)
      local f = assert(io.open(path, "rb"))
      local s = f:read("*a")
      f:close()
      return s
    end

    setup(
      function()
        saved = { CreateFrame = _G.CreateFrame, SecureCmdOptionParse = _G.SecureCmdOptionParse,
          ERR = _G.ERR_UNKNOWN_MACRO_OPTION_S }
        _G.ERR_UNKNOWN_MACRO_OPTION_S = "Unknown macro option: %s"
        _G.CreateFrame = function()
          return {
            RegisterEvent = function() end,
            SetScript = function(_, _, fn) onEvent = fn end,
          }
        end
        -- WoW's parser: an unknown option sends the chat message during the call.
        _G.SecureCmdOptionParse = function(options)
          local option = options:match("^%[(%w+)")
          if option == "Wrath" then onEvent(nil, "CHAT_MSG_SYSTEM", "Unknown macro option: Wrath") end
          return nil
        end
        require("../spec/mockGSE")
        require("../GSE/API/Statics")
        require("../GSE/API/InitialOptions")
        require("../GSE/API/StringFunctions")
        require("../GSE/API/Native")
      end
    )

    teardown(
      function()
        _G.CreateFrame = saved.CreateFrame
        _G.SecureCmdOptionParse = saved.SecureCmdOptionParse
        _G.ERR_UNKNOWN_MACRO_OPTION_S = saved.ERR
      end
    )

    it(
      "hands WoW's message to GSE.NoteMacroOptionError, and only for a bad option",
      function()
        local noted = {}
        local savedNote = GSE.NoteMacroOptionError
        GSE.NoteMacroOptionError = function(text, clause)
          noted[#noted + 1] = text
          noted[#noted + 1] = clause
        end
        GSE.SafeSecureCmdOptionParse("[combat] Moonfire")
        GSE.SafeSecureCmdOptionParse("[Wrath")
        GSE.NoteMacroOptionError = savedNote
        assert.same({ "Unknown macro option: Wrath", "[Wrath" }, noted)
      end
    )

    it(
      "ignores the same message when GSE is not parsing",
      function()
        local noted = 0
        local savedNote = GSE.NoteMacroOptionError
        GSE.NoteMacroOptionError = function() noted = noted + 1 end
        onEvent(nil, "CHAT_MSG_SYSTEM", "Unknown macro option: Wrath")
        GSE.SafeSecureCmdOptionParse("[combat] Moonfire")
        GSE.NoteMacroOptionError = savedNote
        assert.equals(0, noted)
      end
    )

    it(
      "is recorded for the sequence whose icon is being worked out, with the clause",
      function()
        local storage = read("GSE/API/Storage.lua")
        local update = assert(storage:match("function GSE%.UpdateIcon%(self, reseticon%).-\nend\r?\n"))
        assert.truthy(update:find("checkingSequence = gsebutton", 1, true))
        assert.truthy(storage:find("version = GSE.GetActiveSequenceVersion(checkingSequence)", 1, true))
        assert.truthy(storage:find("clause = clause,", 1, true))
      end
    )

    it(
      "stays while a compiled step still holds the clause (WoW reports it once a session)",
      function()
        local storage = read("GSE/API/Storage.lua")
        local src = assert(storage:match("(local function compiledHolds%(compiled, clause%).-\nend)\r?\n"))
        local compiledHolds = assert(loadstring(src .. "\nreturn compiledHolds"))()
        local compiled = { { type = "macro", macrotext = "/cast [Wrath\n/cast Moonfire" }, { type = "spell", spell = "Starfire" } }
        assert.is_true(compiledHolds(compiled, "[Wrath"))
        assert.is_false(compiledHolds(compiled, "[known:Wrath]"))
        assert.is_false(compiledHolds(compiled, nil))
        local clear = assert(storage:find("if macroError and not compiledHolds(compiledTemplate, macroError.clause) then", 1, true))
        local build = assert(storage:find("GSE.CreateGSE3Button(compiledTemplate, name, combatReset, label)", 1, true))
        assert.truthy(clear < build)
        assert.is_nil(storage:find("    GSE.MacroOptionErrors[name] = nil\r?\n    local firstCompile"))
        -- Fixed: the open Editors' trees are built again, so the yellow goes.
        local refresh = assert(storage:find("if (macroError ~= nil) ~= (GSE.MacroOptionErrors[name] ~= nil) then", 1, true))
        assert.truthy(refresh > build)
        assert.truthy(storage:find("then editframe.ManageTree() end", refresh, true))
      end
    )

    it(
      "colours the sequence and its version yellow in the tree",
      function()
        local tree = read("GSE_GUI/Editor_Tree.lua")
        assert.truthy(tree:find("GSE.MacroOptionErrors[GSE.ResolveSequenceId(elements[3])]", 1, true))
        assert.truthy(tree:find('node.text = "|cFFFFFF00" .. label .. "|r"', 1, true))
        assert.truthy(tree:find("tonumber(macroError.version) == i", 1, true))
      end
    )
  end
)
