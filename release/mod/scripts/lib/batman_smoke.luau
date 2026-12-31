-- Smoke: the cloud of the smoke bomb, the burst of dust under a hard landing, and the ring that runs out over the ground.
-- One copy for all of them: batman_grapple_glide.luau makes it (bat.smoke), and the fight's effects step it and draw it with the pictures they hold.
--   cloud(x, y, z, size, seconds, how)   size: how far it reaches at its widest, in metres. how = { burst = true }: a landing, low, hides nobody
--                                        and with it power = how hard, 0 to 1, seeded = how many of the game's own are there already
--   seed(x, y, z, n, power)              n of the game's own smoke there, one a frame. It needs about 1.5 s until it is thick, so: early. power: 0 to 1, a landing that hard, or "bomb"
--   ring(x, y, z, power, nx, ny, nz)     power 0 to 1. n: which way the ground faces
--   hidden(x, y, z)                      how deep this place is in bomb smoke, 0 to 1
-- cloud and ring only write into a list. Nobody is hurt by any of it.

local K = {}

-- ===== change a number here, save, and it reloads while the game runs. 0 switches it off =====
K.set = {
    ON = 1,
    THICK = 1.0,            -- how thick the smoke is
    PUFFS = 34,             -- how many clouds a bomb is made of. Fewer cost less
    LANDING = 1.0,          -- the burst under a landing
    RING = 1.0,             -- the ring on the ground
    GAME = 1,               -- 1: the game's own smoke, without damage: it takes the light and lies rightly behind and in front of things. 0: only the drawn one
    GRENADES = 6,           -- how many of them make one bomb. One alone is too thin, and they take about 1.5 s until they are thick
    SHADE = 0.55,           -- how bright the drawn dust is, next to white. The game's own takes the light by itself
    -- The game's smoke under a landing: one piece of it already fills more than ten metres for 7 s, however hard he lands. So:
    LAND_GAME = 1,          -- 0: never, only the drawn dust
    LAND_FROM = 0.5,        -- only for landings at least this hard (0 to 1), if it can be taken away again (LAND_THIN)
    LAND_THIN = 0,          -- so many seconds after he has hit the ground it is taken away. 0: it can't be, then the next two count
    LAND_ALONE = 0.9,       -- without LAND_THIN: only for landings at least this hard,
    LAND_AWAY = 7.0,        -- and so many metres behind him as the camera sees it, so that it rises in the background and he is seen
    NIGHT = 0.62,           -- so much darker it is at night, or it would shine
    COVER = 1,              -- 1: what stands in front of the smoke hides it (one line of sight a frame). 0: it lies over everything
    INSIDE = 1.0,           -- how thick the veil is while the camera is in it
}

