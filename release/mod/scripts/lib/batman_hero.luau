-- Coming down from high up, out of a dive or a glide: he comes round, one knee and one fist hit the ground, smoke covers him for a
-- moment, a ring runs out over the ground, people who fight him fall or stagger, loose things are pushed away; he stays down for a
-- moment, gets up and walks on. The higher he came from, the stronger all of it. From lower down he lands as he always did.
-- batman_grapple_glide.luau makes it once (bat.hero). The motion is in batman_hero_moves.luau. Both belong in scripts\lib.
--   land(ped, o)    somebody else starts it, for instance after a takedown out of the air. o = { drop = metres he fell, heading, vx, vy }.
--                   He has to be on or just above the ground. true: it runs. false: there is no room for it here, do your own landing
--   on()            true while he is in it.   free()   true when another move may take over
local H = {}

-- ===== change a number here, save, and it reloads while the game runs =====
H.set = {
    ON = 1,                 -- 0: he always lands as before
    HEIGHT = 14.0,          -- from so many metres up. Lower: the normal landing
    FULL = 60.0,            -- from here on everything is at its strongest
    GLIDE = 1,              -- 1: out of a glide from high up too: just above the ground he closes the cape and drops. 0: only out of a dive
    GLIDE_DROP = 4.4,       -- so many metres above the ground he closes it. Pull the stick back to glide on
    FALL = 32.0,            -- he hits the ground no faster than this (metres per second)
    HOLD = 0.95,            -- seconds he stays down, from HEIGHT. With the stick pushed about a third of it
    HOLD_MORE = 0.40,       -- and so much longer from FULL
    CLOUD = 1.0,            -- the dust he throws up: size. 0 = none
    FOG = 0.5,              -- from this strength up (0 to 1, 0.5 is about 37 m) the game's own smoke may come as well. 2 = never. It fills the whole picture
    RING = 1.0,             -- the ring over the ground: strength. 0 = none
    CAMERA = 1.0,           -- how hard the camera jolts. 0 = not at all
    SOUND = 0.9,            -- how loud he hits the ground. 0 = silent
    PUSH = 1.0,             -- people who fight him fall or stagger: how far the ring reaches them and how hard. 0 = they don't notice
    OTHERS = 1,             -- 1: people who just stand there duck away. Nobody is hurt, companions and the police are left alone. 0: they don't
    THINGS = 0.0,           -- loose things close by are pushed away: how hard (1 = well visible). 0 = they stay where they are
}

local WALK, OTHER = { 0x4D8FB4C1, 0xFDA83190 }, { 0xD9D0E1C0, 0x8FFC75D6, 0xCEFD9220, 0xB2F377E8, 0x215BD5F2, 0x72C288E6, 0xB5EEEFB7, 0x2277FAE9 }
local DOWN, UP, OUT, HIT = 0.24, 0.50, 1.36, 0.17      -- in the recording (seconds): he is down, he starts to get up, he stands; his fist is on the ground
local COME = 0.28                                    -- so long before the ground he takes the position
local LONGEST = 5.5

