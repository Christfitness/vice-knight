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
    COUNTER_PAD = "Y",      -- somebody strikes back (the sign over him): press this, he slips the blow and strikes first. On the controller
    COUNTER_KEY = "T",      -- on the keyboard
    DODGE_PAD = "A",        -- the dodge: the button, and the key. Only while there is a fight, otherwise A is the game's own button as ever
    DODGE_KEY = "C",
    REACH = 3.6,            -- a fight starts with somebody this close in front of him (metres)
    CROOK = 8.0,            -- at a robber of a crime also the first strike goes this far, and all round him. 0 = like at anybody else (REACH)
    ROUND = 0.80,           -- a lamp post, a sign or a palm between him and a robber: he goes for him past it, so far to the side of it (metres). Only the first strike. 0 = not at that one, as before
    STEPS = 0.5,            -- the ground on the way to a robber: a curb or a step so high is fine, a gutter or a grate too if it is narrow. Only the first strike. 0 = as before (metres)
    TELLS = 1,              -- 1: "Something is in the way" on the screen when X can't get him to a robber. 0 = nothing
    CROWD = 1,              -- in a crime X is for the robbers and for whoever attacks him, never for passers-by; for 15 s after it only for somebody he faces within 2 m. 0 = as without a crime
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
    SOFT = 1.0,             -- the very first moment of that: an arm that has far to go sets off more softly, and a foot in the air doesn't stop dead. 0 = as before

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
    FIGHT_BACK = 1,         -- people he has hit strike back, one at a time. 2 = twice as often, 0.5 = half as often, 0 = nobody does, and no counter
    WARNING = 0.85,         -- from the sign to the blow it takes at least this long (seconds). Less than 0.75 is not possible
    COUNTER = 1.5,          -- a counter takes away this much more than the same strike. 0 = no counter, and the button stays the game's
    HARD = 1,               -- how hard they press: 0 = as it was before, one at a time and Y at any moment of the sign. 1 = the new normal: shorter pauses, now and then two
                            -- at once, and Y only counts from the flash of the sign on. 2 = harder still
    WINDOW = 0.55,          -- Y counts so long before the blow lands (seconds), with HARD = 1. Then the sign flashes up. Pressed sooner it is lost, and Y is dead for LOCK
    WINDOW_HARD = 0.38,     -- the same with HARD = 2
    LOCK = 0.35,            -- pressed too early: so long Y is dead, and the sign is grey (seconds). Pressed in that time it starts anew
    DODGE = 2.6,            -- the dodge: how far he gets with it (metres), 2.2 to 3. 0 = no dodge
    STAY = 0.12,            -- after a dodge he stands in his guard. Only if the stick is still held this long after it does he walk on (seconds). 0 = as before: he runs straight on
    -- ----- the takedown: X and Y together, both bodies in one move, and he is out (batman_fight_takedown.luau) -----
    TAKEDOWN = 1.0,         -- 0 = none
    TAKE_KEY = "Z",         -- on the keyboard
    TAKE_WEAK = 0.45,       -- on somebody who has this share of his strength left, or less
    TAKE_AFTER = 5,         -- or on anybody after so many hits in a row, and then again after as many. 0 = only on somebody who is weak
    TAKE_REACH = 2.6,       -- he has to be this near (metres)
    TAKE_CLOSER = 0.20,     -- the camera comes this share of the way closer. 0 = it doesn't
    TAKE_ASIDE = 36.0,      -- and swings round the two of them by so much, so that his cape doesn't hide them (degrees). 0 = it doesn't
    TAKE_SLOW = 0.60,       -- how fast the game goes for a blink when the last hit of it lands. 1 = no slower
    -- ----- the count on the screen, and slow motion on the last one -----
    COUNT = 1.0,            -- how many hits in a row, on the right of the screen: how big. 0 = none (where and in which colour: batman_fight_show.luau)
    SLOW = 0.35,            -- the hit that puts the last one of them down: the game goes this fast for a moment. 0 = never
    SLOW_FOR = 1.1,         -- for so long (seconds), then it comes back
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
local ENTER = 0xCEFD9220                                                         -- get into a car: the counter has the same button

-- d: what the main script lends: game, log, say, place, velocity, face, raycast, camera, stick, shake, between, protect, sound, clock, moves, air, impact
-- the menu is open (it says so every second): then A is not the dodge
local menu_open = nil
if vise.events and vise.events.on then
    pcall(vise.events.on, "batman:menu", function(p) menu_open = type(p) == "table" and p.open == true and vise.time.clock() or nil end)
