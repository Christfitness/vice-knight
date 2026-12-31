-- The crouch on the edge of a roof. He comes to it off the grapple (stick let go: he stays on the edge; stick held: over it and on, as always),
-- or on foot with B / left Ctrl close to an edge. He turns to look out over the city, goes deep into his knees, one hand on the edge, the
-- picture goes back a little and shows what is below. Then:
--   stick to the side: slowly along the edge.   stick back, or B again: he stands up.   X / space: head first off it, held on he glides.   grapple: as ever
-- It never begins by itself while he walks. Only real edges: the ground behind him, a drop of at least DROP metres in front.
-- batman_hero.luau makes it and passes everything on; the motion is in batman_perch_moves.luau. All of them belong in scripts\lib.
local P = {}

-- ===== change a number here, save, and it reloads while the game runs =====
P.set = {
    ON = 1,                 -- 0: nothing of it, the grapple goes over the edge as before
    GRAPPLE = 1,            -- 1: off the grapple with the stick let go. 0: only on foot with the button
    DROP = 3.5,             -- so many metres it has to go down in front of him
    REACH = 2.4,            -- on foot, with the button: so far away the edge may be
    STEP = 0.36,            -- how fast he goes along the edge (metres per second): foot, fist, foot. 0 = he stays where he is
    CAMERA = 1.0,           -- the picture goes back and turns to where he looks. 0 = the game's own camera, untouched
    BACK = 3.6,             -- so many metres behind him
    UP = -0.50,             -- and so much higher (minus: lower), so that his ears and shoulders stand against the city
    DOWN = 6.0,             -- looking down by so many degrees at first; after that it is his stick
    MARKS = 1.0,            -- people below in reach of a glide get a mark: how strong. 0 = none
    LEAP = 7.0,             -- how fast he leaves the edge (metres per second)
    OUT = 0.10,             -- his feet stand so much further out than the very edge: the toes hang over it
    CALM = 1,               -- 1: the cape lies heavy while he sits there. 0 = it flies in the wind as everywhere
    RAILS = 1,              -- 1: he also crouches on a railing, and goes over one that stands in his way. 0 = only bare edges and walls
}

local EDGE = 0.27                                    -- the edge is so far ahead of the middle of him (in the recording)
local WALK = { 0x4D8FB4C1, 0xFDA83190 }
local OTHER = { 0xD9D0E1C0, 0x8FFC75D6, 0xCEFD9220, 0xB2F377E8, 0x215BD5F2, 0x72C288E6, 0xB5EEEFB7, 0x2277FAE9 }

