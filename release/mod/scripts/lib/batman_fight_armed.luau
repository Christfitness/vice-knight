-- Robbers with weapons in the fight. Somebody with a gun aims at him, the sign goes up over him, and then he shoots: once, at the place
-- where Batman was a moment ago. So whoever moves or dodges isn't hit. A strike, a batarang or the claw takes the weapon out of his hand.
-- Only for the robbers of a crime (batman_sides.luau). Without a crime nothing in here runs.
local G = {}
G.set = {
    GUN = 1,                -- 0 = robbers with a gun are left to the game: they shoot when they like, without a sign
    WARNING = 1.25,         -- from the sign to the shot (seconds)
    FLASH = 0.40,           -- the last bit of it, the sign flashes up: now get out of the way (seconds)
    PAUSE = 2.6,            -- from one shot to the next, about. With Easy half as long again, with Hard a third less
    REACH = 22.0,           -- from further away he comes closer first (metres)
    HURTS = 10,             -- what a shot that hits takes from him. 0 = nothing
    WIDE = 0.20,            -- it hits when it passes this near to the middle of him (metres). A step to the side is enough to get away
    LEFT = 60,              -- never below this health: a robber doesn't kill him
    MOVES = 2,              -- after so many shots from one spot he runs a few metres to the side and aims from there. 0 = he stays
    STEP = 1,               -- something thin is in the line, a lamp post or a sign: he takes a step or two to the side, to where the line is free. 0 = as before
    LATE = 0.20,            -- he shoots where Batman was so long ago (seconds)
}
local AIM = { "gameplay@ai_combat@amb_m@shortarm@aggro@standing@aim@idle@stance_lw", "idle_v01" }
local PISTOL = 0x1B06D571                            -- weapon_pistol
local NOBODY = string.rep("\0", 16)

