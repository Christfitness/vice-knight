-- The aimed throw: while he chooses, he takes a batarang from his belt, brings it up and points at the one it is for. Let go, and it goes
-- off with a step and the whole body behind it. Broken off: it goes back into the belt. The quick throw is somewhere else and stays as it was.
-- batman_grapple_glide.luau makes it once (bat.draw). It belongs in scripts\lib.
--
-- The motion was recorded from a real person: "The data used in this project was obtained from mocap.cs.cmu.edu. The database was
-- created with funding from NSF EIA-0196217." It may be copied, changed and passed on.
local P = {}

-- ===== change a number here, save, and it reloads while the game runs =====
P.set = {
    ON = 1,                 -- 0: he keeps his arms down while choosing, and throws the quick way as before
    PACE = 1.0,             -- how fast the whole move is
    AIR = 1.0,              -- 1: the same arm in the air. 0: the old one
    CLOSE = 1.75,           -- somebody nearer than this (metres) in front of him: the arm that points is folded. 0 = never
    WIDE = 45.0,            -- so far to the side he turns his chest to him while he walks (degrees). Standing he turns round
}

local clamp = math.clamp
local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
local function wrap(a) return (a + math.pi) % (2.0 * math.pi) - math.pi end

function P.new(d)                                -- d: bat, game, log, moves, face, chest (where somebody's chest is), hide, clear (gives a bone back)
    local S, bat, game, log, M = P.set, d.bat, d.game, d.log, d.moves
    local D = { row = { pos = { x = 0.0, y = 0.0, z = 0.0 }, rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } } }
    local hold, back, go, skip, sway, held, busy = false, false, false, nil, 0.0, 0.0, false
    D.yaw = 0.0                                  -- how far his body is turned to the left while the game still believes he looks the old way: so its camera stays where it is
    local fold = 0.0
    local open_, at, made = { "aim_stand", "aim_move" }, 1, nil

    -- the clips are unpacked over some frames, so that no frame gets long
    local code = {}
    for i = 1, 64 do code[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1 end
    local function unpack_()
        local c = P.clips[open_[at]]
        if not c then return end
        made = made or { keys = {}, n = 0, i = 1, q = {} }
        local s, m = c.data, made
        local till = math.min(#s, m.i + 799)
        for i = m.i, till, 8 do                  -- 8 letters are 6 bytes, and that is one turn
            local a, b, e, f, g, h, j, k = string.byte(s, i, i + 7)
            local u, v = code[a] * 262144 + code[b] * 4096 + code[e] * 64 + code[f], code[g] * 262144 + code[h] * 4096 + code[j] * 64 + code[k]
            local x, y, z = bit32.rshift(u, 16) + bit32.band(u, 0xff00), bit32.band(u, 255) + bit32.rshift(v, 16) * 256, bit32.band(bit32.rshift(v, 8), 255) + bit32.band(v, 255) * 256
            x, y, z = (x >= 32768 and x - 65536 or x) / 32767, (y >= 32768 and y - 65536 or y) / 32767, (z >= 32768 and z - 65536 or z) / 32767
            local n, q = m.n, m.keys
            q[n + 1], q[n + 2], q[n + 3], q[n + 4] = x, y, z, math.sqrt(math.max(0.0, 1.0 - x * x - y * y - z * z))
            m.n = n + 4
        end
        m.i = till + 1
        if m.i <= #s then return end
        local r = { name = open_[at], fps = c.fps, frames = c.frames, seconds = (c.frames - 1) / c.fps, marks = c.marks, bones = {}, keys = m.keys, step = #c.bones * 4, up = c.up }
        for i, b in ipairs(c.bones) do r.bones[b] = (i - 1) * 4 end
        c.data, made, at = nil, nil, at + 1
        bat.clips[r.name] = r
        if at > #open_ then
            bat.clips.aim_air = bat.clips.aim_move
            M.map.aim_stand = { clip = "aim_stand", into = 0.02, back = r.seconds - 0.02, out = 0.02 }      -- the way out of standing and back is in the clip
            M.map.aim_move = { clip = "aim_move", into = 0.02, back = r.seconds - 0.02, out = 0.02 }
            M.map.aim_air = { clip = "aim_move", into = 0.12, back = r.marks.back, out = 0.42 }
            D.ready = true
        end
    end

    local function put_back()                    -- nobody gets it
        bat.thrown = true
        if bat.o then bat.o.busy = false; d.hide(bat.o) end
        bat.goal, bat.at = nil, nil
    end
    local function off() hold, back, go, skip = false, false, false, nil end

    -- Every frame, before a throw can begin. wants: a throw was asked for. foot: he stands or walks. Gives back whether one begins now
    function D.before(wants, ready, dt, foot)
        if not D.ready then
            if M and M.map and at <= #open_ then unpack_() end
            bat.kind, bat.next = "throw_", nil
            return wants
        end
        if not bat.time then
            fold = 0.0
            if D.yaw ~= 0.0 then D.settle() end
        end
        if not bat.time and (hold or back or go) then
            if hold then bat.at, wants = nil, false end                          -- it couldn't begin
            off()
        end
        local aim = bat.aim
        local on = aim and aim.on and S.ON ~= 0
        if bat.time and bat.kind == "aim_" and bat.on == "foot" and (not foot or aim and aim.fast) then      -- he falls, or he has to defend himself: his arms are free at once
            if hold or back then D.drop() elseif bat.thrown then bat.cut = bat.cut or bat.time end
        end
        if hold then
            if wants then                        -- let go: this one is for the first of them, and the move simply goes on
                hold, go = false, true
                bat.goal, bat.at = bat.at or bat.goal, nil
                log(string.format("throw: aimed for %.1f s, now it goes", held))
            elseif not on then
                hold, back = false, true
                log("throw: broken off, back into the belt")
            end
            return false
        end
        if back then
            if on or wants then                  -- he has changed his mind: up again
                back, hold = false, true
                bat.thrown = false
                if bat.o then bat.o.busy = true end
            end
            return false
        end
        if on and not bat.time then
            local f = bat.fight
            if f and f.on then f.out = f.out or 0.10
            elseif ready and foot and bat.rest <= 0.0 then
                local c = d.target().chosen
                bat.at = c and c.h
                hold, held, sway, bat.kind = true, 0.0, 0.0, "aim_"
                return true
            end
            return false
        end
        if not wants then return false end
        local chosen = bat.at ~= nil and S.ON ~= 0 and bat.at ~= bat.close       -- a quick one stays a quick one, it only has somebody to go to
        bat.kind = chosen and (foot or S.AIR ~= 0) and "aim_" or "throw_"
        if chosen and bat.kind == "aim_" then go = true end
        return true
    end

    -- right after it has begun
    function D.begins(on)
        bat.grip, bat.next, bat.t0 = 0.0, nil, 0.0
        if bat.kind ~= "aim_" then return end
        local m = bat.clips.aim_stand.marks
        bat.grip, bat.next = 0.08, hold and 0.0 or m.again
        if on == "air" then skip = 0.16
        elseif go then                           -- the next one straight away: from where his hand is now, up again and off
            skip = bat.again and 0.36 or 0.0
        end
        if skip and skip > 0.0 then
            bat.t0 = skip
            bat.grip = 0.0
            bat.mv = { into = on == "air" and 0.12 or 0.20, back = bat.mv.back, out = bat.mv.out }
        end
        if on == "foot" then bat.spin = nil end  -- toward() turns him
        if hold then bat.rest = 0.0 end
        go = false
    end

    -- how far on the move is now
    function D.time(before, dt)
        if bat.kind ~= "aim_" then return before + dt end
        local m = bat.clips.aim_stand.marks
        if skip then before, skip = skip, nil end
        if hold then
            held = held + dt
            bat.next = 0.0
            if before < m.aim - 0.001 and sway <= 0.0 then return math.min(m.aim, before + dt * S.PACE) end
            sway = sway + dt                     -- he stands ready, but never like a picture
            return m.aim + 0.016 * math.sin(sway * 1.9)
        end
        if back then
            local t = before - dt * 1.15 * S.PACE
            if t < 0.14 and not bat.thrown then put_back() end
            if t <= 0.0 then off(); return 99.0 end
            return t
        end
        bat.next = bat.thrown and m.again or 99.0
        return before + dt * S.PACE * (bat.on == "air" and 1.45 or before < m.aim - 0.05 and 1.6 or 1.0)
    end

    -- a throw begins: his direction, not the camera's
    function D.look(cam, px, py, pz)
        if not vise.native.handle_valid(bat.goal) then return end
        local x, y, z = d.chest(bat.goal)
        if not x then return end
        cam.heading = math.atan2(px - x, y - py)
        cam.fz = math.sin(math.atan2(z - pz - 0.4, math.max(0.5, math.sqrt((x - px) ^ 2 + (y - py) ^ 2))))
    end

    -- towards him: how far to his left, and how far up. Standing he turns round to him
    function D.toward(ped, px, py, pz, dt)
        D.ped = ped
        if D.yaw ~= 0.0 and (bat.walk > 0.0 or bat.kind ~= "aim_") then D.settle() end
        if bat.kind ~= "aim_" or bat.on ~= "foot" then return end
        if bat.thrown or back then               -- it is over: now the game may know which way he looks, a little in each frame
            local h = D.yaw ~= 0.0 and game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
            if h then
                local step = clamp(D.yaw, -5.0 * dt, 5.0 * dt)
                d.face(ped, wrap(h + step))
                D.yaw = D.yaw - step
            end
            return
        end
        local c = hold and d.target().chosen
        if c then bat.goal = c.h end
        local h = bat.goal and vise.native.handle_valid(bat.goal) and game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
        if not h then return end
        local x, y, z = d.chest(bat.goal)
        if not x then return end
        local left = wrap(math.atan2(px - x, y - py) - h - D.yaw)
        -- somebody right in front of him: he doesn't put his arm through him
        local T, near = d.target(), math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
        for i = 1, T.n do
            local e = T.list[i]
            local l = math.sqrt((e.x - px) ^ 2 + (e.y - py) ^ 2)
            if l < near and math.abs(wrap(math.atan2(px - e.x, e.y - py) - h - D.yaw - math.rad(bat.yaw))) < 0.8 then near = l end
        end
        local want = S.CLOSE > 0.0 and smooth((S.CLOSE - near) / 0.55) or 0.0
        fold = fold + (want - fold) * (1.0 - math.exp(-9.0 * dt))
        local up = math.atan2(z - pz - 0.4, math.max(0.5, math.sqrt((x - px) ^ 2 + (y - py) ^ 2)))
        if bat.walk <= 0.0 then
            busy = math.abs(left) > (busy and 0.12 or 0.50)
            if busy then
                local fast = 4.2 * smooth(bat.time / 0.25) * dt
                local turn = clamp(left, -fast, fast)
                D.yaw = wrap(D.yaw + turn)
                left = left - turn
            end
        end
        local wide = bat.walk > 0.0 and S.WIDE or 34.0
        local k = math.min(1.0, 11.0 * dt)
        bat.yaw = bat.yaw + (clamp(math.deg(left), -wide, wide) - bat.yaw) * k
        bat.up = bat.up + (clamp(math.deg(up), -20.0, 20.0) - bat.up) * k
    end

    -- the game is told at once which way he looks, and his body is turned back by as much: nothing of it is seen
    function D.settle()
        local h = D.ped and vise.native.handle_valid(D.ped) and game("ENTITY::GET_ENTITY_HEADING", "h->f32", D.ped)
        if h then d.face(D.ped, wrap(h + D.yaw)) end
        D.yaw = 0.0
    end

    -- the last touch before it is sent: how far he is turned, the folded arm, and his hips. His hips are lower while he stands braced. rows: what is sent to his body
    local ARM = { "skel_l_upperarm", "skel_l_forearm", "skel_l_hand" }
    function D.root(ped, rows)
        if fold > 0.01 and bat.time and bat.kind == "aim_" and bat.on == "foot" then
            local c = bat.clips.aim_stand
            local k = fold * smooth((bat.time - 0.20) / 0.20) * (1.0 - smooth((bat.time - 0.80) / 0.25))
            for _, name in ipairs(ARM) do        -- as he holds it at his belt, a moment after the draw has begun
                local q = bat.rows[name].rot
                local x, y, z, w = M.turn(c, name, 0.22)
                q.x, q.y, q.z, q.w = d.between(q.x, q.y, q.z, q.w, x, y, z, w, k)
            end
        end
        local r = bat.time and bat.kind == "aim_" and bat.on == "foot" and bat.walk < 1.0 and not bat.no_arm and bat.clips.aim_stand or nil
        if r and (rows.skel_root == nil or rows.skel_root == D.row) then
            local f = clamp(bat.time * r.fps, 0.0, r.frames - 1.001)
            local i = math.floor(f)
            local a, b = r.up[i + 1], r.up[i + 2]
            local z = (a + (b - a) * (f - i)) / 10000 * (1.0 - bat.walk)
            if bat.t0 > 0.0 and bat.into < 1.0 then z = D.low + (z - D.low) * bat.into else D.low = z end
            D.row.pos.z = z
            rows.skel_root = D.row
            if D.yaw ~= 0.0 then
                local s, c = math.sin(D.yaw * 0.5), math.cos(D.yaw * 0.5)
                for _, name in ipairs({ "skel_pelvis", "skel_spine_root" }) do
                    local q = bat.rows[name].rot
                    q.x, q.y, q.z, q.w = c * q.x - s * q.y, c * q.y + s * q.x, c * q.z + s * q.w, c * q.w - s * q.z
                end
            end
        elseif rows.skel_root == D.row then
            rows.skel_root = nil
            d.clear(ped, "skel_root")
        end
    end
    D.low = 0.0

    -- something else needs him now. Gives back true when nothing must be thrown
    function D.drop()
        if not (hold or back) then return false end
        if hold then log("throw: broken off, something else begins") end
        if not bat.thrown then put_back() end
        off()
        if D.yaw ~= 0.0 then D.settle() end
        bat.cut = bat.cut or bat.time
        return true
    end
    function D.holds() return hold end
    -- how fast he has to go before his legs are his own again. While he aims and the stick is at rest, a shove doesn't count as walking
    function D.pace(usual)
        if bat.kind ~= "aim_" then return usual end
        local i = vise.input
        if math.abs(i.pad_axis("LX") or 0.0) + math.abs(i.pad_axis("LY") or 0.0) > 0.3 or i.is_down("W") == true or i.is_down("A") == true or i.is_down("S") == true or i.is_down("D") == true then return usual end
        return 2.6
    end
    -- this one runs outside of the batarang's own net: a mistake in it must not stop him from flying
    local root = D.root
    function D.root(ped, rows)
        local fine, why = pcall(root, ped, rows)
        if not fine then
            log("throw: the aim is off, " .. string.sub(tostring(why), 1, 160))
            S.ON, D.root, D.yaw = 0, function() end, 0.0
            if rows.skel_root == D.row then rows.skel_root = nil end
        end
    end
    return D
end

P.clips = {
    aim_stand = {
        fps = 60, frames = 98, marks = { hold = 0.14, aim = 0.5, release = 0.86, again = 1.02, back = 1.14 },      -- CMU 124_13
        bones = { "skel_head", "skel_l_calf", "skel_l_clavicle", "skel_l_foot", "skel_l_forearm", "skel_l_hand", "skel_l_thigh", "skel_l_upperarm", "skel_neck0", "skel_neck1", "skel_neck2", "skel_pelvis", "skel_r_calf", "skel_r_clavicle", "skel_r_foot", "skel_r_forearm", "skel_r_hand", "skel_r_thigh", "skel_r_upperarm", "skel_spine0", "skel_spine1", "skel_spine2", "skel_spine3", "skel_spine4", "skel_spine5", "skel_spine6", "skel_spine_root" },
        up = { 0, 0, 0, 0, -1, -8, -23, -44, -72, -104, -140, -180, -221, -265, -309, -353, -396, -436, -475, -510, -540, -565, -584, -596, -600, -600, -600, -600, -600, -600, -600, -607, -616, -626, -635, -644, -653, -661, -670, -679, -688, -697, -706, -716, -733, -750, -766, -784, -801, -819, -836, -853, -861, -857, -853, -850, -846, -843, -839, -836, -832, -829, -826, -822, -818, -814, -810, -807, -803, -799, -795, -792, -788, -780, -764, -740, -710, -675, -635, -591, -544, -495, -445, -395, -345, -297, -249, -203, -160, -121, -86, -56, -31, -13, -3, 0, 0, 0 },      -- how high his hips are, in tenths of a millimetre
        data = "KP3p/5/1AAAAAPT7x/GNojXeLfbn/p1L4f12/ywfBwqUBmv35e3kBcD4ch2wu0Me7Pxn+noCzPxD/Hj88vxc/eP9AACCWgAAAAAAAPL5rQ29XCfe8glfAdpMTf6l/xIbBAat+lDvWBNj+JX4iNvTP2YsqwB0/gcGUgAM/2f1aABF/+j8cwB6/8D9iQC7/7YNjwD2/ysY"
            .. "DwAYAMAPAAB+pQAAiv31/1n1AAAAAPT7mvG8ok7eGPbe/rNL9/18/yUhLQnvBwT2kuzNBbn4fR0Ouw0fTv2S+lECMv1f/BH8V/13/YT93QCGWuf+AAAAAJ34+g2TXGLe4QleAUlNX/6o/3QcdgVn+UPx+BFD+KL5F9w5QNcsmgCG/voFRAAY/zH1WQBM/8T8YwB+/7j9"
            .. "eAC+/8ANfwD5/zkYBQAcAK0P5/6FpSP/Pv4NANv0AAAAAPT7RvEVo3re8fXO/ttLIP6G/8wksgd4Co7zJOqjBar4eR3kuXwgBP7g+gcC7f2T/Fn7Ef6q/dn8dwKFWuD8AAAAAKv2hw5CXM7exAlXAd1Ngf6v/wAfbQQX9830bw8d+FP7K93hQMMteQCo/uIFKwAs/8/0"
            .. "PgBZ/4P8SACF/6f9WwDC/9INYQD//1IY9P8lAIsP4PyYpYn9Tf8xACP0AAAAAPT7yPCfo7zesPWz/hZMXv6W/1MqsgViDhjwfOZnBZL4QR0muJYiF/9V+5wBB//h/Ej6Kv/1/d375gRwWtP5AAAAAGj0XA++W2zfnglJAXROs/66/90i1gKt8xD6mAv/94797962QVcv"
            .. "SgDb/r0FBQBK/zz0FgBs/yH8HwCQ/479LwDI/+wNNQAHAHcY2/8xAFYP0/nEpRr7ngBgAEjzAAAAAPT7LPBSpA3fWPWP/lpMqf6p/yUxqQNTEzjsA+IjBXP4pRz+tQ8lbADg+x4BZQA+/QP5hgBS/rH66gczWg72AAAAAB7yYhAHWyvgdgk3AfhO8P7H/60nxwCb73EA"
            .. "0Qb/9xAAWeF9QpkxDwAY/5AF1/9v/4rz5f+D/6r77P+e/2/9+f/P/woOAAARAKMYvP9AABYPDvYUphb4FAKVAGLyAAAAAPT7f+8ipWbf6/Rj/qFM+/6+/6s4AwLdGG7oIN3hBFD4fxuRs5cn5gFz/JwA6QGg/av3CQK1/nP5QQvBWenxAAAAAKfvgBEjWvTgWgkkAXxP"
            .. "Mv/V/w0tTv5a61YHlAEo+MwCXuT4Qn40zv9b/18Fo/+Y/8jyrf+d/yn7s/+t/039vf/Y/ykOxP8dANEYmP9TAM8O6fGMpr/0kgPKAIfxAAAAAEH7z+4Fpr7fdfQs/iVNTf/T/0tA7ACAHh3lQ9jJBIP4vhkasfspZwP+/CMAdQP9/WD2kwMW/0L4pA4dWb/tAAAAAPvs"
            .. "nRIVWbXhWAkIAQdQc//i/5UygPtj5ycOf/yC+KMF8Of8Qug3i/+e/y0FbP/C/wnyc/+3/6n6eP+8/yn9ff/i/0YOhv8sAPwYc/9oAIkOv+0np1zx9wT6AM3wAAAAANP2KO7vpgzgDvTM/QZPl//l/2dHUwC/I5zi5NN2BYL6dRf0ri0szwR1/b//5gRM/kL1BAVq/zr3"
            .. "yhFZWPLpAAAAAD7qnhPqV1jieAneAJRQrf/v/9M3ovgj5EIULPgH+V4I7+ttQpY7Sv/c/wAFN//o/1/xO//O/zf6Pv/K/wr9Qf/r/2AOSv86ACMZT/9+AEoO8unTpzbuIAYgAUjwAAAAAJ7tm+3Rp0fg0PM+/YpS0P/0/1JNJgAnKEThhNA6B9b+xxRgrRIu9wXI/Xz/"
            .. "FgaC/m/0NQao/3n2ZBSYV+rmAAAAAIXnZRS4VsritgmjAClR2v/4/0o8KPbn4QEZH/Wk+cUKDvBKQS4/Ev8OAN4EB/8HANzwCP/h/9/5C//U//L8C//y/3UOFv9IAEIZLv+UABoO6uZzqJvr6QY0AQnwAAAAAJTjOO2VqGfgxPO6/BRW8v/9/1ZRbgBbK2fhh85zCcMD"
            .. "3BFqrG0vvQbs/WT/4gaX/gL0AgfF/xb2IxYBVwrlAAAAANzk1xSiVfriCApbANBR9f/+/4A/jfTS4Mgb0fM/+q8M2vOxPztC5/4vAMsE4f4cAJDw4P7u/6z54v7b/+X84f74/4MO7v5VAFUZE/+oAP4NCuXYqN3pUgc4AQjwAAAAAP/aAe09qXDg5PNi/M5Y/v8AAGVT"
            .. "FAF6LQbj3c2nC00IyQ71q0QwHwfn/XH/RweP/vLzagfF/wn2ARefVk7kAAAAAE7i+BS0VO3iZQoGAItS//8AAHdB5fOw4KkcO/TS+hsOKffWPYxEyf5DAMgExP4rAHnwwv72/575w/7h/+T8wv7//4sO0v5kAF8Z//69APgNTuTrqP/oiQcxASXwAAAAAJnT4OzqqW7g"
            .. "IfQu/OVaAAAAAExU0gEsL7Pl6s3PDZsMbQvTqwUxTgfN/ZD/eQd4/gz0oAe2/yX2ZBdSVizkAAAAAN/f7RTSU73iyAql/0dTAAAAAOJCy/MB4X4co/Vp+zsPXfrJO19GsP5TAM4Eqv45AHzwpv7//6L5pv7o/+r8pv4JAJIOuv51AGcZ7v7UAP4NLOTEqJzotQckAUnw"
            .. "AAAAAHXNxuy9qmngb/Qc/F9cAAAAAKpUogKwMBrpLs7cD5YQlQffq/4xcAeu/bT/ngdc/jH0yAeg/0n2oxcCVjvkAAAAAI7d0hTfUnziLgs8//tTAAAAAFFE5fN14eIbbfcH/DYQ1v12OepHlP5nANgEjv5KAIbwhv4MAKz5hv7z//X8h/4XAJwOof6MAHEZ3v7yAAgO"
            .. "O+SBqF3o2wcQAXHwAAAAAKLIsuy6q2fgzfQs/D5dAAAAAIJUwwOcMQvtgs6vEScUNgMHrBwziQeM/dz/ugc8/lj06QeF/3H20xe2VWnkAAAAAFrbrBTbUSrilQvQ/qhUAAAAANpFI/Tn4fsaafmY/BARogHINh1JeP5/AOUEb/5gAJLwZP4dALn5Y/4BAAH9Zf4oAKkO"
            .. "h/6nAH0Zzf4UARQOaeQ0qC3o+Af2AJvwAAAAACPFqezXrGfgQfVg/IhdAAAAAKhTSQXUMRPx1c4zEzwXb/5drDg0mQdo/QYAzQca/oL0AQhn/5r29Bd0VbLkAAAAAEHZfxTOUMjh+Qto/lBVAAAAAGNHsfQb4vQZgvsO/c8RsQXBM91JW/6aAPIEUP54AKDwQv4wAMb5"
            .. "QP4RAA/9Q/48ALYObP7EAIoZvf44ASIOsuTnpwzoDQjaAMPwAAAAAO7CquwArmfgyvWz/EVdAAAAAO5RAgedMa30E89hFNAZd/kWrTo1nwdF/S4A1gf4/av0EAhH/8P2CRg+VQrlAAAAAEnXSxTET1zhWQwH/u9VAAAAAN9I1PXm4eEYmf1o/XkS6glpMBRKQP61AP8E"
            .. "M/6RAK3wIf5DANT5Hv4jABz9I/5QAMMOVP7iAJcZr/5bAS8OCuWep/fnHQi7AOvwAAAAAPLBtuwir2PgafYh/YBcAAAAADZP2AgSMaf3Jc8vFd0bjvRurhs2oAcj/VYA2gfW/dP0GQgl/+v2FBgXVV7lAAAAAHLVFRTHTu3gsQyx/YdWAAAAAEpKlPda4asXjv+j/R0T"
            .. "Nw7LLL1JJ/7PAAsFGP6qALjwA/5XAN/5/v00ACf9Bv5lAM4OP/7/AKIZpP59AToOX+Vhp+znMAiYABPxAAAAABnCzOwpsFTgHPei/UxbAAAAAIBL7AozMCT6/c6VFWMd9O+QsNc2ogf7/H4A3weu/fr0JQj//hP3FxgEVaTlAAAAALrT3BPcTYbg/gxr/RZXAAAAAJRL"
            .. "qPmw4EgWQgG5/coTiRLnKPFID/7oABIF/v3AAMDw5f1pAOb54P1EAC796P13ANUOKf4ZAakZl/6dAUEOpOU7p+nnSQhxADrxAAAAADrD6uwIsTng3fcr/r5ZAAAAAPBGQA0QL2H8ls6aFWAe2Ot9s2o3pwfN/KUA6QeB/SH1NgjU/jr3GRgEVdLlAAAAACfSnxMCTSzg"
            .. "Pw04/ZxXAAAAALJMzPsc4NEUlwKw/X0U1hapJL9H9v3+ABUF5P3VAMPwyP15AOn5wf1SADH9zP2IANgOE/4yAawZiv68AUQO0uUup+fnZAhKAFvxAAAAACHFDu2/sRXgn/iw/vdXAAAAAMBBwQ+mLXr++s1XFdkeTugdt9g3rwee/MYA9QdT/UL1SQip/lv3JxgOVefl"
            .. "AAAAAMHQWhM+TN/fbw0b/RdYAAAAAKJN1P2r32ATcAOU/SkVIRsHIBtG4v0TARcFzv3oAMXwr/2IAOz5p/1fADT9s/2YANsOAf5JAa4ZgP7XAUYO5+U1p9nngggnAG/xAAAAAITHNu1OsujfV/ko/xpWAAAAADQ8aBLuK00AQ83iFOEeVuVPuwk4uwdx/NsABQgo/Vf1"
            .. "YQiB/nD3PxgeVfDlAAAAAJDPChOSS6TfjQ0W/YVYAAAAAF9Olv943wgSzQNs/b4VhB8gGwNEzv0kAR4FuP33AMzwmP2UAPL5j/1pADr9nP2lAOEO7v1cAbQZdP7vAU0O8OVJp8HnrQgEAHfxAAAAAArKYO2ssrDf+/mN/1VUAAAAAII2ERUkKrMBmsxUFJ4e+uLrv9Q3"
            .. "0wdA/OIAIQj4/F/1hAhW/nf3VBg0Vf/lAAAAAJvOqBL5Sn7fnA0i/eRYAAAAAPBOLgGs39wQ3QM9/S0WByQWFohBsv00ASoFnP0FAdjwef2dAP/5cP1wAEf9fv2uAO0O1f1vAcAZYv4JAlkO/+Vfp6zn6gjc/3fxAAAAAEbMju3Qsmjff/ra/9lSAAAAALAwxBebKKQC"
            .. "HszRE0MeXOHYxBk3+AcB/OIATAi9/F/1uAgj/nf3WhhHVRnmAAAAAOjNLhJuSmrfpA0y/S1ZAAAAAGtP8QL73+8P4gMW/XUWmyjpEK8+i/1HATsFc/0VAenwTv2lAA/6Rf12AFf9U/24AP4OsP2GAdAZRv4qAmkOGeZrp6XnNQmv/3XxAAAAAM7NyO22sg7f1foKANtR"
            .. "/v8AALwqzxrYJg8D2ct7EwMeteD2ycE1KAi4+98Aggh4/F31+Qjo/XX3VBhPVS/mAAAAAH/NkhH8SVzfqQ07/VpZAAAAAOlP+gTZ3wsP8QMF/Z0WOC2aC1Y7W/1fAU0FQv0pAfvwG/2xACL6EP1+AGr9IP3FABAPg/2iAeIZJP5TAnwOL+Zrp6zniwl8/3DxAAAAAHvO"
            .. "Ge5PsqHe+vodAGpR+f/+/wglIx4YJA8DrstbE/UdGOHPzoQzYAhl+9kAwQgr/Ff1RAmm/XD3UBhNVSLmAAAAAFPNzxCySUXfqQ09/WpZAAAAAHJQIQdP3+UN6wMK/cEWATJ1BnQ3Kf15AWIFDv0/ARDx4/y+ADb62PyHAH/96fzUACQPU/3BAfYZAP5/ApAOIuZrp7Dn"
            .. "8wlG/2TxAAAAAJzOjO6ksR/e/vogAFRR7v/7/0wg9SD5IK0CcctREwsefeIS0y8wpggH+8wADwnU+0r1nwld/WL3XRhKVeDlAAAAAEPN6Q+kSRbfqA08/WlZAAAAAPNQMwny3pEMtAMW/f4WIDcMAj4z9PyRAXkF1/xTASjxqvzJAE76nvyOAJb9sPzgADwPIf3fAQ0a"
            .. "2v2rAqcO4OV/p6PnaQoU/0rxAAAAAJzOKe/VsJLd+foeAFVR4P/4/xsdMyJ/HlsBD8s/Ey4eEeXZ1vIr+wim+rEAbQl7+zH1CQoU/Un3dxhOVXDlAAAAADDN6Q76Sbnepg06/WNZAAAAAExR9goP32ILUQMa/WMXhTzO/vkuvfyiAZUFn/xfAUTxcfzMAGr6ZfyNALP9"
            .. "d/zkAFcP7Pz1ASgarv3RAsMOcOWsp4nn7grl/ijxAAAAAKDO9e8EsAPd9/odAFVR0P/0/4IbgyGGHOb+mcoZE1oe9eg02gcnXglC+o0A2Qkg+w71ggrN/Cb3kBhdVevkAAAAABTN3Q22Si/epQ04/V1ZAAAAAGxRbgxq32QK3AIS/eUX6EHF/OIqf/ytAbUFYPxlAWPx"
            .. "MvzHAIr6J/yEANL9OPziAHYPsPwGAkcaev3zAuIO6+Tqp3DnfAu0/gHxAAAAAKXO6fBAr3/c9/oeAFRRv//v//ka3x+mGkj8IsrpEpEere3O3LIhyAnY+WQATArB+ub0BAuB/P72nhhxVWLkAAAAAPbMyQy4S4XdpQ04/VdZAAAAADlR5Q3W31cJbAIH/XQYCEex+wcn"
            .. "O/y2AdUFHPxpAYTx7vvAAKr64/t4APL98/vcAJYPbfwXAmYaP/0YAwIPYuQrqGLn/wuB/tXwAAAAAKbO6/GJrhLc9/oeAFRRrP/r/+IaXx7qGG76scnAEtAeXPJD3nIcKApy+TYAtQpj+rr0ews2/NH2phh/VdnjAAAAAN7MqgviTMncpQ02/VBZAAAAAI9Qqg+a4C0I"
            .. "AgIE/QIZyEta+zUj+/u+AfYF3PtsAaXxrvu4AMz6pPtsABT+s/vWALcPLvwlAoYaCf05AyMP2eNnqFrnbgxS/qTwAAAAAJPO6fLYrb/b9focAFtRmv/m//oaJR13F1D5ScmqEhgfe/aa3qgXeAoX+QQADAsQ+oj03gvy+5/2rxiEVVLjAAAAAL3MhQoVTgrcow00/UxZ"
            .. "AAAAAFFPvBHE4QIHmgEO/Y4ZF1Ch+1Mfx/vEARoGp/tuAcnxevuxAO/6cftiADf+f/vRANoP+/swAqka2/xTA0YPUuOaqFHnyQwp/m7wAAAAAFrO2PMqrYXb8voaAHFRh//h/ycb/xtaFpH48MikEnIf0Pn/3W0TuArK+Mz/UwvJ+VL0MAy4+2j2tBiEVdXiAAAAAH/M"
            .. "XAkvT1jbow01/VZZAAAAAIZNCBS64nUFPgEd/R8a41Nc/DsboPvIAT8GgPtvAe7xU/usABX7SvtZAF3+WPvMAP8P1fs4As0aufxnA2sP1eLFqEznAQ0M/irwAAAAAATOqvR9rF/b8foYAJFRdP/c/10buRqLFe33sMioEuAfhfzJ3OcP3gqY+If/fQub+Q30YQyR+yT2"
            .. "qRiDVWriAAAAACzMGQgnULLaog03/WpZAAAAADxLlRbm4gMD+wAv/bMaGldR/YcWjfvGAWgGbftsARfyQfumAD77OftSAIb+RvvHACgQwvs5AvUap/xtA5QPauLlqFfnGg32/djvAAAAAKXNYPXPq03b8/oXALNRYf/Y/4gbSRnjFDf3iMiyEl8g3/4b2/8M6wp5+DT/"
            .. "jQt9+bvzdgx2+9H1hxh/VQ3iAAAAANzLxwbyUB/aoQ05/YBZAAAAAGNIBxlh4hUA1QBK/UMbnVlr/kMRi/vDAZUGa/toAUTyP/uiAGv7N/tOALP+RPvDAFQQv/s1AiEbo/xrA8APDeL4qHnnIw3d/X7vAAAAAEXN+PUhq1Db+voYANRRTv/T/5Ib3BcqFFb2cci8EvIg"
            .. "xgDh2IMK6Apf+Nn+jQtj+WHzegxd+3f1Txh7VbbhAAAAAJPLhAWKUavZoA05/ZRZAAAAAANF7xqo4YP9yABr/dYbUFvF/6ULkfvCAcMGcftoAXHyRvujAJn7PftQAOH+SvvEAIIQxfs0Ak4bqfxoA+4PtuECqbHnFw3E/R/vAAAAAObMY/ZzqmrbBPsbAPNRO//O/3cb"
            .. "TxZeEzP1Z8jAEpchCgIs1n8I0gpO+Hn+eQtQ+QHzaQxG+xf1ABh4VWLhAAAAAE3LUAT/UVPZng06/adZAAAAAFpBgBwW4Y37zgCP/XMcElx8AYAFo/vEAfIGg/trAaDyV/upAMj7TvtXABD/XPvJALEQ1/s0AnwbuvxiAx0QYuEHqQDo8Qyo/bvuAAAAAIXMnfbOqZvb"
            .. "FPsfABBSKv/K/0IbaBTGEtfzZ8i8ElMiswIz098GpApF+BT+SwtD+Z3yPgwy+7P0mRd5VQ7hAAAAAAvLNQNdUhbZnA06/blZAAAAALM9Nx6p4Oz55wC1/Rwdx1uYA73+xPvJASAHpPtzAc7ydvu2APb7bPtmAD7/e/vVAN8Q+fs2Aqkb2vxZA0sQDuEJqWfovgx9/Vju"
            .. "AAAAACPMtPY2qd/bKfsmACtSHf/G//sakxKSEp/ycsixEioj3wIr0D0FZAo1+LH9DQst+TryBAwS+1D0Fxd7VbbgAAAAAMrKVgKvUv3Ymg06/clZAAAAAE06GCA74D34FAHf/dgdiVopBsb37PvXAUsHyvuEAfnymfvNACH8jvt/AGr/n/vrAAoRIvw/AtQbBf1WA3YQ"
            .. "tuAIqenoigw//fztAAAAAMDLrfahqDbcRvsvAERSFf/E/6AahBGaEu7xjciXEiUkkwIWzU8DGgoT+FX9xgoE+d3xxQvf+vPzbhaEVV/gAAAAAIzK2AECUw/Zlw05/dpZAAAAACI35yHR31z2XwEL/qseqlg0CRTxE/zxAXEH7/uhAR7zufvwAEf8q/ukAI//wPsNAS8R"
            .. "S/xWAvkbM/1eA5sQX+ADqZLpTwzz/KHtAAAAAGHLffYAqJ/ccfs/AFhSEP/D/0kaPRGpErzxychaEkUl9gH4yTQBxAnp9/r8dArS+IPxfAug+pnzjBWdVRrgAAAAAEvKxAFiU03ZlQ06/e5ZAAAAAOAzniON36P04AEo/pcfeFakDMrqOvwWAo8HE/zIATzz1fscAWX8"
            .. "xfvTAK3/3vs5AU4Rdvx2AhccZf1wA7oQGuD9qHTq/guk/ETtAAAAABDLG/ZMpxbdsvtXAGRSDv/D/ykaKRHXEtvxQ8niEXsmYQHOxjn/WAnE95z8DAqk+CXxHgti+jvzXhTaVRHgAAAAAADKFQLZU7DZmA1A/QtaAAAAADYwACWR31rzvgIc/oogQlRHEOfkYvxAAqgH"
            .. "OPz1AVXz8/tPAX783vsHAcb//PtrAWYRovybAi8cm/2FA9IQEeDzqKLrgQtV/OnsAAAAANDKhfWJppTdCfx5AGRSDv/D/24a3xBpEzTyHsotEbknLAGIw6v9xQiz90H8ewmG+Mrwkwos+uDy2hI6Vm/gAAAAAK7JuwJwVDDanw1N/TdaAAAAABgsgSXK31/yGgTf/WMh"
            .. "ZlLEE0rflvxxArkHaPwrAmbzGfyLAY/8APxGAdf/JPymAXcR2vzHAj8c3v2eA+MQb+DZqCbtuwoJ/KHsAAAAAJXKx/TDpRDedfyiAFtSE//E/0EbRxBfFJzyfMtfEBApnQEfwLn88gfG9/r7pwiG+ILwwgkJ+pjy8hClVkDhAAAAAGDJogMxVcLaqg1e/XBaAAAAAMwn"
            .. "1SSp32PxFAaU/Q0i9lDAFq/Z5PyyAroHsPxxAmbzVfzdAY/8N/ycAdj/Yvz2AXgRL/0AA0AcQP65A+QQQOGTqA7vkwnI+3zsAAAAAEnK+fMNpYDe9fzUAEtSHv/H/7ccSA9VFc/ygs2JD5wqsAKWvGz8ywYL+Nf7ewew+F3wkwgC+nPyhw4JV5riAAAAABDJxAQkVmnb"
            .. "tg10/bpaAAAAAM0jNCOU3jTwzghO/YIiiE84GePTVv0FA54HHP3NAkvzsPxJAnT8ivwOArz/wPxgAlwRqf1HAyUcyv7XA8kQmuIRqHnx8Aee+3jsAAAAAADKJvN8pN/elf0RAS1SL//L/9AekA3sFcfyVdBjDi4sUQT5uA79PwWb+Nf75AUb+Vvw8AYp+nHyhwuNV8Lk"
            .. "AAAAAJnIQwZJVz3czg2Z/SBbAAAAALsgRiHO3BbvdAy//LQiwE2kG6vN7v1bA2QHrP0vAxDzLv3CAjn8//yPAoL/Qf3VAiIRSf6NA+wbeP/pA44QwuRwp3n0xAWc+3zsAAAAAPLJUvIjpC7fW/5cAfJRQv/Q/2whxwo9Fsvy5NOKDEgttQZttWP/SQOL+d772wPe+V/w"
            .. "zgSU+nbyGwhnWPjnAAAAALjHWwiLWGnd9Q3L/YpbAAAAAAcf7R8c27nu6xBk+5Yi7UvwHlLHrf6aAxkHZv59A8by2P0tA+/7ov0FAzf/7v08A9kQDf+4A6QbQADVA0UQ+Of7puX3HgPG+23sAAAAADDKefEKpG7fNf+uAZxRVP/V//IjugeJFmHzytcECqMtsgk0ssoD"
            .. "+QDX+tL7bwHz+lHwPQJA+2nypQSTWfrrAAAAAD7GCAuqWeXeHg7z/bhbAAAAANweQyDM2RnvqxUg+U4ifUqJJODCmf+zA9cGT/+oA4Tyt/5+A6z7e/5lA/T+z/6GA5cQ+v+4A2MbIQGLAwMQ+uvqplv7NQAH/E3sAAAAAJbKqPAqpKPfCQD8ATlRZ//Z/+IlegayFhf1"
            .. "c9s9B4stuQx4r5QJdv5V/LT7zf41/DLwb/8Q/EnydAHOWvjvAAAAAEfErA02WjLgNg75/X1bAAAAAHMgjCMo2UrvABpp9j8ie0kULb7DrQCuA6cGYwC5A1XyxP+8A337g/+2A8X+3v++A2gQDQGYAzQbHAIXA9MP+O89p4z+bv07/CDsAAAAAPPKC/BkpMvfvQA9At5Q"
            .. "ev/e/x4opwevFqf3Xd6vBHktuQ9RrT0PDfy5/YX7Rfxg/QTwwPzN/Bvyvv7bWybzAAAAABTCgg+QWbTgKg7K/c1aAAAAAMIjQik92oDvYR3Y88QiLkmpNiHMyAGiA5AGfgHDAz7y2gD1A2X7lAABBK7+9gDuA1AQJQJuAx0bGgOZArwPJvPOp0IBNvs9/NjrAAAAACTL"
            .. "yu+IpOnfQQFsAqFQjf/j/0QsDwn0Ftz5KOCzAqwtBRPmqzUTDvqw/jv7Mvoo/rzvk/o8/dLxwPyjXAT1AAAAANS/dRA0V1bg8g1c/a1ZAAAAAKYn1y1c3ujwcx/V8QYkp0rSPTPbvAKcA5cGcQLQA0byyAEqBG37fgFGBLX+5QEdBFcQFwNPAyQb9gMxAsMPBPVsqEAD"
            .. "v/n/+3TrAAAAABrL9u94pPrfkwGJAotQn//n/5oyqQiFF0D7ueBkATwuohZXq4IUoPgc/9P6vfhz/lbvFvlJ/WzxivsrXXX1AAAAAKa9JBHRU3ffjg2v/C9YAAAAAPIpQC7s5WXzLSCJ8AMmoE6RQGLucAObA7cGJQPeA2bydwJVBI37KgJ9BNX+lQJDBHcQygM8A0Ib"
            .. "mwTnAeIPdfX8qHYE5viw+//qAAAAAPzKgPBCpPnfyQGcAoVQsv/s/505aweZF6v8jOCAACUvJhqpqywTu/cy/1v61vd0/uHuM/gk/ffwtPqFXe/0AAAAAKy76REJUYneDw3X+25WAAAAAJQotCqr7uj1JCDO74MoZlMfP+0C5wOUA9gGnAPgA4fy7AJrBK77nQKbBPb+"
            .. "CwNWBJYQQAQpA2EbBQWxAQIQ7/R5qUwFX/ic+5HqAAAAABvLOfEWpOnfBQKwAlxQxf/x/1M/wQflFqv+kOCR/z8w1BywrEEQOfdc/+r5UPeS/nHuqvcs/YfwjPnFXV/0AAAAABK6bxIpTxLejgz6+olUAAAAAEQjHiRe9A/4YCBH7wIr2lbbOgIVLAR9A+IG4wPOA5Ly"
            .. "NANlBLn75gKaBAH/UwNOBKEQggQLA2wbOgWAAQ0QX/TmqXQG5/fl+zfqAAAAAJTL3/EOpNXfVgLJAvxP1//2/85CgAosFsQAXeFp/j0x9h3freAM7PbR/4/5+vYA/xfuQ/eK/S3w0/f3XXv0AAAAAOW4chIvTV/eHgw7+rRSAAAAAAAcPBpg9VL6biGl7vgsyVnCNVoh"
            .. "SgRbA9wGBASvA4vyWgNLBLP7DQODBPr+eAMzBJsQnATmAmUbSAVUAQYQe/Q/qi0IcvdX/OzpAAAAACvMSfIcpMvfpwLiAopP6P/6/1JERA41FjUCsuJD/ekxNR1zrnwJtPZrAEL5tPaU/8zt5vYR/uHv+/UaXjb1AAAAAA24GxKdSknfyQuq+SNRAAAAAJ4V3w5Y85j8"
            .. "9iLp7S4usF21MbsnVQQ8A9oGEQSQA4nybAMwBLD7IQNpBPj+iQMXBJgQpATGAmMbRgUzAQQQNvV/qgUKD/e1/KDpAAAAAKDMcvIjpM7f4QLzAi9P9v/9/3hEDBEjF8EC+uN5/FkywBoDrv4FhPbqAPT4efYOAH/tl/aA/pPvgvQdXgT2AAAAAIa3rhHPR3DgjgtF+fxP"
            .. "AAAAADQSigfs79D9WyRi7c4ucGEhL3IqXwQpA+cGHAR+A5byegMfBL37MANaBAX/lwMHBKUQrASyAnAbRwUeAREQBPaZqn4Lz/bu/FrpAAAAANvMdPIcpNjf/QL6AvZO/v///7JDhRG5GIkC3+Q4/M0yNhfArFsCY/Y6Aa34UfZbADjtY/bF/k3vh/PyXXX2AAAAAFe3"
            .. "WRFlRX/haQsH+VRPAAAAAAcSfgcv7Jn9VCVd7R4vFGNjLS4sawQgA/wGKAR2A6zyiAMaBNP7PgNVBBv/pAMBBLsQtgSoAoUbTgURAScQdfaAqnkMs/YU/SrpAAAAAOPMZvIRpOLfAAP6AtxOAAAAAHFCcg/OGq4BXOVs/GUzdBM6q9z+WvZoAXz4RPaIAAjtT/bv/h3v"
            .. "7fKdXW/2AAAAAG23MhHPQzziVAvj+BNPAAAAAKYTMQtM6e785yXY7VQvPmIQLDUucQQaAxMHLwRxA8LykAMVBOn7RgNRBDH/rAP8A9EQvAShApsbUQUJAT0Qb/Y6qhMNsPY2/RPpAAAAAM3MUfIPpOzf9AL2AtROAAAAAAxBtws+HTYAgOXe/BU0TRAGqhz8Z/aHAWX4"
            .. "TfaoAPHsU/YR/wXvmPI2XQz2AAAAAJ63ORFFQ4riQQvD+PdOAAAAAI4VEw2y57b8Iyab7pgvMV/MKsAwcgQNAyYHMQRkA9XykwMJBP37SwNFBEX/rwPwA+QQvASVAq4bTQX9AFAQDPbiqWgNufZe/QrpAAAAAK7MNvIRpPPf4gLwAtZOAAAAAIA/2geZHzv+YOVn/cQ0"
            .. "Wg6Gqb76gPaoAVz4ZPbLAOnsZPY2//3udvLQXGv1AAAAANK3ZxHHQ2LiKwud+NdOAAAAAFsX2QsR59j8GSZ17/YvJFpoKZszcQT2AjUHMgRNA+TymAPyAwz8UQMvBFT/tAPZA/QQuQR+Ar0bQwXoAGAQa/WNqYoNyvaP/QfpAAAAAI3MGfITpPjfywLoAt9OAAAAAKo9"
            .. "TAULIR38EuX1/WI1xw3Kqej6pfbMAVr4hfbyAObsfvZj//rufPJ0XK/0AAAAAAS4rxH/RO3hFAt2+LVOAAAAAEYZcgoM5+T83iVM8FowCVR9KBs2cATUAkIHNAQrA/DynwPSAxj8WgMPBGD/uQO4AwARtARcAskbNAXKAGwQr/RCqYQN6fbE/QfpAAAAAGvMAvIXpPjf"
            .. "swLhAutOAAAAAI07zQS9IHb6tuSD/t81SQ6kqiL81/bvAVn4tPYaAeXspvaS//nun/IiXPzzAAAAADS4AhJwRmTh/wpR+JROAAAAAGQb9As657n8jyUS8aowFU68KN03aAStAksHLwQDA/ryoQOpAyL8XwPnA2r/ugOQAwkRqQQ2AtMbHQWpAHUQ/PP9qGENGPf9/Qjp"
            .. "AAAAAEzM9fEjpPXfmwLZAvlOAAAAAEc5TQZSHtD5ZuQL/zU2Wg/Sq8j9GvcOAlv49PY+Aebs3/bA//vu0/LZW23zAAAAAGS4VBLLR+7g7Qoy+HZOAAAAAGQd4g9m5538QiW98dQwx0gjKvk4VgSDAlMHIATYAgLzmgN9Ayr8WwO6A3L/sgNjAxERkgQOAtsb/ASKAH0Q"
            .. "bfO8qC0NVvc4/grpAAAAADXM8fE6pPHfgwLRAgZPAAAAAP82UAkoGlH6J+SH/2M2lRAerXr/bPcoAl74Q/dgAensJ/fu//3uEPObWwfzAAAAAJK4oRL6SJXg3goa+F1OAAAAALMekBKl5wX9ASVK8tgwEEROLJ85OgRZAloHCASsAgjziQNNAzH8TQOJA3n/oAM0AxkR"
            .. "cgToAeIb0QRvAIUQB/OBqPAMmvd1/gnpAAAAACLM7vFcpO3fbALJAhJPAAAAAOU0TA0hFav79OP7/3A2xBFlriEBw/dCAl74mPeCAejsdvcdAP3uWPNnW8LyAAAAAL+45RIJSlbg0woG+EZOAAAAAOkeKBEK6BL+xiS98r8wzD/nLug5GwQwAmEH6wOBAg/zdAMdAzj8"
            .. "OwNYA4D/iQMFAyARTgTCAekbowRWAIwQwvJKqKgM3Pez/gPpAAAAABHM5PGEpOvfUwLCAh9PAAAAAB8zsBEmEDv9xONsAGY2vBKGr7ICGvhdAlj47PekAeLsw/dNAPburfM4W4/yAAAAAOu4IxP/SizgyQr29zJOAAAAACweZQyX6GD/iSQi85Ew8ju6Mdk5/AMIAmkH"
            .. "0ANXAhfzYAPwAj/8KwMpA4j/dAPYAigRLASdAfEbdwQ+AJQQj/IVqFMMHfju/vfoAAAAAPzL0vGtpOzfOQK5Ai9PAAAAAMUx5xXDC2D+luPkAE42TRNksAsEbvh1Ak34PfjEAdbsDvh6AOvuDPQKW2byAAAAABy5WRPgSxbgwgrs9ytOAAAAABsd6Ac06VsASiSE800w"
            .. "ajidNIU53gPjAXMHtQMwAiDzTAPEAkj8GgP8ApH/XwOtAjERCwR8AfsbTQQoAJ0QZvLep/QLXfgj/+3oAAAAAObLt/HRpO7fHgKxAkBPAAAAANMwXBklCL3+bONgAS82WBP2sA8Fv/iKAkP4jPjgAczsV/iiAOHucfTaWkbyAAAAAGW5ixO6TA7gxwr391VOAAAAAFsc"
            .. "lAa76cgACiTr8+ov6jRhNwY5wQPBAXwHmgMLAinzNwOcAlH8CAPTApr/SQOGAjoR6gNdAQQcJAQVAKYQRvKkp48LmPhT/+roAAAAANDLkfHwpPTfAwKoAlFPAAAAACkwmhtiBVj+TOPdAQo23RI/sckFCfmbAkD41Pj4Acnsm/jFAN7u1PSpWjHyAAAAANO5uBOcTQzg"
            .. "2Qon+NBOAAAAABEcvAcj6gABviNY9FgvQTHyOVI4pAOiAYMHgAPqATDzIwN3Aln89gKtAqH/NANhAkIRygNBAQsc/QMFAK4QMfJppywLzviB//PoAAAAALvLX/EHpfrf6AGfAmFP/v8AAKIvehytA4X9OuNWAtY19RFOsV8GTfmoAkj4FvkMAtXs2PjlAOnuOPV7WjPy"
            .. "AAAAAGu63hOSTg7g9QqB+J5P//8AAOAbVwh06qIBVyPD9I8uXy1vPEU3iAOFAYgHZgPLATfzDgNUAl/85AKJAqX/HgM/AkURqwMoAQ4c2AP3/7MQM/Itp8gKAvmr/xPpAAAAAKnLKfEUpf/fzgGWAnFP+v///zcvKhw0A6X8PuPKAog1zxAwseIGjvmqAmP4VfkYAvrs"
            .. "E/n+AA3vnvVSWlnyAAAAACu7+ROiTxbgGAsD+bJQ+////2sbPwad6uIC1CIj9YMtKSn/Psg1aQNoAYcHSQOtAT7z9gIyAmL8zgJlAqT/BgMeAkARiQMRAQkcsAPs/7MQWfLxpmIKOPnQ/0zpAAAAAJrL9vAWpQHgtAGOAoFP8//9//0uCxv1A/v7W+M2Axw1nw/2sFIH"
            .. "zfmcApT4k/kYAj7tTvkOAU/vBfYvWqnyAAAAABG8BBTKUCjgQAup+fpR9f/+/7MaFQKP6lIEPSJz9TYsqSStQdAzRANKAYEHJQOOAUXz2AIOAmP8sgJAAp3/5wL9ATMRYgP9APsbgwPm/68QqfK2pvsJb/nw/5zpAAAAAJfLy/ALpf/fmwGFAoxP6P/6/wQvdhm8BZ37"
            .. "jOOdA5I0lg6vsLcHCfp/Atn4z/kLAp3tifkTAavvcPYQWhzzAAAAACK9ABQBUkXgagto+mJT7f/8//MZWP5i6lIFkiG69asqESBmRFsxGwMsAXYH/AJwAUzztALrAWP8kQIbAo//wwLdAR4RNgPrAOQbUQPl/6cQHPN6ppAJpfkLAAHqAAAAAKPLqvD4pPnffAF7ApdP"
            .. "2v/2/0wvlhcsCID7zOMCBOMz2g1ssCwIQ/pUAi75B/rzARXuwfkPAR/w5Pb0WajzAAAAAHO+7BM6U2ngkgs6+89U4v/6/04Z0fxD6pQF0SD/9eIokRsCR34u8AIOAWcH0QJSAVXzjgLHAWH8bQL2AX7/nQK+AQIRCQPcAMYbHwPm/5wQqPM+phwJ2vkjAHbqAAAAAIbL"
            .. "kvDfpPDfRQFoAsxPyv/y/8EvbRXcCor7HeRzBBYzfg08sMsIefofApH5PfrTAaHu+PkEAabwaffdWUH0AAAAABLAxhNqVI/gtQsU/ClW1f/3/6QYBf1g6kMF8h9E9twmZRdpSUkrxwLvAFYHpgI0AWDzaAKjAV/8SgLRAWn/dwKeAeAQ3QLNAKIb7QLn/48QQfQGppcI"
            .. "Dfo7APfqAAAAAOnKgvDEpOPf4ABHAmBQt//t/0MwCxNtDbD7i+T/BEEyfA0lsJwJrfrhAf35cfqtAT3vLPr1AD3xAvjMWeH0AAAAAAHCkROHVbLg0wvw/GJXxf/0/7AXEP3L6ssE8x6H9qAk3hOdS78noALNAEMHfgIUAW7zRQJ+AV/8KgKrAVP/VQJ/AbwQswK9AHob"
            .. "vALo/4EQ4fTSpf4HQPpRAITrAAAAAMDJePCmpNTfSwAUAl5Rov/o/7AwpBCUD/77F+WmBWcxwA0psJUK4PqcAXH6o/qCAefvYPrjAODxrPjAWYP1AAAAADjETxOMVs7g6AvI/XBYtf/w/0sWX/t463oE2R3J9joiORGmTdkjewKpAC8HVwLzAH/zJAJZAV/8CwKFATz/"
            .. "NAJfAZQQiwKtAE8bjQLo/3MQg/WlpVQHdPpmABnsAAAAAD3IdfCHpMLfkP/QAapSiv/i/+kwdA4TEXf8weVdBn4wMA5IsKQLE/tQAe361vpRAZzwlfrLAI7yXfm2WSf2AAAAALHGAhN1V+Dg9QuW/kpZov/s/5cUtvdU7E8ErhwL97Ifmw+HT5EfVwKFABoHMQLRAJLz"
            .. "AwI0AWD87QFgASL/FAI/AWgQZQKdACEbXgLp/2QQJ/Z7paMGqvp4ALfsAAAAAJzGd/BnpK7fuv56ASVUcv/c/90wqgzNEQL9guYaB3Avvw6AsLoMRvv7AG/7CfsaAVzxyvqvAEfzEvquWcz2AAAAAGHJrRJBWObg+AtU/+tZj//o/+IS9PJA7RgEehtL9xQdFg83Udoa"
            .. "NAJgAAQHCwKwAKbz4gEOAWH8zgE6AQj/9AEgATsQPgKOAO8aLwLq/1UQzPZVpe4F4/qGAFvtAAAAABjFf/BGpJjf0v0WAa9VWP/V/4QwYQvUEXP9UefNByUuag/WsNcNefueAPX7PPvbACXyAfuNAAf0xvqpWXH3AAAAADvMUhLyWN/g8Qv//01aev/k/3cRxe7z7YQD"
            .. "QhqG92oavw5nUoMWDwI7AO0G5AGPALzzwQHpAGP8rwEVAez+0wECAQsQFwKAALwaAALs/0UQcfc0pToFHfuRAATuAAAAAOjDjfAlpIDf5PymAC1XPf/P/9svngpYEa79JehsCIosMxBMsf8OrPs5AID8cPuWAPPyOftlAM70dvunWRf4AAAAACzP8RGJWcrg3AuQAGxa"
            .. "ZP/f/4AQvuwy7koCCxm398EX+Ay3Uv0T6wEWANYGvQFtANPznwHDAGb8kAHvAND+sgHjANoP7wFyAIca0AHv/zQQF/gbpYoEV/uXALDuAAAAADnDn/AEpGff+fswAIZYIf/I/+cuUQqKELL99ujuCJAqFhHjsTAQ3fvO/wz9ovtLAMbzcfs4AJj1H/yqWb34AAAAAB/S"
            .. "jBENWqrguAsEAUZaTv/b/w8QuOwo7oUA3hfc9yUVuAlHUkMTxwHw/78GlgFMAO3zfAGeAGn8cAHKALT+kAHFAKgPyAFlAFEaoQHz/yUQvfgIpeEDkvuaAF3vAAAAAC7DtfDjo03fF/u5/6VZBf/A/68tXQqND4n9v+lRCSsoCxKVsmMRDfxe/5j90/v7/5r0p/sGAGP2"
            .. "v/yxWWb5AAAAAPbUIxGBWoHggwtWAdtZOP/W/yoQjO037o7+vxbz96YS9AV0UWUTogHL/6kGbgEsAAf0WgF6AG78UAGmAJn+bwGoAHcPoQFZABsacgH3/xYQZvn7pEEDzPuYAAnwAAAAAN/DzvDDozLfRPpH/3xa6f65/0csoAp7DjP9duqSCVslChNbs5ISOvzp/iL+"
            .. "Avyo/2313fvQ/y33Vv26WQ76AAAAAKTXuxDnWlHgPguJATZZIf/R/8gQxO6a7qT8sRX+90oQBgJlUAoUfwGn/5UGRwEMACT0OAFWAHX8MQGCAH/+TgGLAEcPegFNAOcZQwH8/wkQDvr0pKoCBPySALDwAAAAAGHF6fCioxffhPng/vtazf6y/8Qq9QpoDbX8F+uwCSQi"
            .. "DBQttLoTY/xy/qn+LvxR/zz2D/yW//T34v3HWbT6AAAAAEbaUxA/Wx3g9AqqAWxYCv/M/78RYPBa79/6uhQA+AMOAP4nTykVXQGD/4EGIgHs/0L0GAEzAH38EwFgAGf+LwFvABkPVgFCALQZFwEAAP0PtPrzpB4COvyIAFPxAAAAAMPHBfGBo/ze2PiI/hlbsf6r/zwp"
            .. "PAthDBf8neusCYseEBUEtdkUifz5/Sr/Vvz4/gX3P/xZ/7T4Yv7WWVT7AAAAAAPd8A+IW+XfrQrBAYtX9P7I/+ISUPJn8EH53xMA+L8L+fnFTbkWPgFh/3AGAAHO/2H0+gASAIb89wA/AFD+EgFVAOwONAE3AIMZ7QAFAPMPVPv2pJ4Ba/x7AO7xAAAAAA3LIfFho+Le"
            .. "QfhF/s5alv6k/7onZgtsC2r7CuyKCZ8aEhbate8VqvyC/aX/evyf/sf3avwb/2350/7nWe37AAAAAObfkw/FW6zfbgrTAZdW3v7D/xAUdPSt8cT3JBMA+HwJA/ZKTKcYIgE//2AG4ACy/4D03gDy/5D83gAgADv+9wA9AMEOFQEtAFQZxwAIAOoP7fv+pC0Bl/xsAIHy"
            .. "AAAAAD7PPfFBo8jev/cX/hdafP6e/0wmbQuNCrr6YuxKCW8WEBestv0WxfwN/RkAmPxH/n/4j/zd/h36Mv/5WX78AAAAAOviPg/3W3LfOArdAZBVyf6//zMVrfYQ82X2kRIB+D0HLfK/StwaCQEg/1AGxACX/5/0xgDV/5r8yAADACb+4AAmAJgO+gAkACcZpAAMAOEP"
            .. "fvwJpc4AvvxaAAvzAAAAAEzUV/Ejo7DeUfcA/vNYY/6X//YkVgvFCRL6p+zyCAoSBhh3twQY2/yc/IQAsPzx/Sz5r/yf/sL6gP8MWgf9AAAAABDm8A4hXDrfDArgAXVUtf67/0MW5fh79CT1KRIF+AUFhO4sST0d8wAC/0IGqwB+/730sQC7/6T8tADp/xT+zAASAHIO"
            .. "4QAbAPwYhQAPANoPB/0WpYAA3/xIAIvzAAAAACnab/EHo5ne9Pb//WRXS/6R/70jKgsVCXf53+yFCIIN8xg4uAQZ6/wx/OgAwvyh/c35yfxk/lv7vP8eWor9AAAAAE7pqg5DXAXf7QnbAUhTov63/zsXEfva9QH08REN+NUCE+udR60f4ADn/jYGlQBo/9r0nwCj/6/8"
            .. "owDS/wP+uwD//04OzQAUANQYagARANMPiv0kpUQA+fw1AP/zAAAAALvghPHtooTeqPYT/m5VNf6M/6Yi9Ap9CO74De0ICOgI0hnsuPwZ9vzP+0EBz/xW/WD63Pwt/uf76P8xWgX+AAAAAJ7sbQ5fXNPe2wnMAQxSkf6z/xoYKP0a9/ry6hEa+LMA4+caRhYi0QDO/ioG"
            .. "gwBU//b0jwCN/7n8lQC9//T9rADv/y0OvAANALAYUwATAM4PBf4zpRgADf0kAGb0AAAAANznlvHWonHebfY6/hxTIf6H/7QhvAr8B3v4Me1/B1UEohqRuega+/x3+5AB1/wS/eT66vz6/WT8BgBCWnb+AAAAAPDvOg53XKje1gm0AcZQgf6v/98YIP8v+A7yExIt+Kf+"
            .. "/+SuRGQkxQC4/iEGdABC/w/1gwB7/8P8igCs/+b9oQDi/xAOrgAHAI8YQAAVAMoPdv5Cpfr/G/0UAMD0AAAAAELvpfHBomHeQ/Zw/oNQEP6C/+kgigqRBx/4T+3wBu//XhskusQb/fwq+9QB2vzY/Fb78/zO/dH8FQBSWt3+AAAAADDzDw6LXILe2gmXAYFPcv6s/4cZ"
            .. "7wAP+ULxWhJF+Lf8beJjQ4QmvACl/hkGaQAy/yb1eQBr/8z8ggCd/9v9mADW//YNowACAHMYMAAWAMYP3f5Rpev/I/0GAAv1AAAAAPH1sfGwolLeLPap/gJOAP5+/0cgYAo6B9r3au1tBjD8BBykuogc+/zp+gwC2vym/Lf79/yo/Sz9GgBhWjj/AAAAADD27A2bXGPe"
            .. "4Ql7AVFOZv6q/xAaiAK4+ZnwqBJe+Pn6N+BAQmMotQCU/hIGYAAl/zv1cgBe/9T8fACR/9L9kgDN/+ENmwD+/1sYJAAXAMQPOP9epeb/KP37/0b1AAAAAD76uvGiokfeJvbT/lFM9P17/8wfPwr2Bqr3iu0VBtj5kBwNuzAd9/y1+jkC1/x+/AT89/yK/Xb9FwBtWoT/"
            .. "AAAAAHP40g2oXEre6AlnAWtNXP6o/3sa4AMt+hXw7RJv+Kf5ZN5OQfMpsACH/g0GWgAb/0z1bQBU/9z8dwCH/8v9jgDF/9ANlQD7/0gYGwAXAMIPhP9qpen/Kf3y/3P1AAAAAMP7wfGYoj7eKPbj/rJL6v15/3cfJQrFBon3sO3xBfj4/Bxdu7Qd8/yO+lkC0/xh/D78"
            .. "9vxz/az9DwB3WsD/AAAAAJH5vw2yXDje7QlfAfxMVP6m/8ga6wR1+rTvIRNw+PH4/9yVQCUrrgB+/goGVQAU/1n1agBM/+H8dQCB/8X9iwDA/8MNkgD4/zoYFQAYAMEPwP90pfH/Kf3s/4/1AAAAAPT7xfGRojjeK/bm/p1L5P13/0YfEwqmBnb30O3oBcv4RR2Ruw0e"
            .. "7/x1+m4Cz/xO/GL89Pxl/c/9BwB+Wuj/AAAAAN/5tA25XC3e8AleAd9MT/6l//ganAWb+nXvQxNp+K/4FNwbQO8rrAB3/ggGUwAP/2L1aABI/+X8cwB8/8L9iQC9/7sNkAD3/zAYEQAYAMEP6P96pfn/KP3p/5/1AAAAAPT7x/GNojXeLfbn/p1L4f12/ywfBwqUBmz3"
            .. "5e3kBcD4cR2wu0Ee7Pxn+nkCzPxD/Hf88vxc/eL9AACCWv//AAAAAPL5rg28XCfe8glfAdpMTf6l/xIbAgas+lHvVxNj+Jb4i9vVP2MsqwB0/gcGUgAM/2f1aABF/+j8cwB6/8D9iQC7/7YNjwD2/ysYDwAYAMAP//9+pQAA",
    },
    aim_move = {
        fps = 60, frames = 98, marks = { hold = 0.14, aim = 0.5, release = 0.86, again = 1.02, back = 1.14 },      -- CMU 124_13
        bones = { "skel_head", "skel_l_clavicle", "skel_l_forearm", "skel_l_hand", "skel_l_upperarm", "skel_neck0", "skel_neck1", "skel_neck2", "skel_r_clavicle", "skel_r_forearm", "skel_r_hand", "skel_r_upperarm", "skel_spine0", "skel_spine1", "skel_spine2", "skel_spine3", "skel_spine4", "skel_spine5", "skel_spine6" },
        data = "KP3p/5/1x/GNojXe4f12/ywfBwqUBmv3ch2wu0Me7Pxn+noCzPxD/Hj88vxc/eP9rQ29XCfeTf6l/xIbBAat+lDviNvTP2YsqwB0/gcGUgAM/2f1aABF/+j8cwB6/8D9iQC7/7YNjwD2/ysYDwAYAMAPef33/1n1mvG8ok7e9/18/yUhLQnvBwT2fR0Ouw0fQP2b+lAC"
            .. "Iv1n/BH8Rv19/YT9+g2TXGLeX/6o/3QcdgVn+UPxF9w5QNcscQCI/v8FGwAW/zf1MQBD/8r8PABz/739UAC2/8YNVgD//z8Y4f8uALMPDf4SANr0RvEVo3reIP6G/8wksgd4Co7zeR3kuXwg2v37+gYCwf2q/Ff74v24/dj8hw5CXM7egf6v/wAfbQQX9830K93hQMMt"
            .. "BQCs/vEFtv8m/970zP9A/5L82P9l/7f96P+s/+EN7v8OAGIYi/9XAJoP7P48ACD0yPCfo7zeXv6W/1MqsgViDhjwQR0muJYixP6I+5kBr/4N/UX6zP4T/tr7XA++W2zfs/66/90i1gKt8xD67962QVcvY//h/twFH/8+/1v0NP86/0D8Qf9P/639TP+c/woOUP8kAJUY"
            .. "C/+UAHUPAABxAELzLPBSpA3fqf6p/yUxqQNTEzjspRz+tQ8l5f8z/BkB1/+F/f747/+B/qv6YhAHWyvg8P7H/60nxwCb73EAWeF9Qpkxm/4g/8EFY/5b/7vzef4y/9v7h/40/6D9i/6I/zoOjv5AANIYa/7fAEYPNAGsAFnyf+8ipWbf+/6+/6s4AwLdGG7ofxuRs5cn"
            .. "JgHp/JQAIAEF/qL3MgH3/mr5gBEjWvTgMv/V/w0tTv5a61YHXuT4Qn40vf1l/6MFkv15/w3zqf0n/277uf0T/5H9tf1w/2wOtv1dABIZuP0zARIPbgLnAHrxz+4Fpr7fTf/T/0tA7ACAHh3lvhkasfspbgKY/RcAbgKA/lP2ewJs/zX4nRIVWbXhc//i/5UygPtj5ycO"
            .. "8Of8Qug32vyn/4MFvfyV/2Hy1fwZ/wD75vzx/oH92/xW/5sO2vx7AFAZAv2IAd4OlAMeAbvwKO7vpgzgl//l/2dHUwC/I5zidRf0ri0sngMv/q7/pQPq/jD1rgPS/yn3nhPqV1jirf/v/9M3ovgj5EIU7+ttQpY7B/zj/2YF9vut/8fxDvwL/576IfzP/nH9D/w+/8QO"
            .. "DPyXAIQZVvzXAa4OhwRJATHwm+3Rp0fg0P/0/1JNJgAnKEThxxRgrRIumQSe/mf/pgQ4/1n0rAQfAGP2ZRS4Vsri2v/4/0o8KPbn4QEZDvBKQS4/V/sRAE0FT/vA/07xafv+/k/6ffuy/mL9Zvso/+IOYPuuAKsZxvsaAoYOLAViAe7vOO2VqGfg8v/9/1ZRbgBbK2fh"
            .. "3BFqrG0vPwXW/kz/UQVe/+jzVgVIAPz11xSiVfri9f/+/4A/jfTS4Mgb2vOxPztC4PouADwF3vrL/wTx+Pr0/h/6Dfud/lf98voa//EO7Pq+AL8ZZPtJAmwOgQVoAervAe09qXDg/v8AAGVTFAF6LQbjyQ71q0QwkQXc/lb/pgVf/9TzrAVPAOz1+BS0VO3i//8AAHdB"
            .. "5fOw4KkcKffWPYxEovo7ADIFovrP/+fwvPrt/gr60vqS/lD9tfoT//IOsPrIAMMZMPtkAmAOrgVlAQTw4OzqqW7gAAAAAExU0gEsL7PlbQvTqwUxuAXK/nL/zgVP/+zz1wVEAAX27RTSU73iAAAAAOJCy/MB4X4cXfrJO19GgfpAAC0FgPrS/9/wm/rq/gT6sfqN/kz9"
            .. "lPoQ/+8Oj/rQAMAZFPt1AlsO0QVbASbwxuy9qmngAAAAAKpUogKwMBrplQffq/4x1AWy/pP/7AU6/w30+AU0ACb20hTfUnziAAAAAFFE5fN14eIb1v12OepHZfpHACkFZPrX/9vwf/rq/gD6lfqL/kj9ePoR/+sOdPraALwZ/fqHAlYO7wVMAUrwsuy6q2fgAAAAAIJU"
            .. "wwOcMQvtNgMHrBwz6AWY/rj/AwYi/zL0EgYgAEv2rBTbUSriAAAAANpFI/Tn4fsaogHINh1JTfpRACUFS/rf/9fwZPru/vz5evqN/kP9XfoV/+YOXfrmALcZ6/qaAlIOBgY5AXDwqezXrGfgAAAAAKhTSQXUMRPxb/5drDg09QV9/t7/EQYI/1j0JQYJAHH2fxTOUMjh"
            .. "AAAAAGNHsfQb4vQZsQXBM91JN/pfACAFNfrr/9LwTPr2/vf5YvqT/j79Rvoe/+EOSfr2ALIZ3fqvAk0OFQYjAZXwquwArmfgAAAAAO5RAgedMa30d/kWrTo1+QVi/gMAGAbu/n30MAbw/5b2SxTET1zhAAAAAN9I1PXm4eEY6glpMBRKJvpvABsFIvr5/83wOPoB//L5"
            .. "Tfqd/jn9Mvoq/9wOOvoHAa0Z1PrEAkgOIQYLAbnwtuwir2PgAAAAADZP2AgSMaf3jvRurhs2+QVH/icAGwbT/qH0NwbW/7r2FRTHTu3gAAAAAEpKlPda4asXNw7LLL1JGPp/ABYFE/oJAMjwJvoO/+35Ovqp/jT9IPo3/9cOLfoZAacZzvrZAkMOMAbvANzwzOwpsFTg"
            .. "AAAAAIBL7AozMCT69O+QsNc2+wUo/ksAHwa0/sX0QQa4/9323BPcTYbgAAAAAJRLqPmw4EgWiRLnKPFICvqRABAFA/oZAMPwFPoc/+f5J/q1/i79DvpF/9EOIfotAaIZyPrvAj0ORQbPAP/w6uwIsTngAAAAAPBGQA0QL2H82Ot9s2o3AAYC/m0AKAaO/uf0TwaV/wD3"
            .. "nxMCTSzgAAAAALJMzPsc4NEU1hapJL9H+fmkAAoF8fkrAL3w//kr/+H5EvrC/ij9+vlV/8sOEvpBAZwZwfoIAzcOWwawABvxDu2/sRXgAAAAAMBBwQ+mLXr+Tugdt9g3Bgbc/YoAMQZp/gT1XwZy/x33WhM+TN/fAAAAAKJN1P2r32ATIRsHIBtG6fm4AAUF3/k+ALjw"
            .. "6vk6/9z5/PnQ/iT95vll/8YOBPpXAZcZuvohAzIOdQaVAC3xNu1OsujfAAAAADQ8aBLuK00AVuVPuwk4Ega5/ZwAQAZH/hb1cwZS/y/3ChOSS6TfAAAAAF9Olv943wgShB8gGwNE1/nMAAUFzPlQALjw1PlJ/9z55fne/iP90Pl0/8YO9PltAZYZsfo6AzIOmQZ7ADPx"
            .. "YO2ssrDfAAAAAII2ERUkKrMB+uLrv9Q3JwaR/aEAWQYi/hv1kQYy/zT3qBL5Sn7fAAAAAPBOLgGs39wQByQWFohBwPngAAoFs/liAL3wuflX/+H5yfnq/in9tfmD/8sO3/mDAZsZpPpWAzYOzQZcADHxju3QsmjfAAAAALAwxBebKKQCXOHYxBk3SQZf/Z8Afwbz/Rr1"
            .. "vgYK/zP3LhJuSmrfAAAAAGtP8QL73+8PmyjpEK8+ofn3ABIFk/l2AMbwlvll/+r5pPn1/jH9kvmS/9MOw/mdAaMZkfp3Az8ODQc6AC7xyO22sg7f/v8AALwqzxrYJg8DteD2ycE1cwYl/ZsArga8/Rb19gbb/i/3khH8SVzfAAAAAOlP+gTZ3wsPOC2aC1Y7fPkPARwF"
            .. "a/mMANDwa/l0//T5efkB/zv9aPmi/90OoPm4Aa0ZefqcA0kOVgcTACjxGe5PsqHe+f/+/wglIx4YJA8DGOHPzoQzpQbi/JUA5gZ//RD1Nweo/in3zxCySUXfAAAAAHJQIQdP3+UNATJ1BnQ3UPkpASoFPvmiAN7wO/mC/wL6SPkM/0n9Ofmx/+oOePnWAboZXPrFA1YO"
            .. "rgfr/xvxjO6ksR/e7v/7/0wg9SD5IK0CfeIS0y8w4gaY/IgAKgc6/QP1hQdv/hz36Q+kSRbfAAAAAPNQMwny3pEMIDcMAj4zHflCAT4FCfm3APPwA/mO/xf6D/kV/179Afm///4OR/n1Ac0ZN/ryA2oOEwjH/wXxKe/VsJLd4P/4/xsdMyJ/HlsBEeXZ1vIrLQdM/HEA"
            .. "ewf1/O304Qc4/gX36Q76SbneAAAAAExR9goP32ILhTzO/vku4vhYAVsFzPjJABDxxPiW/zP60PgY/3r9wvjI/xoPD/kRAukZCvoeBIYOhAio/+jw9e8EsAPd0P/0/4IbgyGGHOb+9eg02gcnhQf++1IA2gew/M/0SQgE/uf23Q22Si/eAAAAAGxRbgxq32QK6EHF/OIq"
            .. "oPhsAX4FifjXADPxgPiZ/1f6i/gW/579ffjN/z0Pz/grAgoa1flKBKkO/AiI/8bw6fBAr3/cv//v//ka3x+mGkj8re3O3LIh4wet+y8APwho/K30uQjN/cX2yQy4S4XdAAAAADlR5Q3W31cJCEex+wcnWPh+AaMFQPjjAFnxNviZ/336QvgR/8T9NPjP/2IPivhFAi4a"
            .. "m/l4BM4Oagll/6Hw6/GJrhLcrP/r/+IaXx7qGG76XPJD3nIcOAhe+wkAmggh/Ij0HwmW/aD2qgviTMncAAAAAI9Qqg+a4C0IyEta+zUjFfiOAcsF/PfuAIHx8feY/6X6/fcM/+v97/fR/4kPSfhbAlQaZfmiBPUOyAlF/3nw6fLYrb/bmv/m//oaJR13F1D5e/aa3qgX"
            .. "fwgY++D/5wjh+2D0dQlk/Xf2hQoVTgrcAAAAAFFPvBHE4QIHF1Ch+1Mf3PebAfQFwvf3AKrxtveX/876w/cH/xT+tPfR/7EPEfhuAnwaNvnFBB0PFgoq/03w2PMqrYXbh//h/ycb/xtaFpH40Pn/3W0TuQje+rP/Jwmt+zP0vAk6/Uv2XAkvT1jbAAAAAIZNCBS64nUF"
            .. "41Nc/Dsbr/emAR4GlPf+ANXxiPeW//j6lPcD/z/+hvfS/9sP5fd9AqUaEfnhBEcPSAoZ/xfwqvR9rF/bdP/c/10buRqLFe33hfzJ3OcP3gi6+nv/TwmM+/zz6Qkg/RT2GQgnULLaAAAAADxLlRbm4gMDGldR/YcWlfesAUwGe/cCAQPybveW/yb7evcB/23+bPfS/wgQ"
            .. "zPeGAtEa/PjwBHQPXwoN/9TvYPXPq03bYf/Y/4gbSRnjFDf33/4b2/8M7wil+jj/YQl4+7rz/gkQ/dH1xwbyUB/aAAAAAGNIBxlh4hUAnVlr/kMRjfevAX4GcvcEATXyZfeX/1j7cfcB/5/+Y/fT/zoQxPeKAgIb9fj3BKYPagr//ovv+PUhq1DbTv/T/5Ib3BcqFFb2"
            .. "xgDh2IMK8wiT+u/+Zgln+3DzBgoA/Yj1hAWKUavZAAAAAANF7xqo4YP9UFvF/6ULjve0AbIGcvcJAWnyZfec/4z7cfcG/9P+Y/fZ/20QxvePAjUb+Pj7BNoPZArw/j3vY/ZzqmrbO//O/3cbTxZeEzP1CgIs1n8I5giI+qD+Wwlb+yLz/Qny/Dn1UAT/UVPZAAAAAFpB"
            .. "gBwW4Y37Elx8AYAFm/e7AecGf/cRAZ7ycPem/8L7e/cR/wn/bvfi/6MQ1PeUAmkbB/n8BA8QSQrd/uvunfbOqZvbKv/K/0IbaBTGEtfzswIz098GxgiC+k3+OwlS+8/y3wnl/Ob0NQNdUhbZAAAAALM9Nx6p4Oz5x1uYA73+t/fEAR4HmvcdAdTyiPe2//j7kvci/z//"
            .. "h/fx/9kQ8PebAp8bJPn5BEUQJQq8/pnutPY2qd/bHf/G//sakxKSEp/y3wIr0D0Flwh1+vv9DglB+33ytQnM/JT0VgKvUv3YAAAAAE06GCA74D34iVopBsb32ffUAVMHu/cvAQnzpvfO/y78rvc8/3X/pfcIAA4RFPinAtQbSvn6BHoQAAqJ/kvurfahqDbcFf/E/6Aa"
            .. "hBGaEu7xkwIWzU8DYAhX+qz92gge+y/yhwmh/Eb02AECUw/ZAAAAACI35yHR31z2qlg0CRTx/fftAYUH3fdKATrzw/fu/1/8yfde/6b/w/coAD8ROvi8AgQcdfkCBasQ1glK/v3tffYAqJ/cEP/D/0kaPRGpErzx9gH4yTQBHggw+l79nAjx+uHxUglr/PjzxAFiU03Z"
            .. "AAAAAOAzniON36P0eFakDMrqJ/gMArMHBPhtAWfz4/cXAI385/eJ/9T/5fdQAG0RZ/jXAjEcqPkOBdkQmwkF/qvtG/ZMpxbdDv/D/ykaKRHXEtvxYQHOxjn/ywcL+gv9TAjF+o/xCgky/KXzFQLZU7DZAAAAADYwACWR31rzQlRHEOfkXfgxAt4HN/iWAZHzD/hIALf8"
            .. "D/i9////Evh/AJgRofj2Alwc6PkZBQQROwm9/VnthfWJppTdDv/D/24a3xBpEzTyLAGIw6v9Vgf0+br82Qek+j3xnwj++1PzuwJwVDDaAAAAABgsgSXK31/yZlLEE0rfrfhcAgIIg/jHAbXzUviFANv8Tvj+/yMAV/i6ALwR9PgZA4AcQ/ohBSgRnghz/Rbtx/TDpRDe"
            .. "E//E/0EbRxBfFJzynQEfwLn8qAb2+Xf8LQeW+vrw9gfV+xDzogMxVcLaAAAAAMwn1SSp32Px9lDAFq/ZJPmPAhYI9vgEAsjzufjTAO/8r/hUADYAwPgGAdARcPlAA5QcxPofBTwRrgcs/fLs+fMNpYDeHv/H/7ccSA9VFc/ysAKWvGz8sQUe+lT8Mwan+tbw/Qa9++3y"
            .. "xAQkVmnbAAAAAM0jNCOU3jTwiE84GePTzvnKAhAIm/lMAsHzUPk1Aej8P/nAADAAWflkAcsRH/ppA5Acd/sQBTcRVgbz/O7sJvN8pN/eL//L/9AekA3sFcfyUQT5uA79YgSA+lL83ATr+tLwoAXH++nyQwZJVz3cAAAAALsgRiHO3BbvwE2kG6vNtvoGA/AHffqaAqDz"
            .. "I/qoAcj8CfpAAQ8AL/rQAawRDPuNA3IcZPzpBBgRiATa/PXsUvIjpC7fQv/Q/2whxwo9FsvytQZttWP/twIy+1v8IwN2+9rw1gMJ/PHyWwiLWGndAAAAAAcf7R8c27nu7UvwHlLH5Ps8A8AHpvvnAm7zO/slApf8GPvQAd//SvtGAn0RPvyjA0Ucjv2fBOkQUwLo/PPs"
            .. "efEKpG7fVP/V//IjugeJFmHzsgk0ssoDwAA0/Fv8FwFJ/NjwrwGE/PDyCAuqWeXeAAAAANweQyDM2RnvfUqJJODCUP1oA44HDv0vAzvzkvyoAmT8ZvxqAqz/pfzAAkwRrf2qAxUc7f40BLgQ5f8P/ersqPAqpKPfZ//Z/+IlegayFhf1uQx4r5QJoP5m/VP83v5J/dDw"
            .. "U/8i/efyrA02WjLgAAAAAHMgjCMo2Urve0kULb7D3P6NA2QHlv5zAxHzCf4sAzr80/0HA4L/IP45AyMRO/+mA+0bZgC1A48QkP0w/dvsC/BkpMvfev/e/x4opwevFqf3uQ9RrT0PlfyG/kP8u/w5/sDwEP22/djygg+QWbTgAAAAAMIjQik92oDvLkmpNiHMUQCxA00H"
            .. "BwC1A/nya/+pAyL8K/+cA2r/hP+sAwwRsgCkA9YbygE/A3gQsfsm/bbsyu+IpOnfjf/j/0QsDwn0Ftz5BRPmqzUT4fpN/xz89/rY/prwOPsJ/rLydRA0V1bgAAAAAKYn1y1c3ujwp0rSPTPbdgHZA1EHKAHzA/7yfQAWBCf8NgAcBG//mgASBBAR2QGtA9ob5gLsAnwQ"
            .. "cvrj/HLs9u94pPrfn//n/5oyqQiFF0D7ohZXq4IUpfmc/9b7tfkJ/1bw8vkF/m3yJBHRU3ffAAAAAPIpQC7s5WXzoE6RQGLuMwICBHEH4QErBB/zKwFsBEf83QB9BJD/SQFjBDARmQLDA/kbowPFApwQufmQ/BnsgPBCpPnfsv/s/505aweZF6v8JhqpqywT2vih/3r7"
            .. "6vj9/vzvLfnY/RPy6REJUYneAAAAAJQotCqr7uj1ZlMfP+0CngIhBJ0HSQJSBEvzigGkBHT8OAG8BLz/qgGYBFsRBgPXAyMcEQS3AscQQ/l3/L/rOfEWpOnfxf/x/1M/wQflFqv+1BywrEEQZfi9/x77c/gO/6HvtfjW/bjxbxIpTxLeAAAAAEQjHiRe9A/42lbbOgIV"
            .. "4QIsBMUHjAJiBHPzyQG+BJv8dgHbBOT/6gGxBIIRSwPaA0ocUwSlAu4Q2/i1/Hfr3/EOpNXf1//2/85CgAosFsQA9h3freAMIvgiANX6KPht/1nvW/gn/m/xchIvTV/eAAAAAAAcPBpg9VL6yVnCNVohIAMjBOQHywJfBJLzCALFBLv8tAHmBAMAKQK3BKERiAPMA2gc"
            .. "iQSEAg0Rdfga/T3rSfIcpMvf6P/6/1JERA41FjUCNR1zrnwJ8veqAJr66/fw/x/vCvie/jXxGxKdSknfAAAAAJ4V3w5Y85j8sF21MbsnYAMUBAIIDANVBLDzSgLGBNj89QHsBCAAawK2BL4RxwO3A4UcvQRcAioRH/hr/QLrcvIjpM7f9v/9/3hEDBEjF8ECwBoDrv4F"
            .. "yPcZAV76uPdaAOPuxvf+/vnwrhHPR3DgAAAAADQSigfs79D9cGEhL3IqmgMIBCIIRgNNBNDzhQLJBPn8MALyBEEApgK3BN4R/wOlA6Qc7QQ6AkoR6Pea/cvqdPIcpNjf/v///7JDhRG5GIkCNhfArFsCq/dbASb6lPeZAKzumPc3/8LwWRFlRX/hAAAAAAcSfgcv7Jn9"
            .. "FGNjLS4swQP+A0UIbgNHBPPzrQLIBBz9WAL0BGQAzwK1BAESJQSXA8YcDQUhAm0Rz/e0/ajqZvIRpOLfAAAAAHFCcg/OGq4BdBM6q9z+oPd9AQL6hve6AInuhfdV/57wMhHPQzziAAAAAKYTMQtM6e78PmIQLDUu0APxA2oIfgM6BBj0wAK/BEH9awLsBIkA4AKsBCYS"
            .. "MwSIA+ocFgUPApIRy/fJ/ZjqUfIPpOzfAAAAAAxBtws+HTYATRAGqhz8pfeRAfP5ivfPAHnuhfdq/4/wORFFQ4riAAAAAI4VEw2y57b8MV/MKsAwzQPcA44IfAMlBDz0wQKqBGb9bgLXBK4A4QKWBEoSLQRzAw4dCgX9AbYR0Pfi/ZTqNvIRpPPfAAAAAIA/2geZHzv+"
            .. "Wg6Gqb76tfemAe/5mPflAHXuj/eC/4vwZxHHQ2LiAAAAAFsX2QsR59j8JFpoKZszvwO/A68IcQMHBF30uwKLBIf9agK4BM8A2gJ3BGsSHARYAy4d8gToAdcR3fcE/pPqGfITpPjfAAAAAKo9TAULIR38xw3Kqej6z/e/Ae35r/cAAXTuoveh/4rwrxH/RO3hAAAAAEYZ"
            .. "cgoM5+T8CVR9KBs2rAObA8wIYQPiA3n0sQJjBKP9YwKQBOsAzwJQBIcSBgQ2A0od0gTPAfMR9vcr/pHqAvIXpPjfAAAAAI07zQS9IHb6SQ6kqiL89vfXAez51PccAXLuwvfC/4jwAhJwRmThAAAAAGQb9As657n8FU68KN03lANyA+MITAO3A5D0pAI1BLr9WQJhBAMB"
            .. "wQIiBJ4S6gMPA2IdqwSzAQsSHfhW/o7q9fEjpPXfAAAAAEc5TQZSHtD5Wg/Sq8j9LPjtAen5CPg2AXDu8ffl/4XwVBLLR+7gAAAAAGQd4g9m5538x0gjKvk4dgNEA/YIMgOHA6P0kgICBM39SgIsBBUBrQLvA7ESxwPlAnQdfQSVAR0SUfiF/ovq8fE6pPHfAAAAAP82"
            .. "UAkoGlH6lRAerXr/cPgBAub5SvhQAWzuLfgJAILwoRL6SJXgAAAAALMekBKl5wX9EEROLJ85UwMVAwUJEwNVA7H0ewLLA9v9OAL0AyQBlgK6A8ASoAO6AoMdSgR4ASwSi/i4/oTq7vFcpO3fAAAAAOU0TA0hFav7xBFlriEBuvgVAuD5kvhrAWXucPgwAHvw5RIJSlbg"
            .. "AAAAAOkeKBEK6BL+zD/nLug5MAPlAhAJ8wIjA7z0ZAKUA+f9JQK8Ay8BfQKDA8sSdwOOAo4dFgRbATcSxPjs/nfq5PGEpOvfAAAAAB8zsBEmEDv9vBKGr7ICBPkrAtP52fiIAVjusvhYAG7wIxP/SizgAAAAACweZQyX6GD/8ju6Mdk5DgO3AhkJ1QLyAsX0TwJfA/D9"
            .. "EwKGAzgBZgJPA9QSUQNjApcd5QM+AUES/Pge/2Xq0vGtpOzfAAAAAMUx5xXDC2D+TRNksAsETPlAAsH5H/mjAUfu8vh+AFzwWRPgSxbgAAAAABsd6Ac06VsAajidNIU57QKKAiEJuALDAs30OgIsA/j9AQJRA0ABUAIcA90SLAM6Ap8dtAMjAUkSMvlM/1Xqt/HRpO7f"
            .. "AAAAANMwXBklCL3+WBP2sA8FkPlSArH5Yfm7ATbuMPmgAEzwixO6TA7gAAAAAFsclAa76cgA6jRhNwY5zAJgAigJmgKWAtP0JAL7Av797gEeA0cBOALsAuMSBgMTAqYdhQMJAVASZPl1/0vqkfHwpPTfAAAAACkwmhtiBVj+3RI/sckFz/lhAqj5n/nQAS3uafm/AEPw"
            .. "uBOcTQzgAAAAABEcvAcj6gABQTHyOVI4rAI3AiwJfQJrAtj0DwLMAgP+3QHuAksBIgK9AugS4wLuAasdVwPxAFQSkfmc/07qX/EHpfrf/v8AAKIvehytA4X99RFOsV8GCPpsAqn51vnhATLunPnaAEfw3hOSTg7g//8AAOAbVwh06qIBXy1vPEU3jwIQAiwJYwJCAtr0"
            .. "+wGfAgP+zAHAAkoBDQKRAuYSwQLLAakdLAPaAFQSvPnA/2XqKfEUpf/f+v///zcvKhw0A6X8zxAwseIGPvptArv5C/rrAU7uzfnwAGPw+ROiTxbg+////2sbPwad6uICKSn/Psg1cgLnASQJSAIYAtn06AFyAgD+vAGSAkIB+QFmAtoSoAKpAZ0dAgPFAE4S6Pnh/5Pq"
            .. "9vAWpQHg8//9//0uCxv1A/v7nw/2sFIHc/pfAuH5PvrqAYfu/vn8AJnwBBTKUCjg9f/+/7MaFQKP6lIEqSStQdAzUwK9ARQJLALuAdb00gFEAvf9qQFjAjAB4wE6AsMSfgKIAYQd1QKxAD8SFfr+/9bqy/ALpf/f6P/6/wQvdhm8BZ37lg6vsLcHpfpDAhj6b/rdAdru"
            .. "LvoAAejwABQBUkXg7f/8//MZWP5i6lIFESBmRFsxNAKRAfwIDQLCAdH0uwEVAun9lQE0AhYBywEOAqESWgJnAWEdpwKfACsSQPoWACzrqvD4pPnf2v/2/0wvlhcsCID72g1ssCwI0/oaAl/6nfrGAUPvXPr7AE3x7BM6U2ng4v/6/04Z0fxD6pQFkRsCR34uFAJlAd4I"
            .. "7gGXAcr0owHlAdj9gQEEAvUAswHiAXYSNwJIATQdeAKOABASa/osAJHrkvDfpPDfyv/y/8EvbRXcCor7fg08sMsI//rnAbH6yPqoAb/vh/rwAMTxxhNqVI/g1f/3/6QYBf1g6kMFZRdpSUkr9QE3AbsIzwFrAcT0iwG3AcT9bAHVAc8AmwG4AUMSFAIqAf8cSgJ/APIR"
            .. "k/pBAALsgvDEpOPft//t/0MwCxNtDbD7fA0lsJwJKfusAQz78fqEAUrwsfrhAErykROHVbLgxf/0/7AXEP3L6ssE3hOdS78n2AEJAZQIsQFAAb30dAGIAa/9WAGnAaQAhAGOAQoS8gEOAcQcHQJwANARvPpVAH3sePCmpNTfov/o/7AwpBCUD/77wA0psJUKUftqAW77"
            .. "GftbAeHw2/rPANvyTxOMVs7gtf/w/0sWX/t463oEORGmTdkjuwHbAGkIlAEVAbj0XgFbAZn9RQF6AXYAbgFmAcwR0gHyAIMc8QFjAKsR5fpoAADtdfCHpMLfiv/i/+kwdA4TEXf8MA5IsKQLevshAdf7QfssAYXxBPu4AHfzAhN1V+Dgov/s/5cUtvdU7E8Emw+HT5Ef"
            .. "nwGtAD0IdgHqALP0RwEtAYP9MQFNAUYAVwE+AYoRsQHYAD4cxQFXAIUREPt5AIvtd/BnpK7fcv/c/90wqgzNEQL9vw6AsLoMovvQAEb8afv3ADLyL/udAB30rRJBWObgj//o/+IS9PJA7RgEFg83UdoagwF+ABAIWAHAALD0MAEBAW39HQEhARMAQAEYAUQRkQG/APUb"
            .. "mgFNAF4RPvuHAB3uf/BGpJjfWP/V/4QwYQvUEXP9ag/WsNcNy/t3ALr8kvu8AOjyW/t8AMv0UhLyWN/gev/k/3cRxe7z7YQDvw5nUoMWZgFRAOEHOgGXAK/0FwHVAFf9CAH1AOD/KQHyAP0QcQGnAKsbbgFEADcRbPuRALTujfAlpIDfPf/P/9svngpYEa79MxBMsf8O"
            .. "9PsXADH9u/t7AKTzh/tWAH718RGJWcrgZP/f/4AQvuwy7koC+Ay3Uv0TSgEkALMHGwFvAK/0/wCqAEL98gDLAKz/EQHOALUQUAGRAF8bQwE9AA8RnPuYAE3vn/AEpGffIf/I/+cuUQqKELL9FhHjsTAQG/yx/6r94/s0AGT0tPsrADb2jBENWqrgTv/b/w8QuOwo7oUA"
            .. "uAlHUkMTLgH4/4UH/QBIALH05wCBAC/93QCjAHn/+gCsAG0QMQF9ABIbGQE4AOkQy/uaAOjvtfDjo03fBf/A/68tXQqND4n9CxKVsmMRQfxF/yT+Cvzo/yb14Pv7/+/2IxGBWoHgOP/W/yoQjO037o7+9AV0UWUTFAHO/1gH4AAjALX0zwBZAB39yAB8AEf/4wCLACUQ"
            .. "EwFqAMca8AAzAMQQ+/uYAIPwzvDDozLf6f65/0csoAp7DjP9ChNbs5ISZPzV/p3+L/yY/+f1C/zH/6j3uxDnWlHgIf/R/8gQxO6a7qT8BgJlUAoU+wCl/y0HxAD//7z0uAA0AA39swBXABf/zQBtAN8P9wBZAHwaygAwAKAQKvyTABrx6fCioxffzf6y/8Qq9QpoDbX8"
            .. "DBQttLoThvxi/hP/UvxE/6b2NPyP/174UxA/Wx3gCv/M/78RYPBa79/6AP4nTykV5AB+/wQHqgDe/8T0owARAAD9oQA1AOn+uQBQAJsP3ABJADQapgAtAH8QVvyJAK3xBfGBo/zesf6r/zwpPAthDBf8EBUEtdkUpPzu/YX/cvzv/mD3W/xV/w/58A+IW+Xf9P7I/+IS"
            .. "UPJn8EH5+fnFTbkWzwBZ/94GkgC+/8/0kADw//T8kAAWAL7+pwA2AFoPxQA7AO8ZhQArAGEQgPx8ADryIfFho+Lelv6k/7onZgtsC2r7Ehbate8Vvfx6/fH/jvyY/hP4f/wY/7n5kw/FW6zf3v7D/xAUdPSt8cT3A/ZKTKcYvgA2/7sGfgCi/9z0gADS/+z8ggD5/5b+"
            .. "mAAfABwPsQAvAK4ZaQApAEUQpvxtAMDyPfFBo8jefP6e/0wmbQuNCrr6EBestv0W0/wI/VgApvxD/r74nvzb/lv6Pg/3W3Lfyf6//zMVrfYQ82X2LfK/StwasAAX/5sGbACH/+r0cgC3/+X8dgDf/3H+jAAKAOMOoAAkAHAZUAAnACwQx/xbAD7zV/Ejo7DeY/6X//Yk"
            .. "VgvFCRL6Bhh3twQY4/yZ/LcAufzv/V/5uPyf/vX68A4hXDrftf67/0MW5fh79CT1hO4sST0dpgD5/n4GXwBw//n0aACf/+D8bQDJ/1D+ggD4/60OlAAaADcZOwAmABUQ4/xJALPzb/EHo5neS/6R/70jKgsVCXf58xg4uAQZ8Pwx/BABx/yg/fX5zvxk/oP7qg5DXAXf"
            .. "ov63/zsXEfva9QH0E+udR60fngDf/mQGVABa/wn1YACL/938ZwC2/zH+fADp/3wOigASAAIZKwAlAAIQ+/w3AB70hPHtooTeNf6M/6Yi9Ap9CO740hnsuPwZ+PzQ+2AB0fxW/X/63vwu/gb8bQ5fXNPekf6z/xoYKP0a9/ry4+caRhYimgDH/k4GTQBI/xn1XAB5/9z8"
            .. "ZACm/xf+eADd/1AOhAALANMYHgAjAPEPDP0lAH30lvHWonHeIf6H/7QhvAr8B3v4ohqRuega/Px4+6cB1/wU/fr66vz8/Xv8Og53XKjegf6v/98YIP8v+A7y/+SuRGQkmQCy/joGSQA4/yn1WgBq/9z8YwCZ/wD+eADS/ykOggAFAKkYFQAhAOMPGf0VAM/0pfHBomHe"
            .. "EP6C/+kgigqRBx/4XhskusQb/Pws++QB2fzZ/Gb78fzP/eH8Dw6LXILecv6s/4cZ7wAP+ULxbeJjQ4QmmgCg/ioGSAAr/zj1WgBe/978ZACO/+39eQDK/wgOgQABAIQYEAAfANgPIf0HABX1sfGwolLeAP5+/0cgYAo6B9r3BBykuogc+vzr+hYC2Pyn/MH79fyp/Tf9"
            .. "7A2bXGPeZv6q/xAaiAK4+ZnwN+BAQmMonQCR/h4GSQAg/0b1XABV/+D8ZgCG/939fADE/+wNgwD9/2YYDQAdAM8PJv37/0z1uvGiokfe9P17/8wfPwr2Bqr3kBwNuzAd9vy2+j8C1vx//Ar89vyL/Xz90g2oXEreXP6o/3sa4AMt+hXwZN5OQfMpoQCF/hQGSwAY/1P1"
            .. "XwBO/+L8agCB/9H9fwDA/9YNhgD6/04YDAAbAMkPKP3y/3X1wfGYoj7e6v15/3cfJQrFBon3/Bxdu7Qd8vyP+lwC0vxh/ED89fx0/a/9vw2yXDjeVP6m/8ga6wR1+rTv/9yVQCUrpgB9/g0GTgAS/1z1YwBJ/+X8bQB9/8n9gwC+/8YNigD4/z0YDQAaAMQPKP3s/5D1"
            .. "xfGRojje5P13/0YfEwqmBnb3RR2Ruw0e7vx2+m8Cz/xO/GP88/xl/dD9tA25XC3eT/6l//ganAWb+nXvFNwbQO8rqQB3/gkGUAAO/2P1ZgBH/+b8cAB7/8P9hwC8/7wNjQD3/zEYDgAYAMIPKP3p/5/1x/GNojXe4f12/ywfBwqUBmz3cR2wu0Ee7Pxn+nkCzPxD/Hf8"
            .. "8vxc/eL9rg28XCfeTf6l/xIbAgas+lHvi9vVP2MsqwB0/gcGUgAM/2f1aABF/+j8cgB6/8D9iQC7/7YNjwD2/ysYDwAYAMEP",
    },
}

return P
