-- Vice Knight 1.3.0 by Christfitness
-- What a hit looks, sounds and feels like: the burst where fist or foot meets them, sparks, a flash of real light, dust, the camera, the sounds.
-- batman_fight.luau says when and where, on the very frame it lands. The pictures are in scripts\batman_fight, the sounds in scripts\batman_sounds.

local I = {}

-- ===== change a number here, save, and it reloads while the game runs. 0 switches it off, 2 = twice as much =====
I.set = {
    BURST = 1.0,            -- the flash at the fist
    SPARKS = 1.0,           -- how many sparks fly
    LIGHT = 1.0,            -- the light it throws on both of them
    DUST = 1.0,             -- dust where he lands, where they slide, and where they fall
    VOLUME = 0.85,          -- all the sounds in here
    SWOOSH = 0.0,           -- the swoosh of his arm, his leg and his flight before a hit. 0 = none, 1 = normal
}
-- ===== the sounds =====
-- Each cue plays one of its files, never the same one twice in a row. To put in your own: drop .wav files (16 bit, mono or stereo) into
-- scripts\batman_sounds or a folder in there, and write their names here, without .wav. The folder knight isn't in the download: without it the
-- ones under "spare" are played. volume: 1.0 = as loud as the file, up to 4.
-- most: how many of its group may sound at once. The one before is faded out quickly then, so that nothing piles up and crackles
local function many(name, n) local t = {}; for i = 1, n do t[i] = "knight/" .. name .. "_" .. i end; return t end
I.sounds = {
    swing_punch = { volume = 0.50, swoosh = true, group = "swing", files = many("swing_punch", 5) },                -- the arm on its way
    swing_kick  = { volume = 0.55, swoosh = true, group = "swing", files = many("swing_kick", 5) },                 -- the leg
    leap        = { volume = 0.60, swoosh = true, group = "leap", files = many("leap", 5) },                        -- he flies over to somebody
    punch_face  = { volume = 0.95, group = "hit", files = many("punch_face", 6) },
    punch_body  = { volume = 0.95, group = "hit", files = many("punch_body", 5) },
    kick_face   = { volume = 1.00, group = "hit", files = many("kick_face", 5) },
    kick_body   = { volume = 1.00, group = "hit", files = many("kick_body", 6) },
    knockout    = { volume = 1.00, group = "out", files = many("knockout", 6) },                     -- the hit that knocks out, instead of the ones above
    finisher    = { volume = 1.00, group = "out", files = many("knockout", 6) },                     -- the last one still standing goes down: the same. many("finisher", 3) = with the long swoosh
    fall        = { volume = 0.70, group = "fall", files = many("fall", 6) },                        -- they hit the ground
    wall        = { volume = 0.80, group = "fall", files = many("wall", 4) },                        -- or a wall
}
-- when the files above aren't there
I.spare = {
    swing_punch = { "swing_1", "swing_2", "swing_3" }, swing_kick = { "swing_1", "swing_2", "swing_3" }, leap = { "swing_2" },
    punch_face = { "hit_punch_1", "hit_punch_2", "hit_punch_3" }, punch_body = { "hit_punch_1", "hit_punch_2", "hit_punch_3" },
    kick_face = { "hit_kick_1", "hit_kick_2" }, kick_body = { "hit_kick_1", "hit_kick_2" }, knockout = { "hit_knockout" }, finisher = { "hit_knockout" },
    fall = { "body_fall" }, wall = { "body_fall" },
}
I.most = { swing = 1, leap = 1, hit = 2, out = 2, fall = 2 }

