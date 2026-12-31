-- What the fight writes on the screen: how many hits in a row, and the sign over somebody who is about to strike him. And slow motion on the last one.
-- batman_fight.luau says when, batman_grapple_glide.luau draws it. It belongs in scripts\lib.

local I = {}

-- ===== change a number here, save, and it reloads while the game runs =====
-- how big the count is and whether there is one: COUNT in batman_fight.luau. Slow motion: SLOW and SLOW_FOR there
I.set = {
    ASIDE = 0.72,           -- the count: so far to the right of the middle of the screen (1 = the height of the screen). -0.72 = on the left
    UP = 0.10,              -- and so far above the middle
    ACCENT = { 1.00, 0.76, 0.24 },      -- its one colour: each hit flashes in it, and the line under it
    SIGN = 1.0,             -- how big the sign over somebody who strikes is. 0 = none
    SIGN_COLOUR = { 0.30, 0.66, 1.00 },
}
-- the pictures of the numbers are scripts\batman_fight\count_0.png to count_9.png. In them a number is 192 high, 30 from the edge, all of it is 223 x 252
local PIC = {}
for i = 0, 9 do PIC[i] = "batman_fight/count_" .. i .. ".png" end
local HIGH, EDGE, WIDE, TALL = 192.0, 30.0, 223.0, 252.0
local SLANT, GAP, THICK = 0.20, 0.095, 0.18
local function far(i) return i == 1 and 0.47 or 0.705 end                        -- from one number to the next (1 = its height)
-- the same numbers as strokes, for when the pictures aren't there: x, y, x, y, ...
local LINES = {
    [0] = { { 0.384, 0.090, 0.590, 0.090, 0.680, 0.202, 0.560, 0.798, 0.426, 0.910, 0.220, 0.910, 0.130, 0.798, 0.250, 0.202, 0.384, 0.090 } },
    [1] = { { 0.166, 0.270, 0.429, 0.055, 0.240, 1.000 } },
    [2] = { { 0.227, 0.315, 0.250, 0.202, 0.384, 0.090, 0.590, 0.090, 0.680, 0.202, 0.645, 0.375, 0.139, 0.775, 0.112, 0.910, 0.628, 0.910 } },
    [3] = { { 0.233, 0.285, 0.250, 0.202, 0.384, 0.090, 0.590, 0.090, 0.680, 0.202, 0.641, 0.393, 0.531, 0.485, 0.278, 0.485 }, { 0.278, 0.485, 0.531, 0.485, 0.605, 0.577, 0.560, 0.798, 0.426, 0.910, 0.220, 0.910, 0.130, 0.798, 0.147, 0.715 } },
    [4] = { { 0.579, 0.000, 0.167, 0.675, 0.720, 0.675 }, { 0.625, 0.000, 0.425, 1.000 } },
    [5] = { { 0.772, 0.090, 0.287, 0.090, 0.218, 0.435, 0.521, 0.435, 0.611, 0.547, 0.560, 0.798, 0.426, 0.910, 0.220, 0.910, 0.130, 0.798, 0.147, 0.715 } },
    [6] = { { 0.663, 0.285, 0.680, 0.202, 0.590, 0.090, 0.384, 0.090, 0.250, 0.202, 0.130, 0.798, 0.220, 0.910, 0.426, 0.910, 0.560, 0.798, 0.612, 0.542, 0.522, 0.430, 0.204, 0.430 } },
    [7] = { { 0.182, 0.090, 0.707, 0.090, 0.678, 0.235, 0.214, 1.000 } },
    [8] = { { 0.384, 0.090, 0.590, 0.090, 0.680, 0.202, 0.641, 0.393, 0.531, 0.485, 0.285, 0.485, 0.211, 0.393, 0.250, 0.202, 0.384, 0.090 }, { 0.285, 0.485, 0.531, 0.485, 0.605, 0.577, 0.560, 0.798, 0.426, 0.910, 0.220, 0.910, 0.130, 0.798, 0.175, 0.577, 0.285, 0.485 } },
    [9] = { { 0.147, 0.715, 0.130, 0.798, 0.220, 0.910, 0.426, 0.910, 0.560, 0.798, 0.680, 0.202, 0.590, 0.090, 0.384, 0.090, 0.250, 0.202, 0.198, 0.458, 0.288, 0.570, 0.606, 0.570 } },
}

