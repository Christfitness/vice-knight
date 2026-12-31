-- Crimes in the city (test 7: mugging, robbery, beating, carjacking) - story mode only
--
-- While the Bat-Signal burns, or when the menu asks for it, something bad really happens: somebody is held up in a side street, has to hand
-- over what he has, is hit, and the robber runs. Or two rob a place while a car waits for them, and race off with it. Three beat somebody
-- who is on the ground. A driver is pulled out of his car and it is gone. It goes on by
-- itself, whether anybody comes or not. One crime at a time.
-- Nobody dies, and everything made here is taken away again. To remove it: delete this file.
local SET = {
    ON = 1,                 -- 0: nothing of this at all
    SIGNAL = 1,             -- 1: by itself while the Bat-Signal burns. 0: only from the menu
    FIRST = 45.0,           -- seconds after the light has come on until the first one
    EVERY = 170.0,          -- seconds from the end of one to the next, about
    NEAR = 80.0, FAR = 150.0,       -- how far away it happens (metres)
    HOLD = 28.0,            -- how long he threatens before he takes it and hits (seconds): the time to get there
    RUN = 26.0,             -- how long he runs until he is gone
    BEAT = 42.0,            -- the beating: how long it lasts
    NOBODY = 180.0,         -- if nobody comes near for so long it ends by itself and doesn't count
    GUNMAN = 18.0,          -- a robber with a gun shoots at him for so long, then he runs
    WAIT = 20.0, COMES = 70.0,      -- the carjacking: the thief comes when Batman is this near (metres), or after so many seconds. It begins 80 to 150 m away
    CROWD = 38.0,           -- the robbery: how long they keep the people at bay before they run to the car
    SPEED = 27.0,           -- how fast they drive off (metres per second)
    CHASE = 150.0, LOSE = 330.0,    -- so long the chase lasts, and further away than this they are gone
    GUN = 1,                -- 0: nobody has a gun
    ALARM = 0.5,            -- how loud the alarm is. 0 = none
    LEAVE = 200.0,          -- further away than this everything is taken away
    ATTACK = 0.6,           -- how often a robber who sees Batman goes for him; otherwise he runs
    REST = 240.0,           -- the light stays out so long after one that ended badly
}
local ROBBERS = { "a_m_y_aa_criminalinnercity_casual_mixed_low_00", "a_m_x_aa_criminalcitycrime_casual_mixed_mid_00", "a_m_x_aa_criminalcity_casual_mixed_mid_00", "g_m_m_fap_00", "g_m_m_m7mara_00" }
local VICTIMS = { "a_f_x_aa_daywear_casual_mixed_mid_00", "a_m_x_aa_tourist_casual_mixed_low_00", "a_m_x_aa_genpop_casual_mixed_mid_00", "a_f_x_aa_activewear_casual_mixed_mid_00", "a_m_y_aa_tourist_casual_mixed_mid_00" }
local CARS = { "primo", "stanier", "emperor", "buffalo", "feroci", "intruder" }
local WORDS = {
    mugging = { name = "Mugging", won = "Mugging stopped", lost = "The robber got away" },
    robbery = { name = "Robbery", won = "Robbery stopped", some = "Robbery stopped, one got away", lost = "The robbers got away" },
    beating = { name = "Beating", won = "Beating stopped", some = "Beating stopped", lost = "They left him lying there" },
    carjack = { name = "Carjacking", won = "Carjacking stopped", lost = "The car is gone" },
}
local KINDS = { "mugging", "robbery", "beating", "carjack" }

local log = function(s) vise.log("[crimes] " .. string.sub(s, 1, 230)) end
local clock, clamp = vise.time.clock, math.clamp
local bad = {}
local function game(name, sig, ...)
    local fine, a, b, c = pcall(vise.native.call, name, sig, ...)
    if fine then return a, b, c end
    if not bad[name] then bad[name] = true; log("call failed: " .. name .. ": " .. string.sub(tostring(a), 1, 120)) end
    return nil
end
-- calls that are new in this game: if the game closes at one, it stays off from then on
local mark, sure = {}, nil
local function first(name)
    local s = mark[name]
    if s == nil then
        s = vise.storage.get("crime_" .. name) or ""
        if s == "testing" then s = "off"; vise.storage.set("crime_" .. name, "off"); log("the game closed at \"" .. name .. "\" last time, so that stays off") end
        mark[name] = s
    end
    if s == "" then mark[name] = "testing"; vise.storage.set("crime_" .. name, "testing"); sure = 3.0 end
    return s ~= "off"
