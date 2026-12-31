-- What people do in a crime, with their bodies: hold up, hand over, hit, kick, cower, get up, thank.
-- All of it is the game's own recorded motion. This file only brings two people to their places, starts both in the same frame,
-- and lets go of them cleanly. It makes and deletes nobody: the director (batman_crimes.luau) does that.
-- How to call it: play, state, stop, step, robber, victim, fight, flee, out, forget
local A = {}
A.set = {
    ACTS = 1,               -- 0 = none of it: can[...] is empty, and the director uses the game's plain tasks
    WALK = 3.0,             -- so long the two may take to get to their places (seconds)
    LOAD = 10.0,            -- so long the motion may take to load
    CLOSE = 0.07,           -- they stand right for it when they are this near to the distance the act wants (metres)
    BLEND = 0.28,           -- from one move into the next (seconds)
    KICKS = 1.5,            -- in a beating: from one kick to the next, whoever kicks (seconds, about)
    AGAIN = 6.0,            -- in a hold-up: so often the robber jabs at the victim, about. 0 = never
}

-- ===== the motion: { dictionary, clip, seconds } =====
local PED, HIT = "gameplay@interaction_ped@", "gameplay@melee@"
local FOOT, KNEES, ASS, LOW = PED .. "intimidation@on_foot@", PED .. "intimidation@on_knees@", PED .. "intimidation@on_ass@", PED .. "cower@ground@pose_a@"
local TOSS = PED .. "handover@robbery@victim@toss_close@default_01@rh@stand@"
local HURT = HIT .. "unarmed@hit_reacts@robbery@"
local HANDS = { { FOOT .. "idle_hostage@var_a", "idle", 13.33 }, { FOOT .. "idle_hostage@var_b", "idle", 13.33 }, { FOOT .. "idle_hostage@var_d", "idle", 13.33 } }
local SCARE = { { FOOT .. "react@timid@high@in_place@fwd", "react_c", 3.4 }, { FOOT .. "react@timid@high@in_place@fwd", "react_f", 2.8 }, { FOOT .. "react@timid@high@in_place@fwd", "react_i", 3.4 } }
local FLINCH = { { FOOT .. "flinch", "flinch_a", 2.9 }, { FOOT .. "flinch", "flinch_c", 2.9 }, { FOOT .. "flinch", "flinch_f", 2.9 } }
local HUNKER = { { ASS .. "idle_hunker@var_a", "idle", 11.1 }, { ASS .. "idle_hunker@var_b", "idle", 10.2 } }
-- what the robber has in his hand decides how he stands and strikes
local function with(kind, aim, slap, jab, near, there)      -- near: from so far his strike reaches the face (metres), there: so long after its start it does
    local d = HIT .. kind .. "@chr_base_male@escalation_robbery"
    return { aim = aim, near = near, there = there, slap = { d, slap[1], slap[2] }, jab = { d, jab[1], jab[2] }, kick = { { d, "rob_att_d2_onass_kick_v1", 2.2 }, { d, "rob_att_d2_onass_kick_v2", 2.2 } } }
end
local WAITS = { "gameplay@locomotion@male_generic@robbery@standing@idle@stance_neutral", "idle", 9.0 }
local CATCH = { PED .. "handover@robbery@catch@unarmed@lh@pocket", "front_0", 2.8 }      -- his left hand held out, and with it into the pocket. (The one for a pistol shows nothing in the game for 1.7 s)
local ROB = {
    gun = with("pistol", { "gameplay@ai_combat@amb_m@shortarm@aggro@standing@aim@idle@stance_lw", "idle_v01", 4.9 }, { "rob_att_d2_high_backhand_v1", 1.9 }, { "rob_att_d2_high_feint_v1", 1.7 }, 0.90, 0.40),
    knife = with("blade", WAITS, { "rob_att_d2_high_backhand_v1", 2.8 }, { "rob_att_d2_high_jab_v1", 1.7 }, 0.92, 0.40),
    bat = with("blunt_2h", WAITS, { "rob_att_d2_high_slap_v1", 1.3 }, { "rob_att_d2_high_jab_v1", 1.8 }, 1.10, 0.52),
    none = with("unarmed", WAITS, { "rob_att_d2_high_backhand_v1", 2.7 }, { "rob_att_d2_high_jab_v1", 1.7 }, 0.88, 0.38),
}
-- how somebody gets up again, by how he is down
local UP = {
    knees = { KNEES .. "transition@to_on_foot@in_place@direct", "to_on_foot_a", 3.0 },
    ass = { ASS .. "transition@to_on_foot@in_place@direct", "to_on_foot_a", 3.5 },
    low = { LOW .. "transition@to_feet@no_reaction", "to_standing_a", 4.2 },
}
A.motion = { HANDS = HANDS, SCARE = SCARE, FLINCH = FLINCH, HUNKER = HUNKER, ROB = ROB, UP = UP, TOSS = TOSS, HURT = HURT }

-- the weapons, as the game's item list calls them
local ITEM = { gun = 0x5875B5DC, knife = 0x6B992EEE, bat = 0x29E48687 }      -- a pistol, weaponspec_melee_knife_default, weaponspec_melee_bat_default

