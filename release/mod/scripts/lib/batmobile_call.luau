-- He calls the Batmobile and it comes by itself: over the road, with nobody in it, like the other traffic, and stops beside him.
-- batmobile.luau uses it. It belongs in scripts\lib. Button: D-pad left held, then Y (or VIEW held + D-pad right), or L. Menu: batman:do { what = "call" }, batman:set "call.on".
-- The game drives: the car itself gets the task (tried in his game). Its goal is always the road next to him. What is done here: which car, where it starts
-- (never in view, on the lane that passes him: batmobile_lane.luau), looking after it on the way, and giving everything back when it is there.

local P = {}
P.SET = {
    CALL = 1,                -- 0 = off, for good
    FAST = 22.0, MID = 14.0, SLOW = 8.0,     -- m/s: on a free way, from 50 m on, from 28 m on
    STOP = 6.0,              -- so near to the goal it stops
    HERE = 14.0,             -- nearer than that it is there already
    FAR = 170.0,             -- farther than that it doesn't drive the whole way, it starts out of sight nearer to him
    ROUND = 2.5,             -- seconds it stands, then it may also use the other side of the road
    WAIT = 5.5,              -- seconds it stands, then it starts again nearer, if he can't see it
    AWAY = 3.5,              -- seconds it may drive away from him before another start is taken
    PASS = 25.0,             -- so near to the goal it is braked as soon as it drives past
    CLOSE = 35.0,            -- so near to him it is good enough: as soon as it gets farther from him again, it is braked and it is there
    BRAKE = 7.0,             -- m/s less in every second then
    LATE = 34.0,             -- seconds after the call: the last start, close to him
    LONGEST = 45.0,          -- seconds for one call. Then it waits where it is. Only while it is getting nearer it may go on
    STARTS = 6,              -- so many starts for one call
    KEEP = 120.0,            -- so long it is held for him when it is there
    LIGHTS = 1,              -- lights on while it comes and waits
    BLINK = 1,               -- it blinks twice when it is there, so that he sees where it stands
    ROAD = 200.0,            -- no road next to him: so far around him it is looked for, and the car waits there
    ASIDE = 1,               -- the game knows no road there at all: the car stands on free ground 25 to 70 m from him, where he can't see it. 0 = "There is no road near you"
    MARK = 60.0,             -- a mark on the map: while it comes, and so many seconds after that or until he gets in. 0 = none
}
-- How it drives. All: stops for people 0x2, steers round people 0x10 and things 0x20, changes lanes 0x100000. Not in it: stops for cars 0x1, stops at lights 0x80.
-- The second one also steers round cars, 0x4. They take turns from start to start, the log says which one it was
local STYLES = { 0x100032, 0x100036 }
local OTHER_SIDE = 0x200     -- comes on top when it stands
function P.new(B, K)
    local C, game, first, log = P.SET, B.game, B.first, B.log
    local M = { busy = false }
    local job, last, mine = nil, vise.storage.get("call_last"), nil      -- last: which of the cars he used last. mine: that very car
    local function say(ok, text)
        log("call: " .. text)
        if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:done", { what = "call", ok = ok, text = text }) end
    end
    local function wrap(a) return (a + math.pi) % (2.0 * math.pi) - math.pi end
    local function flat(x, y, a, b) return math.sqrt((x - a) ^ 2 + (y - b) ^ 2) end
    -- ===== the road net =====
    M.node = K.rooms.node                                                         -- the road next to a point: its place and direction
    local lanes = require("batmobile_lane").new(B, K)
    local seen = K.rooms.seen
    -- ===== the car =====
    local function empty(car)
        if not first("driver") then return false end
        for seat = -1, 0 do if B.there(game("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, seat)) then return false end end
        return true
    end
    local function order(j, v)
        if not first("drives") then return false end
        j.v = v
        local style = j.style + (j.round and OTHER_SIDE or 0)
        game("TASK::_TASK_VEHICLE_DRIVE_TO_COORD_2", "h,v3,f32,i32,i32,f32,f32->", j.car, j.tx, j.ty, j.tz, v, 0, style, C.STOP, 8.0)
        return true
    end
    local dark, blink = {}, nil                                                    -- dark: cars whose lights were put out here
    local function lights(car, on) if C.LIGHTS ~= 0 and first("lights") then game("VEHICLE::SET_VEHICLE_LIGHTS", "h,i32->", car, on and 2 or 1); dark[car] = not on or nil end end      -- 1 = off, 2 = on, the game knows no other
    local function wink(car, out) if C.BLINK ~= 0 and C.LIGHTS ~= 0 then blink = { car = car, t = 0.0, out = out } end end      -- out: it wasn't called here, so they go out again
    local function winks(dt)
        if not blink then return end
        blink.t = blink.t + dt
        if not B.real(blink.car) then blink = nil; return end
        local n = math.floor(blink.t / 0.18)
        local on = n % 2 == 0 or n >= 4
        if blink.out and blink.t > 20.0 then on = false end
        if on ~= blink.on then blink.on = on; lights(blink.car, on) end
        if n >= 4 and (not blink.out or blink.t > 20.0) then blink = nil end
    end
    -- the mark on the map: a place that is moved along with the car. The game never gets the car itself for it
    -- The game takes one away only in a tick of the same game script that it was made in, and the ticks take turns under several. So it is asked until it is gone
    local mark
    local going = {}
    local function took_off(id)
        local b = buffer.create(16)
        buffer.writei32(b, 0, id)
        game("MAP::REMOVE_BLIP", "buf->", b)
        return buffer.readi32(b, 0) == 0
    end
    local function unmark()
        if not mark then return end
        local id = mark.id
        mark = nil
        if not took_off(id) then going[#going + 1] = { id = id, t = 0.0 } end
    end
    local function rest(dt) for i = #going, 1, -1 do local g = going[i]; g.t = g.t + dt; if took_off(g.id) or g.t > 5.0 then table.remove(going, i) end end end
    if vise.hot and vise.hot.take and vise.hot.keep then                          -- after a change of this file: the one of the version before
        local kept = vise.hot.take()
        if type(kept) == "table" and type(kept.marks) == "table" then for _, id in ipairs(kept.marks) do if type(id) == "number" then going[#going + 1] = { id = id, t = 0.0 } end end end
        vise.hot.keep(function() local t = {}; for _, g in ipairs(going) do t[#t + 1] = g.id end; if mark then t[#t + 1] = mark.id end; return { marks = t } end)
    end
    local function show(car)
        if C.MARK <= 0.0 or mark and mark.car == car then if mark then mark.left = nil end return end
        unmark()
        local x, y, z = B.real(car)
        if not x or not first("mark") then return end
        local id = game("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", 0x1857A152, x, y, z)
        if type(id) == "number" and id ~= 0 and id ~= -1 then
            mark = { id = id, car = car, x = x, y = y, t = 0.0 }
            for i = #going, 1, -1 do if going[i].id == id then table.remove(going, i) end end
        else log("call: no mark on the map") end
    end
    local function marks(dt)
        if not mark then return end
        mark.t = mark.t + dt
        if mark.left then mark.left = mark.left - dt; if mark.left <= 0.0 then unmark(); return end end
        if mark.t < 0.25 then return end
        mark.t = 0.0
        local x, y, z = B.real(mark.car)
        if not x then unmark(); return end
        if flat(x, y, mark.x, mark.y) > 1.5 then mark.x, mark.y = x, y; game("MAP::SET_BLIP_COORDS", "i32,v3->b", mark.id, x, y, z) end
    end
    local function free(car)                                                       -- the task goes, or it would steer against him when he sits in it
        if first("untask") then game("TASK::CLEAR_VEHICLE_TASKS", "h->", car) end
    end
    local held                                                                     -- the car that was held for the call, until he sits in it
    local function let(why)
        if not held then return end
        local h = held
        held = nil
        if B.real(h.car) then if B.car ~= h.car then lights(h.car, false) end if h.kept then B.let(h.car) end end      -- he sits in it: they stay on
        log("call: no longer held for him, " .. why)
    end
    local function hold(car) if held and held.car ~= car then let("another car") end if not held then held = { car = car, kept = B.keep(car, "call"), t = 0.0 } end end
    local function stop(ok, text, keep)
        local j = job
        job, M.busy = nil, false
        if j and j.car and B.real(j.car) and j.driving then
            free(j.car)
            if empty(j.car) then local vx, vy, vz = game("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", j.car, -1); if vx and vx * vx + vy * vy < 9.0 then game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", j.car, 0.0, 0.0, vz) end end
        end
        if not ok and not keep then let("the call is over"); unmark() end
        if text then say(ok, text) end
    end
    local function set(j, a, b, c, h, x, y, z) j.tx, j.ty, j.tz, j.lane, j.hx, j.hy, j.hz = a, b, c, h, x, y, z end
    local function goal(j, x, y, z)                                                -- the road next to him
        local a, b, c, h = M.node(x, y, z)
        if not a or flat(a, b, x, y) > 60.0 then return false end
        set(j, a, b, c, h, x, y, z)
        return true
    end
    -- None next to him (the game only looks a short way round): then around him, ring by ring, four places in a step. nil: not done yet / true / false
    local RING = { 25.0, 50.0, 80.0, 115.0, 155.0, 200.0 }
    local function roads(j, x, y, z)
        local ring, i, best, d, asked, got = 1, 0, nil, 1e9, 0, 0
        return function()
            for _ = 1, 4 do
                local a = i * math.pi / 6.0 + ring * 0.26
                local px, py = x - math.sin(a) * RING[ring], y + math.cos(a) * RING[ring]
                local nx, ny, nz, h = M.node(px, py, z)
                if not nx and first("node_ground") then nx, ny, nz, h = M.node(px, py, -210.0) end      -- so deep the game takes the height of the ground there: he can stand on a roof
                asked = asked + 1
                if nx and nz < z + 25.0 then
                    got = got + 1
                    local e = flat(nx, ny, x, y)
                    if e < d and e <= C.ROAD + 5.0 then best, d = { nx, ny, nz, h }, e end
                end
                i = i + 1
                if i > 11 then
                    i, ring = 0, ring + 1
                    if best and d <= (RING[ring] or 1e9) or not RING[ring] or RING[ring] > C.ROAD then      -- farther out there is no nearer one
                        log(string.format("call: %.0f s, no road next to him, asked at %d places around him, %d answers, %s", j.t, asked, got, best and string.format("the nearest road is %.0f m away", d) or "none within " .. C.ROAD .. " m"))
                        j.none = asked > 0 and got == 0
                        if not best then return false end
                        set(j, best[1], best[2], best[3], best[4], x, y, z)
                        return true
                    end
                end
            end
            return nil
        end
    end
    local function follow(j, x, y, z)                                              -- he walked on: along the same lane if it is still near him. true: another goal
        local ox, oy = j.tx, j.ty
        local a, b, c, h = lanes.along(j, x, y)
        if a then set(j, a, b, c, h, x, y, z) elseif not goal(j, x, y, z) then return false end
        return flat(ox, oy, j.tx, j.ty) > 5.0
    end
    local function drive(j)
        game("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", j.car, true, true, false)
        lights(j.car, true)
        show(j.car)
        local x, y = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", j.car, true)
        local left = x and flat(x, y, j.tx, j.ty) or 999.0
        j.step, j.driving, j.away, j.still, j.round, j.note = "drive", true, 0.0, 0.0, nil, 3.0
        j.best, j.close, j.near, j.since = left, left, 999.0, 0.0
        j.tries = j.tries + 1
        j.style = STYLES[(j.tries - 1) % #STYLES + 1]
        log(string.format("call: %.0f s, it drives, %.0f m to go, style 0x%x, the goal is a road %.0f m from him", j.t, left, j.style, flat(j.tx, j.ty, j.hx, j.hy)))
        if not order(j, C.FAST) then stop(false, "It can't drive by itself: the game closed at that last time") end
    end
    local function way_of(q) return string.format("%.0f m from him, out of sight, %.0f m back on a lane that passes him at %.0f m, %d cars stand on it, traffic %d with it, %d against it", q.far, q.long, q.goal.d, q.cars, q.with, q.against) end
    local function put(j, q)                                                       -- onto its start, out of sight
        game("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", j.car, q.x, q.y, q.z - (j.kind.ground or -0.7) + 0.12, false, false, false, 0.0)
        game("ENTITY::SET_ENTITY_HEADING", "h,f32->", j.car, q.h)
        game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", j.car, 0.0, 0.0, 0.0)
        log(string.format("call: %.0f s, %s starts %s", j.t, j.kind.name, way_of(q)))
        j.step, j.rest = "rest", 0.0
    end
    -- the call itself
    -- a Batmobile that stands somewhere around: of the kind he used last, or any that is close to him. The registered one counts as well
    local function find(x, y, id)
        if not first("traffic") then return nil end
        local taken, best, rank = {}, nil, 400.0
        for k = 1, math.min(game("VISE::_POOL_SNAPSHOT", "i32->i32", 1) or 0, 250) do taken[k] = game("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 1, k - 1) or false end
        for _, h in ipairs(taken) do
            local k = h and B.kind_of(h)
            local a, b = nil, nil
            if k then a, b = B.real(h) end
            if a and empty(h) then
                local d = flat(a, b, x, y)
                local n = k.id == id and d or d < 60.0 and d + 200.0 or 999.0
                if n < rank then best, rank = h, n end
            end
        end
        return best
    end
    function M.call(from)
        if C.CALL == 0 or not B.on("call.on") then say(false, "Calling the car is switched off"); return end
        local ped = B.ped
        if not ped or B.car or B.there(game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)) then say(false, "Not while you sit in a car"); return end
        if K.garage and K.garage.busy then say(false, "A car is just being made"); return end
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if not x then return end
        if job then
            if job.step == "drive" then job.hx = 1e9 end                           -- the goal is looked for again
            say(true, "It is on its way"); return
        end
        local kind
        for _, k in ipairs(B.cars) do if k.id == last then kind = k end end
        kind = kind or B.cars[1]
        local car = mine and B.real(mine) and mine or nil
        if not car then car = find(x, y, kind.id); if car then log("call: one of them stands around already, that one comes") end end
        if not car and B.near and B.real(B.near) then car = B.near end
        if car then kind = B.kind_of(car) or kind end
        if car and not empty(car) then say(false, "Somebody sits in it"); return end
        local j = { kind = kind, car = car, t = 0.0, starts = 0, tries = 0, how = 1, tried = {}, bad = {}, step = "road", from = from }
        if car then
            local cx, cy = B.real(car)
            local d = flat(cx, cy, x, y)
            if d < C.HERE then wink(car, not (held and held.car == car)); say(true, "It is right here"); return end
            j.d = d
        end
        job, M.busy = j, true
        if goal(j, x, y, z) then M.begin(j) else j.roads = roads(j, x, y, z) end
    end
    function M.begin(j)                                                            -- the goal is known
        local d = flat(j.tx, j.ty, j.hx, j.hy)
        j.step, j.roads = "look", nil
        if j.tries > 0 then return end
        log(string.format("call: %s (%s), the goal is a road %.0f m from him, %s", j.kind.name, tostring(j.from), d, j.car and string.format("it stands %.0f m away", j.d) or "it isn't there any more"))
        local where = d > C.CLOSE and string.format(", to the road %.0f m from you", d) or ""
        if j.car and j.d <= d + 4.0 then M.there(j, j.d, 0.0); return end                  -- no road is nearer to him than it stands already: it stays and shows itself
        if j.car and j.d < C.FAR then hold(j.car); drive(j); if job then say(true, "It is coming" .. where) end
        else say(true, "It is on its way" .. where) end
    end
    -- it stands: beside him, or as near as it came. It is held for him and the lights stay on
    local function there(j, him, left)
        hold(j.car)
        local near = him < C.CLOSE + 10.0 or left < C.STOP + 8.0
        local t, top = j.t, j.top or 0.0
        local car = j.car
        stop(near, near and him <= C.CLOSE and not j.stands and "It is there" or string.format("%s %.0f m from you", near and "It waits" or "It can't get closer, it waits", him), true)
        if held then held.t = 0.0 end
        wink(car)
        if mark then mark.left = math.max(C.MARK, him * 0.6) end                     -- far off: until he can have walked there
        log(string.format("call: %s after %.0f s, %.0f m from him, top %.1f m/s, %d start(s), %d time(s) told to drive", near and "THERE" or "NOT THERE, it waits", t, him, top, j.starts, j.tries))
    end
    M.there = there
    local function watched(j)                                                      -- can he see the car where it stands now? Then it isn't put anywhere else. Beyond 300 m it is a dot
        local x, y, z = B.real(j.car)
        return x ~= nil and B.px ~= nil and flat(x, y, B.px, B.py) < 300.0 and seen(x, y, z)
    end
    -- The game knows no road around him at all: it stands on free ground near him then and doesn't drive
    local function stands(j)
        game("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", j.car, true, true, false)
        lights(j.car, true)
        show(j.car)
        local a, b = B.real(j.car)
        j.stands = true
        there(j, flat(a, b, B.px or j.hx, B.py or j.hy), 0.0)
    end
    local function aside(j, x, y, z)
        if not j.spot then
            local a, b = B.real(j.car)
            if a and (flat(a, b, x, y) < 70.0 or watched(j)) then log("call: the game knows no road here, so it stays where it is"); hold(j.car); stands(j); return end
            j.spot = K.rooms.aside(B.ped, x, y, z, j.kind)
        end
        local ok, a, b, c, h, roof = j.spot.step()
        if ok == nil then return end
        if not ok then log("call: no free place near him either: " .. tostring(a)); stop(false, "There is no road near you"); return end
        log(string.format("call: %.0f s, the game knows no road here, so it stands on free ground %.0f m from him%s, out of sight", j.t, flat(a, b, x, y), roof and ", down in the street" or ""))
        j.stands = true
        set(j, a, b, c, h, x, y, z)
        local up = c - (j.kind.ground or -0.7) + 0.12
        if j.car and not B.real(j.car) then stop(false, "The car is gone")
        elseif j.car then
            game("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", j.car, a, b, up, false, false, false, 0.0)
            game("ENTITY::SET_ENTITY_HEADING", "h,f32->", j.car, h)
            game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", j.car, 0.0, 0.0, 0.0)
            j.step, j.rest = "rest", 0.0
        else
            j.step = "make"
            if not K.garage.make(j.kind, a, b, up, h, function(made) j.made = made or false end) then stop(false, "The game makes no car right now") end
        end
    end
    local function look(j)                                                         -- a start is looked for, a little in every frame
        j.find = j.find or lanes.search(j)
        K.rooms.fresh()
        local roads = 0
        for _ = 1, 40 do
            if K.rooms.enough() then return end
            local q, many = j.find()
            if q == nil then roads = roads + 1; if K.rooms.idle() and roads >= 5 then return end      -- questions about roads and cars: five steps in a frame
            else
                j.find = nil
                if not q then
                    if j.how < 3 then j.how = j.how + 1; return end                -- nearer to him, then
                    local cx, cy = B.real(j.car)
                    if j.tries > 0 and cx then there(j, flat(cx, cy, j.hx, j.hy), flat(cx, cy, j.tx, j.ty))
                    else stop(false, many == 0 and "No road leads to you from out of sight" or "There is no free place to start from") end
                    return
                end
                if j.car and watched(j) then log("call: he can see it, so it drives from where it stands"); hold(j.car); drive(j); return end
                j.starts = j.starts + 1
                local g = q.goal
                set(j, g.x, g.y, g.z, g.h, j.hx, j.hy, j.hz)
                if j.car then put(j, q)
                else
                    j.q, j.step = q, "make"
                    if not K.garage.make(j.kind, q.x, q.y, q.z - (j.kind.ground or -0.7) + 0.12, q.h, function(made) j.made = made or false end) then stop(false, "The game makes no car right now") end
                end
                return
            end
        end
    end
    local function again(j, why, wrong)                                                 -- another start, but never while he can see it
        local x, y, z = B.real(j.car)
        if not x or j.starts >= C.STARTS or seen(x, y, z) then return false end
        log(string.format("call: %.0f s, %s, so it starts again nearer to him", j.t, why))
        free(j.car)
        -- this lane didn't bring it to him: twice stuck or once driven away, and another one is taken. Only if it was put onto it: from where it stood it can be a long way round
        local b = j.starts == 0 and { n = 0 } or nil
        if not b then for _, q in ipairs(j.bad) do if flat(q.x, q.y, j.tx, j.ty) < 25.0 and math.abs(wrap(q.h - (j.lane or 0.0))) < 0.9 then b = q end end end
        if not b then b = { x = j.tx, y = j.ty, h = j.lane or 0.0, n = 0 }; j.bad[#j.bad + 1] = b end
        b.n, b.wrong = b.n + (wrong and 2 or 1), wrong or b.wrong
        j.step, j.driving, j.d, j.find, j.how = "look", false, nil, nil, j.t > C.LATE and 3 or 2
        local hx, hy, hz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", B.ped, true)
        if hx and not goal(j, hx, hy, hz) and flat(hx, hy, j.hx, j.hy) > 40.0 then j.step, j.roads = "road", roads(j, hx, hy, hz) end
        return true
    end
    local function brake(j, why)                                                   -- the task goes, from now on it only gets slower
        log(string.format("call: %.0f s, %s, so it is braked", j.t, why))
        free(j.car)
        j.step, j.halt, j.rest = "brake", 0.0, 0.0
    end
    local function way(j, x, y, z, dt)                                             -- it drives, or it is braked
        local cx, cy, cz = B.real(j.car)
        if not cx then stop(false, "The car is gone"); return end
        if not empty(j.car) then stop(false, "Somebody took it"); return end
        local vx, vy, vz = game("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", j.car, -1)
        local v = vx and math.sqrt(vx * vx + vy * vy) or 0.0
        local left, him = flat(cx, cy, j.tx, j.ty), flat(cx, cy, x, y)
        if j.step == "brake" then
            j.halt, j.rest = j.halt + dt, v < 0.5 and j.rest + dt or 0.0
            if v > 0.05 then local k = math.max(0.0, v - C.BRAKE * dt) / v; game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", j.car, vx * k, vy * k, vz) end
            if j.rest > 0.3 or j.halt > 6.0 then there(j, him, left) end
            return
        end
        j.look = (j.look or 0.0) - dt
        if flat(x, y, j.hx, j.hy) > 14.0 and j.look <= 0.0 then                    -- he walked on: the goal goes with him
            j.look = 2.0
            if follow(j, x, y, z) then left = flat(cx, cy, j.tx, j.ty); j.best, j.close, j.away, j.since = left, left, 0.0, 0.0; order(j, j.v or C.MID); log(string.format("call: he moved, the goal goes with him, %.0f m to go", left)) end
            j.near = 999.0
        end
        j.still = v < 0.5 and j.still + dt or 0.0
        if j.still == 0.0 and v > 2.0 then j.round = nil end
        local want = left > 50.0 and C.FAST or left > 28.0 and C.MID or C.SLOW
        if want ~= j.v then order(j, want) end
        j.top, j.close = math.max(j.top or 0.0, v), math.min(j.close, left)
        j.since = j.since + dt
        if left < j.best - 1.0 then j.best, j.away, j.since = left, 0.0, 0.0 elseif left > j.best + 18.0 and v > 1.0 then j.away = j.away + dt end
        j.note = j.note - dt
        if j.note <= 0.0 then j.note = 3.0; log(string.format("call: %.0f s, %.0f m to go, %.1f m/s%s", j.t, left, v, j.still > 1.5 and string.format(", stands for %.0f s", j.still) or "")) end
        if j.still > 0.6 and him > 24.0 and left < C.STOP + 4.0 and flat(x, y, j.hx, j.hy) > 8.0 then               -- it is at its goal, but he isn't there any more
            if follow(j, x, y, z) and flat(cx, cy, j.tx, j.ty) > 10.0 then left = flat(cx, cy, j.tx, j.ty); j.best, j.close, j.near, j.away, j.still, j.since = left, left, 999.0, 0.0, 0.0, 0.0; order(j, C.MID); log("call: he walked on, so it follows"); return end
        end
        if j.still > 0.6 and (left < C.STOP + 4.0 or him < C.HERE) or j.still > 4.0 and him < 28.0 then there(j, him, left); return end
        local from = flat(cx, cy, j.hx, j.hy)                                      -- from where he stood when the goal was set: his own steps don't count
        j.near = math.min(j.near, from)
        if j.near < C.CLOSE and from > j.near + 3.0 and v > 1.0 then brake(j, string.format("it was %.0f m from him and gets farther away, near enough", j.near)); return end
        if j.close < C.PASS and v > 1.0 and left > j.close + (j.close < 14.0 and 1.5 or 4.0) then brake(j, string.format("it drives past the goal, %.0f m from him", him)); return end
        if j.away > C.AWAY and again(j, "it drives away from him", true) then return end
        if j.still > C.ROUND and not j.round then
            j.round = true
            order(j, C.MID)
            log(string.format("call: %.0f s, it stands, so it may use the other side of the road", j.t))
        end
        if j.still > C.WAIT and again(j, "it is stuck") then return end
        local comes = v > 2.0 and j.since < 2.5                                    -- it is getting nearer: the clock never breaks that off
        if j.t > C.LATE and j.how < 3 and not comes and again(j, "it takes too long") then return end
        if j.t > C.LONGEST and (not comes or j.t > C.LONGEST * 2.0) then brake(j, "the time is over") end
    end
    -- ===== the button =====
    local lead_for, ready, chord, key_was, menu_at = 0.0, false, 0.0, false, -9.0
    local MAP, RIGHT = {}, {}
    for _, n in ipairs({ "INPUT_NEXT_CAMERA", "INPUT_SWITCH_CAMERA" }) do MAP[#MAP + 1] = vise.joaat(n) end
    for _, n in ipairs({ "INPUT_HUD_QUICK_SELECT_NEXT_ITEM", "INPUT_SELECT_NEXT_WEAPON", "INPUT_VEH_HEADLIGHT" }) do RIGHT[#RIGHT + 1] = vise.joaat(n) end
    local OTHER = { "A", "B", "X", "Y", "LB", "RB", "LS", "RS", "DPAD_LEFT", "DPAD_UP", "DPAD_DOWN" }
    if vise.events and vise.events.on then
        pcall(vise.events.on, "batman:menu", function(p) menu_at = type(p) == "table" and p.open == true and vise.time.clock() or -9.0 end)
        pcall(vise.events.on, "batman:do", function(p) if type(p) == "table" and p.what == "call" then M.asked = "menu" end end)
    end
    local function in_the_way()
        if vise.time.clock() - menu_at < 2.5 then return "the menu is open" end
        local phone = vise.gameui and vise.gameui.phone and vise.gameui.phone.is_open
        if phone then local fine, is = pcall(phone); if fine and is == true then return "the phone is open" end end
        if first("faded") and game("CAMERA::IS_SCREEN_FADED_OUT", "->b") == true then return "the picture is black" end
        if first("cutscene") and game("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true then return "a cutscene" end
        if game("PED::IS_PED_FALLING", "h->b", B.ped) == true or game("PED::IS_PED_RAGDOLL", "h->b", B.ped) == true or game("PED::IS_PED_SWIMMING", "h->b", B.ped) == true then return "he isn't on his feet" end
        return nil
    end
    -- D-pad left held alone for a moment, then Y. (VIEW opens the game's map, so that way may never work)
    local two = { t = 0.0, ready = false, sign = -9.0 }
    if vise.events and vise.events.on then pcall(vise.events.on, "batman:sign", function() two.sign = vise.time.clock() end) end
    local NOT_TWO = { "A", "B", "X", "LB", "RB", "LS", "RS", "DPAD_UP", "DPAD_RIGHT", "DPAD_DOWN" }
    local GET_IN = vise.joaat("INPUT_ENTER")
    local function way_two(dt)
        local left, y = vise.input.pad_is_down("DPAD_LEFT") == true, vise.input.pad_is_down("Y") == true
        if left then for _, b in ipairs(NOT_TWO) do if vise.input.pad_is_down(b) == true then left = false end end end
        if not left then two.t, two.ready = 0.0, false; return false end
        if two.t == 0.0 then two.ready = not y end                                 -- Y was there first: that is no call
        two.t = two.t + dt
        if not y then two.ready = true end
        if two.t <= 0.15 then return false end
        if not B.driving then B.hold(GET_IN) end                                   -- so that he doesn't walk to a car near him
        if two.ready and y then two.ready = false; return true end
        return false
    end
    local function button(dt)
        local view, right = vise.input.pad_is_down("VIEW") == true, vise.input.pad_is_down("DPAD_RIGHT") == true
        local other = false
        if view then for _, b in ipairs(OTHER) do if vise.input.pad_is_down(b) == true then other = true end end end
        if not view or other then lead_for, ready = 0.0, false
        else
            if lead_for == 0.0 then ready = not right end                          -- D-pad right was there first: that is no call
            lead_for = lead_for + dt
        end
        local hit = ready and right and lead_for > 0.12
        if hit then ready, chord = false, 0.30 end
        if chord > 0.0 then                                                        -- the map stays away until both are let go, and a moment longer
            if not view and not right then chord = chord - dt end
            for _, h in ipairs(MAP) do B.hold(h) end
            for _, h in ipairs(RIGHT) do B.hold(h) end
        end
        local key = vise.input.is_down("L") == true
        local press = key and not key_was
        key_was = key
        if way_two(dt) then
            if vise.time.clock() - two.sign > 0.3 then return "by the controller, D-pad left + Y" end
            log("call: somebody strikes at him, so Y is the counter and no car comes")
        end
        return hit and "by the controller, VIEW + D-pad right" or press and "by the key L" or nil
    end
    -- ===== every frame =====
    function M.step()
        local dt = B.dt
        if #going > 0 then rest(dt) end
        if C.CALL == 0 then return end
        if not B.paused then winks(dt); marks(dt) end
        if B.car and B.driving then                                                -- the car he uses is the one that comes
            if mark and mark.car == B.car then unmark() end
            if blink and blink.car == B.car then blink = nil; dark[B.car] = true end
            if dark[B.car] then lights(B.car, true) end                            -- put out here, so on again
            if mine ~= B.car then mine = B.car; if B.kind and B.kind.id ~= last then last = B.kind.id; vise.storage.set("call_last", last) end end
            if held then if held.car == B.car then free(B.car) end let("he sits in it") end
        end
        local from = button(dt)
        if from then log("call: " .. from) end                                     -- which button it was, also when nothing comes of it
        if M.asked then
            from, M.asked = from or M.asked, nil
            if B.paused then M.asked = from; from = nil end
        end
        if from and not B.paused then
            local why = in_the_way()
            if why == "the menu is open" and from == "menu" then why = nil end
            if why then log("call: not now, " .. why); if from == "menu" then say(false, "Not now") end else M.call(from) end
        end
        if held and not job then
            held.t = held.t + dt
            if not B.real(held.car) then held = nil
            elseif held.t > C.KEEP then let("he didn't come") end
        end
        local j = job
        if not j or B.paused then return end
        j.t = j.t + dt
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", B.ped, true)
        if not x then return end
        if B.there(game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", B.ped, false)) then stop(false, "You took another car"); return end
        if j.step == "road" then
            if j.pause then
                j.pause = j.pause - dt
                if j.pause > 0.0 then return end
                j.pause, j.roads = nil, roads(j, x, y, z)
                if goal(j, x, y, z) then M.begin(j); return end
            end
            local ok = j.roads()
            if ok then M.begin(j)
            elseif ok == false then
                if C.ASIDE == 0 or not j.none then stop(false, "There is no road near you")
                elseif not j.twice then j.twice, j.pause = true, 1.5               -- not one answer: perhaps the road net isn't there yet, so once more
                else j.step = "aside" end
            end
        elseif j.step == "aside" then aside(j, x, y, z)
        elseif j.step == "look" then
            if flat(x, y, j.hx, j.hy) > 40.0 and not j.find and not goal(j, x, y, z) then j.step, j.roads = "road", roads(j, x, y, z); return end
            look(j)
        elseif j.step == "make" then
            if j.made == false then stop(false, "The game makes no car right now")
            elseif j.made then j.car, mine = j.made, j.made; hold(j.car); j.step, j.rest = "rest", 0.0; log(j.stands and "call: a new one, it stands there" or string.format("call: %.0f s, a new one, it starts %s", j.t, way_of(j.q)))
            elseif j.t > 25.0 then stop(false, "The game makes no car right now") end
        elseif j.step == "rest" then                                               -- it comes to rest on its wheels
            j.rest = j.rest + dt
            if not B.real(j.car) then stop(false, "The car is gone")
            elseif j.rest > 1.2 and j.stands then hold(j.car); stands(j)
            elseif j.rest > 1.2 then hold(j.car); if flat(x, y, j.hx, j.hy) > 14.0 then follow(j, x, y, z) end drive(j) end
        else way(j, x, y, z, dt) end
    end
    function M.uses(car) return job ~= nil and job.car == car or held ~= nil and held.car == car end
    function M.off(why)
        if job then stop(false, nil); log("call: broken off, " .. tostring(why)) end
        if why == "script reload" or why == "he died" or why == "other character" then let(tostring(why)); unmark(); blink = nil end
        M.busy = false
    end
    -- a car goes away for another reason: nothing of the call hangs on it any more
    function M.leave(car) if job and job.car == car then stop(false, nil) end if held and held.car == car then held = nil end if mine == car then mine = nil end if mark and mark.car == car then unmark() end if blink and blink.car == car then blink = nil end dark[car] = nil end
    return M
end
return P