function H.new(d)                                    -- d: game, log, guard, ray, normal, entity, stick, stand, place, shake, between, turn (reader), clip, mode, bat, pose, sound
    local S, game, bat = H.set, d.game, d.bat
    local h = { k = 0.0, top = nil, drop = 0.0 }
    local c, s = nil, nil                            -- c: he is about to land like that; s: he does
    local view = d.view                              -- the picture: batman_hero_view.luau
    -- the crouch on the edge of a roof: batman_perch.luau. It runs in the same state as the landing ("hero"), one after the other
    local perch = nil
    local frame, drew = 0, -9                        -- the last frame in which a pose was written: after that the landing has faded out
    do
        local ok, a = pcall(function() d.clips, d.lands = require("batman_perch_moves"), function() return s ~= nil and (not s.out or drew >= frame - 1) end; return require("batman_perch").new(d) end)
        if ok then perch = a else d.log("perch: not there, " .. string.sub(tostring(a), 1, 140)) end
        if perch and bat.hook then bat.hook.eye = perch.eye end
    end
    function h.perch(ped, v, z) return perch ~= nil and perch.grapple(ped, v, z) end
    local now = 0.0
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
    -- a call that was never made before is marked before it and cleared as soon as it is back. If the game closes in it, only that one stays off
    local ask_first = d.guard("hero_", d.log)
    local function try(name, call, sig, ...)
        if not ask_first(name) then return nil end
        local a, b, c = game(call, sig, ...)
        ask_first(name, true)
        return a, b, c
    end

    -- ===== the recording: unpacked a piece in each frame, so that it never makes a long one =====
    local clip, reader = nil, nil
    do
        local src = d.clip
        local s_, have, at_ = src.data, 0, 1
        local code = {}
        for i, k in ipairs({ string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 1, 64) }) do code[k] = i - 1 end
        local out = buffer.create(math.floor(#s_ / 4) * 3 + 4)
        local r = { name = "hero", fps = src.fps, frames = src.frames, bones = {}, still = src.still, data = out, step = #src.bones * 6, hips = src.frames * #src.bones * 6 }
        for i, b in ipairs(src.bones) do r.bones[b] = (i - 1) * 6 end
        reader = function()
            for _ = 1, 700 do
                if at_ > #s_ then clip, reader = r, nil; return end
                local a, b, e, f = string.byte(s_, at_, at_ + 3)
                local v = code[a] * 262144 + code[b] * 4096 + (code[e] or 0) * 64 + (code[f] or 0)
                buffer.writeu8(out, have, math.floor(v / 65536)); buffer.writeu8(out, have + 1, math.floor(v / 256) % 256); buffer.writeu8(out, have + 2, v % 256)
                at_, have = at_ + 4, have + 3
            end
        end
    end
    local names = {}
    for _, b in ipairs(d.clip.bones) do names[#names + 1] = b end
    for b in pairs(d.clip.still) do names[#names + 1] = b end
    local root = { pos = { x = 0.0, y = 0.0, z = 0.0 }, rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }
    local extra, added = { skel_root = root }, false  -- the bones that nothing else in the air moves: his toes, and how high all of him is
    -- one bone that this character doesn't have would stop all of them, so these few are looked up once
    local checked, high = nil, true
    local function bones(ped)
        if checked == ped then return end
        checked = ped
        for _, name in ipairs({ "skel_root", "skel_l_toe0", "skel_r_toe0" }) do
            local b = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat(name))
            if not b or b < 0 then
                if name == "skel_root" then high = false else for i = #names, 1, -1 do if names[i] == name then table.remove(names, i) end end end
                d.log("superhero landing: no " .. name .. " on this character" .. (high and "" or ", so it stays off"))
            end
        end
    end

    -- ===== is there room for it? =====
    -- level ground all round, nobody and no car there, nothing right in front of him, no water. false and why, or true and the ground's tilt
    local wet = buffer.create(16)
    local function water(x, y, z)
        buffer.fill(wet, 0, 0)
        return try("water", "WATER::GET_WATER_HEIGHT", "v3,buf->b", x, y, z, wet) == true and buffer.readf32(wet, 0) or nil
    end
    local AROUND = { { 0.0, 0.85 }, { -0.5, 0.15 }, { 0.5, 0.15 }, { 0.1, -0.55 } }
    local function look(ped, x, y, gz, heading)
        local _, _, z0 = d.ray(ped, x, y, gz + 1.3, x, y, gz - 0.6, 17)
        if not z0 then return false, "no ground" end
        local nx, ny, nz = d.normal()
        if nx and nz < 0.90 then return false, "a slope" end
        local w = water(x, y, z0 + 1.0)
        if w and w > z0 + 0.12 then return false, "water" end
        local fx, fy = -math.sin(heading), math.cos(heading)
        for _, a in ipairs(AROUND) do
            local ax, ay = x + fy * a[1] + fx * a[2], y - fx * a[1] + fy * a[2]
            local _, _, z = d.ray(ped, ax, ay, z0 + 1.1, ax, ay, z0 - 0.5, 17)
            if not z then return false, "an edge" end
            if math.abs(z - z0) > 0.24 then return false, "uneven ground" end
        end
        if d.ray(ped, x, y, z0 + 2.4, x, y, z0 + 0.2, 14) then return false, "somebody or a car" end
        return true, nil, z0, nx or 0.0, ny or 0.0, nz or 1.0
    end
    -- the way he looks when he lands: his own, or the next one to the side with nothing in front of it
    local function open_way(ped, x, y, z0, heading)
        for _, a in ipairs({ 0.0, 0.7, -0.7, 1.4, -1.4 }) do
            local fx, fy = -math.sin(heading + a), math.cos(heading + a)
            if not d.ray(ped, x, y, z0 + 0.55, x + fx * 1.25, y + fy * 1.25, z0 + 0.55, 19) then return heading + a end
        end
        return nil
    end
    local function power(drop) return clamp((drop - S.HEIGHT) / math.max(1.0, S.FULL - S.HEIGHT), 0.0, 1.0) end

    -- the game's own smoke needs a second until it is thick, so it starts as soon as it is certain that he lands here
    local function seed(x, y, z, p)
        if S.CLOUD <= 0.0 or p < S.FOG or not bat.smoke or not bat.smoke.seed then return 0 end
        return bat.smoke.seed(x, y, z, 1, p) or 0
    end

    -- ===== who is there. Looked for while he comes down, a few in each frame =====
    -- Only people come out of the game's list. The list of things must not be asked for: with that call the game closes
    -- (it makes a name for every one of them, and for some it can't). Things are found by a few short rays instead
    local near, scan, taken = {}, nil, {}
    local function search(ped, x, y, z, reach)
        if not scan then return end
        for _ = 1, 40 do
            if scan.i >= scan.n then scan = nil; return end
            scan.i = scan.i + 1
            local e = taken[scan.i]
            if e and e ~= ped and vise.native.handle_valid(e) then
                local ex, ey, ez = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
                if ex and not (ex == 0.0 and ey == 0.0) and math.abs(ez - z - 0.8) < 2.0 and (ex - x) ^ 2 + (ey - y) ^ 2 < reach * reach and #near < 32 then near[#near + 1] = { h = e, kind = 0 } end
            end
        end
    end
    local function begin_search()
        table.clear(near); scan = nil
        if S.PUSH <= 0.0 then return end
        local n = math.min(try("people", "VISE::_POOL_SNAPSHOT", "i32->i32", 0) or 0, 400)
        for i = 1, n do taken[i] = game("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, i - 1) or false end      -- all at once: others take lists of their own
        scan = { i = 0, n = n }
    end
    -- what stands around the place he hits, seen from there: twelve rays at the height of his knee
    local function look_for_things(ped, x, y, z, reach)
        if S.THINGS <= 0.0 then return end
        for i = 0, 11 do
            local a = i * math.pi / 6.0 + 0.2
            if d.ray(ped, x, y, z + 0.4, x + math.cos(a) * reach, y + math.sin(a) * reach, z + 0.4, 16) then
                local e, new = d.entity(), true
                if vise.native.handle_valid(e) then
                    for _, p in ipairs(near) do if p.h == e then new = false end end
                    if new then near[#near + 1] = { h = e, kind = 2 } end
                end
            end
        end
    end
    local ask = buffer.create(64)
    -- the ring reaches somebody
    local function reached(ped, p, dx, dy, l, reach)
        local much = (1.0 - 0.75 * l / reach) * (0.55 + 0.45 * s.power)
        if p.kind == 2 then
            if game("ENTITY::DOES_ENTITY_EXIST", "h->b", p.h) ~= true or try("attached", "ENTITY::IS_ENTITY_ATTACHED", "h->b", p.h) ~= false then return end
            local mass = try("mass", "ENTITY::_GET_ENTITY_MASS", "h->f32", p.h) or 0.0
            if mass <= 0.0 or mass > 260.0 then return end
            local v = 6.5 * S.THINGS * much * math.min(1.0, (55.0 / mass) ^ 0.5)
            try("push", "ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p.h, dx * v, dy * v, v * 0.45)
            h.things = h.things + 1
            return
        end
        if S.PUSH <= 0.0 or game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", p.h, true) ~= false or game("PED::IS_PED_RAGDOLL", "h->b", p.h) == true or game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p.h, false, false, false) == true then return end
        local foe = bat.target and bat.target.foe(p.h, ped) or false
        if foe and l < reach * 0.62 then                                      -- off his feet, away from the middle. He gets up again by himself
            buffer.fill(ask, 0, 0)
            buffer.writeu32(ask, 0, 0xE7A8CDF1); buffer.writei32(ask, 4, 1100); buffer.writei32(ask, 8, 1800); buffer.writeu32(ask, 12, 0xAEF795DB)
            if try("fall", "PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", p.h, ask) == true then
                local v = (2.4 + 2.6 * much) * S.PUSH
                game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p.h, dx * v, dy * v, 1.2 + 1.3 * much)
                h.fell = h.fell + 1
                return
            end
        end
        if not foe then
            if S.OTHERS <= 0 or try("cop", "PED::_IS_PED_A_COP", "h->b", p.h) == true or try("group", "PED::IS_PED_IN_GROUP", "h,b->b", p.h, false) == true or game("PED::IS_PED_HUMAN", "h->b", p.h) == false then return end
        end
        try("flinch", "PED::_TRIGGER_PED_FLINCH_AT_COORD", "h,v3,i32->", p.h, s.x, s.y, s.ground + 1.2, 0)
        h.ducked = h.ducked + 1
    end

    -- ===== on the ground =====
    function h.land(ped, o)
        if S.ON <= 0 or not clip or not high or s and d.mode() == "hero" then return false end
        local x, y, z = o.x, o.y, o.z
        if not x then x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true) end
        if not x then return false end
        local heading = o.heading or game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0
        local ok, why, z0, nx, ny, nz = look(ped, x, y, o.ground or z - 1.0, heading)
        local way = ok and open_way(ped, x, y, z0, heading) or nil
        if not way then d.log("superhero landing: not here, " .. (why or "no room in front of him")); return false end
        local vx, vy = o.vx or 0.0, o.vy or 0.0
        local flat = math.sqrt(vx * vx + vy * vy)
        local drop = o.drop or S.HEIGHT
        local p = clamp(o.power or power(drop), 0.0, 1.0)
        d.stand(ped, x, y, z0, 0.0, 0.0)
        d.mode("hero")
        local slide = math.min(flat * 0.11, 0.9)                               -- his speed carries him a little further, if there is ground
        local sx, sy = flat > 0.5 and vx / flat * slide or 0.0, flat > 0.5 and vy / flat * slide or 0.0
        if slide > 0.1 then
            local ex, ey = x + sx * 1.0 + vx / flat * 0.9, y + sy * 1.0 + vy / flat * 0.9
            local _, _, gz = d.ray(ped, ex, ey, z0 + 1.0, ex, ey, z0 - 0.4, 17)
            if not gz or math.abs(gz - z0) > 0.2 or d.ray(ped, x, y, z0 + 0.6, ex, ey, z0 + 0.6, 31) then sx, sy = 0.0, 0.0 end
        end
        s = { x = x, y = y, ground = z0, heading = heading, way = way, power = p, drop = drop, time = 0.0, at = clamp(o.late or 0.0, 0.0, 0.05), rate = 1.2, sx = sx, sy = sy, wave = 0.0, soft = 0.0 }
        c = nil
        h.k = math.max(h.k, 0.35)
        h.fell, h.ducked, h.things = 0, 0, 0
        if #near == 0 and not scan then begin_search() end
        look_for_things(ped, x + sx, y + sy, z0, 4.2 + 3.8 * p)
        -- the smoke, the ring, the jolt, the sound
        local fx = bat.fight and bat.fight.fx
        if bat.smoke then
            if S.CLOUD > 0.0 then bat.smoke.cloud(x + sx, y + sy, z0, (2.2 + 2.3 * p) * S.CLOUD, 1.6 + 1.2 * p, { burst = true, seeded = p < S.FOG and 9 or o.seeded or 0, power = p, game = p < S.FOG and 0 or 1 }) end
            if S.RING > 0.0 then bat.smoke.ring(x + sx, y + sy, z0 + 0.02, clamp((0.35 + 0.65 * p) * S.RING, 0.0, 1.0), nx, ny, nz) end
        end
        if fx and fx.jolt then fx.jolt((0.9 + 1.0 * p) * S.CAMERA) end
        if view then view.come(ped, 0.35, x, y, z0, way); view.hit((0.5 + 0.5 * p) * S.CAMERA) end
        d.shake(math.floor(200 + 160 * p), 200 + 55 * p)
        if S.SOUND > 0.0 and d.sound then
            local id = d.sound("batman_sounds/hero_land.wav", S.SOUND * (0.75 + 0.35 * p), 1.0)
            if not id and fx and fx.cue then fx.cue("knockout", 0.8) end
        end
        if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:moment", { what = "hero_landing" }) end
        d.log(string.format("superhero landing: from %.0f m up at %.0f m/s, strength %.0f %%, %s", drop, o.speed or 0.0, p * 100.0, o.from or "dive"))
        return true
    end

    -- ===== every frame: how high up he was, and what is told to the others =====
    local was, dived, winged = "idle", false, -9.0
    local function tell(what) if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:moment", { what = what }) end end
    function h.watch(ped, px, py, pz, vz, dt, t)
        now, frame = now + dt, frame + 1
        if perch then perch.watch(ped, px, py, pz, vz, dt) end
        if reader and now > 1.2 then reader() end                              -- (not while everybody else is setting up)
        bones(ped)
        local mode = d.mode()
        if mode == "zip" or mode == "vault" or mode == "hero" or mode == "idle" and vz > -1.5 then h.top = pz else h.top = math.max(h.top or pz, pz) end
        if mode ~= was then
            if mode == "glide" and now - winged > 4.0 then tell("glide") end
            if mode == "zip" then tell("grapple") end
            was, dived = mode, false
        end
        if mode == "glide" then winged = now end
        if mode == "throw" and not dived and t and t.loose and t.vz < -14.0 then dived = true; tell("dive") end
        if c and mode ~= "throw" then c = nil end
        if s and s.fight and bat.fight then                                    -- the press waits until he is up
            s.fight = s.fight - dt
            if s.fight > 0.0 and mode == "idle" then bat.fight.queue = 0.3 else s.fight = nil end
        end
        if s and mode ~= "hero" and not s.out then s.out = true end
        if view then view.stands(perch and perch.on() and "perch" or mode, vz, dt, vise.input.pad_is_down("LT") == true or bat.target and bat.target.held or bat.quiet and bat.quiet() or false) end
        if view and view.cam and not c and mode ~= "hero" then view.leave(mode == "idle" and 0.9 or 0.35) end
    end

    -- ===== the last second in the air =====
    -- t: his free flight. left: seconds until he is down. true: he comes down like this, so no cape brakes him
    function h.coming(ped, t, px, py, pz, height, left, dt)
        if S.ON <= 0 or not clip or not high or not height then c = nil; return false end
        if c then
            if left > 1.2 then c = nil; return false end
            c.left, c.speed = left, math.max(-t.vz, 0.0)
            search(ped, c.x, c.y, c.z, 9.0)
            if not c.sure and left < 0.42 then                                 -- once more, now that it is clear where he comes down
                c.sure = true
                local x, y = px + t.vx * left * 0.8, py + t.vy * left * 0.8
                local ok, why, z0 = look(ped, x, y, pz - 1.0 - height, t.heading)
                if not ok and height > 6.0 then d.log("superhero landing: not after all, " .. why); c = nil; t.no_hero = true; return false end
                if ok then c.way = open_way(ped, x, y, z0, t.heading) end
            end
            -- he comes down fast but not too fast, and most of the speed ahead is gone when he hits the ground
            local flat = math.sqrt(t.tx * t.tx + t.ty * t.ty)
            local k = flat > 6.0 and math.exp(-math.min(5.0, math.log(flat / 6.0) / math.max(0.08, left)) * dt) or 1.0
            t.tx, t.ty = t.tx * k, t.ty * k
            if t.tz < -S.FALL then t.tz = math.min(-S.FALL, t.tz + 60.0 * dt) end
            if c.way then local a = (c.way - t.heading + math.pi) % (2 * math.pi) - math.pi; t.heading = t.heading + a * (1.0 - math.exp(-9.0 * dt)) end
            return true
        end
        if t.no_hero or t.vz > -4.0 or left > 0.98 or left < 0.30 then return false end
        local drop = (h.top or pz) - (pz - height)
        if drop < S.HEIGHT then return false end
        if now < (h.again or 0.0) then return false end
        h.again = now + 0.07
        local x, y = px + t.vx * left * 0.8, py + t.vy * left * 0.8
        local ok, why, z0 = look(ped, x, y, pz - 1.0 - height, t.heading)
        local way = ok and open_way(ped, x, y, z0, t.heading) or nil
        if not way then t.why = why or "no room in front of him"; return false end
        c = { left = left, x = x, y = y, z = z0, drop = drop, way = way, seeded = seed(x, y, z0, power(drop)) }
        begin_search()
        if view then view.come(ped, left, x, y, z0, way) end
        return true
    end
    -- he is down with this frame: true, and it runs
    function h.touch(ped, t, px, py, pz, height, ground, dt)
        if not c or not height or height + math.min(t.vz, -3.0) * dt > 0.05 then return false end
        local part = t.vz < -0.1 and clamp(height / -t.vz, 0.0, dt) or 0.0
        local drop, speed, seeded = c.drop, math.max(-t.vz, c.speed or 0.0), c.seeded
        c = nil
        return h.land(ped, { x = px + t.vx * part, y = py + t.vy * part, ground = ground, heading = t.heading, vx = t.vx, vy = t.vy, drop = drop, speed = speed, late = dt - part, from = t.wings and "out of a glide" or "out of a dive", seeded = seeded })
    end
    -- a glide from high up comes to its end: the speed for the drop, or nil. back: the stick says he wants to go on
    function h.over(ped, g, px, py, pz, height, sink, back)
        if S.ON <= 0 or S.GLIDE <= 0 or not clip or not high or not height or height > S.GLIDE_DROP or height < 2.4 or g.time < 0.9 or back or sink > -0.8 or g.no_hero then return nil end
        local drop = (h.top or pz) - (pz - height)
        if drop < S.HEIGHT or now < (h.again or 0.0) then return nil end
        h.again = now + 0.07
        local fx, fy = -math.sin(g.heading), math.cos(g.heading)
        local flat = math.min(g.v, 14.0)
        local down = math.min(sink, -4.0) - 1.5
        local left = (down + math.sqrt(down * down + 2.0 * 9.8 * height)) / 9.8
        local x, y = px + fx * flat * left * 0.7, py + fy * flat * left * 0.7
        local ok, why, z0 = look(ped, x, y, pz - 1.0 - height, g.heading)
        local way = ok and open_way(ped, x, y, z0, g.heading) or nil
        if not way then if height < 2.8 then g.no_hero = true; d.log("superhero landing: not here, " .. (why or "no room in front of him")) end; return nil end
        drop = drop * 0.8 + S.HEIGHT * 0.2                                       -- (softer than out of a dive)
        c = { left = left, x = x, y = y, z = z0, drop = drop, way = way, seeded = seed(x, y, z0, power(drop)) }
        begin_search()
        if view then view.come(ped, left, x, y, z0, way) end
        return fx * flat, fy * flat, down
    end

    -- ===== down, and up again =====
    function h.sits() return perch ~= nil and perch.on() end
    function h.on() return s ~= nil and d.mode() == "hero" end
    function h.free() return not s or d.mode() ~= "hero" or s.time > 0.40 end
    local function done(why)
        s.out = true
        if view then view.leave(0.9) end
        d.mode("idle", why)
    end
    function h.stop(why) if perch then perch.stop(why) end if s and d.mode() == "hero" then done(why or "something else") end end
    function h.step(ped, px, py, pz, dt)
        if perch and perch.on() then perch.step(ped, px, py, pz, dt); return end
        if not s then d.mode("idle", "no landing"); return end
        s.time = s.time + dt
        local sx, sy = d.stick()
        local wants = math.sqrt(sx * sx + sy * sy) > 0.35
        s.soft = clamp(s.soft + (wants and dt or -dt) / 0.25, 0.0, 1.0)
        -- how fast the recording runs: down quickly, then he stays, then up
        local hold = (S.HOLD + S.HOLD_MORE * s.power) * (1.0 - 0.66 * smooth(s.soft))
        local rate = s.at < DOWN and 1.2 or s.at < UP and (UP - DOWN) / math.max(0.12, hold) or 1.06 + 0.12 * s.soft
        s.rate = s.rate + (rate - s.rate) * (1.0 - math.exp(-14.0 * dt))
        s.at = s.at + s.rate * dt
        -- his fist comes down
        if not s.fist and s.at >= HIT then s.fist = true; d.shake(90, 150) end
        -- he slides on a little, and turns to where there is room
        local u = clamp(s.time / 0.30, 0.0, 1.0)
        if u < 1.0 or not s.still then
            local e = 1.0 - (1.0 - u) ^ 2.4
            d.place(ped, s.x + s.sx * e, s.y + s.sy * e, s.ground + 1.0 + 0.02)
            game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, 0.0, 0.0, 0.0)
            if math.abs(s.way - s.heading) > 0.01 then d.face(ped, s.heading + (s.way - s.heading) * smooth(u)) end
            s.still = u >= 1.0
        end
        -- the ring runs out: whom it reaches, and what
        local reach = (4.2 + 3.8 * s.power) * math.max(S.PUSH, 0.5)
        search(ped, s.x, s.y, s.ground, reach + 1.0)
        s.wave = s.wave + (9.0 + 6.0 * s.power) * dt
        if s.wave < reach + 3.0 then
            for i = #near, 1, -1 do
                local p = near[i]
                local ex, ey, ez = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p.h, true)
                local dx, dy = (ex or 1e6) - s.x, (ey or 1e6) - s.y
                local l = math.sqrt(dx * dx + dy * dy)
                if l <= s.wave then
                    table.remove(near, i)
                    if l < reach and l > 0.05 and math.abs(ez - s.ground - 0.8) < 2.0 then reached(ped, p, dx / l, dy / l, l, reach) end
                end
            end
        elseif not s.told then
            s.told = true
            if h.fell + h.ducked + h.things > 0 then d.log(string.format("superhero landing: the ring reached %d who fell, %d who ducked, %d things", h.fell, h.ducked, h.things)) end
            table.clear(near); scan = nil
        end
        -- the stick is his again when he is half up; what the game walks then comes through while this one fades
        local out = wants and s.at > UP + 0.36 or s.at > OUT
        if not out then
            for _, b in ipairs(WALK) do game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, b, true) end
            for _, b in ipairs(OTHER) do game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, b, true) end
        end
        local f = bat.fight
        if f and (f.queue or 0.0) > 0.0 and (f.near or 0) > 0 then              -- X near somebody: he gets up faster and strikes
            f.queue = 0.3
            if s.time > 0.45 then s.fight = 0.5; d.pose(ped, dt, 0.18); done("a strike"); return end
        end
        if s.time > LONGEST then d.log("superhero landing: took too long, let go") end
        d.pose(ped, dt, wants and 0.40 or 0.46)
        if out or s.time > LONGEST then done(wants and "walks on" or "stands") end
    end

    local THROWS = {}                                 -- the arm that throws a batarang is left to the throw
    for i = 1, #names do local n = names[i]; THROWS[n] = string.find(n, "^skel_r_") and (string.find(n, "clavicle") or string.find(n, "arm") or string.find(n, "hand") or string.find(n, "finger")) and true or nil end

    -- ===== his body =====
    -- rows: what the air pose made of every bone; set: all that is sent. In here they turn into the recording and back. This comes before
    -- the cape is worked out, because it hangs on his arms; his hips and back come after it (waist), when they have been tilted
    local function one(name, r, k, at_)
        local x, y, z, w = d.turn(clip, name, at_)
        if k < 1.0 then x, y, z, w = d.between(r.x, r.y, r.z, r.w, x, y, z, w, k) end
        r.x, r.y, r.z, r.w = x, y, z, w
    end
    function h.waist(rows)
        if perch then perch.waist(rows) end
        if h.k <= 0.0 then return end
        for _, name in ipairs({ "skel_pelvis", "skel_spine_root" }) do one(name, rows[name].rot, h.k, s and s.at or 0.0) end
    end
    local before = 0.0
    function h.put(rows, set, dt, time)
        drew = frame
        if perch then perch.put(rows, set, dt, time) end
        local mode = d.mode()
        local fresh = time < before                                            -- a new pose has begun since the last time: what was here is over
        before = time
        if s and s.out and (fresh or mode ~= "idle" and h.k <= 0.0) then s = nil; if fresh then h.k = 0.0 end end
        if c and mode == "throw" then h.k = math.max(h.k, smooth(1.0 - c.left / COME))
        elseif s and (mode == "hero" or mode == "idle") then h.k = math.min(1.0, h.k + dt / 0.07); if s.out then s.at = s.at + s.rate * dt end
        else h.k = math.max(0.0, h.k - dt / 0.17) end
        if h.k <= 0.0 then
            if not s or s.out then s = nil end
            if added then added = false; for name, row in pairs(extra) do if set[name] == row then set[name] = nil; pcall(vise.anim.pose.clear, d.who(), name) end end end
            return
        end
        local k, at_ = h.k, s and s.at or 0.0
        for i = 1, #names do
            local name = names[i]
            local row = rows[name] or extra[name]
            if not row then row = { rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }; extra[name] = row end
            if name ~= "skel_pelvis" and name ~= "skel_spine_root" then one(name, row.rot, not rows[name] and 1.0 or THROWS[name] and k * (1.0 - (bat.a or 0.0)) or k, at_) end
        end
        local x, y, z = d.hips(clip, at_)
        root.pos.x, root.pos.y, root.pos.z = x * k, y * k, z * k
        added = true
        for name, row in pairs(extra) do set[name] = row end
    end
    -- everything of it is over at once: into a car, into the water, switched off
    function h.drop()
        c, s, scan = nil, nil, nil
        if view then view.stop() end
        if perch then perch.drop() end
        h.k = 0.0
        table.clear(near)
    end
    -- the last thing in a frame: the picture, when he is where he will be seen
    function h.late(ped, dt)
        if perch then perch.late(ped, dt) end
        if not view or not view.cam then return end
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if x then view.step(ped, x, y, z, s and s.ground or c and c.z or nil, dt) else view.stop() end
    end
    function h.clean(set) if perch then perch.clean(set) end if view then view.stop() end if added then added = false; for name, row in pairs(extra) do if set[name] == row then set[name] = nil end end end end
    return h
end

return H
