local L = LibStub("AceLocale-3.0"):NewLocale("GSE", "enUS", true)

L["Update"] = true
L["Action Bar Override Popup"] = true
L["GSE Sequence"] = true
L["Show Watermark"] = true
L["Show the GSE logo as a small watermark on actionbar override buttons."] = true
L["Show Label"] = true
L["Show the sequence name as a text label on actionbar override buttons."] = true
L["Force Icon Coloring"] = true
L["Sort %s"] = true
L["Copy this link with Ctrl+C:"] = true
L["Click to copy this link"] = true
L["Sequences cannot be put on action buttons in combat."] = true
L["Only a saved sequence for this character's class can be put on an action button."] = true
L["That action button already holds something. Clear it first, then drop the sequence on it."] = true
L["Put on an Action Button"] = true
L["DRAG ME!"] = true
L["Notes - Help"] = true
L["Website or forum URL where a player can get more information or ask questions about this variable."] = true
L["Website or forum URL where a player can get more information or ask questions about this macro."] = true
L["Tick Manage Macro with GSE on its Configuration page to give this macro notes."] = true
L["A sequence shows the icon of its first step."] = true
L["Drag this onto any action button to put the sequence on it. The button's slot must be empty, and you must be out of combat."] = true
L["Stop action bar addons from greying or desaturating GSE's icon on actionbar override buttons. This also hides the bar's own usable and cooldown dimming on those buttons. Turn it off again and the bar's colouring returns the next time it updates."] = true
L["GSE Companion"] = true
L["Auto Accept Companion Updates"] = true
L["Automatically import sequences pushed from the GSE Companion app without showing the import dialog. Deletes will still require confirmation."] = true

-- Support / Report a Problem (in-game form; uploaded by the GSE Companion)
L["Support"] = true
L["Report a Problem"] = true
L["Open report form"] = true
L["GSE Support Report"] = true
L["What is not working?"] = true
L["Include my addon list (helps diagnose addon conflicts)"] = true
L["Include my BugSack / BugGrabber error logs (recommended if you are seeing in-game errors)"] = true
L["Create Report"] = true
L["Please describe what is not working."] = true
L["GSE_SUPPORT_NOTE"] = "This creates a support report that the GSE Companion app uploads for you — it can't be sent from in-game. With the Companion running, it's sent after WoW next saves your data (a /reload or logout). Track its status in the GSE Companion."
L["GSE_SUPPORT_CONFIRM"] = "Report created. The GSE Companion will upload it after your next /reload or logout — track its status in the Companion."
L["GSE_SUPPORT_NEEDS_COMPANION"] = "The GSE Companion app is required to send reports — it does the upload, and its in-game addon isn't loaded. Install/enable the GSE Companion, then reopen this."

-- Sequence version / compatibility strings
L["GSE_SEQUENCE_OLDER_VERSION_TEXT"] = "WARNING: The sequence '%s' was created with an older version of GSE (%s).\n\nIt may need adjustments before it works correctly.\n\nDo you want to proceed with the import anyway?"

-- Sequence integrity / checksum strings
L["Sequence has been altered from its exported state"] = true
L["Proceed"] = true
L["GSE_SEQUENCE_INTEGRITY_WARNING_TEXT"] = "WARNING: The sequence '%s' does not have a valid integrity checksum.\n\nThis means the sequence was either not created with GSE, or has been modified since it was last exported.\n\nPlease verify its contents before using it.\n\nDo you want to proceed with the import anyway?"

-- Corrupt-sequence dialog strings
L["Skip"] = true
L["GSE_CORRUPT_SEQUENCE_TEXT"] = "The sequence '%s' (class %d) could not be read and may be corrupt.\n\nDelete it to remove the broken data, or Skip to leave it for now.\nYou can reimport the sequence from its original source to recover it."
L["Corrupt sequence '%s' (class %d) deleted."] = true
L["%d corrupt sequence(s) found \226\128\148 showing resolution options."] = true

-- checksequencesforerrors / FixSequenceStructure strings
L["Scanning GSE.Library for structural and content issues..."] = true
L["Sequence is not a table"] = true
L["Missing MetaData table"] = true
L["Missing or invalid Macros table"] = true
L["MetaData.SpecID is missing"] = true
L["Macros array is empty (no versions defined)"] = true
L["Versions starts at index 0 (Lua ipairs starts at 1 → editor and runtime see no versions). %d entr%s at index 0."] = true
L["Sequence '%s' is incompatible with the current version of GSE. Upload it to https://gse.tools to update it to the current format, then re-import."] = true
L["Macros array has gaps: %d version(s) reachable of %d total (max index %d)"] = true
L["MetaData.%s = %d references a non-existent Macros version (max valid index: %d)"] = true
L["Macros[%d] is not a table"] = true
L["Macros[%d].Actions is missing or not a table"] = true
L["Macros[%d].Actions has gaps: %d reachable of %d total (max index %d)"] = true
L["Macros[%d].Actions[%d] is missing Type field"] = true
L["Macros[%d].Actions[%d] has unrecognized Type: '%s'"] = true
L["Macros[%d].Actions[%d] (If) is missing the Variable field"] = true
L["Macros[%d].Actions[%d] (Embed) is missing the Sequence field"] = true
L["Macros[%d].Actions[%d] (Pause) has neither Clicks nor MS"] = true
L["Macros[%d].Actions[%d] macro text exceeds 255 characters (%d chars)"] = true
L["Macros[%d].Actions[%d] macro text has unbalanced brackets (%d '[' vs %d ']')"] = true
L["Macros[%d].Actions[%d] uses unrecognized slash command: /%s"] = true
L["Macros[%d].Actions[%d] uses // comments instead of --; GSE will not strip these on compile"] = true
L["Issues found in '%s' (class library %d):"] = true
L["Sequence '%s' (class %d) version %d block %d has no icon set (showing ?).  Open the block in the editor and assign an icon."] = true
L["To attempt automatic repair run: %s/gse fixsequence %d %s%s"] = true
L["Usage: /gse fixsequence <classid> <sequence name>"] = true
L["No sequence '%s' in class library %d."] = true
L["Compile error in Macros[%d] of '%s': %s"] = true
L["Empty step at index %d in Macros[%d] of '%s': spell ID lookup may have failed"] = true
L["%d issue(s) found.  See above for details and fix commands."] = true
-- Dependency UI labels
L["Dependencies"] = true
L["Requires Variables:"] = true
L["Embeds Sequences:"] = true
L["Requires Macros:"] = true
L["Embedded by:"] = true
-- Dependency tracking
L["Sequence '%s' (class %d) depends on variable '%s' which does not exist."] = true
L["Sequence '%s' (class %d) embeds sequence '%s' which does not exist."] = true
L["Sequence '%s' (class %d) depends on macro '%s' which does not exist."] = true
L["Variable '%s' depends on variable '%s' which does not exist."] = true
-- Macro restore
L["Restored macro '%s' required by sequence '%s'."] = true
-- Export dependency auto-include
L["Auto-included %d variable(s) required by %s: %s"] = true
L["WARNING: %s depends on variable(s) that do not exist and cannot be exported: %s"] = true
L["Unable to interpret variable '%s'."] = true
L["'%s' cannot be shared — it is protected content."] = true
L["Cannot share protected content"] = true
L["%s embeds sequence '%s' — add it to the export if needed."] = true
L["WARNING: %s embeds sequence(s) that do not exist: %s"] = true
L["Invalid class library ID: %s"] = true
L["Sequence '%s' not found in class library %d."] = true
L["Cleared %d pending queue entries for '%s'."] = true
L["MetaData.%s remapped from non-existent version %d to %d."] = true
L["'%s' has been repaired and queued for recompile.  Leave combat or /reload to apply."] = true
L["'%s' repaired. Sequence is for class %d; button will update when that class is played."] = true
L["Assign GSE Sequence"] = true
L["Change Sequence"] = true
L["Clear Override"] = true
L["Sequence Disabled"] = true

