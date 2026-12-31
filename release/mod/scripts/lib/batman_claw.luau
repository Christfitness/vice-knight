-- The Batclaw: the grapple's button with an enemy marked. He draws the gun, the claw flies and sits on him, a hard pull, and he comes: off his feet
-- if he is far away, then stumbling and bent over, until he stands within reach of a strike. With nobody marked the button is the grapple as always.
-- batman_swoop.luau makes it once (bat.claw), from what the main script lends it. It belongs in scripts\lib.
--
-- How the other one stumbles was recorded from a real person: "The data used in this project was obtained from mocap.cs.cmu.edu. The database was
-- created with funding from NSF EIA-0196217." It may be copied, changed and passed on.
local P = {}

-- ===== change a number here, save, and it reloads while the game runs =====
P.set = {
    ON = 1,                 -- 0: the button is always the grapple, and no marks for it
    REACH = 24.0,           -- how far away somebody may be (metres)
    NEAR = 3.0,             -- nearer than this he isn't pulled
    CONE = 13.0,            -- so near to the middle of the picture he has to be (degrees)
    ABOVE = 9.0,            -- he looks so far up over him: then he wants a roof, and it is the grapple (degrees)
    PULL = 14.0,            -- how fast he flies (metres per second)
    ENDS = 1.05,            -- so far in front of Batman he comes to a stop (metres)
    SIDE = 27.0,            -- and so far to the side where the picture is free, or Batman's own back would hide him (degrees)
    DAZED = 0.55,           -- so long he stays bent over before he comes to himself (seconds)
}

local clamp = math.clamp
local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
local function wrap(a) return (a + math.pi) % (2.0 * math.pi) - math.pi end
local function lerp(a, b, k) return a + (b - a) * k end
local WALK = { 0x4D8FB4C1, 0xFDA83190 }
local SHOT, YANK = 0.24, 0.20                    -- the hook leaves the gun; how long the pull takes his arm

