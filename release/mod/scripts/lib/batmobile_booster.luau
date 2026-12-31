-- The jet at the back: a real flame out of models (dk_jt*, in mods\stream\batman_gadgets\addon), hung on the car's exhaust joint, its light, the push and the sound.
-- One smooth value drives all of it: 0 = off, a dark red glow when the engine idles, a small steady flame on the throttle, the full jet on boost.
-- Without the models: the flame painted on the screen (batmobile_jet_drawn.luau). It holds no button back, and leaves nothing behind.

local P = {}

-- ===== change a number here, save, and it reloads while the game runs. 0 switches it off =====
P.set = {
    ON = 1, SIZE = 1.0, SOUND = 1.0,   -- the menu sets these three (jet.on, jet.size, jet.sound)
    PAD = "LS", KEY = "SHIFT",         -- the button: press the left stick, as for the game's nitrous
    SHOVE = 18.0,                      -- the push at the start, metres per second more in each second ...
    SHOVE_FOR = 0.45,                  -- ... for so long, then it goes over into
    PUSH = 9.0,                        -- the steady push
    WITH_NITRO = 0.6,                  -- so much of it while the game's own nitrous pushes too
    TOP = 100.0,                       -- metres per second (360 km/h). Faster than that it adds nothing, and it never slows him down
    AIR = 0.8,                         -- seconds it still pushes with the wheels off the ground
    IDLE = 0.12, THROTTLE = 0.38,      -- how far the jet is up at idle and with the throttle down. Boost is 1
    BRIGHT = 1.0,                      -- how bright the models are. The hour and the weather are already taken care of
    LIGHT = 1.0, SHAKE = 0.22, VOLUME = 0.8,
    MODELS = 1,                        -- 0: always the painted flame
}
local NOZZLE, JOINT = { 0.0, -3.30, -0.14 }, "afterburner"          -- the first Batmobile's, if the car's entry says nothing else
local DIR = "batmobile_booster/"
local TAU = 2.0 * math.pi

