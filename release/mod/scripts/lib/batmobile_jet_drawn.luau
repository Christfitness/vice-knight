-- The spare flame, painted on the screen as in test 4. Only read when the real one (models dk_jet_*) can't be used.
-- batmobile_booster.luau does the push and the sound.

local P = {}

-- ===== change a number here, save, and it reloads while the game runs. 0 switches it off =====
P.set = {
    PAD = "LS", KEY = "SHIFT",  -- the button: press the left stick, as for the game's nitrous
    SHOVE = 18.0,               -- the push at the start, metres per second more in each second ...
    SHOVE_FOR = 0.45,           -- ... for so long, then it goes over into
    PUSH = 9.0,                 -- the steady push
    WITH_NITRO = 0.6,           -- so much of it while the game's own nitrous pushes too
    TOP = 100.0,                -- metres per second (360 km/h). Faster than that it adds nothing, and it never slows him down
    AIR = 0.8,                  -- seconds it still pushes with the wheels off the ground
    FLAME = 1.0, LENGTH = 6.6,  -- how strong it is, and how long in metres
    GLOW = 1.0,                 -- the nozzle glows, and goes on glowing for a while when it is out
    LIGHT = 1.0, SMOKE = 1.0, SPARKS = 0.4,
    SHAKE = 0.22,               -- the jolt of the camera when it lights
    VOLUME = 0.8,
}
-- the big nozzle, in the car's own metres (right, ahead, up), measured in the car's file. Its rim is 0.25 m from the middle
local NOZZLE = { 0.0, -3.30, -0.14 }
local RIM, ROAD = 0.24, -0.59
-- the car as boxes, for what is behind it: from x, y, z to x, y, z
local BOXES = { { -0.95, -3.10, -0.40, 0.95, 2.90, 1.35 }, { -1.62, -3.42, -0.50, -0.95, -1.70, 1.05 }, { 0.95, -3.42, -0.50, 1.62, -1.70, 1.05 } }
local DIR = "batmobile_booster/"
local ROAR = { file = DIR .. "roar.wav", seconds = 5.0, mix = 0.7 }

