-- VICE KNIGHT: a small menu for the suit, the cars, the cape, the fight, the flight and the Bat-Signal. Story mode only.
--
--   OPEN           controller: hold D-pad left, then B (or VIEW, then D-pad up).  keyboard: the K key.  CLOSE: B
--   IN THE MENU    D-pad up / down: row.  D-pad left / right: change it.  A: do it, or open a page.  B: back, and out
--                  keyboard: arrows, Enter, Backspace
-- Only these buttons belong to the menu while it is open: the game doesn't get them, and he can't jump or climb.
-- Sticks, triggers, Y, LB, RB go on working, and X / Space for the glide in the air.
-- It only sends words to the other scripts (batman:set, batman:do). Without it they run as ever.
-- To remove it: delete this file.

-- ===== change a number here, save, and it reloads while the game runs =====
local KEY = "K"
local PAD_HOLD, PAD_PRESS = "VIEW", "DPAD_UP"
local PAD_HOLD_2, PAD_PRESS_2 = "DPAD_LEFT", "B"      -- the way that surely works: VIEW opens the game's map
local LEFT_FIRST = 0.15     -- D-pad left has to be down alone this long before B counts
local SIZE = 1.0            -- how big: 0.8 to 1.3
local RIGHT = true          -- on the right side of the screen; false: on the left
local HINT = 6.0            -- once after the start of the game it says for so many seconds how to open the menu. 0 = never
local VIEW_FIRST = 0.25     -- VIEW has to be held this long before D-pad up counts, so that it never opens by accident
-- =============================================================================

local TAG = "[vice-knight] "
local input, ui = vise.input, vise.ui
local N = vise.native.call
local function log(s) vise.log(TAG .. s) end
local bad = {}
local function game(name, sig, ...)
    local r = table.pack(pcall(N, name, sig, ...))
    if r[1] then return r[2], r[3], r[4] end
    if not bad[name] then bad[name] = true; log("call failed: " .. name .. ": " .. string.sub(tostring(r[2]), 1, 120)) end
    return nil
end
-- a call that was running when the game closed stays off at the next start
local trial, trial_left = {}, nil
local function first(name)
    local s = trial[name]
    if s == nil then
        s = vise.storage.get("try_" .. name) or ""
        if s == "testing" then s = "off"; vise.storage.set("try_" .. name, s); log("the game closed at \"" .. name .. "\" last time, so that stays off") end
        trial[name] = s
    end
    if s == "" then trial[name], trial_left = "testing", 2.5; vise.storage.set("try_" .. name, "testing") end
    return trial[name] ~= "off"
end
local function tested(to)
    for name, s in pairs(trial) do if s == "testing" then trial[name] = to; vise.storage.set("try_" .. name, to) end end
    trial_left = nil
end

