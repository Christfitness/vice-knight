-- Where does the called car start? On the lane that leads past him, some way back from him, looking the way the traffic goes there. So it only has to drive
-- forward: no turning round, no way round the block. batmobile_call.luau uses it. It belongs in scripts\lib. It asks the game's road net and the cars around.

local P = {}
P.SET = {
    BEND = 0.61,             -- 35 degrees: more than that from one point to the next one is another road
    -- how far back it starts, along the lane: the first start, a later one, the last one. around: how far from him a lane may pass
    BACK = { { least = 60.0, most = 110.0, around = 45.0 }, { least = 42.0, most = 130.0, around = 60.0 }, { least = 28.0, most = 66.0, around = 60.0 } },
    GOALS = 8,               -- so many lanes are looked at
}
-- one step back: how far, and how much to the side. The road points can lie far apart, and in a crossing one belongs to the other street
local TRY = { { 12.0, 0.0 }, { 19.0, 0.0 }, { 27.0, 0.0 }, { 38.0, 0.0 }, { 15.0, 0.32 }, { 15.0, -0.32 }, { 25.0, 0.28 }, { 25.0, -0.28 } }
function P.new(B, K)
    local C, game, first, node = P.SET, B.game, B.first, K.rooms.node
    local M = {}
    local function wrap(a) return (a + math.pi) % (2.0 * math.pi) - math.pi end
    local function flat(x, y, a, b) return math.sqrt((x - a) ^ 2 + (y - b) ^ 2) end
    -- does the direction h2 belong to the same lane as h1? 1: yes. -1: the same line, but the other way round (a road with two directions). nil: no
    local function same(h1, h2)
        local t = math.abs(wrap(h2 - h1))
        return t < C.BEND and 1 or t > math.pi - C.BEND and -1 or nil
    end
    -- The road point before this one on the same lane, against the traffic. Of several the straightest comes first
    local function before(p)
        local fx, fy = -math.sin(p.h), math.cos(p.h)
        for _, t in ipairs(TRY) do
            local a = p.h + t[2]
            local x, y, z, h = node(p.x + math.sin(a) * t[1], p.y - math.cos(a) * t[1], p.z)
            if x then
                local back, side = -((x - p.x) * fx + (y - p.y) * fy), math.abs((x - p.x) * fy - (y - p.y) * fx)
                local way = same(p.h, h)
                if back > 5.0 and side < back * 0.7 and math.abs(z - p.z) < 1.5 + back * 0.2 and (way == 1 or way == -1 and side < 1.0 + back * 0.25) then
                    return { x = x, y = y, z = z, h = way == 1 and h or wrap(h + math.pi), turned = way == -1, long = p.long + flat(x, y, p.x, p.y) }
                end
            end
        end
        return nil
    end
    -- The cars around, once for every search, six in a step. true: done
    local function traffic(j, list)
        local taken, i = nil, 0
        return function()
            if not taken then
                taken = {}
                if not first("traffic") then return true end
                for k = 1, math.min(game("VISE::_POOL_SNAPSHOT", "i32->i32", 1) or 0, 250) do taken[k] = game("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 1, k - 1) or false end
                return #taken == 0
            end
            for _ = 1, 6 do
                i = i + 1
                if i > #taken then return true end
                local h = taken[i]
                if h and h ~= j.car then
                    local x, y, z = B.real(h)
                    if x and flat(x, y, j.tx, j.ty) < 190.0 and math.abs(z - j.tz) < 12.0 then
                        local vx, vy = game("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", h, -1)
                        local a = game("ENTITY::GET_ENTITY_HEADING", "h->f32", h) or 0.0
                        local q = { x = x, y = y, hx = -math.sin(a), hy = math.cos(a), still = vx ~= nil and vx * vx + vy * vy < 1.0, who = B.there(game("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", h, -1)) }
                        list[#list + 1] = q
                        if q.still then list.still = (list.still or 0) + 1 end
                    end
                end
            end
            return false
        end
    end
    -- What the cars say about a piece of the lane, from a to b. Back: how many stand in the way / how many with a driver go with it and how many against it on its right half / against it on the left
    local function cars_on(list, a, b)
        local d = flat(a.x, a.y, b.x, b.y)
        if d < 1.0 then return 0, 0, 0, 0 end
        local ux, uy = (b.x - a.x) / d, (b.y - a.y) / d
        local stand, with, against, left = 0, 0, 0, 0
        for _, q in ipairs(list) do
            local px, py = q.x - a.x, q.y - a.y
            local along, right, way = px * ux + py * uy, px * uy - py * ux, q.hx * ux + q.hy * uy
            if along > 0.0 and along <= d and math.abs(right) < 8.0 then
                if q.still and (q.who and way > 0.5 or not q.who and math.abs(right) < 2.5) then stand = stand + 1 end
                if q.who and right > 0.5 then if way > 0.7 then with = with + 1 elseif way < -0.7 then against = against + 1 end
                elseif q.who and right < -0.5 and way < -0.7 then left = left + 1 end
            end
        end
        return stand, with, against, left
    end
    -- Looks for a start, a piece in every step. j: tx, ty, tz a road next to him, hx, hy, hz where he is, how (1 to 3), bad: lanes that didn't work, tried: starts so far.
    -- nil: not done yet / a place with its goal / false and how many there were
    function M.search(j)
        local R = C.BACK[j.how]
        local base = flat(j.tx, j.ty, j.hx, j.hy)                              -- how far the road is from him. In a park or by a tower that can be a lot: then the lanes around that road count
        local mx, my, mz = j.hx, j.hy, j.hz
        if base > 35.0 then mx, my, mz = j.tx, j.ty, j.tz end
        local cars, goals, list, many, now = {}, {}, {}, 0, nil
        local read, ask, at, chain, sorted = traffic(j, cars), 0, 1, nil, false
        local lane
        function lane(x, y, z, h, more, round)                           -- a lane near him, once
            local d = flat(x, y, j.hx, j.hy)
            if d > math.max(R.around, base + 25.0) and #goals > 0 or d > math.max(90.0, base + 60.0) then return end
            for _, g in ipairs(goals) do if flat(g.x, g.y, x, y) < 9.0 and math.abs(wrap(g.h - h)) < 0.9 then return end end
            for _, b in ipairs(j.bad) do
                if b.n >= 2 and flat(b.x, b.y, x, y) < 25.0 and math.abs(wrap(b.h - h)) < 0.9 then
                    if b.wrong and not round then lane(x, y, z, wrap(h + math.pi), more, true) end      -- it drove away from him there: perhaps the traffic goes the other way
                    return
                end
            end
            local a, b = node(x, y, z, 0)                                      -- the bigger roads first: a way in a car park may be a dead end
            goals[#goals + 1] = { x = x, y = y, z = z, h = h, d = d, long = 0.0, other = round, more = (more or 0.0) + (a and flat(a, b, x, y) < 4.0 and 0.0 or 0.25) }
        end
        local function around()                                                -- the road next to him, then the ones around him
            local r = ask == 0 and 0.0 or ({ 14.0, 28.0, 42.0 })[math.floor((ask - 1) / 8.0) + 1]
            local a = ask * math.pi * 0.25 + (r == 28.0 and 0.39 or 0.0)
            local x, y, z, h = node(mx - math.sin(a) * r, my + math.cos(a) * r, ask == 0 and mz or j.tz)
            if x then lane(x, y, z, h) end
            ask = ask + 1
        end
        local function build(g)                                                -- one lane: one point further back in every step. true: done
            local p = chain[#chain]
            local q = p.long < R.most and #chain < 16 and before(p) or nil
            if q then
                for _, c in ipairs(chain) do if flat(c.x, c.y, q.x, q.y) < 5.0 then q = nil break end end      -- in a circle
            end
            if q then
                if q.turned then g.two = true end
                chain[#chain + 1] = q
                return false
            end
            local stand, with, against, left = 0, 0, 0, 0
            for i = 2, #chain do
                local c = chain[i]
                local a, b, w, l = cars_on(cars, c, chain[i - 1])
                stand, with, against, left = stand + a, with + b, against + w, left + l
                c.stand = stand
            end
            if left > 0 and against == 0 then g.two = true end
            local wrong = against > with                                       -- the traffic goes the other way there
            local last = chain[#chain]
            for i = 2, #chain do
                local c = chain[i]
                if c.long >= R.least and c.long <= R.most or c == last and c.long >= 38.0 and c.long < R.least then      -- a short lane: from its beginning
                    local far, used = flat(c.x, c.y, j.hx, j.hy), 0.0
                    for _, q in ipairs(j.tried) do if flat(q.x, q.y, c.x, c.y) < 10.0 then used = used + 0.6 end end
                    if far > 24.0 then list[#list + 1] = { x = c.x, y = c.y, z = c.z, h = c.h, far = far, long = c.long, cars = c.stand, goal = g, with = with, against = against, cost = g.d / 60.0 + g.more + c.long / 300.0 + 0.15 * math.min(c.stand, 8) + used + (wrong and 1.5 or 0.0) } end
                end
            end
            -- a road with two directions, or the cars there go the other way, or nothing better left: the other way along the same line
            if not g.other and (g.two or wrong or j.how == 3) and #goals < C.GOALS * 2 then
                g.other = true
                local n = #goals
                lane(g.x, g.y, g.z, wrap(g.h + math.pi), g.more + ((g.two or wrong) and 0.05 or 0.9))
                if #goals > n then goals[#goals].other = true end
            end
            return true
        end
        return function()
            if read then if read() then read = nil end return nil end
            if ask <= 24 then
                around()
                if ask == 25 then
                    table.sort(goals, function(a, b) return a.d + a.more * 40.0 < b.d + b.more * 40.0 end)
                    for i = #goals, C.GOALS + 1, -1 do goals[i] = nil end
                end
                return nil
            end
            local g = goals[at]
            if g then
                chain = chain or { g }
                if build(g) then at, chain = at + 1, nil end
                return nil
            end
            if not sorted then
                sorted, many = true, #list
                table.sort(list, function(p, q) return p.cost < q.cost end)
                B.log(string.format("call: %d lanes near him, %d places on them, %d cars around, %d of them stand", #goals, many, #cars, cars.still or 0))
            end
            if now then                                                        -- is there room for the whole car?
                local ok = now.check.step()
                if ok == nil then return nil end
                local q = now.q
                now = nil
                if ok and not K.rooms.seen(q.x, q.y, q.z) then j.tried[#j.tried + 1] = q; return q end      -- looked at twice: he may have turned meanwhile
                return nil
            end
            local q = table.remove(list, 1)
            if not q then return false, many end
            local k = j.kind
            if not K.rooms.seen(q.x, q.y, q.z) then now = { q = q, check = K.rooms.check(B.ped, q.x, q.y, q.z, q.h, k.length or 6.8, k.width or 3.4, k.height or 2.3) } end
            return nil
        end
    end
    -- He walked on: the same lane, but next to where he is now. nil: it isn't near him any more
    function M.along(j, x, y)
        if not j.lane then return nil end
        local fx, fy = -math.sin(j.lane), math.cos(j.lane)
        local t = (x - j.tx) * fx + (y - j.ty) * fy
        local a, b, c, h = node(j.tx + fx * t, j.ty + fy * t, j.tz)
        local way = a and flat(a, b, x, y) < math.max(40.0, flat(j.tx, j.ty, j.hx, j.hy) + 15.0) and same(j.lane, h)
        if not way then return nil end
        return a, b, c, way == 1 and h or wrap(h + math.pi)
    end
    return M
end
return P
