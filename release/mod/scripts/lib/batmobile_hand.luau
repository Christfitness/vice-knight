-- One hand exactly on a place of the car, also on a slope or while the car rolls a little. batmobile_canopy.luau uses it. It belongs in scripts\lib.
-- It takes the joints as they are in this frame, works out where the shoulder is, and bends that one arm so far that the palm lies on the edge.

local P = {}
local sqrt, abs, max, min = math.sqrt, math.abs, math.max, math.min
-- from the hips up to the hand: each joint's place in the one before, in metres
local UP = { { "skel_spine_root", 0.0, 0.0, 0.0 }, { "skel_spine0", 0.00275, -0.01158, 0.0 }, { "skel_spine1", 0.0594, 0.0, 0.0 }, { "skel_spine2", 0.06224, 0.0, 0.0 },
    { "skel_spine3", 0.06776, 0.0, 0.0 }, { "skel_spine4", 0.08058, 0.0, 0.0 }, { "skel_spine5", 0.09919, 0.0, 0.0 }, { "skel_spine6", 0.11101, 0.0, 0.0 } }
local COLLAR, SHOULDER, ELBOW, WRIST = { -0.03846, 0.06299, 0.02348 }, 0.16611, 0.29952, 0.25879
-- the hand's own axes: along the fingers, out of the palm, the middle of the palm. For the left one; the right one has z the other way round
local FINGERS, PALM, MIDDLE = { 0.9002, 0.3846, -0.2044 }, { 0.2079, 0.0329, 0.9776 }, { 0.0721, 0.0296, 0.0062 }

local function mul(a, b, c, d, x, y, z, w)
    return d * x + a * w + b * z - c * y, d * y - a * z + b * w + c * x, d * z + a * y - b * x + c * w, d * w - a * x - b * y - c * z
end
local function turn(a, b, c, d, x, y, z)
    local u, v, w = 2.0 * (b * z - c * y), 2.0 * (c * x - a * z), 2.0 * (a * y - b * x)
    return x + d * u + b * w - c * v, y + d * v + c * u - a * w, z + d * w + a * v - b * u
end
local function unit(x, y, z) local n = sqrt(x * x + y * y + z * z); if n < 1e-9 then return 0.0, 0.0, 0.0, 0.0 end return x / n, y / n, z / n, n end
-- the shortest turn that brings one direction to another
local function onto(ax, ay, az, bx, by, bz)
    local x, y, z, w = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx, 1.0 + ax * bx + ay * by + az * bz
    local n = sqrt(x * x + y * y + z * z + w * w)
    if n < 1e-6 then return 0.0, 0.0, 0.0, 1.0 end
    return x / n, y / n, z / n, w / n
end
-- the turn that brings two directions at once to two others (both pairs at right angles)
local function frame(ax, ay, az, bx, by, bz, fx, fy, fz, gx, gy, gz)
    local a, b, c, d = onto(ax, ay, az, fx, fy, fz)
    local ux, uy, uz = turn(a, b, c, d, bx, by, bz)
    local cx, cy, cz = uy * gz - uz * gy, uz * gx - ux * gz, ux * gy - uy * gx
    local s, co = cx * fx + cy * fy + cz * fz, ux * gx + uy * gy + uz * gz
    local h = math.atan2(s, co) * 0.5
    local k = math.sin(h)
    return mul(fx * k, fy * k, fz * k, math.cos(h), a, b, c, d)
end
local function mix(q, x, y, z, w, k)
    local g = q.x * x + q.y * y + q.z * z + q.w * w < 0.0 and -k or k
    x, y, z, w = q.x * (1.0 - k) + x * g, q.y * (1.0 - k) + y * g, q.z * (1.0 - k) + z * g, q.w * (1.0 - k) + w * g
    local n = 1.0 / sqrt(x * x + y * y + z * z + w * w)
    q.x, q.y, q.z, q.w = x * n, y * n, z * n, w * n