L["Show a sequence picker popup when right-clicking an empty actionbar button outside of combat."] = true
L["Enter a Name for the New Sequence"] = true
L["Sequence Renamed"] = true
L["-gse.tools ID will remain the same-"] = true
L["Delete Sequence"] = true
L["Are you sure you want to Delete"] = true
L["This will Delete the Sequence and all Versions."] = true
L["This will Delete the Variable and all Versions."] = true
L["This Action Cannot be Undone!"] = true
L["Copy this Link and Paste into a Chat Window."] = true
L["Text selected. Press Ctrl+C to Copy"] = true
L["Version Number"] = true
L["Developer Debug"] = true
L["Corrupt Sequence"] = true
L["Or"] = true
L["Pick a Spec"] = true
L["Repair"] = true
L["Enter NEW Name for the Duplicated Sequence:"] = true
L["Enter NEW Name for the Duplicated Variable:"] = true
L["Enter NEW Name for the Duplicated Macro:"] = true
L["-sequence will receive a new gse.tools id-"] = true
L["Enter a name for the new variable:"] = true
L["Create"] = true
L["<SEQUENCEDEBUG> |r "] = true
L["<DEBUG> |r "] = true

-- Output Strings from Core
L["Close to Maximum Personal Macros.|r  You can have a maximum of "] = true
L[" macros per character.  You currently have "] = true
L["Close to Maximum Macros.|r  You can have a maximum of "] = true
L["|r.  You can also have a  maximum of "] = true
L[" macros per Account.  You currently have "] = true
L["No Help Information "] = true

-- Setup and Help Output from Core
L["GnomeSequencer was originally written by semlar of wowinterface.com."] = true
L[
        "Like a /castsequence macro, it cycles through a series of commands when the button is pushed. However, unlike castsequence, it uses macro text for the commands instead of spells, and it advances every time the button is pushed instead of stopping when it can't cast something."
    ] = true
L[
        "This version has been modified by TimothyLuke to make the power of GnomeSequencer avaialble to people who are not comfortable with lua programming."
    ] = true
L["The command "] = true
L["  The Alternative ClassID is "] = true
-- Sequence Editor Stuff
L["Sequence"] = true
L["New"] = true
L["Duplicate"] = true

L["Load Sequence"] = true
L["Disable Sequence"] = true
L["Sequence Editor"] = true
L["Macro Editor"] = true
L["Variable Editor"] = true
L["Sequence Name"] = true
L["Step Function"] = true
L["Sequential (1 2 3 4)"] = true
L["Priority List (1 12 123 1234)"] = true
L["Macro Icon"] = true
L["Delete Version"] = true
-- Options Debug

-- Options Stuff
L["You need to reload the User Interface to complete this task.  Would you like to do this now?"] = true
L["Yes"] = true
L["No"] = true
L["General"] = true


L["Debug Mode Options"] = true

L["Display debug messages in Chat Window"] = true
L["This will display debug messages in the Chat window."] = true
L["Store Debug Messages"] = true

L["Title Colour"] = true
L["Picks a Custom Colour for the Mod Names."] = true
L["Info Colour"] = true
L["Picks a Custom Colour for informational and debug output."] = true
L["Command Colour"] = true
L["Picks a Custom Colour for the Commands."] = true
L["Emphasis Colour"] = true
L["Picks a Custom Colour for emphasis."] = true
L["Normal Colour"] = true
L["Picks a Custom Colour to be used normally."] = true
L["Spells & Action Labels"] = true
L["Picks a Custom Colour for spell names and action block type labels."] = true
L["Unknown Colour"] = true
L["Picks a Custom Colour to be used for unknown terms."] = true
L["Table Operators"] = true
L["Picks a Custom Colour for table operators such as { } and ..."] = true
L["Numbers & Operators"] = true
L["Picks a Custom Colour for numbers and arithmetic operators."] = true
L["Bracket Operators"] = true
L["Picks a Custom Colour for array bracket operators [ ]."] = true
L["Conditionals & Comments"] = true
L["Picks a Custom Colour for macro conditionals eg [mod:shift] and comments."] = true
L["Logic & Comparison"] = true
L["Picks a Custom Colour for logic and comparison operators such as == and or."] = true
L["Modifiers & Functions"] = true
L["Picks a Custom Colour for conditional modifiers and standard functions."] = true
L["Slash Commands"] = true
L["Picks a Custom Colour for WoW macro slash commands like /cast and /use."] = true
L["Plugins"] = true

L["Registered Addons"] = true
L["No plugins are currently registered."] = true
L["Reload All"] = true
L["Restore"] = true
L["Sequence '%s' was created with an older version of GSE (%s) - importing anyway as part of collection."] = true
L["Compatible with this version of GSE"] = true
L["Not compatible with this version of GSE (sequence version: %s)"] = true
L["unknown"] = true
L["Checksum valid"] = true
L["Checksum invalid - sequence may have been modified"] = true
L["No checksum"] = true

L["Import"] = true
L["Imported: %s"] = true
L["Imported %d of %d: %s"] = true
L["Restored %d of %d: %s"] = true
L["Nothing in this collection could be restored."] = true
L["Nothing in this collection could be imported."] = true
L["Close"] = true
L["Debug Output Options"] = true
L["Enable Debug for the following Modules"] = true
L["Debug"] = true
L["Filter Sequence Selection"] = true
L["Editor Scroll Speed"] = true
L["Pixels scrolled per mouse-wheel notch in the Sequence Editor. Higher = faster scrolling. Default 280."] = true
L["All Sequences"] = true
L["All Variables"] = true
L["Show All Sequences in Editor"] = true
L["Show Class Sequences in Editor"] = true