function I.new(d, first)
    local S, game = I.set, d.game
    local fx = { list = {}, shown = 0, bursts = {}, dust = {}, bars = {}, light = nil, seen = 0.0 }
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function rnd(a, b) return a + (b - a) * math.random() end

    -- ===== sounds =====
    local todo, live, played, gone = {}, {}, {}, {}
    for name, cue in pairs(I.sounds) do for _, file in ipairs(cue.files) do table.insert(todo, { name, file }) end end
    local function start(file, volume, gain) return d.sound and d.sound("batman_sounds/" .. file .. ".wav", volume, gain) end
    -- quickly quieter, then off: cut off at once it would click
    local function out(v) if not v.fade then v.fade = 1.0 end end
    function fx.hush(group) for _, v in ipairs(live) do if v.group == group then out(v) end end end
    function fx.cue(name, gain)
        local cue = I.sounds[name]
        if not cue or S.VOLUME <= 0.0 or cue.volume <= 0.0 or cue.swoosh and S.SWOOSH <= 0.0 then return end
        local files = gone[name] and I.spare[name] or cue.files
        if #files == 0 then return end
        local i = math.random(1, #files)
        if #files > 1 and i == played[name] then i = i % #files + 1 end
        played[name] = i
        local n = 0
        for k = #live, 1, -1 do                                                  -- the newest first: what is too many fades
            local v = live[k]
            if v.group == cue.group and not v.fade then n = n + 1; if n >= (I.most[cue.group] or 2) then out(v) end end
        end
        if cue.group == "out" then fx.hush("hit") end
        local id = start(files[i], cue.volume * S.VOLUME * (cue.swoosh and S.SWOOSH or 1.0) * (gain or 1.0), 1.0)
        if id then table.insert(live, { id = id, group = cue.group, time = 0.0 })
        elseif not gone[name] and I.spare[name] then gone[name] = true; fx.cue(name, gain) end
    end
    local function voices(dt)
        for k = #live, 1, -1 do
            local v = live[k]
            v.time = v.time + dt
            if v.fade then
                v.fade = v.fade - dt / 0.07
                if v.fade > 0.0 then if d.gain(v.id, v.fade * v.fade) == false then table.remove(live, k) end
                else d.hush(v.id); table.remove(live, k) end
            elseif v.time > 6.0 then table.remove(live, k) end
        end
    end
    -- the files are read from the disk before the first fight, one each frame and silently, so the first hit doesn't wait for them
    local quiet = nil
    local function warm()
        if quiet then d.hush(quiet); quiet = nil end
        local t = table.remove(todo)
        if t and d.sound and not gone[t[1]] then
            quiet = start(t[2], 0.0001, 0.0)
            if not quiet then gone[t[1]] = true end                              -- not there: the spare ones for this cue
        end
    end

    -- ===== the camera =====
    function fx.jolt(much)
        if much > 0.0 and first("jolt") then game("CAMERA::SHAKE_GAMEPLAY_CAM", "u32,f32->", vise.joaat("JOLT_SHAKE"), much) end
    end

    -- ===== pictures =====
    local bx, by = buffer.create(16), buffer.create(16)
    local function see(x, y, z)                                                  -- where on the screen, 0 to 1
        if game("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, bx, by) ~= true then return nil end
        return buffer.readf32(bx, 0), buffer.readf32(by, 0)
    end
    -- x, y, z: where it lands. dx, dy: the way it goes. power: 1 = a full kick. final: the knock-out. seen: 1 = nothing in front of it
    function fx.hit(x, y, z, dx, dy, power, final, seen)
        local b = { x = x, y = y, z = z, age = 0.0, power = power, final = final, seen = seen or 1.0, pic = "batman_fight/burst_" .. math.random(1, 3) .. ".png", parts = {} }
        for i = 1, math.floor((5 + 7 * power + (final and 6 or 0)) * S.SPARKS + 0.5) do
            -- out to all sides from the spot, some back at him, some on past them
            local a, out, along = rnd(0.0, 2.0 * math.pi), rnd(1.6, 4.6) * (0.7 + 0.5 * power), rnd(-1.6, 2.6)
            local side, up = math.cos(a) * out, math.sin(a) * out
            b.parts[i] = { x = x, y = y, z = z, vx = -dy * side + dx * along, vy = dx * side + dy * along, vz = up * 0.8 + 0.8, age = -0.006 * i, life = rnd(0.13, 0.30) * (final and 1.4 or 1.0), hot = math.random() }
        end
        table.insert(fx.bursts, b)
        if #fx.bursts > 4 then table.remove(fx.bursts, 1) end
        if S.LIGHT > 0.0 then fx.light = { x = x - dx * 0.35, y = y - dy * 0.35, z = z + 0.15, age = 0.0, life = final and 0.16 or 0.10, much = (final and 520.0 or 160.0 + 200.0 * power) * S.LIGHT } end
    end
    -- on the ground: a few clouds that roll away from the spot
    function fx.puff(x, y, z, much, wide)
        for i = 1, math.floor(5 * much * S.DUST + 0.5) do
            local a, v = rnd(0.0, 2.0 * math.pi), rnd(0.35, 1.1) * wide
            table.insert(fx.dust, { x = x + math.cos(a) * 0.12, y = y + math.sin(a) * 0.12, z = z + rnd(0.02, 0.12), vx = math.cos(a) * v, vy = math.sin(a) * v, vz = rnd(0.10, 0.35),
                age = -rnd(0.0, 0.05), life = rnd(0.45, 0.85), size = rnd(0.16, 0.30) * (0.6 + 0.4 * wide), pic = "batman_fight/dust_" .. math.random(1, 3) .. ".png" })
        end
        while #fx.dust > 24 do table.remove(fx.dust, 1) end
    end

    local function add(kind) fx.shown = fx.shown + 1; local e = fx.list[fx.shown]; if not e then e = {}; fx.list[fx.shown] = e end; e.kind = kind; return e end
    local function picture(pic, x, y, z, size, r, g, b, a)
        local u, v = see(x, y, z)
        if not u or a < 0.004 then return end
        local _, top = see(x, y, z + 0.25)
        if not top then return end
        local e = add("picture")
        e.pic, e.u, e.v, e.s, e.r, e.g, e.b, e.a = pic, u, v, math.min(0.9, math.abs(top - v) * 4.0 * size), r, g, b, a
    end

    -- what somebody has left, 0 to 1: a short thin bar over him that falls in one quick move from was to now. high: how far over the middle of him.
    -- out: that was the last of it, and the bar goes with it
    function fx.bar(h, was, now, high, out)
        local b = fx.bars[h]
        if not b then b = { shown = was, high = high }; fx.bars[h] = b end
        b.was, b.now, b.out, b.age = b.shown, now, out, 0.0
    end
    local function bars(dt)
        for h, b in pairs(fx.bars) do
            local life, fade = b.out and 0.38 or 1.5, b.out and 0.16 or 0.35
            local x, y, z = nil, nil, nil
            if b.age < life then x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true) end
            if not x or x == 0.0 and y == 0.0 then fx.bars[h] = nil              -- over, or he is gone
            else
                b.shown = b.now + (b.was - b.now) * (1.0 - clamp((b.age - 0.03) / 0.13, 0.0, 1.0)) ^ 2
                local u, v = see(x, y, z + b.high)
                local _, top = nil, nil
                if u then _, top = see(x, y, z + b.high + 0.25) end
                if top then
                    local e = add("bar")
                    e.u, e.v, e.s, e.part, e.was = u, v, clamp(math.abs(top - v) * 4.0, 0.10, 0.34), clamp(b.shown, 0.0, 1.0), clamp(b.was, 0.0, 1.0)
                    e.a, e.b = clamp((life - b.age) / fade, 0.0, 1.0), 1.0 - clamp((b.age - 0.10) / 0.35, 0.0, 1.0)
                end
                b.age = b.age + dt
            end
        end
    end

    -- every frame. free of cost while nothing goes on
    function fx.step(dt, near)
        if quiet or near and todo[1] then warm() end
        voices(dt)
        fx.shown, fx.seen = 0, d.clock()
        if next(fx.bars) then bars(dt) end
        local l = fx.light
        if l then
            local k = 1.0 - l.age / l.life
            if k <= 0.0 then fx.light = nil
            elseif first("light") then game("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", l.x, l.y, l.z, 255, 214, 160, 4.5, l.much * k) end
            l.age = l.age + dt
        end
        for i = #fx.dust, 1, -1 do
            local p = fx.dust[i]
            p.age = p.age + dt
            if p.age >= p.life then table.remove(fx.dust, i)
            elseif p.age > 0.0 then
                local slow = math.exp(-3.2 * dt)
                p.vx, p.vy, p.vz = p.vx * slow, p.vy * slow, p.vz * slow
                p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
                local u = p.age / p.life
                picture(p.pic, p.x, p.y, p.z, p.size * (1.0 + 2.2 * math.sqrt(u)), 0.50, 0.47, 0.43, 0.26 * clamp(u / 0.10, 0.0, 1.0) * (1.0 - u) ^ 1.3)
            end
        end
        for i = #fx.bursts, 1, -1 do
            local b = fx.bursts[i]
            local t, big = b.age, 0.55 + 0.45 * b.power + (b.final and 0.35 or 0.0)
            b.age = t + dt
            if S.BURST > 0.0 then
                if t < 0.12 then
                    local u = t / 0.12
                    picture("batman_fight/glow.png", b.x, b.y, b.z, big * (0.9 + 0.5 * u), 1.0, 0.72, 0.38, 0.42 * (1.0 - u) * S.BURST * (0.4 + 0.6 * b.seen))
                    picture(b.pic, b.x, b.y, b.z, big * (0.62 + 0.55 * math.sqrt(u)), 1.0, 0.95, 0.82, math.min(1.0, 0.95 * (1.0 - u) ^ 0.8 * S.BURST * b.seen))
                end
                if (b.power >= 0.7 or b.final) and t < 0.20 then
                    local u = t / 0.20
                    picture("batman_fight/ring.png", b.x, b.y, b.z, big * (0.35 + 1.15 * (1.0 - (1.0 - u) ^ 2)), 1.0, 0.94, 0.84, 0.40 * (1.0 - u) ^ 1.4 * S.BURST)
                end
            end
            local live = t < 0.20
            for _, p in ipairs(b.parts) do
                p.age = p.age + dt
                if p.age < p.life then
                    live = true
                    if p.age > 0.0 then
                        local slow = math.exp(-3.0 * dt)
                        p.vx, p.vy, p.vz = p.vx * slow, p.vy * slow, (p.vz - 9.0 * dt) * slow
                        p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
                        local u, v = see(p.x, p.y, p.z)
                        local u2, v2 = see(p.x - p.vx * 0.036, p.y - p.vy * 0.036, p.z - p.vz * 0.036)
                        if u and u2 then
                            local k, e = 1.0 - p.age / p.life, add("spark")
                            e.u, e.v, e.u2, e.v2, e.r, e.g, e.b, e.a, e.s = u, v, u2, v2, 1.0, 0.55 + 0.40 * k * (0.6 + 0.4 * p.hot), 0.16 + 0.60 * k * k * p.hot, 0.35 + 0.65 * k, 0.6 + 0.8 * k
                        end
                    end
                end
            end
            if not live then table.remove(fx.bursts, i) end
        end
    end
    -- called while the screen is drawn
    function fx.draw(w, h)
        if fx.shown == 0 or d.clock() - fx.seen > 0.35 then return end
        for i = 1, fx.shown do
            local e = fx.list[i]
            if e.kind == "spark" then
                vise.ui.draw_line(e.u * w, e.v * h, e.u2 * w, e.v2 * h, e.r, e.g, e.b, e.a, math.max(1.2, h / 620 * e.s))
            elseif e.kind == "bar" then                                          -- dark behind it, what he just lost, what he has
                local x, y, wide, thick = e.u * w, e.v * h, e.s * h * 0.34, math.max(3.0, e.s * h * 0.018)
                x = x - wide * 0.5
                vise.ui.draw_line(x - 1.5, y, x + wide + 1.5, y, 0.04, 0.05, 0.07, 0.60 * e.a, thick + 3.0)
                if e.b > 0.0 and e.was > e.part then vise.ui.draw_line(x + wide * e.part, y, x + wide * e.was, y, 0.80, 0.24, 0.16, 0.85 * e.a * e.b, thick) end
                if e.part > 0.004 then vise.ui.draw_line(x, y, x + wide * e.part, y, 0.93, e.part > 0.30 and 0.94 or 0.56, e.part > 0.30 and 0.96 or 0.36, 0.92 * e.a, thick) end
            else
                local s = e.s * h
                vise.ui.draw_image(e.pic, e.u * w - s * 0.5, e.v * h - s * 0.5, s, s, e.r, e.g, e.b, e.a)
            end
        end
    end
    function fx.clear() for _, v in ipairs(live) do out(v) end; fx.bursts, fx.dust, fx.bars, fx.light, fx.shown = {}, {}, {}, nil, 0 end
    return fx
end

return I
