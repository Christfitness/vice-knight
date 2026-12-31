-- No snap at a hand-over: his joints and his path go on from where they are, with the speed they have, and the difference to the new move melts away on one soft curve.
-- batmobile_canopy.luau uses it (its number SMOOTH: 0 = as before). It belongs in scripts\lib. Only numbers in here, no call of the game.

local P = {}
local sqrt, abs, min, max = math.sqrt, math.abs, math.min, math.max
local MOST, FAR = 11.0, 9.0                                      -- a joint goes on with at most so many radians in a second, his body with so many metres
-- what is left of a difference x with the speed v after the part u of the time T: no jump in place, speed or acceleration at its end
local function left(u, T)
    local a, b, c = u * u * u, u * u * u * u, u * u * u * u * u
    return 1.0 - 10.0 * a + 15.0 * b - 6.0 * c, T * (u - 6.0 * a + 8.0 * b - 3.0 * c)
end
P.left = left
local function mul(a, b, c, d, x, y, z, w)
    return d * x + a * w + b * z - c * y, d * y - a * z + b * w + c * x, d * z + a * y - b * x + c * w, d * w - a * x - b * y - c * z
end
-- a turn as an arrow (its length: how far, in radians), always the short way round
local function arrow(x, y, z, w)
    if w < 0.0 then x, y, z, w = -x, -y, -z, -w end
    local s = sqrt(x * x + y * y + z * z)
    if s < 1e-7 then return 2.0 * x, 2.0 * y, 2.0 * z end
    local k = 2.0 * math.atan2(s, w) / s
    return x * k, y * k, z * k
end
local function turned(x, y, z)
    local n = sqrt(x * x + y * y + z * z)
    if n < 1e-7 then return x * 0.5, y * 0.5, z * 0.5, 1.0 end
    local s = math.sin(n * 0.5) / n
    return x * s, y * s, z * s, math.cos(n * 0.5)
end
P.mul, P.arrow, P.turned = mul, arrow, turned
local function shorter(x, y, z, most) local n = sqrt(x * x + y * y + z * z); if n > most then local k = most / n; return x * k, y * k, z * k end return x, y, z end

-- ===== the joints =====
function P.joints()
    local S, J = {}, {}
    local t, T, fresh = nil, 0.3, false
    function S.clear() J, t = {}, nil end
    -- how he really is right now, seen from outside: that is where it goes on from. dt: since the last time
    function S.seen(name, x, y, z, w, dt)
        local j = J[name]
        if j and dt then
            local a, b, c, d = mul(x, y, z, w, -j.x, -j.y, -j.z, j.w)
            local p, q, r = arrow(a, b, c, d)
            j.p, j.q, j.r = shorter(p / dt, q / dt, r / dt, MOST)
            j.x, j.y, j.z, j.w = x, y, z, w
        else J[name] = { x = x, y = y, z = z, w = w, p = 0.0, q = 0.0, r = 0.0 } end
    end
    function S.has(name) return J[name] ~= nil end
    function S.hand(seconds) t, T, fresh = 0.0, seconds, true end               -- from the next frame on another move leads him
    -- q: where the move wants the joint in this frame. It is changed to what is shown
    local e0, e1 = 0.0, 0.0
    function S.frame(dt)                                                       -- once in every frame, before the joints
        if t and not fresh then t = t + dt; if t >= T then t = nil else e0, e1 = left(t / T, T) end end
        S.dt, S.was = dt, fresh
        if fresh then e0, e1 = 1.0, 0.0 end
        fresh = false
    end
    function S.turn(name, q)
        local j, dt = J[name], S.dt
        if not j then J[name] = { x = q.x, y = q.y, z = q.z, w = q.w, p = 0.0, q = 0.0, r = 0.0, tx = q.x, ty = q.y, tz = q.z, tw = q.w }; return end
        local tx, ty, tz, tw = q.x, q.y, q.z, q.w
        if S.was then                                                          -- the first frame: on as he was
            local a, b, c, d = turned(j.p * dt, j.q * dt, j.r * dt)
            a, b, c, d = mul(a, b, c, d, j.x, j.y, j.z, j.w)
            j.a, j.b, j.c = arrow(mul(a, b, c, d, -tx, -ty, -tz, tw))
            j.u, j.v, j.o, j.first = j.p, j.q, j.r, true
        elseif j.first then                                                    -- the second one: now the speed of the move is known as well
            local a, b, c = arrow(mul(tx, ty, tz, tw, -j.tx, -j.ty, -j.tz, j.tw))
            a, b, c = shorter(a / dt, b / dt, c / dt, MOST)
            j.u, j.v, j.o, j.first = j.u - a, j.v - b, j.o - c, nil
        end
        j.tx, j.ty, j.tz, j.tw = tx, ty, tz, tw
        if t and j.a then
            local a, b, c, d = turned(j.a * e0 + j.u * e1, j.b * e0 + j.v * e1, j.c * e0 + j.o * e1)
            a, b, c, d = mul(a, b, c, d, tx, ty, tz, tw)
            local n = 1.0 / sqrt(a * a + b * b + c * c + d * d)
            q.x, q.y, q.z, q.w = a * n, b * n, c * n, d * n
        else j.a = nil end
        -- how fast it goes, for the next hand-over
        local a, b, c = arrow(mul(q.x, q.y, q.z, q.w, -j.x, -j.y, -j.z, j.w))
        if dt > 0.0 then j.p, j.q, j.r = shorter(a / dt, b / dt, c / dt, MOST) end
        j.x, j.y, j.z, j.w = q.x, q.y, q.z, q.w
    end
    return S