-- New Strings 1.4
L["Sequence Debugger"] = true
L["Pause"] = true
L["Resume"] = true
L["Clear"] = true
L["Options"] = true
L["Disable"] = true
L["Enable"] = true

L["Save"] = true
L["Send To"] = true
L["Send"] = true
L["Received Sequence "] = true
L[" from "] = true
L[" sent"] = true
L["Reset Sequences when out of combat"] = true

-- 1.4.4
L["Record Sequence"] = true
L["Actions"] = true
L["%s's initialisation hook was replaced by %s, so GSE has not loaded %s. GSE does not hand its internals to another addon. Disable %s to restore it."] = true
L["Record"] = true
L["Create Sequence"] = true
L["Stop"] = true

-- 2.0
L[
        "GSE is out of date. You can download the newest version from https://www.curseforge.com/wow/addons/gse-gnome-sequencer-enhanced-advanced-macros."
    ] = true

L["Configuration"] = true
L["Help Information"] = true
L["Read only - these notes are edited on gse.tools"] = true
L["Help Link"] = true
L["Default Version"] = true
L["Raid"] = true
L["Author"] = true
L["This is the only version of this sequence.  Delete the entire sequence to delete this version."] = true
L[
        "You cannot delete the Default version of this sequence.  Please choose another version to be the Default on the Configuration tab."
    ] = true
L["Sequence Version %d deleted."] = true
L["This change will not come into effect until you save this sequence."] = true
L["Delete"] = true
L["Cancel"] = true
L["Addin Version %s contained versions for the following sequences:"] = true

L["GSE"] = true
L["Export a Sequence"] = true
L["Export"] = true
L["This will display debug messages for the "] = true
L[" Deleted Orphaned Macro "] = true
--- GSE2.0.1-2.0.4
L["Show Global Sequences in Editor"] = true
L["This shows the Global Sequences available as well as those for your class."] = true
L["Moved %s to class %s."] = true
L["Options have been reset to defaults."] = true
L["Hide Login Message"] = true
L["Hides the message that GSE is loaded."] = true
L["Your current Specialisation is "] = true
-- GSE 2.0.14
L["This Sequence was exported from GSE %s."] = true

-- GSE 2.1.0
L["Dungeon"] = true
L[
        "GSE is a complete rewrite of that addon that allows you create a sequence of macros to be executed at the push of a button."
    ] = true

L["Print to the chat window if the alt, shift, control modifiers as well as the button pressed on each sequence keypress."] =
    true
L["Sequence Reset"] = true
L[
        "These options combine to allow you to reset a sequence while it is running.  These options are Cumulative ie they add to each other.  Options Like LeftClick and RightClick won't work together very well."
    ] = true
L["Left Mouse Button"] = true
L["Right Mouse Button"] = true
L["Middle Mouse Button"] = true
L["Mouse Button 4"] = true
L["Mouse Button 5"] = true
L["Left Shift Key"] = true
L["Right Shift Key"] = true
L["Any Shift Key"] = true
L["Left Alt Key"] = true
L["Right Alt Key"] = true
L["Any Alt Key"] = true
L["Left Control Key"] = true
L["Right Control Key"] = true
L["Any Control Key"] = true
L["Alt Keys."] = true
L["Control Keys."] = true
L["Shift Keys."] = true
L["To get started "] = true

-- GSE 2.1.01
L[
        "By setting this value the Sequence Editor will show every sequence for your class.  Turning this off will only show the class sequences for your current specialisation."
    ] = true

-- GSE 2.1.04
L[
        "Macro found by the name %sWW%s. Rename this macro to a different name to be able to use it.  WOW has a hidden button called WW that is executed instead of this macro."
    ] = true

-- GSE 2.1.05
L[
        "GSE has a LibDataBroker (LDB) data feed.  List Other GSE Users and their version when in a group on the tooltip to this feed."
    ] = true
L["Show GSE Users in LDB"] = true
L["Show OOC Queue in LDB"] = true

L["GSE Users"] = true
L["There are no events in out of combat queue"] = true
L["There are %i events in out of combat queue"] = true
L["GSE Version: %s"] = true
L["GSE: Left Click to open the Sequence Editor"] = true
L["GSE: Right Click to open the Sequence Debugger"] = true
L["Finished scanning for errors.  If no other messages then no errors were found."] = true
L["Replace"] = true
L["Paused"] = true
L["Running"] = true
L["Idle"] = true
L["Paused - In Combat"] = true
L["The GSE Out of Combat queue is %s"] = true

-- GSE 2.2.00
L["Unable to interpret sequence."] = true
L["Gnome Sequencer: Compress a Sequence String."] = true
L["Compress Sequence from Forums"] = true
L["Sequence to Compress."] = true
L["Compress"] = true
L[
        "Macro found by the name %sPVP%s. Rename this macro to a different name to be able to use it.  WOW has a global object called PVP that is referenced instead of this macro."
    ] = true

-- GSE 2.2.07
L["Random - It will select .... a spell, any spell"] = true

-- GSE 2.3.00
L["The GUI has not been loaded.  Please activate this plugin amongst WoW's addons to use the GSE GUI."] = true
L["Arena"] = true
L["Local Sequence"] = true
L["Updated Sequence"] = true
L["Sequence Compare"] = true
L["Merge"] = true
L["Ignore"] = true
L["Choose import action:"] = true
L["Continue"] = true
L["Extra Sequence Versions of %s have been added."] = true
L["No changes were made to "] = true
L[" was updated to new version."] = true
L["Sequence Name %s is in Use. Please choose a different name."] = true
L["Variable Name %s is in Use. Please choose a different name."] = true
L["Macro Name %s is in Use. Please choose a different name."] = true
L["Timewalking"] = true
L["Mythic+"] = true
L["Create Human Readable Export"] = true

-- GSE 2.3.02
L["Rename New Sequence"] = true
L[" was imported as a new sequence."] = true
L["New Sequence Name"] = true

-- GSE 2.3.09

-- GSE 2.4.01
L[
        "This sequence uses features that are not available in this version. You need to update GSE to %s in order to use this sequence."
    ] = true

-- GSE 2.4.06
L["Your ClassID is "] = true

-- GSE 2.4.08
L[
        "The name of your macro.  This name has to be unique and can only be used for one object.\nYou can copy this entire macro by changing the name and choosing Save."
    ] = true