end
-- Everything in his own directions: to his right, ahead, up, seen from the joint of his hips. rows: his joints in this frame. left: which hand. tx, ty, tz: where the palm
-- has to lie. fx..: where the fingers point. ux..: straight up out of the surface. k: how much of it (0 to 1).
-- Back: how far the palm is beside the place (only what the arm's length doesn't reach), and how far away the shoulder is
function P.hold(rows, left, tx, ty, tz, fx, fy, fz, ux, uy, uz, k)
    local side, z_ = left and "skel_l_" or "skel_r_", left and 1.0 or -1.0
    local up, fore, hand = rows[side .. "upperarm"], rows[side .. "forearm"], rows[side .. "hand"]
    local collar = rows[side .. "clavicle"]
    if not (up and fore and hand and collar) then return nil end
    local a, b, c, d, x, y, z = 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0
    for i = 1, #UP do
        local j = UP[i]
        local ox, oy, oz = turn(a, b, c, d, j[2], j[3], j[4])
        x, y, z = x + ox, y + oy, z + oz
        local r = rows[j[1]]
        if r then local q = r.rot; a, b, c, d = mul(a, b, c, d, q.x, q.y, q.z, q.w) end
    end
    local ox, oy, oz = turn(a, b, c, d, COLLAR[1], COLLAR[2], COLLAR[3] * z_)
    x, y, z = x + ox, y + oy, z + oz
    local q = collar.rot
    a, b, c, d = mul(a, b, c, d, q.x, q.y, q.z, q.w)
    ox, oy, oz = turn(a, b, c, d, SHOULDER, 0.0, 0.0)
    x, y, z = x + ox, y + oy, z + oz                                           -- the shoulder
    -- the arm as it is now
    local q1, q2 = up.rot, fore.rot
    local e1, e2, e3, e4 = mul(a, b, c, d, q1.x, q1.y, q1.z, q1.w)
    local g1, g2, g3, g4 = mul(e1, e2, e3, e4, q2.x, q2.y, q2.z, q2.w)
    local kx, ky, kz = turn(e1, e2, e3, e4, ELBOW, 0.0, 0.0)
    local lx, ly, lz = turn(g1, g2, g3, g4, WRIST, 0.0, 0.0)
    -- the hand flat on it
    local n
    ux, uy, uz = unit(ux, uy, uz)
    local dot = fx * ux + fy * uy + fz * uz
    fx, fy, fz, n = unit(fx - ux * dot, fy - uy * dot, fz - uz * dot)
    if n < 1e-4 then return nil end
    local h1, h2, h3, h4 = frame(FINGERS[1], FINGERS[2], FINGERS[3] * z_, PALM[1], PALM[2], PALM[3] * z_, fx, fy, fz, -ux, -uy, -uz)
    local mx, my, mz = turn(h1, h2, h3, h4, MIDDLE[1], MIDDLE[2], MIDDLE[3] * z_)
    local dx, dy, dz, far = unit(tx - mx - x, ty - my - y, tz - mz - z)          -- from the shoulder to where the wrist has to be
    if far < 1e-4 then return nil end
    local reach = max(abs(ELBOW - WRIST) + 0.03, min(far, (ELBOW + WRIST) * 0.999))
    -- the elbow stays on the side where it is
    local s = kx * dx + ky * dy + kz * dz
    local px, py, pz, pn = unit(kx - dx * s, ky - dy * s, kz - dz * s)
    if pn < 1e-3 then px, py, pz = unit(-dx * dz, -dy * dz, 1.0 - dz * dz) end
    local along = (ELBOW * ELBOW - WRIST * WRIST + reach * reach) / (2.0 * reach)
    local out = sqrt(max(0.0, ELBOW * ELBOW - along * along))
    local jx, jy, jz = dx * along + px * out, dy * along + py * out, dz * along + pz * out
    local vx, vy, vz = dx * reach - jx, dy * reach - jy, dz * reach - jz
    local a1, a2, a3 = unit(kx, ky, kz)
    local b1, b2, b3 = unit(jx, jy, jz)
    local r1, r2, r3, r4 = onto(a1, a2, a3, b1, b2, b3)
    local n1, n2, n3, n4 = mul(r1, r2, r3, r4, e1, e2, e3, e4)                 -- the upper arm, new
    local w1, w2, w3 = unit(turn(r1, r2, r3, r4, lx, ly, lz))
    local v1, v2, v3 = unit(vx, vy, vz)
    local s1, s2, s3, s4 = onto(w1, w2, w3, v1, v2, v3)
    local m1, m2, m3, m4 = mul(r1, r2, r3, r4, g1, g2, g3, g4)
    m1, m2, m3, m4 = mul(s1, s2, s3, s4, m1, m2, m3, m4)                       -- the lower arm, new
    k = max(0.0, min(1.0, k))
    local i1, i2, i3, i4 = mul(-a, -b, -c, d, n1, n2, n3, n4)
    mix(up.rot, i1, i2, i3, i4, k)
    i1, i2, i3, i4 = mul(-n1, -n2, -n3, n4, m1, m2, m3, m4)
    mix(fore.rot, i1, i2, i3, i4, k)
    i1, i2, i3, i4 = mul(-m1, -m2, -m3, m4, h1, h2, h3, h4)
    mix(hand.rot, i1, i2, i3, i4, k)
    return abs(far - reach), far, tx - mx, ty - my, tz - mz                    -- the last three: where the wrist has to be
