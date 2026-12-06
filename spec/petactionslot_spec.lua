-- A Pet Action fires WoW's secure "pet" type, which calls
-- CastPetAction(action, unit). That needs the pet bar slot as a NUMBER: the
-- string "5" the Editor saves errors with "Usage: CastPetAction(index, target)"
-- (#2314). The slot must be a number in the compiled step, and stay one through
-- the secure snippet that packs every step as text.
describe(
  "Pet Action slot",
  function()
    local Statics
    local function read(path)
      local f = assert(io.open(path, "rb"))
      local s = f:read("*a")
      f:close()
      return s
    end

    setup(
      function()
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
        GSE.GetSpellInfo = function() return nil end
        GSE.GetSpellId = function() return nil end
      end
    )

    it(
      "compiles a typed slot as a number",
      function()
        local compiled = GSE.CompileTemplate({Actions = {
          {Type = Statics.Actions.Action, type = "pet", action = "5", unit = "target"},
        }})
        assert.equals("pet", compiled[1].type)
        assert.equals(5, compiled[1].action)
        assert.equals("target", compiled[1].unit)
      end
    )

    it(
      "leaves a slot that is not a number as written",
      function()
        local compiled = GSE.CompileTemplate({Actions = {
          {Type = Statics.Actions.Action, type = "pet", action = "Claw"},
        }})
        assert.equals("Claw", compiled[1].action)
      end
    )

    it(
      "is a number again after the secure snippet unpacks the steps",
      function()
        local storage = read("GSE/API/Storage.lua")
        local unpack = assert(storage:match("(        for _, j in ipairs%(splitB%) do.-\n        end)\r?\n"))
        local run = assert(loadstring(
          "local splitB = ...\nlocal spelllist, k, x = {{{}}}, 1, 1\n" .. unpack .. "\nreturn spelllist[1][1]"))
        local step = run({"type\002pet", "action\0025", "unit\002target", "spell\00217"})
        assert.equals(5, step.action)
        assert.equals(17, step.spell)
        assert.equals("pet", step.type)
        assert.equals("target", step.unit)
      end
    )

    it(
      "shows the pet bar slot's icon in the Editor",
      function()
        local editor = read("GSE_GUI/Editor.lua")
        assert.truthy(editor:find('and actionType ~= "toy" and actionType ~= "pet" then', 1, true))
        assert.truthy(editor:find("local _, texture, isToken = GetPetActionInfo(slot)", 1, true))
        assert.truthy(editor:find("if isToken then texture = _G[texture] end", 1, true))
      end
    )
  end
)