L[
        "The name of your sequence.  This name has to be unique and can only be used for one object.\nYou can copy this entire sequence by changing the name and choosing Save."
    ] = true
L["Drag this icon to your action bar to use this macro. You can change this icon in the /macro window."] = true
L["Opens the GSE Options window"] = true
L["Send this sequence to another GSE player who is on the same server as you are."] = true
L["Save the changes made to this sequence"] = true
L["What class or spec is this sequence for?  If it is for all classes choose Global."] = true
L[
        "Notes and help on how this sequence works.  What things to remember.  This information is shown in the sequence browser."
    ] = true
L["Website or forum URL where a player can get more information or ask questions about this sequence."] = true
L["The version of this sequence that will be used where no other version has been configured."] = true
L["The version of this sequence that will be used when you enter raids."] = true
L[
        "The version of this sequence to use in Arenas.  If this is not specified, GSE will look for a PVP version before the default."
    ] = true
L["The version of this sequence to use in PVP."] = true
L["World PvP"] = true
L["Battleground"] = true
L["The version of this sequence to use while flagged for PvP in the world.  Battlegrounds and Arenas use it too when they have no version of their own."] = true
L["The version of this sequence to use in Battlegrounds.  If this is not specified, GSE will look for a World PvP version before the default."] = true
L["The version of this sequence to use in normal dungeons."] = true
L["The version of this sequence to use when in time walking dungeons."] = true
L["The version of this sequence to use in Mythic+ Dungeons."] = true
L[
        "The step function determines how your sequence executes.  Each time you click your sequence GSE will go to the next line.  \nThe next line it chooses varies.  If Random then it will choose any line.  If Sequential it will go to the next line.  \nIf Priority it will try some spells more often than others."
    ] = true
L["The author of this sequence."] = true
L[
        "Delete this version of the sequence.  This can be undone by closing this window and not saving the change.  \nThis is different to the Delete button below which will delete this entire sequence."
    ] = true
L["Decompress"] = true

-- GSE 2.4.11
L["History"] = true
L["GSE was originally forked from GnomeSequencer written by semlar.  It was enhanced by TimothyLuke to include a lot of configuration and boilerplate functionality with a GUI added.  The enhancements pushed the limits of what the original code could handle and was rewritten from scratch into GSE.\n\nGSE itself wouldn't be what it is without the efforts of the all the GSE Sequence Creators / Community who helped me make what GSE is today.  Check out https://discord.gg/gseunited and https://gseunited.com for the things that make this mod work.  I also want to acknowledge Lutechi for creating the original WowLazyMacros community which we have grown out of."] = true
L["Supporters"] = true
L[
        "The following people donate monthly via Patreon for the ongoing maintenance and development of GSE.  Their support is greatly appreciated."
    ] = true
L["Hide Minimap Icon"] = true
L["Hide Minimap Icon for LibDataBroker (LDB) data text."] = true

-- GSE 2.4.15 - Missing translations

-- GSE 2.5.0
L["The milliseconds being used in key click delay."] = true

-- 2.5.3

-- 2.5.4
L["GSE: Import a Sequence String."] = true

-- 2.5.5
L["Version"] = true

-- 2.5.9
L["The version of this sequence to use in Delves and Scenarios."] = true

-- 2.6.01
L["Variables"] = true
L["Name"] = true
L["Delete Variable"] = true
L["Delete this variable from the sequence."] = true
L["Default Editor Height"] = true
L["How many pixels high should the Editor start at.  Defaults to 700"] = true
L["Default Editor Width"] = true

--2.6.08
L["WARNING ONLY"] = true

-- 2.6.11

-- 2.6.19
L["Current GCD"] = true

-- 2.6.21
L["WeakAuras was not found."] = true

--2.6.33
L["Show Current Spells"] = true
L[
        "GSE stores the base spell and asks WoW to use that ability.  WoW will then choose the current version of the spell.  This toggle switches between showing the Base Spell or the Current Spell."
    ] = true

--2.6.38
L["GSE - %s's Sequences"] = true
L["Request Sequence"] = true
L["Request that the user sends you a copy of this sequence."] = true
L["Select a Sequence"] = true
--3.0.0
L["How many clicks of this sequence to pause for?"] = true
L["Clicks"] = true
L["Measure"] = true
L[
        "A pause can be measured in either clicks or seconds.  It will either wait 5 clicks or 1.5 seconds.\nIf using seconds, you can also wait for the GCD by entering ~~GCD~~ into the box."
    ] = true
L["Raw Edit"] = true
L[
        "Edit this sequence directly in Lua. WARNING: This may render the sequence unable to operate and can crash your Game Session."
    ] = true
L["Compile"] = true
L["Unable to process content.  Fix table and try again."] = true
L["Raw Editor"] = true
L["Global"] = true
L["Move Up"] = true
L["Move Down"] = true
L["Delete Block"] = true
L[
        "Delete this Block from the sequence.  \nWARNING: If this is a loop this will delete all the blocks inside the loop as well."
    ] = true
L["Add Action"] = true
L["Add an Action Block."] = true
L["Add Loop"] = true
L["Add a Loop Block."] = true
L["Add Pause"] = true
L["Add a Pause Block."] = true
L["Pause for the GCD."] = true
L["Error processing Custom Pause Value.  You will need to recheck your sequences."] = true

-- 3.0.2
L["Compiled Template"] = true
L["Show the compiled version of this sequence."] = true

--3.0.10
L["was unable to be programmed.  This sequence will not fire until errors in the sequence are corrected."] = true
L[
        "%s sequence may cause a 'RestrictedExecution.lua:431' error as it has %s actions when compiled.  This get interesting when you go past 255 actions.  You may need to simplify this sequence."
    ] = true

--3.0.13
L["Compiled"] = true

--3.0.16
L[
        "Disable this block so that it is not executed. If this is a container block, like a loop, all the blocks within it will also be disabled."
    ] = true

--3.0.17
L["If Blocks require a variable that returns either true or false.  Create the variable first."] = true
L["Add If"] = true
L[
        "Add an If Block.  If Blocks allow you to shoose between blocks based on the result of a variable that returns a true or false value."
    ] = true

--3.0.20
L["Sequence Compile Error"] = true
L["If Blocks Require a variable."] = true

--3.0.35
L["Default Debugger Height"] = true
L["Default Debugger Width"] = true
L["How many pixels wide should the Debugger start at.  Defaults to 700"] = true

--#994
L["Reverse Priority (1 21 321 4321)"] = true

-- #880
L["Milliseconds"] = true
L["How many milliseconds to pause for?"] = true
L["Local Function: "] = true

-- #659