end
-- The same, but the hand itself is led: k = 0 leaves it where the move has it, in between it goes a soft arc through the air, with k = 1 it lies on the edge. The elbow follows.
-- (hold mixes the joints' turns: far from the edge the hand then takes a way round, and the arm can turn over once.) lift: how high the arc is
function P.lead(rows, left, tx, ty, tz, fx, fy, fz, ux, uy, uz, k, lift)
    local side, z_ = left and "skel_l_" or "skel_r_", left and 1.0 or -1.0
    local up, fore, palm = rows[side .. "upperarm"], rows[side .. "forearm"], rows[side .. "hand"]
    local collar = rows[side .. "clavicle"]
    if not (up and fore and palm and collar) or k <= 0.0 then return nil end
    local a, b, c, d, x, y, z = 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0
    for i = 1, #UP do
        local j = UP[i]
        local ox, oy, oz = turn(a, b, c, d, j[2], j[3], j[4])
        x, y, z = x + ox, y + oy, z + oz
        local r = rows[j[1]]
        if r then local q = r.rot; a, b, c, d = mul(a, b, c, d, q.x, q.y, q.z, q.w) end
    end
    local ox, oy, oz = turn(a, b, c, d, COLLAR[1], COLLAR[2], COLLAR[3] * z_)
    x, y, z = x + ox, y + oy, z + oz
    local q = collar.rot
    a, b, c, d = mul(a, b, c, d, q.x, q.y, q.z, q.w)
    ox, oy, oz = turn(a, b, c, d, SHOULDER, 0.0, 0.0)
    x, y, z = x + ox, y + oy, z + oz
    local q1, q2, q3 = up.rot, fore.rot, palm.rot
    local e1, e2, e3, e4 = mul(a, b, c, d, q1.x, q1.y, q1.z, q1.w)
    local g1, g2, g3, g4 = mul(e1, e2, e3, e4, q2.x, q2.y, q2.z, q2.w)
    local p1, p2, p3, p4 = mul(g1, g2, g3, g4, q3.x, q3.y, q3.z, q3.w)
    local kx, ky, kz = turn(e1, e2, e3, e4, ELBOW, 0.0, 0.0)
    local lx, ly, lz = turn(g1, g2, g3, g4, WRIST, 0.0, 0.0)
    local n
    ux, uy, uz = unit(ux, uy, uz)
    local dot = fx * ux + fy * uy + fz * uz
    fx, fy, fz, n = unit(fx - ux * dot, fy - uy * dot, fz - uz * dot)
    if n < 1e-4 then return nil end
    local h1, h2, h3, h4 = frame(FINGERS[1], FINGERS[2], FINGERS[3] * z_, PALM[1], PALM[2], PALM[3] * z_, fx, fy, fz, -ux, -uy, -uz)
    local mx, my, mz = turn(h1, h2, h3, h4, MIDDLE[1], MIDDLE[2], MIDDLE[3] * z_)
    local wx, wy, wz = tx - mx, ty - my, tz - mz                                -- where the wrist has to be in the end
    k = min(1.0, k)
    local arc = 4.0 * k * (1.0 - k) * (lift or 0.0)
    local sx, sy, sz = x + kx + lx, y + ky + ly, z + kz + lz                    -- where the move has it
    local gx, gy, gz = sx + (wx - sx) * k + ux * arc, sy + (wy - sy) * k + uy * arc, sz + (wz - sz) * k + uz * arc
    local dx, dy, dz, far = unit(gx - x, gy - y, gz - z)
    if far < 1e-4 then return nil end
    local reach = max(abs(ELBOW - WRIST) + 0.03, min(far, (ELBOW + WRIST) * 0.999))
    local s = kx * dx + ky * dy + kz * dz
    local px, py, pz, pn = unit(kx - dx * s, ky - dy * s, kz - dz * s)
    if pn < 1e-3 then px, py, pz = unit(-dx * dz, -dy * dz, 1.0 - dz * dz) end
    local along = (ELBOW * ELBOW - WRIST * WRIST + reach * reach) / (2.0 * reach)
    local out = sqrt(max(0.0, ELBOW * ELBOW - along * along))
    local jx, jy, jz = dx * along + px * out, dy * along + py * out, dz * along + pz * out
    local a1, a2, a3 = unit(kx, ky, kz)
    local b1, b2, b3 = unit(jx, jy, jz)
    local r1, r2, r3, r4 = onto(a1, a2, a3, b1, b2, b3)
    local n1, n2, n3, n4 = mul(r1, r2, r3, r4, e1, e2, e3, e4)
    local w1, w2, w3 = unit(turn(r1, r2, r3, r4, lx, ly, lz))
    local v1, v2, v3 = unit(dx * reach - jx, dy * reach - jy, dz * reach - jz)
    local s1, s2, s3, s4 = onto(w1, w2, w3, v1, v2, v3)
    local m1, m2, m3, m4 = mul(r1, r2, r3, r4, g1, g2, g3, g4)
    m1, m2, m3, m4 = mul(s1, s2, s3, s4, m1, m2, m3, m4)
    local hq = { x = p1, y = p2, z = p3, w = p4 }
    mix(hq, h1, h2, h3, h4, k)
    q1.x, q1.y, q1.z, q1.w = mul(-a, -b, -c, d, n1, n2, n3, n4)
    q2.x, q2.y, q2.z, q2.w = mul(-n1, -n2, -n3, n4, m1, m2, m3, m4)
    q3.x, q3.y, q3.z, q3.w = mul(-m1, -m2, -m3, m4, hq.x, hq.y, hq.z, hq.w)
    return abs(far - reach), far, wx, wy, wz
end
-- One foot exactly on a place on the ground: the knee gives way, the foot keeps the direction that the move gives it. rows: his joints in this frame.
-- tx, ty, tz: where the ankle has to be, seen from his hips, to his right, ahead, up. k: how much of it. Back: how far it is beside it, and the ankle's place as the move had it
local HIP, THIGH, SHIN = { 0.09376, 0.02045, -0.09293 }, 0.44624, 0.42469
local function ankle(rows, left)
    local side, z_ = left and "skel_l_" or "skel_r_", left and 1.0 or -1.0
    local hips, up, low, foot = rows.skel_pelvis, rows[side .. "thigh"], rows[side .. "calf"], rows[side .. "foot"]
    if not (hips and up and low and foot) then return nil end
    local p = hips.rot
    local x, y, z = turn(p.x, p.y, p.z, p.w, HIP[1], HIP[2], HIP[3] * z_)
    local e1, e2, e3, e4 = mul(p.x, p.y, p.z, p.w, up.rot.x, up.rot.y, up.rot.z, up.rot.w)
    local kx, ky, kz = turn(e1, e2, e3, e4, THIGH, 0.0, 0.0)
    local g1, g2, g3, g4 = mul(e1, e2, e3, e4, low.rot.x, low.rot.y, low.rot.z, low.rot.w)
    local lx, ly, lz = turn(g1, g2, g3, g4, SHIN, 0.0, 0.0)
    return p, up.rot, low.rot, foot.rot, x, y, z, e1, e2, e3, e4, kx, ky, kz, g1, g2, g3, g4, lx, ly, lz
end
function P.ankle(rows, left)
    local p, _, _, _, x, y, z, _, _, _, _, kx, ky, kz, _, _, _, _, lx, ly, lz = ankle(rows, left)
    if not p then return nil end
    return x + kx + lx, y + ky + ly, z + kz + lz
end
function P.foot(rows, left, tx, ty, tz, k)
    local p, up, low, foot, x, y, z, e1, e2, e3, e4, kx, ky, kz, g1, g2, g3, g4, lx, ly, lz = ankle(rows, left)
    if not p or k <= 0.0 then return nil end
    local f1, f2, f3, f4 = mul(g1, g2, g3, g4, foot.x, foot.y, foot.z, foot.w)  -- the foot's direction as it is
    local ax, ay, az = x + kx + lx, y + ky + ly, z + kz + lz
    tx, ty, tz = ax + (tx - ax) * k, ay + (ty - ay) * k, az + (tz - az) * k
    local dx, dy, dz, far = unit(tx - x, ty - y, tz - z)
    if far < 1e-4 then return nil end
    local reach = max(0.25, min(far, (THIGH + SHIN) * 0.998))
    local s = kx * dx + ky * dy + kz * dz
    local px, py, pz, pn = unit(kx - dx * s, ky - dy * s, kz - dz * s)          -- the knee stays on the side where it is
    if pn < 1e-3 then px, py, pz = unit(-dx * dy, 1.0 - dy * dy, -dz * dy) end
    local along = (THIGH * THIGH - SHIN * SHIN + reach * reach) / (2.0 * reach)
    local out = sqrt(max(0.0, THIGH * THIGH - along * along))
    local jx, jy, jz = dx * along + px * out, dy * along + py * out, dz * along + pz * out
    local a1, a2, a3 = unit(kx, ky, kz)
    local b1, b2, b3 = unit(jx, jy, jz)
    local r1, r2, r3, r4 = onto(a1, a2, a3, b1, b2, b3)
    local n1, n2, n3, n4 = mul(r1, r2, r3, r4, e1, e2, e3, e4)
    local w1, w2, w3 = unit(turn(r1, r2, r3, r4, lx, ly, lz))
    local v1, v2, v3 = unit(dx * reach - jx, dy * reach - jy, dz * reach - jz)
    local s1, s2, s3, s4 = onto(w1, w2, w3, v1, v2, v3)
    local m1, m2, m3, m4 = mul(r1, r2, r3, r4, g1, g2, g3, g4)
    m1, m2, m3, m4 = mul(s1, s2, s3, s4, m1, m2, m3, m4)
    up.x, up.y, up.z, up.w = mul(-p.x, -p.y, -p.z, p.w, n1, n2, n3, n4)
    low.x, low.y, low.z, low.w = mul(-n1, -n2, -n3, n4, m1, m2, m3, m4)
    foot.x, foot.y, foot.z, foot.w = mul(-m1, -m2, -m3, m4, f1, f2, f3, f4)
    return abs(far - reach), ax, ay, az
end
return P
