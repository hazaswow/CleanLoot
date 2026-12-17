-- The roll frame skins against the stub client. Run with lua tools/test_skin.lua.
local WOW = dofile("tools/wowenv.lua")
local CL, RF = WOW.CL, WOW.CL.RollFrames
local failures, checks = 0, 0
local function check(ok, label)
    checks = checks + 1
    if not ok then failures = failures + 1 io.write("FAIL: " .. label .. "\n") end
end

local INFO = {}
local function roll(rollID, item)
    item = item or {}
    INFO[rollID] = { id = item.id or 7001, name = item.name or "Real Item", quality = item.quality or 4,
        canNeed = item.canNeed ~= false }
    WOW.FireEvent("START_LOOT_ROLL", rollID, 20000, item.key)
end
function GetLootRollItemInfo(rollID)
    local i = INFO[rollID]
    if not i then return nil end
    return 135000, i.name, 1, i.quality, false, i.canNeed, true, false, nil, nil
end
function GetLootRollItemLink(rollID)
    local i = INFO[rollID]
    return i and ("|cffa335ee|Hitem:%d::::::::|h[%s]|h|r"):format(i.id, i.name) or nil
end
function RollOnLoot() end
local said = {}
print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
local function sayMatches(p)
    for _, line in ipairs(said) do if line:find(p, 1, true) then return true end end
    return false
end

local ORDER = CL.ROLL_ORDER

-- 1. The flat skin is the default
check(CL.db.rollSkin == "clean" and RF.Skin() == "clean", "the flat skin is the default")
roll(3001)
local f = RF.GetFrame(3001)
check(f and f.skin == "clean" and f:GetWidth() == 252 and f:GetHeight() == 70, "the flat frame is 252 x 70")
check(not f.buttons[1].art:IsShown() and not f.slot:IsShown(), "...with no classic art")

-- 2. The classic skin dresses an open frame at once
RF.SetSkin("blizzard")
check(CL.db.rollSkin == "blizzard" and RF.Skin() == "blizzard", "the choice is saved")
check(f.skin == "blizzard" and f:GetWidth() == 262 and f:GetHeight() == 84, "an open frame takes the classic size")
check(f.slot:IsShown() and f.slot.outline:IsShown(), "the icon gets its coloured frame")
for _, t in ipairs(ORDER) do
    local b = f.buttons[t]
    check(b.art:IsShown() and not b.label:IsShown() and b:GetWidth() == 28, "button " .. t .. " is the classic picture, with no label")
end

-- a button is dimmed when the answer is not possible
RF.StopAll()
roll(3002, { canNeed = false })
f = RF.GetFrame(3002)
check(f.buttons[1].unavailable and f.buttons[1]:GetAlpha() < 1, "an unavailable button is dimmed")
check(not f.buttons[2].unavailable and f.buttons[2]:GetAlpha() == 1, "an available one is not")

-- the frame height with a watched item's note
CL.db.watchItems = { [7005] = { name = "Noted", note = "BiS" } }
RF.StopAll()
roll(3003, { id = 7005, name = "Noted" })
f = RF.GetFrame(3003)
check(f.watched and f:GetHeight() == 84 + 14, "a note adds one line to the classic frame too (" .. tostring(f:GetHeight()) .. ")")
CL.db.watchItems = {}

-- 3. Back to the flat skin
RF.StopAll()
roll(3004)
f = RF.GetFrame(3004)
RF.SetSkin("clean")
check(f.skin == "clean" and f:GetWidth() == 252 and f:GetHeight() == 70, "the flat size comes back")
check(not f.slot:IsShown() and f.buttons[1].label:IsShown() and not f.buttons[1].art:IsShown() and f.buttons[1]:GetWidth() == 72,
    "...and the flat buttons")
check(f.buttons[1]:GetAlpha() == 1, "...at full strength")

-- 4. Every pooled frame follows, shown or not, and so does one made later
RF.StopAll()
RF.SetSkin("blizzard")
local all = true
for i = 1, 8 do
    local fr = rawget(_G, "CleanLootRollFrame" .. i)
    if fr and fr.skin ~= "blizzard" then all = false end
end
check(all, "a frame that is not in use follows the skin too")
for i = 3010, 3012 do roll(i) end
check(RF.GetFrame(3010).skin == "blizzard" and RF.GetFrame(3012):GetHeight() == 84, "the next rolls open in the saved skin")
RF.StopAll()

-- 5. The answers still work in the classic skin
roll(3020)
f = RF.GetFrame(3020)
local answered
function RollOnLoot(id, kind) answered = { id, kind } end
f.buttons[2].__scripts.OnMouseDown(f.buttons[2])
f.buttons[2].__scripts.OnMouseUp(f.buttons[2])
f.buttons[2].__scripts.OnClick(f.buttons[2], "LeftButton")
check(answered and answered[1] == 3020 and answered[2] == 2, "a click on the coin rolls Greed")
check(RF.GetFrame(3020) == nil, "...and closes the frame")