-- #996
L[
        "/gse|r will list any sequences available to your spec.  This will also add an in-game macro for each sequence available to your current spec to the macro interface."
    ] = true
L["/gse help|r to get started."] = true
L["Advanced Macro Compiler loaded.|r  Type "] = true
L["GSE Plugins"] = true

-- #1087

-- #1114
L["The GUI is missing.  Please ensure that your GSE install is complete."] = true
L["The GUI is corrupt.  Please ensure that your GSE install is complete."] = true
L["The GUI needs updating.  Please ensure that your GSE install is complete."] = true

-- #981
-- #1146
L["was unable to be interpreted."] = true
L["Unrecognised Import"] = true

-- #1161

-- #1202
L["Troubleshooting"] = true
L["Common Solutions to game quirks that seem to affect some people."] = true
L["CVar Settings"] = true
L["ActionButtonUseKeyDown"] = true

-- #1209

-- #1215

-- #1210
L[
        "The delay in seconds between Out of Combat Queue Polls.  The Out of Combat Queue saves changes and updates sequences.  When you hit save or change zones, these actions enter a queue which checks that first you are not in combat before proceeding to complete their task.  After checking the queue it goes to sleep for x seconds before rechecking what is in the queue."
    ] = true
L["OOC Queue Delay"] = true
L["Default Import Action"] = true
L[
        "Pre-selected action when an imported sequence collides with one you already have. Merge appends new versions to the existing sequence; Replace overwrites it; Ignore skips the import; Rename brings the new sequence in under a different name."
    ] = true
L[
        "Auto-repaired %d sequence(s) with structurally invalid Versions (index-0 keys remapped to 1-based)."
    ] = true

--1239
L["/gse|r again."] = true

--1248
L["Clear Spell Cache"] = true
L["This function will clear the spell cache and any mappings between individual spellIDs and spellnames."] = true
L["This function will open a window enabling you to edit the spell cache and any mappings between individual spellIDs and spellnames."] = true
L["Edit Spell Cache"] = true
L["The GSE_GUI Module needs to be enabled to edit the spell cache."] = true
L["Edit"] = true
L["Reload"] = true
L["Spell Cache Editor"] = true
L["Spell ID"] = true
L["Spell Name"] = true

--1315

-- 1377

-------------------------
L["Unit Name"] = true
L["Do not compile this Sequence at startup."] = true
L["There was an error processing "] = true
L["Export Variable"] = true
L["Save the changes made to this variable."] = true
L["Variable"] = true
L["Sequences"] = true
L["Macros"] = true
L["Implementation Link"] = true
L["Current Value"] = true
L["Not Yet Active"] = true
L["Chat Link"] = true
L["Account Macros"] = true
L["Character Macros"] = true
L["Macro Name"] = true
L["Manage Macro with GSE"] = true
L["%s/255 Characters Used"] = true
L["Macro"] = true
L["Manage Variables"] = true
L["Insert GSE Variable"] = true
L["Insert Spell"] = true
L["Insert Unit"] = true
L["Self"] = true
L["Target"] = true
L["Mouseover"] = true
L["Boss"] = true
L["None"] = true
L["Commands"] = true
L["Conditionals"] = true
L["Spells"] = true
L["GSE Variables"] = true
L["Reset"] = true
L["Only valid after a /castsequence command."] = true
L["Requires a reset= on the line."] = true
L["Start the line with a command first."] = true
L["Undo Last"] = true
L["Boiler Plates"] = true
L["Nothing to undo yet."] = true
L["Only valid after a spell."] = true
L["Must be alone in the block - clear the block first."] = true
L["The block holds a macro name or variable - it must stay alone."] = true
L[
        "The UI has been set to KeyDown configuration.  The /click command needs to be `/click TEMPLATENAME LeftButton t` (Note the 't' here is required along with the LeftButton.)  You will need to check your macros and adjust your click commands."
    ] = true
L[
        "The UI has been set to KeyUp configuration.  The /click command needs to be `/click TEMPLATENAME` You will need to check your macros and adjust your click commands."
    ] = true
L["Import Sequence from Forums"] = true
L["Gnome Sequencer Enhanced"] = true
L["GSE: Record your rotation to a sequence."] = true
L["GSE: Export"] = true
L["Print Active Modifiers on Click"] = true
L["Store output of debug messages in a Global Variable that can be referrenced by other mods."] = true
L["This option dumps extra trace information to your chat window to help troubleshoot problems with the mod"] = true
L["Enable Mod Debug Mode"] = true
L["GSE has a LibDataBroker (LDB) data feed.  Set this option to show queued Out of Combat events in the tooltip."] =
    true
L["Repeat"] = true
L["How many times does this action repeat"] = true
L["When exporting from GSE create a descriptive export for Discord/Discource forums."] = true
L["Create Human Readable Exports"] = true
L["The author of this Variable."] = true
L["The author of this Macro."] = true
L["Saved"] = true
L["Save pending for "] = true
L["Advanced Export"] = true
L["Set Key to Bind"] = true
L["Keybind"] = true
L["Help"] = true
L["Click to Open and Set in\nBlizzard's Keybind\nMenu"] = true
L["Hide the Editor's Tabs"] = true
L["Hide the tabs on the Editor's right edge. The tree then shows everything, as with Show the Full Tree, and has an Import row."] = true
L["Show the Full Tree"] = true
L["Show Sequences, Bindings, Variables and Macros together in the Editor's tree. Unticked, the tree shows only the open tab's part."] = true
L["Open WoW's Key Bindings at this button, to set its key."] = true
L["%s was not saved: it still needs a %s."] = true
L["Keybindings"] = true
L["Spell"] = true
L["Item"] = true
L["Pet"] = true
L["Toy"] = true
L["Macro Name or Macro Commands"] = true
L["Pet Ability"] = true
L["This sequence is not compatible with this version of the game and cannot be imported."] = true
L["Sequence Named %s was not specifically designed for this version of the game.  It may need adjustments."] = true
L["with no body"] = true
L["GSE: Whats New in "] = "GSE: What's new in "
L["Show next time you login."] = true
L["Changes Left Side, Changes Right Side, Many Changes!!!! Handle It!"] = true

-- #1524
L["Enter the implementation link for this variable. Use '= true' or '= false' to test."] = true
L["Insert Test Case"] = true