function G.new(f, d, sides, show, first, fight)      -- fight: the fight's own set table (HARD)
    local S, game, log = G.set, d.game, d.log
    local A = { shots = 0 }
    local men, trail, asked = {}, {}, false          -- men: h > what he is at
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function wrap(a) return (a + math.pi) % (2.0 * math.pi) - math.pi end
    local function there(h) return vise.native.handle_valid(h) and game("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true) ~= true end
    local function pause() return S.PAUSE * (0.75 + 0.5 * math.random()) * (fight.HARD >= 2 and 0.67 or fight.HARD < 1 and 1.5 or 1.0) end

    -- How somebody lets go of what he has in his hand isn't written down for this game, and the first way didn't do it. So they are tried one after
    -- the other, a third of a second apart, until he is unarmed; the one that did it comes first the next time, also after a restart
    local WAYS = {
        { "drops it, 1", function(h) game("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", h, true, 0, true, true) end },
        { "drops all, 1", function(h) game("WEAPON::_MAKE_PED_DROP_ALL_WEAPONS", "h,b,b->", h, false, false) end },
        { "drops it, 2", function(h) game("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", h, false, 0, false, false) end },
        { "drops all, 2", function(h) game("WEAPON::_MAKE_PED_DROP_ALL_WEAPONS", "h,b,b->", h, true, false) end },
        { "taken away", function(h) for i = 1, 3 do game("WEAPON::_REMOVE_ALL_PED_WEAPONS_OF_CATEGORY", "h,i32,u32->", h, i, 0) end end },
        { "empty hands", function(h) game("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", h, 0xA2719263, true, 0, false, false, 0) end },      -- weapon_unarmed
    }
    A.way = tonumber(vise.storage.get("fight_drop_way") or "") or 1
    if not WAYS[A.way] then A.way = 1 end
    local after = {}                                                             -- h > so long until he goes on with his fists
    local empty = {}                                                             -- h > { n = which way, tried = how many, wait }
    local function armed(h) return game("WEAPON::IS_PED_ARMED", "h,i32->b", h, 7) == true end
    local function try(h, e)
        if first("drop_" .. e.n) == true then WAYS[e.n][2](h) end
        e.wait, e.tried = 0.33, e.tried + 1
    end
    -- Batman takes no guns: what a robber has dropped lies there for a moment and is gone then, before the game can offer it to him
    local lies = {}
    local function crook_(h) return sides.of(h) == "foe" end
    local function tidy(dt)
        for i = #lies, 1, -1 do
            local q = lies[i]
            q.wait = q.wait - dt
            if q.wait <= 0.0 then
                table.remove(lies, i)
                local is = vise.native.handle_valid(q.h) and game("ENTITY::DOES_ENTITY_EXIST", "h->b", q.h) == true
                A.tidied = (A.tidied or 0) + 1
                if A.tidied <= 12 then log("fight: his weapon on the ground " .. (is and "is taken away" or "is another thing now, it stays")) end
                if is and first("robber_tidy") == true then game("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(q.h)) end
            end
        end
    end
    local function emptied(dt)
        tidy(dt)
        for h, e in pairs(empty) do
            e.wait = e.wait - dt
            if e.wait <= 0.0 then
                if not vise.native.handle_valid(h) or game("ENTITY::DOES_ENTITY_EXIST", "h->b", h) ~= true then empty[h] = nil
                elseif not armed(h) then
                    empty[h] = nil
                    A.gone = (A.gone or 0) + 1
                    if A.gone <= 20 then log(string.format("fight: his weapon is gone (%s, try %d)", WAYS[e.n][1], e.tried)) end
                    if crook_(h) and e.thing then lies[#lies + 1] = { h = e.thing, wait = 2.5 } end
                    if A.way ~= e.n then A.way = e.n; vise.storage.set("fight_drop_way", tostring(e.n)) end
                elseif e.tried >= #WAYS then empty[h] = nil; log("fight: his weapon is still in his hand, nothing takes it")
                else e.n = e.n % #WAYS + 1; try(h, e) end
            end
        end
    end
    -- his weapon is gone. true: he had one. For everybody who takes one away: the strikes, the batarangs, the claw
    function f.disarm(h)
        local crook = sides.of(h) == "foe"
        if not vise.native.handle_valid(h) or first("armed") ~= true or not armed(h) then
            if crook then sides.drop(h) end
            return false
        end
        if not empty[h] then
            local thing = game("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", h, 0)
            empty[h] = { n = A.way, tried = 0, thing = type(thing) == "string" and vise.native.handle_valid(thing) and thing or nil }
            try(h, empty[h])
        end
        local m = men[h]
        if m then men[h] = nil; vise.anim.stop(h, AIM[1], AIM[2], 6.0) end
        if crook then
            sides.drop(h)
            if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:disarm", { h = h }) end
            if m and not f.down[h] and there(h) and f.him then after[h] = 0.9 end      -- from now on with his fists
        end
        return true
    end

    -- is somebody else close to the line of the shot? Then he waits
    local function risky(h, x, y, z, tx, ty, tz, wide, on)                       -- wide: so near (0.7 m), on: so far behind the end it still counts (7 m)
        local dx, dy, dz = tx - x, ty - y, tz - z
        local l = math.max(0.1, math.sqrt(dx * dx + dy * dy + dz * dz))
        local function near(o)
            if o == h or o == f.him or not vise.native.handle_valid(o) then return false end
            local a, b, c = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", o, true)
            if not a or a == 0.0 and b == 0.0 then return false end
            local t = ((a - x) * dx + (b - y) * dy + (c - z) * dz) / l
            if t < 0.3 or t > l + (on or 7.0) then return false end                      -- a bullet flies on behind him
            return (a - x - dx / l * t) ^ 2 + (b - y - dy / l * t) ^ 2 + (c - z - dz / l * t) ^ 2 < (wide or 0.7) ^ 2
        end
        for o in pairs(sides.all()) do if near(o) then return true end end
        for i = 1, f.near do if near(f.people[i].h) then return true end end
        return false
    end
    local function muzzle(h, m, x, y, z)
        if m.hand == nil then m.hand = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", h, vise.joaat("skel_r_hand")) or -1 end
        if m.hand >= 0 then
            local a, b, c = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, m.hand)
            if a and (a - x) ^ 2 + (b - y) ^ 2 < 1.5 then return a, b, c end
        end
        return x, y, z + 0.45
    end
    local function shoot(h, m, x, y, z)
        local at = trail[1] or { f.px, f.py, f.pz }                              -- where he was
        local tx, ty, tz = at[1], at[2], at[3] + 0.15
        local safe = f.safe or f.on and (f.phase == "take" or f.phase == "dodge" or f.phase == "slip")
        local ax, ay, az = muzzle(h, m, x, y, z)
        local moved = math.sqrt((f.px - tx) ^ 2 + (f.py - ty) ^ 2)
        if safe then                                                             -- he dodges: a metre past him, on the side he comes from
            local u, v = f.px - ax, f.py - ay
            local k = math.max(0.5, math.sqrt(u * u + v * v))
            u, v = -v / k, u / k
            if f.vx * u + f.vy * v > 0.0 then u, v = -u, -v end
            tx, ty = f.px + u, f.py + v
        end
        local dx, dy, dz = tx - ax, ty - ay, tz - az
        local l = math.max(0.5, math.sqrt(dx * dx + dy * dy + dz * dz))
        dx, dy, dz = dx / l, dy / l, dz / l
        if risky(h, ax, ay, az, tx, ty, tz) then return end                      -- this very line, not the one to where he is now
        -- The bullet a script fires is seen and never does him any harm (tried in the game, 10 of 10). So whether it hits is worked out here: how near it
        -- passes the middle of him, and whether anything is in between
        local health = game("ENTITY::GET_ENTITY_HEALTH", "h->i32", f.him) or 100
        local u, v = f.px - ax, f.py - ay
        local past = math.abs(u * dy - v * dx) / math.max(0.05, math.sqrt(dx * dx + dy * dy))
        local hits = not safe and past < S.WIDE and u * dx + v * dy > 0.0 and not d.raycast(h, ax + dx * 0.4, ay + dy * 0.4, az, f.px - dx * 0.4, f.py - dy * 0.4, f.pz + 0.15, 19)
        if first("robber_shot") ~= true then return end
        A.shots = A.shots + 1
        game("MISC::SHOOT_SINGLE_BULLET_BETWEEN_COORDS", "v3,v3,i32,b,u32,h,b,f32,b->", ax + dx * 0.35, ay + dy * 0.35, az + dz * 0.35, ax + dx * (l + 6.0), ay + dy * (l + 6.0), az + dz * (l + 6.0), 0, true, PISTOL, NOBODY, true, -1.0, false)
        local much = hits and S.HURTS > 0 and health - S.HURTS >= S.LEFT and first("robber_hurts") == true and math.floor(S.HURTS) or 0
        if much > 0 then game("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", f.him, much, 0, h, true, 0x5595784F) end      -- the game's own way, so whoever can't be hurt isn't
        if hits then                                                             -- and he feels it
            f.fx.cue("punch_body")
            f.fx.jolt(0.45)
            d.shake(140, 170)
            f.broken("hit")
        end
        A.hit = { was = health, wait = 3, far = l, moved = moved, safe = safe, n = A.shots, hits = hits, much = much }
    end

    -- a few metres to the side, where there is ground and nothing in the way. The task takes its numbers as one block, two in each cell
    local block = buffer.create(80)
    -- from there, is the line to Batman free? As wide as he holds the gun to the side of him, and nobody near it
    local function line(h, x, y, z, px, py, pz)
        local dx, dy = px - x, py - y
        local l = math.max(0.1, math.sqrt(dx * dx + dy * dy))
        for i = -1, 1 do
            local ax, ay = x - dy / l * 0.3 * i, y + dx / l * 0.3 * i
            if d.raycast(h, ax, ay, z + 0.5, px, py, pz + 0.4, 19) then return false end
        end
        return not risky(h, x, y, z, px, py, pz)
    end
    local function aside(h, m, x, y, z, px, py, near)                            -- near: Batman's height. Only a step or two, to where the line is free
        if first("robber_step") ~= true then return false end
        local dx, dy = px - x, py - y
        local l = math.max(0.1, math.sqrt(dx * dx + dy * dy))
        dx, dy = dx / l, dy / l
        local side = math.random() < 0.5 and 1.0 or -1.0
        for i = 1, 4 do
            local k = (near and i % 2 == 1 or not near and i < 3) and side or -side
            local far = near and (i < 3 and 1.2 or 2.2) or i % 2 == 1 and 4.5 or 3.0
            local back = not near and l < 4.0 and -2.0 or 0.0                           -- too close: away from him as well
            local tx, ty = x - dy * k * far + dx * back, y + dx * k * far + dy * back
            local _, _, gz = d.raycast(h, tx, ty, z + 0.6, tx, ty, z - 2.4, 17)
            if gz and math.abs(gz - (z - 1.0)) < 0.5 and not risky(h, x, y, z, tx, ty, z, 1.1, 0.9) and not d.raycast(h, x, y, z + 0.2, tx, ty, z + 0.2, 19) and not d.raycast(h, x, y, z - 0.4, tx, ty, z - 0.4, 19)
                and (not near or line(h, tx, ty, gz + 1.0, px, py, near)) then
                buffer.fill(block, 0, 0)
                buffer.writef32(block, 0, tx); buffer.writef32(block, 4, ty); buffer.writef32(block, 8, gz + 1.0)
                buffer.writef32(block, 16, near and 1.0 or 2.0); buffer.writei32(block, 20, 3500); buffer.writeu8(block, 24, 1); buffer.writef32(block, 32, 40000.0)      -- runs, at most 3.5 s, stops there, may look anywhere
                local c = {}
                for i = 0, 9 do c[i + 1] = string.format("0x%08X%08X", buffer.readu32(block, i * 8 + 4), buffer.readu32(block, i * 8)) end
                vise.anim.stop(h, AIM[1], AIM[2], 5.0)
                game("TASK::TASK_GO_STRAIGHT_TO_COORD", "h,u64,u64,u64,u64,u64,u64,u64,u64,u64,u64->", h, table.unpack(c))
                m.aims, m.to, m.shots = nil, { tx, ty, f.now + (near and 2.5 or 3.5), near and 0.09 or 0.5 }, 0
                A.steps = (A.steps or 0) + 1
                if A.steps <= 12 then log(string.format("fight: the gunman goes %.1f m to the side%s", far, near and ", something is in his line" or "")) end
                return true
            end
        end
        if not near then m.shots = 0 end
        return false
    end

    -- he is told to run (or has nothing to do with it any more): from here on he gets no sign, no shot and no task from this
    local function free(h, m)
        men[h], after[h] = nil, nil
        if not there(h) then return end
        if m.aims and not f.shook[h] and vise.anim.is_playing(h, AIM[1], AIM[2]) ~= false then vise.anim.stop(h, AIM[1], AIM[2], 5.0) end
        if sides.of(h) ~= "foe" then return end
        A.freed = (A.freed or 0) + 1
        if A.freed <= 12 then log(string.format("fight: the gunman runs now and is let go, %d shots so far", A.shots)) end
    end
    -- every frame, from the fight
    function A.step(ped, px, py, pz, dt)
        trail[#trail + 1] = { px, py, pz, f.now }
        while #trail > 1 and f.now - trail[1][4] > S.LATE do table.remove(trail, 1) end
        emptied(dt)
        for h, wait in pairs(after) do
            after[h] = wait - dt
            if wait <= 0.0 and not empty[h] and not f.shook[h] then                                 -- never while he still has it: then he would shoot as the game likes
                after[h] = nil
                if there(h) and not f.down[h] and sides.of(h) == "foe" and sides.fights(h) and not armed(h) then game("TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", h, ped, 0, 16, 0, 0) end
            end
        end
        if A.hit then
            local q = A.hit
            q.wait = q.wait - 1
            if q.wait <= 0 then
                A.hit = nil
                local now = game("ENTITY::GET_ENTITY_HEALTH", "h->i32", ped) or q.was
                if q.n <= 30 then log(string.format("fight: shot %d from %.1f m, he had moved %.2f m: %s", q.n, q.far, q.moved, q.hits and string.format("it hits him, health %d > %d%s", q.was, now, now < q.was and "" or q.much > 0 and ", but the game takes nothing" or ", he is spared") or q.safe and "past him, he was dodging" or "it misses")) end
            end
        end
        if S.GUN == 0 or sides.n == 0 then
            A.at = nil
            for h in pairs(men) do men[h] = nil end
            return
        end
        -- whoever is about to shoot: the dodge asks for that, and he keeps his eyes on him
        A.at = nil
        for h, m in pairs(men) do if not sides.fights(h) then free(h, m) end end
        for h, m in pairs(men) do if m.sign and m.x then A.at = { h = h, x = m.x, y = m.y, gun = true, threat = true } end end
        -- at most two signs at once, and only one of them a gun
        local busy = 0
        if f.foe and f.foe.threat then busy = busy + 1 end
        if f.second and f.second.threat then busy = busy + 1 end
        for _, m in pairs(men) do if m.sign then busy = 9 end end
        for h, p in pairs(sides.all()) do
            local m = men[h]
            if p.side ~= "foe" or p.with ~= "gun" or not p.fights or f.down[h] or f.shook[h] or not there(h) then
                if m then men[h] = nil end
            elseif game("PED::IS_PED_RAGDOLL", "h->b", h) == true then if m then m.sign, m.aims = nil, nil end
            else
                if not m then m = { wait = 0.9 + 0.8 * math.random(), born = f.now }; men[h] = m end
                if not asked then asked = true; if vise.anim.dict_exists(AIM[1]) == true then vise.anim.request_dict(AIM[1]) end end
                local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
                m.x, m.y = x, y
                local dx, dy = px - x, py - y
                local l = math.max(0.05, math.sqrt(dx * dx + dy * dy))
                m.ray = (m.ray or 0.0) - dt
                if m.ray <= 0.0 then
                    m.ray = 0.15
                    m.thing = l < S.REACH and d.raycast(h, x, y, z + 0.5, px, py, pz + 0.4, 19) ~= nil
                    m.sees = l < S.REACH and not m.thing and not (f.blind and f.blind(h, x, y, z))
                end
                if m.to then                                                     -- on his way to another spot
                    if (x - m.to[1]) ^ 2 + (y - m.to[2]) ^ 2 < m.to[4] or f.now > m.to[3] then
                        m.to, m.wait = nil, math.max(m.wait or 0.0, 0.7)
                        game("TASK::TASK_STAND_STILL", "h,i32->", h, 60000)
                    end
                elseif not m.sees and not m.sign then                                -- he looks for a place from which he can see him
                    if (m.walks or 0.0) < f.now then
                        if m.aims then vise.anim.stop(h, AIM[1], AIM[2], 5.0); m.aims = nil end
                        m.walks = f.now + 2.5
                        if not (S.STEP ~= 0 and m.thing and aside(h, m, x, y, z, px, py, pz)) then game("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", h, ped, 4000, 6.0, 1.6) end
                    end
                else
                    if not m.aims and vise.anim.has_dict_loaded(AIM[1]) == true then
                        m.aims, m.walks = true, nil
                        vise.anim.play(h, AIM[1], AIM[2], { blend_in = 0.25, blend_out = 0.2, loop = true, timeout = 0.5 })
                    end
                    local face = game("ENTITY::GET_ENTITY_HEADING", "h->f32", h) or 0.0
                    local off = wrap(math.atan2(-dx, dy) - face)
                    if math.abs(off) > 0.015 then game("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, wrap(face + clamp(off, -3.5 * dt, 3.5 * dt))) end
                    if m.sign then
                        m.sign = m.sign + dt
                        if not m.sees or not f.open and not f.on or f.on and f.phase == "take" then m.sign, m.wait = nil, 0.8      -- he is behind something, or nobody shoots into this
                        else
                            local left = S.WARNING - m.sign
                            if show then show.sign(h, clamp(m.sign / S.WARNING, 0.0, 1.0), 1.12, left <= S.FLASH) end
                            if left <= 0.0 then
                                m.sign, m.wait = nil, pause()
                                shoot(h, m, x, y, z)
                                m.shots = (m.shots or 0) + 1
                                if S.MOVES > 0 and m.shots >= S.MOVES then m.step = 0.45 end      -- a moment after the shot
                            end
                        end
                    else
                        m.wait = m.wait - dt
                        if m.step then
                            m.step = m.step - dt
                            if m.step <= 0.0 then m.step = nil; aside(h, m, x, y, z, px, py) end
                        elseif m.wait <= 0.0 and m.aims and busy < 2 and math.abs(off) < 0.25 and f.open and not (f.on and f.phase == "take") then
                            if not risky(h, x, y, z, px, py, pz) then m.sign, m.shut, busy = 0.0, nil, 9
                            else                                                 -- somebody is in between: after a while he comes round
                                m.wait, m.shut = 0.4, (m.shut or 0) + 1
                                if m.shut >= 6 then m.shut, m.sees, m.ray = nil, false, 1.5 end
                            end
                        end
                    end
                end
            end
        end
    end
    sides.armed = S.GUN ~= 0
    function A.clear()
        for h, m in pairs(men) do if m.aims and vise.native.handle_valid(h) then pcall(vise.anim.stop, h, AIM[1], AIM[2], 5.0) end end
        men, trail, empty, after, lies, A.hit, A.at = {}, {}, {}, {}, {}, nil, nil
    end
    return A
end
return G
