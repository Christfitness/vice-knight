-- Choosing whom the batarangs go to. The quick throw (D-pad right twice, B on the keyboard) goes for an enemy near the middle.
--   HOLD D-pad right, or B: marks on every enemy in reach, one of them chosen
--   right stick to the side, or Q / E: the next one. Right stick up, or F: he gets one as well (up to three)
--   let go: thrown, one after the other. B on the controller, or BACKSPACE: nothing is thrown
-- The button is only taken from the game when an enemy is in reach: otherwise the game's own menu comes as always.
-- batman_grapple_glide.luau makes it once (bat.aim). It belongs in scripts\lib.
local P = {}

-- ===== change a number here, save, and it reloads while the game runs =====
P.set = {
    ON = 1,                 -- 0: only the quick throw, as before
    HOLD = 0.25,            -- so long it has to be held before the marks come (seconds)
    REACH = 45.0,           -- how far away somebody may be (metres)
    CONE = 50.0,            -- and how far to the side of where he looks (degrees)
    MOST = 3,               -- so many at once
    LONGEST = 12.0,         -- it lets go by itself after that
    QUICK = 10.0,           -- the quick throw goes for an enemy this close to the middle of the picture (degrees). 0 = only what the old way finds
    HIT = 0.28,             -- a blow that lands sooner than this (seconds) breaks it off, so that he can take it or answer it. 0 = never
}