-- #1525
L["Talent Loadout"] = true
L["%s is bound more than once.  Change or remove one before saving."] = true
L["All Talent Loadouts"] = true
L["Changed for talent loadout %s only."] = true
L["Each stance's bar now has its own sequences. Yours were put on every stance, where they ran before."] = true
L["From talent loadout %s"] = true
L["Loadout"] = true
L["GSE Sequences"] = true
L["ALL"] = true
L["%s only"] = true
L["Replaced by a talent loadout"] = true
L["While %s is the active talent loadout, its own binding is used instead of this one."] = true
L["also live in this loadout"] = true
L["Copy to Loadout"] = true
L["Copy this into the loadout's own rows, to change it for this loadout only."] = true
L["Key"] = true
L["Main Key"] = true
L["Action Bar Type"] = true
L["Backup Key"] = true
L["Replace an action bar button with a sequence."] = true
L["Bind a key straight to a sequence."] = true
L["State"] = true
L["Add"] = true
L["Remove"] = true
L["Add a row below this one."] = true
L["Clear this row."] = true
L["Remove this row."] = true
L["Pick a button"] = true
L["Limit of %d rows."] = true
L["Set All of your Binds and Click Save!"] = true
L["Right Click an Empty Action Button"] = true
L["Assign a Sequence / Same for Clearing"] = true
L["-or-"] = true
L["Set in the Left Menu"] = true
L["Sets Store by:"] = true
L["Class / Spec"] = true
L["Class / Spec / State"] = true
L["%s is overridden more than once.  Change or remove one before saving."] = true
L["Puts a sequence on an action bar button, so the button fires the sequence.  Right-click a button on your bar and pick the sequence; that is the quickest setup."] = true
L["Binds a key straight to a sequence, bypassing the action bar.  This is what The War Within requires: a macro can no longer call another macro."] = true
L["Binds are per spec, and optionally per talent loadout; the spec binds are the fallback."] = true
L["Controllers work: /console GamePadEnable 1.  PAD1-4 are A, B, X, Y."] = true
L["When flying, the Sky Riding bar's own binds override these on keys 1-7.  The alternative is to use [flying] in the sequence, eg /click [flying] ActionButton2."] = true

L["Processing Collection of %s Elements."] = true
L["Already Known"] = true
L[" was imported."] = true

-- #1617
L["Button Bindings"] = true
L["Actionbar Buttons"] = true
L["Actionbar Button"] = true
L["New Button Binding"] = true

L["Missing Variable "] = true

-- #1648
L["GSE: Middle Click to open the Keybinding Interface"] = true

-- #1621
L["Select Icon"] = true
L["Choose any icon..."] = true
L["Choose an Icon"] = true
L["Search by name or ID"] = true

-- #1683
L["There is an error in the sequence that needs to be corrected before it can be saved."] = true

-- #1713
L["Button State"] = true

-- #1738
L["Open %s in New Window"] = true
L["modified in other window.  This view is now behind the current sequence."] = true

-- #1762
L["New Sequence"] = true
L["Default"] = true
L["New Variable"] = true
L["New Macro"] = true
L["Enter a name for the new macro:"] = true
L["A macro cannot be made in combat."] = true
L["A macro cannot be deleted in combat."] = true
L["Delete Macro"] = true
L["This will Delete the Macro from GSE and from WoW."] = true
L["There is no room for another macro."] = true
L["Editor"] = true
L["New Editor Window"] = true

L["Button Settings"] = true

-- #1806
L["Skyriding / Vehicle Keybinds"] = true
L["Skyriding Button"] = true
L["Press a key..."] = true

-- #1835
L["Keybinding Tools"] = true
-- #1846
L["Options Not Enabled"] = true
L["Import String Not Recognised."] = true
L["GSE Collection to Import."] = true

-- #1860
L["Removed unreadable sequence "] = true
L[
        "/gse checksequencesforerrors|r will loop through your sequences and check for corrupt sequence versions.  This will then show how to correct these issues."
    ] = true
L[
        "/gse clearincoming|r will abort any pending GSE Companion updates without importing them, and tell the Companion to prune them."
    ] = true

-- #1854
L["Add Embed"] = true

-- #1850 Variable Event Callback
L["Execute on Event"] = true
L["When enabled, this variable's function will be called automatically when the selected WoW events or GSE messages fire."] = true
L["Add Trigger Event"] = true
L["Pick one, or type an event's name and press Enter"] = true
L["Pick a WoW event or GSE message from the list, or type the name of one that is not listed and press Enter."] = true
L["No trigger events."] = true
L["GSE Message"] = true
L["WoW Event"] = true
L["Addon Message"] = true
-- Menu orientation & lock
L["Low"] = true
L["High"] = true
L["Change"] = true
L["Add an Embed Block.  Embed Blocks allow you to incorporate another sequence into this sequence at the current block."] = true

L["When enabled, all of your WoW macros are imported into GSE.Tools and kept in sync via the GSE Companion App. Changes made via the /macro dialog are reflected in GSE's Managed Macro Section, and incoming changes from GSE.Tools are written back to your WoW macros."] = true
L["Sync WoW Macros to GSE.Tools"] = true
L["Pause Sequences While Shift Is Held"] = true
L["When enabled, holding Shift makes GSE send an empty macro and stops the sequence from advancing until Shift is released."] = true
L["Pause Sequences While Alt Is Held"] = true
L["When enabled, holding Alt makes GSE send an empty macro and stops the sequence from advancing until Alt is released."] = true
L["Pause Sequences While Ctrl Is Held"] = true
L["When enabled, holding Ctrl makes GSE send an empty macro and stops the sequence from advancing until Ctrl is released."] = true

L["Friendly target"] = true
L["Hostile target"] = true
L["WhatsNewTLDR"] =
[[|cFFFFD100TL;DR:|r A sequence now goes straight onto an action bar button: drag it there from the editor, or right-click an empty button and pick it. Your GSE keybinds move onto the optional GSE Action Bar, on every version of WoW. See it animated on gse.tools -- copy the link:]]

L["WhatsNew"] =
[[|cFFFFFFFFGS|r|cFF00FFFFE|r |cFFFFD100The GSE Action Bar|r

|cFFFFD100Why GSE keybinds are changing|r
WoW's controller update changed the APIs that GSE's keybinds have used since The War Within. On |cFF00FFFFWoW Forever|r and from |cFF00FFFFRetail 12.1.7|r, WoW ignores a key GSE binds to a sequence by itself. WoW now wants every key to go to a fixed button that an addon declares, the way action bars and action bar addons do. GSE now works that one way on every version of WoW.

|cFFFFD100The GSE Action Bar|r
GSE now comes with an optional action bar of its own: two bars of twelve buttons, |cFF00BFFFGSEButton1|r to |cFF00BFFFGSEButton24|r. Their keys are set in WoW's |cFF00BFFFOptions > Keybindings|r, under GSE, with every other keybind. Like any action bar, its buttons hold spells, items and macros. Put a sequence on a button in |cFF00BFFFButton Bindings|r, by right-clicking the button, or by dragging the sequence from the editor onto it -- the same as any other action bar button.

|cFFFFD100Moving your keybinds|r
If you had GSE keybinds, the GSE Action Bar has been turned on for you, |cFFFFD100hidden|r. Each key now sits on a GSE button in WoW's Keybindings, and that button runs the sequence the key ran, for each spec and talent loadout. A reload finishes the move. Nothing new shows on screen.

|cFFFFD100Showing, moving and turning it off|r
Show either bar, show it on mouseover, move it, size it, or turn the bar off in |cFF00BFFFGSE Options > Action Bar|r. A hidden bar still works -- its keys run their sequences -- and shows while you drag a sequence, so you can drop it on a button. Masque can skin the buttons.

You do not have to use it. Any action bar or action bar addon works: right-click a button, or drag a sequence onto it.

]]

