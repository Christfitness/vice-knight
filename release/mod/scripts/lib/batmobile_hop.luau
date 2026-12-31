-- Into the low car and out of it with one hand on the edge: a short hop, both legs over it together, down into the seat, and the same way back.
-- batmobile_canopy.luau uses it (its number HOP: 0 = the older way). It belongs in scripts\lib. The moves are "hop_in" and "hop_out" in batmobile_canopy_moves.luau.

local P = {}
-- where the palm lies, metres in the car, for the left side; and where the fingers point
P.IN = { at = { -0.77, -0.22, 0.277 }, way = { 0.35, 0.94 }, from = 0.30, on = 0.36, till = 0.565, off = 0.64 }
P.OUT = { at = { -0.85, -0.20, 0.275 }, way = { -0.30, 0.95 }, from = 0.34, on = 0.42, till = 0.68, off = 0.75 }
P.HAND = 1.0                                                     -- how much the hand is led to the edge. 0 = only the move as it was made
P.LAND = { { -1.75, 0.42 }, { -2.05, 0.80 }, { -1.62, 0.20 } }   -- where his feet come down: the usual place, and others if there is no room
local OFF, PLANT, SEATED = 0.17, 0.36, 1.02                      -- in: his feet leave the ground, the hand is there, he sits
local LIFT, OVER, DOWN, STANDS = 0.30, 0.72, 1.03, 1.62          -- out: he pushes up, he is over the edge, both feet are down, he stands
local PULL = 19.0

