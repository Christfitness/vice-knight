-- His voice: short lines at the right moment, a talk button, and now and then a calm posture with it. Story mode only.
--
--   TALK   controller: one short click of the right stick.  keyboard: J
--          near somebody he talks to them, alone he thinks aloud. It always answers, but never cuts a line off in its first half second
--   The other scripts say what happens ("batman:moment"); this one decides whether he says something. Never two at once.
-- To remove it: delete this file and the folder batman_voice.

-- ===== change a number here, save, and it reloads while the game runs =====
local SET = {
    ON = 1,              -- 0 = he never says anything by himself, and the talk button is quiet too
    VOLUME = 1.0,        -- 0 to 1.5
    GAP = 14.0,          -- at least so many seconds between two lines he says by himself
    OFTEN = 1.0,         -- how often: 0.5 = half as often, 2 = nearly every time
    TALK = 1,            -- 0 = no talk button
    PAD = "RS", KEY = "J",
    CLICK = 0.25,        -- longer than this is the game's look behind, as always
    POSTURE = 1,         -- 0 = no postures
    POSTURE_EVERY = { 45.0, 90.0 },      -- seconds between two of them, while he only stands there
    POSTURE_FOR = { 5.0, 8.0 },          -- how long he holds one
}
-- ===========================================================================

local TAG = "[voice] "
local input, AUDIO = vise.input, vise.audio
local function log(s) vise.log(TAG .. s) end
local bad = {}
local function game(name, sig, ...)
    local fine, a, b, c = pcall(vise.native.call, name, sig, ...)
    if fine then return a, b, c end
    if not bad[name] then bad[name] = true; log("call failed: " .. name .. ": " .. string.sub(tostring(a), 1, 120)) end
    return nil
end
local trial, trial_left = {}, nil        -- a call that was running when the game closed stays off
local function first(name)
    local s = trial[name]
    if s == nil then
        s = vise.storage.get("try_" .. name) or ""
        if s == "testing" then s = "off"; vise.storage.set("try_" .. name, s); log("the game closed at \"" .. name .. "\" last time, so that stays off") end
        trial[name] = s
    end
    if s == "" then trial[name], trial_left = "testing", 3.0; vise.storage.set("try_" .. name, "testing") end
    return trial[name] ~= "off"
end
local function tested(to)
    for name, s in pairs(trial) do if s == "testing" then trial[name] = to; vise.storage.set("try_" .. name, to) end end
    trial_left = nil
end
local seed = math.floor((vise.time.clock() * 1000.0) % 2147483646) + 1
local function dice() seed = (seed * 16807) % 2147483647; return seed / 2147483647 end
local function between(t) return t[1] + (t[2] - t[1]) * dice() end

-- ===== the lines: how long each one is (seconds) =====
local LONG = { bring_it_on = 1.03, dont_make_me = 1.46, evaluate = 2.35, wont_let = 1.35, name = 0.96, crane = 3.26, decide = 3.15, control = 1.13, quick = 1.65, advice = 3.33,
    animals = 1.81, pay = 2.42, suit = 1.97, fools = 2.21, want_some = 1.0, going_down = 1.57, safe = 1.04 }