function K.new(d, first)
    local S, game, clock = K.set, d.game, d.clock
    local M = { clouds = {}, rings = {}, shown = 0, set = K.set }
    local list, old = {}, {}
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
    local dice = 90210
    local function own(a, b) dice = dice * 48271 % 2147483647; return a + (b - a) * (dice / 2147483647) end

    -- ===== the light of the place =====
    -- where the sun stands and how bright it is there: high and white at noon, low and warm in the evening, a dark blue at night
    local sun = { at = -99.0, x = 0.3, y = -0.3, z = 0.9, lit = 1.0, warm = 0.0, night = 0.0 }
    local function daylight()
        if clock() - sun.at < 6.0 then return end
        sun.at = clock()
        local h = first("clock") and game("CLOCK::GET_CLOCK_HOURS", "->i32")
        if not h then return end
        h = h + (game("CLOCK::GET_CLOCK_MINUTES", "->i32") or 0) / 60.0
        local way = clamp((h - 6.75) / 13.0, 0.0, 1.0) * math.pi                 -- up in the east, over the south, down in the west
        local up = math.sin(way)
        sun.night = math.max(smooth((h - 18.8) / 1.8), 1.0 - smooth((h - 5.4) / 1.8))
        sun.warm = (1.0 - smooth(up / 0.45)) * (1.0 - sun.night)
        local x, y, z = math.cos(way) * 0.9, -0.35, 0.25 + 0.75 * up
        local l = math.sqrt(x * x + y * y + z * z)
        sun.x, sun.y, sun.z = x / l, y / l, z / l
        sun.lit = 1.0 - S.NIGHT * sun.night
    end

    -- ===== made =====
    local function puff(c)
        local p = table.remove(old) or {}
        p.flat = nil
        c.puffs[#c.puffs + 1] = p
        return p
    end
    -- the bomb: a hard burst out of one spot, rolls outward over the ground, slows, hangs there, rises a little and thins out in shreds.
    -- Three parts: a thick low body that he stands in, a softer one over it, and shreds that leave it at the top and at the rim
    local function bomb(c)
        local n = math.floor(clamp(S.PUFFS, 8, 60))
        local body, over = math.floor(n * 0.56), math.floor(n * 0.82)
        for i = 1, n do
            local p, k = puff(c), i <= body and 1 or i <= over and 2 or 3
            local a, u = i * 2.39996 + own(-0.35, 0.35), (i - 0.5) / body
            local far = c.size * (k == 1 and 0.86 * math.sqrt(u) or k == 2 and own(0.05, 0.55) or own(0.45, 1.0))
            p.gx, p.gy = math.cos(a) * far, math.sin(a) * far
            p.gz = k == 1 and own(0.45, 0.85) + 0.10 * c.size * (1.0 - u) or k == 2 and own(0.36, 0.50) * c.size or own(0.25, 0.55) * c.size
            p.late, p.fast = k == 1 and own(0.0, 0.05) or k == 2 and own(0.03, 0.14) or own(0.15, 0.5), k == 1 and own(4.6, 6.4) or k == 2 and own(3.0, 4.2) or own(1.6, 2.6)
            p.size = c.size * (k == 1 and own(0.58, 0.78) or k == 2 and own(0.62, 0.82) or own(0.42, 0.66))
            p.n, p.turn, p.first = k == 1 and i % 3 + 1 or i % 2 + 4, own(0.0, 6.28), 0.30
            p.up, p.thin = k == 1 and own(0.01, 0.05) or k == 2 and own(0.05, 0.10) or own(0.10, 0.20), k == 1 and own(0.84, 1.0) or k == 2 and own(0.66, 0.92) or own(0.55, 0.85)
            p.a, p.tone = k == 1 and own(0.66, 0.84) or k == 2 and own(0.50, 0.66) or own(0.26, 0.40), own(-0.07, 0.07)
        end
    end
    -- where it hits the ground: a short, low, thick puff, gone after 0.8 s. The rest is the game's own smoke
    local function kick(c)
        local n = 18
        for i = 1, n do
            local p, a, far = puff(c), i * 2.39996 + own(-0.2, 0.2), 1.5 * math.sqrt((i - 0.5) / n)
            p.gx, p.gy, p.gz = math.cos(a) * far, math.sin(a) * far, own(0.18, 0.55) * (1.25 - 0.4 * far)
            p.late, p.fast, p.size, p.first, p.n, p.turn = 0.0, own(8.0, 11.0), own(1.15, 1.55), 0.45, i % 3 + 1, own(0.0, 6.28)
            p.up, p.thin, p.a, p.tone = own(0.0, 0.10), own(0.60, 0.80) / c.life, own(0.40, 0.55), own(-0.05, 0.05)
        end
    end
    -- the landing: a flat haze right where he hits, gone in half a second so that he is seen. What runs outward is the ring, the rest is the game's own smoke
    local function burst(c)
        local n = 14
        for i = 1, n do
            local p, a, far = puff(c), i * 2.39996 + own(-0.1, 0.1), (0.35 + 0.13 * c.size) * math.sqrt((i - 0.3) / n) * 1.5
            p.gx, p.gy, p.gz = math.cos(a) * far, math.sin(a) * far, own(0.10, 0.22)
            p.late, p.fast, p.size, p.first = 0.0, own(9.0, 12.0), own(0.95, 1.20), 0.55
            p.n, p.turn, p.flat = i % 3 + 1, own(0.0, 6.28), 0.48
            p.up, p.thin, p.a, p.tone = 0.0, own(0.18, 0.26), own(0.20, 0.26) * (0.5 + 0.5 * c.power), own(0.16, 0.24)
        end
    end
    local function empty(c) while c.puffs[1] do old[#old + 1] = table.remove(c.puffs) end end
    function M.cloud(x, y, z, size, seconds, how)
        if S.ON == 0 or not (x and y and z) then return false end
        local c = { x = x, y = y, z = z, size = clamp(size or 4.0, 1.0, 9.0), life = clamp(seconds or 9.0, 0.5, 20.0), age = 0.0, burst = type(how) == "table" and how.burst == true, seeded = type(how) == "table" and how.seeded or 0, power = type(how) == "table" and how.power or nil, puffs = {}, fresh = true }
        if c.burst and S.LANDING <= 0.0 then return false end
        c.power = clamp(c.power or (c.size - 2.2) / 2.3, 0.0, 1.0)
        while #M.clouds >= 2 do                                                  -- two at most: a landing's goes first, then the older one
            local k = 1
            for i, o in ipairs(M.clouds) do if o.burst and not M.clouds[k].burst then k = i end end
            empty(table.remove(M.clouds, k))
        end
        M.clouds[#M.clouds + 1] = c
        return true
    end
    function M.ring(x, y, z, power, nx, ny, nz)
        if S.ON == 0 or S.RING <= 0.0 or not (x and y and z) then return false end
        if #M.rings >= 2 then table.remove(M.rings, 1) end
        power = clamp(power or 0.5, 0.0, 1.0)
        if not nz or nz < 0.4 then nx, ny, nz = 0.0, 0.0, 1.0 end
        M.rings[#M.rings + 1] = { x = x, y = y, z = z + 0.04, power = power, sx = -nx / nz, sy = -ny / nz, age = 0.0, life = 0.65 + 0.85 * power, from = 0.5, to = 0.8 + 4.2 * power, turn = own(0.0, 6.28) }
        return true
    end

    -- ===== is somebody in it =====
    local function left(c) return smooth(c.age / 0.35) * (1.0 - smooth((c.age - 0.62 * c.life) / (0.38 * c.life))) end
    local function reach(c) return c.size * (1.0 - math.exp(-4.0 * c.age)) end
    function M.hidden(x, y, z)
        local most = 0.0
        for _, c in ipairs(M.clouds) do
            if not c.burst then
                local r, up = reach(c), z - c.z
                if up > -1.5 and up < 0.95 * c.size and r > 0.3 then
                    local q = math.sqrt((x - c.x) ^ 2 + (y - c.y) ^ 2) / r
                    most = math.max(most, clamp((1.05 - q) / 0.35, 0.0, 1.0) * left(c))
                end
            end
        end
        return most
    end

    -- ===== every frame =====
    -- where the game's own come, all within a metre, and when, counted from the burst. What was put down before (seed) is left out here.
    -- Each stays for about 7 s, so there is none in the last 6.8 s of a bomb
    local WHEN = { { 0.0, 0.0, 0.0 }, { 0.0, 0.7, 0.2 }, { 0.0, -0.5, 0.6 }, { 0.0, 0.1, -0.8 }, { 0.0, -0.7, -0.3 }, { 1.0, 0.4, 0.4 }, { 2.6, -0.3, -0.3 }, { 4.2, 0.0, 0.4 }, { 5.8, 0.3, -0.4 }, { 7.2, -0.3, 0.2 } }
    local seeds = {}
    function M.seed(x, y, z, n, power)
        if S.ON == 0 or S.GAME == 0 or M.none then return 0 end
        if power ~= "bomb" and (S.LAND_GAME == 0 or S.LAND_THIN <= 0 or (power or 1.0) < S.LAND_FROM) then return 0 end
        n = clamp(math.min(n or 5, S.GRENADES), 0, 5)
        for i = 1, n do seeds[#seeds + 1] = { x + WHEN[i][2], y + WHEN[i][3], z + 0.15 } end
        return n
    end
    local function put(x, y, z)
        if not first("smoke_game") then M.none = true; return false end
        game("FIRE::ADD_EXPLOSION", "v3,i32,f32,b,b,f32->", x, y, z, 13, 0.0, false, false, 0.0)
        if not M.real and not M.look_at then M.look_at = { x, y, z, clock() + 0.35 } end
        return true
    end
    -- is it really there? Asked once, soon after the first one: later the game has it off its list, though the smoke still hangs there
    local function real_one()
        local q = M.look_at
        if not q or clock() < q[4] then return end
        M.look_at = nil
        M.real = not first("smoke_ask") or game("FIRE::IS_EXPLOSION_IN_SPHERE", "i32,v3,f32->b", 13, q[1], q[2], q[3], 4.0) == true
        d.log("smoke: the game's own is " .. (M.real and "there" or "not there, so it is drawn"))
        if M.real then return end
        M.none = true
        for _, c in ipairs(M.clouds) do
            if c.kicked then
                c.kicked = nil
                empty(c)
                bomb(c)
                for _, p in ipairs(c.puffs) do p.late = p.late + c.age end
            end
        end
    end
    -- behind him, as the camera sees it: even ground there, and nothing in between
    local function away(c)
        local x, y = game("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        local ped = game("PLAYER::PLAYER_PED_ID", "->h")
        if not x or not d.ray or not ped then return false end
        local dx, dy = c.x - x, c.y - y
        local l = math.sqrt(dx * dx + dy * dy)
        if l < 0.5 then return false end
        dx, dy = dx / l * S.LAND_AWAY, dy / l * S.LAND_AWAY
        if d.ray(ped, c.x, c.y, c.z + 1.2, c.x + dx, c.y + dy, c.z + 1.2, 19) then return false end
        local _, _, g = d.ray(ped, c.x + dx, c.y + dy, c.z + 1.2, c.x + dx, c.y + dy, c.z - 3.0, 17)
        if not g then return false end
        c.ox, c.oy, c.oz = c.x + dx, c.y + dy, g
        return true
    end
    local function start(c)
        c.fresh = false
        local real = S.GAME ~= 0 and not M.none
        if c.burst then
            burst(c)
            c.next, c.count, c.wait = c.seeded + 1, 0, 0.06                      -- not in the frame he comes down in
            if real and S.LAND_GAME ~= 0 then
                if S.LAND_THIN > 0 then
                    if c.power >= S.LAND_FROM then c.count, M.thin = 1, { c.x, c.y, c.z + 0.3, clock() + S.LAND_THIN } end
                elseif c.power >= S.LAND_ALONE and c.seeded == 0 and away(c) then c.count = 1 end
            end
        elseif real then
            kick(c); c.kicked = true
            c.next, c.count, c.wait = c.seeded + 1, S.GRENADES < 6 and S.GRENADES or #WHEN, 0.0
        else
            bomb(c)
            c.next, c.count, c.wait = 1, 0, 0.0
        end
    end
    local function own_smoke(c)                                                  -- one a frame at the most
        local w = WHEN[c.next]
        if c.next > c.count or not w or c.age < w[1] + c.wait or not c.burst and w[1] > math.max(1.0, c.life - 6.8) then return end
        c.next = c.next + 1
        if c.ox then put(c.ox, c.oy, c.oz + 0.15) else put(c.x + w[2], c.y + w[3], c.z + 0.15) end
    end
    function M.step(dt)
        real_one()
        if seeds[1] then local q = table.remove(seeds, 1); put(q[1], q[2], q[3]) end
        local t = M.thin
        if t and clock() > t[4] then
            M.thin = nil
            local bomb_ = false
            for _, c in ipairs(M.clouds) do bomb_ = bomb_ or not c.burst end     -- never the one he hides in
            if not bomb_ and first("smoke_thin") then game("GRAPHICS::REMOVE_PARTICLE_FX_IN_RANGE", "v3,f32->", t[1], t[2], t[3], 4.0) end
        end
        if not M.clouds[1] and not M.rings[1] then return end
        daylight()
        for i = #M.clouds, 1, -1 do
            local c = M.clouds[i]
            if c.fresh then start(c) else c.age = c.age + dt end
            own_smoke(c)
            if c.age >= c.life then empty(c); table.remove(M.clouds, i) end
        end
        for i = #M.rings, 1, -1 do
            local r = M.rings[i]
            if r.old then r.age = r.age + dt end
            r.old = true
            if r.age >= r.life then table.remove(M.rings, i) end
        end
    end
    local function add(n, u, v, w, h, r, g, b, a, far, thick)
        M.shown = M.shown + 1
        local e = list[M.shown]
        if not e then e = {}; list[M.shown] = e end
        e.n, e.u, e.v, e.w, e.h, e.r, e.g, e.b, e.a, e.far, e.thick = n, u, v, w, h, r, g, b, a, far, thick
    end
    -- the light on one puff: bright where the sun meets the cloud, darker inside, at the bottom and on the other side
    local function light(c, dx, dy, dz, tone)
        local r = math.max(0.5, c.size)
        local to = (dx * sun.x + dy * sun.y + (dz - 0.35 * r) * sun.z) / r
        local l = clamp((c.burst and 0.86 or 0.80) + 0.38 * to + tone, 0.42, 1.12) * sun.lit
        l = math.min(1.0, l)
        if c.burst then l = l * S.SHADE; return l, l * 0.96, l * 0.90 end
        l = l * math.min(1.0, S.SHADE * (c.kicked and 1.0 or 1.25))
        return l * (0.93 + 0.07 * sun.warm), l * (0.94 - 0.05 * sun.warm), l * (0.97 - 0.14 * sun.warm + 0.03 * sun.night)
    end
    -- What stands between the camera and the cloud: seven places in it are looked at, one each frame, and each puff goes by the place next to it
    local SPOTS = { { 0.0, 0.0, 0.25 } }
    for i = 1, 6 do local a = i * math.pi / 3.0; SPOTS[i + 1] = { math.cos(a) * 0.62, math.sin(a) * 0.62, 0.20 } end
    local function cover(c, look)
        if S.COVER == 0 or not d.ray or not M.ped or c.burst then return end
        local x, y, z = look.from()
        if not x then return end
        local v = c.seen
        if not v then v = { at = 0, now = {}, to = {} }; for i = 1, 7 do v.now[i], v.to[i] = 1.0, 1.0 end; c.seen = v end
        v.at = v.at % 7 + 1
        local s = SPOTS[v.at]
        local tx, ty, tz = c.x + s[1] * c.size, c.y + s[2] * c.size, c.z + s[3] * c.size
        local hx, hy, hz = d.ray(M.ped, x, y, z, tx, ty, tz, 19)                 -- world, cars, objects. People stand in it, they don't hide it
        local open_ = not hx or (hx - tx) ^ 2 + (hy - ty) ^ 2 + (hz - tz) ^ 2 < 0.36
        v.to[v.at] = open_ and 1.0 or 0.0
        v.n = (v.n or 0) + 1
        if v.n <= 7 then v.now[v.at] = v.to[v.at] end                            -- the first time at once
        for i = 1, 7 do v.now[i] = v.now[i] + (v.to[i] - v.now[i]) * 0.14 end
    end
    local function open(c, dx, dy)
        local v = c.seen
        if not v then return 1.0 end
        if dx * dx + dy * dy < (0.31 * c.size) ^ 2 then return v.now[1] end
        return v.now[math.floor(math.atan2(dy, dx) / (math.pi / 3.0) + 0.5) % 6 == 0 and 7 or math.floor(math.atan2(dy, dx) / (math.pi / 3.0) + 0.5) % 6 + 1]
    end
    -- the camera is in it: a soft veil out of a few very large pictures that drift past each other, so that no grain of a single one is seen
    local function veil(look)
        local x, y, z = look.from()
        if not x or S.INSIDE <= 0.0 then return end
        local much = M.none and M.hidden(x, y, z) or S.GAME == 0 and M.hidden(x, y, z) or 0.0      -- in the game's own fog there is no need for it
        if much < 0.02 then return end
        local l = 0.72 * sun.lit
        for i = 1, 5 do
            local t = clock() * (0.05 + 0.013 * i) + i * 1.9
            add(i % 2 + 4, 0.5 + 0.22 * math.sin(t), 0.5 + 0.26 * math.cos(1.3 * t), 3.6 + 0.35 * i, 2.7 + 0.25 * i, l, l, l * 1.02, 0.15 * much * S.INSIDE, 0.4 + 0.01 * i)
        end
    end
    local function draw_cloud(c, look)
        cover(c, look)
        for _, p in ipairs(c.puffs) do
            local s = c.age - p.late + 0.01
            if s > 0.0 then
                local out = 1.0 - math.exp(-p.fast * s)
                local q = clamp(s / (c.life * p.thin), 0.0, 1.0)
                local swirl = 0.10 * c.size * q
                local dx, dy = p.gx * out * (1.0 + 0.22 * q) + math.cos(p.turn + s * 0.5) * swirl, p.gy * out * (1.0 + 0.22 * q) + math.sin(p.turn + s * 0.5) * swirl
                local dz = p.gz * (1.0 - math.exp(-0.7 * p.fast * s)) + p.up * s
                local size = p.size * (p.first + (1.0 - p.first) * out) * (1.0 + 0.40 * q)
                local a = p.a * S.THICK * smooth(s / 0.06 + 0.2) * (1.0 - smooth((q - 0.45) / 0.55)) * (c.burst and S.LANDING or 1.0)
                local u, v, w, tx, ty = nil, nil, nil, nil, nil
                if a > 0.006 then u, v, w, tx, ty = look.see(c.x + dx, c.y + dy, c.z + dz) end
                if u then
                    local tall = w and look.k() / w * size or 0.25
                    if w then a = a * smooth((w - 0.35) / 1.1) * clamp(2.1 - 0.75 * tall, 0.0, 1.0) * look.past(w, tx, ty, 0.5 * size / w) * open(c, dx, dy) end      -- close to the camera it opens, it never pops
                    if a > 0.006 and u > -0.9 and u < 1.9 and v > -0.9 and v < 1.9 then
                        local r, g, b = light(c, dx, dy, dz, p.tone)
                        add(p.n, u, v, tall * (1.0 + 0.18 * math.sin(p.turn)), tall * (p.flat or 1.0), r, g, b, clamp(a, 0.0, 1.0), w or 0.0)
                    end
                end
            end
        end
    end
    -- the ring: a low band of dust that runs outward along the ground and thins out. It is closed: two rows of flat pictures, each far wider than the gap to
    -- the next one, so that no single one is seen. The front row is thick, the one behind it higher and thinner
    local function draw_ring(r, look)
        local q = r.age / r.life
        local far = r.from + (r.to - r.from) * (1.0 - (1.0 - q) ^ 2.8)
        local dim = sun.lit * math.min(1.0, S.SHADE * 1.15)
        local a = (1.0 - q) * smooth(q / 0.08 + 0.35) * S.RING * (0.45 + 0.55 * r.power)
        local n, k = 32, nil
        local gap = 2.0 * math.pi * far / n
        for row = 1, 2 do
            local at, high = row == 1 and 1.0 or 0.80, (row == 1 and 0.52 or 0.72) * (0.35 + 0.95 * r.power) * (0.55 + 0.75 * math.min(1.0, 2.0 * q))
            for i = 1, n do
                local w = r.turn + (i + 0.5 * row) * 2.0 * math.pi / n
                local x, y = math.cos(w), math.sin(w)
                local f = far * at * (1.0 + 0.030 * math.sin(3.0 * w + r.turn) + 0.022 * math.sin(7.0 * w - r.turn))
                local u, v, z, tx, ty = look.see(r.x + x * f, r.y + y * f, r.z + (x * r.sx + y * r.sy) * f + 0.30 * high)
                if u and z and u > -0.6 and u < 1.6 and v > -0.5 and v < 1.5 then
                    k = k or look.k()
                    local tall, wide = high * (0.9 + 0.2 * math.sin(5.0 * w + r.turn)), 1.1 * high + 2.6 * gap
                    local b = a * (row == 1 and 0.40 or 0.22) * (0.88 + 0.12 * math.sin(4.0 * w)) * smooth((z - 0.5) / 1.4) * look.past(z, tx, ty, 0.5 * wide / z)
                    if b > 0.006 then add(i % 3 + 1, u, v, k / z * wide, k / z * tall, dim, 0.95 * dim, 0.88 * dim, b, z) end
                end
            end
        end
    end
    local function farther(p, q) return p.far > q.far end
    -- look: how the fight's effects see the world: see(x, y, z), k() = the height of a metre that is a metre away, past(w, tx, ty, rad) = how much he lets through
    function M.show(look)
        M.shown = 0
        for _, r in ipairs(M.rings) do draw_ring(r, look) end
        for _, c in ipairs(M.clouds) do draw_cloud(c, look) end
        if M.clouds[1] then veil(look) end
        for i = M.shown + 1, #list do list[i].far = -1.0 end
        if M.shown > 1 then table.sort(list, farther) end                        -- the far ones first, so the near ones lie on them
    end
    function M.draw(w, h, picture)
        for i = 1, M.shown do
            local e = list[i]
            if e.n == 0 then vise.ui.draw_line(e.u * w, e.v * h, e.w * w, e.h * h, e.r, e.g, e.b, e.a, h / 900 * e.thick + 0.5)
            else picture(e.n, e.u * w - e.w * h * 0.5, e.v * h - e.h * h * 0.5, e.w * h, e.h * h, e.r, e.g, e.b, e.a) end
        end
    end
    function M.busy() return M.clouds[1] ~= nil or M.rings[1] ~= nil end
    function M.clear()
        for _, c in ipairs(M.clouds) do empty(c) end
        table.clear(seeds)
        M.clouds, M.rings, M.shown = {}, {}, 0
    end
    return M
end

return K
