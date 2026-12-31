-- Batman's grapnel: how his body takes the line, the gun in his hand and the claw on the line.
-- batman_grapple_glide.luau reads this file. It has to be in the folder scripts\lib. Without it the grapple works as in test 21.

local F = {}
F.set = {
    SMOOTH = 1.0,       -- how softly his joints go from one pose to the next on the line (1 = soft, 2 = twice as quick, 0 = as in test 21)
    LEGS = 1.0,         -- how much his legs hang behind when he is pulled (0 = not at all)
    KICK = 1.0,         -- how hard the shot kicks his arm (0 = not at all)
    CROUCH = 1.0,       -- how deep he goes into his knees before the pull and when he comes down (0 = not at all)
    GUN = true,         -- the gun in his hand and the claw on the line. false: only the line, as in test 21
    SPEED = true,       -- a glide starts with the speed he really has, also straight out of the car
}
-- the models: files in mods\stream\batman_gadgets\addon
F.models = { gun = "dk_grapnel_gun", claw = "dk_grapnel_claw", folded = "dk_grapnel_claw_in" }

function F.new(T)
    local N = { on = false, rest = 0.0, time = 0.0 }
    local C, pose, rows, log = F.set, T.pose, T.rows, T.log
    local mul, turned, clamp, smooth, wrap, flex, bounce, follow = T.mul, T.turn, T.clamp, T.smooth, T.wrap, T.flex, T.bounce, T.follow
    local sqrt, exp, sin, cos, atan2, abs, min, max, rad, deg = math.sqrt, math.exp, math.sin, math.cos, math.atan2, math.abs, math.min, math.max, math.rad, math.deg
    local function at(x) return { x = x, v = 0.0 } end

    -- ===== no joint ever jumps =====
    -- Every joint has weight: it goes to where the pose wants it, but it needs a moment to start and to stop, and it is
    -- never faster than an arm or a leg can be. rate: how quickly it answers, most: from this angle on it doesn't get faster
    local list = {}
    for name in pairs(rows) do
        if name ~= "skel_pelvis" and name ~= "skel_spine_root" then                                -- these two only carry the tilt of the whole body, and that has its own weight
            local arm = string.find(name, "skel_r_", 1, true) and (string.find(name, "arm", 1, true) or string.find(name, "clav", 1, true) or string.find(name, "hand", 1, true))
            local finger, leg = string.find(name, "finger", 1, true), string.find(name, "thigh", 1, true) or string.find(name, "calf", 1, true) or string.find(name, "foot", 1, true)
            list[#list + 1] = { name = name, r = rows[name].rot, rate = arm and (string.find(name, "upper", 1, true) and 22.0 or 19.0) or finger and 32.0 or leg and 15.0 or 19.0, most = rad(arm and 52.0 or 48.0), x = 0.0, y = 0.0, z = 0.0, w = 1.0, a = 0.0, b = 0.0, c = 0.0 }
        end
    end
    -- from now on every joint goes on from where it is. fresh: nothing of the pose is seen yet, then he stands
    function N.begin(fresh)
        for _, j in ipairs(list) do
            local i, r = fresh and T.idle and T.idle[j.name], j.r
            if i then j.x, j.y, j.z, j.w = i[1], i[2], i[3], i[4] else j.x, j.y, j.z, j.w = r.x, r.y, r.z, r.w end
            if fresh or not N.on then j.a, j.b, j.c = 0.0, 0.0, 0.0 end
        end
        if not N.on then N.level() end
        N.on, N.rest, N.take = true, 0.0, fresh and (pose.from ~= nil or not T.idle)
    end
    function N.settle(line, quick, dt)
        if not N.on then return end
        if C.SMOOTH <= 0.0 then N.on = false; return end
        if line then N.rest = 0.0 else N.rest = N.rest + dt end
        local late = clamp((N.rest - 0.25) / 0.45, 0.0, 1.0)
        local gain = C.SMOOTH * (quick and 4.0 or (N.calm or 1.0) + 6.0 * late * late)                          -- off the line the poses of before take over again, step by step
        local worst = 0.0
        for _, j in ipairs(list) do
            local r = j.r
            if N.take then j.x, j.y, j.z, j.w = r.x, r.y, r.z, r.w end
            local ex, ey, ez, ew = mul(-j.x, -j.y, -j.z, j.w, r.x, r.y, r.z, r.w)
            if ew < 0.0 then ex, ey, ez, ew = -ex, -ey, -ez, -ew end
            local n = sqrt(ex * ex + ey * ey + ez * ez)
            local a = 2.0 * atan2(n, ew)
            if a > worst then worst = a end
            local k = n > 1e-7 and min(a, j.most) / n or 2.0
            ex, ey, ez = ex * k, ey * k, ez * k                                                     -- the way it still has to go
            local w = j.rate * gain
            local e = exp(-w * dt)
            local ta, tb, tc = (j.a - w * ex) * dt, (j.b - w * ey) * dt, (j.c - w * ez) * dt
            j.a, j.b, j.c = (j.a - w * ta) * e, (j.b - w * tb) * e, (j.c - w * tc) * e
            ex, ey, ez = ex + (ta - ex) * e, ey + (tb - ey) * e, ez + (tc - ez) * e                 -- and what it goes of it now
            n = sqrt(ex * ex + ey * ey + ez * ez)
            k = n > 1e-7 and sin(n * 0.5) / n or 0.5
            local x, y, z, q = mul(j.x, j.y, j.z, j.w, ex * k, ey * k, ez * k, cos(n * 0.5))
            n = 1.0 / sqrt(x * x + y * y + z * z + q * q)
            j.x, j.y, j.z, j.w = x * n, y * n, z * n, q * n
            r.x, r.y, r.z, r.w = j.x, j.y, j.z, j.w
        end
        N.take = nil
        if late >= 1.0 and (worst < 0.012 or N.rest > 1.4) then N.on = false end
    end
    -- the way he looks: it comes round, it doesn't flick round. o: a table with heading
    function N.face(o, target, rate, dt)
        local v = o.turning or 0.0
        if rate < 0.6 then v = v * exp(-5.0 * dt); o.turning = v; o.heading = wrap(o.heading + v * dt); return o.heading end
        rate = rate * 1.75
        local d = clamp(wrap(o.heading - target), -1.7, 1.7)
        local e = exp(-rate * dt)
        local t = (v + rate * d) * dt
        o.turning = (v - rate * t) * e
        o.heading = wrap(o.heading + (d + t) * e - d)
        return o.heading
    end

    -- ===== weight =====
    -- What pulls at his legs: his weight, the winch and the wind. They hang where all of that together points, and swing there
    -- like a pendulum: behind him when the line jerks him off, ahead of him when it stops him at the edge
    local legs, hips, brace, floor = at(0.0), at(0.0), at(0.0), at(0.0)
    local own = { x = 0.0, y = 0.0, z = 0.0, ax = 0.0, ay = 0.0, az = 0.0 }
    -- go: a table with vx, vy, vz (how he flies now), or nil. Called before the legs are put into the pose
    function N.weigh(go, heading, dt)
        if go and go ~= N.go then own.x, own.y, own.z, own.ax, own.ay, own.az = go.vx, go.vy, go.vz, 0.0, 0.0, 0.0 end
        N.go = go
        local target = 0.0
        if go then
            local k = 1.0 - exp(-14.0 * dt)
            own.ax, own.ay, own.az = own.ax + ((go.vx - own.x) / dt - own.ax) * k, own.ay + ((go.vy - own.y) / dt - own.ay) * k, own.az + ((go.vz - own.z) / dt - own.az) * k
            own.x, own.y, own.z = go.vx, go.vy, go.vz
            local fx, fy = -sin(heading), cos(heading)
            local drag = 0.012 * sqrt(own.x * own.x + own.y * own.y + own.z * own.z)
            local ahead = -(own.ax * fx + own.ay * fy) - drag * (own.x * fx + own.y * fy)
            local up = -9.8 - own.az - drag * own.z
            local p = rad(pose.pitch.x)
            local s, c = sin(p), cos(p)
            local belly, down = ahead * c - up * s, -(ahead * s + up * c)
            target = clamp(deg(atan2(belly, max(down, 4.0))), -26.0, 40.0) * C.LEGS
        end
        bounce(legs, target, 7.0, 0.50, dt)
        follow(hips, pose.pitch.x, go and 9.0 or 16.0, dt)                                          -- the hips come after the chest
        N.waist = clamp((hips.x - pose.pitch.x) * 0.55, -15.0, 15.0) * C.LEGS * (1.0 - clamp((N.rest - 0.1) / 0.5, 0.0, 1.0))
        local l = legs.x
        flex("skel_l_thigh", 0.0, 0.0, l * 0.75)
        flex("skel_r_thigh", 0.0, 0.0, l)
        local bend = min(34.0, abs(l) * 0.35 + abs(legs.v) * 0.10)
        flex("skel_l_calf", 0.0, 0.0, -bend * 0.7)
        flex("skel_r_calf", 0.0, 0.0, -bend)
    end

    -- ===== his feet on the ground =====
    -- He goes into his knees before the line pulls him off, and when he comes down. His knees bend, and his hips come down by
    -- just as much as his feet would leave the ground
    local HIP, LEG = { 0.0938, 0.0205, 0.0929 }, { 0.4462, 0.4247, 0.1575 }
    local root = { pos = { x = 0.0, y = 0.0, z = 0.0 }, rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }
    local JOINTS = { l = { "skel_l_thigh", "skel_l_calf", "skel_l_foot" }, r = { "skel_r_thigh", "skel_r_calf", "skel_r_foot" } }
    local function sole(side, tx, ty, tz, tw, idle)                                                -- how far his foot is under his hips
        local qx, qy, qz, qw = mul(tx, ty, tz, tw, 0.0, 0.70711, 0.0, 0.70711)
        local px, py, pz = turned(qx, qy, qz, qw, HIP[1], HIP[2], side == "l" and -HIP[3] or HIP[3])
        local low = 9.0
        for i, name in ipairs(JOINTS[side]) do
            local r = idle and idle[name]
            local x, y, z, w
            if r then x, y, z, w = r[1], r[2], r[3], r[4] else r = rows[name].rot; x, y, z, w = r.x, r.y, r.z, r.w end
            qx, qy, qz, qw = mul(qx, qy, qz, qw, x, y, z, w)
            local a, b, c = turned(qx, qy, qz, qw, LEG[i], 0.0, 0.0)
            px, py, pz = px + a, py + b, pz + c
            if i > 1 and pz < low then low = pz end
        end
        return low
    end
    local stands = T.idle and min(sole("l", 0.0, 0.0, 0.0, 1.0, T.idle), sole("r", 0.0, 0.0, 0.0, 1.0, T.idle)) or nil
    -- on: he stands (1) or flies (0). deep: how far he goes into his knees (degrees). After the joints have settled
    function N.feet(on, deep, tx, ty, tz, tw, dt)
        if not stands or not N.has_root or C.CROUCH <= 0.0 then return end
        follow(brace, deep * C.CROUCH, on > 0.0 and 13.0 or 9.0, dt); follow(floor, on, 14.0, dt)
        local a = brace.x
        if a > 0.05 then
            for _, s in pairs(JOINTS) do flex(s[1], 0.0, 0.0, a); flex(s[2], 0.0, 0.0, -2.0 * a); flex(s[3], 0.0, 0.0, a) end
        end
        local k = clamp(floor.x, 0.0, 1.0)
        local z = 0.0
        if k > 0.002 then z = clamp(stands - min(sole("l", tx, ty, tz, tw), sole("r", tx, ty, tz, tw)), -0.42, 0.10) * k end
        root.pos.z = z
        if k > 0.002 and not T.set.skel_root then T.set.skel_root = root; N.rooted = true end
    end
    -- the pose is over: his hips are the game's again
    function N.done()
        if N.rooted then T.set.skel_root = nil; N.rooted = nil end
        N.on, N.go, N.landing, N.waist = false, nil, nil, 0.0
        legs.x, legs.v, brace.x, brace.v, floor.x, floor.v, hips.x, hips.v = 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
        N.shot, N.catch = nil, nil
        N.away()
    end
    function N.level() hips.x, hips.v = pose.pitch.x, pose.pitch.v end
    function N.fresh(ground, pitch) floor.x, floor.v, hips.x, hips.v = ground and 1.0 or 0.0, 0.0, pitch, 0.0 end

    -- ===== the shot, and the line going tight =====
    -- Two pushes on top of everything: the gun kicks back into his shoulder, and the line pulls his arm out just before it
    -- takes the rest of him along
    local function push(t, top) local q = t / top; return q * q * exp(2.0 * (1.0 - q)) end
    function N.jolts(dt)
        if N.shot then
            N.shot = N.shot + dt
            local k = push(N.shot, 0.055) * C.KICK
            flex("skel_r_clavicle", 0.0, 5.0 * k, 0.0)
            flex("skel_r_forearm", 0.0, 0.0, 17.0 * k)
            flex("skel_r_hand", 0.0, 0.0, 9.0 * k)
            flex("skel_spine4", -3.0 * k, 0.0, -3.0 * k); flex("skel_spine2", -2.0 * k, 0.0, -3.0 * k)
            flex("skel_neck1", 2.0 * k, 0.0, 3.0 * k)
            if N.shot > 0.40 then N.shot = nil end
        end
        if N.catch then
            N.catch = N.catch + dt
            local k = push(N.catch, 0.085)
            flex("skel_spine4", 3.0 * k, 0.0, 4.0 * k); flex("skel_spine2", 2.0 * k, 0.0, 4.0 * k)
            flex("skel_neck1", -2.0 * k, 0.0, 5.0 * k)
            if N.catch > 0.60 then N.catch = nil end
        end
    end

    -- how far he goes into his knees now (degrees). want: as in pose_step
    function N.dip(ped, deep)                                                                        -- he comes down out of a glide: his knees give by so many degrees
        if C.SMOOTH <= 0.0 or not pose.on or pose.weight < 0.5 then return end
        if N.has_root == nil then local b = T.game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat("skel_root")); N.has_root = b ~= nil and b >= 0 end
        if not N.on then N.begin(false) end
        N.landing, N.soft = 0.0, deep
    end
    function N.knees(want, dt)
        if N.landing then
            N.landing = N.landing + dt
            if want then N.landing, N.soft = nil, nil
            elseif N.soft then return N.soft * smooth(N.landing / 0.11) * (1.0 - smooth((N.landing - 0.11) / 0.36))      -- out of a glide: his knees give and come up again
            else return 20.0 * (1.0 - smooth((N.landing - 0.04) / 0.24)) end
        end
        if not want then return 0.0 end
        if want.vault then return 20.0 * smooth((want.vault - 0.45) / 0.45) end
        return want.ground and 17.0 * smooth(((want.hook and want.hook.time or 0.0) - 0.03) / 0.16) or 0.0
    end


    -- ===== the gun in his hand =====
    -- A quaternion out of three axes (columns)
    local function axes(ax, ay, az, bx, by, bz, cx, cy, cz)
        local t = ax + by + cz
        if t > 0.0 then local s = sqrt(t + 1.0) * 2.0; return (bz - cy) / s, (cx - az) / s, (ay - bx) / s, s * 0.25 end
        if ax > by and ax > cz then local s = sqrt(1.0 + ax - by - cz) * 2.0; return s * 0.25, (bx + ay) / s, (cx + az) / s, (bz - cy) / s end
        if by > cz then local s = sqrt(1.0 + by - ax - cz) * 2.0; return (bx + ay) / s, s * 0.25, (cy + bz) / s, (cx - az) / s end
        local s = sqrt(1.0 + cz - ax - by) * 2.0; return (cx + az) / s, (cy + bz) / s, s * 0.25, (ay - bx) / s
    end
    -- up, at a right angle to the way (x, y, z). Straight up it is his back: that is how an arm holds a gun over his head
    local function over(x, y, z)
        local ux, uy, uz = 0.0, -0.30, 1.0
        local d = ux * x + uy * y + uz * z
        ux, uy, uz = ux - x * d, uy - y * d, uz - z * d
        local n = max(1e-4, sqrt(ux * ux + uy * uy + uz * uz))
        return ux / n, uy / n, uz / n
    end
    local arm, ARM = table.create(7, 0.0), T.cape.r.arm
    -- The fist round the grip, the barrel on along the line: the turn sits in his forearm, a little of it in the wrist.
    -- d: the way to the hook as he sees it, how: 0..1. s1..s4: the tilt of his body
    function N.hold(d, how, s1, s2, s3, s4)
        if how <= 0.0 then return end
        for i = 1, 7 do arm[i] = 0.0 end
        arm[1], arm[2], arm[3], arm[4] = s1, s2, s3, s4
        for _, c in ipairs(T.cape.spine) do T.chain(arm, c[1], c[2]) end
        for i = 1, 3 do T.chain(arm, ARM[i][1], ARM[i][2]) end
        local q1, q2, q3, q4 = arm[1], arm[2], arm[3], arm[4]
        local fx, fy, fz = turned(q1, q2, q3, q4, 1.0, 0.0, 0.0)
        local n = max(1e-3, sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3]))
        local x, y, z = d[1] / n, d[2] / n, d[3] / n
        local c = clamp(fx * x + fy * y + fz * z, -1.0, 1.0)
        local far = math.acos(c)
        local k = far > 0.5 and 0.5 / far or 1.0                                                    -- the wrist gives half a radian at most
        x, y, z = fx + (x - fx) * k, fy + (y - fy) * k, fz + (z - fz) * k
        n = max(1e-3, sqrt(x * x + y * y + z * z)); x, y, z = x / n, y / n, z / n
        local ux, uy, uz = over(x, y, z)
        local a, b, e, f = axes(x, y, z, ux, uy, uz, y * uz - z * uy, z * ux - x * uz, x * uy - y * ux)
        a, b, e, f = mul(-q1, -q2, -q3, q4, a, b, e, f)
        if f < 0.0 then a, b, e, f = -a, -b, -e, -f end
        local twist = clamp(2.0 * atan2(a, f), -1.9, 1.9) * 0.72
        local s, co = sin(twist * 0.5), cos(twist * 0.5)
        local r = rows.skel_r_forearm.rot
        local x1, y1, z1, w1 = mul(r.x, r.y, r.z, r.w, s, 0.0, 0.0, co)
        r.x, r.y, r.z, r.w = T.between(r.x, r.y, r.z, r.w, x1, y1, z1, w1, how)
        r = rows.skel_r_hand.rot
        x1, y1, z1, w1 = mul(-s, 0.0, 0.0, co, a, b, e, f)
        r.x, r.y, r.z, r.w = T.between(r.x, r.y, r.z, r.w, x1, y1, z1, w1, how)
    end

    -- ===== the models =====
    -- Three things that are always there and mostly not seen: the gun, the open claw and the folded one. Made and found the
    -- same way as the batarangs. If one of them isn't there he fires all the same, and the claw is drawn as in test 21
    local game = T.game
    local guard = vise.storage.get("grapnel")
    local try = "testing"
    if guard == "testing" then guard, try = "", "testing again"                                     -- or the script was only read anew in these seconds: one more try, then never again
    elseif guard == "testing again" then guard = "off"; vise.storage.set("grapnel", "off") end
    if guard == "off" then log("grapnel: the game closed when the gun came for the first time, so it stays away") end
    local things = {}
    for i, what in ipairs({ "gun", "claw", "folded" }) do things[i] = { what = what, name = F.models[what], n = i, wait = 0.5 * i, look = 0.0, x = 0.0, y = 0.0, z = 0.0 }; N[what] = things[i] end
    local asked_, told, tested, tries = 0.0, false, nil, 0
    local function alive(o) return o.h ~= nil and vise.native.handle_valid(o.h) end
    local function hide(o)
        if o.shown then o.shown = false; if alive(o) then game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o.h, false) end end
    end
    function N.away() for _, o in ipairs(things) do hide(o) end; N.after, N.reel = nil, nil end
    function N.clear()                                                                              -- the script stops: nothing stays behind
        N.after, N.reel = nil, nil
        for _, o in ipairs(things) do if alive(o) then game("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(o.h)) end; o.h, o.asked, o.shown = nil, nil, false end
    end
    function N.stopped() if guard == try then vise.storage.set("grapnel", "") end end
    local function models(px, py, pz, dt)
        if guard == "off" or not C.GUN then return end
        if tested then tested = tested + dt; if tested > 3.0 then tested = nil; guard = "ok"; vise.storage.set("grapnel", "ok") end end
        asked_ = asked_ - dt
        local look = asked_ <= 0.0
        if look then asked_ = 1.0 end
        for _, o in ipairs(things) do
            if o.lost then
            elseif o.h then
                if look and (not alive(o) or game("ENTITY::DOES_ENTITY_EXIST", "h->b", o.h) == false) then o.h, o.shown, o.wait = nil, false, 1.0 end
            elseif not o.model then
                if look and tries < 24 then
                    tries = tries + 1
                    if game("STREAMING::IS_MODEL_VALID", "u64->b", vise.mm3_64(o.name)) == true then o.model = vise.mm3_64(o.name)
                    elseif tries == 24 then log("grapnel: the game doesn't know " .. o.name .. ", so there is no gun in his hand. Is it in mods\\stream\\batman_gadgets\\addon?") end
                end
                return
            else
                o.wait = o.wait - dt
                if o.asked then
                    local a = o.asked
                    for _, mission in ipairs({ true, false }) do
                        local h = game("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", a[1], a[2], a[3], 0.8, o.model, 0, mission)
                        if type(h) == "string" and vise.native.handle_valid(h) and string.upper(tostring(game("ENTITY::GET_ENTITY_MODEL", "h->u64", h))) == string.upper(tostring(o.model)) then
                            o.h, o.asked, o.shown, o.wait, o.no = h, nil, true, 0.3, 0
                            game("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
                            game("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 400)
                            hide(o)
                            if not told and alive(N.gun) and alive(N.claw) and alive(N.folded) then told = true; log("grapnel: the gun and the claw are ready") end
                            return
                        end
                    end
                    if o.wait <= 0.0 then
                        o.no = (o.no or 0) + 1
                        o.asked, o.wait, o.lost = nil, 5.0, o.no >= 3
                        log("grapnel: " .. o.name .. " was asked for, but the game doesn't hand it over" .. (o.lost and ", so he does without it" or ", so it is asked again"))
                    end
                elseif o.wait <= 0.0 then
                    if guard ~= "ok" and guard ~= try then guard, tested = try, 0.0; vise.storage.set("grapnel", try) end
                    local x, y, z = px + o.n * 2.0 - 4.0, py + 6.0, pz - 45.0
                    local took = game("VISE::_CREATE_OBJECT", "u64,v3,b->i32", o.model, x, y, z, false)
                    if took == nil or took == 0 then o.wait, o.no = 1.5, (o.no or 0) + 1; o.lost = o.no >= 20
                    else o.asked, o.wait = { x, y, z }, 6.0 end
                end
                return                                                                              -- one after the other
            end
        end
    end
    -- a thing is put where it belongs: its front along (fx, fy, fz), its top along (ux, uy, uz)
    local function put(o, x, y, z, fx, fy, fz, ux, uy, uz)
        if not alive(o) then return false end
        local rz = fx * uy - fy * ux
        game("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", o.h, x, y, z, false, false, false, 0.0)
        game("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", o.h, math.asin(clamp(fz, -1.0, 1.0)), atan2(-rz, uz), atan2(-fx, fy), 2, false)
        if not o.shown then o.shown = true; game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o.h, true) end
        return true
    end

    -- ===== where the claw bites =====
    -- The line pulls him to a spot over the edge. The claw itself sits in the wall, on the edge or in the ground
    function N.bite(ped, z)
        local dx, dy = z.ax, z.ay
        if z.kind == "floor" and z.land then return { z.land.x, z.land.y, z.land.z } end
        local gap = z.land and 1.15 or 0.7
        local x, y = z.x + dx * gap, z.y + dy * gap
        if not z.land then return { x, y, z.z - 0.3 } end
        local n = max(1e-3, sqrt(dx * dx + dy * dy))
        local _, _, top = T.raycast(ped, x + dx / n * 0.10, y + dy / n * 0.10, z.land.z + 2.2, x + dx / n * 0.10, y + dy / n * 0.10, z.land.z - 0.4)
        return { x + dx / n * 0.04, y + dy / n * 0.04, (top or z.land.z) - 0.03 }
    end

    -- ===== he fires =====
    -- z: the line of the other script. shown: he is in a pose already (a glide, a dive)
    function N.fire(ped, z, shown)
        N.shot, N.catch, N.landing, N.reel, N.after, N.line = nil, nil, nil, nil, nil, z
        local b_ = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat("skel_root"))
        N.has_root = b_ ~= nil and b_ >= 0
        if C.SMOOTH > 0.0 and shown then N.begin(false) end
        local fine, b = pcall(N.bite, ped, z)
        z.bite = fine and b or nil
        N.tip = nil
        N.calm = (z.from or 0.0) > 0.0 and 0.82 or 1.0                                               -- out of a glide or a dive his arm has the longest way
    end

    -- ===== the line on the screen =====
    -- From the mouth of the gun to the claw. The claw is there a moment before he moves, and in this moment the line goes tight
    local CLAW = 0.19                                                                                -- from the end of the line to the tips
    local function string_(cable, ax, ay, az, bx, by, bz, whip, sag, time)
        local dx, dy, dz = bx - ax, by - ay, bz - az
        local flat = max(0.05, sqrt(dx * dx + dy * dy))
        local rx, ry = dy / flat, -dx / flat
        for i = 0, cable.pieces do
            local q = (i / cable.pieces) ^ 1.7
            local w = whip * sin(q * 7.0 - time * 26.0) * 4.0 * q * (1.0 - q)
            local s = -sag * 4.0 * q * (1.0 - q)
            cable.pts[i + 1] = cable.see(ax + dx * q + rx * w, ay + dy * q + ry * w, az + dz * q + s + w * 0.4) or false
        end
        cable.on = true
    end
    function N.rope(cable, z, ax, ay, az)
        N.hand = N.hand or {}
        N.hand[1], N.hand[2], N.hand[3] = ax, ay, az                                                 -- his hand in the last picture, before anything moves
        if not z.shot then return end
        local b = z.bite
        local bx, by, bz = z.x, z.y, z.z
        if b then bx, by, bz = b[1], b[2], b[3] end
        if N.gun.shown and N.mx then ax, ay, az = ax + N.mx, ay + N.my, az + N.mz end
        local dx, dy, dz = bx - ax, by - ay, bz - az
        local len = max(0.1, sqrt(dx * dx + dy * dy + dz * dz))
        local ux, uy, uz = dx / len, dy / len, dz / len
        local reach = max(0.1, len - CLAW)
        local over_ = z.wait + (z.fly - z.wait) * 0.70                                               -- here it bites
        local gone = clamp((z.time - z.wait) / max(0.02, over_ - z.wait), 0.0, 1.0)
        local out = 1.0 - (1.0 - gone) ^ 1.6
        local since = max(0.0, z.time - over_)
        local whip = gone < 1.0 and 0.022 * len * out or 0.016 * len * exp(-26.0 * since)
        local sag = gone < 1.0 and 0.03 * len * out or 0.02 * len * exp(-26.0 * since) + (z.swing and not z.taut and 0.04 * len or 0.0)
        whip, sag = min(whip, 0.30), min(sag, 1.2)
        local hx, hy, hz = ax + ux * reach * out, ay + uy * reach * out, az + uz * reach * out
        string_(cable, ax, ay, az, hx, hy, hz, whip, sag, z.time)
        N.tip = N.tip or {}
        N.tip[1], N.tip[2], N.tip[3], N.tip[4], N.tip[5], N.tip[6], N.tip[7], N.tip[8] = hx, hy, hz, ux, uy, uz, gone < 1.0 and z.time * 9.0 or N.tip[7] or 0.0, reach * out
        if N.claw.h and alive(N.claw) and N.folded.h then for i = 1, 4 do cable.hook[i] = false end; return end
        local flat = max(0.05, sqrt(dx * dx + dy * dy))                                              -- no model: the claw as lines
        local rx, ry = dy / flat, -dx / flat
        local vx, vy, vz = -ry * uz, rx * uz, rx * -uy + ry * ux
        cable.hook[1] = cable.see(hx + ux * 0.16, hy + uy * 0.16, hz + uz * 0.16) or false
        for i = 1, 3 do
            local a = i * 2.094 + (gone < 1.0 and z.time * 16.0 or 0.0)
            local c, s = cos(a) * 0.2, sin(a) * 0.2
            cable.hook[i + 1] = cable.see(hx - ux * 0.12 + rx * c + vx * s, hy - uy * 0.12 + ry * c + vy * s, hz - uz * 0.12 + vz * s) or false
        end
    end

    -- ===== the last thing in a frame: the gun goes with his hand, the claw with the line =====
    local off = { 0.0, 0.0, 0.0, n = 0 }                                                             -- how far his real hand is from where it is worked out, as he sees it
    local count = 0
    local GRIP = { 0.060, 0.016, -0.047 }                                                              -- the hollow of his fist, from his wrist
    local function wrist(yaw)                                                                        -- his right hand now: where it is from the middle of him, and how it is turned
        for i = 1, 7 do arm[i] = 0.0 end
        local low = T.set.skel_root                                                                  -- how much lower his hips are: here, in the crouch on the edge, on one knee
        arm[3], arm[4], arm[7] = sin(yaw * 0.5), cos(yaw * 0.5), low and low.pos and low.pos.z or N.low or 0.0
        for _, c in ipairs(T.cape.spine) do T.chain(arm, c[1], c[2]) end
        for i = 1, 4 do T.chain(arm, ARM[i][1], ARM[i][2]) end
        return arm[5], arm[6], arm[7]
    end
    local function last(ped, zip, cable, dt, free, vx, vy, vz)
        local gun, claw, folded = N.gun, N.claw, N.folded
        if N.line and zip ~= N.line then                                                             -- the line is over: the claw lets go and comes back, then the gun goes
            N.after = 0.0
            if N.tip and N.line.shot then N.reel = 0.0 end
            count = count + 1
            if count <= 6 then log(string.format("grapnel: line %d, gun seen in %d frames, his real hand at most %.2f m from where it was worked out standing, %.2f m on the line", count, N.seen or 0, N.near or 0.0, N.far or 0.0)) end
            if N.fixed then log(string.format("grapnel: his body was turned up to %.0f from where it was sent, the gun went with it (%d times put right)", math.deg(N.most or 0.0), N.fixed)) end
            N.seen, N.near, N.far, N.fixed, N.most, N.fix = 0, 0.0, 0.0, nil, nil, nil
            N.line = nil
        end
        if N.after then N.after = N.after + dt; if N.after > 0.36 or not pose.on or pose.weight < 0.5 then N.away() end end
        local z = N.line
        if not z and not N.after then if gun.shown or claw.shown or folded.shown then N.away() end; N.want = nil; return end
        if not alive(gun) and not alive(claw) then return end
        if z and not z.shot and not gun.shown and z.time + (z.from or 0.0) < 0.075 then return end  -- his hand is still on its way to the belt (from the line before he may have it still)
        local px, py, pz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if not px then N.away(); return end
        local yaw = pose.yaw
        if not yaw or not z then yaw = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or yaw or 0.0 end
        -- the last picture: his real hand against the one worked out for it. Only while he is slow, or the picture's delay would count
        if z and N.want and N.hand then
            local hx, hy, hz = N.hand[1], N.hand[2], N.hand[3]
            local w = N.want
            if hx then
                local ex, ey, ez = hx - w[1], hy - w[2], hz - w[3]
                local far = sqrt(ex * ex + ey * ey + ez * ez)
                if w[6] < 0.06 then if w[5] < 3.0 then N.near = max(N.near or 0.0, far) else N.far = max(N.far or 0.0, far) end end
                -- a good deal off and at the other side of him: he isn't turned the way he was told (off a wall it takes the game a moment). Then the gun goes by how he is turned
                if far > 0.25 and w[7] then
                    local ax, ay, bx, by = w[1] - w[7], w[2] - w[8], hx - w[7], hy - w[8]
                    if ax * ax + ay * ay > 0.02 and bx * bx + by * by > 0.02 and abs(sqrt(ax * ax + ay * ay) - sqrt(bx * bx + by * by)) < 0.2 and abs(ez) < 0.2 then
                        N.fix = (N.fix or 0.0) + atan2(ax * by - ay * bx, ax * bx + ay * by)
                        N.fix = (N.fix + math.pi) % (2.0 * math.pi) - math.pi
                        N.fixed = (N.fixed or 0) + 1
                        N.most = max(N.most or 0.0, abs(N.fix))
                        if abs(N.fix) < 0.12 then N.fix = nil end
                    end
                end
                if far < 0.35 and w[5] < 3.0 and w[6] < 0.03 then
                    local c, s = cos(-w[4]), sin(-w[4])
                    local k = off.n < 1 and 1.0 or 0.25
                    off.n = off.n + 1
                    off[1], off[2], off[3] = off[1] + (ex * c - ey * s - off[1]) * k, off[2] + (ex * s + ey * c - off[2]) * k, off[3] + (ez - off[3]) * k
                end
            end
        end
        if not z then N.fix = nil elseif N.fix then yaw = yaw + N.fix end
        local x, y, zz = wrist(yaw)
        local q1, q2, q3, q4 = arm[1], arm[2], arm[3], arm[4]
        local calm = N.was and pose.weight >= 1.0 and sqrt((x - N.was[1]) ^ 2 + (y - N.was[2]) ^ 2 + (zz - N.was[3]) ^ 2) or 9.0      -- how much his arm moves
        N.was = N.was or {}
        N.was[1], N.was[2], N.was[3] = x, y, zz
        local go = free and dt or 0.0                                                                -- on his own feet the game moves him on after this
        x, y, zz = px + x + vx * go, py + y + vy * go, pz + zz + vz * go
        N.want = N.want or {}
        N.want[1], N.want[2], N.want[3], N.want[4], N.want[5] = x, y, zz, yaw, sqrt(vx * vx + vy * vy + vz * vz)
        N.want[6], N.want[7], N.want[8] = calm, px, py
        N.hand = nil
        local c, s = cos(yaw), sin(yaw)
        x, y, zz = x + off[1] * c - off[2] * s, y + off[1] * s + off[2] * c, zz + off[3]
        local fx, fy, fz = turned(q1, q2, q3, q4, 1.0, 0.0, 0.0)
        local ux, uy, uz = turned(q1, q2, q3, q4, 0.0, 1.0, 0.0)
        local gx, gy, gz = turned(q1, q2, q3, q4, GRIP[1], GRIP[2], GRIP[3])
        local function on(y_, z_) return x + gx + fx * y_ + ux * z_, y + gy + fy * y_ + uy * z_, zz + gz + fz * y_ + uz * z_ end      -- a spot on the gun
        if put(gun, x + gx, y + gy, zz + gz, fx, fy, fz, ux, uy, uz) then N.seen = (N.seen or 0) + 1 end
        local mx, my, mz = on(0.215, 0.064)
        N.mx, N.my, N.mz = mx - x, my - y, mz - zz
        local tip = N.tip
        if N.reel then                                                                              -- the claw comes back along the line
            N.reel = N.reel + dt
            local k = N.reel / 0.15
            if k < 1.0 and tip then
                k = 1.0 - k * k
                local dx, dy, dz = tip[1] - mx, tip[2] - my, tip[3] - mz
                local n = max(0.05, sqrt(dx * dx + dy * dy + dz * dz))
                dx, dy, dz = dx / n, dy / n, dz / n
                local cx, cy, cz = mx + dx * n * k, my + dy * n * k, mz + dz * n * k
                local a, b, e = over(dx, dy, dz)
                if put(folded, cx, cy, cz, dx, dy, dz, a, b, e) then hide(claw) end
                if n * k > 0.3 then for i = 1, 4 do cable.hook[i] = false end; string_(cable, mx, my, mz, cx, cy, cz, 0.10 * k, 0.12 * k, N.after or 0.0) end
                return
            end
            N.reel, N.tip = nil, nil
        end
        if z and z.shot and tip and tip[8] > 0.8 then
            local a, b, e = over(tip[4], tip[5], tip[6])
            local rx, ry, rz = tip[5] * e - tip[6] * b, tip[6] * a - tip[4] * e, tip[4] * b - tip[5] * a
            local sp, cp = sin(tip[7]), cos(tip[7])
            if put(claw, tip[1], tip[2], tip[3], tip[4], tip[5], tip[6], a * cp + rx * sp, b * cp + ry * sp, e * cp + rz * sp) then hide(folded) end
        elseif gun.shown then
            local cx, cy, cz = on(0.150, 0.064)
            if put(folded, cx, cy, cz, fx, fy, fz, ux, uy, uz) then hide(claw) end
        end
    end
    -- ===== the one place that takes all of it away =====
    -- Line, claw and gun belong to a grapple or to the Batclaw (zip), or for a moment to the claw on its way back (N.after). Nobody has them: none of it is to
    -- be seen, whatever he does by then: on the edge of a roof, on one knee, in a car, dead, somebody else. Called at the end of every frame, also without him
    local ask, scene, stray, owner = 0.0, false, 0, nil
    function N.late(ped, zip, cable, dt, free, vx, vy, vz)
        ask = ask - dt
        if ask <= 0.0 or zip ~= owner then                                                          -- four times a second, and whenever a line begins or ends
            ask, owner = 0.25, zip
            scene = (zip or N.after or N.line) ~= nil and game("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true
            for _, o in ipairs(things) do                                                           -- hidden, and still there? The game may have shown it again
                if o.h and not o.shown and not o.asked and alive(o) and game("ENTITY::IS_ENTITY_VISIBLE", "h->b", o.h) == true then
                    game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o.h, false)
                    stray = stray + 1
                    if stray <= 5 then log("grapnel: " .. o.what .. " was to be seen although nobody had it. Away") end
                end
            end
        end
        if not ped or scene then
            if not ped or N.line ~= zip then N.line, N.tip = nil, nil end                           -- over in the meantime: then nothing comes back afterwards
            cable.on = false
            N.away()
            return
        end
        last(ped, zip, cable, dt, free, vx, vy, vz)
        if not zip then
            if not N.reel then cable.on = false end
            if not N.after then N.away() end
        end
    end
    function N.step(px, py, pz, dt) models(px, py, pz, dt) end

    -- ===== the speed he really has =====
    -- What the other script knows is smoothed over a tenth of a second, and it starts from nothing when he comes out of a car.
    -- raw: the way of the last frame, age: how long he has been watched
    local raw = { 0.0, 0.0, 0.0, age = 0.0 }
    function N.moved(x, y, z, dt) if x then raw[1], raw[2], raw[3], raw.age = x / dt, y / dt, z / dt, raw.age + dt else raw.age = 0.0 end end
    local speedy = vise.storage.get("grapnel_speed")
    if speedy == "testing" then speedy = "off"; vise.storage.set("grapnel_speed", "off") end
    function N.speed(ped, vx, vy, vz)
        N.sure = false
        if not C.SPEED then return vx, vy, vz end
        local ex, ey, ez = nil, nil, nil
        if speedy ~= "off" then
            if speedy ~= "ok" then vise.storage.set("grapnel_speed", "testing") end
            ex, ey, ez = game("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", ped, -1)
            if speedy ~= "ok" then speedy = "ok"; vise.storage.set("grapnel_speed", "ok") end
        end
        local rx, ry, rz = raw[1], raw[2], raw[3]
        local r = raw.age > 0.0 and sqrt(rx * rx + ry * ry + rz * rz) or 0.0
        if r > 75.0 then r = 0.0 end                                                                -- put somewhere else, that is no speed
        local e = ex and sqrt(ex * ex + ey * ey + ez * ez) or 0.0
        if e > 75.0 then e = 0.0 end
        local x, y, z, how = vx, vy, vz, nil
        local g = N.given_v and vise.time.clock() - N.given_at < 0.25 and N.given_v or nil
        N.given_v = nil
        if raw.age < 0.6 and r > 3.0 then x, y, z, how = rx, ry, rz, "the way of the last frame" end
        if e > 3.0 and raw.age < 0.6 and (r <= 3.0 or abs(e - r) < 2.0 + 0.35 * r) then x, y, z, how = ex, ey, ez, "the game says so" end
        if g and g[1] * g[1] + g[2] * g[2] + g[3] * g[3] < 75.0 ^ 2 then x, y, z, how = g[1], g[2], g[3], "out of the car" end
        if how and sqrt((x - vx) ^ 2 + (y - vy) ^ 2 + (z - vz) ^ 2) > 3.0 then
            log(string.format("glide: he has %.0f m/s (%s; frame %.0f, game %.0f, known so far %.0f)", sqrt(x * x + y * y + z * z), how, r, e, sqrt(vx * vx + vy * vy + vz * vz)))
            N.sure = true
            return x, y, z
        end
        N.sure = g ~= nil or max(r, e) > 0.8 * sqrt(vx * vx + vy * vy + vz * vz)                                 -- only then he may be faster than a dive
        return vx, vy, vz
    end

    -- ===== out of somebody else's pose =====
    -- The script of the car moves his body too. When he shoots out into a glide it says how every joint is turned and how fast
    -- he is, and leaves him so for a moment. Then nothing jumps: his joints go on from there
    if vise.events and vise.events.on then
        pcall(vise.events.on, "batmobile:eject", function(p)
            if type(p) ~= "table" then return end
            N.given_at = vise.time.clock()
            N.given = type(p.pose) == "table" and p.pose or nil
            N.given_v = type(p.vx) == "number" and type(p.vy) == "number" and type(p.vz) == "number" and { p.vx, p.vy, p.vz } or nil
        end)
    end
    -- true: there is such a pose, and it is taken over
    function N.take_over(ped)
        local g = N.given
        N.given = nil
        if not g or C.SMOOTH <= 0.0 or vise.time.clock() - N.given_at > 0.25 then return false end
        N.begin(true)
        local n = 0
        for _, j in ipairs(list) do
            local q = g[j.name]
            if type(q) == "table" and type(q[4]) == "number" then
                local l = sqrt(q[1] * q[1] + q[2] * q[2] + q[3] * q[3] + q[4] * q[4])
                if l > 0.9 and l < 1.1 then j.x, j.y, j.z, j.w = q[1] / l, q[2] / l, q[3] / l, q[4] / l; n = n + 1 end
            end
        end
        if n < 8 then N.on = false; return false end
        N.take = nil
        for name in pairs(g) do if not rows[name] then pcall(vise.anim.pose.clear, ped, name) end end
        -- the lean of his whole body sits in the root of his spine
        local q = g.skel_spine_root
        if type(q) == "table" and q[4] then
            local x, y, _, w = mul(q[1], q[2], q[3], q[4], 0.0, 0.70711, 0.0, 0.70711)
            if w < 0.0 then x, y, w = -x, -y, -w end
            pose.pitch.x, pose.pitch.v, pose.bank.x, pose.bank.v = clamp(-deg(2.0 * atan2(x, w)), -60.0, 130.0), 0.0, clamp(deg(2.0 * atan2(y, w)), -40.0, 40.0), 0.0
        end
        log(string.format("pose: goes on from the one out of the car, %d joints", n))
        return true
    end

    -- for the Batclaw (batman_claw.luau): what the main script lends, and N.low: how much lower his hips are in its pose
    N.lend, N.axes = T, axes
    -- a mistake in here must never stop him: then everything of this is off, and the grapple is the one of test 21
    for _, name in ipairs({ "begin", "settle", "weigh", "feet", "knees", "jolts", "hold", "fire", "face", "rope", "moved", "step", "take_over", "done", "fresh", "speed" }) do
        local f = N[name]
        N[name] = function(...)
            if not N.broken then
                local fine, a, b, c = pcall(f, ...)
                if fine then return a, b, c end
                N.broken = true
                N.on, N.waist, T.set.skel_root = false, 0.0, nil
                pcall(N.clear)
                log("grapnel: switched off, " .. name .. ": " .. string.sub(tostring(a), 1, 160))
            end
            if name == "step" then pose.nel = nil end                                                -- from the next frame on nobody asks for it any more
            if name == "speed" then return select(2, ...) end
            return name == "knees" and 0.0 or nil
        end
    end
    return N
end
return F
