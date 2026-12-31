-- The way into the car and out of it: over the canopy, not through the side. batmobile.luau reads this file. It belongs in scripts\lib.
-- In:  Y / F near the car. The canopy opens, he leaps up, comes down in front of the gun's barrel, slides back into the seat, it shuts.
-- Out: Y / F in the car. The canopy opens, he springs out and lands where the stick points (no stick: to the left).
--      With X / SPACE held he goes up high, and the glide takes over as soon as he falls. That works at any speed.

local C = {
    RANGE = 4.0,             -- so near he has to be, in metres from the hull. Farther away the game does it
    KEY = "F", PAD = "Y",
    GLIDE_KEY = "SPACE", GLIDE_PAD = "X",
    UP = 1.6,                -- so high he springs out, seen from the open canopy
    HIGH = 7.0,              -- the same with X / SPACE held
    FAST = 8.0,              -- m/s: faster than that only with X / SPACE held
    CAMERA = 0.9,            -- seconds the camera takes from the car to him. 0 = the game's own cut
    LEAVE = 3,               -- 3 = held fast while he leaves the seat, so the car's body can't push him away (batmobile_leave.luau). 0 = as before
    ROOF = 0.42,             -- the first car's roof sticks at about half on the way out: from here on it is thrown open. 0 = it is waited for, as before
    GRIP = 0.12,             -- first car: so long his hand holds the rim before he pushes off
    CAM_OUT = 0.35,          -- seconds in which the picture goes back to the game's camera at the end. 0 = at once
    SMOOTH = 1,              -- no snap anywhere: he starts out of the pose and the speed he really has, sinks into the seat, and lands softly. 0 = as before
    WALK = 1,                -- he starts farther away: the last steps to the car on foot, then the move. 0 = he leaps from where he is
    UP_SOFT = 0.75, FALL = 10.0,             -- with SMOOTH, first car: how high he springs out, and how fast he falls (before: 1.6 and 19)
    LEAP_SOFT = 12.5,        -- with SMOOTH, first car: the same on the way in (before: 17)
    EVEN = 1,                -- with SMOOTH: a frame that took longer doesn't make him jump in the next one. 0 = off
    MEASURE = 1,             -- after each way one line in the log: how exact the hand was, how fast the joints, how even the way. 0 = nothing is measured
    HOP = 1,                 -- the low car: in and out with one hand on the edge. 0 = the older leap
    RIM = 1.0,               -- the first car: how much his near hand is led to the rim of the opening while he drops in and pushes out. 0 = not at all
    BRAKE = 9.0,             -- how hard the empty car brakes after he shot out of it, m/s in a second. 0 = it rolls on
}
local ENTER, EXIT = 0xCEFD9220, 0xFEFAB9B4
local FEET = 1.0             -- his position is this far above his feet
local PULL = 19.0            -- how fast he falls, m/s in a second
-- places in the car, metres to the right, ahead and up of its middle
local OVER0 = { 0.0, 1.60, 1.66 }         -- here he drops in: ahead of the barrel, that ends at 1.41
local RISE0 = { 0.0, 1.55, 1.35 }         -- and here he comes out
local SIDE, FRONT, BACK, GROUND = 1.66, 3.21, -3.47, -0.60      -- the first car; the others from lib\batmobile_cars.luau
local LEGS = { skel_l_thigh = true, skel_r_thigh = true, skel_l_calf = true, skel_r_calf = true, skel_l_foot = true, skel_r_foot = true }
local ARMS = {}
for _, b in ipairs({ "clavicle", "upperarm", "forearm", "hand" }) do ARMS["skel_l_" .. b] = true; ARMS["skel_r_" .. b] = true end
-- moments in the clip: folded up smallest, and for the narrow opening: legs together, arms ahead of him
local COIL, LEGS_IN, ARMS_IN = 1.20, 0.0, 1.02

