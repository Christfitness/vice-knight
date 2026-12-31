-- Who is there, who is chosen, and the marks on the screen. One for all: batarangs, glide takedown, takedowns in a fight, the grapple's mark.
-- batman_grapple_glide.luau makes it once (bat.target) and calls step(), late() and draw(). It belongs in scripts\lib.
--   ask(who, how)   somebody wants targets in this frame. how = { reach, cone, up, down, low, any, standing, no = function(h), from = {x,y,z} }; without a call for 0.3 s it looks at nothing
--   list, n         who is there, from the left of the picture to the right: h, x, y, z (his chest), dist, side, off, foe, seen
--   chosen          one of them, or nil.  turn(1) = the next to the right, turn(-1) = to the left, pick(h), free()
--   flick()         the right stick: 1, -1 or 0. One flick is one step, however long it is held
--   mark(x,y,z,look) in each frame (tick) in which it is to be seen; it fades in and out by itself. look: a word, or a table { look, name, k }
--   active()        true while marks on people are up: the grapple's mark stays away then
--   veil(x,y,z)     set from outside: true = that place is hidden (smoke), so nobody there is marked from more than 2.5 m away
--   hurt(h)         he was struck: from then on he counts as an enemy.  foe(h, ped): is he one
local P = {}
local got, sides = pcall(require, "batman_sides")         -- who belongs to a crime: robbers are enemies from the start, victims never are
if not got or type(sides) ~= "table" then sides = nil end
local out = {}                                            -- a robber who is knocked out isn't one any more
if sides and vise.events and vise.events.on then
    pcall(vise.events.on, "batman:out", function(p) if type(p) == "table" and p.h then out[p.h] = true end end)
    pcall(vise.events.on, "batman:side", function(p) if type(p) == "table" and p.h then out[p.h] = nil end end)
end

-- ===== change a number here, save, and it reloads while the game runs =====
P.set = {
    MARKS = 1.0,            -- how strong the marks are. 0 = none
    SIZE = 1.0,             -- and how big
    REACH = 45.0,           -- people so far away are looked at (metres), if nobody says anything else
    CONE = 48.0,            -- and so far to each side of the middle of the picture (degrees)
    ANYBODY = 0,            -- 0: only enemies. 1: if none is there, everybody else counts too (never companions, never the police)
    FLICK = 0.62, BACK = 0.34,   -- the stick has to go this far for a step, and come back this far before the next one
}

