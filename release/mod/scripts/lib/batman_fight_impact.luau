-- What a hit looks, sounds and feels like: the burst where fist or foot meets them, sparks, a flash of real light, dust, the camera, the sounds.
-- batman_fight.luau says when and where, on the very frame it lands. The pictures are in scripts\batman_fight, the sounds in scripts\batman_sounds.
-- The same for a batarang that hits something, and dust and smoke where he comes down: batman_grapple_glide.luau switches that on (fx.more).

local I = {}

-- ===== change a number here, save, and it reloads while the game runs. 0 switches it off, 2 = twice as much =====
I.set = {
    BURST = 1.0,            -- the flash at the fist
    SPARKS = 1.0,           -- how many sparks fly
    LIGHT = 1.0,            -- the light it throws on both of them
    DUST = 1.0,             -- dust where he lands, where they slide, and where they fall
    VOLUME = 0.85,          -- all the sounds in here
    SWOOSH = 0.0,           -- the swoosh of his arm, his leg and his flight before a hit. 0 = none, 1 = as in test 18
    -- ----- new in test 21. The first four at 0: everything as in test 20 -----
    BLADE = 1.0,            -- sparks, flash and dust where a batarang hits something
    LANDING = 1.0,          -- the dust that rolls away under him when he comes down: the faster he was, the more
    ROW = 1.0,              -- flash, sparks and light grow with the hits in a row: 1 = half as much again at ten of them
    CLOTHES = 1.0,          -- a breath of dust out of their clothes where a hit lands
    SMOKE = 1.0,            -- the slower smoke that hangs there after a long fall
    NIGHT = 0.50,           -- so much darker dust and smoke are at night, or they would shine
}
-- ===== the sounds =====
-- Each cue plays one of its files, never the same one twice in a row. To put in your own: drop .wav files (16 bit, mono or stereo) into
-- scripts\batman_sounds or a folder in there, and write their names here, without .wav. volume: 1.0 = as loud as the file, up to 4.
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

    -- ===== where it is on the screen =====
    -- wide: batarangs, landings and the growing hits are in as well (fx.more). Without it everything is as it was in test 20
    local wide, row, bright, asked = false, nil, 1.0, -99.0
    local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
    local bx, by = buffer.create(16), buffer.create(16)
    local function ask(x, y, z)                                                  -- where on the screen, 0 to 1. The game says
        if game("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, bx, by) ~= true then return nil end
        return buffer.readf32(bx, 0), buffer.readf32(by, 0)
    end
    -- With dust and sparks by the dozen a question for each of them would be a lot of calls. So the game is asked where the camera is and where four
    -- spots ahead of it are in the picture, and where everything else is follows from that. One of the things themselves is asked for as well: if that
    -- one is off, the camera isn't where the game says, and for two seconds the game is asked for each thing, 40 times a frame at most
    local eye = { on = false, rest = 0.0, bad = 0, off = 0.0, left = 0, k = 1.0, other = 0.0 }
    local ex, ey, ez, e_right, e_ahead, fwx, fwy, fwz, upx, upy, upz = 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
    local a1, a2, a3, a4, b1, b2, b3, b4 = 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
    local him = { x = nil, y = 0.0, z = 0.0, w = nil, x1 = 0.0, y1 = 0.0, x2 = 0.0, y2 = 0.0 }
    local function look_from()
        eye.on, eye.left, him.w = false, 40, nil
        if eye.rest > 0.0 then return end
        local rx, _, rz = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        local cx, cy, cz = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        if fx.lens then rx, rz, cx, cy, cz = fx.lens.pitch, fx.lens.heading, fx.lens.x, fx.lens.y, fx.lens.z end      -- the picture comes from the takedown's camera
        if not rx or not cx then return end
        -- a camera of our own shows the picture (the landing, the takedown): then its place and direction count, and still for a while after it
        local qx, qy, qz = game("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        if qx and (qx - cx) ^ 2 + (qy - cy) ^ 2 + (qz - cz) ^ 2 > 0.25 then eye.other = 2.5 end
        if qx and eye.other > 0.0 and first("eye_rot") then
            local tilt, _, turn = game("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2)
            if tilt and turn then rx, rz, cx, cy, cz = tilt, turn, qx, qy, qz end
        end
        local c, s, ch, sh = math.cos(rx), math.sin(rx), math.cos(rz), math.sin(rz)
        local fx_, fy, fz, ux, uy = -sh * c, ch * c, s, sh * s, -ch * s          -- ahead, and up in the picture. To the right is ch, sh, 0
        local u1, v1 = ask(cx + fx_ * 4.0, cy + fy * 4.0, cz + fz * 4.0)
        local u2, v2 = ask(cx + fx_ * 16.0, cy + fy * 16.0, cz + fz * 16.0)
        local u3, v3 = ask(cx + fx_ * 4.0 + ch * 0.8, cy + fy * 4.0 + sh * 0.8, cz + fz * 4.0)
        local u4, v4 = ask(cx + fx_ * 4.0 + ux * 0.8, cy + fy * 4.0 + uy * 0.8, cz + fz * 4.0 + c * 0.8)
        if not u1 or not u2 or not u3 or not u4 then return end
        ex, ey, ez, e_right, e_ahead, fwx, fwy, fwz, upx, upy, upz = cx, cy, cz, ch, sh, fx_, fy, fz, ux, uy, c
        a1, a2, a3 = (u3 - u1) * 5.0, (u4 - u1) * 5.0, (u2 * 16.0 - u1 * 4.0) / 12.0
        b1, b2, b3 = (v3 - v1) * 5.0, (v4 - v1) * 5.0, (v2 * 16.0 - v1 * 4.0) / 12.0
        a4, b4 = (u1 - a3) * 4.0, (v1 - b3) * 4.0
        eye.k = math.abs(b2)                                                     -- so much of the picture's height is a metre that is a metre away
        eye.on = eye.k > 0.2 and eye.k < 20.0
    end
    -- also how far away, and where it is seen from the camera
    local function see(x, y, z)
        if eye.on then
            local dx, dy, dz = x - ex, y - ey, z - ez
            local w = dx * fwx + dy * fwy + dz * fwz
            if w < 0.15 then return nil end
            local tx, ty = (dx * e_right + dy * e_ahead) / w, (dx * upx + dy * upy + dz * upz) / w
            return a1 * tx + a2 * ty + a3 + a4 / w, b1 * tx + b2 * ty + b3 + b4 / w, w, tx, ty
        end
        if wide then
            if eye.left <= 0 then return nil end
            eye.left = eye.left - 1
        end
        return ask(x, y, z)
    end

    -- ===== pictures =====
    -- What is over is used again for what comes next, so nothing is made anew in the middle of a fight. How much there can be at once: MOST
    local MOST = { bursts = 4, dust = 24, sparks = 999 }
    local PICS = { "burst_1", "burst_2", "burst_3", "dust_1", "dust_2", "dust_3", "glow", "ring" }
    for i, name in ipairs(PICS) do PICS[i] = "batman_fight/" .. name .. ".png" end
    local GLOW, RING = PICS[7], PICS[8]
    local old_bursts, old_dust, old_bars, sheets, flash = {}, {}, {}, {}, { age = 9.0, life = 1.0 }
    for i = 1, 3 do sheets[i] = { age = 9.0, life = 1.0 } end
    -- a dice of its own for all that is new: the other one also decides which strike comes next
    local dice = 4711
    local function own(a, b) dice = dice * 48271 % 2147483647; return a + (b - a) * (dice / 2147483647) end
    local function burst()
        local b = table.remove(old_bursts) or { parts = {} }
        b.age, b.t, b.n, b.grow, b.glow, b.blade = 0.0, 0.0, 0, 1.0, 0.42, nil
        table.insert(fx.bursts, b)
        if #fx.bursts > MOST.bursts then table.insert(old_bursts, table.remove(fx.bursts, 1)) end
        return b
    end
    local function spark(b)
        b.n = b.n + 1
        local p = b.parts[b.n]
        if not p then p = {}; b.parts[b.n] = p end
        p.tail, p.drag, p.low, p.grit, p.short = 0.036, 3.0, nil, false, false
        return p
    end
    local function dust()
        local p = table.remove(old_dust) or {}
        p.pic, p.n, p.grow, p.a, p.inn, p.out, p.drag, p.lift, p.sit, p.r, p.g, p.b = nil, nil, 2.2, 0.26, 0.10, 1.3, 3.2, 0.0, 0.0, 0.50, 0.47, 0.43
        table.insert(fx.dust, p)
        if #fx.dust > MOST.dust then table.insert(old_dust, table.remove(fx.dust, 1)) end
        return p
    end
    local function sparks_now() local n = 0; for _, b in ipairs(fx.bursts) do n = n + b.n end; return n end
    -- hits in a row: 1 at the first, half as much again at the tenth
    local function grown() return 1.0 + 0.5 * S.ROW * clamp(((row and row() or 1) - 1) / 9.0, 0.0, 1.0) end
    -- dust isn't lit by the game: at night it has to be darker by itself
    local function daylight()
        if S.NIGHT <= 0.0 or d.clock() - asked < 10.0 then return end
        asked = d.clock()
        local h = first("clock") and game("CLOCK::GET_CLOCK_HOURS", "->i32")
        if not h then return end
        h = h + (game("CLOCK::GET_CLOCK_MINUTES", "->i32") or 0) / 60.0
        bright = 1.0 - clamp(S.NIGHT, 0.0, 0.9) * math.max(smooth((h - 18.5) / 2.0), 1.0 - smooth((h - 5.0) / 2.0))
    end
    local function plain(why)                                                    -- a mistake in the new things: back to how it was, the fight goes on
        wide = false
        fx.clear()
        MOST.bursts, MOST.dust, MOST.sparks = 4, 24, 999
        fx.land, fx.blade = nil, nil
        d.log("effects: back to the ones of test 20, " .. string.sub(tostring(why), 1, 160))
    end
    local function safe(f, ...)
        local fine, why = pcall(f, ...)
        if not fine then plain(why) end
    end

    -- the tenth hit in a row looks heavier than the first. And a breath of dust out of what they wear
    local function heavier(b, x, y, z, dx, dy, power, final)
        local g = grown()
        b.grow = g
        for i = 1, b.n do local p = b.parts[i]; local k = math.sqrt(g); p.vx, p.vy, p.vz, p.life = p.vx * k, p.vy * k, p.vz * k, p.life * k end
        for _ = 1, math.min(math.floor(b.n * (g - 1.0) * 1.2 + 0.5), MOST.sparks - sparks_now()) do
            local a, out, along = own(0.0, 2.0 * math.pi), own(2.2, 5.4) * (0.7 + 0.5 * power), own(-1.6, 3.2)
            local side, up, p = math.cos(a) * out, math.sin(a) * out, spark(b)
            p.x, p.y, p.z, p.vx, p.vy, p.vz = x, y, z, -dy * side + dx * along, dx * side + dy * along, up * 0.8 + 0.8
            p.age, p.life, p.hot, p.tail = -own(0.0, 0.03), own(0.16, 0.36) * g, own(0.4, 1.0), 0.036 * g
        end
        if fx.light then fx.light.much = fx.light.much * g end
        daylight()
        for _ = 1, math.min(12, math.floor((1.4 + 1.8 * power + (final and 1 or 0)) * S.CLOTHES * g + 0.5)) do
            local side, p = own(-0.8, 0.8), dust()
            p.n, p.x, p.y, p.z = math.floor(own(1.0, 3.999)), x + dx * 0.10, y + dy * 0.10, z + own(-0.10, 0.10)
            p.vx, p.vy, p.vz = dx * own(0.5, 2.4) - dy * side, dy * own(0.5, 2.4) + dx * side, own(-0.1, 0.9)
            p.age, p.life, p.size, p.grow, p.a, p.inn, p.lift = 0.0, own(0.35, 0.65) * g, own(0.20, 0.32) * (0.7 + 0.4 * power) * g, 2.2, 0.46, 0.05, -0.3
            p.r, p.g, p.b = 0.80, 0.79, 0.77
        end
    end
    -- x, y, z: where it lands. dx, dy: the way it goes. power: 1 = a full kick. final: the knock-out. seen: 1 = nothing in front of it
    function fx.hit(x, y, z, dx, dy, power, final, seen)
        local b = burst()
        b.x, b.y, b.z, b.seen, b.pic = x, y, z, seen or 1.0, PICS[math.random(1, 3)]
        b.big, b.ring = 0.55 + 0.45 * power + (final and 0.35 or 0.0), power >= 0.7 or final
        for i = 1, math.floor((5 + 7 * power + (final and 6 or 0)) * S.SPARKS + 0.5) do
            -- out to all sides from the spot, some back at him, some on past them
            local a, out, along = rnd(0.0, 2.0 * math.pi), rnd(1.6, 4.6) * (0.7 + 0.5 * power), rnd(-1.6, 2.6)
            local side, up = math.cos(a) * out, math.sin(a) * out
            local p = spark(b)
            p.x, p.y, p.z, p.vx, p.vy, p.vz, p.age, p.life, p.hot = x, y, z, -dy * side + dx * along, dx * side + dy * along, up * 0.8 + 0.8, -0.006 * i, rnd(0.13, 0.30) * (final and 1.4 or 1.0), math.random()
        end
        if S.LIGHT > 0.0 then
            local l = fx.lamp or {}
            fx.lamp, fx.light = l, l
            l.x, l.y, l.z, l.age, l.life, l.much = x - dx * 0.35, y - dy * 0.35, z + 0.15, 0.0, final and 0.16 or 0.10, (final and 520.0 or 160.0 + 200.0 * power) * S.LIGHT
        end
        if wide then safe(heavier, b, x, y, z, dx, dy, power, final) end
    end
    -- on the ground: a few clouds that roll away from the spot
    function fx.puff(x, y, z, much, wide_)
        if wide then safe(daylight) end
        for i = 1, math.floor(5 * much * S.DUST + 0.5) do
            local a, v = rnd(0.0, 2.0 * math.pi), rnd(0.35, 1.1) * wide_
            local p = dust()
            p.x, p.y, p.z, p.vx, p.vy, p.vz = x + math.cos(a) * 0.12, y + math.sin(a) * 0.12, z + rnd(0.02, 0.12), math.cos(a) * v, math.sin(a) * v, rnd(0.10, 0.35)
            p.age, p.life, p.size = -rnd(0.0, 0.05), rnd(0.45, 0.85), rnd(0.16, 0.30) * (0.6 + 0.4 * wide_)
            local n = math.random(1, 3)
            p.pic = PICS[n + 3]
            if wide then p.n, p.r, p.g, p.b, p.a = n, 0.66, 0.62, 0.56, 0.30 end
        end
    end

    -- ===== a batarang hits something =====
    -- what: "wall", "car", "person" or "ground". n: which way that side of it faces, if the game said so. d: the way it flew
    local BLADE = { wall = { 1.40, 16, 260.0, 5 }, car = { 1.70, 28, 340.0, 0 }, person = { 0.80, 8, 130.0, 2 }, ground = { 0.0, 0, 0.0, 8 } }     -- flash, sparks, light, dust
    local function blade(what, x, y, z, nx, ny, nz, dx, dy, dz)
        local how = BLADE[what]
        if S.BLADE <= 0.0 or not how then return end
        if not nx then nx, ny, nz = -dx, -dy, -dz end
        if what == "ground" and z < -0.5 then return end                         -- on the bottom of the sea
        local far = him.x and math.sqrt((x - him.x) ^ 2 + (y - him.y) ^ 2 + (z - him.z) ^ 2) or 0.0
        local k = 1.0 + clamp((far - 9.0) / 30.0, 0.0, 1.3)                      -- a long way off it would be a dot: bigger there
        -- across the surface: the one level, the other up along it, and the way it slid on
        local l = math.sqrt(nx * nx + ny * ny)
        local ax, ay = 1.0, 0.0
        if l > 0.1 then ax, ay = -ny / l, nx / l end
        local cx, cy, cz = -nz * ay, nz * ax, nx * ay - ny * ax
        local into = dx * nx + dy * ny + dz * nz
        local sx, sy, sz = dx - nx * into, dy - ny * into, dz - nz * into
        if how[1] > 0.0 then
            local b = burst()
            b.x, b.y, b.z, b.seen, b.pic, b.big, b.ring, b.glow, b.blade = x + nx * 0.05, y + ny * 0.05, z + nz * 0.05, math.min(1.0, S.BLADE), PICS[math.floor(own(1.0, 3.999))], how[1] * k, false, 0.55, math.min(1.0, S.BLADE)
            for _ = 1, math.min(math.floor(how[2] * math.min(S.BLADE, 2.0) + 0.5), MOST.sparks - sparks_now()) do
                local a, out, off, on = own(0.0, 2.0 * math.pi), own(0.8, 5.0) * k, own(1.5, 6.5) * k, own(0.3, 4.0) * k
                local c, s, p = math.cos(a) * out, math.sin(a) * out, spark(b)
                p.vx, p.vy, p.vz = nx * off + ax * c + cx * s + sx * on, ny * off + ay * c + cy * s + sy * on, nz * off + cz * s + sz * on + 0.9
                p.age, p.life, p.hot, p.tail, p.drag, p.short = own(0.014, 0.030), own(0.18, 0.55), own(0.3, 1.0), 0.045, 2.6, true
                p.x, p.y, p.z = x + nx * 0.03 + p.vx * p.age, y + ny * 0.03 + p.vy * p.age, z + nz * 0.03 + p.vz * p.age
            end
        end
        if how[3] > 0.0 and S.LIGHT > 0.0 then
            flash.x, flash.y, flash.z, flash.age, flash.life, flash.much = x + nx * 0.30, y + ny * 0.30, z + nz * 0.30, 0.0, 0.10, how[3] * S.BLADE * S.LIGHT
        end
        daylight()
        for i = 1, math.min(12, math.floor(how[4] * S.BLADE + 0.5)) do
            local p = dust()
            p.n, p.age, p.life, p.size, p.grow, p.a, p.inn = i % 3 + 1, -own(0.0, 0.03), own(0.55, 1.10), own(0.26, 0.42) * k, 2.2, 0.62, 0.05
            if what == "ground" then
                local a, v = own(0.0, 2.0 * math.pi), own(0.7, 2.1) * k
                p.x, p.y, p.z, p.vx, p.vy, p.vz, p.sit = x, y, z, math.cos(a) * v + dx * 0.6, math.sin(a) * v + dy * 0.6, own(0.05, 0.25), 0.30
            else
                local v, c, s = own(0.5, 2.2) * k, own(-1.3, 1.3) * k, own(-1.0, 1.0) * k
                p.x, p.y, p.z, p.vx, p.vy, p.vz, p.lift = x + nx * 0.05, y + ny * 0.05, z + nz * 0.05, nx * v + ax * c + cx * s, ny * v + ay * c + cy * s, nz * v + cz * s, -0.25
            end
            p.r, p.g, p.b = 0.80, 0.79, 0.775
        end
    end

    -- ===== he comes down =====
    -- how: "glide", "line" (off the grapple), "dive" or "fall" (the game's own). x, y, z: his feet, on the ground. v: the fastest he came down on the last
    -- of the way, in metres per second, before the cape caught him. vx, vy: how he goes on. Gives back how much of it there is, 0 to 1
    local LAND = { glide = { 0.14, 0.45 }, line = { 0.10, 0.22 }, dive = { 0.12, 1.0 }, fall = { 0.03, 1.0 } }      -- never less, never more
    local function land(how, x, y, z, v, vx, vy)
        local k = LAND[how] or LAND.fall
        if S.LANDING <= 0.0 then return end
        local much = clamp((v - 5.5) / 30.0, k[1], k[2])
        fx.landed = much
        daylight()
        local more, shine = math.min(S.LANDING, 1.6), math.min(S.LANDING, 1.4)
        -- flat on the ground, seen in one with it
        local s = sheets[1]
        for _, o in ipairs(sheets) do if o.age / o.life > s.age / s.life then s = o end end
        s.x, s.y, s.z, s.age, s.life, s.from, s.to, s.a = x, y, z + 0.03, 0.0, 0.40 + 0.35 * much, 0.45 + 0.35 * much, 1.0 + 1.9 * much, (0.28 + 0.18 * much) * shine
        -- the ring that rolls outwards
        local n = math.floor((6.0 + 11.0 * much) * more + 0.5)
        local turn = own(0.0, 6.28)
        for i = 1, n do
            local a, go, p = turn + i * 2.0 * math.pi / n + own(-0.20, 0.20), (1.8 + 5.0 * much) * own(0.78, 1.15), dust()
            local c, w = math.cos(a), math.sin(a)
            local from = 0.20 + 0.30 * much
            p.n, p.x, p.y, p.z, p.vx, p.vy, p.vz = i % 3 + 1, x + c * from, y + w * from, z, c * go + vx * 0.30, w * go + vy * 0.30, own(0.02, 0.16)
            p.age, p.life, p.size, p.grow, p.a, p.inn, p.out = -own(0.0, 0.02), own(0.70, 1.05) * (0.8 + 0.8 * much), own(0.42, 0.60) * (0.72 + 0.68 * much), 2.0, (0.60 + 0.18 * much) * shine, 0.06, 1.5
            p.drag, p.sit, p.r, p.g, p.b = 2.7, 0.30, 0.80, 0.79, 0.775
        end
        -- slower and higher, and it stays longer
        for i = 1, math.floor(10.0 * clamp((much - 0.20) / 0.80, 0.0, 1.0) * math.min(S.SMOKE, 1.6) + 0.5) do
            local a, go, p = turn + i * 2.4 + own(-0.4, 0.4), own(0.35, 1.25) * (0.5 + 0.7 * much), dust()
            local c, w, from = math.cos(a), math.sin(a), own(0.2, 1.0) * (0.5 + 0.7 * much)
            p.n, p.x, p.y, p.z, p.vx, p.vy, p.vz = i % 2 + 4, x + c * from, y + w * from, z + 0.05, c * go + vx * 0.12, w * go + vy * 0.12, own(0.20, 0.55) * (0.6 + 0.6 * much)
            p.age, p.life, p.size, p.grow, p.a, p.inn, p.out = -own(0.02, 0.18), own(1.8, 3.0) * (0.6 + 0.6 * much), own(0.70, 1.05) * (0.6 + 0.6 * much), 1.5, 0.62 * shine, 0.12, 1.25
            p.drag, p.lift, p.sit, p.r, p.g, p.b = 1.2, 0.10, 0.32, 0.78, 0.78, 0.775
        end
        -- small stones, only when it is hard
        if much > 0.35 then
            local b = burst()
            b.big, b.ring, b.seen, b.x, b.y, b.z = 0.0, false, 1.0, x, y, z
            for _ = 1, math.min(math.floor(12.0 * much), MOST.sparks - sparks_now()) do
                local a, go, p = own(0.0, 2.0 * math.pi), own(1.4, 4.2) * (0.5 + 0.6 * much), spark(b)
                p.x, p.y, p.z, p.vx, p.vy, p.vz = x + math.cos(a) * 0.3, y + math.sin(a) * 0.3, z + 0.05, math.cos(a) * go, math.sin(a) * go, own(1.4, 3.8) * (0.5 + 0.6 * much)
                p.age, p.life, p.hot, p.tail, p.drag, p.low, p.grit = own(0.0, 0.02), own(0.5, 0.9), own(0.5, 1.0), 0.012, 0.6, z, true
            end
        end
    end
    function fx.wet(ped) return first("water") and game("ENTITY::IS_ENTITY_IN_WATER", "h->b", ped) == true end

    -- ===== every frame =====
    local function add(kind) fx.shown = fx.shown + 1; local e = fx.list[fx.shown]; if not e then e = {}; fx.list[fx.shown] = e end; e.kind = kind; return e end
    local function picture(pic, x, y, z, size, r, g, b, a)
        local u, v, w = see(x, y, z)
        if not u or a < 0.004 then return end
        local s = 0.0
        if w then s = eye.k / w * size
        else
            local _, top = see(x, y, z + 0.25)
            if not top then return end
            s = math.abs(top - v) * 4.0 * size
        end
        local e = add("picture")
        e.pic, e.u, e.v, e.s, e.r, e.g, e.b, e.a = pic, u, v, math.min(0.9, s), r, g, b, a
    end
    -- All of this lies on top of the whole game. So for what is behind him: how much of it he lets through, 1 = he isn't in the way. rad: how big it is
    local function past_him(w, tx, ty, rad)
        if not him.w or w < him.w - 0.1 then return 1.0 end
        local y, half = clamp(ty, him.y1, him.y2), 0.30 / him.w
        local far = math.sqrt((tx - him.x1 - (him.x2 - him.x1) * (y - him.y1) / math.max(0.01, him.y2 - him.y1)) ^ 2 + (ty - y) ^ 2)
        return 1.0 - 0.85 * (1.0 - smooth((far - 0.35 * rad) / (half + 0.65 * rad))) * clamp(1.6 * half / rad, 0.5, 1.0) * smooth((w - him.w + 0.1) / 0.5)
    end
    -- dust and smoke. What comes close to the camera gets thin
    local function cloud(n, x, y, z, size, r, g, b, a)
        if a < 0.006 then return end
        local u, v, w, tx, ty = see(x, y, z)
        if not u then return end
        local s = 0.0
        if w then
            s = eye.k / w * size
            a = a * smooth((w - 0.30 * size - 0.4) / 1.5) * clamp(1.35 - 1.1 * s, 0.0, 1.0) * past_him(w, tx, ty, 0.5 * size / w)
            if a < 0.006 or u < -0.6 or u > 1.6 or v < -0.6 or v > 1.6 then return end
        else
            local _, top = see(x, y, z + 0.25)
            if not top then return end
            s = math.min(0.6, math.abs(top - v) * 4.0 * size)
        end
        local e = add("cloud")
        e.n, e.u, e.v, e.s, e.t, e.r, e.g, e.b, e.a = n, u, v, s, s, r * bright, g * bright, b * bright, a
    end
    -- the flat ring under him: as wide as it is, as high as the ground is seen from here
    local function flat_ring(s)
        if not eye.on then return end
        local q = s.age / s.life
        local far = s.from + (s.to - s.from) * (1.0 - (1.0 - q) ^ 2.4)
        local l = math.max(0.05, math.sqrt(fwx * fwx + fwy * fwy))
        local u, v, w = see(s.x, s.y, s.z)
        local _, back = see(s.x + fwx / l * far, s.y + fwy / l * far, s.z)       -- its far edge. The near one can be behind the camera
        if not u or not back then return end
        local wide_, high = 2.0 * far * eye.k / w, 2.3 * math.abs(back - v)
        local a = s.a * clamp(q / 0.08, 0.0, 1.0) * (1.0 - q) ^ 1.3 * smooth((w - 0.8) / 1.5) * clamp(1.7 - 0.6 * wide_, 0.0, 1.0)
        if a < 0.006 or high < 0.004 then return end
        local e = add("cloud")
        e.n, e.u, e.v, e.s, e.t, e.r, e.g, e.b, e.a = 6, u, v + 0.08 * high, wide_, high, 0.80 * bright, 0.79 * bright, 0.775 * bright, a
    end

    -- what somebody has left, 0 to 1: a short thin bar over him that falls in one quick move from was to now. high: how far over the middle of him.
    -- out: that was the last of it, and the bar goes with it
    function fx.bar(h, was, now, high, out)
        local b = fx.bars[h]
        if not b then b = table.remove(old_bars) or {}; b.shown, b.high = was, high; fx.bars[h] = b end
        b.was, b.now, b.out, b.age, b.t = b.shown, now, out, 0.0, 0.0
    end
    local function bars(dt)
        for h, b in pairs(fx.bars) do
            local life, fade, age = b.out and 0.38 or 1.5, b.out and 0.16 or 0.35, wide and b.t or b.age
            local x, y, z = nil, nil, nil
            if age < life then x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true) end
            if not x or x == 0.0 and y == 0.0 then fx.bars[h] = nil; table.insert(old_bars, b)      -- over, or he is gone
            else
                b.shown = b.now + (b.was - b.now) * (1.0 - clamp((age - 0.03) / 0.13, 0.0, 1.0)) ^ 2
                local u, v = ask(x, y, z + b.high)
                local _, top = nil, nil
                if u then _, top = ask(x, y, z + b.high + 0.25) end
                if top then
                    local e = add("bar")
                    e.u, e.v, e.s, e.part, e.was = u, v, clamp(math.abs(top - v) * 4.0, 0.10, 0.34), clamp(b.shown, 0.0, 1.0), clamp(b.was, 0.0, 1.0)
                    e.a, e.b = clamp((life - age) / fade, 0.0, 1.0), 1.0 - clamp((age - 0.10) / 0.35, 0.0, 1.0)
                end
                if not wide then b.age = b.age + dt end
            end
        end
    end

    local function shine(l, dt)
        local k = 1.0 - l.age / l.life
        if k > 0.0 and first("light") then game("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", l.x, l.y, l.z, 255, 214, 160, 4.5, l.much * k) end
        l.age = l.age + dt
        return k > 0.0
    end
    -- everything flies on for a frame
    local function go_on(dt)
        if wide then for _, b in pairs(fx.bars) do b.t = b.age; b.age = b.t + dt end end
        if fx.light and not shine(fx.light, dt) then fx.light = nil end
        if flash.age < flash.life then shine(flash, dt) end
        for _, s in ipairs(sheets) do if s.age < s.life then s.age = s.age + dt end end
        for i = #fx.dust, 1, -1 do
            local p = fx.dust[i]
            p.age = p.age + dt
            if p.age >= p.life then table.insert(old_dust, table.remove(fx.dust, i))
            elseif p.age > 0.0 then
                local slow = math.exp(-p.drag * dt)
                p.vx, p.vy, p.vz = p.vx * slow, p.vy * slow, p.vz * slow + p.lift * dt
                p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
            end
        end
        for i = #fx.bursts, 1, -1 do
            local b = fx.bursts[i]
            b.t = b.age
            b.age = b.t + dt
            local live = b.t < 0.20
            for k = 1, b.n do
                local p = b.parts[k]
                p.age = p.age + dt
                if p.age < p.life then
                    live = true
                    if p.age > 0.0 then
                        local slow = math.exp(-p.drag * dt)
                        p.vx, p.vy, p.vz = p.vx * slow, p.vy * slow, (p.vz - 9.0 * dt) * slow
                        p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
                        if p.low and p.z < p.low then p.age = p.life end         -- a stone is down again
                    end
                end
            end
            if not live then table.insert(old_bursts, table.remove(fx.bursts, i)) end
        end
    end
    -- smoke of its own (batman_smoke.luau): it sees the world as everything in here does
    fx.first = first
    local look = { see = see, k = function() return eye.k end, past = past_him, from = function() if eye.on then return ex, ey, ez end return nil end }
    -- and is put on the screen
    local function show()
        if wide and not eye.on then eye.left = 24 end                            -- 40 questions in all: the last 16 are for flashes and sparks
        for _, s in ipairs(sheets) do if s.age < s.life then flat_ring(s) end end
        for i = #fx.dust, 1, -1 do
            local p = fx.dust[i]
            if p.age > 0.0 or p.n and p.age > -0.005 then
                local u = math.max(0.0, p.age) / p.life
                local size, a = p.size * (1.0 + p.grow * math.sqrt(u)), p.a * clamp(u / p.inn, p.n and 0.3 or 0.0, 1.0) * (1.0 - u) ^ p.out
                if p.n then cloud(p.n, p.x, p.y, p.z + p.sit * size, size, p.r, p.g, p.b, a) else picture(p.pic, p.x, p.y, p.z, size, p.r, p.g, p.b, a) end
            end
        end
        if wide and not eye.on then eye.left = eye.left + 16 end
        for i = #fx.bursts, 1, -1 do
            local b = fx.bursts[i]
            local t, big = b.t, b.big * b.grow
            if b.blade and him.w and t < 0.12 then
                local u, _, w, tx, ty = see(b.x, b.y, b.z)
                if u and w then b.seen = b.blade * past_him(w, tx, ty, 0.10) end
            end
            if S.BURST > 0.0 and big > 0.0 then
                if t < 0.12 then
                    local u = t / 0.12
                    picture(GLOW, b.x, b.y, b.z, big * (0.9 + 0.5 * u), 1.0, 0.72, 0.38, b.glow * (1.0 - u) * S.BURST * (0.4 + 0.6 * b.seen))
                    picture(b.pic, b.x, b.y, b.z, big * (0.62 + 0.55 * math.sqrt(u)), 1.0, 0.95, 0.82, math.min(1.0, 0.95 * (1.0 - u) ^ 0.8 * S.BURST * b.seen))
                end
                if b.ring and t < 0.20 then
                    local u = t / 0.20
                    picture(RING, b.x, b.y, b.z, big * (0.35 + 1.15 * (1.0 - (1.0 - u) ^ 2)), 1.0, 0.94, 0.84, 0.40 * (1.0 - u) ^ 1.4 * S.BURST)
                end
            end
            for n = 1, b.n do
                local p = b.parts[n]
                if p.age > 0.0 and p.age < p.life then
                    local tail = p.short and math.min(p.tail, p.age) or p.tail   -- never longer than the way it has come
                    local u, v, w, tx, ty = see(p.x, p.y, p.z)
                    local u2, v2 = see(p.x - p.vx * tail, p.y - p.vy * tail, p.z - p.vz * tail)
                    if u and u2 and (not wide or math.abs(u - 0.5) + math.abs(v - 0.5) < 2.0) then
                        local k, e = 1.0 - p.age / p.life, add("spark")
                        e.u, e.v, e.u2, e.v2, e.r, e.g, e.b, e.a, e.s = u, v, u2, v2, 1.0, 0.55 + 0.40 * k * (0.6 + 0.4 * p.hot), 0.16 + 0.60 * k * k * p.hot, 0.35 + 0.65 * k, 0.6 + 0.8 * k
                        e.halo = wide and k > 0.3
                        if b.blade and w then e.a = e.a * past_him(w, tx, ty, 0.02) end
                        if p.grit then
                            local c = 0.30 * p.hot * bright
                            e.r, e.g, e.b, e.a, e.s, e.halo = c, c * 0.93, c * 0.84, 0.75 * math.min(1.0, 3.0 * k), 0.8 + 0.8 * p.hot, false
                        end
                    end
                end
            end
        end
    end

    -- does the place that is worked out here fit what the game says? Asked for one of them each frame
    local function right(dt)
        local q = fx.bursts[#fx.bursts] or fx.dust[#fx.dust] or eye.other > 0.0 and fx.smoke and (fx.smoke.clouds[1] or fx.smoke.rings[1])
        local u, v = nil, nil
        if q then u, v = see(q.x, q.y, q.z) end
        if not u or u < 0.05 or u > 0.95 or v < 0.05 or v > 0.95 then return end
        local x, y = ask(q.x, q.y, q.z)
        local off = x and math.max(math.abs(x - u), math.abs(y - v)) or 1.0
        if off < 0.02 then eye.bad, eye.off = 0, math.max(eye.off, off); return end
        eye.bad, eye.on, eye.left = eye.bad + 1, false, 40                       -- this frame at once with the game's own places
        if eye.bad >= 5 then
            eye.bad, eye.rest = 0, 2.0
            if not eye.told then eye.told = true; d.log(string.format("effects: the camera isn't where the game says (off by %.0f %%), so the game is asked for each place", off * 100.0)) end
        end
    end
    local went, ran = false, false
    local top = { pics = 0, sparks = 0, work = 0.0, draw = 0.0, said = 0.0 }
    local function late(dt, x, y, z)
        local start = d.clock()
        him.x, him.y, him.z = x, y or 0.0, z or 0.0
        if not went then go_on(dt) end                                           -- the fight had a break: these go on all the same
        fx.seen, fx.shown = start, 0
        eye.rest, eye.other = math.max(0.0, eye.rest - dt), math.max(0.0, eye.other - dt)
        if next(fx.bars) then bars(0.0) end
        went = false
        local on = fx.bursts[1] or fx.dust[1]
        for _, s in ipairs(sheets) do on = on or s.age < s.life end
        local smoke = fx.smoke
        if smoke then smoke.step(dt); if smoke.busy() then on = true else smoke.shown = 0 end end
        if on then
            look_from()
            if eye.on then right(dt) end
            if eye.on and him.x then
                local _, _, w1, x1, y1 = see(him.x, him.y, him.z - 1.0)          -- from his feet to his head
                local _, _, w2, x2, y2 = see(him.x, him.y, him.z + 0.80)
                if w1 and w2 then him.w, him.x1, him.y1, him.x2, him.y2 = 0.5 * (w1 + w2), x1, math.min(y1, y2), x2, math.max(y1, y2) end
            end
            show()
            if smoke and smoke.busy() then smoke.show(look) end
            ran = true
            top.pics, top.sparks, top.work = math.max(top.pics, #fx.dust + #fx.bursts), math.max(top.sparks, sparks_now()), math.max(top.work, d.clock() - start)
        elseif ran then                                                          -- all of it is over. For the log: what did it cost at the most?
            ran = false
            if top.pics + top.sparks > top.said * 1.3 then
                top.said = top.pics + top.sparks
                d.log(string.format("effects: at most %d clouds and flashes and %d sparks at once, %.2f ms to work them out, %.2f ms to draw them, places off by %.2f %%, %s", top.pics, top.sparks, top.work * 1000.0, top.draw * 1000.0, eye.off * 100.0, fx.drawn or "no pictures"))
            end
        end
    end
    function fx.late(dt, x, y, z) if wide then safe(late, dt, x, y, z) end end

    -- Every frame of a fight. Free of cost while nothing goes on
    function fx.step(dt, near)
        if quiet or near and todo[1] then warm() end
        voices(dt)
        fx.seen = d.clock()
        if wide then went = true; safe(go_on, dt); return end           -- fx.late puts it on the screen, when the batarangs have flown and he has moved
        fx.shown = 0
        if next(fx.bars) then bars(dt) end
        go_on(dt)
        show()
    end

    -- ===== drawing =====
    -- Dust and smoke are canvases: the mod tool holds them ready. A .png it looks up on the disk each time it is drawn, and that is too slow for thirty
    -- of them. They are made ready one a frame, long before he needs them
    local ui, clouds, ready, wait, list, disk = vise.ui, {}, false, 0.0, nil, 1
    local SPARE = { PICS[4], PICS[5], PICS[6], PICS[4], PICS[6] }                 -- without canvases: these. The flat ring stays away then
    for i = 1, 6 do clouds[i] = { id = nil, spare = SPARE[i], tries = 0, lost = 0 } end
    local function fill(c, p, size)
        local id = ui.canvas_create(size, size)
        if not id then return end
        local b, half, at = buffer.create(size * size * 4), size // 2, 0
        local function step(s, i) local v = string.byte(s, i); return (v > 92 and v - 36 or v - 35) * 255 // 63 end      -- 64 steps, one letter each
        for y = 0, size - 1 do
            for x = 0, size - 1 do
                at = at + 1
                buffer.writeu32(b, at * 4 - 4, step(p.l, (y // 2) * half + x // 2 + 1) * 65793 + step(p.a, at) * 16777216)
            end
        end
        if ui.canvas_update(id, b) == true and ui.canvas_draw(id, 0, 0, 1, 1, 1, 1, 1, 0.0) == true then c.id = id else ui.canvas_destroy(id) end
    end
    local function prepare()
        if disk <= #PICS then                                                    -- first the ones from the disk, or the first hit waits for them
            pcall(ui.draw_image, PICS[disk], 0, 0, 1, 1, 1, 1, 1, 0.0)
            disk = disk + 1
            return
        end
        local now, n = d.clock(), 0
        for i, c in ipairs(clouds) do
            if c.id then n = n + 1
            elseif list and ui.canvas_create and c.tries < 3 then
                if now < wait then return end
                c.tries, wait = c.tries + 1, now + (c.tries > 0 and 3.0 or 0.0)
                pcall(fill, c, list.list[i], list.size)
                return
            end
        end
        ready, fx.drawn = true, n == 6 and "all pictures ready" or n .. " of 6 pictures ready, the others from the disk"
    end
    -- one of the six pictures, for batman_smoke.luau
    local function picture_at(n, x, y, wide_, high, r, g, b, a)
        local c = clouds[n]
        if c.id and ui.canvas_draw(c.id, x, y, wide_, high, r, g, b, a) ~= true then c.id, c.lost, ready = nil, c.lost + 1, false; c.tries = c.lost > 3 and 3 or 0 end
        if not c.id and c.spare then ui.draw_image(c.spare, x, y, wide_, high, r, g, b, a) end
    end
    -- called while the screen is drawn
    function fx.draw(w, h)
        if wide and not ready then prepare() end
        if fx.smoke and fx.smoke.shown > 0 and d.clock() - fx.seen < 0.35 then fx.smoke.draw(w, h, picture_at) end
        if fx.shown == 0 or d.clock() - fx.seen > 0.35 then return end
        local start = wide and d.clock() or 0.0
        for i = 1, fx.shown do
            local e = fx.list[i]
            if e.kind == "cloud" then
                local c, x, y = clouds[e.n], e.s * h, e.t * h
                if c.id and ui.canvas_draw(c.id, e.u * w - x * 0.5, e.v * h - y * 0.5, x, y, e.r, e.g, e.b, e.a) ~= true then c.id, c.lost, ready = nil, c.lost + 1, false; c.tries = c.lost > 3 and 3 or 0 end      -- the mod tool lost it: again
                if not c.id and c.spare then ui.draw_image(c.spare, e.u * w - x * 0.5, e.v * h - y * 0.5, x, y, e.r, e.g, e.b, e.a) end
            elseif e.kind == "spark" then
                local thick = math.max(1.2, h / 620 * e.s)
                if e.halo then ui.draw_line(e.u * w, e.v * h, e.u2 * w, e.v2 * h, 1.0, 0.50, 0.14, 0.26 * e.a, thick * 3.2) end
                ui.draw_line(e.u * w, e.v * h, e.u2 * w, e.v2 * h, e.r, e.g, e.b, e.a, thick)
            elseif e.kind == "bar" then                                          -- dark behind it, what he just lost, what he has
                local x, y, wide_, thick = e.u * w, e.v * h, e.s * h * 0.34, math.max(3.0, e.s * h * 0.018)
                x = x - wide_ * 0.5
                ui.draw_line(x - 1.5, y, x + wide_ + 1.5, y, 0.04, 0.05, 0.07, 0.60 * e.a, thick + 3.0)
                if e.b > 0.0 and e.was > e.part then ui.draw_line(x + wide_ * e.part, y, x + wide_ * e.was, y, 0.80, 0.24, 0.16, 0.85 * e.a * e.b, thick) end
                if e.part > 0.004 then ui.draw_line(x, y, x + wide_ * e.part, y, 0.93, e.part > 0.30 and 0.94 or 0.56, e.part > 0.30 and 0.96 or 0.36, 0.92 * e.a, thick) end
            else
                local s = e.s * h
                ui.draw_image(e.pic, e.u * w - s * 0.5, e.v * h - s * 0.5, s, s, e.r, e.g, e.b, e.a)
            end
        end
        if wide then top.draw = math.max(top.draw, d.clock() - start) end
    end
    function fx.clear()
        for _, v in ipairs(live) do out(v) end
        while fx.bursts[1] do table.insert(old_bursts, table.remove(fx.bursts)) end
        while fx.dust[1] do table.insert(old_dust, table.remove(fx.dust)) end
        for _, s in ipairs(sheets) do s.age = s.life end
        flash.age = flash.life
        fx.bars, fx.light, fx.shown = {}, nil, 0
    end
    -- batarangs, landings and hits that grow with the row, from here on. hits: says how many in a row it is now. pictures: batman_fight_smoke.luau
    function fx.more(hits, pictures)
        if S.BLADE <= 0.0 and S.LANDING <= 0.0 and S.ROW <= 0.0 and S.CLOTHES <= 0.0 then return end
        wide, row, list = true, hits, pictures
        MOST.bursts, MOST.dust, MOST.sparks = 8, 56, 110
        fx.land = function(...) fx.landed = 0.0; safe(land, ...); return fx.landed end
        fx.blade = function(...) safe(blade, ...) end
    end
    return fx
end

return I