-- 6. An auto-roll rule shows on the classic button
CL.db.autoItems = { [7001] = { roll = 1, name = "Real Item" } }
CL.db.autoQuality = {}
CL.db.autoRollEnabled = true
CL.db.autoConfirm = false
roll(3030, { canNeed = false })   -- the rule cannot fire: the frame is shown
f = RF.GetFrame(3030)
check(f and f.buttons[1].auto, "the button of an auto-roll rule is marked")
CL.db.autoItems = {}
RF.StopAll()

-- 7. The options
CL.RollFrames.SetSkin("blizzard")

local W = CL.Options.widgets
check(W.skinClean and W.skinBlizzard and W.skinCompact, "the options page has the three choices")
CL.Options.Refresh()
check(W.skinBlizzard:GetChecked() and not W.skinClean:GetChecked(), "they show the saved skin")
W.skinClean:SetChecked(true)
W.skinClean.__scripts.OnClick(W.skinClean)
check(RF.Skin() == "clean" and W.skinClean:GetChecked() and not W.skinBlizzard:GetChecked() and not W.skinCompact:GetChecked(),
    "ticking the flat one switches to it, exclusively")
W.skinCompact:SetChecked(true)
W.skinCompact.__scripts.OnClick(W.skinCompact)
check(RF.Skin() == "compact" and W.skinCompact:GetChecked() and not W.skinClean:GetChecked(), "ticking the compact one switches to it")
RF.SetSkin("clean")

-- the queue label follows the width
RF.SetSkin("blizzard")
for i = 3100, 3109 do roll(i) end
check(RF.QueuedCount() >= 1, "(a big drop queues)")
RF.StopAll()
RF.SetSkin("clean")

-- 8. The time left is written on the timer bar
local function tick(fr) fr.__scripts.OnUpdate(fr, 0.1) end
RF.StopAll()
roll(3200)                                  -- a 20 second roll
f = RF.GetFrame(3200)
check(f.timeText:GetText() == "20s", "a new roll shows its full time (" .. tostring(f.timeText:GetText()) .. ")")
WOW.Advance(7.5)
tick(f)
check(f.timeText:GetText() == "13s", "it counts down, rounded up (" .. tostring(f.timeText:GetText()) .. ")")
WOW.Advance(20)
tick(f)
check(f.timeText:GetText() == "0s", "it stops at zero (" .. tostring(f.timeText:GetText()) .. ")")
RF.StopAll()
WOW.FireEvent("START_LOOT_ROLL", 3201, 90000)
INFO[3201] = { id = 7001, name = "Real Item", quality = 4, canNeed = true }
RF.Start(3201, { texture = 135000, name = "Real Item", quality = 4, canNeed = true, canGreed = true }, GetLootRollItemLink(3201), 90000)
f = RF.GetFrame(3201)
check(f and f.timeText:GetText() == "1:30", "a long roll is written in minutes (" .. tostring(f and f.timeText:GetText()) .. ")")
RF.StopAll()

-- 9. The compact skin: a slim row, and the winner stays a few seconds
CL.OnRollGone(3201)   -- (section 8 left a retry for this roll waiting for its item)
-- rolls with a loot key look themselves up in the loot history: an empty one
C_LootHistory = { GetAllEncounterInfos = function() return {} end, GetSortedInfoForDrop = function() return nil end,
    GetSortedDropsForEncounter = function() return {} end }
RF.StopAll()
RF.SetSkin("compact")
check(CL.db.rollSkin == "compact" and RF.Skin() == "compact", "the compact skin can be chosen")
C_Item.GetItemInfo = function(link) return "Real Item", link, 4, 72, 1, "Armor", "Plate", 1, "INVTYPE_LEGS" end
roll(3300, { key = 901 })
f = RF.GetFrame(3300)
check(f.skin == "compact" and f:GetWidth() == 352 and f:GetHeight() == 44, "a compact row is 352 x 44")
check(f.leader:IsShown() and f.icon.level:IsShown() and f.icon.level:GetText() == "72", "...with its line under the name and the item level on the icon")
for _, t in ipairs(ORDER) do
    local b = f.buttons[t]
    check(b.art:IsShown() and not b.label:IsShown() and b:GetWidth() == 24, "button " .. t .. " is a small picture")
end
CL.API.GetVotes = function()
    return { [1] = { { name = "Dracs", class = "DRUID", value = 61 }, { name = "Rah Bron", class = "SHAMAN", value = 96 } },
        [2] = { { name = "Zed", value = 99 } }, [0] = {}, pending = {} }
end
RF.RefreshVotes(3300)
check(f.buttons[1].count:GetText() == 2 and f.buttons[2].count:GetText() == 1, "each button says how many chose it")
check(f.leader:GetText():find("Rah Bron", 1, true) and f.leader:GetText():find("96", 1, true) and not f.leader:GetText():find("Zed", 1, true),
    "the best roll shows under the name (Need beats Greed)")
