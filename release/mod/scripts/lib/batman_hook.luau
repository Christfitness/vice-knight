-- Where the grapple goes: the search for the point under the middle of the screen, the small mark on it, and things that move.
-- The mark and the shot use the same search, so what is marked is what he gets. batman_grapple_glide.luau makes it once (bat.hook).
--   find(ped, x, y, z, cam)    the point the shot takes now, or nil
--   follow(z, dt)              the hook sits in something that moves: its point goes along. How far it went in this frame, or nil if it is gone
--   step(...)                  every frame: the mark
-- It belongs in scripts\lib.
local K = {}

-- ===== change a number here, save, and it reloads while the game runs =====
K.set = {
    MARK = 1.0,             -- how strong the mark is. 0 = none
    HIGH = 2.5,             -- on foot it only shows on what is at least so many metres higher than the ground he stands on (or 4 m lower), and on vehicles
    VEHICLES = 1,           -- 1: the hook also takes cars, boats, helicopters and planes. 0: it goes past them, as before
    FAST = 7.0,             -- he lands on a vehicle up to this speed (metres per second). On faster ones he pushes off and is free
    WATER = 1,              -- 1: not into the ground under water, and out of the water up to something. 0: as before
    RANGE = 110.0,          -- how far it reaches (metres; the main script says so)
}

-- A call that was never made before in his game is marked before it (guard(name)) and cleared as soon as it is back (guard(name, true)).
-- If the game closes in it, the mark is still there at the next start, and then only that one stays off
function K.guard(prefix, log)
    local known = {}
    return function(name, back)
        local g = known[name]
        if back then
            if g == "testing" then known[name] = "ok"; vise.storage.set(prefix .. name, "ok") end
            return true
        end
        if g == nil then
            g = vise.storage.get(prefix .. name) or ""
            if g == "testing" then g = "off"; vise.storage.set(prefix .. name, "off"); log("the game closed at \"" .. prefix .. name .. "\" last time, so only that stays off") end
            known[name] = g
        end
        if g == "" then known[name] = "testing"; vise.storage.set(prefix .. name, "testing") end
        return g ~= "off"
    end
end