end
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
    local got, sides = pcall(require, "batman_sides")                            -- who is a robber and who is a victim, while there is a crime
    if not got then sides = nil end
    local show = d.show and d.show.new(d, first) or nil                          -- what is written on the screen: the count, the sign over somebody who strikes
    f.show = show
    local slow = show and show.slow or nil                                       -- slow motion
    f.slow = slow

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
    local HIPS = { "skel_pelvis", "skel_spine_root" }
    -- his fingers, each with its other side, and all the rest
    local fingers, body_list = {}, {}
    for _, name in ipairs(list) do
        if string.find(name, "finger", 1, true) then fingers[name] = (string.gsub(name, "^skel_([lr])_", function(c) return c == "l" and "skel_r_" or "skel_l_" end)) else table.insert(body_list, name) end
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
                for i = #body_list, 1, -1 do if body_list[i] == name then table.remove(body_list, i) end end
                log("fight: no " .. name .. " on this character")
            end
        end
    end

    -- ===== who is there =====
    -- a name that isn't empty says nothing: for somebody who is gone the game still gives numbers, and all of them are 0
    local function alive(h) return vise.native.handle_valid(h) and game("ENTITY::DOES_ENTITY_EXIST", "h->b", h) ~= false end
    local function there(h) return vise.native.handle_valid(h) and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true) ~= true end
    -- is there a crime round here, with a robber who is still up (25 m)? Looked up four times a second. f.crooks: how many, f.crime: until when it counts as just over
    local function crime(px, py, pz, dt)
        if not sides or sides.n == 0 and not f.crooks then return end
        f.crook_look = (f.crook_look or 0.0) - dt
        if f.crook_look > 0.0 then return end
        f.crook_look = 0.25
        local n = 0
        for h, p in pairs(sides.all()) do
            if p.side == "foe" and not f.down[h] and alive(h) and there(h) then
                local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
                if x and (x - px) ^ 2 + (y - py) ^ 2 < 625.0 and math.abs(z - pz) < 8.0 then n = n + 1 end
            end
        end
        f.crooks = n > 0 and n or nil
        if n > 0 then f.crime = f.now + 15.0 end
    end
    -- somebody who has nothing to do with it, unless he goes for Batman himself or was hit already
    local wild = {}
    local function bystander(h, ped)
        local rec = f.hurt[h]
        if rec and rec.n > 0 then return false end
        local w = wild[h]
        if not w or w.till < f.now then
            if not w then for k, v in pairs(wild) do if v.till < f.now - 5.0 then wild[k] = nil end end; w = {}; wild[h] = w end
            w.till = f.now + 0.5
            w.yes = first("combat") and game("PED::IS_PED_IN_COMBAT", "h,h->b", h, ped) == true
        end
        return not w.yes
    end
    -- everybody around him, a few of them each frame: a full street never costs one long frame
    local scan, spare = nil, {}
    local function look(ped, px, py, pz, dt)
        f.look = f.look - dt
        if not scan then
            if f.look > 0.0 or not first("people") then return end
            f.look = f.last > 0.0 and 0.08 or 0.20
            local one = game("VISE::_POOL_FIND_NEAREST", "i32,f32,f32,f32,f32,h->h", 0, px, py, pz, (f.crooks and math.max(S.LEAP, S.CROOK) or S.LEAP) + 1.0, ped)      -- nobody there: one question, and that is it
            local count = one and vise.native.handle_valid(one) and game("VISE::_POOL_SNAPSHOT", "i32->i32", 0) or 0
            if count <= 0 then f.near = 0; return end
            scan = { i = 0, count = math.min(count, 400), n = 0 }
        end
        local r, last = (f.crooks and math.max(S.LEAP, S.CROOK) or S.LEAP) + 1.0, math.min(scan.count, scan.i + 48)
        for i = scan.i, last - 1 do
            local h = game("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, i)
            if h and h ~= ped and vise.native.handle_valid(h) then
                local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
                if x and (x - px) ^ 2 + (y - py) ^ 2 < r * r and math.abs(z - pz) < 1.6 and not f.down[h] and scan.n < 24 and not (sides and sides.of(h) == "victim")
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
            local reach, round_ = fighting and S.LEAP or S.REACH, wide
            if f.crooks and S.CROOK > 0.0 and sides.of(p.h) == "foe" then        -- a robber: from further away, and wherever he stands
                reach = math.max(reach, S.CROOK)
                if push <= 0.35 then round_ = 180.0 end
            elseif S.CROWD ~= 0 and (f.crooks or (f.crime or 0.0) > f.now) and l < reach and bystander(p.h, ped) then
                if f.crooks then reach = 0.0 else reach, round_ = math.min(reach, 2.0), math.min(round_, 30.0) end
            end
            if l < reach and not f.down[p.h] and not (f.shut and f.shut[p.h] and f.shut[p.h] > f.now) then
                local off = l > 0.05 and math.deg(math.acos(clamp((dx * ax + dy * ay) / l, -1.0, 1.0))) or 0.0
                if off <= round_ then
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
        if #gone > 0 and not f.told_gone then f.told_gone = true; log("fight: some people have no " .. string.sub(table.concat(gone, ", "), 1, 150) .. "; the rest of them is moved") end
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
    local stagger, come, plant, jerked                                           -- further down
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
        f.count, f.last, f.walked = f.count + 1, S.LASTS, nil
        f.struck = true
        f.tell("hit", p.h, f.count)
        local had = rec.hp
        hurt(ped, p.h, rec, f.worth, f.final)
        if S.BAR then
            local b = flesh(p.h)
            local _, _, top = nil, nil, nil
            if b.head then _, _, top = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", p.h, b.head) end
            fx.bar(p.h, had / S.HEALTH, rec.hp / S.HEALTH, clamp((top or z + 0.65) - z, 0.35, 0.95) + 0.34, f.final)
        end
        local power = how.power + (f.final and 0.3 or 0.0) + (f.counter and 0.2 or 0.0)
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
        if s.comes then                                                          -- he was about to strike back: that is over. His feet have further to go then
            local k = -0.5 * s.comes.face
            for side, o in pairs(s.comes.feet) do
                local n = s.legs[side]
                n[7], n[8], n[9], n[10] = mul(0.0, 0.0, math.sin(k), math.cos(k), o.q1, o.q2, o.q3, o.q4)
            end
        end
        s.wide, s.comes = s.comes and 0.24 or nil, nil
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
            f.tell("out", p.h, f.count)
            f.finish(ped, px, py, p.h, x, y, z)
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

    -- somebody is out: thrown that way, limp in the air, and kept down
    local function out(ped, h, dx, dy, x, y, z, power, up)
        local s = f.shook[h]
        if not s then
            s = { quats = {}, legs = { l = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 }, r = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 } } }
            f.shook[h] = s
            pcall(vise.anim.pose.clear, h)
        end
        s.w0, s.fade, s.free, s.told, s.flinch, s.own, s.comes, s.wide = s.w or 0.0, nil, nil, nil, nil, nil, nil, nil
        s.from = s.w0 > 0.3 and 0.0 or nil
        if s.from then for _, q in pairs(s.quats) do q[5], q[6], q[7], q[8] = q[1], q[2], q[3], q[4] end; s.up0 = s.up end
        s.time, s.clock, s.mir, s.turn = 0.0, 0.0, false, 1.0
        s.dx, s.dy, s.x, s.y, s.z, s.power, s.belly, s.face = dx, dy, x, y, z, power, false, true
        s.far, s.last = 1.1 * S.KNOCK, 0.30 + 0.28 * power
        local _, _, gz = d.raycast(h, x, y, z + 0.2, x, y, z - 1.8, 17)
        s.ground = gz or z - 1.0
        s.rest, s.dust, s.wall, s.level, s.moved = z - s.ground, false, false, nil, nil
        local reach = math.max(s.far, 2.4) + 0.35
        local wx, _, _, room = d.raycast(h, x, y, z + 0.25, x + dx * reach, y + dy * reach, z + 0.25, 19)
        s.room = wx and math.max(0.0, room - 0.33) or 99.0
        f.down[h] = { time = 0.0, renew = 9.0, look = 0.0, fly = { up = up or 0.8, kind = 0 } }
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
        if s.comes then plant(s, s.comes, mine, c, t, up)
        elseif step and body.root and mine.skel_l_thigh and mine.skel_r_thigh and mine.skel_l_calf and mine.skel_r_calf and mine.skel_l_foot and mine.skel_r_foot and mine.skel_pelvis then
            local e = s.from and smooth(s.from / (s.wide or 0.10)) or 1.0
            for side, leg in pairs(LEG) do
                local x, y, z, qx, qy, qz, qw = recorded(c, t, s.mir, leg, up.raw)
                local right, ahead, rise = step(side)                            -- how far this foot is still behind him, and how high
                local n = s.legs[side]
                x, y, z = x + right, y + ahead, z + rise
                if e < 1.0 then x, y, z = n[4] + (x - n[4]) * e, n[5] + (y - n[5]) * e, n[6] + (z - n[6]) * e end
                n[1], n[2], n[3] = x, y, z
                if s.wide and e < 1.0 then qx, qy, qz, qw = between(n[7], n[8], n[9], n[10], qx, qy, qz, qw, e) end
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
        s.ax, s.ay = ax, ay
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
        local hold = S.PAUSE * 1.3 * (v.bite or 1.0)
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
        if sides and sides.of(h) == "foe" and f.disarm then sides.hurt(h); f.disarm(h) end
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
            if not alive(h) then lose(h) elseif s.taken then s.taken(h, s, dt) elseif f.down[h] then elseif s.comes then come(h, s, dt) else stagger(h, s, dt) end
        end
        for h, s in pairs(f.down) do
            if sides and not s.said then s.said = true; sides.out(h); if sides.of(h) == "foe" and f.disarm then f.disarm(h) end end      -- the crime wants to know who is out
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
        if f.take and f.take.now then f.take.over("he goes on") end              -- the end of a takedown, cut off by the next thing
        for _, name in ipairs(list) do
            local o = off[name]
            o.on, o.done = false, nil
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
                o.big = S.SOFT > 0.0 and 0.72 * math.min(1.0, S.SOFT) * math.min(1.0, math.sqrt(ax * ax + ay * ay + az * az) / 1.8) or 0.0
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
            leg.kx = nil
            local low = from[3] - (f.level or pz - 1.0) > 0.145 and 0.8 or 0.0      -- only a little off the ground: that isn't standing either
            if again and math.max(leg.up, low) > 0.0 and leg.vx and S.SOFT > 0.0 then
                local vx, vy, vz = leg.vx - f.vx * leg.up, leg.vy - f.vy * leg.up, leg.vz
                local v = math.sqrt(vx * vx + vy * vy + vz * vz)
                local k = math.min(1.0, S.SOFT) * math.max(leg.up, low) * (v > 8.0 and 8.0 / v or 1.0)
                leg.kx, leg.ky, leg.kz = vx * k, vy * k, vz * k
            end
        end
        LEG.l.q, LEG.r.q, f.aside, f.left = nil, nil, nil, nil
        f.waits, f.safe = 0.0, false
        f.clip, f.mir, f.time, f.since, f.h0, f.turn, f.turned = c, mir, 0.0, 0.0, f.heading, 0.0, 0.0
        f.lift, f.ex, f.ey, f.ez, f.swung, f.touched, f.whoosh = 0.0, 0.0, 0.0, 0.0, false, false, false
        f.home_x, f.home_y = M_hips(c, 0.0, mir)
    end
    -- Most moves are in full swing in their first picture. What he starts with is the speed he has less the speed the move has there, or the arms would be
    -- off at that speed out of a standstill. rate: how fast the move runs at its beginning
    local function set_off(rate)
        if S.SOFT <= 0.0 then return end
        local c, mir, k = f.clip, f.mir, math.min(1.0, S.SOFT) * rate / 0.02
        for _, name in ipairs(list) do
            local o = off[name]
            if o.on and c.bones[name] then
                local x, y, z, w = M_turn(c, name, 0.0, mir)
                local a, b, d1, e = M_turn(c, name, 0.02, mir)
                local vx, vy, vz = F.log(mul(a, b, d1, e, -x, -y, -z, w))
                o.vx, o.vy, o.vz = o.vx - vx * k, o.vy - vy * k, o.vz - vz * k
                local v = math.sqrt(o.vx * o.vx + o.vy * o.vy + o.vz * o.vz)
                if v > 14.0 then o.vx, o.vy, o.vz = o.vx * 14.0 / v, o.vy * 14.0 / v, o.vz * 14.0 / v end
            end
        end
        local _, _, u0 = M_hips(c, 0.0, mir)
        local _, _, u1 = M_hips(c, 0.02, mir)
        f.up_v = f.up_v - (u1 - u0) * k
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
    -- after a blow he has slipped: always a heavy one
    local REPLY = { "cross", "spin_kick", "cross", "crescent" }
    local function reply(l)
        for _ = 1, #REPLY do
            f.replied = (f.replied or 0) % #REPLY + 1
            local move = REPLY[f.replied]
            if l >= F.map[move].from then f.fist = 0; return move end
        end
        return "cross"
    end
    local function not_him(h)                                                    -- for half a second
        f.shut = f.shut or {}
        for k, till in pairs(f.shut) do if till < f.now then f.shut[k] = nil end end
        f.shut[h] = f.now + 0.5
        return false
    end
    -- Something thin in the way, far metres from him: is there room past it, close by on one side? As wide as he is, at his hips and at his chest.
    -- It gives the place from which the straight line to them would go past it, how far it is until he is beside it, and the side
    local function past(ped, px, py, pz, p, ux, uy, l, far)
        if far < 0.6 or l - far < 1.1 then return nil end                        -- it touches him already, or them
        local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0
        local side = -math.sin(h) * uy - math.cos(h) * ux > 0.0 and -1.0 or 1.0      -- first the side he looks to. 1 = left
        local zm = pz + (p.z - pz) * far / l
        for _, wide in ipairs({ S.ROUND, S.ROUND * 0.7, S.ROUND + 0.35 }) do      -- with room for his arms, else a tighter gap, else round something thicker
            for _, k in ipairs({ side, -side }) do
                local x, y = px + ux * far - uy * k * wide, py + uy * far + ux * k * wide
                local e = 0.5 / math.max(0.6, math.sqrt((p.x - x) ^ 2 + (p.y - y) ^ 2))      -- the last half metre is where they stand
                local ex, ey = p.x + (x - p.x) * e, p.y + (y - p.y) * e
                local function clear(off, up)
                    local ox, oy = -uy * off, ux * off
                    return not d.raycast(ped, px + ox, py + oy, pz + up, x + ox, y + oy, zm + up, 19) and not d.raycast(ped, x + ox, y + oy, zm + up, ex + ox, ey + oy, p.z + up, 19)
                end
                local free = clear(0.0, -0.35)
                for i = -3, 3 do free = free and clear(0.09 * i, 0.3) end        -- closer together than a post is wide: nothing slips through between two of them
                if free then
                    local _, _, g0 = d.raycast(ped, px, py, pz + 0.3, px, py, pz - 2.2, 17)
                    local _, _, g1 = d.raycast(ped, x, y, zm + 0.6, x, y, zm - 2.4, 17)
                    if g1 and (not g0 or math.abs(g1 - g0) < 0.6) then
                        local vx, vy, there_ = p.x - x, p.y - y, math.sqrt(far * far + wide * wide)
                        local n = math.sqrt(vx * vx + vy * vy)
                        return p.x - vx / n * (n + there_), p.y - vy / n * (n + there_), there_, k
                    end
                end
            end
        end
        return nil
    end
    -- The ground on the way to a robber, looked at every half metre. at(s): the place s metres on. A step up or down is fine, and a place without
    -- ground too if it is over right away: a gutter, a grate. Not a hole, not an edge. True and how much higher they stand, or false and what is wrong
    local function walkable(ped, pz, tz, at, l, g)
        local n, was, gap = math.max(1, math.ceil((l - 1.0) / 0.5)), g, false
        local function ground(s)
            local x, y = at(s)
            local top = pz + (tz - pz) * s / l
            local _, _, z = d.raycast(ped, x, y, top + 0.6, x, y, top - 2.4, 17)
            return z, z ~= nil and math.abs(z - was) <= S.STEPS
        end
        for i = 1, n do
            local s = (l - 1.0) * i / n
            local z, fine = ground(s)
            if fine then was, gap = z, false
            else
                local _, before = ground(s - 0.25)
                local _, after = ground(s + 0.25)
                if gap or not (before or after) or i == n and not (before and after) or z and z > was then return false, string.format("%s, %.1f m on", z and string.format("%+.1f m", z - was) or "none", s) end
                gap = true
            end
        end
        if math.abs(was - g) > 1.55 then return false, string.format("%+.1f m in all", was - g) end
        return true, was - g
    end
    local function begin(ped, px, py, pz, p, counter)                            -- counter: somebody struck at him, and he was faster
        -- the list can be older than a throw: he is gone by now, or a batarang has put him on the ground
        if not alive(p.h) or f.loose[p.h] or game("PED::IS_PED_RAGDOLL", "h->b", p.h) == true then return not_him(p.h) end
        local x, y = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p.h, true)     -- where they are now, not where they were at the last look around
        if x then p.x, p.y = x, y end
        local dx, dy = p.x - px, p.y - py
        local l = math.sqrt(dx * dx + dy * dy)
        local rec = left(p.h)
        -- something in between, a car too, or no ground there: then not this one
        local limit = nil
        local crook = not f.on and not counter and f.crooks and S.CROOK > 0.0 and sides.of(p.h) == "foe"      -- the first strike at a robber
        local fx_, fy_, bend, rise = px, py, nil, nil
        if l > 1.4 then
            local shut, why = false, "something is in between"
            local hx, _, _, reach = d.raycast(ped, px, py, pz + 0.3, p.x, p.y, p.z + 0.3, 19)
            if hx then limit = math.max(0.0, reach - 0.6); shut = l - 1.2 - limit > 0.6 end
            if shut and crook and S.ROUND > 0.0 then
                local sx, sy, till, side = past(ped, px, py, pz, p, dx / l, dy / l, l, reach + 0.12)
                if sx then
                    shut, limit, fx_, fy_, bend = false, nil, sx, sy, { px - sx, py - sy, till }
                    f.rounds = (f.rounds or 0) + 1
                    if f.rounds <= 20 then log(string.format("fight: something thin %.1f m away, he goes past it on the %s", reach, side > 0.0 and "left" or "right")) end
                end
            end
            if not shut and not bend and d.raycast(ped, px, py, pz - 0.35, p.x, p.y, p.z - 0.35, 2) ~= nil then shut, why = true, "a car is in between" end      -- its bonnet
            local _, _, gz = d.raycast(ped, px, py, pz + 0.3, px, py, pz - 2.2, 17)
            for i = 1, l > 2.6 and 2 or 1 do
                local k = (i == 1 and l - 1.0 or (l - 1.0) * 0.5) / l
                local _, _, z = d.raycast(ped, px + dx * k, py + dy * k, pz + 0.6, px + dx * k, py + dy * k, pz - 2.4, 17)
                if not shut and (not z or gz and math.abs(z - gz) > 1.2) then
                    shut, why = true, "the ground isn't the same there"
                    if crook and S.STEPS > 0.0 and gz then                       -- a curb, a gutter? Then he goes, and otherwise it says what it is
                        local ax, ay = p.x - fx_, p.y - fy_
                        local far = math.sqrt(ax * ax + ay * ay)
                        local fine, what = walkable(ped, pz, p.z, function(s)
                            if bend and s < bend[3] then local q = 1.0 - s / bend[3]; return fx_ + ax * s / far + bend[1] * q, fy_ + ay * s / far + bend[2] * q end
                            return fx_ + ax * s / far, fy_ + ay * s / far
                        end, far, gz)
                        if fine then
                            shut, rise = false, what
                            f.steps = (f.steps or 0) + 1
                            if f.steps <= 20 then log(string.format("fight: a step or a gutter on the way, he goes all the same (%s in the middle or at the end, %+.1f m in all)", z and string.format("%+.1f m", z - gz) or "no ground", what)) end
                        else why = why .. " (" .. tostring(what) .. ")" end
                        break
                    end
                end
            end
            if shut then
                f.shuts = (f.shuts or 0) + 1
                if f.shuts <= 20 then log(string.format("fight: not at that one, %.1f m away: %s", l, why)) end
                if crook then f.barred = true end
                return not_him(p.h)
            end
        end
        if bend then                                                             -- from here on as if he had set off from there; strike() brings him over to that line
            dx, dy = p.x - fx_, p.y - fy_
            l = math.sqrt(dx * dx + dy * dy)
        end
        f.bend, f.barred, f.gap = bend, nil, rise and 0.0 or nil
        -- the strike that takes the last of what he has left is the knock-out, and that is another choice of moves
        local flown, fist, closed = f.flown, f.fist, f.closed
        local move = F.play and F.play(l, false) or counter and l < 2.0 and reply(l) or pick(l, false)
        local more = counter and math.max(1.0, S.COUNTER) or 1.0
        local unseen = f.blind and f.blind(p.h, p.x, p.y, p.z) and true or false        -- he stands in smoke and never sees it coming: one strike is enough
        local final = unseen or rec.hp - worth(move) * more <= 0.08 * S.HEALTH          -- a last crumb of it doesn't keep anybody on his feet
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
        f.ground, f.edge, f.told_at, f.late = f.level + (rise or 0.0) * 0.5, nil, nil, 0
        play(ped, c, mir, again, px, py, pz)
        f.older, f.move, f.final, f.limit, f.phase, f.worth = f.move, move, final, limit, "strike", worth(move) * more
        f.counter = counter
        if unseen then log("fight: he strikes out of the smoke, that one didn't see him") end
        if f.foe and f.foe.h == p.h then f.foe.struck = f.foe.struck or "he is struck first" end      -- he stops what he was about to do
        if f.second and f.second.h == p.h then f.second.struck = f.second.struck or "he is struck first" end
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
        if again then set_off(mk.hit * f.ta / f.lands) end
        local function when(part)                                                -- and when it gets to that part of it
            local lo, hi = 0.0, 1.0
            for _ = 1, 14 do local m = (lo + hi) * 0.5; if f.ta * m + (1.0 - f.ta) * m ^ f.tk < part then lo = m else hi = m end end
            return hi
        end
        f.x0, f.y0 = fx_, fy_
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
        f.on, f.bite = true, nil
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
        for _, leg in pairs(LEG) do if leg.kx then leg.a = leg.a * 0.15 end end      -- one that is up comes down at once
        if S.SOFT > 0.0 then f.since = f.dt or 0.0 end                           -- this frame counts already, or his feet would stand still for one
        f.phase, f.hold = "guard", 0.0
    end

    -- over, whatever he is in the middle of
    function f.stop(why)
        if f.on and f.phase == "strike" and not f.hit then log(string.format("fight: %d. %s stopped after %.2f of %.2f s: %s", f.number, f.move, f.real, f.lands, why or "?")) end
        if f.on then log(string.format("fight: moved in %d frames, never more than %.2f m behind", f.put or 0, f.lag or 0.0)); f.lag, f.put, f.own = nil, nil, nil end
        if f.on and f.odd then log(string.format("fight: turned the wrong way in %d frames, the worst by %.0f degrees, his own heading jumped by %.0f", f.odd, f.odd_most, f.odd_own)); f.odd = nil end
        if f.on and f.phase == "take" and f.take then f.take.over(why or "something else") end
        if f.on and f.ped and vise.native.handle_valid(f.ped) then
            if math.abs(f.yaw) > 0.05 and not (f.aside and f.aside ~= 0.0) then  -- he goes on the way he looks, and nothing counts that turn twice
                d.face(f.ped, f.heading)
                for _, name in ipairs({ "skel_pelvis", "skel_spine_root" }) do
                    local q, a = shown[name], f.rows[name].rot
                    a.x, a.y, a.z, a.w = q[1], q[2], q[3], q[4]
                end
            end
            if (f.phase == "strike" or f.phase == "dodge" or f.phase == "take") and not f.hit then d.velocity(f.ped, 0.0, 0.0, 0.0) end      -- and the speed of a cut-off leap stays behind
        end
        f.aside, f.left, f.safe, f.dodge.run, f.dodge.spot, f.dodge.walked = nil, nil, false, nil, nil, nil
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
        f.looks = (f.looks or 0) + 1
        if f.looks % 3 ~= 0 then return end                                      -- every third frame is enough for that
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
            f.time = math.min(c.seconds, f.time + dt * mk.post * S.SPEED * S.RECOVER * (0.06 + 0.94 * smooth((f.after - (f.struck and S.PAUSE * (f.final and 1.7 or 1.0) * (f.bite or 1.0) or 0.0)) / 0.06)))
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
            if f.dodge.spot and not f.out and f.phase == "guard" and f.rest_here(ped, px, py, pz, dt) then return end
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
        if f.bend and u < 1.0 then                                               -- past a lamp post: from where he stood over to the line beside it, and from there straight at them
            local b = f.bend
            local q = s / clamp(b[3] / math.max(0.1, f.way), 0.05, 0.80)         -- 1 = beside it. The two straight pieces that were looked at, and only the corner is round
            local k = q < 0.8 and 1.0 - q or q < 1.2 and (1.2 - q) ^ 2 / 0.8 or 0.0
            x, y = x + b[1] * k, y + b[2] * k
        end
        if f.edge then x, y = f.edge[1], f.edge[2]
        else
            local _, _, gz = d.raycast(ped, x, y, f.level + 1.35, x, y, f.level - 1.6, 17)
            local step = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
            if f.gap and not f.hit and (not gz or gz < f.level - S.STEPS) and f.gap < 0.9 then f.gap = f.gap + step      -- over the gutter that was looked at before
            elseif not gz or math.abs(gz - f.ground) > 1.3 then f.edge = { px, py }; x, y = px, py      -- over an edge or up a wall: stay on this side of it
            else f.gap, f.level = f.gap and 0.0, f.level + (gz - f.level) * (1.0 - math.exp(-16.0 * dt)) end             -- a kerb is a slope to him, not a jump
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
        local fade, soft = math.exp(-PULL * dt), f.since < 0.22 and math.exp(-f.since / 0.05) or 0.0
        for _, name in ipairs(list) do
            local o = off[name]
            if o.done == c and o.mir == mir then continue end                    -- a finger that is where it stays in this move
            local x, y, z, w = M_turn(c, name, t, mir)
            if o.on then
                local P, fade = PULL, fade
                if soft > 0.0 and o.big and o.big > 0.02 then P = PULL * (1.0 - o.big * soft); fade = math.exp(-P * dt) end
                local jx, jy, jz = o.vx + P * o.x, o.vy + P * o.y, o.vz + P * o.z
                o.x, o.y, o.z = (o.x + jx * dt) * fade, (o.y + jy * dt) * fade, (o.z + jz * dt) * fade
                o.vx, o.vy, o.vz = (o.vx - P * jx * dt) * fade, (o.vy - P * jy * dt) * fade, (o.vz - P * jz * dt) * fade
                local a = math.sqrt(o.x * o.x + o.y * o.y + o.z * o.z)
                if a > 0.001 then
                    local k = math.sin(a * 0.5) / a
                    x, y, z, w = mul(o.x * k, o.y * k, o.z * k, math.cos(a * 0.5), x, y, z, w)
                elseif f.since > 0.2 then o.on = false end
            end
            local q, e = shown[name], before[name]
            e[1], e[2], e[3], e[4] = q[1], q[2], q[3], q[4]
            q[1], q[2], q[3], q[4] = x, y, z, w
            if fingers[name] then
                local a = f.rows[name].rot
                a.x, a.y, a.z, a.w = x, y, z, w
                if not o.on and not c.bones[mir and fingers[name] or name] then
                    if e[1] == x and e[2] == y and e[3] == z then o.done, o.mir = c, mir end
                end
            end
        end
        local mx, my, raw = M_hips(c, t, mir)
        raw = raw + f.lift
        local P = soft > 0.0 and S.SOFT > 0.0 and PULL * (1.0 - 0.6 * math.min(1.0, S.SOFT) * soft) or PULL
        local j = f.up_v + P * f.up_off
        if P ~= PULL then fade = math.exp(-P * dt) end
        f.up_off, f.up_v = (f.up_off + j * dt) * fade, (f.up_v - P * j * dt) * fade
        local up = raw + f.up_off
        f.up_was, f.up = f.up or up, up
        if f.hand and f.phase == "strike" and f.ex * f.ex + f.ey * f.ey + f.ez * f.ez > 1e-5 then
            local ch, sh = math.cos(f.heading), math.sin(f.heading)
            stretch(f.limb, up, f.ex * ch + f.ey * sh, -f.ex * sh + f.ey * ch, f.ez)
        end
        if f.phase == "take" and f.take and f.take.now and math.abs(f.take.lift or 0.0) > 0.01 and (f.take.hold or 0.0) > 0.01 then      -- the other one stands higher or lower
            local z = f.take.lift * f.take.hold
            stretch("l", up, 0.0, 0.0, z)
            stretch("r", up, 0.0, 0.0, z)
        end
        if f.phase == "hurt" then jerked() end
        -- his legs last: whatever happens above them, the feet stand where they stand
        local ch, sh, sq, cq = math.cos(f.heading), math.sin(f.heading), math.sin(f.heading * 0.5), math.cos(f.heading * 0.5)
        local flying = f.phase == "strike" and not f.hit
        for _, leg in pairs(LEG) do
            local x, y, z, qx, qy, qz, qw = recorded(c, t, mir, leg, raw)
            local e = smooth((f.since - leg.a) / (leg.b - leg.a))
            local v = (f.phase == "dodge" or f.phase == "take") and leg.on and f.dodge or nil
            if v then                                                            -- it comes down where he will stand, even if he isn't quite there yet
                local m = smooth((f.since - leg.on + 0.12) / 0.12)
                x, y = x + (v.rx * ch + v.ry * sh) * m, y + (-v.rx * sh + v.ry * ch) * m
            end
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
                if v and f.phase == "dodge" and leg.up <= 0.0 and leg.a > 0.0 then      -- he pushes off: the heel comes up, the toes stay
                    local m = smooth(f.since / (leg.a + 0.04))
                    az = az + 0.09 * m
                    m = 0.35 * m * (1.0 - e)
                    rx, ry, rz, rw = mul(-math.sin(m), 0.0, 0.0, math.cos(m), rx, ry, rz, rw)
                end
                if leg.up > 0.0 then
                    ax, ay = ax + (f.x + leg.rx * ch - leg.ry * sh - ax) * leg.up, ay + (f.y + leg.rx * sh + leg.ry * ch - ay) * leg.up
                    az = az + (f.z + leg.rz - az) * leg.up
                end
                if leg.kx and f.since < 0.16 then
                    local go = f.since * (1.0 - f.since / 0.16) ^ 2
                    ax, ay, az = ax + leg.kx * go, ay + leg.ky * go, math.max(math.min(az, f.z - 0.90), az + leg.kz * go)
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
            local tx, ty, tz = x, y, z
            x, y, z = solve(leg, up, x, y, z, qx, qy, qz, qw)
            if v and e < 0.9 then                                                -- further than his leg is long: from there on it comes along
                local k = 1.0 / (1.0 - e)
                tx, ty, tz = (x - tx) * k, (y - ty) * k, (z - tz) * k
                if tx * tx + ty * ty + tz * tz > 0.0009 then
                    local a = leg.from
                    a[1], a[2], a[3] = a[1] + tx * ch - ty * sh, a[2] + tx * sh + ty * ch, a[3] + tz
                end
            end
            local n = leg.now
            local ox, oy, oz = n[1], n[2], n[3]
            n[1], n[2], n[3] = f.x + x * ch - y * sh, f.y + x * sh + y * ch, f.z + z
            if dt > 0.0 then leg.vx, leg.vy, leg.vz = (n[1] - ox) / dt, (n[2] - oy) / dt, (n[3] - oz) / dt end
            n[4], n[5], n[6], n[7] = mul(0.0, 0.0, sq, cq, qx, qy, qz, qw)
        end
        for _, name in ipairs(body_list) do
            local q, r = shown[name], f.rows[name].rot
            r.x, r.y, r.z, r.w = q[1], q[2], q[3], q[4]
        end
        -- the turn the game doesn't know of
        local yx, yw = math.sin(f.yaw * 0.5), math.cos(f.yaw * 0.5)
        for _, name in ipairs(HIPS) do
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
        local low = f.phase == "dodge"                                           -- in a dodge it stays low, like him: heavier, and never for long over his shoulders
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
                local drag = math.exp((low and -4.0 or -2.6) * h)
                p.vx, p.vy, p.vz = p.vx * drag, p.vy * drag, (p.vz - (low and (p.z > tz - 0.25 and 24.0 or 14.0) or 8.5) * h) * drag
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

    -- ===== people who strike back, and the counter =====
    -- As in the model, one after the other: somebody he has hit and who stands again puts his fists up (the sign over him), comes at him and strikes.
    -- He is moved like somebody who is hit (slide, pose_of), in the model's own run and punch. A foot stands where it stands, and gets to its next
    -- place in one step. All of it is in f.shook[h].comes: what ends a stagger ends this too, and a hit in the middle of it goes on from his pose
    local BLOWS, TOP = { "cross", "straight" }, 5.0                              -- metres per second, at the most
    local dice = math.floor((d.clock() or 0.0) * 1000.0) % 99991 + 7             -- a dice of its own: which moves Batman picks has nothing to do with it
    local function chance() dice = dice * 16807 % 2147483647; return dice / 2147483647 end
    local function strikes() return f.on and (f.phase == "strike" or f.phase == "slip" or f.phase == "take") end

    -- his feet in the next part of it. mine: the pose they belong to
    plant = function(s, a, mine, c, t, up)
        local ch, sh, k = math.cos(a.face), math.sin(a.face), a.face * 0.5
        local cg, sg = math.cos(a.gh), math.sin(a.gh)
        for side, leg in pairs(LEG) do
            local o = a.feet[side]
            local x, y, z, qx, qy, qz, qw = recorded(c, t, s.mir, leg, up.raw)
            if a.phase == "run" then                                             -- they go with the run, from where they were when it began
                local e = smooth(a.ft / 0.12)
                if e < 1.0 then
                    x, y, z = o.rx + (x - o.rx) * e, o.ry + (y - o.ry) * e, o.rz + (z - o.rz) * e
                    local bx, by, bz, bw = mul(0.0, 0.0, -math.sin(o.h * 0.5), math.cos(o.h * 0.5), o.f1, o.f2, o.f3, o.f4)
                    qx, qy, qz, qw = between(bx, by, bz, bw, qx, qy, qz, qw, e)
                end
            else
                local e = smooth((a.ft - o.a) / (o.b - o.a))
                if a.home then x, y, qx, qy, qz, qw = o.sx, o.sy, o.s1, o.s2, o.s3, o.s4 end      -- he is through with it: his feet get back under him, as he stood before
                local tx, ty = a.gx + (a.hipx + x) * cg - (a.hipy + y) * sg, a.gy + (a.hipx + x) * sg + (a.hipy + y) * cg
                if e < 1.0 then
                    local ax, ay = o.fx, o.fy
                    if o.up > 0.0 then                                           -- up in the air it isn't left behind, it goes with him
                        ax, ay = ax + (a.x + o.rx * ch - o.ry * sh - ax) * o.up, ay + (a.y + o.rx * sh + o.ry * ch - ay) * o.up
                    end
                    local far = math.sqrt((tx - ax) ^ 2 + (ty - ay) ^ 2)
                    local rise = math.min(0.16, 0.05 + 0.18 * far) * clamp(far / 0.10, 0.0, 1.0) * 4.0 * e * (1.0 - e) * (1.0 - o.up)
                    tx, ty, z = ax + (tx - ax) * e, ay + (ty - ay) * e, o.rz + (z - o.rz) * e + rise
                    local bx, by, bz, bw = mul(0.0, 0.0, -math.sin(k), math.cos(k), o.f1, o.f2, o.f3, o.f4)
                    qx, qy, qz, qw = between(bx, by, bz, bw, qx, qy, qz, qw, e)
                end
                tx, ty = tx - a.x, ty - a.y
                x, y = tx * ch + ty * sh, -tx * sh + ty * ch
            end
            local n = s.legs[side]
            n[1], n[2], n[3] = solve(leg, up.now, x, y, z, qx, qy, qz, qw, mine)
            o.x, o.y, o.z = n[1], n[2], n[3]
            o.q1, o.q2, o.q3, o.q4 = mul(0.0, 0.0, math.sin(k), math.cos(k), qx, qy, qz, qw)
        end
    end
    -- into the next part, from the pose he is in
    local steps
    local function part(s, a, phase, clip, fade)
        if a.sent then
            for _, q in pairs(s.quats) do q[5], q[6], q[7], q[8] = q[1], q[2], q[3], q[4] end
            s.from, s.fade, s.up0 = 0.0, fade or 0.12, s.up
        end
        a.phase, a.t, a.ft, a.clip, a.ct = phase, 0.0, 0.0, clip, 0.0
        a.x0, a.y0, a.gx, a.gy, a.gh, a.hipx, a.hipy = a.x, a.y, a.x, a.y, a.face, 0.0, 0.0
        local ch, sh = math.cos(a.face), math.sin(a.face)
        for _, o in pairs(a.feet) do
            o.rx, o.ry, o.rz, o.h = o.x, o.y, o.z, a.face
            o.fx, o.fy = a.x + o.x * ch - o.y * sh, a.y + o.x * sh + o.y * ch
            o.f1, o.f2, o.f3, o.f4 = o.q1, o.q2, o.q3, o.q4
            o.up = clamp((o.z + 0.90 - 0.08) / 0.15, 0.0, 1.0)
        end
        a.home = phase == "away" or phase == "back"
        if a.home then steps(s, a, false, 0.0, 0.16, 0.12, 0.28) end
    end
    -- which foot goes first, and when each of them goes and is there
    steps = function(s, a, rear, a1, b1, a2, b2)
        for side, o in pairs(a.feet) do
            local back = (side == "r") ~= (s.mir == true)                        -- with his fists up the right one stands behind, mirrored the left one
            if back == rear then o.a, o.b = a1, b1 else o.a, o.b = a2, b2 end
            if o.up > 0.0 then o.a = o.a * (1.0 - o.up) end
        end
    end
    local function warned() return clamp(S.WARNING, 0.75, 1.6) end
    -- the pause until the next one comes
    local function pause()
        local a, b = 0.6, 1.0
        if S.HARD >= 2 then a, b = 0.20, 0.45 elseif S.HARD >= 1 then a, b = 0.38, 0.62 end
        return (a + b * chance()) / math.max(0.1, S.FIGHT_BACK)
    end
    -- the time for the counter: is it now? a.left: seconds until his blow lands. The game's own punches are over before anybody could time them
    local function now_for(a) return S.HARD < 1 or a.own or (a.left or 9.0) <= clamp(S.HARD >= 2 and S.WINDOW_HARD or S.WINDOW, 0.25, 1.0) end
    -- what came of it: one line for each
    local function over(a, what)
        if not a.threat then return end
        a.threat = false
        f.foe_wait = pause()
        if a.own and (f.brawls or 0) > 20 then return end
        log(string.format("fight: strikes back %d., from %.1f m, %.2f s after the sign: %s%s", a.n, a.dist, a.time, what, (a.lag or 0.0) > 0.35 and string.format(" (%.1f m behind on the way)", a.lag) or ""))
    end
    -- two come at once: their blows stay half a second apart, or nobody could answer both
    local function crowded(a)
        if f.got_at and f.now - f.got_at < 0.75 then return true end             -- he has just been hit: a moment to breathe
        for i = 1, 2 do
            local o = i == 1 and f.foe or f.second
            if o and o ~= a and o.threat and o.phase == "blow" and (o.left or 0.0) > -0.14 then return true end
        end
        return false
    end
    -- on his next place. false: a wall, an edge, or the game has him somewhere else
    local function go(h, s, a, x, y, dt)
        local ox, oy = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if not ox or (ox - a.x) ^ 2 + (oy - a.y) ^ 2 > 0.42 then s.moved = false; return false end      -- pushed or taken away: he isn't pulled back
        local dx, dy = x - a.x, y - a.y
        local l = math.sqrt(dx * dx + dy * dy)
        if l > 6.2 * dt then                                                     -- no faster than somebody can lunge. What is missing comes in the next frames
            dx, dy = dx * 6.2 * dt / l, dy * 6.2 * dt / l
            x, y, l = a.x + dx, a.y + dy, 6.2 * dt
        end
        if l > 0.004 then
            local k = (l + 0.30) / l
            if d.raycast(h, a.x, a.y, s.z + 0.2, a.x + dx * k, a.y + dy * k, s.z + 0.2, 19) then return false end
            dx, dy = dx / l, dy / l
        else dx, dy = 0.0, 0.0 end
        s.x, s.y, s.dx, s.dy = a.x, a.y, dx, dy
        if s.moved == false or not slide(h, s, l, 0.0) then return false end
        if s.ax then a.lag = math.max(a.lag or 0.0, math.sqrt((s.ax - a.x) ^ 2 + (s.ay - a.y) ^ 2)) end
        a.x, a.y, s.ground, s.z = x, y, s.level, s.level + s.rest
        return true
    end
    local function turned(h, a, want, much)
        a.face = wrap(a.face + clamp(wrap(want - a.face), -much, much))
        if f.loose[h] then return end
        d.face(h, a.face)
        if first("turn") then game("PED::SET_PED_DESIRED_HEADING", "h,f32->", h, a.face) end
    end

    -- somebody got him: his head goes the way the blow goes, he gives way half a step, and is himself again
    local function shared(ped, px, py, pz, again)                                -- where he stands and looks, as a strike starts it
        if not again then f.heading = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0; f.yaw = 0.0 end
        if not (f.on and f.level) then
            local _, _, gz = d.raycast(ped, px, py, pz + 0.3, px, py, pz - 2.2, 17)
            f.level = gz or pz - 1.0
            f.rest = clamp(pz - f.level - 1.0, -0.03, 0.05)
        end
        f.ground, f.edge, f.told_at, f.late, f.own = f.level, nil, nil, 0, nil
    end
    local function short(phase, takes, tx, ty)                                   -- the rest of it, for the two short ones that are no strike
        f.phase, f.hold, f.hit, f.out, f.struck, f.hand, f.takes, f.tx, f.ty = phase, 0.0, false, nil, false, nil, takes, tx, ty
        f.x0, f.y0 = f.px, f.py
        f.real, f.lands = f.real or 0.0, f.lands or 1.0                          -- (the guard after it asks for them, and there may not have been a strike yet)
        if not f.on then f.w, f.ramp = 0.0, 0.0 end
        f.on = true
    end
    local function take(a, dx, dy)
        local ped, px, py, pz = f.him, f.px, f.py, f.pz
        local again = f.on and f.w > 0.05
        shared(ped, px, py, pz, again)
        local ch, sh = math.cos(f.heading), math.sin(f.heading)
        local right, ahead = dx * ch + dy * sh, -dx * sh + dy * ch
        local turn = (string.sub(a.clip.marks.tip, 1, 1) == "R") ~= a.mir and 1.0 or -1.0
        play(ped, ahead < 0.4 and clips.flinch or clips.guard, turn < 0.0, again, px, py, pz)      -- from behind he is only pushed on
        LEG.l.a, LEG.l.b, LEG.l.free, LEG.r.a, LEG.r.b, LEG.r.free = 0.08, 0.24, false, 0.0, 0.15, false
        local sx, sy = d.stick()
        local far = sx * sx + sy * sy > 0.09 and 0.0 or 0.17
        short("hurt", 0.135, px + dx * far, py + dy * far)
        f.jerk = f.jerk or { 0.0, 0.0, 0.0 }
        f.jerk[1], f.jerk[2], f.jerk[3], f.got_at = right, ahead, turn, f.now
        fx.cue("punch_body")
        fx.jolt(0.40 * S.SHAKE)
        d.shake(120, 150)
        f.broken("hit")
    end
    local slam = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 }
    jerked = function()                                                          -- his back and neck in it, for f.write
        local j, since = f.jerk, f.hold + 0.012
        local slow, quick = 0.62 * snap(since, 0.045, 0.072, 0.050), 0.62 * snap(since, 0.028, 0.050, 0.040)
        slam[1], slam[2], slam[3] = j[1] * 0.45 * slow, j[2] * 0.45 * slow, -j[3] * 0.40 * slow
        slam[4], slam[5], slam[6] = j[1] * 0.30 * quick, j[2] * 0.30 * quick, -j[3] * 0.35 * quick
        press(shown, slam)
    end
    -- both of them, every frame
    local function shortly(ped, px, py, pz, dt)
        local c, slips = f.clip, f.phase == "slip"
        f.hold, f.since, f.dt = f.hold + dt, f.since + dt, dt
        local sx, sy = d.stick()
        local walks = sx * sx + sy * sy > 0.09
        f.ramp = clamp(f.ramp + (f.out and -dt / f.out or dt / (S.SOFT <= 0.0 and 0.05 or slips and 0.13 or 0.09)), 0.0, 1.0)
        f.w = smooth(f.ramp)
        if f.out and f.ramp <= 0.0 then f.stop(); return end
        check(ped)
        f.time = math.min(c.seconds, f.hold * (slips and 1.25 or 1.0))
        if not slips and (f.out or f.hold > f.takes) then                        -- through with it: from here on the game carries him, and he can go
            if not f.out then
                if walks then f.out = 0.14
                elseif f.hold >= 0.34 then if f.near > 0 and f.last > 0.0 then ready(ped, px, py, pz) else f.out = 0.25 end end
            end
            f.x, f.y, f.z = px, py, pz
            look_there(ped, dt, true)
            return
        end
        local u = clamp(f.hold / f.takes, 0.0, 1.0)
        local e = 1.0 - (1.0 - u) ^ 2
        local x, y = f.x0 + (f.tx - f.x0) * e, f.y0 + (f.ty - f.y0) * e
        if f.edge then x, y = f.edge[1], f.edge[2]
        else
            local _, _, gz = d.raycast(ped, x, y, f.level + 1.35, x, y, f.level - 1.6, 17)
            if not gz or math.abs(gz - f.ground) > 0.7 then f.edge = { px, py }; x, y = px, py
            else f.level = f.level + (gz - f.level) * (1.0 - math.exp(-16.0 * dt)) end
        end
        f.x, f.y, f.z = x, y, f.level + 1.0 + f.rest
        move_to(ped, px, py, pz, x, y, f.z, dt)
        if not f.on then return end
        f.turned = f.turn * smooth(u)
        f.heading = wrap(f.h0 + f.turned)
        look_there(ped, dt, false)
    end

    -- ----- somebody strikes back: every frame of it -----
    local function gone(h) f.shook[h] = nil; pcall(vise.anim.pose.clear, h) end
    -- the blow is on its way: from here in one step
    local function blow(s, a, l)
        local c = clips[BLOWS[chance() < 0.62 and 1 or 2]]
        local mk = c.marks
        a.need = mk.reach + 0.17
        local far = math.max(0.0, l - a.need)
        a.takes = math.max(mk.hit / mk.pre, 0.17 + far / 6.2) * 1.06
        local slow = a.takes / mk.hit
        a.ta = slow <= 1.06 and 1.0 or clamp(0.55 * slow, 0.30, 0.72)
        a.tk = a.ta >= 1.0 and 1.0 or clamp((0.95 * slow - a.ta) / (1.0 - a.ta), 1.0, 3.0)
        local v = a.v
        part(s, a, "blow", c, 0.10)
        a.v0, a.v = math.min(v, (0.5 * far + 0.08) / (0.148 * a.takes)), 0.0
        a.home_x, a.home_y = M_hips(c, 0.0, s.mir)
        a.side = (s.mir and -mk.side or mk.side) - a.home_x
        a.mir, a.far, a.after = s.mir == true, far, nil
        local x, y = (a.old_x or f.px) - a.x0, (a.old_y or f.py) - a.y0          -- old: where Batman was before he slipped it
        local r = math.max(0.1, math.sqrt(x * x + y * y))
        a.dx, a.dy, a.way = x / r, y / r, clamp(r - a.need, -0.45, far + 0.35)
        steps(s, a, false, 0.02 * a.takes, 0.76 * a.takes, 0.14 * a.takes, 0.95 * a.takes)
    end
    -- and it is there. Does it get him?
    local function lands(h, s, a)
        local dx, dy = f.px - a.x, f.py - a.y
        local l = math.max(0.01, math.sqrt(dx * dx + dy * dy))
        dx, dy = dx / l, dy / l
        local sx, sy = d.stick()
        local off = math.abs(wrap(math.atan2(-dx, dy) - a.face))
        if a.slip or f.meet and f.meet.h == h then over(a, "he slips it")
        elseif not f.open then over(a, "he is busy with something else")
        elseif f.safe or a.past then over(a, "dodged")
        elseif strikes() then over(a, "it goes past him, he is in a strike")
        elseif l > a.need + 0.30 or off > 0.9 or math.abs(f.pz - s.z) > 0.8 then over(a, string.format("it misses, he is %.1f m away", l))
        elseif (f.vx * dx + f.vy * dy > 0.7) and sx * sx + sy * sy > 0.09 then over(a, "it misses, he walks away")
        else
            local x, y, z = nil, nil, nil                                        -- for the log: how far his fist is from him, as it was drawn last
            local b = flesh(h)
            local hand = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", h, vise.joaat("skel_" .. (a.mir and "l" or "r") .. "_hand"))
            if b and hand and hand >= 0 then x, y, z = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, hand) end
            over(a, string.format("it gets him, %.2f m away%s", l, x and string.format(", the hand %.2f m short, %.2f m up", (f.px - x) * dx + (f.py - y) * dy, z - f.pz) or ""))
            take(a, dx, dy)
        end
    end
    come = function(h, s, dt)
        local a = s.comes
        a.t, a.ft, a.time = a.t + dt, a.ft + dt, a.time + dt
        -- something else knocked him over, he is dying or sits in a car: that has him now
        if game("PED::IS_PED_RAGDOLL", "h->b", h) == true or not there(h) or game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) == true then
            over(a, "something else has him")
            gone(h)
            return
        end
        if s.from then s.from = s.from + dt end
        local phase = a.phase
        if f.loose[h] and phase ~= "away" then over(a, "a batarang got him first"); part(s, a, "away", clips.guard); phase = "away" end
        if a.struck and a.threat and not a.slip then                             -- Batman goes for him: he stops at once and has his fists up
            over(a, a.struck)
            part(s, a, "caught", clips.guard)
            steps(s, a, true, 0.02, 0.17, 0.10, 0.26)
            a.gx, a.gy, phase = a.x - math.sin(a.face) * 0.05 * a.v, a.y + math.cos(a.face) * 0.05 * a.v, "caught"
            a.v = 0.0
        end
        local px, py = f.px, f.py
        local dx, dy = px - a.x, py - a.y
        local l = math.max(0.01, math.sqrt(dx * dx + dy * dy))
        dx, dy = dx / l, dy / l
        local aim, fine, left, w = math.atan2(-dx, dy), true, 0.0, 1.0
        if a.threat and phase ~= "blow" then                                     -- it is over before it has begun
            local away = f.vx * dx + f.vy * dy
            a.leaves = l > 2.0 and away > 0.9 and not f.on and (a.leaves or 0.0) + dt or 0.0
            local why = a.past == "stops" and (a.why or "dodged") or l > 7.0 and "he is too far away" or math.abs(f.pz - s.z) > 1.5 and "he is up or down somewhere" or a.leaves > 0.30 and "he walks off"
                or a.time > 2.4 and "it takes too long" or not f.open and a.time > 0.1 and (a.shut or 0.0) > 0.35 and "he is busy with something else"
            a.shut = f.open and 0.0 or (a.shut or 0.0) + dt
            if f.blind and not why and f.blind(h, a.x, a.y, s.z) then why = "he lost him in the smoke" end
            a.asks = (a.asks or 0.0) + dt                                        -- he has thought better of it: nobody is dragged back who wants to get away
            if not why and a.asks > 0.20 then
                a.asks = 0.0
                if first("fleeing") and game("PED::IS_PED_FLEEING", "h->b", h) == true then why = "he runs away" end
            end
            if why then over(a, why); part(s, a, "away", clips.guard); phase = "away" end
        end
        if phase == "ready" then                                                 -- fists up, and half a step back if he stands too close for it
            turned(h, a, aim, 9.0 * dt)
            a.gh = aim
            local e = smooth((a.t - 0.03) / 0.30)
            fine = go(h, s, a, a.x0 + (a.gx - a.x0) * e, a.y0 + (a.gy - a.y0) * e, dt)
            if not fine then a.gx, a.gy, fine = a.x, a.y, s.moved ~= false; s.moved = fine end      -- a wall behind him: then from here
            left = math.max(0.0, a.ready - a.t) + math.max(0.0, l - 1.8) / 4.4 + 0.38
            if a.t >= a.ready or a.slip or a.past then phase = "next" end
        elseif phase == "run" then
            turned(h, a, aim, 10.0 * dt)
            a.v = math.min(TOP, a.v + 17.0 * dt)
            local far = math.min(a.v * dt, math.max(0.0, l - 1.55), 0.30)
            fine = go(h, s, a, a.x + dx * far, a.y + dy * far, dt)
            a.round = (a.round + far / a.clip.marks.stride) % 1.0
            left = math.max(0.0, l - 1.8) / TOP + 0.38
            l = l - far
            if l <= 1.55 + 0.07 * a.v or a.slip or a.past then phase = "next" end
        elseif phase == "wait" then                                              -- Batman is in the middle of a strike: he waits for his moment
            turned(h, a, aim, 9.0 * dt)
            a.gh = aim
            local e = smooth(a.t / 0.16)
            fine = go(h, s, a, a.x0 + (a.gx - a.x0) * e, a.y0 + (a.gy - a.y0) * e, dt)
            left = 0.38
            if a.t > 0.12 or a.slip or a.past then phase = "next" end
        elseif phase == "caught" then
            a.face = game("ENTITY::GET_ENTITY_HEADING", "h->f32", h) or a.face
            if a.t < 0.16 then go(h, s, a, a.x0 + (a.gx - a.x0) * smooth(a.t / 0.14), a.y0 + (a.gy - a.y0) * smooth(a.t / 0.14), dt) end
            if a.t > 1.1 then part(s, a, "away", clips.guard); phase = "away" end
        end
        if phase == "next" then                                                  -- what now: run, wait or strike?
            phase = a.phase
            if fine then
                if a.past then blow(s, a, math.sqrt((a.old_x - a.x) ^ 2 + (a.old_y - a.y) ^ 2)); phase = "blow"
                elseif l > 2.15 and not a.slip then
                    if phase ~= "run" then
                        part(s, a, "run", clips.run_in)
                        a.round = 0.357                                          -- the foot in front has just come down, the one behind him swings
                        a.v, phase = 0.8, "run"
                    end
                elseif (strikes() or not f.open or a.time + 0.37 < warned() or S.HARD >= 1 and crowded(a)) and not a.slip then
                    if phase ~= "wait" then
                        local v = a.v
                        part(s, a, "wait", clips.guard)
                        a.gx, a.gy, a.gh, a.v, phase = a.x + dx * math.min(0.25, 0.05 * v), a.y + dy * math.min(0.25, 0.05 * v), aim, 0.0, "wait"
                        steps(s, a, true, 0.02, 0.17, 0.10, 0.26)
                    end
                else blow(s, a, l); phase = "blow" end
            end
        end
        if phase == "blow" then
            local mk = a.clip.marks
            local u = clamp(a.t / a.takes, 0.0, 1.0)
            if u < 0.72 and not a.slip and not a.past then                                      -- until just before it lands he goes for where Batman is
                local x, y = d.bone_at(f.him, "skel_spine4")
                if not x or (x - px) ^ 2 + (y - py) ^ 2 > 0.16 then x, y = px, py end
                x, y = x - a.x0, y - a.y0
                local r = math.max(0.1, math.sqrt(x * x + y * y))
                a.dx, a.dy, a.way = x / r, y / r, clamp(r - a.need, -0.45, a.far + 0.35)
            end
            a.gh = math.atan2(-a.dx, a.dy)
            a.gx, a.gy = a.x0 + a.dx * a.way - a.dy * a.side, a.y0 + a.dy * a.way + a.dx * a.side
            if u < 1.0 then
                a.ct = mk.hit * (a.ta * u + (1.0 - a.ta) * u ^ a.tk)
                turned(h, a, a.gh, 11.0 * dt)
            else
                a.after = (a.after or 0.0) + dt
                a.ct = math.min(a.clip.seconds, a.slip and mk.hit + 0.20 or 9.0, a.ct + dt * mk.post * smooth((a.after + 0.02) / 0.07))
                if a.slip then a.face = game("ENTITY::GET_ENTITY_HEADING", "h->f32", h) or a.face end
            end
            local i = u * (#mk.go - 1)
            local n = math.min(#mk.go - 1, math.floor(i) + 1)
            local e = mk.go[n] + (mk.go[n + 1] - mk.go[n]) * (i - n + 1)
            local hx, hy = M_hips(a.clip, a.ct, s.mir)
            a.hipx, a.hipy = hx - a.home_x, hy - a.home_y
            local ch, sh = math.cos(a.face), math.sin(a.face)
            local on = a.v0 * a.takes * u * (1.0 - u) * (1.0 - u)
            if u < 1.0 or a.after < 0.25 then
                fine = go(h, s, a, a.x0 + (a.gx - a.x0) * e + a.dx * on + a.hipx * ch - a.hipy * sh, a.y0 + (a.gy - a.y0) * e + a.dy * on + a.hipx * sh + a.hipy * ch, dt)
                if not fine and s.moved ~= false then                            -- a wall: he strikes from here
                    a.x0, a.y0, a.gx, a.gy, a.way, a.side, a.v0, fine = a.x, a.y, a.x, a.y, 0.0, 0.0, 0.0, true
                end
            end
            left = a.takes - a.t
            if u >= 1.0 and a.threat then lands(h, s, a) end
            if a.after and a.after > (a.slip and 0.85 or 0.26) then part(s, a, "back", clips.guard, 0.16); phase = "back" end
        end
        if phase == "away" or phase == "back" then                               -- and he is the game's again
            w = 1.0 - smooth((a.t - 0.12) / 0.24)
            if a.t > 0.36 then gone(h); return end
        end
        if not fine then over(a, s.moved == false and "the game has him somewhere else" or "something is in the way"); if a.phase ~= "away" then part(s, a, "away", clips.guard) end end
        if a.phase == "run" then a.ct = a.round * a.clip.seconds
        elseif a.phase ~= "blow" then local k = a.ft % (2.0 * a.clip.seconds); a.ct = k > a.clip.seconds and 2.0 * a.clip.seconds - k or k end
        local body = flesh(h)
        if #body.list < 4 or f.now < (f.nobody or 0.0) or (body.bad or 0) > 1 then over(a, "his body can't be moved"); gone(h); return end
        if a.threat and show then
            a.u = math.max(a.u or 0.0, clamp(a.time / math.max(0.05, a.time + left), 0.0, 1.0))
            a.left = left
            local now = nil
            if S.HARD >= 1 then now = now_for(a); a.now = a.now or now and a.time or nil end
            show.sign(h, a.u, a.high + (fx.bars[h] and 0.16 or 0.0), now, f.locked ~= nil and f.locked > f.now)
        end
        local _, _, raw = M_hips(a.clip, a.ct, s.mir)
        up_v.raw, up_v.now = raw, raw
        if s.from and s.up0 then up_v.now = s.up0 + (raw - s.up0) * smooth(s.from / 0.12) end
        s.up, a.sent = up_v.now, true
        s.w = smooth(a.time / 0.15) * w
        pose_of(s, h, body, a.clip, a.ct, up_v, s.w, 0.0, 0.0, 0.0, 0.0, nil, nil)
    end

    -- ----- who, and when -----
    -- can his body be moved? Only somebody on whom it shows comes at him, or he would slide over without moving a leg
    local function able(h)
        if f.now < (f.nobody or 0.0) then return false end
        local b = flesh(h)
        local r = b.rows
        return b.whole and not b.all and not b.try and not b.bad and (b.how == 1 or b.how == nil and f.sees) and b.head
            and r.skel_l_thigh and r.skel_r_thigh and r.skel_l_calf and r.skel_r_calf and r.skel_l_foot and r.skel_r_foot and r.skel_l_upperarm and r.skel_r_upperarm and true or false
    end
    -- somebody he has hit, who stands again, near enough. Also whether there is anybody left who could (f.could)
    local function somebody(px, py, pz)
        local who, n, x1, y1, z1 = nil, 0, 0.0, 0.0, 0.0
        f.could = false
        for h, rec in pairs(f.hurt) do
            if rec.n > 0 and rec.hp > 0.0 and not f.down[h] and alive(h) and there(h) then
                local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
                local l = x and math.sqrt((x - px) ^ 2 + (y - py) ^ 2) or 99.0
                if l < 7.0 and math.abs(z - pz) < 1.5 then f.could = true end
                if l < 6.0 and l > 0.35 and math.abs(z - pz) < 1.2 and not f.shook[h] and not f.loose[h] and not (f.blind and f.blind(h, x, y, z)) and f.now - rec.time > 1.45 and not (f.on and f.phase == "strike" and not f.hit and f.who and f.who.h == h)
                    and not (f.not_now and f.not_now[h] and f.not_now[h] > f.now)
                    and game("PED::IS_PED_RAGDOLL", "h->b", h) ~= true and game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) ~= true and able(h) then
                    n = n + (h == f.foe_last and 0.15 or 1.0)                    -- rather not the same one again
                    if not who or chance() * n < (h == f.foe_last and 0.15 or 1.0) then who, x1, y1, z1 = h, x, y, z end
                end
            end
        end
        return who, x1, y1, z1
    end
    local function free_way(h, x, y, z, px, py, pz)
        if first("fleeing") and game("PED::IS_PED_FLEEING", "h->b", h) == true then return "he runs away" end
        local has = sides and sides.with(h)
        if has ~= "bat" and has ~= "knife" and first("armed") and game("WEAPON::IS_PED_ARMED", "h,i32->b", h, 7) == true then return "he is armed" end
        local dx, dy = px - x, py - y
        local l = math.max(0.01, math.sqrt(dx * dx + dy * dy))
        if l > 1.2 then
            if d.raycast(h, x, y, z + 0.3, px, py, pz + 0.3, 19) or d.raycast(h, x, y, z - 0.35, px, py, pz - 0.35, 2) then return "something is in between" end
            local _, _, gz = d.raycast(h, (x + px) * 0.5, (y + py) * 0.5, z + 0.6, (x + px) * 0.5, (y + py) * 0.5, z - 2.4, 17)
            if not gz or math.abs(gz - (z - 1.0)) > 1.0 then return "no ground there" end
            for i = 1, f.near do                                                 -- nobody else on the way
                local q = f.people[i]
                local ax, ay = q.x - x, q.y - y
                local t = ax * dx / l + ay * dy / l
                if q.h ~= h and t > 0.3 and t < l - 0.6 and math.abs(ax * dy / l - ay * dx / l) < 0.55 then return "somebody stands in between" end
            end
        end
        return nil
    end
    -- the sign goes up
    local function start(h, x, y, z, px, py, pz)
        local l = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
        local rec = f.shook[h]
        if rec then return end
        local s = { quats = {}, legs = { l = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 }, r = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 } }, time = 0.0, clock = 0.0, w0 = 0.0, w = 0.0, power = 0.5, turn = 1.0, dx = 0.0, dy = 0.0, x = x, y = y, z = z, mir = chance() < 0.4 }
        local _, _, gz = d.raycast(h, x, y, z + 0.2, x, y, z - 1.8, 17)
        s.ground = gz or z - 1.0
        s.rest = z - s.ground
        f.foes = (f.foes or 0) + 1
        local face = game("ENTITY::GET_ENTITY_HEADING", "h->f32", h) or 0.0
        local a = { h = h, n = f.foes, threat = true, time = 0.0, dist = l, x = x, y = y, face = face, v = 0.0, round = 0.0, feet = { l = {}, r = {} } }
        s.comes = a
        local b = flesh(h)
        local _, _, top = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, b.head)
        a.high = clamp((top or z + 0.65) - z, 0.35, 0.95) + 0.42
        -- his feet, as they stand now
        local ch, sh = math.cos(face), math.sin(face)
        for side, leg in pairs(LEG) do
            local o = a.feet[side]
            local i = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", h, vise.joaat(leg.foot))
            local j = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", h, vise.joaat("skel_" .. side .. "_toe0"))
            local u, v, w, u2, v2 = nil, nil, nil, nil, nil
            if i and i >= 0 then u, v, w = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, i) end
            if u and j and j >= 0 then u2, v2 = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, j) end
            local rx, ry, rz, qx, qy, qz, qw = recorded(clips.guard, 0.0, s.mir, leg, 0.0)
            if u and (u - x) ^ 2 + (v - y) ^ 2 < 0.5 and w < z then
                rx, ry, rz = (u - x) * ch + (v - y) * sh, -(u - x) * sh + (v - y) * ch, w - z
                if u2 and (u2 - u) ^ 2 + (v2 - v) ^ 2 > 0.004 then               -- and turned as they are turned: from the ankle to the toes
                    local tx, ty = vec(qx, qy, qz, qw, 1.0, 0.0, 0.0)
                    local k = wrap(math.atan2(v2 - v, u2 - u) - face - math.atan2(ty, tx)) * 0.5
                    qx, qy, qz, qw = mul(0.0, 0.0, math.sin(k), math.cos(k), qx, qy, qz, qw)
                end
            end
            o.x, o.y, o.z, o.sx, o.sy, o.s1, o.s2, o.s3, o.s4 = rx, ry, rz, rx, ry, qx, qy, qz, qw
            o.q1, o.q2, o.q3, o.q4 = mul(0.0, 0.0, math.sin(face * 0.5), math.cos(face * 0.5), qx, qy, qz, qw)
        end
        part(s, a, "ready", clips.guard)
        -- never sooner than WARNING. Too close for a blow he goes half a step back for it
        local dx, dy = (px - x) / math.max(l, 0.01), (py - y) / math.max(l, 0.01)
        local run = l > 2.15 and math.sqrt(2.0 * (l - 1.8) / 12.0) or 0.0
        a.ready = clamp(warned() + 0.03 - run - 0.36, 0.24, 1.5)
        a.gh = math.atan2(-dx, dy)
        if math.abs(wrap(a.gh - face)) > 1.2 then a.ready = math.max(a.ready, 0.38) end
        if l < 1.45 then a.gx, a.gy = x - dx * math.min(0.65, 1.45 - l), y - dy * math.min(0.65, 1.45 - l) end
        steps(s, a, true, 0.03, 0.19, 0.15, 0.33)
        f.shook[h], f.foe, f.foe_last, f.foe_next = s, a, h, nil
        pcall(vise.anim.pose.clear, h)
        if first("stand") then game("TASK::TASK_STAND_STILL", "h,i32->", h, 3500) end
        come(h, s, 0.0)
    end
    -- people who fight him by themselves: when one of them strikes and is near, the sign is there too, for as long as a punch of the game takes
    local function by_himself(ped, px, py, dt)
        f.ask = (f.ask or 0.0) - dt
        if f.ask > 0.0 or f.near == 0 then return end
        f.ask, f.asks = 0.05, (f.asks or 0) + 1
        f.wild = f.wild or {}
        local n = 0
        for i = 1, f.near do
            local p = f.people[i]
            if n < 3 and (p.x - px) ^ 2 + (p.y - py) ^ 2 < 2.7 ^ 2 and not f.down[p.h] and not f.shook[p.h] and not (f.blind and f.blind(p.h, p.x, p.y, p.z)) then
                local w = f.wild[p.h]
                if not w then w = { till = 0.0 }; f.wild[p.h] = w end
                if w.till <= f.now and first("combat") and alive(p.h) then       -- is he after him at all? Asked once or twice a second
                    n = n + 1
                    w.yes, w.till = game("PED::IS_PED_IN_COMBAT", "h,h->b", p.h, ped) == true, f.now + 0.4 + 0.03 * i
                    if not w.yes then w.a, w.b = nil, nil end
                end
                if w.yes and first("melee") and alive(p.h) then
                    n = n + 1
                    -- what the number means isn't known for certain: 0 and all of them are asked, and only somebody who wasn't at it before counts
                    local a = game("PED::IS_PED_PERFORMING_MELEE_ACTION", "h,i32,u32->b", p.h, 0, 0) == true
                    local b = game("PED::IS_PED_PERFORMING_MELEE_ACTION", "h,i32,u32->b", p.h, -1, 0) == true
                    local starts = a and w.a == false or b and w.b == false
                    w.a, w.b = a, b
                    if starts then
                        local at = first("melee_target") and game("PED::GET_MELEE_TARGET_FOR_PED", "h->h", p.h) or nil
                        local him = at == ped
                        if him or not at or not vise.native.handle_valid(at) then
                            f.foes, f.brawl = (f.foes or 0) + 1, f.now + 2.0     -- only somebody who really strikes takes the button from the game, not everybody who is after him
                            f.foe = { h = p.h, n = f.foes, own = true, threat = true, time = 0.0, dist = math.sqrt((p.x - px) ^ 2 + (p.y - py) ^ 2) }
                            f.brawls = (f.brawls or 0) + 1
                            if f.brawls <= 20 then log(string.format("fight: one who fights him strikes, %.1f m away (0: %s, -1: %s, at him: %s)", f.foe.dist, a and "yes" or "no", b and "yes" or "no", him and "yes" or "not said")) end
                            return
                        end
                    end
                end
            end
        end
        if f.asks % 200 == 0 then for h in pairs(f.wild) do if not vise.native.handle_valid(h) then f.wild[h] = nil end end end
    end
    -- one is on his way: sometimes a second one comes at the same time. Never more, so that there are at most two signs
    local function another(a, px, py, pz, dt)
        if a.pair == nil then a.pair = chance() < (S.HARD >= 2 and 0.8 or 0.4) and 0.30 + 0.45 * chance() or false end
        if not a.pair or f.walked or (f.quiet or 0.0) > 0.0 then return end
        a.pair = a.pair - dt
        if a.pair > 0.0 then return end
        a.pair = false
        local h, x, y, z = somebody(px, py, pz)
        if not h or free_way(h, x, y, z, px, py, pz) then return end
        if (f.vx * (px - x) + f.vy * (py - y)) > 0.9 * math.sqrt((px - x) ^ 2 + (py - y) ^ 2) and not f.on then return end
        start(h, x, y, z, px, py, pz)
        if f.foe == a then return end
        f.second, f.foe = f.foe, a
        f.pairs = (f.pairs or 0) + 1
        if f.pairs <= 12 then log("fight: two of them come at once") end
    end
    -- every frame, whatever he does. Who strikes back next, and whether it is still going on
    local function foes(ped, px, py, pz, dt)
        f.foe_wait = (f.foe_wait or 0.8) - dt
        if f.last > 0.0 and (f.quiet or 99.0) > 0.0 then f.foe_wait = math.max(f.foe_wait, pause()) end      -- a fight begins
        f.quiet = f.last > 0.0 and 0.0 or (f.quiet or 99.0) + dt
        local a = f.foe
        if a and a.own then
            if a.threat then
                local x, y, z = nil, nil, nil
                if alive(a.h) then x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", a.h, true) end
                if not x or a.struck or a.time > 0.60 or (x - px) ^ 2 + (y - py) ^ 2 > 9.0 then over(a, a.struck or not x and "he is gone" or "it is over")
                else
                    a.x, a.y = x, y
                    if show then show.sign(a.h, clamp(a.time / 0.55, 0.0, 1.0), 1.05) end
                end
                a.time = a.time + dt
            end
            if not a.threat then f.foe = nil end
        elseif a then
            local s = f.shook[a.h]
            if not s or s.comes ~= a then over(a, a.struck or s and "he is hit in the middle of it" or "he is gone"); f.foe = nil end
        end
        local b = f.second
        if b then
            local s = f.shook[b.h]
            if not s or s.comes ~= b then over(b, b.struck or s and "he is hit in the middle of it" or "he is gone") end
            if not b.threat then f.second = nil end
        end
        a = f.foe
        if S.HARD >= 1 and a and not a.own then
            if not a.threat then f.foe, a = nil, nil end                         -- his part is over, he only gets out of the way: the next one may come
            if f.second and (not a or (f.second.left or 9.0) < (a.left or 9.0) - 0.05) then f.foe, f.second = f.second, a; a = f.foe end      -- first the one whose blow is there first
            if a and not f.second and f.open and not (f.on and (f.phase == "dodge" or f.phase == "take")) then another(a, px, py, pz, dt) end
        elseif f.second and not a then f.foe, f.second = f.second, nil; a = f.foe end
        if a or not f.open then f.foe_next = nil; return end
        by_himself(ped, px, py, dt)
        if f.foe then return end
        if f.quiet > 2.0 or not next(f.hurt) then f.could, f.foe_next = false, nil; return end      -- it is over: nobody comes after him any more
        f.foe_look = (f.foe_look or 0.0) - dt
        if f.foe_look > 0.0 then return end
        f.foe_look = 0.10
        local h, x, y, z = somebody(px, py, pz)
        if not f.could then f.walked = true end                                  -- he has gone away from all of them, or they are down: until he hits somebody again
        if f.walked then f.could = false; return end
        if not h then
            if f.could and not f.sees and not f.mute and f.foe_wait < -2.0 then f.mute = true; log("fight: nobody strikes back, a hit has not been seen to move anybody yet") end
            return
        end
        if f.foe_next and f.foe_wait > 0.0 then return end
        local why = free_way(h, x, y, z, px, py, pz)
        if why then
            f.not_now = f.not_now or {}
            for k, till in pairs(f.not_now) do if till < f.now then f.not_now[k] = nil end end
            f.not_now[h] = f.now + 0.8
            f.nots = (f.nots or 0) + 1
            if f.nots <= 15 then log("fight: he doesn't strike back now, " .. why) end
            return
        end
        if f.foe_wait > 0.0 then                                                 -- he is the next: until then he stays, or he would run off
            f.foe_next = h
            if first("stand") then game("TASK::TASK_STAND_STILL", "h,i32->", h, math.floor(1000.0 * (f.foe_wait + 0.7))) end
            return
        end
        if (f.vx * (px - x) + f.vy * (py - y)) > 0.9 * math.sqrt((px - x) ^ 2 + (py - y) ^ 2) and not f.on then return end      -- Batman is walking away
        if f.on and (f.phase == "dodge" or f.phase == "take") then return end    -- not in the middle of a dodge: the sign comes when he is through with it
        start(h, x, y, z, px, py, pz)
    end

    -- ----- the counter -----
    local SLIP = 0.20
    -- the button, every frame. Pressed a little too early it still counts, and in the middle of a strike it is kept until that has landed
    local function parry(dt)
        local held = vise.input.pad_is_down(S.COUNTER_PAD) == true
        local wants = held and not f.held_y or vise.input.just_pressed(S.COUNTER_KEY) == true
        if not held then f.mine = nil end
        f.held_y = held
        f.parry = wants and 0.25 + dt or math.max(0.0, (f.parry or 0.0) - dt)
        local a = f.foe
        if wants and S.HARD >= 1 and not f.meet and not (f.on and f.phase == "dodge" and f.dodge.foe) and not (a and a.own) then
            -- only from the flash on. Too early is too early: this press is lost, and the next one for a moment too, so that hammering on Y doesn't help
            local b = f.second
            local good = a and a.threat and now_for(a) and a or b and b.threat and now_for(b) and b or nil
            if f.locked and f.locked > f.now then f.locked, good = f.now + clamp(S.LOCK, 0.0, 1.0), nil
            elseif not good and a and a.threat then
                f.locked = f.now + clamp(S.LOCK, 0.0, 1.0)
                f.earlies = (f.earlies or 0) + 1
                if f.earlies <= 40 then log(string.format("fight: %s too early, %.2f s after the sign, %.2f s before the blow", S.COUNTER_PAD, a.time, a.left or 0.0)) end
            end
            f.parry = 0.0
            if good then f.locked, f.meet = nil, { h = good.h, a = good, till = f.now + 1.3, at = good.time, left = good.left } end
        elseif f.parry > 0.0 and a and a.threat and not f.meet then
            f.parry, f.meet = 0.0, { h = a.h, a = a, till = f.now + 1.3, at = a.time }
        end
        -- the dodge has answered the sign already, and he presses it on the way: then he goes for that one as soon as he is down, as with X
        if f.parry > 0.0 and S.STAY > 0.0 and f.on and f.phase == "dodge" and f.dodge.foe and not f.meet then
            f.parry, f.queue, f.goal = 0.0, S.BUFFER, f.dodge.foe
        end
        -- while a sign is up Y is the counter: said to the script of the car, so that D-pad left and Y don't call it as well
        if (f.meet or a and a.threat) and vise.events and vise.events.emit then pcall(vise.events.emit, "batman:sign", {}) end
        -- get into a car is on the same button: kept from the game only while somebody could strike him, and until it is let go again
        if (f.meet or a and a.threat or f.could and f.last > 0.0 or (f.brawl or 0.0) > f.now or f.mine or f.on and (f.phase == "slip" or f.phase == "take")) and first("buttons") then
            hold(ENTER)
            if held then f.mine = true end
        end
    end
    -- the blow is slipped: down and to the side, out of its way, and turned to him
    local function slip(ped, px, py, pz, h, a, x, y)
        local again = f.on and f.w > 0.05
        shared(ped, px, py, pz, again)
        local dx, dy = x - px, y - py
        local l = math.max(0.05, math.sqrt(dx * dx + dy * dy))
        dx, dy = dx / l, dy / l
        -- past the outside of the arm that strikes, if there is room, otherwise the other way
        local s = f.shook[h]
        local side, tx, ty = s and s.comes == a and s.mir ~= true and -1.0 or 1.0, px, py
        for i = 1, 2 do
            local rx, ry = dy * side, -dx * side                                 -- to his right, looking at them: side 1
            if not d.raycast(ped, px, py, pz + 0.1, px + rx * 0.80, py + ry * 0.80, pz + 0.1, 19) then tx, ty = px + rx * 0.36 - dx * 0.10, py + ry * 0.36 - dy * 0.10; break end
            if i == 1 then side = -side end
        end
        play(ped, clips.dodge, side < 0.0, again, px, py, pz)
        if again then set_off(1.25) end
        LEG.l.a, LEG.l.b, LEG.l.free, LEG.r.a, LEG.r.b, LEG.r.free = 0.0, 0.15, false, 0.05, 0.20, false
        if side < 0.0 then LEG.l.a, LEG.l.b, LEG.r.a, LEG.r.b = 0.05, 0.20, 0.0, 0.15 end
        short("slip", SLIP, tx, ty)
        f.turn = clamp(wrap(math.atan2(-dx, dy) - f.h0), -2.4, 2.4)
        f.who = { h = h, x = x, y = y, z = pz, ox = 0.0, oy = 0.0 }
        f.queue, f.press = 0.0, nil
        f.last = math.max(f.last, 1.5)
        fx.cue("leap", 0.7)
    end
    -- true: he does it now
    local function answer(ped, px, py, pz, calm, cut)
        if f.on and f.phase == "slip" then
            if f.hold < SLIP - 0.001 then return true end
            local h, more, press = f.who.h, f.queue > 0.0, f.press
            local x, y, z = nil, nil, nil
            if alive(h) then x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true) end
            if not x or (x - px) ^ 2 + (y - py) ^ 2 > 81.0 or not begin(ped, px, py, pz, { h = h, x = x, y = y, z = z }, true) then ready(ped, px, py, pz)
            elseif more then f.queue, f.press = S.BUFFER, press end              -- X in the middle of it: the one after it
            return true
        end
        local m = f.meet
        if not m then return false end
        if f.now > m.till or f.down[m.h] or not alive(m.h) then f.meet = nil; return false end
        if not ((f.on or calm) and (not f.on or cut)) then return false end      -- in the middle of a strike: as soon as that has landed
        f.meet = nil
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", m.h, true)
        if not x then return false end
        local a, l = m.a, math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
        if l > 9.0 then return false end
        local text = string.format("countered with %s, %.2f s after the sign, %s%.1f m away", S.COUNTER_PAD, m.at, m.left and string.format("%.2f s before the blow, ", m.left) or "", l)
        if l <= 2.0 then
            a.slip, a.old_x, a.old_y = true, px, py                              -- his blow goes on, past him
            if a.threat then over(a, text) else log("fight: strikes back " .. a.n .. "., " .. text) end
            slip(ped, px, py, pz, m.h, a, x, y)
            if f.tell then f.tell("counter", m.h) end
            return true
        end
        a.struck = text
        if begin(ped, px, py, pz, { h = m.h, x = x, y = y, z = z }, true) then
            if f.tell then f.tell("counter", m.h) end
            return true
        end
        a.struck = nil
        return false
    end

    -- ===== the dodge =====
    -- A: low and far, the way the stick points, or away from who is nearest. Three pieces of the model's motion: ahead, back, and to his left (or, as in a
    -- mirror, to his right). He keeps his eyes on them. Feet that stand, stand: he pushes off with one, and both come down where he will be
    do
    local v = { queue = 0.0, row = 0, breath = 0.0, rx = 0.0, ry = 0.0, ex = 0.0, ey = 0.0, n = 0, s = {}, z = {} }
    f.dodge, f.safe = v, false
    local SPRINT = 0x8FFC75D6
    local FRONT, STEP, WIDE = 0.55, 0.60, 0.62                                   -- his leading foot, how often the ground is looked at, and how much room somebody takes up
    local function fly(u)                                                        -- off, the same speed all the way, and down
        u = clamp(u, 0.0, 1.0)
        if u < 0.25 then return u * u / 0.375 elseif u > 0.75 then return 1.0 - (1.0 - u) ^ 2 / 0.375 end
        return (u - 0.125) / 0.75
    end
    -- how much room there is that way: people, walls, cars, a step that is too high, an edge. s, z: how high the ground is on the way
    local function room(ped, px, py, level, ax, ay, want, s, z)
        local far, why = want, nil
        for i = 1, f.near do
            local p = f.people[i]
            local dx, dy = p.x - px, p.y - py
            local along, aside = dx * ax + dy * ay, dx * ay - dy * ax
            if along > 0.0 and math.abs(aside) < WIDE and not f.down[p.h] then
                local l = along - math.sqrt(WIDE * WIDE - aside * aside)
                if l < far then far, why = l, "somebody" end
            end
        end
        local n, at, high = 1, 0.0, level
        s[1], z[1] = 0.0, level
        while at < far + FRONT - 0.01 and far > 0.0 do
            local to = math.min(at + STEP, far + FRONT)
            local x, y = px + ax * to, py + ay * to
            local x0, y0, wall = px + ax * at, py + ay * at, nil
            for k = -1, 1 do                                                     -- his knees, and both his shoulders
                local up, ox, oy = k == 0 and 0.55 or 1.15, -ay * k * 0.2, ax * k * 0.2
                local hx, _, _, reach = d.raycast(ped, x0 + ox, y0 + oy, high + up, x + ox, y + oy, high + up, 19)
                if hx then wall = math.min(wall or 9.0, reach) end
            end
            if wall then
                if at + wall - 0.48 < far then far, why = at + wall - 0.48, "a wall" end
                break
            end
            local _, _, gz = d.raycast(ped, x, y, high + 1.1, x, y, high - 1.1, 17)
            if not gz or math.abs(gz - high) > 0.45 then                         -- where exactly? His foot must not come down behind it
                local lo, hi = at, to
                for _ = 1, 3 do
                    local m = (lo + hi) * 0.5
                    local _, _, g = d.raycast(ped, px + ax * m, py + ay * m, high + 1.1, px + ax * m, py + ay * m, high - 1.1, 17)
                    if g and math.abs(g - high) <= 0.45 then lo = m else hi = m end
                end
                if lo - FRONT < far then far, why = lo - FRONT, "an edge" end
                break
            end
            n, at, high = n + 1, to, gz
            s[n], z[n] = to, gz
        end
        return math.max(0.0, far), why, n
    end
    -- not enough room that way: a little to the left or right of it there may be more. free: no stick, then any way is good
    local TRY = { 0.0, 0.45, -0.45, 0.85, -0.85, 1.35, -1.35, 1.9, -1.9 }
    local s2, z2 = {}, {}
    local function aim(ped, px, py, level, ax, ay, want, free)
        local best, bx, by, far, why = -9.0, ax, ay, 0.0, nil
        for i = 1, free and #TRY or 5 do
            local c, s = math.cos(TRY[i]), math.sin(TRY[i])
            local x, y = ax * c - ay * s, ax * s + ay * c
            local l, w, n = room(ped, px, py, level, x, y, want, s2, z2)
            local worth = l - (free and 0.45 or 0.9) * math.abs(TRY[i])
            if i == 1 then why = w end
            if worth > best then
                best, bx, by, far, v.n = worth, x, y, l, n
                for k = 1, n do v.s[k], v.z[k] = s2[k], z2[k] end
            end
            if i % 2 == 1 and far >= 0.70 * want then break end
        end
        return bx, by, far, why
    end
    -- who he keeps his eyes on: the one who is about to strike (f.threat, if there is one), else the closest, first of all the one he looks at already
    local function eyes(px, py, h, turning)
        if f.threat and f.threat.x then return f.threat end
        local best, who = 1e9, nil
        for i = 1, f.near do
            local p = f.people[i]
            if not f.down[p.h] then
                local dx, dy = p.x - px, p.y - py
                local cost = math.sqrt(dx * dx + dy * dy) + turning * math.abs(wrap(math.atan2(-dx, dy) - h))
                if cost < best then best, who = cost, p end
            end
        end
        return who
    end
    local function leap(ped, px, py, pz)
        local again = f.on and f.w > 0.05
        local h0 = f.on and f.heading or game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0
        local _, _, gz = d.raycast(ped, px, py, pz + 0.3, px, py, pz - 2.2, 17)
        if not gz or pz - gz > 1.45 then return "in the air" end
        for i = 1, f.near do                                                     -- where they are now, not where they were at the last look around
            local p = f.people[i]
            if (p.x - px) ^ 2 + (p.y - py) ^ 2 < 25.0 and alive(p.h) then
                local x, y = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p.h, true)
                if x then p.x, p.y = x, y end
            end
        end
        local sx, sy = d.stick()
        local much, ax, ay = math.sqrt(sx * sx + sy * sy), nil, nil
        if much > 0.35 then
            local cam = d.camera()
            if cam then
                local c, s = math.cos(cam.heading), math.sin(cam.heading)
                ax, ay = (sx * c - sy * s) / much, (sx * s + sy * c) / much
            end
        elseif v.way then ax, ay = v.way[1], v.way[2] end                        -- where the stick was when he pressed A in the middle of a strike
        local stick = ax ~= nil
        if not ax then
            local p = eyes(px, py, h0, 0.3)
            local dx, dy = p and px - p.x or 0.0, p and py - p.y or 0.0
            local l = math.sqrt(dx * dx + dy * dy)
            if l > 0.05 then ax, ay = dx / l, dy / l else ax, ay = math.sin(h0), -math.cos(h0) end
        end
        local want = clamp(S.DODGE, 1.0, 4.0)
        local far, why = 0.0, nil
        ax, ay, far, why = aim(ped, px, py, gz, ax, ay, want, not stick)
        if far < 0.40 then return "no room, " .. (why or "nothing") .. " in the way" end
        -- which way he looks when he comes down, and which of the three that makes
        local to = math.atan2(-ax, ay)
        local look, p = to, eyes(px, py, h0, 1.0)
        local fast = math.sqrt(f.vx * f.vx + f.vy * f.vy)
        local runs = not f.on and fast > 1.8 and (f.vx * ax + f.vy * ay) / fast > 0.5      -- he runs that way already: then straight on
        if p and not runs and math.abs(wrap(to - math.atan2(px - p.x, p.y - py))) > 0.90 then
            local dx, dy = p.x - px - ax * far * 0.8, p.y - py - ay * far * 0.8
            if dx * dx + dy * dy > 0.04 then look = math.atan2(-dx, dy) end
        end
        local a = wrap(to - look)
        local part = math.abs(a) < 0.80 and "ahead" or math.abs(a) > 2.60 and "back" or "side"
        local c, mir, h1 = clips["evade_" .. part], false, look
        local mk = c.marks
        if part == "side" then
            mir = a < 0.0
            h1 = look + 0.5 * wrap(a - (mir and -mk.course or mk.course))
        else
            h1 = part == "ahead" and to or look + 0.5 * wrap(a - mk.course)
            -- he pushes off with the foot that is behind on that way. (A foot in the air doesn't push)
            local s = {}
            for side, leg in pairs(LEG) do
                local x, y, z = leg.now[1], leg.now[2], leg.now[3]
                if not again then x, y, z = d.bone_at(ped, leg.foot) end
                s[side] = x and (x - px) * ax + (y - py) * ay + (z - gz > 0.32 and 1.0 or 0.0) or 0.0
            end
            local off = part == "ahead" and "r" or "l"
            mir = s[off] > s[off == "l" and "r" or "l"] + 0.03
        end
        if not again then f.heading, f.yaw = h0, 0.0 end
        if not (f.on and f.level) then f.level, f.rest = gz, clamp(pz - gz - 1.0, -0.03, 0.05) end
        f.ground, f.edge, f.told_at, f.late = f.level, nil, nil, 0
        play(ped, c, mir, again, px, py, pz)
        if again then set_off(1.0) end
        f.turn = wrap(h1 - f.h0)
        v.part, v.h1, v.ax, v.ay, v.far, v.want, v.why, v.x0, v.y0 = part, h1, ax, ay, far, want, why, px, py
        v.touch, v.stands = math.min(mk.on_left, mk.on_right), math.max(mk.on_left, mk.on_right)
        -- what the piece goes by itself; the rest of the way comes while he flies
        local ch, sh = math.cos(h1), math.sin(h1)
        local x0, y0 = M_hips(c, 0.0, mir)
        local x1, y1 = M_hips(c, mk.free, mir)
        x1, y1 = x1 - x0, y1 - y0
        v.ex, v.ey = ax * far - (x1 * ch - y1 * sh), ay * far - (x1 * sh + y1 * ch)
        v.rx, v.ry = v.ex, v.ey
        -- the way he is moving already goes over into it
        x1, y1 = M_hips(c, 0.034, mir)
        x1, y1 = (x1 - x0) / 0.034, (y1 - y0) / 0.034
        v.gx, v.gy = clamp(f.vx, -7.0, 7.0) - (x1 * ch - y1 * sh), clamp(f.vy, -7.0, 7.0) - (x1 * sh + y1 * ch)
        for side, leg in pairs(LEG) do
            local left = (side == "l") ~= mir
            leg.a, leg.on, leg.free = left and mk.left or mk.right, left and mk.on_left or mk.on_right, true
            leg.b = math.min(leg.on - 0.02, leg.a + 0.17)
            if leg.up > 0.0 then leg.a = leg.a * (1.0 - leg.up) end
        end
        if not f.on then f.w, f.ramp = 0.0, 0.0 end
        f.on, f.phase, f.hit, f.out, f.hold, f.hand, f.limb, f.who, f.probe, f.own = true, "dodge", false, nil, 0.0, nil, nil, nil, nil, nil
        f.real, f.after, f.struck, f.safe = 0.0, 0.0, false, true
        f.lands = f.lands or 1.0                                                 -- (the guard after it asks for that, and there may not have been a strike yet)
        if f.could or f.threat then f.last = math.max(f.last, 1.5) end           -- only while there is somebody to dodge: else A would never be the game's again
        local b = f.second
        if b and b.threat and b.phase ~= "blow" then b.past, b.old_x, b.old_y = (b.x - px) ^ 2 + (b.y - py) ^ 2 < 2.5 ^ 2 and "misses" or "stops", px, py end
        local a = f.foe                                                          -- who is close to him strikes now, at where he stood. Who isn't gives it up
        if a and a.threat and not a.own and a.phase ~= "blow" then a.past, a.old_x, a.old_y = (a.x - px) ^ 2 + (a.y - py) ^ 2 < 2.5 ^ 2 and "misses" or "stops", px, py end
        v.foe = a and a.threat and a.h or nil
        v.run, v.told, v.puff, v.count = nil, false, false, (v.count or 0) + 1
        v.spot, v.walked = nil, nil
        fx.cue("leap")
        if f.tell then f.tell("dodge", far) end
        return nil
    end
    -- A is his only while there is a fight. Held on after the dodge, it is the game's own again, and he sprints
    function f.asked(dt)
        if S.DODGE <= 0.0 then return end
        local held = vise.input.pad_is_down(S.DODGE_PAD) == true and not (menu_open and vise.time.clock() - menu_open < 2.5)
        local wants = held and not v.held or vise.input.just_pressed(S.DODGE_KEY) == true
        v.held = held
        v.breath = math.max(0.0, v.breath - dt)
        if v.watch and f.lx then f.ran(f.lx, f.ly, dt) end
        if v.breath <= 0.0 and not (f.on and f.phase == "dodge") then v.row = 0 end
        if not (f.on and not f.hit and (f.phase == "strike" or f.phase == "dodge")) and v.breath <= 0.0 then v.queue = math.max(0.0, v.queue - dt) end
        if wants and (f.on and not f.out and f.phase ~= "dodge" and f.phase ~= "guard" or (f.near > 0 or f.threat and f.threat.gun) and (f.last > 0.0 or f.threat)) then
            v.queue, v.mine, v.way = f.on and S.BUFFER or 0.25, held, nil
            local sx, sy = d.stick()
            local much = math.sqrt(sx * sx + sy * sy)
            local cam = much > 0.35 and d.camera() or nil
            if cam then
                local c, s = math.cos(cam.heading), math.sin(cam.heading)
                v.way = { (sx * c - sy * s) / much, (sx * s + sy * c) / much }
            end
        end
    end
    function f.evade(ped, px, py, pz, calm)
        if v.mine and not v.held then v.mine = nil end
        if v.mine then
            if v.queue > 0.0 or f.on and f.phase == "dodge" and not f.out and not v.run then if first("buttons") then hold(SPRINT) end else v.mine = nil end
        end
        if v.queue <= 0.0 or v.row >= 2 and v.breath > 0.0 then return end       -- two in a row, then he has to breathe
        local can = not f.on and calm or f.on and (f.out or f.phase == "guard" or f.phase == "hurt" and f.hold > 0.135 or (f.phase == "dodge" or f.phase == "take") and f.hit or f.phase == "strike" and f.hit and f.after >= S.PAUSE)
        if not can then return end
        v.queue = 0.0
        local no = leap(ped, px, py, pz)
        if no then
            v.mine = nil
            v.no = (v.no or 0) + 1
            if v.no <= 12 then log("fight: no dodge, " .. no) end
        else v.row = v.row >= 2 and 1 or v.row + 1 end
    end
    -- Down again with the stick held: he keeps his speed and is moved on for a moment, while the game's own run starts under it. As soon as that is as
    -- fast, it has him alone
    function f.run_on(ped, px, py, pz, dt)
        local r = v.run
        local gx, gy = px - r.x, py - r.y
        r.own = dt > 0.0 and (gx * r.ux + gy * r.uy) / dt or 0.0                 -- how fast the game moves him by itself
        local fast = (v.held and vise.input.pad_is_down(S.DODGE_PAD) == true and 4.6 or 3.3) * r.far
        local k = 1.0 - math.exp(-9.0 * dt)
        r.vx, r.vy = r.vx + (r.ux * fast - r.vx) * k, r.vy + (r.uy * fast - r.vy) * k
        local x, y = r.x + r.vx * dt, r.y + r.vy * dt
        local l = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
        local go = r.own < r.vx * r.ux + r.vy * r.uy and l < 0.5
        local _, _, gz = nil, nil, nil
        if go then
            _, _, gz = d.raycast(ped, x, y, f.level + 1.35, x, y, f.level - 1.0, 17)
            go = gz and math.abs(gz - f.level) < 0.45 and not d.raycast(ped, px, py, pz, x + r.ux * 0.35, y + r.uy * 0.35, pz, 19)
                and not d.raycast(ped, x + r.uy * 0.3, y - r.ux * 0.3, pz, x - r.uy * 0.3, y + r.ux * 0.3, pz, 19)      -- nor along a wall with his shoulder in it
            for i = 1, f.near do
                local p = f.people[i]
                local dx, dy = p.x - x, p.y - y
                if dx * dx + dy * dy < 0.25 and dx * r.ux + dy * r.uy > 0.0 and not f.down[p.h] then go = false end
            end
        end
        if go then
            f.level = f.level + (gz - f.level) * (1.0 - math.exp(-28.0 * dt))
            f.x, f.y, f.z, r.x, r.y = x, y, f.level + 1.0 + f.rest, x, y
            f.put = (f.put or 0) + 1
            if first("queue") then game("ENTITY::_SET_ENTITY_COORDS_NO_OFFSET_DEFERRED", "h,v3,b,b,b,f32->", ped, x, y, f.z, false, true, true, -1.0)
            else d.place(ped, x, y, f.z) end
        else r.x, f.level, f.x, f.y, f.z = nil, nil, px, py, pz end
        look_there(ped, dt, true)
    end
    -- Down, and in his guard: for a moment he is held on the spot where he landed. A run the game was in the middle of when he jumped off would carry him on
    function f.rest_here(ped, px, py, pz, dt)
        local o = v.spot
        o.time = o.time + dt
        o.pulled = math.max(o.pulled, math.sqrt((px - o.x) ^ 2 + (py - o.y) ^ 2))
        if o.time > 0.30 or o.pulled > 0.6 or not f.level then
            v.spot, v.rested = nil, (v.rested or 0) + 1
            if v.rested <= 12 or o.pulled > 0.10 and v.rested <= 40 then log(string.format("fight: after the dodge he stands in his guard%s", o.pulled > 0.05 and string.format(", the game pulled him %.2f m, he was held", o.pulled) or "")) end
            return false
        end
        f.x, f.y, f.z = o.x, o.y, f.level + 1.0 + f.rest
        move_to(ped, px, py, pz, o.x, o.y, f.z, dt)
        if f.on then look_there(ped, dt, true) end
        return true
    end
    -- for the log: does he really run on? If the game stands still twice, he is let go as after a strike, and that is it
    function f.ran(px, py, dt)
        local w = v.watch
        w.time = w.time + dt
        if f.on then v.watch = nil; return end
        if w.time < 0.20 then return end
        v.watch = nil
        local sx, sy = d.stick()
        if sx * sx + sy * sy < 0.5 then return end
        local fast = math.sqrt((px - w.x) ^ 2 + (py - w.y) ^ 2) / w.time
        v.stood = fast < 1.8 and w.own < 0.4 and (v.stood or 0) + 1 or 0
        v.ran = (v.ran or 0) + 1
        if v.ran <= 12 or v.stood > 0 and v.stood < 3 then log(string.format("fight: out of the dodge he runs on at %.1f m/s, the game had %.1f when it took over", fast, w.own)) end
        if v.stood >= 2 then v.runs = false; log("fight: that doesn't work here, from now on he stands for a moment after a dodge") end
    end
    -- every frame of it
    function f.evading(ped, px, py, pz, dt)
        local c, mk = f.clip, f.clip.marks
        local step = dt * S.SPEED
        f.real, f.since, f.dt = f.real + step, f.since + step, dt
        local t = math.min(f.real, c.seconds)
        f.time = t
        local sx, sy = d.stick()
        local much = math.sqrt(sx * sx + sy * sy)
        local walks = much > 0.3
        if not f.hit and t >= mk.free then                                       -- from here on anything else may take over
            f.hit = true
            v.breath = 0.25
            log(string.format("fight: dodge %d. %s, %.1f of %.1f m%s, free after %.2f s", v.count, v.part, math.sqrt((px - v.x0) ^ 2 + (py - v.y0) ^ 2), v.want, v.far < v.want - 0.05 and v.why and " (" .. v.why .. ")" or "", f.real))
        end
        f.safe = t < mk.free + 0.04
        if S.STAY > 0.0 then
            -- The stick gave the dodge its direction, and is still there when he comes down: that is no wish to run. He stays where he landed. Whoever still
            -- holds it when he is through with it walks off, the game's way, and whoever lets go of it in the middle of that is back in his guard
            if walks and not f.out and t >= mk.free + S.STAY then
                local cam = d.camera()
                f.out, f.aside, v.walked = 0.26, wrap((cam and wrap(cam.heading + math.atan2(-sx, sy)) or f.heading) - f.heading), true
            elseif f.out and v.walked and much < 0.2 and f.ramp > 0.25 then
                f.out, f.aside, f.left, v.walked = nil, nil, nil, nil
                ready(ped, px, py, pz)
                return
            elseif t >= c.seconds - 0.001 and not f.out then
                v.spot = { x = f.x or px, y = f.y or py, time = 0.0, pulled = 0.0 }
                ready(ped, px, py, pz)
            end
        elseif walks and not f.out and t >= v.touch + 0.02 then                  -- the stick is held: he goes straight on, and the game takes over on the way
            local cam = d.camera()
            local h = cam and wrap(cam.heading + math.atan2(-sx, sy)) or f.heading
            local ux, uy = -math.sin(h), math.cos(h)
            if v.runs ~= false and not f.edge and v.vx and ux * v.ax + uy * v.ay > 0.5 then
                f.out, f.aside = 0.34, wrap(h - f.heading)
                v.run = { x = px, y = py, vx = v.vx, vy = v.vy, ux = ux, uy = uy, own = 0.0, far = 1.0 - 0.6 * smooth((math.abs(f.aside) - 1.2) / 1.2) }
                for _, leg in pairs(LEG) do
                    if f.since > leg.on - 0.03 then                              -- the foot he stands on stays a moment longer
                        for i = 1, 7 do leg.from[i] = leg.now[i] end
                        leg.a, leg.b, leg.up, leg.q = f.since + 0.08, f.since + 0.24, 0.0, nil
                    end
                    leg.on = nil
                end
            elseif t >= mk.free then f.out, f.aside = 0.24, wrap(h - f.heading) end
        elseif t >= c.seconds - 0.001 and not f.out then ready(ped, px, py, pz) end
        if f.out and (f.left or math.abs(f.yaw)) > 0.7 and f.waits < 0.35 then f.waits = f.waits + dt
        else f.ramp = clamp(f.ramp + (f.out and -dt / f.out or dt / 0.11), 0.0, 1.0) end
        f.w = smooth(f.ramp)
        if f.out and f.ramp <= 0.0 then
            if v.run then v.watch = { time = 0.0, x = px, y = py, own = v.run.own } end
            f.stop()
            return
        end
        check(ped)
        if v.run and v.run.x then f.run_on(ped, px, py, pz, dt); return end
        if f.out or f.phase == "guard" then
            f.level, f.x, f.y, f.z = f.out and nil or f.level, px, py, pz
            look_there(ped, dt, true)
            return
        end
        f.turned = f.turn * smooth(t / (0.92 * v.touch))
        f.heading = wrap(f.h0 + f.turned)
        local ch, sh = math.cos(v.h1), math.sin(v.h1)
        local hx, hy = M_hips(c, t, f.mir)
        hx, hy = hx - f.home_x, hy - f.home_y
        local k, u = fly((t - mk.air) / (mk.down - mk.air)), math.min(1.0, t / v.touch)
        local go = v.touch * u * (1.0 - u) * (1.0 - u)
        local x, y = v.x0 + hx * ch - hy * sh + v.ex * k + v.gx * go, v.y0 + hx * sh + hy * ch + v.ey * k + v.gy * go
        v.rx, v.ry = v.ex * (1.0 - k), v.ey * (1.0 - k)
        for i = 1, f.near do                                                     -- somebody has run into his way
            local p = f.people[i]
            local dx, dy = p.x - x, p.y - y
            if not f.edge and dx * dx + dy * dy < 0.16 and dx * v.ax + dy * v.ay > 0.0 and not f.down[p.h] then f.edge = { px, py } end
        end
        if not f.edge then
            local s = (x - v.x0) * v.ax + (y - v.y0) * v.ay                      -- how high the ground is there: a kerb is a slope to him, not a jump
            local i = 1
            while i < v.n - 1 and v.s[i + 1] < s do i = i + 1 end
            local z = v.z[i] or f.level
            if v.n > i then z = z + (v.z[i + 1] - z) * clamp((s - v.s[i]) / math.max(0.01, v.s[i + 1] - v.s[i]), 0.0, 1.0) end
            local _, _, gz = d.raycast(ped, x, y, z + 1.35, x, y, z - 1.35, 17)
            if not gz or math.abs(gz - z) > 0.60 then f.edge = { px, py }
            else f.level = f.level + ((t > v.touch and gz or z) - f.level) * (1.0 - math.exp(-28.0 * dt)) end
        end
        if f.edge then x, y, v.rx, v.ry = f.edge[1], f.edge[2], 0.0, 0.0 end
        if f.x and dt > 0.0 then v.vx, v.vy = (x - f.x) / dt, (y - f.y) / dt end
        f.x, f.y, f.z = x, y, f.level + 1.0 + f.rest
        move_to(ped, px, py, pz, x, y, f.z, dt)
        if not f.on then return end
        look_there(ped, dt, false)
        if not v.puff and t >= v.touch then v.puff = true; fx.puff(x + v.ax * 0.2, y + v.ay * 0.2, f.level, 0.5, 0.7) end
    end
    end

    -- ===== for the other moves: the takedown out of the glide, the smoke bomb =====
    -- Is he free for something else? Not in a strike, a counter, a dodge or a hit
    function f.free() return not f.on or f.out ~= nil or f.phase == "guard" end
    -- Somebody has just been hit by something else, and that was enough for him: he is out like after the last strike. dx, dy: that way he goes. x, y, z: where
    function f.fell(ped, h, dx, dy, x, y, z, power)
        if f.down[h] or f.loose[h] or not alive(h) or not there(h) or game("PED::IS_PED_RAGDOLL", "h->b", h) == true then return false end
        local a, b, c = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if not a then return false end
        f.look, scan = 0.0, nil                                                  -- in the air nobody has counted them: who else is here now
        for _ = 1, 10 do look(ped, x, y, c, 0.0); if not scan then break end end
        local rec = left(h)
        f.count, f.last, f.walked = f.count + 1, S.LASTS, nil
        f.tell("hit", h, f.count)
        hurt(ped, h, rec, S.HEALTH, true)
        power = power or 1.0
        fx.hit(x, y, z, dx, dy, power + 0.3, true, 1.0)
        fx.cue("knockout")
        fx.jolt(1.25 * S.SHAKE)
        d.shake(220, 250)
        out(ped, h, dx, dy, a, b, c, power)
        f.tell("out", h, f.count)
        f.finish(ped, f.px or x, f.py or y, h, a, b, c)
        return true
    end
    -- He stands, and whatever had him has let go: into his guard, from the pose he has. false: there is nobody to fight with
    -- move, at: out of this move, from this moment on, all of him is in it now
    function f.enter(ped, px, py, pz, move, at)
        if f.near == 0 or f.no then return false end
        -- or move = a table of turns: out of these, and at = how much lower his hips are in them
        local given = type(move) == "table"
        local c = given and move or move and clips[move]
        if c then
            bones(ped)
            local up = at
            if not given then local _, _, u = M_hips(c, at, false); up = u end
            local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0
            for _, name in ipairs(list) do
                local q, e = shown[name], before[name]
                local x, y, z, w = M_turn(c, name, at, false)
                if x then q[1], q[2], q[3], q[4] = x, y, z, w end
                e[1], e[2], e[3], e[4] = q[1], q[2], q[3], q[4]
            end
            local ch, sh = math.cos(h), math.sin(h)
            for _, leg in pairs(LEG) do
                local x, y, z, qx, qy, qz, qw = recorded(c, at, false, leg, up)
                local n = leg.now
                n[1], n[2], n[3] = px + x * ch - y * sh, py + x * sh + y * ch, pz + z
                n[4], n[5], n[6], n[7] = mul(0.0, 0.0, math.sin(h * 0.5), math.cos(h * 0.5), qx, qy, qz, qw)
            end
            f.heading, f.yaw, f.level, f.up, f.up_was = h, 0.0, nil, up, up
            f.x, f.y, f.z = px, py, pz
            f.on, f.w, f.ramp = true, 1.0, 1.0
        end
        shared(ped, px, py, pz, f.on and f.w > 0.05)
        local again = f.on and f.w > 0.05
        play(ped, clips.guard, round(clips.guard), again, px, py, pz)
        LEG.l.a, LEG.l.b, LEG.l.free, LEG.r.a, LEG.r.b, LEG.r.free = 0.02, 0.26, false, 0.12, 0.38, false
        f.real, f.lands = f.real or 0.0, f.lands or 1.0
        if not again then f.w, f.ramp = 0.0, 0.0 end
        f.on, f.phase, f.hold, f.hit, f.out, f.hand, f.ped = true, "guard", 0.0, true, nil, nil, ped
        f.last = math.max(f.last, 2.0)
        return true
    end

    -- ===== the count, and slow motion on the last one =====
    -- What happens is told to whoever wants to know (f.events, functions(kind, a, b)): "hit" (who, how many in a row), "out" (who, how many),
    -- "last" (who, how many): that was the last one, "counter" (who), "dodge", "broken" (why, how many it was)
    f.events = {}
    -- one word at the right moment, for whoever listens (the voice)
    local function word(what) if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:moment", { what = what }) end end
    function f.tell(kind, a, b)
        if kind == "hit" then
            if d.struck then pcall(d.struck, a) end                              -- whoever marks targets wants to know who was hit
            if sides and sides.of(a) == "foe" then sides.hurt(a); if f.disarm and sides.with(a) == "gun" then f.disarm(a) end end      -- a gun at the first hit, a bat or a knife only when he is out
            if not f.fighting then f.fighting = true; word("fight_start") end
            if b == 10 then word("combo10") end
        elseif kind == "out" then word("ko") elseif kind == "counter" or kind == "dodge" or kind == "takedown" then word(kind) end
        if slow and (kind == "counter" or kind == "dodge") then slow.ease() end
        if show and S.COUNT > 0.0 then
            if kind == "hit" then show.count(b, S.COUNT, f.heavy); f.heavy = nil
            elseif kind == "counter" then f.heavy = true
            elseif kind == "last" then show.last()
            elseif kind == "broken" then show.over(a) end
        end
        for i = #f.events, 1, -1 do
            local fine, why = pcall(f.events[i], kind, a, b)
            if not fine then table.remove(f.events, i); log("fight: somebody who listens made a mistake and isn't told any more, " .. string.sub(tostring(why), 1, 120)) end
        end
    end
    f.word = word
    -- a batarang has hit somebody in the middle of a fight: that counts too
    function f.also(h)
        if S.COUNT <= 0.0 or f.last <= 0.0 and not f.on or f.down[h] then return end
        f.count, f.last = f.count + 1, math.max(f.last, S.LASTS)
        f.bladed = f.bladed or {}
        f.bladed[h] = f.now
        f.tell("hit", h, f.count)
    end
    -- Was h the last of them? Nobody else he has hit is still there (12 m), nobody else is at him, and he isn't on his way to the next one already.
    -- Gives back why not
    local function not_last(ped, px, py, h, x, y, z)
        for k = 1, 2 do
            for o, r in pairs(k == 1 and f.hurt or f.bladed or {}) do
                if o ~= h and not f.down[o] and (k == 1 and r.n > 0 and f.now - r.time or k == 2 and f.now - r or 99.0) < 30.0 and alive(o) and there(o) then
                    local a, b, c = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", o, true)
                    if a and (a - x) ^ 2 + (b - y) ^ 2 < 144.0 and math.abs(c - z) < 4.0 then return string.format("another one he has hit is still there, %.0f m away", math.sqrt((a - x) ^ 2 + (b - y) ^ 2)) end
                end
            end
        end
        if show.warned(h) then return "somebody is about to strike him" end
        for i = 1, f.near do
            local o = f.people[i].h
            if o ~= h and not f.down[o] and alive(o) and sides and sides.of(o) == "foe" then return "another robber is still there" end
            if o ~= h and not f.down[o] and alive(o) and first("combat") and game("PED::IS_PED_IN_COMBAT", "h,h->b", o, ped) == true then return "somebody else is fighting him" end
        end
        if f.queue > 0.0 and (choose(ped, px, py, z, f.press) or choose(ped, px, py, z, nil, true)) then return "he goes on" end
        return nil
    end
    -- somebody has just been knocked out
    function f.finish(ped, px, py, h, x, y, z, touch)                            -- touch: only a short one, not as slow (the takedown)
        if not show or S.SLOW <= 0.0 and S.COUNT <= 0.0 and #f.events == 0 then return end
        local why = not_last(ped, px, py, h, x, y, z)
        if why then log("fight: not the last one: " .. why); return end
        if S.SLOW > 0.0 and slow.start(touch and math.max(S.SLOW, 0.50) or S.SLOW, touch and math.min(S.SLOW_FOR, 0.45) or S.SLOW_FOR, ped) then
            -- the moment both of them stand still is as long as ever, or it would look like a still picture
            f.bite = slow.set
            if f.down[h].fly then f.down[h].fly.bite = slow.set end
            log("fight: the last one: slow motion")
        end
        f.tell("last", h, f.count)
    end
    function f.broken(why)
        if f.count > 0 then f.tell("broken", why, f.count) end
        f.count, f.flown, f.fist = 0, 0, 0
        if why then f.last = math.min(f.last, 1.0) end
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
            f.broken()
        end
        if f.last <= 0.0 and f.fighting then f.fighting = nil; f.word("fight_over") end
        f.him, f.px, f.py, f.pz, f.open = ped, px, py, pz, free and calm and not f.no
        tend(px, py, dt)
        if S.FIGHT_BACK > 0.0 then foes(ped, px, py, pz, dt) end
        if f.armed then f.armed.step(ped, px, py, pz, dt) end
        f.threat = f.foe and f.foe.threat and f.foe or f.armed and f.armed.at or nil                       -- who is about to strike: for the dodge
        fx.step(dt, f.near > 0)
        if show then show.step(f.last) end
        if slow and slow.on and not free and not f.flies then slow.off("something else has him") end      -- f.flies: the takedown out of the glide, that is a strike too
        local held = vise.input.pad_is_down(S.PAD) == true
        local wants = held and not f.held or vise.input.just_pressed(S.KEY) == true
        f.held = held
        if not (f.on and (f.phase == "strike" or f.phase == "dodge") and not f.hit) then f.queue = math.max(0.0, f.queue - dt) end      -- a press never gets old before the strike has landed
        if wants then f.queue, f.press = f.on and S.BUFFER or 0.25, nil end
        f.asked(dt)
        if f.take then f.take.asked(dt); f.take.look(dt) end
        if not free then
            if (f.hands or 0.0) > f.now then                                     -- he was aiming and pressed something: his hands are free in a moment, and the press counts
                if S.FIGHT_BACK > 0.0 and S.COUNTER > 0.0 then parry(dt) end
            else f.dodge.queue, f.meet = 0.0, nil end
            if f.on then f.stop("something else has him") end
            if f.take then f.take.want = 0.0 end
            return false
        end
        if f.checked ~= ped or f.no and f.now > (f.retry or 0.0) then f.no = nil end
        bones(ped)
        if f.no then
            if f.on then f.stop("his body can't be moved") end
            return false
        end
        crime(px, py, pz, dt)
        look(ped, px, py, pz, dt)
        local p, way = choose(ped, px, py, pz, f.queue > 0.0 and f.press or nil)
        if not p and (f.on or f.crooks) and f.queue > 0.0 then p = choose(ped, px, py, pz, nil, true) end      -- the stick points at nobody: then the closest one
        if f.goal then                                                           -- a certain one, pressed in the middle of a dodge
            if f.queue <= 0.0 or f.down[f.goal] or wants then f.goal = nil
            else for i = 1, f.near do if f.people[i].h == f.goal then p, way = f.people[i], nil end end end
        end
        if p and not f.hello then f.hello = true; d.say("Fight: press " .. S.PAD .. " near somebody"); log("fight: ready, " .. f.near .. " close by") end
        if wants and way then f.press = way end
        if wants and p and slow and slow.on then slow.ease() end                 -- on to the next one, at full speed
        if (p or f.on) and first("buttons") then                                 -- X is his fist now, not the game's jump or punch
            hold(JUMP)
            for _, b in ipairs(HITS) do hold(b) end
            if f.on and (not f.out or f.ramp > 0.6) and not (f.phase == "hurt" and f.hold > 0.135) and not (f.phase == "dodge" and f.dodge.run) then for _, b in ipairs(WALK) do hold(b) end end
        end
        if S.FIGHT_BACK > 0.0 and S.COUNTER > 0.0 then parry(dt) end
        if f.dodge.queue > 0.0 or f.dodge.mine then f.evade(ped, px, py, pz, calm) end
        local landed = f.on and f.phase == "strike" and f.hit and f.time >= f.clip.marks.hit + f.clip.marks.cut / S.NEXT
        local cut = landed or f.on and (f.phase == "guard" or f.out or f.phase == "hurt" and f.hold > 0.135 or f.phase == "dodge" and (f.hit or S.STAY > 0.0 and f.time >= f.dodge.stands) or f.phase == "take" and f.hit)
        if f.take and f.take.want > 0.0 and f.take.try(ped, px, py, pz, p, (f.on or calm) and (not f.on or cut or f.phase == "strike" and not f.hit and f.real < 0.30)) then f.parry, f.meet = 0.0, nil
        elseif (f.meet or f.phase == "slip") and answer(ped, px, py, pz, calm, cut) then
        elseif f.queue > 0.0 and p and (f.on or calm) and (not f.on or cut) then begin(ped, px, py, pz, p) end
        if f.barred and (f.on or not p or f.queue <= 0.0) then                   -- X, and nobody else he could go for either: say why nothing happens
            if not f.on and S.TELLS ~= 0 and f.now > (f.told_way or 0.0) then f.told_way = f.now + 3.0; d.say("Something is in the way", 2.0) end
            f.barred = nil
        end
        if not f.on then return false end
        f.ped = ped
        d.protect(ped, dt)
        if f.phase == "slip" or f.phase == "hurt" then shortly(ped, px, py, pz, dt); return f.on and f.phase == "slip" end
        if f.phase == "dodge" then f.evading(ped, px, py, pz, dt); return f.on and f.phase == "dodge" and not f.hit end
        if f.phase == "take" then f.take.step(ped, px, py, pz, dt); return f.on and f.phase == "take" and not f.hit end
        strike(ped, px, py, pz, dt)
        return f.on and f.phase == "strike" and not (f.hit and f.time >= f.clip.marks.hit + f.clip.marks.cut / S.NEXT)
    end
    function f.clear(ped)
        if slow then slow.off("everything stops") end
        if show then show.clear() end
        if f.take then f.take.clear() end
        if f.armed then f.armed.clear() end
        for h in pairs(f.shook) do pcall(vise.anim.pose.clear, h) end
        for h, v in pairs(f.down) do if v.fly and not v.fly.drop then limp(h, 14.0, 1) end end      -- in the middle of the last hit: he still goes down
        if f.testing then tested(false) end                                      -- nobody counts on from here, and it must not look like a crash
        fx.clear()
        if f.foe then over(f.foe, "everything stops") end
        if f.second then over(f.second, "everything stops") end
        f.second, f.locked, f.goal = nil, nil, nil
        f.foe, f.foe_next, f.meet, f.parry, f.could, f.quiet, f.mine, f.wild, f.brawl, f.threat = nil, nil, nil, 0.0, false, nil, nil, nil, nil, nil
        f.dodge.queue, f.dodge.row, f.dodge.mine, f.dodge.breath = 0.0, 0, nil, 0.0
        f.bladed = nil
        f.flesh, f.probe = {}, nil
        f.shook, f.last, f.count, f.lx, f.own, f.hip_l = {}, 0.0, 0, nil, nil, nil
        f.stop("everything stops")
    end
    function f.unload() if f.take then pcall(f.take.clear) end; tested(false) end      -- closed on purpose, not by a crash
    -- the takedown lies in files of its own. Without them there is none, and nothing else changes
    do
        local fine, why = pcall(function()
            local K, pair = require("batman_fight_takedown"), require("batman_fight_pair")
            f.lend = { set = S, first = first,                                       -- (the Batclaw uses it too)
                drawn = drawn,
                around = function(ped, x, y, z) f.look, scan = 0.0, nil; for _ = 1, 10 do look(ped, x, y, z, 0.0); if not scan then break end end end,
                clamp = clamp, smooth = smooth, wrap = wrap, alive = alive, there = there, left = left, able = able, hurt = hurt, flesh = flesh, limp = limp, slide = slide, pose_of = pose_of,
                shared = shared, play = play, set_off = set_off, ready = ready, move_to = move_to, look_there = look_there, recorded = recorded, hips = M_hips, legs = LEG,
                menu = function() return menu_open ~= nil and vise.time.clock() - menu_open < 2.5 end,
                -- whoever was about to strike lets it be, and nobody begins for so long
                others = function(h, long)
                    for i = 1, 2 do
                        local a = i == 1 and f.foe or f.second
                        if a and a.threat and not a.own and a.h ~= h and a.phase ~= "blow" then a.past, a.why, a.old_x, a.old_y = "stops", "he waits", f.px, f.py end
                    end
                    f.foe_wait = math.max(f.foe_wait or 0.0, long)
                end }
            f.take = K.new(f, f.lend, d, pair)
        end)
        if not fine then log("fight: no takedowns, " .. string.sub(tostring(why), 1, 120)) end
    end
    if sides then
        local fine, why = pcall(function() f.armed = require("batman_fight_armed").new(f, d, sides, show, first, S) end)
        if not fine then log("fight: no robbers with weapons, " .. string.sub(tostring(why), 1, 120)) end
    end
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
