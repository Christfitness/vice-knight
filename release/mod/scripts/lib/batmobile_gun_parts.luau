-- The guns of the Batmobiles as parts of their own: loose models that are hung on the car and turned. The table of cars says which (gun.turrets).
-- A part that is hung on goes with the car by itself, so a gun that stands still costs nothing. batmobile_gun.luau says where they point.
-- Every Batmobile near him gets its guns, also one that is parked or on its way to him. To leave this out: delete this file, the guns still fire.

local P = {}

P.set = {
    ON = 1,
    NEAR = 150.0, FAR = 180.0,       -- they are hung on when a car comes this close, and taken away when it is this far off (metres)
    MOST = 5,                        -- so many cars at once
    TURN = 170.0, TILT = 95.0,       -- top speed of the motors (degrees a second)
    PUSH = 900.0,                    -- how hard they start and stop
    TIGHT = 13.0,                    -- how closely they follow
    KICK = 1.0,                      -- how far the barrel jumps back with a shot. 0 = not at all
}

function P.new(B)
    local S, game, log = P.set, B.game, B.log
    local M = {}
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function wrap(a) return (a + 180.0) % 360.0 - 180.0 end
    local sets, count = {}, 0                    -- car > its guns
    local mine = {}                              -- every part that is ours
    local jobs, job = {}, nil                    -- parts still to be made, one after the other
    local waste, late, serial, swept = {}, {}, 0, {}
    local frame, wrong = 0, 0
    local known, refused = {}, {}                -- name > number of the model, false: the game doesn't have it

    -- ===== a value with a motor: soft start, soft stop, a top speed. It follows a moving target without staying behind =====
    local function motor(m, target, dt, most, push, tight)
        local rate = m.last and (target - m.last) / math.max(dt, 0.001) or 0.0
        if math.abs(rate) > most * 2.0 then rate = 0.0 end                       -- a jump of the target isn't a movement
        m.last = target
        m.rate = (m.rate or 0.0) + (rate - (m.rate or 0.0)) * (1.0 - math.exp(-dt / 0.06))
        local n = math.max(1, math.ceil(dt * 90.0))
        local h = dt / n
        for i = 1, n do
            local d = target - rate * (dt - i * h) - m.x                         -- the target moves on within the frame as well
            local far = math.abs(d)
            local v = math.min(tight * far, math.sqrt(1.5 * push * far))         -- never faster than it can still stop
            v = clamp(m.rate + (d < 0.0 and -v or v), -most, most)
            m.v = m.v + clamp(v - m.v, -push * h, push * h)
            m.x = m.x + m.v * h
        end
    end
    M.motor = motor
    local function from(list, a, none)           -- a value for each 5 degrees to the side
        if not list then return none end
        local k = math.min(math.abs(a) / 5.0, 36.0)
        local n = math.floor(k)
        local p = list[n] or list[#list]
        local q = list[n + 1] or p
        return p + (q - p) * (k - n)
    end
    M.from = from

    -- ===== the parts =====
    local function here(h) return B.there(h) and game("ENTITY::DOES_ENTITY_EXIST", "h->b", h) ~= false end
    local function wipe(h)                       -- off the car and away. true: it is gone
        mine[h] = nil
        if not here(h) then return true end
        game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
        game("ENTITY::DETACH_ENTITY", "h,b,b->", h, false, false)
        game("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
        return not here(h)
    end
    local function away(h) if not wipe(h) then waste[#waste + 1] = { h = h, n = 0 } end end
    local function find(model, x, y, z, radius)
        for i = 1, 2 do
            local h = game("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, radius, model, 0, i == 1)
            if type(h) == "string" and B.there(h) and not mine[h] and string.upper(tostring(game("ENTITY::GET_ENTITY_MODEL", "h->u64", h))) == string.upper(tostring(model)) then return h end
        end
        return nil
    end
    local function model_of(name)
        local m = known[name]
        if m == nil then
            m = vise.mm3_64 and vise.mm3_64(name) or false
            if m and game("STREAMING::IS_MODEL_VALID", "u64->b", m) ~= true then m = false end
            known[name] = m
            if not m then log("gun: the game doesn't know " .. name .. " (new models are only read when the game starts), that part stays away") end
        end
        return m or nil
    end
    local function drop(set)
        for _, t in ipairs(set.t) do for _, p in ipairs(t.parts) do if p.h then away(p.h); p.h = nil end end end
        for i = #jobs, 1, -1 do if jobs[i].set == set then table.remove(jobs, i) end end
        if job and job.set == set then
            if job.asked then late[#late + 1] = { model = job.model, x = job.x, y = job.y, z = job.z, t = 60.0 } end
            job = nil
        end
        set.up = false
        if sets[set.car] == set then sets[set.car] = nil; count = count - 1 end
    end

    -- turned to where the motors stand. Only what has moved is hung on anew
    local HANG = "ENTITY::ATTACH_ENTITY_TO_ENTITY"
    local function hang(set, all)
        for _, t in ipairs(set.t) do
            local yaw, tilt, pods, back = t.yaw.x, t.tilt.x, t.pods.x, t.kick
            for _, p in ipairs(t.parts) do
                if p.h then
                    local up = p.flat and 0.0 or p.low and pods or tilt
                    local k = p.kick and p.kick * back * S.KICK or 0.0
                    if all or math.abs(yaw - p.yaw) > 0.02 or math.abs(up - p.up) > 0.02 or math.abs(k - p.k) > 0.0008 then
                        if not here(p.h) then drop(set); return end              -- taken away by the game: made anew
                        p.yaw, p.up, p.k = yaw, up, k
                        local a, b = math.rad(yaw), math.rad(up)
                        local c = math.cos(b)
                        -- the place goes by the joint, not by the turn: the kick has to be worked out along the barrel
                        game(HANG, "h,h,i32,v3,v3,b,b,b,b,i32->", p.h, set.car, t.joint, t.off[1] + math.sin(a) * c * k, t.off[2] - math.cos(a) * c * k, t.off[3] - math.sin(b) * k, b, 0.0, a, false, false, false, false, 2)
                    end
                end
            end
        end
    end
    local function move(set, dt)
        local g, fast = set.gun, set.fast and 2.0 or 1.0
        local most, push = S.TURN * fast, S.PUSH * fast
        for _, t in ipairs(set.t) do
            local yaw = t.want or 0.0
            if (g.arc or 30.0) >= 180.0 then                                     -- all the way round: the shorter way, and near the middle of the back the way it is on already
                local d = wrap(yaw - t.yaw.x)
                if math.abs(d) > 165.0 and d * t.yaw.v < 0.0 then d = d > 0.0 and d - 360.0 or d + 360.0 end
                yaw = t.yaw.x + d
            end
            motor(t.yaw, yaw, dt, most, push, S.TIGHT)
            local side = wrap(t.yaw.x)
            motor(t.tilt, clamp(t.want_up or 0.0, from(g.tilt_low, side, -5.0), g.tilt_high or 25.0), dt, S.TILT, push, S.TIGHT)
            if t.pods_low then motor(t.pods, math.max(t.tilt.x, from(t.pods_low, side, -90.0)), dt, S.TILT * 2.5, push * 2.0, 22.0) end
        end
        hang(set, false)
        for _, t in ipairs(set.t) do t.kick = t.kick > 0.01 and t.kick * math.exp(-dt / 0.045) or 0.0 end
    end

    -- ===== a car gets its guns =====
    local function start(car, kind)
        local g = kind and kind.gun
        if type(g) ~= "table" or type(g.turrets) ~= "table" or #g.turrets == 0 or refused[kind.id] then return end
        if not B.first("gun_parts_make") or not B.first("gun_parts_hang") then return end
        local set = { car = car, gun = g, kind = kind, t = {}, up = false, seen = true, look = 0.0, led = -9, n = 0, born = B.now }
        local new = {}
        for i, d in ipairs(g.turrets) do
            local joint = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", car, vise.joaat(d.joint))
            if type(joint) ~= "number" or joint < 0 then                         -- never hung on a joint that isn't there: that can close the game
                refused[kind.id] = true
                log("gun: the " .. tostring(kind.name) .. " has no joint " .. tostring(d.joint) .. ", its guns stay away")
                return
            end
            local t = { joint = joint, off = d.from_joint or { 0.0, 0.0, 0.0 }, pivot = d.pivot, tip = d.tip, yaw = { x = 0.0, v = 0.0 }, tilt = { x = 0.0, v = 0.0 }, pods = { x = 0.0, v = 0.0 }, kick = 0.0, parts = {} }
            for _, q in ipairs(d.parts) do
                local model = model_of(q.name)
                if model then
                    local p = { name = q.name, model = model, flat = q.flat, low = q.low, kick = q.kick, yaw = 0.0, up = 0.0, k = 0.0 }
                    t.parts[#t.parts + 1] = p
                    if q.low then t.pods_low = q.low end
                    new[#new + 1] = { set = set, part = p, model = model }
                end
            end
            set.t[i] = t
        end
        if #new == 0 then refused[kind.id] = true; return end
        for _, j in ipairs(new) do jobs[#jobs + 1] = j end
        sets[car], count, set.n = set, count + 1, #new
    end
    local function finish(set)                   -- the last one is there: all of them at once, so that nobody sees half a gun
        for _, other in ipairs(jobs) do if other.set == set then return end end
        if not here(set.car) then drop(set); return end
        hang(set, true)
        local n = 0
        for _, t in ipairs(set.t) do for _, p in ipairs(t.parts) do if p.h then n = n + 1; game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.h, true) end end end
        set.up, set.seen = true, true
        log(string.format("gun: %d of %d parts on the %s after %.1f s", n, set.n, tostring(set.kind.name), B.now - set.born))
    end
    local function make(dt)                      -- one part after the other, deep under the road, unseen, then hung on
        if not job then
            if #jobs == 0 then return end
            local at = 1
            for i, j in ipairs(jobs) do if j.set.car == B.car then at = i; break end end     -- the car he sits in first
            job = table.remove(jobs, at)
            job.t, job.asked = 0.0, false
        end
        local j = job
        j.t = j.t + dt
        if not j.asked then
            if not swept[j.model] then           -- left over from before the script was read again
                swept[j.model] = true
                for _ = 1, 6 do local h = find(j.model, B.px, B.py, B.pz, 4000.0); if not h then break end; away(h) end
                return
            end
            serial = serial + 1
            j.x, j.y, j.z = B.px + (serial % 7) * 2.0 - 6.0, B.py + (serial % 5) * 2.0, B.pz - 75.0
            local took = game("VISE::_CREATE_OBJECT", "u64,v3,b->i32", j.model, j.x, j.y, j.z, false)
            if took ~= nil and took ~= 0 then j.asked, j.t = true, 0.0
            elseif j.t > 3.0 then log("gun: the game makes no " .. j.part.name); job = nil; finish(j.set) end
            return
        end
        local h = find(j.model, j.x, j.y, j.z, 0.9)
        if h then
            mine[h], j.part.h, job = true, h, nil
            game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
            game("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
            game("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 500)
            finish(j.set)
        elseif j.t > 10.0 then
            log("gun: " .. j.part.name .. " never came")
            late[#late + 1] = { model = j.model, x = j.x, y = j.y, z = j.z, t = 60.0 }
            job = nil
            finish(j.set)
        end
    end

    -- ===== which cars are near? =====
    local list, at, wait = {}, 1, 0.0
    local function far(car)
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", car, true)
        if not x then return 1e9 end
        return math.sqrt((x - B.px) ^ 2 + (y - B.py) ^ 2 + (z - B.pz) ^ 2)
    end
    local function look(dt)
        wait = wait - dt
        if B.car and not sets[B.car] then start(B.car, B.kind) end
        if at <= #list then
            for _ = 1, 10 do
                local c = list[at]
                if not c then break end
                at = at + 1
                if not sets[c] and count < S.MOST then
                    local k = B.kind_of and B.kind_of(c)
                    if k and here(c) and far(c) < S.NEAR then start(c, k) end
                end
            end
        elseif wait <= 0.0 then
            wait, at = 0.7, 1
            table.clear(list)
            if not B.first("gun_cars") then return end
            local n = game("VISE::_POOL_SNAPSHOT", "i32->i32", 1) or 0           -- 1 = the cars
            for i = 0, math.min(n, 300) - 1 do local c = game("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 1, i); if type(c) == "string" then list[#list + 1] = c end end
        end
    end
    local sweep = 0.0
    local function tidy(dt)                      -- what didn't go at once, or came too late
        if #waste == 0 and #late == 0 then return end
        sweep = sweep - dt
        if sweep > 0.0 then return end
        sweep = 0.2
        for i = #waste, 1, -1 do local w = waste[i]; w.n = w.n + 1; if wipe(w.h) or w.n > 50 then table.remove(waste, i) end end
        for i = #late, 1, -1 do
            local l = late[i]
            l.t = l.t - 0.2
            local h = find(l.model, l.x, l.y, l.z, 0.9)
            if h then away(h); table.remove(late, i) elseif l.t <= 0.0 then table.remove(late, i) end
        end
    end
    local function inspect(car, set)             -- a few times a second: still all there, still on the car, as visible as the car
        if car ~= B.car and far(car) > S.FAR then drop(set); return end
        if not set.up then return end
        local seen = game("ENTITY::IS_ENTITY_VISIBLE", "h->b", car) ~= false
        for _, t in ipairs(set.t) do for _, p in ipairs(t.parts) do
            if p.h then
                if not here(p.h) then
                    log("gun: the game took a part of the " .. tostring(set.kind.name) .. " away, so they are made anew")
                    drop(set)
                    return
                end
                if seen ~= set.seen then game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.h, seen) end
                if game("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", p.h, car) == false then p.yaw = 999.0 end      -- it came off: hung on again in the next move
            end
        end end
        set.seen = seen
    end
    local function tick(dt)
        frame = frame + 1
        tidy(dt)
        if S.ON == 0 or not B.px or not B.there(B.ped) or B.paused then return end
        look(dt)
        for car, set in pairs(sets) do
            if not here(car) then drop(set)      -- the car is gone: its guns with it, in the same frame
            else
                set.look = set.look - dt
                if set.look <= 0.0 then set.look = 0.4; inspect(car, set) end
                if set.up and set.led < frame - 1 then                           -- nobody aims with it: back to straight ahead
                    for _, t in ipairs(set.t) do t.want, t.want_up = nil, nil end
                    move(set, dt)
                end
            end
        end
        make(dt)
    end
    vise.on_tick(function(raw)
        if wrong >= 3 then return end
        local fine, why = pcall(tick, clamp(raw > 0 and raw or 1 / 60, 0.001, 0.1))
        if not fine then
            wrong = wrong + 1
            log("gun parts ERROR " .. tostring(why))
            if wrong >= 3 then pcall(M.clear); log("gun: its parts are switched off, the rest goes on") end
        end
    end)

    -- ===== for batmobile_gun.luau =====
    function M.of(car) local s = car and sets[car]; return s and s.up and s or nil end
    -- where gun i is asked to point: degrees to the left, degrees up. nil: straight ahead
    function M.aim(set, i, yaw, up) local t = set.t[i]; t.want, t.want_up = yaw, up end
    function M.move(set, dt, fast) set.fast, set.led = fast, frame; move(set, dt); set.fast = false end
    -- the muzzle and the way of the barrel, in the car's own metres
    function M.muzzle(set, i)
        local t = set.t[i]
        local a, b = math.rad(t.yaw.x), math.rad(t.tilt.x)
        local ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
        local u, v, w = t.tip[1], t.tip[2], t.tip[3]
        return t.pivot[1] + ca * u - sa * cb * v + sa * sb * w, t.pivot[2] + sa * u + ca * cb * v - ca * sb * w, t.pivot[3] + sb * v + cb * w, -sa * cb, ca * cb, sb
    end
    function M.kick(set, i) set.t[i].kick = 1.0 end
    function M.leave(car) local s = sets[car]; if s then drop(s) end end          -- this car is taken away in a moment
    function M.clear()                           -- all of them away
        for _, set in pairs(sets) do drop(set) end
        table.clear(jobs)
    end
    return M
end

return P