function P.new(K)
    local M, hand = K.moves, require("batmobile_hand")
    local go_in, go_out = M.open("hop_in"), M.open("hop_out")
    if not go_in or not go_out or not M.looks then return nil end
    local smooth, clamp, A, root, rows = K.smooth, K.clamp, K.A, K.root, K.rows
    local H = {}
    function H.ready() return M.done("hop_in") and M.done("hop_out") end
    local function wrap(a) return (a + math.pi) % (2.0 * math.pi) - math.pi end
    local function look(name, c, mirrored)
        local l = M.looks[name]
        local f = clamp(c / 0.05, 0.0, #l - 1.001)
        local i = math.floor(f)
        local a = l[i + 1] + (l[i + 2] - l[i + 1]) * (f - i)
        return mirrored and -a or a
    end
    -- metres along the car, but upright: for the parts where he stands on the ground
    local function level(x, y) local c, s = math.cos(A.h), math.sin(A.h); return c * x - s * y, s * x + c * y end
    local tell = { near = 0.0, n = 0 }
    -- the hand: s.lead_hand is called by show() after the joints' speed was limited, right before they are handed over
    local function lead(s, W, c, px, py, pz, h)
        local k = P.HAND * smooth((c - W.from) / (W.on - W.from)) * (1.0 - smooth((c - W.till) / (W.off - W.till)))
        s.after = nil
        if k <= 0.0 then return end
        local m = s.mirror and -1.0 or 1.0
        local left = (W == P.OUT) ~= (s.mirror == true)
        local x, y, z = K.world(W.at[1] * m, W.at[2], W.at[3])
        x, y, z = x - px, y - py, z - pz
        local co, si = math.cos(h), math.sin(h)
        local wx, wy, wz = A.rx * W.way[1] * m + A.fx * W.way[2], A.ry * W.way[1] * m + A.fy * W.way[2], A.rz * W.way[1] * m + A.fz * W.way[2]
        s.after = function()
            local rest, _, ax, ay, az = hand.hold(rows, left, co * x + si * y, -si * x + co * y, z, co * wx + si * wy, -si * wx + co * wy, wz, co * A.ux + si * A.uy, -si * A.ux + co * A.uy, A.uz, k)
            if rest and k > 0.99 then K.wants(left, px + co * ax - si * ay, py + si * ax + co * ay, pz + az) end
            if rest and k > 0.99 then tell.n, tell.near = tell.n + 1, math.max(tell.near, rest) end
        end
    end
    local function said(way) K.log(string.format("canopy: one hand on the edge %s, held for %d frames, at most %.1f cm beside it", way, tell.n, tell.near * 100.0)); tell.n, tell.near = 0, 0.0 end
    local function moment(what) if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:moment", { what = what }) end end

    -- from one seat to the other, sitting as the move ends (or begins). v: 0 = his own seat, 1 = the other one. His knees come up a little over the middle
    local function across(s, ped, v, weight)
        local seat, k = K.seat, smooth(v)
        s.after, root.pos.z = nil, 0.0
        s.mirror = s.wing > 0 and v > 0.5
        K.face(ped, A.h)
        K.place(ped, K.world(seat[1] * (1.0 - 2.0 * k), seat[2], seat[3]))
        K.pose(ped, go_in, go_in.seconds, 0.45 * math.sin(math.pi * k), weight)
    end

    -- ===== in =====
    -- x, y, z: where he stands, in the car
    function H.start_in(s, sg, x, y, z)
        s.hop, s.c, s.mirror = true, 0.0, sg > 0
        local hx, hy, hz = M.hips(go_in, 0.0, s.mirror)
        local far = math.sqrt((x - hx) ^ 2 + (y - hy) ^ 2)
        s.hx, s.hy, s.hz = hx, hy, hz
        s.turn = wrap(s.h - A.h - look("hop_in", 0.0, s.mirror))
        s.over = y > 1.7 and math.abs(x) < 1.35 or y < -0.9 and math.abs(x) < 1.35      -- over a part of the car: higher, his legs drawn up early
        s.air_time = (PLANT - OFF) + clamp((far - 0.5) * 0.14, 0.0, 0.42) + clamp((math.abs(s.turn) - 0.8) * 0.08, 0.0, 0.18) + (s.over and 0.10 or 0.0)
        s.bump = PULL / 8.0 * (s.air_time ^ 2 - (PLANT - OFF) ^ 2) + (s.over and 0.35 or 0.0)
        s.fly = s.air_time
    end
    function H.step_in(s, ped, car)
        local dt = K.dt()
        local vx, vy = K.speed(car)
        if vx and not s.seated then A.x, A.y = A.x + vx * dt, A.y + vy * dt end      -- the car is a frame further when it is drawn
        if s.seated then
            local t = s.time - s.seated
            if not K.took(ped) then return end
            if t > 0.06 and s.opened then K.close(car) end
            local SIT = 0.28
            K.pose(ped, go_in, go_in.seconds, 0.0, 1.0 - 0.8 * smooth(t / SIT))
            if t >= SIT then said("in"); K.finish(ped, "he sits"); K.legs(ped, 0.2) end
            return
        end
        local c = s.c
        -- not towards a wing that stays shut
        if c > 0.10 and c < OFF and (s.angle or 1.0) < 0.35 then
            s.waits = (s.waits or 0.0) + dt
            if s.dead or s.waits > 1.0 then K.stays(ped, "the wing stays shut, so the next press is the game's"); return end
        elseif s.slide then
            s.slide = s.slide + dt
            if s.slide < s.across then across(s, ped, 1.0 - s.slide / s.across, 1.0); return end
            c = 9.0
        else
            local rate = c >= OFF and c < PLANT and (PLANT - OFF) / s.air_time or 1.0
            c = c + dt * rate
        end
        s.c = c
        if c >= SEATED then
            if s.across > 0.0 and not s.slide then s.slide = 0.0; across(s, ped, 1.0, 1.0); return end
            if not K.real(car) then K.finish(ped, "the car is gone"); return end
            s.after = nil
            if not K.sit(ped, car) then return end
            s.seated = s.time
            K.pose(ped, go_in, go_in.seconds, 0.0, 1.0)
            moment("car_in")
            return
        end
        if c > 0.42 then K.cam(ped) end
        K.solid(ped, false)
        local x, y, z = M.hips(go_in, c, s.mirror)
        local u = clamp((c - OFF) / (PLANT - OFF), 0.0, 1.0)
        local k = smooth(u)
        -- on the ground he is where he stood; the hop takes him from there onto the way of the move
        local lx, ly = level(x - s.hx, y - s.hy)
        local wx, wy, wz = K.world(x, y, z)
        local sink = c < 0.30 and (z - s.hz) * (1.0 - smooth((c - 0.15) / 0.13)) or 0.0    -- how deep he crouches: his hips go down, he himself stays above his feet
        if sink > 0.0 then sink = 0.0 end
        local gx, gy, gz = s.from_x + lx, s.from_y + ly, s.from_z + z - s.hz
        local px, py, pz = gx + (wx - gx) * k, gy + (wy - gy) * k, gz + (wz - gz) * k + s.bump * 4.0 * u * (1.0 - u)
        root.pos.z = sink
        local h = A.h + look("hop_in", c, s.mirror) + s.turn * (1.0 - smooth((c - OFF + 0.03) / (PLANT - OFF + 0.03)))
        K.face(ped, h)
        K.place(ped, px, py, pz - sink)
        s.gather = smooth((c - 0.05) / 0.25)
        s.sink = 0.0
        lead(s, P.IN, c, px, py, pz, h)
        K.pose(ped, go_in, s.over and u < 1.0 and u > 0.0 and OFF + (PLANT - OFF) * u ^ 0.5 or c, 0.0, smooth((s.time + 0.03) / 0.13))
    end

    -- ===== out =====
    function H.land(car, want) return K.door.land(car, want, P.LAND) end
    function H.start_out(s) s.hop, s.c, s.mirror = true, 0.0, s.wing > 0 and s.across <= 0.0 end
    function H.step_out(s, ped, car)
        local dt = K.dt()
        local c = s.c
        if c < LIFT then                                                       -- still in the seat: the hand goes to the edge while the wing swings up
            local r = s.angle
            local clear = r == nil and s.time > 0.60 or r ~= nil and r >= 0.85 or r ~= nil and s.time > 0.70 and r >= 0.72
            c = math.min(c + dt, clear and 9.0 or LIFT - 0.001)
            if not clear and s.time > 1.20 then K.stays(ped, string.format("THE ROOF STAYS SHUT (%.0f %% after %.2f s), so he stays in the car. The next press is the game's", r * 100.0, s.time)); return end
            s.c = c
            root.pos.z = 0.0
            if c < LIFT then K.pose(ped, go_out, s.across > 0.0 and 0.0 or c, 0.0, smooth((s.time + 0.06) / 0.20)); return end
            K.leaves(ped, string.format("canopy: open %.0f %% when he pushes up, after %.2f s", (r or -1.0) * 100.0, s.time))
        else
            if s.slide or s.across > 0.0 and not s.slid then
                s.slide = (s.slide or 0.0) + dt
                if s.slide < s.across then K.solid(ped, false); across(s, ped, s.slide / s.across, 1.0); return end
                s.slide, s.slid, s.mirror, c = nil, true, s.wing > 0, 0.02      -- on the other seat: the hand goes to the edge from there
                s.c = c
            else
                c = c + dt * (c > OVER and c < DOWN and 1.0 / (1.0 + math.abs(s.drop or 0.0) * 0.9) or 1.0)
                s.c = c
            end
        end
        if not s.down then K.solid(ped, false) end
        if not s.down then
            local vx, vy, vz = K.speed(car)
            if vx then A.x, A.y, A.z = A.x + vx * dt, A.y + vy * dt, A.z + (s.vz ~= 0.0 and vz or 0.0) * dt end
        end
        local N = go_out.seconds
        local x, y, z = M.hips(go_out, c, s.mirror)
        local ex, ey, ez = M.hips(go_out, N, s.mirror)
        local h = A.h + look("hop_out", c, s.mirror)
        local wx, wy, wz = K.world(x, y, z)
        if not s.lx then                                                       -- where he comes down, once: on the real ground there
            local fx, fy, fz = K.world(s.to[1], s.to[2], K.ground() + 1.0)
            local _, _, g = K.ray(car, fx, fy, fz + 0.8, fx, fy, fz - 2.8, 19)
            s.lx, s.ly, s.lz = fx, fy, (g and g + 1.0 or fz) + 0.01
            s.drop = fz - s.lz
        end
        local lx, ly = level(x - ex, y - ey)
        local k = smooth((c - OVER + 0.06) / (DOWN - OVER - 0.04))
        local low = math.min(0.0, z - ez)
        local px, py, pz = wx + (s.lx + lx - wx) * k, wy + (s.ly + ly - wy) * k, wz + (s.lz + z - ez - wz) * k
        -- the last part of the way down and the crouch are in his hips; he himself is above his feet then, so the ground carries him
        local sink = low * smooth((c - 0.86) / (DOWN - 0.86))
        root.pos.z = sink
        if not s.down then
            s.ax, s.ay = s.px and (px - s.px) / dt or 0.0, s.py and (py - s.py) / dt or 0.0
            s.v = s.pz and (pz - s.pz) / dt or 0.0
            s.px, s.py, s.pz = px, py, pz
            if c > OVER + 0.05 then
                s.air = (s.air or 0.0) + dt
                if not s.stop and K.ray(car, s.lx, s.ly, s.lz, px, py, s.lz, 19) then s.stop = true end
            end
        end
        if s.opened and c > 0.98 then K.close(car) end
        s.gather = 1.0 - smooth((c - 0.78) / 0.30)
        if c >= DOWN and not s.down then
            s.down = 0.0
            K.lands(ped)
            moment("car_out")
        elseif s.down then s.down = s.down + dt end
        if c < 1.30 then K.face(ped, h); K.place(ped, px, py, pz - sink) end
        lead(s, P.OUT, c, px, py, pz, h)
        -- he stands, or he walks on at once if the stick says so
        local fade = smooth((c - 1.24) / (STANDS - 1.24))
        if c > 1.12 and K.stick() then s.walks = s.walks or c end
        if s.walks then fade = math.max(fade, smooth((c - s.walks) / 0.20)) end
        K.pose(ped, go_out, c, 0.0, (1.0 - fade) * smooth((s.time + 0.06) / 0.20))
        if fade >= 1.0 then said("out"); s.after = nil; root.pos.z = 0.0; K.finish(ped, s.walks and "he walks on" or "he stands") end
    end
    return H
end
return P