-- =========================================================================
-- Keys auto-added by locale audit: previously fell through to AceLocale's
-- key-as-value default. Adding them here makes enUS the complete source of
-- truth so future translators have a full reference. No runtime change.
-- =========================================================================

-- Used in GSE_GUI/Editor.lua

-- Used in GSE_GUI/Editor_Macro.lua
L["Used by Sequences"] = true

-- Used in GSE_GUI/Editor_Metadata.lua
L["Class"] = true
L["Config"] = true
L["Date Last Updated"] = true
L["Delves/Scenarios"] = true
L["Notes"] = true
L["PvE"] = true
L["PvP"] = true
L["Solo"] = true
L["Specialization/Class ID"] = true
L["The version of this sequence to use while solo in PvE."] = true
L["Type"] = true

-- Used in GSE_GUI/Editor_Tree.lua
L["Delete this sequence.  This is not able to be undone."] = true
L["Export this sequence."] = true
L["One or more MacroBlocks are over 255 characters. Shorten them before saving."] = true
L["Open or close the sequence debugger."] = true
L["Reload the user interface."] = true
L["This sequence is unable to be exported."] = true

-- Used in GSE_GUI/Export.lua
L["Enter Export Package Name"] = true

-- Used in GSE_GUI/Menu.lua
L["Cannot Open Options during Combat"] = true

-- Used in GSE_GUI/NativeUI.lua
L["GSE Developer Debug settings are active.\n\nActive: %s\n\nThese settings can create heavy logging during gameplay or loading."] = true

-- Used in GSE_Options/Options.lua
L["Breathe"] = true
L["Dimming intensity of the focused-block highlight pulse, stacked on top of the Focus Highlight Proc type. Step left/right with the arrow buttons — Low is subtler (smaller alpha swing), Medium uses the type's baseline, High is more dramatic (bigger alpha swing). Has no effect when Focus Highlight Proc is set to Off."] = true
L["Flash"] = true
L["Focus Highlight Brightness"] = true
L["Focus Highlight Proc"] = true
L["Focus Highlight Tint"] = true
L["How many pixels wide should the Editor start at.  Defaults to 1050"] = true
L["Medium"] = true
L["Off"] = true
L["Proc-style animation type for the focused-block highlight border in the Sequence Editor. Step left/right with the arrow buttons to cycle through styles — Pulse is the default smooth fade; Flash is sharp fast on/off; Throb is a slow heavy fade; Breathe is a slow gentle ripple; Strobe is very fast alternation; Off keeps the border solid. Border color stays the per-action-type default."] = true
L["Pulse"] = true
L["Strobe"] = true
L["Throb"] = true
L["Use GSE's Modern interface skin. This does not require ElvUI."] = true
L["Native"] = true
L["Modern"] = true
L["ToDebugString"] = true
L["Native uses GSE's own interface. Modern uses GSE's dark skin and does not require ElvUI. The third option, shown only when ElvUI or EllesmereUI is installed, matches that addon's look."] = true
L["When enabled, holding the matching modifier sends an empty macro instead of advancing the sequence step."] = true
L["When enabled, the focused block's empty areas (outside the macro text box) get a soft fill in the rail color so you can spot it at a glance. Disable to keep only the proc-pulsed border around the focused block — useful if the tint feels distracting while reading or editing."] = true

-- Used in GSE_QoL/QoL.lua
L["Not Bound"] = true

-- Used in GSE_Utils/Utils.lua
L["/gse showspec|r will show your current Specialisation and the SPECID needed to tag any existing sequences."] = true
L["Your sequence name was longer than 27 characters.  It has been shortened from %s to %s so that the in-game macro GSE creates for it will work."] = true
L["|r.  As a result this macro was not created.  Please delete some macros and reenter "] = true
L["|r. As a result this macro was not created.  Please delete some macros and reenter "] = true

-- Release sync: keys present in code but previously missing from enUS.
-- Added so enUS is complete (used == defined) and translators see them.
L["Delay spell translations to reduce lag for users with older machines. When on, the sequence editor waits until you click out of a box to translate and colour spell IDs and names instead of doing it as you type. Off by default (live as you type while editing). This only affects the editor; nothing is translated during normal gameplay."] = true
L["Delayed Spell Translations"] = true
L["GSE registers additional subcommands of /gse: /gse resettracker (restore the tracker to its default layout), /gse savelayoutx and /gse savelayouty (save the current tracker layout to slot X or Y), /gse applylayoutx and /gse applylayouty (apply a saved layout), /gse iconscan and /gse spelliconreset and /gse saveallsequences (action-icon maintenance)."] = true
L["How the sequence editor turns spell IDs into spell names as you edit."] = true

-- =========================================================================
-- DebugWindow.lua button-label strings — passed to GSE.SetDebuggerButtonText
-- which routes through DebuggerLabel → L[key]. These don't appear as
-- L["..."] in source so the static audit missed them; AceLocale errored
-- at runtime on first lookup until these were registered.
-- =========================================================================
L["Tracker: On"] = true
L["Tracker: Off"] = true
L["Stats: On"] = true
L["Stats: Off"] = true
L["Hardware: On"] = true
L["Hardware: Off"] = true
L["|cFFFFFFFFGS|r|cFF00FFFFE|r|cFFFFFFFF:|r |cFFFFD100Resources|r"] = true

-- =========================================================================
-- Restored direct L["X"] uses missed by earlier audit (caught at runtime
-- when Editor_Metadata.lua's contextVersionConfigs table loaded — these
-- keys are referenced as `L["X"]` at chunk-level in that file).
-- =========================================================================
L["Mythic"] = true
L["The version of this sequence to use in Mythic Dungeons."] = true
L["PVP"] = true
L["Heroic"] = true
L["The version of this sequence to use in heroic dungeons."] = true
L["Party"] = true
L["The version of this sequence to use when in a party in the world."] = true
L["Delves and Scenarios"] = true
L["Specialisation / Class ID"] = true