end
local function emit(n, p) if vise.events and vise.events.emit then pcall(vise.events.emit, n, p) end end
local function there(h) return h and vise.native.handle_valid(h) and game("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function at(h) return game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true) end
local function flat(x, y, a, b) return math.sqrt((x - a) ^ 2 + (y - b) ^ 2) end

local hit_b, end_b, nrm_b, ent_b = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
local function ray(no, x1, y1, z1, x2, y2, z2, mask)
    buffer.fill(hit_b, 0, 0); buffer.fill(end_b, 0, 0)
    local id = game("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x1, y1, z1, x2, y2, z2, mask or 17, no, 7)
    if not id or id == 0 then return nil end
    if game("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf->i32", id, hit_b, end_b, nrm_b, ent_b) ~= 2 or buffer.readu8(hit_b, 0) == 0 then return nil end
    return buffer.readf32(end_b, 0), buffer.readf32(end_b, 4), buffer.readf32(end_b, 8)
end

-- ===== what the game's own tasks can do (K's library takes over whatever it knows) =====
local acts = nil
local cell = buffer.create(80)
local function u64(o) return string.format("0x%08X%08X", buffer.readu32(cell, o + 4), buffer.readu32(cell, o)) end
local clawed_now = function() return false end
local function run_to(h, x, y, z, speed)
    if not there(h) or clawed_now(h) then return end
    buffer.fill(cell, 0, 0)
    buffer.writef32(cell, 0, x); buffer.writef32(cell, 4, y); buffer.writef32(cell, 8, z)
    buffer.writef32(cell, 16, speed); buffer.writei32(cell, 20, 20000); buffer.writef32(cell, 32, 40000.0)
    if first("run") then game("TASK::TASK_GO_STRAIGHT_TO_COORD", "h,u64,u64,u64,u64,u64,u64,u64,u64,u64,u64->", h, u64(0), u64(8), u64(16), u64(24), u64(32), u64(40), u64(48), u64(56), u64(64), u64(72)) end
end
-- every task goes through here: only for somebody who is still there, and only when his last move is over
local clawed = {}                       -- who hangs on Batman's claw, and until when: he gets no task meanwhile
clawed_now = function(h) return (clawed[h] or 0.0) > clock() end
local function order(p, name, sig, ...)
    if not p or not there(p.h) or (clawed[p.h] or 0.0) > clock() then return end
    for _, k in ipairs({ "up", "said", "act" }) do if p[k] then pcall(acts.stop, p[k]); p[k] = nil end end
    game(name, sig, p.h, ...)
end
local function calm_down(h) game("TASK::CLEAR_PED_TASKS", "h,b,b->", h, false, false) end
local function show(h)                  -- people made by a script arrive hidden
    game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
    game("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
end

-- ===== the place =====
local spot_b, turn_b = buffer.create(16), buffer.create(16)
local function v3(b) return buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8) end
local function good(x) return type(x) == "number" and x == x and math.abs(x) < 20000.0 end
-- one try: a road out there, then a safe place for people beside it. Gives x, y, z and how good it is
local function try_place(ped, px, py, pz, room)
    local a, d = math.random() * 2.0 * math.pi, SET.NEAR + math.random() * (SET.FAR - SET.NEAR)
    local tx, ty = px + math.cos(a) * d, py + math.sin(a) * d
    if not first("road") then return nil end
    buffer.fill(spot_b, 0, 0); buffer.fill(turn_b, 0, 0)
    if game("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", tx, ty, pz, spot_b, turn_b, 1) ~= true then return nil end
    local rx, ry, rz = v3(spot_b)
    local h = buffer.readf32(turn_b, 0)
    if not (good(rx) and good(ry) and good(rz) and good(h)) or flat(rx, ry, px, py) < SET.NEAR * 0.8 or flat(rx, ry, px, py) > SET.FAR * 1.2 then return nil end
    local side = (math.random() < 0.5 and -1.0 or 1.0) * (9.0 + math.random() * 7.0)
    buffer.fill(spot_b, 0, 0)
    if game("PATH::GET_SAFE_COORD_FOR_PED", "v3,b,buf,i32->b", rx + math.cos(h) * side, ry + math.sin(h) * side, rz + 0.5, true, spot_b, 16) ~= true then return nil end
    local x, y, z = v3(spot_b)
    if not (good(x) and good(y) and good(z)) or flat(x, y, rx, ry) > 30.0 or flat(x, y, px, py) < SET.NEAR * 0.7 then return nil end
    if game("PATH::IS_POINT_ON_ROAD", "v3->b", x, y, z) == true then return nil end
    -- flat ground, and room for both
    local _, _, gz = ray(ped, x, y, z + 1.5, x, y, z - 3.0)
    local solid = gz ~= nil                                                -- no hit: the ground out there isn't loaded yet
    gz = gz or z
    for i = 0, 3 do
        local wx, wy = x + math.cos(i * math.pi * 0.5) * room, y + math.sin(i * math.pi * 0.5) * room
        local _, _, g = ray(ped, wx, wy, gz + 1.2, wx, wy, gz - 1.5)
        if g and math.abs(g - gz) > 0.35 then return nil end
        if ray(ped, x, y, gz + 1.0, wx, wy, gz + 1.0, 19) then return nil end
    end
    local score, wall, near = 0.0, nil, 9.0
    for i = 0, 7 do
        local s = i * math.pi * 0.25
        local wx, wy = ray(ped, x, y, gz + 1.2, x + math.cos(s) * 8.0, y + math.sin(s) * 8.0, gz + 1.2)
        if wx then
            score = score + 1.0                                             -- walls near: a side street
            local gap = flat(wx, wy, x, y)
            if gap < near and gap > 1.0 then near, wall = gap, { x = wx + (x - wx) / gap * 0.9, y = wy + (y - wy) / gap * 0.9 } end
        end
    end
    -- never where he can see them come
    local cx, cy, cz = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
    local seen = cx ~= nil and ray(ped, cx, cy, cz, x, y, gz + 1.3) == nil
    if seen then score = score - 20.0 end
    if not solid then score = score - 6.0 end
    -- the car: on the side of the road that is nearer to them
    local toward = (x - rx) * math.cos(h) + (y - ry) * math.sin(h) > 0.0 and 1.0 or -1.0
    return { x = x, y = y, z = gz, score = score, seen = seen, walls = score, wall = wall, road = { x = rx + math.cos(h) * toward * 2.2, y = ry + math.sin(h) * toward * 2.2, z = rz, h = h } }
end

-- ===== one crime =====
local crime, wait_until, message, message_at, lit, lit_at, wish = nil, nil, "", -99.0, false, nil, nil
local won, lost = tonumber(vise.storage.get("crime_won") or "") or 0, tonumber(vise.storage.get("crime_lost") or "") or 0
local function tell(s) message, message_at = s, clock() end
local function news(c, state) emit("batman:crime", { state = state, kind = c.kind, x = c.x, y = c.y, z = c.z, rx = c.rx, ry = c.ry }) end
-- The game takes a mark away only in a tick of the same game script that it was made in, and the ticks take turns under several. So it is asked until it is gone
local going = {}
local function took_off(id)
    local b = buffer.create(16)
    buffer.writei32(b, 0, id)
    game("MAP::REMOVE_BLIP", "buf->", b)
    return buffer.readi32(b, 0) == 0
end
local function marks_rest() for i = #going, 1, -1 do if took_off(going[i].id) or clock() > going[i].till then table.remove(going, i) end end end
local function mark_on(c)
    if first("mark") then
        local id = game("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", 0x1857A152, c.x, c.y, c.z)
        if type(id) == "number" and id ~= 0 and id ~= -1 then
            c.blip = id
            for i = #going, 1, -1 do if going[i].id == id then table.remove(going, i) end end
        else log("no mark on the map") end
    end
end
local function mark_off(c)
    if not c.blip then return end
    if not took_off(c.blip) then going[#going + 1] = { id = c.blip, till = clock() + 5.0 } end
    c.blip = nil
end
-- the police leaves him alone because of this, but only if he wasn't wanted before
local law = nil
local function calm(ped)
    if law or game("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped) ~= 0 then return end
    law = { ped = ped, wait = 0.0 }
    game("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", ped, true)
end
local function calm_over()
    if law and there(law.ped) then game("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", law.ped, false) end
    law = nil
end
-- people who were asked for, but the crime ended before they came: they are waited for and taken away the moment they arrive
local late = {}
-- cars of theirs that he has taken over: each goes when he has left it and is far away
local taken, taken_look = {}, 0.0
local function taken_step(dt)
    taken_look = taken_look - dt
    if taken_look > 0.0 then return end
    taken_look = 2.0
    local me = game("PLAYER::PLAYER_PED_ID", "->h")
    if not me or not vise.native.handle_valid(me) then return end
    local mine = game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
    local x, y = at(me)
    for i = #taken, 1, -1 do
        local car = taken[i]
        if not there(car) then table.remove(taken, i)
        elseif car ~= mine then
            local a, b = at(car)
            if x and a and flat(x, y, a, b) > SET.LEAVE then
                game("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(car))
                table.remove(taken, i)
                log("a car he had taken is gone")
            end
        end
    end
end
local function late_step()
    for i = #late, 1, -1 do
        local state, h = game("VISE::_CREATE_RESULT", "u32->i32,h", late[i].id)
        if state ~= 1 or clock() > late[i].till then
            if state == 2 and there(h) then game("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(h)); log("somebody came too late and is taken away again") end
            game("VISE::_CREATE_RELEASE", "u32->", late[i].id)
            table.remove(late, i)
        end
    end
end
local function clean(why)
    local c = crime
    crime = nil
    clawed = {}
    if not c then return end
    mark_off(c)
    for _, one in ipairs(c.asked or {}) do late[#late + 1] = { id = one.id, till = clock() + 20.0 } end
    late_step()
    local n = 0
    for _, p in ipairs(c.people) do
        if acts then pcall(acts.forget, p.h) end
        if there(p.h) then game("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(p.h)); n = n + 1 end
    end
    if acts and acts.clear then pcall(acts.clear) end                        -- what K's library made itself (a wallet)
    if c.alarm then pcall(vise.audio.stop, c.alarm); c.alarm = nil end
    if there(c.car) then
        local me = game("PLAYER::PLAYER_PED_ID", "->h")
        if me and game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false) == c.car then taken[#taken + 1] = c.car; log("he sits in their car, so it stays until he leaves it behind")
        else game("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(c.car)) end
    end
    calm_over()
    wait_until = clock() + SET.EVERY * (0.7 + math.random() * 0.6)
    log(string.format("%s: everything taken away (%s), %d people, %.0f s in all", c.kind, why, n, clock() - c.born))
    news(c, "over")
end
local function play(kind, who, with, also) if acts and acts.can and acts.can[kind] then local fine, id = pcall(acts.play, kind, who, { with = with, also = also, loop = true }); return fine and id or nil end end
local function on_feet(p)                -- as K's library knows it; without it everybody stands
    if not (acts and acts.pose) then return true end
    local fine, s = pcall(acts.pose, p.h)
    return not fine or s == "stand"
end
-- the next act straight after the last one, without letting go in between; if there is none, the last one ends
local function next_act(c, kind, who, with)
    local old = c.act
    c.act = play(kind, who, with)
    if not c.act and old then pcall(acts.stop, old) end
end
local function stop(c)
    if c.act then pcall(acts.stop, c.act); c.act = nil end
    if c.floor then pcall(acts.stop, c.floor); c.floor = nil end             -- he was just going down
    for _, p in ipairs(c.people) do if p.act then pcall(acts.stop, p.act); p.act = nil end end
end
-- an act of K's library: true as long as it loads or runs. Nobody gets another task meanwhile
local function busy(c)
    if not c.act then return false end
    local fine, s = pcall(acts.state, c.act)
    return fine and (s == "waits" or s == "runs")
end
local function finish(c, how)
    if c.ended then return end
    c.ended, c.end_at = how, clock()
    mark_off(c)
    local w = WORDS[c.kind]
    if how == "won" then won = won + 1; vise.storage.set("crime_won", tostring(won)); tell(c.some and w.some or w.won) else lost = lost + 1; vise.storage.set("crime_lost", tostring(lost)); tell(w.lost); emit("batman:signal_rest", { seconds = SET.REST }) end
    emit("batman:crimes", { won = won, lost = lost })
    log(string.format("%s: %s after %.0f s. Stopped so far %d, got away %d", c.kind, how, clock() - c.born, won, lost))
    news(c, how)
    for _, p in ipairs(c.people) do
        if p.role == "victim" and there(p.h) then
            stop(c)
            p.down = not on_feet(p)
            p.up = p.down and play("get_up", p.h) or nil
            p.thanks = how == "won" and acts ~= nil and acts.can ~= nil and acts.can.thanks == true
            if not p.up and not p.down then calm_down(p.h) end
            p.next = clock() + (p.up and 4.0 or how == "won" and 1.0 or 2.0)
        end
    end
end

local function robbers(c) local t = {}; for _, p in ipairs(c.people) do if p.role == "robber" then t[#t + 1] = p end end; return t end
local function weapon(c, p, n)
    if p.role ~= "robber" or c.kind == "carjack" or c.kind == "beating" then return "none" end
    if n == 1 and SET.GUN ~= 0 then c.armed, p.gun = true, true; return "gun" end
    return c.kind == "robbery" and "bat" or "none"
end
local function driver(c) for _, p in ipairs(c.people) do if p.role == "driver" or p.wheel and p.inside then return p end end end
local function car_for(c)
    for _ = 1, 8 do
        local name = CARS[math.random(#CARS)]
        local n = vise.mm3_64(name)
        if game("STREAMING::IS_MODEL_VALID", "u64->b", n) == true then
            local id = game("VISE::_CREATE_VEHICLE_TRACKED", "u64,v3,f32->u32", n, c.road.x, c.road.y, c.road.z + 0.8, c.road.h)
            if type(id) == "number" and id ~= 0 then c.asked[#c.asked + 1] = { id = id, role = "car", name = name } return end
        end
    end
end
local function sits(p, car) return game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", p.h, false) == car end
local function to_car(c, p, seat)
    if p.to_car or not there(c.car) then return end
    p.to_car, p.seat = true, seat
    if first("enter") then order(p, "TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", c.car, 20000, seat, 2.0, 0) end
end
local function get_out(c, p)
    p.inside, p.to_car, p.told = nil, nil, nil
    if first("leave") then order(p, "TASK::TASK_LEAVE_VEHICLE", "h,h,i32,h,u64,i32->", c.car, 0, string.rep("\0", 16), 0, 0) end
end
local function victim(c) for _, p in ipairs(c.people) do if p.role == "victim" then return p end end end
local function person(c, role, names, x, y, heading)
    for _ = 1, 12 do
        local name = names[math.random(#names)]
        local n = vise.mm3_64(name)
        if game("STREAMING::IS_MODEL_VALID", "u64->b", n) == true and game("STREAMING::IS_MODEL_A_PED", "u64->b", n) == true then
            local id = game("VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", n, x, y, c.z + 1.0, heading)
            if type(id) == "number" and id ~= 0 then c.asked[#c.asked + 1] = { id = id, role = role, name = name, nr = #c.asked + 1 }; return true end
        end
    end
    return false
end
local function begin(kind, ped)
    crime = { kind = kind, born = clock(), step = "look", tries = 0, people = {}, asked = {} }
    log(kind .. ": looking for a place")
end
local function away(p, px, py)
    local x, y, z = nil, nil, nil
    if there(p.h) then x, y, z = at(p.h) end
    if not x then return end
    local dx, dy = x - px, y - py
    local n = math.max(0.1, math.sqrt(dx * dx + dy * dy))
    local tx, ty, tz = x + dx / n * 45.0, y + dy / n * 45.0, z
    buffer.fill(spot_b, 0, 0)
    if game("PATH::GET_SAFE_COORD_FOR_PED", "v3,b,buf,i32->b", tx, ty, tz, true, spot_b, 16) == true then
        local a, b, d = v3(spot_b)
        if good(a) and good(b) and good(d) and flat(a, b, px, py) > n then tx, ty, tz = a, b, d end
    end
    p.runs, p.again = true, clock() + 6.0
    if acts and acts.flee then pcall(acts.flee, p.h, px, py, z) else run_to(p.h, tx, ty, tz, 3.0) end
    p.fast = p.fast or clock() + 2.0
end
local function attack(p, ped)
    p.fights, p.fight_at = true, clock()
    if acts and acts.fight then pcall(acts.fight, p.h) else order(p, "TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", ped, 0, 16, 0, 0) end
end
-- without an act for both: he aims at the victim (or only stands there), the victim has the hands up
local function threaten(c, r, v)
    if c.armed and first("aim") then order(r, "TASK::TASK_GO_TO_ENTITY_WHILE_AIMING_AT_ENTITY", "h,h,h,f32,f32,i32,i32,u32->", v.h, v.h, 1.0, 1.4, 0, 0, 0)
    else order(r, "TASK::TASK_STAND_STILL", "h,i32->", 60000) end
    v.act = play("hands_up", v.h)
    if not v.act and first("hands") then order(v, "TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->", 60000, r.h, -1, 0) end
end
-- the mugging, step by step. t: seconds in this step
-- is anybody still held? Then they stay in their scene, and the time until they leave doesn't run
local function waiting(c)
    if c.car_held then return true end
    for _, p in ipairs(c.people) do if p.held and not p.gone and not p.out then return true end end
    return false
end
local STEPS = {}
local FIRST = { mugging = "hold", robbery = "crowd", beating = "beat", carjack = "come" }
function STEPS.hold(c, t)
    local r, v = robbers(c)[1], victim(c)
    if not c.held then
        c.held = true
        c.act = play("holdup", r.h, v.h)
        if not c.act then threaten(c, r, v) end
    elseif c.act and t > 1.0 and not busy(c) then
        c.broke = (c.broke or 0) + 1
        c.act = c.broke <= 3 and play("holdup", r.h, v.h) or nil
        log("the hold-up broke off, " .. (c.act and "once more" or "the game's own aiming instead"))
        if not c.act then threaten(c, r, v) end
    end
    if t > SET.HOLD then return "hand" end
end
function STEPS.hand(c, t)
    if not c.gave then c.gave = true; if victim(c).act then stop(c) end; next_act(c, "handover", robbers(c)[1].h, victim(c).h); c.own = c.act == nil end
    if c.own and t > 4.0 or not c.own and (not busy(c) or t > 12.0) then return "hit" end
end
function STEPS.hit(c, t)
    local r, v = robbers(c)[1], victim(c)
    if not c.struck then
        c.struck = true
        next_act(c, "hit", r.h, v.h)
        c.own = c.act == nil
        if not c.act then order(r, "TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", v.h, 0, 16, 0, 0) end
    end
    if c.own and t > 4.5 or not c.own and (not busy(c) or t > 10.0) then return "run" end
end
function STEPS.run(c, t, px, py)
    if not c.fled then
        c.fled = true
        stop(c)
        for _, p in ipairs(robbers(c)) do if not p.out then away(p, px, py) end end
        local v = victim(c)
        if v and there(v.h) and on_feet(v) and first("cower") then order(v, "TASK::TASK_COWER", "h,i32,h,i32->", 60000, robbers(c)[1].h, 0) end
    end
    if t > SET.RUN then finish(c, "lost") end
end
local function blows(c, r, v)               -- the game's own blows, all of them at him. He can't be hurt
    if on_feet(v) and first("cower") then order(v, "TASK::TASK_COWER", "h,i32,h,i32->", 90000, r[1].h, 0) end
    for _, p in ipairs(r) do if there(p.h) then order(p, "TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", v.h, 0, 16, 0, 0) end end
end
-- the robbery. The first one keeps the people at bay, the other one goes in and comes out with it, then both run to the car
function STEPS.crowd(c, t)
    local r = robbers(c)
    if not c.held then
        if t < 1.2 then return nil end                                       -- his gun has to be in his hand, else the move breaks off
        c.held = true
        c.act = play("holdup", r[1].h, victim(c).h)
        for _, p in ipairs(c.people) do
            if p.role == "victim" and not (c.act and p == victim(c)) then
                p.act = play("hands_up", p.h)
                if not p.act and first("hands") then order(p, "TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->", 90000, r[1].h, -1, 0) end
            end
        end
        if not c.act then order(r[1], "TASK::TASK_STAND_STILL", "h,i32->", 90000) end
    elseif c.act and t < SET.CROWD - 3.0 and not busy(c) then
        c.broke = (c.broke or 0) + 1
        c.act = c.broke <= 2 and play("holdup", r[1].h, victim(c).h) or nil
        log("the hold-up broke off, " .. (c.act and "once more" or "the game's own aiming instead"))
        if not c.act then threaten(c, r[1], victim(c)) end
    end
    if r[2] and not r[2].went and there(r[2].h) and t > 2.5 and c.wall then r[2].went = true; run_to(r[2].h, c.wall.x, c.wall.y, c.z, 1.0) end
    if t > SET.CROWD then return "load" end
end
local function duck(c)                    -- the people get down as soon as nobody holds them any more
    for _, p in ipairs(c.people) do
        if p.role == "victim" and not p.cowers and there(p.h) then
            p.cowers = true
            if p.act then pcall(acts.stop, p.act); p.act = nil end
            if on_feet(p) and not (c.car and sits(p, c.car)) and first("cower") then order(p, "TASK::TASK_COWER", "h,i32,h,i32->", 60000, robbers(c)[1].h, 0) end
        end
    end
end
function STEPS.load(c, t)
    if not c.loaded then
        c.loaded = true
        stop(c)
        duck(c)
    end
    for i, p in ipairs(robbers(c)) do if not p.out and not p.gone and there(p.h) and t >= (i - 1) * 2.2 then to_car(c, p, i - 1) end end      -- not both at one door
    local all = true
    for _, p in ipairs(robbers(c)) do if not p.out and not p.gone and not p.inside then all = false end end
    if all or t > 16.0 then return "drive" end
end
function STEPS.drive() return nil end
-- the beating: all three round somebody on the ground, one kick after the other
function STEPS.beat(c, t)
    local r, v = robbers(c), victim(c)
    if not c.held then
        c.held, c.tries, c.tried = true, 0, -99.0
        c.floor = play("down", v.h)
        c.own = c.floor == nil
        if c.own then blows(c, r, v) else for _, p in ipairs(r) do order(p, "TASK::TASK_STAND_STILL", "h,i32->", 90000) end end
    end
    if not c.own and not busy(c) and t - c.tried > 2.0 then
        local fine, s = pcall(acts.state, c.floor)
        if not (fine and (s == "waits" or s == "runs")) or t > 8.0 then      -- he is down
            c.tries, c.tried = c.tries + 1, t
            local also = {}
            for i = 2, #r do if there(r[i].h) then also[#also + 1] = r[i].h end end
            c.act = c.tries <= 3 and play("kick", r[1].h, v.h, also) or nil
            if not c.act then c.own = true; log("the kicks don't run, the game's own blows instead"); blows(c, r, v) end
        end
    end
    if t > SET.BEAT then return "run" end
    return nil
end
-- the thief walks up to the car, but only when Batman can still get there
function STEPS.come(c, t, px, py)
    local r = robbers(c)[1]
    if not c.goes then
        if waiting(c) or flat(px, py, c.x, c.y) > SET.COMES and t < SET.WAIT then return nil end
        c.goes, c.leg, c.leg_at = t, 1, t
        run_to(r.h, c.path[1][1], c.path[1][2], c.z, 1.0)
        log(string.format("the thief walks to the car, Batman is %.0f m away", flat(px, py, c.x, c.y)))
    end
    local x, y = at(r.h)
    local to = c.path[c.leg]
    if x and flat(x, y, to[1], to[2]) < 0.9 or t - c.leg_at > 14.0 then          -- there, or he can't get there: on to the next corner
        c.leg, c.leg_at = c.leg + 1, t
        to = c.path[c.leg]
        if not to then return "pull" end
        run_to(r.h, to[1], to[2], c.z, 1.0)
    end
    return nil
end
-- the carjacking. K's library pulls the driver out; if it can't, he gets out by himself and the thief takes the wheel
function STEPS.pull(c, t)
    local r, v = robbers(c)[1], victim(c)
    if not c.held then
        c.held = true
        r.wheel, r.to_car = true, true
        if acts and acts.can and acts.can.drag_out then local fine, id = pcall(acts.play, "drag_out", r.h, { with = v.h, car = c.car }); c.act = fine and id or nil end
        c.own = c.act == nil
    end
    if not c.own and not busy(c) and not sits(r, c.car) then c.own, c.act = true, nil; log("he couldn't be pulled out, so he gets out by himself") end
    if c.own and not c.asked_out then
        c.asked_out = t
        if first("leave") then order(v, "TASK::TASK_LEAVE_VEHICLE", "h,h,i32,h,u64,i32->", c.car, 0, string.rep("\0", 16), 0, 0) end
    end
    if c.asked_out and not c.went_in and (t - c.asked_out > 6.0 or t - c.asked_out > 1.0 and not sits(v, c.car)) then
        c.went_in = true
        if first("enter") then order(r, "TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", c.car, 20000, -1, 2.0, 0) end
    end
    if r.inside and not sits(v, c.car) then c.sat = c.sat or t; if t - c.sat > 1.5 then return "drive" end end      -- a moment at the wheel first
    if t > 45.0 then clean("he didn't get the car") end
    return nil
end
-- they drive off, with whoever is in the car. Those who aren't run
local function drive_off(c, px, py)
    c.driving, c.slow = clock(), 0.0
    local d = driver(c)
    if there(c.car) and there(d.h) and first("drive") then order(d, "TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", c.car, SET.SPEED, 786468, false) end
    for _, p in ipairs(robbers(c)) do if not p.out and not p.gone and not p.inside and not p.fights and not p.runs then p.told, p.to_car = true, nil; away(p, px, py) end end
    log("they drive off" .. (c.seen and ", he is after them" or ""))
end
local function alarm(c)
    local A = vise.audio
    if SET.ALARM <= 0.0 or not (A and A.play_at and A.listener) then return end
    local x, y, z = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
    local _, _, h = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
    if x and h then pcall(A.listener, x, y, z, h) end
    if c.alarm then local fine, on = pcall(A.playing, c.alarm); if fine and on then return end end
    local fine, id = pcall(A.play_at, "batman_sounds/alarm.wav", c.x, c.y, c.z + 3.0, { volume = SET.ALARM, near = 8.0, far = 130.0 })
    c.alarm = fine and id or nil
end
local function noticed(c, text)
    if c.seen or c.ended then return end
    c.seen = clock()
    log("he is seen, " .. text)
    news(c, "seen")
    stop(c)
    if c.kind == "carjack" then for _, q in ipairs(robbers(c)) do if not q.inside then q.to_car = nil end end end
end
-- the ground. Far away it isn't loaded, and whoever is let go there falls through it. So everybody is held until it is there
local function loaded(h) return game("ENTITY::HAS_COLLISION_LOADED_AROUND_ENTITY", "h->b", h) == true end
local function hold(p, on)
    if (p.held == true) == on or not there(p.h) then return end
    p.held = on
    game("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p.h, on)
end
local function ground(c, p, x, y, z)
    if p.inside or c.car and sits(p, c.car) then                             -- whoever sits in the car is free as soon as the car is
        if p.held and not c.car_held then hold(p, false) end
        return
    end
    if not first("ground") then return end
    if not loaded(p.h) then
        if not p.held then hold(p, true); if not p.told_held then p.told_held = true; log("no ground under one of them, so he is held") end end
        game("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", x, y, z)
        return
    end
    local _, _, g = ray(p.h, x, y, z + 0.4, x, y, z - 2.6)
    if g then p.good = { x, y, z }
    elseif p.good and z < p.good[3] - 3.0 then
        hold(p, true)
        game("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", p.h, p.good[1], p.good[2], p.good[3] + 0.05, false, false, false, 0.0)
        log("one fell through the ground and is put back")
        return
    end
    if g and p.held then hold(p, false); log("the ground is there, one is let go") end
end
local function since_end(c) return clock() - c.end_at end
local function step(ped, px, py, pz, dt)
    local c = crime
    local now = clock()
    if c.step == "look" then
        for _ = 1, 2 do
            c.tries = c.tries + 1
            local b = try_place(ped, px, py, pz, c.kind == "beating" and 2.6 or 1.3)      -- three round one on the ground need more room
            if b and (c.kind == "robbery" or c.kind == "carjack") then b.score = b.score + (c.kind == "carjack" and 3.0 or b.wall and 3.0 or -10.0) - math.max(0.0, flat(b.x, b.y, b.road.x, b.road.y) - 14.0) end
            if b and (not c.best or b.score > c.best.score) then c.best = b end
        end
        if c.best and not c.best.seen and (c.best.score >= 3.0 or c.tries > 40) or c.tries >= 90 then
            if not c.best or c.best.seen then log(string.format("%s: no good place in %d tries, later again", c.kind, c.tries)); crime = nil; wait_until = now + 30.0; if c.asked_for then tell("Nowhere here for a crime. Try another street") end return end
            c.x, c.y, c.z, c.wall, c.road = c.best.x, c.best.y, c.best.z, c.best.wall, c.best.road
            log(string.format("%s: at %.0f, %.0f, %.1f, %.0f m from him, %d walls near, %d tries", c.kind, c.x, c.y, c.z, flat(c.x, c.y, px, py), c.best.score, c.tries))
            local a = math.random() * 2.0 * math.pi
            if c.kind == "robbery" and c.wall then a = math.atan2(-(c.x - c.wall.x), c.y - c.wall.y) end       -- the people stand with their backs to the wall
            local rx, ry = c.x - math.sin(a) * 1.45, c.y + math.cos(a) * 1.45
            c.rx, c.ry = rx, ry
            if c.kind == "carjack" then                                    -- he stands beside the car, between it and the pavement
                local dx, dy = c.x - c.road.x, c.y - c.road.y
                local n = math.max(0.1, math.sqrt(dx * dx + dy * dy))
                dx, dy = dx / n, dy / n
                c.x, c.y, c.z = c.road.x, c.road.y, c.road.z
                c.rx, c.ry = c.x + dx * n, c.y + dy * n                      -- he comes from the pavement
                -- to the driver's door, on the left of the car. If the pavement is on the right he goes round behind it, not through it
                local h = c.road.h
                local function beside(left, back) return { c.x - math.cos(h) * left + math.sin(h) * back, c.y - math.sin(h) * left - math.cos(h) * back } end
                c.path = { beside(2.5, 0.8) }
                if dx * math.cos(h) + dy * math.sin(h) > 0.0 then c.path = { beside(-2.4, 4.2), beside(2.4, 4.2), beside(2.5, 0.8) } end
                person(c, "victim", VICTIMS, c.x - dx * 2.6, c.y - dy * 2.6, c.road.h)
                person(c, "robber", ROBBERS, c.rx, c.ry, math.atan2(dx, -dy))
                car_for(c)
            else
                person(c, "victim", VICTIMS, c.x, c.y, a)
                person(c, "robber", ROBBERS, rx, ry, a + math.pi)
            end
            if c.kind == "beating" then
                for _, turn in ipairs({ 2.1, -2.1 }) do person(c, "robber", ROBBERS, c.x - math.sin(a + turn) * 1.6, c.y + math.cos(a + turn) * 1.6, a + turn + math.pi) end
            end
            if c.kind == "robbery" then
                local fx, fy = -math.sin(a), math.cos(a)
                person(c, "victim", VICTIMS, c.x + fy * 1.7, c.y - fx * 1.7, a)
                person(c, "robber", ROBBERS, c.x + fx * 2.2 - fy * 1.9, c.y + fy * 2.2 + fx * 1.9, a + math.pi)
                person(c, "driver", ROBBERS, c.road.x + math.cos(c.road.h) * 2.4, c.road.y + math.sin(c.road.h) * 2.4, c.road.h)
                car_for(c)
            end
            c.step, c.made = "make", now
            calm(ped)
        end
        return
    end
    if c.step == "make" then
        for i = #c.asked, 1, -1 do
            local state, h = game("VISE::_CREATE_RESULT", "u32->i32,h", c.asked[i].id)
            if state ~= 1 or now - c.made > 6.0 then
                local one = table.remove(c.asked, i)
                game("VISE::_CREATE_RELEASE", "u32->", one.id)
                if state == 2 and there(h) then
                    show(h)
                    game("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
                    if one.role == "car" then c.car, c.car_held = h, true; game("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true); game("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", h, true, true, false)
                    else
                        game("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
                        if one.role == "victim" then game("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", h, true) end
                        c.people[#c.people + 1] = { h = h, role = one.role, name = one.name, nr = one.nr }
                        hold(c.people[#c.people], true)
                    end
                else log(one.role .. " didn't come, state " .. tostring(state) .. " (" .. one.name .. ")") end
            end
        end
        if #c.asked == 0 then
            if not victim(c) or #robbers(c) == 0 then clean("somebody is missing"); return end
            if (c.kind == "robbery" or c.kind == "carjack") and not c.car then clean("the car is missing"); return end
            c.step, c.settle, c.ask = "settle", now, 0.0
        end
        return
    end
    if c.step == "settle" then
        -- it begins at once. Close to him the ground is there and they are free; further away they are held in their places and only play
        local held = 0
        for _, p in ipairs(c.people) do
            p.good = { at(p.h) }
            if not first("ground") or loaded(p.h) then hold(p, false) else held = held + 1 end
        end
        if c.car_held and (not first("ground") or loaded(c.car)) then c.car_held = nil; game("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", c.car, false) end
        if held > 0 then log(held .. " of them are held until the ground is there") end
        do
            table.sort(c.people, function(a, b) return a.nr < b.nr end)
            local d = driver(c)
            if c.kind == "robbery" then
                if not c.car or not d then clean("the car or its driver is missing"); return end
                if first("seat") then game("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", d.h, c.car, -1); d.inside = true end
            end
            local armed = 0
            for _, p in ipairs(c.people) do
                if acts and p.role == "victim" then pcall(acts.victim, p.h)
                elseif acts then if p.role == "robber" then armed = armed + 1 end; pcall(acts.robber, p.h, weapon(c, p, armed)) end
            end
            if c.kind == "carjack" then
                if not c.car then clean("the car is missing"); return end
                if first("seat") then game("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", victim(c).h, c.car, -1) end
            end
            c.step, c.since, c.shown = FIRST[c.kind], now, now + 3.0
            mark_on(c)
            tell(WORDS[c.kind].name .. " nearby, look at the map")
            log(c.kind .. ": begins")
            news(c, "starts")
        end
        return
    end
    -- clothes load for a moment: whoever is hidden again is shown again
    if c.shown and now < c.shown then for _, p in ipairs(c.people) do if there(p.h) and game("ENTITY::IS_ENTITY_VISIBLE", "h->b", p.h) ~= true then show(p.h) end end end
    if acts then pcall(acts.step, dt, ped, px, py, pz) end
    if law then
        law.wait = law.wait - dt
        if law.wait <= 0.0 then law.wait = 0.25; local n = game("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped); if type(n) == "number" and n > 0 then game("PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", ped); log("police called off") end end
    end
    -- four times a second is enough for looking around
    c.look = (c.look or 0.0) - dt
    if c.look <= 0.0 then
        c.look = 0.25
        local standing, near = 0, 1e9
        for _, p in ipairs(c.people) do
            local x, y, z = nil, nil, nil
            if there(p.h) then x, y, z = at(p.h) end
            if not x then p.gone = true                                      -- the game took him away: that is no victory
            else
                p.x, p.y, p.z = x, y, z
                p.far = math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2)
                near = math.min(near, p.far)
                ground(c, p, x, y, z)
                if p.fast and now > p.fast and not p.out then p.fast = 1e9; log(string.format("he runs, %.1f m/s", game("ENTITY::GET_ENTITY_SPEED", "h->f32", p.h) or 0.0)) end
                if p.role == "robber" and not p.out then
                    local down = game("PED::IS_PED_RAGDOLL", "h->b", p.h) == true
                    p.lies = down and (p.lies or 0.0) + 0.25 or 0.0
                    if p.lies >= 3.0 or acts and acts.out and select(2, pcall(acts.out, p.h)) == true then p.out = true; log("one robber is out") end
                    if not c.seen and not c.ended and (p.lies > 0.0 or p.far < 9.0 or p.far < 24.0 and not ray(ped, px, py, pz + 0.5, x, y, z + 0.5)) then
                        noticed(c, string.format("%.0f m", p.far))
                    end
                end
            end
            if p.inside and not p.gone and not sits(p, c.car) then p.inside, p.to_car, p.told = nil, nil, nil; log("one is out of the car again") end
            if p.role ~= "victim" and p.to_car and not p.inside and not p.out and not p.gone and sits(p, c.car) then p.inside = true; log("one is in the car") end
            if p.role == "robber" and not p.out and not p.gone and not p.away then standing = standing + 1 end
        end
        c.near = near
        if c.car_held and there(c.car) and loaded(c.car) then c.car_held = nil; game("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", c.car, false) end
        if not c.seen and not c.ended and not c.driving and now - c.born > SET.NOBODY then clean("nobody came near"); return end
        if not c.ended then
            local lost_one, beaten = false, false
            for _, p in ipairs(c.people) do lost_one = lost_one or p.gone and (p.role == "victim" or not p.out); beaten = beaten or p.role == "robber" and p.out == true end
            if lost_one and (standing == 0 and not beaten or c.kind ~= "robbery" and (not victim(c) or victim(c).gone)) then clean("somebody is gone"); return end
        end
        if c.ended then
            for _, p in ipairs(c.people) do if p.next and now > p.next then p.next = nil; if p.role == "victim" and there(p.h) then
                if p.up and not on_feet(p) and since_end(c) < 12.0 then p.next = now + 0.5        -- not on her feet yet
                elseif p.thanks then p.thanks = nil; p.said = play("thanks", p.h); p.next = now + 7.0
                elseif c.car and sits(p, c.car) then                                -- he still has his car: he drives on
                    if first("drive") then order(p, "TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", c.car, 12.0, 786468, false) end
                else if p.said then pcall(acts.stop, p.said); p.said = nil end; order(p, "TASK::TASK_WANDER_STANDARD", "h,f32,i32->", 10.0, 10) end end end end
            local seen_any = false
            for _, p in ipairs(c.people) do if p.far and p.far < 120.0 and there(p.h) and game("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", p.h) == true then seen_any = true end end
            local since = now - c.end_at
            if near > SET.LEAVE or since > 45.0 and not seen_any or since > 150.0 then clean(near > SET.LEAVE and "he is far away" or "time") end
            return
        end
        if standing == 0 then
            local any = false
            for _, p in ipairs(robbers(c)) do any = any or p.out == true; c.some = c.some or p.away == true end
            finish(c, any and "won" or "lost")
            return
        end
        if c.car then
            if c.kind == "robbery" and not c.driving and not c.stuck then alarm(c) end
            local n, inside = 0, 0
            for _, p in ipairs(robbers(c)) do if not p.out and not p.gone and not p.away then n = n + 1; if p.inside then inside = inside + 1 end end end
            local d = driver(c)
            if not c.driving and not c.stuck and d and d.inside and not d.out and there(c.car) and (c.step == "drive" or c.seen and inside > 0 and (inside == n or now - c.seen > 12.0)) then drive_off(c, px, py) end
            if c.driving then
                local x, y, z = nil, nil, nil
                if there(c.car) then x, y, z = at(c.car) end
                if not x then clean("their car is gone"); return end
                if c.blip and flat(x, y, c.bx or 0.0, c.by or 0.0) > 2.0 then c.bx, c.by = x, y; game("MAP::SET_BLIP_COORDS", "i32,v3->b", c.blip, x, y, z) end
                local far = flat(x, y, px, py)
                c.slow = (game("ENTITY::GET_ENTITY_SPEED", "h->f32", c.car) or 0.0) < 1.5 and (c.slow or 0.0) + 0.25 or 0.0
                if far > SET.LOSE or now - c.driving > SET.CHASE then
                    if inside == 0 then c.driving, c.stuck = nil, true                       -- only the driver got away
                    else for _, p in ipairs(robbers(c)) do if p.inside and not p.out then p.away = true end end end
                    log("the car got away"); return
                end
                if not d or d.gone or d.out or c.slow > 5.0 and far < 35.0 then            -- he has stopped them: everybody out
                    log("their car is stopped")
                    c.driving, c.stuck, c.seen = nil, true, c.seen or now
                    for _, p in ipairs(c.people) do if p.role ~= "victim" and p.inside and not p.out and not p.gone then get_out(c, p); p.wait = now + 2.0; if p.role == "driver" then p.role = "robber" end end end
                end
            end
        end
        if c.seen then
            for i, p in ipairs(robbers(c)) do
                if p.gone or p.away or p.inside or p.wait and now < p.wait or clawed_now(p.h) or p.held and not p.runs then continue end
                if not p.out and not p.told then
                    p.told = true
                    if p.to_car then                                         -- he is on his way to the car already
                    elseif math.random() < SET.ATTACK then attack(p, ped); log("a robber goes for him")
                    elseif c.kind == "robbery" and c.car and not c.stuck and not c.driving then to_car(c, p, i - 1); log("a robber runs to the car")
                    else away(p, px, py); log("a robber runs") end
                elseif p.fights and p.gun and not p.out and now - p.fight_at > SET.GUNMAN and p.far > 4.0 then
                    p.fights, p.gun = nil, nil
                    log("he has shot enough and runs")
                    away(p, px, py)
                elseif not p.out and p.runs and now > p.again then away(p, px, py) end
                if not p.out and p.x and (flat(p.x, p.y, px, py) > 110.0 and not p.held or p.runs and p.held and flat(p.x, p.y, px, py) > 50.0) then p.away = true; log("one robber got away") end
            end
            duck(c)
            if now - c.seen > 180.0 and not c.driving then finish(c, "lost") return end
        end
    end
    if c.ended or c.seen then return end
    if not c.driving and (not there(victim(c).h) or not there(robbers(c)[1].h)) then clean("somebody is gone"); return end
    if now - c.since > 5.0 and waiting(c) then c.since = c.since + dt end       -- the scene goes on, the time until they leave stands still
    local follow = STEPS[c.step](c, now - c.since, px, py)
    if follow and crime == c then c.step, c.since = follow, now; log(c.kind .. ": " .. follow) end
end

-- is anything going on in which this has to stop?
local function not_now(ped)
    if not ped or not vise.native.handle_valid(ped) then return "no player" end
    if game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) == true then return "he is dead" end
    if game("CAMERA::IS_SCREEN_FADED_OUT", "->b") == true then return "black picture" end
    if game("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true then return "cutscene" end
    if first("mission") and game("VISE::_IS_MISSION_ACTIVE", "->b") == true then return "a mission" end      -- its people, cars and wanted stars are its own
    return nil
end
local quiet = 0.0
local function frame(dt)
    if sure then sure = sure - dt; if sure <= 0.0 then sure = nil; for n, s in pairs(mark) do if s == "testing" then mark[n] = "ok"; vise.storage.set("crime_" .. n, "ok") end end end end
    local now = clock()
    if #late > 0 then late_step() end
    if #going > 0 then marks_rest() end
    if #taken > 0 then taken_step(dt) end
    if not crime and not wish and not (SET.ON ~= 0 and SET.SIGNAL ~= 0 and lit) then return end      -- nothing to do: nothing is asked
    local ped = game("PLAYER::PLAYER_PED_ID", "->h")
    quiet = quiet - dt
    if quiet <= 0.0 then
        quiet = 0.25
        local why = not_now(ped)
        if why then
            if crime then clean(why) end
            if wish then wish = nil; emit("batman:done", { what = "crime", ok = false, text = "Not now: " .. why }) end
            return
        end
    end
    if not ped then return end
    local px, py, pz = at(ped)
    if not px then return end
    if wish then
        local kind = wish
        wish = nil
        if SET.ON == 0 then emit("batman:done", { what = "crime", ok = false, text = "Crimes are switched off" }); return end
        if crime then emit("batman:done", { what = "crime", ok = false, text = "There is one already, look at the map" }); return end
        begin(kind, ped); crime.asked_for = true
        emit("batman:done", { what = "crime", ok = true, text = "Something is going to happen nearby" })
    end
    if not crime and lit and lit_at and SET.ON ~= 0 and SET.SIGNAL ~= 0 and now > (wait_until or lit_at + SET.FIRST) then begin(KINDS[math.random(#KINDS)], ped) end
    if crime then step(ped, px, py, pz, dt) end
end
vise.on_tick(function(raw)
    if not vise.native.available() then return end
    local fine, why = pcall(frame, clamp(raw > 0 and raw or 1 / 60, 0.001, 0.1))
    if not fine then log("ERROR " .. string.sub(tostring(why), 1, 200)); if not pcall(clean, "a mistake") then crime = nil end end
end)

vise.ui.on_hud(function()
    local a = clamp(5.0 - (clock() - message_at), 0.0, 1.0)
    if a <= 0.0 or not vise.ui.draw_text_px then return end
    local w, h = vise.ui.viewport_size()
    if w <= 0 or h <= 0 then return end
    local size = h / 42.0
    vise.ui.draw_text_px(w * 0.5 + 2, h * 0.14 + 2, message, size, 0.0, 0.0, 0.0, 0.8 * a, 1, 1)
    vise.ui.draw_text_px(w * 0.5, h * 0.14, message, size, 0.93, 0.95, 0.96, a, 1, 1)
end)

if vise.events and vise.events.on then
    vise.events.on("batman:signal", function(p)
        if type(p) ~= "table" then return end
        if p.on == true and not lit then lit_at = clock(); wait_until = nil end
        lit = p.on == true
    end)
    vise.events.on("batman:do", function(p)
        if type(p) ~= "table" then return end
        if p.what == "crime" then local k = p.kind or p.id; wish = k == "any" and KINDS[math.random(#KINDS)] or WORDS[k or ""] and k or "mugging" elseif p.what == "crime_end" then
            local on = crime ~= nil
            if on then clean("asked for") end
            emit("batman:done", { what = "crime_end", ok = on, text = on and "It is over" or "There is no crime right now" })
        elseif p.what == "crimes_zero" then                                -- the counter back to 0 / 0
            won, lost = 0, 0
            vise.storage.set("crime_won", "0"); vise.storage.set("crime_lost", "0")
            log("the counter is back to 0 / 0")
            emit("batman:crimes", { won = 0, lost = 0 })
            emit("batman:done", { what = "crimes_zero", ok = true, text = "Counted from zero again" })
        end
    end)
    local set = {
        ["crimes.on"] = function(v) SET.ON = v and 1 or 0; if not v and crime then clean("switched off") end end,
        ["crimes.signal"] = function(v) SET.SIGNAL = v and 1 or 0 end,
    }
    vise.events.on("batman:claw", function(p)
        if type(p) ~= "table" or not crime then return end
        for _, q in ipairs(crime.people) do
            if q.h == p.h and q.role ~= "victim" then
                clawed[q.h] = clock() + 3.2
                noticed(crime, "one hangs on the claw")
            end
        end
    end)
    vise.events.on("batman:set", function(p)
        if type(p) == "table" and set[p.key] and type(p.value) == "boolean" then set[p.key](p.value) end
        if type(p) == "table" and p.key == "crimes.attack" and type(p.value) == "number" and p.value == p.value then SET.ATTACK = clamp(p.value, 0.0, 1.0) end      -- for tests
    end)
    local function hello() emit("batman:hello", { from = "crimes", keys = { "crimes.on", "crimes.signal" }, does = { "crime", "crime_end", "crimes_zero" } }); emit("batman:crimes", { won = won, lost = lost }) end
    vise.events.on("batman:who", hello)
    hello()
    emit("batman:signal_who", {})
end
do
    local fine, lib = pcall(require, "batman_crime_acts")
    if fine and type(lib) == "table" and lib.new then
        local ok, a = pcall(lib.new, { game = game, log = log, raycast = ray, first = first })
        if ok and type(a) == "table" then acts = a else log("batman_crime_acts: " .. string.sub(tostring(a), 1, 150)) end
    end
end
vise.on_unload(function(reason)
    if reason ~= "shutdown" then
        pcall(clean, "reload")
        if acts and acts.clear then pcall(acts.clear) end
    end
    for n, s in pairs(mark) do if s == "testing" then vise.storage.set("crime_" .. n, "") end end
end)
-- after a change of this file: who was still on his way for the version before
do
    local kept = vise.hot and vise.hot.take and vise.hot.take() or nil
    if type(kept) == "table" and type(kept.taken) == "table" then for _, car in ipairs(kept.taken) do if type(car) == "string" and #car == 16 then taken[#taken + 1] = car end end end
    if type(kept) == "table" and type(kept.marks) == "table" then for _, id in ipairs(kept.marks) do if type(id) == "number" then going[#going + 1] = { id = id, till = clock() + 5.0 } end end end
    if type(kept) == "table" and type(kept.late) == "table" then for _, id in ipairs(kept.late) do if type(id) == "number" then late[#late + 1] = { id = id, till = clock() + 20.0 } end end end
end
if vise.hot and vise.hot.keep then
    vise.hot.keep(function()
        local t = {}
        for _, l in ipairs(late) do t[#t + 1] = l.id end
        for _, one in ipairs(crime and crime.asked or {}) do t[#t + 1] = one.id end
        local m = {}
        for _, g in ipairs(going) do m[#m + 1] = g.id end
        if crime and crime.blip then m[#m + 1] = crime.blip end
        return { late = t, taken = taken, marks = m }
    end)
end
log("test 7 loaded: mugging, robbery, beating, carjacking. Acts: " .. (acts and "from batman_crime_acts" or "the game's own only") .. ". Stopped so far " .. won .. ", got away " .. lost)
