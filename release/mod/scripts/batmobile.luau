-- The Batmobile: the canopy, the roof gun and the rear booster. Story mode only.
-- An own script. It changes nothing in the car's files, and nothing in the Batman script.
-- To remove it: delete this file and lib\batmobile_*.luau.

local SET = {                        -- 0 = off, for each one
    CANOPY = 1, GUN = 1, BOOSTER = 1,
    TRAFFIC = 1,                     -- the cars they stand in for are kept out of traffic
    NAMES = 1,                       -- the phone and the screen call them by their own names
}
local TAG = "[batmobile] "
-- the cars: lib\batmobile_cars.luau. Without that file there is the first one only
local CARS = { { id = "mk2", name = "Batmobile", model = "0x9132B1FA6B156C7C", exit = "roof" } }
pcall(function() local c = require("batmobile_cars"); local l = {}; for _, k in ipairs(c.list) do if k.ready ~= false and k.model then l[#l + 1] = k end end; if l[1] then CARS = l end end)      -- only those whose files are finished
local by_model = {}
for _, k in ipairs(CARS) do if k.model then by_model[string.upper(tostring(k.model))] = k end end
local N = vise.native.call
local clock = vise.time.clock
local function log(s) vise.log(TAG .. s) end
local bad = {}
local slow = { top = 0.0, name = "", next = 0.0 }             -- the longest call of a frame, for the log
local function game(name, sig, ...)  -- a game call that can't stop the script; each one that fails is written down once
    local start = clock()
    local fine, a, b, c, d = pcall(N, name, sig, ...)
    local took = clock() - start
    if took > slow.top then slow.top, slow.name = took, name end
    if fine then return a, b, c, d end
    if not bad[name] then bad[name] = true; log("CALL FAILED " .. name .. ": " .. tostring(a)) end
    return nil
end
-- crash guard: a call that was running when the game closed stays off at the next start.
-- The time stands with it: saved again a moment ago (the script reloads, the game goes on) isn't a crash
local new, since, testing, names = {}, {}, nil, vise.storage.get("car_names") or ""
for name in string.gmatch(names, "%S+") do
    local at = tonumber(string.match(tostring(vise.storage.get("car_" .. name)), "^testing (%S+)$") or "")
    if at and math.abs(clock() - at) < 3.0 then vise.storage.set("car_" .. name, "") end
end
local function first(name)
    local s = new[name]
    if s == nil then
        s = vise.storage.get("car_" .. name) or ""
        if string.sub(s, 1, 7) == "testing" then s = "off"; vise.storage.set("car_" .. name, "off"); log("the game closed at \"" .. name .. "\" last time, so that stays off") end
        new[name] = s
    end
    if s == "" then
        new[name], since[name], testing = "testing", clock(), testing or 0.25
        if not string.find(names, name .. " ", 1, true) then names = names .. name .. " "; vise.storage.set("car_names", names) end
        vise.storage.set("car_" .. name, string.format("testing %.2f", clock()))
    end
    return s ~= "off"
end
local function tested(done)                 -- each one is fine 2.5 s after its own first use
    local left = nil
    for name, s in pairs(new) do
        if s == "testing" then
            if done and clock() - since[name] < 2.5 then left = 0.25
            else new[name] = done and "ok" or ""; vise.storage.set("car_" .. name, new[name]) end
        end
    end
    testing = left
end
local B = { set = SET, game = game, first = first, log = log, clock = clock, now = 0.0, dt = 0.025,
    ped = nil, car = nil, near = nil, dist = 99.0, driving = false, busy = nil, paused = false,
    cars = CARS, kind = CARS[1], menu = {} }          -- kind: the entry of the car he uses or is near. menu: what the menu has set, e.g. B.menu["roof.on"]
function B.there(h) return h ~= nil and vise.native.handle_valid(h) end
-- Is it really still there? A handle can outlive its car for a while: then its place reads 0, 0, 0, and whoever goes by that ends up in the middle of the world.
-- Back: its place, or nil and why not
function B.real(h)
    if not B.there(h) then return nil, "no handle" end
    if game("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == false then return nil, "it doesn't exist" end
    local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    if not x or x ~= x or y ~= y or z ~= z then return nil, "no place" end
    if math.abs(x) < 1.0 and math.abs(y) < 1.0 and math.abs(z) < 3.0 then return nil, "its place reads 0, 0, 0" end
    return x, y, z
end
-- A car that no script holds can be cleared by the game in the very moment he gets in (seen twice, after a reload of the scripts). So it is held for that time.
-- Never his registered one: whatever is held already, or isn't marked as stolen, stays exactly as it is. Back: true = taken hold of here, so it has to be let go again
function B.keep(car, why)
    if not B.real(car) or not first("held") or not first("shop_stolen") then return false end
    if game("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", car) ~= false then return false end
    if game("VEHICLE::IS_VEHICLE_STOLEN", "h->b", car) ~= true then log("car: nobody holds it, but it could be his registered one, so it is left as it is (" .. why .. ")"); return false end
    if not first("car_keep") then return false end
    game("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", car, true, true)
    local now = game("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", car) == true
    log("car: nobody held it, now it is held: " .. (now and "yes" or "NO") .. " (" .. why .. ")")
    return now
end
function B.let(car)                      -- as it was before
    if not B.real(car) or not first("car_let") then return end
    game("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buffer.fromstring(car))
    log("car: let go again")
end
function B.kind_of(h)                 -- nil: none of ours
    if not B.there(h) then return nil end
    return by_model[string.upper(tostring(game("ENTITY::GET_ENTITY_MODEL", "h->u64", h)))]
end
function B.ours(h) return B.kind_of(h) ~= nil end
function B.on(key) local v = B.menu[key]; return v ~= false and v ~= 0 end       -- not set: on, as without a menu
function B.hold(hash) game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, hash, true) end     -- the game doesn't see this button in this frame
local parts = {}
for _, p in ipairs({ { "canopy", "CANOPY" }, { "gun", "GUN" }, { "booster", "BOOSTER" } }) do
    if SET[p[2]] ~= 0 then
        local fine, m = pcall(function() return require("batmobile_" .. p[1]).new(B) end)
        if fine and m then parts[#parts + 1] = { name = p[1], m = m }; B[p[1]] = m else log(p[1] .. " NOT THERE: " .. tostring(m)) end
    end
end
local shop = nil                         -- writes one line about each car he takes the wheel of, to see what a workshop looks at
pcall(function() shop = require("batmobile_shop").new(B) end)
local function each(what, ...)
    for _, p in ipairs(parts) do
        if not p.off and p.m[what] then
            local fine, why = pcall(p.m[what], ...)
            if not fine then
                p.wrong = (p.wrong or 0) + 1
                if p.wrong <= 3 then log(p.name .. "." .. what .. " ERROR " .. tostring(why)) end
                if p.wrong >= 3 then p.off = true; if p.m.off then pcall(p.m.off, "too many errors") end; log(p.name .. " switched off, the rest goes on") end
            end
        end
    end
end

-- ===== which car: the one he sits in, or the nearest one he could get into =====
local NEAR, LOOK = 8.0, 9.0
local ENTER = 0xCEFD9220                 -- get in or out
local hit, at, nrm, ent = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
local known, asked, turn = nil, 0.0, 0   -- the last Batmobile that was seen
local wheel, pressed, wait = nil, false, 0.0
local struck, struck_down, timer, still = -99.0, false, nil, 0.0      -- when he last pressed X / R; the game's own clock, and how long it has stood still
local function seat(car) return first("driver") and game("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, -1) or nil end
-- Is a fight going on right here? Then this button is the counter. Asked once, when it is pressed: everybody on his feet within 6 m (3.5 m if only the game says so).
-- Those he has hit in the Batman script strike back without being in combat for the game, so what he pressed and who is hurt counts too
local function fight_here(ped, x, y, z)
    local since = B.now - struck
    local n = game("VISE::_POOL_SNAPSHOT", "i32->i32", 0) or 0
    for i = 0, math.min(n, 256) - 1 do
        local h = game("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, i)
        if B.there(h) and h ~= ped then
            local a, b, c = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
            local d = a and (a - x) ^ 2 + (b - y) ^ 2 + (c - z) ^ 2 or 999.0
            if d < 36.0 and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true) ~= true and game("PED::IS_PED_RAGDOLL", "h->b", h) ~= true then
                if since < 1.5 and d < 16.0 then return true end               -- in the middle of a strike
                if since < 10.0 and first("hurt") and game("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED", "h->b", h) == true then return true end
                if d < 12.3 and first("combat") and game("PED::IS_PED_IN_COMBAT", "h,h->b", h, ped) == true then return true end
            end
        end
    end
    return false
end
local function ray(ped, x, y, z)         -- one thin ray a frame, round and round: 2 = cars
    turn = (turn + 5) % 16
    local a = turn * math.pi / 8.0
    buffer.fill(hit, 0, 0); buffer.fill(at, 0, 0); buffer.fill(nrm, 0, 0); buffer.fill(ent, 0, 0)
    local id = game("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x, y, z - 0.2, x + math.cos(a) * LOOK, y + math.sin(a) * LOOK, z - 0.2, 2, ped, 7)
    if not id or id == 0 then return end
    if game("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf->i32", id, hit, at, nrm, ent) ~= 2 or buffer.readu8(hit, 0) == 0 then return end
    local e = buffer.readstring(ent, 0, 16)
    if e ~= known then local k = B.kind_of(e); if k then B.kind, known, asked = k, e, 0.0; log("a Batmobile is near: " .. tostring(k.name)) end end
end
-- ===== the menu: values come in at any time, what he asks for is done in the next frame =====
local garage, wishes = nil, {}
pcall(function() garage = require("batmobile_garage").new(B) end)
local call = nil                         -- he calls it and it comes by itself
if garage and garage.rooms then
    local fine, m = pcall(function() return require("batmobile_call").new(B, { rooms = garage.rooms, garage = garage }) end)
    if fine and m then call = m else log("call NOT THERE: " .. tostring(m)) end
end
local drive = nil                        -- how strongly it pulls
pcall(function() drive = require("batmobile_drive").new(B) end)
if vise.events and vise.events.on then
    pcall(vise.events.on, "batman:set", function(p)
        if type(p) ~= "table" or type(p.key) ~= "string" then return end
        local v = p.value
        if type(v) == "boolean" or type(v) == "number" and v == v then B.menu[p.key] = v end
    end)
    pcall(vise.events.on, "batman:who", function() pcall(vise.events.emit, "batman:hello", { from = "batmobile" }) end)
    pcall(vise.events.on, "batman:do", function(p)
        if type(p) == "table" and (p.what == "spawn" or p.what == "swap" or p.what == "repair") and #wishes < 4 then wishes[#wishes + 1] = p end
    end)
end
local function off(why)
    each("off", why)
    B.car, B.near, B.driving, B.busy, B.dist = nil, nil, false, nil, 99.0
end
function B.leave(car)                    -- before a car is taken away: nothing may still hang on it, and nobody asks about it any more
    if car == B.car or car == B.near then
        if drive then pcall(drive.off, "another car") end
        off("another car")
    elseif B.booster and B.booster.all and B.booster.all.car == car then pcall(B.booster.off, "another car") end      -- a nozzle that is still cooling down
    if B.gun and B.gun.leave then pcall(B.gun.leave, car) end
    if call then pcall(call.leave, car) end
    if car == known then known = nil end
end
local quiet, named, soon = false, {}, 0.0
local LABEL = { mk2 = 0x4EE74355, b89 = 0xB802DD46 }
local function traffic(off_the_road)
    if not first("traffic") then return end
    for _, k in ipairs(CARS) do          -- not the first one: his registered car is one of those, and nothing may stand in the way of the phone
        if k.id ~= "mk2" then game("VEHICLE::SET_VEHICLE_MODEL_IS_SUPPRESSED", "u64,b->", k.model, off_the_road) end
    end
    if quiet ~= off_the_road then log("traffic: " .. (off_the_road and "no ordinary car like the second Batmobile on the road any more" or "as before")) end
    quiet = off_the_road
end
local again = 0.0
local function world(dt)                 -- once a second is enough
    soon = soon - dt
    if soon > 0.0 then return end
    soon = 1.0
    if SET.TRAFFIC ~= 0 then
        again = again - 1.0
        if again <= 0.0 then again = 30.0; traffic(true) end
    end
    if SET.NAMES ~= 0 and vise.gameui and vise.gameui.text_override then
        for _, k in ipairs(CARS) do
            if LABEL[k.id] and not named[k.id] then
                local fine, ok = pcall(vise.gameui.text_override, LABEL[k.id], k.name)
                if fine and ok == true then named[k.id] = true; log("name: " .. k.name) end
            end
        end
    end
end
local function world_back()              -- everything as it was
    if quiet then traffic(false) end
    if vise.gameui and vise.gameui.text_clear then for id in pairs(named) do pcall(vise.gameui.text_clear, LABEL[id]) end end
    table.clear(named)
end
local function stop_garage(why) if call then pcall(call.off, why) end; if drive then pcall(drive.off, why) end; if garage then pcall(garage.off, why) end; table.clear(wishes) end
local was_ped, sat, other = nil, nil, 0.0
local held_by = nil                      -- does a script hold the car? Only for the log, should it vanish
local function frame(dt)
    B.now, B.dt = clock(), dt
    if not vise.native.available() then return end
    if testing then testing = testing - dt; if testing <= 0.0 then tested(true) end end
    local ped = game("PLAYER::PLAYER_PED_ID", "->h")
    if not B.there(ped) then if B.ped then off("no player"); B.ped = nil end; return end
    if was_ped and was_ped ~= ped then off("other character"); stop_garage("other character"); known, sat = nil, nil end
    was_ped, B.ped = ped, ped
    if game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) == true then if B.car or B.near or B.busy or B.tail then off("he died") end; stop_garage("he died"); return end
    if known then                         -- the handle can outlive the car
        asked = asked - dt
        local x, why = B.real(known)                                           -- in every tick, before any part does something with it
        if not x then
            log(string.format("THE CAR IS GONE: %s. The last time it was asked, a script held it: %s", tostring(why), tostring(held_by)))
            known = nil
            off("the car is gone")
        elseif asked <= 0.0 then
            asked = 1.0
            if first("held") then held_by = game("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", known) end
        end
    end
    local v = game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if B.there(v) then
        if v ~= sat then sat = v; local k = B.kind_of(v); wheel = k ~= nil; if k then B.kind, known, asked = k, v, 1.0; log("he uses the Batmobile: " .. tostring(k.name)) end end
    else sat, wheel = nil, nil end
    if shop and not pcall(shop.step, sat) then shop = nil end
    local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not x then if B.tail then off("no position") end; return end
    B.px, B.py, B.pz = x, y, z
    if sat then
        local car = wheel and sat or nil
        if B.car and B.car ~= car then off("he left the car") end
        B.car, B.near, B.dist, B.fight = car, nil, 0.0, false
        B.driving = car ~= nil and seat(car) == ped
    else
        if B.car and not B.busy then off("he left the car") end
        if not B.busy then B.car, B.driving = nil, false end
        B.near, B.dist = nil, 99.0
        if known then
            local cx, cy, cz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", known, true)
            if cx then
                local d = math.sqrt((cx - x) ^ 2 + (cy - y) ^ 2 + (cz - z) ^ 2)
                if d < NEAR then B.near, B.dist = known, d end
            end
        end
        if B.near and not B.busy then         -- two of ours side by side: the one he stands closer to
            other = other - dt
            if other <= 0.0 then
                other = 0.5
                local c = first("cars") and game("VISE::_POOL_FIND_NEAREST", "i32,f32,f32,f32,f32,h->h", 1, x, y, z, NEAR, ped)
                local k = c and c ~= known and B.kind_of(c)
                if k then
                    local cx, cy, cz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", c, true)
                    if cx and math.sqrt((cx - x) ^ 2 + (cy - y) ^ 2 + (cz - z) ^ 2) + 0.7 < B.dist then
                        off("another car")
                        B.kind, known, asked = k, c, 0.0
                        log("he stands closer to the other one: " .. tostring(k.name))
                    end
                end
            end
        end
        if not B.near and not B.busy then     -- in the middle of a move it stays the car he moves on
            wait = wait - dt
            if wait <= 0.0 then               -- the nearest car of all, four times a second; the rays find it behind another one
                wait = 0.25
                local c = first("cars") and game("VISE::_POOL_FIND_NEAREST", "i32,f32,f32,f32,f32,h->h", 1, x, y, z, NEAR, ped)
                if c and c ~= known then local k = B.kind_of(c); if k then B.kind, known, asked = k, c, 0.0; log("a Batmobile is near: " .. tostring(k.name)) end end
            end
            ray(ped, x, y, z)
        end
        local x_down = vise.input.pad_is_down("X") == true or vise.input.is_down("R") == true
        if x_down and not struck_down then struck = B.now end
        struck_down = x_down
        -- in a fight this button is the counter. Whether somebody fights him right here is asked once, when it is pressed
        local down = vise.input.pad_is_down("Y") == true or vise.input.is_down("F") == true
        if down and not pressed and B.near then
            B.fight = fight_here(ped, x, y, z)
            if B.fight then log("somebody fights him here, so the button is left to the fight") end
        elseif not down then B.fight = false end
        pressed = down
    end
    if B.car or B.near or B.busy or B.tail or garage and garage.busy or call and (call.busy or call.asked) then
        local t = game("MISC::GET_GAME_TIMER", "->i32")                       -- in the menu scripts go on, but the game's clock stands
        still = t and t == timer and still + dt or 0.0
        timer = t
        B.paused = still > 0.1
    else still, timer, B.paused = 0.0, nil, false end
    if not B.paused then world(dt) end
    if garage and garage.again then pcall(garage.hold_again) end
    if garage and garage.tidy then
        local fine, why = pcall(garage.tidy, call and call.uses)
        if not fine then log("garage ERROR " .. tostring(why)); garage.tidy = nil end
    end
    if drive and not pcall(drive.step) then drive = nil end
    if garage and (#wishes > 0 or garage.busy) then
        if #wishes > 0 then local p = table.remove(wishes, 1); local fine, why = pcall(garage.act, p.what, p); if not fine then log("garage ERROR " .. tostring(why)) end end
        local fine, why = pcall(garage.step)
        if not fine then log("garage ERROR " .. tostring(why)); garage = nil end
    end
    if call then
        local fine, why = pcall(call.step)
        if not fine then log("call ERROR " .. tostring(why)); pcall(call.off, "an error"); call = nil end
    end
    if B.car or B.near or B.busy or B.tail then each("step") end
end
vise.on_tick(function(raw)
    local start = clock()
    slow.top = 0.0
    frame(math.clamp(raw > 0 and raw or 1 / 60, 0.001, 0.1))
    local took = clock() - start
    if took > 0.006 and start > slow.next then
        slow.next = start + 5.0
        log(string.format("slow frame: %.0f ms in here, the longest call %.0f ms: %s", took * 1000.0, slow.top * 1000.0, slow.name))
    end
end)
vise.ui.on_hud(function()
    if not (B.car or B.near or B.busy) then return end
    local w, h = vise.ui.viewport_size()
    if w and w > 0 then each("draw", w, h) end
end)
vise.on_unload(function() off("script reload"); stop_garage("script reload"); pcall(world_back); tested(false) end)            -- in this order: putting things back can ask for a call again
local there = {}
for _, p in ipairs(parts) do there[#there + 1] = p.name end
if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:hello", { from = "batmobile" }) end
log("test 5 loaded: " .. (#there > 0 and table.concat(there, ", ") or "NOTHING"))