function P.new(B)
    local S, game, first, log, clock = P.set, B.game, B.first, B.log, B.clock
    local AUDIO, input = vise.audio, vise.input
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end

    -- level: how far the jet is up, speed: how quickly that changes. heat: the nozzle, slower. power: the push
    local r = { on = false, level = 0.0, speed = 0.0, heat = 0.0, power = 0.0, t = 0.0, burst = 0.0, air = 0.0, look = 0.0, well = true, engine = true, timer = nil, still = 0.0, wave = 0.0 }
    local told = { from = 0.0, most = 0.0, nitro = false, pushed = 0.0, work = 0.0 }
    local c = { ok = false }                                                     -- the car in this frame: the nozzle, and the car's ahead, right and up
    local nx, ny, nz, joint, nozzle = NOZZLE[1], NOZZLE[2], NOZZLE[3], JOINT, "1"
    -- Both cars burn the same models; only the turbine is made for each nozzle ("1", "2"). Each model is there four times, for sun (s), cloud (c), dusk (d) and night (n):
    -- a flame that can be seen in the sun would blind him in the dark. In between the see-through does the rest
    local STEPS, STEP = { "s", "c", "d", "n" }, { s = 1.0, c = 0.0894, d = 0.0080, n = 0.00071 }
    local SKY = {}
    for much, names in pairs({ [0.5] = "clouds mixed mixed_cool mixed_heavy haze haze_cool veryhaze misty", [0.18] = "overcast overcast_light overcast_bright overcast_bright_cool fog foggy seafog drizzle patchymist shower_clear shower_thin",
        [0.08] = "overcastdark shower shower_mixed shower_mixedh shower_thick heavyshowera heavyshowerb rain convection sandstorm veryfoggy", [0.05] = "thunder_storm thunderstorm thunder thunder_thick thunder_lightning heavyrain tropical_storm hurricane" }) do
        for n in string.gmatch(names, "%S+") do
            SKY[vise.joaat(n)] = much
            for season in string.gmatch("- _w _sp _su _au", "%S+") do SKY[vise.joaat("am_" .. n .. (season == "-" and "" or season))] = much end
        end
    end
    local sun = { at = -99.0, step = nil, goal = 0.55, much = 0.55, none = {}, wait = 0.0 }
    local function miss(k, step) local q = k / STEP[step]; return math.abs(math.log(q / clamp(q, 0.35, 1.0))) end
    local function daylight(dt)
        sun.much = sun.much + (sun.goal - sun.much) * (1.0 - math.exp(-dt / 1.5))
        if B.now - sun.at < 5.0 then return end
        sun.at = B.now
        local h = first("clock") and game("CLOCK::GET_CLOCK_HOURS", "->i32")
        local m = h and game("CLOCK::GET_CLOCK_MINUTES", "->i32")
        local k = 0.00039                                                        -- night, also when the game doesn't say what time it is
        if h then
            h = h + (m or 30) / 60.0
            local up = math.sin(math.pi * (h - 6.75) / 13.0)                     -- the sun is up from 6:45 to 19:45
            local light = h > 6.75 and h < 19.75 and 1.0e5 * math.max(up, 0.0) ^ 1.2 + 400.0 or 400.0 * 10.0 ^ (-(h < 6.75 and 6.75 - h or h - 19.75) / 0.22)
            if first("sky") then
                local a, b = game("MISC::GET_PREV_WEATHER_TYPE_HASH_NAME", "->u32"), game("MISC::GET_NEXT_WEATHER_TYPE_HASH_NAME", "->u32")
                light = light * math.sqrt((SKY[a or 0] or 1.0) * (SKY[b or a or 0] or 1.0))
            end
            k = math.max(k, (light / 1.0e5) ^ 0.8)
        end
        local best = sun.step
        for _, s in ipairs(STEPS) do if not sun.none[s] and (not best or miss(k, s) + 0.15 < miss(k, best)) then best = s end end
        sun.step, sun.k = best or "n", k
    end
    local function name_of(step, short) return "dk_jt" .. step .. (string.sub(short, 1, 5) == "heart" and nozzle or "") .. "_" .. short end
    local function kind()
        local n = B.kind and B.kind.nozzle
        nx, ny, nz, joint, nozzle = NOZZLE[1], NOZZLE[2], NOZZLE[3], JOINT, "1"
        if type(n) == "table" then
            nx, ny, nz = n.x or n[1] or nx, n.y or n[2] or ny, n.z or n[3] or nz
            joint = n.joint or joint
            if n.wide and n.wide ~= 0 then nozzle = "2" end                      -- the shallow nozzle (the second Batmobile)
        end
    end

    -- ===== what the menu says =====
    local function set(m)
        if type(m) ~= "table" then return end
        local v = m.value
        if v == true then v = 1 elseif v == false then v = 0 end
        if type(v) ~= "number" or v ~= v then return end
        if m.key == "jet.on" then S.ON = v elseif m.key == "jet.size" then S.SIZE = clamp(v, 0.5, 1.5) elseif m.key == "jet.sound" then S.SOUND = clamp(v, 0.0, 1.0) end
    end
    if vise.events and vise.events.on then pcall(vise.events.on, "batman:set", set) end

    -- ===== sounds =====
    -- all in the middle and as loud as they are told to be: the distance is used as the volume knob, as in the Batman script.
    -- Two that go on all the time, a low one for idle and throttle and the roar for the boost, and between them it goes over smoothly
    local HOW = { near = 1.0, far = 4000.0, volume = 1.0 }
    local snd = { ok = AUDIO ~= nil and AUDIO.play_at ~= nil and AUDIO.move ~= nil and S.VOLUME > 0.0, ready = 0, one = nil,
        loops = { { file = DIR .. "hum.wav", seconds = 5.0, mix = 0.7, level = 0.0, again = 0.0, list = {} }, { file = DIR .. "roar.wav", seconds = 5.0, mix = 0.7, level = 0.0, again = 0.0, list = {} } } }
    local function play(file, volume, gain)
        if not snd.ok then return nil end
        HOW.volume = math.min(volume, 4.0)
        local fine, id = pcall(AUDIO.play_at, file, 0.0, 1.0 / clamp(gain, 0.0008, 1.0), 0.0, HOW)
        if fine and id then return id end
        if snd.told ~= file then snd.told = file; log("jet: can't play " .. file .. (fine and "" or ": " .. string.sub(tostring(id), 1, 100))) end
        return nil
    end
    local function gain(id, much) return AUDIO.move(id, 0.0, 1.0 / clamp(much, 0.0008, 1.0), 0.0) end
    local function hush()
        for _, l in ipairs(snd.loops) do for i = #l.list, 1, -1 do AUDIO.stop(l.list[i].id); l.list[i] = nil end; l.level = 0.0 end
        if snd.one then AUDIO.stop(snd.one); snd.one = nil end
    end
    local function warm()                                                        -- read from the disk while he is still walking up to it: no hitch when he lights it
        snd.ready = snd.ready + 1
        if snd.ready == 1 then
            pcall(AUDIO.listener, 0.0, 0.0, 0.0, 0.0)
            snd.test = {}
            for i, f in ipairs({ "ignite.wav", "roar.wav", "hum.wav", "out.wav" }) do snd.test[i] = play(DIR .. f, 0.0001, 0.0) or false end
        elseif snd.test then
            for _, id in ipairs(snd.test) do if id then AUDIO.stop(id) end end
            snd.test = nil
        end
    end
    local function one(file, volume)
        if snd.one then AUDIO.stop(snd.one); snd.one = nil end
        if S.SOUND > 0.0 then snd.one = play(DIR .. file, volume * S.VOLUME * S.SOUND, 1.0) end
    end
    local function loop(l, want, dt, now)                                        -- its end runs into its own next start
        l.level = l.level + clamp(want - l.level, -dt / 0.30, dt / 0.16)
        local list = l.list
        if l.level <= 0.001 then
            for i = #list, 1, -1 do AUDIO.stop(list[i].id); list[i] = nil end
            return
        end
        for i = #list, 1, -1 do
            local v = list[i]
            local t = now - v.start
            local fade = (v.first and 1.0 or math.sin(clamp(t / l.mix, 0.0, 1.0) * math.pi / 2)) * math.cos(clamp((t - (l.seconds - l.mix)) / l.mix, 0.0, 1.0) * math.pi / 2)
            if t > l.seconds or not gain(v.id, l.level * fade) then table.remove(list, i) end
        end
        local last = list[#list]
        if #list < 2 and (not last or now - last.start > l.seconds - l.mix) and now > l.again then
            local id = play(l.file, S.VOLUME, 0.0)
            if id then list[#list + 1] = { id = id, start = now, first = last == nil } else l.again = now + 3.0 end
        end
    end

    -- ===== where the nozzle is =====
    local OFF = "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS"
    local function place(car)
        c.ok = false
        if not first("offset") then return false end
        local x, y, z = game(OFF, "h,v3->v3", car, nx, ny, nz)
        local bx, by, bz = game(OFF, "h,v3->v3", car, nx, ny + 1.0, nz)
        local ux, uy, uz = game(OFF, "h,v3->v3", car, nx, ny, nz + 1.0)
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
    local function seen(x, y, z)                                                 -- a place in the world, in the car's own metres from the nozzle
        x, y, z = x - c.x, y - c.y, z - c.z
        return x * c.rx + y * c.ry + z * c.rz, x * c.fx + y * c.fy + z * c.fz, x * c.ux + y * c.uy + z * c.uz
    end

    -- ===== the models =====
    -- a: how strong it is now, 0 to 1. y: how far it is pushed out (+ = still inside the car, whose body hides it). roll: turned round its own middle
    local NAMES = { "heart", "heart_hot", "small", "core", "cone_a", "cone_b", "tail_a", "tail_b", "tail_c" }
    local parts, by = {}, {}
    for i, n in ipairs(NAMES) do parts[i] = { short = n, name = "", state = "none", a = 0.0, y = 0.0, roll = 0.0, alpha = -1 }; by[n] = parts[i] end
    local new = { on = false, i = 1, parts = {} }                                -- the next step, made while the old one still burns
    local all = { state = S.MODELS ~= 0 and "off" or "spare", car = nil, t = 0.0, look = 0.0, i = 1, unused = 0.0, tries = 0 }
    local spare = nil                                                            -- the painted flame
    local function painted(why)
        if all.state == "spare" then return end
        all.state = "spare"
        log("jet: the painted flame is used, " .. why)
    end
    local HANG = "ENTITY::ATTACH_ENTITY_TO_ENTITY"
    local function near(p, x, y, z, radius)
        for i = 1, 2 do
            local h = game("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, radius, p.model, 0, i == 1)
            if type(h) == "string" and B.there(h) and string.upper(tostring(game("ENTITY::GET_ENTITY_MODEL", "h->u64", h))) == string.upper(tostring(p.model)) then return h end
        end
        return nil
    end
    -- a handle still looks good when the thing is gone, so the game is asked. Nothing is done with a thing that isn't there
    local function here(h) return B.there(h) and game("ENTITY::DOES_ENTITY_EXIST", "h->b", h) ~= false end
    local function wipe(h)                                                       -- off the car and away. true: it is gone
        if not here(h) then return true end
        game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
        game("ENTITY::DETACH_ENTITY", "h,b,b->", h, false, false)
        game("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
        return not here(h)
    end
    local waste, late, sweep = {}, {}, 0.0                                       -- what didn't go at once is asked to go again, five times a second. late: still on its way when it was given up
    local function clear()
        for _, p in ipairs(parts) do
            if p.h and not wipe(p.h) then waste[#waste + 1] = { h = p.h, n = 0 } end
            if p.state == "asked" then late[#late + 1] = { p = p, model = p.model, x = p.x, y = p.y0, z = p.z, t = 60.0 } end      -- looked for later, and taken away
            p.h, p.state, p.alpha, p.shown = nil, "none", -1, false
        end
        for _, p in ipairs(new.parts) do
            if p.h and not wipe(p.h) then waste[#waste + 1] = { h = p.h, n = 0 } end
            if p.state == "asked" then late[#late + 1] = { p = p, model = p.model, x = p.x, y = p.y0, z = p.z, t = 60.0 } end
        end
        new.on, new.parts = false, {}
        if all.state ~= "spare" then all.state = "off" end
        all.car, all.checked, all.step = nil, false, nil
    end
    local function tidy(dt)
        if #waste == 0 and #late == 0 then return end
        sweep = sweep - dt
        if sweep > 0.0 then return end
        sweep = 0.2
        for i = #waste, 1, -1 do
            local w = waste[i]
            w.n = w.n + 1
            if wipe(w.h) or w.n > 50 then table.remove(waste, i) end
        end
        for i = #late, 1, -1 do
            local l = late[i]
            l.t = l.t - 0.2
            local h = near(l, l.x, l.y, l.z, l.r or 2.0)
            if h and h ~= l.p.h then                                             -- the one that is used now can have been made at the same place: that one stays
                if not wipe(h) then waste[#waste + 1] = { h = h, n = 0 } end
                table.remove(late, i)
            elseif l.t <= 0.0 then table.remove(late, i) end
        end
    end
    local function hang(p, car)
        game(HANG, "h,h,i32,v3,v3,b,b,b,b,i32->", p.h, car, all.joint, all.x, all.y + p.y, all.z, 0.0, p.roll, 0.0, false, false, false, false, 2)
    end
    -- which joint, and where the nozzle is seen from it. Never with a joint that isn't there: that can close the game
    local function anchor(car)
        for _, n in ipairs({ joint, JOINT, "chassis" }) do
            if n ~= all.bad then
                local i = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", car, vise.joaat(n))
                local x, y, z = nil, nil, nil
                if type(i) == "number" and i >= 0 then x, y, z = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", car, i) end
                if x and not (x == 0.0 and y == 0.0) then
                    x, y, z = seen(x, y, z)
                    if math.abs(x) + math.abs(y) + math.abs(z) < 12.0 then all.joint, all.name, all.x, all.y, all.z = i, n, -x, -y, -z; return true end
                end
            end
        end
        return false
    end
    -- one model: asked for deep under the car, found, and made dark. "there", "wait", "none" (the game makes none), "late"
    local function build(p, dt)
        local x, y, z = c.x, c.y + 3.0, c.z - 60.0
        if p.state == "none" then
            if not p.swept then                                                  -- one left from before the script was read again
                p.swept = true
                for _ = 1, 4 do local h = near(p, c.x, c.y, c.z, 4000.0); if not h then break end; wipe(h) end
                return "wait"
            end
            local took = game("VISE::_CREATE_OBJECT", "u64,v3,b->i32", p.model, x, y, z, false)
            if took == nil or took == 0 then return "none" end
            p.state, p.x, p.y0, p.z, p.t = "asked", x, y, z, 0.0
        elseif p.state == "asked" then
            p.t = p.t + dt
            local h = near(p, p.x, p.y0, p.z, 1.0) or p.t > 1.0 and near(p, p.x, p.y0, p.z, 300.0) or nil
            if h then
                p.h, p.state, p.alpha, p.shown = h, "up", 0, false
                game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
                game("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
                game("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 0, false)
                game("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 400)
                return "there"
            elseif p.t > 10.0 then return "late" end
        end
        return "wait"
    end
    -- made one after the other, then hung on the car, dark
    local function make(car, dt)
        all.t = all.t + dt
        if all.state == "off" then
            if not vise.mm3_64 or not first("jet_make") then painted("models can't be made here"); return end
            for _, p in ipairs(parts) do
                local n = name_of(sun.step, p.short)
                if p.name ~= n then p.name, p.swept, p.model = n, false, vise.mm3_64(n) end
                if game("STREAMING::IS_MODEL_VALID", "u64->b", p.model) ~= true then painted("the game doesn't know " .. p.name .. " (new models are only read when the game starts)"); return end
            end
            all.step, sun.much = sun.step, sun.goal
            if not anchor(car) then painted("the car has no joint for it"); return end
            all.state, all.car, all.t, all.i, all.made = "making", car, 0.0, 1, clock()
        end
        if all.state ~= "making" then return end
        local p = parts[all.i]
        if not p then
            if not first("jet_hang") then clear(); painted("hanging them on the car closed the game before"); return end
            for _, q in ipairs(parts) do if here(q.h) then hang(q, car) end end
            for _, q in ipairs(parts) do late[#late + 1] = { p = q, model = q.model, x = q.x, y = q.y0, z = q.z, t = 1.0, r = 45.0 } end      -- none may be left down there, e.g. one the script had asked for before it was read again
            all.state, all.t, all.lost = "up", 0.0, false
            log(string.format("jet: %d models made in %.1f s, hung on joint %d (%s), step %s", #parts, clock() - all.made, all.joint, all.name, all.step))
            return
        end
        local how = build(p, dt)
        if how == "there" then all.i = all.i + 1
        elseif how == "none" then
            all.tries = all.tries + 1
            if all.tries > 40 then clear(); painted("the game makes no models") end
        elseif how == "late" then clear(); painted(p.name .. " never came") end
    end
    -- the light has changed: the next step is made in the dark while the old one burns on, then they change places in one frame. Not in the middle of a boost
    local function renew(car, dt)
        if not new.on then
            if sun.step == all.step then return end
            new.parts = {}
            for i, p in ipairs(parts) do
                local n = name_of(sun.step, p.short)
                new.parts[i] = { short = p.short, name = n, model = vise.mm3_64(n), state = "none", alpha = -1 }
                if game("STREAMING::IS_MODEL_VALID", "u64->b", new.parts[i].model) ~= true then
                    sun.none[sun.step], new.parts, sun.step = true, {}, all.step
                    log("jet: the game doesn't know " .. n .. ", so it stays as bright as it is")
                    return
                end
            end
            new.on, new.i, new.step, new.wait, new.tries = true, 1, sun.step, 0.0, 0
        end
        local p = new.parts[new.i]
        if p then
            local how = build(p, dt)
            if how == "there" then new.i = new.i + 1
            elseif how == "late" or how == "none" then
                new.tries = new.tries + 1
                if how == "late" or new.tries > 40 then
                    for _, q in ipairs(new.parts) do
                        if q.h and not wipe(q.h) then waste[#waste + 1] = { h = q.h, n = 0 } end
                        if q.state == "asked" then late[#late + 1] = { p = q, model = q.model, x = q.x, y = q.y0, z = q.z, t = 60.0 } end
                    end
                    sun.none[new.step], new.on, new.parts, sun.step = true, false, {}, all.step
                    log("jet: the next step didn't come, so it stays as bright as it is")
                end
            end
            return
        end
        new.wait = new.wait + dt
        if r.level > 0.45 and new.wait < 20.0 then return end
        for i, q in ipairs(new.parts) do
            local o = parts[i]
            if here(q.h) then
                if o.h and not wipe(o.h) then waste[#waste + 1] = { h = o.h, n = 0 } end
                o.h, o.name, o.model, o.x, o.y0, o.z, o.alpha, o.shown, o.swept = q.h, q.name, q.model, q.x, q.y0, q.z, 0, false, true
            end
        end
        all.step, new.on, new.parts, sun.much = new.step, false, {}, clamp((sun.k or 0.00039) / STEP[new.step], 0.35, 1.0)
        log("jet: the light has changed, step " .. all.step)
    end
    local function show(p, car, bright)
        local a = math.floor(clamp(p.a * bright, 0.0, 1.0) * 255.0 + 0.5)
        if a <= 0 then
            if p.shown then p.shown = false; if here(p.h) then game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.h, false) end end
            return
        end
        if not here(p.h) then all.lost = true; return end
        hang(p, car)
        if a ~= p.alpha then p.alpha = a; game("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", p.h, a, false) end
        if not p.shown then p.shown = true; game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.h, true) end
    end
    -- does it hang where the nozzle is, and does it point straight back? Looked at once, when he stands or drives slowly
    local function check(speed)
        if all.checked or all.t < 0.4 or math.abs(speed) > 1.5 or not c.ok then return end
        all.checked = true
        local h = by.core.h
        if not here(h) then return end
        hang(by.core, all.car)
        local x, y, z = game(OFF, "h,v3->v3", h, 0.0, -by.core.y, 0.0)
        local u, v, w = game(OFF, "h,v3->v3", h, 0.0, 1.0 - by.core.y, 0.0)
        if not x or not u then return end
        x, y, z = seen(x, y, z)
        u, v, w = seen(u, v, w)
        local off, turned = math.sqrt(x * x + y * y + z * z), math.deg(math.acos(clamp(v - y, -1.0, 1.0)))
        log(string.format("jet: it hangs %.0f cm from the nozzle and points %.0f degrees off", off * 100.0, turned))
        if off > 0.25 or turned > 8.0 then
            if all.bad then clear(); painted("it doesn't hang where it should")
            else all.bad = all.name; if not anchor(all.car) then clear(); painted("it doesn't hang where it should") end; all.checked = false; all.t = 0.0 end
        end
    end
    -- one value, all the rest follows from it: nothing here jumps, whatever the level does
    local function shape(dt)
        local L, t = r.level, r.wave
        local size = S.SIZE
        local full = smooth((L - 0.42) / 0.40)
        local small = smooth((L - 0.135) / 0.16) * (1.0 - 0.75 * full)            -- nothing of it at idle: then only the nozzle glows
        local long = math.min(1.0, size)
        local out = smooth((L - 0.35) / 0.65) * (0.35 + 0.65 * long)             -- 1: all of it is outside
        local strong = 0.80 + 0.20 * size + 0.25 * r.burst
        local function beat(a, b) return 1.0 + 0.05 * math.sin(t * a) + 0.04 * math.sin(t * b + 1.0) end
        local ember = 0.86 + 0.09 * math.sin(t * 1.7) + 0.05 * math.sin(t * 4.3 + 2.0)      -- it flickers slowly, like embers
        by.heart.a, by.heart.y, by.heart.roll = 0.95 * ember * smooth(r.heat / 0.12) * (1.0 - 0.6 * smooth((r.heat - 0.4) / 0.5)), 0.0, (r.spin or 0.0) % TAU
        by.heart_hot.a, by.heart_hot.y, by.heart_hot.roll = 0.95 * smooth((r.heat - 0.22) / 0.55) * (0.94 + 0.06 * math.sin(t * 2.9 + 1.0)), 0.0, -t * 0.35 % TAU
        by.small.a, by.small.y, by.small.roll = 0.95 * small * beat(41.0, 59.0), 0.10 * (1.0 - smooth((L - 0.10) / 0.30)), t * 2.0 % TAU
        by.core.a, by.core.y, by.core.roll = 0.92 * full * beat(43.0, 67.0) * strong, 4.2 * (1.0 - smooth((L - 0.38) / 0.60) * (0.45 + 0.55 * long)) + 0.03 * math.sin(t * 37.0), t * 1.7 % TAU
        by.cone_a.a, by.cone_a.y, by.cone_a.roll = 0.80 * full * full * beat(31.0, 47.0) * strong, 0.9 * (1.0 - out) * (1.0 - full), t * 3.1 % TAU
        by.cone_b.a, by.cone_b.y, by.cone_b.roll = 0.62 * full * full * beat(37.0, 53.0) * strong, 0.9 * (1.0 - out) * (1.0 - full), -t * 2.3 % TAU
        -- the ragged end runs out to the back all the time: three pieces, one after the other, and together always the same strength
        for i = 1, 3 do
            local p, q = parts[6 + i], (t / 0.45 + i / 3.0) % 1.0
            p.a = 0.95 * full ^ 1.5 * math.sin(math.pi * q) ^ 2 * 0.667 * beat(29.0, 61.0) * strong
            p.y = -(2.9 + 2.5 * q) - 1.6 * math.max(0.0, size - 1.0) + 5.0 * (1.0 - full) + 1.8 * (1.0 - long)
            p.roll = (i * 2.1 + t * 1.3) % TAU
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
    local function light_it(speed, nitro)
        r.on, r.t, r.air, r.burst = true, 0.0, 0.0, 1.0
        told.from, told.most, told.nitro, told.pushed, told.work = speed, speed, nitro, 0.0, 0.0
        one("ignite.wav", 1.0)
        if S.SHAKE > 0.0 and first("jolt") then game("CAMERA::SHAKE_GAMEPLAY_CAM", "u32,f32->", vise.joaat("JOLT_SHAKE"), S.SHAKE) end
    end
    local function out(speed, why)
        if not r.on then return end
        r.on = false
        log(string.format("jet: %.1f s, %.0f > %.0f m/s (most %.0f), pushed %.0f, the game's nitrous: %s, %s, %.2f ms%s", r.t, told.from, speed, told.most, told.pushed, told.nitro and "yes" or "no",
            all.state == "up" and "models" or all.state == "spare" and "painted" or "NO FLAME YET (" .. all.state .. ")", told.work * 1000.0, why and ", " .. why or ""))
        if not why then one("out.wav", 0.8) end
    end

    local M, sp, idle, stepped = {}, 0.0, true, false
    function M.step()
        stepped = true
        local dt = clamp(B.dt or 0.025, 0.0, 0.1)
        tidy(dt)
        local car = B.car
        local near_ = car or B.near
        if snd.ok and snd.ready < 2 and near_ then warm() end
        -- the car it hangs on is gone, or it is another one now
        if near_ and not here(near_) then car, near_ = nil, nil end     -- the main script finds out up to a second later
        if all.car and (not here(all.car) or near_ and near_ ~= all.car) then
            if r.on then out(sp, near_ and "another car" or "the car is gone") end
            clear()
            r.level, r.speed, r.heat, r.power = 0.0, 0.0, 0.0, 0.0
        end
        if not near_ then                                                        -- he is away from it: the nozzle cools down, then all of it goes
            if r.on then out(sp, "he isn't driving") end
            if idle then return end
            all.unused = all.unused + dt
        else all.unused = 0.0 end
        idle = false
        local start = clock()

        -- the game is paused, but scripts still run: its clock stands still
        local now = game("MISC::GET_GAME_TIMER", "->i32")
        if now and now == r.timer then r.still = r.still + dt else r.still = 0.0 end
        r.timer = now
        if r.still > 0.25 then hush(); return end
        local gdt = game("MISC::GET_FRAME_TIME", "->f32")                        -- the game's own seconds: less in slow motion, none in a pause
        if not gdt or gdt ~= gdt or gdt < 0.0 or gdt > 0.2 then gdt = dt end
        if r.still > 0.0 then gdt = 0.0 end

        local at = near_ or all.car
        local driving = car ~= nil and B.driving and not B.busy
        local want, nitro, target = false, false, 0.0
        if S.ON ~= 0 and at and (kind() or true) and place(at) then
            daylight(dt)
            sun.goal = clamp((sun.k or 0.00039) / STEP[all.step or sun.step], 0.35, 1.0)
            if all.state == "off" or all.state == "making" then make(at, dt) elseif all.state == "up" then renew(at, dt) end
            r.look = r.look - dt
            if r.look <= 0.0 then                                                -- a wreck or a car under water doesn't burn
                r.look = 0.25
                r.well = not (first("dead") and game("ENTITY::IS_ENTITY_DEAD", "h->b", at) == true) and not (first("deep") and (game("ENTITY::GET_ENTITY_SUBMERGED_LEVEL", "h->f32", at) or 0.0) > 0.45)
                r.engine = not first("engine") or game("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", at) ~= false
                if all.state == "up" then                                        -- one model after the other: is it still there? (a save was loaded)
                    all.look = all.look % #parts + 1
                    if all.lost or not here(parts[all.look].h) then log("jet: the game took the models away, they are made again"); clear() end
                end
            end
            if driving then
                nitro = first("nitrous") and game("VEHICLE::IS_NITROUS_ACTIVE", "h->b", car) == true
                want = nitro or input.pad_is_down(S.PAD) or input.is_down(S.KEY)
                local vx, vy, vz = nil, nil, nil
                if first("speed") then vx, vy, vz = game("ENTITY::GET_ENTITY_SPEED_VECTOR", "h,b->v3", car, false) end
                if not vx then want = false else sp = vx * c.fx + vy * c.fy + vz * c.fz end
                if want and r.well then
                    if not r.on then light_it(sp, nitro) end
                    r.t = r.t + gdt
                    told.most, told.nitro = math.max(told.most, sp), told.nitro or nitro
                    r.power = math.min(1.0, r.power + dt / 0.06)
                    push(car, gdt, vx, vy, vz, sp, nitro)
                elseif r.on then out(sp, not r.well and "the car is broken or under water" or nil) end
                if r.well and r.engine then
                    local gas = math.max(input.pad_axis and (input.pad_axis("RT") or 0.0) or 0.0, input.is_down("W") and 1.0 or 0.0)
                    target = S.IDLE + (S.THROTTLE - S.IDLE) * clamp(gas, 0.0, 1.0)
                end
                if r.on then target = 1.0 end
            elseif r.on then out(sp, "he isn't driving") end
        elseif r.on then out(sp, S.ON == 0 and "switched off" or "no place for it") end
        if not r.on then r.power = math.max(0.0, r.power - dt / 0.22) end

        -- the level goes after what is wanted like something with weight: it starts softly and arrives softly
        local quick = target > r.level and (target > 0.9 and 13.0 or 7.0) or 6.0
        local steps = math.max(1, math.ceil(gdt / 0.012))
        for _ = 1, steps do
            local h = gdt / steps
            r.speed = r.speed + ((target - r.level) * quick * quick - 2.0 * quick * r.speed) * h
            r.level = clamp(r.level + r.speed * h, 0.0, 1.05)
        end
        if target == 0.0 and r.level < 0.004 then r.level, r.speed = 0.0, 0.0 end
        r.heat = r.heat + (r.level - r.heat) * (1.0 - math.exp(-gdt / (r.level > r.heat and 0.35 or 1.5)))
        if target == 0.0 and r.heat < 0.015 then r.heat = 0.0 end                -- really dark: his screen shows even the faintest glow
        r.burst = r.burst * math.exp(-gdt / 0.16)
        r.wave = r.wave + gdt
        r.spin = ((r.spin or 0.0) + gdt * (0.5 + 5.0 * r.level)) % TAU

        if snd.ok then
            local roar = smooth((r.level - 0.42) / 0.45)
            loop(snd.loops[1], S.SOUND * smooth(r.level / 0.34) * (0.42 - 0.22 * roar), dt, start)
            loop(snd.loops[2], S.SOUND * roar, dt, start)
        end
        if all.state == "up" then
            all.t = all.t + dt
            shape(gdt)
            local much = S.BRIGHT * sun.much
            for _, p in ipairs(parts) do show(p, all.car, much) end
            check(sp)
        end
        if S.LIGHT > 0.0 and r.level > 0.02 and c.ok and first("light") then     -- its light on the road, steady: it only breathes a little
            local L, back = r.level, 0.9 + 2.4 * smooth(r.level)
            game("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", c.x - c.fx * back, c.y - c.fy * back, c.z - c.fz * back + 0.05, 255, math.floor(90.0 + 75.0 * L), math.floor(30.0 + 85.0 * L), 3.0 + 4.5 * L,
                (18.0 + 300.0 * L * L) * S.LIGHT * (1.0 + 0.04 * math.sin(r.wave * 31.0)) * (1.0 + 0.6 * r.burst * L))
        end
        if all.state == "spare" and S.ON ~= 0 then
            if not spare then
                local fine, m = pcall(function() return require("batmobile_jet_drawn").new(setmetatable({ log = function() end }, { __index = B })) end)
                spare = fine and m or {}
                if not fine then log("jet: no painted flame either: " .. string.sub(tostring(m), 1, 120)) end
            end
        end
        if spare and spare.step then if S.ON ~= 0 then spare.step() elseif spare.off then spare.off() end end

        if not near_ and (all.unused > 6.0 or not all.car and all.state ~= "making") then      -- nobody uses it any more
            clear()
            r.level, r.speed, r.heat, idle = 0.0, 0.0, 0.0, true
            hush()
        elseif S.ON == 0 and r.level <= 0.0 and r.heat < 0.01 and all.state ~= "spare" and all.state ~= "off" then clear(); hush() end
        told.work = math.max(told.work, clock() - start)
    end
    function M.draw(w, h) if spare and spare.draw and S.ON ~= 0 then spare.draw(w, h) end end
    function M.off(reason)
        if r.on then out(sp, tostring(reason or "off")) end
        if reason == "he left the car" and all.state == "up" and here(all.car) then       -- it still stands there: the jet goes out and the nozzle cools down, step() does that
            r.power, r.burst = 0.0, 0.0
            return
        end
        clear()
        if spare and spare.off then spare.off(reason) end
        r.on, r.level, r.speed, r.heat, r.power, r.burst = false, 0.0, 0.0, 0.0, 0.0, 0.0
        if snd.ok then hush() end
        idle, c.ok = true, false
    end
    -- The main script only calls step() while he sits in it or stands close by. When he shoots out at speed he is far away at once, and the jet still has to
    -- go out, cool down and be taken away. So it does that by itself, for as long as something is left
    if vise.on_tick then
        vise.on_tick(function()
            local own = not stepped
            stepped = false
            if not own or not vise.native.available() then return end
            if all.car or r.level > 0.0 or #waste > 0 or #late > 0 or all.state == "making" or #snd.loops[1].list + #snd.loops[2].list > 0 then
                local fine, why = pcall(M.step)
                stepped = false
                if not fine then log("jet: " .. string.sub(tostring(why), 1, 160)); pcall(M.off, "error") end
            end
        end)
    end
    M.burning = function() return r.power > 0.0 end                               -- for the other parts
    M.level = function() return r.level end
    M.look, M.parts, M.all, M.nozzle = r, parts, all, c            -- for the tests
    return M
end

return P