function P.new(d)                                -- d: game, log, target, pad ("DPAD_RIGHT"), key ("B"), quiet (the menu is open)
    local S, game, log, T, input = P.set, d.game, d.log, d.target, vise.input
    local A = { on = false, queue = {} }
    local how = { up = 25.0, down = 40.0, low = 60.0 }
    local state, t, by = "idle", 0.0, nil        -- idle, held (not long enough yet), choose, done (until the button is up)
    local pins, up_was, steps, head, swing, took, other = {}, false, 0, nil, 0.0, false, false
    local early, own, me, calm = 0.0, nil, nil, 0.0      -- the camera's turn before the first step; which way he looked at the start; he; the stick after letting go
    local LOOK = { vise.joaat("INPUT_LOOK_LR"), vise.joaat("INPUT_LOOK_UD"), vise.joaat("INPUT_DUCK") }     -- while he chooses, the stick doesn't turn the camera, and B doesn't duck
    local KEYS = { vise.joaat("INPUT_COVER"), vise.joaat("INPUT_ENTER") }                                   -- Q, E and F on the keyboard
    local MENU = vise.joaat("INPUT_DETONATE")                                                               -- on the same button as D-pad right: the game's own menu
    local function hold(list) for _, h in ipairs(list) do game("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end end
    local function pinned(h) for i, q in ipairs(pins) do if q == h then return i end end return nil end
    local function still(h) for i = 1, T.n do if T.list[i].h == h then return T.list[i] end end return nil end
    local function pin()
        local c = T.chosen
        local i = c and pinned(c.h)
        if i then table.remove(pins, i) elseif c and #pins < S.MOST then pins[#pins + 1] = c.h end
    end
    local function stop(why)
        if state == "choose" then
            local h = own and game("ENTITY::GET_ENTITY_HEADING", "h->f32", me)
            log(string.format("batarang: choosing ends, %s, after %.1f s and %d steps, the camera turned by %.0f degrees (%.0f before the first step), he by %.0f for the game", why or "?", t, steps, swing,
                steps > 0 and early or swing, h and math.abs(math.deg((h - own + math.pi) % (2 * math.pi) - math.pi)) or 0.0))
            calm = 0.5
        end
        state, A.on = "done", false
        table.clear(pins)
        T.free()
    end

    -- Every frame, after the target library. can: his hand is free, and he isn't on the line or in a car. Gives back true when a quick throw is wanted
    function A.step(ped, px, py, pz, real, can)
        local pad, key = input.pad_is_down(d.pad) == true, input.is_down(d.key) == true
        -- pressed with VIEW held it calls the car: then it is nothing for here until it is up again
        if not pad then other = false elseif state == "idle" and input.pad_is_down("VIEW") == true then other = true end
        if other then pad = false end
        me = ped
        if not pad and not key then
            if calm > 0.0 then                   -- the stick is still out from the last step: the camera waits until it is back
                calm = calm - real
                if math.abs(input.pad_axis("RX") or 0.0) > 0.25 or math.abs(input.pad_axis("RY") or 0.0) > 0.25 then hold(LOOK) else calm = 0.0 end
            end
            local was = state
            if was == "choose" then              -- let go: those who were marked first, then the one who is chosen
                local names = {}
                for _, h in ipairs(pins) do if still(h) then names[#names + 1] = h end end
                local c = T.chosen
                if c and not pinned(c.h) and #names < S.MOST then names[#names + 1] = c.h end
                local n = T.n
                stop(#names > 0 and string.format("let go, %d chosen of %d", #names, n) or "nobody left")
                A.queue = names
                if #names > 1 and vise.events and vise.events.emit then pcall(vise.events.emit, "batman:moment", { what = "batarang_many", n = #names }) end
            end
            state, took = "idle", false
            return was == "held" and by == "key"                                 -- a short press on the keyboard: thrown now
        end
        if d.quiet() or not can then stop("something else begins"); return false end
        if state == "idle" then
            state, t, by = "held", 0.0, key and "key" or "pad"
            how.reach, how.cone = S.REACH, S.CONE
            if S.ON ~= 0 then T.ask("batarang", how); T.hurry(ped, px, py, pz) end
            if S.ON == 0 or not T.best() then                                    -- no enemy there: the button is the game's, and the key throws at once as before
                state = "done"
                return key
            end
            took = true
        end
        if took and pad then game("PAD::_DEBOUNCE_CONTROL_ACTION", "i32,u32->", 0, MENU) end      -- from the first frame on, until it is up
        if state == "done" then return false end
        t = t + real
        T.ask("batarang", how)
        if state == "held" then
            if t > 0.10 then hold(LOOK) end                                      -- longer than a tap: a step made too early mustn't turn the camera either
            if t < S.HOLD then return false end
            if not T.chosen then stop(); return false end
            state, A.on, steps, head, swing, early = "choose", true, 0, nil, 0.0, 0.0
            own = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
            table.clear(pins)
            log(string.format("batarang: choosing, %d in reach", T.n))
        end
        T.held = T.chosen ~= nil                                                 -- from now on only he changes it
        hold(LOOK)
        if key then hold(KEYS) end
        local _, _, h = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        if h then
            head = head or h
            swing = math.max(swing, math.abs(math.deg((h - head + math.pi) % (2 * math.pi) - math.pi)))
        end
        if input.pad_is_down("B") == true or input.just_pressed("BACKSPACE") == true then stop("broken off"); return false end
        if t > S.LONGEST then stop("too long"); return false end
        local dir = T.flick()
        if input.just_pressed("E") == true then dir = 1 elseif input.just_pressed("Q") == true then dir = -1 end
        if dir ~= 0 then
            if steps == 0 then early = swing end
            steps = steps + 1
            T.turn(dir)
        end
        local y = input.pad_axis("RY") or 0.0
        local up = y > 0.70 and math.abs(input.pad_axis("RX") or 0.0) < 0.40
        if up and not up_was or input.just_pressed("F") == true then pin() end
        up_was = up or up_was and y > 0.35
        local c = T.chosen                                                       -- the marks
        for i = 1, T.n do
            local e = T.list[i]
            local n = pinned(e.h)
            if n and c and c.h == e.h then       -- he has the big one
            elseif n then T.mark(e.x, e.y, e.z, { look = "pinned", name = e.h .. "p", n = n })
            elseif e.seen and not (c and c.h == e.h) then T.mark(e.x, e.y, e.z, { look = "soft", name = e.h }) end
        end
        if c then T.mark(c.x, c.y, c.z, { look = "chosen", n = pinned(c.h) or #pins > 0 and #pins < S.MOST and #pins + 1 or nil }) elseif T.n == 0 then stop("nobody left") end
        return false
    end
    -- the next one of those he chose, when his hand is free again
    function A.next(free)
        if not free or #A.queue == 0 then return nil end
        local h = table.remove(A.queue, 1)
        return vise.native.handle_valid(h) and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true) ~= true and h or nil
    end
    function A.cancel(why) if state == "choose" then stop(why) end; table.clear(A.queue) end

    -- a quick throw: is an enemy near the middle of the picture? The game's own question for the nearest person finds nobody here
    local function middle(ped, px, py, pz)
        if S.QUICK <= 0.0 then return nil end
        how.reach, how.cone = S.REACH, S.CONE
        T.ask("batarang", how)
        if T.n == 0 then T.hurry(ped, px, py, pz) end
        local best, who = S.QUICK, nil
        for i = 1, T.n do
            local e = T.list[i]
            if e.seen and e.foe and e.off < best and still(e.h) then best, who = e.off, e.h end
        end
        return who
    end

    -- Every frame, for the main script. Gives back whether a batarang is asked for now; bat.at is the one it is for
    local FIGHTS, was = { "X", "Y", "A" }, {}
    function A.frame(bat, ped, px, py, pz, real, mode, allowed, blade)
        local pressed = input.just_pressed("R") == true or input.just_pressed("T") == true or input.just_pressed("C") == true
        for i, b in ipairs(FIGHTS) do
            local down = input.pad_is_down(b) == true
            if down and not was[i] then pressed = true end
            was[i] = down
        end
        -- he strikes, counters or dodges, or a blow is about to get him: his hands are free at once. As long as they only come closer he goes on aiming
        local f, blow = bat.fight, false
        if f and S.HIT > 0.0 then
            for i = 1, 2 do
                local a = i == 1 and f.foe or f.second
                if a and a.threat and a.phase == "blow" and (a.left or 9.0) < S.HIT then blow = true end
            end
        end
        A.fast = mode == "idle" and (pressed or blow)
        if A.fast and pressed and f and bat.time and bat.kind == "aim_" then f.hands = f.now + 0.3 end
        if A.on and A.fast then
            A.cancel(pressed and "he defends himself" or "a blow gets him")
            if not pressed then state, t = "held", -0.55 end                     -- the button is still down: the marks come back after it
        end
        local free = (mode == "idle" or mode == "glide" or mode == "throw") and allowed
        if not bat.time then bat.kind, bat.t0, bat.next = "throw_", 0.0, nil end      -- nothing is left of the last one
        local fine, quick = pcall(A.step, ped, px, py, pz, real, free)
        if not fine then
            log("batarang: choosing is off, " .. string.sub(tostring(quick), 1, 160))
            A.on, bat.aim = false, nil
            return blade
        end
        bat.close = nil
        if (quick or blade) and allowed then bat.close = middle(ped, px, py, pz); bat.at = bat.close end
        if quick then bat.by = d.key; return allowed end
        if not blade then
            bat.at = A.next(free and bat.rest <= 0.0 and (not bat.time or bat.time > (bat.next or 0.40))) or bat.at
            if bat.at then bat.by = "choosing"; return true end
        end
        return blade
    end
    return A
end

return P