-- d: what the main script lends the takedown out of the glide, and: body (the pose), cable (the line)
function P.new(d)
    local S, bat, game, M = P.set, d.bat, d.game, d.moves
    local nel = d.body.nel
    local T = nel and nel.lend
    if not T then error("no grapnel") end
    local mul = T.mul
    local C = { on = false }
    local clip, make = nil, { c = P.clips.claw_him, at = 1, have = 0 }
    local s, k, now, tap, was, marked, want_till, crime = nil, 0.0, 0.0, -9.0, false, nil, -9.0, false
    local peek, hook, high = 1.0, nil, 0.0
    local wx, wy, vx, vy = nil, nil, 0.0, 0.0            -- where he was a frame ago, and how fast he walks
    local BRAKE = 10.0                                   -- he stops within a tenth of his speed: half a metre out of a run
    local extra, added = { skel_root = { pos = { x = 0.0, y = 0.0, z = 0.0 }, rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } } }, false
    local mine, names, fists = {}, nil, nil

    -- ===== the recording: unpacked a piece in each frame =====
    local code = {}
    for i = 1, 64 do code[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1 end
    local function unpack_()
        local c, w = make.c, make
        local a = c.data
        w.out = w.out or buffer.create(math.floor(#a / 4) * 3 + 4)
        local last = math.min(#a, w.at + 1999)
        for i = w.at, last, 4 do
            local e, f, g, h = string.byte(a, i, i + 3)
            local v = code[e] * 262144 + code[f] * 4096 + (code[g] or 0) * 64 + (code[h] or 0)
            buffer.writeu8(w.out, w.have, math.floor(v / 65536)); buffer.writeu8(w.out, w.have + 1, math.floor(v / 256) % 256); buffer.writeu8(w.out, w.have + 2, v % 256)
            w.have = w.have + 3
        end
        w.at = last + 1
        if w.at <= #a then return end
        clip = { name = "claw_him", fps = c.fps, frames = c.frames, seconds = (c.frames - 1) / c.fps, marks = c.marks, bones = {}, still = c.still, data = w.out, step = #c.bones * 6, hips = c.frames * #c.bones * 6 }
        for i, b in ipairs(c.bones) do clip.bones[b] = (i - 1) * 6 end
        c.data, make = nil, nil
    end

    -- all the joints a stumble needs. The fight wants to have seen a hit move somebody first; here he may be the very first one, and it has never failed on anybody
    local NEEDS = { "skel_l_thigh", "skel_r_thigh", "skel_l_calf", "skel_r_calf", "skel_l_foot", "skel_r_foot", "skel_l_upperarm", "skel_r_upperarm" }
    local function fit(h)
        local f = bat.fight
        if f.now < (f.nobody or 0.0) then return false end
        local b = f.lend.flesh(h)
        if not b.whole or not b.head or b.all or b.try or b.bad or b.how == 2 or b.how == 3 then return false end
        for _, n in ipairs(NEEDS) do if not b.rows[n] then return false end end
        return true
    end

    -- ===== whom =====
    local how = { reach = S.REACH, cone = 14.0, up = 14.0, down = 22.0, low = 60.0, standing = true }
    local function pick()
        local best, who = S.CONE, nil
        local f, list = bat.fight, bat.target.list
        for i = 1, bat.target.n do
            local e = list[i]
            if e.seen and e.foe and e.off < best and e.up > -S.ABOVE and e.dist > S.NEAR and e.dist < S.REACH and not (f and (f.down[e.h] or f.loose[e.h])) then best, who = e.off, e end
        end
        return who
    end
    local function free() return clip ~= nil and bat.clips ~= nil and bat.clips.aim_stand ~= nil and S.ON ~= 0 and d.mode() == "idle" and not s and not bat.time and not (bat.aim and bat.aim.on) and d.body.sw.grapple and not d.quiet() and d.body.held_at == nil end
    -- before the target library looks, in each frame
    function C.look(ped, px, py, pz, dt)
        now = now + dt
        if make then unpack_(); return end
        marked = nil
        if bat.hook and hook ~= bat.hook then            -- while somebody is marked for the Batclaw, the place where the grapple would go is not marked
            hook = bat.hook
            local step = hook.step
            hook.step = function(p, x, y, z, t, off, ...) return step(p, x, y, z, t, off or marked ~= nil, ...) end
        end
        local down = vise.input.pad_is_down("DPAD_LEFT") == true
        if down and not was then tap = now end
        was = down
        local rise = math.abs(pz - high)
        high = pz
        if wx and dt > 0.0 then vx, vy = (px - wx) / dt, (py - wy) / dt end
        if vx * vx + vy * vy > 100.0 then vx, vy = 0.0, 0.0 end                  -- that was no walking
        wx, wy = px, py
        if rise > 2.5 * dt or not free() then return end                         -- not while he falls
        local f = bat.fight
        if f and ((f.last or 0.0) > 0.0 or f.foe) or crime then want_till = now + 3.0 end
        how.reach = S.REACH
        if now - tap < 0.6 or now < want_till then bat.target.ask("claw", how)
        elseif now > peek then peek = now + 1.5; bat.target.ask("claw", how)     -- nobody fights him: one short look round now and then
        elseif bat.target.n == 0 then return end
        local e = pick()
        if e then
            want_till = math.max(want_till, now + 1.0)
            marked = e.h
            bat.target.mark(e.x, e.y, e.z, "claw")
        end
    end

    -- something low stands between them, a car or a railing: so high he has to fly over it. nil: too high, or too near to where he lands
    local function hop(h, x, y, z, tx, ty, gz, go)
        local low = gz + 0.40
        local ax, ay = d.ray(h, x, y, z - 0.60, tx, ty, low, 19)
        if not ax then return 0.0 end
        local bx, by = d.ray(h, tx, ty, low, x, y, z - 0.60, 19)
        if not bx then bx, by = ax, ay end
        local high = 0.0
        for i = 1, 2 do
            local cx, cy = i == 1 and ax or bx, i == 1 and ay or by
            local u = clamp((math.sqrt((cx - x) ^ 2 + (cy - y) ^ 2) + (i == 1 and -0.3 or 0.3)) / math.max(0.5, go), 0.0, 1.0)
            local arc = 4.0 * u * (1.0 - u)
            if arc < 0.45 then return nil end
            high = math.max(high, 1.35 / arc)
        end
        return high
    end

    -- ===== the button. true: it was the Batclaw =====
    function C.fire(ped, px, py, pz)
        if s then return true end                                                -- in the middle of it: pressed once too often, no grapple comes of that
        if not free() or not bat.fight or not bat.fight.lend then return false end
        local h = marked
        if not h then
            bat.target.ask("claw", how)
            bat.target.hurry(ped, px, py, pz)
            local e = pick()
            h = e and e.h
        end
        if not h or not vise.native.handle_valid(h) then return false end
        local X = bat.fight.lend
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if not x or not X.there(h) then return false end
        if not fit(h) then d.log("batclaw: his body can't be moved, so it is the grapple"); return false end
        local dx, dy = x - px, y - py
        local l = math.sqrt(dx * dx + dy * dy)
        if l < 1.6 then return false end
        -- where he is to stand in the end, the way there at the height of his chest, and the ground there
        local w, cx, cy = math.atan2(-dx, dy), nil, nil
        local _, _, ch = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        cx, cy = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        if ch and cx then                                                        -- Batman stands left of the middle of the picture: the right side is free
            local side = (px - cx) * math.cos(ch) + (py - cy) * math.sin(ch)
            w = w + (side > 0.0 and 1.0 or -1.0) * math.rad(S.SIDE) * clamp((l - 1.6) / 2.0, 0.0, 1.0)
        end
        local bx, by = px + vx / BRAKE, py + vy / BRAKE                          -- out of a run he stands a little further on
        local tx, ty = bx - math.sin(w) * S.ENDS, by + math.cos(w) * S.ENDS
        if not d.ray(ped, px, py, pz, px, py, pz - 1.4, 17) then return false end      -- he has to stand
        local _, _, gz = d.ray(ped, tx, ty, pz + 0.4, tx, ty, pz - 1.8, 17)
        if not gz or d.ray(h, x, y, z + 0.35, tx, ty, gz + 1.35, 19) then d.log("batclaw: the way is blocked, so it is the grapple"); return false end
        local _, all = M.hips(clip, clip.seconds, false)
        local way = math.sqrt((tx - x) ^ 2 + (ty - y) ^ 2)
        if not hop(h, x, y, z, tx, ty, gz, math.max(0.5, way - all)) then d.log("batclaw: something stands in the way, so it is the grapple"); return false end
        local hd = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0
        local fly = SHOT + clamp(l / 130.0, 0.08, 0.19)
        local _, _, under = d.ray(ped, px, py, pz, px, py, pz - 1.4, 17)
        local fast = vx * vx + vy * vy > 0.36 and under and { x = px, y = py, vx = vx, vy = vy, rest = pz - under, level = under } or nil
        if fast then bat.fight.told_at = nil end
        s = { h = h, t = 0.0, fast = fast, x = px, y = py, heading = hd, ground = gz, tx = tx, ty = ty, fly = fly, d = { 0.0, 1.0, 0.0 }, far = l,
            line = { x = x, y = y, z = z + 0.2, ax = dx, ay = dy, kind = "somebody", time = 0.0, from = 0.0, wait = SHOT, fly = fly, shot = false, swing = false } }
        nel.fire(ped, s.line, false)
        s.line.bite = { x, y, z + 0.2 }
        C.z, k = s.line, 0.0
        if not names then
            names, fists = {}, M.open("guard")
            for b in pairs(bat.clips.aim_stand.bones) do names[#names + 1] = b end
            for _, list in ipairs({ fists.still, fists.bones }) do
                for b in pairs(list) do if string.find(b, "finger", 1, true) then names[#names + 1] = b end end
            end
            for _, b in ipairs(names) do mine[b] = { 0.0, 0.0, 0.0, 1.0 } end
        end
        bat.fight.last = math.max(bat.fight.last or 0.0, 2.5)
        X.others(h, 1.6)
        d.mode("swoop")
        d.log(string.format("batclaw: at somebody %.1f m away", l))
        return true
    end

    -- ===== the other one =====
    local up = { raw = 0.0, now = 0.0 }
    local function feet() return 0.0, 0.0, 0.0 end
    local function let_go(o, why)
        if o.why then return end
        o.why, o.fade = why, 0.0
        d.log(string.format("batclaw: %s, %.1f m from Batman after %.2f s", why, o.near or -1.0, o.t))
    end
    -- called by the fight for him, as for everybody it moves, in each frame
    local function him(h, v, dt)
        local o, f = v.claw, bat.fight
        local X = f.lend
        if not o then f.shook[h] = nil; pcall(vise.anim.pose.clear, h); return end
        v.time, o.t = v.time + dt, o.t + dt
        if v.from then v.from = v.from + dt end
        if game("PED::IS_PED_RAGDOLL", "h->b", h) == true or not X.there(h) or game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) == true or f.down[h] then
            if not o.why then d.log("batclaw: something else has him now") end
            f.shook[h] = nil
            pcall(vise.anim.pose.clear, h)
            return
        end
        if f.loose[h] and not o.why then let_go(o, "a batarang got him") end
        if o.fade then
            o.fade = o.fade + dt
            if o.fade > 0.34 then f.shook[h] = nil; pcall(vise.anim.pose.clear, h); return end
        end
        local mk, lead = clip.marks, clip.marks.lean
        local t                                                                  -- where in the recording: the flight takes as long as the way is
        if o.t < lead then t = o.t
        elseif o.t < lead + o.air then t = lead + (mk.land - lead) * (o.t - lead) / o.air
        else t = mk.land + (o.t - lead - o.air) end
        if t - clip.seconds > S.DAZED - 0.40 then let_go(o, "he comes to himself") end
        t = math.min(t, clip.seconds - 0.01)
        if t >= mk.land and not o.down then
            o.down = true
            f.fx.cue("fall", 0.5)
            f.fx.puff(v.x, v.y, o.g1, 0.8, 0.8)
        end
        -- where he is on his way
        if not o.fade then
            local u = clamp((o.t - 0.05) / (lead + o.air - 0.05), 0.0, 1.0)
            local _, a = M.hips(clip, t, false)
            local go = o.fly * (1.0 - (1.0 - u ^ 1.35) ^ 1.35) + a * o.scale      -- a jerk, but not from one frame to the next
            local x, y = o.x0 + o.dx * go, o.y0 + o.dy * go
            local ax, ay = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
            if ax and o.told and math.sqrt((ax - o.told[1]) ^ 2 + (ay - o.told[2]) ^ 2) > 1.2 + 2.5 * (o.last or 0.0) then let_go(o, "the game has him somewhere else")
            else
                local mx, my = x - v.x, y - v.y
                local l = math.sqrt(mx * mx + my * my)
                if l > 0.01 and not o.stop and d.ray(h, v.x, v.y, v.z + 0.2, v.x + mx * (l + 0.3) / l, v.y + my * (l + 0.3) / l, v.z + 0.2, 17) then
                    o.stop = true
                    d.log("batclaw: something is in his way, he stops there")
                end
                if not o.stop then
                    local g = lerp(o.g0, o.g1, smooth(u))
                    if o.down then
                        local _, _, gz = d.ray(h, x, y, g + 0.9, x, y, g - 1.2, 17)
                        if gz then o.g1 = o.g1 + (gz - o.g1) * (1.0 - math.exp(-18.0 * dt)); g = o.g1 else o.stop = true end
                    end
                    if not o.stop then
                        o.last = l
                        v.x, v.y, v.z = x, y, g + v.rest + o.high * 4.0 * u * (1.0 - u)
                        v.ground, v.level = g, g
                    end
                end
                if X.first("queue_them") then game("ENTITY::_SET_ENTITY_COORDS_NO_OFFSET_DEFERRED", "h,v3,b,b,b,f32->", h, v.x, v.y, v.z, false, true, true, -1.0) end
                o.told = o.told or {}
                o.told[1], o.told[2] = v.x, v.y
            end
            local fx, fy = o.dx, o.dy                                            -- on his way he looks where he goes, then to Batman
            if o.down and C.x then fx, fy = C.x - v.x, C.y - v.y end
            local quick = (o.down and 3.5 or 15.0) * dt
            o.face = wrap(o.face + clamp(wrap(math.atan2(-fx, fy) - o.face), -quick, quick))
            d.turn_to(h, o.face)
            if X.first("turn") then game("PED::SET_PED_DESIRED_HEADING", "h,f32->", h, o.face) end
        end
        o.near = math.sqrt((v.x - (C.x or v.x)) ^ 2 + (v.y - (C.y or v.y)) ^ 2)
        local body = X.flesh(h)
        if #body.list < 4 or (body.bad or 0) > 2 then let_go(o, "his body can't be moved"); return end
        local _, _, raw = M.hips(clip, t, false)
        up.raw, up.now = raw, raw
        if v.from and v.up0 then up.now = v.up0 + (raw - v.up0) * smooth(v.from / 0.10) end
        v.up = up.now
        v.w = (v.w0 + (1.0 - v.w0) * smooth(v.time / 0.09)) * (o.fade and 1.0 - smooth(o.fade / 0.32) or 1.0)
        if not o.seen and v.w > 0.95 and X.drawn and o.t > 0.12 then             -- as he was drawn last: bent over, his head is far ahead of his belly
            local _, ahead = X.drawn(h, body)
            if ahead then o.n, o.top = (o.n or 0) + 1, math.max(o.top or 0.0, ahead) end
            if (o.top or 0.0) > 0.22 or (o.n or 0) > 40 then
                o.seen = true
                if o.top > 0.22 then f.sees, body.how = true, body.how or 1 end
                d.log(string.format("batclaw: his body %s (head %.2f m ahead of the belt)", o.top > 0.22 and "moves with it" or "DOESN'T MOVE with it", o.top))
            end
        end
        X.pose_of(v, h, body, clip, t, up, v.w, 0.0, 0.0, 0.0, 0.0, feet, nil)      -- where his feet are is kept with it: a strike goes on from there
    end
    local function take(px, py, pz)
        local f, h = bat.fight, s.h
        local X = f.lend
        if not vise.native.handle_valid(h) then return false end
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if not x or not X.there(h) or f.down[h] or game("PED::IS_PED_RAGDOLL", "h->b", h) == true then return false end
        local v = f.shook[h]
        if v and v.taken then return false end
        if not v then
            v = { quats = {}, legs = { l = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 }, r = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 } }, w = 0.0 }
            f.shook[h] = v
            pcall(vise.anim.pose.clear, h)
        end
        v.w0, v.fade, v.free, v.told, v.flinch, v.own, v.comes, v.wide = v.w or 0.0, 0.08, nil, nil, nil, nil, nil, nil
        v.from = v.w0 > 0.05 and 0.0 or nil
        if v.from then for _, q in pairs(v.quats) do q[5], q[6], q[7], q[8] = q[1], q[2], q[3], q[4] end; v.up0 = v.up end
        v.mir, v.turn, v.power, v.dx, v.dy, v.x, v.y, v.z, v.time, v.clock = false, 1.0, 1.0, 0.0, 0.0, x, y, z, 0.0, 0.0
        local _, _, gz = d.ray(h, x, y, z + 0.2, x, y, z - 1.8, 17)
        v.ground = gz or z - 1.0
        v.rest, v.level, v.moved, v.room, v.far, v.taken = z - v.ground, nil, nil, 99.0, 0.0, him
        for _, n in pairs(v.legs) do n[4], n[5], n[6] = n[1], n[2], n[3] end
        local dx, dy = s.tx - x, s.ty - y
        local go = math.sqrt(dx * dx + dy * dy)
        local l = math.max(0.1, go)
        dx, dy = dx / l, dy / l
        local _, all = M.hips(clip, clip.seconds, false)
        local scale = math.min(1.0, go / all)
        local fly = math.max(0.0, go - all * scale)
        local over = fly > 0.8 and hop(h, x, y, z, s.tx, s.ty, s.ground, fly) or 0.0
        if over > 0.0 then d.log(string.format("batclaw: over something, %.1f m high", over)) end
        v.claw = { t = 0.0, x0 = x, y0 = y, dx = dx, dy = dy, scale = scale, fly = fly, air = clamp(fly / S.PULL, 0.16, 1.2), g0 = v.ground, g1 = s.ground, high = math.max(clamp(fly * 0.045, 0.0, 0.55), over),
            face = game("ENTITY::GET_ENTITY_HEADING", "h->f32", h) or math.atan2(-dx, dy) }
        if X.first("calm") then game("TASK::CLEAR_PED_TASKS", "h,b,b->", h, true, false) end
        if X.first("stand") then game("TASK::TASK_STAND_STILL", "h,i32->", h, 3000) end
        if f.disarm then pcall(f.disarm, h) end
        bat.target.hurt(h)
        f.last = math.max(f.last or 0.0, 3.5)
        f.fx.cue("kick_body", 0.6)
        f.fx.puff(x, y, v.ground, 0.6, 0.6)
        d.shake(150, 190)
        if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:moment", { what = "batclaw", h = h }) end
        return true
    end

    -- ===== Batman =====
    local bone, hand = {}, nil
    -- for whoever wants to know: "shot", "sits", "over". Where Batman stands and where the other one is
    local function tell(state, px, py, pz)
        if vise.events and vise.events.emit and s then pcall(vise.events.emit, "batman:claw", { state = state, h = s.h, x = px, y = py, z = pz, tx = s.line.bite[1], ty = s.line.bite[2], tz = s.line.bite[3] }) end
    end
    function C.step(ped, px, py, pz, dt)
        local o, z = s, s.line
        C.x, C.y = px, py
        o.t = o.t + dt
        z.time = o.t
        for _, b in ipairs(WALK) do game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, b, true) end
        local x_ = vise.input.pad_is_down("X") == true
        if (x_ and not o.x_ or vise.input.just_pressed("R") == true) and o.bit then o.again = true end      -- the strike after it: pressed already
        o.x_ = x_
        -- where the claw goes: his chest, wherever he is by now
        local v = bat.fight.shook[o.h]
        local tied = o.bit and v and v.claw and not v.claw.fade
        if not o.bit or tied then
            local x, y, q = nil, nil, nil
            if vise.native.handle_valid(o.h) then
                if not bone[o.h] then bone = { [o.h] = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", o.h, vise.joaat("skel_spine4")) or -1 } end
                if bone[o.h] >= 0 then x, y, q = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", o.h, bone[o.h]) end
                if not x or x == 0.0 and y == 0.0 then x, y, q = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", o.h, true) end
            end
            if x then
                z.bite[1], z.bite[2], z.bite[3] = x, y, q
                z.x, z.y, z.z = x, y, q
            else o.lost = true end
        end
        if not o.told then o.told = true; tell("shot", px, py, pz) end
        local r = o.fast
        if r then                                                                -- out of a run: he comes to a stop, and doesn't slide into the one who comes
            local e = (1.0 - math.exp(-BRAKE * o.t)) / BRAKE
            local x, y = r.x + r.vx * e, r.y + r.vy * e
            local _, _, gz = d.ray(ped, x, y, r.level + 1.2, x, y, r.level - 1.0, 17)
            if gz and math.abs(gz - r.level) < 0.45 and not r.stop then
                r.level = gz
                bat.fight.lend.move_to(ped, px, py, pz, x, y, gz + r.rest, dt)
                if bat.fight.edge then r.stop, bat.fight.edge = true, nil end      -- a wall: here
            else r.stop = true end
            if o.t > 0.45 or r.stop then o.fast = nil end
        end
        if o.t >= SHOT and not z.shot then
            z.shot = true
            bat.fight.fx.cue("swing_punch", 0.7)
            d.shake(90, 130)
        end
        if o.t >= o.fly and not o.bit then
            o.bit = o.t
            if not o.lost and take(px, py, pz) then tell("sits", px, py, pz); d.log(string.format("batclaw: the claw sits, he is pulled over %.1f m", o.far))
            else o.lost = true; d.log("batclaw: it doesn't hold, he fell or is gone") end
            v = bat.fight.shook[o.h]
            tied = not o.lost and v and v.claw
        end
        -- he turns to him
        local bx, by, bz = z.bite[1] - px, z.bite[2] - py, z.bite[3] - pz
        local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or o.heading
        local turn = clamp(wrap(math.atan2(-bx, by) - h), -9.0 * dt, 9.0 * dt)
        h = wrap(h + turn)
        if math.abs(turn) > 0.001 then d.turn_to(ped, h) end
        d.body.yaw = h
        local n = math.max(0.3, math.sqrt(bx * bx + by * by + (bz - 0.45) ^ 2))
        local fx, fy = -math.sin(h), math.cos(h)
        o.d[1], o.d[2], o.d[3] = (bx * fy - by * fx) / n, (bx * fx + by * fy) / n, (bz - 0.45) / n
        -- the line, from where his hand is in this picture. It lets go when he is on the ground again
        local near = tied and v.claw.near or 0.0
        if C.z and o.bit and (not tied or v.claw.down or v.claw.near and near < 1.9 or o.t - o.bit > 1.6) then C.z = nil end
        d.cable.on = false
        if C.z then
            hand = hand or game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat("skel_r_hand")) or -1
            local ax, ay, az = nil, nil, nil
            if hand >= 0 then ax, ay, az = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, hand) end
            if ax then nel.rope(d.cable, z, ax, ay, az) end
        end
        k = 1.0
        d.body.weight = math.max(d.body.weight, math.min(1.0, o.t / 0.15))
        d.pose(ped, dt, { throw = true, angle = -0.6, turn = 0.0, speed = 0.0, load = 0.0, land = 1.0, fall = 0.0, hurry = 0.30 })
        local since = o.bit and o.t - o.bit or 0.0
        if o.bit and since > (o.lost and 0.22 or 0.42) and (not C.z or o.again and near < 5.0) or o.t > 4.0 then      -- the strike: as soon as he is near enough for it
            local f = bat.fight
            tell("over", px, py, pz)
            s, C.z = nil, nil
            d.cable.on = false
            d.mode("idle", "the pull is over")
            if not f.no then                     -- into his guard, out of this very pose
                local still, low = {}, extra.skel_root.pos.z
                for b, q in pairs(mine) do still[b] = q end
                d.give(ped, dt)
                k = 0.0
                C.clean(ped)
                f.lend.around(ped, px, py, pz)       -- who is here now: he is
                if f.enter(ped, px, py, pz, { bones = {}, still = still }, low) then
                    if o.again then f.queue, f.press = 0.40, nil end
                    d.foot(ped, px, py, pz, dt)
                end
            end
            d.log("batclaw: over" .. (o.again and ", and straight into the strike" or ""))
        end
    end
    function C.running() return s ~= nil end

    -- ===== his body. Legs, hips and back are those of the aimed throw; the arm with the gun is led to the line and back =====
    local at = table.create(7, 0.0)
    local function put_one(name, r) local q = mine[name]; r.x, r.y, r.z, r.w = q[1], q[2], q[3], q[4] end
    local function arm(rows, o)
        local how = smooth((o.t - 0.13) / 0.11)
        if how <= 0.0 then return end
        local A = T.cape.r.arm
        for i = 1, 7 do at[i] = i == 4 and 1.0 or 0.0 end
        for _, c in ipairs(T.cape.spine) do T.chain(at, c[1], c[2]) end
        T.chain(at, A[1][1], A[1][2])
        local q1, q2, q3, q4 = at[1], at[2], at[3], at[4]                        -- the collar bone, the arm hangs on it
        T.chain(at, A[2][1], A[2][2])
        local sx, sy, sz = at[5], at[6], at[7]
        T.chain(at, A[3][1], A[3][2])
        local e1 = math.sqrt((at[5] - sx) ^ 2 + (at[6] - sy) ^ 2 + (at[7] - sz) ^ 2)      -- how long the upper arm is, and the forearm
        local ex, ey, ez = at[5], at[6], at[7]
        T.chain(at, A[4][1], A[4][2])
        local e2 = math.sqrt((at[5] - ex) ^ 2 + (at[6] - ey) ^ 2 + (at[7] - ez) ^ 2)
        local hx, hy, hz = at[5] - sx, at[6] - sy, at[7] - sz                    -- where the recording has his hand, from the shoulder
        local D = o.d
        local pull = o.bit and smooth((o.t - o.bit - 0.05) / YANK) or 0.0
        local on = o.bit and smooth((o.t - o.bit - 0.18) / 0.75) or 0.0
        local kick = o.t > SHOT and (o.t - SHOT) / 0.05 * math.exp(1.0 - (o.t - SHOT) / 0.05) or 0.0
        local far = (e1 + e2) * (0.965 - 0.10 * kick)
        -- pointed at him: straight on. Pulled: beside his ribs, the elbow behind him
        local gx, gy, gz = lerp(D[1] * far, 0.10 + 0.05 * on, pull), lerp(D[2] * far, 0.10 + 0.10 * D[2] - 0.12 * on, pull), lerp(D[3] * far, -0.27 - 0.04 * on, pull)
        gx, gy, gz = lerp(hx, gx, how), lerp(hy, gy, how), lerp(hz, gz, how)
        local l = math.max(0.05, math.sqrt(gx * gx + gy * gy + gz * gz))
        local r = clamp(l, 0.16, (e1 + e2) * 0.985)
        gx, gy, gz = gx / l, gy / l, gz / l
        -- the elbow: down, a little out, and back when he pulls
        local px, py, pz = 0.35, -0.25 - 0.75 * pull, -1.0 + 0.55 * pull
        local dot = px * gx + py * gy + pz * gz
        px, py, pz = px - gx * dot, py - gy * dot, pz - gz * dot
        local m = math.max(1e-4, math.sqrt(px * px + py * py + pz * pz))
        px, py, pz = px / m, py / m, pz / m
        local ca = clamp((e1 * e1 + r * r - e2 * e2) / (2.0 * e1 * r), -1.0, 1.0)
        local sa = math.sqrt(1.0 - ca * ca)
        local x1, x2, x3 = gx * ca + px * sa, gy * ca + py * sa, gz * ca + pz * sa      -- along the upper arm
        local y1, y2, y3 = gx * sa - px * ca, gy * sa - py * ca, gz * sa - pz * ca      -- the side the forearm bends to
        local z1, z2, z3 = x2 * y3 - x3 * y2, x3 * y1 - x1 * y3, x1 * y2 - x2 * y1
        local a, b, c, w = nel.axes(x1, x2, x3, y1, y2, y3, z1, z2, z3)
        a, b, c, w = mul(-q1, -q2, -q3, q4, a, b, c, w)
        local u = rows[A[2][1]].rot
        u.x, u.y, u.z, u.w = d.between(u.x, u.y, u.z, u.w, a, b, c, w, how)
        local bend = math.acos(clamp((r * r - e1 * e1 - e2 * e2) / (2.0 * e1 * e2), -1.0, 1.0)) * 0.5
        u = rows[A[3][1]].rot
        u.x, u.y, u.z, u.w = d.between(u.x, u.y, u.z, u.w, 0.0, 0.0, math.sin(bend), math.cos(bend), how)
        nel.hold(D, how, 0.0, 0.0, 0.0, 1.0)
        for i = 2, 4 do
            local q, t = rows[A[i][1]].rot, mine[A[i][1]]
            if t then t[1], t[2], t[3], t[4] = q.x, q.y, q.z, q.w end
        end
    end
    function C.clean(ped)
        nel.low = nil
        if not added then return end
        added = false
        for name, row in pairs(extra) do
            if d.set[name] == row then d.set[name] = nil; if ped then d.clear(ped, name) end end
        end
    end
    local before, lower = 0.0, {}
    function C.put(ped, rows, set, dt, time)
        local fresh = time < before
        before = time
        if not s and (fresh or d.mode() ~= "idle") then k = 0.0 end
        if k <= 0.0 then C.clean(ped); return end
        local o = s
        if o then
            local R, c = bat.moves, bat.clips.aim_stand
            local t, since = o.t, o.bit and o.t - o.bit or 0.0
            -- the hand to the belt, then out to the front with a step: two moments of the aimed throw, one goes over into the other. The pull is its swing backwards
            local b = 0.95 - 0.19 * smooth((since - 0.05) / YANK) - 0.10 * smooth((since - 0.18) / 0.75)      -- and slowly on, as long as the line pulls
            local a, la = math.min(0.17, t * 1.25), math.min(0.42, t * 1.75)
            local legs, top = smooth((t - 0.16) / 0.16), smooth((t - 0.11) / 0.13)
            for _, name in ipairs(names) do
                local q = mine[name]
                if c.bones[name] then
                    local low = lower[name]
                    if low == nil then
                        low = name == "skel_pelvis" or string.find(name, "thigh", 1, true) ~= nil or string.find(name, "calf", 1, true) ~= nil or string.find(name, "foot", 1, true) ~= nil
                        lower[name] = low
                    end
                    local x, y, z, w = R.turn(c, name, low and la or a)
                    local e, f, g, h = R.turn(c, name, b)
                    q[1], q[2], q[3], q[4] = d.between(x, y, z, w, e, f, g, h, low and legs or top)
                else q[1], q[2], q[3], q[4] = M.turn(fists, name, 0.0) end
            end
            local function high(t_)
                local f = clamp(t_ * c.fps, 0.0, c.frames - 1.001)
                local i = math.floor(f)
                return lerp(c.up[i + 1], c.up[i + 2], f - i) / 10000
            end
            extra.skel_root.pos.z = lerp(high(la), high(b), legs)
            nel.low = extra.skel_root.pos.z
        end
        for _, name in ipairs(names) do
            local row = rows[name] or extra[name]
            if not row then
                row = { rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }
                extra[name] = row
                if added then set[name] = row end
            end
            if name ~= "skel_pelvis" and name ~= "skel_spine_root" then put_one(name, row.rot) end
        end
        if not added then added = true; for name, row in pairs(extra) do set[name] = row end end
        if o then                                                                -- the arm is worked out on his back as it will be; the tilt of all of him comes later (waist)
            local r = rows.skel_spine_root.rot
            local x, y, z, w = r.x, r.y, r.z, r.w
            put_one("skel_spine_root", r)
            arm(rows, o)
            r.x, r.y, r.z, r.w = x, y, z, w
        end
    end
    function C.waist(rows)
        if k <= 0.0 then return end
        for _, name in ipairs({ "skel_pelvis", "skel_spine_root" }) do put_one(name, rows[name].rot) end
    end
    function C.drop(ped) s, C.z, marked, k = nil, nil, nil, 0.0; C.clean(ped) end

    if vise.events and vise.events.on then
        pcall(vise.events.on, "batman:crime", function(p) if type(p) == "table" then crime = p.state == "starts" or p.state == "seen" end end)
    end
    -- a strike has hit him while he was pulled: from here on the fight has him
    table.insert(bat.fight.events, function(kind, a)
        local v = kind == "hit" and bat.fight.shook[a]
        local by = bat.fight.bladed and bat.fight.bladed[a]
        if v and v.claw and by ~= bat.fight.now then     -- (not a batarang: that one only counts, he goes limp by himself)
            v.claw, v.taken = nil, nil end
    end)

    -- ===== it hangs on the takedown out of the glide: the same mode, the same places in the main script =====
    local W = d.swoop
    local function net(n, f)                     -- a mistake in here switches only this off
        return function(...)
            if C.dead then return end
            local fine, a = pcall(f, ...)
            if fine then return a end
            d.log("batclaw: off, " .. n .. ": " .. string.sub(tostring(a), 1, 180))
            C.dead, C.z, k = true, nil, 0.0
            pcall(C.clean)
            d.cable.on = false
            if s then
                s = nil
                if d.mode() == "swoop" then d.mode("idle", "a mistake") end
            end
        end
    end
    local put, waist, step, drop, look = W.put, W.waist, W.step, W.drop, bat.target.step
    local C_put, C_waist, C_step, C_drop, C_look = net("put", C.put), net("waist", C.waist), net("step", C.step), net("drop", C.drop), net("look", C.look)
    C.fire = net("fire", C.fire)
    function W.put(...) put(...); C_put(...) end
    function W.waist(...) waist(...); C_waist(...) end
    function W.drop(...) drop(...); C_drop(...) end
    function W.step(...) if s then W.v = 0.0; C_step(...) else step(...) end end
    function bat.target.step(...) C_look(...); return look(...) end
    return C
end

P.clips = {
    claw_him = {
        fps = 60, frames = 91, marks = { kind = "victim", pre = 1, post = 1, lean = 0.11, fly = 0.2, land = 0.36, bent = 0.86 },      -- CMU 104_13
        bones = { "skel_head", "skel_l_calf", "skel_l_clavicle", "skel_l_foot", "skel_l_forearm", "skel_l_hand", "skel_l_thigh", "skel_l_toe0", "skel_l_upperarm", "skel_neck0", "skel_neck1", "skel_neck2", "skel_pelvis", "skel_r_calf", "skel_r_clavicle", "skel_r_foot", "skel_r_forearm", "skel_r_hand", "skel_r_thigh", "skel_r_toe0", "skel_r_upperarm", "skel_spine0", "skel_spine1", "skel_spine2", "skel_spine3", "skel_spine4", "skel_spine5", "skel_spine_root" },
        still = { skel_spine6 = { 0.00000, -0.00000, 0.11208, 0.99370 } },
        data = "JAF6/wbzAAAAAMXAHPNlpZbf8/ukAmhZAAAAAOQgNSVn8WwI8/NVFnMiGv9DAAEs6O7MuVvmpgImAan4PQGk/kj2CQES/q37wgbNXNPlAAAAAHbVMREGUajeExGu+ltpAAAAAHNaePYb6tLqqwei/wEIBwDl/zcYCTE/O8US3QFR/90O6QF2/4r6pwLV/438qAIDANb/"
            .. "ggFO/0YMNgHd/iIX0+UYrD75xwBl/8TyAAAAANe41/OFpWPfQPtBAo9aAAAAAB4bDSdO9NAHv+1HEZst9P4qAOowCuaQvpPekAIKAgL59wDa/yX2hwDs/lP74AUZXAriAAAAAADcqhFZUDTe8w7v+j1oAAAAABdaZ/a+6a3sgAbPAKsGBwDl/zcYKzUdN6YZpgLO/6AP"
            .. "qAIDAE/7qQOq/6L8rQPq/+v/LgJy/hUMlQHX/fEWCuKFrCD6awBR/4DyAAAAAGuzsPSwpSPfefvxAcZaAAAAAIkZsyaU9c8ItuhbC4w3Fv8aAFQwguAXw0zZUgKkAgv5nAC9AMj1BwCN/9r6tQSVWnfeAAAAAADi5BHsT9vd/Qrm/D5lAAAAADhZPvfz6fbtxwaqAjgF"
            .. "CADl/+AbYjeQMpIfbgNDAG4QZwOHAB/8oQTO/8b8ogQfAA4AygLn/fYL/QEi/dIWd94lrEv7KQD6/gfyAAAAAMWydfXkpeTevP7BAkRZAAAAAEcaZiV79GgJZuXjBMA+Xf80AFAsWN5IxrzWcQJhA0z5NQAXATb1ff95/wn6YAOTWLXaAAAAABLk+xGhT6XdkwPTAVNg"
            .. "AAAAAEhY9vh36pDu6AoUBL0FCgDm/8gj4jcwLlckMAS1AN8QHgQIAZP8jQUQAP38iQVxAEUAVwOK/SMMZgKd/P4WtdqHq6D8BACB/qTxAAAAAC22A/YdprLe9wTgBVRXAAAAAGwa6SPy8rEH2uQZACBDZf9uACssndsoya3UvgIKBHD5zf/0AK30AP/h/lH5FgKhVUbX"
            .. "AAAAAGXjFhJtT5XdjPfPB/dWAAAAAMZX3vrH6r/ufQ+FBDAGDQDk/3cxVzYTKzko6QRwAUMRyATRAfn8YAahACv9UQYQAXIA0gNi/VYMzgJR/DAXRtcNqur93f8e/lfxAAAAAGa8evaApoDeHQ75COhUAAAAAGgaqiK68RwF++Z6/XJE0P81ADUj5tjuy77TGwPTBFT5"
            .. "gf8WASH0kP6N/rT49gCPUqbUAAAAANzlKhJMT5XdbPCZCjFKAAAAAFlXxfvf6vfuJRG9BPMEHQDH/+E7hjPKKBUrnAV3ArgRZgXmAnH9JgcvAUH9DQerAYgATwQP/X8MKgPa+1gXptRTqAr/uf8V/h/xAAAAAP3D0PbKplvehxF5C7tSAAAAAFEaGyLo8OMC3ury/d9D"
            .. "7/8hAMkesdV6zo/S8QLhBOf4Uf8xAX/zYP6d/iP4cwCIT4PSAAAAAMbpbRIhT7XdkPIBC7xHAAAAAE9V5/si68Xv1g2iBjYCTQB5/ww1uDA6KFwuLgZFA/MR5wW+A639xwfcAXH9ogdjArkAqAQc/dAMhAPL+6gXg9Kfpo3/pf/e/ffwAAAAAMrJC/c3pzneiQ27DetR"
            .. "AAAAACMaxSGZ8BkBou+fAKpC9f8eAEUceNFF0c3ROANZBWf4Mf9FAezyKf5s/qz3RgDfTBfRAAAAANTsnhIJT9Pd7PyaCeZNAAAAALVTnPtA65TwFgoDCO/+rgDt/qgoyS0OKLswrwYsBFISVgavBBD+VghRAov9KAjiAtIABQXh/AoNyQN2++AXF9ELpbr/vv+o/ezw"
            .. "AAAAAJPOZPd7pxHe1QejD5NQAAAAAAYaWCHA8M//GfP0ApFA+P8bALsbTc9h0ynRmwODBdr3OP/fAHXyLP7f/WH33gA2S9HPAAAAAK/u2xLnTgPeoQN8BcVQAAAAAMBRCftv6xbx6gjeBgr80wCj/qgevCpFKJoz+QYyBGcSnwa7BCX+rQi+Asf9eAhUAw4BJwU5/UcN"
            .. "BQS++x0Y0c9TpCL/3f+f/dTwAAAAAM/Msfefp/DdxQKxETBSAAAAAAkayyA/8QH/TfRWBA1A+P8bACgca80z1U/QugNKBan3Tf9rAB/yUf57/RP30AEtSufOAAAAAGPtEBPCTjnecAec/8BRAAAAAL1PZfrI61Px2AjUBOH6jwDq/iIX0SeEKGQ2Gwf0AzESxgZ/BO/9"
            .. "2AggAyf+nAi4A20BKQXP/a0NNgRN/IIY5877ozD+6P+i/cHwAAAAAP/MJ/jap7vdDAKEET5WAAAAAGEaJyAK8qv+ufQABjk++f8bADcYncz91gPQswMiBdj3Uv8+ABnyYP5d/fj2pQIoSTzOAAAAAGbqPhPNTmvegQk9+nZRAAAAANFNuvlF7FbxMAn9AvP6IQB+/x8U"
            .. "eiR4KWI4QAfiA0gS7QZwBAf+Bwl2Azr+xQgRBIABNQUg/qwNWwSV/IEYPM6Mo1v98f+l/aDwAAAAAHTKf/gOqJLdRwAMEvZXAAAAAO4afB8M87H+fPXzBgU++f8bADcYJ8xA2AfQswMEBQL4WP8YAPXxb/5C/bz2eQOBSNnNAAAAAKrnXhPmTpLeVAo89/xQAAAAAA5M"
            .. "+PjP7CzxdAnAACD71f/f/40SgyEzKto5VgfYAz8SAwdoBP79IAm4A27+2ghVBLUBOQVu/t4NdwTf/LMY2c1Fo4f8+f+0/W/wAAAAABDIz/hOqGjdLv70Em9ZAAAAAFEbzh5A9P3+EPYaB7E9+f8bAFcYhMuF2TzQqAPdBFj4Zf8DANTxg/5C/W32fARDSLPNAAAAAIDl"
            .. "fRMdT7besQp49rpQAAAAAHRKDfhg7d7wkAna/SH7y//x/80SgR5UK9g6YAeuA3ISEAc/BDH+MAncA57+6Ah6BOQBOQWi/usNiAQP/b8Ys801o4T7AgDJ/UDwAAAAAILFIPmdqDrdC/1TE5FaAAAAALAbIR6Q9XL/C/YnB1A9+P8bAO8Y/srF2rrQqwPJBLT4f/8IALrx"
            .. "nf5Y/SX2wQUkSLnNAAAAAJvjmBNpT9jeFgsr9nlQAAAAAOdIA/fk7YHwDgn6+gn7w//z/xkSwRvHLGk7bQdhAwITIwfzA8L+SQnsA7f+/giMBP0BPwW0/rQNkwQf/YkYuc0roz/6CwDD/RnwAAAAAHXDU/nlqBjdcPyCE5xbAAAAADIcfB3V9uz/efUQB9o8+P8bAGMZ"
            .. "YMq420/R1gPmBOj4kf8IAJPxp/5L/eD1+gYcSLnNAAAAAOThrhOvT/jemQqQ9odQAAAAAIFHAfZK7jPwOghk+Cv7v//z/74RqxknLrk7eAcGA28TNQeaAzD/YAnvA93+FgmQBCMCRAXJ/pkNnwQy/W4Yuc06owb5FgC7/dPvAAAAAPTBXvkfqQjd3Px6E1dcAAAAALIc"
            .. "1BwY+GsA/PNbBsQ8+P8bAAIaSslp3MXRCAQEBTv5pv///0XxtP40/WD1jgeCSNXNAAAAAFrgwhPdTxnfhwqk9ldQAAAAAPZFCfWM7gLwwAfu9dD7z//w/zYTUxhKLyc8YgeqAocTJwc8A0j/TgndAxL/BQl9BFgCMgXx/q0NmgRd/YIY1c2Go3L4FgCh/c/vAAAAAN/A"
            .. "dfloqe/cPf10EzddAAAAAB0dIhxi+fcAM/KSBfE7+P8bAGYawMgE3ZTSLQQzBT/5nP/3/0Hxo/4P/Vj1pwj2SPHNAAAAAPje0xMcUDjfQQrf9lJQAAAAACNEFfSs7vHvAQcX80L8z//w/yUT5BaKMEc8ZgcaAvITNgetArT/YgnNAyv/GglvBHECMQUL/3oNoQR2/VAY"
            .. "8c3so1n3IQCV/cLvAAAAAADAa/mgqefcuv1gE+ldAAAAAHkdWRvC+pcBk/CLBEU7+P8bANga+MdR3TrTQQQrBUT5oP/J/ybxqv7f/Dj1gAmjSQXOAAAAAJTd4hNZUFPfLQrs9m1QAAAAAINCFfOt7vvvVAYy8BT9xv/y/2ASuxXBMTs8VAd6AQwUMQcMAs7/XAm8A2b/"
            .. "FQleBKwCHQVR/4UNpAS//VsYBc6ApID2LwCV/bjvAAAAAA6/UPngqeTcP/5FE1peAAAAANAdZxpK/FcCHe9WA9I6+P8bAKcbGsd23QvUPwQBBVD5p/+V/xfxvP65/CL1Ggp2ShbOAAAAABjc7hOpUGrfQgrY9ohQAAAAABFB9fGP7iHw1AU47U3+yv/x/7MSeBQjM787"
            .. "OwfWAA4UJQdnAdD/TgmsA6D/CAlMBOYCAwWi/5UNpAQU/msYFs4ypeb1MwCl/b7vAAAAAEC+Lvk4qt7ckP5OE81eAAAAADoeLhkK/kUD4O3vAV46+P8bAHAcXsZ53UzVEwS9BGL5pP9x/yzxyv61/DT1ZwpfSz7OAAAAAH3a9hMcUX7fdQqq9qpQAAAAALM/nfBN7mHw"
            .. "iAU/6uP/3//t/5kU4BLVNJA6JAdEACoUGQfTAOz/QAmmA7z/+whFBAID6gTm/38NogRc/lUYPs7mpZn1MQDI/cbvAAAAAMy98viYquHcs/6AE3lfAAAAANIeghcGAGwEBe1cANM5+P8bAMccw8Uf3cnWsANCBGv5l/9L/0Hx2v7J/En1PQpVTI7OAAAAALnY9BOeUYzf"
            .. "rgpz9udQAAAAAHM+9u7g7brwlwVh5/EB4f/t/9IUPRGlNq04/wbS/z8U/QZeAAAAHgm4A9f/1whVBB0DxAQ+AGsNmgS8/kIYjs6GpsP1LgDl/dbvAAAAABO9nvgIq+zc/v6SE+9fAAAAAI4fHBUwAtEFZOww/3Q59/8bAKgdN8Vw3KDYUAPOA1b5hf8h/1Dx5P7V/GP1"
            .. "2gkBTcLOAAAAAGjW6BMnUpzfXAvi9d9QAAAAAA497+w77S3xVgUP5eUEpf/5/18PABDDOAY23gaD/0cU4gYNAAgA/QjoA/b/tAiDBD0DnwSoAGYNlwQs/zwYws7xpib2JwAO/tDvAAAAAMi8P/iRq/TcdP+HE3pgAAAAAFMgihFIBGcHp+yf/rY49/8bAEoez8SX2+Xa"
            .. "6AJXA2L5ef8N/0/x8/79/Fz1JAk2TfvOAAAAAMfTwhPCUq7fYwwI9cxQAAAAADc8oeoy7Nrx5QSx49oIXP8IAL0I1A42O/gxugaX/2MUvQYeACQAzwgzBAwAgQjLBFMDegT7AF8NjwSH/zYY+87sptz2QQAe/rrvAAAAAFe9CfgRrOrcg/+0E/JgAAAAANEh1gzpBewI"
            .. "v+3S/VI39/8bAKkeH8av2ord4AIGA235lP/F/ifxIP/Z/Cr1DAh8TZzPAAAAAP3QhBNlU8zfogzH9B9RAAAAAGM7aOi86uPyqQTK4o8NVP8JAAII4Q3nPfYsaQbN/8AUaAZOAIEAaAh9BCUAFQgNBWsDOgRIAUENawTk/xgYnM+2pvT3XAAh/pjvAAAAAKy+8PeorMbc"
            .. "0P/NEz1hAAAAAOojCwjCBh4KRe+W/KI19/8bANoetMgI2vXgIgMSA3b5xP+0/ufwSP/F/N30tgYbTj7QAAAAABnONBMHVPTfVwvO9ZxRAAAAADA6lOYj6Rb0xAT44aATav8FAAoK9Q3IQCUnBAb2/y8VAAZuAPEA6QeNBDEAlQcUBXgD9QNnARUNMgQXAO0XPtDNpkr5"
            .. "dQAP/orvAAAAANfA0Pc6raLc1P8QFFlhAAAAAPslywTQBvgKBPGv+qQz9/8bAN0eAsun2VnkbwMwA0z55v+O/qzwYv+N/Kv0TgUqT9HQAAAAAMXLzhKHVBDgSAl592tSAAAAABA5XeXa5+f0fAUH4d0a2v/u/yYUCw8NQwIhhAWu/24VhgUdADEBVQecBE8AAAcaBZYD"
            .. "kgPVAfYM9wOeAM8X0dBWp7L6twAk/l/vAAAAAOPD2Pe8rWXc2/9aFDthAAAAAA0oTQOHBsoL9fJT+H4x9/8bAKcegc0d2onnxAPzApL5SgA3/nvwyv9Y/Ff0yAOUUETRAAAAAAXKZhL+VCjgnwfW+DRTAAAAALQ34eTl5jT1MwaA4PEiNQDc/zscqxDnRAgbzgRB/4cV"
            .. "2QSi/0kBggZ2BHMAMAblBLoDDgNEAvAMnQMxAckXRNFNqDj87ADo/VzvAAAAAIbHqfdTrjHc+f+CFPpgAAAAAGgqmwKUBtcM8vQs9v4u9/8bAGQeS89/2kzrjARmAwz5iwDq/Qjw8v/I+xL0JAL1UeDRAAAAAEfJ7xFWVTHgpwai+QFUAAAAAJI2EuUs5kr14Qb04Jwq"
            .. "hADM/0MjthM2RocUOASu/pIVUAQD/1MB3wVlBLUAjgXJBPwDnALSAhQNXQPcAe0X4NEzqdz9LgE9/tvuAAAAAHbLuveuruvbpP/DFGhgAAAAAOcslQGiByYOlvZf9DYs9/8bAJcegtKM21/udgSlAgn6AQGl/bTvggDv+0DzywAPU13SAAAAABTKcxGeVS/gpQV9+s9U"
            .. "AAAAAOY06OW95Tz11Acq4lExkADK/z0k4hW6RhEPigM3/rwVqwN//n0BGAVNBNMAygSkBBoEGwJTAxENCwN+AukXXdL5qTX/cwEc/svuAAAAAEHPp/chr5jbLACOFIpfAAAAAG0vQv8tChcQt/dR80op9/8bAIMfrtUs3W3yHwXJAuv5WQE6/WvvzwBq+/7yeP/AU8nS"
            .. "AAAAALTM5hDvVSjg/gXA+l9VAAAAAGczj+ep5ZD05AjC5Eo3wwDP/9coSRjpRkQJBAP+/dsVKgM8/pwBfwQ0BP8AMwSABEcEvQGhAzINygLmAgoYydJrqogAvwED/p/uAAAAACDTkfd6rzvbjAA4FP1dAAAAAGsxnPu1DUAT8ff98QMm9/8aAMshpdpb3+j2oAWqAh/6"
            .. "rQGl/BvvKAHU+pPyGf6XVHfTAAAAAHLPVBA8VhjgpAb4/CJVAAAAAMoxVeon5hPzOAq859887AAlAEgs2hqpRp0DcgLc/RYWmwIP/tgB1gMOBCUBjQNPBG0EWwHZA0kNfwI6AyAYd9PpqucB5AG9/aLuAAAAACzWK/fKrwjbNAF4E6NbAAAAANoy2PdHEFoXT/ZB8L4i"
            .. "9v8aAAcmLN4F4Wb7NwYEA9H5xAFA/NPuMgEw+mryKP2eVQbUAAAAAAXRrQ+vVgTglQdoAPxSAAAAAMEvQO4z50fxTgv/6qhC2ACaALcpfx0XRjv9EwKD/YEWRAKu/UQCbwPtAzMBKAMnBHsEHwHvA0ENTQJiAxkYBtStq9gCOQKZ/XzuAAAAAFHX5fbyr+raXwJIEqNY"
            .. "AAAAADkz+vNNEDkb1PO77jYg9P8aACIsX+E/4m7+oAauAvj5BwJe+33ujgFc+QDyBPybVqfUAAAAAEXSzg7+Vs/fIgcXBCFNAAAAAAcuKPO26Dzv3A3B7rRHawB6ACchHB6eREn4hgFC/cAWvAFj/YQCyQLcAzgBhAIKBIAEvgAlBEYNAgK0Ax0Yp9RorPwD8wL1/SHu"
            .. "AAAAADTVLPfOr/rapwPcEItUAAAAAHQz/e7uDcwdg/Do7Tgf8v8ZANg0b+RL4UT9WAaFAIH6uQKS+QvuswJ8+EnxkvpnV4/VAAAAABDU8Q2vVn3fnQUKBqRGAAAAAMQrUfiW6tbs6xAC85pK3v99/9ESqR19QgD3bQDO/MYWrADZ/IsChAEABHMBPQEYBLsE6P8bBZYN"
            .. "hAHhBGsYj9XbrG4FDgOU/QTuAAAAAIPR2/b0r/LacgSqD3FPAAAAAI0y0eo9Cx8f+O2v7eAe8P8XAI8+KObu4ab/MAdOAWn61AJr+ZLtpwLh99TwHPk8WPzWAAAAAN7VNA1WV1DfwgYyBIVCAAAAAHoq1Pyi7FvqpxKC9kNL+v/C/2AWYBymQcPy0P8n/eUWCQAm/akC"
            .. "wQB0A5IBhAB/A9sEn/+1BNENHgGXBKYY/NYhreQGEQOJ/bftAAAAAMjKmvYJsAfbzwSfDSRNAAAAAA0yROpLCnofwuxy77EfBgADAPxEuOdr4QgBfQevAf36+AK8+VXtrAIJ+E3wCvjvWP7YAAAAAIzVOQwSWATfMwtKAetCAAAAAIUqMwCp7gjopBCF9/pJ+P+w/2EV"
            .. "ShinQPTuJf/A/e8WUv+w/bMC5//EAsABt//BAgkFWf8TBCIOqQATBPcY/tgArfYHFgOf/X3tAAAAABfCUPYesDHbsASICpVNAAAAAIkx9OymC/getey48cAheQCr/5ZFvegx4CYC6wc0Ap77TQNi+k/tzwKL+P7vGve7WUDbAAAAANLTSwu4WLbeGwt3AbRFAAAAAGIq"
            .. "8AFu8Crmzw5890tIBgDf/+sXrBIeQNXrd/4W/mMWn/74/SUCGf/MAQ0C+v67AVUFFf+AA7cOOgCcA4sZQNvsrOYIFAPK/SztAAAAAD64/fUzsGXbBgJTBbtNAAAAAOwwgPBFDqcdpexw9cYkzACE/+5BT+qf3ncD+wdXAqH8iwPu+mft8AIf+aLvj/e2WgbeAAAAAMjQ"
            .. "FAoZWUPePBK3/vpHAAAAAFUrCwKi8WDl/gpI9SpGBwDl/zcYXAtyP6vo5v3w/d0WEf7H/aECev4CARkCaf7nAGEF4/7mArIO2/8aA4YZBt7DrHEIHwPS/QXtAAAAACaxlPVAsMDbIwCcAT1PAAAAAIkwePOhEDIbq+x++kAoVwDj/5I4semd2/sDKwh+Ahr9twMi+2bt"
            .. "CgNJ+WzvYPiqWm3fAAAAAH7J+wgbWdvdmxPn/8VMAAAAACIs8gAu8knmgglp9B5GBwDl/zcYRwX2Plblpf2q/TsX1v19/QIDOf5XAA0CNP44AFUF2/5iApUOqf+fAmkZbd8SrKAHVgPE/bLsAAAAAESsUvUysBrcKv5oANVSAAAAAKsvZfUwEQQXp+vzBZ8slf93AI0q"
            .. "FuiJ2DcDmQiCAvH9DgT2+jPtVQMU+druoPlqVhbfAAAAADvH9QfFWHXdbRG2AQJQAAAAAOAst/9y8g3pGQsl+nNDBwDl/zcYvf92Pi/j9P2L/6UX//1i/2wDXf7//wgCXv7i/1AFQf8QAUgOoP8+AR0ZFt+6p2AGrQO4/UXsAAAAAACp+vQisG3c1PlwAwpWAAAAAAot"
            .. "gfahD+IR3ed0D/8xUv+0AB0hDuSz1RECNAl0Au3+mgSv+tXs0wPK+ArumvvLUtDcAAAAAFbHLAdjWBzdggxXA9xRAAAAAA4sdv/u8rrsqA7F/9NABwDl/zcYVvytPSziR/6+/xEXTv6c/9UCtf6B/y0Cvv5r/3UFjf9YAHUOr/94AEoZ0NwOpWYEDwTf/fzrAAAAALKn"
            .. "evQssKvcyvVXCAVXAAAAAGcpAPeCDXYNROMdFjo30P9qAPcWJN6A04cB4AllApz/aQW8+prshgTu+IHtkv17UFraAAAAALbI3AYyWP3cdAnvBANTAAAAACgqMQCu86TvSQ8bA+09BwDl/zcYpftAPSHhdf7e/lEWjf7A/hMCA//L/iECGP+6/mkFuv/o/7wOtv///5AZ"
            .. "Wtrno24CgQTX/ffrAAAAAHeo4fNCsN3cLPIpDY9XAAAAAGQmlPaLDD4KB98YHDA7IAAfAAQUL9ds0UwB9gquAnT/PAaN+kHsNAWi+D3thf84Tu/YAAAAAIbLswYWWO7c2gbPBrBTAAAAAPwoOgEy9AXxmA/NBUk5BwDl/zcYe/v9PGjghf73/csVr/7b/YsBPP8q/kYC"
            .. "XP8d/o4F1v+f/ygPuf+x//oZ79iFonsABAUm/vrrAAAAALGrY/NEsAzd8u/7DdpYAAAAALEl9/TBDSoI8tsXIWc9+f9RAKYWHdJZz/gAugtxAlf/SQeH+iPsKwbY+C7tTAEnTPLYAAAAAN/PswYMWPbcWQQ3CeBTAAAAADQp2QEJ9N/w8w+eB8MyBwDl/zcYoP14PJ/e"
            .. "Z/70/OkVpv7W/KsBQf+8/VwCaf+x/aQFx/+0/0APsv/K/xIa8tjWoLT+ZwU1/q7rAAAAAK6w3PI7sDvdGu6TDLxYAAAAAMAloPLDEKkHNdptJJk/5P9OAAEa488JzeoBegx6Asv/EAh/+rHr1gbR+ILsHgIeSqrZAAAAAH/T4AYeWBHdzwENDE1SAAAAANopAQJP86Pv"
            .. "oRDZCNUsCADl/5oaBwKUOybcNf5L/CcWgf4q/OoBG/96/VkCSP9s/aEFpf/Y/y4Pnf/2/wEaqtn3nuL9xAVk/sXrAAAAADy3TPIrsGbdhe/lCEhXAAAAAOslyPDPE8UIYdqGJjxC8f8oAG0Zjs6YypgDQg2fArD/4Qii+rrrhAf/+KHs8wHER2zaAAAAAO3U3wYZWBTd"
            .. "2/4yD8BOAAAAAPMqKwJI8gru6RDlCewoCQDl/0EgzASoOmTa9v0t/EkWRP4I/A0Cyv5T/SkC+f4//XEFeP/g//AOdf8NAMMZbNrsnA3+KAaw/gLsAAAAAKu+tvHpr6bdXPJBBt1TAAAAAB4m0/BBFd0KENxZJdFE//8kAHgX5M1Bx54Euw1JAkj/oQl/+vfrPwgh+Rjt"
            .. "4gDgRkjbAAAAADvVwAYiWPDcXPugE7RIAAAAACssrAJZ8ZPsjBJLB58mDQDh/4Mo2Ai+OJbZVP2h+0oWrv1v+w8CBP5E/c4BNf4j/RYF7/5vAKgOIP+/AHwZSNvzmx7/LAaP/vrrAAAAAHHE7vDDr8zdYfSHBWZOAAAAAL4lZ/PYFI4MR94UJXxIAwAoAAIX6M0FxJYI"
            .. "OQ7jAnn/wwnB+ujrPAge+fnsTv8PRfraAAAAAOfU7wYmWBndAviXFhk+AAAAAAcuqgOh8D7rtxQpBdElRACB/3AxhA2RNxHWPP0//DcViv0K/PgAw/0g/YUB9/37/M0E4v4HAMMO8v5hAJcZ+trLmrIAWAaM/hzsAAAAAGTINfBmrwXesvS6BvdJAAAAAK0lavdREyIN"
            .. "f9+6JIBK/P8eAOAXjM4VwGcLZg6kAvf+6wlM+sjrcgi++BTt4v6qQ4HaAAAAAA/Y3wYuWATdPPnkFpk0AAAAAKUwMQUM8ODp1hWmAuEiUwFo/lou8hGfNcDUDv37+yMUYf3D++D/g/0//VkBtf0W/aEEp/5WAB8P1P6+APIZgdoImh4BXAZ8/lPsAAAAAHrMie/qrkTe"
            .. "FfV5CH5HAAAAANIlC/tRESQNqd8II0RJ+/8cAPgXBdEPvGsOSw5lAlz+wQnV+czrYQhX+GHtRf9OQyXbAAAAAH/XyQY2WObcxvqgFMczAAAAAMIyMgfs73zoTRXA/pYgqQJY/eAeYBc0M57TyvxU+8oTKv0Y+4f/N/1X/SkBZ/0n/XEEXf7eADIPuP5XAQQaJduPmbsA"
            .. "SgZT/nbsAAAAANTM7+6VrnjeI/ByDP5IAAAAAHAl2P0mD/IMIuD6IfVG+f8bADcYgtUQuXITWA6UAgj+hwml+cjrKAgD+Ijt2f/WQszbAAAAAHXUxwY5WODcxgS6DAY+AAAAAKw1/AmG8A3nvRLR+7sfsQFf/aQQ7BzTMGHRtPxX+1QTFP0Y+xD/Ef0+/fAAQ/0M/TgE"
            .. "Sv7MACwPof5LAf8ZzNsFmScAKAY4/insAAAAAB3Gb+4UrrjetO8YCZpOAAAAAGolpQDiDMsM2uNZJBJE+f8bADcYedyMtqMY/Q1wAjf/Qgmu+fTr7AcJ+DPtkAGrQsPdAAAAALTTeQYaWK7c+g3tAINEAAAAADI4yw2t8aDlDRBv+MYcNgCp/vwLkSKDLZLPofyR+xkU"
            .. "/fxR+9f/5/wG/X8AHf3S/MgDRf6bAE4OjP4eASMZw91AmHD+FwaC/jbsAAAAANbAAe6vrfLeQ+4qCCdTAAAAAOglnQOhCucMAeXYJWNB+f8bADcYQuPFtAoecg3vAdv+OAnR+Qzs+gd++GXt4wM3QgXfAAAAAH3WbQYeWJXcFBHQ95ZGAAAAAOM6WhIP81XkGgyN9Y8Z"
            .. "Yv+M/8QDGimyKrfOrPyu+4UUBf1u+0QA6PzV/D0AIv2h/IYDU/5kAMoNiP7mAKEYBd+elx38CAaJ/ufrAAAAAA29qe1WrSjfqe1yBwRXAAAAAFInGQbBCD4NpuN0JiE++f8bADcYrer6s8AjOQ3NAVv/LQn4+czr8wex+N3s2QZRQsnfAAAAAFfamQYvWJzcIxQh8U5J"
            .. "AAAAAHc9PheW9Ebj2QjZ8cAWq/4KAFT3US+oKBjOz/wn+8QUM/3r+oQAIf2G/PL/X/1W/DoDcv5NAFwNnv7GADUYyd+Ylyf5+QWX/uPrAAAAAH+7Ze0lrVjfoO4JBgdaAAAAAGspvweaBw4OxuGjJEQ6+f8bADcYjvEMtJUp9wyZARL/EQnw+aXr5QfC+Mvs7whFRILg"
            .. "AAAAAOfc4gY1WK7cYxaB7QNNAAAAACxA8xsf9obi9gnY6zEWe/42AOvzSzVoJ5jOpfw9+X0UL/3/+EAAJf1B/Lb/aP0S/P4CQ/4CAXYNqv6AAU4YguDMmBH38wXa/jrsAAAAAOe6OO0RrXzfAu/aBJ1cAAAAABQs3ggXB74PBeDDJL82+f8bADcYJ/hMtVkvmQwsAcj9"
            .. "Bgnb+azr+Af3+FntgwohRAzgAAAAAB3fQgcgWM/c6RSk7l9NAAAAAAND0B9K9wTiMw/06AoXuv4pAND5JzodJ8TPuvzO+JsTTf2S+Fz/SP0z/JH/jP0G/NoCSP4UAb4Ntf6QAZUYDOD/mH315AUA/znsAAAAALS7HO3hrJjfhO5RBBBeAAAAAIcvCAqrBkgSLN8AJ6wz"
            .. "+f8bADcYJf9at5k0VQz/ALf9AgkL+rvr+gdK+Wfthgu6QU/fAAAAAB7giQf9V+nchBKl8EdNAAAAANdFgiLq95HhqxSR6v4Xt/4qAIj5cD0LJ6PQIP2h+U4Tov1s+Q3/m/2B/Ez/2v1Z/JQCgv7ZAG4N2f5GAUYYT9/Il3r0zAX6/vnrAAAAAFa9B+2frK/fce7iA+Ve"
            .. "AAAAAOQyXAu7BYkV/N9pKGsx+f8bADcY/gQSuXs4JgwCAYL+5wg/+sLr2wd4+RTtLAudP7reAAAAAEjgogfLV/DcIxPY72ZOAAAAADtIDyQM+BHhIRnh7EkZhf40ANL0Kz8hJ7bRZP3J+jwTzv2Z+vf+tv3R/Nb+7/2r/B8Cp/6MANMM5P7xAK0Xut6gltT02QUs//fr"
            .. "AAAAAAbA9+xprMPfaO5AA/9fAAAAALg1QQxIBEsZHt+AKDcr+f8bADcYVAixuYI6AAy4AIr+Eglb+t3rDQjG+SjtjQ3UPrjeAAAAACTgugd2V/XcHhaC7MJQAAAAAOlJpiTU947g1BkA7VUZc/44ACrzFkDPJ8jTrP2s+i8TGf6C+uv+E/7J/MH+TP6p/AkC2v5uALYM"
            .. "DP/FAJEXuN5vlnPy+AVq/zDsAAAAAMDD7ewerNPf1u70An5gAAAAAM84DQwAA+IcVN8KJ3cl+f8bADcYiQqQuSw74wtLACv+SglB+jLsVQjz+a7tvA4EPyrfAAAAAAjgyAcAV/bcwhgz6btSAAAAADZLnySR9y7gdxk+7G4ZVv49AHfwh0CkKHHWpv03+hgTHP4M+tX+"
            .. "FP7F/K7+Tv6m/PYBzf6oALcMEf8AAZIXKt+QlkTx/AWR/6TsAAAAANLG7uyOq97f+/BWAbpfAAAAABk81ApnAnMfJd8OJsMe+P8bAOQaCA0DuYo66QtLAJb9WwlN+szsZQgX+qDuABE4P9TfAAAAAHzf2AejVvvc4BgC6elSAAAAAGpMdSSg9/3f/hj46i4ZV/49AJLw"
            .. "E0CKKarYzP2x+SUTTP6K+eL+V/6J/J7+lf5u/OcB8P6WAKAMLf/kAHsX1N/SlgDv/gXI//7sAAAAALjH+eznquffhfLZ/8FcAAAAABA/TAl8AqUgeN9JJX4a9/8bABgh1w+ouHY5tAsPAHr9Zwle+o/tewhc+ofvZhJyP5rgAAAAAPHezAcwVvTc9Rfk6QFTAAAAAC5N"
            .. "mCQq+NXfkBjQ6eIYZf46ANPxgT8eKizb3P1k+RYTY/4++dT+df5X/HP+tv4+/LwBAf+BAHkMN//KAFQXmuD2lprt6QUCABrtAAAAAGPHCe02qvPfQ/Rw/jxYAAAAAJNBCgj9Au4glN9QJKwX9f8aAEYpfRIBuO43KAuZ/9r9Tgl++jPuegjD+g/wgxMNQE3hAAAAALPe"
            .. "lwe+VdjcphYx6wRTAAAAANtNHSUO+arflhdl6KMYev42AM/zqT4jKpHd8P3v+OYSf/7L+KP+mf4k/D3+3v4O/IYBE/98AFgMRv/BADQXTeFTl33svQU4ADLtAAAAAPXFIO2cqf3fgPZM/RVSAAAAAKRDRQeOA+0gVOAJI5oW8/8ZAPIy2BSQt2k2mwpf/xv+IgnX+rbu"
            .. "WQhL+37wkRM1QYriAAAAAOfeVAd/Vbbc2xW5661TAAAAACdPriXu+a7f7RZ/5tsXeP43AJ7z7z28Kene4P15+NYSef5U+JX+lP7t+w/+3P7X+1gBDv+FADcMRP/KABQXiuKxl2/slAVnADTtAAAAAOrEQe0DqQfgbfl8/P9LAAAAAGhFJQfuA+QgJuEqI3gW8f8YADY7"
            .. "Nxc3t6k0Gwov/3L+/Ag1+xjvPAjQ+77wvxJmQbLjAAAAAK7fCgcmVZDcORYe609UAAAAAIpP5SVh+iXgZRZX5ngWbf45AJbysD0NKZPg4v2o+O4Sd/6D+K3+i/7o+9j90/7R+yABEv9uAOoLQP+zAMcWsuNXl0HtZAWrAGLtAAAAANbDae18qBDg4fyA+7FIAAAAAMpH"
            .. "oAccBN4gIeJcJTYX6/8gAHk+FRnXtqEynQkQ/+792Qir+0bvIAh0/CHx8BHEQKfkAAAAAPbgvgbRVGnctBZA6jxVAAAAAMNPiCUw+gnhlxVR54UUVP4+AEnw3T0eKAfiCP4X+fwSlP71+Lr+q/4V/Mr98P4A/BMBKv9WAMcLUP+VAKQWp+SOlhDuKAXCAFjtAAAAAIDE"
            .. "mO0LqBfgn/0h+1RJAAAAAHhJkQgrBMsgmOJqJlEXz/9MABI6MBvwtvIwLwkg/wj+mAgi/Ffv3gfv/CDx4hABQeHlAAAAABXiTAaPVC3cSBeG6YVVAAAAAP5PkiRy+QviZRX15rsSVf4+AFrw2T2zJkHjIP4/+eQSqf4f+aH+xP4e/LT9Cf8L/PwAPP9BALMLW/97AJEW"
            .. "4eU3lh7v7wS3AHLtAAAAANLGxe25pxvgm/nB+4VLAAAAADBL2wkiBIIg1+LxJ7EXmv+3AP8ujRz2tk0v6AhO/4b9PQhU/DfvhAcM/TLxSw8GQbrmAAAAAO7iAAY6VAHcqxcT6ZlVAAAAABlQKSNi+PLiVBUI54cRVv4+AHLwlz5iJb7kKv57+YISrv5b+T7+y/5J/Lr9"
            .. "DP82/AMBPf9KAOcLXv+DAMQWuubIlbXwpQSzAJ7tAAAAAMfK/+1ipx/gavX//lJOAAAAABZNMgsABNwf4eJiKUkYnf/+AF4h9h3ytkAtggiB/+f8yweh/C7vFAdE/Wrxrw3kQJjnAAAAAB7ksgXvU9PbuBcr6UJVAAAAAAlQgSE796DjRBVB5xgQZP47ALrxWz/wIy/m"
            .. "Qv7N+UQSwP6v+f793/53/Lb9Hf9l/P4ASf9FAPkLaP97ANYWmOdIlVHyWQSqAN3tAAAAAA3QM+4xpyDgoPGKBFZQAAAAAMlOAgzgAwgfMuP+KQUZ7P/LAIcWzR4bt44rIwi+/+H7VAfm/ATvngZw/arx3gsXQdvoAAAAAOTkbQWmU6bbUxe/6eVUAAAAACRQ5B829g7k"
            .. "eRQt54MOgv40AJT0FUB2IsrnQf7b+UASvf69+fr92v6o/MP9Ff+W/AsBP/9xAAsMbf+oAOgW2+jnlCL0DgSmAPrtAAAAALPVeu76piHg+u1jCehRAAAAACNQCQzqA1Qe7+P9KFcbIwCPAOwR2R9Lt2MpwQf+/2b76gZN/fLuMAa9/cfx0Al1QUPqAAAAAPTlRQVZU4Xb"
            .. "Sxb26oVUAAAAAApQgR5r9VLkVxPv5q0Mu/4pAPD5ikAyIcjpIf7i+VMSnf7B+Q3+rP7B/LH95f6s/PkAIv+bAPMLXv/ZANAWQ+qglDD2xwOpAADuAAAAAIXWw+7qph3gZuisCgNUAAAAADdRfgspBMgd8uQpKeQeJwCVAD4RlyDXt3wnagdCAAj7lAbL/cju0QUk/rvx"
            .. "6QczQXvrAAAAALzmJAUcU2Tb0xRb7MdUAAAAABBQVR239HPkchG+5+0Kzv4lAK37yED4H6HrHP5B+nQSkf4g+i7+l/7i/Jv9zv7L/OQAHf+UAMcLV//UAKQWe+sTlBf4igOjAP3tAAAAAJLSCe/4phbgB+MpC4FTAAAAAAtSlgqxBGYdd+aMKcskGQB+AKoT/CCMuNIl"
            .. "JgeFAK/6RgYw/oruegVt/pfxEQbgQIbsAAAAAMTmDgXlUkjbIRP+7eVUAAAAAAdQNRz283fkLw+86MwJ0v4kAA38FUG8HnztIP63+mYSjP6W+h/+jv4C/Zb9w/7r/N4AH/96AMELUf+7AJ8WhuyRk+/5QwOLAPTtAAAAABzSPe8kpwzgq+HeCvVQAAAAAH5SbAmIBTod"
            .. "++Z0KV4oBQBBAH8WIiFmudwk1AbJADr62AV8/izuCQWU/lvxRQRuQNLtAAAAAFjmDQWqUjDbfxHC7z9UAAAAALVP8hoa83TkJw3s6aQICv8YAEYByUFgHZ3vKf45+0wSiv4Y+wT+jP49/bX9vf4l/f4AI/9wAOkLUf+wAMcW0u3+krv77wJKABHuAAAAAJPWbu9qpwDg"
            .. "QebYCYtOAAAAAINSNghwBksd6uUNKAEp+v8gAPQXSyF+ukokowZWAbv5RAW//gvuaQSE/m7xawJDQDPvAAAAADHlAwV3UgrbSRAX8XtTAAAAAMdOhBkx8oDkjwvM6gAIUP8KAKQHVEJ+GyPyOP61+1QSkP6V+wz+kf5s/b/9v/5U/QcBLf9bAOcLVP+ZAMUWM++dkpX9"
            .. "iQIdAA7uAAAAAHfUkO+sp/XfoeUXDDBPAAAAAB9SVAcUB5IdDuU9Jk4s+f8bADcYRiFhuwIkFAaWAcz5lAQG/xPuvgOd/mzxQwBDQFbwAAAAAAfj5gRZUtLauw6Q8jdTAAAAAKhN7xdX8ZvkZgp/62cIg/8AAEwMkUL+GNb0Uv5K/FISnv4r/Aj+nP6i/Z39x/6M/eYA"
            .. "PP8/ALoLWv96AJgWVvBskr3/EgLm/9ntAAAAAGDRje8FqOnfw+VUC5ZRAAAAANpQ/QZTB/kdueYtJvss+f8bADcYQiAYvFckeAXwAQ36zANn/9nt+ALA/gnxfP7zP/HxAAAAAKrg1QRJUp7a1w1u8+NSAAAAAIlMLhaf8MnkAAnd7E0Il//8/ycOB0N7FlX3iv5C/TMS"
            .. "wv4n/ef9z/7b/c799f7I/RcBbv/d/+8Lav8MAMwW8fEHkoQBpwEEAK3tAAAAABrOce8sqOXfD+brCSNUAAAAANNODQdJB1weNur/JcQs+f8bADcYmR7uu2skewS5ATH6MgPg/6vtdQJX/7zwBf0IQKjzAAAAAHfd/AQzUnvaFQ0l9KBSAAAAAPZKQRQN8Crl9Afm7dwI"
            .. "o//5/y8P9UMAFFv6w/77/WkS7f7k/R3+B/8g/vD9KP8Q/jkBnP+n/+4Lhf/L/8sWqPPnkfsCLQEvAFHtAAAAAFrLYO9cqN7fyObTCFNWAAAAAD9MUQcqB6AeneyGJXQs+f8bADcYgBy4uwYkiQO7Aev6pAK1AHrt7AE8ACzw1ftGQKH1AAAAAFTZTgUcUnraVwzN9JtS"
            .. "AAAAAO5JMhKS79Pl8AY+7/wJj//9/2INbkTHEsH8/P6r/hITGP+Y/sj+RP80/v/9Y/8p/kgB1v9F/6ELnf9c/38WofXhkSsEvwBTAAntAAAAAKHKTu+EqNjfcOdPCPBXAAAAAAlJqwcqB60e/+zbIIkq+f8bADcYeBkTu+4izQLqAYL7LAKNAVPtbgESAbjvEPsGROn2"
            .. "AAAAALrU+AXtUajaQAuo9U5TAAAAACdJIRAb77jmwAU37FsMfP8BAKELT0XyEhj///60/F4TQv+i/Bf/iv/O/Q3+sf/I/VYB2P/S/5gLzP/h/3YW6fYSlPAEYwByADbtAAAAAEDLKu+mqNTfK+jcB81YAAAAAClFOAh1B0QerewPHSMp+f8bADcY5xTJuTohLgIOAvb6"
            .. "wgE5AlXtAQG/AffvpvnWRrP3AAAAANvQ4wasUfPaigpA9pBTAAAAALBIPg6P7q/nzwRG624Piv/+/+YMwUYxFFQBCP/a+igTcP/L+uP+1f+p/TX+/v+o/X0B0/+NAOsLAgCUAMgWs/fnlVoGBgCKACrtAAAAAArMEO/FqM/fzuieBz1ZAAAAABNBVwkwCCsd3ew4Gz8p"
            .. "+f8bADcYZhCSuEEfdQEOAin7RwG/Al3tjQBOAuvv8PaVR8b4AAAAAGPOyAdoUUPb8AnW9g1TAAAAANRIngzi7Y7oUQV/7XcSd/8CADcLUEf6FSIDHf+s+uASif+e+pr++P+//UH+IADA/YoB3v+uABsMFwCwAPcWxviHlhAJjP+TABDtAAAAAGDN1u7RqM7fYOrBBq5Z"
            .. "AAAAAAI8NAt7CWAbGu2/GcAo+f8bADcYWAqAtr8cqQA2Atv7oQBfA5nt7P/hAuTvXvQlSOb5AAAAADvNmAglUZHbDgmi979SAAAAAIFJKAsx7VnpGgYv8CwVh////7YMGUcsGGEES//N+qYStP/D+l/+NADP/Ub+WwDU/Y8BAwCVADYMMgCNABMX5vkXl6ILIP+NAADt"
            .. "AAAAAE7Pme7MqNHfF+zTBfpZAAAAAAY3QA1sCzQZGu1SGGAn+f8bADcYvgMRtIEZzf8hAmf86/+hA8/tTf8lA+nvP/LASDT7AAAAAAnNnAnYUOfbRwhM+M9SAAAAANZJswmu7Dbqtwbi8pAXrv/3/zoQBEeRGkgGff/X+pkS5f/R+lL+dgD7/Vj+mQAE/qEBJACjAEoM"
            .. "VQCPACYXNPu0l8ENhv6eABntAAAAAMrRae7TqNHfYO0gBfVZAAAAAPgyCw7jDU8Xr+0KF6sl+f8bADcYef0EshYWf/7vAYv8+f4kBAvufP6+AyTwC/AmSbj8AAAAAHHOlgqRUDTcwAfA+NpSAAAAAJZJFAh/7ErrJwfR9X8ZsP/3/1oQFEcGHQoIw/86+78SIwA5+3f+"
            .. "yQAv/nP+6AA+/rwBWgCCAEsMfgBfACcXuPw8mPUP8f22ADftAAAAAMTUVe7nqM/fn+5rBMRZAAAAAFYvLwxnEDYWne5XFYAj+f8bADcY4Pe7sI4SXf3rAez8J/7VBHLuvP14BHvw0+3iSUb+AAAAAPnQsAtFUIzc8QZt+S1TAAAAANBIFgaT7JHsQgf491Qbyf/y/5YS"
            .. "6UZcIKwJ8f9y++ESTQB1+5r+BQFC/oH+IwFU/skBhABdAEQMmgAvACAXRv4XmS0Sof2sADbtAAAAADDYbu7jqM7fmO/bA2NZAAAAAIsscgeIEtAVP/ApExwh+f8bADcYxfNzsIcO3vwGAs79qv0XBf/uR/2qBL/wYOvsSsf/AAAAAB/UAw38T+Tc+AU++qdTAAAAAMhG"
            .. "hwPA7NrtFQdG+Wsd4v/s/9wUZ0YwJDMM7/9e++YSTABh+5/+AwFP/mj+IAFi/rABfwB2ACUMngBIAAIXx/9LmqAULf29AEXtAAAAAI7ane7sqMvfPfAjA0tYAAAAAJUqCQEIFJEV3fJXEYcf+P8bAIsZ0fEFsQUMufukAUr+5PxHBVjvrPwBBfnwieisS3oBAAAAAPLX"
            .. "Lg7PTyzdBQUS+45TAAAAAF1EdADq7NPu/AZu+nQfDwDj/+wYk0YVKCcO9v+r++4STQCu+6f+AgGB/l/+GwGT/qgBgQB/ABYMogBQAPMWegF7m3cXwfyqAC3tAAAAAHjc3+4QqcPftPHOAeRWAAAAAKIoS/uxFM8U3PTMDyAe+P8bAI4b//A0snYK7PqhAej+IfxuBYPv"
            .. "BPweBezwy+VeTDsDAAAAAIDcTQ+9T2XdNgTF+1ZTAAAAAGVAO/3t7BHvIwY9+ykhJwDf/wYbx0dBLMoPCgAc/AQTWAAg/Lz+DgGv/lT+JAHC/p0BjwBsAP4LqgA5ANsWOwO8nDUaXfyCABDtAAAAAI3eMu9Fqbjfe/NxADdVAAAAAB4nVPdYFHgT/vWNDdwc9/8bALEd"
            .. "JfG6s4AJJvqVAWz/T/tcBZnvU/v7BNDw0eJxTeEEAAAAAEnhMRDDT5fdXgN9/LhSAAAAAPU7Q/qT7G3uFAWz+vIiPQDa//ccXEhLMMoQBgAx/PkSUwA1/LH+BQHa/kz+GQHt/pUBhgCQAPkLrQBfANYW4QR6ni8d6PtaABrtAAAAAOjg0+/WqZzfLPUy/1JTAAAAAEMm"
            .. "IfXhEscRPvYlC7kb9/8bALkfOfPKtoEJi/ntAav/jPq7BdLvlfomBfrwwt90TmIGAAAAAKPl+hDpT9bdLgJ3/Y1RAAAAANE33PfM6+fs9gN2+UElUgDW/9gexUgqNWAQ/v/F/BgTPwDI/M/+7wCi/iH+BgGz/moBmAAOAL8LlADe/5wWYgZboD4gAAAAADP+hwCoAFj+"
            .. "FgFgAY/+mgEpAtL+GAL8Ahb/hwLTA03/6QKdBHL/OgNIBZX/gwPjBab/wgNyBqH/9gPtBob/HARbB1z/OAS6Byj/UAQLCPX+aARQCMj+fwSECKL+mQTGCIT+tAQECWn+0gRECU/+8QSLCTT+EAXcCRf+MAU/Cv39TQXDCvD9aAVeC/L9iAUHDAP+qwW5DBz+0wVqDT/+"
            .. "AwYbDmn+NgbRDpf+bgaaD8j+qwZ0EPz+6wZiESv/MAdnEkn/egdwE1j/1Qd5FFD/OAiHFSX/pQiOFtH+EAl7F3H+aQk/GAv+lwkZGc79vgkFGsT97gkBG+b9GwoKHCb+PwocHX3+UwonHtH+UgotHw//Mwo9IDn/CApWIUP/0gmIIjz/jQnMIzL/PAkSJQ//0whJJuX+"
            .. "cghdJ6r+IwhYKHf+9gdAKW3+vwdVKoL+fAdOK8L+LgcjLA//4gYlLWf/ngYKLsn/ZAb9Li4ANAbiL5MACQa/MPIA3gWSMUcBugVYMo4BmQUjM8QBewX3M+ABXAXFNOMBPAWLNdkBHAVINscB+QQGN68B2AS9N5UBtAR0OHkBjQQvOWMBZQTlOU4BOQSMOi0BAgQ0OwQB"
            .. "xAPGO8wAjgM8PJUAcQO9PHkAbQNJPXsAZQPVPYkAVwNmPqIAQAP7PsQAIwONP+8ABgMhQBkB6QK3QEABzAJNQWYBrwLoQYwBlQKGQq0BfAIiQ8sB",
    },
}

return P