local P = {}
function P.new(B)
    local game, first, log = B.game, B.first, B.log
    local M = require("batmobile_canopy_moves")
    local leap, shot = M.open("leap"), M.open("shot")
    if not leap or not shot then return nil end
    local s                                                      -- what he is doing: nil = nothing
    local rows, list, opt = {}, {}, { weight = 0.0, ttl_ms = 300 }
    local root = { pos = { x = 0.0, y = 0.0, z = 0.0 } }
    for name in pairs(leap.bones) do list[#list + 1] = name end
    for name in pairs(leap.still) do list[#list + 1] = name end
    for _, from in ipairs({ shot.bones, shot.still }) do for name in pairs(from) do if not leap.bones[name] and not leap.still[name] then list[#list + 1] = name end end end
    for _, name in ipairs(list) do rows[name] = { rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } } end
    rows.skel_root = root
    local function on(key) return not B.on or B.on(key) end                    -- what the menu has set; without a menu everything is on
    local OVER, RISE, DOOR, now_kind = OVER0, RISE0, 0, nil
    local seat, seat_key = { 0.0, 1.06, 0.40 }, "canopy_seat"
    local function measure()                                                   -- when it is another car than the last time
        local k = B.kind
        if k == now_kind or not k then return end
        now_kind = k
        OVER, RISE, DOOR = k.over or OVER0, k.rise or RISE0, k.door or 0
        COIL = k.exit == "door" and 1.34 or 1.20                                -- over a high edge he folds up as small as the take has him
        local mine = k.id == "mk2" and "canopy_seat" or "canopy_seat_" .. tostring(k.id)
        if mine ~= seat_key then
            seat_key = mine
            local d = k.seat or { 0.0, 1.06, 0.40 }
            seat[1], seat[2], seat[3], seat.known, seat.fresh = d[1], d[2], d[3], nil, nil
            local a, b, c = string.match(tostring(vise.storage.get(mine) or ""), "^(%S+) (%S+) (%S+)$")
            if tonumber(a) and tonumber(b) and tonumber(c) then seat[1], seat[2], seat[3], seat.known = tonumber(a), tonumber(b), tonumber(c), true end
        end
        SIDE, FRONT, BACK, GROUND = k.side or 1.66, k.front or 3.21, k.back or -3.47, k.ground or -0.60
    end
    local A = { x = 0.0, y = 0.0, z = 0.0 }                      -- the car: where it is, and its three directions
    do  -- where he really sits, from the last time
        local a, b, c = string.match(tostring(vise.storage.get("canopy_seat") or ""), "^(%S+) (%S+) (%S+)$")
        if tonumber(a) and tonumber(b) and tonumber(c) then seat[1], seat[2], seat[3] = tonumber(a), tonumber(b), tonumber(c); seat.known = true end
    end
    local was_pad, pass, look, able, why_not, sat, seen = false, -1.0, 0.0, false, nil, 0.0, -9.0

    local function clamp(v, a, b) return v < a and a or v > b and b or v end
    local function smooth(u) u = clamp(u, 0.0, 1.0); return u * u * (3.0 - 2.0 * u) end
    local function real(x) return x == x and math.abs(x) < 1e5 end

    -- ===== the car as a frame to move in =====
    local function frame(car)
        local x, y, z = B.real(car)
        if not x or not first("rotation") then return false end
        if A.car == car and A.at and B.now - A.at < 0.3 then
            A.dx, A.dy, A.dz = x - A.ox, y - A.oy, z - A.oz                     -- how far it went since the last tick
            local far = A.dx ^ 2 + A.dy ^ 2 + A.dz ^ 2
            if s and far > 900.0 then log(string.format("canopy: the car is %.0f m away from one tick to the next, so nothing goes by its place", math.sqrt(far))); A.at = nil; return false end
        else A.dx, A.dy, A.dz = nil, nil, nil end
        A.car, A.at, A.ox, A.oy, A.oz = car, B.now, x, y, z
        local p, r, h = game("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", car, 2)      -- in radians
        if not x or not p then return false end
        local cp, sp, cr, sr, ch, sh = math.cos(p), math.sin(p), math.cos(r), math.sin(r), math.cos(h), math.sin(h)
        A.x, A.y, A.z, A.h, A.p, A.r = x, y, z, h, p, r
        A.rx, A.ry, A.rz = ch * cr - sh * sp * sr, sh * cr + ch * sp * sr, -cp * sr
        A.fx, A.fy, A.fz = -sh * cp, ch * cp, sp
        A.ux, A.uy, A.uz = ch * sr + sh * sp * cr, sh * sr - ch * sp * cr, cp * cr
        return true
    end
    local function world(x, y, z)
        return A.x + A.rx * x + A.fx * y + A.ux * z, A.y + A.ry * x + A.fy * y + A.uy * z, A.z + A.rz * x + A.fz * y + A.uz * z
    end
    local function inside(x, y, z)
        x, y, z = x - A.x, y - A.y, z - A.z
        return x * A.rx + y * A.ry + z * A.rz, x * A.fx + y * A.fy + z * A.fz, x * A.ux + y * A.uy + z * A.uz
    end

    local function speed_of(car)
        if not first("speed") then return nil end
        return game("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", car, -1)
    end

    -- The same, but as far as it really went since the last tick: when he leaves the seat a standing car gets a short kick, and by its speed alone he would be 5 cm aside
    local function drift(car)
        local vx, vy, vz = speed_of(car)
        if not vx or not A.dx or B.dt <= 0.0 then return vx, vy, vz end
        local ax, ay, az = A.dx / B.dt, A.dy / B.dt, A.dz / B.dt
        if (vx - ax) ^ 2 + (vy - ay) ^ 2 + (vz - az) ^ 2 > 0.25 and vx * vx + vy * vy + vz * vz < 25.0 then return ax, ay, az end
        return vx, vy, vz
    end

    -- ===== he gets out while the car still rolls =====
    -- Then everything goes on in the car's own directions as if it stood. First they go on with the car. As soon as he lets go of the edge they go on by themselves:
    -- with the speed the car has there, and that runs out on one soft curve until he is down. So nothing has to be caught up with
    local ROLLS = 0.15                                                         -- m/s: slower than that the car stands
    local function rolls(car)                                                  -- in the tick he leaves the seat
        local vx, vy, vz = speed_of(car)
        if vx and vx * vx + vy * vy + vz * vz > ROLLS * ROLLS then s.roll = { x = vx, y = vy, z = vz, sx = 0.0, sy = 0.0, sz = 0.0 } end
        return s.roll ~= nil
    end
    local function gone(u) return u >= 1.0 and 0.5 or u - u * u * u * u * (2.5 + u * (u - 3.0)) end      -- the way at the part u of the time, when the speed runs out softly
    -- once a tick, before he is put anywhere. How long the coming frame takes nobody knows, only what they take as a rule: so he goes on evenly by that. If one took longer
    -- the car is a few centimetres ahead of him, and that is made up over the next frames. By the last frame alone he would stand for one and then jump by two
    local FOLLOW = 0.20                                                        -- how much of it in each frame
    local function beside(car, r)                                              -- r: how fast it is and where it was drawn. Back: where it will be drawn next
        local raw = B.raw or B.dt
        local vx, vy, vz = speed_of(car)
        local ux, uy, uz = r.x, r.y, r.z
        if vx then
            local dx, dy, dz = vx - r.x, vy - r.y, vz - r.z
            local d, most = math.sqrt(dx * dx + dy * dy + dz * dz), 30.0 * raw           -- a kick, when he leaves the seat, is no speed of the car's
            local g = d > most and most / d or 1.0
            r.x, r.y, r.z = r.x + dx * g, r.y + dy * g, r.z + dz * g
            ux, uy, uz = r.x + 0.5 * dx * g, r.y + 0.5 * dy * g, r.z + 0.5 * dz * g      -- it brakes: so fast it will be in the middle of the coming frame
        end
        if r.h then local w = ((A.h - r.h + math.pi) % (2.0 * math.pi) - math.pi) / raw; r.w = r.w and r.w + (w - r.w) * 0.4 or w end
        r.h = A.h
        local rule = B.rule or raw
        local x, y, z = A.x + ux * rule, A.y + uy * rule, A.z + uz * rule
        if r.ax then
            local a, b, c = r.ax + ux * rule, r.ay + uy * rule, r.az + uz * rule
            x, y, z = a + (x - a) * FOLLOW, b + (y - b) * FOLLOW, c + (z - c) * FOLLOW
            r.sx, r.sy, r.sz = x - r.ax, y - r.ay, z - r.az
        else r.sx, r.sy, r.sz = x - A.x, y - A.y, z - A.z end
        r.ax, r.ay, r.az = x, y, z
        return x, y, z
    end
    local function roll_on(car)
        local r = s.roll
        if r.t then
            local was = gone(r.t / r.long)
            r.t = r.t + B.dt
            local k = r.long * (gone(r.t / r.long) - was)
            r.sx, r.sy, r.sz = r.x * k, r.y * k, r.z * k
            A.x, A.y, A.z = A.x + r.sx, A.y + r.sy, A.z + r.sz
            return
        end
        A.x, A.y, A.z = beside(car, r)
    end
    -- from here on without the car. long: seconds until he stands. x, y: where he is; in a bend that place goes on in another way than the car's middle
    local function roll_out(long, x, y)
        local r = s.roll
        if x and r.w and math.abs(r.w) < 3.0 then r.x, r.y = r.x - r.w * (y - A.y), r.y + r.w * (x - A.x) end
        r.t, r.long = 0.0, long
    end

    -- ===== what is in the way: the same look as in the other script =====
    local hit_b, end_b, nrm_b, ent_b = buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(16)
    local function ray(ped, x1, y1, z1, x2, y2, z2, mask)
        if not first("ray") then return nil end
        buffer.fill(hit_b, 0, 0); buffer.fill(end_b, 0, 0); buffer.fill(nrm_b, 0, 0); buffer.fill(ent_b, 0, 0)
        local id = game("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x1, y1, z1, x2, y2, z2, mask, ped, 7)
        if not id or id == 0 then return nil end
        local res = game("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf->i32", id, hit_b, end_b, nrm_b, ent_b)
        if res ~= 2 or buffer.readu8(hit_b, 0) == 0 then return nil end
        return buffer.readf32(end_b, 0), buffer.readf32(end_b, 4), buffer.readf32(end_b, 8)
    end

    -- ===== the smooth way: he goes on as he is =====
    local easy, joints, path, follow, reader, sits, turn_of, mul = false, nil, nil, nil, nil, nil, nil, nil
    if C.SMOOTH ~= 0 then
        local fine, why = pcall(function()
            local m, p = require("batmobile_smooth"), require("batmobile_pose")
            joints, path, follow = m.joints(), m.path(), m.follow(30.0)
            reader, sits, turn_of, mul = p.new({ game = game, first = first }), p.SITS, p.turn, p.mul
        end)
        easy = fine and require("batmobile_hand").foot ~= nil
        if not easy then log("canopy: no smooth way, so as before: " .. string.sub(tostring(why), 1, 90)) end
    end
    local function soft(u) u = clamp(u, 0.0, 1.0); return u * u * u * (10.0 + u * (6.0 * u - 15.0)) end
    local settle                                                               -- he sits: his upper body goes over into the game's own seat while he can already drive

    -- ===== his body =====
    -- the cape script moves joints of his as well, and there is one weight for all of them: so it is told. 0: he is free again
    -- gather: how close the cape is held to his back, only sent on the way through the side door
    local function tell(weight)
        if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:body", { weight = weight, gather = s and s.gather and (weight > 0.0 and s.gather or 0.0) or nil }) end
    end
    tell(0.0)
    local function between(a, b, c, d, x, y, z, w, k)
        local g = a * x + b * y + c * z + d * w < 0.0 and -k or k
        a, b, c, d = a * (1.0 - k) + x * g, b * (1.0 - k) + y * g, c * (1.0 - k) + z * g, d * (1.0 - k) + w * g
        local n = 1.0 / math.sqrt(a * a + b * b + c * c + d * d)
        return a * n, b * n, c * n, d * n
    end
    -- t: the moment in the clip. slim: how narrow he makes himself. legs, all: how much his legs and the rest of him are folded up
    -- up: how much of the stretched shot there is in it, at: the moment in that one
    local show
    local function body(ped, t, slim, legs, all, weight, up, at)
        for _, name in ipairs(list) do
            local x, y, z, w = M.turn(leap, name, t, s.mirror)
            if up and up > 0.0 then
                local a, b, c, d = M.turn(shot, name, at, s.mirror)
                if a and x then x, y, z, w = between(x, y, z, w, a, b, c, d, up) elseif a then x, y, z, w = a, b, c, d end
            end
            local in_at = LEGS[name] and LEGS_IN or ARMS[name] and ARMS_IN
            if slim > 0.0 and in_at then
                local a, b, c, d = M.turn(leap, name, in_at, s.mirror)
                if a and x then x, y, z, w = between(x, y, z, w, a, b, c, d, slim) end
            end
            local k = LEGS[name] and legs or ARMS[name] and 0.0 or all
            if k > 0.0 then
                local a, b, c, d = M.turn(leap, name, COIL, s.mirror)
                if a and x then x, y, z, w = between(x, y, z, w, a, b, c, d, k) end
            end
            local q = rows[name]
            if q and x then q = q.rot; q.x, q.y, q.z, q.w = x, y, z, w end
        end
        show(ped, weight)
    end
    local FASTEST = 17.0                                                         -- radians in a second
    local lean = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 }
    -- a direction seen from him, taken into his leaning body: hand and foot are led from his hips on
    local function unlean(x, y, z)
        local a, b, c, d = -lean.x, -lean.y, -lean.z, lean.w
        local u, v, w = 2.0 * (b * z - c * y), 2.0 * (c * x - a * z), 2.0 * (a * y - b * x)
        return x + d * u + b * w - c * v, y + d * v + c * u - a * w, z + d * w + a * v - b * u
    end
    local function relean(x, y, z)
        local u, v, w = 2.0 * (lean.y * z - lean.z * y), 2.0 * (lean.z * x - lean.x * z), 2.0 * (lean.x * y - lean.y * x)
        return x + lean.w * u + lean.y * w - lean.z * v, y + lean.w * v + lean.z * u - lean.x * w, z + lean.w * w + lean.x * v - lean.y * u
    end
    local function in_seat() return s.way == "in" and s.seated ~= nil or s.way == "out" and not s.left end
    local function send(ped, weight)
        opt.weight = clamp(weight, 0.02, 1.0)
        tell(opt.weight)
        return pcall(vise.anim.pose.set_many, ped, rows, opt)
    end
    local function show_soft(ped, weight)
        joints.frame(B.dt)
        for _, name in ipairs(list) do local q = rows[name] and rows[name].rot; if q then joints.turn(name, q) end end
        -- his whole body: upright on foot, leaning back in the seat. In the seat the game turns him with the car, so that is taken off again
        local l = s.tilt
        lean.x, lean.y, lean.z, lean.w = l and l[1] or 0.0, l and l[2] or 0.0, l and l[3] or 0.0, l and l[4] or 1.0
        joints.turn("skel_root", lean)
        local q = root.rot or {}
        root.rot = q
        if in_seat() then
            local a, b, c, d = turn_of(A.p, A.r, A.h)
            local x, y, z, w = mul(-a, -b, -c, d, 0.0, 0.0, math.sin(A.h * 0.5), math.cos(A.h * 0.5))
            q.x, q.y, q.z, q.w = mul(x, y, z, w, lean.x, lean.y, lean.z, lean.w)
        else
            q.x, q.y, q.z, q.w = lean.x, lean.y, lean.z, lean.w
            if s.way == "out" and s.left and not s.high then
                -- He comes out of the seat leaning forward or back like the car, and keeps that until the landing puts him upright: so that is taken off as well
                local p, r = 0.0, 0.0
                if s.left == s.time then p = A.p
                elseif s.landed ~= s.time then p, r = game("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", ped, 2); p, r = p or 0.0, r or 0.0 end
                s.leans = math.max(s.leans or 0.0, math.abs(p) + math.abs(r))
                if math.abs(p) + math.abs(r) > 0.001 then
                    local a, b, c, d = turn_of(p, r, 0.0)
                    q.x, q.y, q.z, q.w = mul(-a, -b, -c, d, lean.x, lean.y, lean.z, lean.w)
                    local v = root.pos
                    local x, y, z = v.x, v.y, v.z
                    local e, f, g = 2.0 * (c * y - b * z), 2.0 * (a * z - c * x), 2.0 * (b * x - a * y)
                    v.x, v.y, v.z = x + d * e + c * f - b * g, y + d * f + a * g - c * e, z + d * g + b * e - a * f
                end
            end
        end
    end
    show = function(ped, weight)
        if easy then
            show_soft(ped, weight)
            if not s.whole then weight = weight * soft((s.time + 0.02) / 0.32) end      -- his pose couldn't be read: then the move is faded in
        end
        local most = math.cos(math.min(1.5, FASTEST * B.dt * 0.5))
        for _, name in ipairs(list) do
            local q = rows[name] and rows[name].rot
            if q then
                if s.shown and q.a then
                    local d = math.abs(q.a * q.x + q.b * q.y + q.c * q.z + q.d * q.w)
                    if d < most then q.x, q.y, q.z, q.w = between(q.a, q.b, q.c, q.d, q.x, q.y, q.z, q.w, math.acos(most) / math.acos(math.min(1.0, d))) end
                end
                q.a, q.b, q.c, q.d = q.x, q.y, q.z, q.w
            end
        end
        s.full = weight > 0.985                                                -- only then he is shown exactly as he is led
        if s.after then s.after() end                                           -- one hand to the edge, after the limit on speed
        if s.no_body or weight < 0.02 and not s.shown then return end          -- once his joints are held they are held to the end: the other script's weight would show them in full for a frame
        local fine, done, why = send(ped, weight)
        if fine and done ~= false then s.shown = true; return end
        if not s.sifted then                                     -- other fingers, or none: then without them
            s.sifted = true
            for i = #list, 1, -1 do if string.find(list[i], "finger", 1, true) or string.find(list[i], "toe", 1, true) then rows[list[i]] = nil; table.remove(list, i) end end
        else
            s.no_body = true
        end
        log("canopy: his body, " .. string.sub(tostring(fine and why or done), 1, 80) .. (s.no_body and ": he moves without it" or ": once more without the fingers"))
    end
    local function pose(ped, clip, t, legs, weight, all)                       -- all: how much the rest of him is folded up too
        for _, name in ipairs(list) do
            local x, y, z, w = M.turn(clip, name, t, s.mirror)
            local k = LEGS[name] and legs or ARMS[name] and 0.0 or all or 0.0
            if x and k > 0.0 then
                local a, b, c, d = M.turn(leap, name, COIL, s.mirror)
                if a then x, y, z, w = between(x, y, z, w, a, b, c, d, k) end
            end
            local q = rows[name]
            if q and x then q = q.rot; q.x, q.y, q.z, q.w = x, y, z, w end
        end
        show(ped, weight)
    end
    -- from the leap over into another clip
    local function mixed(ped, t, clip, at, much, weight)
        for _, name in ipairs(list) do
            local x, y, z, w = M.turn(leap, name, t, s.mirror)
            local a, b, c, d = M.turn(clip, name, at, s.mirror)
            if x and a then x, y, z, w = between(x, y, z, w, a, b, c, d, much) elseif a then x, y, z, w = a, b, c, d end
            local q = rows[name]
            if q and x then q = q.rot; q.x, q.y, q.z, q.w = x, y, z, w end
        end
        show(ped, weight)
    end
    local function let_go_of_body(ped)
        if not s.shown then return end
        s.shown = false
        if s.keep then return end                                              -- it goes over softly, see settling()
        tell(0.0)
        -- all of this script's joints in one go; the cape on his back is the other script's and stays
        local all = vise.anim.pose.clear_all
        if all then local fine, done = pcall(all); if fine and done ~= false then return end end
        for name in pairs(rows) do pcall(vise.anim.pose.clear, ped, name) end
    end
    -- The glide begins in the pose he has: it is left standing (it runs out by itself after 0.3 s), and told to the other script with his speed
    local function give(ped)
        for _, name in ipairs({ "skel_l_toe0", "skel_r_toe0", "skel_root" }) do pcall(vise.anim.pose.clear, ped, name) end
        local now = {}
        if s.shown then for _, name in ipairs(list) do local q = rows[name] and rows[name].rot; if q then now[name] = { q.x, q.y, q.z, q.w } end end end
        s.shown = false
        tell(0.0)
        if vise.events and vise.events.emit then pcall(vise.events.emit, "batmobile:eject", { vx = s.ax, vy = s.ay, vz = s.v, at = B.now, pose = now }) end
    end
    local leave                                                                -- batmobile_leave.luau, see below
    local function place(ped, x, y, z)
        if not (real(x) and real(y) and real(z)) then return end
        -- the last guard: never by a car that is gone, and never further than anything can go in one tick
        if (s.way == "in" or not s.air) and not B.real(s.car) then s.lost = "the car is gone"; return end
        if s.x then
            local v = s.vx and math.sqrt(s.vx ^ 2 + s.vy ^ 2) or 0.0
            if (x - s.x) ^ 2 + (y - s.y) ^ 2 + (z - s.z) ^ 2 > (6.0 + 3.0 * (v + 20.0) * B.dt) ^ 2 then s.lost = "he would have been put far away"; return end
        end
        s.x, s.y, s.z = x, y, z
        if first("queue") then game("ENTITY::_SET_ENTITY_COORDS_NO_OFFSET_DEFERRED", "h,v3,b,b,b,f32->", ped, x, y, z, false, true, true, -1.0)
        else game("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, x, y, z, false, false, false, 0.0) end
        game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, 0.0, 0.0, 0.0)
    end
    local function face(ped, h)
        game("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, h)
        s.h = h
    end
    -- In the tick in which he leaves the seat the game still counts him as in the car, and turning him turns the CAR: it stood level for a moment, on a slope it jumped by
    -- 7 degrees and 7 cm and swung back. So in that tick he isn't turned
    local function turn_him(ped, h)
        if s.way == "out" and s.left then
            if s.left == s.time then return end
            if not s.looked then
                s.looked = true
                log(string.format("canopy: he leaves the seat, the car stands %.1f degrees off level and moved by %.1f", math.deg(math.abs(A.p) + math.abs(A.r)), math.deg(s.level and math.abs(A.p - s.level[1]) + math.abs(A.r - s.level[2]) or 0.0)))
            end
        end
        game("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, h)
    end
    -- Where he goes, softly: seen from the car, so that a rolling car doesn't matter. x, y, z: him, h: his direction. Back: where he really is put
    local function put(ped, x, y, z, h)
        if not easy then face(ped, h); place(ped, x, y, z); return x, y, z, h end
        if s.high and s.way == "out" then face(ped, h); root.pos.x, root.pos.y = 0.0, 0.0; place(ped, x, y, z); return x, y, z, h end
        s.h = h
        local a, b, c = inside(x, y, z)
        local d
        a, b, c, d = path.step(a, b, c, h - A.h, B.dt)
        s.sure = clamp((s.sure or 0.5) + ((s.flies and 1.0 or 0.5) - (s.sure or 0.5)) * math.min(1.0, B.dt * 12.0), 0.5, 1.0)
        a, b, c, d = follow.step(a, b, c, d, B.dt, s.sure)
        x, y, z = world(a, b, c)
        h = d + A.h
        local base = s.floor or s.base
        if base then local low = math.min(0.0, z - base); root.pos.z = root.pos.z + low; z = z - low end      -- on the ground: what goes below it goes into his knees
        turn_him(ped, h)
        s.face = h
        place(ped, x, y, z)
        return x, y, z, h
    end
    -- the same while the seat still has him: his hips leave the cushion, he himself can't yet
    local function sway(x, y, z)
        local a, b, c, d = path.step(x, y, z, 0.0, B.dt)
        a, b, c, d = follow.step(a, b, c, d, B.dt)
        root.pos.x, root.pos.y, root.pos.z = a - seat[1], b - seat[2], c - seat[3]
        s.face = A.h
        return world(a, b, c)
    end
    local function hand_over(seconds) if easy then joints.hand(seconds) end end
    -- The first two ticks of a way: how he stands, walks or sits, and how fast all of it moves. From there he goes on. Back: true when it is known
    local function begin(ped, seconds)
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        local h = s.way == "out" and A.h or game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
        if not x or not h then return false end
        local a, b, c = inside(x, y, z)
        local fine, own = pcall(reader.read, ped, list, 0.0, 0.0, math.sin(h * 0.5), math.cos(h * 0.5))
        if not fine then own = nil end
        if not own and not s.told then s.told = true; log("canopy: his pose can't be read, so the move is faded in") end
        local o = s.saw
        if not o then joints.clear(); path.clear(); follow.clear() end
        if own then for name, q in pairs(own) do joints.seen(name, q[1], q[2], q[3], q[4], o and B.dt) end end
        local hx, hy, hz = a, b, c                                              -- his hips: the game's own pose has them beside his place
        if own then
            local x, y, z = reader.hips(ped)
            if x then x, y, z = inside(x, y, z); if (x - a) ^ 2 + (y - b) ^ 2 + (z - c) ^ 2 < 0.12 then hx, hy, hz = x, y, z end end
        end
        if not o then s.saw = { a, b, c, h - A.h, hx, hy, hz }; return false end
        local dt = math.max(B.dt, 0.004)
        local gx, gy = (a - o[1]) / dt, (b - o[2]) / dt
        local vx, vy, vz, vh = (hx - o[5]) / dt, (hy - o[6]) / dt, (hz - o[7]) / dt, ((h - A.h - o[4] + math.pi) % (2.0 * math.pi) - math.pi) / dt
        if s.way == "out" then vx, vy, vz, vh, gx, gy = 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 end
        path.at(hx, hy, hz, h - A.h, vx, vy, vz, vh); path.hand(seconds)
        follow.at(hx, hy, hz, h - A.h, vx, vy, vz, vh)
        s.off = { hx - a, hy - b, hz - c }
        joints.hand(seconds)
        s.whole, s.begun, s.saw = own ~= nil, true, nil
        s.go = { gx, gy }
        s.h, s.h0 = h, h
        if s.way == "in" then s.x, s.y, s.z = x, y, z end                       -- in the seat the car carries him on, so there his place isn't kept
        return true
    end
    -- he stood still when he began: then his feet don't move until he leaves the ground
    local function plant(turn)                                                 -- turn: how far he has to turn round. Far: his feet go with him
        local g = s.go
        s.feet = math.abs(turn) < 0.9 and g and g[1] * g[1] + g[2] * g[2] < 0.25 and { k = 1.0, z = false } or nil
    end
    -- how high the sole still is when his hips are so high over it: it comes down with him and is slowed down over the last hand's breadth
    local function sole(high) return 0.07 * math.log(1.0 + math.exp((high - 0.86) / 0.07)) end
    -- his feet stay where they came down, the knees do the rest
    local function feet(px, py, pz, h)
        local f = s.feet
        if not f or f.k <= 0.0 then return end
        local L = require("batmobile_hand")
        local co, si = math.cos(h), math.sin(h)
        f.h = f.h or h
        local k = f.k * (1.0 - soft((math.abs((h - f.h + math.pi) % (2.0 * math.pi) - math.pi) - 0.45) / 0.60))      -- he turns round: then his feet go with him
        if k <= 0.0 then return end
        for i = 1, 2 do
            local left = i == 1
            local x, y, z = L.ankle(rows, left)
            if x then
                local p = f[i]
                if not p then
                    local ax, ay, az, w = px + co * x - si * y, py + si * x + co * y, pz + z, f.was and f.was[i]
                    if w then                                                   -- out of the air: the foot goes on as it comes and stands after a hand's breadth
                        local vx, vy = clamp((ax - w[1]) / w[4], -4.0, 4.0), clamp((ay - w[2]) / w[4], -4.0, 4.0)
                        p = { ax, ay, f.z, vx * 0.035, vy * 0.035, true, 0.0 }
                    else p = { ax, ay, f.z or az } end
                    f[i] = p
                end
                x, y, z = p[1] - px, p[2] - py, p[3] - pz
                if p[4] then
                    local k = 1.0 - math.exp(-p[7] / 0.035)
                    x, y, z = x + p[4] * k, y + p[5] * k, z + sole(pz - p[3])
                    p[7] = p[7] + B.dt
                end
                L.foot(rows, left, co * x + si * y, -si * x + co * y, z, k)
            end
        end
    end
    -- before he lands: both feet down and a little ahead, the legs nearly straight. deep: how far below his hips
    local function reach(k, deep)
        local L = require("batmobile_hand")
        for i = 1, 2 do
            local x, y = L.ankle(rows, i == 1)
            if x then L.foot(rows, i == 1, x * 0.5 + (i == 1 and -0.08 or 0.08), y * 0.35 + 0.08, -deep, k) end
        end
    end
    -- while he falls: where his feet are, so that they can be caught as they come
    local function feet_seen(px, py, pz, h)
        local L, co, si, w = require("batmobile_hand"), math.cos(h), math.sin(h), {}
        for i = 1, 2 do local x, y, z = L.ankle(rows, i == 1); if x then w[i] = { px + co * x - si * y, py + si * x + co * y, pz + z, math.max(B.dt, 0.004) } end end
        s.soles = w
    end
    -- he sits as the game sits him in this car: there the way in ends
    local function sit_down(ped)
        local k = sits[now_kind and now_kind.id or ""] or sits.mk2
        for _, name in ipairs(list) do local t, q = k[name], rows[name] and rows[name].rot; if t and q then q.x, q.y, q.z, q.w = t[1], t[2], t[3], t[4] end end
        local a, b, c, d = turn_of(A.p, A.r, A.h)
        local x, y, z, w = mul(0.0, 0.0, -math.sin(A.h * 0.5), math.cos(A.h * 0.5), a, b, c, d)
        s.tilt = { mul(x, y, z, w, k.skel_root[1], k.skel_root[2], k.skel_root[3], k.skel_root[4]) }
        root.pos.x, root.pos.y, root.pos.z = k.at[1], k.at[2], k.at[3]
        show(ped, 1.0)
    end

    local function toward(h, aim, much)
        local d = (aim - h + math.pi) % (2.0 * math.pi) - math.pi
        return h + d * much
    end
    -- nothing of the car may push him while he goes through the opening, and nothing may knock him over
    local function solid(ped, on)
        if s.soft == not on then return end
        if first("solid") then game("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", ped, on, on, false) end
        game("PED::SET_PED_CAN_RAGDOLL", "h,b->", ped, on)
        s.soft = not on
    end

    -- ===== the canopy =====
    local function open(car, now)
        if first("door_open") then game("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", car, DOOR, false, now == true) end
        s.opened = true
    end
    local function close(car, now)
        if B.there(car) and first("door_shut") then game("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", car, DOOR, now == true) end
        s.opened = false
    end
    -- A door that is only told to swing open is worked against by the game's driver while he holds X or drives: 36 % after 0.8 s, also standing still.
    -- So the roof is led by its angle, every frame, along a soft curve. If it doesn't follow, it is thrown open
    local OPENS = 0.26                                                         -- seconds it takes
    -- The game turns a door by about 230 degrees in a second and no faster. The wing has 75, but the roof has 130: that takes it 0.57 s, whatever it is told.
    -- So on a calm way it is told no more than it can do, softly into its end, and it is only thrown open if it stands still
    local EVEN, LAST = 1.75, 0.18                                              -- how much of its way in a second, and the soft rest
    local function roof_way(t)
        local u = t - (1.0 - LAST) / EVEN
        if u <= 0.0 then return EVEN * math.max(t, 0.0) end
        local over = 2.0 * LAST / EVEN
        if u >= over then return 1.0 end
        return 1.0 - LAST + EVEN * u - EVEN * u * u / (2.0 * over)
    end
    local function lead_open(car)
        if not s.opened then return end
        s.lead = (s.lead or 0.0) + B.dt
        local OPENS = B.kind and B.kind.door_time or OPENS
        local calm = not s.high or s.way == "in"
        local want = calm and not s.wing and math.min(1.0, roof_way(s.lead + B.dt)) or smooth(s.lead / OPENS)
        if first("door_lead") then game("VEHICLE::SET_VEHICLE_DOOR_CONTROL", "h,i32,i32,f32->", car, DOOR, 1, want) end
        local is = first("door_angle") and game("VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO", "h,i32->f32", car, DOOR) or nil
        s.angle = is
        if is and is > (s.best or 0.0) + 0.01 then s.best, s.moved = is, s.lead end          -- it is on its way
        local late = s.lead > OPENS + 0.08
        if calm then late = s.lead - (s.moved or 0.0) > 0.25 end
        if is and C.ROOF > 0.0 and s.way == "out" and calm and not s.wing and not late then
            if s.lead - (s.look_at or 0.0) >= 0.08 then                         -- it slows down, or it is where it always sticks
                late = s.lead > 0.30 and is - (s.look_is or 0.0) < 0.05
                s.look_at, s.look_is = s.lead, is
            end
            late = late or is >= C.ROOF
        end
        if is and s.thrown and is < 0.10 and s.lead - s.thrown > 0.40 and not s.dead then
            s.dead = true
            log(string.format("canopy: door %d DOESN'T MOVE AT ALL (%.0f %%), so this side is left out from now on", DOOR, is * 100.0))
        end
        if is and late and is < 0.80 and first("door_open") then
            if not s.thrown then s.thrown = s.lead; log(string.format("canopy: thrown open at %.0f %% after %.2f s, there it sticks", is * 100.0, s.lead)) end
            game("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", car, DOOR, false, true)
        end
    end
    -- ===== the camera =====
    -- When he leaves the seat the game puts its camera behind him at once, up to 10 m away. So from that frame on the picture is ours: it goes where
    -- the game's camera is, plus the way that one jumped, and that way melts to nothing. Then both are in one place and the game has it back
    local cam = { on = false }
    local fading                                                               -- our camera while the picture goes back to the game's
    local function fade_step(now)
        if not fading or not now and B.now < fading.till then return end
        if game("CAMERA::DOES_CAM_EXIST", "i32->b", fading.id) == true then
            game("CAMERA::SET_CAM_ACTIVE", "i32,b->", fading.id, false)
            game("CAMERA::DESTROY_CAM", "i32,b->", fading.id, false)
        end
        fading = nil
    end
    local function lens()
        local x, y, z = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        local p, _, h = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        if not x or not p then return nil end
        return x, y, z, p, h, first("cam_fov") and game("CAMERA::GET_GAMEPLAY_CAM_FOV", "->f32") or 50.0
    end
    local function cam_off()
        if not cam.on then return end
        cam.on = false
        if cam.lost then log("canopy: another camera took the picture over, so it is left alone")      -- a cutscene's: switching off would take that one away
        elseif cam.soft and C.CAM_OUT > 0.0 then
            -- the game blends the two pictures itself; our camera is taken away when that is done
            game("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, true, math.floor(C.CAM_OUT * 1000.0), true, false, 0)
            fading = { id = cam.id, till = B.now + C.CAM_OUT + 0.10 }
            if not cam.told then cam.told = true; log(string.format("canopy: camera led over %.1f m, given back in %.2f s, %.2f m beside the game's, at most %.2f m a frame", cam.far, C.CAM_OUT, cam.rest or 0.0, cam.most)) end
            return
        else game("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0) end
        if game("CAMERA::DOES_CAM_EXIST", "i32->b", cam.id) == true then
            game("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam.id, false)
            game("CAMERA::DESTROY_CAM", "i32,b->", cam.id, false)
        end
        if cam.told then return end
        cam.told = true
        log(string.format("canopy: camera led over %.1f m, given back %.2f m beside the game's, at most %.2f m in one frame seen from him", cam.far, cam.rest or 0.0, cam.most))
    end
    local function cam_on(ped, vx, vy, vz, calm)
        if C.CAMERA <= 0.0 or cam.on then return end
        fade_step(true)
        local x, y, z, p, h, f = lens()
        local hx, hy, hz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if not x or not hx or not first("cam_real") then return end
        local a, b, c = game("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        if not a then return end
        if (a - x) ^ 2 + (b - y) ^ 2 + (c - z) ^ 2 > 4.0 then log("canopy: another camera shows the picture, so it is left alone"); return end
        if not (first("cam_make") and first("cam_show") and first("cam_move") and first("cam_turn") and first("cam_end")) then return end
        f = clamp(f, 5.0, 120.0)
        local dt = B.dt
        local id = game("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", 0x019286A9, x + vx * dt, y + vy * dt, z + vz * dt, p, 0.0, h, f, true, 2)
        if not id or id < 0 or game("CAMERA::DOES_CAM_EXIST", "i32->b", id) ~= true then log("canopy: no camera of our own, so the game cuts as before"); return end
        game("CAMERA::SET_CAM_ACTIVE", "i32,b->", id, true)
        game("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
        cam = { on = true, id = id, t = 0.0, all = 0.0, far = 0.0, most = 0.0, rx = x - hx, ry = y - hy, rz = z - hz, p = p, h = h, f = f,
            ox = 0.0, oy = 0.0, oz = 0.0, op = 0.0, oh = 0.0, of = 0.0, hx = hx, hy = hy, hz = hz, at = B.now }
        cam.high, cam.v0 = s ~= nil and s.high == true, { vx, vy, vz }
        if calm then cam.calm, cam.from, cam.now = calm, { x, y, z, p, h, f }, { x, y, z, p, h, f } end
    end
    local function cam_calm(x, y, z, p, h, f)                                  -- the game's camera now
        local n, dt = cam.now, B.dt
        cam.t, cam.all = cam.t + dt, cam.all + dt
        local far = math.sqrt((x - (cam.gx or x)) ^ 2 + (y - (cam.gy or y)) ^ 2 + (z - (cam.gz or z)) ^ 2)
        cam.gx, cam.gy, cam.gz = x, y, z
        if far > (easy and 0.30 or 0.7) and cam.all < 2.6 and (s or settle) then cam.from, cam.t, cam.far = { n[1], n[2], n[3], n[4], n[5], n[6] }, 0.0, math.max(cam.far, far) end     -- it jumped: on from the picture that is shown
        if easy and s and s.way == "in" and not s.seated then cam.t = math.min(cam.t, 0.45 * cam.calm) end
        local k = clamp(cam.t / cam.calm, 0.0, 1.0)
        k = k * k * k * (10.0 + k * (6.0 * k - 15.0))
        local g, o = { x, y, z, p, h, f }, cam.from
        local m = 0.0
        for i = 1, 6 do
            local d = g[i] - o[i]
            if i == 5 then d = (d + math.pi) % (2.0 * math.pi) - math.pi end
            local v = o[i] + d * k
            if i < 4 then m = m + (v - n[i]) ^ 2 end
            n[i] = v
        end
        cam.most = math.max(cam.most, math.sqrt(m))
        if cam.t >= cam.calm or cam.all > 4.0 then cam.rest = math.sqrt((n[1] - x) ^ 2 + (n[2] - y) ^ 2 + (n[3] - z) ^ 2); cam_off(); return end
        cam.wx, cam.wy, cam.wz = n[1], n[2], n[3]
        game("CAMERA::SET_CAM_COORD", "i32,v3,b->", cam.id, n[1], n[2], n[3], false)
        game("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", cam.id, n[4], 0.0, n[5], 2, false)
        if first("cam_wide") then game("CAMERA::SET_CAM_FOV", "i32,f32->", cam.id, clamp(n[6], 5.0, 120.0)) end
    end
    -- nx, ny, nz: where he is put in this frame (nil: he goes on by himself)
    local eye = {}
    local function cam_read(ped)                                               -- before he is put anywhere: both from the last picture
        eye.x, eye.y, eye.z, eye.p, eye.h, eye.f = lens()
        eye.hx, eye.hy, eye.hz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    end
    local function cam_step(ped, nx, ny, nz, gx, gy, gz)                         -- gx, gy, gz: so far the rolling car went on, see ride_on()
        local x, y, z, p, h, f = eye.x, eye.y, eye.z, eye.p, eye.h, eye.f
        local hx, hy, hz = eye.hx, eye.hy, eye.hz
        if not x or not hx or game("CAMERA::DOES_CAM_EXIST", "i32->b", cam.id) ~= true then cam_off(); return end
        if cam.calm then cam_calm(x, y, z, p, h, f); return end
        local dt = B.dt
        cam.t, cam.all = cam.t + dt, cam.all + dt
        local rx, ry, rz = x - hx, y - hy, z - hz
        local long = easy and not cam.high and C.CAMERA + 0.18 * cam.far or C.CAMERA
        local k = clamp(cam.t / long, 0.0, 1.0)
        k = 1.0 - (easy and not cam.high and 0.5 * (k * k * (3.0 - 2.0 * k) + soft(k)) or k * k * k * (10.0 + k * (6.0 * k - 15.0)))
        local d = math.sqrt((rx - cam.rx) ^ 2 + (ry - cam.ry) ^ 2 + (rz - cam.rz) ^ 2)
        if cam.ride and s and d > 0.20 and d <= 0.7 and not cam.heard then cam.heard = true; log(string.format("canopy: the game's own camera jumped by %.2f m at %.2f s, %s, so it is followed softly", d, s.time, s.left and "he is out of the seat" or "he still sits")) end
        if d > 0.7 and cam.all < 1.5 then                                      -- the game's camera jumped: from here on the way is melted again
            cam.ox, cam.oy, cam.oz = cam.ox * k + cam.rx - rx, cam.oy * k + cam.ry - ry, cam.oz * k + cam.rz - rz
            cam.op, cam.of = cam.op * k + cam.p - p, cam.of * k + cam.f - f
            cam.oh = cam.oh * k + (cam.h - h + math.pi) % (2.0 * math.pi) - math.pi
            cam.t, k, cam.far = 0.0, 1.0, math.max(cam.far, d)
        end
        cam.rx, cam.ry, cam.rz, cam.p, cam.h, cam.f = rx, ry, rz, p, h, f
        -- what is read is one frame old: he and the camera with him are a frame further when it is drawn
        local bx, by, bz = hx + (hx - cam.hx), hy + (hy - cam.hy), hz + (hz - cam.hz)
        if nx then
            local lx, ly, lz = cam.nx and hx - cam.nx or 0.0, cam.nx and hy - cam.ny or 0.0, cam.nx and hz - cam.nz or 0.0
            if lx * lx + ly * ly + lz * lz > 4.0 then lx, ly, lz = 0.0, 0.0, 0.0 end
            bx, by, bz = nx + lx, ny + ly, nz + lz
        end
        cam.nx, cam.ny, cam.nz, cam.hx, cam.hy, cam.hz = nx, ny, nz, hx, hy, hz
        local qx, qy, qz = rx + cam.ox * k, ry + cam.oy * k, rz + cam.oz * k
        if cam.qx then cam.most = math.max(cam.most, math.sqrt((qx - cam.qx) ^ 2 + (qy - cam.qy) ^ 2 + (qz - cam.qz) ^ 2)) end
        cam.qx, cam.qy, cam.qz = qx, qy, qz
        local falls = easy and s ~= nil and s.way == "out" and not s.high and (s.down or 0.0) < 0.20      -- not given back in the middle of his fall
        if cam.t >= long and not falls or cam.all > 4.0 then cam.soft = not cam.high; cam.rest = math.sqrt(cam.ox ^ 2 + cam.oy ^ 2 + cam.oz ^ 2) * k; cam_off(); return end
        cam.wx, cam.wy, cam.wz = bx + qx, by + qy, bz + qz
        if easy and not cam.high then
            if cam.soft_way and gx then cam.soft_way.shift(gx, gy, gz) end
            if not cam.soft_way then cam.soft_way = require("batmobile_smooth").follow(16.0); local v = (cam.ride or s and s.roll) and { 0.0, 0.0, 0.0 } or cam.v0; cam.soft_way.at(cam.wx, cam.wy, cam.wz, 0.0, v[1], v[2], v[3], 0.0)
            elseif s and s.roll and not cam.ride then cam.soft_way.shift(s.roll.sx, s.roll.sy, s.roll.sz) end      -- the rolling car carries the picture on as it carries him
            cam.wx, cam.wy, cam.wz = cam.soft_way.step(cam.wx, cam.wy, cam.wz, 0.0, dt)
        end
        game("CAMERA::SET_CAM_COORD", "i32,v3,b->", cam.id, cam.wx, cam.wy, cam.wz, false)
        game("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", cam.id, p + cam.op * k, 0.0, h + cam.oh * k, 2, false)
        if first("cam_wide") then game("CAMERA::SET_CAM_FOV", "i32,f32->", cam.id, clamp(f + cam.of * k, 5.0, 120.0)) end
    end

    -- ===== the empty car after he shot out of it: it brakes in its own line and stands =====
    local roll
    local function roll_step()
        local car = roll.car
        roll.t = roll.t + B.dt
        if not first("driver") then roll = nil; return end                       -- nobody can say whether it is empty
        local who = B.there(car) and game("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, -1) or nil
        if not B.there(who) and B.there(car) then who = game("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, 0) end      -- the seat beside the driver
        local why = not B.there(car) and "gone" or game("ENTITY::DOES_ENTITY_EXIST", "h->b", car) == false and "gone" or B.there(who) and "somebody is in it" or roll.t > 12.0 and "still rolling" or nil
        if not why then
            local vx, vy, vz = speed_of(car)
            local v = vx and math.sqrt(vx * vx + vy * vy) or 0.0
            roll.way = roll.way + v * B.dt
            if not vx then why = "no speed" elseif v < 0.7 then why = "stands"
            elseif first("wheels") and game("VEHICLE::IS_VEHICLE_ON_ALL_WHEELS", "h->b", car) == true then
                local k = math.max(0.0, v - C.BRAKE * smooth(roll.t / 0.4) * B.dt) / v
                game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", car, vx * k, vy * k, vz)
            end
        end
        if why then log(string.format("canopy: the empty car, %s after %.1f s and %.0f m", why, roll.t, roll.way)); roll = nil end
    end

    -- ===== for the log: how it really looks in the game. It only reads, and only while he gets in or out =====
    local SEEN = { "SKEL_L_Hand", "SKEL_R_Hand", "SKEL_Pelvis", "SKEL_Head", "SKEL_L_Calf", "SKEL_R_Calf", "SKEL_L_Foot", "SKEL_R_Foot" }
    local bones, bones_of = nil, nil
    local function measured(ped)
        if C.MEASURE == 0 or not first("bones") then return end
        if bones_of ~= ped then
            bones, bones_of = {}, ped
            for i, n in ipairs(SEEN) do bones[i] = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat(n)) or -1 end
        end
        local m = s.m
        if not m then m = { at = {}, fast = 0.0, step = 0.0, kink = 0.0, feet = 0.0, hand = 0.0, n = 0, sum = 0.0, frames = 0, slow = 0.0 }; s.m = m end
        m.frames, m.slow = m.frames + 1, math.max(m.slow, B.raw or B.dt)
        for i, b in ipairs(bones) do
            local x, y, z
            if b >= 0 then x, y, z = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, b) end
            if x then
                x, y, z = inside(x, y, z)                                       -- in the car's own directions, so its own speed doesn't count
                local o = m.at[i]
                if o then
                    local d = math.sqrt((x - o[1]) ^ 2 + (y - o[2]) ^ 2 + (z - o[3]) ^ 2)
                    if d / B.dt > m.fast then m.fast, m.who, m.when = d / B.dt, SEEN[i], s.time end
                    local v = { (x - o[1]) / B.dt, (y - o[2]) / B.dt, (z - o[3]) / B.dt }
                    local w = m.v and m.v[i]
                    if w then
                        local e = math.sqrt((v[1] - w[1]) ^ 2 + (v[2] - w[2]) ^ 2 + (v[3] - w[3]) ^ 2)      -- how much its speed changes in one frame: that is a snap
                        if e > (m.snap or 0.0) then m.snap, m.snap_who, m.snap_at = e, SEEN[i], s.time end
                        if (i == 3 or i == 4) and e > (m.jolt or 0.0) then m.jolt, m.jolt_who, m.jolt_at = e, SEEN[i], s.time end
                    end
                    m.v = m.v or {}
                    m.v[i] = v
                    if i == 3 then
                        if d > m.step then m.step, m.step_at = d, s.time end
                        if m.last and math.abs(d - m.last) > m.kink then m.kink, m.kink_at = math.abs(d - m.last), s.time end
                        m.last = d
                    elseif i > 6 and s.down and s.down > 0.05 then m.feet = math.max(m.feet, d) end
                end
                -- the hand: compared with the place it was sent to, once it has been sent there for two frames
                local w = m.fresh and m.want                                    -- only a place from the frame before, not one he has let go of
                if w and i == w[1] and w[5] > 1 then
                    local d = math.sqrt((x - w[2]) ^ 2 + (y - w[3]) ^ 2 + (z - w[4]) ^ 2)
                    m.n, m.sum, m.hand = m.n + 1, m.sum + d, math.max(m.hand, d)
                end
                if i == 4 and s.way == "in" and s.seated and o and not m.head then
                    m.head = true
                    log(string.format("canopy: head at the seat: %.2f %.2f %.2f, a tick later %.2f %.2f %.2f", o[1], o[2], o[3], x, y, z))
                end
                m.at[i] = { x, y, z }
            end
        end
        if m.want then if m.fresh then m.fresh = nil else m.want = nil end end
    end
    -- The hand-over from the seat: where he was sent in the last tick, and where he really is now
    local function handed(ped)
        if s.way ~= "out" or not s.left or s.high or not s.x or s.all_said then return end
        local g = s.given
        if not g then g = { n = 0, worst = 0.0 }; s.given = g end
        g.n = g.n + 1
        local ex, ey, ez = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if not ex then return end
        local d = math.sqrt((ex - s.x) ^ 2 + (ey - s.y) ^ 2 + (ez - s.z) ^ 2)
        if not s.down then
            g.worst = math.max(g.worst, d)
            if d < 0.20 then g.good = g.good or g.n else g.good = nil end
        end
        if g.n <= 2 then
            local a, b, c = inside(s.x, s.y, s.z)
            local x, y, z = inside(ex, ey, ez)
            local bare = first("bare") and game("ENTITY::GET_ENTITY_COLLISION_DISABLED", "h->b", ped)
            log(string.format("canopy: leave %d, %d: sent %.2f %.2f %.2f, he %.2f %.2f %.2f, off %.0f cm, solid %s", s.leave or 0, g.n, a, b, c, x, y, z, d * 100.0, bare == true and "no" or bare == false and "YES" or "?"))
        end
        if s.down then
            s.all_said = true
            log(string.format("canopy: leave %d %s: right from tick %s on, worst %.0f cm, at the landing %.0f cm", s.leave or 0, now_kind and tostring(now_kind.id) or "", tostring(g.good or "NEVER"), g.worst * 100.0, d * 100.0))
        end
    end
    -- where the wrist is sent to in this frame, kept as a place in the car
    local function wants(left, x, y, z)
        local m = s and s.m
        if not m or not s.full then return end
        x, y, z = inside(x, y, z)
        local i = left and 1 or 2
        m.want = { i, x, y, z, m.want and m.want[1] == i and m.want[5] + 1 or 1 }
        m.fresh = true
    end
    local function measured_line()                                             -- two short lines, and never a reason to stop the move
        local m = s.m
        if not m or m.frames < 3 then return end
        pcall(function()
            log(string.format("canopy: measured %s: hand %s, joint %.1f m/s (%s at %.2f s), feet %.1f cm a frame", s.way,
                m.n > 0 and string.format("%.1f cm off, at most %.1f, %d frames", m.sum / m.n * 100.0, m.hand * 100.0, m.n) or "not on the edge",
                m.fast, (string.gsub(tostring(m.who), "SKEL_", "")), m.when or 0.0, m.feet * 100.0))
            log(string.format("canopy: measured %s: hips %.1f cm a frame (%.2f s), change %.1f (%.2f s), camera %.2f m (%.2f s), %d frames, longest %.0f ms", s.way,
                m.step * 100.0, m.step_at or 0.0, m.kink * 100.0, m.kink_at or 0.0, s.jump, s.jump_at or 0.0, m.frames, m.slow * 1000.0))
            log(string.format("canopy: measured %s: biggest snap %.1f m/s (%s at %.2f s), of hips and head %.1f m/s (%s at %.2f s)", s.way, m.snap or 0.0, (string.gsub(tostring(m.snap_who), "SKEL_", "")), m.snap_at or 0.0, m.jolt or 0.0, (string.gsub(tostring(m.jolt_who), "SKEL_", "")), m.jolt_at or 0.0))
        end)
    end

    -- ===== for the log: does the picture jump or go black? =====
    local function watch()
        local x, y, z
        if cam.on or cam.told then x, y, z = game("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3") else x, y, z = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3") end
        local hx, hy, hz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", s.ped, true)
        if x and hx then
            x, y, z = x - hx, y - hy, z - hz                                    -- seen from him: his own speed isn't a jump
            if s.cx then
                local d = math.sqrt((x - s.cx) ^ 2 + (y - s.cy) ^ 2 + (z - s.cz) ^ 2)
                if d > s.jump then s.jump, s.jump_at = d, s.time end
            end
        end
        s.cx, s.cy, s.cz = x, y, z
        if not s.black and first("fade") and game("CAMERA::IS_SCREEN_FADING_OUT", "->b") == true then s.black = s.time; log(string.format("canopy: THE SCREEN GOES BLACK at %.2f s", s.time)) end
    end

    local low = { rows = nil, opt = { weight = 1.0, ttl_ms = 300 }, w = 0.0, bad = 0 }
    local LOW = { "skel_l_thigh", "skel_l_calf", "skel_l_foot", "skel_r_thigh", "skel_r_calf", "skel_r_foot" }
    -- The game sits him as in a high truck, so his boots came out under the floor. Here they lie forward, the knees up
    local function hold_legs(ped, legs)
        if low.bad > 2 then return end
        if not low.rows then
            low.rows = {}
            for _, name in ipairs(LOW) do local x, y, z, w = legs(name); if x then low.rows[name] = { rot = { x = x, y = y, z = z, w = w } } end end
        end
        if low.w <= 0.0 and vise.anim.pose.clear_all then pcall(vise.anim.pose.clear_all) end      -- the joints of the last jump would come back with them
        low.w = math.min(1.0, low.w + B.dt / 0.25)
        low.opt.weight = math.max(0.12, smooth(low.w))
        local fine, done, why = pcall(vise.anim.pose.set_many, ped, low.rows, low.opt)
        if not fine or done == false then low.bad = low.bad + 1; log("canopy: his legs can't be laid forward: " .. string.sub(tostring(fine and why or done), 1, 80)) end
    end
    -- broken off in the air: nothing else puts him upright then
    local function upright(ped)
        if s.way == "out" and s.left and not s.landed and not s.high and (s.leans or 0.0) > 0.03 and first("upright") then game("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", ped, 0.0, 0.0, s.face or A.h, 2, false) end
    end
    local function let_car() if s.kept then s.kept = false; B.let(s.car) end end      -- held only for the way in or out: as it was before
    local function finish(ped, how)
        let_car()
        if leave then leave.over(s, ped) end
        solid(ped, true)
        let_go_of_body(ped)
        if s.opened and s.car then close(s.car) end
        measured_line()
        if s.rim_n then log(string.format("canopy: one hand on the rim %s, held for %d frames, at most %.1f cm beside it", s.way, s.rim_n, s.rim_far * 100.0)) end
        log(string.format("canopy: %s, %s after %.2f s, camera at most %.2f m in one frame (at %.2f s)%s", s.way, how, s.time, s.jump, s.jump_at or 0.0, s.black and ", BLACK" or ""))
        if how ~= "he sits" and how ~= "he stays" then B.driving = false end                           -- or gun and rocket have him at the wheel for one more frame
        s, B.busy = nil, nil
        sat = 0.0
    end

    -- a cutscene, a loading screen: then nothing starts
    local function dark()
        return first("faded") and game("CAMERA::IS_SCREEN_FADED_OUT", "->b") == true or first("fade") and game("CAMERA::IS_SCREEN_FADING_OUT", "->b") == true
    end
    -- another car he stands closer to: that one is meant. The Batmobile is that far away, measured from its hull
    -- One of ours is never "another car", and ours wins if he turns to it more than to that one
    local function turned(h, x, y, px, py) return math.abs((math.atan2(-(px - x), py - y) - h + math.pi) % (2.0 * math.pi) - math.pi) end
    local function other_car(ped, x, y, z, far)
        local c = first("cars") and game("VISE::_POOL_FIND_NEAREST", "i32,f32,f32,f32,f32,h->h", 1, x, y, z, 5.0, ped)
        if not c or not B.there(c) or c == B.near or B.ours and B.ours(c) then return false end
        local a, b, d = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", c, true)
        if a == nil or math.sqrt((a - x) ^ 2 + (b - y) ^ 2 + (d - z) ^ 2) - 1.2 >= far then return false end
        if far < 3.0 then
            local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
            local mx, my = world(0.0, clamp(select(2, inside(x, y, z)), BACK + 1.0, FRONT - 1.0), 0.0)
            if h and turned(h, x, y, mx, my) < math.min(0.9, turned(h, x, y, a, b)) then return false end
        end
        return true
    end
    -- the first car: his near hand on the rim, as long as the shoulder is an arm's length away. The way he takes stays the same
    local RIM_AT, RIM_IN, hands = { 0.60, 1.50, 0.63 }, { 0.60, 1.30, 0.68 }, nil      -- both measured on the car; on the way in the one farther back is in reach longer
    pcall(function() hands = require("batmobile_hand") end)
    local function rim(sg, x, y, z, h, wanted)
        s.after = nil
        if C.RIM <= 0.0 or not hands or not hands.hold then return end
        local at = easy and s.way == "in" and RIM_IN or RIM_AT
        local deep = easy and in_seat() and 0.0 or root.pos.z                   -- in the seat x, y, z are his hips already
        local wx, wy, wz = world(at[1] * sg, at[2], at[3])
        wx, wy, wz = wx - x, wy - y, wz - z - deep
        local c, d = math.cos(h), math.sin(h)
        local left_ = sg < 0
        local fx, fy, fz = A.fx * 0.9 + A.rx * 0.43 * sg, A.fy * 0.9 + A.ry * 0.43 * sg, A.fz * 0.9 + A.rz * 0.43 * sg
        s.after = function()
            local function put(k)
                if not easy then return hands.hold(rows, sg < 0, c * wx + d * wy, -d * wx + c * wy, wz, c * fx + d * fy, -d * fx + c * fy, fz, c * A.ux + d * A.uy, -d * A.ux + c * A.uy, A.uz, k, 0.05) end
                local tx, ty, tz = unlean(c * wx + d * wy, -d * wx + c * wy, wz)
                local gx, gy, gz = unlean(c * fx + d * fy, -d * fx + c * fy, fz)
                local ux, uy, uz = unlean(c * A.ux + d * A.uy, -d * A.ux + c * A.uy, A.uz)
                return (k > 0.0 and hands.lead or hands.hold)(rows, sg < 0, tx, ty, tz, gx, gy, gz, ux, uy, uz, k, 0.05)
            end
            local _, far = put(0.0)
            local aim = easy and (wanted and 1.0 or 0.0) or wanted and far and smooth((0.82 - far) / 0.22) or 0.0
            local step = B.dt * (easy and (wanted and (s.way == "in" and 2.9 or 4.6) or 3.2) or 10.0)
            s.rim = clamp(aim, (s.rim or 0.0) - step, (s.rim or 0.0) + step)
            if s.rim <= 0.0 then return end
            local rest, _, ax, ay, az = put((easy and soft(s.rim) or s.rim) * C.RIM)
            local there = rest and rest < 0.002 and s.full and s.rim > 0.99        -- before that he only reaches for it
            if there and C.RIM > 0.99 then if easy then ax, ay, az = relean(ax, ay, az) end s.wants(left_ == true, x + c * ax - d * ay, y + d * ax + c * ay, z + deep + az) end
            if there then s.rim_n, s.rim_far = (s.rim_n or 0) + 1, math.max(s.rim_far or 0.0, rest or 0.0) end
        end
    end
    local function side_in() return s.from[1] < 0.0 and -1 or 1 end
    -- ===== in =====
    local function may_enter(ped, car)
        if A.uz < 0.55 then return "it lies on its side" end
        if game("PED::IS_PED_SWIMMING", "h->b", ped) == true or game("ENTITY::IS_ENTITY_IN_WATER", "h->b", car) == true then return "water" end
        if game("PED::IS_PED_RAGDOLL", "h->b", ped) == true or game("PED::IS_PED_FALLING", "h->b", ped) == true then return "he isn't on his feet" end
        local mx, my, mz = speed_of(ped)
        if mx and mx * mx + my * my + mz * mz > 72.0 then return "he comes too fast" end     -- on the grapple, in a glide
        if first("wreck") and game("ENTITY::IS_ENTITY_DEAD", "h->b", car) == true then return "it is a wreck" end
        if first("driver") then
            local who = game("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, -1)
            if B.there(who) and who ~= ped then return "somebody sits in it" end
        end
        local vx, vy, vz = speed_of(car)
        if vx and vx * vx + vy * vy + vz * vz > 4.0 then return "it moves" end
        return nil
    end
    local function away_from_hull(x, y)
        local dx, dy = math.max(0.0, math.abs(x) - SIDE), math.max(0.0, y - FRONT, BACK - y)
        return math.sqrt(dx * dx + dy * dy)
    end
    local function took_him(ped)                                               -- did the seat take him?
        s.checked = true
        local using = game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
        if not B.there(using) then                                             -- it didn't: beside the car, not inside it
            log("canopy: THE SEAT DIDN'T TAKE HIM, he stands beside it")
            pass = B.now + 6.0
            place(ped, world(-SIDE - 0.9, seat[2], GROUND + FEET + 0.05))
            finish(ped, "not seated")
            return false
        end
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if x then local a, b, c = inside(x, y, z); log(string.format("canopy: seated, he sits at %.2f %.2f %.2f, was at %.2f %.2f %.2f", a, b, c, seat[1], seat[2], seat[3])) end
        return true
    end
    local by_door, door                                                        -- the side opening, see below
    local hop                                                                  -- the way with one hand on the edge, see below
    local function start_in(ped, car)
        local px, py, pz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if not px then return "no position" end
        local no = dark() and "the screen is dark" or may_enter(ped, car)        -- once more: the last look is up to 0.25 s old
        if no then return no end
        if not first("seat") then return "the seat's call is switched off" end   -- or he would only leap onto it
        local x, y, z = inside(px, py, pz)
        local sg, wing
        if by_door() then
            sg = x < 0.0 and -1 or 1
            wing = door.wing(car, sg)
            if not wing then return "the wing on that side doesn't open" end
            OVER, DOOR = door.edge(sg), wing
            OVER[3] = OVER[3] + 0.06
        end
        local tx, ty, tz = world(OVER[1], OVER[2], 3.0)
        if ray(ped, px, py, pz + 0.3, tx, ty, tz, 17) then return "something is in the way" end
        s = { way = "in", ped = ped, car = car, time = 0.0, jump = 0.0, from = { x, y, z }, x = px, y = py, z = pz, h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0 }
        s.sg = sg or (x < 0.0 and -1 or 1)
        s.fly = clamp(0.44 + math.sqrt((x - OVER[1]) ^ 2 + (y - OVER[2]) ^ 2) * 0.035, 0.48, 0.72)
        -- how high: from behind he has to clear the fins and the gun, from the right the canopy, that stands open there
        s.high = y < 0.2 and 1.0 or 0.0
        s.top = math.max(z, OVER[3]) + 0.55 + (s.high > 0.0 and 1.05 or x > 0.4 and 0.40 or 0.0)
        s.fly = s.fly + 0.10 * s.high
        s.aim = math.atan2(-(tx - px), ty - py)
        if wing then                                                           -- lower than over the first car, and first up, then over the edge
            s.wing, s.gather, s.across, s.mirror = sg, 0.0, door.across(sg), sg > 0
            s.high = (y < -0.9 or y > 1.9 and math.abs(x) < 1.4) and 1.0 or 0.0
            s.top = math.max(z, OVER[3]) + 0.26 + 0.70 * s.high
            s.fly = clamp(0.42 + math.sqrt((x - OVER[1]) ^ 2 + (y - OVER[2]) ^ 2) * 0.045, 0.46, 0.72) + 0.08 * s.high
            if hop and C.HOP ~= 0 and hop.ready() then s.from_x, s.from_y, s.from_z = px, py, pz; hop.start_in(s, sg, x, y, z) end
        end
        if easy then
            s.plan = function()                                                -- once more from where he stands when it really begins
                local px, py, pz = s.x, s.y, s.z
                local x, y, z = inside(px, py, pz)
                s.from = { x, y, z }
                if s.wing then
                    -- the last step out of a walk carries him on a little
                    s.from_x, s.from_y, s.from_z = px + (s.go and s.go[1] * A.rx + s.go[2] * A.fx or 0.0) * 0.10, py + (s.go and s.go[1] * A.ry + s.go[2] * A.fy or 0.0) * 0.10, pz
                    hop.start_in(s, s.wing, x, y, z)
                else
                    s.high = y < 0.2 and 1.0 or 0.0
                    s.over = OVER[3] - 0.12                                       -- he draws his legs up on the way over, so it can be lower
                    s.top = math.max(z, s.over) + 0.26 + (s.high > 0.0 and 1.05 or x > 0.4 and 0.45 or 0.0)
                    -- as long as such a leap takes when nobody pushes: up and down with the same pull
                    s.fly = clamp(math.sqrt(2.0 * (s.top - z) / C.LEAP_SOFT) + math.sqrt(2.0 * (s.top - s.over) / C.LEAP_SOFT), 0.50, 1.02)
                    s.aim = math.atan2(-(tx - px), ty - py)
                end
            end
            local spot = s.wing and hop and hop.SPOT and { hop.SPOT[1] * -s.wing, hop.SPOT[2] } or not s.wing and { s.sg * 2.55, 1.35 } or nil
            if spot and C.WALK ~= 0 and first("walk") then
                local d = math.sqrt((x - spot[1]) ^ 2 + (y - spot[2]) ^ 2)
                if d > 0.95 then
                    s.walk = { t = 0.0, d, spot }
                    -- round the car's corner first, if a corner is in the way
                    if math.abs(x) < SIDE + 0.30 and (y > FRONT - 0.7 or y < BACK + 0.7) then table.insert(s.walk, 2, { s.sg * (SIDE + 0.55), y > 0.0 and FRONT + 0.15 or BACK - 0.15 }) end
                end
            end
        end
        B.busy = "in"
        open(car)
        log(string.format("canopy: in, from %.1f m right, %.1f ahead, %.1f up of the car, seat %s", x, y, z, seat.known and "known" or "guessed"))
        return nil
    end
    local PUSH, SOFT, DROP, SIT = 0.14, 0.09, 0.26, 0.28
    local UNDER = 0.40                                                         -- second car: from over the edge, under the wing, into the seat
    local slide
    -- The last steps on foot, with the game's own walk. true: he is still on his way
    local cell = buffer.create(80)
    local function walks(ped)
        local w = s.walk
        w.t = w.t + B.dt
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if not x then return false end
        s.x, s.y, s.z = x, y, z                                                -- so far he went by himself: that isn't "somewhere else"
        local a, b = inside(x, y, z)
        local to = w[2]
        local d = math.sqrt((a - to[1]) ^ 2 + (b - to[2]) ^ 2)
        if d < (w[3] and 0.8 or 0.55) and w[3] then table.remove(w, 2); w.told = nil; return true end
        if not w.told then
            w.told, w.best, w.since = true, d, 0.0
            local gx, gy = world(to[1], to[2], 0.0)
            buffer.fill(cell, 0, 0)
            buffer.writef32(cell, 0, gx); buffer.writef32(cell, 4, gy); buffer.writef32(cell, 8, z)
            buffer.writef32(cell, 16, 2.0); buffer.writei32(cell, 20, 3000); buffer.writef32(cell, 32, 40000.0)
            local c = {}
            for i = 0, 9 do c[i + 1] = string.format("0x%08X%08X", buffer.readu32(cell, i * 8 + 4), buffer.readu32(cell, i * 8)) end
            game("TASK::TASK_GO_STRAIGHT_TO_COORD", "h,u64,u64,u64,u64,u64,u64,u64,u64,u64,u64->", ped, table.unpack(c))
        end
        local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0
        local turns = w.h and math.abs((h - w.h + math.pi) % (2.0 * math.pi) - math.pi) > 1.0 * B.dt
        w.h = h
        if turns then w.since, w.best = 0.0, d end                             -- first he turns round to it, and that takes him a little away
        w.since = d < w.best - 0.02 and 0.0 or w.since + B.dt
        w.best = math.min(w.best, d)
        local why = d < 0.50 and "there" or w.since > 0.55 and "no nearer" or w.t > 3.4 and "too long" or nil
        if not why then return true end
        s.sent = true                                                          -- the task is taken away when his speed is known
        log(string.format("canopy: walked to the car, %s after %.2f s, %.2f m from his place, before %.2f m", why, w.t, d, w[1]))
        s.walk = nil
        return false
    end
    local function step_in(ped, car)
        local t, f = s.time, s.from
        if s.wing then
            s.gather = smooth(t / 0.30)
            if t < PUSH and t > PUSH - 0.05 and (s.angle or 1.0) < 0.20 then     -- not towards a wing that stays shut
                s.waits = (s.waits or 0.0) + B.dt
                if s.dead or s.waits > 1.0 then pass = B.now + 4.0; door.dead(car, DOOR); finish(ped, "he stays"); log("canopy: the wing stays shut, so the next press is the game's"); return end
                s.time = s.time - B.dt
            end
        end
        local PUSH, SOFT, DROP = PUSH, SOFT, DROP
        if easy and not s.wing then                                            -- he gathers himself, pushes off, and leaves the ground with the speed he then flies
            PUSH, SOFT, DROP = 0.28, 0.0, 0.40
            if t < PUSH then
                solid(ped, false)
                local a, b, c = world(f[1], f[2], f[3])
                local v = clamp((t - 0.17) / 0.11, 0.0, 1.0)
                if t <= B.dt * 1.5 then plant((s.aim - s.h0 + math.pi) % (2.0 * math.pi) - math.pi) end
                if s.feet then s.feet.k = 1.0 - soft((t - PUSH + 0.05) / 0.13) end
                s.base = c                                                     -- down and up again and off the ground: one curve. He himself stays on the ground, his hips go
                s.flies, root.pos.z = t > 0.08, 0.0
                local x, y, z, h = put(ped, a, b, c - 0.32 * soft(t / 0.17) * (1.0 - v * v), toward(s.h0, s.aim, soft((t + 0.02) / 0.38)))
                s.after = function() feet(x, y, z + root.pos.z, h) end
                body(ped, 0.08 * clamp((t - 0.05) / (PUSH - 0.05), 0.0, 1.0) ^ 2, 0.0, 0.0, 0.0, 1.0)
                return
            end
        end
        if t < PUSH then                                                       -- down, and off
            solid(ped, false)
            local u = t / PUSH
            root.pos.z = select(3, M.hips(leap, 0.08 * u))
            local a, b, c = world(f[1], f[2], f[3])
            put(ped, a, b, c, toward(s.h, s.aim, 0.25))
            body(ped, 0.08 * u, 0.0, 0.0, 0.0, easy and 1.0 or smooth((t + 0.03) / 0.13))
            return
        end
        t = t - PUSH
        root.pos.z = easy and not s.wing and 0.0 or select(3, M.hips(leap, 0.08)) * (1.0 - smooth(t / 0.08))
        s.flies = easy and not s.wing and t < s.fly + DROP * 0.4
        if s.base and s.z > s.base + 0.03 then s.base = nil end
        if s.feet and not s.wing then                                          -- off the ground: they come after him
            s.feet.k = 1.0 - soft((t + 0.05) / 0.13)
            if s.feet.k <= 0.0 then s.feet = nil end
        end
        if t < s.fly + SOFT * 0.5 then                                         -- up, and over. He gathers speed first
            local u = (t < SOFT and t * t / (2.0 * SOFT) or t - SOFT * 0.5) / s.fly
            if easy then u = math.min(u, 1.0) end
            local over = s.over or OVER[3]
            local rise, fall = s.top - f[3], s.top - over
            local peak = math.sqrt(rise) / (math.sqrt(rise) + math.sqrt(fall))
            local z = u < peak and s.top - rise * ((peak - u) / peak) ^ 2 or s.top - fall * ((u - peak) / (1.0 - peak)) ^ 2
            s.sink = -2.0 * fall / ((1.0 - peak) * s.fly)                       -- so fast he comes down at the end of it
            local k = 1.0 - (1.0 - u) ^ 1.4 * (1.0 + 0.45 * u * (1.0 - u))
            if s.high > 0.0 or s.wing or easy then k = u * u * (3.0 - 2.0 * u) end     -- first up, then over it
            -- the last look at the canopy: it has to be out of his way now
            if u > 0.72 and not s.asked then
                s.asked = true
                log(string.format("canopy: open %.0f %% when he comes down", (s.angle or -1.0) * 100.0))
            end
            local a, b, c = world(f[1] + (OVER[1] - f[1]) * k, f[2] + (OVER[2] - f[2]) * k, z)
            put(ped, a, b, c, toward(s.h, A.h, 1.0 - math.exp(-B.dt * 14.0 * smooth(u * 1.6))))
            if easy and not s.wing and u > 0.55 and not s.led then s.led = true; cam_on(ped, 0.0, 0.0, 0.0, 1.3) end
            local small = s.wing and smooth((u - 0.30) / 0.45) or 0.0           -- under a wing he goes folded up
            if easy and not s.wing then
                rim(side_in(), s.x, s.y, s.z, s.face, u > 0.84)                  -- his hand is already on its way to the rim while he comes down
                if s.feet then local x, y, z, h = s.x, s.y, s.z + root.pos.z, s.face; s.after = function() feet(x, y, z, h) end end
            end
            local tuck = easy and math.max(0.55, s.high) or s.high
            body(ped, 0.08 + 0.36 * u, smooth((u - 0.40) / 0.52), s.wing and small or tuck * smooth(u / 0.35) * (1.0 - smooth((u - 0.76) / 0.24)), 0.75 * small, 1.0)
            return
        end
        t = t - s.fly - SOFT * 0.5
        if s.wing and not s.seated then                                        -- sideways under the wing and down, the way out the other way round
            if t < UNDER then
                if not cam.on then cam_on(ped, 0.0, 0.0, 0.0, 1.0) end
                local u = t / UNDER
                local v = 1.0 - u
                local side = clamp(u / 0.48, 0.0, 1.0)
                local sx = seat[1] * (s.across > 0.0 and -1.0 or 1.0)
                face(ped, toward(s.h, A.h, 1.0 - math.exp(-B.dt * 25.0)))
                place(ped, world(OVER[1] + (sx - OVER[1]) * smooth(side), OVER[2] + (seat[2] - OVER[2]) * smooth(u / 0.80), seat[3] + (OVER[3] - seat[3]) * (0.55 * v + 0.45 * v * v)))
                body(ped, 0.44, 1.0, 1.0, 0.75 - (s.across > 0.0 and 0.0 or 0.40) * smooth((u - 0.6) / 0.4), 1.0)
                return
            end
            t = t - UNDER
            if t < s.across then slide(ped, 1.0 - t / s.across); return end
            t = t - s.across + DROP
        elseif s.wing then t = t - UNDER - s.across + DROP end
        if t < DROP then                                                       -- down first, then back under the barrel
            local u = t / DROP
            local v = 1.0 - u
            local sx, sy, sz = seat[1], seat[2], seat[3]                         -- there his hips are in the end
            if easy and not s.wing then local at = sits.mk2.at; sx, sy, sz = sx + at[1], sy + at[2], sz + at[3] end
            local z = (s.over or OVER[3]) * v * v * (1.0 + 2.0 * u) + (s.sink or -5.0) * DROP * u * v * v + sz * u * u * (3.0 - 2.0 * u)
            local back = smooth((u - 0.30) / 0.70)
            local a, b, c = world(OVER[1] + (sx - OVER[1]) * smooth(u), OVER[2] + (sy - OVER[2]) * back, z)
            put(ped, a, b, c, toward(s.h, A.h, 1.0 - math.exp(-B.dt * 25.0)))
            if not s.wing then rim(side_in(), s.x, s.y, s.z, easy and s.face or s.h, true) end
            body(ped, 0.44, 1.0, smooth((u - 0.35) / 0.65), 0.35 * smooth(u), 1.0)
            return
        end
        t = t - DROP
        if not s.seated then
            if easy and not s.wing and t < 0.08 then                           -- the soft end of his way
                local at = sits.mk2.at
                local a, b, c = world(seat[1] + at[1], seat[2] + at[2], seat[3] + at[3])
                put(ped, a, b, c, A.h)
                rim(side_in(), s.x, s.y, s.z, s.face, true)
                body(ped, 0.44, 1.0, 1.0, 0.35, 1.0)
                return
            end
            s.seated = t
            if not B.real(car) then finish(ped, "the car is gone"); return end
            solid(ped, true)
            if first("seat") then game("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, car, -1) end
            if first("engine") then game("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", car, true, true, false) end
            if easy then hand_over(0.42); sit_down(ped); return end
            body(ped, 0.44, 1.0, 1.0, 0.35, 1.0)
            return
        end
        t = t - s.seated
        if not s.checked then
            if not took_him(ped) then return end
        end
        if t > 0.10 and s.opened then close(car) end
        if easy then if not s.wing then local at = sits.mk2.at; local x, y, z = world(seat[1] + at[1], seat[2] + at[2], seat[3] + at[3]); rim(side_in(), x, y, z, A.h, t < 0.05) end sit_down(ped); if t >= 0.42 then s.after = nil settle = { t = 0.0, ped = ped, long = 0.40, legs = by_door() }; s.keep = true; finish(ped, "he sits") end return end
        if not s.wing then local x, y, z = world(seat[1], seat[2], seat[3]); rim(side_in(), x, y, z, A.h, t < 0.14) end
        if t < SIT then body(ped, 0.44, 1.0, 1.0, 0.35, 1.0 - smooth(t / SIT)) else finish(ped, "he sits") end
    end

    -- ===== out =====
    local TRY = { { -1.0, 0.0 }, { 1.0, 0.0 }, { 0.0, 1.0 }, { 0.0, -1.0 } }
    local function free_way(ped, dx, dy)
        -- so far that he comes down beside the hull, whichever way it is
        local far = 9.0
        if math.abs(dx) > 0.05 then far = math.min(far, (SIDE + 1.1) / math.abs(dx)) end
        if dy > 0.05 then far = math.min(far, (FRONT - RISE[2] + 1.1) / dy) elseif dy < -0.05 then far = math.min(far, (RISE[2] - BACK + 1.1) / -dy) end
        local ex, ey = RISE[1] + dx * far, RISE[2] + dy * far
        local ax, ay, az = world(RISE[1], RISE[2], 2.4)
        local bx, by, bz = world(ex + dx * 0.5, ey + dy * 0.5, 2.4)
        if ray(ped, ax, ay, az, bx, by, bz, 19) then return nil end
        bx, by, bz = world(ex, ey, 2.4)
        local _, _, gz = ray(ped, bx, by, bz, bx, by, bz - 6.0, 19)
        if not gz then return nil end
        local _, _, level = world(ex, ey, GROUND)
        if gz > level + 1.3 or gz < level - 2.5 then return nil end
        return ex, ey
    end
    local function start_out(ped, car, high)
        if not frame(car) then return "no position" end
        if dark() then return "the screen is dark" end
        if A.uz < 0.55 then return "it lies on its side" end
        if game("ENTITY::IS_ENTITY_IN_WATER", "h->b", car) == true then return "water" end
        local vx, vy, vz = speed_of(car)
        vx, vy, vz = vx or 0.0, vy or 0.0, vz or 0.0
        local speed = math.sqrt(vx * vx + vy * vy)
        if speed > C.FAST and not high then return "too fast, hold X / SPACE with it" end
        if by_door() and not high then                                         -- through the wing at the side, low
            local want = seat[1] > 0.1 and 1 or -1
            local lx, ly = vise.input.pad_axis("LX") or 0.0, vise.input.pad_axis("LY") or 0.0
            if vise.input.is_down("A") then lx = -1.0 elseif vise.input.is_down("D") then lx = 1.0 end
            if math.abs(lx) > 0.5 then
                local _, _, h = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
                local a = (h or A.h) - A.h
                local side = lx * math.cos(a) - ly * math.sin(a)
                if math.abs(side) > 0.4 then want = side < 0.0 and -1 or 1 end
            end
            local by_hand = hop and C.HOP ~= 0 and hop.ready()
            local sg, d, ex, ey
            if by_hand then sg, d, ex, ey = hop.land(car, want) end
            if not sg then by_hand = false; sg, d, ex, ey = door.land(car, want) end
            if not sg then return "no room at the doors" end
            DOOR = d
            s = { way = "out", wing = sg, gather = 1.0, across = door.across(sg), rise = door.edge(sg), mirror = false, ped = ped, car = car, time = 0.0, jump = 0.0, up = door.up, to = { ex, ey },
                vx = vx, vy = vy, vz = speed > 1.0 and vz or 0.0, h = A.h }
            if by_hand then hop.start_out(s) end
            B.busy = "out"
            open(car)
            log(string.format("canopy: out by the %s wing at %.0f m/s, to %.1f right, %.1f ahead", sg < 0 and "left" or "right", speed, ex, ey))
            return nil
        end
        local up = high and C.HIGH or easy and C.UP_SOFT or C.UP
        local x, y, z = world(RISE[1], RISE[2], 1.9)
        local _, _, roof = ray(ped, x, y, z, x, y, z + up + 1.2, 17)
        if roof then up = roof - z - 1.0 + (1.9 - RISE[3]) end
        if up < (easy and not high and math.min(1.1, C.UP_SOFT - 0.1) or 1.1) then return "a ceiling" end
        -- where the stick points, seen from the camera
        local lx, ly = vise.input.pad_axis("LX") or 0.0, vise.input.pad_axis("LY") or 0.0
        if vise.input.is_down("A") then lx = -1.0 elseif vise.input.is_down("D") then lx = 1.0 end
        if vise.input.is_down("W") then ly = 1.0 elseif vise.input.is_down("S") then ly = -1.0 end
        local ex, ey
        local l = math.sqrt(lx * lx + ly * ly)
        if high and by_door() then ex, ey = RISE[1] + (RISE[1] < 0.0 and -3.0 or 3.0), RISE[2] + 1.0      -- out of his own wing, to that side
            DOOR = RISE[1] < 0.0 and (B.kind.door or 0) or B.kind.door_right or 0
        elseif high then ex, ey = RISE[1], RISE[2] + 2.0                            -- on ahead, with the car's own speed
        else
            if l > 0.4 then
                local _, _, h = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
                local a = (h or A.h) - A.h
                ex, ey = free_way(ped, (lx * math.cos(a) - ly * math.sin(a)) / l, (lx * math.sin(a) + ly * math.cos(a)) / l)
            end
            for i = 1, 4 do if not ex then ex, ey = free_way(ped, TRY[i][1], TRY[i][2]) end end
            if not ex then return "no room beside it" end
            if ey < RISE[2] - 1.0 and not roof then up = up + 1.0 end           -- backwards: over the gun and the fins
        end
        s = { way = "out", ped = ped, car = car, time = 0.0, jump = 0.0, high = high, up = up, to = { ex, ey }, vx = vx, vy = vy, vz = speed > 1.0 and vz or 0.0, h = A.h }
        B.busy = "out"
        open(car)
        log(string.format("canopy: out at %.0f m/s, %.1f m up, %s", speed, up, high and "for the glide" or string.format("to %.1f right, %.1f ahead", ex, ey)))
        return nil
    end
    -- from one seat to the other. v: 0 = in his own, 1 = in the other one
    slide = function(ped, v)
        s.mirror = s.wing > 0 and v > 0.5
        root.pos.z = 0.0
        face(ped, A.h)
        place(ped, world(seat[1] * (1.0 - 2.0 * smooth(v)), seat[2], seat[3]))
        body(ped, 0.04, 1.0, 1.0, 0.75, 1.0)
    end
    local HOLD, WAIT = 0.26, 1.20
    local function step_out(ped, car)
        local PULL = easy and not s.high and not s.wing and C.FALL or PULL
        local t = s.time
        local RISE = s.rise or RISE
        local near = not s.wing and not s.high and not by_door() and (s.to[1] > 0.5 and 1 or -1) or nil
        if easy and not s.wing and not s.left then                             -- his hips come up out of the cushion while he folds up
            local o, k = s.off or { 0.0, 0.0, 0.0 }, 1.0 - soft((t + B.dt) / HOLD)
            sway(seat[1] + o[1] * k, seat[2] + o[2] * k, seat[3] + o[3] * k)
        end
        if t < HOLD then                                                       -- still in the seat: he folds up
            if not easy or s.wing then root.pos.z = 0.0 end
            body(ped, 0.04, 1.0, 1.0, s.wing and s.across > 0.0 and 0.75 or 0.35, easy and 1.0 or smooth(t / 0.24))
            return
        end
        if not s.left then
            local r = s.angle                                                    -- nil: nobody can read it, then the time has to do
            local clear = r == nil and t > 0.60 or r ~= nil and r >= 0.90 or r ~= nil and t > 0.70 and r >= 0.75
            if not clear and t < WAIT then body(ped, 0.04, 1.0, 1.0, s.wing and s.across > 0.0 and 0.75 or 0.35, 1.0); return end
            if not clear then                                                  -- never through a closed roof: he stays where he is
                pass = B.now + 4.0
                if s.wing then door.dead(car, DOOR) end
                log(string.format("canopy: THE ROOF STAYS SHUT (%.0f %% after %.2f s), so he stays in the car. The next press is the game's", r * 100.0, t))
                finish(ped, "he stays")
                return
            end
            s.left, s.level = t, { A.p, A.r }
            if easy and not s.high and not s.wing then rolls(car) end
            s.leave = not s.high and C.LEAVE or 0
            log(string.format("canopy: open %.0f %% when he springs, after %.2f s%s", (r or -1.0) * 100.0, t, s.high and ", X held" or ""))
            if s.roll then cam_on(ped, s.roll.x, s.roll.y, s.roll.z) else cam_on(ped, s.vx, s.vy, s.vz) end
            if leave and not s.high then leave.before(s, ped, car) end
            game("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)     -- out of the seat without the game's own way out: that one goes black
            if leave and not s.high then leave.tick(s, ped, car) end
            s.v = math.sqrt(2.0 * PULL * s.up)
            s.spring = (s.wing and 1.75 or by_door() and 1.45 or 2.0) * (RISE[3] - seat[3]) / s.v                          -- so long that he leaves the opening as fast as he then flies
        end
        t = t - s.left
        if s.wing then
            if t < s.across then solid(ped, false); slide(ped, t / s.across); return end
            t = t - s.across
            s.mirror = s.wing > 0
        end
        if not s.down then solid(ped, false) end                               -- once he is down the ground has to hold him
        root.pos.x, root.pos.y, root.pos.z = 0.0, 0.0, 0.0
        if s.roll then roll_on(car)
        elseif s.air == nil then                                               -- the car is a frame further when it is drawn, so he is put where it will be
            local vx, vy, vz = (s.high and speed_of or drift)(car)
            if vx then A.x, A.y, A.z = A.x + vx * B.dt, A.y + vy * B.dt, A.z + (s.vz ~= 0.0 and vz or 0.0) * B.dt end
        end
        if near and C.RIM > 0.0 and C.GRIP > 0.0 then                          -- one hand on the rim, then he pushes off
            if t < C.GRIP then
                local x, y, z = world(seat[1], seat[2], seat[3])
                x, y, z = put(ped, x, y, z, A.h)
                rim(near, x, y, z, easy and s.face or A.h, true)
                body(ped, 0.04, 1.0, 1.0, 0.35, 1.0)
                return
            end
            t = t - C.GRIP
        end
        local far = s.high and 1.0 or 0.0
        if t < s.spring then                                                   -- ahead first, clear of the barrel, then up. The car carries him
            local u = t / s.spring
            local wing = by_door()
            local kx, kz = wing and clamp((u - 0.50) / 0.50, 0.0, 1.0) ^ 1.5 or u, wing and 0.55 * u + 0.45 * u * u or u * u
            local from = s.wing and s.across > 0.0 and -seat[1] or seat[1]
            if s.wing then local v = clamp((u - 0.60) / 0.40, 0.0, 1.0); kz = 0.25 * u + 0.75 * u * u; kx = v * v * (3.0 - 2.0 * v) + 0.75 * (v * v * v - v * v) end      -- sideways he leaves it as fast as he then flies
            local x, y, z = world(from + (RISE[1] - from) * kx, seat[2] + (RISE[2] - seat[2]) * smooth(u / 0.80), seat[3] + (RISE[3] - seat[3]) * kz)
            x, y, z = put(ped, x, y, z, A.h)
            if near then rim(near, x, y, z, easy and s.face or A.h, not easy or u < 0.46) end
            body(ped, 0.04 + 0.12 * u, wing and 1.0 or 1.0 - far * smooth((u - 0.30) / 0.70), wing and 1.0 or 1.0 - smooth((u - 0.35) / 0.65), wing and 0.75 or 0.35 * (1.0 - smooth(u)), 1.0, far * smooth(u), 0.04 + 0.09 * u)
            return
        end
        if not s.air then                                                      -- from here on he flies by himself
            local x, y, z = world(RISE[1], RISE[2], RISE[3])
            local a, b, c = world(s.to[1], s.to[2], GROUND + FEET)
            local fall = math.max(0.3, z + s.up - c)
            s.last = s.v / PULL + math.sqrt(2.0 * fall / PULL)
            if s.roll then roll_out(1.25 * s.last, x, y); s.vx, s.vy, s.vz = 0.0, 0.0, 0.0 end
            s.lean = not s.high and math.abs(s.to[1]) > 2.0 and 0.30 or 0.0        -- to the side: a little ahead at once, clear of the barrel
            s.gx, s.gy = a - x, b - y                                           -- the way he goes by himself, on top of the car's speed
            s.v0 = s.v + math.max(0.0, s.vz)
            s.slip = by_door() and 1.5 * (RISE[1] - seat[1]) / (0.50 * s.spring) / 5.0 or 0.0      -- he keeps the pace sideways, it runs out softly
            s.aim_x, s.aim_y = s.gx, s.gy
            if s.wing then                                                     -- that pace is a part of the way to where he lands
                s.lean = 0.0
                s.slip = 0.75 * (RISE[1] - (s.across > 0.0 and -seat[1] or seat[1])) / (0.40 * s.spring) / 5.0
                s.gx, s.gy = s.gx - math.cos(A.h) * s.slip, s.gy - math.sin(A.h) * s.slip
            end
            s.air = t - s.spring - B.dt
            s.freed = easy and not s.high and s.vx ^ 2 + s.vy ^ 2 > 0.04         -- from now on he goes by himself, and the car's speed is his
            s.bx, s.by = x - s.vx * (s.air + B.dt), y - s.vy * (s.air + B.dt)      -- where he left the opening, a little while ago
            s.px, s.py = s.bx + s.vx * s.air, s.by + s.vy * s.air
            s.pz = z + s.v0 * s.air - 0.5 * PULL * s.air * s.air
            s.v = s.v0 - PULL * s.air
            s.aim = math.sqrt(s.aim_x ^ 2 + s.aim_y ^ 2) > 0.5 and not s.high and math.atan2(-s.aim_x, s.aim_y) or A.h
            if s.high and C.BRAKE > 0.0 and s.vx ^ 2 + s.vy ^ 2 > 9.0 then roll = { car = car, t = -0.25, way = 0.0 } end
        end
        s.flies = not s.down
        local ox, oy, oz = s.px, s.py, s.pz                                     -- where he was
        if s.roll then                                                         -- what is left of the car's speed carries all of his way on
            local r = s.roll
            if r.on then s.bx, s.by, s.px, s.py, s.pz = s.bx + r.sx, s.by + r.sy, s.px + r.sx, s.py + r.sy, s.down and s.pz or s.pz + r.sz end
            r.on = true
        end
        if not s.down then
            local dt = B.dt
            local z = s.pz + s.v * dt - 0.5 * PULL * dt * dt
            s.v, s.air = s.v - PULL * dt, s.air + dt
            local w = s.air / s.last
            local e = w < 1.0 and w * w * (2.0 - w) or w                         -- he drifts off gently, then keeps his pace
            if s.high and s.v < 0.0 and s.vx ^ 2 + s.vy ^ 2 > 9.0 and not (vise.input.is_down(C.GLIDE_KEY) or vise.input.pad_is_down(C.GLIDE_PAD)) then
                s.brake = (s.brake or 0.0) + dt                                 -- he let go: the cape brakes him on the way down
                local k = math.exp(-3.0 * smooth(s.brake / 0.3) * dt)
                local cx, cy = s.vx * k, s.vy * k
                s.bx, s.by, s.vx, s.vy = s.bx + (s.vx - cx) * s.air, s.by + (s.vy - cy) * s.air, cx, cy
            end
            local ahead = s.lean * (1.0 - math.exp(-s.air * 9.0))
            local x, y = s.bx + s.vx * s.air + s.gx * e - math.sin(A.h) * ahead, s.by + s.vy * s.air + s.gy * e + math.cos(A.h) * ahead
            if s.slip ~= 0.0 then
                local side = s.slip * (1.0 - math.exp(-s.air * 5.0))
                x, y = x + math.cos(A.h) * side, y + math.sin(A.h) * side
            end
            if s.stop then x, y = s.px, s.py end
            if s.opened and s.air > 0.22 then close(car) end
            local l = math.sqrt((x - ox) ^ 2 + (y - oy) ^ 2)
            if l > 0.005 and ray(ped, ox, oy, oz, x + (x - ox) / l * 0.4, y + (y - oy) / l * 0.4, z, 17) then      -- a wall: straight down from here
                x, y, s.stop, l = ox, oy, true, 0.0
                if s.roll then s.px, s.py, s.roll.x, s.roll.y = ox, oy, 0.0, 0.0 end
            end
            s.ax, s.ay = (x - ox) / dt, (y - oy) / dt                       -- how fast he really goes
            local _, _, ground = ray(ped, x, y, math.max(z, s.pz) + 0.2, x, y, z - 40.0, 17)
            local high = ground and z - FEET - ground or 40.0
            -- X / SPACE: he falls and has room, now the glide may have him. It wants 2 m; here less, so that never both of them move him
            if s.v < -0.8 and high > 1.6 and (vise.input.is_down(C.GLIDE_KEY) or vise.input.pad_is_down(C.GLIDE_PAD)) then
                solid(ped, true)
                game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, s.ax, s.ay, s.v)      -- from here his own speed carries him
                give(ped)
                finish(ped, string.format("over to the glide at %.0f m, %.0f m/s ahead, %.1f m/s down", high, math.sqrt(s.ax ^ 2 + s.ay ^ 2), -s.v))
                return
            end
            local turn = toward(s.h, s.aim, 1.0 - math.exp(-dt * 9.0 * smooth(s.air / 0.15)))
            local to = z                                                       -- in the frame in which he lands his hips go on falling, only he himself is on the ground
            if s.v < 0.0 and high < math.max(0.04, -s.v * dt * 0.6) then
                s.down, s.landed, z = 0.0, s.time, ground + FEET + 0.02
                if not easy or s.high then to = z end
                if easy and not s.high then s.floor, s.feet = z, { k = 1.0, z = ground + 0.095, was = s.soles } end
                game("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, true, true)       -- the game forgets the fall it was counting
                if leave then leave.over(s, ped) end
                solid(ped, true)
                log(string.format("canopy: lands after %.2f s", s.time))
            end
            s.px, s.py, s.pz = x, y, z
            local rx, ry, rz = put(ped, x, y, to, turn)
            if s.freed then s.freed = false; follow.push(s.vx * A.rx + s.vy * A.ry, s.vx * A.fx + s.vy * A.fy, s.vx * A.ux + s.vy * A.uy) end
            if s.floor then path.hand(0.26) end                                 -- the knees take the fall: from this speed into the crouch in one curve
            if near then rim(near, rx, ry, rz, easy and not s.high and s.face or s.h, false) end      -- let go softly
            local led, deep = s.after, root.pos.z
            if s.feet then s.after = function() if led then led() end reach(1.0, rz + deep - ground - 0.095 - sole(rz + deep - ground - 0.095)) feet(rx, ry, rz + deep, s.face) end
            elseif easy and not s.high and s.v < 0.0 and high < 2.0 then       -- his legs reach for the ground
                local soon = (math.sqrt(s.v * s.v + 2.0 * PULL * math.max(0.0, high)) + s.v) / PULL
                local k = soft((0.27 - soon) / 0.25)
                if k > 0.0 then s.after = function() if led then led() end reach(k, rz - ground - 0.095 - sole(rz - ground - 0.095)) end end
            end
            -- the clip runs as it was recorded: up to its highest point, and so that he is down when it is
            local left = (s.v + math.sqrt(math.max(0.0, s.v * s.v + 2.0 * PULL * math.max(0.0, math.min(high, 20.0))))) / PULL
            local c = math.min(0.16 + 0.40 * clamp(s.air * PULL / s.v0, 0.0, 1.0), 1.10)
            if s.v < 0.0 then c = math.max(c, 1.10 - left) end
            s.c = math.min(math.max(s.c or 0.16, c), (s.c or 0.16) + dt * (s.wing and 1.60 or easy and 0.25 + 1.10 * smooth(s.air / 0.20) or 1.35))  -- never faster than a third over that
            local top = clamp(s.air * PULL / s.v0, 0.0, 1.0)
            if s.wing then s.gather = 1.0 - smooth((s.air - 0.10) / 0.30) end        -- clear of the wing: the cape is free again
            local far_ = s.high and 1.0 - smooth((0.55 - left) / 0.35) * (s.v < 0.0 and 1.0 or 0.0) or 0.0
            local still = s.slip ~= 0.0 and 1.0 - smooth((s.air - 0.02) / 0.14) or 0.0      -- small until he is past the wing
            local legs = still
            if easy and not s.high and not s.wing then local a, b = inside(rx, ry, rz); legs = 0.45 * smooth(s.air / 0.30) * (1.0 - smooth((away_from_hull(a, b) - 0.05) / 0.75)) end      -- his feet clear the hull
            body(ped, s.down and 1.10 or s.c, s.high and still or 1.0 - smooth(s.air / 0.28), legs, 0.75 * still, 1.0, far_, 0.13 + 0.12 * smooth(top))
            if easy and not s.high and not s.down and s.v < 0.0 and high < 1.5 then feet_seen(rx, ry, rz, s.face) end
            return
        end
        -- down: low, and up again into his own stand
        s.down = s.down + B.dt
        local c = math.min(1.36, 1.10 + s.down * 0.95)
        root.pos.z = select(3, M.hips(leap, c))
        if easy and not s.high then                                            -- what is left of the fall goes into his knees, his feet stay where they are
            local low = root.pos.z
            root.pos.z = 0.0
            local on_ = s.stop and 0.0 or 0.045 * (1.0 - math.exp(-s.down / 0.045))      -- his weight carries him on over his feet
            local x, y, z, h = put(ped, s.px + clamp(s.ax or 0.0, -4.0, 4.0) * on_, s.py + clamp(s.ay or 0.0, -4.0, 4.0) * on_, s.pz + low, s.aim)
            local deep = root.pos.z
            s.after = function() feet(x, y, z + deep, h) end
            body(ped, c, 0.0, 0.0, 0.0, 1.0 - soft((s.down - 0.26) / 0.56))
            if s.down > 0.82 then s.after = nil; finish(ped, "he stands") end
            return
        end
        if s.down < 0.25 then                                                  -- his weight carries him on a little
            local k = 0.05 * (1.0 - math.exp(-s.down / 0.05))
            local vx, vy = s.ax or 0.0, s.ay or 0.0
            local v = math.sqrt(vx * vx + vy * vy)
            if v > 4.0 then vx, vy = vx * 4.0 / v, vy * 4.0 / v end
            if s.stop then k = 0.0 end
            place(ped, s.px + vx * k, s.py + vy * k, s.pz)
        end
        body(ped, c, 0.0, 0.0, 0.0, 1.0 - smooth((s.down - 0.24) / 0.46))
        if s.down > 0.70 then finish(ped, "he stands") end
    end

    -- ===== the side opening of the second car: batmobile_door.luau knows where it is =====
    do
        local H = { game = game, first = first, seat = seat, world = world, ray = ray }
        local fine, m = pcall(function() return require("batmobile_door").new(B, H) end)
        if fine and m then door = m else log("canopy: no side door: " .. string.sub(tostring(m), 1, 90)) end
    end
    do
        local fine, m = pcall(function() return require("batmobile_leave").new({ game = game, first = first, real = B.real, log = log }) end)
        if fine and m then leave = m else log("canopy: no batmobile_leave: " .. string.sub(tostring(m), 1, 90)) end
    end
    -- the way with one hand on its edge: batmobile_hop.luau does it
    do
        local K = { moves = M, smooth = smooth, clamp = clamp, A = A, seat = seat, root = root, rows = rows, world = world, ray = ray, log = log, there = B.there, door = door,
            place = place, face = face, solid = solid, close = close, finish = finish, real = B.real, pose = pose, speed = drift,
            dt = function() return B.dt end, ground = function() return GROUND end }
        function K.cam(ped) if not cam.on and not s.led then s.led = true; cam_on(ped, 0.0, 0.0, 0.0, easy and 1.3 or 1.0) end end
        function K.stays(ped, why) pass = B.now + 4.0; door.dead(s.car, DOOR); s.after = nil; finish(ped, "he stays"); log("canopy: " .. why) end
        function K.sit(ped, car)
            if not B.real(car) then s.lost = "the car is gone"; return false end
            solid(ped, true)
            if first("seat") then game("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, car, -1) end
            if first("engine") then game("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", car, true, true, false) end
            return true
        end
        K.wants = wants
        function K.took(ped) return s.checked or took_him(ped) end
        function K.leaves(ped, line)
            s.left, s.level = s.time, { A.p, A.r }
            s.leave = C.LEAVE
            log(line)
            if easy and rolls(s.car) then cam_on(ped, s.roll.x, s.roll.y, s.roll.z) else cam_on(ped, s.vx, s.vy, s.vz) end
            if leave then leave.before(s, ped, s.car) end
            game("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
            if leave then leave.tick(s, ped, s.car) end
        end
        function K.lands(ped)
            s.landed = s.time
            game("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, true, true)
            if leave then leave.over(s, ped) end
            solid(ped, true)
            log(string.format("canopy: lands after %.2f s", s.time))
        end
        function K.stick()
            local lx, ly = vise.input.pad_axis("LX") or 0.0, vise.input.pad_axis("LY") or 0.0
            return lx * lx + ly * ly > 0.16 or vise.input.is_down("W") == true or vise.input.is_down("A") == true or vise.input.is_down("S") == true or vise.input.is_down("D") == true
        end
        function K.legs(ped, w) if door then low.w = w; hold_legs(ped, door.legs) end end      -- his legs go on lying forward, without a gap
        K.put, K.sway, K.hand, K.sits, K.feet, K.plant, K.unlean, K.relean, K.roll_on, K.roll_out = put, sway, hand_over, sit_down, feet, plant, unlean, relean, roll_on, roll_out
        function K.settle(ped) settle = { t = 0.0, ped = ped, long = 0.40, legs = true }; s.keep = true end
        if door and easy then
            local fine, m = pcall(function() return require("batmobile_vault").new(K) end)
            if fine and m then hop = m else easy = false; log("canopy: no vault, so he hops as before: " .. string.sub(tostring(m), 1, 90)) end
        end
        if door and not hop then
            local fine, m = pcall(function() return require("batmobile_hop").new(K) end)
            if fine and m then hop = m else log("canopy: no hop, so he leaps as before: " .. string.sub(tostring(m), 1, 90)) end
        end
    end
    -- The legs in the low seat: batmobile_legs.luau holds them, with a weight of its own. Without that file they are held here, as before
    local others, legs_soft = false, 0.25
    if vise.events and vise.events.on then
        pcall(vise.events.on, "batmobile:legs_here", function() others = true end)
        pcall(vise.events.emit, "batmobile:legs_who", { on = true })
    end
    local function legs_on()
        if not others then return false end
        pcall(vise.events.emit, "batmobile:legs", { on = true, soft = legs_soft })
        return true
    end
    -- He sits and drives already: his upper body goes over into the game's own seat
    local function settling()
        local e = settle
        if s or not B.there(e.ped) or not B.car then settle = nil; if not s then tell(0.0); pcall(vise.anim.pose.clear_all) end return end
        e.t = e.t + B.dt
        if e.legs then
            legs_soft = 0.0
            if not legs_on() then settle = nil; tell(0.0); low.w = 1.0; pcall(vise.anim.pose.clear_all); hold_legs(e.ped, door.legs); return end
        end
        local w = 1.0 - soft((e.t - 0.03) / e.long)
        if w <= 0.02 then settle = nil; tell(0.0); pcall(vise.anim.pose.clear_all) else send(e.ped, w) end
    end
    by_door = function() return door ~= nil and B.kind ~= nil and B.kind.exit == "door" end
    -- The grapple (G, D-pad left twice), or a strike (X / R) once he is down: that is the Batman script's, so he is let go at once
    local left_down, left_at, hit_down, line_at, hit_at = false, -9.0, false, -9.0, -9.0
    -- while the menu is open (it says so every second) the D-pad is not for the grapple
    local menu_open = nil
    if vise.events and vise.events.on then
        pcall(vise.events.on, "batman:menu", function(p) menu_open = type(p) == "table" and p.open == true and vise.time.clock() or nil end)
    end
    -- D-pad left held and then Y: that calls the car. So this Y is nobody's here, not even when D-pad left is let go first
    local lead_at, lead_y = -9.0, false
    if vise.events and vise.events.on then pcall(vise.events.on, "batman:lead", function(p) if type(p) == "table" and p.on == true then lead_at = vise.time.clock() end end) end
    local function buttons()
        local left, hits = vise.input.pad_is_down("DPAD_LEFT") == true and not (menu_open and vise.time.clock() - menu_open < 2.5), vise.input.pad_is_down("X") == true or vise.input.is_down("R") == true
        if vise.input.just_pressed("G") == true or left and not left_down and B.now - left_at < 0.45 then line_at = B.now end
        if left and not left_down then left_at = B.now end
        if hits and not hit_down then hit_at = B.now end
        left_down, hit_down = left, hits
    end
    local function wants_else()
        if B.now - line_at < 0.5 and (s.air or s.way == "in" and (s.hop and s.c > 0.17 and s.c < 0.36 or not s.hop and s.time > (easy and 0.28 or PUSH) and s.time < PUSH + s.fly + SOFT * 0.5)) then return true end
        return s.down ~= nil and B.now - hit_at < 0.7                            -- the Batman script keeps a press that long, too
    end
    -- ===== every frame =====
    local function off(why)
        -- the main script says this a frame after each way out, too: then the camera is still on its way to him, and the empty car has to go on braking
        if why ~= "he left the car" or s then cam_off(); fade_step(true); roll, B.tail = nil, nil end
        if settle then settle = nil; tell(0.0); pcall(vise.anim.pose.clear_all) end
        if not s then return end
        local ped, car = s.ped, s.car
        local stands = B.real(car) ~= nil                                       -- the handle can outlive the car
        if B.there(ped) then
            -- between the hull's walls he can't be left alone: then he sits down at once. Not if the game took him somewhere else
            if stands and why ~= "the game took him somewhere else" and s.way == "in" and not s.seated and (s.hop and s.c > 0.42 or not s.hop and s.time > PUSH + s.fly + SOFT * 0.5) and first("seat") then game("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, car, -1) end
            if leave then leave.over(s, ped) end
            upright(ped)
            solid(ped, true)
            let_go_of_body(ped)
        end
        if s.opened and stands then close(car, true) end
        let_car()
        B.driving = false
        measured_line()
        log("canopy: " .. s.way .. " broken off after " .. string.format("%.2f", s.time) .. " s: " .. tostring(why))
        s, B.busy = nil, nil
    end
    local ready = false
    local function moves()
        measure()
        if not ready then                                                      -- a piece in every frame. The roof only needs the first two, the door the others
            ready = M.more(1500)
            if not ready and not (M.done("leap") and M.done("shot")) then return end
        end         -- his moves, unpacked over the first frames near the car
        local pad = vise.input.pad_is_down(C.PAD) == true
        local lead = vise.time.clock() - lead_at < 0.10 or vise.input.pad_is_down("DPAD_LEFT") == true
        if pad and lead then lead_y = true elseif not pad then lead_y = false end
        if lead_y then was_pad = true end
        if (lead or lead_y) and (B.near or B.car) then B.hold(ENTER); B.hold(EXIT) end      -- and the game doesn't take it for getting in or out either
        local press = vise.input.just_pressed(C.KEY) == true or pad and not was_pad
        if B.now - seen > 0.3 or B.paused then press = false end                 -- held since before he came near, or pressed in the menu
        seen, was_pad = B.now, pad
        if B.paused then return end
        buttons()
        local ped = B.ped
        if s then
            if ped ~= s.ped or not B.there(ped) or not B.there(s.car) then off("the car or he is gone"); return end
            if game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) == true then off("he died"); return end
            if s.x and not s.seated then                                       -- the game put him somewhere else: a mission, a loaded save
                local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
                if x and (x - s.x) ^ 2 + (y - s.y) ^ 2 + (z - s.z) ^ 2 > 25.0 + (s.vx and (s.vx ^ 2 + s.vy ^ 2) * 0.02 or 0.0) then off("the game took him somewhere else"); return end
            end
            B.hold(ENTER); B.hold(EXIT)
            if s.kept == nil then s.kept = B.keep(s.car, s.way) end               -- in the first tick of each way
            s.time, s.real = s.time + B.dt, (s.real or 0.0) + B.dt
            if s.wing and s.real > 5.0 then off("it took too long"); return end
            if not (s.way == "out" and (s.air or s.roll and s.roll.t)) and not frame(s.car) then off("no position"); return end
            watch()
            s.wants = wants
            pcall(measured, ped)
            pcall(handed, ped)
            if leave and s.way == "out" and s.left and not s.down and not s.high then leave.tick(s, ped, s.car) end
            lead_open(s.car)
            if easy and not s.begun then                                       -- a few steps on foot, then two ticks in which he is only looked at
                if s.kept ~= nil and s.walk and walks(ped) then s.time = 0.0; return end
                if not begin(ped, s.way == "in" and 0.34 or 0.36) then s.time = 0.0; return end
                if s.sent then s.sent = nil; game("TASK::CLEAR_PED_TASKS", "h,b,b->", ped, true, false) end
                if s.plan then s.plan() end
                s.time = 0.0
            end
            if wants_else() then
                if leave then leave.over(s, ped) end
                upright(ped)
                solid(ped, true)
                if s.air and s.ax and not s.down then game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, s.ax, s.ay, s.v); give(ped) end
                finish(ped, "let go for the grapple or a strike")
                return
            end
            if s.dead and s.wing then door.dead(s.car, DOOR) end
            if s.hop then if s.way == "in" then hop.step_in(s, ped, s.car) else hop.step_out(s, ped, s.car) end
            elseif s.way == "in" then step_in(ped, s.car) else step_out(ped, s.car) end
            if s and s.lost then off(s.lost) end
            return
        end
        if not B.there(ped) then return end
        if leave then leave.start(ped) end
        if B.driving and B.car then
            if settle then
            elseif by_door() and easy and legs_on() then low.w = 0.0
            elseif by_door() and (ready or M.done("leap") and M.done("shot")) then hold_legs(ped, door.legs) else low.w = 0.0 end
            -- where he sits: measured once, for the way in
            if not seat.fresh then
                sat = sat + B.dt
                if sat > 1.5 and frame(B.car) then
                    seat.fresh = true
                    local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
                    if x then
                        local a, b, c = inside(x, y, z)
                        local d = B.kind and B.kind.seat or { 0.0, 1.06, 0.40 }
                        local fine = math.abs(a - d[1]) < 0.45 and math.abs(b - d[2]) < 0.6 and math.abs(c - d[3]) < 0.6
                        log(string.format("canopy: he sits at %.2f %.2f %.2f in the car%s", a, b, c, fine and "" or ": that can't be, so the seat's own place is used"))
                        if fine then seat[1], seat[2], seat[3], seat.known = a, b, c, true; vise.storage.set(seat_key, string.format("%.3f %.3f %.3f", a, b, c)) end
                    end
                end
            end
            if B.now < pass or not on("roof.on") then return end
            B.hold(EXIT)
            if press then
                local up = on("eject.on") and (vise.input.is_down(C.GLIDE_KEY) == true or vise.input.pad_is_down(C.GLIDE_PAD) == true)
                local why
                why = start_out(ped, B.car, up)
                if why then
                    log("canopy: not out, " .. why)
                    if string.sub(why, 1, 8) ~= "too fast" then pass = B.now + 3.0; log("canopy: the next press is the game's") end
                end
            end
            return
        end
        sat, low.w, legs_soft = 0.0, 0.0, 0.25
        if B.car or not B.near or B.fight or B.now < pass or not on("roof.on") then able = false; return end
        look = look - B.dt
        if look <= 0.0 then                                                    -- four times a second is enough for that
            look = 0.25
            able = false
            if B.dist < C.RANGE + 4.0 and frame(B.near) then
                local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
                if x then
                    local a, b, c = inside(x, y, z)
                    if away_from_hull(a, b) < C.RANGE and c > -1.6 and c < 3.0 then
                        local why = other_car(ped, x, y, z, away_from_hull(a, b)) and "another car is closer" or may_enter(ped, B.near)
                        if why ~= why_not then why_not = why; if why then log("canopy: the game does it, " .. why) end end
                        able = why == nil
                    end
                end
            end
        end
        if not able then return end
        B.hold(ENTER)
        if press and frame(B.near) then
            if B.now - line_at < 1.8 then log("canopy: not in, he is on the grapple"); return end      -- its press is kept for up to 0.8 s, so it can still be on its way
            local why = start_in(ped, B.near)
            if why then pass = B.now + 3.0; able = false; log("canopy: not in, " .. why .. ": the next press is the game's") end
        end
    end
    -- One frame took longer: the way he goes is counted on in even steps, the rest of the time is made up over the next frames. Or he would stand for a moment and then jump
    local usual, owed = nil, 0.0
    local function even(raw)
        if not easy or C.EVEN == 0 or not s or s.walk or (s.high or s.way ~= "out") and (s.vx or 0.0) ^ 2 + (s.vy or 0.0) ^ 2 > 0.25 then usual, owed = nil, 0.0; return raw end
        if not usual then usual = raw; return raw end
        usual = usual + (math.min(raw, usual * 1.5) - usual) * 0.08
        owed = owed + raw - usual
        local more = clamp(owed * 0.22, -0.4 * usual, 1.0 * usual)
        owed = owed - more
        return usual + more
    end
    -- The car rolls while he gets out: the picture is ours from the press on, not only from the leave. The game's own camera keeps moving behind a rolling car, and it jumped by
    -- half a metre while he was still in the seat. So it is followed softly, and the car carries the picture on
    local function ride_on(ped)
        if easy and s and s.way == "out" and not s.high and s.begun and not s.left and not s.rode and A.car == s.car then
            s.rode = true
            local vx, vy, vz = speed_of(s.car)
            if vx and vx * vx + vy * vy + vz * vz > ROLLS * ROLLS and not cam.on then
                cam_on(ped, vx, vy, vz)
                if cam.on then cam.ride = { x = vx, y = vy, z = vz }; beside(s.car, cam.ride); cam.fx, cam.fy, cam.fz = cam.ride.ax, cam.ride.ay, cam.ride.az end
            end
            return
        end
        if not cam.ride or not s then return end
        local x, y, z = A.x, A.y, A.z
        if not s.left then x, y, z = beside(s.car, cam.ride) end
        local gx, gy, gz = x - cam.fx, y - cam.fy, z - cam.fz
        cam.fx, cam.fy, cam.fz = x, y, z
        return gx, gy, gz, x - A.x, y - A.y, z - A.z
    end
    local function step()
        local raw = B.dt
        B.raw, B.dt = raw, even(raw)
        B.rule = usual
        fade_step(false)
        local led = cam.on
        if led and B.there(B.ped) then cam_read(B.ped) end
        moves()
        local ped = B.ped
        if cam.on then                                                           -- a cutscene, a loading screen, a long stop: the picture is the game's
            local shows = first("cam_shows") and game("CAMERA::IS_CAM_RENDERING", "i32->b", cam.id) == true
            local gone = cam.seen and not shows
            if shows then cam.seen = true
            elseif gone and cam.wx then                                          -- really another one, somewhere else?
                local x, y, z = game("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
                cam.lost = x ~= nil and (x - cam.wx) ^ 2 + (y - cam.wy) ^ 2 + (z - cam.wz) ^ 2 > 36.0
            end
            if gone or dark() or B.now - cam.at > 0.3 then cam_off() end
            cam.at = B.now
        end
        if cam.on and led and B.there(ped) then
            local gx, gy, gz, ax, ay, az = ride_on(ped)
            if s and s.left and s.x then cam_step(ped, s.x, s.y, s.z, gx, gy, gz)
            elseif gx and eye.hx then cam.nx = nil; cam_step(ped, eye.hx + ax, eye.hy + ay, eye.hz + az, gx, gy, gz); cam.nx = nil      -- he sits in it: where the car will be, he is
            else cam_step(ped) end
        elseif B.there(ped) then ride_on(ped)
        end
        if roll and not B.paused then roll_step() end
        if settle and not B.paused then settling() end
        B.dt = raw
        B.tail = (cam.on or fading ~= nil or roll ~= nil or settle ~= nil) or nil                                  -- then the main script calls this part though he is far from the car
    end
    return { step = step, off = off }
end
return P
