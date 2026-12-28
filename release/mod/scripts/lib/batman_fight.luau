-- Vice Knight 1.3.0 by Christfitness
-- Batman's fighting: X near somebody. He goes for the one the stick points at (or the closest), strikes, and the next press
-- takes him on to the next. The last hit knocks out; nobody is killed.
-- How it plays (who he picks, how he gets there, which move comes next) follows "Batman-Arkham-Combat" by Mix and Jam (Andre Cardoso),
-- https://github.com/mixandjam/Batman-Arkham-Combat, MIT License, Copyright (c) 2021 Mix and Jam. The moves come from there too.
-- batman_grapple_glide.luau reads this file, and with it batman_fight_moves.luau, batman_fight_air.luau and batman_fight_impact.luau. All of
-- them belong in scripts\lib.

local F = {}

-- ===== change a number here, save, and it reloads while the game runs =====
F.set = {
    ON = true,
    PAD = "X",              -- on the controller
    KEY = "R",              -- on the keyboard
    REACH = 3.6,            -- a fight starts with somebody this close in front of him (metres)
    LEAP = 7.0,             -- once he fights, he goes this far for the next one
    LASTS = 4.0,            -- seconds without a hit until the fight is over

    -- ----- how fast it all goes. 1.0 is as it is now, 1.2 = a fifth faster, 0.8 = a fifth slower -----
    SPEED = 1.0,            -- everything at once
    PUNCHES = 1.0,          -- the punches
    KICKS = 1.18,           -- kicks and leaps at somebody close to him
    FLIGHT = 1.0,           -- the flight over to somebody further away
    RECOVER = 1.0,          -- after a hit: how fast he is through with it
    NEXT = 1.0,             -- how early the next press takes over after a hit: 1.5 = a good deal earlier, 0.7 = he shows more of the move
    BLEND = 1.0,            -- how quickly one move goes over into the next: higher = snappier, lower = softer

    -- ----- how much a hit does -----
    HEALTH = 100,           -- what somebody can take. At 0 he is knocked out. How much each strike takes away: hurts, in the list below
    DAMAGE = 1.0,           -- all of them: 1.5 = half as much again
    COMBO = 0.05,           -- every hit in a row does this much more than the one before (0.05 = 5 %), up to half as much again
    REAL = 0.55,            -- this share of it also goes off their health in the game
    FLOOR = 60,             -- but that never goes below this: knocked out, not killed
    BAR = true,             -- a thin bar over somebody who was hit shows for a moment what he has left. false: never
    DEBUG = false,          -- true: every hit says on the screen what it did
    OUT = 600.0,            -- so long they stay down (seconds)
    PAUSE = 0.065,          -- the moment both of them stand still when a hit lands (seconds)
    BUFFER = 0.60,          -- X in the middle of a strike is kept until it has landed, and this long after it (seconds)
    GUARD = 1.10,           -- after the last strike he keeps his fists up this long while somebody is near (seconds)
    SHAKE = 1.0,            -- how much a hit shakes the camera (0 = not at all)
    KNOCK = 1.0,            -- how far a hit knocks them back: 1.5 = half as far again
    THROW = 4.8,            -- how hard the last hit throws them (metres per second)
}

-- from, to: how far away somebody may be for it (metres). hurts: what it takes away of the 100 (HEALTH). power: how hard it hits, 1 = a full kick. back: how far they stumble (metres).
-- belly: they fold over it, otherwise the head flies back. up: how high the knock-out throws them. The sounds, sparks and dust of a hit are in
-- batman_fight_impact.luau
F.map = {
    side_kick  = { from = 1.7, to = 9.0, hurts = 38, power = 1.0, back = 1.25, up = 1.15 },
    dive_punch = { from = 1.5, to = 9.0, hurts = 36, power = 0.9, back = 1.00, up = 0.85 },
    flip_kick  = { from = 1.1, to = 9.0, hurts = 40, power = 1.0, back = 0.95, up = 0.80 },
    spin_kick  = { from = 0.0, to = 9.0, hurts = 38, power = 0.95, back = 1.10, up = 1.10 },
    crescent   = { from = 1.2, to = 9.0, hurts = 40, power = 1.0, back = 1.15, up = 1.20 },
    cross      = { from = 0.0, to = 2.2, hurts = 33, power = 0.75, back = 0.75, up = 0.95 },
    straight   = { from = 0.0, to = 1.9, hurts = 27, power = 0.60, back = 0.55 },
    jab        = { from = 0.0, to = 1.9, hurts = 22, power = 0.45, back = 0.38 },
    jab_high   = { from = 0.0, to = 1.9, hurts = 24, power = 0.50, back = 0.42 },
    body_left  = { from = 0.0, to = 1.7, hurts = 25, power = 0.55, back = 0.40, belly = true },
    body_right = { from = 0.0, to = 1.7, hurts = 27, power = 0.60, back = 0.45, belly = true },
}
-- one flying move after the other, as in the model. CLOSE: the knock-out when they stand right in front of him
local FLY = { "side_kick", "crescent", "dive_punch", "spin_kick", "flip_kick" }
local FISTS = { "jab", "straight", "jab_high", "cross", "body_left", "body_right" }
local CLOSE = { "cross", "spin_kick", "crescent", "flip_kick" }

-- the game's own buttons that would get in the way
local JUMP, HITS = 0xD9D0E1C0, { 0xB2F377E8, 0x215BD5F2, 0x72C288E6, 0xB5EEEFB7, 0x2277FAE9 }
local WALK = { 0x4D8FB4C1, 0xFDA83190 }