function P.new(d)                                -- d: game, log, ray (ped, x1, y1, z1, x2, y2, z2, what), clock; first: the crash guard, if there is one already
    local S, game, first = P.set, d.game, d.first
    -- calls that were never made before are marked before the first time: if the game closes at one, it stays off at the next start
    local guard, sure = {}, nil
    if not first then
        first = function(name)
            local g = guard[name]
            if g == nil then
                g = vise.storage.get("t_" .. name) or ""
                if g == "testing" then g = "off"; vise.storage.set("t_" .. name, "off"); d.log("targets: the game closed at \"" .. name .. "\" last time, so that stays off") end
                guard[name] = g
            end
            if g == "" then guard[name] = "testing"; vise.storage.set("t_" .. name, "testing"); sure = 2.5 end
            return g ~= "off"
        end
    end
    local function settled(ok) for n, g in pairs(guard) do if g == "testing" then guard[n] = ok and "ok" or ""; vise.storage.set("t_" .. n, guard[n]) end end; sure = nil end
    local T = { list = {}, n = 0, chosen = nil, held = false }
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end

    -- ===== what somebody is: asked rarely, kept for a while =====
    local known, kept, now = {}, 0, 0.0
    local hit = {}                               -- whom he has struck: h > until when
    function T.hurt(h) hit[h] = now + 20.0 end
    local function what(h, ped)
        local k = known[h]
        if k and k.till > now then return k end
        if not k then
            if kept > 160 then table.clear(known); table.clear(hit); kept = 0 end
            kept = kept + 1
            k = { no = game("PED::IS_PED_HUMAN", "h->b", h) == false }
            if not k.no and first("target_cop") then k.cop = game("PED::_IS_PED_A_COP", "h->b", h) == true end
            known[h] = k
        end
        k.friend = first("target_group") and game("PED::IS_PED_IN_GROUP", "h,b->b", h, false) == true
        k.fights = first("target_combat") and game("PED::IS_PED_IN_COMBAT", "h,h->b", h, ped) == true
        local side = sides and sides.of(h)
        if side == "victim" then k.friend = true elseif side == "foe" then k.fights, k.friend = true, out[h] == true end
        k.till = now + 0.45 + kept % 7 * 0.04
        return k
    end
    function T.victim(h) return sides ~= nil and sides.of(h) == "victim" end      -- of a crime: a batarang that meets him only falls down
    function T.foe(h, ped) local k = what(h, ped); return not k.no and not k.friend and (k.fights or (hit[h] or 0.0) > now) end

    -- ===== who is there: some of them each frame, so that a full street never makes one long frame =====
    local asked, how, by = -9.0, {}, nil
    local scan, wait, spare, old, taken = nil, 0.0, {}, {}, {}
    local cam = { x = 0.0, y = 0.0, z = 0.0, h = 0.0, p = 0.0, at = -1.0 }
    function T.ask(who, want) asked, by, how = now, who, want or {} end
    local function camera()
        if cam.at == now then return true end
        local p, _, h = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        local x, y, z = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        if not p or not x then return false end
        cam.x, cam.y, cam.z, cam.h, cam.p, cam.at = x, y, z, h, p, now
        return true
    end
    local function where(e)                      -- seen from the camera: how far to the left, how far up, how far from the middle (degrees)
        local dx, dy, dz = e.x - cam.x, e.y - cam.y, e.z - cam.z
        e.side = math.deg(wrap(math.atan2(-dx, dy) - cam.h))
        e.up = math.deg(math.atan2(dz, math.max(math.sqrt(dx * dx + dy * dy), 0.1)) - cam.p)
        e.off = math.sqrt(e.side * e.side + e.up * e.up)
    end
    local lost = 0.0
    local function look(ped, px, py, pz, dt)
        wait = wait - dt
        if not scan then
            if wait > 0.0 or not first("target_people") then return end
            wait = 0.10
            local count = math.min(game("VISE::_POOL_SNAPSHOT", "i32->i32", 0) or 0, 400)                 -- 0 = people
            -- all at once: another part takes a list of its own in between
            for i = 1, count do taken[i] = game("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, i - 1) or false end
            scan = { i = 1, count = count, n = 0, foes = 0 }
        end
        local reach, last = how.reach or S.REACH, math.min(scan.count, scan.i + 39)
        local ox, oy, oz = px, py, pz
        if how.from then ox, oy, oz = how.from[1], how.from[2], how.from[3] end
        for i = scan.i, last do
            local h = taken[i]
            if h and h ~= ped and scan.n < 24 and vise.native.handle_valid(h) then
                local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
                if x and not (x == 0.0 and y == 0.0) then                         -- for somebody who is gone the game says 0, 0, 0
                    local dx, dy, dz = x - ox, y - oy, z - oz
                    local l = math.sqrt(dx * dx + dy * dy + dz * dz)
                    if l < reach and l > 0.3 and not (l > 2.5 and T.veil and T.veil(x, y, z)) and dz < (how.up or 30.0) and dz > -(how.down or 30.0)
                        and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true) ~= true
                        and game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) ~= true then
                        local k = what(h, ped)
                        local foe = k.fights or (hit[h] or 0.0) > now
                        if not k.no and not k.friend and (foe or not k.cop) and not (how.no and how.no(h))
                            and not (how.standing and game("PED::IS_PED_RAGDOLL", "h->b", h) == true) then
                            scan.n = scan.n + 1
                            local e = spare[scan.n]
                            if not e then e = {}; spare[scan.n] = e end
                            e.h, e.x, e.y, e.z, e.dist, e.foe = h, x, y, z + 0.25, l, foe
                            if foe then scan.foes = scan.foes + 1 end
                        end
                    end
                end
            end
        end
        scan.i = last + 1
        if last < scan.count then return end
        -- everybody has been looked at. Somebody who fights him counts before all the others
        local new, n = old, 0
        for i = 1, scan.n do
            local e = spare[i]
            if e.foe or scan.foes == 0 and (S.ANYBODY ~= 0 or how.any) then
                n = n + 1
                e.seen, e.look = false, 0.0
                for k = 1, T.n do local o = T.list[k]; if o.h == e.h then e.seen, e.look = o.seen, o.look; break end end
                spare[i] = new[n]                -- the old entry of this place is used again for the next look
                new[n] = e
                where(e)
            end
        end
        for i = #new, n + 1, -1 do new[i] = nil end
        old, T.list, T.n, scan = T.list, new, n, nil
        table.sort(new, function(a, b) return a.side > b.side end)               -- from left to right
    end

    -- can he get at him? Up to three lines a frame, from his own chest: what only the camera sees past a corner he can't hit
    local round = 0
    local function sight(ped, px, py, pz)
        for _ = 1, math.min(3, T.n) do
            round = round % T.n + 1
            local e = T.list[round]
            if e.look <= now then
                e.look = now + (T.chosen and e.h == T.chosen.h and 0.10 or 0.28)
                e.seen = d.ray(ped, px, py, pz + (how.eye or 0.45), e.x, e.y, e.z, 19) == nil     -- 19 = walls, things and cars
            end
        end
    end

    -- a button was pressed and it has to be known now who is there: everybody at once, just this once
    function T.hurry(ped, px, py, pz)
        if not camera() then return end
        scan, wait = nil, 0.0
        for _ = 1, 11 do look(ped, px, py, pz, 0.0); if not scan then break end end
        for i = 1, T.n do T.list[i].look = 0.0 end
        for _ = 1, 4 do sight(ped, px, py, pz) end
        if not T.held then T.chosen = T.best() end
    end

    -- ===== who is chosen =====
    local function fits(e, more) return e.seen and math.abs(e.side) < (how.cone or S.CONE) + (more or 0.0) and e.up > -(how.low or 40.0) and e.up < 40.0 end
    local function entry(h) for i = 1, T.n do if T.list[i].h == h then return T.list[i] end end return nil end
    function T.pick(h) T.chosen = h and entry(h) or nil; T.held, lost = T.chosen ~= nil, 0.0; return T.chosen end
    function T.free() T.chosen, T.held, lost = nil, false, 0.0 end
    function T.best()                            -- the one closest to where he looks; near is a little better
        local best, who = 1e9, nil
        for i = 1, T.n do
            local e = T.list[i]
            if fits(e) then
                local cost = e.off + e.dist * 0.35
                if cost < best then best, who = cost, e end
            end
        end
        return who, best
    end
    function T.turn(dir)                         -- the next one in the picture on that side; past the last one it begins again on the other side
        local c = T.chosen
        if not c then T.chosen = T.best(); T.held = T.chosen ~= nil; return T.chosen end
        local best, who, far, other = 1e9, nil, -1.0, nil
        for i = 1, T.n do
            local e = T.list[i]
            if e.h ~= c.h and fits(e, 6.0) then
                local a = (c.side - e.side) * dir                                -- to the right is less to the left
                if a == 0.0 then a = (e.dist - c.dist) * dir * 1e-3 end
                if a > 0.0 then if a < best then best, who = a, e end elseif -a > far then far, other = -a, e end
            end
        end
        local to = who or other
        if to then T.chosen, T.held, lost = to, true, 0.0 end
        return to
    end
    local home = true
    function T.flick()                           -- one step for each time the stick goes out; near the middle again it may go once more
        local x = vise.input.pad_axis("RX") or 0.0
        if not home and math.abs(x) < S.BACK then home = true end
        if home and math.abs(x) > S.FLICK then home = false; return x > 0.0 and 1 or -1 end
        return 0
    end

    -- ===== the marks. Own drawing, thin lines only =====
    -- soft: could be chosen. chosen: he is it. pinned: gets one as well. grapple: the hook goes there. grapple_edge: and he gets up on it
    local LOOKS = {
        soft = { r = 19.0, a = 0.90, t = 3.2, c = { 0.94, 0.97, 1.00 } },
        chosen = { r = 37.0, a = 1.00, t = 5.2, c = { 1.00, 0.72, 0.16 } },
        pinned = { r = 29.0, a = 1.00, t = 4.2, c = { 1.00, 0.84, 0.45 } },
        claw = { r = 20.0, a = 0.95, t = 3.2, c = { 0.62, 0.90, 1.00 } },
        grapple = { r = 7.0, a = 0.70, t = 1.9, c = { 0.90, 0.94, 0.97 } },
        grapple_edge = { r = 7.0, a = 0.76, t = 1.9, c = { 0.90, 0.94, 0.97 } },
    }
    local marks, unused, up, seen = {}, {}, -9.0, -9.0
    local bx, by_ = buffer.create(16), buffer.create(16)
    function T.mark(x, y, z, look)
        if S.MARKS <= 0.0 then return end
        local kind, name, k, n = look or "soft", nil, 1.0, nil
        if type(kind) == "table" then kind, name, k, n = look.look or "soft", look.name, look.k or 1.0, look.n end
        name = name or kind == "grapple_edge" and "grapple" or kind
        local m = marks[name]
        if not m then
            m = table.remove(unused) or {}
            m.a, m.kind, m.u = 0.0, nil, nil
            marks[name] = m
        end
        if m.kind ~= kind then m.kind, m.since = kind, 0.0 end
        m.x, m.y, m.z, m.k, m.n, m.seen = x, y, z, k, n, now
        if kind ~= "grapple" and kind ~= "grapple_edge" then up = now end
    end
    function T.active() return now - up < 0.12 end
    function T.late(dt)                          -- after everybody has said what is to be marked. In the tick, with this tick's camera: the drawing itself may not ask the game
        if next(marks) == nil or not camera() then return end
        for name, m in pairs(marks) do
            local on = m.seen == now
            m.a = clamp(m.a + (on and dt / 0.12 or -dt / 0.15), 0.0, 1.0)
            m.since = m.since + dt
            if not on and m.a <= 0.0 then marks[name] = nil; unused[#unused + 1] = m
            else
                m.u = nil
                if game("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", m.x, m.y, m.z, bx, by_) == true then
                    m.u, m.v = buffer.readf32(bx, 0), buffer.readf32(by_, 0)
                    m.s = clamp(1.35 - 0.14 * math.log(math.max(math.sqrt((m.x - cam.x) ^ 2 + (m.y - cam.y) ^ 2 + (m.z - cam.z) ^ 2), 1.0)), 0.85, 1.30)
                end
            end
        end
    end
    -- first all of the dark edge, then the light line over it: so it can be read on a white wall at noon and in the dark
    local pen, dark = { n = 0 }, 1.0
    local function line(x1, y1, x2, y2)
        local n = pen.n
        pen[n + 1], pen[n + 2], pen[n + 3], pen[n + 4] = x1, y1, x2, y2
        pen.n = n + 4
    end
    local function ink(c, a, t)
        for i = 1, pen.n, 4 do
            local x1, y1, x2, y2 = pen[i], pen[i + 1], pen[i + 2], pen[i + 3]
            local dx, dy = x2 - x1, y2 - y1
            local l = dark * 1.8 / math.max(0.5, math.sqrt(dx * dx + dy * dy))   -- a little past both ends, so that the ends have an edge too
            vise.ui.draw_line(x1 - dx * l, y1 - dy * l, x2 + dx * l, y2 + dy * l, 0.02, 0.02, 0.03, 0.80 * a, t + dark * 4.0)
        end
        for i = 1, pen.n, 4 do vise.ui.draw_line(pen[i], pen[i + 1], pen[i + 2], pen[i + 3], c[1], c[2], c[3], a, t) end
        pen.n = 0
    end
    local function arc(x, y, r, from, to, n)
        local px, py = x + math.cos(from) * r, y + math.sin(from) * r
        for i = 1, n do
            local w = from + (to - from) * i / n
            local qx, qy = x + math.cos(w) * r, y + math.sin(w) * r
            line(px, py, qx, qy)
            px, py = qx, qy
        end
    end
    -- 1, 2, 3: whose turn it is, when there are several. Two units wide, four high
    local DIGIT = { { 0.3, -1.3, 1.0, -2.0, 1.0, -2.0, 1.0, 2.0 }, { 0.0, -1.5, 1.0, -2.0, 1.0, -2.0, 2.0, -1.2, 2.0, -1.2, 0.0, 2.0, 0.0, 2.0, 2.0, 2.0 },
        { 0.0, -2.0, 2.0, -2.0, 2.0, -2.0, 0.9, -0.3, 0.9, -0.3, 2.0, 0.8, 2.0, 0.8, 1.2, 2.0, 1.2, 2.0, 0.0, 1.6 } }
    function T.draw(w, h)
        if next(marks) == nil or d.clock() - seen > 0.35 then return end          -- the script stands still: they don't stay on the screen
        local px = h / 1080.0
        for _, m in pairs(marks) do
            if m.u and m.a > 0.01 and m.u > -0.05 and m.u < 1.05 and m.v > -0.05 and m.v < 1.05 then
                local L = LOOKS[m.kind] or LOOKS.soft
                local x, y, a, t, c = m.u * w, m.v * h, math.min(1.0, L.a * m.a * S.MARKS * m.k), math.max(1.0, L.t * px), L.c
                local r = L.r * px * m.s * S.SIZE
                dark = px
                if m.kind == "soft" then         -- two short brackets
                    for s = -1, 1, 2 do
                        line(x + s * r, y - r * 0.55, x + s * r, y + r * 0.55)
                        line(x + s * r, y - r * 0.55, x + s * r * 0.62, y - r * 0.55)
                        line(x + s * r, y + r * 0.55, x + s * r * 0.62, y + r * 0.55)
                    end
                elseif m.kind == "claw" then     -- three hooks that close round him: the Batclaw
                    local come = 1.0 - clamp(m.since / 0.16, 0.0, 1.0)
                    local big = r * (1.0 + 0.6 * come * come)
                    for i = 0, 2 do
                        local v = -1.5708 + i * 2.0944
                        local cv, sv = math.cos(v), math.sin(v)
                        line(x + cv * big * 1.25, y + sv * big * 1.25, x + cv * big * 0.80, y + sv * big * 0.80)
                        line(x + cv * big * 0.80, y + sv * big * 0.80, x + math.cos(v + 0.55) * big * 0.52, y + math.sin(v + 0.55) * big * 0.52)
                    end
                elseif m.kind == "grapple" or m.kind == "grapple_edge" then      -- a small open diamond: only its corners. A short line under it: he gets up there
                    for i = 0, 3 do
                        local p, q = i == 0 and 1 or i == 2 and -1 or 0, i == 1 and 1 or i == 3 and -1 or 0
                        line(x + p * r, y + q * r, x + (p * 0.62 - q * 0.38) * r, y + (q * 0.62 + p * 0.38) * r)
                        line(x + p * r, y + q * r, x + (p * 0.62 + q * 0.38) * r, y + (q * 0.62 - p * 0.38) * r)
                    end
                    if m.kind == "grapple_edge" then line(x - r * 0.7, y + r * 1.6, x + r * 0.7, y + r * 1.6) end
                else                             -- three arcs that close in on him and then turn slowly
                    local come = 1.0 - clamp(m.since / 0.16, 0.0, 1.0)
                    local big, spin = r * (1.0 + 0.75 * come * come), m.kind == "chosen" and m.since * 0.55 + come * 0.9 or 0.0
                    for i = 0, 2 do local from = spin - 1.5708 + i * 2.0944; arc(x, y, big, from - 0.62, from + 0.62, 6) end
                    if m.n and DIGIT[m.n] then
                        local u, q = 5.2 * px * S.SIZE, DIGIT[m.n]
                        local ox, oy = x + r * 0.85 + 7.0 * px, y - r * 0.85 - 8.0 * px
                        for i = 1, #q, 4 do line(ox + q[i] * u, oy + q[i + 1] * u, ox + q[i + 2] * u, oy + q[i + 3] * u) end
                    elseif m.kind == "chosen" then arc(x, y, 1.8 * px, 0.0, 6.2832, 4) end      -- a small point in the middle
                end
                ink(c, a, t)
            end
        end
    end

    -- ===== every frame, before anybody asks who is chosen =====
    function T.step(ped, px, py, pz, dt)
        now, seen = now + dt, d.clock()
        if sure then sure = sure - dt; if sure <= 0.0 then settled(true) end end
        if now - asked > 0.30 or not ped then
            wait = 0.0                           -- the next one who asks gets his answer at once
            if T.n > 0 or T.chosen or scan then T.n, scan = 0, nil; T.free(); table.clear(T.list) end
            return
        end
        if not camera() then return end
        look(ped, px, py, pz, dt)
        for i = T.n, 1, -1 do                    -- they move on between two looks
            local e = T.list[i]
            local x, y, z = nil, nil, nil
            if vise.native.handle_valid(e.h) then x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e.h, true) end
            if x and not (x == 0.0 and y == 0.0) then
                e.x, e.y, e.z, e.dist = x, y, z + 0.25, math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2)
                where(e)
            else table.remove(T.list, i); T.n = T.n - 1 end
        end
        sight(ped, px, py, pz)
        local c = T.chosen
        if c then
            c = entry(c.h)
            if c then T.chosen = c end
            if c and fits(c, 14.0) and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", c.h, true) ~= true then lost = 0.0
            else
                lost = lost + dt                 -- behind a post for a moment: he stays the one
                if not c or lost > 0.40 then T.free() end
            end
        end
        if not T.held then                       -- nobody was picked by hand: the best one. But it doesn't jump to and fro between two
            local b = T.best()
            if b and (not T.chosen or b.h ~= T.chosen.h and b.off + 4.0 < T.chosen.off) then T.chosen = b end
        end
    end
    function T.who() return by end
    function T.unload() if sure then settled(false) end end                      -- closed on purpose, not by a crash
    return T
end

return P
