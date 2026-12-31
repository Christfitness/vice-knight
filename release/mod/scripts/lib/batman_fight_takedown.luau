-- The takedown: X and Y together in a fight (Z on the keyboard), on somebody who is weak or after some hits in a row. Two of them, one after the other: his head in
-- both hands and the knee, then both fists on his back; or the arm he guards with pulled down, a deep step in, and through him. Both bodies move in one frame,
-- the motion of both is in batman_fight_pair.luau. Nobody is killed. batman_fight.luau reads this file. It belongs in scripts\lib.

local K = {}

-- f: the fight. X: what it lends of its insides. d: what the main script lends
function K.new(f, X, d, pair)
    local S, game, log, fx, first = X.set, d.game, d.log, f.fx, X.first
    local clamp, smooth, wrap = X.clamp, X.smooth, X.wrap
    local k = { want = 0.0, tx = 9.0, ty = 9.0, n = 0, turn = 0, took = 0 }
    local ORDER = { "knee_slam", "arm_drive" }
    local unpacked = false

    -- ===== the buttons =====
    -- The second one within TOGETHER of the first. While a sign is up Y is the counter and nothing else
    local TOGETHER = 0.12
    function k.asked(dt)
        k.age = (k.age or 0.0) + dt                                              -- the motion, a bit of it each frame, about two seconds in all
        if not unpacked and (not f.on or k.age > 4.0) then unpacked = pair.unpack(math.floor(clamp(dt * 12000.0, 150.0, 600.0))) end
        k.want = math.max(0.0, k.want - dt)
        if S.TAKEDOWN <= 0.0 then return end
        local x, y = vise.input.pad_is_down(S.PAD) == true, vise.input.pad_is_down(S.COUNTER_PAD) == true
        k.tx, k.ty = x and not k.x and 0.0 or k.tx + dt, y and not k.y and 0.0 or k.ty + dt
        local both = (x and not k.x or y and not k.y) and x and y and math.abs(k.tx - k.ty) <= math.max(TOGETHER, dt * 1.5)
        k.x, k.y = x, y
        if both and (f.foe and f.foe.threat or f.second and f.second.threat) then both = false end
        if X.menu() then return end
        if both or vise.input.just_pressed(S.TAKE_KEY) == true and (f.on or f.last > 0.0) then k.want = f.on and 0.60 or 0.25 end
    end

    -- ===== may he, and on whom =====
    local function no(why)
        k.noes = (k.noes or 0) + 1
        if k.noes <= 20 then log("fight: no takedown, " .. why) end
        return false
    end
    local function room(ped, x, y, z, dx, dy, far)                               -- free, and as high all the way
        local hx, _, _, reach = d.raycast(ped, x, y, z + 0.2, x + dx * far, y + dy * far, z + 0.2, 19)
        if hx then return reach, "a wall" end
        hx = d.raycast(ped, x, y, z - 0.45, x + dx * far, y + dy * far, z - 0.45, 2)
        if hx then return 0.0, "a car" end
        local _, _, g0 = d.raycast(ped, x, y, z + 0.3, x, y, z - 2.0, 17)
        if not g0 then return 0.0, "no ground" end
        for i = 1, 2 do
            local _, _, g = d.raycast(ped, x + dx * far * i * 0.5, y + dy * far * i * 0.5, z + 0.6, x + dx * far * i * 0.5, y + dy * far * i * 0.5, z - 2.2, 17)
            if not g or math.abs(g - g0) > 0.10 + 0.24 * far * i * 0.5 then return 0.0, "the ground isn't even" end      -- a slope is fine, a step isn't
        end
        return far
    end
    -- the frame of both: where he starts (x, y), which way (h), and how far the other one is from there
    local function start(ped, px, py, pz, p)
        local h = p.h
        if not X.alive(h) or not X.there(h) or f.down[h] or f.loose[h] or game("PED::IS_PED_RAGDOLL", "h->b", h) == true then return no("he is down or gone") end
        local rec = X.left(h)
        local weak = rec.hp <= S.TAKE_WEAK * S.HEALTH
        local row = S.TAKE_AFTER > 0 and f.count - k.took >= S.TAKE_AFTER
        if not weak and not row then return no(string.format("he can still take %d of %d, and it is hit %d in a row", math.ceil(rec.hp), S.HEALTH, f.count)) end
        if not X.able(h) then return no("his body can't be moved") end
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if not x or math.abs(z - pz) > 0.42 then return no("he stands higher or lower") end
        local dx, dy = x - px, y - py
        local l = math.sqrt(dx * dx + dy * dy)
        if l > S.TAKE_REACH then return no(string.format("he is %.1f m away", l)) end
        if l > 0.05 then dx, dy = dx / l, dy / l else dx, dy = -math.sin(f.heading or 0.0), math.cos(f.heading or 0.0) end
        k.turn = k.turn % #ORDER + 1
        local name = ORDER[k.turn]
        local c, v = pair.ready[name], pair.ready[name .. "_him"]
        if not c or not v then return no("not read yet") end
        local mk = c.marks
        -- he needs room behind him. Not enough: Batman gives way, and pulls him along
        local far = mk.room - mk.far + 0.15
        local free, why = room(ped, x, y, z, dx, dy, far)
        local short = far - free
        if short > 0.0 then
            if short > 0.7 then return no("no room, " .. (why or "?")) end
            local back = room(ped, px, py, pz, -dx, -dy, short + 0.4)
            if back < short + 0.35 then return no("no room, " .. (why or "?")) end
        else short = 0.0 end
        if l > 1.3 and d.raycast(ped, px, py, pz + 0.3, x, y, z + 0.3, 19) then return no("something is in between") end

        -- ----- both are his now -----
        local again = f.on and f.w > 0.05
        X.shared(ped, px, py, pz, again)
        local look = math.atan2(-dx, dy)
        X.play(ped, c, false, again, px, py, pz)
        k.n, k.took = k.n + 1, f.count
        local m = { h = h, ped = ped, c = c, v = v, mk = mk, name = name, time = 0.0, hit = 0, look = look, dx = dx, dy = dy, rec = rec, short = short, lag = 0.0, gap = 0.0, gap_at = 0.0 }
        k.now = m
        local ch, sh = math.cos(look), math.sin(look)
        m.ch, m.sh = ch, sh
        -- his spot, and from it where Batman has to be when it starts
        m.vx, m.vy, m.vz = x, y, z
        m.ox, m.oy = x - (mk.aside * ch - mk.far * sh), y - (mk.aside * sh + mk.far * ch)
        m.ex, m.ey = px - m.ox, py - m.oy                                        -- so far he still has to go
        local way = math.sqrt(m.ex * m.ex + m.ey * m.ey)
        m.enter = math.max(mk.grab, 0.15 + way / 6.5)                            -- the way in takes longer from further away
        m.gx, m.gy = clamp(f.vx, -5.0, 5.0), clamp(f.vy, -5.0, 5.0)
        if again then X.set_off(mk.grab / m.enter) end
        f.turn = wrap(look - f.h0)
        for side, leg in pairs(X.legs) do
            leg.free = false
            if side == "l" then leg.a, leg.b = 0.0, 0.62 * m.enter else leg.a, leg.b = 0.34 * m.enter, 0.95 * m.enter end
            if name == "knee_slam" and side == "r" and way < 0.45 then leg.a, leg.free = 0.10, true end      -- that one goes straight up into the knee
            leg.on = leg.b
        end
        f.dodge.rx, f.dodge.ry = 0.0, 0.0
        if not f.on then f.w, f.ramp = 0.0, 0.0 end
        f.on, f.phase, f.hit, f.out, f.hold, f.hand, f.limb, f.who, f.probe, f.own = true, "take", false, nil, 0.0, nil, nil, nil, nil, nil
        f.real, f.after, f.struck, f.safe, f.queue, f.press, f.lands = 0.0, 0.0, false, true, 0.0, nil, f.lands or 1.0
        f.last = math.max(f.last, S.LASTS)
        k.want = 0.0
        X.others(h, mk.free + 0.5)                                               -- whoever was about to strike lets it be until it is over
        -- the other one: from the pose he is in
        local s = f.shook[h]
        if not s then
            s = { quats = {}, legs = { l = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 }, r = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 } }, w = 0.0 }
            f.shook[h] = s
            pcall(vise.anim.pose.clear, h)
        end
        s.w0, s.fade, s.free, s.told, s.flinch, s.own, s.comes, s.wide = s.w or 0.0, 0.16, nil, nil, nil, nil, nil, nil
        s.from = s.w0 > 0.05 and 0.0 or nil
        if s.from then for _, q in pairs(s.quats) do q[5], q[6], q[7], q[8] = q[1], q[2], q[3], q[4] end; s.up0 = s.up end
        s.mir, s.turn, s.power, s.dx, s.dy, s.x, s.y, s.z, s.time, s.clock = false, 1.0, 1.0, 0.0, 0.0, x, y, z, 0.0, 0.0
        local _, _, gz = d.raycast(h, x, y, z + 0.2, x, y, z - 1.8, 17)
        s.ground = gz or z - 1.0
        s.rest, s.level, s.moved, s.room, s.far = z - s.ground, nil, nil, 99.0, 0.0
        m.face = game("ENTITY::GET_ENTITY_HEADING", "h->f32", h) or look + math.pi
        s.taken = k.him
        for _, n in pairs(s.legs) do n[4], n[5], n[6] = n[1], n[2], n[3] end
        -- where his feet are now: there they stay, and get to their place in one step each
        for side, leg in pairs(X.legs) do
            local i = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", h, vise.joaat(leg.foot))
            local a, b, e = nil, nil, nil
            if i and i >= 0 then a, b, e = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, i) end
            if a and (a - x) ^ 2 + (b - y) ^ 2 < 0.6 and e < z then
                m[side] = { a, b }
                local n, qh, ph = s.legs[side], math.cos(m.face), math.sin(m.face)
                n[4], n[5], n[6] = (a - x) * qh + (b - y) * ph, -(a - x) * ph + (b - y) * qh, e - z
            end
        end
        k.camera(m)
        fx.cue("leap", 0.8)
        if first("calm") then game("TASK::CLEAR_PED_TASKS", "h,b,b->", h, true, false) end
        if first("stand") then game("TASK::TASK_STAND_STILL", "h,i32->", h, 3500) end
        f.tell("takedown", h, name)
        log(string.format("fight: takedown %d. %s from %.1f m, %s%s", k.n, name, l, weak and string.format("he had %d of %d left", math.ceil(rec.hp), S.HEALTH) or string.format("after %d hits in a row", f.count), short > 0.0 and string.format(", %.1f m back for a wall", short) or ""))
        return true
    end
    -- true: he does it now. Asked every frame in which he could
    function k.try(ped, px, py, pz, p, can)
        if k.want <= 0.0 or not can then return false end
        if f.on and f.phase == "strike" and not f.hit and f.who then p = f.who end      -- X was first: the one he is on his way to
        if not p then
            local best = S.TAKE_REACH
            for i = 1, f.near do
                local q = f.people[i]
                local l = math.sqrt((q.x - px) ^ 2 + (q.y - py) ^ 2)
                if l < best and not f.down[q.h] then best, p = l, q end
            end
        end
        k.want = 0.0
        if not p then return no("nobody is near enough") end
        return start(ped, px, py, pz, p)
    end

    -- ===== the hits =====
    -- how much of a spot can be seen past his own head and chest: 1 = all of it, next to nothing if one of them is in front of it
    function k.seen(m, x, y, z)
        local cx, cy, cz = nil, nil, nil
        if k.cam and k.cam.lx then cx, cy, cz = k.cam.lx, k.cam.ly, k.cam.lz else local c = d.camera(); if c then cx, cy, cz = c.x, c.y, c.z end end
        if not cx then return 0.5 end
        local ax, ay, az = x - cx, y - cy, z - cz
        local l = math.max(0.01, ax * ax + ay * ay + az * az)
        local much = 1.0
        for i = 1, 2 do
            local bx, by, bz = d.bone_at(m.ped, i == 1 and "skel_head" or "skel_spine4")
            if bx then
                bx, by, bz = bx - cx, by - cy, bz + (i == 1 and 0.08 or 0.0) - cz
                local u = clamp((ax * bx + ay * by + az * bz) / l, 0.0, 1.0)
                local off = math.sqrt((bx - ax * u) ^ 2 + (by - ay * u) ^ 2 + (bz - az * u) ^ 2)
                much = math.min(much, 0.06 + 0.94 * smooth((off - 0.20) / 0.30))
            end
        end
        return much
    end
    local function lands(m, last)
        local h, power = m.h, last and 1.15 or 0.85
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if not x or not X.alive(h) then return false end
        f.count, f.last, f.walked = f.count + 1, S.LASTS, nil
        k.took = f.count
        f.tell("hit", h, f.count)
        local had = m.rec.hp
        if last then X.hurt(m.ped, h, m.rec, S.HEALTH, true)
        else
            X.hurt(m.ped, h, m.rec, math.min(m.rec.hp - 1.0, 18.0), false)
            m.rec.hp = math.max(1.0, m.rec.hp)
        end
        -- where: his chest for the knee, his back for the fists, as he was drawn last
        local b = X.flesh(h)
        local sx, sy, sz = nil, nil, nil
        if b.chest then sx, sy, sz = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, b.chest) end
        if not sx or (sx - x) ^ 2 + (sy - y) ^ 2 > 1.0 then sx, sy, sz = x, y, z + 0.2 end
        if m.name == "knee_slam" and last then sz = sz + 0.13 else sx, sy = sx - m.dx * 0.13, sy - m.dy * 0.13 end
        -- Small, without the ring, and never over his own head: they stand so close together that he is mostly between it and the camera
        fx.hit(sx, sy, sz, m.dx, m.dy, last and 0.62 or 0.45, false, k.seen(m, sx, sy, sz))
        local lamp = fx.lamp
        if lamp and lamp.age == 0.0 then                                         -- its light comes from behind the other one, weak and short. In front it made the mask white
            lamp.x, lamp.y, lamp.z, lamp.life, lamp.much = sx + m.dx * 0.60, sy + m.dy * 0.60, sz + 0.30, 0.08, lamp.much * 0.30
        end
        fx.step(0.0, true)
        if S.BAR and not last then fx.bar(h, had / S.HEALTH, m.rec.hp / S.HEALTH, 0.95, false) end
        fx.cue(last and "knockout" or "kick_body")
        fx.jolt((last and 1.25 or 0.65) * S.SHAKE)
        d.shake(last and 220 or 140, last and 250 or 170)
        m.stop = S.PAUSE * (last and 1.5 or 1.0)                                 -- the moment both of them stand still
        if last then
            f.down[h] = { time = 0.0, renew = 9.0, look = 0.0 }
            f.tell("out", h, f.count)
            f.finish(m.ped, f.px, f.py, h, x, y, z, true)
            if S.TAKE_SLOW > 0.0 and S.TAKE_SLOW < 1.0 and f.slow and not f.slow.on then f.slow.start(S.TAKE_SLOW, 0.14, m.ped) end      -- only a touch of it
        end
        return true
    end

    -- ===== every frame: Batman =====
    function k.step(ped, px, py, pz, dt)
        local m = k.now
        if not m then X.ready(ped, px, py, pz); return end
        if not m.out and not m.lost and not f.shook[m.h] then m.lost = "he is gone" end
        if m.lost and not m.out then                                             -- nobody in his hands any more: back into his guard
            k.over(m.lost)
            X.ready(ped, px, py, pz)
            return
        end
        local c, mk = m.c, m.mk
        -- the time of the move: slower until his hands have him if he comes from further away, and hardly any while a hit bites
        local rate = m.time < mk.grab and mk.grab / m.enter or 1.0
        if m.stop then m.stop = m.stop - dt; rate = 0.08; if m.stop <= 0.0 then m.stop = nil end end
        f.real, f.since, f.dt = f.real + dt, f.since + dt, dt
        m.was, m.time = m.time, math.min(c.seconds, m.time + dt * S.SPEED * rate)
        f.time = m.time
        f.ramp = clamp(f.ramp + dt / 0.09, 0.0, 1.0)
        f.w = smooth(f.ramp)
        if m.time >= mk.free and not f.hit then
            f.hit = true
            log(string.format("fight: takedown %d. done after %.2f s, he was %.2f m from his place at most%s", k.n, f.real, m.lag, m.out and "" or ", but he got away"))
        end
        f.safe = not f.hit or m.time < mk.free + 0.10
        if m.time >= c.seconds - 0.001 then k.over(); X.ready(ped, px, py, pz); return end
        f.turned = f.turn * smooth(f.real / (0.80 * m.enter))
        f.heading = wrap(f.h0 + f.turned)
        local hx, hy = X.hips(c, m.time, false)
        local e = 1.0 - smooth(f.real / m.enter)
        local u = clamp(f.real / m.enter, 0.0, 1.0)
        local go = m.enter * u * (1.0 - u) ^ 2                                   -- the speed he comes with goes over into it
        local give = m.short * smooth((f.real - m.enter) / 0.35)
        local x = m.ox + m.ex * e + hx * m.ch - hy * m.sh + m.gx * go - m.dx * give
        local y = m.oy + m.ey * e + hx * m.sh + hy * m.ch + m.gy * go - m.dy * give
        f.dodge.rx, f.dodge.ry = -(m.ex * e + m.gx * go), -(m.ey * e + m.gy * go)      -- his feet come down where he will be
        if f.edge then x, y = f.edge[1], f.edge[2]
        else
            local _, _, gz = d.raycast(ped, x, y, f.level + 1.35, x, y, f.level - 1.6, 17)
            if not gz or math.abs(gz - f.ground) > 0.7 then f.edge = { px, py }; x, y = px, py
            else f.level = f.level + (gz - f.level) * (1.0 - math.exp(-16.0 * dt)) end
        end
        f.x, f.y, f.z = x, y, f.level + 1.0 + f.rest
        X.move_to(ped, px, py, pz, x, y, f.z, dt)
        if not f.on then return end
        X.look_there(ped, dt, false)
        local s = f.shook[m.h]
        local dz = s and s.z and s.taken and clamp(s.z - f.z, -0.36, 0.36) or 0.0
        k.lift = (k.lift or 0.0) + (dz - (k.lift or 0.0)) * (1.0 - math.exp(-14.0 * dt))
        k.hold = smooth((m.time - mk.grab * 0.4) / (mk.grab * 0.5)) * (1.0 - smooth((m.time - mk.hits[#mk.hits] - 0.04) / 0.16))
        local n = m.hit + 1
        if mk.hits[n] and m.time >= mk.hits[n] and not m.lost then
            m.hit = n
            if not lands(m, n == #mk.hits) then m.lost = "he is gone" elseif n == #mk.hits then m.out = true end
        end
    end

    -- ===== every frame: the other one =====
    -- called for him like a stagger. Until the last hit is through he is put on his place and turned; from "fall" on he is asked to let go, and nothing
    -- moves him any more, or the game would take the fall back
    local up = { raw = 0.0, now = 0.0 }
    local STEPS = { l = { 0.02, 0.19 }, r = { 0.13, 0.31 } }                     -- when each of his feet goes and is there
    local function let_go(m, s, why)                                             -- it is broken off: his pose fades, and he is the game's again
        if m.lost then return end
        m.lost, s.fading = why, 0.0
        if not m.out then log(string.format("fight: takedown %d. broken off after %.2f s: %s", k.n, f.real or 0.0, why)) end
    end
    function k.him(h, s, dt)
        local m = s.pair or k.now
        if not m or m.h ~= h then f.shook[h] = nil; pcall(vise.anim.pose.clear, h); return end
        s.pair = m
        s.time = s.time + dt
        if s.from then s.from = s.from + dt end
        local limp = game("PED::IS_PED_RAGDOLL", "h->b", h) == true
        if m.out and limp then                                                   -- he lies there, and keep() looks after him
            log(string.format("fight: taken down, limp %.2f s after he was asked", m.asked and s.time - m.asked or 0.0))
            f.shook[h] = nil
            pcall(vise.anim.pose.clear, h)
            if first("getup") then game("PED::_BLOCK_PED_GETUP_FOR_TIME", "h,i32->", h, math.floor(S.OUT * 1000)) end
            return
        end
        if not m.out and (limp or not X.there(h) or game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) == true) then
            f.shook[h] = nil
            pcall(vise.anim.pose.clear, h)
            m.lost = m.lost or "he fell or died"
            log(string.format("fight: takedown %d. broken off after %.2f s: something else has him", k.n, f.real or 0.0))
            return
        end
        if f.loose[h] and not m.out then let_go(m, s, "a batarang got him") end
        if s.fading then
            s.fading = s.fading + dt
            if s.fading > 0.28 then f.shook[h] = nil; pcall(vise.anim.pose.clear, h); return end
        end
        -- once Batman is through with it, the other one still falls on by himself
        local t = m.time
        if m.over then m.time = m.time + dt; t = m.time end
        t = math.min(t, m.v.seconds - 0.01)
        local mk = m.mk
        if not m.asked and not s.fading then
            local hx, hy = X.hips(m.v, t, false)                                 -- seen from himself: he looks at Batman
            local give = m.short * smooth(((f.real or 9.0) - m.enter) / 0.35)
            local x, y = m.vx - (hx * m.ch - hy * m.sh) - m.dx * give, m.vy - (hx * m.sh + hy * m.ch) - m.dy * give
            local ax, ay = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
            if ax and m.told then
                local lag = math.sqrt((ax - m.told[1]) ^ 2 + (ay - m.told[2]) ^ 2)
                m.lag = math.max(m.lag, lag)
                if lag > 0.75 and not m.out then let_go(m, s, string.format("the game has him %.1f m away", lag)) end
            end
            if not s.fading then
                local dx, dy = x - s.x, y - s.y
                local l = math.sqrt(dx * dx + dy * dy)
                local wall = false
                if l > 0.004 then
                    local r = (l + 0.24) / l
                    wall = m.out ~= true and d.raycast(h, s.x, s.y, s.z + 0.2, s.x + dx * r, s.y + dy * r, s.z + 0.2, 19) ~= nil
                    s.dx, s.dy = dx / l, dy / l
                else s.dx, s.dy, l = 0.0, 0.0, 0.0 end
                if wall then let_go(m, s, "a wall in between")
                elseif X.slide(h, s, l, 0.0) then
                    s.x, s.y, s.ground, s.z = x, y, s.level, s.level + s.rest
                    m.told = m.told or {}
                    m.told[1], m.told[2] = x, y
                elseif not m.out then let_go(m, s, "the game has him somewhere else") end
            end
            -- he turns to Batman, whichever way he stood
            local want = m.look + math.pi
            m.face = wrap(m.face + clamp(wrap(want - m.face), -14.0 * dt, 14.0 * dt))
            d.face(h, m.face)
            if first("turn") then game("PED::SET_PED_DESIRED_HEADING", "h,f32->", h, m.face) end
        end
        if m.out and t >= mk.fall then
            if not m.asked then m.asked, m.next, m.kind = s.time, s.time + 0.04, 0
            elseif s.time >= m.next then
                X.limp(h, 14.0, m.kind)
                m.kind, m.next = m.kind + 1, s.time + (m.kind > 6 and 1.2 or 0.10)
            end
        end
        if m.out and not m.fell and t >= mk.ground then
            m.fell = true
            fx.cue("fall")
            local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
            if x then fx.puff(x, y, s.level or s.ground, 1.4, 1.0) end
        end
        local body = X.flesh(h)
        if #body.list < 4 or (body.bad or 0) > 2 then if not m.out then let_go(m, s, "his body can't be moved") end; return end
        local _, _, raw = X.hips(m.v, t, false)
        up.raw, up.now = raw, raw
        if s.from and s.up0 then up.now = s.up0 + (raw - s.up0) * smooth(s.from / 0.14) end
        s.up = up.now
        s.w = (s.w0 + (1.0 - s.w0) * smooth(s.time / 0.12)) * (s.fading and 1.0 - smooth(s.fading / 0.26) or 1.0)
        local step = nil
        if m.l and m.r and s.time < STEPS.r[2] and s.time < mk.grab + 0.22 and not s.fading then
            local ch, sh = math.cos(m.face or m.look), math.sin(m.face or m.look)
            step = function(side)
                local a, b = STEPS[side][1], STEPS[side][2]
                local e = smooth((s.time - a) / (b - a))
                if e >= 1.0 then return 0.0, 0.0, 0.0 end
                local rx, ry = X.recorded(m.v, t, false, X.legs[side], raw)
                local ox, oy = m[side][1] - s.x, m[side][2] - s.y
                local dx, dy = ox * ch + oy * sh - rx, -ox * sh + oy * ch - ry
                local far = math.sqrt(dx * dx + dy * dy)
                return dx * (1.0 - e), dy * (1.0 - e), math.min(0.10, 0.03 + 0.14 * far) * clamp(far / 0.08, 0.0, 1.0) * 4.0 * e * (1.0 - e)
            end
        end
        X.pose_of(s, h, body, m.v, t, up, s.w, 0.0, 0.0, 0.0, 0.0, step, nil)
        if m.out and not f.down[h] then f.shook[h] = nil; pcall(vise.anim.pose.clear, h) end      -- far away by now
    end

    -- through with it, or cut off (why). The other one: out already, then he falls on by himself, else he is let go
    function k.over(why)
        local m = k.now
        if not m then return end
        m.over = true
        local s = f.shook[m.h]
        if not m.out and s and s.taken then let_go(m, s, why or "?") end
        k.now = nil
        if k.cam then k.cam.out = k.cam.out or 0.0 end
    end

    -- ===== the camera: a little closer and a little round to the side, without a cut =====
    -- One of its own that starts exactly where the game's is, comes closer to the two of them, swings round them until his back and cape don't hide them, and
    -- goes back again. The middle of the two stays where it is in the picture. Nothing solid may come in between
    local function gone(x)
        fx.lens = nil
        if not x then return end
        pcall(function()
            game("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
            if game("CAMERA::DOES_CAM_EXIST", "i32->b", x.id) == true then
                game("CAMERA::SET_CAM_ACTIVE", "i32,b->", x.id, false)
                game("CAMERA::DESTROY_CAM", "i32,b->", x.id, false)
            end
        end)
        if (k.cams or 0) <= 8 then log(string.format("fight: takedown camera, %.1f s, at most %.0f degrees round and %.1f m closer, given back %.2f m from the game's", x.time, math.deg(x.most or 0.0), x.near or 0.0, x.rest or 0.0)) end
    end
    local function eye()
        local x, y, z = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        local p, _, h = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        if not x or not p then return nil end
        return x, y, z, p, h, game("CAMERA::GET_GAMEPLAY_CAM_FOV", "->f32") or 50.0
    end
    -- where it is when it is all the way there: seen from the middle, turned by a and closer
    local function spot(a, x, y, z, turn, near)
        local dx, dy, dz = x - a.x, y - a.y, z - a.z
        local c, q = math.cos(turn), math.sin(turn)
        local e = 1.0 - near
        return a.x + (dx * c - dy * q) * e, a.y + (dx * q + dy * c) * e, a.z + dz * e
    end
    function k.camera(m)
        if S.TAKE_CLOSER <= 0.0 or k.cam or not first("take_cam") then return end
        local x, y, z, p, h, v = eye()
        local a, b, c = game("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        if not x or not a or (a - x) ^ 2 + (b - y) ^ 2 + (c - z) ^ 2 > 1.0 then return end      -- another camera shows the picture: that is left alone
        local id = game("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", 0x019286A9, x, y, z, p, 0.0, h, v, true, 2)
        if not id or id < 0 or game("CAMERA::DOES_CAM_EXIST", "i32->b", id) ~= true then log("fight: no camera for the takedown, the game's stays"); return end
        game("CAMERA::SET_CAM_ACTIVE", "i32,b->", id, true)
        game("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
        local a = { id = id, time = 0.0, x = (m.vx + f.px) * 0.5, y = (m.vy + f.py) * 0.5, z = m.vz + 0.15, turn = 0.0, most = 0.0, near = 0.0 }
        -- which way round: the side with room, first of all the one from which it already sees him more from the side
        local want = math.rad(clamp(S.TAKE_ASIDE, 0.0, 60.0))
        if want > 0.0 then
            local vx, vy = x - a.x, y - a.y
            local side = (vx * m.ch + vy * m.sh) > 0.0 and 1.0 or -1.0           -- on his right already, or on his left
            for i = 1, 2 do
                local sx, sy, sz = spot(a, x, y, z, side * want, clamp(S.TAKE_CLOSER, 0.0, 0.5))
                if not d.raycast(m.ped, a.x, a.y, a.z, sx, sy, sz, 19) then a.turn = side * want; break end
                side = -side
            end
        end
        k.cam, k.cams = a, (k.cams or 0) + 1
    end
    function k.look(dt)                                                          -- every frame, whatever he does
        local a = k.cam
        if not a then return end
        a.time = a.time + dt
        if a.out then a.out = a.out + dt end
        local x, y, z, p, h, v = eye()
        if not x or a.out and a.out > 0.55 or a.time > 5.0 or game("CAMERA::DOES_CAM_EXIST", "i32->b", a.id) ~= true then
            if x and a.lx then a.rest = math.sqrt((a.lx - x) ^ 2 + (a.ly - y) ^ 2 + (a.lz - z) ^ 2) end
            k.cam = nil
            gone(a)
            return
        end
        local m = k.now
        if m then                                                                -- the middle of the two, softly
            local q = 1.0 - math.exp(-5.0 * dt)
            local ox, oy = m.told and m.told[1] or m.vx, m.told and m.told[2] or m.vy
            a.x, a.y = a.x + ((f.x + ox) * 0.5 - a.x) * q, a.y + ((f.y + oy) * 0.5 - a.y) * q
        end
        -- in and out as softly as it can: no speed at both ends, no jerk
        local function ease(u) u = clamp(u, 0.0, 1.0); return u * u * u * (10.0 + u * (6.0 * u - 15.0)) end
        local much = ease(a.time / 0.60) * (a.out and 1.0 - ease(a.out / 0.55) or 1.0)
        local turn, near = a.turn * much, clamp(S.TAKE_CLOSER, 0.0, 0.5) * much
        local cx, cy, cz = spot(a, x, y, z, turn, near)
        local hx, _, _, reach = d.raycast(m and m.ped or f.ped, a.x, a.y, a.z, cx, cy, cz, 19)
        if hx then                                                               -- something came in between: in front of it
            local l = math.sqrt((cx - a.x) ^ 2 + (cy - a.y) ^ 2 + (cz - a.z) ^ 2)
            local e = clamp((reach - 0.25) / math.max(0.1, l), 0.2, 1.0)
            cx, cy, cz = a.x + (cx - a.x) * e, a.y + (cy - a.y) * e, a.z + (cz - a.z) * e
        end
        a.most, a.near = math.max(a.most, math.abs(turn)), math.max(a.near, near * math.sqrt((x - a.x) ^ 2 + (y - a.y) ^ 2 + (z - a.z) ^ 2))
        a.lx, a.ly, a.lz = cx, cy, cz
        local e = math.cos(p)
        a.seen = a.seen or {}
        a.seen.pitch, a.seen.x, a.seen.y, a.seen.z, a.seen.heading, a.seen.fx, a.seen.fy, a.seen.fz = p, cx, cy, cz, wrap(h + turn), -math.sin(h + turn) * e, math.cos(h + turn) * e, math.sin(p)
        fx.lens = a.seen
        game("CAMERA::SET_CAM_COORD", "i32,v3,b->", a.id, cx, cy, cz, false)
        game("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", a.id, p, 0.0, wrap(h + turn), 2, false)
        if first("take_fov") then game("CAMERA::SET_CAM_FOV", "i32,f32->", a.id, clamp(v, 5.0, 120.0)) end
    end
    -- at once, for F9, a car, death, a reload
    function k.clear()
        if k.cam then local a = k.cam; k.cam = nil; gone(a) end
        for h, s in pairs(f.shook) do                                            -- out already, but not on the ground yet: he still goes down
            if s.taken and s.pair and s.pair.out then X.limp(h, 14.0, 1) end
        end
        if k.now then k.now.over = true; k.now = nil end
        k.want, k.took = 0.0, 0
    end
    return k
end

return K
