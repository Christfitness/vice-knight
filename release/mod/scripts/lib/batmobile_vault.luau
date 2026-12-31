-- Into the low car and out of it with one hand on the edge, without a snap anywhere. The moves and the places are those of batmobile_hop.luau; new is how one thing goes over
-- into the next: he starts out of the pose and the speed he has, his hips go one soft curve, he sinks into the seat and pushes up out of it, and both feet stay where they come down.
-- batmobile_canopy.luau uses it (its number SMOOTH: 0 = batmobile_hop.luau as before). It belongs in scripts\lib.

local P = {}
-- when the hand is led to the edge and lets go of it again, in the move's own seconds
P.IN = { from = 0.17, on = 0.46, till = 0.565, off = 0.72 }
P.OUT = { from = 0.02, on = 0.38, till = 0.68, off = 0.84 }
local OFF, PLANT, SEATED = 0.17, 0.36, 1.02                      -- in: his feet leave the ground, the hand is there, he sits
local LIFT, OVER, DOWN, STANDS = 0.30, 0.72, 1.03, 1.72          -- out: he pushes up, he is over the edge, both feet are down, he stands
local FREE, HALTS = 0.60, 1.16                                   -- out of a rolling car: from here on the car's speed runs out, and here it is gone
local CROUCH = 0.27                                              -- seconds he gathers himself on the ground, while the wing swings up
local TEMPO = 0.96                                               -- how fast the move runs over the edge: 1 = as it was recorded
local PULL = 19.0
local SETTLE = 0.42                                              -- seconds in which he sinks into the seat