-- ===== the pages =====
-- by: whose row it is. A row whose script isn't there is grey
local function onoff(key, name, by, help, std) return { kind = "onoff", key = key, name = name, by = by, help = help, std = std ~= false } end
local function slide(key, name, by, lo, hi, step, std, help) return { kind = "slide", key = key, name = name, by = by, lo = lo, hi = hi, step = step, std = std, help = help } end
local function pick(key, name, by, names, from, std, help) return { kind = "pick", key = key, name = name, by = by, names = names, from = from, std = std, help = help } end
local function act(what, name, by, help, more) return { kind = "act", what = what, name = name, by = by, help = help, more = more } end
local function words(a, b) return { kind = "words", name = a, value = b } end
local PAGES = {
    { id = "car", name = "Batmobile", help = "Spawn one, drive, jet, gun, in and out", rows = {
        act("swap", "Swap to the other Batmobile", "car", "Sit at the wheel: the other one takes its place"),
        act("repair", "Repair", "car", "Makes the one you use or stand next to as good as new"),
        pick("drive.mode", "Drive", "car", { "Plain truck", "Strong", "Sport" }, 0, 1, "How hard it pulls. Strong is the normal one"),
        onoff("jet.on", "Jet", "car", "Press the left stick while driving (Shift)"),
        slide("jet.size", "Jet flame", "car", 0.5, 1.5, 0.1, 1.0, "How long and wide the flame gets"),
        onoff("gun.on", "Roof gun", "car", "LB fires while driving (left mouse button)"),
        onoff("roof.on", "Batman way in and out", "car", "Y / F. Off: he uses the door like any driver"),
        onoff("eject.on", "Leap out at speed", "car", "X and Y together while driving: up and into the glide"),
        act("call", "Call the Batmobile", "car", "It drives to you. Hold D-pad left, then Y / L"),
        onoff("call.on", "Calling it", "car", "Off: the button does nothing"),
    } },
    { id = "suit", name = "Suit", help = "Change what he wears, at once", rows = {} },
    { id = "cape", name = "Cape", help = "How the cape moves. Every change shows at once", rows = {
        onoff("cape.physics", "Cape physics", "glide", "Off: the cape as it was before"),
        slide("cape.stiff", "Stiffness", "glide", 0.0, 1.0, 0.1, 0.5, "Low: thin and soft. High: heavy leather"),
        slide("cape.weight", "Weight", "glide", 0.0, 1.0, 0.1, 0.5, "Low: it floats. High: it hangs and swings late"),
        slide("cape.wind", "Wind", "glide", 0.0, 2.0, 0.2, 1.0, "How much wind and speed get hold of it"),
    } },
    { id = "fight", name = "Fight", help = "Strikes, counters, takedowns, people to fight", rows = {
        onoff("fight.on", "Batman fight", "glide", "X / R near somebody. Off: he fights like Jason"),
        pick("fight.back", "They strike back", "glide", { "Never", "Normal", "Often" }, 0, 1, "Y / T counters when the sign shows over somebody"),
        pick("fight.hard", "Difficulty", "glide", { "Easy", "Normal", "Hard" }, 0, 1, "How often they come, how exact the counter must be"),
        onoff("fight.takedown", "Takedown", "glide", "X + Y / Z: when he is weak, or after 5 hits in a row"),
        onoff("fight.count", "Hit count", "glide", "The number of hits in a row on the right"),
        onoff("fight.slow", "Slow last hit", "glide", "A moment of slow motion when the last one goes down"),
        onoff("fx.on", "Sparks, dust, smoke", "glide", "Off can help if the picture gets slow"),
        act("fighters", "Three opponents", "glide", "Three people come who fight you, for trying things out"),
        act("clear_fighters", "Send them away", "glide", "Takes away the three from the row above"),
        act("heal", "Heal", "glide", "Full health for you"),
    } },
    { id = "gadgets", name = "Gadgets", help = "Batarang, smoke bomb, marks", rows = {
        onoff("batarang.on", "Batarang", "glide", "D-pad right twice / B. With this menu open: B only"),
        onoff("glide.takedown", "Glide takedown", "glide", "In the glide, Y / T while somebody is marked"),
        onoff("target.choose", "Choose targets", "glide", "Hold D-pad right / B, right stick / Q, E. Up / F: one more"),
        onoff("target.aim", "Aimed throw", "glide", "He draws and aims while you choose. Off: quick throw"),
        onoff("target.anybody", "People who don't fight", "glide", "On: they can be picked if no enemy is there", false),
        slide("target.marks", "Marks", "glide", 0.0, 1.5, 0.1, 1.0, "How strong the marks on people and places are"),
        onoff("smoke.on", "Smoke bomb", "glide", "D-pad down twice / N. People lose you in the smoke"),
        slide("smoke.size", "Smoke, how big", "glide", 3.0, 7.0, 0.5, 4.5, "How far the smoke reaches, in metres"),
        slide("smoke.time", "Smoke, how long", "glide", 4.0, 14.0, 1.0, 8.0, "How many seconds it stays"),
        slide("smoke.thick", "Smoke, how thick", "glide", 0.5, 1.5, 0.1, 1.0, "Thinner costs less if the picture gets slow"),
        onoff("claw.on", "Batclaw", "glide", "D-pad left twice / G with an enemy marked: pulls him over"),
    } },
    { id = "flight", name = "Flight", help = "Glide and grapple", rows = {
        onoff("glide.on", "Glide", "glide", "Hold X / Space in the air"),
        onoff("grapple.on", "Grapple", "glide", "D-pad left twice / G. With this menu open: G only"),
        slide("hook.mark", "Grapple mark", "glide", 0.0, 1.0, 0.1, 1.0, "Shows what the grapple takes"),
        onoff("hook.vehicles", "Grapple to vehicles", "glide", "Cars, boats and helicopters too"),
        onoff("perch.on", "Rooftop perch", "glide", "He crouches on a roof edge. B / Ctrl there, X to dive"),
        onoff("perch.grapple", "Perch after the grapple", "glide", "Let go of the stick and he stays. Hold it, he runs on"),
        onoff("perch.camera", "Perch camera", "glide", "The picture goes back and shows what is below"),
        slide("perch.marks", "Marks from the perch", "glide", 0.0, 1.0, 0.1, 1.0, "People in reach of a glide"),
        onoff("view.settle", "View comes up on landing", "glide", "After a steep glide it doesn't stay on the ground"),
        onoff("smoke.landing", "Landing smoke", "glide", "The burst of dust and the ring under a hard landing"),
        act("test_glide", "Test a glide", "glide", "Lifts you 80 m up and lets you fall. Hold X / Space"),
    } },
    { id = "landing", name = "Landing", help = "One knee and one fist down, from high up", rows = {
        onoff("hero.on", "Superhero landing", "glide", "One knee, one fist: after a dive or glide from high up"),
        onoff("hero.glide", "Also out of a glide", "glide", "He drops just above the ground. Stick back: glide on"),
        slide("hero.height", "From this height", "glide", 8.0, 40.0, 1.0, 14.0, "Metres. Lower than that he lands normally"),
        slide("hero.hold", "Time on the knee", "glide", 0.2, 2.0, 0.05, 0.95, "Seconds. Push the stick to get up sooner"),
        slide("hero.cloud", "Smoke", "glide", 0.0, 1.5, 0.1, 1.0, "Smoke that covers him for a moment"),
        slide("hero.ring", "Shockwave", "glide", 0.0, 1.0, 0.1, 1.0, "The ring of dust over the ground"),
        slide("hero.push", "Push people", "glide", 0.0, 1.5, 0.1, 1.0, "People who fight him fall or stagger"),
        slide("hero.jolt", "Jolt", "glide", 0.0, 1.5, 0.1, 1.0, "How hard the picture shakes when he lands"),
        slide("hero.film", "Landing camera", "glide", 0.0, 1.0, 0.1, 1.0, "It swings down beside him. Right stick takes it back"),
        onoff("hero.lift", "View comes up", "glide", "The view turns up by itself before he lands"),
    } },
    { id = "signal", name = "Bat-Signal", help = "On or off, and where it shines", rows = {
        onoff("signal.on", "Bat-Signal at night", "signal", "Off: it fades out and stays out"),
        act("signal_here", "Shine it here", "signal", "From the highest roof around you. It stays there"),
        act("signal_downtown", "Back to downtown", "signal", "Where it stood at first"),
    } },
    { id = "crimes", name = "Crimes", help = "What happens in the city while the Bat-Signal burns", rows = {
        act("crime", "Crime now", "crimes", "Something happens near you. Look at the map", { id = "any" }),
        onoff("crimes.on", "Crimes", "crimes", "Off: nothing happens, and what is going on ends"),
        onoff("crimes.signal", "While the Bat-Signal burns", "crimes", "They begin by themselves. Off: only with the row above"),
        act("crime_end", "End it", "crimes", "Takes away the crime that is going on"),
        words("Stopped / got away", "-"),
    } },
    { id = "weather", name = "Weather", help = "Batman's own weather", rows = {
        onoff("weather.batman", "Batman weather", "weather", "Storm, fog and wind over the city. It comes in 15 s", false),
        pick("weather.strength", "Strength", "weather", { "Light", "Normal", "Full" }, 1, 2, "How thick the rain and the fog are"),
        onoff("weather.night", "Only at night", "weather", "From half past seven in the evening to half past six", false),
        slide("weather.lightning", "Lightning", "weather", 0.0, 2.0, 0.25, 1.0, "How often it flashes. 0: never"),
    } },
    { id = "voice", name = "Voice", help = "What he says, and how he stands", rows = {
        onoff("voice.on", "Voice", "voice", "Talk: click the right stick, or J"),
        slide("voice.volume", "Volume", "voice", 0.0, 1.5, 0.1, 1.0, "How loud he talks"),
        slide("voice.often", "How often", "voice", 0.0, 2.0, 0.2, 1.0, "By himself. The talk button always answers"),
        onoff("voice.posture", "Calm postures", "voice", "Now and then, only while he stands around"),
    } },
    { id = "sound", name = "Sound", help = "How loud each thing is", rows = {
        slide("sound.glide", "Glide wind", "glide", 0.0, 1.0, 0.1, 1.0, "The wind while he glides"),
        slide("sound.dive", "Dive wind", "glide", 0.0, 1.0, 0.1, 1.0, "The rush while he falls head first"),
        slide("sound.grapple", "Grapple", "glide", 0.0, 1.0, 0.1, 1.0, "The shot and the winch"),
        slide("sound.hit", "Hits", "glide", 0.0, 1.0, 0.1, 1.0, "Strikes, counters and knock-outs"),
        slide("jet.sound", "Jet", "car", 0.0, 1.0, 0.1, 1.0, "The roar at the back of the car"),
        slide("gun.sound", "Roof gun", "car", 0.0, 1.0, 0.1, 1.0, "The gun on the roof"),
    } },
    { id = "help", name = "All buttons", help = "Controller on the left, keyboard on the right", rows = {
        words("Grapple", "D-pad left x2   G"), words("   pull harder", "hold X   Space"), words("Glide", "hold X in the air   Space"), words("Glide, nothing held", "Page Up"),
        words("Batarang", "D-pad right x2   B"), words("Strike", "X   R"), words("Counter", "Y   T"), words("Dodge", "A in a fight   C"),
        words("Takedown", "X + Y in a fight   Z"), words("Batarang, choose", "hold D-pad right   hold B"), words("   next / cancel", "right stick / B   Q, E"),
        words("Takedown from the glide", "Y on a mark   T"), words("Batclaw", "D-pad left x2 on a mark   G"), words("Perch on a roof edge", "B at the edge   Ctrl"), words("   out of the air", "B just before landing   Ctrl"), words("   dive / stand up", "X / B   Space / Ctrl"), words("Call the Batmobile", "hold D-pad left, Y   L"), words("Smoke bomb", "D-pad down x2   N"), words("Talk", "click right stick   J"),
        words("Into / out of the car", "Y   F"), words("Leap out at speed", "X + Y   Space + F"), words("Roof gun", "LB   left mouse"), words("Jet", "left stick   Shift"),
        words("Bat-Signal to blue pin", "Page Down"), words("Flight on / off", "F9"), words("Batarang test display", "End"), words("This menu", "hold D-pad left, B   K"),
    } },
}
local BY_ID, OF = {}, {}                 -- page by its id; row by its key
for _, p in ipairs(PAGES) do
    BY_ID[p.id] = p
    local values = false
    for _, r in ipairs(p.rows) do if r.key then OF[r.key] = r; values = true end end
    if values then p.rows[#p.rows + 1] = { kind = "reset", name = "Reset to standard", help = "Puts every row of this page back" } end
end

-- ===== the cars and the suits: other people's tables, looked up once =====
local suits, suits_why, cars = nil, nil, nil
local SHOW = { b89 = "Batmobile 1989" }  -- what he calls it
local QUICK = { kind = "quick", name = "Quick", at = 1, list = {} }
do
    local fine, t = pcall(require, "batmobile_cars")
    if fine and type(t) == "table" and type(t.list) == "table" then
        cars = 0                         -- only those that are finished
        for i = math.min(#t.list, 6), 1, -1 do
            local c = t.list[i]
            if type(c) == "table" and c.id and c.name and c.ready ~= false then
                cars = cars + 1
                table.insert(BY_ID.car.rows, 1, act("spawn", "Spawn: " .. (SHOW[c.id] or string.sub(tostring(c.name), 1, 22)), "car", "Puts it on the road in front of you", { id = c.id }))
            end
        end
        for _, r in ipairs(BY_ID.car.rows) do if r.what == "spawn" then QUICK.list[#QUICK.list + 1] = r end end
        if cars < 2 then for i, r in ipairs(BY_ID.car.rows) do if r.what == "swap" then table.remove(BY_ID.car.rows, i); break end end end
    end
    fine, t = pcall(require, "batman_suits")
    if fine and type(t) == "table" and type(t.list) == "function" and type(t.wear) == "function" then suits = t
    else suits_why = "The file lib\\batman_suits.luau isn't there" end
end
local worn, wanted = nil, nil
local function read_suits()              -- when the page opens and after a change, never in the drawing
    local rows = {}
    if suits then
        local fine, list = pcall(suits.list)
        if fine and type(list) == "table" then
            for i = 1, math.min(#list, 12) do
                local s = list[i]
                if type(s) == "table" and s.id then rows[#rows + 1] = { kind = "suit", id = s.id, name = string.sub(tostring(s.name or s.id), 1, 30), help = "A: put it on" } end
            end
            local ok, id = pcall(suits.worn)
            worn = ok and id or nil
            suits_why = #rows == 0 and "No suit is installed" or nil
        else suits_why = "The suits can't be read"; if not fine then log("suits: " .. string.sub(tostring(list), 1, 150)) end end
    end
    local n = #QUICK.list                -- "Swap suit" is there as soon as there are two
    local last = QUICK.list[n]
    if #rows >= 2 and not (last and last.kind == "swapsuit") then QUICK.list[n + 1] = { kind = "swapsuit", name = "Swap suit", help = "Puts on the next suit" }
    elseif #rows < 2 and last and last.kind == "swapsuit" then QUICK.list[n] = nil end
    QUICK.at = math.clamp(QUICK.at, 1, math.max(1, #QUICK.list))
    if #rows == 0 then rows[1] = { kind = "words", name = suits_why or "No suit is installed", value = "" } end
    BY_ID.suit.rows = rows
end

-- ===== the values. Only what he has changed is kept and sent, so the others keep their own standard =====
local have, dirty, told = {}, nil, nil
do
    local old = vise.storage.get("values")
    if type(old) == "table" then
        for key, v in pairs(old) do
            local r = OF[key]
            if r then
                if r.kind == "onoff" and type(v) == "boolean" then have[key] = v
                elseif r.kind == "slide" and type(v) == "number" and v == v then have[key] = math.clamp(v, r.lo, r.hi)
                elseif r.kind == "pick" and type(v) == "number" and r.names[v - r.from + 1] then have[key] = v end
            end
        end
    end
end
local function value(r) local v = have[r.key]; if v == nil then return r.std end; return v end
local function save(now)
    if not dirty then return end
    if told and (now or dirty <= 0.0) then log("set: " .. told); told = nil end
    if now or dirty <= 0.0 then dirty = nil; vise.storage.set("values", have) end
end
local function emit(name, t)
    if not (vise.events and vise.events.emit) then return 0 end
    local fine, n = pcall(vise.events.emit, name, t)
    return fine and tonumber(n) or 0
end
local function tell_all() for key, v in pairs(have) do emit("batman:set", { key = key, value = v }) end end
local function set(r, v)
    if v == value(r) then return end
    have[r.key], dirty = v, 1.0
    emit("batman:set", { key = r.key, value = v })
    told = r.name .. " = " .. tostring(v)                     -- written down when it stands still for a second (a slider would fill the log)
end

-- ===== who is there =====
-- hello says it. For a script that doesn't say hello the number of listeners tells whether anybody listens at all
local WHO = { glide = "glide", batman = "glide", grapple = "glide", batman_grapple_glide = "glide", fight = "glide", cape = "glide",
    car = "car", batmobile = "car", signal = "signal", batman_signal = "signal", light = "signal", voice = "voice", crimes = "crimes", weather = "weather" }
local here, listeners, look = {}, 0, 0.0
local NAME = { glide = "Batman script", car = "Batmobile script", signal = "Bat-Signal script", voice = "voice script", crimes = "crimes script", weather = "weather script" }
local knows = {}                         -- a script can say which words it knows: then a row it doesn't know is grey
local function alive(r)
    if r.kind == "swapsuit" or r.rows then return true end
    if r.kind == "quick" then r = r.list[r.at] end
    if r.by == nil then return true end
    local k = knows[r.by]                -- a script that doesn't say which actions it can do is believed
    if k and r.key and k.keys and not k.keys[r.key] then return false end
    if k and r.what and k.does and not k.does[r.what] then return false end
    return here[r.by] == true or here[r.by] == nil and listeners > 0
end
local function why_not(r)
    if r.kind == "quick" then r = r.list[r.at] end
    if here[r.by] or listeners > 0 and knows[r.by] then return "The " .. NAME[r.by] .. " can't do this yet" end
    return "The " .. NAME[r.by] .. " isn't running"
end

-- ===== opening, moving, doing =====
local open, page, row, page_row = false, nil, 1, 1
local keys = false                       -- the device he used last: true = keyboard
local fade, moved = 0.0, 0.0             -- for the drawing
local note, note_time, note_bad = "", 0.0, false
local waits, asked = {}, {}              -- actions on their way: what -> seconds, and the row it came from
local function big(s) return string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2) end
local function say(s, wrong) note, note_time, note_bad = string.sub(s, 1, 60), 3.5, wrong == true end
local FIRST = {}                         -- the first page: the quick row, then the pages
local function first_page()
    table.clear(FIRST)
    if #QUICK.list > 0 then FIRST[1] = QUICK end
    for _, p in ipairs(PAGES) do FIRST[#FIRST + 1] = p end
end
local function rows() return page and page.rows or FIRST end
local function shut(why)
    if not open then return end
    open = false                         -- the page stays for the picture until it has faded out
    emit("batman:menu", { open = false })
    save(true)
    if why then log("closed: " .. why) end
end
local function show()
    read_suits()
    first_page()
    open, page, row, note_time = true, nil, math.clamp(page_row, 1, #FIRST), 0.0
    moved = 0.0
    listeners = emit("batman:menu", { open = true })
end
local function move(by)
    local list = rows()
    row = (row - 1 + by) % #list + 1
    moved = 0.0
end
local function put_on(id, name)
    if waits.suit then say("One moment, he is changing"); return end
    if id == worn then say("He wears it already"); return end
    local fine, ok, why = pcall(suits.wear, id)
    if fine and ok then say(name .. " ..."); waits.suit, wanted = 0.0, id
    else say(fine and tostring(why or "That didn't work") or "That didn't work", true); if not fine then log("suit: " .. string.sub(tostring(ok), 1, 150)) end end
end
local function act_on(r)
    log("picked: " .. r.name)
    if r.kind == "swapsuit" then
        local list, at = BY_ID.suit.rows, 0
        for i, q in ipairs(list) do if q.id == worn then at = i end end
        local q = list[at % #list + 1]
        put_on(q.id, q.name)
    elseif r.kind == "act" then
        if waits[r.what] then say("One moment, that is still going on"); return end
        local t = { what = r.what }
        for k, v in pairs(r.more or {}) do t[k] = v end
        if emit("batman:do", t) == 0 then say(why_not(r), true); return end
        waits[r.what], asked[r.what] = 0.0, r
        say(r.name .. " ...")
    elseif r.kind == "suit" then
        put_on(r.id, r.name)
    elseif r.kind == "reset" then
        for _, q in ipairs(page.rows) do
            if q.key and have[q.key] ~= nil then
                have[q.key], dirty = nil, 1.0
                emit("batman:set", { key = q.key, value = q.std })
            end
        end
        say("Back to standard")
    end
end
local function change(r, by, pressed)
    if r.kind == "onoff" then if pressed then set(r, not value(r)) end
    elseif r.kind == "slide" then set(r, math.clamp(math.floor((value(r) + by * r.step) / r.step + 0.5) * r.step, r.lo, r.hi))
    elseif r.kind == "pick" then if pressed then set(r, (value(r) - r.from + by) % #r.names + r.from) end end
end
local function accept()
    local r = rows()[row]
    if r.kind == "quick" then if alive(r) then act_on(r.list[r.at]) else say(why_not(r), true) end; return end
    if not page then
        page_row, page, note_time = row, r, 0.0
        if r.id == "suit" then read_suits() end
        row = 1
        moved = 0.0
        return
    end
    if not alive(r) then say(why_not(r), true); return end
    if r.kind == "onoff" or r.kind == "pick" then change(r, 1, true) elseif r.kind ~= "slide" then act_on(r) end
end
local function back()
    if page then page, row, moved, note_time = nil, page_row, 0.0, 0.0 else shut(keys and "Backspace" or "B") end
end

-- ===== the buttons =====
-- Held back from the game only while the menu needs them, frame by frame, so nothing has to be put back
-- Two things together: DISABLE keeps the game from seeing a new press, DEBOUNCE tells it that a button that is down has to be let go first
-- (that goes for everything on the same button; it is what keeps the weapon wheel shut in the car as well)
local GROUP = {
    a = { "INPUT_JUMP", "INPUT_SPRINT", "INPUT_CONTEXT", "INPUT_CONTEXT_A", "INPUT_COVER", "INPUT_FRONTEND_ACCEPT", "INPUT_GAME_MENU_ACCEPT", "INPUT_CURSOR_ACCEPT", "INPUT_MAP_MENU_ACCEPT",
        "INPUT_VEH_HANDBRAKE", "INPUT_VEH_PUSHBIKE_JUMP", "INPUT_VEH_PUSHBIKE_SPRINT", "INPUT_VEH_PUSHBIKE_PEDAL_ALT", "INPUT_MELEE_ATTACK_ALTERNATE" },
    b = { "INPUT_DUCK", "INPUT_DIVE", "INPUT_CONTEXT_B", "INPUT_CONTEXT_SECONDARY", "INPUT_CELLPHONE_CANCEL", "INPUT_FRONTEND_CANCEL", "INPUT_GAME_MENU_CANCEL", "INPUT_CURSOR_CANCEL", "INPUT_MAP_MENU_CANCEL",
        "INPUT_MELEE_ATTACK", "INPUT_MELEE_ATTACK_LIGHT", "INPUT_MELEE_ATTACK_HEAVY", "INPUT_MELEE_BLOCK", "INPUT_RELOAD" },
    up = { "INPUT_PHONE", "INPUT_FRONTEND_UP", "INPUT_GAME_MENU_UP" },
    down = { "INPUT_CHARACTER_WHEEL", "INPUT_HUD_SPECIAL", "INPUT_SPECIAL_ABILITY", "INPUT_FRONTEND_DOWN", "INPUT_GAME_MENU_DOWN" },
    left = { "INPUT_VEH_PREV_RADIO", "INPUT_HUD_QUICK_SELECT_PREV_ITEM", "INPUT_SELECT_PREV_WEAPON", "INPUT_VEH_SELECT_PREV_WEAPON", "INPUT_SWITCH_SHOULDER", "INPUT_FRONTEND_LEFT", "INPUT_GAME_MENU_LEFT" },
    right = { "INPUT_VEH_HEADLIGHT", "INPUT_VEH_HEADLIGHT_NEXT", "INPUT_VEH_NEXT_RADIO", "INPUT_HUD_QUICK_SELECT_NEXT_ITEM", "INPUT_SELECT_NEXT_WEAPON", "INPUT_VEH_SELECT_NEXT_WEAPON", "INPUT_DETONATE",
        "INPUT_FRONTEND_RIGHT", "INPUT_GAME_MENU_RIGHT" },
    view = { "INPUT_NEXT_CAMERA", "INPUT_SWITCH_CAMERA" },
}
local HOLD = {}
for name, list in pairs(GROUP) do
    for i, n in ipairs(list) do list[i] = vise.joaat(n) end
    for _, h in ipairs(list) do HOLD[#HOLD + 1] = h end
end
local PHONE = { vise.joaat("INPUT_PHONE") }
local function debounce(list) if first("debounce") then for i = 1, #list do game("PAD::_DEBOUNCE_CONTROL_ACTION", "i32,u32->", 0, list[i]) end end end
local function hold_all() for i = 1, #HOLD do game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, HOLD[i], true) end end
local function no_phone()
    game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, PHONE[1], true)
    if input.pad_is_down(PAD_PRESS) == true then debounce(PHONE) end
end
-- ===== no jump =====
-- The buttons above were not enough: he jumped all the same (Dec 29). So the jump is switched off on him, not on the button.
-- Way 1: the game's own switches "no jumping" and "no climbing" on his character; the game asks them before every jump, whatever button it was.
-- Way 2: on foot and on the ground he can't be moved at all while the menu is open; the camera stays free.
-- Way 3: a jump that starts all the same is cut short.
-- Each way comes on top of the one before. If he jumps, the next one is taken at once and kept for good.
-- Said twice a second ("batman:block"): if this script ever falls silent, batman_menu_guard.luau puts everything back.
local NO_JUMP, NO_CLIMB = 527, 528
local CAMERA_FREE = 256
local block = { on = false, way = math.clamp(math.floor(tonumber(vise.storage.get("jump_way")) or 1), 1, 3), ped = nil, before = {}, control = false, say = 0.0, read = nil, told = false }
local function flag(ped, n) return first("flag_read") and game("PED::GET_PED_CONFIG_FLAG", "h,i32->b", ped, n) == true end
local function put(ped, n, v) if first("flag") then game("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, n, v) end end
local function control(on)
    if block.control == not on then return end
    if on then block.control = false; game("PLAYER::SET_PLAYER_CONTROL", "i32,i32,i32->", 0, 1, 0)
    elseif first("control") then block.control = true; game("PLAYER::SET_PLAYER_CONTROL", "i32,i32,i32->", 0, 0, CAMERA_FREE) end
end
local function unblock()
    if not block.on then return end
    block.on = false
    control(true)
    if block.ped and vise.native.handle_valid(block.ped) then
        for n, v in pairs(block.before) do if not v then put(block.ped, n, false) end end
    end
    block.ped, block.before = nil, {}
    vise.storage.set("blocked", nil)
    emit("batman:block", { on = false })
end
local function on_the_ground(ped)        -- standing or walking: not in a car, not in the air, not in water, not limp
    local car = game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if car and vise.native.handle_valid(car) then return false end
    if game("PED::IS_PED_FALLING", "h->b", ped) == true or game("PED::IS_PED_RAGDOLL", "h->b", ped) == true or game("PED::IS_PED_SWIMMING", "h->b", ped) == true then return false end
    local up = game("ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND", "h->f32", ped)
    return type(up) == "number" and up < 1.4
end
local function keep_block(dt)            -- every frame while the menu needs it
    local ped = game("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then unblock(); return end
    if block.on and block.ped ~= ped then unblock() end                       -- the other character, or he came back after a death
    if not block.on then
        block.on, block.ped, block.say = true, ped, 0.0
        block.before = { [NO_JUMP] = flag(ped, NO_JUMP), [NO_CLIMB] = flag(ped, NO_CLIMB) }
        vise.storage.set("blocked", true)
        put(ped, NO_JUMP, true); put(ped, NO_CLIMB, true)
        block.read = flag(ped, NO_JUMP)
        if not block.told or not block.read then block.told = true; log("jump switched off on him: " .. (block.read and "yes" or "NO") .. ", way " .. block.way) end
        if not block.read and block.way < 2 then block.way = 2; log("so way 2 from now on: he stands still while the menu is open") end
    else put(ped, NO_JUMP, true); put(ped, NO_CLIMB, true) end
    if block.way >= 2 then control(not on_the_ground(ped)) end
    block.say = block.say - dt
    if block.say <= 0.0 then block.say = 0.5; emit("batman:block", { on = true, jump = block.before[NO_JUMP] ~= true, climb = block.before[NO_CLIMB] ~= true, control = block.control }) end
end
-- does he jump all the same? Not counted: a jump that was running, or already asked for, when the menu opened
local jump = { was = false, n = 0, asked = -9.0, menu = -9.0, name = "?", opened = -9.0, now = 0.0 }
local function watch_jump(dt)
    jump.now = jump.now + dt
    if input.pad_is_down("X") == true or input.is_down("SPACE") == true then jump.asked, jump.name = jump.now, input.is_down("SPACE") == true and "Space" or "X" end
    if input.pad_is_down("A") == true or input.is_down("ENTER") == true then jump.menu = jump.now end
    if not block.on then
        jump.opened = jump.now
        jump.early = jump.now - math.max(jump.asked, jump.menu) < 0.6
        jump.was = false
        return
    end
    if not first("jumping") then return end
    local is = game("PED::IS_PED_JUMPING", "h->b", block.ped) == true
    local since = jump.now - jump.opened
    if is and not jump.was and since < 0.1 or is and jump.early and since < 0.8 then jump.was = true; return end
    if is and not jump.was then
        jump.n = jump.n + 1
        if jump.n <= 5 then
            log(string.format("HE JUMPS with the menu %s, way %d: %.2f s after A / Enter, %.2f s after %s, flag reads %s", open and "open" or "just closed", block.way,
                math.min(jump.now - jump.menu, 99.0), math.min(jump.now - jump.asked, 99.0), jump.name, tostring(flag(block.ped, NO_JUMP))))
        end
        if block.way < 3 then block.way = block.way + 1; vise.storage.set("jump_way", block.way); log("from now on way " .. block.way) end
        if block.way >= 3 and first("cut") and on_the_ground(block.ped) then game("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", block.ped, false, false) end
    end
    jump.was = is
end
local B = {                              -- name, controller, keyboard, repeats
    { "up", "DPAD_UP", "UP", true }, { "down", "DPAD_DOWN", "DOWN", true }, { "left", "DPAD_LEFT", "LEFT", true }, { "right", "DPAD_RIGHT", "RIGHT", true },
    { "a", "A", "ENTER", false }, { "b", "B", "BACKSPACE", false },
}
local was, since = {}, {}
local gone = false                       -- it was closed because he can't play right now
local tail, clear = false, 0.0           -- after closing: until the buttons are let go, and a moment longer
local LAST = 0.25
local key_was = false
local left_over = false                  -- the last run ended with the jump switched off: put back once
local lead_for, ready, phone_off = 0.0, false, false   -- how long VIEW has been held alone; the phone stays away until D-pad up is let go too
local BUSY = { "A", "B", "X", "Y", "LB", "RB", "LS", "RS", "DPAD_LEFT", "DPAD_RIGHT", "DPAD_DOWN" }
local function busy_hands() for i = 1, #BUSY do if input.pad_is_down(BUSY[i]) == true then return true end end return false end
local function buttons(dt)
    local any = false
    for _, b in ipairs(B) do
        local name = b[1]
        local key = input.is_down(b[3]) == true
        local down = key or input.pad_is_down(b[2]) == true
        any = any or down
        if down then
            debounce(GROUP[name])
            if not was[name] then keys = key end       -- the runner can turn Enter into A as well: the key counts
        end
        local hit = 0
        if down and not was[name] then hit, since[name] = 1, 0.0
        elseif down and b[4] then
            since[name] = (since[name] or 0.0) + dt
            if since[name] > 0.42 then hit, since[name] = 2, since[name] - 0.085 end
        end
        was[name] = down
        if hit > 0 and open then
            local r = rows()[row]
            if name == "up" then move(-1) elseif name == "down" then move(1)
            elseif name == "left" or name == "right" then
                if r.kind == "quick" then if hit == 1 then r.at = (r.at - 1 + (name == "right" and 1 or -1)) % #r.list + 1; note_time = 0.0 end
                elseif r.key then if alive(r) then change(r, name == "right" and 1 or -1, hit == 1) elseif hit == 1 then say(why_not(r), true) end end
            elseif name == "a" then accept() elseif name == "b" then back() end
        end
    end
    return any
end

-- ===== D-pad left held, then B =====
-- batman:lead says it to the others while D-pad left is held like that: B and Y are not theirs then (perch, getting into the car)
local two = { t = 0.0, ready = false }
local NOT_TWO = { "A", "X", "LB", "RB", "LS", "RS", "DPAD_UP", "DPAD_RIGHT", "DPAD_DOWN" }
local function way_two(dt)
    if open then two.t, two.ready = 0.0, false; return false end
    local lead, press = input.pad_is_down(PAD_HOLD_2) == true, input.pad_is_down(PAD_PRESS_2) == true
    if lead then for i = 1, #NOT_TWO do if input.pad_is_down(NOT_TWO[i]) == true then lead = false; break end end end
    if not lead then two.t, two.ready = 0.0, false; return false end
    if two.t == 0.0 then two.ready = not press end                    -- B was there first: that is no way in
    two.t = two.t + dt
    if not press then two.ready = true end
    if two.t <= LEFT_FIRST then return false end
    emit("batman:lead", { on = true })
    for _, h in ipairs(GROUP.b) do game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end      -- so that he doesn't crouch
    if two.ready and press and input.pad_is_down("Y") ~= true then two.ready = false; return true end
    return false
end

-- ===== what arrives from the controller. For the log only: nobody could say why VIEW never worked =====
local ALL = { "A", "B", "X", "Y", "LB", "RB", "LT", "RT", "LS", "RS", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT", "VIEW", "MENU" }
local seen = { n = 0, at = nil, lines = 0, view = nil, timer = nil, still = 0 }
local function watch_pad(dt)
    for i = 1, #ALL do
        local b = ALL[i]
        if not seen[b] and input.pad_is_down(b) == true then
            seen[b], seen.n, seen.at = true, seen.n + 1, 20.0
            if seen.n == 1 then
                local fine, from = pcall(function() return tostring(input.pad_name()) .. ", read through " .. tostring(input.pad_backend()) end)
                log("controller: " .. (fine and from or "there"))
            end
            if b == "VIEW" then log("controller: VIEW arrives"); seen.view = 0.0 end
        end
    end
    if seen.at then
        seen.at = seen.at - dt
        if seen.at <= 0.0 then
            seen.at, seen.lines = nil, seen.lines + 1
            local list = {}
            for i = 1, #ALL do if seen[ALL[i]] then list[#list + 1] = ALL[i] end end
            if seen.lines <= 8 then log("controller: seen so far " .. table.concat(list, " ") .. "; VIEW: " .. (seen.VIEW and "yes" or "never")) end
        end
    end
    if seen.view then                                                 -- does the game stand still right after VIEW? Then its map came
        seen.view = seen.view + dt
        local t = game("MISC::GET_GAME_TIMER", "->i32")
        seen.still = t and t == seen.timer and seen.still + 1 or 0
        seen.timer = t
        if seen.still >= 4 then log(string.format("controller: the game stands still %.2f s after VIEW, so VIEW opens its map", seen.view)); seen.view = nil
        elseif seen.view > 2.0 then log("controller: the game went on after VIEW"); seen.view = nil end
    end
end

-- ===== when it has to go =====
local timer, still = nil, 0.0
local function in_the_way()
    local t = game("MISC::GET_GAME_TIMER", "->i32")
    if t and t == timer then still = still + 1 else still = 0 end
    timer = t
    if still >= 4 then return "pause menu" end
    if input.pad_is_down("MENU") == true or input.is_down("ESC") == true then return "pause menu" end
    local phone = vise.gameui and vise.gameui.phone and vise.gameui.phone.is_open
    if phone then local fine, is = pcall(phone); if fine and is == true then return "phone" end end
    local ped = game("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then return "no player" end
    if game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) == true then return "he died" end
    if first("faded") and game("CAMERA::IS_SCREEN_FADED_OUT", "->b") == true then return "black picture" end
    if first("cutscene") and game("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true then return "cutscene" end
    return nil
end

local suits_bad, worn_look, watch = nil, 0.0, nil
local kept = vise.hot and vise.hot.take and vise.hot.take() or nil      -- after a change of this file: it was shown already
local hint = HINT > 0.0 and not (type(kept) == "table" and kept.told) and { look = 0.0, good = 0.0 } or nil
if vise.hot and vise.hot.keep then vise.hot.keep(function() return { told = hint == nil or hint.left ~= nil } end) end
local function frame(dt)
    if note_time > 0.0 then note_time = note_time - dt end
    if dirty then dirty = dirty - dt; save(false) end
    if trial_left then trial_left = trial_left - dt; if trial_left <= 0.0 then tested("ok") end end
    for what, t in pairs(waits) do
        waits[what] = t + dt
        if what == "suit" and t > 0.6 then
            if math.floor(t * 4.0) ~= math.floor((t + dt) * 4.0) or t > 8.0 then read_suits() end           -- four looks a second
            if t > 8.0 or worn == wanted then waits.suit = nil; if worn == wanted then emit("batman:moment", { what = "suit" }) end; watch = worn == wanted and { id = wanted, t = 6.0 } or nil; if open then say(worn == wanted and "He wears it" or "The suit didn't load. Try it once more", worn ~= wanted) end end
        elseif t > 8.0 then
            waits[what] = nil
            local q = asked[what]
            if open then say(here[q.by] and "No answer from the " .. NAME[q.by] or why_not(q), true) end
            log("no answer to " .. what)
        end
    end
    if suits and open and not waits.suit then            -- twice a second: what he really wears. The suits file can take a change back
        worn_look = worn_look + dt
        local at = page and page.id == "suit" or not page and rows()[row] and rows()[row].kind == "quick" or watch ~= nil
        if at and worn_look >= 0.5 then
            worn_look = 0.0
            local fine, id = pcall(suits.worn)
            if fine and id then worn = id end
            if watch then
                watch.t = watch.t - 0.5
                if fine and id and id ~= watch.id then say("That suit didn't stay on", true); log("the suit was taken back: " .. tostring(id)); watch = nil
                elseif watch.t <= 0.0 then watch = nil end
            end
        end
    end
    moved = moved + dt
    fade = math.clamp(fade + (open and dt / 0.12 or -dt / 0.10), 0.0, 1.0)
    if not vise.native.available() then return end
    if suits and suits.tick then
        local fine, why = pcall(suits.tick, dt)
        if not fine then suits_bad = (suits_bad or 0) + 1; if suits_bad >= 3 then log("suits: " .. string.sub(tostring(why), 1, 150)); suits.tick = nil end end
    end
    if hint then                         -- once: three seconds after he can play
        if hint.left then hint.left = hint.left - dt; if hint.left <= 0.0 or open then hint = nil end
        else
            hint.look = hint.look + dt
            if hint.look >= 0.25 then
                hint.good = in_the_way() and 0.0 or hint.good + hint.look
                hint.look = 0.0
                if hint.good >= 3.0 then hint.left = HINT end
            end
        end
    end

    if left_over then
        local ped = game("PLAYER::PLAYER_PED_ID", "->h")
        if ped and vise.native.handle_valid(ped) then
            left_over = false
            put(ped, NO_JUMP, false); put(ped, NO_CLIMB, false)
            if first("control") then game("PLAYER::SET_PLAYER_CONTROL", "i32,i32,i32->", 0, 1, 0) end
            vise.storage.set("blocked", nil)
            log("the jump was still switched off from the last run: put back")
        end
    end

    watch_pad(dt)
    -- the way in: VIEW first, then D-pad up. While VIEW is down the phone doesn't come
    local lead = input.pad_is_down(PAD_HOLD) == true
    local press = input.pad_is_down(PAD_PRESS) == true
    -- D-pad up, after VIEW alone was held for a moment. In a fight and with the gun going other buttons are down: then it doesn't count
    -- D-pad up a little too early, but after VIEW: it opens as soon as VIEW has been down long enough
    if not lead or busy_hands() then lead_for, ready = 0.0, false
    else
        if lead_for == 0.0 then ready = not press end                -- D-pad up was there first: that is no way in
        lead_for = lead_for + dt
    end
    local combo = ready and press and lead_for > VIEW_FIRST
    if combo then ready = false end                                   -- once for each time VIEW is held
    if not press and lead_for > 0.0 then ready = true end
    -- the other way in: D-pad left held, then B. Only for opening: in the menu both have their own work
    local other = way_two(dt)
    combo = combo or other
    local key = input.is_down(KEY) == true
    phone_off = lead or phone_off and press
    if phone_off and not open then no_phone() end
    if combo or key and not key_was then
        keys = key and not combo
        if open then shut(keys and "K" or "VIEW + D-pad up"); tail, clear = true, 0.0
        else
            local why = in_the_way()
            if why then log("stays closed: " .. why)
            else
                show()
                log("open (" .. (keys and "keyboard" or other and "controller, D-pad left + B" or "controller, VIEW + D-pad up") .. ")")
                for _, b in ipairs(B) do was[b[1]] = input.pad_is_down(b[2]) == true or input.is_down(b[3]) == true; since[b[1]] = -99.0 end
            end
        end
    end
    key_was = key

    if open then
        local why = in_the_way()
        if why then shut(why); tail, clear = true, 0.0; gone = why ~= "pause menu" and why ~= "phone" end
    elseif not hint then timer = nil end
    if open or tail then keep_block(dt) end
    if open then
        hold_all()
        look = look - dt
        if look <= 0.0 then look = 1.0; listeners = emit("batman:menu", { open = true }) end      -- said again: a script may have been reloaded
        if not (lead and press) then buttons(dt) end
        if not open then tail, clear = true, 0.0 end
    elseif tail then
        if buttons(dt) or lead or key then clear = 0.0 else clear = clear + dt end
        if clear < LAST then hold_all() else tail = false end
    end
    -- a black picture, a cutscene, death, no player: all of it goes back at once, not only when the buttons are up
    if gone then tail = false; gone = false end
    if not open and not tail then unblock() end
    watch_jump(dt)
end
vise.on_tick(function(raw)
    local fine, why = pcall(frame, math.clamp(raw > 0 and raw or 1 / 60, 0.001, 0.1))
    if not fine then
        bad.n = (bad.n or 0) + 1
        if bad.n <= 3 then log("ERROR " .. string.sub(tostring(why), 1, 200)) end
        page, row = nil, 1
        if open then open = false; emit("batman:menu", { open = false }) end
        tail = false
        pcall(unblock)
    end
end)

-- ===== the picture: own colours, a V of two strokes as the mark, everything from the height of the screen =====
local INK, LINE, TEAL, TEXT, DIM, WARN = { 0.030, 0.040, 0.052 }, { 0.17, 0.22, 0.26 }, { 0.33, 0.83, 0.77 }, { 0.93, 0.95, 0.96 }, { 0.56, 0.62, 0.66 }, { 0.98, 0.62, 0.30 }
local MAX = 14                           -- rows at once, more scroll
local function foot(inside, quick)
    if keys then return inside and "Enter  do     Left / Right  value     Backspace  back" or quick and "Enter  do it     Left / Right  choose     " .. KEY .. "  close" or "Enter  open     Up / Down  row     " .. KEY .. "  close" end
    return inside and "A  do / change      < >  value      B  back" or quick and "A  do it      < >  choose      B  close" or "A  open      B  close"
end
local function draw(w, h)
    local a = fade * fade * (3.0 - 2.0 * fade)
    if a <= 0.0 then return end
    local u = h / 1080.0 * SIZE
    local W, HEAD, ROW, FOOT = 520.0 * u, 92.0 * u, 50.0 * u, 96.0 * u
    local list = rows()
    local n = math.min(#list, MAX)
    local from = math.clamp(row - math.floor(MAX / 2), 1, math.max(1, #list - MAX + 1))
    local H = HEAD + n * ROW + FOOT
    local x = (RIGHT and w - W - 56.0 * u or 56.0 * u) + (RIGHT and 1 or -1) * (1.0 - a) * 30.0 * u
    local y = math.max(40.0 * u, (h - H) * 0.42)
    local function rect(px, py, pw, ph, c, k, r) ui.draw_rect(px, py, pw, ph, c[1], c[2], c[3], k * a, r) end
    local function text(px, py, s, size, c, k, weight, align)
        size = size * u
        if ui.draw_text_px and ui.draw_text_px(px, py, s, size, c[1], c[2], c[3], k * a, weight, align) ~= false then return end
        ui.draw_text(align == 2 and px - #s * size * 0.5 or px, py, s, c[1], c[2], c[3], k * a)
    end
    rect(x, y, W, H, INK, 0.90, 10.0 * u)
    rect(x, y + 10.0 * u, 3.0 * u, H - 20.0 * u, TEAL, 0.9)
    -- the mark
    local mx, my = x + 40.0 * u, y + 30.0 * u
    ui.draw_line(mx - 13.0 * u, my, mx, my + 26.0 * u, TEAL[1], TEAL[2], TEAL[3], a, 4.0 * u)
    ui.draw_line(mx, my + 26.0 * u, mx + 13.0 * u, my, TEXT[1], TEXT[2], TEXT[3], a, 4.0 * u)
    text(x + 70.0 * u, y + 20.0 * u, "VICE KNIGHT", 28, TEXT, 1.0, 2)
    text(x + 70.0 * u, y + 53.0 * u, page and page.name or "Menu", 19, TEAL, 1.0, 1)
    if #list > MAX then text(x + W - 24.0 * u, y + 53.0 * u, row .. " / " .. #list, 18, DIM, 1.0, 0, 2) end
    rect(x + 20.0 * u, y + HEAD - 6.0 * u, W - 40.0 * u, math.max(1.0, u), LINE, 1.0)
    local right = x + W - 26.0 * u
    for i = 0, n - 1 do
        local r = list[from + i]
        local on, ry = from + i == row, y + HEAD + i * ROW
        local there = alive(r)
        local c, k = there and TEXT or DIM, there and 1.0 or 0.5
        if on then
            rect(x + 12.0 * u, ry + 2.0 * u, W - 24.0 * u, ROW - 4.0 * u, TEAL, 0.17, 6.0 * u)
            rect(x + 12.0 * u, ry + 10.0 * u, 4.0 * u, ROW - 20.0 * u, TEAL, 1.0, 2.0 * u)
        end
        local ty = ry + 12.0 * u
        text(x + 28.0 * u, ty, r.name, r.kind == "words" and 20 or 23, on and there and TEXT or c, on and 1.0 or k * 0.88, on and 1 or 0)
        if r.kind == "quick" then
            local q = r.list[r.at]
            text(right, ty, (waits[q.what or "suit"] and "...  " or "") .. "<  " .. string.gsub(q.name, ":", "") .. "  >", 20, alive(r) and (on and TEAL or TEXT) or DIM, 1.0, 1, 2)
        elseif not page then text(right, ty, ">", 21, on and TEAL or DIM, 1.0, 1, 2)
        elseif r.kind == "words" then text(right, ty, r.value, 18, on and TEXT or DIM, 1.0, 0, 2)
        elseif r.kind == "onoff" then
            local v = value(r)
            rect(right - 46.0 * u, ry + 14.0 * u, 46.0 * u, 22.0 * u, v and TEAL or LINE, v and 0.85 * k or k, 11.0 * u)
            rect(right - (v and 21.0 or 43.0) * u, ry + 17.0 * u, 16.0 * u, 16.0 * u, v and INK or DIM, k, 8.0 * u)
        elseif r.kind == "slide" then
            local v = value(r)
            local t, bw = (v - r.lo) / (r.hi - r.lo), 120.0 * u
            rect(right - bw - 52.0 * u, ry + 22.0 * u, bw, 6.0 * u, LINE, k, 3.0 * u)
            rect(right - bw - 52.0 * u, ry + 22.0 * u, math.max(6.0 * u, bw * t), 6.0 * u, TEAL, k, 3.0 * u)
            text(right, ty, string.format(r.step >= 1.0 and "%.0f" or r.step * 10.0 % 1.0 > 0.001 and "%.2f" or "%.1f", v), 20, on and TEXT or DIM, k, 1, 2)
        elseif r.kind == "pick" then text(right, ty, "<  " .. r.names[value(r) - r.from + 1] .. "  >", 20, on and TEAL or DIM, k, 1, 2)
        elseif r.kind == "suit" then if r.id == worn then text(right, ty, "worn", 19, TEAL, 1.0, 1, 2) end
        elseif r.kind == "act" and waits[r.what] then text(right, ty, "...", 22, TEAL, 1.0, 2, 2) end
    end
    -- one line for the row he is on, or what just happened; then the buttons
    local fy = y + HEAD + n * ROW + 8.0 * u
    rect(x + 20.0 * u, fy, W - 40.0 * u, math.max(1.0, u), LINE, 1.0)
    local r = list[row] or list[1]
    if note_time > 0.0 then text(x + 28.0 * u, fy + 14.0 * u, note, 19.0 * math.min(1.0, 45.0 / math.max(1, #note)), note_bad and WARN or TEAL, math.min(1.0, note_time * 2.0), 1)
    else text(x + 28.0 * u, fy + 14.0 * u, not alive(r) and why_not(r) or r.kind == "quick" and r.list[r.at].help or r.help or page and page.help or "", 18, DIM, math.min(1.0, moved / 0.10), 0) end
    text(x + 28.0 * u, fy + 48.0 * u, foot(page ~= nil, r.kind == "quick"), 17, DIM, 0.8, 0)
end
local function draw_hint(w, h)
    local a = math.min(1.0, hint.left / 0.4, (HINT - hint.left) / 0.3)
    if a <= 0.0 then return end
    local u = h / 1080.0 * SIZE
    local W, H = 480.0 * u, 48.0 * u
    local x, y = w - W - 56.0 * u, h * 0.30
    ui.draw_rect(x, y, W, H, INK[1], INK[2], INK[3], 0.86 * a, 8.0 * u)
    ui.draw_rect(x, y + 8.0 * u, 3.0 * u, H - 16.0 * u, TEAL[1], TEAL[2], TEAL[3], a)
    if ui.draw_text_px then ui.draw_text_px(x + 22.0 * u, y + 12.0 * u, "Menu: hold D-pad left, then B. Or key " .. KEY, 21.0 * u, TEXT[1], TEXT[2], TEXT[3], a, 1) end
end
ui.on_hud(function()
    if fade <= 0.0 and not (hint and hint.left) then return end
    local w, h = ui.viewport_size()
    if not w or w <= 0 or h <= 0 then return end
    if fade <= 0.0 then pcall(draw_hint, w, h); return end
    local fine, why = pcall(draw, w, h)
    if not fine and not bad.draw then bad.draw = true; log("ERROR picture: " .. string.sub(tostring(why), 1, 200)) end
end)

-- ===== the other scripts =====
if vise.events and vise.events.on then
    vise.events.on("batman:hello", function(p)
        local who = type(p) == "table" and WHO[tostring(p.from)] or nil
        for _, list in ipairs({ "keys", "does" }) do                   -- keys: its switches. does: its actions
            if who and type(p[list]) == "table" then
                knows[who] = knows[who] or {}
                knows[who][list] = knows[who][list] or {}
                for _, k in ipairs(p[list]) do knows[who][list][tostring(k)] = true end
            end
        end
        if who then if not here[who] then log(who .. " is there") end; here[who] = true end
        tell_all()
        if open then emit("batman:menu", { open = true }) end
    end)
    vise.events.on("batman:done", function(p)                  -- the result of an action, if a script says it: { what, ok, text }
        if type(p) ~= "table" or not waits[p.what] then return end
        waits[p.what] = nil
        if open then say(type(p.text) == "string" and big(p.text) or p.ok == false and "That didn't work" or "Done", p.ok == false) end
    end)
    vise.events.on("batman:crimes", function(p)                -- how many he has stopped, and how many got away
        if type(p) ~= "table" or type(p.won) ~= "number" or type(p.lost) ~= "number" then return end
        for _, r in ipairs(BY_ID.crimes.rows) do if r.kind == "words" then r.value = string.format("%d / %d", p.won, p.lost) end end
    end)
    local storm = OF["weather.batman"]
    local usual = storm.help
    vise.events.on("batman:weather", function(p)
        if type(p) ~= "table" then return end
        storm.help = value(storm) == true and p.on == false and value(OF["weather.night"]) == true and "It comes at half past seven in the evening" or usual
    end)
    -- the same in the words of the car script: { from, text }. It ends whatever that script was asked for
    vise.events.on("batman:said", function(p)
        if type(p) ~= "table" or type(p.text) ~= "string" then return end
        local who = WHO[tostring(p.from)]
        for _, q in ipairs(PAGES) do for _, r in ipairs(q.rows) do if r.kind == "act" and r.by == who and waits[r.what] then waits[r.what] = nil end end end
        if open then say(big(p.text), p.ok == false) end
    end)
end
vise.on_unload(function()
    pcall(unblock)
    if open then emit("batman:menu", { open = false }); open = false end
    save(true)
    tested("")
end)
if vise.storage.get("blocked") then left_over = true end
read_suits()
first_page()
listeners = emit("batman:who", {})       -- those that are already there say hello
tell_all()
log("test 6 loaded: hold D-pad left, then B (or VIEW + D-pad up), or " .. KEY .. ". " .. (cars and cars .. " car(s) ready" or "no car table") .. ", " .. (suits and "suits there" or "no suits file"))
