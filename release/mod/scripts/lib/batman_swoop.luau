-- The takedown out of the glide: while he glides, the best enemy below gets a mark. Y (T on the keyboard), pressed anew, and he goes down on him,
-- both feet off the ground until the kick lands; the other one is thrown back and out, he lands and stands in his guard. From high up he lands
-- on one knee instead. If the way is blocked or there is no place to land, there is no mark and it doesn't begin. Nobody dies from it.
-- batman_grapple_glide.luau makes it once (bat.swoop). It belongs in scripts\lib. The kick is one of the fight's moves (batman_fight_air.luau).
local P = {}

-- ===== change a number here, save, and it reloads while the game runs =====
P.set = {
    ON = 1,                 -- 0: no marks in the glide, and Y does nothing there
    REACH = 38.0,           -- how far away he may be (metres)
    CONE = 52.0,            -- and how far to the side of where he looks (degrees)
    LOW = 2.5,              -- he has to be at least so much higher than him (metres)
    SPEED = 24.0,           -- no faster than this on the way down (metres per second)
    POWER = 1.25,           -- how hard the other one is thrown back. 1 = like the last strike of a fight
    HERO = 14.0,            -- from so many metres up he lands on one knee. 0 = never
}

local HIT, DOWN, STANDS = nil, nil, 1.22         -- in the kick (seconds): it lands; he is on his feet; he stands
local WALK = { 0x4D8FB4C1, 0xFDA83190 }
local clamp = math.clamp
local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
local function wrap(a) return (a + math.pi) % (2.0 * math.pi) - math.pi end