function P.new(K)
    local M, hand, hop = K.moves, require("batmobile_hand"), require("batmobile_hop")
    local go_in, go_out = M.open("hop_in"), M.open("hop_out")
    if not go_in or not go_out or not M.looks or not hand.foot or not hand.lead then return nil end
    local smooth, clamp, A, root, rows = K.smooth, K.clamp, K.A, K.root, K.rows
    local H = {}
    function H.ready() return M.done("hop_in") and M.done("hop_out") end
    local function soft(u) u = clamp(u, 0.0, 1.0); return u * u * u * (10.0 + u * (6.0 * u - 15.0)) end      -- without a kink in speed or in push
    local function wrap(a) return (a + math.pi) % (2.0 * math.pi) - math.pi end
    local function look(name, c, mirrored)
        local l = M.looks[name]
        local f = clamp(c / 0.05, 0.0, #l - 1.001)
        local i = math.floor(f)
        local a = l[i + 1] + (l[i + 2] - l[i + 1]) * (f - i)
        return mirrored and -a or a
    end
    local function level(x, y) local c, s = math.cos(A.h), math.sin(A.h); return c * x - s * y, s * x + c * y end
    local tell = { near = 0.0, n = 0 }
    -- the hand on the edge: worked out right before the joints are handed over, from where his hips really are
    local function lead(s, W, at, way, c, px, py, pz, h)
        local k = hop.HAND * soft((c - W.from) / (W.on - W.from)) * (1.0 - soft((c - W.till) / (W.off - W.till)))
        local m = s.mirror and -1.0 or 1.0
        local left = (W == P.OUT) ~= (s.mirror == true)
        local x, y, z = K.world(at[1] * m, at[2], at[3])
        x, y, z = x - px, y - py, z - pz
        local co, si = math.cos(h), math.sin(h)
        local wx, wy, wz = A.rx * way[1] * m + A.fx * way[2], A.ry * way[1] * m + A.fy * way[2], A.rz * way[1] * m + A.fz * way[2]
        s.after = function()
            K.feet(px, py, pz, h)
            if k <= 0.0 then return end
            -- he leans back while he sits, and all of it is worked out from his hips
            local tx, ty, tz = K.unlean(co * x + si * y, -si * x + co * y, z)
            local fx, fy, fz = K.unlean(co * wx + si * wy, -si * wx + co * wy, wz)
            local ux, uy, uz = K.unlean(co * A.ux + si * A.uy, -si * A.ux + co * A.uy, A.uz)
            local rest, _, ax, ay, az = hand.lead(rows, left, tx, ty, tz, fx, fy, fz, ux, uy, uz, k, 0.05)
            if rest and k > 0.99 then ax, ay, az = K.relean(ax, ay, az); K.wants(left, px + co * ax - si * ay, py + si * ax + co * ay, pz + az); tell.n, tell.near = tell.n + 1, math.max(tell.near, rest) end
        end
    end
    local function said(way) K.log(string.format("canopy: one hand on the edge %s, held for %d frames, at most %.1f cm beside it", way, tell.n, tell.near * 100.0)); tell.n, tell.near = 0, 0.0 end
    local function moment(what) if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:moment", { what = what }) end end

    -- from one seat to the other, sitting. v: 0 = his own seat, 1 = the other one. His knees come up a little over the middle
    local function across(s, ped, v)
        local seat, k = K.seat, soft(v)
        s.after, root.pos.x, root.pos.y, root.pos.z = nil, 0.0, 0.0, 0.0
        local side = s.wing > 0 and v > 0.5
        if side ~= s.mirror then s.mirror = side; K.hand(0.30) end
        local x, y, z = K.world(seat[1] * (1.0 - 2.0 * k), seat[2], seat[3])
        K.put(ped, x, y, z, A.h)
        K.pose(ped, go_in, go_in.seconds, 0.45 * math.sin(math.pi * k), 1.0)
    end

    -- ===== in =====
    H.SPOT = { -1.85, 0.05 }                                                   -- from here the move goes, in the car, for the left side
    function H.start_in(s, sg, x, y, z)                                        -- x, y, z: where he is, in the car
        s.hop, s.c, s.mirror = true, 0.0, sg > 0
        local hx, hy, hz = M.hips(go_in, 0.0, s.mirror)
        local far = math.sqrt((x - hx) ^ 2 + (y - hy) ^ 2)
        s.hx, s.hy, s.hz = hx, hy, hz
        s.turn = wrap(s.h - A.h - look("hop_in", 0.0, s.mirror))
        s.over = y > 1.7 and math.abs(x) < 1.35 or y < -0.9 and math.abs(x) < 1.35
        s.air_time = (PLANT - OFF) + clamp((far - 0.35) * 0.16, 0.0, 0.60) + clamp((math.abs(s.turn) - 0.8) * 0.08, 0.0, 0.18) + (s.over and 0.10 or 0.0)
        s.bump = PULL / 8.0 * (s.air_time ^ 2 - (PLANT - OFF) ^ 2) * 0.8 + (s.over and 0.35 or 0.0)
        s.fly = s.air_time
    end
    local function way_in(s, c)                                                -- where his hips are at the moment c, how deep he crouches, and where he looks
        local x, y, z = M.hips(go_in, c, s.mirror)
        local u = clamp((c - OFF) / (PLANT + 0.06 - OFF), 0.0, 1.0)
        local k = soft(u)
        local lx, ly = level(x - s.hx, y - s.hy)
        local wx, wy, wz = K.world(x, y, z)
        local sink = math.min(0.0, (z - s.hz) * (1.0 - soft((c - 0.13) / 0.17)))
        local gx, gy, gz = s.from_x + lx, s.from_y + ly, s.from_z + z - s.hz
        local b = 4.0 * u * (1.0 - u)
        return gx + (wx - gx) * k, gy + (wy - gy) * k, gz + (wz - gz) * k + s.bump * b * b * (2.0 - b), sink, A.h + look("hop_in", c, s.mirror) + s.turn * (1.0 - soft((c - OFF + 0.06) / (PLANT - OFF + 0.10)))
    end
    function H.step_in(s, ped, car)
        local dt = K.dt()
        local vx, vy = K.speed(car)
        if vx and not s.seated then A.x, A.y = A.x + vx * dt, A.y + vy * dt end      -- the car is a frame further when it is drawn
        if s.seated then
            local t = s.time - s.seated
            if not K.took(ped) then return end
            if t > 0.06 and s.opened then K.close(car) end
            K.sits(ped)
            if t >= SETTLE then said("in"); K.settle(ped); K.finish(ped, "he sits") end
            return
        end
        local c = s.c
        if s.slide then
            s.slide = s.slide + dt
            if s.slide < s.across then across(s, ped, 1.0 - s.slide / s.across); return end
            c = 9.0
        elseif c < OFF then                                                    -- on the ground: he goes down as long as the wing needs, and never stands still in it
            local open = s.angle or 1.0
            local rate = OFF / CROUCH * (0.65 + 0.80 * c / OFF)
            if open < 0.35 then rate = rate * clamp((OFF - 0.004 - c) / 0.04, 0.0, 1.0) end
            c = c + dt * rate
            if open < 0.35 and c > OFF - 0.012 then
                s.waits = (s.waits or 0.0) + dt
                if s.dead or s.waits > 1.0 then K.stays(ped, "the wing stays shut, so the next press is the game's"); return end
            end
        else                                                                   -- a long leap goes slower, and only behind the edge into the move's own pace again
            local slow = (PLANT - OFF) / s.air_time
            c = c + dt * TEMPO * (slow + (1.0 - slow) * smooth((c - PLANT - 0.02) / 0.10))
        end
        s.c = c
        if c >= SEATED + 0.07 then                                             -- the last bit is the soft end of his way
            if s.across > 0.0 and not s.slide then s.slide = 0.0; K.hand(0.25); across(s, ped, 1.0); return end
            if not K.real(car) then K.finish(ped, "the car is gone"); return end
            s.after = nil
            root.pos.x, root.pos.y, root.pos.z = 0.0, 0.0, 0.0
            if not K.sit(ped, car) then return end
            s.seated = s.time
            K.hand(SETTLE)
            K.sits(ped)
            moment("car_in")
            return
        end
        if c > 0.42 then K.cam(ped) end
        K.solid(ped, false)
        local x, y, z, sink, h = way_in(s, math.min(c, SEATED))
        root.pos.x, root.pos.y, root.pos.z = 0.0, 0.0, sink
        x, y, z, h = K.put(ped, x, y, z - sink, h)
        s.gather = smooth((c - 0.05) / 0.25)
        s.sink = 0.0
        if s.time < dt * 1.5 then K.plant(s.turn) end                                -- standing: his feet stay until he pushes off
        if s.feet then s.feet.k = 1.0 - soft((c - OFF + 0.03) / 0.09); if s.feet.k <= 0.0 then s.feet = nil end end
        lead(s, P.IN, hop.IN.at, hop.IN.way, c, x, y, z + sink, h)
        local u = (c - OFF) / (PLANT - OFF)
        K.pose(ped, go_in, s.over and u < 1.0 and u > 0.0 and OFF + (PLANT - OFF) * u ^ 0.5 or math.min(c, go_in.seconds), 0.0, 1.0)
    end

    -- ===== out =====
    function H.land(car, want) return K.door.land(car, want, hop.LAND) end
    function H.start_out(s) s.hop, s.c, s.mirror = true, 0.0, s.wing > 0 and s.across <= 0.0 end
    -- where the move has his hips, in the car. It begins exactly in his seat
    local function hips_out(s, c)
        local x, y, z = M.hips(go_out, c, s.mirror)
        local bx, by, bz = M.hips(go_out, 0.0, s.mirror)
        local k = 1.0 - soft(c / 0.55)
        local sx = K.seat[1]
        if s.slid then sx = -sx end
        return x + (sx - bx) * k, y + (K.seat[2] - by) * k, z + (K.seat[3] - bz) * k
    end
    -- On steep ground (the car stands more than 9 degrees off level) it isn't as high under him when he comes down as at the place where he then stands, a quarter of a metre on:
    -- the game lifted him by up to 9 cm in one frame there. So it is looked up under him as well, and he goes down with it. And the game lets him stand 2.5 cm higher than he was sent.
    -- x, y, z: where he stands, g: the ground there
    local STEEP, FULL = math.rad(9.0), math.rad(11.0)
    local function ground_under(s, car, x, y, z, g)
        local steep = smooth((math.abs(A.p) + math.abs(A.r) - STEEP) / (FULL - STEEP))
        s.rise, s.more = 0.0, 0.025 * steep
        if steep <= 0.0 or not g then return end
        local ax, ay = M.hips(go_out, DOWN, s.mirror)
        local bx, by = M.hips(go_out, go_out.seconds, s.mirror)
        s.ox, s.oy = level(ax - bx, ay - by)
        local _, _, under = K.ray(car, x + s.ox, y + s.oy, z + 0.8, x + s.ox, y + s.oy, z - 2.8, 19)
        if under then s.rise = clamp(under - g, -0.25, 0.25) * steep end
    end
    -- the car rolls: where he comes down goes on with it, and as soon as his hand lets go of the edge the car's speed runs out. Then it is known where that ends, and how the ground is there
    local function where(s, ped, car, c)
        local r = s.roll
        local fx, fy, fz = K.world(s.to[1], s.to[2], K.ground() + 1.0)
        if not s.lx or not r.t and c >= FREE then
            local half = 0.0                                                   -- seconds the car's speed still carries him on, in all
            if c >= FREE then
                local long = (HALTS - c) / TEMPO
                local wx, wy, wz = K.world(hips_out(s, c))
                K.roll_out(long, wx, wy)
                half = 0.5 * long
                -- something is in the way there: then he stops sooner
                if K.ray(ped, wx, wy, wz + 0.3, fx + r.x * half, fy + r.y * half, fz + r.z * half + 0.3, 17) then r.long = 0.4 * long; half = 0.5 * r.long end
            end
            local x, y, z = fx + r.x * half, fy + r.y * half, fz + r.z * half
            local _, _, g = K.ray(car, x, y, z + 0.8, x, y, z - 2.8, 19)
            s.under = (g and g + 1.0 or z) + 0.01 - z                          -- so much the ground there is higher than the car has it
            s.drop = -s.under
            ground_under(s, car, x, y, z, g)
        end
        s.lx, s.ly, s.lz = fx, fy, fz + s.under
    end
    function H.step_out(s, ped, car)
        local dt = K.dt()
        local c = s.c
        if c < LIFT and not s.left then                                        -- still in the seat: he leans forward and pushes up while the wing opens
            local r = s.angle
            local clear = r == nil and s.time > 0.60 or r ~= nil and r >= 0.85 or r ~= nil and s.time > 0.70 and r >= 0.72
            if not clear and s.time > 1.20 then K.stays(ped, string.format("THE ROOF STAYS SHUT (%.0f %% after %.2f s), so he stays in the car. The next press is the game's", r * 100.0, s.time)); return end
            -- so fast that he is ready when the wing is: no stop in between
            local rate = 0.45 + 0.45 * smooth(s.time / 0.35)
            if not clear then rate = rate * clamp((LIFT - 0.002 - c) / 0.05, 0.0, 1.0) end
            c = c + dt * rate
            s.c = c
            if c < LIFT or not clear then
                s.c = math.min(c, LIFT - 0.001)
                local x, y, z = hips_out(s, s.c)
                if s.across > 0.0 then x, y, z = K.seat[1], K.seat[2], K.seat[3] end
                x, y, z = K.sway(x, y, z)                                      -- his hips leave the cushion, he himself is still held by the seat
                if s.across <= 0.0 then lead(s, P.OUT, hop.OUT.at, hop.OUT.way, s.c, x, y, z, A.h) end
                K.pose(ped, go_out, s.across > 0.0 and 0.0 or s.c, 0.0, 1.0)
                return
            end
            K.leaves(ped, string.format("canopy: open %.0f %% when he pushes up, after %.2f s", (r or -1.0) * 100.0, s.time))
            if s.roll then K.roll_on(car) end
            if s.across > 0.0 then s.slide = 0.0; K.hand(0.28); K.solid(ped, false); across(s, ped, 0.0); return end
        else
            if s.roll then K.roll_on(car) end
            if s.slide then
                s.slide = s.slide + dt
                if s.slide < s.across then K.solid(ped, false); across(s, ped, s.slide / s.across); return end
                s.slide, s.slid, s.mirror, c = nil, true, s.wing > 0, 0.02      -- on the other seat: the hand goes to the edge from there
                K.hand(0.30)
                s.c = c
            else
                c = c + dt * TEMPO * (c > OVER and c < DOWN and 1.0 / (1.0 + math.abs(s.drop or 0.0) * 0.9) or 1.0)
                s.c = c
            end
        end
        if not s.down then K.solid(ped, false) end
        if not s.down and not s.roll then
            local vx, vy, vz = K.speed(car)
            if vx then A.x, A.y, A.z = A.x + vx * dt, A.y + vy * dt, A.z + (s.vz ~= 0.0 and vz or 0.0) * dt end
        end
        local N = go_out.seconds
        local x, y, z = hips_out(s, c)
        local ex, ey, ez = M.hips(go_out, N, s.mirror)
        local h = A.h + look("hop_out", c, s.mirror)
        local wx, wy, wz = K.world(x, y, z)
        if s.roll then where(s, ped, car, c)
        elseif not s.lx then                                                   -- where he comes down, once: on the real ground there
            local fx, fy, fz = K.world(s.to[1], s.to[2], K.ground() + 1.0)
            local _, _, g = K.ray(car, fx, fy, fz + 0.8, fx, fy, fz - 2.8, 19)
            s.lx, s.ly, s.lz = fx, fy, (g and g + 1.0 or fz) + 0.01
            s.drop = fz - s.lz
            ground_under(s, car, fx, fy, fz, g)
        end
        local lx, ly = level(x - ex, y - ey)
        local rise = s.more + (s.rise ~= 0.0 and s.rise * clamp((lx * s.ox + ly * s.oy) / math.max(1e-4, s.ox * s.ox + s.oy * s.oy), 0.0, 1.0) or 0.0)
        local k = soft((c - OVER + 0.10) / (DOWN - OVER + 0.02))
        local low = math.min(0.0, z - ez)
        local px, py, pz = wx + (s.lx + lx - wx) * k, wy + (s.ly + ly - wy) * k, wz + (s.lz + rise + z - ez - wz) * k
        local sink = low * soft((c - 0.84) / (DOWN - 0.84))
        root.pos.x, root.pos.y, root.pos.z = 0.0, 0.0, sink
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
        if c < STANDS then x, y, z, h = K.put(ped, px, py, pz - sink, h) else x, y, z = px, py, pz - sink end
        -- he stands, or he walks on at once if the stick says so
        local fade = soft((c - 1.16) / (STANDS - 1.16))
        if c > 1.12 and K.stick() then s.walks = s.walks or c end
        if s.walks then fade = math.max(fade, soft((c - s.walks) / 0.28)) end
        if s.down and not s.feet then s.feet = { k = 0.0, z = s.lz + s.rise - 1.0 + 0.085 } end
        if s.feet then s.feet.k = soft(s.down / 0.07) end
        lead(s, P.OUT, hop.OUT.at, hop.OUT.way, c, x, y, z + sink, h)
        K.pose(ped, go_out, math.min(c, N), 0.0, 1.0 - fade)
        if fade >= 1.0 then said("out"); s.after = nil; root.pos.z = 0.0; K.finish(ped, s.walks and "he walks on" or "he stands") end
    end
    return H
end
return P