-- ===== which line fits which moment. The number: how likely it is among the others =====
local START = { going_down = 1.0, bring_it_on = 1.0, want_some = 1.0, fools = 0.8 }
local MOMENT = {                          -- chance: does he say anything at all. wait: so long after it. much: more important ones push others aside
    fight_start = { lines = START, many = { quick = 1.5, fools = 1.2, going_down = 0.6 }, chance = 0.75, wait = 0.35, much = 2 },
    fight_over = { lines = { safe = 1.0 }, chance = 0.6, wait = 1.0, much = 3 },
    combo10 = { lines = { control = 1.0 }, chance = 0.8, wait = 0.15, much = 3 },
    ko = { lines = { animals = 1.0, pay = 0.6 }, chance = 0.10, wait = 0.3, much = 1 },
    counter = { lines = { wont_let = 1.0, want_some = 0.4 }, chance = 0.12, wait = 0.2, much = 1 },
    takedown = { lines = { dont_make_me = 1.0, going_down = 0.7 }, chance = 0.35, wait = 0.9, much = 2 },
    glide_takedown = { lines = { going_down = 1.0 }, chance = 0.5, wait = 0.2, much = 2 },
    batarang_many = { lines = { decide = 1.0 }, chance = 0.4, wait = 0.1, much = 2 },
    glide = { lines = { evaluate = 1.0 }, chance = 0.18, wait = 3.5, much = 0, still = true },     -- still: only if nothing else has come since
    hero_landing = { lines = { bring_it_on = 1.0, fools = 0.5 }, chance = 0.35, wait = 1.6, much = 1 },
    suit = { lines = { suit = 1.0 }, chance = 0.9, wait = 0.7, much = 3 },
    car_in = { lines = { quick = 1.0 }, chance = 0.2, wait = 1.2, much = 0, still = true },
    batclaw = { lines = { wont_let = 1.0, going_down = 0.6 }, chance = 0.25, wait = 0.3, much = 1 },
    crime_seen = { lines = { bring_it_on = 1.0, going_down = 1.0, want_some = 0.6 }, chance = 0.7, wait = 0.6, much = 2 },
    crime_won = { lines = { safe = 1.0 }, chance = 0.7, wait = 1.8, much = 3 },
}
local TALK = {
    fight = { bring_it_on = 1.0, want_some = 1.0, going_down = 1.0, quick = 0.6, wont_let = 0.6 },
    near = { advice = 1.0, dont_make_me = 1.0, name = 0.8 },
    alone = { evaluate = 1.0, control = 0.7, pay = 0.7, animals = 0.7, crane = 0.12 },
    glide = { evaluate = 1.0, quick = 0.5 },
}
local POSTURES = {                        -- the game's own ways to stand
    { hash = 0x240964F6, name = "arms crossed", lines = { evaluate = 1.0, pay = 0.5, crane = 0.15 } },
    { hash = 0xAD5C9085, name = "on guard", lines = { evaluate = 1.0, control = 0.6, animals = 0.4 } },
}

-- ===== saying one =====
local FAR = { near = 1.0, far = 4000.0, volume = 1.0 }
local now, now_id, now_at, ends = 0.0, nil, -9.0, -9.0
local last, last_by_himself, said = nil, -99.0, {}
local nexts = nil                         -- the line that is waiting: { lines, at, much, what, still }
local opened = 0
local function open_sound()               -- in the first two frames, silently, so that the first line doesn't wait for the disk
    opened = opened + 1
    if not (AUDIO and AUDIO.play_at) then return end
    if opened == 1 then pcall(AUDIO.listener, 0.0, 0.0, 0.0, 0.0); FAR.volume = 0.0001; local fine, id = pcall(AUDIO.play_at, "batman_voice/name.wav", 0.0, 1250.0, 0.0, FAR); opened = fine and id and 1 or 2; now_id = opened == 1 and id or nil
    elseif now_id then pcall(AUDIO.stop, now_id); now_id = nil end