function K.new(d)                                    -- d: game, log, ray, normal, entity, camera, feet, range, help, ledge, target()
    local S, game, ray = K.set, d.game, d.ray
    S.RANGE = d.range or S.RANGE
    local FEET = d.feet or 1.0
    local h = { shown = nil }
    local now = 0.0
    local ask_first = K.guard("hook_", d.log)
    local function try(name, call, sig, ...)
        if not ask_first(name) then return nil end
        local a, b, c = game(call, sig, ...)
        ask_first(name, true)
        return a, b, c
    end
    local function smooth(t) t = math.max(0.0, math.min(1.0, t)); return t * t * (3.0 - 2.0 * t) end
    local AIM = {}                                   -- rays around the middle of the screen: right, up (degrees), nearest first
    for _, ring in ipairs({ { 1.6, 6 }, { 3.4, 8 }, { 5.6, 10 } }) do
        for i = 0, ring[2] - 1 do
            local a = math.pi / 2 + i * 2 * math.pi / ring[2]
            AIM[#AIM + 1] = { math.tan(math.rad(math.cos(a) * ring[1])), math.tan(math.rad(math.sin(a) * ring[1])) }
        end
    end

    local wet = buffer.create(16)
    local function water(x, y, z)                    -- how high the water stands there, or nil
        if S.WATER <= 0 then return nil end
        buffer.fill(wet, 0, 0)
        return try("water", "WATER::GET_WATER_HEIGHT", "v3,buf->b", x, y, z, wet) == true and buffer.readf32(wet, 0) or nil
    end
    local function there(e) return vise.native.handle_valid(e) and game("ENTITY::DOES_ENTITY_EXIST", "h->b", e) == true end
    local function speed(e)
        local x, y, z = game("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", e, -1)
        if not x or x ~= x then return 0.0, 0.0, 0.0, 0.0 end
        return x, y, z, math.sqrt(x * x + y * y + z * z)
    end
    -- what the last ray has hit: a vehicle or a thing that moves, else nil
    local function thing()
        local e = d.entity()
        if not vise.native.handle_valid(e) then return nil end
        if S.VEHICLES > 0 and game("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", e) == true then return e, true end
        local _, _, _, v = speed(e)
        return v > 0.3 and v < 60.0 and e or nil, false
    end

    -- ===== boats, helicopters and planes: small in the picture and never still, so near the middle is enough =====
    local craft, scan, wait, taken = {}, nil, 0.0, {}
    local function look_for_craft(px, py, pz, dt)
        if S.VEHICLES <= 0 then return end
        wait = wait - dt
        if not scan then
            if wait > 0.0 then return end
            wait = 0.8
            local n = math.min(try("craft", "VISE::_POOL_SNAPSHOT", "i32->i32", 1) or 0, 250)      -- 1 = vehicles. Never 2, the things: with that the game closes
            for i = 1, n do taken[i] = game("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 1, i - 1) or false end
            scan = { i = 0, n = n, list = {} }
        end
        for _ = 1, 10 do
            if scan.i >= scan.n then craft, scan = scan.list, nil; return end
            scan.i = scan.i + 1
            local e = taken[scan.i]
            if e and there(e) then
                local class = game("VEHICLE::GET_VEHICLE_CLASS", "h->u32", e)
                if class == 14 or class == 15 or class == 16 then
                    local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
                    if x and (x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2 < (S.RANGE + 25.0) ^ 2 then scan.list[#scan.list + 1] = e end
                end
            end
        end
    end
    local function near_craft(ped, q)
        local best, bx, by, bz, off = nil, 0.0, 0.0, 0.0, 1e9
        for _, e in ipairs(craft) do
            local x, y, z = nil, nil, nil
            if there(e) then x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true) end
            if x then
                local dx, dy, dz = x - q.x, y - q.y, z - q.z
                local along = dx * q.fx + dy * q.fy + dz * q.fz
                if along > 5.0 and along < S.RANGE then
                    local side = math.sqrt(math.max(0.0, dx * dx + dy * dy + dz * dz - along * along))
                    local miss = side - 1.8 - along * 0.045                    -- 2.6 degrees around it
                    if miss < 0.0 and side / along < off then best, bx, by, bz, off = e, dx, dy, dz, side / along end
                end
            end
        end
        if not best then return nil end
        local l = math.sqrt(bx * bx + by * by + bz * bz)
        bx, by, bz = bx / l, by / l, bz / l
        local far = math.min(S.RANGE, l + 4.0)
        local x, y, z = ray(ped, q.x, q.y, q.z, q.x + bx * far, q.y + by * far, q.z + bz * far, 19)
        if x and d.entity() == best then return best, x, y, z, bx, by, bz end
        -- nothing in between and no body to hit: far away the game leaves that out. Then its middle
        if not x then return best, q.x + bx * l, q.y + by * l, q.z + bz * l, bx, by, bz end
        return nil
    end

    -- ===== where he looks =====
    -- q: one look. At most so many of the rays around the middle at once; for the mark they are spread over a few frames
    local function begin(px, py, pz, cam)
        if not cam then return nil end
        -- start level with the player, so things between the camera and his back don't count
        local skip = math.max(0.0, (px - cam.x) * cam.fx + (py - cam.y) * cam.fy + (pz - cam.z) * cam.fz) + 0.6
        return { x = cam.x + cam.fx * skip, y = cam.y + cam.fy * skip, z = cam.z + cam.fz * skip, fx = cam.fx, fy = cam.fy, fz = cam.fz, h = cam.heading, i = 0 }
    end
    local function look(ped, q, most)                -- true: done (q.hx is nil if there is nothing)
        local what, R = S.VEHICLES > 0 and 19 or 17, S.RANGE
        if q.i == 0 then
            q.i = 1
            if craft[1] then
                local e, x, y, z, dx, dy, dz = near_craft(ped, q)
                if e then q.e, q.hx, q.hy, q.hz, q.dx, q.dy, q.dz = e, x, y, z, dx, dy, dz; return true end
            end
            q.dx, q.dy, q.dz = q.fx, q.fy, q.fz
            q.hx, q.hy, q.hz = ray(ped, q.x, q.y, q.z, q.x + q.fx * R, q.y + q.fy * R, q.z + q.fz * R, what)
            if q.hx or not d.help then return true end
        end
        local rx, ry = math.cos(q.h), math.sin(q.h)                                              -- to the right
        local ux, uy, uz = -rx * 0.0 - ry * -q.fz, rx * -q.fz, rx * q.fy - ry * q.fx             -- and up
        for _ = 1, most do
            local a = AIM[q.i]
            if not a then return true end
            q.i = q.i + 1
            local ax, ay, az = q.fx + rx * a[1] + ux * a[2], q.fy + ry * a[1] + uy * a[2], q.fz + uz * a[2]
            local l = math.sqrt(ax * ax + ay * ay + az * az)
            ax, ay, az = ax / l, ay / l, az / l
            q.hx, q.hy, q.hz = ray(ped, q.x, q.y, q.z, q.x + ax * R, q.y + ay * R, q.z + az * R, what)
            if q.hx then q.dx, q.dy, q.dz, q.helped = ax, ay, az, true; return true end
        end
        return AIM[q.i] == nil
    end

    -- ===== what is there: a floor, a roof edge, a bare wall, or something that moves =====
    -- f: x, y, z where the line pulls him; kind, land; dx, dy, dz the way of the shot; mx, my, mz the point itself, for the mark; e, o: what moves, and the point in it
    local function judge(ped, q)
        local hx, hy, hz, dx, dy, dz = q.hx, q.hy, q.hz, q.dx, q.dy, q.dz
        local nux, nuy, nuz = d.normal()
        local e, car = q.e, true
        if not e then e, car = thing() end
        local f = { dx = dx, dy = dy, dz = dz, nx = nux, ny = nuy, mx = hx, my = hy, mz = hz, kind = "wall", helped = q.helped }
        local flat = math.sqrt(dx * dx + dy * dy)
        local ux, uy = flat > 0.01 and dx / flat or 0.0, flat > 0.01 and dy / flat or 0.0
        if e then
            local ox, oy, oz = try("inside", "ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", e, hx, hy, hz)
            if not ox then return nil end
            local vx, vy, vz, v = speed(e)
            f.e, f.o, f.car, f.vx, f.vy, f.vz = e, { ox, oy, oz }, car, vx, vy, vz
            -- slow and close to the ground or the water: he lands on it. Its top close to where the hook sits, else over its middle
            local low = ray(ped, hx - ux * 0.3, hy - uy * 0.3, hz, hx - ux * 0.3, hy - uy * 0.3, hz - 6.0, 17)
            local w = not low and water(hx, hy, hz + 1.0) or nil
            if v < S.FAST and (low or w and hz - w < 6.0) then
                local cx, cy, cz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
                for i, p in ipairs({ { hx + ux * 0.6, hy + uy * 0.6, hz }, { cx or hx, cy or hy, cz or hz } }) do
                    local x, y, z = ray(ped, p[1], p[2], p[3] + 4.0, p[1], p[2], p[3] - 0.8, 2)
                    local _, _, up = d.normal()
                    if x and d.entity() == e and (not up or up > 0.75) and z > hz - 0.6 and (i == 2 or z < hz + 2.6) then f.kind, f.land = "roof", { x = x, y = y, z = z }; break end
                end
            end
            if f.land then f.x, f.y, f.z = f.land.x - ux * 1.15, f.land.y - uy * 1.15, f.land.z + FEET + 0.55
            else f.x, f.y, f.z = hx - dx * 0.7, hy - dy * 0.7, hz + 0.3 end
            return f
        end
        if S.WATER > 0 and hz < h.level then                                    -- the ground of the sea is no place to go
            local w = water(hx, hy, hz + 0.5)
            if w and w > hz + 0.9 then return nil end
        end
        -- a floor, a street or a flat roof: he lands on the spot
        local land = nil
        if not nux or nuz > 0.6 then
            local bx, by = hx - ux * 0.4, hy - uy * 0.4
            local gx, _, gz = ray(ped, bx, by, hz + 0.8, bx, by, hz - 0.8)
            if gx and math.abs(gz - hz) < 0.45 then f.kind, land = "floor", { x = bx, y = by, z = gz } end
        end
        if not land and flat > 0.2 and d.ledge > 0 then
            -- climb the wall in steps until a ray goes over the top: that is the roof edge
            local wx, wy = hx, hy
            local ox, oy = -ux, -uy                                             -- straight out from the wall
            if nux and nuz < 0.5 then local l = math.sqrt(nux * nux + nuy * nuy); if l > 0.3 then ox, oy = nux / l, nuy / l end end
            for up = 1, d.ledge do
                if not ray(ped, hx - ux * 1.5, hy - uy * 1.5, hz + up, hx + ux * 1.5, hy + uy * 1.5, hz + up) then
                    hz = hz + up
                    for _, deep in ipairs({ 2.1, 1.3 }) do                      -- a step or two in from the edge, if the roof is that deep
                        local gx, gy, gz = ray(ped, wx + ux * deep, wy + uy * deep, hz + 2.2, wx + ux * deep, wy + uy * deep, hz - 2.0)
                        if gx then f.kind, land = "roof", { x = gx, y = gy, z = gz }; f.edge = { wx, wy, gz, ox, oy }; break end
                    end
                    break
                end
            end
        end
        f.land = land
        if f.kind == "floor" then
            f.x, f.y, f.z = land.x, land.y, land.z + FEET + 0.5
            f.mx, f.my, f.mz = land.x, land.y, land.z + 0.05
        else
            local gap = land and 1.15 or 0.7                                    -- stop just short of the wall, higher than the edge
            f.x, f.y = hx - dx * gap, hy - dy * gap
            f.z = land and land.z + FEET + 0.55 or hz + 0.3
            if land then f.mz = land.z elseif hz ~= q.hz then f.mz = hz end
        end
        return f
    end
    h.level = 1e9                                    -- only what is lower than he is can be under water
    function h.find(ped, px, py, pz, cam)
        local q = begin(px, py, pz, h.eye and h.eye() or cam)                   -- (from the edge of a roof another camera shows the picture)
        if not q then return nil end
        h.level = pz - 0.5
        look(ped, q, 99)
        local f = q.hx and judge(ped, q) or nil
        -- a blink ago it was marked, and it is still there: a frame's shake of the camera must not take it away from him
        if not f and h.shown and now - h.shown.at < 0.12 and (not h.shown.e or there(h.shown.e)) then f = h.shown end
        h.fired = f                                                             -- for the crouch on the edge
        return f, q
    end

    -- ===== the hook in something that moves =====
    -- z: the line, or the last curve onto it. Everything that is fixed to the world in it goes along with the thing
    function h.hold(z, f)
        z.e, z.o, z.car = f.e, f.o, f.car
        z.ex_, z.ey_, z.ez_ = f.mx, f.my, f.mz
        z.mvx, z.mvy, z.mvz = f.vx, f.vy, f.vz
    end
    function h.at(z)                                 -- where the claw sits right now: for the rope in this picture
        if not there(z.e) then return end
        local x, y, zz = game("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", z.e, z.o[1], z.o[2], z.o[3])
        if x and x == x and z.bite then z.bite[1], z.bite[2], z.bite[3] = x, y, zz end
    end
    function h.follow(z, dt)
        if not there(z.e) then return nil end
        local x, y, zz = game("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", z.e, z.o[1], z.o[2], z.o[3])
        if not x or x ~= x then return nil end
        local dx, dy, dz = x - z.ex_, y - z.ey_, zz - z.ez_
        if dx * dx + dy * dy + dz * dz > math.max(4.0, 90.0 * dt) ^ 2 then return nil end      -- it jumped away
        z.ex_, z.ey_, z.ez_ = x, y, zz
        local k = 1.0 - math.exp(-12.0 * dt)                                   -- its speed, without the unevenness of single frames
        z.mvx, z.mvy, z.mvz = z.mvx + (dx / dt - z.mvx) * k, z.mvy + (dy / dt - z.mvy) * k, z.mvz + (dz / dt - z.mvz) * k
        z.x, z.y, z.z = z.x + dx, z.y + dy, z.z + dz
        if z.x0 then z.x0, z.y0, z.z0 = z.x0 + dx, z.y0 + dy, z.z0 + dz end
        if z.land then z.land.x, z.land.y, z.land.z = z.land.x + dx, z.land.y + dy, z.land.z + dz end
        if z.bite then z.bite[1], z.bite[2], z.bite[3] = x, y, zz end
        return dx, dy, dz
    end

    -- ===== the mark =====
    -- busy: something else has him, or the shot is not possible now. air: he is in the air. floor: how high the ground is that he stands on
    local q, pause = nil, 0.0
    local count, last = {}, nil
    function h.step(ped, px, py, pz, dt, busy, air)
        now = now + dt
        h.level = pz - 0.5
        if S.MARK <= 0.0 then h.shown = nil; return end
        if busy and not h.perched then q, h.shown = nil, nil; return end
        look_for_craft(px, py, pz, dt)
        pause = pause - dt
        if not q and pause <= 0.0 then q = begin(px, py, pz, h.eye and h.eye() or d.camera()); pause = 0.08 end
        if q and look(ped, q, 7) then
            local f = q.hx and judge(ped, q) or nil
            q = nil
            if f then
                local far = math.sqrt((f.x - px) ^ 2 + (f.y - py) ^ 2 + (f.z - pz) ^ 2)
                local up = f.mz - (pz - FEET)
                f.show = far >= 4.0 and (air or f.e ~= nil and far > 6.0 or up >= S.HIGH or up <= -4.0)
                f.at = now
                if f.kind == "floor" and (far < 12.0 or up > -4.0 and up < S.HIGH) then f.show = false end      -- a short drop: not on the street right below him
                -- on foot it waits until he really looks there: it doesn't jump from car to car
                local o = h.shown
                local same = o and (f.e and f.e == o.e or not f.e and not o.e and (f.mx - o.mx) ^ 2 + (f.my - o.my) ^ 2 + (f.mz - o.mz) ^ 2 < 9.0)
                f.seen = same and (o.seen or 0) + 1 or 0
                if not air and f.seen < 2 then f.show = false end
                h.shown = f
            else h.shown = nil end
        end
        local f = h.shown
        local T = d.target()
        if not f or not f.show or not T or T.active() then return end
        local x, y, z = f.mx, f.my, f.mz
        if f.e then
            if not there(f.e) then h.shown = nil; return end
            x, y, z = game("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", f.e, f.o[1], f.o[2], f.o[3])
            if not x then h.shown = nil; return end
        end
        -- for the log: the first times on each kind of thing, and what it was
        if not f.told then
            f.told = true
            local kind = f.e and (f.car and "a vehicle" or "a thing that moves") or f.kind == "roof" and "a roof edge" or f.kind == "floor" and "the ground" or "a wall"
            if last ~= kind and (count[kind] or 0) < 4 then
                count[kind] = (count[kind] or 0) + 1
                d.log(string.format("grapple mark: on %s, %.0f m away, %.0f m %s him%s", kind, math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2), math.abs(z - pz), z > pz and "above" or "below", f.e and string.format(", it moves at %.0f m/s", math.sqrt(f.vx ^ 2 + f.vy ^ 2 + f.vz ^ 2)) or ""))
            end
            last = kind
        end
        T.mark(x, y, z, { look = f.kind == "roof" and not f.e and "grapple_edge" or "grapple", name = "grapple", k = S.MARK * (f.kind == "floor" and 0.6 or 1.0) })
    end
    return h
end

return K