function A.new(d)                                    -- d: game, log, first (the crash guard), raycast
    local S, game, log, first = A.set, d.game, d.log, d.first
    local anim = vise.anim
    local M = { can = {}, now = 0.0 }
    local people, runs, count = {}, {}, 0            -- people: h > { side, has, pose, out, act }
    local function valid(h) return type(h) == "string" and #h == 16 and vise.native.handle_valid(h) end
    local function there(h) return valid(h) and game("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
    local function one(h) local p = people[h]; if not p then p = { pose = "stand" }; people[h] = p end; return p end
    local function say(what, p) if vise.events and vise.events.emit then pcall(vise.events.emit, what, p) end end
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function wrap(a) return (a + math.pi) % (2.0 * math.pi) - math.pi end
    local function some(list) return type(list[1]) == "table" and list[math.random(#list)] or list end

    -- ===== the acts. who, with: what each of them does, one after the other. { clip, loop = it stays, at = not before (seconds from the start) } =====
    local ACT = {
        holdup = { gap = function() return 1.45 end, two = true, from = "stand",
            who = function(w) return { { ROB[w].aim, loop = true, kin = "aim" } } end,
            with = function() return { { some(SCARE) }, { some(HANDS), loop = true, kin = "hands" } } end },
        handover = { gap = function() return 1.45 end, two = true, from = "stand",
            who = function(w) return { { CATCH }, { ROB[w].aim, loop = true, kin = "aim", ends = true } } end, wallet = true,
            with = function() return { { { TOSS .. "pocket_front", "front_0", 4.3 } }, { some(HANDS), loop = true, kin = "hands", ends = true } } end },
        hit = { gap = function(w) return ROB[w].near end, two = true, from = "stand", down = "ko",
            who = function(w) return { { ROB[w].slap } } end,
            with = function(w) return { { some(HANDS), loop = true, kin = "hands" }, { { HURT .. "standing", "hit_robbery_standing_head_left_impact_f_ko_v1", 2.3 }, at = ROB[w].there - 0.05, blend = 0.07, stay = true } } end },
        hands_up = { from = "stand", who = function() return { { some(SCARE) }, { some(HANDS), loop = true, kin = "hands" } } end },
        kneel = { from = "stand", ends = "knees", who = function() return { { { FOOT .. "transition@to_on_knees@in_place@direct", "to_on_knees_a", 2.9 } }, { { KNEES .. "idle_hostage@var_a", "idle", 12.9 }, loop = true } } end },
        down = { from = "stand", ends = "ass", who = function() return { { { FOOT .. "transition@to_on_ass@in_place@direct", "to_on_ass_a", 3.1 } }, { some(HUNKER), loop = true, kin = "hunker" } } end },
        cower = { from = "stand", ends = "low", who = function() return { { { PED .. "cower@standing@transition@to_ground@to_pose_a@with_reaction", "to_ground_c", 3.7 } }, { { LOW .. "idle", "idle", 12.9 }, loop = true } } end },
        crawl = { from = "ass", ends = "ass", who = function() return { { { ASS .. "back_away@var_a", "back_away_fwd_0", 2.3 } }, { { ASS .. "back_away@var_b", "back_away_fwd_0", 2.5 } }, { some(HUNKER), loop = true, kin = "hunker" } } end },
        get_up = { ends = "stand", who = function(_, pose) return UP[pose] and { { UP[pose] } } or nil end },
        thanks = { from = "stand", face = true, who = function() return { { { "gameplay@gestures@amb@male@neutral@standing", "neut_relieved_sigh_001", 3.6 } } } end },
    }
    if S.ACTS ~= 0 and anim and anim.play and anim.request_dict then for k in pairs(ACT) do M.can[k] = true end end
    if S.ACTS ~= 0 then M.can.drag_out = true end
    if S.ACTS ~= 0 and M.can.hit then M.can.kick = true end
    -- How the game is asked to pull somebody out of his seat isn't written down anywhere: one after the other, and the log says which one did it.
    -- 8 puts the thief into the seat at once and the driver outside (seen in the game), so that is only the last way
    local JACK = A.JACK or { 0, 1, 8 }

    -- ===== the clips themselves =====
    local asked = {}                                 -- dictionary > when it was asked for
    local function ready(q)                          -- are they all here? They are asked for once
        local all = true
        for _, s in ipairs(q) do
            local dict = s[1][1]
            if not asked[dict] then
                if anim.dict_exists(dict) ~= true then return nil, "this game doesn't know " .. dict end
                asked[dict] = M.now
                anim.request_dict(dict)
            end
            if anim.has_dict_loaded(dict) ~= true then all = false end
        end
        return all
    end
    local function start(b, i)                       -- the i-th move of one body
        local s = b.q[i]
        local c = s[1]
        if i == 1 and b.old and s.kin and b.old.kin == s.kin then            -- he is in that one already: it just goes on
            s[1] = b.old[1]
            b.i, b.t, b.s, b.seen, b.old = 1, 1.0, s, "yes", nil
            return true
        end
        b.old = nil
        local got = anim.play(b.h, c[1], c[2], { blend_in = s.blend or S.BLEND, blend_out = S.BLEND, loop = s.loop == true, hold_last_frame = s.stay == true, timeout = 0.5 })
        b.i, b.t, b.s, b.seen = i, 0.0, s, nil
        return got and got.status == "playing"
    end
    local function let_go(h, clip)
        if clip then anim.stop(h, clip[1], clip[2], 1.0 / S.BLEND) end
    end
    local function free(h)                           -- nobody holds him any more
        local p = people[h]
        if p then p.act = nil end
        if there(h) and not (p and p.side == "victim") then game("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false) end
    end

    -- how: "done", "broken", "stop" (let go) or "next" (the same people go straight on into another act, so nothing is let go)
    local function over(r, how, why)
        if r.state == "done" or r.state == "broken" then return end
        r.state, r.why = how, why
        for _, b in ipairs(r.lies and { r.lies, table.unpack(r.bodies) } or r.bodies) do
            local p = people[b.h]
            local s = b.s or b.old
            if b == r.lies and s and not s.loop then s = b.q[1]; if there(b.h) and not (p and p.hurt) then start(b, 1) end end      -- a beating ends in the middle of a kick: he stays down
            if p and s and (s.loop or s.stay) and not p.hurt and (p.pose ~= "stand" or how == "next" or how == "done" and s.loop) then p.held = s      -- he stays down like that until get_up
            elseif there(b.h) and how ~= "done" then
                if s and not (p and p.hurt) then let_go(b.h, s[1]) end
                if not s and not (p and p.hurt) then game("TASK::CLEAR_PED_TASKS", "h,b,b->", b.h, true, false) end
            end
            if p and p.act == r then p.rest = M.now + S.BLEND + 0.1; free(b.h) end      -- so long the last move still fades out
        end
        if how == "next" then r.state, r.gone = "done", M.now + 20.0; return end
        log(string.format("crime: %s %d. %s after %.1f s%s", r.kind, r.id, how == "done" and "done" or how == "stop" and "let go" or "broken off", r.t, why and ", " .. why or ""))
        if how == "stop" then r.state = "done" end
        r.gone = M.now + 20.0
    end

    local function seated(h) local c = game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", h, false); return valid(c) and c or nil end
    -- the game's own carjacking: he walks to the door, pulls the driver out and gets in. Here it is only started and watched
    local function drag(who, o)
        local car, driver = o.car, o.with
        if not there(car) or not there(driver) then return nil, "no car, or nobody in it" end
        if game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", driver, false, false, false) ~= true then return nil, "he isn't in the car" end
        if first("crime_jack") ~= true then return nil, "the game closed at it last time" end
        local p, q = one(who), one(driver)
        if p.pose ~= "stand" or p.out then return nil, "he can't, " .. p.pose end
        if p.act then over(p.act, "stop") end
        if q.act then over(q.act, "stop") end
        count = count + 1
        local r = { id = count, kind = "drag_out", a = {}, state = "runs", t = 0.0, drag = true, car = car, n = 1, tries = 0.0, bodies = { { h = who, q = {} }, { h = driver, q = {}, low = true } } }
        p.act, q.act, runs[r.id] = r, r, r
        for _, h in ipairs({ who, driver }) do game("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true) end
        game("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", who, car, 15000, -1, 2.0, JACK[1])
        return r.id
    end
    local function dragging(r, dt)
        r.t = r.t + dt
        local who, driver = r.bodies[1].h, r.bodies[2].h
        if not there(who) or not there(driver) or not there(r.car) then return over(r, "broken", "somebody or the car is gone") end
        local out_, in_ = not seated(driver), seated(who) ~= nil
        if out_ and not r.out then r.out = r.t; one(driver).pose = "ko"; log(string.format("crime: drag_out %d. the driver is out after %.1f s, way %d", r.id, r.t, JACK[r.n])) end
        if out_ and in_ then return over(r, "done") end
        if game("PED::IS_PED_RAGDOLL", "h->b", who) == true then return over(r, "broken", "he fell") end
        if game("PED::IS_PED_JACKING", "h->b", who) == true then
            if not r.jacks then log(string.format("crime: drag_out %d. he pulls at him, after %.1f s, way %d", r.id, r.t, JACK[r.n])) end
            r.tries, r.jacks = 0.0, true
        elseif not r.out then                                                        -- he stands at the car, and nothing comes of it
            local x, y = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", who, true)
            local u, v = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", r.car, true)
            local stuck = x and r.x and (x - r.x) ^ 2 + (y - r.y) ^ 2 < (0.25 * dt) ^ 2      -- he doesn't even walk
            r.x, r.y = x, y
            if x and u and ((x - u) ^ 2 + (y - v) ^ 2 < 9.0 or stuck) then r.tries = r.tries + dt end
            if r.tries > 3.5 and JACK[r.n + 1] then
                r.n, r.tries = r.n + 1, 0.0
                game("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", who, r.car, 15000, -1, 2.0, JACK[r.n])
            end
        end
        if r.t > 20.0 then over(r, "broken", r.out and "he didn't get in" or "he didn't get the driver out") end
    end

    -- a beating: one to three of them stand round somebody who is on the ground and kick him, one after the other
    local KICK, NEAR = 0.30, 0.88                    -- so long after the start of the move the foot is there, and so far from him they stand
    local function beating(who, o)
        local victim = o.with
        if not there(victim) then return nil, "nobody to do it with" end
        local v = one(victim)
        if v.pose ~= "ass" then return nil, "wrong stance, " .. v.pose end
        local list, r = { who }, nil
        for _, h in ipairs(type(o.also) == "table" and o.also or {}) do if h ~= who and there(h) and #list < 3 then table.insert(list, h) end end
        for _, h in ipairs(list) do if one(h).out or one(h).pose ~= "stand" or seated(h) then return nil, "one of them can't" end end
        if v.act then over(v.act, "next") end
        count = count + 1
        r = { id = count, kind = "kick", a = {}, state = "waits", t = 0.0, wait = 0.0, beats = true, other = victim, bodies = {}, next = 0.0,
            lies = { h = victim, q = { { some(HUNKER), loop = true, kin = "hunker" } }, low = true, old = v.held } }
        v.act, v.held, runs[r.id] = r, nil, r
        for _, h in ipairs(list) do
            local p = one(h)
            if p.act then over(p.act, "stop") end
            local w = ROB[p.has or "none"] and p.has or "none"
            p.act = r
            table.insert(r.bodies, { h = h, set = ROB[w], q = { { ROB[w].aim, loop = true }, { ROB[w].kick[1] }, { ROB[w].kick[2] } } })
        end
        for _, h in ipairs({ victim, table.unpack(list) }) do game("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true) end
        return r.id
    end

    -- ===== what the director calls =====
    function M.play(kind, who, o)
        o = o or {}
        if kind == "drag_out" and M.can.drag_out then if not there(who) then return nil, "he isn't there" end; return drag(who, o) end
        if kind == "kick" and M.can.kick then
            if first("crime_acts") ~= true then return nil, "the game closed at it last time" end
            if not there(who) then return nil, "he isn't there" end
            return beating(who, o)
        end
        local a = ACT[kind]
        if not a or not M.can[kind] then return nil, "there is no " .. tostring(kind) end
        if first("crime_acts") ~= true then return nil, "the game closed at it last time" end
        if not there(who) then return nil, "he isn't there" end
        if a.two and not there(o.with) then return nil, "nobody to do it with" end
        local p, q = one(who), a.two and one(o.with) or nil
        if p.out then return nil, "he is out" end
        if (p.away or 0.0) > M.now or q and (q.away or 0.0) > M.now then return nil, "the claw has him" end
        if seated(who) or q and seated(o.with) then return nil, "somebody sits in a car" end
        local stance = (q or p).pose
        if a.from and stance ~= a.from then return nil, "wrong stance, " .. stance end
        if q and p.pose ~= "stand" then return nil, "he is down himself" end
        local w = ROB[p.has or "none"] and p.has or "none"
        local mine = a.who(w, p.pose)
        if not mine then
            if kind ~= "get_up" or p.pose ~= "ko" then return nil, "he isn't down" end
            if p.act then over(p.act, "next") end
            p.held = nil
            -- he was knocked down: loose for a moment, and then the game gets him on his feet by itself
            local soft = buffer.create(128)
            buffer.writeu32(soft, 0, 0x4349E22B); buffer.writei32(soft, 4, 350); buffer.writei32(soft, 8, 700)
            count = count + 1
            local r = { id = count, kind = kind, a = a, state = "runs", t = 0.0, rises = game("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", who, soft) ~= false, bodies = { { h = who, q = {} } } }
            p.act, runs[r.id] = r, r
            return r.id
        end
        for _, x in ipairs({ who, a.two and o.with or nil }) do local r = one(x).act; if r then over(r, "next") end end
        count = count + 1
        local r = { id = count, kind = kind, a = a, state = "waits", t = 0.0, wait = 0.0, other = o.with, bodies = { { h = who, q = mine } }, gap = a.gap and a.gap(w) or nil, loop = a.loop }
        if a.two then r.bodies[2] = { h = o.with, q = a.with(w), low = stance ~= "stand" } end
        for _, b in ipairs(r.bodies) do
            local x = one(b.h)
            x.act, b.old, x.held = r, x.held, nil
            game("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", b.h, true)
            local good, why = ready(b.q)
            if good == nil then over(r, "broken", why); return nil, why end
        end
        runs[r.id] = r
        return r.id
    end
    function M.state(id) local r = runs[id]; return r and r.state or "done", r and r.why end
    function M.stop(id) local r = runs[id]; if r then over(r, "stop") end end

    -- ===== who is who. The fight is another script, so it hears it as an event =====
    function M.robber(h, has)
        local p = one(h)
        p.side, p.has = "foe", ITEM[has] and has or "none"
        say("batman:side", { h = h, side = "foe", with = p.has })
        if ITEM[has] and there(h) and first("crime_arm") == true then
            p.took = game("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32->i32", h, ITEM[has], 1)
            p.arm, p.arms = 0.5, 0
        end
    end
    function M.victim(h) one(h).side = "victim"; say("batman:side", { h = h, side = "victim" }) end
    local function waits_for(p, go) if (p.away or 0.0) > M.now then p.after = go; return true end end      -- the claw still has him: afterwards
    function M.fight(h)
        local p = one(h)
        p.fights = true
        if waits_for(p, function() M.fight(h) end) then return end
        if p.act and p.pose ~= "stand" or p.pose ~= "stand" and not p.act then
            if not (p.act and p.act.kind == "get_up") then M.play("get_up", h) end
            p.after = function() M.fight(h) end
            return
        end
        if p.act then over(p.act, "stop") end
        if p.held then if there(h) then let_go(h, p.held[1]) end; p.held = nil end
        local ped = game("PLAYER::PLAYER_PED_ID", "->h")
        if p.out or not there(h) or not valid(ped) then return end
        game("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
        say("batman:side", { h = h, side = "foe", with = p.has or "none", fights = true })
        -- somebody with a gun is moved by the fight from now on: he aims, and there is a sign before each shot. Without that part the game has him
        if p.has ~= "gun" or not M.aims then game("TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", h, ped, 0, 16, 0, 0) end
    end
    function M.flee(h, x, y, z)
        local p = one(h)
        if p.fights then                                                         -- first of all the fight lets go of him: otherwise it goes on giving him tasks, and he never gets away
            p.fights = nil
            if p.side == "foe" then say("batman:side", { h = h, side = "foe", with = p.has or "none", fights = false }) end
        end
        if waits_for(p, function() M.flee(h, x, y, z) end) then return end
        if p.pose ~= "stand" and not p.out then
            if not (p.act and p.act.kind == "get_up") then M.play("get_up", h) end
            p.after = function() M.flee(h, x, y, z) end
            return
        end
        if p.act then over(p.act, "stop") end
        if p.out or not there(h) then return end
        if p.held then let_go(h, p.held[1]); p.held = nil end
        game("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", h, x, y, z, 0, "0x0000000000000000")
        if first("crime_run") == true then game("PED::SET_PED_MIN_MOVE_BLEND_RATIO", "h,f32->", h, 2.6); p.runs = true end      -- without it he walks off (seen in the game)
    end
    function M.out(h) local p = people[h]; return p ~= nil and p.out == true end
    function M.pose(h) local p = people[h]; return p and p.pose or "stand" end
    function M.forget(h)
        local p = people[h]
        if not p then return end
        if p.act then over(p.act, "stop") end
        if p.held and there(h) then let_go(h, p.held[1]) end
        if p.runs and there(h) then game("PED::_CLEAR_PED_MIN_MOVE_BLEND_RATIO", "h->", h) end
        people[h] = nil
        say("batman:side", { h = h, side = "off" })
    end
    if vise.events and vise.events.on then
        pcall(vise.events.on, "batman:out", function(e) local p = type(e) == "table" and people[e.h]; if p then p.out, p.hurt = true, true end end)
        pcall(vise.events.on, "batman:armed_here", function() M.aims = true end)
        pcall(vise.events.on, "batman:disarm", function(e) local p = type(e) == "table" and people[e.h]; if p then p.has, p.arm = "none", nil end end)
        -- the claw has him: it places him in every frame for about two seconds, so until then nobody in here touches him
        pcall(vise.events.on, "batman:claw", function(e)
            local p = type(e) == "table" and e.state == "sits" and people[e.h]
            if p then p.hurt, p.away = true, M.now + 3.2 end
        end)
        pcall(vise.events.on, "batman:hurt", function(e) local p = type(e) == "table" and people[e.h]; if p then p.hurt = true end end)
        pcall(vise.events.on, "batman:side_who", function()
            for h, p in pairs(people) do if p.side then say("batman:side", { h = h, side = p.side, with = p.has, fights = p.fights == true }) end end
        end)
    end

    -- ===== every frame =====
    local function at(h) return game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true) end
    -- only for somebody who stands and plays nothing: whoever is placed in the middle of a clip loses the clip (seen in the game)
    local function put(h, x, y, z) game("ENTITY::_SET_ENTITY_COORDS_NO_OFFSET_DEFERRED", "h,v3,b,b,b,f32->", h, x, y, z, false, true, true, -1.0) end
    local function turn(b, to, dt)                   -- round to where he should look, not in one jump
        local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", b.h) or to
        local off = wrap(to - h)
        if math.abs(off) > 0.02 then game("ENTITY::SET_ENTITY_HEADING", "h,f32->", b.h, wrap(h + clamp(off, -5.0 * dt, 5.0 * dt))) end
        return math.abs(off)
    end

    -- the wallet: out of the victim's pocket, through the air, into the robber's left hand (moments measured on their skeletons)
    local WALLET, TAKES, FLIES, THERE, AWAY = "prop_am_wallet_mens_01a", 1.15, 1.55, 1.95, 2.55
    local purse = { bad = 0 }
    local function hand(h, side)
        local i = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", h, vise.joaat("skel_" .. side .. "_hand"))
        if not i or i < 0 then return nil end
        return game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, i)
    end
    local function purse_away()
        if purse.h and valid(purse.h) and game("ENTITY::DOES_ENTITY_EXIST", "h->b", purse.h) == true then game("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(purse.h)) end
        purse.h, purse.asked, purse.run, purse.from = nil, nil, nil, nil
    end
    M.clear = purse_away                             -- the director calls it when his script ends
    local function wallet(dt)
        local r = purse.run
        if not r then return end
        if r.state ~= "runs" or r.t > AWAY then return purse_away() end
        if not purse.h and not purse.asked then
            if purse.bad >= 3 or first("crime_wallet") ~= true then purse.run = nil; return end
            purse.model = purse.model or vise.mm3_64(WALLET)
            local x, y, z = at(r.bodies[2].h)
            if game("STREAMING::IS_MODEL_VALID", "u64->b", purse.model) ~= true or not x then purse.bad, purse.run = purse.bad + 1, nil; log("crime: no wallet, the game doesn't know it"); return end
            z = z - 12.0                                                         -- it is made under the ground and shown when it is in his hand
            local took = game("VISE::_CREATE_OBJECT", "u64,v3,b->i32", purse.model, x, y, z, false)
            if took == nil or took == 0 then purse.bad, purse.run = purse.bad + 1, nil; return end
            purse.asked = { x, y, z }
        elseif not purse.h then
            local a = purse.asked
            for _, mission in ipairs({ true, false }) do
                local h = game("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", a[1], a[2], a[3], 0.8, purse.model, 0, mission)
                if valid(h) then
                    purse.h = h
                    game("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
                    game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
                    break
                end
            end
        end
        if not purse.h or r.t < TAKES then return end
        local x, y, z = nil, nil, nil
        if r.t < FLIES then x, y, z = hand(r.bodies[2].h, "r")
        elseif r.t < THERE then
            local u, v, w = hand(r.bodies[1].h, "l")
            if not purse.from then local a, b, c = hand(r.bodies[2].h, "r"); purse.from = { a, b, c } end
            local q, k = purse.from, (r.t - FLIES) / (THERE - FLIES)
            if u and q[1] then x, y, z = q[1] + (u - q[1]) * k, q[2] + (v - q[2]) * k, q[3] + (w - q[3]) * k + 4.9 * (THERE - FLIES) ^ 2 * k * (1.0 - k) end      -- falls like any thing that is thrown
        else x, y, z = hand(r.bodies[1].h, "l") end
        if not x then return end
        game("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", purse.h, x, y, z, false, false, false, 0.0)
        if not purse.shown then purse.shown = true; log("crime: the wallet is in his hand") end
        game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", purse.h, true)
    end

    local function waits(r, dt)                      -- the clips load, and both get to their places
        r.wait = r.wait + dt
        local loaded = true
        for _, b in ipairs(r.bodies) do
            if one(b.h).arm then loaded = false end                              -- his weapon is still on its way into his hand, and drawing it would end the move
            local good, why = ready(b.q)
            if good == nil then return over(r, "broken", why) end
            loaded = loaded and good
        end
        local v, w = r.bodies[2], r.bodies[1]
        local x, y, z = at(w.h)
        if not x then return over(r, "broken", "he is gone") end
        local placed = true
        if v then
            local vx, vy, vz = at(v.h)
            if not vx then return over(r, "broken", "the other one is gone") end
            local dx, dy = vx - x, vy - y
            local l = math.max(math.sqrt(dx * dx + dy * dy), 0.01)
            if l > 6.0 then return over(r, "broken", "too far apart") end
            if math.abs(vz - z) > 0.6 and not v.low then return over(r, "broken", "one stands higher than the other") end
            r.dist = l
            local off = l - r.gap                                                -- so much he is too far away (or too near)
            if w.old and math.abs(off) < (r.kind == "hit" and 0.12 or 0.45) then                               -- still in the last clip: then he stays where he is
            elseif off > 0.60 then
                placed = false
                if w.old then let_go(w.h, w.old[1]); w.old = nil end
                if not r.walks then r.walks, r.stands = true, nil; game("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", w.h, v.h, math.floor(1000.0 * S.WALK), r.gap + 0.2, 1.0) end
            else
                if w.old then let_go(w.h, w.old[1]); w.old = nil end
                if not r.stands then r.stands, w.z = true, z; game("TASK::TASK_STAND_STILL", "h,i32->", w.h, 8000) end
                if math.abs(off) > S.CLOSE then                                  -- the last bit: half a step
                    placed = false
                    if M.now > (one(w.h).rest or 0.0) then
                        local bit = clamp(off, -0.9 * dt, 0.9 * dt)
                        put(w.h, x + dx / l * bit, y + dy / l * bit, w.z or z)
                    end
                end
            end
            if not r.walks or r.stands then if not w.old and turn(w, math.atan2(-dx, dy), dt) > 0.15 then placed = false end end
            if not v.low then
                if not v.stands then v.stands = true; if not v.old and not v.i then game("TASK::TASK_STAND_STILL", "h,i32->", v.h, 8000) end end
                if not v.old and not v.i and turn(v, math.atan2(dx, -dy), dt) > 0.15 then placed = false end
            end
        elseif r.a.face and there(r.other) then
            local ox, oy = at(r.other)
            if not w.stands then w.stands = true; game("TASK::TASK_STAND_STILL", "h,i32->", w.h, 8000) end
            if ox and turn(w, math.atan2(-(ox - x), oy - y), dt) > 0.15 then placed = false end
        end
        if v and loaded and not v.i and v.q[1].loop and not start(v, 1) then return over(r, "broken", "the game didn't take the move " .. v.q[1][1][2]) end
        if not loaded and r.wait > S.LOAD then return over(r, "broken", "the motion didn't load") end
        if not placed and r.wait > S.WALK then
            if v and r.dist > r.gap + 0.8 then return over(r, "broken", string.format("he didn't get there, %.1f m apart", r.dist)) end
            placed = true
        end
        if not (loaded and placed) then return end
        for _, b in ipairs(r.bodies) do
            if not b.i and not start(b, 1) then return over(r, "broken", "the game didn't take the move " .. b.q[1][1][2]) end
        end
        r.state, r.t = "runs", 0.0
        if r.a.wallet and not purse.run then purse.run = r end
        r.jab = M.now + S.AGAIN * (0.7 + 0.6 * math.random())
        log(string.format("crime: %s %d. starts, waited %.1f s%s", r.kind, r.id, r.wait, v and string.format(", %.2f m apart, wanted %.2f", r.dist, r.gap) or ""))
    end

    local function goes_on(r, b, dt)                 -- one body: the next move when it is time. true: he is through
        b.t = b.t + dt
        local s, n = b.s, b.q[b.i + 1]
        if not b.seen and b.t > 0.35 then
            b.seen = anim.is_playing(b.h, s[1][1], s[1][2]) == true and "yes" or "no"
            if b.seen == "no" then
                if b.again then return over(r, "broken", "the move " .. s[1][2] .. " doesn't run") end
                b.again = true
                log(string.format("crime: %s %d. the move %s didn't start, once more", r.kind, r.id, s[1][2]))
                if not start(b, b.i) then return over(r, "broken", "the game didn't take the move " .. s[1][2]) end
                return false
            end
            b.again = nil
        end
        if n then
            if n.at and r.t >= n.at or not n.at and not s.loop and b.t >= s[1][3] - S.BLEND then
                if not start(b, b.i + 1) then over(r, "broken", "the game didn't take the move " .. n[1][2]) end
            end
            return false
        end
        return s.ends or not s.loop and b.t >= s[1][3] - (s.stay and 0.0 or S.BLEND)
    end

    local LIE = { { { HURT .. "onass", "hit_robbery_onass_body_front_impact_f_v1", 3.3 } }, { { HURT .. "onass", "hit_robbery_onass_body_left_impact_f_v2", 3.1 } }, { { HURT .. "onass", "hit_robbery_onass_body_right_impact_f_v2", 3.8 } },
        { { HURT .. "onass", "hit_robbery_onass_body_back_impact_f_v2", 3.5 } } }                 -- by the side the kick comes from: ahead, left, right, behind
    local function beats(r, dt)
        r.t, r.wait = r.t + dt, r.wait + dt
        local v = r.lies
        local vx, vy, vz = at(v.h)
        if not vx then return over(r, "broken", "the victim is gone") end
        local good, why = ready(v.q)
        if good == nil then return over(r, "broken", why) end
        local hurt_good, why2 = ready(LIE)
        if hurt_good == nil then return over(r, "broken", why2) end
        if not v.i and good and not start(v, 1) then return over(r, "broken", "the game didn't take the move " .. v.q[1][1][2]) end
        for i, b in ipairs(r.bodies) do
            if not b.i then                                                      -- on his way to his place, or his moves still load
                local x, y, z = at(b.h)
                if not x then return over(r, "broken", "one of them is gone") end
                local loaded, no = ready(b.q)
                if loaded == nil then return over(r, "broken", no) end
                if one(b.h).arm then loaded = false end
                local dx, dy = vx - x, vy - y
                local l = math.max(0.05, math.sqrt(dx * dx + dy * dy))
                local off, there_ = l - NEAR, false
                b.way = (b.way or 0.0) + dt
                if off > 0.22 and b.way < (b.near and 1.6 or 6.0) then
                    if not b.walks then b.walks, b.stands = true, nil; game("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", b.h, v.h, 5000, NEAR, b.near and 1.0 or 1.4) end
                else
                    if not b.stands then b.stands, b.z = true, z; game("TASK::TASK_STAND_STILL", "h,i32->", b.h, 8000) end
                    local turned = turn(b, math.atan2(-dx, dy), dt) < 0.15
                    if math.abs(off) > S.CLOSE and off < 0.5 then if M.now > (one(b.h).rest or 0.0) then local bit = clamp(off, -0.9 * dt, 0.9 * dt); put(b.h, x + dx / l * bit, y + dy / l * bit, b.z) end
                    else there_ = turned and off < 0.5 end
                end
                if b.way > 7.0 and off < 0.9 then there_ = true end
                if there_ and loaded then
                    if not start(b, 1) then return over(r, "broken", "the game didn't take the move " .. b.q[1][1][2]) end
                    b.last, b.near, b.way = b.last or -9.0, true, 0.0
                    if r.state == "waits" then r.state, r.next = "runs", r.t + 0.6; log(string.format("crime: kick %d. starts, waited %.1f s, %d of them", r.id, r.wait, #r.bodies)) end
                elseif not b.near and r.wait > S.LOAD + 5.0 and i == 1 then return over(r, "broken", loaded and "he didn't get there" or "the motion didn't load") end
            else
                b.t = b.t + dt
                if not b.seen and b.t > 0.35 then
                    b.seen = anim.is_playing(b.h, b.s[1][1], b.s[1][2]) == true and "yes" or "no"
                    if b.seen == "no" then
                        if b.again then return over(r, "broken", "the move " .. b.s[1][2] .. " doesn't run") end
                        b.again, b.lands = true, nil
                        if not start(b, b.i) then return over(r, "broken", "the game didn't take the move " .. b.s[1][2]) end
                    else b.again = nil end
                end
                if b.i > 1 and b.lands and b.t >= KICK then b.lands = nil; r.hit = b end
                local ends = b.i > 1 and b.t >= b.s[1][3] - S.BLEND
                if ends or b.i == 1 and b.t > 0.3 then
                    local x, y = at(b.h)
                    if x and math.sqrt((vx - x) ^ 2 + (vy - y) ^ 2) - NEAR > 0.22 then       -- the kick has pushed the other one away: after him
                        if not ends then let_go(b.h, b.s[1]) end
                        b.i, b.s, b.seen, b.walks, b.stands, b.way = nil, nil, nil, nil, nil, 0.0
                        one(b.h).rest = M.now + S.BLEND + 0.1
                    elseif ends and not start(b, 1) then return over(r, "broken", "the game didn't take the next move") end
                end
            end
        end
        if r.state ~= "runs" then return end
        if r.t >= r.next then                                                    -- the next kick: whoever has waited longest
            local who = nil
            for _, b in ipairs(r.bodies) do if b.i == 1 and (not who or b.last < who.last) then who = b end end
            if who then
                who.last, who.lands = r.t, true
                if not start(who, 2 + math.random(0, 1)) then return over(r, "broken", "the game didn't take the kick") end
                r.kicks = (r.kicks or 0) + 1
            end
            r.next = r.t + S.KICKS * (0.8 + 0.5 * math.random())
        end
        v.t = (v.t or 0.0) + dt
        if r.hit then
            local x, y = at(r.hit.h)
            r.hit = nil
            if x and (v.i == 1 or v.t > 0.8) then
                local from = wrap(math.atan2(-(x - vx), y - vy) - (game("ENTITY::GET_ENTITY_HEADING", "h->f32", v.h) or 0.0))
                v.q = { v.q[1], LIE[math.abs(from) < 0.8 and 1 or math.abs(from) > 2.35 and 4 or from > 0.0 and 2 or 3] }
                start(v, 2)
            end
        elseif v.i == 2 and v.t >= v.s[1][3] - S.BLEND then start(v, 1) end
    end

    function M.step(dt, ped, px, py, pz)
        M.now = M.now + dt
        wallet(dt)
        for h, p in pairs(people) do
            if p.arm then
                p.arm = p.arm - dt
                if p.arm <= 0.0 then                                             -- the game hands it over a few frames later: then it has to go into his hand
                    p.arm, p.arms = nil, p.arms + 1
                    if there(h) and not p.out then
                        local got = game("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", h, ITEM[p.has], 0, false)
                        local armed = game("WEAPON::IS_PED_ARMED", "h,i32->b", h, 7)
                        if armed ~= true and p.arms < 4 then
                            if p.arms <= 2 and first("crime_draw") == true then game("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", h, ITEM[p.has], true, 0, false, false, 0) end
                            p.arm = 0.5
                        else log(string.format("crime: his %s, armed: %s, has it: %s, the game took the request: %s, asked %d times", p.has, tostring(armed), tostring(got), tostring(p.took), p.arms)) end
                    end
                end
            end
            if p.pose == "ko" and not p.held and not p.act and not p.out then             -- he fell, and the game gets him up by itself
                p.look = (p.look or 0.0) - dt
                if p.look <= 0.0 then
                    p.look = 0.25
                    p.up = there(h) and game("PED::IS_PED_RAGDOLL", "h->b", h) ~= true and (p.up or 0.0) + 0.25 or 0.0
                    if p.up > 2.5 then p.pose, p.up = "stand", nil end
                end
            end
            if p.after and not p.act and p.pose == "stand" and (p.away or 0.0) <= M.now then local go = p.after; p.after = nil; go() end
            if p.hurt and p.act then over(p.act, "broken", "Batman hit him") end
            if p.hurt and p.held and p.pose == "stand" then p.held = nil end     -- the fight moves him now, his clip is gone with that
            if p.hurt and not p.out then p.hurt = nil end
        end
        for id, r in pairs(runs) do
            if r.gone then if r.gone < M.now then runs[id] = nil end
            else
                if r.beats then
                    for _, b in ipairs(r.bodies) do
                        if not there(b.h) then over(r, "broken", "somebody is gone"); break end
                        if game("PED::IS_PED_RAGDOLL", "h->b", b.h) == true then one(b.h).pose = "ko"; over(r, "broken", "one of them fell"); break end
                    end
                    if r.state == "waits" or r.state == "runs" then beats(r, dt) end
                elseif r.drag then dragging(r, dt)
                elseif r.rises ~= nil then
                    local h = r.bodies[1].h
                    r.t = r.t + dt
                    if not there(h) then over(r, "broken", "somebody is gone")
                    else
                        if game("PED::IS_PED_RAGDOLL", "h->b", h) == true then r.up = 0.0 else r.up = (r.up or 0.0) + dt end
                        if r.up > 2.4 then one(h).pose = "stand"; over(r, "done") elseif r.t > 12.0 then over(r, "broken", "he doesn't get up") end
                    end
                end
                for i, b in ipairs(r.rises == nil and not r.drag and not r.beats and r.bodies or {}) do
                    if not there(b.h) then over(r, "broken", "somebody is gone"); break end
                    if game("PED::IS_PED_RAGDOLL", "h->b", b.h) == true or game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", b.h, true) == true then
                        one(b.h).pose = "ko"
                        if r.kind == "hit" and i == 2 and r.state == "runs" and b.i == 2 then over(r, "done"); break end
                        over(r, "broken", i == 1 and "he fell" or "the other one fell"); break
                    end
                end
                if r.beats then
                elseif r.state == "waits" then waits(r, dt)
                elseif r.state == "runs" and r.rises == nil and not r.drag then
                    r.t = r.t + dt
                    local w, v = r.bodies[1], r.bodies[2]
                    local a = goes_on(r, w, dt)
                    local b = r.state == "runs" and (not v or goes_on(r, v, dt))
                    if r.state == "runs" and r.kind == "holdup" and S.AGAIN > 0.0 and M.now > r.jab and v.i == 2 and w.i == 1 then
                        -- he jabs at him, and the other one flinches: then both as before
                        local has = one(w.h).has or "none"
                        w.q[2], w.q[3] = { ROB[has].jab, at = r.t }, { ROB[has].aim, loop = true, kin = "aim" }
                        v.q[3], v.q[4] = { some(FLINCH), at = r.t + 0.30 }, { some(HANDS), loop = true, kin = "hands" }
                        if ready(w.q) and ready(v.q) then r.jab = M.now + S.AGAIN * (0.7 + 0.6 * math.random()); r.jabs = true
                        else w.q[2], w.q[3], v.q[3], v.q[4] = nil, nil, nil, nil end
                    elseif r.jabs and w.i == 3 and v.i == 4 then
                        w.q, v.q, r.jabs = { w.s }, { v.q[1], v.s }, nil
                        w.i, v.i = 1, 2
                    end
                    if a and b and r.state == "runs" then
                        if v and r.a.down then one(v.h).pose = r.a.down end
                        if not v and r.a.ends then one(w.h).pose = r.a.ends end
                        over(r, "done")
                    elseif not v and r.a.ends and w.i > 1 then one(w.h).pose = r.a.ends end
                end
            end
        end
    end
    return M
end
return A