end

-- ===== his path: place and direction =====
function P.path()
    local S = {}
    local t, T, fresh, first = nil, 0.4, false, false
    local o, v, d, u, was = nil, { 0.0, 0.0, 0.0, 0.0 }, { 0.0, 0.0, 0.0, 0.0 }, { 0.0, 0.0, 0.0, 0.0 }, nil
    local function round(a) return (a + math.pi) % (2.0 * math.pi) - math.pi end
    function S.clear() t, o, was, v = nil, nil, nil, { 0.0, 0.0, 0.0, 0.0 } end
    function S.at(x, y, z, h, vx, vy, vz, vh) o = { x, y, z, h }; vx, vy, vz = shorter(vx or 0.0, vy or 0.0, vz or 0.0, FAR); v = { vx, vy, vz, max(-6.0, min(6.0, vh or 0.0)) } end
    function S.hand(seconds) if o then t, T, fresh = 0.0, seconds, true end end
    function S.busy() return t ~= nil end
    -- where the move wants him in this frame > where he goes
    function S.step(x, y, z, h, dt)
        local g = { x, y, z, h }
        if not o then o, was = g, g; return x, y, z, h end
        local out
        if fresh then
            fresh, first = false, true
            out = {}
            for i = 1, 4 do out[i] = o[i] + v[i] * dt; d[i] = out[i] - g[i]; u[i] = v[i] end
            d[4] = round(d[4])
        elseif t then
            if first then first = false; for i = 1, 4 do local w = g[i] - was[i]; if i == 4 then w = round(w) end u[i] = u[i] - w / dt end end
            t = t + dt
            if t >= T then t = nil; out = g
            else local a, b = left(t / T, T); out = {}; for i = 1, 4 do out[i] = g[i] + d[i] * a + u[i] * b end end
        else out = g end
        if dt > 0.0 then
            local a, b, c = shorter((out[1] - o[1]) / dt, (out[2] - o[2]) / dt, (out[3] - o[3]) / dt, FAR)
            v = { a, b, c, max(-6.0, min(6.0, round(out[4] - o[4]) / dt)) }
        end
        o, was = out, g
        return out[1], out[2], out[3], out[4]
    end
    return S
end

-- ===== a soft follower for the way: it goes where it is told, but never with a kink. fast: how closely. It hangs back by 1 / fast seconds while he moves, and by nothing when he rests.
-- sure: 0.5 = like that. 1 = it doesn't hang back at all: for a flight, where nothing changes suddenly =====
function P.follow(fast)
    local S = {}
    local x, v, was = nil, { 0.0, 0.0, 0.0, 0.0 }, nil
    function S.clear() x, was, v = nil, nil, { 0.0, 0.0, 0.0, 0.0 } end
    function S.at(a, b, c, h, va, vb, vc, vh) x, was, v = { a, b, c, h }, { a, b, c, h }, { va or 0.0, vb or 0.0, vc or 0.0, vh or 0.0 } end
    function S.speed() return v[1], v[2], v[3] end
    function S.push(a, b, c) v[1], v[2], v[3] = v[1] + a, v[2] + b, v[3] + c end      -- what it is seen from stops moving along
    function S.shift(a, b, c) if x then x[1], x[2], x[3], was[1], was[2], was[3] = x[1] + a, x[2] + b, x[3] + c, was[1] + a, was[2] + b, was[3] + c end end      -- what carries all of it went on
    function S.step(a, b, c, h, dt, sure, much)
        sure = sure or 0.5
        local fast = much or fast
        local g = { a, b, c, h }
        if not x then S.at(a, b, c, h); return a, b, c, h end
        g[4] = x[4] + (h - x[4] + math.pi) % (2.0 * math.pi) - math.pi
        was[4] = x[4] + (was[4] - x[4] + math.pi) % (2.0 * math.pi) - math.pi
        if dt <= 0.0 then return x[1], x[2], x[3], x[4] end
        local n = max(1, math.ceil(dt * 240.0))
        local d = dt / n
        for i = 1, 4 do
            local w = (g[i] - was[i]) / dt
            for k = 1, n do
                local to = was[i] + (g[i] - was[i]) * k / n
                v[i] = v[i] + (fast * fast * (to - x[i]) + 2.0 * fast * (sure * w - v[i])) * d
                x[i] = x[i] + v[i] * d
            end
        end
        was = g
        return x[1], x[2], x[3], x[4]
    end
    return S
end
return P
