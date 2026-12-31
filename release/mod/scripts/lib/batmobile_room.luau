-- Is there room for a whole car? Looks for a place on a road or on free, even ground, and checks all of it, not only its middle.
-- batmobile_garage.luau uses it. It belongs in scripts\lib. Rays only, a few in every frame.

local P = {}
P.SET = {
    ROAD = 1,                -- a place on a road first. 0 = the nearest free place, road or not
    SIDE = 0.45,             -- so much room around the car, in metres
    STEP = 0.16,             -- how uneven the ground under it may be
    SLOPE = 0.15,            -- how steep: 0.15 = 8.5 degrees
    NEAR = 6.0, FAR = 26.0,  -- how far from him it is looked for
    RAYS = 40,               -- about so many rays in a frame
    MOST = 5500,             -- so many for one search, then it says there is no room: about 2 seconds
}
local SOLID, ALL = 1, 1 + 2 + 4 + 8 + 16 + 256                 -- the ground and houses; and cars, people, things, trees as well
function P.new(B)
    local C, game, first = P.SET, B.game, B.first
    local hit_b, end_b, nrm_b, ent_b = buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(16)
    local M, used, all = {}, 0, 0
    local function ray(from, x1, y1, z1, x2, y2, z2, mask)
        used, all = used + 1, all + 1
        buffer.fill(hit_b, 0, 0); buffer.fill(end_b, 0, 0); buffer.fill(nrm_b, 0, 0); buffer.fill(ent_b, 0, 0)
        local id = game("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x1, y1, z1, x2, y2, z2, mask, from, 7)
        if not id or id == 0 then return nil end
        if game("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf->i32", id, hit_b, end_b, nrm_b, ent_b) ~= 2 or buffer.readu8(hit_b, 0) == 0 then return nil end
        return buffer.readf32(end_b, 0), buffer.readf32(end_b, 4), buffer.readf32(end_b, 8)
    end
    local at_b, way_b = buffer.create(16), buffer.create(16)
    function M.node(x, y, z, which)                                                -- the road next to a point: its place and direction. which: 1 or nothing = any road, 0 = the bigger ones
        if C.ROAD == 0 or not first("node") then return nil end
        buffer.fill(at_b, 0, 0); buffer.fill(way_b, 0, 0)
        if game("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", x, y, z, at_b, way_b, which or 1) ~= true then return nil end
        local a, b, c, h = buffer.readf32(at_b, 0), buffer.readf32(at_b, 4), buffer.readf32(at_b, 8), buffer.readf32(way_b, 0)
        if a ~= a or b ~= b or c ~= c or h ~= h or math.abs(a) + math.abs(b) < 1.0 then return nil end
        return a, b, c, h
    end
    function M.seen(x, y, z)                                                       -- could he see a car there?
        if first("in_view") and game("CAMERA::IS_SPHERE_VISIBLE", "v3,f32->b", x, y, z + 1.0, 4.5) ~= true then return false end
        local cx, cy, cz = game("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        if not cx then return true end
        for _, up in ipairs({ 0.8, 2.2 }) do if not ray(B.ped, cx, cy, cz, x, y, z + up, SOLID) then return true end end      -- no house in between
        return false
    end
    -- The whole place under and around a car: x, y its middle, z about the height of the ground, h where it looks.
    -- Step by step, so that it can be spread over frames: call step() until it says something. One step is at most 8 rays.
    -- true, height of the ground in the middle / false, why not / nil: not done yet
    function M.check(from, x, y, z, h, long, wide, high)
        local fx, fy = -math.sin(h), math.cos(h)
        local rx, ry = math.cos(h), math.sin(h)
        local L, W = long * 0.5 + C.SIDE, wide * 0.5 + C.SIDE
        local part, i = 0, 0
        local g, sum, su, sv, uu, vv = {}, 0.0, 0.0, 0.0, 0.0, 0.0
        local mid, along, across = 0.0, 0.0, 0.0
        local function ground(u, v) return mid + along * u + across * v end
        local lines = {}                                                       -- the last part: { along it or across it, how high, how many, where }
        local function quick()                                                 -- 0. four corners and the middle, three lines along it. Most bad places end here
            local c = {}
            for k, q in ipairs({ { 0.0, 0.0 }, { L, W }, { L, -W }, { -L, W }, { -L, -W } }) do
                local px, py = x + fx * q[1] + rx * q[2], y + fy * q[1] + ry * q[2]
                local _, _, gz = ray(from, px, py, z + 2.2, px, py, z - 3.0, SOLID)
                if not gz then return false, "no ground under it" end
                c[k] = gz
            end
            if math.abs((c[2] + c[5] - c[3] - c[4]) * 0.25) > C.STEP or math.abs((c[2] + c[3] + c[4] + c[5]) * 0.25 - c[1]) > C.STEP then return false, "uneven ground" end
            if math.sqrt(((c[2] + c[3] - c[4] - c[5]) / (4.0 * L)) ^ 2 + ((c[2] + c[4] - c[3] - c[5]) / (4.0 * W)) ^ 2) > C.SLOPE * 1.1 then return false, "too steep" end
            for _, v in ipairs({ -W * 0.8, 0.0, W * 0.8 }) do
                if ray(from, x - fx * L + rx * v, y - fy * L + ry * v, (c[4] + c[5]) * 0.5 + 0.7, x + fx * L + rx * v, y + fy * L + ry * v, (c[2] + c[3]) * 0.5 + 0.7, ALL) then return false, "something is there" end
            end
            part, i = 1, 0
            return nil
        end
        local function under()                                                 -- 1. the ground: 9 by 5 points, a row in each step
            local u = L * (i - 4) * 0.25
            for k = -2, 2 do
                local v = W * k * 0.5
                local px, py = x + fx * u + rx * v, y + fy * u + ry * v
                local _, _, gz = ray(from, px, py, z + 2.2, px, py, z - 3.0, SOLID)
                if not gz then return false, "no ground under it" end
                g[#g + 1] = { u, v, gz, px, py }
                sum, su, sv, uu, vv = sum + gz, su + u * gz, sv + v * gz, uu + u * u, vv + v * v
            end
            i = i + 1
            if i < 9 then return nil end
            mid, along, across = sum / #g, su / uu, sv / vv
            if math.sqrt(along * along + across * across) > C.SLOPE then return false, "too steep" end
            for _, q in ipairs(g) do if math.abs(q[3] - mid - along * q[1] - across * q[2]) > C.STEP then return false, "uneven ground" end end
            part, i = 2, 0
            return nil
        end
        local function over()                                                  -- 2. nothing over it: from above down to the same ground, everything counts
            for _ = 1, 8 do
                i = i + 1
                local q = g[i]
                if not q then break end
                local _, _, top = ray(from, q[4], q[5], q[3] + high + 0.6, q[4], q[5], q[3] - 0.2, ALL)
                if top and top > q[3] + 0.18 then return false, "something is there" end
            end
            if i < #g then return nil end
            part, i = 3, 0
            -- lines along it and across it, close enough that a thin trunk or a post doesn't slip through
            for k, up in ipairs({ 0.35, 1.0, 1.7 }) do
                if up < high + 0.5 then
                    lines[#lines + 1] = { true, up, math.ceil(W * 2.0 / 0.22) }
                    if k < 3 then lines[#lines + 1] = { false, up, math.ceil(L * 2.0 / 0.30) } end
                end
            end
            return nil
        end
        local function through()                                               -- 3. nothing in it
            local l = lines[1]
            if not l then return true, mid end
            local up, n = l[2], l[3]
            for _ = 1, 8 do
                if i > n then break end
                local hit
                if l[1] then
                    local v = -W + 2.0 * W * i / n
                    hit = ray(from, x - fx * L + rx * v, y - fy * L + ry * v, ground(-L, v) + up, x + fx * L + rx * v, y + fy * L + ry * v, ground(L, v) + up, ALL)
                else
                    local u = -L + 2.0 * L * i / n
                    hit = ray(from, x + fx * u - rx * W, y + fy * u - ry * W, ground(u, -W) + up, x + fx * u + rx * W, y + fy * u + ry * W, ground(u, W) + up, ALL)
                end
                if hit then return false, "something is there" end
                i = i + 1
            end
            if i > n then table.remove(lines, 1); i = 0 end
            if not lines[1] then return true, mid end
            return nil
        end
        local c = {}
        function c.step()
            if part == 0 then return quick() elseif part == 1 then return under() elseif part == 2 then return over() end
            return through()
        end
        return c
    end
    -- the same in one go: the height of the ground, or nil and why not
    function M.free(from, x, y, z, h, long, wide, high)
        local c = M.check(from, x, y, z, h, long, wide, high)
        for _ = 1, 200 do
            local ok, r = c.step()
            if ok then return r elseif ok == false then return nil, r end
        end
        return nil, "it takes too long"
    end
    -- A search over several frames: call step() until it says something. from: him, k: the car's record.
    -- true, x, y, z of the ground, direction, on a road / false, why not / nil: still looking
    function M.search(from, x, y, z, h, k)
        local why, tried = "no place", 0
        all = 0
        local s, known = {}, {}                                                -- known: roads that were looked at already
        local round, d, i = 1, C.NEAR, 0                                       -- 1: on a road, 2: anywhere it is free and even. How far, and which direction
        local todo, now = {}, nil                                              -- places to be looked at, and the one that is looked at
        local function offer(cx, cy, cz, way, road) todo[#todo + 1] = { cx, cy, cz, way, road } end
        local function collect()                                               -- the next direction: which places are there
            local a = h + (i % 2 == 0 and 1 or -1) * math.ceil(i / 2) * math.pi / 8.0      -- before him first
            local cx, cy = x - math.sin(a) * d, y + math.cos(a) * d
            if round == 1 then                                                 -- the road next to that point, if it isn't too far from him
                local nx, ny, nz, nh = M.node(cx, cy, z - 1.0)
                local far = nx and math.sqrt((nx - x) ^ 2 + (ny - y) ^ 2) or 999.0
                local new = far > C.NEAR - 1.0 and far < C.FAR and math.abs(nz - z) < 6.0
                if new then for _, q in ipairs(known) do if math.abs(q[1] - nx) + math.abs(q[2] - ny) < 3.0 then new = false end end end
                if new then
                    known[#known + 1] = { nx, ny }
                    local _, _, gz = ray(from, nx, ny, nz + 2.0, nx, ny, nz - 3.0, SOLID)
                    if gz then offer(nx, ny, gz, nh, true) end
                end
            elseif d <= 21.0 then
                local _, _, gz = ray(from, cx, cy, z + 1.5, cx, cy, z - 5.0, SOLID)
                if gz then for q = 0, 3 do offer(cx, cy, gz, a + math.pi * 0.5 + q * math.pi * 0.25, false) end end
            end
            i = i + 1
            if i > 15 then i, d = 0, d + 3.0 end
            if d > C.FAR or all > (round == 1 and C.MOST * 0.5 or C.MOST) then round, d, i = round + 1, C.NEAR, 0 end
        end
        local function one()                                                   -- one piece of work
            if now then
                local ok, r = now.check.step()
                if ok == nil then return nil end
                local q = now.q
                now = nil
                if ok then s.x, s.y, s.z, s.h, s.road = q[1], q[2], r, q[4], q[5]; return true end
                why = r
            elseif todo[1] then
                local q = table.remove(todo, 1)
                tried = tried + 1
                if ray(from, x, y, z + 0.2, q[1], q[2], q[3] + 1.0, SOLID) then why = "behind a wall"      -- he can get there: no wall between him and the place
                else now = { q = q, check = M.check(from, q[1], q[2], q[3], q[4], k.length or 6.8, k.width or 3.4, k.height or 2.3) } end
            elseif round > 2 then return false
            else collect() end
            return nil
        end
        function s.step()
            used = 0
            for _ = 1, 60 do                                                   -- until this frame's share of rays is used up
                local r = one()
                if r then return true, s.x, s.y, s.z, s.h, s.road
                elseif r == false then return false, why .. ", " .. tried .. " places looked at" end
                if used >= C.RAYS then break end
            end
            return nil
        end
        return s
    end
    -- For the call, where the game knows no road: free, even ground 25 to 70 m from him, where he can't see it. The whole place is looked at as above.
    -- He has to get there on foot: nothing solid in between, or only round one corner. From a roof nobody can tell, there it is the street below.
    -- step(): true, x, y, height of the ground, direction / false, why not / nil: not done yet
    local wet_b = buffer.create(16)
    local function wet(x, y, z, top)                                               -- is there water over the ground?
        if not first("water") then return false end
        buffer.fill(wet_b, 0, 0)
        return game("WATER::GET_WATER_HEIGHT", "v3,buf->b", x, y, math.max(top, z + 0.5), wet_b) == true and buffer.readf32(wet_b, 0) > z + 0.1
    end
    function M.aside(from, x, y, z, k)
        local s, todo, now, corners, tried, why = {}, {}, nil, {}, 0, "no even ground"
        local n, deep, low, below = 0, 0, 1e9, nil                             -- below: he stands on a roof, and this is the height of the street
        local d, i = 25.0, 0
        all = 0
        local function level()                                                 -- how high does he stand over the ground around him?
            for _ = 1, 8 do
                local a, e = n * math.pi / 8.0, n < 16 and 30.0 or 60.0
                local _, _, gz = ray(from, x - math.sin(a) * e, y + math.cos(a) * e, z + 1.5, x - math.sin(a) * e, y + math.cos(a) * e, z - 200.0, SOLID)
                if gz then low = math.min(low, gz); if gz < z - 8.0 then deep = deep + 1 end end
                n = n + 1
            end
            if n >= 32 and deep >= 8 then below = low end
        end
        local function corner()                                                -- places that he can walk to straight
            local q = n - 32
            local t, e = q * math.pi / 4.0 + (q > 7 and 0.39 or 0.0), q > 7 and 24.0 or 12.0
            local cx, cy = x - math.sin(t) * e, y + math.cos(t) * e
            local _, _, gz = ray(from, cx, cy, z + 1.5, cx, cy, z - 3.0, SOLID)
            if gz and not ray(from, x, y, z + 0.2, cx, cy, gz + 1.2, SOLID) then corners[#corners + 1] = { cx, cy, gz + 1.2 } end
            n = n + 1
        end
        local function on_foot(a, b, c)
            if below or not ray(from, x, y, z + 0.2, a, b, c + 1.0, SOLID) then return true end
            for _, q in ipairs(corners) do if not ray(from, q[1], q[2], q[3], a, b, c + 1.0, SOLID) then return true end end
            return false
        end
        local function one()
            if n < 32 then level(); return nil elseif n < 48 and not below then corner(); return nil end
            if now then
                local ok, gz = now.check.step()
                if ok == nil then return nil end
                local q = now.q
                now = nil
                if not ok then why = gz; return nil end
                if M.seen(q[1], q[2], gz) then why = "he would see it"; return nil end      -- asked again: he may have turned
                local L, W = (k.length or 6.8) * 0.5 + C.SIDE, (k.width or 3.4) * 0.5 + C.SIDE
                for _, c in ipairs({ { L, W }, { L, -W }, { -L, W }, { -L, -W } }) do      -- its corners as well, by a shore
                    local a, b = q[1] - math.sin(q[4]) * c[1] + math.cos(q[4]) * c[2], q[2] + math.cos(q[4]) * c[1] + math.sin(q[4]) * c[2]
                    if wet(a, b, gz, z) then why = "water"; return nil end
                end
                s.x, s.y, s.z, s.h = q[1], q[2], gz, q[4]
                return true
            end
            local q = table.remove(todo, 1)
            if q then
                tried = tried + 1
                now = { q = q, check = M.check(from, q[1], q[2], q[3], q[4], k.length or 6.8, k.width or 3.4, k.height or 2.3) }
                return nil
            end
            if d > 70.0 or all > C.MOST then return false end
            local a = i * math.pi / 8.0 + d * 0.04
            local cx, cy = x - math.sin(a) * d, y + math.cos(a) * d
            local _, _, gz = ray(from, cx, cy, z + 1.5, cx, cy, below and below - 1.0 or z - 8.0, SOLID)
            if gz and (not below or gz < below + 3.0) then
                if M.seen(cx, cy, gz) then why = "he would see it"
                elseif wet(cx, cy, gz, z) then why = "water"
                elseif not on_foot(cx, cy, gz) then why = "behind a wall"
                else for t = 0, 3 do todo[#todo + 1] = { cx, cy, gz, a + math.pi * 0.25 * t } end end
            end
            i = i + 1
            if i > 15 then i, d = 0, d + 5.0 end
            return nil
        end
        function s.step()
            used = 0
            for _ = 1, 60 do
                local ok = one()
                if ok then return true, s.x, s.y, s.z, s.h, below ~= nil
                elseif ok == false then return false, why .. ", " .. tried .. " places looked at" end
                if used >= C.RAYS then break end
            end
            return nil
        end
        return s
    end
    M.ray = ray
    function M.fresh() used = 0 end                                                -- a new frame
    function M.enough() return used >= C.RAYS end
    function M.idle() return used == 0 end                                         -- no ray in this frame yet
    return M
end
return P