function P.new(d)                                    -- d: what batman_hero.luau has (game, log, ray, normal, stick, stand, place, face, shake, between, turn, hips, mode, pose, bat, guard) and throw; clips
    local S, game, bat = P.set, d.game, d.bat
    local p = { k = 0.0 }
    local s = nil                                    -- he is on the edge, or on his way to it
    local now, tick = 0.0, 0.016
    local gone = nil                                 -- so long ago he dived off
    local frame, drew = 0, 0                         -- the last frame in which a pose was written
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
    local function wrap(a) return (a + math.pi) % (2.0 * math.pi) - math.pi end
    local ask_first = d.guard("perch_", d.log)
    local function try(name, call, sig, ...)
        if not ask_first(name) then return nil end
        local a, b, c = game(call, sig, ...)
        ask_first(name, true)
        return a, b, c
    end
    local DUCK = vise.joaat("INPUT_DUCK")

    -- ===== the two recordings, unpacked a piece in each frame =====
    local clips, work = {}, {}
    local code = {}
    for i, k in ipairs({ string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 1, 64) }) do code[k] = i - 1 end
    for name, src in pairs(d.clips) do
        local r = { name = name, fps = src.fps, frames = src.frames, touch = src.touch, way = src.way, back = src.back, up = src.up, down = src.down, long = (src.frames - 1) / src.fps, bones = {}, still = src.still, data = buffer.create(math.floor(#src.data / 4) * 3 + 4), step = #src.bones * 6, hips = src.frames * #src.bones * 6 }
        for i, b in ipairs(src.bones) do r.bones[b] = (i - 1) * 6 end
        work[#work + 1] = { r = r, text = src.data, at = 1, have = 0 }
    end
    local function unpack_some()
        local w = work[#work]
        if not w then return end
        for _ = 1, 900 do
            if w.at > #w.text then clips[w.r.name] = w.r; work[#work] = nil; return end
            local a, b, e, f = string.byte(w.text, w.at, w.at + 3)
            local v = code[a] * 262144 + code[b] * 4096 + (code[e] or 0) * 64 + (code[f] or 0)
            buffer.writeu8(w.r.data, w.have, math.floor(v / 65536)); buffer.writeu8(w.r.data, w.have + 1, math.floor(v / 256) % 256); buffer.writeu8(w.r.data, w.have + 2, v % 256)
            w.at, w.have = w.at + 4, w.have + 3
        end
    end
    local names, seen = {}, {}
    for _, src in pairs(d.clips) do
        for _, b in ipairs(src.bones) do if not seen[b] then seen[b] = true; names[#names + 1] = b end end
        for b in pairs(src.still) do if not seen[b] then seen[b] = true; names[#names + 1] = b end end
    end
    local root = { pos = { x = 0.0, y = 0.0, z = 0.0 }, rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }
    local extra, added = { skel_root = root }, false
    local checked, high = nil, true
    local function bones(ped)                        -- one that this character doesn't have would stop all of them
        if checked == ped then return end
        checked = ped
        for _, name in ipairs({ "skel_root", "skel_l_toe0", "skel_r_toe0" }) do
            local b = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat(name))
            if not b or b < 0 then
                if name == "skel_root" then high = false else for i = #names, 1, -1 do if names[i] == name then table.remove(names, i) end end end
                d.log("perch: no " .. name .. " on this character" .. (high and "" or ", so it stays off"))
            end
        end
    end
    local function ready() return S.ON > 0 and high and work[1] == nil end

    -- ===== a real edge? =====
    -- wx, wy: a point on the front of it; nx, ny: straight out from it; z: about how high its top is.
    -- Gives his place on it: x, y, z (the ground under his feet), heading, and how much lower the roof behind him is. Or nil and why
    local function down(ped, x, y, z, far) local _, _, g = d.ray(ped, x, y, z, x, y, z - far, 17); return g end
    local function place_on(ped, wx, wy, z, nx, ny)
        local top, qa, qb = nil, 0.0, 0.0
        for q = 0.02, 0.34, 0.05 do                                             -- (a gutter or a thin wall on it is part of it)
            local g = down(ped, wx - nx * q, wy - ny * q, z + 1.2, 2.6)
            if g and (not top or g > top + 0.05) then top, qa, qb = g, q, q elseif g and g > top - 0.05 then qb = q end
        end
        if not top then return nil, "nothing to stand on" end
        local under = down(ped, wx - nx * 0.20, wy - ny * 0.20, top + 0.5, 1.0)
        local _, _, up = d.normal()
        local rail = false
        if not under or math.abs(under - top) > 0.30 then
            -- a railing right on the edge: he crouches on top of it, his toes over the middle of the rail
            local floor = down(ped, wx - nx * 0.60, wy - ny * 0.60, top + 0.3, 2.0)
            if S.RAILS <= 0 or not floor or top - floor < 0.40 or top - floor > 1.45 or qb - qa > 0.22 then return nil, "it is too steep" end
            local m = (qa + qb) * 0.5 - 0.063
            wx, wy, rail = wx - nx * m, wy - ny * m, true
        elseif up and up < 0.80 then return nil, "it is too steep" end
        for _, q in ipairs({ 0.45, 1.1 }) do
            local g = down(ped, wx + nx * q, wy + ny * q, top + 0.4, S.DROP + 0.4)
            if g then return nil, string.format("not high enough, it goes down %.1f m", top - g) end
        end
        local behind = down(ped, wx - nx * 0.85, wy - ny * 0.85, top + 0.6, 4.0)
        if not behind then return nil, "no roof behind it" end
        if not rail then                                                        -- where exactly it ends: to half a centimetre
            local lo, hi = -0.12, 0.20
            for _ = 1, 6 do
                local m = (lo + hi) * 0.5
                local g = down(ped, wx + nx * m, wy + ny * m, top + 0.3, 0.6)
                if g and g > top - 0.12 then lo = m else hi = m end
            end
            wx, wy = wx + nx * lo, wy + ny * lo
        end
        local e = EDGE - (rail and 0.0 or S.OUT)                                -- (on a railing his feet are over the middle of it)
        local x, y = wx - nx * e, wy - ny * e
        if d.ray(ped, x, y, top + 0.25, x, y, top + 1.9, 19) then return nil, "no room above it" end
        if d.ray(ped, x, y, top + 0.7, x + nx * 1.6, y + ny * 1.6, top + 0.7, 19) then return nil, "something in front of it" end
        if d.ray(ped, x, y, top + 1.9, x, y, top + 0.15, 14) then return nil, "somebody is there" end
        return { x = x, y = y, z = top, h = math.atan2(-nx, ny), nx = nx, ny = ny, low = clamp(top - behind, 0.0, 4.0), rail = rail, edge = e }
    end
    -- from where he stands: which way it goes down, closest to the way he looks
    local function find_edge(ped, x, y, z, h, reach, wide)
        local g0 = down(ped, x, y, z + 0.3, 1.8)
        if not g0 then return nil, "he stands on nothing" end
        local best, cost, blocked, deep = nil, 1e9, false, 0.0
        for i = -8, 7 do
            local a = i * math.pi / 8.0
            if math.abs(a) <= (wide or math.pi) then
                local dx, dy = -math.sin(h + a), math.cos(h + a)
                local g = down(ped, x + dx * reach, y + dy * reach, g0 + 1.3, S.DROP + 1.3)
                if g then deep = math.max(deep, g0 - g)
                else
                    if d.ray(ped, x, y, g0 + 1.35, x + dx * reach, y + dy * reach, g0 + 1.35, 17) then blocked = true
                    elseif math.abs(a) < cost then best, cost = h + a, math.abs(a) end
                end
            end
        end
        if not best then return nil, blocked and "something is in the way to the edge, at head height" or string.format("no edge within %.1f m, it goes down %.1f m at most (he is at %.0f, %.0f, %.0f)", reach, deep, x, y, z) end
        -- how far it is that way, and a little to the left and right of it: that gives its direction
        local function far(ox, oy, dx, dy)
            local lo, hi = 0.0, reach
            for _ = 1, 9 do
                local m = (lo + hi) * 0.5
                if down(ped, ox + dx * m, oy + dy * m, g0 + 1.3, 2.4) then lo = m else hi = m end
            end
            return lo
        end
        local dx, dy = -math.sin(best), math.cos(best)
        local m = 0.0
        for _ = 1, 3 do                                                        -- again from the better direction, until he looks straight at it
            local rx, ry = dy, -dx
            local a, b = far(x - rx * 0.25, y - ry * 0.25, dx, dy), far(x + rx * 0.25, y + ry * 0.25, dx, dy)
            m = far(x, y, dx, dy)
            local t = clamp((b - a) / 0.5, -1.0, 1.0)                          -- further on the right: it runs away to the right
            if math.abs(t) < 0.08 then break end
            if math.abs((a + b) * 0.5 - m) > 0.15 then return nil, "the edge isn't straight there" end
            dx, dy = dx - rx * t, dy - ry * t
            local l = math.sqrt(dx * dx + dy * dy)
            dx, dy = dx / l, dy / l
        end
        return place_on(ped, x + dx * m, y + dy * m, g0, dx, dy)
    end

    -- a railing between him and his place: how high it is above the place, or nil
    local function fence(ped, x, y, g0, e)
        local far = math.sqrt((e.x - x) ^ 2 + (e.y - y) ^ 2)
        local top = nil
        for q = 0.05, far - 0.02, 0.05 do
            local t = q / far
            local g = down(ped, x + (e.x - x) * t, y + (e.y - y) * t, g0 + 1.7, 1.6)
            if g and (not top or g > top) then top = g end
        end
        return top and top > math.max(g0, e.z) + 0.30 and top - e.z or nil
    end

    -- ===== the picture =====
    -- A camera of our own that begins exactly where the game's is. It always looks where the game's looks, so his stick moves it at once; it only
    -- stands further back. While he turns to the city the game's camera is set behind him, and what that jumped melts away over a second
    local cam = nil
    local function eye()
        local x, y, z = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        local q, _, h = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        if not x or not q then return nil end
        return x, y, z, q, h, game("CAMERA::GET_GAMEPLAY_CAM_FOV", "->f32") or 50.0
    end
    local function cam_gone()
        local c = cam
        cam = nil
        if not c then return end
        pcall(function()
            game("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
            if game("CAMERA::DOES_CAM_EXIST", "i32->b", c.id) == true then
                game("CAMERA::SET_CAM_ACTIVE", "i32,b->", c.id, false)
                game("CAMERA::DESTROY_CAM", "i32,b->", c.id, false)
            end
        end)
    end
    local function cam_begin()
        if S.CAMERA <= 0.0 or cam or d.view and d.view.cam and d.view.cam.id then return end      -- (the landing's own is still on its way back)
        local x, y, z, q, h, f = eye()
        local a, b, e = game("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        if not x or not a then return end
        -- another camera shows the picture: that is left alone. Only not the one that the game shows when nobody has touched anything for a while
        if (a - x) ^ 2 + (b - y) ^ 2 + (e - z) ^ 2 > 4.0 and try("idle", "CAMERA::IS_CINEMATIC_IDLE_CAM_RENDERING", "->b") ~= true then
            if s and not s.told then s.told = true; d.log("perch: another camera shows the picture, ours waits") end
            return
        end
        local id = try("cam", "CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", 0x019286A9, x, y, z, q, 0.0, h, clamp(f, 5.0, 120.0), true, 2)
        if not id or id < 0 or game("CAMERA::DOES_CAM_EXIST", "i32->b", id) ~= true then d.log("perch: no camera of our own, the game's stays"); return end
        game("CAMERA::SET_CAM_ACTIVE", "i32,b->", id, true)
        game("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
        cam = { id = id, time = 0.0, k = 0.0, h = h, q = q, eh = 0.0, eq = 0.0, th = 9.0, look = 0.0, feed = 0.0, free = nil }
    end
    local LOOK_UD = vise.joaat("INPUT_LOOK_UD")
    local function cam_step(ped, x, y, z, dt)
        local c = cam
        if not c then return end
        c.time = c.time + dt
        local ex, ey, ez, q, h = eye()
        if not ex or game("CAMERA::DOES_CAM_EXIST", "i32->b", c.id) ~= true or (c.over or 0.0) > 2.0 then cam_gone(); return end
        local rx, ry = vise.input.pad_axis("RX") or 0.0, vise.input.pad_axis("RY") or 0.0
        if math.abs(rx) > 0.15 or math.abs(ry) > 0.15 then c.his = true end
        -- he turns to the city: the game's camera goes behind him in one frame, unseen, because ours is on the screen
        if s and s.turned and not c.reset then
            c.reset = true
            if not c.his and math.abs(wrap(h - s.h)) > 0.5 then try("behind", "CAMERA::_RESET_GAMEPLAY_CAM_HEADING", "->"); c.wait = 0.0 end
        end
        if c.lh and math.abs(wrap(h - c.lh)) > 0.45 then c.eh, c.th = wrap(c.h - h), 0.0; c.e0 = c.eh end      -- it jumped: go on from what was seen
        c.lh = h
        if c.th < 1.05 then c.th = c.th + dt; c.eh = c.e0 * (1.0 - smooth(c.th / 1.05)) else c.eh = 0.0 end
        c.h = wrap(h + c.eh)
        c.q = q
        -- and it looks down a little, through the same control as his stick
        if s and not c.his and c.time < 2.2 and s.phase ~= "come" then
            local off = -S.DOWN - math.deg(q)
            local want = math.abs(off) < 1.5 and 0.0 or clamp(off / 30.0, -0.7, 0.7)
            c.feed = c.feed + (want - c.feed) * (1.0 - math.exp(-7.0 * dt))
            if math.abs(c.feed) > 0.06 then try("look", "PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, LOOK_UD, -c.feed) end
        end
        -- how far back: slowly out when he is there, quicker in again when he goes
        local on = s ~= nil and s.phase ~= "dive" and s.phase ~= "up"
        c.over = on and 0.0 or (c.over or 0.0) + dt
        c.k = clamp(c.k + (on and dt / 1.1 or -dt / 0.55), 0.0, 1.0)
        local k = smooth(c.k) * clamp(S.CAMERA, 0.0, 1.0)
        local cq, sq = math.cos(q), math.sin(q)
        local lx, ly, lz = -math.sin(c.h) * cq, math.cos(c.h) * cq, sq                      -- the way it looks
        -- the game's own place, turned round by what is still left of the jump
        local ox, oy, oz = ex - x, ey - y, ez - z
        if c.eh ~= 0.0 then local cs, sn = math.cos(c.eh), math.sin(c.eh); ox, oy = ox * cs - oy * sn, ox * sn + oy * cs end
        local own = -(ox * lx + oy * ly + oz * lz)
        local back = math.max(0.0, S.BACK - own) * k
        -- lower than the game's own, but never into the roof: over the street it may go down, over the roof it stays above the stone
        if s then c.stone, c.ax, c.ay, c.nx, c.ny = s.z - s.low + 0.28, s.x, s.y, s.nx, s.ny end
        local up = S.UP
        if up < 0.0 and c.stone then up = math.min(0.0, math.max(up, c.stone + 0.15 - z - oz)) end
        c.look = c.look - dt
        if c.look <= 0.0 then                                                  -- something behind it: not so far
            c.look = 0.1
            local bx, by, bz = x + ox, y + oy, z + oz + up
            local far = math.max(0.3, S.BACK - own) + 0.4
            local _, _, _, l = d.ray(ped, bx, by, bz, bx - lx * far, by - ly * far, bz - lz * far, 17)
            c.room = l and math.max(0.0, l - 0.45) or far
        end
        c.free = (c.free or 0.0) + ((c.room or 0.0) - (c.free or 0.0)) * (1.0 - math.exp(-((c.room or 0.0) < (c.free or 0.0) and 20.0 or 6.0) * dt))
        back = math.min(back, c.free)
        c.x, c.y, c.z = x + ox - lx * back, y + oy - ly * back, z + oz - lz * back + up * k
        if c.stone then
            local out = (c.x - c.ax) * c.nx + (c.y - c.ay) * c.ny               -- how far it is out over the street
            c.z = math.max(c.z, c.stone - 4.0 * smooth(out / 2.0) - 4.0 * (1.0 - k))
        end
        game("CAMERA::SET_CAM_COORD", "i32,v3,b->", c.id, c.x, c.y, c.z, false)
        game("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", c.id, q, 0.0, c.h, 2, false)
        if not on and c.k <= 0.0 and math.abs(c.eh) < 0.002 then cam_gone() end
    end
    -- for the grapple's mark: what is really in the middle of the picture
    function p.eye()
        local c = cam
        if not c or not c.x or not s then return nil end
        local cq = math.cos(c.q)
        return { x = c.x, y = c.y, z = c.z, fx = -math.sin(c.h) * cq, fy = math.cos(c.h) * cq, fz = math.sin(c.q), pitch = c.q, heading = c.h }
    end

    -- ===== it begins =====
    -- The way there: up in a curve, round, and down onto the edge with real weight. hop: how high over the edge
    local FALL = 12.0
    local function begin(ped, e, x, y, z, vx, vy, vz, heading, how, air, hop)
        d.mode("hero")
        local spin = wrap(e.h - heading)
        if spin < -2.5 then spin = spin + 2.0 * math.pi end                      -- a half turn always to his left: the other way round the cape stays caught on his right thigh
        local far, top = math.sqrt((e.x - x) ^ 2 + (e.y - y) ^ 2), e.z + 1.0
        local foot = how == "on foot"
        hop = hop or foot and clamp(0.12 + far * 0.10, 0.14, 0.28) or 0.30
        local down_ = math.sqrt(2.0 * hop / FALL)
        local up = foot and clamp(0.15 + far * 0.09 + math.abs(spin) * 0.04 + math.max(0.0, hop - 0.3) * 0.2, 0.16, 0.50) or clamp(math.sqrt(far * far + (top + hop - z) ^ 2) / 4.4, 0.30, 0.50)
        s = { phase = "come", clip = "land", x = e.x, y = e.y, z = e.z, h = e.h, nx = e.nx, ny = e.ny, edge = e.edge, low = e.low, x0 = x, y0 = y, z0 = z, vx = clamp(vx, -9.0, 9.0), vy = clamp(vy, -9.0, 9.0), vz = clamp(vz, -9.0, 9.0),
            h0 = heading, spin = spin, up = up, over = up + down_, hop = hop, time = 0.0, at = 0.0, beat = 0.0, b = 0.0, mix = 0.0, back = 0.0, look = 0.0, nod = 0.0, how = how, air = air }
        cam_begin()
        d.log(string.format("perch: %s, %.1f m to it, the roof behind him is %.1f m lower", air and "asked for in the air" or how, math.sqrt(far * far + (top - z) ^ 2), e.low))
        return true
    end
    -- off the grapple. v: the curve over the edge that would come now, z: the line. true: he stays on the edge instead
    function p.grapple(ped, v, z)
        if not ready() or S.GRAPPLE <= 0 or v.kind ~= "roof" and v.kind ~= "floor" or z.e then return false end
        local sx, sy = d.stick()
        if sx * sx + sy * sy > 0.10 then return false end                       -- he wants to go on
        local f = bat.hook and bat.hook.fired
        local e, why
        if v.kind == "floor" then                                              -- from above, the hook sits on the roof: is its edge close by, on the side he comes from?
            e = find_edge(ped, v.x, v.y, v.z, wrap(v.heading + math.pi), 1.7, 1.3)
            if not e then return false end
        else
            if not f or not f.edge or f.land ~= z.land then return false end
            e, why = place_on(ped, f.edge[1], f.edge[2], f.edge[3], f.edge[4], f.edge[5])
            if not e then d.log("perch: over the edge instead, " .. why); return false end
        end
        begin(ped, e, v.x0, v.y0, v.z0, v.vx, v.vy, v.vz, v.heading, "off the grapple")
        p.step(ped, v.x0, v.y0, v.z0, tick)                                     -- in this very frame, or he would stand still for one
        return true
    end
    -- on foot, with the button. Pressed in the air, shortly before he comes down: it counts as soon as he stands
    local was_b, asked, knelt = false, 0.0, false
    local refused = 0
    local function refuse(why)                       -- (he crouches everywhere in the city with this button: not a line each time for ever)
        refused = refused + 1
        if refused <= 60 then d.log("perch: not here, " .. why) end
    end
    local function button(ped, x, y, z, vz, dt)
        local b = vise.input.pad_is_down("B") == true
        -- (B while D-pad left is held opens the menu: that press is not for the edge, not later either, because it was down already)
        local hit = b and not was_b and vise.input.pad_is_down("DPAD_LEFT") ~= true or vise.input.just_pressed("LCTRL") == true
        was_b = b
        if hit and bat.quiet and bat.quiet() then hit = false end
        if s then return hit end
        local mode, air = d.mode(), false
        if hit and (mode == "glide" or mode == "throw" or mode == "hero") and not (bat.target and bat.target.held) then asked, hit = 1.2, false end
        if hit and mode == "idle" and d.lands and d.lands() then asked, hit = 1.2, false end      -- the landing on one knee is still fading: right after it
        if asked > 0.0 then
            if mode ~= "hero" then asked = asked - dt end                       -- (on one knee: when he is up again)
            if mode == "zip" or mode == "vault" then asked = 0.0 end
            if mode == "hero" or d.lands and d.lands() then knelt = true
            elseif mode == "idle" and math.abs(vz) <= 1.0 then asked, hit, air = 0.0, true, not knelt end
        else knelt = false end
        if not hit or S.ON <= 0 then return false end
        local no = not ready() and "not unpacked yet" or d.lands and d.lands() and "the landing isn't over" or mode ~= "idle" and "he is in " .. tostring(mode) or math.abs(vz) > 1.0 and "he falls"
            or bat.fight and (bat.fight.on or (bat.fight.last or 0.0) > 0.0) and "he fights" or bat.target and bat.target.held and "he aims" or nil
        if no then refuse(no); return false end
        local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0
        local e, why = find_edge(ped, x, y, z, h, S.REACH, 2.2)
        if not e then refuse(why); return false end
        local over_ = S.RAILS > 0 and fence(ped, x, y, z - 1.0, e) or nil
        begin(ped, e, x, y, z, 0.0, 0.0, 0.0, h, "on foot", air, over_ and over_ + 0.05 or nil)
        if over_ then
            s.fence, s.home = over_, { x = x, y = y, z = z, ox = x - e.x, oy = y - e.y }
            d.log(string.format("perch: over a railing, %.1f m", over_))
        end
        return false
    end

    -- ===== every frame =====
    function p.on() return s ~= nil end
    local function over(why)                         -- he is the game's again; what is left of the pose fades
        if not s then return end
        d.log("perch: " .. why)
        s.out = true
        d.mode("idle", why)
    end
    local function people(ped, x, y, z)              -- who is below, in reach of a glide
        local T = bat.target
        if S.MARKS <= 0.0 or not T or not T.ask then return end
        T.ask("perch", { reach = 95.0, up = 0.0, down = 95.0, low = 89.0, cone = 90.0, standing = true, eye = 0.4 })
        for i = 1, math.min(T.n, 8) do
            local e = T.list[i]
            local high = z - e.z
            local flat = math.sqrt((e.x - x) ^ 2 + (e.y - y) ^ 2)
            if e.seen and high > 4.0 and flat > math.max(3.0, high * 0.42) and flat < high * 5.0 then T.mark(e.x, e.y, e.z, { look = "soft", name = "perch" .. i, k = S.MARKS }) end
        end
    end
    function p.watch(ped, x, y, z, vz, dt)
        now, tick, frame = now + dt, dt, frame + 1
        if s and s.out and drew < frame - 1 then s, p.k = nil, 0.0 end         -- no pose any more: this crouch is over for good, the next one may come
        if work[1] and now > 1.8 then unpack_some() end
        bones(ped)
        p.pressed = button(ped, x, y, z, vz, dt)
        if gone then                                                           -- off the edge: first straight out, then the glide follows the camera as ever
            gone = gone + dt
            bat.steer = smooth((gone - 1.0) / 0.6)
            if gone >= 1.6 or d.mode() ~= "throw" and d.mode() ~= "glide" then gone, bat.steer = nil, nil end
        end
        if s and not s.out and d.mode() ~= "hero" then s.out = true; d.log("perch: he is off it, " .. d.mode()) end
        bat.hang = s ~= nil and not s.out and s.phase ~= "come" and s.low > 0.30      -- on a wall his cape hangs down behind it
        -- there it lies heavy: softly in when his feet are on the edge, softly out when he leaves it
        local sits = s ~= nil and not s.out and (s.phase == "down" or s.phase == "stay" or s.phase == "step")
        local r = clamp((bat.lull or 0.0) + (sits and dt / 0.7 or -dt / 0.4), 0.0, 1.0) * (S.CALM > 0.0 and 1.0 or 0.0)
        bat.lull = r > 0.0 and r or nil
        if bat.hook then bat.hook.perched = s ~= nil and not s.out and (s.phase == "stay" or s.phase == "step") end
    end
    -- the game's camera looks somewhere else: behind him with it, or the glide would turn round and carry him back onto the roof
    local function look_out()
        local _, _, _, _, h = eye()
        if h and math.abs(wrap(h - s.h)) > 1.0 then try("behind", "CAMERA::_RESET_GAMEPLAY_CAM_HEADING", "->"); d.log(string.format("perch: the camera was %.0f degrees off, now it looks where he dives", math.abs(math.deg(wrap(h - s.h))))) end
    end
    local function leave_dive(ped)
        local v = S.LEAP
        local fx, fy = s.nx, s.ny
        s.out, gone = true, 0.0
        d.log("perch: head first off it")
        d.mode("idle", "leaps")
        d.throw(fx * v * 0.70, fy * v * 0.70, -2.4, fx * v, fy * v, -0.8, "off the perch", 0.50, true)
        game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, fx * v * 0.70, fy * v * 0.70, -2.4)      -- moving in this very frame already
    end
    -- the next movement. All of them begin and end in the same crouch; what he has breathed in by then goes out softly
    local function to(phase, clip) s.phase, s.clip, s.at, s.mix = phase, clip, 0.0, s.b; s.b = 0.0 end
    local function curve(p0, v0, p1, v1, t, long) local t2, t3 = t * t, t * t * t; return (2 * t3 - 3 * t2 + 1) * p0 + (t3 - 2 * t2 + t) * long * v0 + (3 * t2 - 2 * t3) * p1 + (t3 - t2) * long * v1 end
    local function ahead_(ped, go)                   -- is there an edge for one more step that way? It may run a little in or out from here
        local way = clips.right.way
        local rx, ry = s.ny * go, -s.nx * go
        for _, o in ipairs({ 0.0, 0.09, -0.09 }) do
            local qx, qy = s.x + rx * way + s.nx * (s.edge + o), s.y + ry * way + s.ny * (s.edge + o)
            local a = place_on(ped, qx, qy, s.z, s.nx, s.ny)
            if a and math.abs(a.z - s.z) < 0.06 and not down(ped, qx + s.nx * 0.10, qy + s.ny * 0.10, s.z + 0.5, 1.2) then
                local g = down(ped, s.x + rx * way * 0.5 + s.nx * (s.edge - 0.08), s.y + ry * way * 0.5 + s.ny * (s.edge - 0.08), s.z + 0.5, 0.7)
                if g and not d.ray(ped, s.x, s.y, s.z + 0.9, a.x, a.y, a.z + 0.9, 19) then return a end
            end
        end
        return nil
    end
    -- Something bigger has him: a cutscene, or the game put him somewhere else (a mission, a loaded game), or he is dead. Then he is let go at once, the camera too
    local function place(ped, x, y, z) s.px, s.py, s.pz = x, y, z; d.place(ped, x, y, z) end
    local function taken(ped, x, y, z, dt)
        if s.px and (x - s.px) ^ 2 + (y - s.py) ^ 2 + (z - s.pz) ^ 2 > 16.0 then return "the game has him somewhere else" end
        s.ask = (s.ask or 0.0) - dt
        if s.ask > 0.0 then return nil end
        s.ask = 0.25
        if game("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true then return "a cutscene" end
        if game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) == true then return "he is dead" end
        return nil
    end
    function p.step(ped, px, py, pz, dt)
        if not s then d.mode("idle", "no perch"); return end
        local why = taken(ped, px, py, pz, dt)
        if why then cam_gone(); over(why); return end
        s.time = s.time + dt
        for _, b in ipairs(WALK) do game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, b, true) end
        for _, b in ipairs(OTHER) do game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, b, true) end
        try("duck", "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, DUCK, true)
        s.mix = math.max(0.0, s.mix - dt / 0.14)
        local land = clips.land
        if s.phase == "come" then
            local T, t = s.over, math.min(s.time, s.over)
            local top = s.z + 1.0
            local x, y = curve(s.x0, s.vx, s.x, 0.0, t / T, T), curve(s.y0, s.vy, s.y, 0.0, t / T, T)
            local z
            if s.z0 > top + s.hop then z = curve(s.z0, math.min(s.vz, 0.0), top, -2.4, t / T, T)      -- from above: straight down onto it
            elseif t < s.up then z = curve(s.z0, math.min(s.vz, 3.0 * (top + s.hop - s.z0) / s.up), top + s.hop, 0.0, t / s.up, s.up)
            else z = top + s.hop - 0.5 * FALL * (t - s.up) ^ 2 end
            s.turned = t > T - 0.05
            place(ped, x, y, s.time >= T and top or z)
            game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, 0.0, 0.0, 0.0)
            d.face(ped, s.h0 + s.spin * smooth((t - 0.02) / (T - 0.05)))
            s.at = s.time - T + land.touch                                      -- his feet are there when he is
            if s.time >= T then
                d.stand(ped, s.x, s.y, s.z, 0.0, 0.0)
                place(ped, s.x, s.y, top)                                       -- (that one puts him a little higher)
                d.face(ped, s.h)
                s.phase = "down"
                d.shake(150, 170)
                if bat.touch and s.how ~= "on foot" then pcall(bat.touch, ped, "line", s.x, s.y, s.z, 0.0, 0.0) end
            end
            d.pose(ped, dt, 0.4)
            return
        end
        -- ===== there =====
        local sx, sy = d.stick()
        if vise.input.just_pressed("SPACE") == true or vise.input.pad_is_down("X") == true and not s.x_was then s.wish = "dive" end
        s.x_was = vise.input.pad_is_down("X") == true
        -- the stick, as he sees it: along the edge (to his right), away from it, or out
        local c = cam and cam.h or select(5, eye()) or s.h
        local wx, wy = sx * math.cos(c) - sy * math.sin(c), sx * math.sin(c) + sy * math.cos(c)
        local along, out = wx * s.ny - wy * s.nx, wx * s.nx + wy * s.ny
        if out < -0.75 and math.abs(along) < 0.55 then s.back = s.back + dt else s.back = 0.0 end
        local near = bat.fight and (bat.fight.near or 0) > 0 and (bat.fight.queue or 0.0) > 0.0 and bat.fight.foe ~= nil
        if s.wish ~= "dive" and (p.pressed or s.back > 0.20 or near) then
            s.wish, s.why = "up", near and "somebody is behind him, he stands up" or p.pressed and "he stands up, the button" or "he stands up, the stick"
        end
        local go = S.STEP > 0.0 and not s.wish and math.abs(along) > 0.45 and (along > 0.0 and 1.0 or -1.0) or 0.0
        if s.phase == "down" then
            s.at = s.at + dt
            if s.at >= land.long then s.phase, s.clip, s.at, s.beat, s.b = "stay", "breath", 0.0, 0.0, 0.0
            elseif s.at < land.touch + 0.40 then go = 0.0 end
        elseif s.phase == "stay" then                                          -- he breathes, nothing else
            s.beat = s.beat + dt
            s.b = 0.5 - 0.5 * math.cos(s.beat * 1.45)
            s.at = s.b / clips.breath.fps
        end
        local function step_on(left)                                            -- one step along the edge, if there is still one
            local a = ahead_(ped, go)
            if not a then return false end
            to("step", go > 0.0 and "right" or "left")
            s.at, s.to, s.go = left or 0.0, a, go
            return true
        end
        if s.phase == "stay" and s.wish == nil and go ~= 0.0 then
            s.look_ = (s.look_ or 0.0) - dt
            if s.look_ <= 0.0 and not step_on() then s.look_ = 0.15 end         -- none: asked again seven times a second
        elseif s.phase == "step" then
            local m = clips[s.clip]
            s.at = s.at + dt * clamp(S.STEP * m.long / m.way, 0.6, 1.8) * (s.wish and 1.8 or 1.0)
            if s.at >= m.long then
                local left = s.at - m.long
                s.went = (s.went or 0.0) + m.way
                s.x, s.y, s.z, s.low, s.to = s.to.x, s.to.y, s.to.z, s.to.low, nil
                if go == 0.0 or not step_on(left) then s.phase, s.clip, s.at, s.beat, s.b, s.mix = "stay", "breath", 0.0, 0.0, 0.0, 0.0 end
            end
        end
        if s.wish and (s.phase == "stay" or s.phase == "down" and s.at >= land.touch + 0.42) then
            local wish = s.wish
            s.wish = nil
            if wish == "dive" then to("dive", "leap"); d.shake(120, 150); look_out()
            else
                if not s.home and s.low > 0.30 then s.home = { x = s.x - s.nx * 0.62, y = s.y - s.ny * 0.62, z = s.z - s.low + 1.0, ox = -s.nx * 0.62, oy = -s.ny * 0.62 } end      -- on a wall: down from it backwards
                if s.home then
                    local o = s.home
                    local hx, hy = s.x + o.ox, s.y + o.oy                       -- (he may have gone along the edge meanwhile)
                    local g = down(ped, hx, hy, s.z + 1.8, 6.2)
                    if not g or d.ray(ped, hx, hy, g + 0.25, hx, hy, g + 1.8, 19) then hx, hy, g = o.x, o.y, o.z - 1.0 end
                    to("over", "back")
                    s.gx, s.gy, s.gz, s.hop = hx, hy, g, s.fence and s.fence - 0.05 or 0.14
                    s.fly = 0.42 + 0.62 * math.sqrt(2.0 * math.max(0.0, s.z + s.hop - g) / 11.0)      -- so long in the air
                else to("up", "rise") end
            end
        end
        -- where he looks: with the camera, as far as a neck goes
        local q = cam and cam.q
        if not q then local _, _, _, a = eye(); q = a or 0.0 end
        local turn = clamp(wrap(c - s.h), -1.15, 1.15)
        if math.abs(wrap(c - s.h)) > 2.3 or s.phase ~= "stay" and s.phase ~= "down" and s.phase ~= "step" then turn = 0.0 end      -- (or the camera sees his face)
        s.look = s.look + (turn - s.look) * (1.0 - math.exp(-4.0 * dt))
        s.nod = s.nod + (clamp(math.deg(q) * 0.35, -14.0, 10.0) - s.nod) * (1.0 - math.exp(-4.0 * dt))
        people(ped, s.x, s.y, s.z + 1.0)
        -- where he is. While a movement carries him away from the spot his real place goes with it, and the pose back by as much
        local x, y, z = s.x, s.y, s.z + 1.0
        s.sx, s.sy, s.sz = 0.0, 0.0, 0.0
        if s.phase == "step" then
            local m = clips[s.clip]
            local w = smooth(s.at / m.long)
            local a = s.to
            x, y, z = x + (a.x - x) * w, y + (a.y - y) * w, z + (a.z - s.z) * w
        elseif s.phase == "up" then
            local m = clips.rise
            s.at = math.min(m.long, s.at + dt)
            local u = s.at / m.long
            s.sy = -m.back * smooth(u)
            x, y, z = x + s.nx * s.sy, y + s.ny * s.sy, z - (s.low > 0.04 and s.low * smooth((u - 0.30) / 0.45) or 0.0)
            if u >= 1.0 then
                place(ped, x, y, z)
                d.stand(ped, x, y, z - 1.0, 0.0, 0.0)
                d.pose(ped, dt, 0.36)
                over(s.why)
                return
            end
        elseif s.phase == "over" then
            local m = clips.back
            local flies = s.at >= m.up and s.at < m.down
            s.at = math.min(m.long, s.at + dt * (flies and (m.down - m.up) / s.fly or 1.0))
            local t = clamp((s.at - m.up) / (m.down - m.up), 0.0, 1.0)
            local w = smooth(t)
            x, y, z = x + (s.gx - x) * w, y + (s.gy - y) * w, z + (s.gz - s.z) * t * t + 4.0 * s.hop * t * (1.0 - t)
            if t >= 1.0 and not s.down_ then
                s.down_ = true
                d.stand(ped, s.gx, s.gy, s.gz, 0.0, 0.0)
                d.shake(90, 90)
            end
            if s.at >= m.long then
                place(ped, x, y, z)
                d.pose(ped, dt, 0.36)
                over(s.why)
                return
            end
        elseif s.phase == "dive" then
            local m = clips.leap
            s.at = math.min(m.long, s.at + dt)
            local u = s.at / m.long
            s.sy, s.sz = 0.80 * u * u, -0.34 * u * u                            -- at the end he really is out there, with the speed of the dive
            place(ped, x + s.nx * s.sy, y + s.ny * s.sy, z + s.sz)
            d.face(ped, s.h)
            d.pose(ped, dt, 0.3, 0.0)                                           -- underneath he is already in the dive
            if u >= 1.0 then leave_dive(ped) end
            return
        end
        place(ped, x, y, z)
        game("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, 0.0, 0.0, 0.0)
        d.face(ped, s.h)
        d.pose(ped, dt, 0.36)
    end

    -- ===== his body =====
    local THROWS = {}
    for i = 1, #names do local n = names[i]; THROWS[n] = string.find(n, "^skel_r_") and (string.find(n, "clavicle") or string.find(n, "arm") or string.find(n, "hand") or string.find(n, "finger")) and true or nil end
    local TURNS = { skel_neck0 = 0.20, skel_neck1 = 0.22, skel_neck2 = 0.24, skel_head = 0.28 }      -- only the neck: his fist stays where it is
    local function mul(ax, ay, az, aw, bx, by, bz, bw)
        return aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz
    end
    local function one(name, r, k)
        local x, y, z, w = d.turn(clips[s.clip], name, s.at)
        if s.mix > 0.0 then
            local a, b, c, q = d.turn(clips.breath, name, s.mix / clips.breath.fps)
            if a and x then x, y, z, w = d.between(x, y, z, w, a, b, c, q, smooth(s.mix) * math.max(0.0, 1.0 - s.at / 0.14)) end
        end
        if not x then return end
        local t = TURNS[name]
        if t then                                                              -- he looks round: about the bone's own length, and up or down
            local h = s.look * t * 0.5
            x, y, z, w = mul(x, y, z, w, math.sin(h), 0.0, 0.0, math.cos(h))
            if name == "skel_neck2" or name == "skel_head" then h = math.rad(s.nod) * 0.25; x, y, z, w = mul(x, y, z, w, 0.0, 0.0, math.sin(h), math.cos(h)) end
        end
        if k < 1.0 then x, y, z, w = d.between(r.x, r.y, r.z, r.w, x, y, z, w, k) end
        r.x, r.y, r.z, r.w = x, y, z, w
    end
    function p.waist(rows)
        if p.k <= 0.0 or not s then return end
        for _, name in ipairs({ "skel_pelvis", "skel_spine_root" }) do one(name, rows[name].rot, p.k) end
    end
    local before = 0.0
    function p.put(rows, set, dt, time)
        drew = frame
        local mode, fresh = d.mode(), time < before
        before = time
        if s and s.out and fresh then s, p.k = nil, 0.0 end
        if s and (mode == "hero" or mode == "idle") then p.f = nil end
        if s and mode == "hero" and s.phase == "come" then p.k = s.air and smooth(s.time / 0.26) or s.how == "on foot" and 1.0 or math.max(p.k, smooth(s.time / (s.over * 0.62)))
        elseif s and (mode == "hero" or mode == "idle") then
            p.k = math.min(1.0, p.k + dt / 0.10)
        else                                                                    -- into the dive, onto the line: it goes gently, at both ends
            if not p.f then p.f, p.k0 = 1.0, p.k end
            p.f = math.max(0.0, p.f - dt / 0.30)
            p.k = p.k0 * smooth(p.f)
        end
        if p.k <= 0.0 then
            if s and s.out then s = nil end
            if added then added = false; for name, row in pairs(extra) do if set[name] == row then set[name] = nil; pcall(vise.anim.pose.clear, d.who(), name) end end end
            return
        end
        if not s then return end
        for i = 1, #names do
            local name = names[i]
            local row = rows[name] or extra[name]
            if not row then row = { rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }; extra[name] = row end
            if name ~= "skel_pelvis" and name ~= "skel_spine_root" then one(name, row.rot, not rows[name] and 1.0 or THROWS[name] and p.k * (1.0 - (bat.a or 0.0)) or p.k) end
        end
        local x, y, z = d.hips(clips[s.clip], s.at)
        if s.mix > 0.0 then
            local a, b, c = d.hips(clips.breath, s.mix / clips.breath.fps)
            local e = smooth(s.mix) * math.max(0.0, 1.0 - s.at / 0.14)
            x, y, z = x + (a - x) * e, y + (b - y) * e, z + (c - z) * e
        end
        y, z = y - (s.sy or 0.0), z - (s.sz or 0.0)
        root.pos.x, root.pos.y, root.pos.z = x * p.k, y * p.k, z * p.k
        added = true
        for name, row in pairs(extra) do set[name] = row end
    end
    function p.late(ped, dt)
        if not cam and s and s.phase == "stay" and (s.tries or 0) < 60 then     -- the camera of a landing was still there: again when it is gone
            s.wait = (s.wait or 0.0) - dt
            if s.wait <= 0.0 then s.wait, s.tries = (s.tries or 0) < 8 and 0.25 or 1.0, (s.tries or 0) + 1; cam_begin() end
        end
        if not cam then return end
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if x then cam_step(ped, x, y, z, dt) else cam_gone() end
    end
    function p.stop(why) if s and not s.out then over(why or "something else") end end
    function p.drop()
        s, p.k, bat.hang, gone, bat.steer, bat.lull = nil, 0.0, nil, nil, nil, nil
        cam_gone()
        if bat.hook then bat.hook.perched = false end
    end
    function p.clean(set) cam_gone(); if added then added = false; for name, row in pairs(extra) do if set[name] == row then set[name] = nil end end end end
    return p
end

return P