-- d: what the main script lends: game, log, say, place, velocity, face, raycast, camera, stick, shake, between, protect, sound, clock, moves, air, impact
function F.new(d)
    local S, M = F.set, d.moves
    for name, c in pairs(d.air) do M.clips[name] = c end
    local game, log, between = d.game, d.log, d.between
    local f = { on = false, w = 0.0, ramp = 0.0, last = 0.0, count = 0, people = {}, near = 0, hurt = {}, shook = {}, down = {}, rows = {}, now = 0.0, look = 0.0, queue = 0.0, vx = 0.0, vy = 0.0, flown = 0, fist = 0, yaw = 0.0, lift = 0.0, ex = 0.0, ey = 0.0, ez = 0.0, flesh = {}, loose = {} }
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
    local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end

    -- something the script never did before in this game is marked before the first time. If the game closes in it, the mark is
    -- still there at the next start, and it stays off
    local new = {}
    local function first(name)
        local s = new[name]
        if s == nil then
            s = vise.storage.get("fight_" .. name) or ""
            if s == "testing" then s = "off"; vise.storage.set("fight_" .. name, "off"); log("fight: the game closed at \"" .. name .. "\" last time, so that stays off") end
            new[name] = s
        end
        if s == "" then new[name] = "testing"; f.testing = 2.5; vise.storage.set("fight_" .. name, "testing") end
        return s ~= "off"
    end
    local function tested(done)
        for name, s in pairs(new) do
            if s == "testing" then new[name] = done and "ok" or ""; vise.storage.set("fight_" .. name, new[name]) end
        end
        f.testing = nil
    end
    local fx = d.impact.new(d, first)                                            -- sparks, flash, dust, shaking, sounds
    f.fx = fx

    -- ===== his own bones =====
    local names, clips = {}, {}
    for move in pairs(M.clips) do
        local c = M.open(move)
        clips[move] = c
        if c.marks.kind ~= "victim" then
            for name in pairs(c.bones) do names[name] = true end
            for name in pairs(c.still) do names[name] = true end
        end
    end
    for move in pairs(F.map) do if not clips[move] then error("no move " .. move) end end
    local list, shown, before, off = {}, {}, {}, {}
    for name in pairs(names) do
        table.insert(list, name)
        f.rows[name] = { rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }
        shown[name], before[name] = { 0.0, 0.0, 0.0, 1.0 }, { 0.0, 0.0, 0.0, 1.0 }
        off[name] = { x = 0.0, y = 0.0, z = 0.0, vx = 0.0, vy = 0.0, vz = 0.0, on = false }
    end
    -- how high he is, and straight ahead. Left out, a turn of the game's own on this bone turned all of him round
    local root = { pos = { x = 0.0, y = 0.0, z = 0.0 }, rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }
    f.rows.skel_root = root
    local M_turn, M_hips = M.turn, M.hips                                     -- (clip, bone, time, mirrored)
    local function mul(ax, ay, az, aw, bx, by, bz, bw)
        return aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz
    end
    local vec = d.turn                                                           -- a vector turned by a quaternion
    -- a bone this character doesn't have would stop all of them, so the few that nothing used before are looked up once
    local function bones(ped)
        if f.checked == ped then return end
        f.checked = ped
        for _, name in ipairs({ "skel_root", "skel_l_toe0", "skel_r_toe0" }) do
            local b = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat(name))
            if name == "skel_root" then f.root_bone = b and b >= 0 and b or nil end
            if (not b or b < 0) and f.rows[name] then
                f.rows[name] = nil
                for i = #list, 1, -1 do if list[i] == name then table.remove(list, i) end end
                log("fight: no " .. name .. " on this character")
            end
        end
    end

    -- ===== who is there =====
    -- a name that isn't empty says nothing: for somebody who is gone the game still gives numbers, and all of them are 0
    local function alive(h) return vise.native.handle_valid(h) and game("ENTITY::DOES_ENTITY_EXIST", "h->b", h) ~= false end
    local function there(h) return vise.native.handle_valid(h) and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true) ~= true end
    -- everybody around him, a few of them each frame: a full street never costs one long frame
    local scan, spare = nil, {}
    local function look(ped, px, py, pz, dt)
        f.look = f.look - dt
        if not scan then
            if f.look > 0.0 or not first("people") then return end
            f.look = f.last > 0.0 and 0.08 or 0.20
            local one = game("VISE::_POOL_FIND_NEAREST", "i32,f32,f32,f32,f32,h->h", 0, px, py, pz, S.LEAP + 1.0, ped)      -- nobody there: one question, and that is it
            local count = one and vise.native.handle_valid(one) and game("VISE::_POOL_SNAPSHOT", "i32->i32", 0) or 0
            if count <= 0 then f.near = 0; return end
            scan = { i = 0, count = math.min(count, 400), n = 0 }
        end
        local r, last = S.LEAP + 1.0, math.min(scan.count, scan.i + 48)
        for i = scan.i, last - 1 do
            local h = game("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, i)
            if h and h ~= ped and vise.native.handle_valid(h) then
                local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
                if x and (x - px) ^ 2 + (y - py) ^ 2 < r * r and math.abs(z - pz) < 1.6 and not f.down[h] and scan.n < 24
                    and there(h) and game("PED::IS_PED_HUMAN", "h->b", h) ~= false
                    and game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) ~= true
                    and game("PED::IS_PED_RAGDOLL", "h->b", h) ~= true then
                    scan.n = scan.n + 1
                    local p = spare[scan.n] or {}
                    spare[scan.n] = p
                    p.h, p.x, p.y, p.z = h, x, y, z
                end
            end
        end
        scan.i = last
        if last >= scan.count then
            f.people, spare = spare, f.people
            f.near, scan = scan.n, nil
        end
    end

    -- the one he goes for: where the stick points, else the closest, first of all in front of him
    local function choose(ped, px, py, pz, way, any)                             -- any: whichever way the stick points
        if f.near == 0 then return nil end
        local fighting = f.last > 0.0
        local h = f.on and f.heading or game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0
        local ax, ay, wide = -math.sin(h), math.cos(h), fighting and 180.0 or 75.0
        local sx, sy = d.stick()
        if any then sx, sy = 0.0, 0.0 end
        local push = math.sqrt(sx * sx + sy * sy)
        if push > 0.35 then
            local cam = d.camera()
            if cam then
                local c, s = math.cos(cam.heading), math.sin(cam.heading)
                ax, ay, wide = (sx * c - sy * s) / push, (sx * s + sy * c) / push, 65.0
            end
        elseif way then                                                          -- where the stick was when he pressed X in the middle of a strike
            ax, ay, wide, push = way[1], way[2], 65.0, 1.0
        end
        local best, who = 1e9, nil
        for i = 1, f.near do
            local p = f.people[i]
            local dx, dy = p.x - px, p.y - py
            local l = math.sqrt(dx * dx + dy * dy)
            if l < (fighting and S.LEAP or S.REACH) and not f.down[p.h] and not (f.shut and f.shut[p.h] and f.shut[p.h] > f.now) then
                local off = l > 0.05 and math.deg(math.acos(clamp((dx * ax + dy * ay) / l, -1.0, 1.0))) or 0.0
                if off <= wide then
                    local cost = l + off * (push > 0.35 and 0.06 or 0.02)
                    if cost < best then best, who = cost, p end
                end
            end
        end
        return who, push > 0.35 and { ax, ay } or nil
    end

    local function hold(hash) game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, hash, true) end


    -- ===== what a hit does =====
    local ask = buffer.create(128)
    -- thrown: the kind the game's own missions throw people with. Otherwise they just stay limp
    local function knock(h, seconds, thrown, plain)
        buffer.fill(ask, 0, 0)
        buffer.writeu32(ask, 0, thrown and 0xE7A8CDF1 or plain and 0x1D381118 or 0x4349E22B)
        buffer.writei32(ask, 4, math.floor(seconds * 1000)); buffer.writei32(ask, 8, math.floor(seconds * 1400))
        if thrown then buffer.writeu32(ask, 12, 0xAEF795DB) end
        return game("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", h, ask)
    end
    -- what a hit takes away. Everybody has his own count, from HEALTH down to 0, and at 0 he is out; the game's own health goes down with it.
    -- Whether that really arrived is looked up two frames later (settle), and it says so in the log if it didn't
    local function worth(move) return F.map[move].hurts * S.DAMAGE * math.min(1.5, 1.0 + S.COMBO * f.count) end
    local function left(h)
        local rec = f.hurt[h]
        if not rec then                                                          -- somebody who is hurt already can take less
            local health = game("ENTITY::GET_ENTITY_HEALTH", "h->i32", h)
            rec = { n = 0, time = f.now, hp = S.HEALTH * clamp((health or 150) / 150.0, 0.35, 1.0) }
            f.hurt[h] = rec
        end
        return rec
    end
    local function hurt(ped, h, rec, much, final)
        rec.n, rec.time, rec.hp = rec.n + 1, f.now, final and 0.0 or math.max(0.0, rec.hp - much)
        local health = game("ENTITY::GET_ENTITY_HEALTH", "h->i32", h)
        if not health then return end
        local want = math.max(math.min(health, math.floor(S.FLOOR + (final and 0 or 20))), math.floor(health - much * S.REAL))
        rec.check = { was = health, want = want, wait = 3, hit = rec.n, count = f.count, hp = rec.hp }
        if want < health then game("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", h, health - want, 0, ped, true, 0x5595784F) end
    end
    local function settle(h, rec)
        local c = rec.check
        c.wait = c.wait - 1
        if c.wait > 0 then return end
        local now = game("ENTITY::GET_ENTITY_HEALTH", "h->i32", h) or 0
        if now <= 0 and not alive(h) then rec.check = nil; return end            -- he is gone, and that is no damage
        local fine = now <= c.want + 1
        if not fine and not c.again then                                         -- it didn't arrive: set it by hand, and look again
            c.again, c.wait = true, 3
            if first("health") then game("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", h, c.want, f.ped or h, false, false) end
            return
        end
        rec.check = nil
        local s = string.format("hit %d in a row: %s, health %d > %d%s", c.count, c.hp <= 0.0 and "OUT" or string.format("%d of %d left", math.ceil(c.hp), S.HEALTH), c.was, now,
            not fine and " - NO DAMAGE TAKEN, wanted " .. c.want .. ". His own health can't be changed, only the count here" or c.again and " (by hand)" or c.want >= c.was and " (low enough already)" or "")
        log("fight: " .. s)
        if S.DEBUG then d.say(s) end
    end
    -- somebody's own body: which of these bones he has. Not everybody in this game is built the same, and one name he doesn't have
    -- would leave all of him unmoved
    local took, flies = clips.head_hit, clips.fly_back
    local HEAD, CHEST, BELLY = "skel_head", "skel_spine4", "skel_spine1"
    local all_v = {}
    for _, c in ipairs({ took, flies }) do
        for name in pairs(c.bones) do all_v[name] = true end
        for name in pairs(c.still) do all_v[name] = true end
    end
    -- What a hit needs at the very least: back, neck, head and arms. Of a pose with one row in it that doesn't fit this person, the mod tool leaves
    -- out all of it, and says nothing. Legs, feet, toes and the spare bones in neck and back are what people differ in
    local FEW = {}
    for _, name in ipairs({ "skel_spine_root", "skel_spine0", "skel_spine1", "skel_spine2", "skel_spine3", "skel_spine4", "skel_spine5", "skel_neck0", "skel_neck1", "skel_head", "skel_l_upperarm", "skel_l_forearm", "skel_r_upperarm", "skel_r_forearm" }) do FEW[name] = true end
    local function few(b, yes)
        if yes and not b.all then
            b.all = { list = b.list, rows = b.rows, root = b.root }
            b.list, b.rows, b.root = {}, {}, nil
            for _, name in ipairs(b.all.list) do if FEW[name] then table.insert(b.list, name); b.rows[name] = b.all.rows[name] end end
        elseif not yes and b.all then b.list, b.rows, b.root, b.all = b.all.list, b.all.rows, b.all.root, nil end
    end
    local function flesh(h, anew)
        local b = f.flesh[h]
        if b and (b.whole or not anew or f.now - b.made < 1.0) then b.used = f.now; return b end      -- half a body may be one that wasn't all there yet: look again
        local old, n = nil, 0
        for k, v in pairs(f.flesh) do n = n + 1; if not f.shook[k] and (not old or v.used < f.flesh[old].used) then old = k end end
        if n >= 40 and old then f.flesh[old] = nil end
        b = { list = {}, rows = {}, used = f.now, made = f.now }
        local gone = {}
        for name in pairs(all_v) do
            local i = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", h, vise.joaat(name))
            if i and i >= 0 then
                table.insert(b.list, name)
                b.rows[name] = { rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }
                if name == HEAD then b.head = i elseif name == CHEST then b.chest = i elseif name == BELLY then b.belly = i end
            else table.insert(gone, name) end
        end
        local i = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", h, vise.joaat("skel_root"))
        if i and i >= 0 then b.root = { pos = { x = 0.0, y = 0.0, z = 0.0 }, rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }; b.rows.skel_root = b.root end
        b.whole = b.rows.skel_pelvis and b.rows.skel_spine_root and b.root and #b.list > 12
        if #gone > 0 and not f.told_gone then f.told_gone = true; log("fight: some people have no " .. table.concat(gone, ", ") .. "; the rest of them is moved") end
        -- two in a row who only showed the few: the next one starts with them. Every fourth starts with all of it again
        if not b.whole or f.same and f.same.how == 2 and f.same.n >= 2 and f.same.n % 4 ~= 3 then few(b, true); b.try = b.whole and 3 or nil end
        f.flesh[h] = b
        return b
    end
    -- from his belly to his head: to his right, ahead, up. As he was drawn last
    local function drawn(h, b)
        if not b.head or not b.belly then return nil end
        local x, y, z = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, b.head)
        local u, v, w = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, b.belly)
        if not x or not u or (x - u) ^ 2 + (y - v) ^ 2 + (z - w) ^ 2 < 0.02 then return nil end
        local a = game("ENTITY::GET_ENTITY_HEADING", "h->f32", h) or 0.0
        local ch, sh = math.cos(a), math.sin(a)
        return (x - u) * ch + (y - v) * sh, -(x - u) * sh + (y - v) * ch, z - w
    end
    -- the spot on somebody's body that is as high as z, or as near to that as his body goes: from the belt to the top of his face.
    -- As a way from where he stands. Also how thick he is there
    local function spot(h, z, x0, y0, z0)
        local b = flesh(h)
        local lx, ly, lz, lr = 0.0, 0.0, z0 + 0.12, 0.15
        local function at(i, up) if not i then return nil end; local x, y, q = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, i); if x and (x - x0) ^ 2 + (y - y0) ^ 2 + (q - z0) ^ 2 < 1.7 then return x - x0, y - y0, q + up end; return nil end
        local px, py, pz, pr = nil, nil, nil, 0.0
        for k = 1, 3 do
            local x, y, q
            if k == 1 then x, y, q = at(b.belly, 0.0) elseif k == 2 then x, y, q = at(b.chest, 0.04) else x, y, q = at(b.head, 0.09) end
            local thick = k == 3 and 0.105 or 0.15
            if x then
                if not px then
                    if z <= q then return x, y, q, thick end
                elseif q > pz + 0.02 and z <= q then
                    local m = (z - pz) / (q - pz)
                    return px + (x - px) * m, py + (y - py) * m, z, pr + (thick - pr) * m
                end
                px, py, pz, pr = x, y, q, thick
            end
        end
        if px then return px, py, pz, pr end
        return lx, ly, clamp(z, lz, z0 + 0.65), lr
    end
    -- somebody is put on his next place, a frame at a time: pushed, the game holds him where he stands
    local function shift(h, x, y, z)
        if first("queue_them") then game("ENTITY::_SET_ENTITY_COORDS_NO_OFFSET_DEFERRED", "h,v3,b,b,b,f32->", h, x, y, z, false, true, true, -1.0); return true end
        return false
    end
    local stagger                                                                -- further down
    local function land(ped, px, py)
        local p, how = f.who, F.map[f.move]
        if not alive(p.h) or not there(p.h) or game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p.h, false, false, false) == true then return "nobody there any more" end
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p.h, true)
        if not x then return "nobody there any more" end
        local dx, dy = x - px, y - py
        local l = math.max(0.05, math.sqrt(dx * dx + dy * dy))
        if l > f.clip.marks.reach + 0.60 then return string.format("missed, %.1f m away", l) end
        dx, dy = f.dx, f.dy                                                      -- the way he came: that way they go
        local rec = left(p.h)
        f.count, f.last = f.count + 1, S.LASTS
        f.struck = true
        local had = rec.hp
        hurt(ped, p.h, rec, f.worth, f.final)
        if S.BAR then
            local b = flesh(p.h)
            local _, _, top = nil, nil, nil
            if b.head then _, _, top = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", p.h, b.head) end
            fx.bar(p.h, had / S.HEALTH, rec.hp / S.HEALTH, clamp((top or z + 0.65) - z, 0.35, 0.95) + 0.34, f.final)
        end
        local power = how.power + (f.final and 0.3 or 0.0)
        -- seen past his own back the flash is only a glow round him
        local cam, seen = d.camera(), 1.0
        if cam then
            local a, b, c = f.sx - cam.x, f.sy - cam.y, f.sz - cam.z
            local e, g, i = px - cam.x, py - cam.y, f.z + 0.25 + f.lift - cam.z
            local k = clamp((a * e + b * g + c * i) / math.max(0.01, a * a + b * b + c * c), 0.0, 1.0)
            seen = 0.35 + 0.65 * smooth((math.sqrt((e - a * k) ^ 2 + (g - b * k) ^ 2 + (i - c * k) ^ 2) - 0.12) / 0.30)
        end
        fx.hit(f.sx, f.sy, f.sz, dx, dy, power, f.final, seen)
        fx.step(0.0, true)                                                       -- on the screen in this very picture, not in the next one
        -- the last one still standing round here, at the end of a real fight: that has a sound of its own
        local alone = f.final and f.count >= 4
        if alone then for i = 1, f.near do local q = f.people[i]; if q.h ~= p.h and not f.down[q.h] and (q.x - x) ^ 2 + (q.y - y) ^ 2 < 49.0 then alone = false end end end
        local kick, face = f.hand == false, not how.belly and f.sz - z > 0.40
        fx.hush("swing")
        fx.cue(alone and "finisher" or f.final and "knockout" or kick and (face and "kick_face" or "kick_body") or face and "punch_face" or "punch_body")
        fx.jolt((f.final and 1.25 or 0.30 + 0.45 * how.power) * S.SHAKE)
        d.shake(f.final and 220 or math.floor(90 + 60 * how.power), f.final and 250 or math.floor(110 + 100 * how.power))
        f.probe = { x = f.sx, y = f.sy, z = f.sz, wait = 1 }
        -- which side of him it comes from: that way his head flies and his shoulders turn
        local s = f.shook[p.h]
        if not s then                                                            -- rows of somebody who was there before him can still be in the mod tool: away with them
            s = { quats = {}, legs = { l = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 }, r = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 } } }
            f.shook[p.h] = s
            pcall(vise.anim.pose.clear, p.h)
        end
        s.w0, s.fade, s.free, s.told, s.flinch, s.own = s.w or 0.0, nil, nil, nil, nil, nil
        s.from = s.w0 > (f.final and 0.3 or 0.05) and (f.final and 0.0 or 0.014) or nil      -- hit again before he stands: from the pose he is in
        if s.from then
            for _, q in pairs(s.quats) do q[5], q[6], q[7], q[8] = q[1], q[2], q[3], q[4] end
            for _, l in pairs(s.legs) do l[4], l[5], l[6] = l[1], l[2], l[3] end
            s.up0 = s.up
        end
        s.time, s.clock, s.mir = 0.0, 0.0, (f.clip.marks.side > 0.0) ~= f.mir
        s.dx, s.dy, s.x, s.y, s.z, s.power, s.belly, s.face = dx, dy, x, y, z, power, how.belly, not how.belly and f.sz - z > 0.34
        s.turn = (f.clip.marks.tip == "RH" or f.clip.marks.tip == "RF") ~= f.mir and 1.0 or -1.0      -- with his right: they turn to their own right
        if not f.final then s.mir = s.turn < 0.0 end                             -- and that way the motion takes him
        s.far, s.last = how.back * S.KNOCK, 0.30 + 0.28 * how.power
        local _, _, gz = d.raycast(p.h, x, y, z + 0.2, x, y, z - 1.8, 17)
        s.ground = gz or z - 1.0
        s.rest, s.dust, s.wall, s.level, s.moved = z - s.ground, false, false, nil, nil
        if f.loose[p.h] or game("PED::IS_PED_RAGDOLL", "h->b", p.h) == true then s.moved = false end
        -- a wall behind them: only so far, and then they bang into it
        local reach = math.max(s.far, 2.4) + 0.35
        local wx, _, _, room = d.raycast(p.h, x, y, z + 0.25, x + dx * reach, y + dy * reach, z + 0.25, 19)
        s.room = wx and math.max(0.0, room - 0.33) or 99.0
        local b = flesh(p.h, true)
        if b.bad then f.flesh[p.h] = nil; b = flesh(p.h) end                     -- his body couldn't be moved last time: from the start
        if b.try == 1 and not f.final and (f.sees or not f.tried) then           -- all of it didn't show the last time: now the few rows
            f.tried, b.try = true, 2
            pcall(vise.anim.pose.clear, p.h)
            few(b, true)
        elseif b.try == 3 then b.try = 2
        elseif b.try then b.try = nil; few(b, false) end                         -- and nothing came of that: all of it again
        if f.final then
            f.down[p.h] = { time = 0.0, renew = 9.0, look = 0.0, fly = { up = how.up or 1.0, kind = 0 } }
            return "KNOCK-OUT"
        end
        if first("stand") then game("TASK::TASK_STAND_STILL", "h,i32->", p.h, 1900) end
        s.fade = 0.035
        if not b.how and not f.sees and f.same and f.same.how == 3 and f.same.n >= 2 then      -- it has shown on nobody yet: he flinches at once. Every third is looked at anew
            f.same.n = f.same.n + 1
            if f.same.n % 3 ~= 0 then b.how = 3 end
        end
        s.was, s.most = nil, 0.0
        if (not s.from or b.try) and (b.how or 3) == 3 and cam and (x - cam.x) * cam.fx + (y - cam.y) * cam.fy + (z - cam.z) * cam.fz > 0.75 * math.sqrt((x - cam.x) ^ 2 + (y - cam.y) ^ 2 + (z - cam.z) ^ 2) then
            local u, v, w = drawn(p.h, b)                                        -- how he stands before it, to see whether the hit shows on him. Only when he is in the picture: elsewhere the game may leave him as he was
            if u then s.was = { u, v, w }; s.free, s.n, s.sum, s.good, s.top, s.since = s.was, 0, 0.0, 0, -9.0, 0.0 end
        end
        stagger(p.h, s, 0.0)                                                     -- in this very picture, like the sparks
        return string.format("hit, takes %d", math.floor(f.worth + 0.5))
    end

    -- ===== his legs =====
    -- Where a foot stands, it stays: it is held at its place in the world, whatever the body does, and gets to its next place in
    -- one step through the air. The move says where that is. Knee and hip follow from it.
    local HIP = { l = { 0.093761, 0.020451, -0.092932 }, r = { 0.093761, 0.020451, 0.092932 } }
    local THIGH, CALF = 0.446239, 0.424687
    local LEG = {}
    -- from one turn to another, on the arc they are given on and not on the shorter one
    local function arc(ax, ay, az, aw, bx, by, bz, bw, t)
        local a = math.acos(clamp(ax * bx + ay * by + az * bz + aw * bw, -1.0, 1.0))
        local s = math.sin(a)
        if s < 0.02 then return between(ax, ay, az, aw, bx, by, bz, bw, t) end
        local k, m = math.sin((1.0 - t) * a) / s, math.sin(t * a) / s
        return ax * k + bx * m, ay * k + by * m, az * k + bz * m, aw * k + bw * m
    end
    for _, side in ipairs({ "l", "r" }) do
        LEG[side] = { side = side, thigh = "skel_" .. side .. "_thigh", calf = "skel_" .. side .. "_calf", foot = "skel_" .. side .. "_foot", hip = HIP[side],
            from = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0 }, now = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0 }, a = 0.0, b = 1.0, up = 0.0, rx = 0.0, ry = 0.0, rz = 0.0 }
    end
    -- where the move has this ankle, seen from his hips, and how the foot is turned
    local function recorded(c, t, mir, leg, up)
        local px, py, pz, pw = M_turn(c, "skel_pelvis", t, mir)
        local x, y, z = vec(px, py, pz, pw, leg.hip[1], leg.hip[2], leg.hip[3])
        local ax, ay, az, aw = mul(px, py, pz, pw, M_turn(c, leg.thigh, t, mir))
        local kx, ky, kz = vec(ax, ay, az, aw, THIGH, 0.0, 0.0)
        ax, ay, az, aw = mul(ax, ay, az, aw, M_turn(c, leg.calf, t, mir))
        local fx, fy, fz = vec(ax, ay, az, aw, CALF, 0.0, 0.0)
        ax, ay, az, aw = mul(ax, ay, az, aw, M_turn(c, leg.foot, t, mir))
        return x + kx + fx, y + ky + fy, z + kz + fz + up, ax, ay, az, aw
    end
    -- hip and knee so that the ankle gets to x, y, z, and the foot turned like q. The knee keeps to the side it is on
    local function solve(leg, up, x, y, z, qx, qy, qz, qw, who)
        who = who or shown
        local p, a, b, g = who.skel_pelvis, who[leg.thigh], who[leg.calf], who[leg.foot]
        local hx, hy, hz = vec(p[1], p[2], p[3], p[4], leg.hip[1], leg.hip[2], leg.hip[3])
        x, y, z = x - hx, y - hy, z - hz - up
        local l = math.max(0.01, math.sqrt(x * x + y * y + z * z))
        local top, soft = (THIGH + CALF) * 0.9995, 0.02
        local r = l > top - soft and top - soft * math.exp(-(l - top + soft) / soft) or l      -- never quite straight, and never with a jerk
        r = math.max(0.25, r)
        local cs = clamp((r * r - THIGH * THIGH - CALF * CALF) / (2.0 * THIGH * CALF), -1.0, 1.0)
        local bend = math.acos(cs)
        local tx, ty, tz, tw = mul(p[1], p[2], p[3], p[4], a[1], a[2], a[3], a[4])
        local ux, uy, uz = vec(tx, ty, tz, tw, THIGH + CALF * cs, -CALF * math.sin(bend), 0.0)
        ux, uy, uz, x, y, z = ux / r, uy / r, uz / r, x / l, y / l, z / l
        local cx, cy, cz, cw = uy * z - uz * y, uz * x - ux * z, ux * y - uy * x, 1.0 + ux * x + uy * y + uz * z
        local n = math.sqrt(cx * cx + cy * cy + cz * cz + cw * cw)
        if n > 0.05 then tx, ty, tz, tw = mul(cx / n, cy / n, cz / n, cw / n, tx, ty, tz, tw) end
        a[1], a[2], a[3], a[4] = mul(-p[1], -p[2], -p[3], p[4], tx, ty, tz, tw)
        b[1], b[2], b[3], b[4] = 0.0, 0.0, -math.sin(bend * 0.5), math.cos(bend * 0.5)
        tx, ty, tz, tw = mul(tx, ty, tz, tw, b[1], b[2], b[3], b[4])
        g[1], g[2], g[3], g[4] = mul(-tx, -ty, -tz, tw, qx, qy, qz, qw)
        return hx + x * r, hy + y * r, hz + up + z * r                           -- where the ankle really got to
    end

    -- ===== how somebody takes it =====
    -- On the frame it lands his head flies off the way the blow goes, a moment later chest and shoulders follow. For the moment of the hit he stands
    -- still like Batman does. Then he goes back: his body first, his feet after it in two hard steps. The motion is the model's, the jerk through his
    -- back and neck is laid over it, the way the blow came
    local opt_v = { weight = 1.0, additive = false, ttl_ms = 400 }
    local BACK = { skel_spine1 = 0.12, skel_spine2 = 0.16, skel_spine3 = 0.18, skel_spine4 = 0.18, skel_spine5 = 0.14, skel_neck0 = 0.14, skel_neck1 = 0.14, skel_head = 0.24 }
    local NECK = { skel_neck0 = 0.30, skel_neck1 = 0.30, skel_head = 0.40 }      -- what only the head does
    local function bump(t, a) return t > 0.0 and t / a * math.exp(1.0 - t / a) or 0.0 end      -- up to 1 at a, and out
    local function snap(t, up, stay, back)                                       -- up to 1 as quickly as that, there until stay, and swings back
        if t < up then return math.sin(0.5 * math.pi * math.max(0.0, t) / up) end
        local u = math.max(0.0, t - stay) / back
        return (1.0 + u) * math.exp(-u)
    end
    -- he is gone: nothing is asked of him any more, and what the mod tool still holds for him goes too
    local function lose(h)
        f.shook[h], f.flesh[h], f.down[h] = nil, nil, nil
        pcall(vise.anim.pose.clear, h)
        f.lost = (f.lost or 0) + 1
        if f.lost <= 6 then log("fight: somebody is gone in the middle of it, the others go on") end
    end
    -- For people whose body can't be moved from here: the game's own flinch, away from him, without falling down. And, where that is certain, a jerk
    -- of all of him to the side, which needs nothing but his heading (s.own: how he is turned without it)
    local function flinch(h, s, jerk)
        if s.flinch then return end
        s.flinch = s.time
        if jerk then s.own = game("ENTITY::GET_ENTITY_HEADING", "h->f32", h) or 0.0 end
        if first("flinch") then game("PED::_TRIGGER_PED_FLINCH_AT_COORD", "h,v3,i32->", h, s.x - s.dx, s.y - s.dy, s.z + 0.4, 0) end
    end
    local function send(h, b)
        local fine, done, why = pcall(vise.anim.pose.set_many, h, b.rows, opt_v)
        if fine and done ~= false then return true end
        return false, string.sub(tostring(fine and why or done), 1, 60)
    end
    -- one of his bones isn't there for the mod tool: which one? One after the other, and the rest of him goes on. Once for each person
    local function sift(h, b)
        local no = {}
        local function has(name, row)
            local fine, done = pcall(vise.anim.pose.set_many, h, { [name] = row }, opt_v)
            return fine and done ~= false
        end
        for i = #b.list, 1, -1 do
            local name = b.list[i]
            if not has(name, b.rows[name]) then table.insert(no, name); b.rows[name] = nil; table.remove(b.list, i) end
        end
        if b.root and not has("skel_root", b.root) then table.insert(no, "skel_root"); b.root, b.rows.skel_root = nil, nil end
        if #b.list > 0 and #no > 0 then
            f.sifted = (f.sifted or 0) + 1
            if f.sifted <= 8 then log("fight: no " .. string.sub(table.concat(no, ", "), 1, 150) .. " on this one, the rest of him is moved") end
        end
    end
    -- It didn't work. That is counted for him alone. Only when three different people who are all there give the same error, three times each, it is not about them:
    -- then nobody is moved for 10 seconds, and after that it is tried again
    local function failed(h, s, b, why)
        if not alive(h) then lose(h); return end
        b.bad = (b.bad or 0) + 1
        if b.bad ~= 3 then return end
        local k = f.same_bad
        if not k or k.why ~= why then k = { why = why, n = 0, who = {} }; f.same_bad = k end
        if not k.who[h] then k.who[h], k.n = true, k.n + 1 end
        f.bad_told = (f.bad_told or 0) + 1
        if f.bad_told <= 8 then log("fight: this one's body can't be moved, " .. why .. ". He flinches instead") end
        if k.n >= 3 then
            f.nobody, f.same_bad = f.now + 10.0, nil
            log("fight: the same with three people one after the other: for 10 s nobody's body is moved, they flinch instead")
        end
    end
    -- the bones from his belts up to his head, and how long each is
    local CHAIN = { { "skel_spine0", 0.00275, -0.01158 }, { "skel_spine1", 0.0594, 0.0 }, { "skel_spine2", 0.06224, 0.0 }, { "skel_spine3", 0.06776, 0.0 }, { "skel_spine4", 0.08058, 0.0 }, { "skel_spine5", 0.09919, 0.0 }, { "skel_spine6", 0.11101, 0.0 } }
    local UPON = { { "skel_neck0", 0.0, 0.0 }, { "skel_neck1", 0.0456, 0.0 }, { "skel_neck2", 0.0427, 0.0 }, { "skel_head", 0.0464, 0.0 } }
    -- from belly to head as it was sent
    local function sent(q)
        local r = q.skel_spine_root
        if not r then return nil end
        local x, y, z, ax, ay, az, aw, bx, by, bz = 0.0, 0.0, 0.0, r[1], r[2], r[3], r[4], 0.0, 0.0, 0.0
        for k = 1, 2 do
            for i, b in ipairs(k == 1 and CHAIN or UPON) do
                local ox, oy, oz = vec(ax, ay, az, aw, b[2], b[3], 0.0)
                x, y, z = x + ox, y + oy, z + oz
                if k == 1 and i == 2 then bx, by, bz = x, y, z end
                local n = q[b[1]]
                if n then ax, ay, az, aw = mul(ax, ay, az, aw, n[1], n[2], n[3], n[4]) end
            end
        end
        return x - bx, y - by, z - bz
    end
    -- Does it show? His head should have gone as far from where it was before the hit as was sent the frame before. Yes: twice it was about there. No:
    -- for more than a tenth of a second it hasn't moved. Anything else says nothing, and nothing is done. If not, only the few rows, and if that doesn't
    -- show either, all of them again and the flinch with it. But as long as it hasn't been seen on anybody (f.sees), it may only be that it can't be
    -- seen from here: then nothing is taken from him in the middle of it. The few are tried with the next hit, once in all, and he is never jerked round
    local function judge(h, s, b)
        local x, y, z = drawn(h, b)
        if not x then s.free = nil; return end
        local o, e = s.free, s.told
        local k = math.sqrt((o[1] ^ 2 + o[2] ^ 2 + o[3] ^ 2) / math.max(0.01, e[1] ^ 2 + e[2] ^ 2 + e[3] ^ 2))      -- he may be smaller or bigger
        local ex, ey, ez = (e[1] * k - o[1]) * e[4], (e[2] * k - o[2]) * e[4], (e[3] * k - o[3]) * e[4]
        local l = ex * ex + ey * ey + ez * ez
        if l < 0.0064 then return end
        x, y, z = x - o[1], y - o[2], z - o[3]
        local r = (x * ex + y * ey + z * ez) / l
        s.n, s.sum, s.top = s.n + 1, s.sum + r, math.max(s.top, r, 0.4 * math.sqrt((x * x + y * y + z * z) / l))
        if (x - ex) ^ 2 + (y - ey) ^ 2 + (z - ez) ^ 2 < 0.25 * l then s.good = s.good + 1 end
        local much = s.sum / s.n
        if s.good >= 2 then
            f.sees, b.how, b.try = true, b.all and 2 or 1, nil
        elseif s.n >= 5 and s.time - s.since > 0.11 and s.top < 0.20 then
            if not b.all and not b.how and #b.list > 14 and (f.sees or not f.tried) then
                if f.sees then                                                   -- cleared first: the mod tool only adds rows to the ones it has
                    pcall(vise.anim.pose.clear, h)
                    few(b, true)
                    b.try, s.n, s.sum, s.good, s.top, s.since, s.told = 2, 0, 0.0, 0, -9.0, s.time, nil
                else
                    b.try, s.free = 1, nil
                    f.looked = (f.looked or 0) + 1
                    if f.looked <= 40 then log(string.format("fight: the hit wasn't seen on him (%.0f %%), and on nobody before him. The next one with the few rows", much * 100.0)) end
                    flinch(h, s)
                end
                return
            end
            b.how, b.sure = 3, f.sees
            if b.whole and f.sees then b.try = nil; few(b, false) end
        elseif s.time - s.since > 0.35 then s.free = nil; return
        else return end
        s.free = nil
        if b.whole then
            if not f.same or f.same.how ~= b.how then f.same = { how = b.how, n = 0 } end
            f.same.n = f.same.n + 1
        end
        f.looked = (f.looked or 0) + 1
        if f.looked <= 40 then log(string.format("fight: the hit %s (%.0f %%, %d rows)", b.how == 1 and "shows on him" or b.how == 2 and "shows on him only with the few rows" or "doesn't show on him, so he flinches the game's way", much * 100.0, #b.list)) end
    end
    -- His back is bent as he stands there, whichever way the motion has him turned: to his right, ahead, and round to his left. Bone after bone from
    -- the belt up. push: how much of each for all of it, and how much more for neck and head alone
    local function press(q, push)
        local r = q.skel_spine_root
        if not r then return end
        local ax, ay, az, aw = r[1], r[2], r[3], r[4]
        for k = 1, 2 do
            for _, b in ipairs(k == 1 and CHAIN or UPON) do
                local p = q[b[1]]
                if p then
                    local x, y, z, w = mul(ax, ay, az, aw, p[1], p[2], p[3], p[4])
                    local m, n = BACK[b[1]] or 0.0, NECK[b[1]] or 0.0
                    if m > 0.0 then
                        local right, ahead, round = push[1] * m + push[4] * n, push[2] * m + push[5] * n, push[3] * m + push[6] * n
                        local vx, vy, vz = vec(x, y, z, w, round, 0.0, 0.0)      -- round: about the bone itself
                        vx, vy = vx - ahead, vy + right
                        local l = math.sqrt(vx * vx + vy * vy + vz * vz)
                        if l > 0.0005 then
                            local g = math.sin(l * 0.5) / l
                            x, y, z, w = mul(vx * g, vy * g, vz * g, math.cos(l * 0.5), x, y, z, w)
                            p[1], p[2], p[3], p[4] = mul(-ax, -ay, -az, aw, x, y, z, w)
                        end
                    end
                    ax, ay, az, aw = x, y, z, w
                end
            end
        end
    end
    -- fold, bend, turn, lean: the same for the throw, seen from each bone
    local function pose_of(s, h, body, c, t, up, w, fold, bend, turn, lean, step, push)
        local k = s.from and smooth(s.from / (s.fade or 0.07)) or 1.0
        for _, name in ipairs(body.list) do
            local x, y, z, q4 = M_turn(c, name, t, s.mir)
            local q = s.quats[name]
            if not q then q = { 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0 }; s.quats[name] = q end
            if x then
                local much = not push and BACK[name]
                if much then                                                     -- forwards or back, round, and to the side
                    local a = (fold + bend) * much
                    x, y, z, q4 = mul(x, y, z, q4, 0.0, 0.0, math.sin(a * 0.5), math.cos(a * 0.5))
                    a = turn * much
                    x, y, z, q4 = mul(x, y, z, q4, math.sin(a * 0.5), 0.0, 0.0, math.cos(a * 0.5))
                    a = lean * much
                    x, y, z, q4 = mul(x, y, z, q4, 0.0, math.sin(a * 0.5), 0.0, math.cos(a * 0.5))
                end
                if k < 1.0 and not push then x, y, z, q4 = between(q[5], q[6], q[7], q[8], x, y, z, q4, k) end
                q[1], q[2], q[3], q[4] = x, y, z, q4
            end
        end
        if push then
            press(s.quats, push)
            if k < 1.0 then
                for _, name in ipairs(body.list) do
                    local q = s.quats[name]
                    q[1], q[2], q[3], q[4] = between(q[5], q[6], q[7], q[8], q[1], q[2], q[3], q[4], k)
                end
            end
        end
        local mine = s.quats
        if step and body.root and mine.skel_l_thigh and mine.skel_r_thigh and mine.skel_l_calf and mine.skel_r_calf and mine.skel_l_foot and mine.skel_r_foot and mine.skel_pelvis then
            local e = s.from and smooth(s.from / 0.10) or 1.0
            for side, leg in pairs(LEG) do
                local x, y, z, qx, qy, qz, qw = recorded(c, t, s.mir, leg, up.raw)
                local right, ahead, rise = step(side)                            -- how far this foot is still behind him, and how high
                local n = s.legs[side]
                x, y, z = x + right, y + ahead, z + rise
                if e < 1.0 then x, y, z = n[4] + (x - n[4]) * e, n[5] + (y - n[5]) * e, n[6] + (z - n[6]) * e end
                n[1], n[2], n[3] = x, y, z
                solve(leg, up.now, x, y, z, qx, qy, qz, qw, mine)
            end
        end
        for _, name in ipairs(body.list) do
            local q, r = mine[name], body.rows[name].rot
            r.x, r.y, r.z, r.w = q[1], q[2], q[3], q[4]
        end
        if body.root then body.root.pos.z = up.now end
        opt_v.weight = clamp(w, 0.02, 1.0)
        local fine, why = send(h, body)
        if not fine and not body.sifted and (why == "bone_not_found" or why == "not_found") and alive(h) then
            body.sifted = true
            sift(h, body)
            if #body.list > 0 then fine, why = send(h, body) end
        end
        if fine then body.bad, f.same_bad, s.good_at = nil, nil, f.now else failed(h, s, body, why) end
        return fine
    end
    -- where he is on his way back, and the ground under him
    local function slide(h, s, far, up)
        local x, y = s.x + s.dx * far, s.y + s.dy * far
        local ax, ay = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if not ax or (ax - x) ^ 2 + (ay - y) ^ 2 > 2.0 then return false end     -- the game took him somewhere else: then he stays there
        local _, _, gz = d.raycast(h, x, y, s.ground + 1.2, x, y, s.ground - 1.0, 17)
        if not gz then return false end                                          -- an edge: not over it
        s.level = (s.level or gz) + (gz - (s.level or gz)) * 0.5
        return shift(h, x, y, s.level + s.rest + up)
    end
    local up_v = { raw = 0.0, now = 0.0 }
    local push = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 }
    stagger = function(h, s, dt)
        s.time = s.time + dt
        local hold = S.PAUSE * 0.8
        local te = math.max(0.0, s.time - hold)                                  -- since he goes back
        s.clock = s.clock + dt * (s.time < hold and 0.45 or 1.0)
        local c, t, last = took, 0.0, 0.0
        if s.belly then t, last = 0.95 + s.clock * 0.42, 1.36 else t, last = 0.03 + s.clock * (1.18 - 0.22 * s.power), took.seconds end
        local out = 1.0 - smooth((t - last + (s.belly and 0.16 or 0.42)) / (s.belly and 0.15 or 0.40))
        s.w = (s.w0 + (1.0 - s.w0) * smooth((s.time + 0.018) / 0.034)) * out     -- more than half on the frame it lands, all of it on the next
        if s.from then s.from = s.from + dt end
        if t >= last then
            if s.own and not f.loose[h] then d.face(h, s.own) end
            f.shook[h] = nil
            pcall(vise.anim.pose.clear, h)
            return
        end
        -- something else knocked him over, he is dying or sits in a car: that has him now, and he isn't put anywhere any more
        if game("PED::IS_PED_RAGDOLL", "h->b", h) == true or not there(h) or game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) == true then
            f.shook[h] = nil
            pcall(vise.anim.pose.clear, h)
            return
        end
        -- back, fast at first
        local far = math.min(s.far, s.room)
        local u = clamp(te / s.last, 0.0, 1.0)
        local gone = far * (1.0 - (1.0 - u) ^ 2.4)
        if te > 0.0 and u < 1.0 and far > 0.02 then
            if s.moved ~= false then s.moved = slide(h, s, gone, 0.0) end
            if s.moved == false then d.velocity(h, s.dx * 3.0 * (1.0 - u), s.dy * 3.0 * (1.0 - u), 0.0); gone = 0.0 end
            if s.power > 0.7 and not s.dust and u > 0.25 then s.dust = true; fx.puff(s.x + s.dx * gone * 0.6, s.y + s.dy * gone * 0.6, s.ground, 0.7 * s.power, 0.7) end
            if s.room < s.far and u > 0.5 and not s.wall then s.wall = true; fx.cue("wall", 0.6) end
        elseif s.moved == false then gone = 0.0 else gone = u >= 1.0 and far or gone end
        -- which way the blow takes him, seen from him: he doesn't always look at Batman yet, and turns to him slowly then
        local own = s.own or game("ENTITY::GET_ENTITY_HEADING", "h->f32", h) or 0.0
        local ch, sh = math.cos(own), math.sin(own)
        local right, ahead = s.dx * ch + s.dy * sh, -s.dx * sh + s.dy * ch
        local turn = wrap(math.atan2(s.dx, -s.dy) - own)
        if math.abs(turn) > 0.25 and dt > 0.0 then
            own = wrap(own + clamp(turn, -4.0 * dt, 4.0 * dt))
            if not s.own and not f.loose[h] then d.face(h, own) end
        end
        local body = flesh(h)
        local can = #body.list > 3 and first("body") and f.now >= (f.nobody or 0.0) and (body.bad or 0) < 6
        local lost = f.now - (s.good_at or -1.0) > 0.35                          -- one call that fails is nothing yet: what was sent before it stays on him for 0.4 s
        if not can or body.how == 3 or body.bad and lost then flinch(h, s, not can or body.sure or body.bad) end
        if s.flinch then
            if s.own and not f.loose[h] then
                s.own = own
                d.face(h, wrap(own - s.turn * 0.45 * snap(s.time - s.flinch + 0.014, 0.040, 0.090, 0.090)))
            end
            if s.was and not body.saw and s.time > s.flinch + 0.05 then          -- for the log: what does the game's own flinch look like?
                local x, y, z = drawn(h, body)
                if x then s.most = math.max(s.most, math.sqrt((x - s.was[1]) ^ 2 + (y - s.was[2]) ^ 2 + (z - s.was[3]) ^ 2)) end
                if s.time > s.flinch + 0.35 then body.saw = true; f.saw = (f.saw or 0) + 1; if f.saw <= 12 then log(string.format("fight: the game's own flinch moved his head by %.2f m", s.most)) end end
            end
        end
        if not can then return end
        if s.free and s.told then judge(h, s, body) end
        local _, _, raw = M_hips(c, t, s.mir)
        local dip = 0.09 * s.power * bump(te, 0.13)
        up_v.raw, up_v.now = raw, raw - dip
        if s.from and s.up0 then up_v.now = s.up0 + (up_v.now - s.up0) * smooth(s.from / 0.06) end
        s.up = up_v.now
        local since, much = s.time + 0.014, (0.70 + 0.50 * s.power) * out
        local quick, slow = snap(since, 0.028, 0.048, 0.036) * much, snap(since, 0.045, 0.072, 0.050) * much      -- the head, and what follows it. After that the motion has him
        if s.belly then                                                          -- in the belly: he folds up over it, against the blow
            local a = 1.00 * smooth(since / 0.045) * (1.0 - smooth((s.time - 0.42) / 0.40))
            push[1], push[2], push[3] = -right * a, -ahead * a, -s.turn * 0.25 * slow
            push[4], push[5], push[6] = 0.0, -0.25 * a, 0.0
        elseif s.face then                                                       -- in the face: his head whips round and to the side, his shoulders go with it
            push[1], push[2], push[3] = right * 0.45 * slow + s.turn * -ahead * 0.55 * slow, ahead * 0.45 * slow + s.turn * right * 0.55 * slow, -s.turn * 0.56 * slow
            push[4], push[5], push[6] = right * 0.25 * quick + s.turn * -ahead * 0.45 * quick, ahead * 0.25 * quick + s.turn * right * 0.45 * quick, -s.turn * 0.45 * quick
        else                                                                     -- on the chest: that gives way, his head nods over it and then flies back
            local a, n = 0.75 * slow, 0.70 * snap(since, 0.020, 0.036, 0.022) * much - 0.25 * slow
            push[1], push[2], push[3] = right * a + s.turn * -ahead * 0.28 * slow, ahead * a + s.turn * right * 0.28 * slow, -s.turn * 0.50 * slow
            push[4], push[5], push[6] = -right * n, -ahead * n, -s.turn * 0.20 * quick
        end
        local fine = pose_of(s, h, body, c, t, up_v, s.w, 0.0, 0.0, 0.0, 0.0, function(side)
            if s.moved == false then return 0.0, 0.0, 0.0 end
            local a, b = 0.03, 0.23                                              -- one foot flies back at once, the other one has to follow
            if (side == "l") == (s.turn > 0.0) then a, b = 0.15, 0.36 end
            a, b = a * (0.7 + 0.5 * s.power), b * (0.7 + 0.5 * s.power)
            local e = smooth((te - a) / (b - a))
            local behind = gone - far * e
            return -right * behind, -ahead * behind, math.min(0.16, 0.03 + 0.12 * far) * 4.0 * e * (1.0 - e)
        end, push)
        if not fine then if f.shook[h] and lost then flinch(h, s, true) end; return end
        if s.free then
            local x, y, z = sent(s.quats)
            if x then s.told = s.told or {}; s.told[1], s.told[2], s.told[3], s.told[4] = x, y, z, s.w else s.free = nil end
        end
    end
    -- the last hit takes him off his feet: thrown back through the air in the model's motion, and on the way his body lets go and falls by itself.
    -- From the frame it is asked to let go nothing moves him any more: put on his next place meanwhile, the game took the fall back, and he stood
    -- there as if nothing had been. And if his body never lets go, the motion goes on until he lies flat, and he is held there
    local function limp(h, seconds, kind)                                        -- the three ways to ask, one after the other
        return knock(h, seconds, kind % 3 == 0 and first("throw"), kind % 3 == 2)
    end
    local function throw(h, down, dt)
        local v, s = down.fly, f.shook[h]
        if not s then
            down.fly = nil
            limp(h, 14.0, 1)
            return
        end
        s.time = s.time + dt
        local hold = S.PAUSE * 1.3
        local te = math.max(0.0, s.time - hold)
        local t = 0.02 + math.min(s.time, hold) * 0.30 + te * 1.10
        local far = S.THROW * te * (1.0 - 0.25 * te)
        local _, _, raw = M_hips(flies, t, s.mir)
        local wall = far >= s.room
        if not v.asked then
            local rise = clamp((raw + 0.15) * v.up, 0.0, 0.75)
            if te > 0.0 and s.moved ~= false then s.moved = slide(h, s, math.min(far, s.room), rise) end
            if s.moved == false and te > 0.0 then d.velocity(h, s.dx * S.THROW, s.dy * S.THROW, 1.5 * v.up); rise = 0.0 end
            v.rise = rise
            if te > 0.24 or wall then
                v.asked, v.wall, v.far, v.next = s.time, wall, math.min(far, s.room), s.time + 0.05
                v.vx, v.vy, v.vz = wall and -s.dx * 0.6 or s.dx * S.THROW * 0.92, wall and -s.dy * 0.6 or s.dy * S.THROW * 0.92, wall and 0.0 or 1.2 * v.up
                v.ground = s.level or s.ground
                if wall then fx.cue("wall"); fx.jolt(0.35 * S.SHAKE) end
            end
        elseif not v.held then                                                   -- nobody holds him now: he goes on as fast as he was
            local tb = s.time - v.asked
            d.velocity(h, v.vx, v.vy, v.vz - 9.8 * tb)
            v.rise = math.max(0.0, v.rise + (v.vz - 9.8 * tb) * dt)
            if s.time >= v.next then
                limp(h, 14.0, v.kind)
                v.kind, v.next = v.kind + 1, s.time + 0.10
            end
        elseif s.time >= v.next then limp(h, 14.0, v.kind); v.kind, v.next = v.kind + 1, s.time + 1.5 end
        if v.asked and s.time > v.asked and game("PED::IS_PED_RAGDOLL", "h->b", h) == true then
            log(string.format("fight: thrown %.1f m%s, limp %.2f s later", v.far, v.wall and " against a wall" or "", s.time - v.asked))
            down.fly = { drop = down.time, vx = v.vx, vy = v.vy, vz = v.vz, ground = v.ground, wall = v.wall, was = s.time - v.asked }
            f.shook[h] = nil
            pcall(vise.anim.pose.clear, h)
            if first("getup") then game("PED::_BLOCK_PED_GETUP_FOR_TIME", "h,i32->", h, math.floor(S.OUT * 1000)) end
            return
        end
        if v.asked and not v.held and s.time > v.asked + 0.60 then
            v.held = true
            log("fight: thrown " .. string.format("%.1f m", v.far) .. ", but his body doesn't go limp. He is laid down and held")
        end
        if not v.fell and t > 0.98 then v.fell = true; if not v.wall then fx.cue("fall") end; fx.puff(s.x + s.dx * (v.far or far), s.y + s.dy * (v.far or far), s.level or s.ground, 1.5, 1.0) end
        local body = flesh(h)
        s.w = smooth(s.time / 0.04)
        if s.from then s.from = s.from + dt; s.w = 1.0 end
        if body.whole and (body.bad or 0) < 6 and first("body") then
            up_v.raw, up_v.now = raw, raw - (v.asked and v.held and 0.0 or v.rise or 0.0)
            local jerk = bump(s.time + 0.012, 0.07)
            pose_of(s, h, body, flies, math.min(t, flies.seconds - 0.02), up_v, s.w, 0.0, -0.45 * jerk, -s.turn * 0.9 * jerk, 0.0, nil)
        elseif v.held then f.shook[h], down.fly = nil, nil end
    end
    -- limp now: what speed he had goes over into the fall, and then he hits the ground
    local function drop(h, down)
        local v = down.fly
        local t = down.time - v.drop
        if t < 0.14 then d.velocity(h, v.vx, v.vy, v.vz - 9.8 * (t + v.was)) end
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if x and t > 0.08 and z - v.ground < 0.45 or t > 1.4 then
            if x and t <= 1.4 then if not v.wall then fx.cue("fall") end; fx.puff(x, y, v.ground, 1.5, 1.0) end
            down.fly = nil
        end
    end
    -- down is down: looked after four times a second. Who wants to get up is limp again before he is on his feet
    local function keep(h, down, dt)
        down.look = down.look - dt
        if down.look > 0.0 or not there(h) then return end
        down.look = down.up and 0.10 or 0.25
        if not down.out and down.time > 2.0 then                                 -- he lies still: the game's own knocked-out state on top
            down.out = true
            if first("out") then game("PED::_SET_KNOCKED_OUT_STATE", "h,b,b->", h, true, true); down.told = down.time + 0.7 end
        elseif down.told and down.time > down.told then
            down.told, down.real = nil, game("PED::WAS_PED_KNOCKED_OUT", "h->b", h) == true
            if f.real_out ~= down.real then f.real_out = down.real; log("fight: the game itself counts him as knocked out: " .. (down.real and "yes" or "no, so he is kept down from here")) end
        end
        if game("PED::IS_PED_RAGDOLL", "h->b", h) == true then
            down.up = nil
            if down.renew <= 0.0 then down.renew = 9.0; if not down.real then limp(h, 14.0, 1) end end
            return
        end
        -- not limp: is his head off the ground? Lying still by himself is fine
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if not x then return end
        local _, _, gz = d.raycast(h, x, y, z + 0.1, x, y, z - 1.8, 17)
        local head = flesh(h).head
        local _, _, hz = nil, nil, nil
        if head then _, _, hz = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, head) end
        if (hz or z + 0.2) - (gz or z - 1.0) < 0.70 then return end
        down.up, down.renew = (down.up or 0) + 1, 9.0
        limp(h, 14.0, down.up)
        if down.up == 1 then f.rose = (f.rose or 0) + 1; if f.rose <= 12 then log(string.format("fight: he wanted to get up after %.0f s, down again", down.time)) end
        elseif down.up == 8 then log("fight: he can't be kept down") end
    end
    -- something of his own (a batarang) has asked somebody to fall. From then on he isn't put anywhere or turned, and he is asked once more after the
    -- last time he was
    function f.let(h)
        f.loose[h] = f.loose[h] or { time = f.now }
        if f.shook[h] then f.shook[h].moved = false end
    end
    local function tend(px, py, dt)
        for h, l in pairs(f.loose) do
            if f.now - l.time > 1.0 then f.loose[h] = nil
            elseif not l.again and f.now - l.time > 0.045 then
                l.again = true
                if f.shook[h] and not f.down[h] and alive(h) and game("PED::IS_PED_RAGDOLL", "h->b", h) ~= true then knock(h, 2.6) end
            end
        end
        for h, s in pairs(f.shook) do
            if not alive(h) then lose(h) elseif not f.down[h] then stagger(h, s, dt) end
        end
        for h, s in pairs(f.down) do
            s.time, s.renew = s.time + dt, s.renew - dt
            local x, y = nil, nil
            if vise.native.handle_valid(h) then x, y = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true) end
            if not x or s.time > S.OUT or (x - px) ^ 2 + (y - py) ^ 2 > 90.0 ^ 2 then f.down[h] = nil
            else
                if s.fly and not s.fly.drop then throw(h, s, dt) elseif s.fly then drop(h, s) elseif not f.shook[h] then keep(h, s, dt) end
            end
        end
        for h, r in pairs(f.hurt) do
            if not vise.native.handle_valid(h) then f.hurt[h] = nil
            elseif r.check then settle(h, r)
            elseif f.now - r.time > 30.0 or f.down[h] then f.hurt[h] = nil end
        end
    end

    -- ===== from one move into the next =====
    -- Every bone goes on from where it is, as fast as it is moving, and is pulled into the new move. Nothing starts from a still picture
    local PULL = 21.0 * S.BLEND * math.sqrt(S.SPEED)
    local function play(ped, c, mir, again, px, py, pz)
        for _, name in ipairs(list) do
            local o = off[name]
            o.on = false
            if again then
                local q, e = shown[name], before[name]
                local nx, ny, nz, nw = M_turn(c, name, 0.0, mir)
                local ax, ay, az = F.log(mul(q[1], q[2], q[3], q[4], -nx, -ny, -nz, nw))
                local bx, by, bz = F.log(mul(e[1], e[2], e[3], e[4], -nx, -ny, -nz, nw))
                local k = 1.0 / math.max(0.008, f.dt or 0.025)
                local vx, vy, vz = (ax - bx) * k, (ay - by) * k, (az - bz) * k
                local v = math.sqrt(vx * vx + vy * vy + vz * vz)
                k = v > 12.0 and 12.0 / v or 1.0
                o.x, o.y, o.z, o.vx, o.vy, o.vz, o.on = ax, ay, az, vx * k, vy * k, vz * k, true
            end
        end
        local _, _, up = M_hips(c, 0.0, mir)
        f.up_off, f.up_v = again and f.up - up or 0.0, again and clamp((f.up - f.up_was) / math.max(0.008, f.dt or 0.025), -3.0, 3.0) or 0.0
        local ch, sh = math.cos(f.heading), math.sin(f.heading)
        for _, leg in pairs(LEG) do                                              -- his feet: from where they are now
            local from, now = leg.from, leg.now
            if again then for i = 1, 7 do from[i] = now[i] end
            else
                local ax, ay, az, qx, qy, qz, qw = recorded(c, 0.0, mir, leg, up)
                local wx, wy, wz = d.bone_at(ped, leg.foot)
                from[1], from[2], from[3] = wx or px + ax * ch - ay * sh, wy or py + ax * sh + ay * ch, math.min(wz or 9e9, pz - 0.90)
                from[4], from[5], from[6], from[7] = mul(0.0, 0.0, math.sin(f.heading * 0.5), math.cos(f.heading * 0.5), qx, qy, qz, qw)
            end
            -- a foot that is up in the air isn't left behind: it goes with him, and comes down on the way
            leg.up = clamp((from[3] - (f.level or pz - 1.0) - 0.22) / 0.15, 0.0, 1.0)
            local rx, ry = from[1] - px, from[2] - py
            leg.rx, leg.ry, leg.rz = rx * ch + ry * sh, -rx * sh + ry * ch, from[3] - pz
        end
        LEG.l.q, LEG.r.q, f.aside, f.left = nil, nil, nil, nil
        f.waits = 0.0
        f.clip, f.mir, f.time, f.since, f.h0, f.turn, f.turned = c, mir, 0.0, 0.0, f.heading, 0.0, 0.0
        f.lift, f.ex, f.ey, f.ez, f.swung, f.touched, f.whoosh = 0.0, 0.0, 0.0, 0.0, false, false, false
        f.home_x, f.home_y = M_hips(c, 0.0, mir)
    end
    -- which way round: with the foot in front that is in front already
    local function round(c)
        if not f.on then return false end
        local best, how = 9.0, false
        local ch, sh = math.cos(f.heading), math.sin(f.heading)
        for _, mir in ipairs({ false, true }) do
            local cost = 0.0
            for _, leg in pairs(LEG) do
                local x, y = recorded(c, 0.0, mir, leg, 0.0)
                local wx, wy = leg.now[1] - f.x, leg.now[2] - f.y
                cost = cost + (wx * ch + wy * sh - x) ^ 2 + (-wx * sh + wy * ch - y) ^ 2
            end
            if cost < best then best, how = cost, mir end
        end
        return how
    end

    -- ===== a strike =====
    local function pick(l, final)
        if final and l < 1.6 then                                                -- right in front of him: not a leap over them
            for i = 1, #CLOSE do
                local n = ((f.closed or 0) + i - 1) % #CLOSE + 1
                if l >= F.map[CLOSE[n]].from and CLOSE[n] ~= f.move then f.closed, f.fist = n, 0; return CLOSE[n] end
            end
        end
        local fly = final or l > 2.1 or f.flown == 0 and l > 1.3
        if not fly and f.fist >= 3 then fly = true end                           -- never more than three punches in a row
        if fly then
            for i = 1, #FLY do
                local move = FLY[(f.flown + i - 1) % #FLY + 1]
                if l >= F.map[move].from then
                    f.flown, f.fist = (f.flown + i - 1) % #FLY + 1, 0
                    return move
                end
            end
            f.fist = 0
            return "spin_kick"
        end
        f.fist = f.fist + 1
        local can = {}
        for _, move in ipairs(FISTS) do
            if l <= F.map[move].to and move ~= f.move and move ~= f.older then table.insert(can, move) end
        end
        return can[math.random(1, math.max(1, #can))] or "cross"
    end
    local function not_him(h)                                                    -- for half a second
        f.shut = f.shut or {}
        for k, till in pairs(f.shut) do if till < f.now then f.shut[k] = nil end end
        f.shut[h] = f.now + 0.5
        return false
    end
    local function begin(ped, px, py, pz, p)
        -- the list can be older than a throw: he is gone by now, or a batarang has put him on the ground
        if not alive(p.h) or f.loose[p.h] or game("PED::IS_PED_RAGDOLL", "h->b", p.h) == true then return not_him(p.h) end
        local x, y = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p.h, true)     -- where they are now, not where they were at the last look around
        if x then p.x, p.y = x, y end
        local dx, dy = p.x - px, p.y - py
        local l = math.sqrt(dx * dx + dy * dy)
        local rec = left(p.h)
        -- something in between, a car too, or no ground there: then not this one
        local limit = nil
        if l > 1.4 then
            local shut = false
            local hx, _, _, reach = d.raycast(ped, px, py, pz + 0.3, p.x, p.y, p.z + 0.3, 19)
            if hx then limit = math.max(0.0, reach - 0.6); shut = l - 1.2 - limit > 0.6 end
            shut = shut or d.raycast(ped, px, py, pz - 0.35, p.x, p.y, p.z - 0.35, 2) ~= nil      -- the bonnet of a car
            local _, _, gz = d.raycast(ped, px, py, pz + 0.3, px, py, pz - 2.2, 17)
            for i = 1, l > 2.6 and 2 or 1 do
                local k = (i == 1 and l - 1.0 or (l - 1.0) * 0.5) / l
                local _, _, z = d.raycast(ped, px + dx * k, py + dy * k, pz + 0.6, px + dx * k, py + dy * k, pz - 2.4, 17)
                shut = shut or not z or gz and math.abs(z - gz) > 1.2
            end
            if shut then return not_him(p.h) end
        end
        -- the strike that takes the last of what he has left is the knock-out, and that is another choice of moves
        local flown, fist, closed = f.flown, f.fist, f.closed
        local move = F.play and F.play(l, false) or pick(l, false)
        local final = rec.hp - worth(move) <= 0.08 * S.HEALTH                    -- a last crumb of it doesn't keep anybody on his feet
        if final then
            f.flown, f.fist, f.closed = flown, fist, closed
            move = F.play and F.play(l, true) or pick(l, true)
        end
        local c, mk = clips[move], clips[move].marks
        local again = f.on and f.w > 0.05
        local mir = mk.kind == "air" and math.random() < 0.5 or false
        if mk.kind ~= "air" or math.random() < 0.6 then mir = round(c) end
        if not again then f.heading = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0; f.yaw = 0.0 end
        if not (f.on and f.level) then
            local _, _, gz = d.raycast(ped, px, py, pz + 0.3, px, py, pz - 2.2, 17)
            f.level = gz or pz - 1.0
            f.rest = clamp(pz - f.level - 1.0, -0.03, 0.05)
        end
        f.ground, f.edge, f.told_at, f.late = f.level, nil, nil, 0
        play(ped, c, mir, again, px, py, pz)
        f.older, f.move, f.final, f.limit, f.phase, f.worth = f.move, move, final, limit, "strike", worth(move)
        f.who = { h = p.h, x = p.x, y = p.y, z = p.z, ox = 0.0, oy = 0.0 }       -- his own note of who it is: the list of people is written anew all the time
        f.own, f.hand = nil, mk.kind ~= "victim" and mk.tip and string.sub(mk.tip, 2, 2) == "H"
        f.limb = mk.tip and ((string.sub(mk.tip, 1, 1) == "L") ~= mir and "l" or "r")
        f.turn = l > 0.1 and wrap(math.atan2(-dx, dy) - f.h0) or 0.0
        f.side = (mir and -mk.side or mk.side) - f.home_x
        f.thick = 0.15
        f.need = mk.reach + f.thick + 0.01 - f.home_y                            -- how far from them he has to stand for it
        f.way = clamp(l - f.need, -0.60, limit or 99.0)
        local far = math.max(0.0, f.way)
        -- close by it goes quickly. Over to somebody further away he takes his time to fly
        if mk.kind == "air" then
            local k = smooth((l - 2.2) / 1.3)
            local near = math.max(mk.near, 0.20 + far / 8.0) / S.KICKS
            f.lands = near + (math.max(mk.hit / mk.pre, 0.27 + far / 8.0) / S.FLIGHT - near) * k
        else f.lands = math.max(mk.hit / mk.pre, 0.17 + far / 7.5) / S.PUNCHES end
        f.lands = f.lands / S.SPEED + 0.07 * math.abs(f.turn) / math.pi
        -- he gathers himself slowly and lands at full speed: a, k say how the time of the move runs until then
        local slow = f.lands / mk.hit
        f.ta = slow <= 1.06 and 1.0 or clamp((mk.kind == "air" and 0.50 or 0.55) * slow, 0.30, 0.72)
        f.tk = f.ta >= 1.0 and 1.0 or clamp((0.95 * slow - f.ta) / (1.0 - f.ta), 1.0, 3.0)
        local function when(part)                                                -- and when it gets to that part of it
            local lo, hi = 0.0, 1.0
            for _ = 1, 14 do local m = (lo + hi) * 0.5; if f.ta * m + (1.0 - f.ta) * m ^ f.tk < part then lo = m else hi = m end end
            return hi
        end
        f.x0, f.y0 = px, py
        f.dx, f.dy = l > 0.1 and dx / l or -math.sin(f.h0), l > 0.1 and dy / l or math.cos(f.h0)
        -- the way he is moving already goes over into it
        local ahead, aside = f.vx * f.dx + f.vy * f.dy, f.vx * f.dy - f.vy * f.dx
        ahead, aside = clamp(ahead, -3.0, math.min(8.0, (0.5 * far + 0.08) / (0.148 * f.lands))), clamp(aside, -3.0, 3.0)
        f.gx, f.gy = ahead * f.dx + aside * f.dy, ahead * f.dy - aside * f.dx
        for side, leg in pairs(LEG) do
            if mk.kind == "air" then                                             -- it pushes off, and from then on it does what the move does
                local lifts = (side == "l") ~= mir and mk.left or mk.right
                leg.a = lifts > 0.0 and when(lifts / mk.hit) * f.lands or 0.0
                local _, _, _, qx, qy, qz, qw = recorded(c, math.min(mk.hit, lifts + 0.1), mir, leg, 0.0)
                qx, qy, qz, qw = mul(0.0, 0.0, math.sin((f.h0 + f.turn) * 0.5), math.cos((f.h0 + f.turn) * 0.5), qx, qy, qz, qw)
                local a = leg.from                                               -- a foot that has far to turn takes longer for it
                local far = 2.0 * math.acos(clamp(math.abs(qx * a[4] + qy * a[5] + qz * a[6] + qw * a[7]), 0.0, 1.0))
                leg.b, leg.free = math.min(f.lands * 0.85, leg.a + (again and 0.18 or 0.26) + 0.34 * clamp((far + 0.5 * math.abs(f.turn) - 0.7) / 2.4, 0.0, 1.0)), true
            else
                leg.free = false
                if (side == "l") ~= mir then leg.a, leg.b = 0.02 * f.lands, 0.76 * f.lands else leg.a, leg.b = 0.14 * f.lands, 0.95 * f.lands end
            end
            if leg.up > 0.0 then leg.a = leg.a * (1.0 - leg.up) end
            -- which way round the foot turns: the shorter one to where it ends up, seen over all of its way
            local o, ch, sh = leg.from, math.cos(f.h0 * 0.5), math.sin(f.h0 * 0.5)
            local rx, ry, rz, rw = mul(0.0, 0.0, -sh, ch, o[4], o[5], o[6], o[7])
            local ub = clamp(leg.b / f.lands, 0.0, 1.0)
            local tb = mk.hit * (f.ta * ub + (1.0 - f.ta) * ub ^ f.tk)
            local qx, qy, qz, qw = rx, ry, rz, rw
            for i = 10, 0, -1 do
                local _, _, _, x, y, z, w = recorded(c, tb * i / 10, mir, leg, 0.0)
                if x * qx + y * qy + z * qz + w * qw < 0.0 then x, y, z, w = -x, -y, -z, -w end
                qx, qy, qz, qw = x, y, z, w
            end
            leg.q = { qx, qy, qz, qw }
        end
        f.real, f.after, f.hold, f.hit, f.out, f.queue, f.press, f.struck = 0.0, 0.0, 0.0, false, nil, 0.0, nil, false
        if not f.on then f.w, f.ramp = 0.0, 0.0 end
        f.on = true
        f.number = (f.number or 0) + 1
        f.dist = l
        f.last = math.max(f.last, 1.5)
        if not rec.calm or f.now - rec.calm > 6.0 then                           -- they see him coming, and stop what they are doing
            rec.calm = f.now
            if first("calm") then game("TASK::CLEAR_PED_TASKS", "h,b,b->", p.h, true, false) end
        end
        if first("stand") then game("TASK::TASK_STAND_STILL", "h,i32->", p.h, 1900) end
        return true
    end
    -- fists up, and ready for the next one
    local function ready(ped, px, py, pz)
        local c = clips.guard
        play(ped, c, round(c), true, px, py, pz)
        LEG.l.a, LEG.l.b, LEG.l.free, LEG.r.a, LEG.r.b, LEG.r.free = 0.02, 0.26, false, 0.12, 0.38, false
        f.phase, f.hold = "guard", 0.0
    end

    -- over, whatever he is in the middle of
    function f.stop(why)
        if f.on and f.phase == "strike" and not f.hit then log(string.format("fight: %d. %s stopped after %.2f of %.2f s: %s", f.number, f.move, f.real, f.lands, why or "?")) end
        if f.on then log(string.format("fight: moved in %d frames, never more than %.2f m behind", f.put or 0, f.lag or 0.0)); f.lag, f.put, f.own = nil, nil, nil end
        if f.on and f.odd then log(string.format("fight: turned the wrong way in %d frames, the worst by %.0f degrees, his own heading jumped by %.0f", f.odd, f.odd_most, f.odd_own)); f.odd = nil end
        if f.on and f.ped and vise.native.handle_valid(f.ped) then
            if math.abs(f.yaw) > 0.05 and not (f.aside and f.aside ~= 0.0) then  -- he goes on the way he looks, and nothing counts that turn twice
                d.face(f.ped, f.heading)
                for _, name in ipairs({ "skel_pelvis", "skel_spine_root" }) do
                    local q, a = shown[name], f.rows[name].rot
                    a.x, a.y, a.z, a.w = q[1], q[2], q[3], q[4]
                end
            end
            if f.phase == "strike" and not f.hit then d.velocity(f.ped, 0.0, 0.0, 0.0) end      -- and the speed of a cut-off leap stays behind
        end
        f.aside, f.left = nil, nil
        f.on, f.w, f.ramp, f.out, f.who, f.level, f.queue, f.press, f.yaw, f.hems = false, 0.0, 0.0, nil, nil, nil, 0.0, nil, 0.0, nil
    end

    -- On the ground the game holds him where he stands, however he is pushed: he came to a stop a metre short, and the last of the way was one
    -- jump. So in a strike he is put on his next place, every frame a little further. Nothing solid may be in between
    local function move_to(ped, px, py, pz, x, y, z, dt)
        local lag = f.told_at and math.sqrt((px - f.told_at[1]) ^ 2 + (py - f.told_at[2]) ^ 2) or 0.0
        f.lag = math.max(f.lag or 0.0, lag)
        if lag > 3.0 then f.stop("the game took him somewhere else"); return end
        f.told_at = f.told_at or {}
        f.told_at[1], f.told_at[2] = x, y
        local dx, dy = x - px, y - py
        local l = math.sqrt(dx * dx + dy * dy)
        if l > 0.02 then
            local k = (l + 0.28) / l
            if d.raycast(ped, px, py, pz, px + dx * k, py + dy * k, z, 19) then   -- a wall or a car: then here it ends
                f.edge = { px, py }
                f.told_at[1], f.told_at[2] = px, py
                d.velocity(ped, 0.0, 0.0, 0.0)
                return
            end
        end
        if l > 0.008 or math.abs(z - pz) > 0.02 then
            f.put = (f.put or 0) + 1
            if first("queue") then game("ENTITY::_SET_ENTITY_COORDS_NO_OFFSET_DEFERRED", "h,v3,b,b,b,f32->", ped, x, y, z, false, true, true, -1.0)
            else d.place(ped, x, y, z) end
        end
        d.velocity(ped, 0.0, 0.0, 0.0)
    end
    -- which way he looks. In a fight the game's own heading of him is left alone, and hips and back carry the turn: two that turn him at
    -- once made him flip round for single frames. When it is over his heading comes after, a little each frame
    local function look_there(ped, dt, follow)
        local own = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or f.heading
        if f.own then
            local jump = math.abs(wrap(own - f.own))
            if jump > 0.6 then f.odd, f.odd_own = (f.odd or 0) + 1, math.max(f.odd_own or 0.0, math.deg(jump)); f.odd_most = f.odd_most or 0.0 end
        end
        if follow then
            local much, aim = (f.out and 12.0 or 6.0) * dt, f.heading
            if f.out then                                                        -- a spin can leave him with his back to them: walking off, he goes on the way he looks then
                if not f.aside then
                    f.aside = 0.0
                    if f.told_x and f.phase == "strike" and f.told_x ^ 2 + f.told_y ^ 2 > 0.2 then
                        local a = wrap(math.atan2(f.told_y, f.told_x) - f.heading)
                        if math.abs(a) > 0.5 then f.aside = a end
                    end
                end
                aim = wrap(aim + f.aside)
            end
            own = wrap(own + clamp(wrap(aim - own), -much, much))
            f.left = math.abs(wrap(aim - own))
            d.face(ped, own)
            if first("turn") then game("PED::SET_PED_DESIRED_HEADING", "h,f32->", ped, own) end
        end
        f.own = own
        f.yaw = wrap(f.heading - own)
    end
    -- does he really look the way he is told? From hip to hip, as it was drawn last
    local function check(ped)
        if not f.told_x or f.w < 0.99 then return end
        if not f.hip_l then
            f.hip_l = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat("skel_l_thigh"))
            f.hip_r = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat("skel_r_thigh"))
        end
        local ax, ay = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, f.hip_l)
        local bx, by = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, f.hip_r)
        if not ax or not bx then return end
        local x, y = bx - ax, by - ay
        if x * x + y * y < 0.006 or f.told_x ^ 2 + f.told_y ^ 2 < 0.006 then return end      -- he lies across: that says nothing
        local wrong = math.abs(math.deg(wrap(math.atan2(y, x) - math.atan2(f.told_y, f.told_x))))
        if wrong > 75.0 then f.odd, f.odd_most, f.odd_own = (f.odd or 0) + 1, math.max(f.odd_most or 0.0, wrong), f.odd_own or 0.0 end
    end

    local function strike(ped, px, py, pz, dt)
        local c, mk = f.clip, f.clip.marks
        f.real, f.since, f.dt = f.real + dt, f.since + dt, dt
        local sx, sy = d.stick()
        local walks = math.sqrt(sx * sx + sy * sy) > 0.3
        local u = clamp(f.real / f.lands, 0.0, 1.0)
        if f.phase == "guard" then                                               -- to and fro: he breathes
            f.hold = f.hold + dt
            local t = f.hold % (2.0 * c.seconds)
            f.time = t > c.seconds and 2.0 * c.seconds - t or t
            if not f.out and (walks and f.hold > 0.10 or f.hold > (f.near > 0 and f.last > 0.0 and S.GUARD or 0.35)) then f.out = walks and 0.26 or 0.45 end
        elseif not f.hit then
            f.time = mk.hit * (f.ta * u + (1.0 - f.ta) * u ^ f.tk)
            if not f.swung and f.lands - f.real < 0.19 then f.swung = true; fx.cue(f.hand and "swing_punch" or "swing_kick") end
            if not f.whoosh and f.way > 1.8 and f.real > f.lands * 0.35 and not f.swung then f.whoosh = true; fx.cue("leap") end
        else                                                                     -- the hit bites for a moment, then he goes on
            f.after = f.after + dt
            f.time = math.min(c.seconds, f.time + dt * mk.post * S.SPEED * S.RECOVER * (0.06 + 0.94 * smooth((f.after - (f.struck and S.PAUSE * (f.final and 1.7 or 1.0) or 0.0)) / 0.06)))
            if mk.down > 0.0 and not f.touched and f.time > mk.down then f.touched = true; fx.puff(f.x or px, f.y or py, f.level or pz - 1.0, 0.8, 0.8) end
            if walks and f.time > (mk.down > 0.0 and mk.down + 0.02 or math.min(mk.hit + 0.22, f.clip.seconds - 0.01)) then f.out = f.out or 0.24
            elseif f.time >= c.seconds - 0.001 and not f.out then ready(ped, px, py, pz) end
        end
        if f.out and (f.left or math.abs(f.yaw)) > 0.7 and f.waits < 0.35 then f.waits = f.waits + dt      -- his own heading first comes after, or he would whip round
        else f.ramp = clamp(f.ramp + (f.out and -dt / f.out or dt / 0.11), 0.0, 1.0) end
        f.w = smooth(f.ramp)
        if f.out and f.ramp <= 0.0 then f.stop(); return end
        check(ped)
        if f.out or f.phase == "guard" then                                      -- from here on the game carries him, not this
            f.level, f.x, f.y, f.z = f.out and nil or f.level, px, py, pz
            look_there(ped, dt, true)
            return
        end

        if not f.hit and not f.edge then
            local p = f.who
            if u < 0.93 and vise.native.handle_valid(p.h) then                   -- he follows them until just before it lands
                local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p.h, true)
                if x and (x - f.x0) ^ 2 + (y - f.y0) ^ 2 < (S.LEAP + 3.0) ^ 2 then
                    p.x, p.y, p.z = x, y, z
                    -- the very spot on them: as high as this strike comes, if their body goes that far up or down
                    local ox, oy, oz, thick = spot(p.h, (f.z or pz) + mk.high, x, y, z)
                    local k = p.oz and 1.0 - math.exp(-16.0 * dt) or 1.0
                    p.oz = p.oz or oz
                    p.ox, p.oy, p.oz, f.thick = p.ox + (ox - p.ox) * k, p.oy + (oy - p.oy) * k, p.oz + (oz - p.oz) * k, thick
                    f.need = mk.reach + thick + 0.01 - f.home_y
                end
                local own = game("ENTITY::GET_ENTITY_HEADING", "h->f32", p.h)    -- and they turn to him
                if own and not f.loose[p.h] then
                    local turn = wrap(math.atan2(f.dx, -f.dy) - own)
                    if math.abs(turn) > 0.10 then
                        own = wrap(own + clamp(turn, -11.0 * dt, 11.0 * dt))
                        d.face(p.h, own)
                        if first("turn") then game("PED::SET_PED_DESIRED_HEADING", "h,f32->", p.h, own) end
                    end
                end
            end
            local dx, dy = p.x + p.ox - f.x0, p.y + p.oy - f.y0
            local l = math.sqrt(dx * dx + dy * dy)
            if l > 0.1 then
                f.dx, f.dy = dx / l, dy / l
                f.turn = f.turn + wrap(math.atan2(-dx, dy) - f.h0 - f.turn)      -- never round the other way all of a sudden
                f.way = clamp(l - f.need, -0.60, f.limit or 99.0)
            end
            f.tx, f.ty = f.x0 + f.dx * f.way - f.dy * f.side, f.y0 + f.dy * f.way + f.dx * f.side      -- the fist, not the middle of him, has to meet them
            -- where it meets them, and what is missing to that: he jumps higher or lower for it, and the arm or leg does the rest
            local z = p.oz or (f.z or pz) + mk.high
            f.sx, f.sy, f.sz = p.x + p.ox - f.dx * f.thick, p.y + p.oy - f.dy * f.thick, z
            local miss = z - ((f.z or pz) + mk.high)
            f.rise = mk.kind == "air" and clamp(miss, -0.26, 0.22) or 0.0
            f.miss = clamp(miss - f.rise, -0.30, 0.30)
        end
        if not f.hit then
            local m = smooth((u - 0.48) / 0.45)
            f.lift = (f.rise or 0.0) * smooth(u / 0.85)
            f.ex, f.ey, f.ez = 0.0, 0.0, (f.miss or 0.0) * m
            if m > 0.0 and not f.edge and f.sx then                              -- how far beside them it would go otherwise: he stands where he can, not always where he wants
                local long = clamp(f.way - ((f.sx + f.dx * f.thick - f.x0) * f.dx + (f.sy + f.dy * f.thick - f.y0) * f.dy - f.need), -0.25, 0.25)
                f.ex, f.ey = -f.dx * long * m, -f.dy * long * m
            end
        else
            local m = 1.0 - smooth((f.after - S.PAUSE) / 0.14)
            f.lift = (f.rise or 0.0) * (1.0 - smooth((f.time - mk.hit) / math.max(0.15, 0.85 * (mk.down - mk.hit))))
            f.ez = (f.miss or 0.0) * m
            f.ex, f.ey = f.ex * m, f.ey * m
        end
        f.turned = f.turn * smooth(u / (mk.kind == "air" and 0.55 or 0.65))      -- he looks at them long before it lands
        f.heading = wrap(f.h0 + f.turned)
        local s = 1.0
        if u < 1.0 then
            local i = (mk.kind == "air" and clamp(f.time / mk.hit, 0.0, 1.0) or u) * (#mk.go - 1)
            local n = math.floor(i)
            s = mk.go[n + 1] + (mk.go[n + 2] - mk.go[n + 1]) * (i - n)
        end
        local hx, hy = M_hips(c, f.time, f.mir)
        hx, hy = hx - f.home_x, hy - f.home_y
        local ch, sh = math.cos(f.heading), math.sin(f.heading)
        local go = f.lands * u * (1.0 - u) * (1.0 - u)
        local x = f.x0 + (f.tx - f.x0) * s + f.gx * go + hx * ch - hy * sh
        local y = f.y0 + (f.ty - f.y0) * s + f.gy * go + hx * sh + hy * ch
        if f.edge then x, y = f.edge[1], f.edge[2]
        else
            local _, _, gz = d.raycast(ped, x, y, f.level + 1.35, x, y, f.level - 1.6, 17)
            if not gz or math.abs(gz - f.ground) > 1.3 then f.edge = { px, py }; x, y = px, py      -- over an edge or up a wall: stay on this side of it
            else f.level = f.level + (gz - f.level) * (1.0 - math.exp(-16.0 * dt)) end             -- a kerb is a slope to him, not a jump
        end
        f.x, f.y, f.z = x, y, f.level + 1.0 + f.rest
        move_to(ped, px, py, pz, x, y, f.z, dt)
        if not f.on then return end
        look_there(ped, dt, false)
        if f.probe then                                                          -- for the log: did it really get there? As it was drawn last
            f.probe.wait = f.probe.wait - 1
            if f.probe.wait < 0 then
                local x1, y1, z1 = d.bone_at(ped, "skel_" .. f.limb .. (f.hand and "_finger21" or "_toe0"))
                if x1 then log(string.format("fight: it is %.2f m from the spot", math.sqrt((x1 - f.probe.x) ^ 2 + (y1 - f.probe.y) ^ 2 + (z1 - f.probe.z) ^ 2))) end
                f.probe = nil
            end
        end
        if not f.hit and u >= 1.0 then
            f.hit = true
            local what = land(ped, x, y)
            log(string.format("fight: %d. %s from %.1f m, %.2f s: %s", f.number, f.move, f.dist, f.real, what))
            if not f.struck then f.lift, f.ex, f.ey, f.ez = f.lift, 0.0, 0.0, 0.0 end
        end
    end

    -- his fist goes this much further: the arm bends or straightens for it. right, ahead, up, seen from him
    local UPPER, FORE = 0.29952, 0.25879
    local function stretch(side, up, ex, ey, ez)
        local q = shown.skel_spine_root
        local x, y, z, cx, cy, cz, cw = 0.0, 0.0, up, q[1], q[2], q[3], q[4]
        for _, b in ipairs(CHAIN) do
            local ox, oy, oz = vec(cx, cy, cz, cw, b[2], b[3], 0.0)
            x, y, z = x + ox, y + oy, z + oz
            local r = shown[b[1]]
            cx, cy, cz, cw = mul(cx, cy, cz, cw, r[1], r[2], r[3], r[4])
        end
        local ox, oy, oz = vec(cx, cy, cz, cw, -0.03846, 0.06299, side == "l" and 0.02348 or -0.02348)
        x, y, z = x + ox, y + oy, z + oz
        local cl, u, w = shown["skel_" .. side .. "_clavicle"], shown["skel_" .. side .. "_upperarm"], shown["skel_" .. side .. "_forearm"]
        cx, cy, cz, cw = mul(cx, cy, cz, cw, cl[1], cl[2], cl[3], cl[4])
        ox, oy, oz = vec(cx, cy, cz, cw, 0.16611, 0.0, 0.0)
        x, y, z = x + ox, y + oy, z + oz                                         -- the shoulder. From here on everything is seen from it
        local ax, ay, az, aw = mul(cx, cy, cz, cw, u[1], u[2], u[3], u[4])
        local e1, e2, e3 = vec(ax, ay, az, aw, UPPER, 0.0, 0.0)
        local bx, by, bz, bw = mul(ax, ay, az, aw, w[1], w[2], w[3], w[4])
        local h1, h2, h3 = vec(bx, by, bz, bw, FORE, 0.0, 0.0)                   -- from the elbow to the hand
        local t1, t2, t3 = e1 + h1 + ex, e2 + h2 + ey, e3 + h3 + ez
        local want = math.sqrt(t1 * t1 + t2 * t2 + t3 * t3)
        local l = clamp(want, 0.22, (UPPER + FORE) * 0.995)
        local was = math.sqrt((e1 + h1) ^ 2 + (e2 + h2) ^ 2 + (e3 + h3) ^ 2)
        local function open(dist) return math.acos(clamp((UPPER * UPPER + FORE * FORE - dist * dist) / (2.0 * UPPER * FORE), -1.0, 1.0)) end
        local a = open(l) - open(was)
        local n1, n2, n3 = -(e2 * h3 - e3 * h2), -(e3 * h1 - e1 * h3), -(e1 * h2 - e2 * h1)
        local n = math.sqrt(n1 * n1 + n2 * n2 + n3 * n3)
        if n < 0.004 then n1, n2, n3 = vec(ax, ay, az, aw, 0.0, 0.0, -1.0); n = 1.0 end
        local s = math.sin(a * 0.5) / n
        local rx, ry, rz, rw = n1 * s, n2 * s, n3 * s, math.cos(a * 0.5)
        h1, h2, h3 = vec(rx, ry, rz, rw, h1, h2, h3)
        bx, by, bz, bw = mul(rx, ry, rz, rw, bx, by, bz, bw)
        -- and all of the arm round the shoulder, until the hand is on the line to it
        local m1, m2, m3 = e1 + h1, e2 + h2, e3 + h3
        local m = math.max(0.01, math.sqrt(m1 * m1 + m2 * m2 + m3 * m3))
        want = math.max(0.01, want)
        m1, m2, m3, t1, t2, t3 = m1 / m, m2 / m, m3 / m, t1 / want, t2 / want, t3 / want
        rx, ry, rz, rw = m2 * t3 - m3 * t2, m3 * t1 - m1 * t3, m1 * t2 - m2 * t1, 1.0 + m1 * t1 + m2 * t2 + m3 * t3
        n = math.sqrt(rx * rx + ry * ry + rz * rz + rw * rw)
        if n < 0.2 then return end
        rx, ry, rz, rw = rx / n, ry / n, rz / n, rw / n
        ax, ay, az, aw = mul(rx, ry, rz, rw, ax, ay, az, aw)
        bx, by, bz, bw = mul(rx, ry, rz, rw, bx, by, bz, bw)
        u[1], u[2], u[3], u[4] = mul(-cx, -cy, -cz, cw, ax, ay, az, aw)
        w[1], w[2], w[3], w[4] = mul(-ax, -ay, -az, aw, bx, by, bz, bw)
    end

    -- the turns of all his bones for this picture. Called while the cape is worked out, so both go out together
    function f.write()
        local c, t, dt, mir = f.clip, f.time, f.dt or 0.0, f.mir
        local fade = math.exp(-PULL * dt)
        for _, name in ipairs(list) do
            local x, y, z, w = M_turn(c, name, t, mir)
            local o = off[name]
            if o.on then
                local jx, jy, jz = o.vx + PULL * o.x, o.vy + PULL * o.y, o.vz + PULL * o.z
                o.x, o.y, o.z = (o.x + jx * dt) * fade, (o.y + jy * dt) * fade, (o.z + jz * dt) * fade
                o.vx, o.vy, o.vz = (o.vx - PULL * jx * dt) * fade, (o.vy - PULL * jy * dt) * fade, (o.vz - PULL * jz * dt) * fade
                local a = math.sqrt(o.x * o.x + o.y * o.y + o.z * o.z)
                if a > 0.001 then
                    local k = math.sin(a * 0.5) / a
                    x, y, z, w = mul(o.x * k, o.y * k, o.z * k, math.cos(a * 0.5), x, y, z, w)
                elseif f.since > 0.2 then o.on = false end
            end
            local q, e = shown[name], before[name]
            e[1], e[2], e[3], e[4] = q[1], q[2], q[3], q[4]
            q[1], q[2], q[3], q[4] = x, y, z, w
        end
        local mx, my, raw = M_hips(c, t, mir)
        raw = raw + f.lift
        local j = f.up_v + PULL * f.up_off
        f.up_off, f.up_v = (f.up_off + j * dt) * fade, (f.up_v - PULL * j * dt) * fade
        local up = raw + f.up_off
        f.up_was, f.up = f.up or up, up
        if f.hand and f.phase == "strike" and f.ex * f.ex + f.ey * f.ey + f.ez * f.ez > 1e-5 then
            local ch, sh = math.cos(f.heading), math.sin(f.heading)
            stretch(f.limb, up, f.ex * ch + f.ey * sh, -f.ex * sh + f.ey * ch, f.ez)
        end
        -- his legs last: whatever happens above them, the feet stand where they stand
        local ch, sh, sq, cq = math.cos(f.heading), math.sin(f.heading), math.sin(f.heading * 0.5), math.cos(f.heading * 0.5)
        local flying = f.phase == "strike" and not f.hit
        for _, leg in pairs(LEG) do
            local x, y, z, qx, qy, qz, qw = recorded(c, t, mir, leg, raw)
            local e = smooth((f.since - leg.a) / (leg.b - leg.a))
            if flying and not leg.free or e < 1.0 then
                -- its next place: where the move has it once he has arrived. In the air it doesn't stand, it stays with him
                local a, h1, hx, hy = leg.from, f.h0 + f.turn, x, y
                local cx, cy, cz = f.tx, f.ty, f.z
                if leg.free or not flying then h1, cx, cy = f.heading, f.x, f.y
                else hx, hy = mx - f.home_x + x, my - f.home_y + y end
                local c1, s1 = math.cos(h1), math.sin(h1)
                local bx, by, bz = cx + hx * c1 - hy * s1, cy + hx * s1 + hy * c1, cz + z
                -- the foot turns the way he turns
                local rx, ry, rz, rw = mul(0.0, 0.0, -math.sin(f.h0 * 0.5), math.cos(f.h0 * 0.5), a[4], a[5], a[6], a[7])
                -- the same way round until it is there, even where the other way becomes the shorter one
                local s = leg.q
                if not s then s = { rx, ry, rz, rw }; leg.q = s end
                if qx * s[1] + qy * s[2] + qz * s[3] + qw * s[4] < 0.0 then qx, qy, qz, qw = -qx, -qy, -qz, -qw end
                s[1], s[2], s[3], s[4] = qx, qy, qz, qw
                rx, ry, rz, rw = arc(rx, ry, rz, rw, qx, qy, qz, qw, e)
                local far = math.sqrt((bx - a[1]) ^ 2 + (by - a[2]) ^ 2)
                local rise = leg.free and 0.0 or math.min(0.20, 0.03 + 0.16 * far) * clamp(far / 0.08, 0.0, 1.0) * 4.0 * e * (1.0 - e)
                local ax, ay, az = a[1], a[2], a[3]
                if leg.up > 0.0 then
                    ax, ay = ax + (f.x + leg.rx * ch - leg.ry * sh - ax) * leg.up, ay + (f.y + leg.rx * sh + leg.ry * ch - ay) * leg.up
                    az = az + (f.z + leg.rz - az) * leg.up
                end
                bx, by, bz = ax + (bx - ax) * e, ay + (by - ay) * e, az + (bz - az) * e + rise * (1.0 - leg.up)
                -- it leaves the ground heel first
                local tip = leg.free and 0.0 or math.min(0.6, 0.35 * far) * math.sin(math.pi * math.min(1.0, e * 1.3)) * 0.7
                if tip > 0.001 then rx, ry, rz, rw = mul(-math.sin(tip * 0.5), 0.0, 0.0, math.cos(tip * 0.5), rx, ry, rz, rw) end
                local yaw = (f.h0 + ((leg.free or not flying) and f.turned or f.turn) * e + f.turned * leg.up * (1.0 - e)) * 0.5
                rx, ry, rz, rw = mul(0.0, 0.0, math.sin(yaw), math.cos(yaw), rx, ry, rz, rw)
                bx, by = bx - f.x, by - f.y
                x, y, z = bx * ch + by * sh, -bx * sh + by * ch, bz - f.z
                qx, qy, qz, qw = mul(0.0, 0.0, -sq, cq, rx, ry, rz, rw)
            end
            if leg.side == f.limb and not f.hand and f.phase == "strike" then    -- the foot that kicks goes where it has to
                x, y, z = x + f.ex * ch + f.ey * sh, y - f.ex * sh + f.ey * ch, z + f.ez
            end
            x, y, z = solve(leg, up, x, y, z, qx, qy, qz, qw)
            local n = leg.now
            n[1], n[2], n[3] = f.x + x * ch - y * sh, f.y + x * sh + y * ch, f.z + z
            n[4], n[5], n[6], n[7] = mul(0.0, 0.0, sq, cq, qx, qy, qz, qw)
        end
        for _, name in ipairs(list) do
            local q, r = shown[name], f.rows[name].rot
            r.x, r.y, r.z, r.w = q[1], q[2], q[3], q[4]
        end
        -- the turn the game doesn't know of
        local yx, yw = math.sin(f.yaw * 0.5), math.cos(f.yaw * 0.5)
        for _, name in ipairs({ "skel_pelvis", "skel_spine_root" }) do
            local q, r = shown[name], f.rows[name].rot
            r.x, r.y, r.z, r.w = mul(0.0, 0.0, yx, yw, q[1], q[2], q[3], q[4])
        end
        root.pos.z = up
        local p = shown.skel_pelvis
        local lx, ly = vec(p[1], p[2], p[3], p[4], 0.0, 0.0, 1.0)                -- from hip to hip
        f.told_x, f.told_y = lx * ch - ly * sh, lx * sh + ly * ch
    end

    -- ===== the cape in a fight =====
    -- Three weights on strings hang from his shoulders: they stay behind when he shoots off, swing out in a spin, fall over him in a flip and
    -- come to rest after him. Gives back his shoulders and back as they are in this very picture, and how far each hem is from where it hangs
    local SPINE = { { "skel_spine0", 0.00275, -0.01158, 0.0 }, { "skel_spine1", 0.0594, 0.0, 0.0 }, { "skel_spine2", 0.06224, 0.0, 0.0 }, { "skel_spine3", 0.06776, 0.0, 0.0 },
        { "skel_spine4", 0.08058, 0.0, 0.0 }, { "skel_spine5", 0.09919, 0.0, 0.0 }, { "skel_spine6", 0.11101, 0.0, 0.0 } }
    function f.torso()
        local ch, sh = math.cos(f.heading), math.sin(f.heading)
        local q = shown.skel_spine_root
        local x, y, z, ax, ay, az, aw = 0.0, 0.0, f.up, q[1], q[2], q[3], q[4]
        local s1, s2, s3 = 0.0, 0.0, 0.0
        for i, b in ipairs(SPINE) do
            local ox, oy, oz = vec(ax, ay, az, aw, b[2], b[3], b[4])
            x, y, z = x + ox, y + oy, z + oz
            local r = shown[b[1]]
            ax, ay, az, aw = mul(ax, ay, az, aw, r[1], r[2], r[3], r[4])
            if i == 2 then s1, s2, s3 = x, y, z end
        end
        local function arm(name, side)
            local ox, oy, oz = vec(ax, ay, az, aw, -0.03846, 0.06299, side * 0.02348)
            local r = shown[name]
            local bx, by, bz, bw = mul(ax, ay, az, aw, r[1], r[2], r[3], r[4])
            local ux, uy, uz = vec(bx, by, bz, bw, 0.16611, 0.0, 0.0)
            return x + ox + ux, y + oy + uy, z + oz + uz
        end
        local lx, ly, lz = arm("skel_l_clavicle", 1.0)
        local rx, ry, rz = arm("skel_r_clavicle", -1.0)
        local function out(a, b, c) return f.x + a * ch - b * sh, f.y + a * sh + b * ch, f.z + c end
        local l1, l2, l3 = out(lx, ly, lz)
        local r1, r2, r3 = out(rx, ry, rz)
        local b1, b2, b3 = out(s1, s2, s3)
        return l1, l2, l3, r1, r2, r3, b1, b2, b3
    end
    local LONG = 1.16
    -- c: between the shoulders. X to his right, Y ahead, Z up along his back. was: how far each hem is out now (right, ahead, up; h: his heading)
    function f.hem(dt, c1, c2, c3, X1, X2, X3, Y1, Y2, Y3, Z1, Z2, Z3, was)
        local ch, sh = math.cos(f.heading), math.sin(f.heading)
        local fresh = not f.hems
        if fresh then f.hems = { {}, {}, {} } end
        local floor = (f.level or f.z - 1.0) + 0.03
        for i, p in ipairs(f.hems) do
            local s = i - 2
            local bx, by, bz = c1 + X1 * s * 0.30 - Y1 * 0.14 - Z1 * 1.12, c2 + X2 * s * 0.30 - Y2 * 0.14 - Z2 * 1.12, c3 + X3 * s * 0.30 - Y3 * 0.14 - Z3 * 1.12
            if fresh then
                local o = was[i]
                p.x, p.y, p.z = bx + o[1] * ch - o[2] * sh, by + o[1] * sh + o[2] * ch, bz + o[3]
                p.vx, p.vy, p.vz = f.vx * 0.8, f.vy * 0.8, 0.0
            end
            local ax, ay, az = c1 + X1 * s * 0.20 - Y1 * 0.08, c2 + X2 * s * 0.20 - Y2 * 0.08, c3 + X3 * s * 0.20 - Y3 * 0.08
            local n = math.max(1, math.ceil(dt / 0.009))
            local h = dt / n
            local a0, a1, a2 = p.ax or ax, p.ay or ay, p.az or az
            for k = 1, n do
                local g = k / n
                local tx, ty, tz = a0 + (ax - a0) * g, a1 + (ay - a1) * g, a2 + (az - a2) * g
                local drag = math.exp(-2.6 * h)
                p.vx, p.vy, p.vz = p.vx * drag, p.vy * drag, (p.vz - 8.5 * h) * drag
                -- the cloth has some will of its own: back to how it hangs
                p.vx, p.vy, p.vz = p.vx + (bx - p.x) * 16.0 * h, p.vy + (by - p.y) * 16.0 * h, p.vz + (bz - p.z) * 16.0 * h
                local x, y, z = p.x + p.vx * h, p.y + p.vy * h, p.z + p.vz * h
                local dx, dy, dz = x - tx, y - ty, z - tz
                local l = math.sqrt(dx * dx + dy * dy + dz * dz)
                if l > LONG then
                    local m = LONG / l
                    x, y, z = tx + dx * m, ty + dy * m, tz + dz * m
                end
                -- never through his back
                local ahead = (x - tx) * Y1 + (y - ty) * Y2 + (z - tz) * Y3
                if ahead > 0.02 then x, y, z = x - Y1 * (ahead - 0.02), y - Y2 * (ahead - 0.02), z - Y3 * (ahead - 0.02) end
                -- and the left side stays on the left, or the cloth turns inside out
                local out = s * ((x - tx) * X1 + (y - ty) * X2 + (z - tz) * X3)
                if s ~= 0 and out < -0.04 then
                    local m = s * (-0.04 - out)
                    x, y, z = x + X1 * m, y + X2 * m, z + X3 * m
                end
                if z < floor then z = floor end
                p.vx, p.vy, p.vz = (x - p.x) / h, (y - p.y) / h, (z - p.z) / h
                p.x, p.y, p.z = x, y, z
            end
            p.ax, p.ay, p.az = ax, ay, az
            local ox, oy, oz = p.x - bx, p.y - by, p.z - bz
            p[1], p[2], p[3] = ox * ch + oy * sh, -ox * sh + oy * ch, oz
        end
        return f.hems
    end

    -- ===== every frame. free: nothing else has him. calm: he stands or walks, he doesn't fall. Gives back true while a strike must not be cut off =====
    function f.step(ped, px, py, pz, dt, free, calm)
        f.now = f.now + dt
        if f.testing then f.testing = f.testing - dt; if f.testing <= 0.0 then tested(true) end end
        if f.lx then
            local k = math.min(1.0, 20.0 * dt)
            f.vx, f.vy = f.vx + (clamp((px - f.lx) / dt, -12.0, 12.0) - f.vx) * k, f.vy + (clamp((py - f.ly) / dt, -12.0, 12.0) - f.vy) * k
        end
        f.lx, f.ly = px, py
        f.last = math.max(0.0, f.last - dt)
        if f.last <= 0.0 and f.count > 0 then
            log(string.format("fight: over after %d hits", f.count))
            f.count, f.flown, f.fist = 0, 0, 0
        end
        tend(px, py, dt)
        fx.step(dt, f.near > 0)
        local held = vise.input.pad_is_down(S.PAD) == true
        local wants = held and not f.held or vise.input.just_pressed(S.KEY) == true
        f.held = held
        if not (f.on and f.phase == "strike" and not f.hit) then f.queue = math.max(0.0, f.queue - dt) end      -- a press never gets old before the strike has landed
        if wants then f.queue, f.press = f.on and S.BUFFER or 0.25, nil end
        if not free then
            if f.on then f.stop("something else has him") end
            return false
        end
        if f.checked ~= ped or f.no and f.now > (f.retry or 0.0) then f.no = nil end
        bones(ped)
        if f.no then
            if f.on then f.stop("his body can't be moved") end
            return false
        end
        look(ped, px, py, pz, dt)
        local p, way = choose(ped, px, py, pz, f.queue > 0.0 and f.press or nil)
        if not p and f.on and f.queue > 0.0 then p = choose(ped, px, py, pz, nil, true) end      -- the stick points at nobody: then the closest one
        if p and not f.hello then f.hello = true; d.say("Fight: press " .. S.PAD .. " near somebody"); log("fight: ready, " .. f.near .. " close by") end
        if wants and way then f.press = way end
        if (p or f.on) and first("buttons") then                                 -- X is his fist now, not the game's jump or punch
            hold(JUMP)
            for _, b in ipairs(HITS) do hold(b) end
            if f.on and (not f.out or f.ramp > 0.6) then for _, b in ipairs(WALK) do hold(b) end end
        end
        local cut = f.on and (f.phase == "guard" or f.out or f.hit and f.time >= f.clip.marks.hit + f.clip.marks.cut / S.NEXT)
        if f.queue > 0.0 and p and (f.on or calm) and (not f.on or cut) then begin(ped, px, py, pz, p) end
        if not f.on then return false end
        f.ped = ped
        d.protect(ped, dt)
        strike(ped, px, py, pz, dt)
        return f.on and f.phase == "strike" and not (f.hit and f.time >= f.clip.marks.hit + f.clip.marks.cut / S.NEXT)
    end
    function f.clear(ped)
        for h in pairs(f.shook) do pcall(vise.anim.pose.clear, h) end
        for h, v in pairs(f.down) do if v.fly and not v.fly.drop then limp(h, 14.0, 1) end end      -- in the middle of the last hit: he still goes down
        if f.testing then tested(false) end                                      -- nobody counts on from here, and it must not look like a crash
        fx.clear()
        f.flesh, f.probe = {}, nil
        f.shook, f.last, f.count, f.lx, f.own, f.hip_l = {}, 0.0, 0, nil, nil, nil
        f.stop("everything stops")
    end
    function f.unload() tested(false) end                                        -- closed on purpose, not by a crash
    return f
end

-- a turn as an arrow: its direction is the axis, its length the angle
function F.log(x, y, z, w)
    if w < 0.0 then x, y, z, w = -x, -y, -z, -w end
    local n = math.sqrt(x * x + y * y + z * z)
    if n < 1e-6 then return 0.0, 0.0, 0.0 end
    local k = 2.0 * math.atan2(n, w) / n
    return x * k, y * k, z * k
end

return F