function I.new(d, first)
    local S, game, clock = I.set, d.game, d.clock
    local show = {}
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end

    -- ===== slow motion on the last hit =====
    -- The game is told to run slower (MISC::SET_TIME_SCALE), and it must never stay that way. So this goes by the real clock and by nothing else, it has
    -- a tick of its own (batman_grapple_glide.luau), and afterwards it looks for some seconds whether the game really has its speed back.
    -- on: it is going on. set: what the game was told last. k: how fast it went since the last tick, the time of everything of ours is taken times this
    local slow = { on = false, set = 1.0, k = 1.0, low = 1.0, b1 = 1.0, b2 = 1.0, told = 0 }
    show.slow = slow
    local BACK, OUT = 0.35, 0.12                                                 -- seconds until it is back at full speed: at the end, and when he goes on
    local MARK = "fight_slow_on"                                                 -- set while it is on. Still there after a restart: then it is repaired
    local function tell(v)
        if v < 1.0 then slow.b1, slow.b2 = v, slow.b1 end
        slow.set = v
        local fine = pcall(vise.native.call, "MISC::SET_TIME_SCALE", "f32->", v)
        if not fine and vise.native.available() then slow.dead = true end
        return fine
    end
    local function read() return first("slow_read") and game("MISC::_GET_SCRIPT_TIME_SCALE", "->f32") or nil end
    local function near(a, b) return math.abs(a - b) < 0.003 end
    local function mine(r) return r < 0.998 and (near(r, slow.low) or near(r, slow.b1) or near(r, slow.b2)) end      -- a speed that comes from here
    local function watch() slow.check = { n = 0, next = clock(), till = clock() + 6.0 } end
    local function say(s) slow.told = slow.told + 1; if slow.told <= 60 then d.log("fight: " .. s) end end
    if vise.storage.get(MARK) == "yes" then watch(); slow.check.any = true end

    -- the game gets its speed back, now. Can be called at any time
    function slow.off(why)
        if not slow.on then return end
        slow.on = false
        tell(1.0)
        watch()
        say(string.format("slow motion over after %.2f s: %s", clock() - slow.began, why or "?"))
    end
    -- the same in a tenth of a second: he goes on
    function slow.ease() if slow.on and not slow.out then slow.out, slow.from = clock(), slow.set end end
    -- v: how fast the game goes. long: for so many seconds of real time
    function slow.start(v, long, ped)
        if slow.dead or slow.on or not (v > 0.0 and v < 1.0) or not first("slow") then return false end
        local r = read()
        if r and math.abs(r - 1.0) > 0.01 then say(string.format("no slow motion, the game's speed is %.2f already", r)); return false end
        v = clamp(v, 0.10, 1.0)
        vise.storage.set(MARK, "yes")
        slow.low, slow.b1, slow.b2, slow.began, slow.last, slow.sum, slow.long, slow.out, slow.ped, slow.check = v, v, v, clock(), clock(), 0.0, clamp(long, 0.1, 3.0), nil, ped, nil
        slow.w = { n = 0, real = 0.0, want = 0.0, ticks = 0.0, frames = 0.0, timer = game("MISC::GET_GAME_TIMER", "->i32") }
        slow.on = true
        tell(v)
        r = read()
        if r and not near(r, v) then                                             -- the game can lock its speed: then it takes nothing
            slow.no = (slow.no or 0) + 1
            if slow.no >= 3 then slow.dead = true end
            slow.off(string.format("the game doesn't take it, its speed is %.2f", r))
            return false
        end
        return true
    end
    -- Is it as thought? The ticks come in real time (the mod tool measures them with the system's clock), the game's own clock goes slower. If the game
    -- doesn't slow down, it is left alone. If the ticks were in the game's time already, nothing of ours is slowed down twice
    local function weigh(raw, gap)
        local w = slow.w
        if not w then return end
        w.n, w.real, w.want, w.ticks = w.n + 1, w.real + gap, w.want + gap * slow.set, w.ticks + raw
        w.frames = w.frames + (first("frame_time") and game("MISC::GET_FRAME_TIME", "->f32") or 0.0)
        if w.real < 0.20 or w.n < 4 then return end
        slow.w = nil
        local now = game("MISC::GET_GAME_TIMER", "->i32")
        local timer, half = now and w.timer and (now - w.timer) / 1000.0 or 0.0, 0.5 * (w.real + w.want)
        if timer <= 0.0 and w.frames <= 0.0 then return end                      -- neither can be asked
        local slower = timer > 0.0 and timer < half or w.frames > 0.0 and w.frames < half
        if slower then slow.same = w.ticks < half end
        if not slow.weighed or not slower then
            slow.weighed = true
            say(string.format("in %.2f s the game's clock went %.2f s, its frames %.2f s, the ticks %.2f s: %s", w.real, timer, w.frames, w.ticks,
                not slower and "it doesn't go slower, so no slow motion" or slow.same and "the ticks are in the game's time" or "the ticks are in real time"))
        end
        if not slower then slow.dead = true; slow.off("the game doesn't go slower") end
    end
    -- afterwards: does the game have its speed back? If it still has one from here (somebody put it back, or it couldn't be told), then once more
    local function look_after(now)
        local c = slow.check
        if now < c.next or not vise.native.available() then return end
        c.n = c.n + 1
        local r, bad = read(), false
        if r then bad = c.any and r < 0.998 or mine(r) elseif c.n <= 3 then bad = true end      -- it can't be asked: said three times, that has to do
        if bad then
            tell(1.0)
            if r and not c.told then c.told = true; say(string.format("the game still went at %.2f, told again", r)) end
            c.till = math.min(math.max(c.till, now + 6.0), (c.first or now) + 120.0)
            c.first = c.first or now
        end
        c.next = now + (bad and r and c.n < 40 and 0.0 or bad and 1.0 or 0.25)
        if not bad and (c.any or now > c.till) or now > c.till + 1.0 then slow.check = nil; vise.storage.set(MARK, "") end
    end
    local function step(raw)
        local now = clock()
        if not slow.on then
            slow.k = 1.0
            if slow.check then look_after(now) end
            return
        end
        slow.k = slow.same and 1.0 or slow.set
        local gap, t = now - slow.last, now - slow.began
        slow.last, slow.sum = now, slow.sum + raw
        if gap > 0.30 or gap < 0.0 then slow.k = 1.0; slow.off(string.format("nothing went on for %.1f s", gap)); return end      -- the pause menu, a loading screen
        if math.max(t, slow.sum) > slow.long + BACK + 0.20 then slow.off("time is up"); return end
        if not vise.native.available() then return end
        local r = read()
        if r and not near(r, slow.set) then
            if mine(r) then slow.off("the game doesn't take it any more")
            else slow.on = false; slow.set = 1.0; watch(); say(string.format("slow motion over after %.2f s: something else has set the game's speed to %.2f", t, r)) end
            return
        end
        if slow.ped and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", slow.ped, true) == true then slow.off("he is dead"); return end
        weigh(raw, gap)
        if not slow.on then return end
        local v = slow.low + (1.0 - slow.low) * smooth((t - slow.long) / BACK)
        if slow.out then v = math.max(v, slow.from + (1.0 - slow.from) * smooth((now - slow.out) / OUT)) end
        if v > 0.99 then slow.off(slow.out and "he goes on" or "as long as it should be") elseif v ~= slow.set then tell(v) end
    end
    -- every tick, on its own. If anything goes wrong in here, the game gets its speed back and there is no more slow motion
    function slow.step(raw)
        if not slow.on and not slow.check and slow.k == 1.0 then return end
        local fine, why = pcall(step, raw)
        if fine then return end
        slow.dead, slow.on, slow.k = true, false, 1.0
        tell(1.0)
        watch()
        say("no more slow motion, " .. string.sub(tostring(why), 1, 120))
    end
    -- the same limit once more, from the other tick
    function slow.guard() if slow.on and clock() - slow.began > slow.long + BACK + 0.30 then slow.off("time is up") end end

    -- ===== the count =====
    -- n: how many. at: when the last one landed. left: seconds until the row is over. gone: since when it is over
    local c = { n = 0, len = 0, at = -9.0, born = -9.0, left = 0.0, seen = -9.0, big = 1.0, load = nil, tries = 0, lines = false }
    local nums = { 0, 0, 0, 0 }
    -- a hit more: n in a row. heavy: it was a counter
    function show.count(n, big, heavy)
        c.big, c.at, c.gone, c.last, c.weight = big or 1.0, clock(), nil, nil, heavy and 1.5 or 1.0
        if n ~= c.n then
            if c.n < 2 or n < c.n then c.born = c.at end
            c.n, c.len = n, 0
            local k = clamp(math.floor(n), 0, 9999)
            repeat c.len = c.len + 1; nums[c.len] = k % 10; k = math.floor(k / 10) until k == 0      -- the last one first
        end
        c.load = c.load or 0                                                     -- the pictures are read while there is only one hit
    end
    -- the row is over. why: "hit" = somebody got him, else time was up
    function show.over(why)
        if c.n >= 2 and not c.gone then c.gone, c.why = clock(), why else c.n = 0 end
    end
    function show.last() c.last = clock() end                                    -- that was the last one of them
    -- left: seconds until the row is over
    function show.step(left)
        if c.n > 0 then c.left, c.seen = left, clock() end
        if show.bad then d.log("fight: the count can't be drawn, " .. string.sub(tostring(show.bad), 1, 120)); show.bad = nil end
    end

    -- ===== the sign over somebody who is about to strike =====
    local signs, bx, by = {}, buffer.create(16), buffer.create(16)
    for i = 1, 4 do signs[i] = { at = -9.0, u = 0.0, x = 0.0, y = 0.0, s = 0.0, a = 0.0 } end
    local function see(x, y, z)                                                  -- where on the screen, 0 to 1
        if game("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, bx, by) ~= true then return nil end
        return buffer.readf32(bx, 0), buffer.readf32(by, 0)
    end
    -- said every frame while h is about to strike. u: 0 = it begins, 1 = it lands. high: how far over the middle of him
    -- open: nil = there is no set moment for the counter. false: not yet, the strokes are thin and dull. true: now, they flash up. dead: he pressed too early
    function show.sign(h, u, high, open, dead)
        if S.SIGN <= 0.0 then return end
        slow.ease()                                                              -- not in slow motion: that one was not the last
        local now, m = clock(), nil
        for i = 1, 4 do local q = signs[i]; if q.h == h then m = q; break elseif not m or q.at < m.at then m = q end end
        if m.h ~= h or now - m.at > 0.4 then m.h, m.born, m.open = h, now, nil end
        if open and not m.open then m.now = now end
        m.wait, m.open, m.dead = open == false, open, dead == true
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if not x then return end
        local a, b = see(x, y, z + high)
        local _, top = nil, nil
        if a then _, top = see(x, y, z + high + 0.25) end
        m.at, m.u, signs.any = now, clamp(u, 0.0, 1.0), true
        if top and a > 0.02 and a < 0.98 and b > 0.05 and b < 0.95 then m.x, m.y, m.s, m.a = a, b, math.abs(top - b) * 4.0, 0.0
        else                                                                     -- he isn't in the picture: at its edge, on the side where he is
            local cam = d.camera()
            if not cam then m.at = -9.0; return end
            local c1, s1 = math.cos(cam.heading), math.sin(cam.heading)
            local dx, dy = x - cam.x, y - cam.y
            m.a = math.atan2(dx * c1 + dy * s1, -dx * s1 + dy * c1)              -- 0 = ahead, to the right is positive
            m.x, m.y, m.s = nil, nil, 0.0
        end
    end
    -- who is about to strike him, apart from h?
    function show.warned(h)
        local now = clock()
        for i = 1, 4 do if signs[i].h ~= h and now - signs[i].at < 0.30 then return true end end
        return false
    end

    -- ===== drawing. No game calls from here on =====
    local ui = vise.ui
    local function strokes(k, x, y, high, r, g, b, a, thick)
        for _, p in ipairs(LINES[k]) do
            for i = 1, #p - 3, 2 do                                              -- at a corner each goes on a little, so that no gap is left
                local dx, dy = p[i + 2] - p[i], p[i + 3] - p[i + 1]
                local m = 0.045 / math.sqrt(dx * dx + dy * dy)
                local e, f = i > 1 and m or 0.0, i < #p - 3 and m or 0.0
                ui.draw_line(x + (p[i] - dx * e) * high, y + (p[i + 1] - dy * e) * high, x + (p[i + 2] + dx * f) * high, y + (p[i + 3] + dy * f) * high, r, g, b, a, thick)
            end
        end
    end
    -- all of it: the left edge, the middle and the height
    local function number(x, y, high, r, g, b, a)
        if a < 0.004 then return end
        local k = high / HIGH
        for pass = c.lines and 1 or 2, 2 do
            local at = x
            for i = c.len, 1, -1 do
                local n = nums[i]
                if not c.lines then ui.draw_image(PIC[n], at - EDGE * k, y - (0.5 * HIGH + EDGE) * k, WIDE * k, TALL * k, r, g, b, a)
                elseif pass == 1 then strokes(n, at, y - 0.5 * high, high, 0.04, 0.05, 0.06, 0.75 * a, (THICK + 0.07) * high)
                else strokes(n, at, y - 0.5 * high, high, r, g, b, a, THICK * high) end
                at = at + far(n) * high
            end
        end
    end
    -- a line with slanted ends, dark round it
    local function bar(x, y, long, thick, r, g, b, a)
        if long < 1.0 or a < 0.01 then return end
        ui.draw_line(x - 2.0, y, x + long + 2.0, y, 0.04, 0.05, 0.06, 0.55 * a, thick + 4.0)
        local n = 3
        for i = 0, n - 1 do
            local v = (i + 0.5) / n - 0.5
            ui.draw_line(x - v * thick * 0.6, y + v * thick, x + long - v * thick * 0.6, y + v * thick, r, g, b, a, thick / n + 0.6)
        end
    end
    local function count(w, h, now)
        if c.load and c.load < 10 then                                           -- one picture each time, not to be seen yet
            if ui.draw_image(PIC[c.load], 0.0, 0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.0) then c.load = c.load + 1
            else c.tries = c.tries + 1; if c.tries >= 20 then c.lines, c.load = true, 10 end end
        end
        if c.n < 2 or now - c.seen > 0.35 then return end
        local t, A = now - c.at, S.ACCENT
        local kick = 0.34 * c.weight * math.exp(-13.0 * t) * math.cos(20.0 * t)
        local rest = smooth((t - 0.55) / 0.80)
        local hot = math.exp(-5.5 * math.max(0.0, t - 0.03))
        if c.last then hot = math.max(hot, 1.0 - smooth((now - c.last - 1.1) / 0.5)); rest = rest * smooth((now - c.last - 1.2) / 0.6) end
        local run = clamp(c.left, 0.0, 1.0)                                      -- the last second
        local high = h * c.big * (0.088 + 0.020 * clamp((c.n - 2) / 18.0, 0.0, 1.0)) * (1.0 - 0.13 * rest) * (1.0 + kick)
        local a = (1.0 - 0.16 * rest) * (0.45 + 0.55 * run)
        local long = SLANT - GAP
        for i = 1, c.len do long = long + far(nums[i]) end
        local cx = w * 0.5 + math.min(math.abs(S.ASIDE) * h, w * 0.5 - 0.13 * h) * (S.ASIDE < 0.0 and -1.0 or 1.0)
        local cy = h * (0.5 - S.UP)
        local r, g, b = 1.0 + (A[1] - 1.0) * hot, 1.0 + (A[2] - 1.0) * hot, 1.0 + (A[3] - 1.0) * hot
        if c.gone then
            local q = now - c.gone
            if c.why == "hit" and ui.push_clip_rect and ui.pop_clip_rect then    -- cut in two, and both halves slip apart
                q = q / 0.45
                if q >= 1.0 then c.n = 0; return end
                local go = 1.0 - (1.0 - q) ^ 3
                a = (1.0 - q * q) * 0.95
                local x, s, y = cx - 0.5 * long * high, go * 0.30 * high, go * 0.05 * high + q * q * 0.35 * high
                ui.push_clip_rect(math.max(0.0, x - high), math.max(0.0, cy - high * 2.0 - y * 0.2), long * high + 2.0 * high, high * 2.0)
                number(x + s, cy - y * 0.2, high, 0.86, 0.88, 0.92, a)
                ui.pop_clip_rect()
                ui.push_clip_rect(math.max(0.0, x - high), cy + y, long * high + 2.0 * high, high * 2.0)
                number(x - s, cy + y, high, 0.86, 0.88, 0.92, a)
                ui.pop_clip_rect()
                if q < 0.45 then
                    local e = smooth(q / 0.18)
                    ui.draw_line(x - 0.35 * high, cy, x - 0.35 * high + (long + 0.7) * high * e, cy, A[1], A[2], A[3], 1.0 - q / 0.45, math.max(2.0, 0.035 * high))
                end
                return
            end
            q = q / 0.35                                                         -- time was up: it goes, quietly
            if q >= 1.0 then c.n = 0; return end
            number(cx - 0.5 * long * high, cy, high * (1.0 - 0.06 * q), r, g, b, 0.38 * (1.0 - q) ^ 1.5)
            return
        end
        local x = cx - 0.5 * long * high
        if hot > 0.05 and not c.lines then                                       -- light behind it when a hit lands
            local s = high * (1.9 + 0.35 * c.len)
            ui.draw_image("batman_fight/glow.png", cx - s * 0.5, cy - s * 0.5, s, s, A[1], A[2], A[3], 0.42 * math.min(1.0, hot) * a)
        end
        number(x, cy, high, r, g, b, a)
        -- the line under it: long and bright with the hit, thin at rest, and in the last second it runs out
        local e = 1.0 - math.exp(-16.0 * t)
        bar(x - 0.02 * high, cy + 0.68 * high, (long - SLANT + 0.02) * high * e * run, math.max(2.0, 0.060 * high * (1.0 - 0.35 * rest)), A[1], A[2], A[3], (0.95 - 0.35 * rest * run))
    end
    -- short strokes in a fan over his head that point at him. They close in on him as the blow comes, and flash
    local FAN = { -1.05, -0.36, 0.36, 1.05 }
    -- a blade out of lines: from both its ends to all of its width at m
    local function kite(x1, y1, x2, y2, mx, my, dx, dy, wide, n, r, g, b, a)
        local thick = math.max(1.2, wide / n * 1.35)
        for i = 0, n - 1 do
            local o = (i / (n - 1) - 0.5) * math.max(0.0, wide - thick)
            ui.draw_line(x1, y1, mx - dy * o, my + dx * o, r, g, b, a, thick)
            ui.draw_line(x2, y2, mx - dy * o, my + dx * o, r, g, b, a, thick)
        end
    end
    local function sign(m, w, h, now)
        local age = now - m.at
        if age > 0.16 then return end
        local B, u, x, y, s, turn = S.SIGN_COLOUR, m.u, nil, nil, nil, 0.0
        if m.x then x, y, s = m.x * w, m.y * h, clamp(m.s * h * 0.40, h * 0.050, h * 0.120) * S.SIGN
        else
            local sx, sy = math.sin(m.a), -math.cos(m.a)
            s = h * 0.095 * S.SIGN
            x, y, turn = w * 0.5 + sx * math.min(w * 0.5 - 0.10 * h, 0.74 * h), h * 0.5 + sy * 0.36 * h, m.a + math.pi      -- the fan looks inwards, its point to where he is
        end
        local a = 1.0 - clamp((age - 0.08) / 0.08, 0.0, 1.0)
        local pop = 1.0 + 0.7 * math.exp(-18.0 * (now - m.born))
        local flash = 0.5 + 0.5 * math.cos((now - m.born) * (16.0 + 22.0 * u))   -- quicker and quicker
        local late = smooth((u - 0.72) / 0.2)
        flash = math.max(0.25 + 0.75 * flash, late)
        if m.wait then flash, a, late = 0.10, a * 0.62, 0.0                      -- he comes, but it isn't time yet
        elseif m.open then flash, late, pop = 1.0, 1.0, 1.0 + 0.9 * math.exp(-14.0 * (now - m.now)) end      -- now: a jump in size, and white until it lands
        if m.dead then flash, a, B = 0.0, a * 0.60, { 0.46, 0.48, 0.52 } end     -- pressed too early: grey, it doesn't count now
        local lit = 0.70 + 0.30 * flash
        local from = s * (0.13 + 0.62 * (1.0 - smooth(u))) * pop
        local long = s * (0.66 + 0.20 * late)
        local thick = math.max(4.0, s * (0.17 + 0.05 * late))
        for i = 1, 4 do
            local q = FAN[i] * (1.0 - 0.10 * u) + turn
            local dx, dy = math.sin(q), -math.cos(q)
            local k = (i == 1 or i == 4) and 0.80 or 1.0
            local x1, y1, x2, y2 = x + dx * from, y + dy * from, x + dx * (from + long * k), y + dy * (from + long * k)
            local mx, my = x1 + (x2 - x1) * 0.36, y1 + (y2 - y1) * 0.36
            kite(x1 - dx * 3.0, y1 - dy * 3.0, x2 + dx * 5.0, y2 + dy * 5.0, mx, my, dx, dy, thick + 5.0, 4, 0.02, 0.04, 0.09, 0.42 * a)
            kite(x1, y1, x2, y2, mx, my, dx, dy, thick, 5, B[1] * lit, B[2] * lit, B[3] * lit, a)
            kite(x1 + dx * long * 0.10, y1 + dy * long * 0.10, x1 + (x2 - x1) * 0.80, y1 + (y2 - y1) * 0.80, mx, my, dx, dy, thick * 0.52, 3, B[1] + (0.95 - B[1]) * flash, B[2] + (0.98 - B[2]) * flash, 1.0, a)
        end
    end
    local function all(w, h)
        local now = clock()
        if c.n >= 2 or c.load and c.load < 10 then count(w, h, now) end
        if not signs.any then return end
        signs.any = false
        for i = 1, 4 do if now - signs[i].at < 0.16 then signs.any = true; sign(signs[i], w, h, now) end end
    end
    -- called while the screen is drawn: no game calls in here. A mistake in it must not take the rope and the rest with it
    function show.draw(w, h)
        if show.off or c.n < 2 and not signs.any and (not c.load or c.load >= 10) then return end
        local fine, why = pcall(all, w, h)
        if not fine then show.off, show.bad = true, why end
    end
    function show.clear() c.n, c.gone = 0, nil; for i = 1, 4 do signs[i].at, signs[i].h = -9.0, nil end end
    return show
end

return I