end
local function pick(lines)                -- never the same one twice in a row, and those he hasn't said for long first
    local sum, list = 0.0, {}
    for name, w in pairs(lines) do
        if LONG[name] and name ~= last then
            local age = now - (said[name] or -999.0)
            w = w * math.clamp(age / 150.0, 0.05, 1.0)
            sum = sum + w
            list[#list + 1] = { name, w }
        end
    end
    if #list == 0 then return nil end      -- there is only the one he has just said: then he says nothing
    table.sort(list, function(a, b) return a[1] < b[1] end)
    local x = dice() * sum
    for _, e in ipairs(list) do x = x - e[2]; if x <= 0.0 then return e[1] end end
    return list[#list][1]
end
local function hush() if now_id then pcall(AUDIO.stop, now_id) end; now_id, ends = nil, -9.0 end
local function say(name, why)
    if not name then return false end
    hush()
    FAR.volume = math.clamp(SET.VOLUME, 0.0, 1.5)
    if FAR.volume <= 0.0 then return false end
    local fine, id = pcall(AUDIO.play_at, "batman_voice/" .. name .. ".wav", 0.0, 1.0, 0.0, FAR)
    if not fine or not id then if not bad.play then bad.play = true; log("can't play " .. name .. ": " .. string.sub(tostring(id), 1, 100)) end return false end
    now_id, now_at, ends, last, said[name] = id, now, now + LONG[name], name, now
    log(name .. " (" .. why .. ")")
    return true
end

-- ===== what is going on. Looked at four times a second =====
local menu_at, fight, glide_at, came = nil, false, -9.0, 0
local see = { left = 0.0, timer = nil, still = 0, blocked = "start", ped = nil, x = 0.0, y = 0.0, z = 0.0, stands = 0.0 }
local function menu_open() return menu_at ~= nil and now - menu_at < 2.5 end
local function look(dt)
    local t = game("MISC::GET_GAME_TIMER", "->i32")
    see.still = t and t == see.timer and see.still + 1 or 0
    see.timer = t
    local ped = game("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then see.ped, see.blocked, see.stands = nil, "no player", 0.0; return end
    if see.ped ~= ped then see.ped, see.stands, nexts = ped, 0.0, nil end
    local phone = vise.gameui and vise.gameui.phone and vise.gameui.phone.is_open
    local fine, is = false, false
    if phone then fine, is = pcall(phone) end
    see.blocked = see.still >= 2 and "pause" or fine and is == true and "phone" or game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) == true and "dead"
        or first("faded") and game("CAMERA::IS_SCREEN_FADED_OUT", "->b") == true and "black picture" or first("cutscene") and game("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true and "cutscene" or nil
    local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not x then see.stands = 0.0; return end
    local far = math.abs(x - see.x) + math.abs(y - see.y) + math.abs(z - see.z)
    see.x, see.y, see.z = x, y, z
    see.stands = far < 0.04 and not see.blocked and see.stands + dt or 0.0
end
-- Does Jason say something himself right now? (Asking for any conversation at all is no use: in the real game that said yes in an empty street.)
-- Only asked before a line that comes by itself. The talk button always answers, cutscenes apart
local function game_talks() return see.ped ~= nil and vise.native.handle_valid(see.ped) and first("speech") and game("AUDIO::IS_AMBIENT_SPEECH_PLAYING", "h->b", see.ped) == true end

-- ===== a posture =====
local pose, pose_next = nil, between(SET.POSTURE_EVERY)
local BUTTONS = { "A", "B", "X", "Y", "LB", "RB", "LT", "RT", "LS", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT", "VIEW", "MENU" }
local KEYS = { "W", "A", "S", "D", "SPACE", "SHIFT", "CTRL", "C", "R", "T", "F", "G", "B", "N", "Z", "E", "Q", "K", "MOUSE1", "MOUSE2", "TAB", "UP", "DOWN", "LEFT", "RIGHT", "ENTER", "ESC" }
local function touched()
    if math.abs(input.pad_axis("LX") or 0.0) > 0.2 or math.abs(input.pad_axis("LY") or 0.0) > 0.2 then return true end
    for i = 1, #BUTTONS do if input.pad_is_down(BUTTONS[i]) == true then return true end end
    for i = 1, #KEYS do if input.is_down(KEYS[i]) == true then return true end end
    return false
end
local function free_to_stand(ped)         -- on the ground, on foot, dry, no weapon, not limp
    local car = game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if car and vise.native.handle_valid(car) then return false end
    if game("PED::IS_PED_FALLING", "h->b", ped) == true or game("PED::IS_PED_RAGDOLL", "h->b", ped) == true or game("PED::IS_PED_SWIMMING", "h->b", ped) == true then return false end
    if game("WEAPON::IS_PED_ARMED", "h,i32->b", ped, 7) == true then return false end
    local up = game("ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND", "h->f32", ped)
    return type(up) == "number" and up < 1.4
end
local function end_posture(why, hard)
    if not pose then return end
    if see.ped == pose.ped and vise.native.handle_valid(pose.ped) then
        game(hard and "TASK::CLEAR_PED_TASKS_IMMEDIATELY" or "TASK::CLEAR_PED_TASKS", "h,b,b->", pose.ped, false, false)
    end
    if why then log(string.format("posture over after %.1f s: %s", pose.t, why)) end
    pose, pose_next = nil, between(SET.POSTURE_EVERY)
end
local function start_posture()
    local ped = see.ped
    if not free_to_stand(ped) or not first("posture") then pose_next = 10.0; return end
    local heading = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    if type(heading) ~= "number" or heading ~= heading then pose_next = 30.0; return end
    local p = POSTURES[math.min(#POSTURES, math.floor(dice() * #POSTURES) + 1)]
    game("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", ped, p.hash, -1, true, 0, heading, false)
    pose = { t = 0.0, long = between(SET.POSTURE_FOR), ped = ped, name = p.name }
    log("posture: " .. p.name)
    if SET.ON ~= 0 and dice() < 0.6 and now > ends and now - last_by_himself > SET.GAP and not game_talks() then nexts = { lines = p.lines, at = now + 1.1, much = 0, what = "standing" } end
end

-- ===== every frame =====
local down_for, spoiled, key_was = nil, false, false
local LOOK_BEHIND = vise.joaat("INPUT_LOOK_BEHIND")
local function talk()
    if see.blocked or menu_open() or not see.ped then return end
    if now_id and now - now_at < 0.5 then return end                          -- the one he has just begun goes on
    local ped = game("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or ped ~= see.ped then return end
    local lines, where = TALK.alone, "alone"
    if fight then lines, where = TALK.fight, "in a fight"
    elseif now - glide_at < 2.0 then lines, where = TALK.glide, "in the air"
    elseif first("near") then
        local who = game("VISE::_POOL_FIND_NEAREST", "i32,f32,f32,f32,f32,h->h", 0, see.x, see.y, see.z, 7.0, see.ped)
        if who and vise.native.handle_valid(who) and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", who, true) ~= true then lines, where = TALK.near, "to somebody" end
    end
    nexts = nil
    say(pick(lines), "talk button, " .. where)
end
local function button(dt)
    if SET.TALK == 0 or SET.ON == 0 then return end
    local key = input.is_down(SET.KEY) == true
    if key and not key_was then talk() end
    key_was = key
    local down = input.pad_is_down(SET.PAD) == true
    if down then
        if not down_for then down_for, spoiled = 0.0, false end
        down_for = down_for + dt
        if input.pad_is_down("DPAD_RIGHT") == true or input.pad_is_down("LT") == true or input.pad_is_down("LS") == true or input.pad_is_down("VIEW") == true then spoiled = true end
    elseif down_for then
        if down_for <= SET.CLICK and not spoiled then talk() end
        down_for = nil
    end
    -- a short click would throw the camera round for a moment: on foot the look behind begins only when the click has become a hold
    if see.on_foot and not see.blocked and (not down_for or down_for <= SET.CLICK) then game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, LOOK_BEHIND, true) end
end
local function frame(dt)
    now = now + dt
    if trial_left then trial_left = trial_left - dt; if trial_left <= 0.0 then tested("ok") end end
    if not vise.native.available() then return end
    if opened < 2 then open_sound(); return end
    see.left = see.left - dt
    if see.left <= 0.0 then
        see.left = 0.25
        look(0.25)
        local car = see.ped and game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", see.ped, false)
        see.on_foot = see.ped ~= nil and not (car and vise.native.handle_valid(car))
        if see.blocked and see.blocked ~= "pause" and now_id and now < ends then hush() end
    end
    if now_id and now > ends + 0.3 then now_id = nil end
    button(dt)
    if nexts and now >= nexts.at then
        local n = nexts
        nexts = nil
        local why = SET.ON == 0 and "off" or see.blocked or menu_open() and "menu" or now < ends and "he is talking" or n.still and came ~= n.came and "something else came" or nil
        if not why and not (n.what == "standing" and not pose) and not game_talks() then
            if say(pick(n.lines), n.what) then last_by_himself = now end
        end
    end
    -- postures
    if pose then
        pose.t = pose.t + dt
        if pose.ped ~= see.ped then pose = nil; pose_next = 30.0
        elseif see.blocked or fight then end_posture(see.blocked or "a fight")
        elseif menu_open() or touched() then end_posture("he moves")
        elseif pose.t > pose.long then end_posture("done") end
        if not pose and see.ped then see.stands = 0.0; see.after = 0.8 end
    elseif see.after then                                                     -- did the game let go of it? Otherwise at once
        see.after = see.after - dt
        if see.after <= 0.0 then
            see.after = nil
            if see.ped and touched() and first("left") and game("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", see.ped, true) == true then
                log("he is still in the posture: taken out of it at once")
                game("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", see.ped, false, false)
            end
        end
    elseif SET.POSTURE ~= 0 and not fight and see.stands > 8.0 and not see.blocked and not menu_open() then
        if touched() then see.stands = 0.0
        else pose_next = pose_next - dt; if pose_next <= 0.0 then start_posture() end end
    end
end
vise.on_tick(function(raw)
    local fine, why = pcall(frame, math.clamp(raw > 0 and raw or 1 / 60, 0.001, 0.1))
    if not fine then
        bad.n = (bad.n or 0) + 1
        if bad.n <= 3 then log("ERROR " .. string.sub(tostring(why), 1, 200)) end
        pcall(end_posture)
        nexts = nil
    end
end)

-- ===== the other scripts =====
local function moment(p)
    if type(p) ~= "table" or type(p.what) ~= "string" then return end
    local what, m = p.what, MOMENT[p.what]
    came = came + 1
    if what == "fight_start" then fight = true elseif what == "fight_over" then fight = false end
    if what == "glide" or what == "dive" then glide_at = now end
    if not m or SET.ON == 0 or see.blocked or menu_open() and what ~= "suit" then return end
    if now < ends or now - last_by_himself < SET.GAP and m.much < 3 or now - last_by_himself < 4.0 then return end
    if nexts and nexts.much > m.much then return end
    local only, more = next(m.lines), nil
    more = next(m.lines, only)
    local rest = more and 1.0 or math.clamp((now - (said[only] or -999.0)) / 120.0, 0.0, 1.0)      -- a moment with a single line: that one rests for a while
    if dice() > m.chance * rest * math.max(0.0, SET.OFTEN) then return end
    local many = m.many and type(p.n) == "number" and p.n >= 3
    nexts = { lines = many and m.many or m.lines, at = now + m.wait, much = m.much, what = what, still = m.still, came = came }
end
if vise.events and vise.events.on then
    vise.events.on("batman:moment", moment)
    vise.events.on("batman:crime", function(p) if type(p) == "table" and (p.state == "seen" or p.state == "won") then moment({ what = "crime_" .. p.state }) end end)
    vise.events.on("batman:menu", function(p) menu_at = type(p) == "table" and p.open == true and now or nil end)
    local function hello() pcall(vise.events.emit, "batman:hello", { from = "voice", keys = { "voice.on", "voice.volume", "voice.often", "voice.posture" } }) end
    vise.events.on("batman:who", hello)
    vise.events.on("batman:set", function(p)
        if type(p) ~= "table" then return end
        local v = p.value
        if v == true then v = 1 elseif v == false then v = 0 end
        if type(v) ~= "number" or v ~= v then return end
        if p.key == "voice.on" then SET.ON = v; if v == 0 then hush(); nexts = nil end
        elseif p.key == "voice.volume" then SET.VOLUME = math.clamp(v, 0.0, 1.5)
        elseif p.key == "voice.often" then SET.OFTEN = math.clamp(v, 0.0, 2.0)
        elseif p.key == "voice.posture" then SET.POSTURE = v; if v == 0 then end_posture("switched off") end end
    end)
    hello()
end
vise.on_unload(function() pcall(end_posture); hush(); tested("") end)
log("test 2 loaded: talk with " .. (SET.PAD == "RS" and "a short click of the right stick" or SET.PAD) .. " or " .. SET.KEY)
