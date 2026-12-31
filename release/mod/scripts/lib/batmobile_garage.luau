-- The menu's side of the car: make one, change to the other one, repair. batmobile.luau reads this file. It belongs in scripts\lib.
-- Only cars that were made here are ever taken away, and only when nobody sits in them. His own registered car is only left standing.

local P = {}
local ONE = 1                -- 1: one of each kind. When a new one is there, the older one from here goes as soon as he can't see it. 0: two of any kind stay
local KEEP = ONE ~= 0 and 5 or 2         -- so many cars made here stay; more than that and the oldest empty one goes at once
function P.new(B)
    local game, first, log = B.game, B.first, B.log
    local M = { busy = false }
    local ROOM = 1                                               -- 1: only on a road or on free, even ground, the whole car is looked at (batmobile_room.luau). 0: as before
    local rooms
    do local fine, m = pcall(function() return require("batmobile_room").new(B) end); if fine and m then rooms = m else log("garage: no batmobile_room: " .. string.sub(tostring(m), 1, 90)) end end
    local job, made, held = nil, {}, nil                         -- made: the cars from here, oldest first. held: a model that is let go a little later
    local hit_b, end_b, nrm_b, ent_b = buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(16)

    local function ray(from, x1, y1, z1, x2, y2, z2, mask)
        if not first("ray") then return nil end
        buffer.fill(hit_b, 0, 0); buffer.fill(end_b, 0, 0); buffer.fill(nrm_b, 0, 0); buffer.fill(ent_b, 0, 0)
        local id = game("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x1, y1, z1, x2, y2, z2, mask, from, 7)
        if not id or id == 0 then return nil end
        if game("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf->i32", id, hit_b, end_b, nrm_b, ent_b) ~= 2 or buffer.readu8(hit_b, 0) == 0 then return nil end
        return buffer.readf32(end_b, 0), buffer.readf32(end_b, 4), buffer.readf32(end_b, 8)
    end
    local function say(text)                                     -- the log, and the menu can show it
        log("garage: " .. text)
        if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:said", { from = "batmobile", text = text }) end
    end
    local function kind(id)
        for _, k in ipairs(B.cars) do if k.id == id then return k end end
        return nil
    end
    local function empty(car)
        if not first("driver") then return false end
        for seat = -1, 0 do if B.there(game("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, seat)) then return false end end
        return true
    end
    local before = {}                                            -- cars made here before a reload of the scripts, held again
    local since, driven, stolen = {}, {}, {}                     -- of each of them: when it was made or he sat in it last, did he ever drive it, was it marked as stolen once
    -- A car from here can be his by now: at the wheel it counts as stolen, and registered at the workshop it doesn't any more. Then it is never taken away
    local function his(car)
        if not first("shop_stolen") then return false end
        local now = game("VEHICLE::IS_VEHICLE_STOLEN", "h->b", car)
        if now == true then stolen[car] = true end
        return now == false and stolen[car] == true
    end
    local function is_made(car)
        for i, h in ipairs(made) do
            if h == car then
                if his(h) then table.remove(made, i); log("garage: a car made here is registered now, so it is his and stays"); return nil end
                return i
            end
        end
        return nil
    end
    -- never a car of the world: the game closes when a script takes one of those away
    local function away(car)
        local i = is_made(car)
        if not i then return false end
        if not B.there(car) or game("ENTITY::DOES_ENTITY_EXIST", "h->b", car) ~= true then table.remove(made, i); return false end
        if not empty(car) or not first("car_away") then return false end
        table.remove(made, i)
        if B.leave then B.leave(car) end                                           -- flame, gun and camera off it before it goes
        game("VEHICLE::DELETE_VEHICLE", "buf->", buffer.fromstring(car))
        return true
    end
    -- One of each kind: of the cars from here the one he used last or that was made last stays, the others go while he can't see them.
    -- Never one that he sits in or that the call has, never one that somebody sits in, never one that could be registered
    local tidy, told = 0.0, {}
    function M.tidy(uses)
        if ONE == 0 or #made + #before < 2 and not (B.car and #before + #made > 0) then return end
        tidy = tidy - B.dt
        if tidy > 0.0 then return end
        tidy = 0.5
        if job or B.busy or B.paused then return end
        if B.car and B.driving then driven[B.car], since[B.car] = true, B.now end
        local newest = {}
        for _, l in ipairs({ before, made }) do
            for i = #l, 1, -1 do
                local h = l[i]
                local k = B.real(h) and B.kind_of(h)
                if not k then table.remove(l, i); since[h], driven[h], stolen[h], told[h] = nil, nil, nil, nil
                else
                    if uses and uses(h) then since[h] = B.now end
                    his(h)
                    if not newest[k.id] or (since[h] or 0.0) > (since[newest[k.id]] or 0.0) then newest[k.id] = h end
                end
            end
        end
        for n, l in ipairs({ before, made }) do
            for i = #l, 1, -1 do
                local h = l[i]
                local k = B.kind_of(h)
                if k and newest[k.id] ~= h and h ~= B.car and not (uses and uses(h)) then
                    local x, y, z = B.real(h)
                    local d = x and B.px and math.sqrt((x - B.px) ^ 2 + (y - B.py) ^ 2) or 0.0
                    if his(h) or driven[h] and not stolen[h] then                  -- his own, or nobody can tell
                        table.remove(l, i); log("garage: the older " .. k.name .. " could be registered, so it stays")
                    elseif d > 12.0 and empty(h) and rooms and not rooms.seen(x, y, z) and first(n == 1 and "car_away_old" or "car_away") then
                        table.remove(l, i)
                        if B.leave then B.leave(h) end
                        game("VEHICLE::DELETE_VEHICLE", "buf->", buffer.fromstring(h))
                        log(string.format("garage: one %s at a time: the older one, %.0f m from him, is taken away out of his sight", k.name, d))
                        return
                    elseif not told[h] then told[h] = true; log(string.format("garage: there are two %s, the older one goes when he doesn't see it", k.name)) end
                end
            end
        end
    end
    local function flat(h) return -math.sin(h), math.cos(h) end
    -- a free place for a car that long and wide, on the ground, d metres from x, y in that direction
    local function room(from, x, y, z, a, d, long)
        local fx, fy = flat(a)
        local reach = d + long * 0.5
        for side = -1, 1 do
            local ox, oy = fy * side * 1.5, -fx * side * 1.5
            if ray(from, x + ox, y + oy, z + 0.3, x + ox + fx * reach, y + oy + fy * reach, z + 0.3, 19) then return nil end
        end
        local gx, gy = x + fx * d, y + fy * d
        local _, _, gz = ray(from, gx, gy, z + 1.5, gx, gy, z - 5.0, 19)
        if not gz then return nil end
        return gx, gy, gz
    end

    local function stop(why)
        if why then say(why) end
        if job and job.asked then
            if held then game("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", held.model) end
            held = { model = job.kind.model, t = 3.0 }
        end
        if job and job.id then game("VISE::_CREATE_RELEASE", "u32->", job.id) end
        local tell = job and job.made_for
        job, M.busy = nil, held ~= nil
        if tell then tell(false) end                                           -- whoever ordered it: there is none
    end
    local function start(k, swap)
        if job then say("one car at a time"); return end
        if B.busy then say("not while he gets in or out"); return end
        if first("car_model") and game("STREAMING::IS_MODEL_A_VEHICLE", "u64->b", k.model) ~= true then say(k.name .. " isn't installed"); return end
        if held and held.model == k.model then held = nil end                      -- it is still there: asked for again, and let go once
        game("STREAMING::REQUEST_MODEL", "u64->", k.model)
        job, M.busy = { kind = k, swap = swap, t = 0.0, step = "load", asked = true }, true
        log("garage: " .. (swap and "change to " or "make ") .. k.name)
    end
    local function place()                                       -- where the new one goes: x, y, z, direction
        local ped = B.ped
        if job.old and not B.real(job.old) then return nil end
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", job.old or ped, true)
        local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", job.old or ped)
        if not x or not h then return nil end
        if job.old and is_made(job.old) then return x, y, z + 3.2, h end          -- over the old one: that goes, then it comes down into its place
        local long = job.kind.length or 5.5
        if job.old then                                                            -- beside his own car, that stays
            for _, a in ipairs({ math.pi * 0.5, -math.pi * 0.5 }) do
                local gx, gy, gz = room(job.old, x, y, z, h + a, 4.6, 3.6)
                if gx then return gx, gy, gz + 1.0, h end
            end
            return nil
        end
        for _, a in ipairs({ 0.0, 0.8, -0.8, 1.6, -1.6, math.pi }) do
            local gx, gy, gz = room(ped, x, y, z, h + a, 3.0 + long * 0.5, long)
            if gx then return gx, gy, gz + 1.0, h + a + math.pi * 0.5 end          -- its side to him
        end
        return nil
    end
    local function ready(car)
        made[#made + 1], since[car] = car, B.now
        if first("car_keep") then game("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", car, true, true) end
        if job.made_for then                                                       -- ordered for a certain place (the call): that one takes over
            local tell = job.made_for
            job.made_for = nil
            stop(nil)
            tell(car)
            for _, h in ipairs(table.clone(made)) do if #made > KEEP and h ~= car then away(h) end end
            return
        end
        local old = job.old
        if job.swap and (job.late or B.car ~= old or B.busy) then                  -- he has got out in the meantime
            away(car)
            stop(job.late and "no car came: the game took too long" or "he left the car, so nothing is changed")
            return
        end
        if job.swap and old and B.real(old) and B.car == old then
            local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", old, true)
            local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", old)
            local vx, vy, vz = 0.0, 0.0, 0.0
            if first("speed") then vx, vy, vz = game("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", old, -1) end
            local own = is_made(old) ~= nil
            if first("seat") then game("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", B.ped, car, -1) end
            if first("engine") then game("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", car, true, true, false) end
            if game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", B.ped, false) ~= car then stop("he didn't change over, both cars stay"); return end
            if own and x and h and away(old) then
                game("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", car, x, y, z + 0.25, false, false, false, 0.0)
                game("ENTITY::SET_ENTITY_HEADING", "h,f32->", car, h)
            end
            if vx then
                game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", car, vx, vy, 0.0)
                if not own and B.there(old) then game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", old, 0.0, 0.0, 0.0) end
            end
            stop("changed to " .. job.kind.name .. (own and "" or ", the other one is left standing"))
        else
            stop(job.kind.name .. " stands there")
        end
        for _, h in ipairs(table.clone(made)) do if #made > KEEP and h ~= car then away(h) end end
    end

    -- a car for a certain place that was looked at already. tell(car) or tell(false) when it is there or doesn't come. Back: false = not now
    M.rooms = rooms
    function M.make(k, x, y, z, h, tell)
        if job or not rooms then return false end
        start(k, false)
        if not job then return false end
        job.at, job.made_for = { x, y, z, h }, tell
        return true
    end
    function M.act(what, p)
        if what == "repair" then
            local car = B.car or B.near
            if not car then say("no Batmobile near him"); return end
            if first("repair") then game("VEHICLE::SET_VEHICLE_FIXED", "h->", car) end
            if first("repair_engine") then game("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", car, 1.0) end
            if first("wash") then game("VEHICLE::SET_VEHICLE_DIRT_LEVEL", "h,f32->", car, 0.0) end
            say("repaired")
        elseif what == "spawn" then
            local k = kind(p.id)
            if not k then say("no car called " .. tostring(p.id)); return end
            if B.car then say("he sits in one: change instead"); return end
            start(k, false)
        elseif what == "swap" then
            if not B.car or not B.driving or not B.kind then say("he has to sit at the wheel of one"); return end
            local at = 1
            for i, k in ipairs(B.cars) do if k == B.kind then at = i end end
            local k = B.cars[at % #B.cars + 1]
            if k == B.kind then say("there is only one car"); return end
            start(k, true)
            if job then job.old = B.car end
        end
    end
    -- A reload of the scripts lets go of the cars made here. The handles are written down when the scripts stop, and only if they start again within seconds
    -- (the same game) those that still stand there are held again. A "d" behind it: he drove it, so it could be registered
    local function remember()
        local l = {}
        for _, t in ipairs({ before, made }) do
            for _, h in ipairs(t) do if B.real(h) and not his(h) then l[#l + 1] = (string.gsub(h, ".", function(c) return string.format("%02x", string.byte(c)) end)) .. (driven[h] and "d" or "") end end
        end
        vise.storage.set("car_made", #l > 0 and string.format("%.2f %s", B.clock(), table.concat(l, " ")) or "")
    end
    do
        local at, l = string.match(tostring(vise.storage.get("car_made") or ""), "^(%S+) (.+)$")
        vise.storage.set("car_made", "")
        if tonumber(at) and math.abs(B.clock() - tonumber(at)) < 5.0 then
            M.again = {}
            for x, d in string.gmatch(l, "(%x+)(d?)") do
                if #x == 33 then x, d = string.sub(x, 1, 32), "d" end              -- "d" is a hexadecimal digit as well
                if #x == 32 then local h = (string.gsub(x, "%x%x", function(q) return string.char(tonumber(q, 16)) end)); M.again[#M.again + 1] = h; if d == "d" then driven[h] = true end end
            end
        end
    end
    local function hold_again()
        local l = M.again
        M.again = nil
        for _, h in ipairs(l) do 
            if B.real(h) and B.kind_of(h) then
                local kept = B.keep(h, "made here before the reload")
                if kept then stolen[h] = true
                elseif not driven[h] and first("held") and first("car_keep") and game("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h) == false then      -- he never drove it, so it can't be registered
                    game("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
                    kept = true
                end
                if kept then before[#before + 1], since[h] = h, B.now - 1.0 + #before * 0.01 end
            end
        end
    end
    function M.step()
        if held then
            held.t = held.t - B.dt
            if held.t <= 0.0 then game("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", held.model); held = nil; M.busy = job ~= nil end
        end
        if not job then return end
        if B.paused then return end
        job.t = job.t + B.dt
        if job.step == "load" then
            if job.old and (B.car ~= job.old or B.busy) then stop("he left the car, so nothing is changed"); return end
            if job.t > 10.0 then stop("no car came: the game took too long"); return end
            if game("STREAMING::HAS_MODEL_LOADED", "u64->b", job.kind.model) ~= true then return end
            if not job.at then
                local x, y, z, h, why
                if ROOM == 0 or not rooms or job.old and is_made(job.old) then x, y, z, h = place(); why = x == nil and "nothing free" or nil
                elseif job.old then                                            -- beside his own car, that stays: the same look, on both sides of it
                    local ox, oy, oz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", job.old, true)
                    local oh = game("ENTITY::GET_ENTITY_HEADING", "h->f32", job.old)
                    why = "nothing free beside it"
                    for _, d in ipairs({ 4.8, -4.8 }) do
                        if ox and oh and not x then
                            local gx, gy = ox + math.cos(oh) * d, oy + math.sin(oh) * d
                            local gz, w = rooms.free(job.old, gx, gy, oz - 0.6, oh, job.kind.length or 6.8, job.kind.width or 3.4, job.kind.height or 2.3)
                            if gz then x, y, z, h, why = gx, gy, gz + 0.9, oh, nil else why = w end
                        end
                    end
                else
                    if not job.search then
                        local px, py, pz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", B.ped, true)
                        if not px then stop("no room for it here"); return end
                        job.search = rooms.search(B.ped, px, py, pz, game("ENTITY::GET_ENTITY_HEADING", "h->f32", B.ped) or 0.0, job.kind)
                        job.px, job.py = px, py
                    end
                    local ok, a, b, c, d, road = job.search.step()
                    if ok == nil then return end
                    if ok then x, y, z, h = a, b, c - (job.kind.ground or -0.7) + 0.15, d; log(string.format("garage: a place %.0f m from him, %s", math.sqrt((a - job.px) ^ 2 + (b - job.py) ^ 2), road and "on a road" or "on free, even ground")) else why = a end
                end
                if not x then log("garage: no place: " .. tostring(why)); stop("no room for it here"); return end
                job.at = { x, y, z, h }
            end
            local x, y, z, h = job.at[1], job.at[2], job.at[3], job.at[4]
            if not first("car_make") then stop("making cars is switched off"); return end
            local id = game("VISE::_CREATE_VEHICLE_TRACKED", "u64,v3,f32->u32", job.kind.model, x, y, z, h)
            if not id or id == 0 then
                job.tries = (job.tries or 0) + 1
                if job.tries > 40 then stop("the game refused it") end
                return
            end
            job.id, job.step = id, "wait"
        else
            local state, car = game("VISE::_CREATE_RESULT", "u32->i32,h", job.id)
            if state == 1 then                                                     -- on its way: it is waited for, so that none stands about unnoticed
                job.late = job.t > 10.0
                if job.t > 40.0 then stop("no car came: the game took too long") end
                return
            end
            game("VISE::_CREATE_RELEASE", "u32->", job.id)
            job.id = nil
            if state == 2 and B.there(car) then ready(car) else stop("the game made no car") end
        end
    end
    function M.off(why)                                          -- no job goes on over a death or a loaded save. The cars stay where they are
        if why == "script reload" then pcall(remember) end
        if job then stop("stopped, " .. tostring(why)) end
        if why == "script reload" and held then game("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", held.model); held = nil end
        M.busy = held ~= nil
    end
    M.hold_again = hold_again
    return M
end
return P
