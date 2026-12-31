-- Batman's weather: a stormy night over the city. Heavy rain, thick fog, wind, wet streets with big puddles, now and then lightning and thunder.
-- It comes softly, and when it goes the weather is the game's own again. In the menu: Weather. No key of its own.
-- It holds the few values of the picture that make rain and fog, and lets them go again. The game's plan for its weather isn't touched.
-- Hands off in missions and cutscenes: there it goes, and comes back afterwards.

-- ===== change a number here, save, and it reloads while the game runs =====
local SET = {
    ON = false,             -- true: it is there from the start. In the menu: Weather, Batman (weather.batman)
    STRENGTH = 2,           -- 1 light, 2 normal, 3 full (weather.strength)
    NIGHT = false,          -- true: only from FROM to TO o'clock (weather.night)
    FROM = 19.5, TO = 6.5,
    IN = 15.0, OUT = 15.0,  -- so many seconds until it is there, and until it is gone
    QUICK = 4.0,            -- in front of a mission it goes in this time, in a cutscene three times as fast
    BASE = "am_heavyshowerb", -- the weather of the game under it: its clouds and its rain. (am_heavyrain makes everything green.) "": his own weather stays under it
    GALE = 1,               -- 1: a windy weather of the game is mixed in, only for its wind (LEVELS: gale, share). The game takes its wind from the kind of weather. 0: none
    LIGHTNING = 1.0,        -- how often it flashes. 0 = never, 2 = twice as often
    OWN_FLASH = 0.0,        -- the game makes the lightning and the thunder itself. 1 = flashes and thunder of ours on top, 0 = none
    THUNDER = 0.7,          -- how loud the thunder of ours is, 0 to 1
    WET = 1.0,              -- the wet street, the puddles and the wet cars. 0 = as the game has them
    MOOD = 0.5,             -- 0 to 1: the colours colder and greyer
}
-- For each strength:
--   rain (0 to 1), many: how many times as many drops, drop: how big (1 = as the game has them, it goes up to 37 and 2 by itself)
--   fog: how thick (0.010 is the game's own "very foggy"), puddles and wet: the puddles and the wet street (0 to 1)
--   low, high: the wind goes to and fro between these two. gust, gusts: the weakest and the strongest gust. All four in km/h
--   gale: the windy weather of the game that is mixed in, share: how much of it (0 to 1). Measured in his game: heavy rain 50 % = 19 km/h, hurricane 35 % = 41,
--   hurricane 60 % = 62. cape, capes: the weakest and the strongest wind for his cape (m/s; above 18 it begins to jerk)
--   bolts: how likely the game's own lightning is (0 to 1), flash: the shortest and longest time between two flashes of ours (OWN_FLASH, seconds)
local LEVELS = {
    { rain = 0.8, many = 5.0, drop = 1.2, fog = 0.015, puddles = 0.5, wet = 0.7, low = 14.0, high = 28.0, gust = 15.0, gusts = 35.0, gale = "am_heavyrain", share = 0.35, cape = 5.0, capes = 8.0, bolts = 0.10, flash = { 45.0, 110.0 } },
    { rain = 1.0, many = 13.0, drop = 1.4, fog = 0.035, puddles = 0.8, wet = 0.9, low = 32.0, high = 50.0, gust = 30.0, gusts = 65.0, gale = "am_hurricane", share = 0.35, cape = 10.0, capes = 16.0, bolts = 0.25, flash = { 25.0, 75.0 } },
    { rain = 1.0, many = 25.0, drop = 1.5, fog = 0.055, puddles = 1.0, wet = 1.0, low = 50.0, high = 72.0, gust = 50.0, gusts = 95.0, gale = "am_hurricane", share = 0.60, cape = 13.0, capes = 18.0, bolts = 0.50, flash = { 14.0, 50.0 } },
}
-- =============================================================================

local clock, AUDIO = vise.time.clock, vise.audio
local function log(s) vise.log("[bat-weather] " .. string.sub(s, 1, 225)) end
local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
local bad = {}
local function game(name, sig, ...)
    local fine, a, b, c = pcall(vise.native.call, name, sig, ...)
    if fine then return a, b, c end
    if not bad[name] then bad[name] = true; log("call failed: " .. name .. ": " .. string.sub(tostring(a), 1, 120)) end
    return nil
end
-- Before a kind of call is made for the first time a mark is left. If the game closes within three seconds, that one stays off from then on
local held, sure = {}, nil
local function first(name)
    if held[name] == nil then
        local s = vise.storage.get("try_" .. name) or ""
        if s == "testing" then s = "off"; vise.storage.set("try_" .. name, s); log("the game closed at \"" .. name .. "\" last time, that stays off") end
        if s == "" then s = "testing"; vise.storage.set("try_" .. name, s); sure = clock() + 3.0 end
        held[name] = s
    end
    return held[name] ~= "off"
end
local function settle(s) for name, was in pairs(held) do if was == "testing" then held[name] = s; vise.storage.set("try_" .. name, s) end end; sure = nil end
local dice = 1 + math.floor(clock() * 1000.0) % 2147483000
local function own(a, b) dice = dice * 48271 % 2147483647; return a + (b - a) * (dice / 2147483647) end

-- ===== the values =====
-- name, what it is, and which number of LEVELS it is taken times ("all": none). Never less than the game has by itself at that moment, so a storm of its own
-- is not made weaker
local VALUES = {
    { "local_atmosphere_rain_probabiliy", 1.0, "rain" }, { "gpu_fx_density", 1.0, "rain" }, { "gpu_fx_heaviness", 1.0, "rain" }, { "local_atmosphere_rain_fog_intensity", 2.0, "rain" },
    { "gpu_fx_density_multiplier", 1.0, "many" }, { "gpu_drop_fx_size_x_multiplier", 1.0, "drop" }, { "gpu_drop_fx_size_y_multiplier", 1.0, "drop" },
    { "local_atmosphere_fog_density", 1.0, "fog" }, { "local_atmosphere_fog_falloff", 300.0, "all" }, { "local_atmosphere_fog_volume_mist_density_mult", 1.0, "all" },
    { "wind_prevailing_speed_min_at_bottom_falloff_kmh", 1.0, "low" }, { "wind_prevailing_speed_max_at_bottom_falloff_kmh", 1.0, "high" },
    { "wind_prevailing_speed_min_at_top_falloff_kmh", 1.2, "low" }, { "wind_prevailing_speed_max_at_top_falloff_kmh", 1.2, "high" },
    { "wind_gust_speed_min_kmh", 1.0, "gust" }, { "wind_gust_speed_max_kmh", 1.0, "gusts" }, { "wind_speed_mult", 1.0, "all" },
    { "force_all_vehicles_wet", 1.0, "wet" }, { "vfx_lightning_chance", 1.0, "bolts" }, { "vfx_thunder_chance", 1.0, "bolts" },
    { "postfx_correct_col_r", 0.88, "mood" }, { "postfx_correct_col_g", 0.97, "mood" }, { "postfx_correct_col_b", 1.10, "mood" },
}
for _, v in ipairs(VALUES) do v.hash = vise.joaat(v[1]) end
local holding = false
local function lay(level, k)                                                     -- k: how much of the way from the game's own value to ours
    if not first("values") then return end
    -- the colours: the three of them as bright as before together, but towards a cold grey
    local grey = 0.0
    if SET.MOOD > 0.0 then for _, v in ipairs(VALUES) do if v[3] == "mood" then grey = grey + (tonumber(game("VISE::_GET_TIMECYCLE_VAR", "u32->f32", v.hash)) or 1.0) / 3.0 end end end
    for _, v in ipairs(VALUES) do
        local fine, own_ = pcall(vise.native.call, "VISE::_GET_TIMECYCLE_VAR", "u32->f32", v.hash)
        if fine and type(own_) == "number" and own_ == own_ then
            local to
            if v[3] == "mood" then to = own_ + (grey * v[2] - own_) * clamp(SET.MOOD, 0.0, 1.0)
            elseif v[3] == "wet" and SET.WET <= 0.0 or v[3] == "bolts" and SET.LIGHTNING <= 0.0 then to = own_
            else to = math.max(own_, v[2] * (level[v[3]] or 1.0) * (v[3] == "bolts" and SET.LIGHTNING or 1.0)) end
            local now_ = own_ + (to - own_) * k
            if not v.set and now_ == own_ then                                   -- as the game has it: then it isn't held at all
            elseif not v.set or math.abs(now_ - v.set) > 0.002 * math.max(math.abs(now_), 0.001) then
                if not holding then holding = true; vise.storage.set("holding", "yes") end
                v.set = now_
                if game("VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", v.hash, now_) ~= true and not bad[v[1]] then bad[v[1]] = true; log(v[1] .. " isn't taken") end
            end
        elseif not bad[v[1]] then bad[v[1]] = true; log("the game doesn't have " .. v[1] .. (fine and "" or ": " .. string.sub(tostring(own_), 1, 100))) end
    end
end
local function let_go()
    if not holding then return end
    holding = false
    for _, v in ipairs(VALUES) do v.set = nil; game("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", v.hash) end
    vise.storage.set("holding", "")
end
if vise.storage.get("holding") == "yes" then holding = true end                  -- this script ended without letting go: done in the first frame

-- ===== a weather of the game under it (BASE). Without BASE none of this is ever called =====
-- It has to be said every frame: as soon as nobody says it, the game goes back to its own, and to one that a mission has pinned.
-- The game mixes two weathers at the most. So if it is on its way from one to another, it is first brought to the nearer of the two
local b1, b2, b3 = buffer.create(16), buffer.create(16), buffer.create(16)
local base = nil                                                                 -- { to, own, m }: from own to to, m of the way. a, b, t only while the game's own mixture is brought to one end
local function state()
    for _, b in ipairs({ b1, b2, b3 }) do buffer.fill(b, 0, 0) end
    game("MISC::GET_CURR_WEATHER_STATE", "buf,buf,buf->", b1, b2, b3)
    return buffer.readu32(b1, 0), buffer.readu32(b2, 0), clamp(buffer.readf32(b3, 0), 0.0, 1.0)
end
local function pinned()                                                          -- the weather a mission or another script has pinned, or nil
    buffer.fill(b1, 0, 0); buffer.fill(b2, 0, 0)
    if first("pinned") then game("MISC::_GET_WEATHER_OVERRIDE", "buf,buf->", b1, b2) end
    local h = buffer.readu32(b1, 0)
    return h ~= 0 and h or nil
end
local b4, b5 = buffer.create(16), buffer.create(16)
local function plan()                                                            -- where the game's own weather is now: from, to, how far. The pinned one, or by its plan
    local p = pinned()
    if p then return p, p, 0.0 end
    if not first("plan") then return nil end
    for _, b in ipairs({ b1, b2, b3, b4, b5 }) do buffer.fill(b, 0, 0) end
    game("MISC::_GET_WEATHER_FORECAST", "f32,buf,buf,buf,buf,buf,b->", 0.0, b1, b2, b3, b4, b5, false)
    local a, b, t = buffer.readu32(b1, 0), buffer.readu32(b2, 0), clamp(buffer.readf32(b3, 0), 0.0, 1.0)
    if a == 0 or b == 0 or t ~= t then return nil end
    return a, b, t
end
local function said(a, b, t) game("MISC::SET_CURR_WEATHER_STATE", "u32,u32,f32,b->", a, b, clamp(t, 0.0, 1.0), true) end
local function under(k, coming, dt, long, share, name)
    if base and base.last then                                                   -- he wants it again while the last piece of the way out goes on
        local l = base.last
        base.a, base.b, base.t, base.own, base.last, base.m, base.g = l.a, l.b, l.t, l.t > 0.5 and l.b or l.a, nil, 0.0, 0.0
        if base.t <= 0.02 or base.t >= 0.98 then base.t = nil end
    end
    if not base then
        if SET.BASE == "" or not coming or not first("base") then return end
        local a, b, t = state()
        if a == 0 and b == 0 then return end
        base = { to = vise.joaat(SET.BASE), own = t > 0.5 and b or a, m = 0.0, g = 0.0 }
        if a ~= b and t > 0.02 and t < 0.98 then base.a, base.b, base.t = a, b, t end
        vise.storage.set("base", "yes")
    end
    if base.t then
        base.t = base.t + (base.t > 0.5 and dt or -dt) / 6.0
        if base.t > 0.0 and base.t < 1.0 then said(base.a, base.b, base.t); return end
        base.t = nil
    end
    if coming then base.goes = false
    elseif not base.goes then                                                    -- where it goes back to can be chosen only while nothing of it is seen
        base.goes = true
        if base.m > 0.999 then local a, b, t = plan(); if a then base.own = t > 0.5 and b or a end end
    end
    -- Two steps, because the game mixes two weathers at the most: first from his own to ours, then the windy one into ours. The way out the other way round
    local gale = SET.GALE > 0 and name and vise.joaat(name) or nil
    local first_, second = 1.0, 0.0
    if gale or base.g > 0.0 then first_ = clamp(k / 0.6, 0.0, 1.0); second = gale and share * clamp((k - 0.6) / 0.4, 0.0, 1.0) or 0.0 else first_ = k end
    if base.g > 0.0 and base.gale ~= gale then second = 0.0 end                  -- another one: this one has to go first
    if base.g <= 0.0 then base.gale = gale end
    if base.g > 0.0 then first_ = 1.0 end
    if base.m < 1.0 then second = 0.0 end
    local most = dt * 2.5 / long                                                 -- it follows, and never jumps
    base.m = base.m + clamp(first_ - base.m, -most, most)
    base.g = clamp(base.g + clamp(second - base.g, -most, most), 0.0, 1.0)
    if base.m > 0.9999 then base.m = 1.0 end
    if base.g > 0.0 then said(base.to, base.gale, base.g) else said(base.own, base.to, base.m) end
end
-- the last piece of the way out: from the one weather it went back to, to exactly where the game's own is now. True: it is there
local function arrive(dt)
    if not base or base.to == 0 then return true end
    local a, b, t = plan()
    if not a then return true end
    local l = base.last
    if not l then l = base.t and { a = base.a, b = base.b, t = base.t } or base.g > 0.0 and { a = base.to, b = base.gale, t = base.g } or base.m > 0.0 and { a = base.own, b = base.to, t = base.m }
        or { a = base.own, b = base.own, t = 0.0 }; base.last, base.t = l, nil end
    if l.a ~= a or l.b ~= b then                                                 -- not on that way yet: first to the end that is nearer to it
        local at = l.t > 0.5 and l.b or l.a
        if (l.t <= 0.001 or l.t >= 0.999) and (at == a or at == b) then l.a, l.b, l.t = a, b, at == b and a ~= b and 1.0 or 0.0
        elseif l.t <= 0.001 or l.t >= 0.999 then l.a, l.b, l.t, l.up = at, t > 0.5 and b or a, 0.0, true end
        if l.up then l.t = math.min(1.0, l.t + dt / 6.0); if l.t >= 1.0 then l.up = nil end
        elseif l.a ~= a or l.b ~= b then l.t = clamp(l.t + (l.t > 0.5 and dt or -dt) / 6.0, 0.0, 1.0) end
        said(l.a, l.b, l.t)
        return false
    end
    if l.a == l.b or math.abs(l.t - t) <= 0.004 then return true end
    l.t = l.t + clamp(t - l.t, -dt / 6.0, dt / 6.0)
    said(l.a, l.b, l.t)
    return false
end
local function release()                                                         -- and it is the game's again
    if not base then return end
    base = nil
    game("MISC::_SET_WEATHER_TYPE_FROZEN", "b->", false)
    vise.storage.set("base", "")
end
if vise.storage.get("base") == "yes" then base = { to = 0, own = 0, m = 0.0, g = 0.0 } end         -- the same: let go in the first frame

-- ===== the wind and the wet street. The game keeps them until they are cleared, so a mark is left for the next start of this script =====
local touched = vise.storage.get("touched") == "yes"
local function blow(level, k)
    if not first("wind") then return end
    if not touched then touched = true; vise.storage.set("touched", "yes") end
    game("MISC::SET_WIND_SPEED", "f32->", level.low / 3.6 * k)      -- an older way, only some things of the game still go by it. The wind itself is in VALUES
    if SET.WET > 0.0 and first("wet") then
        game("MISC::_SET_PUDDLE_LEVEL_OVERRIDE", "f32->", clamp(level.puddles * SET.WET * k, 0.0, 1.0))
        game("VISE::_WEATHER_SET_WETNESS_OVERRIDE", "f32->b", clamp(level.wet * SET.WET * k, 0.0, 1.0))
    end
end
local function give_back()
    if not touched then return end
    touched = false
    game("MISC::SET_WIND_SPEED", "f32->", -1.0)
    game("MISC::_CLEAR_PUDDLE_LEVEL_OVERRIDE", "->")
    game("VISE::_WEATHER_CLEAR_WETNESS_OVERRIDE", "->b")
    vise.storage.set("touched", "")
end

-- ===== lightning: never on a beat, sometimes twice, and the thunder a while after it =====
local bolt = { next = 0.0, again = nil, due = {} }
local FAR = { near = 1.0, far = 4000.0, volume = 1.0 }                           -- right beside the listener, so only volume counts
local function flash(level, dt, k)
    if SET.LIGHTNING * SET.OWN_FLASH <= 0.0 or k < 0.6 then bolt.next = math.max(bolt.next, own(6.0, 14.0)); return end
    bolt.next = bolt.next - dt
    if bolt.again then bolt.again = bolt.again - dt end
    if bolt.next <= 0.0 or bolt.again and bolt.again <= 0.0 then
        local second = bolt.again and bolt.again <= 0.0
        if first("flash") then game("MISC::FORCE_LIGHTNING_FLASH", "->") end
        bolt.again = not second and own(0.0, 1.0) < 0.4 and own(0.12, 0.45) or nil
        if not second then
            local u = own(0.0, 1.0)
            bolt.next = (level.flash[1] + (level.flash[2] - level.flash[1]) * u * u) / SET.LIGHTNING      -- rather soon than late, but never sure
            if SET.THUNDER > 0.0 and #bolt.due < 3 then local late = own(0.9, 5.0); bolt.due[#bolt.due + 1] = { late, 1.0 - 0.13 * late, math.floor(own(1.0, 3.999)) } end
        end
    end
end
local function rumble(dt, k)
    for i = #bolt.due, 1, -1 do
        local t = bolt.due[i]
        t[1] = t[1] - dt
        if t[1] <= 0.0 then
            table.remove(bolt.due, i)
            FAR.volume = clamp(SET.THUNDER * t[2] * k, 0.0, 1.0)
            if FAR.volume > 0.02 then
                if not bolt.heard then bolt.heard = true; pcall(AUDIO.listener, 0.0, 0.0, 0.0, 0.0) end
                local fine, id = pcall(AUDIO.play_at, "batman_sounds/thunder_" .. t[3] .. ".wav", 0.0, 1.0, 0.0, FAR)
                if (not fine or not id) and not bad.thunder then bad.thunder = true; log("no thunder: " .. string.sub(tostring(id), 1, 120)) end
            end
        end
    end
end

-- ===== may it be there? Looked at twice a second =====
local now = { wants = false, why = "start", hour = 12.0, settled = 0.0, quick = false, inside = false }
local k_ = 0.0                                                                   -- how much of it is there, as the loop below has it
local function look(dt)
    local ped = game("PLAYER::PLAYER_PED_ID", "->h")
    local there = ped and vise.native.handle_valid(ped) and game("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS", "->b") ~= true
    now.settled = there and now.settled + dt or 0.0
    local h, m = game("CLOCK::GET_CLOCK_HOURS", "->i32"), game("CLOCK::GET_CLOCK_MINUTES", "->i32")
    if h then now.hour = h + (m or 0) / 60.0 end
    now.inside = k_ > 0.0 and there and first("room") and (game("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped) or 0) ~= 0      -- in a shop or a house: no rain and no fog in the room
    local cut = first("cutscene") and game("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true
    local mission = first("mission") and game("VISE::_IS_MISSION_ACTIVE", "->b") == true
    now.quick = cut and 3.0 or mission and 1.0 or false
    local why = not SET.ON and "switched off" or now.settled < 5.0 and "the game is still loading" or cut and "a cutscene" or mission and "a mission"
        or SET.NIGHT and not (now.hour >= SET.FROM or now.hour < SET.TO) and "it is day" or nil
    now.wants, now.why = why == nil, why or "it may"
end

-- ===== every frame =====
local blew = { 99.0, 0.0 }
local k, told, frames, since, fps, before = 0.0, nil, 0, clock(), 0.0, nil      -- k: 0 = not there, 1 = all of it
local say, level_now, look_in, slow, timer, fine_, mix, moved, broken, room = nil, 0, 0.0, 0.0, nil, 0.0, {}, false, false, 1.0
-- For the cape: the game measures next to no wind at his place, so it is told how the storm blows (batman_cape.luau takes the stronger of the two).
-- To and fro, never on a beat, and now and then a gust
local air = { time = 0.0, gust = 0.0, next = 4.0, wait = 0.0, told = false }
local function breathe(level, dt, much)
    air.time, air.next, air.wait = air.time + dt, air.next - dt, air.wait - dt
    if air.next <= 0.0 then air.next, air.up = own(5.0, 13.0), own(1.2, 3.0) end
    air.up = math.max(0.0, (air.up or 0.0) - dt)
    air.gust = air.gust + ((air.up > 0.0 and 1.0 or 0.0) - air.gust) * (1.0 - math.exp(-dt / 0.7))
    if air.wait > 0.0 then return end
    air.wait, air.told = 0.25, true
    local t = air.time
    local sway = 0.5 + 0.25 * math.sin(0.53 * t) + 0.25 * math.sin(0.83 * t + 1.3)
    pcall(vise.events.emit, "batman:wind", { speed = (level.cape + (level.capes - level.cape) * math.max(0.6 * sway, air.gust)) * much })
end
local function calm()
    if not air.told then return end
    air.told = false
    pcall(vise.events.emit, "batman:wind", { speed = 0.0 })
end
local function speak() pcall(vise.events.emit, "batman:weather", { on = now.wants, k = k, strength = SET.STRENGTH }) end
local function step(dt)
    look_in = look_in - dt
    if look_in <= 0.0 then look_in = 0.5; look(0.5) end
    local level = LEVELS[clamp(math.floor(SET.STRENGTH + 0.5), 1, #LEVELS)]
    if not now.wants and k <= 0.0 and told == false then
        if base and (now.quick == 3.0 or arrive(dt)) then release() end
        return
    end
    if not now.wants and k <= 0.0 then                                           -- not there: nothing is asked and nothing is done but the look twice a second
        told = false
        let_go(); release(); give_back()
        speak()
        return
    end
    local long = now.wants and SET.IN or now.quick and SET.QUICK / now.quick or SET.OUT
    if now.wants ~= told or now.wants and level ~= level_now then
        if now.wants and not told then before = fps end
        log(now.wants and string.format("%s, strength %d: rain %.2f x %.1f, drops x %.1f, fog %.3f, wind %.0f to %.0f km/h", told and "changed" or "it comes", SET.STRENGTH, level.rain, level.many, level.drop, level.fog, level.low, level.gusts) or "it goes, " .. now.why)
        told, level_now, say, slow, fine_ = now.wants, level, now.wants and 25.0 or 20.0, 0.0, 0.0
    end
    local was = k
    k = clamp(k + (now.wants and dt or -dt) / math.max(0.5, long), 0.0, 1.0)
    -- what it is made of now: it goes from one strength to another in some seconds, too
    local near = 1.0 - math.exp(-dt / 1.5)
    for what, v in pairs(level) do if type(v) == "number" then mix[what] = mix[what] and k > 0.02 and mix[what] + (v - mix[what]) * near or v end end
    k_ = k
    local walk = room
    room = clamp(room + (now.inside and -dt / 1.2 or dt / 2.5), 0.0, 1.0)
    local moves = k ~= was or room ~= walk or math.abs(mix.share - level.share) > 0.01 or math.abs(mix.fog - level.fog) > 0.02 * level.fog
    if moved ~= moves then fine_, slow = 0.0, 0.0 end                            -- the first and the last bit at once
    moved = moves
    if base or now.wants then under(smooth(k), now.wants, dt, long, mix.share, level.gale) end
    fine_ = fine_ - dt
    if fine_ <= 0.0 then fine_ = (room ~= walk or now.quick) and moves and 0.0 or moves and 0.066 or 2.0; lay(mix, smooth(k) * smooth(room)) end
    slow = slow - dt
    if slow <= 0.0 then slow = moves and 0.25 or 5.0; blow(mix, smooth(k)); speak() end
    if k > 0.0 then breathe(mix, dt, smooth(k) * smooth(room)) end
    flash(level, dt, k)
    rumble(dt, k)
    if k <= 0.0 then let_go(); give_back(); calm(); speak(); table.clear(bolt.due); if now.quick == 3.0 or arrive(dt) then release() end end
end
local function all_off(why)
    let_go(); release(); give_back(); calm()
    k, told, now.wants, now.why = 0.0, false, false, why
    table.clear(bolt.due)
    speak()
    log("gone at once: " .. why)
end
vise.on_tick(function(raw)
    if broken or not vise.native.available() then return end
    local dt = clamp(raw > 0.0 and raw or 1.0 / 60.0, 0.001, 0.1)
    frames = frames + 1
    if clock() - since > 4.0 then fps = frames / (clock() - since); frames, since = 0, clock() end
    if sure and clock() > sure then settle("ok") end
    if say then                                                                  -- until it is written down: the weakest and the strongest wind of the last seconds
        say = say - dt
        if say < 12.0 then local v = game("MISC::GET_WIND_SPEED", "->f32") or 0.0; blew[1], blew[2] = math.min(blew[1], v), math.max(blew[2], v) else blew[1], blew[2] = 99.0, 0.0 end
        if say <= 0.0 then
            say = nil
            local ped = game("PLAYER::PLAYER_PED_ID", "->h")
            local suit = ped and vise.native.handle_valid(ped) and first("suit_wet") and game("PED::_GET_PED_WETNESS_AMOUNT", "h->f32", ped) or -1.0
            log(string.format("%s: %.0f frames a second%s, rain %.2f, wind %.0f to %.0f km/h, wet %.2f, puddles %.2f, he himself %.2f", k > 0.0 and "it is there" or "it is gone", fps, before and string.format(" (%.0f before)", before) or "",
                game("MISC::GET_RAIN_LEVEL", "->f32") or -1.0, blew[1] * 3.6, blew[2] * 3.6, game("VISE::_WEATHER_GET_WETNESS", "->f32") or -1.0, game("MISC::_GET_RAIN_PUDDLE_LEVEL", "->f32") or -1.0, suit))
        end
    end
    if k > 0.0 or now.wants or base then                                         -- the game's own time: none in the pause menu, less in slow motion
        local t = game("MISC::GET_GAME_TIMER", "->i32")
        if t then dt = timer and clamp((t - timer) / 1000.0, 0.0, 0.1) or dt; timer = t end
    else timer = nil end
    local fine, why = pcall(step, dt)
    if fine then return end
    SET.ON, broken = false, true                                                 -- off until he switches it on again, or this file is loaded again
    pcall(all_off, "a mistake, " .. string.sub(tostring(why), 1, 160))
end)

-- ===== the menu =====
local KEYS = { ["weather.batman"] = "ON", ["weather.strength"] = "STRENGTH", ["weather.night"] = "NIGHT", ["weather.lightning"] = "LIGHTNING", ["weather.thunder"] = "THUNDER", ["weather.own_flash"] = "OWN_FLASH", ["weather.mood"] = "MOOD", ["weather.base"] = "BASE", ["weather.gale"] = "GALE" }
if vise.events and vise.events.on then
    vise.events.on("batman:set", function(p)
        local try = type(p) == "table" and type(p.key) == "string" and string.match(p.key, "^weather%.level%.(%a+)$")
        if try then                                                              -- one number of all three strengths, for trying it out: weather.level.many = 6
            for _, l in ipairs(LEVELS) do if type(l[try]) == "number" and type(p.value) == "number" and p.value == p.value and p.value >= 0.0 then l[try] = p.value end end
            level_now, look_in = nil, 0.0
            return
        end
        local name = type(p) == "table" and KEYS[p.key]
        if not name or type(p.value) ~= type(SET[name]) or p.value ~= p.value then return end
        SET[name], look_in, broken = p.value, 0.0, false
    end)
    local function hello()
        local keys = {}
        for key in pairs(KEYS) do keys[#keys + 1] = key end
        table.sort(keys)
        pcall(vise.events.emit, "batman:hello", { from = "weather", keys = keys, does = {} })
    end
    vise.events.on("batman:who", hello)
    hello()
end
vise.on_unload(function(why)
    if why == "shutdown" then return end
    settle("")
    if k > 0.0 or touched or holding or base then pcall(all_off, "script reload") end
end)
if touched or holding or base then log("the last time it wasn't put away: done now") end             -- told is still nil, so the first frame gives everything back
log("ready, " .. (SET.ON and "on" or "off"))