function P.new(B)
    P.set.PUSH, P.set.SHOVE, P.set.VOLUME, P.set.SHAKE, P.set.LIGHT = 0.0, 0.0, 0.0, 0.0, 0.0
    local n = B.kind and B.kind.nozzle
    if type(n) == "table" and n.x then NOZZLE[1], NOZZLE[2], NOZZLE[3] = n.x, n.y, n.z elseif type(n) == "table" and n[1] then NOZZLE[1], NOZZLE[2], NOZZLE[3] = n[1], n[2], n[3] end
    local S, game, first, log, clock = P.set, B.game, B.first, B.log, B.clock
    local ui, AUDIO, input = vise.ui, vise.audio, vise.input
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
    local dice = 90210                                                           -- a dice of its own, so nothing else draws other numbers because of it
    local function rnd(a, b) dice = dice * 48271 % 2147483647; return a + (b - a) * (dice / 2147483647) end

    -- on: he wants it. power: how much it burns, 0 to 1. t: since it was lit
    local r = { on = false, power = 0.0, t = 0.0, air = 0.0, look = 0.0, well = true, timer = nil, still = 0.0, wave = 0.0, wide = 1.0, heat = 0.0, bend_x = 0.0, bend_y = 0.0, bend_z = 0.0, bent = false }
    local told = { from = 0.0, most = 0.0, nitro = false, off = 0.0, pushed = 0.0, work = 0.0, draw = 0.0 }
    -- the car in this frame: the nozzle, and the car's ahead, right and up
    local c = { ok = false }

    -- ===== sounds =====
    -- all in the middle and as loud as they are told to be: the distance is used as the volume knob, as in the Batman script
    local HOW = { near = 1.0, far = 4000.0, volume = 1.0 }
    local snd = { ok = AUDIO ~= nil and AUDIO.play_at ~= nil and AUDIO.move ~= nil and S.VOLUME > 0.0, ready = 0, roar = {}, one = nil, gain = 1.0, level = 0.0, again = 0.0 }
    local function play(file, volume, gain)
        if not snd.ok then return nil end
        HOW.volume = math.min(volume, 4.0)
        local fine, id = pcall(AUDIO.play_at, file, 0.0, 1.0 / clamp(gain, 0.0008, 1.0), 0.0, HOW)
        if fine and id then return id end
        if not snd.told then snd.told = true; log("booster: can't play " .. file .. (fine and "" or ": " .. string.sub(tostring(id), 1, 100))) end
        return nil
    end
    local function gain(id, much) return AUDIO.move(id, 0.0, 1.0 / clamp(much, 0.0008, 1.0), 0.0) end
    local function hush()
        for i = #snd.roar, 1, -1 do AUDIO.stop(snd.roar[i].id); snd.roar[i] = nil end
        if snd.one then AUDIO.stop(snd.one); snd.one = nil end
        snd.level = 0.0
    end
    local function warm()                                                        -- read from the disk while he is still walking up to it: no hitch when he lights it
        snd.ready = snd.ready + 1
        if snd.ready == 1 then
            pcall(AUDIO.listener, 0.0, 0.0, 0.0, 0.0)
            snd.test = { play(DIR .. "ignite.wav", 0.0001, 0.0) or false, play(ROAR.file, 0.0001, 0.0) or false, play(DIR .. "out.wav", 0.0001, 0.0) or false }
        elseif snd.test then
            for _, id in ipairs(snd.test) do if id then AUDIO.stop(id) end end
            snd.test = nil
        end
    end
    local function one(file, volume)
        if snd.one then AUDIO.stop(snd.one) end
        snd.one = play(DIR .. file, volume * S.VOLUME, 1.0)
    end
    local function voices(dt, now)                                               -- the roar goes on by its end running into its own next start
        local list = snd.roar
        snd.level = clamp(snd.level + (r.on and dt / 0.18 or -dt / 0.22), 0.0, 1.0)
        if snd.level <= 0.0 then
            for i = #list, 1, -1 do AUDIO.stop(list[i].id); list[i] = nil end
            return
        end
        for i = #list, 1, -1 do
            local v = list[i]
            local t = now - v.start
            local fade = (v.first and 1.0 or math.sin(clamp(t / ROAR.mix, 0.0, 1.0) * math.pi / 2)) * math.cos(clamp((t - (ROAR.seconds - ROAR.mix)) / ROAR.mix, 0.0, 1.0) * math.pi / 2)
            if t > ROAR.seconds or not gain(v.id, snd.level * fade) then table.remove(list, i) end
        end
        local last = list[#list]
        if r.on and #list < 2 and (not last or now - last.start > ROAR.seconds - ROAR.mix) and now > snd.again then
            local id = play(ROAR.file, S.VOLUME, 0.0)
            if id then list[#list + 1] = { id = id, start = now, first = last == nil } else snd.again = now + 3.0 end
        end
    end

    -- ===== where the nozzle is =====
    local function place(car)
        c.ok = false
        local x, y, z, bx, by, bz, ux, uy, uz = nil, nil, nil, nil, nil, nil, nil, nil, nil
        if first("offset") then
            x, y, z = game("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", car, NOZZLE[1], NOZZLE[2], NOZZLE[3])
            bx, by, bz = game("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", car, NOZZLE[1], NOZZLE[2] + 1.0, NOZZLE[3])
            ux, uy, uz = game("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", car, NOZZLE[1], NOZZLE[2], NOZZLE[3] + 1.0)
        end
        if not x or not bx or not ux or x == 0.0 and y == 0.0 then return false end
        local fx, fy, fz = bx - x, by - y, bz - z
        ux, uy, uz = ux - x, uy - y, uz - z
        local l = math.sqrt(fx * fx + fy * fy + fz * fz)
        if l < 0.9 or l > 1.1 then return false end                              -- not what it should be: leave it
        c.x, c.y, c.z, c.fx, c.fy, c.fz, c.ux, c.uy, c.uz = x, y, z, fx, fy, fz, ux, uy, uz
        c.rx, c.ry, c.rz = fy * uz - fz * uy, fz * ux - fx * uz, fx * uy - fy * ux
        c.ok = true
        return true
    end
    local function spot(rt, ah, up)                                              -- metres from the nozzle: to the right, ahead, up
        return c.x + c.rx * rt + c.fx * ah + c.ux * up, c.y + c.ry * rt + c.fy * ah + c.uy * up, c.z + c.rz * rt + c.fz * ah + c.uz * up
    end

    -- ===== where that is on the screen: worked out once a frame from the camera, as in the Batman script =====
    local bx_, by_ = buffer.create(16), buffer.create(16)
    local function ask(x, y, z)
        if game("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, bx_, by_) ~= true then return nil end
        return buffer.readf32(bx_, 0), buffer.readf32(by_, 0)
    end
    local eye = { on = false, k = 1.0, bad = 0, off = 0.0 }
    local ex, ey, ez, chh, shh, fwx, fwy, fwz, upx, upy, upz = 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
    local a1, a2, a3, a4, b1, b2, b3, b4 = 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
    local lx, ly, lz = 0.0, 0.0, 0.0                                             -- the camera, seen from the nozzle, in the car's own directions
    local function look_from()
        eye.on = false
        local rx, _, rz = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        local cx, cy, cz = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        if not rx or not cx then return end
        local co, s, ch, sh = math.cos(rx), math.sin(rx), math.cos(rz), math.sin(rz)
        local fx, fy, fz, ux, uy = -sh * co, ch * co, s, sh * s, -ch * s
        local u1, v1 = ask(cx + fx * 4.0, cy + fy * 4.0, cz + fz * 4.0)
        local u2, v2 = ask(cx + fx * 16.0, cy + fy * 16.0, cz + fz * 16.0)
        local u3, v3 = ask(cx + fx * 4.0 + ch * 0.8, cy + fy * 4.0 + sh * 0.8, cz + fz * 4.0)
        local u4, v4 = ask(cx + fx * 4.0 + ux * 0.8, cy + fy * 4.0 + uy * 0.8, cz + fz * 4.0 + co * 0.8)
        if not u1 or not u2 or not u3 or not u4 then return end
        ex, ey, ez, chh, shh, fwx, fwy, fwz, upx, upy, upz = cx, cy, cz, ch, sh, fx, fy, fz, ux, uy, co
        a1, a2, a3 = (u3 - u1) * 5.0, (u4 - u1) * 5.0, (u2 * 16.0 - u1 * 4.0) / 12.0
        b1, b2, b3 = (v3 - v1) * 5.0, (v4 - v1) * 5.0, (v2 * 16.0 - v1 * 4.0) / 12.0
        a4, b4 = (u1 - a3) * 4.0, (v1 - b3) * 4.0
        eye.k = math.abs(b2)
        eye.on = eye.k > 0.2 and eye.k < 20.0
    end
    local function see(x, y, z)
        local dx, dy, dz = x - ex, y - ey, z - ez
        local w = dx * fwx + dy * fwy + dz * fwz
        if w < 0.2 then return nil end
        local tx, ty = (dx * chh + dy * shh) / w, (dx * upx + dy * upy + dz * upz) / w
        return a1 * tx + a2 * ty + a3 + a4 / w, b1 * tx + b2 * ty + b3 + b4 / w, w
    end
    -- everything here lies on top of the whole picture. So: how much of a spot does the car let through? The spot is in the car's own metres from the nozzle
    local function past_car(px, py, pz)
        local hid = 0.0
        for i = 1, 3 do
            local b = BOXES[i]
            local from, to = 0.0, 1.0
            for k = 1, 3 do
                local p, q = k == 1 and lx or k == 2 and ly or lz, k == 1 and px or k == 2 and py or pz
                local lo, hi, d = b[k] - NOZZLE[k], b[k + 3] - NOZZLE[k], q - p
                if math.abs(d) < 1e-6 then
                    if p < lo or p > hi then to = -1.0 end
                else
                    local s, e = (lo - p) / d, (hi - p) / d
                    if s > e then s, e = e, s end
                    from, to = math.max(from, s), math.min(to, e)
                end
            end
            if to > from then hid = hid + (to - from) * math.sqrt((px - lx) ^ 2 + (py - ly) ^ 2 + (pz - lz) ^ 2) end
        end
        return 1.0 - smooth(hid / 0.45)
    end

    -- ===== the pictures: a list that is filled again each frame, nothing is made anew =====
    local list, shown, seen = {}, 0, -99.0
    local function add(kind, u, v, s, t, cr, cg, cb, a)
        shown = shown + 1
        local e = list[shown]
        if not e then e = {}; list[shown] = e end
        e.kind, e.u, e.v, e.s, e.t, e.r, e.g, e.b, e.a = kind, u, v, s, t, cr, cg, cb, a
    end
    -- a soft ball of light, rt / ah / up from the nozzle
    -- more: so many metres longer along the flame. The pictures can't be turned, so it is shared out between level and upright, as the flame lies in the picture
    local level, upright = 0.0, 0.0
    local function ball(rt, ah, up, size, cr, cg, cb, a, more)
        if a < 0.006 then return end
        local x, y, z = spot(rt, ah, up)
        local u, v, w = see(x, y, z)
        if not u then return end
        a = a * past_car(rt, ah, up) * smooth((w - 0.4) / 1.2)
        if a < 0.006 then return end
        local k = eye.k / w
        more = more or 0.0
        add("glow", u, v, math.min(1.2, k * (size + more * level)), math.min(1.2, k * (size + more * upright)), cr, cg, cb, math.min(1.0, a))
    end

    -- ===== the flame =====
    -- His screen runs in HDR: there even very faint light shows clearly. So nothing here is wide and faint: each picture ends at its own edge, and only the
    -- nozzle and its ring may lie on the car. All the rest is behind it.
    -- A full body out of soft balls that sit much closer together than they are wide. How thick each one is follows from how many lie over each other from where he looks
    local KNOT, across = 0.092, 1.0
    local function body(most, from, upto, full, long, side, what, much, w)
        local n = math.ceil(most * clamp(across * 1.3, 0.5, 1.0))
        local step = long * (upto - from) / n
        local gap = step * across                            -- from one to the next, as he sees it
        for i = n, 1, -1 do
            local q = (i - 0.5) / n
            local s = from + q * (upto - from)
            local size, a, cr, cg, cb = 0.0, 0.0, 0.0, 0.0, 0.0
            if what == 1 then                                                    -- the thin blue cone. Violet, then orange where it cools down
                local cool = smooth((s - 0.38) / 0.34)
                size = RIM * 3.5 * r.wide * (0.72 + 0.44 * smooth(s / 0.30) - 0.62 * smooth((s - 0.22) / 0.78)) * (1.0 + 0.05 * math.sin(w * 83.0 - s * 19.0))
                a = full * (0.55 + 0.45 * smooth((0.60 - s) / 0.40)) * (1.0 - smooth((s - 0.58) / 0.42))
                cr, cg, cb = 0.55 + 0.45 * cool, 0.63 + 0.09 * cool, 1.0 - 0.50 * cool
            else                                                                 -- the core: white, a touch of blue. It swells and narrows with the shocks
                local k = math.cos((s - 0.055) / KNOT * 2.0 * math.pi) * (1.0 - q)
                size = RIM * r.wide * (2.95 - 1.95 * q ^ 0.8) * (1.0 + 0.24 * k)
                a = full * (1.0 - q) ^ 0.6 * (0.76 + 0.24 * k)
                local blue = 0.10 * (1.0 - k) * (1.0 - q)                        -- between the shocks it is a little bluer
                cr, cg, cb = 0.90 + 0.10 * q - blue, 0.94 - 0.12 * q - 0.6 * blue, 1.0 - 0.36 * q
            end
            local over = clamp(0.45 * (size + 2.2 * gap) / math.max(gap, 0.01), 1.0, n)
            ball(side * s * s * long, -s * long, 0.02 * s * s * long, size, cr, cg, cb, 1.0 - (1.0 - math.min(0.97, a * math.min(1.0, much))) ^ (1.0 / over), 2.2 * step)
        end
    end
    -- the ragged end: torn pieces of flame that run off to the back, grow, cool down and are gone. Each one gets its own size and way every time it starts again
    local licks = {}
    for i = 1, 16 do licks[i] = { q = i * 0.618 % 1.0, side = rnd(-1.0, 1.0), up = rnd(-0.7, 1.0), size = rnd(0.75, 1.25), haze = i > 13 } end
    local function ragged(dt, long, side, much)
        for i = 1, #licks do
            local k = licks[i]
            k.q = k.q + dt * (k.haze and 2.6 or 3.4) * k.size
            if k.q >= 1.0 then k.q, k.side, k.up, k.size = k.q % 1.0, rnd(-1.0, 1.0), rnd(-0.7, 1.0), rnd(0.75, 1.25) end
            local s = k.haze and 0.75 + 0.70 * k.q or 0.36 + 0.72 * k.q
            local bell = smooth(k.q / 0.22) * (1.0 - smooth((k.q - 0.40) / 0.60))
            local off = RIM * (0.10 + 0.55 * k.q)
            local x, y, z = spot(side * s * s * long + k.side * off, -s * long, k.up * off + 0.10 * k.q)
            local u, v, w = see(x, y, z)
            if u then
                local size = eye.k / w * RIM * (k.haze and 3.2 + 2.6 * k.q or 2.7 - 0.9 * k.q) * k.size * (0.6 + 0.4 * r.wide)
                local a = bell * much * smooth((w - 0.6) / 1.5) * past_car(k.side * off, -s * long, k.up * off)
                -- the last ones are no flame any more, only hot air that shimmers
                local more = eye.k / w * (0.60 + 0.90 * k.q)                     -- tongues, not balls
                local x2, y2 = size + more * level, size + more * upright
                if k.haze then if a * 0.04 > 0.004 then add("lick", u, v, x2, y2, 0.52, 0.54, 0.60, 0.04 * a) end
                elseif a > 0.01 then                                             -- a soft one, and only a breath of the torn picture over it
                    add("glow", u, v, x2, y2, 1.0, 0.84 - 0.22 * k.q, 0.66 - 0.28 * k.q, 0.11 * a * (1.0 - 0.5 * k.q))
                    if a * 0.07 > 0.004 then add("lick", u, v, x2 * 1.1, y2 * 1.1, 1.0, 0.80 - 0.22 * k.q, 0.60 - 0.26 * k.q, 0.07 * a) end
                end
            end
        end
    end
    -- the ring of the nozzle, as he sees it: a circle from behind, a line from the side. heat: 1 = it burns, then it cools down slowly
    local function nozzle(much)
        local h = r.heat * S.GLOW
        local x, y, z = spot(0.0, 0.0, 0.0)
        local u, v, w = see(x, y, z)
        if h < 0.02 or not u then return end
        local a = past_car(0.0, -0.06, 0.0) * smooth((w - 0.4) / 1.2)
        local rx, ry = c.rx * chh + c.ry * shh, c.rx * upx + c.ry * upy + c.rz * upz
        local tx, ty = c.ux * chh + c.uy * shh, c.ux * upx + c.uy * upy + c.uz * upz
        local d = eye.k / w * RIM * 2.55
        local wide, high = d * math.max(0.12, math.sqrt(rx * rx + tx * tx)), d * math.max(0.12, math.sqrt(ry * ry + ty * ty))
        local cold = 1.0 - h                                                     -- orange, then a dull red
        add("ring", u, v, wide, high, 1.0, 0.68 - 0.36 * cold, 0.46 - 0.28 * cold, 0.10 * h * h * a)
        if much < 0.5 then add("glow", u, v, wide * 0.80, high * 0.80, 1.0, 0.58 - 0.30 * cold, 0.34 - 0.20 * cold, 0.20 * h * h * a * (1.0 - 2.0 * much)) end
    end
    local function flame(dt, speed)
        r.heat = r.on and math.min(1.0, r.heat + dt / 0.45) or r.heat * math.exp(-dt / 1.5)
        local p = r.power
        if S.FLAME <= 0.0 then return end
        nozzle(p)
        if p <= 0.01 then return end
        r.wave = r.wave + dt
        local w = r.wave
        -- two quick beats and a little chance: it never stands still, and never jumps
        local beat = 1.0 + 0.055 * math.sin(w * 71.0) + 0.045 * math.sin(w * 113.0 + 1.0) + 0.04 * math.sin(w * 19.0) + rnd(-0.05, 0.05)
        local burst = r.on and math.exp(-r.t / 0.16) or 0.0                       -- longer and thicker in the first moment
        local long = S.LENGTH * (0.25 + 0.75 * p) * beat * (1.0 + 0.35 * burst) * (0.88 + 0.16 * clamp(speed / 60.0, 0.0, 1.0))
        r.wide = (0.45 + 0.55 * p) * (1.0 + 0.40 * burst)
        -- in a bend its end stays behind: it points a little to where the nozzle was pointing just before
        local k = r.bent and math.exp(-dt / 0.09) or 0.0
        r.bend_x, r.bend_y, r.bend_z, r.bent = c.fx + (r.bend_x - c.fx) * k, c.fy + (r.bend_y - c.fy) * k, c.fz + (r.bend_z - c.fz) * k, true
        local side = clamp((r.bend_x * c.rx + r.bend_y * c.ry + r.bend_z * c.rz) * 1.2, -0.35, 0.35)
        local much = S.FLAME * p * (0.94 + 0.06 * math.sin(w * 97.0))
        -- how much he sees it from the side: 1 = all its length, 0 = from straight behind
        local x, y, z = spot(0.0, -0.4 * long, 0.0)
        local dx, dy, dz = x - ex, y - ey, z - ez
        local far = math.max(0.1, math.sqrt(dx * dx + dy * dy + dz * dz))
        local along = math.abs(dx * c.fx + dy * c.fy + dz * c.fz) / far
        across = math.sqrt(math.max(0.0, 1.0 - along * along))
        level, upright = math.abs(c.fx * chh + c.fy * shh), math.abs(c.fx * upx + c.fy * upy + c.fz * upz)

        -- its light on the road, well behind the car
        local gx, gy, gz = spot(side * 0.3 * long, -0.62 * long, ROAD - NOZZLE[3])
        local u, v, gw = see(gx, gy, gz)
        if u then
            local s = eye.k / gw * 1.7
            local flat = clamp((ez - gz) / math.max(1.0, gw), 0.10, 1.0)
            add("glow", u, v, s * (1.0 + 1.2 * level), s * flat * (1.0 + 1.4 * (1.0 - level)), 0.92, 0.72, 0.62, 0.034 * much * beat * past_car(side * 0.3 * long, -0.62 * long, ROAD - NOZZLE[3]))
        end
        ragged(dt, long, side, much * beat)
        body(22, 0.0, 1.0, 0.36, long, side, 1, much, w)
        body(34, 0.0, 0.72, 0.95, long, side, 2, much, w)
        -- the bright knots: no more than a soft light inside the core, each weaker than the one before
        for i = 1, 5 do
            local s = 0.055 + KNOT * i
            ball(side * s * s * long, -s * long, 0.0, RIM * (2.75 - 0.30 * i), 1.0, 0.97, 0.93, 0.62 * much * (1.0 - 0.13 * i) * (0.82 + 0.18 * math.sin(w * 47.0 + i * 2.0)))
        end
        -- the mouth of the nozzle: white inside, blue at its edge
        ball(0.0, -0.03, 0.0, RIM * 2.90, 0.70, 0.79, 1.0, 0.50 * much * beat)   -- its light around the ring: 1.6 times the nozzle and not a bit more
        ball(0.0, -0.05, 0.0, RIM * 2.7, 1.0, 0.98, 0.97, 0.94 * much)
        if r.on and r.t < 0.09 then                                              -- the pop when it lights: small, hard and gone at once
            ball(0.0, -0.60, 0.0, 0.85, 1.0, 0.90, 0.78, 0.60 * (1.0 - r.t / 0.09) * S.FLAME)
        end
        if S.LIGHT > 0.0 and first("light") then
            local px, py, pz = spot(0.0, -0.70 * long, -0.20)
            game("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", px, py, pz, 255, 158, 112, 7.5, 300.0 * S.LIGHT * p * beat * (r.on and r.t < 0.09 and 2.0 or 1.0))
        end
    end

    -- ===== smoke and sparks: they stay where they were made, in the world =====
    local puffs, sparks = {}, {}
    for i = 1, 26 do puffs[i] = { age = 9.0, life = 1.0 } end
    for i = 1, 18 do sparks[i] = { age = 9.0, life = 1.0 } end
    local p_at, s_at, since, bright, asked = 0, 0, 0.0, 1.0, -99.0
    local function puff(ah, out, size, life, a, dark, vx, vy, vz)
        p_at = p_at % #puffs + 1
        local q = puffs[p_at]
        local s, up = rnd(-1.0, 1.0) * out, rnd(-0.3, 0.8) * out
        q.x, q.y, q.z = spot(s * 0.25, ah, up * 0.2)
        q.vx, q.vy, q.vz = vx + c.rx * s, vy + c.ry * s, vz + up + 0.25
        q.age, q.life, q.size, q.a, q.c, q.n = 0.0, life, size, a, dark, "lick"
    end
    local function daylight()                                                    -- smoke isn't lit by the game: at night it has to be darker by itself
        if B.now - asked < 10.0 then return end
        asked = B.now
        local h = first("clock") and game("CLOCK::GET_CLOCK_HOURS", "->i32")
        if h then bright = 1.0 - 0.55 * math.max(smooth((h - 18.0) / 2.5), 1.0 - smooth((h - 5.0) / 2.0)) end
    end
    local function trail(dt, speed, vx, vy, vz)
        for i = 1, #puffs do
            local q = puffs[i]
            if q.age < q.life then
                q.age = q.age + dt
                local slow = math.exp(-1.6 * dt)
                q.vx, q.vy, q.vz = q.vx * slow, q.vy * slow, q.vz * slow
                q.x, q.y, q.z = q.x + q.vx * dt, q.y + q.vy * dt, q.z + q.vz * dt
            end
        end
        for i = 1, #sparks do
            local q = sparks[i]
            if q.age < q.life then
                q.age = q.age + dt
                q.vz = q.vz - 9.0 * dt
                q.x, q.y, q.z = q.x + q.vx * dt, q.y + q.vy * dt, q.z + q.vz * dt
            end
        end
        -- the new ones last: they start at the nozzle in this frame. Moved at once they would be a frame ahead of the car, 2 metres at full speed
        if r.power > 0.3 and c.ok then
            since = since + dt
            if S.SMOKE > 0.0 and since > 0.05 then
                since = 0.0
                -- the car leaves it behind: it only keeps a little of the car's speed and is blown out to the back
                puff(-S.LENGTH * rnd(0.80, 1.05), 1.1, rnd(0.45, 0.75), rnd(0.45, 0.80), 0.085 * S.SMOKE, 0.66, vx * 0.35 - c.fx * 4.0, vy * 0.35 - c.fy * 4.0, 0.0)
            end
            if S.SPARKS > 0.0 and rnd(0.0, 1.0) < 9.0 * dt * S.SPARKS then
                s_at = s_at % #sparks + 1
                local q = sparks[s_at]
                local back, s, up = rnd(9.0, 17.0), rnd(-2.2, 2.2), rnd(-0.8, 2.4)
                q.x, q.y, q.z = spot(0.0, -0.3, 0.0)
                q.vx, q.vy, q.vz = vx - c.fx * back + c.rx * s, vy - c.fy * back + c.ry * s, vz - c.fz * back + up
                q.age, q.life = 0.0, rnd(0.18, 0.42)
            end
        end
    end
    local function show_trail()
        for i = 1, #puffs do
            local q = puffs[i]
            if q.age < q.life then
                local t = q.age / q.life
                local u, v, w = see(q.x, q.y, q.z + 0.25 * t)
                local size = q.size * (1.0 + 2.2 * math.sqrt(t))
                if u and u > -0.5 and u < 1.5 and v > -0.5 and v < 1.5 then
                    local dx, dy, dz = q.x - c.x, q.y - c.y, q.z - c.z
                    local a = q.a * clamp(t / 0.10, 0.0, 1.0) * (1.0 - t) ^ 1.4 * smooth((w - 1.5) / 2.5)
                    if c.ok then a = a * past_car(dx * c.rx + dy * c.ry + dz * c.rz, dx * c.fx + dy * c.fy + dz * c.fz, dx * c.ux + dy * c.uy + dz * c.uz) end
                    local s, warm_ = eye.k / w * size, r.power * math.exp(-q.age / 0.12)     -- fresh out of the flame it still has its colour
                    if a > 0.006 then add(q.n, u, v, s, s, (q.c + 0.16 * warm_) * bright, (q.c + 0.05 * warm_) * bright, q.c * (1.0 - 0.1 * warm_) * bright, a) end
                end
            end
        end
    end
    local function show_sparks()
        for i = 1, #sparks do
            local q = sparks[i]
            if q.age > 0.0 and q.age < q.life then
                -- its tail is drawn against the car, not against the road, or at speed it would be a line across the whole picture
                local u, v = see(q.x, q.y, q.z)
                local u2, v2 = see(q.x + c.fx * 0.35, q.y + c.fy * 0.35, q.z + c.fz * 0.35 - q.vz * 0.02)
                if u and u2 and math.abs(u - 0.5) + math.abs(v - 0.5) < 1.5 then
                    local dx, dy, dz = q.x - c.x, q.y - c.y, q.z - c.z
                    local k = 1.0 - q.age / q.life
                    local a = 0.8 * k * past_car(dx * c.rx + dy * c.ry + dz * c.rz, dx * c.fx + dy * c.fy + dz * c.fz, dx * c.ux + dy * c.uy + dz * c.uz)
                    if a > 0.02 then add("spark", u, v, u2, v2, 1.0, 0.72 + 0.20 * k, 0.45 + 0.35 * k * k, 0.6 * a) end
                end
            end
        end
    end

    -- ===== the push =====
    local function braking()
        return (input.pad_axis and (input.pad_axis("LT") or 0.0) or 0.0) > 0.3 or input.is_down("S") or input.is_down("SPACE") or input.pad_is_down("A")
    end
    local function push(car, gdt, vx, vy, vz, speed, nitro)
        if S.PUSH <= 0.0 and S.SHOVE <= 0.0 or gdt <= 0.0 or c.uz < 0.35 or braking() then return end
        local ground = first("wheels") and game("VEHICLE::IS_VEHICLE_ON_ALL_WHEELS", "h->b", car)
        r.air = ground == true and 0.0 or r.air + gdt
        if r.air > S.AIR then return end
        local a = S.PUSH + (S.SHOVE - S.PUSH) * (1.0 - smooth((r.t - S.SHOVE_FOR * 0.5) / math.max(0.05, S.SHOVE_FOR)))
        a = a * math.min(1.0, r.power * 1.2) * (nitro and S.WITH_NITRO or 1.0) * clamp((S.TOP - speed) / (0.2 * S.TOP), 0.0, 1.0)
        local fz = r.air > 0.0 and 0.0 or c.fz                                   -- off the ground only level, so it can't climb or dive
        if r.air > 0.15 then a = a * 0.5 end                                     -- and soon less
        if a <= 0.01 then return end
        if first("push") then
            -- more speed the way the nose points, all else as it was: nothing turns or tips the car, and the wheels go on steering
            game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", car, vx + c.fx * a * gdt, vy + c.fy * a * gdt, vz + fz * a * gdt)
            told.pushed = told.pushed + a * gdt
        end
    end

    -- ===== on and off =====
    local function light_it(car, speed, nitro)
        r.on, r.t, r.air, r.bent = true, 0.0, 0.0, false
        told.from, told.most, told.nitro, told.pushed, told.work, told.draw = speed, speed, nitro, 0.0, 0.0, 0.0
        one("ignite.wav", 1.0)
        if S.SHAKE > 0.0 and first("jolt") then game("CAMERA::SHAKE_GAMEPLAY_CAM", "u32,f32->", vise.joaat("JOLT_SHAKE"), S.SHAKE) end
        if S.SMOKE > 0.0 and c.ok then for i = 1, 7 do puff(-1.6 - 0.35 * i, 0.9, rnd(0.45, 0.7), rnd(0.5, 0.8), 0.10 * S.SMOKE, 0.60, 0.0, 0.0, 0.0) end end
        if not told.nozzle and c.ok and first("bone") then                        -- once: is the nozzle where the car's file says?
            told.nozzle = true
            local i = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", car, vise.joaat("afterburner"))
            local x, y, z = nil, nil, nil
            if i and i >= 0 then x, y, z = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", car, i) end
            if x then
                local ax, ay, az = spot(0.0, 0.226, 0.04)
                log(string.format("booster: the nozzle is %.2f m from where the car's own joint says", math.sqrt((x - ax) ^ 2 + (y - ay) ^ 2 + (z - az) ^ 2)))
            else log("booster: the car has no joint \"afterburner\", the measured spot is used") end
        end
    end
    local function out(speed, why)
        if not r.on then return end
        r.on = false
        log(string.format("booster: %.1f s, %.0f > %.0f m/s (most %.0f), pushed %.0f, the game's nitrous: %s, places off by %.1f %%, %.2f ms and %.2f ms to draw%s", r.t, told.from, speed, told.most, told.pushed, told.nitro and "yes" or "no", eye.off * 100.0, told.work * 1000.0, told.draw * 1000.0, why and ", " .. why or ""))
        if not why then one("out.wav", 0.8); if c.ok and S.SMOKE > 0.0 then for i = 1, 3 do puff(-0.4 * i, 0.6, 0.35, 1.0, 0.11 * S.SMOKE, 0.45, 0.0, 0.0, 0.3) end end end
    end
    local function nothing()                                                     -- all of it gone, at once
        r.on, r.power, r.t, r.heat, shown = false, 0.0, 0.0, 0.0, 0
        for _, q in ipairs(puffs) do q.age = q.life end
        for _, q in ipairs(sparks) do q.age = q.life end
        if snd.ok then hush() end
    end

    local M, idle, sp = {}, true, 0.0
    function M.step()
        local car = B.car
        if snd.ok and snd.ready < 2 and (car or B.near) then warm() end
        if not car or not B.driving or B.busy then                              -- out of it, or on his way out
            if r.on or r.power > 0.0 then out(sp, "he isn't driving") end
            if idle then return end
            if not car then r.power, r.heat, c.ok = 0.0, 0.0, false end
            r.power = 0.0
        end
        local start, dt = clock(), clamp(B.dt or 0.025, 0.0, 0.1)
        local want, nitro = false, false
        if car and B.driving and not B.busy then
            nitro = first("nitrous") and game("VEHICLE::IS_NITROUS_ACTIVE", "h->b", car) == true
            want = nitro or input.pad_is_down(S.PAD) or input.is_down(S.KEY)
        end
        if not want and idle then return end                                     -- the usual case: this is all it costs
        idle = false

        -- the game is paused, but scripts still run: its clock stands still
        local now = game("MISC::GET_GAME_TIMER", "->i32")
        if now and now == r.timer then r.still = r.still + dt else r.still = 0.0 end
        r.timer = now
        if r.still > 0.25 then shown = 0; hush(); return end
        local gdt = game("MISC::GET_FRAME_TIME", "->f32")                        -- the game's own seconds: less in slow motion, none in a pause
        if not gdt or gdt ~= gdt or gdt < 0.0 or gdt > 0.2 then gdt = dt end
        if r.still > 0.0 then gdt = 0.0 end

        local vx, vy, vz = 0.0, 0.0, 0.0
        if car and place(car) then
            r.look = r.look - dt
            if r.look <= 0.0 then                                                -- a wreck or a car under water doesn't burn
                r.look = 0.25
                r.well = not (first("dead") and game("ENTITY::IS_ENTITY_DEAD", "h->b", car) == true) and not (first("deep") and (game("ENTITY::GET_ENTITY_SUBMERGED_LEVEL", "h->f32", car) or 0.0) > 0.45)
            end
            local a, b, d = nil, nil, nil
            if first("speed") then a, b, d = game("ENTITY::GET_ENTITY_SPEED_VECTOR", "h,b->v3", car, false) end
            if a then vx, vy, vz = a, b, d else want = false end
            sp = vx * c.fx + vy * c.fy + vz * c.fz
            if want and r.well then
                if not r.on then light_it(car, sp, nitro) end
                r.t = r.t + gdt
                told.most, told.nitro = math.max(told.most, sp), told.nitro or nitro
                r.power = math.min(1.0, r.power + dt / 0.06)
                push(car, gdt, vx, vy, vz, sp, nitro)
            elseif r.on then out(sp, not r.well and "the car is broken or under water" or nil) end
        elseif r.on then out(sp, "no place for it") end
        if not r.on then r.power = math.max(0.0, r.power - dt / 0.22) end
        if snd.ok then voices(dt, start) end
        trail(gdt, sp, vx, vy, vz)

        -- on the screen
        shown, seen = 0, start
        look_from()
        if eye.on then
            daylight()
            if c.ok then
                local dx, dy, dz = ex - c.x, ey - c.y, ez - c.z
                lx, ly, lz = dx * c.rx + dy * c.ry + dz * c.rz, dx * c.fx + dy * c.fy + dz * c.fz, dx * c.ux + dy * c.uy + dz * c.uz
                local u, v = see(c.x, c.y, c.z)
                if u and u > 0.05 and u < 0.95 and v > 0.05 and v < 0.95 then    -- does it fit what the game says?
                    local gu, gv = ask(c.x, c.y, c.z)
                    if gu then eye.off = math.max(math.abs(gu - u), math.abs(gv - v)) end
                end
            end
            show_trail()
            if c.ok then flame(gdt, sp); show_sparks() end
        end
        local live = r.on or r.power > 0.0 or r.heat * S.GLOW > 0.12 and c.ok and car ~= nil or #snd.roar > 0
        for i = 1, #puffs do live = live or puffs[i].age < puffs[i].life end
        if not live then idle, shown = true, 0 end
        told.work = math.max(told.work, clock() - start)
    end

    -- ===== drawing: no game calls in here =====
    -- soft pictures held ready by the mod tool: a ball of light made here, the smoke is the one of the Batman script
    local pics, made, tries = {}, 0, 0
    local part = nil                                                             -- the picture that is being made: a few rows a frame, the mod tool stops a script that does too much at once
    local function canvas(n, dot)                                                -- false: not finished yet
        if not part then part = { y = 0, b = buffer.create(n * n * 4) } end
        local b, from = part.b, part.y
        part.y = math.min(n, from + 4)
        for y = from, part.y - 1 do for x = 0, n - 1 do
            local l, a = dot(x, y)
            buffer.writeu32(b, (y * n + x) * 4, math.floor(clamp(l, 0.0, 1.0) * 255.0 + 0.5) * 65793 + math.floor(clamp(a, 0.0, 1.0) * 255.0 + 0.5) * 16777216)
        end end
        if part.y < n then return false end
        part = nil
        local id = ui.canvas_create(n, n)
        if not id then return nil end
        if ui.canvas_update(id, b) == true then return id end
        ui.canvas_destroy(id)
        return nil
    end
    local function prepare()                                                     -- a piece of one a frame, long before he lights it
        made = made + 1
        if made == 1 then
            local id = canvas(64, function(x, y)
                local d = math.sqrt((x - 31.5) ^ 2 + (y - 31.5) ^ 2) / 32.0
                return 1.0, d < 1.0 and (1.0 - d * d) ^ 3 or 0.0                    -- nothing at all at its edge
            end)
            if id == false then made = made - 1; return end
            pics.glow = id
        elseif made == 2 then
            local id = canvas(64, function(x, y)
                local d = (math.sqrt((x - 31.5) ^ 2 + (y - 31.5) ^ 2) / 32.0 - 0.74) / 0.24
                return 1.0, d > -1.0 and d < 1.0 and (1.0 - d * d) ^ 2 or 0.0
            end)
            if id == false then made = made - 1; return end
            pics.ring = id
        else
            local fine, all = pcall(require, "batman_fight_smoke")
            local of = nil
            if fine and type(all) == "table" and all.list then for _, q in ipairs(all.list) do if q.name == "smoke_1" then of = q end end end
            if of then
                local n = all.size
                local function step(s, i) local v = string.byte(s, i); return (v > 92 and v - 36 or v - 35) / 63.0 end
                local id = canvas(n, function(x, y) return step(of.l, (y // 2) * (n // 2) + x // 2 + 1), step(of.a, y * n + x + 1) end)
                if id == false then made = made - 1; return end
                pics.lick = id
            end
        end
        if made == 3 then log("booster: ready, " .. (pics.glow and "flame" or "NO FLAME PICTURE") .. (pics.ring and pics.lick and ", ring and smoke" or ", NOT ALL PICTURES") .. ". " .. S.PAD .. " or " .. S.KEY .. ", or the game's nitrous") end
    end
    function M.draw(w, h)
        if not ui.canvas_create then return end
        if made < 3 then if B.car or B.near then prepare() end return end
        if shown == 0 or clock() - seen > 0.35 then return end
        local start = clock()
        for i = 1, shown do
            local e = list[i]
            if e.kind == "spark" then
                local thick = math.max(1.2, h / 700)
                ui.draw_line(e.u * w, e.v * h, e.s * w, e.t * h, 1.0, 0.66, 0.40, 0.08 * e.a, thick * 3.0)
                ui.draw_line(e.u * w, e.v * h, e.s * w, e.t * h, e.r, e.g, e.b, e.a, thick)
            else
                local id = pics[e.kind] or e.kind == "lick" and pics.glow
                if id then
                    local x, y = e.s * h, e.t * h
                    if ui.canvas_draw(id, e.u * w - x * 0.5, e.v * h - y * 0.5, x, y, e.r, e.g, e.b, e.a) ~= true and e.kind == "glow" and tries < 3 then
                        tries, made, pics.glow = tries + 1, 0, nil                -- the mod tool lost it: make them again
                        return
                    end
                end
            end
        end
        told.draw = math.max(told.draw, clock() - start)
    end
    function M.off(reason)
        if r.on then out(sp, tostring(reason or "off")) end
        nothing()
        idle, c.ok = true, false
    end
    M.burning = function() return r.power > 0.0 end                               -- for the other parts
    M.look, M.sparks, M.nozzle = r, sparks, c                                     -- for the tests
    return M
end

return P
