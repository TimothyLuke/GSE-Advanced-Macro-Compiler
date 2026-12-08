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
      "never hands CastPetAction text: a name it cannot look up casts by name",
      function()
        -- No pet out, so no pet spellbook to find the name in.
        local compiled = GSE.CompileTemplate({Actions = {
          {Type = Statics.Actions.Action, type = "pet", action = "Claw", unit = "target"},
        }})
        assert.equals("spell", compiled[1].type)
        assert.equals("Claw", compiled[1].spell)
        assert.is_nil(compiled[1].action)
        assert.equals("target", compiled[1].unit)
        local ranked = GSE.CompileTemplate({Actions = {
          {Type = Statics.Actions.Action, type = "pet", action = " Claw (rank 1) "},
        }})
        assert.equals("spell", ranked[1].type)
        assert.equals("Claw", ranked[1].spell, "the rank nobody knows is dropped: the pet's highest")
        -- With the pet out, saved text is looked up when the sequence compiles.
        local savedValue = GSE.PetActionValue
        GSE.PetActionValue = function(v) if v == "Claw" then return "16828" end return "16827", true end
        local found = GSE.CompileTemplate({Actions = {
          {Type = Statics.Actions.Action, type = "pet", action = "Claw"},
          {Type = Statics.Actions.Action, type = "pet", action = "Claw (rank 1)"},
        }})
        GSE.PetActionValue = savedValue
        assert.equals("spell", found[1].type)
        assert.equals(16828, found[1].spell, "no client name in this spec: the ID")
        assert.equals(16827, found[2].spell, "a written rank: that exact ID")
        assert.is_nil(found[2].action)
      end
    )

    it(
      "casts a number past the pet bar's slots by this client's name for that pet spell",
      function()
        local savedInfo = GSE.GetSpellInfo
        GSE.GetSpellInfo = function(id) if tonumber(id) == 16827 then return {name = "Klaue"} end end
        local compiled = GSE.CompileTemplate({Actions = {
          {Type = Statics.Actions.Action, type = "pet", action = "16827", unit = "target"},
        }})
        GSE.GetSpellInfo = savedInfo
        assert.equals("spell", compiled[1].type)
        assert.equals("Klaue", compiled[1].spell, "the name, so WoW casts the highest rank")
        local unnamed = GSE.CompileTemplate({Actions = {
          {Type = Statics.Actions.Action, type = "pet", action = "16827"},
        }})
        assert.equals(16827, unnamed[1].spell, "no name yet: the ID")
        GSE.GetSpellInfo = function() return {name = "Klaue"} end
        local ranked = GSE.CompileTemplate({Actions = {
          {Type = Statics.Actions.Action, type = "pet", action = "16827", Ranks = {16827}},
        }})
        GSE.GetSpellInfo = savedInfo
        assert.equals(16827, ranked[1].spell, "written with a rank: that exact ID")
        assert.is_nil(compiled[1].action)
        assert.equals("target", compiled[1].unit)
        local slot = GSE.CompileTemplate({Actions = {
          {Type = Statics.Actions.Action, type = "pet", action = "10"},
        }})
        assert.equals("pet", slot[1].type)
        assert.equals(10, slot[1].action)
      end
    )

    it(
      "lists the pet's whole spellbook on Tab in a Pet block, naming the bar slot of one on the bar",
      function()
        local src = read("GSE_QoL/QoL.lua")
        local s = assert(src:find("local function actionTypeOf", 1, true))
        local e = assert(src:find("\nend", src:find("GSE.OnEditorSpellTab = function", 1, true), true))
        local menu, onTab
        local env = {
          type = type, ipairs = ipairs, pairs = pairs, tostring = tostring, table = table,
          L = setmetatable({}, {__index = function(_, k) return k end}),
          GSE = {isEmpty = function(v) return v == nil or v == "" end, Store = function() return {} end,
            GetPetSpells = function()
              return {{name = "Bite", spellID = 17253}, {name = "Claw", spellID = 16827}, {name = "Growl", spellID = 2649}}
            end},
          NUM_PET_ACTION_SLOTS = 10,
          PET_ACTION_ATTACK = "Attack",
          GetPetActionInfo = function(slot)
            if slot == 1 then return "PET_ACTION_ATTACK", "PET_ATTACK_TEXTURE", true end
            if slot == 5 then return "Claw", 132140, false, nil, nil, nil, 16827 end
          end,
          getPlayerSpells = function() return {"Serpent Sting"} end,
          MenuUtil = {CreateContextMenu = function(_, gen)
            menu = {}
            local root = {
              CreateTitle = function(_, t) menu[#menu + 1] = "#" .. t end,
              CreateButton = function(_, t, fn) menu[#menu + 1] = t; menu[t] = fn end,
            }
            gen(nil, root)
          end},
        }
        env._G = env
        local fn = assert(loadstring(src:sub(s, e + 3)))
        setfenv(fn, env)
        fn()
        local applied
        local box = {editBox = {SetScript = function(_, _, f) onTab = f end}}
        local pet = {type = "pet"}
        env.GSE.OnEditorSpellTab(box, nil, function(v) applied = v end, pet)
        onTab()
        assert.same({"#Pet Ability", "Bite", "Claw (Slot#5)", "Growl", "#Insert GSE Variable"},
          {menu[1], menu[2], menu[3], menu[4], menu[5]})
        menu["Claw (Slot#5)"]()
        assert.equals("Claw", applied, "on the bar: still its name")
        menu["Bite"]()
        assert.equals("Bite", applied, "its name, which the field stores as its ID")
        pet.type = "spell"
        onTab()
        assert.same({"#Insert Spell", "Serpent Sting"}, {menu[1], menu[2]})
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
      "reads the pet's spellbook, and turns a typed pet ability name into its spell ID",
      function()
        local saved = {C_SpellBook = _G.C_SpellBook, Enum = _G.Enum}
        _G.Enum = {SpellBookSpellBank = {Pet = 1}}
        _G.C_SpellBook = {
          HasPetSpells = function() return 4 end,
          GetSpellBookItemInfo = function(i, bank)
            assert(bank == 1, "reads the pet bank")
            return ({
              {name = "Growl", spellID = 2649},
              {name = "Claw", spellID = 16828, subName = "Rank 2"},
              {name = "Avoidance", spellID = 65220, isPassive = true},
              {name = "Bite", spellID = 17253, subName = "Rank 1"},
            })[i]
          end,
        }
        local spells = GSE.GetPetSpells()
        local claw, clawRanked = GSE.PetActionValue("  claw ")
        local slot, other = GSE.PetActionValue("4"), GSE.PetActionValue("Fetch")
        -- A written rank the pet's book lists: that rank's ID, marked ranked.
        local rank2, rank2Ranked = GSE.PetActionValue("claw (rank 2)")
        -- One it does not list and the client cannot name: the highest it knows.
        local rank1, rank1Ranked = GSE.PetActionValue("claw (rank 1)")
        -- One the client does know by its written form.
        local savedInfo, savedText = GSE.GetSpellInfo, GSE.GetSpellRankText
        GSE.GetSpellInfo = function(spell) if spell == "claw (rank 1)" then return {spellID = 16827} end end
        GSE.GetSpellRankText = function(id) if id == 16827 then return "Rank 1" end end
        local known1, known1Ranked = GSE.PetActionValue("claw (rank 1)")
        GSE.GetSpellInfo, GSE.GetSpellRankText = savedInfo, savedText
        _G.C_SpellBook, _G.Enum = saved.C_SpellBook, saved.Enum
        assert.same({{name = "Bite", spellID = 17253, rank = 1}, {name = "Claw", spellID = 16828, rank = 2},
          {name = "Growl", spellID = 2649}}, spells)
        assert.equals("16828", claw)
        assert.is_nil(clawRanked)
        assert.equals("4", slot)
        assert.equals("Fetch", other)
        assert.same({"16828", true}, {rank2, rank2Ranked})
        assert.same({"16828"}, {rank1, rank1Ranked})
        assert.same({"16827", true}, {known1, known1Ranked})
      end
    )

    it(
      "shows the pet bar slot's icon in the Editor",
      function()
        local editor = read("GSE_GUI/Editor.lua")
        assert.truthy(editor:find('and actionType ~= "toy" and actionType ~= "pet" then', 1, true))
        assert.truthy(editor:find("local _, texture, isToken = GetPetActionInfo(slot)", 1, true))
        assert.truthy(editor:find("if isToken then texture = _G[texture] end", 1, true))
        assert.truthy(editor:find("if slot and slot > (NUM_PET_ACTION_SLOTS or 10) then", 1, true))
        -- The field shows a pet spell ID as its name and stores a typed name as its ID.
        assert.truthy(editor:find("if petSpellID and petSpellID > (NUM_PET_ACTION_SLOTS or 10) then", 1, true))
        assert.truthy(editor:find("local petValue, petRanked = GSE.PetActionValue(value)", 1, true))
        assert.truthy(editor:find(".Ranks = petRanked and {tonumber(petValue)} or nil", 1, true))
        assert.truthy(editor:find('if rankText then spelltext = si.name .. "(" .. rankText .. ")" end', 1, true))
      end
    )
  end
)