-- Help text / dialog copy backfilled from locale audit 2026-06-02. These all
-- appear at runtime (Options tooltips, About panel, supporter list, OOC update
-- prompt, auto-repair chat print); they previously fell through AceLocale's
-- key-as-value fallback.
L["A WoW setting shared by every addon: on, your action buttons act when you press a key; off, when you let it go. Neither up nor down affects GSE's buttons: a press runs one step either way, on GSE's action bar, any other bar, or a GSE keybind."] = true
L["Version %d is in use by: %s.  Point %s at another version on the Configuration tab before deleting this one."] = true
L["Keybind %s will be cleared when combat ends."] = true
L["it"] = true
L["them"] = true
L["Announce Manual Sequence Resets"] = true
L["When enabled, GSE prints a chat message each time a manual reset returns a sequence to step 1."] = true

-- Editor: forget the last opened node at logout
L["Forget Last Opened Sequence on Logout"] = true
L["When enabled, GSE forgets which sequence you had open when you log out or reload, so the editor opens fresh next session instead of returning to where you left off.  Within a session the editor still reopens where you were."] = true

-- Button Bindings: name a button the auto-detection does not know
L["Type a button name..."] = true
L["Name an Actionbar Button"] = true
L["Enter the frame name of the button:"] = true
L["For a bar addon GSE does not detect yet.  The button must exist right now -- /fstack over it in game to read its name."] = true
L["Use"] = true
L["%s is not an actionbar button on this client."] = true
L["Works with any action bar addon, and with key-up or key-down."] = true
-- The section holding BOTH; its children keep their own names.
L["Bindings"] = true

-- Delta forks: the local-changes view and its actions
L["Local Changes"] = true
L["Local Changes:"] = true
L["Show"] = true
L["Hide"] = true
L["Discard"] = true
L["Take Update"] = true
L["Show what you changed on this sequence, beside the block you changed it on."] = true
L["No local changes."] = true
L["This block is unchanged."] = true
L["You added this block."] = true
L["Your changes"] = true
L["Sequence settings"] = true
L["The author published an update"] = true
L["Take the Update"] = true
L["Merge the author's new version, keeping your changes.  Anything you both changed is kept as yours and listed for you to decide."] = true
L["Discard Local Changes"] = true
L["Throw your changes away and go back to the author's version.  This cannot be undone."] = true
L["The author also changed this"] = true
L["theirs"] = true
L["yours"] = true
L["removed"] = true
L["Update taken.  %d change you both made was kept as yours."] = true
L["Update taken.  %d changes you both made were kept as yours."] = true
L["Update taken."] = true
L["Local changes discarded."] = true

L["Use the author's %s"] = true
L["Replace your %s on this block with the author's.  Your other changes stay."] = true
L["Delete this version."] = true
L["Version %d is still selected for: %s"] = true
L["Use %s"] = true
L["From collections"] = true
L["Not from a collection"] = true
L["Collections"] = true
L["Export this Collection"] = true
L["Remove this Collection's Elements"] = true
L["Forget this Collection"] = true
L["Delete everything that came only through %s? Anything another collection also brought is kept, and only forgets %s."] = true
L["%s: %d deleted, %d kept for other collections."] = true
L["By Type"] = true
L["By Class"] = true
L["By Collection"] = true
L["Shared with every %s Character"] = true
L["Shared Profile"] = true
L["Ticked, this spec's keybinds and action bar overrides are shared by every character of this class, on any realm or faction. Unticked, this character keeps its own. Talent loadout binds are always this character's own."] = true
L["Use Shared"] = true
L["Share these Specialization Level Bindings on Across All Realms / Factions / Characters Loadouts with this Class."] = true
L["GSE does not bind keys to sequences here. Put the sequence on an action bar button instead (Button Bindings) -- the GSE Action Bar's buttons take keys in WoW's Key Bindings."] = true
-- GSE Action Bar (GSE_Actionbar)
L["GSE Action Bar"] = true
L["GSE Action Bar %d"] = true
L["GSE Action Bar %d Button %d"] = true
L["Action Bar Settings"] = true
L["Enable the GSE Action bars"] = true
L["Two bars of twelve buttons whose keys are set in WoW's Key Bindings, under GSE. They hold spells, items and macros like any action bar, and sequences: put one on a button in Button Bindings, by right-clicking it, or by dragging the sequence onto it. Turning the module on loads it and moves GSE's keybinds onto its buttons; while it is off, none of its settings can be changed."] = true
L["GSE\nAction Bar\n%d"] = true
L["GSE Button %d"] = true
L["Bar %d"] = true
L["Drag a spell, item, macro or sequence here, or right-click to choose a sequence. Set its key in WoW's Key Bindings, under GSE."] = true
L["Moved %d GSE keybinds onto the GSE Action Bar. Their keys are set in WoW's Key Bindings, under GSE."] = true
L["The GSE Action Bar has no free button for these keys, so they were not moved: %s"] = true
L["Show keys"] = true
L["Report Stolen GSE Keybinds"] = true
L["Say in chat when an override binding takes a key bound to a GSE button, so the button stops running -- another addon's, WoW's own for a vehicle or mount, or GSE's Skyriding / Vehicle Keybinds -- and again when the key is back."] = true
L["%s (GSE Action Bar %d, button %d) is overridden by %s. It won't run the GSE button until that ends."] = true
L["%s is back on GSE Action Bar %d, button %d."] = true
L["GSE's Skyriding / Vehicle Keybinds"] = true
L["another binding"] = true
L["Show on each button the key WoW's Key Bindings give it."] = true
L["Show empty buttons"] = true
L["Show buttons with no sequence on them. They always show while a sequence is being dragged."] = true
L["The gap between buttons."] = true
L["On mouseover"] = true
L["A bar that is not shown still works: its buttons' keys run their sequences. It shows while a sequence is being dragged, to drop it on."] = true
L["Buttons per row"] = true
L["How many buttons each row of the bar holds."] = true
L["Scale"] = true
L["The GSE Action Bar could not be loaded: %s"] = true
L["GSE's help could not be loaded: %s"] = true
L["A macro named %s already exists."] = true
L["What class or spec is this for?  If it is for all classes choose Global.  It is only loaded for that class."] = true
L["The version used where no other version has been configured."] = true
L["Everything that uses it is %s."] = true
L["Report Key Changes"] = true
L["Say in chat when the key on an action bar button with a sequence on it is cleared or bound to something else, so the sequence no longer runs from that key."] = true
L["%s (%s) has no key now. It was on %s."] = true
L["%s (%s) is now on %s. It was on %s."] = true
L["%s now runs %s."] = true