check(f.timeText:GetText() == "20s", "the timer is there, on the right")

-- answering keeps the row, with the answer lit
local given
function RollOnLoot(id, kind) given = { id, kind } end
f.buttons[1].__scripts.OnMouseDown(f.buttons[1])
f.buttons[1].__scripts.OnClick(f.buttons[1], "LeftButton")
check(given and given[1] == 3300 and given[2] == 1, "a click rolls Need")
check(RF.GetFrame(3300) == f and f.answered == 1, "the row stays")
check(f.buttons[1]:GetAlpha() == 1 and f.buttons[2]:GetAlpha() < 1 and f.buttons[0]:GetAlpha() < 1, "...with the answer lit, the others dimmed")
given = nil
f.buttons[2].__scripts.OnMouseDown(f.buttons[2])
f.buttons[2].__scripts.OnClick(f.buttons[2], "LeftButton")
check(given == nil and not RF.Answer(3300, 2, false), "it cannot be answered twice")
check(#RF.VisibleFrames() == 0, "controller mode leaves it alone")

-- the roll closes, then the winner is known
CL.OnRollGone(3300)
check(RF.GetFrame(3300) == f and f.ended, "when the roll closes the row stays")
check(f.leader:GetText():find("Rolls closed", 1, true) and f.buttons[1].count:GetText() == 2, "...saying so, with the counters as they were")
RF.ShowResult(901, { winner = { name = "Rah Bron", class = "SHAMAN", value = 96 } })
check(f.leader:GetText():find("Rah Bron", 1, true) and f.leader:GetText():find("96", 1, true) and not f.won, "then the winner")
WOW.Advance(4)
check(RF.GetFrame(3300) == f, "it is still there after 4 seconds")
WOW.Advance(1.5)
check(RF.GetFrame(3300) == nil and RF.ActiveCount() == 0, "and gone after about 5")

-- you win
roll(3301, { key = 902 })
f = RF.GetFrame(3301)
RF.Answer(3301, 2, false)
CL.OnRollGone(3301)
RF.ShowResult(902, { winner = { name = "You", isSelf = true, value = 77 } })
check(f.won and f.leader:GetText():find("You", 1, true), "your own win is marked")
RF.StopAll()

-- the result may come before the game closes the roll
roll(3302, { key = 903 })
f = RF.GetFrame(3302)
RF.ShowResult(903, { winner = { name = "Dracs", class = "DRUID", value = 50 } })
check(f.ended and f.leader:GetText():find("Dracs", 1, true), "a winner announced first closes the row")
CL.OnRollGone(3302)
WOW.Advance(4)
check(RF.GetFrame(3302) == f, "...and the later close changes nothing")
WOW.Advance(2)
check(RF.GetFrame(3302) == nil, "(it still leaves after about 5 seconds)")

-- everybody passed; and a roll with no winner at all
roll(3303, { key = 904 })
f = RF.GetFrame(3303)
CL.OnRollGone(3303)
RF.ShowResult(904, { allPassed = true })
check(f.leader:GetText():find("Everyone passed", 1, true), "everybody passed is said")
RF.StopAll()
roll(3304)   -- no key: the game will never name a winner here
f = RF.GetFrame(3304)
CL.OnRollGone(3304)
check(f and f.ended, "a roll with no winner to wait for still closes gently")
WOW.Advance(5.5)
check(RF.GetFrame(3304) == nil, "...and leaves")

-- a pass closes the row at once
roll(3305)
RF.Answer(3305, 0, false)
check(RF.GetFrame(3305) == nil, "passing closes the row at once")

-- the other skins are untouched: closing a roll drops the frame at once
RF.SetSkin("clean")
roll(3306, { key = 905 })
CL.OnRollGone(3306)
check(RF.GetFrame(3306) == nil, "in the other skins the roll's frame goes when the roll does")

-- the simulator (/cll sim) goes through the same road
RF.SetSkin("compact")
local simID = CL.Sim.StartItem(2589)
local sf = RF.GetFrame(simID)
check(sf and sf.skin == "compact" and sf.lootKey == simID, "a simulated roll opens a compact row")
RF.Answer(simID, 2, false)
check(RF.GetFrame(simID) == sf and sf.answered == 2, "answering it keeps the row")
WOW.Advance(4)   -- the simulated game closes the roll one to three seconds later and announces the winner
check(sf.ended and sf.resultShown and sf.leader:GetText():find("|T", 1, true), "the winner is shown on the row")
WOW.Advance(6)
check(RF.GetFrame(simID) == nil, "and the row goes")
RF.StopAll()

-- a row kept for its winner does not survive a change of skin
RF.SetSkin("compact")
roll(3307, { key = 906 })
CL.OnRollGone(3307)
check(RF.GetFrame(3307) ~= nil, "(a row waiting)")
RF.SetSkin("clean")
check(RF.GetFrame(3307) == nil, "switching skin drops it")
RF.StopAll()
CL.API.GetVotes = nil

io.write(("%d checks, %d failures\n"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