-- d: bat, game, log, ray, normal, place, face (his heading, eased), turn_to (at once), mode, pose (pose_step), foot (foot_step), stand, fall (free fall with a speed), between,
--    moves (reader of the fight's moves), shake, below, quiet, clear (gives a bone back)
function P.new(d)
    local S, bat, game, M = P.set, d.bat, d.game, d.moves
    local D = { v = 0.0, k = 0.0 }
    local s, now, up, was, room = nil, 0.0, 0.0, false, nil
    local clip = M.open("side_kick")
    local mk = clip.marks
    HIT, DOWN = mk.hit, mk.down
    local ENTER = vise.joaat("INPUT_ENTER")
    local how = { up = 0.0, down = 60.0, low = 85.0, standing = true, eye = 0.0 }
    local others = { reach = 12.0, up = 2.5, down = 2.5, cone = 180.0, low = 90.0 }
    local extra, added, names = { skel_root = { pos = { x = 0.0, y = 0.0, z = 0.0 }, rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } } }, false, {}
    for b in pairs(clip.bones) do names[#names + 1] = b end
    for b in pairs(clip.still) do names[#names + 1] = b end

    local function there(h) return vise.native.handle_valid(h) and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true) ~= true and game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) ~= true end
    -- where the kick is at its time t, seen from where it began: to his right, ahead, up
    local function way(t) return M.hips(clip, t) end
    local hx0, hy0 = way(0.0)
    local hx1, hy1, hz1 = way(HIT)

    -- ===== can he get there, and is there a place to land? =====
    local function look(ped, px, py, pz, h, tx, ty, tz, full)
        local dx, dy, high = tx - px, ty - py, pz - tz
        local flat = math.sqrt(dx * dx + dy * dy)
        if high < S.LOW then return nil, "too low" end
        if flat < math.max(3.0, high * 0.42) then return nil, "too steep" end
        dx, dy = dx / flat, dy / flat
        -- he comes down a step before him
        local reach = mk.reach - 0.10
        local x, y = tx - dx * reach, ty - dy * reach
        local _, _, gz = d.ray(ped, x, y, tz + 0.7, x, y, tz - 2.2, 17)
        if not gz then return nil, "no ground" end
        local nx, _, nz = d.normal()
        if nx and nz < 0.82 then return nil, "a slope" end
        if math.abs(gz - (tz - 1.0)) > 0.45 then return nil, "a step" end
        if d.ray(ped, x, y, gz + 0.4, x, y, gz + 2.3, 17) then return nil, "something over it" end
        if not full then return gz end
        return gz, nil, dx, dy, x, y
    end

    -- the way down: a curve that leaves the way he flies now and comes in flatter than it began
    local function curve(o, u, T)
        local a, b = u * u, u * u * u
        local h1, h2, h3, h4 = 2.0 * b - 3.0 * a + 1.0, b - 2.0 * a + u, -2.0 * b + 3.0 * a, b - a
        return h1 * o.x0 + h2 * T * o.vx + h3 * o.x1 + h4 * T * o.wx, h1 * o.y0 + h2 * T * o.vy + h3 * o.y1 + h4 * T * o.wy, h1 * o.z0 + h2 * T * o.vz + h3 * o.z1 + h4 * T * o.wz
    end
    local function finish(o, tx, ty, gz)         -- where his hips are when the kick lands, and how fast
        local dx, dy = tx - o.x0, ty - o.y0
        local flat = math.max(0.5, math.sqrt(dx * dx + dy * dy))
        dx, dy = dx / flat, dy / flat
        o.dx, o.dy, o.gz = dx, dy, gz
        local reach, side = mk.reach - 0.10, mk.side
        o.hx, o.hy = tx - dx * reach - dy * side, ty - dy * reach + dx * side          -- where he would have stood for it
        local r, a = hx1 - hx0, hy1 - hy0
        o.x1, o.y1, o.z1 = o.hx + dy * r + dx * a, o.hy - dx * r + dy * a, gz + 1.0 + hz1
        local e = clamp(math.atan2(o.z0 - o.z1, flat) * 0.45, 0.10, 0.62)
        o.wx, o.wy, o.wz = dx * o.v1 * math.cos(e), dy * o.v1 * math.cos(e), -o.v1 * math.sin(e)
    end
    local function begin(ped, px, py, pz, g, ground, c)
        local gz, why = look(ped, px, py, pz, c.h, c.x, c.y, c.z - 0.25, true)
        if not gz then return why end
        local out = g.out or { 0.0, 0.0, 0.0 }
        local o = { h = c.h, x0 = px, y0 = py, z0 = pz, vx = out[1], vy = out[2], vz = out[3], t = 0.0, drop = 0.0, heading = g.heading, bad = 0.0 }
        local v0 = math.sqrt(out[1] ^ 2 + out[2] ^ 2 + out[3] ^ 2)
        o.v1 = clamp(v0 + 5.0, 14.0, S.SPEED)
        finish(o, c.x, c.y, gz)
        local long = math.sqrt((o.x1 - px) ^ 2 + (o.y1 - py) ^ 2 + (o.z1 - pz) ^ 2) * 1.04
        o.T = math.max(0.42, long / math.max(6.0, (v0 + o.v1) * 0.5))
        -- the whole way, at the height of his chest and of his feet
        local ax, ay, az = px, py, pz
        for i = 1, 8 do
            local bx, by, bz = curve(o, i / 8, o.T)
            if i < 8 and d.ray(ped, ax, ay, az + 0.3, bx, by, bz + 0.3, 19) or d.ray(ped, ax, ay, az - 0.75, bx, by, bz - (i == 8 and 0.55 or 0.75), 17) then return "something is in the way" end
            ax, ay, az = bx, by, bz
        end
        o.drop = pz - gz - 1.0
        -- his speed carries him on a little after it, if there is ground
        local ex, ey = o.x1 + o.dx * 1.3, o.y1 + o.dy * 1.3
        local _, _, ez = d.ray(ped, ex, ey, gz + 1.0, ex, ey, gz - 0.5, 17)
        o.slide = ez and math.abs(ez - gz) < 0.3 and not d.ray(ped, o.x1, o.y1, gz + 0.7, ex, ey, gz + 0.7, 17) and 0.55 or 0.0
        s = o
        return nil
    end

    -- ===== every frame of a glide. true: it has begun, and the glide is over =====
    local again, said = 0.0, 0.0
    function D.watch(ped, g, px, py, pz, height, ground, dt)
        now = now + dt
        if bat.fight then bat.fight.flies = nil end
        local y, key = vise.input.pad_is_down("Y") == true, vise.input.just_pressed("T") == true
        local press = key or y and not was and up >= 0.3
        was = y
        if g.time < 0.05 then up = 0.0 end
        up = y and 0.0 or up + dt
        if S.ON == 0 or d.quiet() or g.time < 0.35 or bat.aim and bat.aim.on then D.on = nil; return false end
        how.reach, how.cone = S.REACH, S.CONE
        bat.target.ask("glide", how)
        local c = bat.target.chosen
        if not c or not c.seen then D.on = nil; room = nil; return false end
        -- a place to land: looked at five times a second
        if not room or room.h ~= c.h or now >= room.till then
            local ok, why = look(ped, px, py, pz, c.h, c.x, c.y, c.z - 0.25, false)
            room = { h = c.h, till = now + 0.2, ok = ok ~= nil, why = why }
        end
        if not room.ok then
            D.on = nil
            if press and now > said then said = now + 1.0; d.log("glide takedown: not now, " .. (room.why or "no place")) end
            return false
        end
        if D.on ~= c.h then D.on = c.h; d.log(string.format("glide takedown: somebody is marked, %.0f m away, %.0f m lower", c.dist, pz - c.z)) end
        bat.target.mark(c.x, c.y, c.z, "chosen")
        game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, ENTER, true)
        if not press or now < again then return false end
        again = now + 0.4
        local why = begin(ped, px, py, pz, g, ground, c)
        if why then d.log("glide takedown: not now, " .. why); return false end
        d.mode("swoop")
        D.on, D.v = nil, g.v
        d.log(string.format("glide takedown: down on him, %.0f m in %.2f s, %.0f m of height", math.sqrt((s.x1 - px) ^ 2 + (s.y1 - py) ^ 2 + (s.z1 - pz) ^ 2), s.T, s.drop))
        return true
    end

    -- broken off: he falls on with the speed he has, and the free fall takes care of the landing
    local function off(ped, why)
        local o = s
        s, D.fade = nil, 0.22
        d.log("glide takedown: broken off, " .. why)
        d.fall(o.ux or o.vx, o.uy or o.vy, o.uz or o.vz)
    end

    -- ===== down on him, and on his feet =====
    function D.step(ped, px, py, pz, dt)
        local o = s
        if not o then d.mode("idle", "no takedown"); return end
        if bat.fight then bat.fight.flies = true end
        o.t = o.t + dt
        for _, b in ipairs(WALK) do game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, b, true) end
        game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, ENTER, true)
        if o.t > o.T + 3.0 then s = nil; d.mode("idle", "took too long"); d.log("glide takedown: took too long, let go"); return end
        if not o.hit then
            local left = o.T - o.t
            local tx, ty, tz = nil, nil, nil
            if there(o.h) then tx, ty, tz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", o.h, true) end
            if left > 0.12 then
                if not tx then return off(ped, "he isn't there any more") end
                if math.abs(tz - 1.0 - o.gz) > 1.2 or (tx - o.x1) ^ 2 + (ty - o.y1) ^ 2 > 25.0 then return off(ped, "he has got away") end
                finish(o, tx, ty, o.gz)
            end
            local x, y, z = o.x1, o.y1, o.z1
            if left > 0.0 then
                x, y, z = curve(o, o.t / o.T, o.T)
                local mx, my, mz = x - px, y - py, z - pz
                local l = math.max(0.001, math.sqrt(mx * mx + my * my + mz * mz))
                local e = (l + 0.45) / l
                if left > 0.10 and d.ray(ped, px, py, pz + 0.2, px + mx * e, py + my * e, pz + mz * e + 0.2, 17) then return off(ped, "something is in the way") end
                o.ux, o.uy, o.uz = mx / dt, my / dt, mz / dt
                D.v = l / dt
            end
            z = math.max(z, o.gz + 1.0)
            d.place(ped, x, y, z)
            game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, 0.0, 0.0, 0.0)
            local want = math.atan2(-o.dx, o.dy)
            if left > HIT then                   -- still on his wings, steeper and steeper
                local flat = math.sqrt((o.ux or o.vx) ^ 2 + (o.uy or o.vy) ^ 2)
                o.heading = flat > 2.0 and math.atan2(-(o.ux or o.vx), o.uy or o.vy) or want
                d.face(ped, o.heading, dt)
                D.k, o.at = 0.0, nil
                d.pose(ped, dt, { angle = math.atan2(o.uz or o.vz, math.max(1.0, flat)), turn = 0.0, speed = D.v, load = 0.2 })
                return
            end
            o.at = HIT - math.max(0.0, left)
            o.begun = o.begun or o.at
            D.k = smooth((o.at - o.begun + dt) / math.min(0.24, (HIT - o.begun) * 0.75 + 0.03))
            d.face(ped, want, dt)
            extra.skel_root.pos.z = 0.0
            d.pose(ped, dt, { throw = true, angle = -0.6, turn = 0.0, speed = D.v, load = 0.0, land = 1.0, fall = 0.0 })
            if left > 0.0 then return end
            -- it lands
            o.hit, o.at, o.stop = true, HIT, 0.045
            o.bx, o.by, o.z = o.x1, o.y1, o.gz
            local fx, fy, fz = o.hx + o.dy * mk.side + o.dx * mk.reach, o.hy - o.dx * mk.side + o.dy * mk.reach, o.gz + 1.0 + mk.high
            local near = tx and (tx - fx) ^ 2 + (ty - fy) ^ 2 < 1.2
            local fell = near and bat.fight and bat.fight.fell(ped, o.h, o.dx, o.dy, fx, fy, fz, S.POWER)
            bat.target.hurt(o.h)
            if fell then
                d.shake(260, 240)
                if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:moment", { what = "glide_takedown" }) end
            end
            d.log(string.format("glide takedown: %s, %.2f m from the spot, after %.2f s, from %.0f m up", fell and "HIT, he is out" or "missed him", tx and math.sqrt((tx - fx) ^ 2 + (ty - fy) ^ 2) or -1.0, o.t, o.drop))
            o.t, o.T, o.since = 0.0, 0.0, 0.0
            return
        end
        -- the kick has landed: he comes down and catches himself
        if o.stop > 0.0 then o.stop = o.stop - dt else o.at = o.at + dt end
        o.since = o.since + dt
        bat.target.ask("glide", others)          -- who else is there
        D.v = D.v * math.exp(-8.0 * dt)
        local a, b, c = way(math.min(o.at, clip.seconds))
        local r, h = a - hx1, b - hy1
        local on = o.slide * (1.0 - (1.0 - clamp(o.since / 0.45, 0.0, 1.0)) ^ 2.2)
        local x, y = o.bx + o.dy * r + o.dx * (h + on), o.by - o.dx * r + o.dy * (h + on)
        local _, _, gz = d.ray(ped, x, y, o.z + 0.9, x, y, o.z - 1.2, 17)
        if gz and math.abs(gz - o.z) < 0.5 then o.z = o.z + (gz - o.z) * (1.0 - math.exp(-20.0 * dt))
        elseif not o.edge then o.edge = true; o.slide = 0.0; o.bx, o.by = px - o.dy * r - o.dx * h, py + o.dx * r - o.dy * h; x, y = px, py end      -- the edge of a roof: he stays on it
        local z = o.z + 1.02
        d.place(ped, x, y, math.max(z, o.z + 1.0 + c))
        extra.skel_root.pos.z = math.min(0.0, o.z + 1.0 + c - z)
        game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, 0.0, 0.0, 0.0)
        d.turn_to(ped, math.atan2(-o.dx, o.dy))
        D.k = 1.0
        if o.at >= 0.80 and not o.asked and S.HERO > 0.0 and o.drop >= S.HERO and bat.hero then      -- from high up: on one knee
            o.asked = true
            if bat.hero.land(ped, { drop = o.drop, heading = math.atan2(-o.dx, o.dy), vx = 0.0, vy = 0.0, x = x, y = y, ground = o.z, from = "a takedown" }) then
                s, D.fade = nil, 0.12
                d.log("glide takedown: over, down on one knee")
                return
            end
        end
        if o.at >= DOWN and not o.down then
            o.down = true
            d.stand(ped, x, y, o.z)
            d.shake(120, 140)
            local fx = bat.fight and bat.fight.fx
            if fx and fx.puff then pcall(fx.puff, x, y, o.z, 0.7, 0.8) end
        end
        d.pose(ped, dt, { throw = true, angle = -0.6, turn = 0.0, speed = 0.0, load = 0.0, land = 1.0, fall = 0.0, hurry = 0.32 })
        local sx, sy = d.stick()
        local wants = o.down and sx * sx + sy * sy > 0.12
        if o.at >= STANDS or wants and o.at > DOWN + 0.10 then
            s, D.fade = nil, nil
            local f, more = bat.fight, 0
            for i = 1, bat.target.n do
                local e = bat.target.list[i]
                if e.h ~= o.h and e.foe and (e.x - x) ^ 2 + (e.y - y) ^ 2 < 81.0 then more = more + 1 end
            end
            d.mode("idle", "stands")
            if f and more > 0 and not f.no then       -- there are more of them: straight into his guard, out of this very pose
                D.k = 0.0
                d.give(ped, dt)                  -- the pose in the air is over, in this same picture
                D.clean(ped)
                f.near = math.max(f.near, 1)
                if f.enter(ped, x, y, math.max(z, o.z + 1.0 + c), "side_kick", o.at) then d.foot(ped, x, y, z, dt) end
            end
            d.log("glide takedown: over, " .. (more > 0 and "in his guard" or "he stands"))
        end
    end
    function D.running() return s ~= nil end

    -- ===== his body. The same places as the landing on one knee: before the cape is worked out, and his hips after they were tilted =====
    local function one(name, r, k, t)
        local x, y, z, w = M.turn(clip, name, t)
        if not x then return end
        if k < 1.0 then x, y, z, w = d.between(r.x, r.y, r.z, r.w, x, y, z, w, k) end
        r.x, r.y, r.z, r.w = x, y, z, w
    end
    local last, before = 0.0, 0.0
    function D.clean(ped)
        if not added then return end
        added = false
        for name, row in pairs(extra) do
            if d.set[name] == row then d.set[name] = nil; if ped then d.clear(ped, name) end end      -- (the landing on one knee has some of the same)
        end
    end
    function D.put(ped, rows, set, dt, time)
        local fresh = time < before              -- another pose has begun since: what was here is over
        before = time
        if s and d.mode() == "swoop" then last = s.at or last
        else
            if s then s, D.fade = nil, 0.22 end                -- something else has taken him
            if fresh then D.k = 0.0 elseif D.fade then D.k = math.max(0.0, D.k - dt / D.fade) end
            last = last + dt
        end
        if D.k <= 0.0 then D.clean(ped); return end
        for i = 1, #names do
            local name = names[i]
            local row = rows[name] or extra[name]
            if not row then row = { rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }; extra[name] = row; if added then set[name] = row end end
            if name ~= "skel_pelvis" and name ~= "skel_spine_root" then one(name, row.rot, rows[name] and D.k or 1.0, last) end
        end
        if not added then added = true; for name, row in pairs(extra) do set[name] = row end end
    end
    function D.waist(rows)
        if D.k <= 0.0 then return end
        for _, name in ipairs({ "skel_pelvis", "skel_spine_root" }) do one(name, rows[name].rot, D.k, last) end
    end
    -- everything of it is over at once: into a car, into the water, switched off
    function D.drop(ped) s, room, D.on = nil, nil, nil; D.k = 0.0; D.clean(ped) end
    -- a mistake in here switches only this off, and he falls on
    for _, n in ipairs({ "watch", "step", "put", "waist", "drop" }) do
        local f = D[n]
        D[n] = function(...)
            local fine, a = pcall(f, ...)
            if fine then return a end
            d.log("glide takedown: off, " .. string.sub(tostring(a), 1, 180))
            bat.swoop, s = nil, nil
            pcall(D.clean)
            if d.mode() == "swoop" then d.fall(0.0, 0.0, -3.0) end
        end
    end
    -- the Batclaw hangs on it: scripts\lib\batman_claw.luau. Without that file there is none, and nothing else changes
    d.swoop = D
    local fine, claw = pcall(function() return require("batman_claw").new(d) end)
    if fine then bat.claw = claw else d.log("batclaw: not there, " .. string.sub(tostring(claw), 1, 140)) end
    return D
end

return P
