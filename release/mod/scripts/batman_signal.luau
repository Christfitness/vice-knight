-- Bat-Signal over Vice City (test 13) - story mode only
--
-- A searchlight on a roof downtown throws a round light with a flying bat onto the night sky. It comes on by itself after
-- sunset and goes out before sunrise, by the game's own clock. During the day there is nothing: no light, no model, only a
-- look at the clock every few seconds.
--
--   WHERE      on the highest roof in the middle of downtown
--   PAGE DOWN  with a blue pin on the map: puts it there, also after a restart. Without a pin: back to downtown
--   WEATHER    in rain, mist and storms another, soft light shines instead: weak, and hung up before the low clouds. The bright one
--              is really gone then, so nothing can make it flash. It comes back when it has been dry for a while
--
-- There is never more than one. See "only one" below.
-- To remove it: delete this file and the folder bin\mods\stream\batman_gadgets.

-- ===== tuning: change a number, save, and it reloads while the game runs =====
local ON = true
local BRIGHTNESS = 2        -- 1 = faint, 2 = normal, 3 = strong
local TILT = 13.0           -- how far the bat leans over (degrees)
local MOVE_KEY = "PGDN"     -- puts the light at your blue pin, or back to downtown when there is none
local DOWNTOWN = { -518.0, 64.0 }            -- where the lamp stands (x, y); it looks for the best roof around it by itself
local ROUND = 80.0          -- how far around that spot it looks for the highest roof (metres)
local HEIGHT = 110.0        -- how high the lamp stands as long as it hasn't seen the roofs there
local LEAN = { -93.0, 59.0, 223.0 }          -- from the lamp to the middle of the round light on the clouds
local FARTHEST = 835.0      -- further away than this it stops getting smaller: from anywhere on the map it is at least 15 degrees
                            -- wide, about a quarter of the height of your screen. Smaller number = bigger from far away
local NEAREST = 330.0       -- closer than this it draws back, like the moon
local LOWEST = 17.0         -- from far away never lower than this above the horizon (degrees), so the skyline doesn't hide it
local FADE = 3.0            -- it never comes or goes faster than in this many seconds, even if you change the clock. Only when it gets wet it is out in one
local AFTER_SUNSET, BEFORE_SUNRISE = 0.35, 0.65      -- hours: starts to show this long after sunset, starts to go this long before sunrise
local DUSK, DAWN = 0.6, 0.5                           -- hours (of the game's clock) it takes to come up and to die away
local RAIN_DIM = true       -- false: as bright in every weather as on a clear night
local RAIN_LIGHT = 0.38     -- how strong the soft light in the rain is, 0..1. 0 = no light at all in the rain
local DRY_FOR = 90.0        -- so many seconds it has to be dry before the bright light comes back
local RAIN_NEAR = 150.0     -- the soft light hangs so many metres before you, smaller, so that it looks as big as ever: no cloud in between.
                            -- When a house stands in front of it, it goes behind the house. 0 = where the bright one is
local FOG_NEAR, FOG_FAR, FOG_LIGHT = 70.0, 140.0, 1.5      -- the same in thick fog and in Batman's own weather: nearer, never further than FOG_FAR (what stands
                            -- behind that can't be seen in the fog), and so many times stronger
local OWN_LIGHT = { 1.5, 1.9, 2.4 }      -- so many times stronger in Batman's own weather: light, normal, full
local CAR_LIGHT = 5.0       -- so many times stronger while you sit in a vehicle: with the headlights on, the game makes the whole picture darker. 1 = as on foot
-- In these weathers the bright light shines. In every other one, and in one without a name, it is the soft one
local DRY = "clear clear_cool clear_cooln sunny highpressure highpressure_cool highpressure_cooln scattered_clouds scattered_clouds_cool " ..
    "scattered_cool_clouds clouds mixed mixed_cool mixed_heavy overcast overcast_light overcast_bright overcast_bright_cool overcastdark " ..
    "haze haze_cool veryhaze thunder convection"
local WET = "misty patchymist shower_clear shower_thin drizzle shower shower_mixed fog seafog rain shower_mixedh shower_thick heavyshowera " ..
    "heavyshowerb sandstorm thunder_lightning thunder_storm thunder_thick heavyrain tropical_storm hurricane veryfoggy"
local FOGGY = { fog = true, seafog = true, veryfoggy = true }
-- =============================================================================

local N = vise.native.call
local TAG = "[bat-signal] "
local function log(s) vise.log(TAG .. s) end
local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
local complained = {}
local function game(name, sig, ...)
    local r = table.pack(pcall(N, name, sig, ...))
    if not r[1] then
        if not complained[name] then complained[name] = true; log("call failed: " .. name .. ": " .. string.sub(tostring(r[2]), 1, 120)) end
        return nil
    end
    return r[2], r[3], r[4]
end
local function keep(key, value) pcall(vise.storage.set, key, value) end
local note, note_time = "", 0.0
local function tell(s) note, note_time = s, 5.0 end

local kept = vise.hot and vise.hot.take and vise.hot.take() or nil        -- after a change of this file: what the version before left
if type(kept) ~= "table" then kept = nil end

-- If the game ever closes while the models are being loaded, the mark is still there at the next start, and the light stays
-- off instead of closing the game every night.
local guard, guard_time = vise.storage.get("models"), nil
if guard == "testing" and kept then guard_time = 0.0                       -- only this file was changed in those seconds
elseif guard == "testing" then vise.storage.set("models", "off"); guard = "off" end
if guard == "off" then ON = false; log("off: the game closed while the light was first put up") end

-- ===== is it night? =====
local sun = nil                          -- { rise, set } in hours
local function hours(v, lo, hi)          -- the game gives a part of a day or hours; anything else is not used
    if type(v) ~= "number" or v ~= v then return nil end
    if v > 0.0 and v < 1.0 then v = v * 24.0 end
    return v >= lo and v <= hi and v or nil
end
local function night()                   -- 0 = day, 1 = night; and the hour
    local h, m = game("CLOCK::GET_CLOCK_HOURS", "->i32"), game("CLOCK::GET_CLOCK_MINUTES", "->i32")
    if not h or not m then return 0.0, 12.0 end
    if not sun then
        local a, b = game("CLOCK::_GET_SUNRISE_TIME", "->f32"), game("CLOCK::_GET_SUNSET_TIME", "->f32")
        sun = { hours(a, 4.0, 8.5) or 6.0, hours(b, 16.5, 21.5) or 19.5 }
        log(string.format("the game says sunrise %s, sunset %s; used: %.2f and %.2f h", tostring(a), tostring(b), sun[1], sun[2]))
    end
    local t = h + m / 60.0
    local up, down = sun[2] + AFTER_SUNSET, sun[1] - BEFORE_SUNRISE
    if t >= 12.0 then return smooth((t - up) / DUSK), t end
    return 1.0 - smooth((t - down) / DAWN), t
end

-- ===== the weather =====
local IS_DRY, NAMED, IS_FOG = {}, {}, {}  -- the game's number for a weather -> is it dry, its name, and is it thick fog
do
    local function number(s)             -- how the game makes a number out of a name
        local h = 0
        for i = 1, #s do
            h = bit32.band(h + string.byte(s, i), 0xFFFFFFFF)
            h = bit32.band(h + bit32.lshift(h, 10), 0xFFFFFFFF)
            h = bit32.bxor(h, bit32.rshift(h, 6))
        end
        h = bit32.band(h + bit32.lshift(h, 3), 0xFFFFFFFF)
        h = bit32.bxor(h, bit32.rshift(h, 11))
        return bit32.band(h + bit32.lshift(h, 15), 0xFFFFFFFF)
    end
    local function add(name, dry)
        for _, season in ipairs({ "", "_w", "_sp", "_su", "_au" }) do local n = number("am_" .. name .. season); IS_DRY[n], NAMED[n], IS_FOG[n] = dry, name .. season, FOGGY[name] end
        local n = number(name); IS_DRY[n], NAMED[n], IS_FOG[n] = dry, name, FOGGY[name]
    end
    for name in string.gmatch(DRY, "%S+") do add(name, true) end
    for name in string.gmatch(WET, "%S+") do add(name, false) end
    for _, name in ipairs({ "thunder", "thunderstorm" }) do local n = number(name); IS_DRY[n], NAMED[n] = false, "thunder_storm" end       -- the two old names that the game itself takes for its thunderstorm
end
-- Calls that are not proven. Before the first time a mark is left; if the game closes within three seconds, that call stays off.
local trial, trial_time = {}, nil
local function may(key)
    local s = trial[key]
    if s == nil then
        s = vise.storage.get("try_" .. key) or ""
        if s == "testing" then s = kept and "" or "off"; keep("try_" .. key, s) end
        if s == "off" then log("weather: \"" .. key .. "\" is off, the game closed when it was first asked. RAIN_DIM = false and back to true tries it again") end
    end
    if s == "" then s, trial_time = "testing", 3.0; keep("try_" .. key, s) end
    trial[key] = s
    return s ~= "off"
end
local function tried(s) for key, was in pairs(trial) do if was == "testing" then trial[key] = s; keep("try_" .. key, s) end end; trial_time = nil end

if not RAIN_DIM then keep("try_mix", ""); keep("try_scale", "") end

-- Is it wet up there? Only the weather that is there right now counts. (The two calls for the last and the next weather answer "sunny" or
-- "scattered clouds" for some seconds in the middle of a storm: that is what made the light flash.)
local was_b, next_b, mix_b = buffer.create(64), buffer.create(64), buffer.create(64)
local storm, strong = 0.0, 2             -- Batman's own weather (batman_weather.luau): how much of it is there, and which strength
if vise.events and vise.events.on then
    vise.events.on("batman:weather", function(p) if type(p) == "table" and type(p.k) == "number" and p.k == p.k then storm, strong = clamp(p.k, 0.0, 1.0), clamp(math.floor(tonumber(p.strength) or 2), 1, 3) end end)
end
local function name_of(n) return NAMED[n] or string.format("0x%08X", n) end
local function wet_now()                 -- true or false, why, and is it thick fog
    if storm > 0.02 then return true, "Batman's weather", storm > 0.5 end
    if not may("mix") then return true, "the weather can't be asked" end
    buffer.fill(was_b, 0, 0); buffer.fill(next_b, 0, 0); buffer.fill(mix_b, 0, 0)
    game("MISC::GET_CURR_WEATHER_STATE", "buf,buf,buf->", was_b, next_b, mix_b)
    local a, b, t = buffer.readu32(was_b, 0), buffer.readu32(next_b, 0), buffer.readf32(mix_b, 0)
    if t ~= t then t = 0.5 end
    if IS_DRY[a] ~= true and (t < 0.98 or a == b) then return true, name_of(a), IS_FOG[a] and (t < 0.5 or a == b) or IS_FOG[b] and t >= 0.5 end
    if IS_DRY[b] ~= true and t > 0.02 then return true, name_of(b), IS_FOG[b] and t >= 0.5 end
    local r = game("MISC::GET_RAIN_LEVEL", "->f32")                                -- not to be trusted alone: it says 0 in some rains
    if type(r) == "number" and r > 0.05 then return true, string.format("rain %.2f", r) end
    return false, name_of(t > 0.5 and b or a)
end
-- soft = which light it should be. To the soft one at once, to the bright one only after DRY_FOR seconds without a drop
local sky = { soft = kept and kept.soft == true or nil, dry = 0.0, look = 0.0, out = 1.0, swap = 0.0, why = "", fog = 0.0, foggy = false, gain = nil }
local function look_at_sky(dt)           -- four times a second while the light is up
    sky.look = sky.look - dt
    sky.dry = sky.dry + dt
    sky.fog = clamp(sky.fog + (sky.foggy and dt or -dt) / 4.0, 0.0, 1.0)
    local gain = storm > 0.02 and OWN_LIGHT[strong] or FOG_LIGHT
    sky.gain = (sky.gain or gain) + (gain - (sky.gain or gain)) * math.min(1.0, dt)
    if sky.look > 0.0 and sky.soft ~= nil then return end
    sky.look = 0.25
    local wet, why, foggy = false, "RAIN_DIM is off", false
    if RAIN_DIM then wet, why, foggy = wet_now() end
    sky.wet, sky.foggy = wet, wet and foggy == true
    if wet then sky.dry = 0.0 end
    local soft = sky.soft
    if wet then soft = true elseif soft == nil or sky.dry >= DRY_FOR or not RAIN_DIM then soft = false end          -- the first look of a night counts at once
    if soft ~= sky.soft then log(string.format("%s: %s", why, soft and "the soft light" or sky.soft == nil and "the bright light" or string.format("dry for %.0f s, the bright light comes back", sky.dry))) end
    sky.soft, sky.why = soft, why
end

-- ===== only one =====
-- There are two pairs, the bright light with its beam and the soft one. The other pair is asked for only when this one is gone.
-- The light and its beam are one model each. Each goes round in a circle that has no way to a second one:
--    none -> asked -> up -> leaving -> none
-- A new one is asked for only from "none", and "none" is only reached when the game itself says that the old one is gone, or
-- that it didn't take the request. Before it asks it looks if there is one anywhere: then that one is used.
-- If the game ever makes one but doesn't hand it over, it stays at "lost", and nothing more is asked for until the game is
-- started again. (That is what went wrong in test 9: it asked again every time.)
local LEVEL = clamp(math.floor(BRIGHTNESS + 0.5), 1, 3)
local function part(name) return { name = name, model = vise.mm3_64(name), state = "none", h = nil, at = nil, time = 0.0, look = 0.0, alpha = -1, tries = 0, seen = 0.0, missed = 0, refused = 0 } end
local disc, beam = part("dk_batlight_" .. LEVEL), part("dk_batbeam_" .. LEVEL)
local BRIGHT, SOFT = { disc, beam }, { part("dk_batrain_light"), part("dk_batrain_beam") }      -- disc and beam are always the pair that shines now
local PARTS = { BRIGHT[1], BRIGHT[2], SOFT[1], SOFT[2] }
local EVERY = {}                         -- all the names there are, to clear away what an earlier version of this script left
for i = 1, 3 do EVERY[#EVERY + 1] = vise.mm3_64("dk_batlight_" .. i); EVERY[#EVERY + 1] = vise.mm3_64("dk_batbeam_" .. i) end
for _, p in ipairs(SOFT) do EVERY[#EVERY + 1] = p.model end
local DEEP = -150.0                      -- they are made down here, under the streets, and come up dark

if kept then for _, p in ipairs(PARTS) do if kept[p.name] == "lost" or kept[p.name] == "asked" then p.state, p.at = "lost", nil end end end      -- is one still on its way?
if vise.hot and vise.hot.keep then vise.hot.keep(function() local t = { soft = sky.soft == true }; for _, p in ipairs(PARTS) do t[p.name] = p.state end return t end) end

-- true or false, as the game says; nil when it can't be asked. (handle_valid only says that it looks like a handle.)
local function exists(h)
    if h == nil or not vise.native.handle_valid(h) then return false end
    local is = game("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    if type(is) == "boolean" then return is end
    return nil
end
local function closest(model, x, y, z, radius)
    for _, mission in ipairs({ true, false }) do
        local h = game("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, radius, model, 0, mission)
        if type(h) == "string" and vise.native.handle_valid(h) then
            local is = game("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
            if is and string.upper(tostring(is)) == string.upper(tostring(model)) then return h end
        end
    end
    return nil
end
local function anywhere(model, x, y, z) return closest(model, x, y, z, 4000.0) or closest(model, x, y, z, 20000.0) end
local function wipe(h) game("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h)) end
-- takes away what is not ours and says how many. Before the first one is made there is none of ours, so everything it finds
-- goes. Later one look a time is enough, each time from another corner, because ours could be the nearest
local corner = 0
local function ours(h) for _, p in ipairs(PARTS) do if p.h == h then return true end end return false end
local function strangers(models, x, y, z, radius)
    local n = 0
    for _, model in ipairs(models) do
        for _ = 1, 12 do
            local h = closest(model, x, y, z, radius)
            if not h or ours(h) then break end
            wipe(h)
            n = n + 1
            if exists(h) ~= false then game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false); break end
        end
    end
    return n
end
local function adopt(p, h)
    p.h, p.state, p.alpha, p.time, p.tries, p.seen, p.missed, p.refused = h, "up", -1, 0.0, 0, 0.0, 0, 0
    game("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
    game("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 0, false)
    game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
    game("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 5000)
end
local function any(state) for _, p in ipairs(PARTS) do if p.state == state then return true end end return false end
local REFUSED = 20                       -- so many times the game may say no in one night, a second apart; then it waits for the next
local function ask(p, x, y, z, dt)
    if p.state ~= "none" or p.h or p.refused >= REFUSED then return end               -- one is there or on its way
    p.look = p.look - dt
    if p.look > 0.0 then return end
    p.look = 0.0
    if game("STREAMING::IS_MODEL_VALID", "u64->b", p.model) ~= true then
        p.tries = p.tries + 1
        p.look = 3.0                                                                  -- seconds until the next look
        if p.tries == 6 then log(p.name .. ": the game doesn't know this model yet. New models are only read when the game starts: start it again"); tell("Bat-Signal: restart the game once, it has new files") end
        return
    end
    local h = anywhere(p.model, x, y, z)
    if h and exists(h) ~= false then adopt(p, h); log(p.name .. " was still there, so it is used again"); return end
    p.state, p.at, p.time = "asked", { x, y, DEEP }, 0.0                              -- first the mark, then the question
    if guard ~= "ok" then guard = "testing"; vise.storage.set("models", "testing") end
    guard_time = 0.0
    if game("VISE::_CREATE_OBJECT", "u64,v3,b->i32", p.model, x, y, DEEP, false) ~= 0 then return end
    -- a clear 0: the request was not taken (just after loading, for example), so nothing will come. Any other answer counts as asked
    p.state, p.at, p.look, p.refused = "none", nil, 1.0, p.refused + 1
    if guard == "testing" and not any("asked") then guard, guard_time = nil, nil; vise.storage.set("models", "") end
    if p.refused == 1 then log(p.name .. ": the game didn't take the request, so it is asked again in a second")
    elseif p.refused == REFUSED then log(p.name .. ": the game didn't take it " .. REFUSED .. " times. It is asked again next evening") end
end
-- once a frame, whatever the time of day
local function turn(p, cx, cy, cz, dt)
    p.time = p.time + dt
    if p.state == "asked" or p.state == "lost" and p.time > 5.0 then
        local h = p.at and closest(p.model, p.at[1], p.at[2], p.at[3], 5.0)            -- where it was asked for, and twice a second everywhere
        if not h and p.time > 2.0 and (p.state == "lost" or p.time % 0.5 < dt) then h = anywhere(p.model, cx, cy, cz) end
        if h then
            adopt(p, h)
            log(p.name .. " is up, and it is the only one")
        elseif p.state == "lost" then p.time = 0.0
        elseif p.time > 20.0 then
            p.state, p.time = "lost", 0.0
            log(p.name .. ": the game made it but doesn't hand it over. No other one is asked for until the game is started again")
            if p == BRIGHT[1] then tell("Bat-Signal: could not be put up. It works again after a restart of the game") end
        end
    elseif p.state == "up" then
        p.seen = p.seen + dt
        if p.seen >= 0.5 then                                                         -- twice a second: is it still there? (a save was loaded)
            p.seen = 0.0
            p.missed = exists(p.h) == false and p.missed + 1 or 0
            if p.missed >= 2 then
                p.h, p.state, p.alpha, p.look = nil, "none", -1, 10.0                 -- the game took it away itself. It gets time to finish loading
                log(p.name .. " was taken away by the game (a save was loaded?). It comes back")
            end
        end
    elseif p.state == "leaving" then
        local is = exists(p.h)
        if is == nil then is = p.time <= 0.2 or anywhere(p.model, cx, cy, cz) ~= nil end    -- it can't be asked: then look
        if not is then p.h, p.state, p.alpha, p.look = nil, "none", -1, 0.0
        elseif p.time > 0.2 then
            p.time = 0.0
            p.tries = p.tries + 1
            wipe(p.h)
            if p.tries == 10 then                                                     -- it won't go: put away in the dark, and used again next night
                game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.h, false)
                log(p.name .. " won't be deleted, so it is hidden and used again")
            end
            if p.tries >= 10 then p.time = -30.0 end
        end
    end
end
local function leave(p)
    if p.state ~= "up" then return end
    p.state, p.time, p.tries = "leaving", 0.0, 0
    if exists(p.h) ~= false then wipe(p.h) end
end

local function gone(pair)                -- nothing of it can be seen any more, and nothing is on its way
    for _, p in ipairs(pair) do if not (p.state == "none" or p.state == "lost" or p.state == "leaving" and p.tries >= 10) then return false end end
    return true
end
-- The two soft models are new, and the game only reads models when it starts. Until then the faint pair does it, turned down as far as it goes
SOFT.gain, SOFT.looks, SOFT.time = 0.24, 0, 0.0         -- how much of the model's strength is 1 in the settings above
local function soft_ready(dt)
    if SOFT.looks < 0 or disc ~= SOFT[1] or disc.state ~= "none" or beam.state ~= "none" then return true end
    SOFT.time = SOFT.time - dt
    if SOFT.time > 0.0 then return false end
    SOFT.time, SOFT.looks = 0.5, SOFT.looks + 1
    if game("STREAMING::IS_MODEL_VALID", "u64->b", disc.model) == true and game("STREAMING::IS_MODEL_VALID", "u64->b", beam.model) == true then SOFT.looks = -1; return true end
    if SOFT.looks < 4 then return false end
    SOFT.looks, SOFT.gain = -1, 0.06
    for i, name in ipairs({ "dk_batlight_1", "dk_batbeam_1" }) do SOFT[i].name, SOFT[i].model = name, vise.mm3_64(name) end
    log("the soft light is not in the game yet, it comes with the next start of the game. Until then the faint one is used")
    return true
end

-- ===== where =====
-- What is kept: "spot" = { x, y }, your own pin (nothing there: downtown), and "roofs" = the roofs it has found, newest first:
-- { px, py = the spot it looked around, x, y, z = the roof, near = how close you were when it looked }
local function numbers(t, ...)
    if type(t) ~= "table" then return false end
    for _, k in ipairs({ ... }) do if type(t[k]) ~= "number" or t[k] ~= t[k] or math.abs(t[k]) > 20000.0 then return false end end
    return true
end
local spot = vise.storage.get("spot")
if not numbers(spot, "x", "y") then spot = nil end
local roofs = {}
do
    local old = vise.storage.get("roofs")
    if type(old) == "table" then for _, f in ipairs(old) do if #roofs < 6 and numbers(f, "px", "py", "x", "y", "z", "near") then roofs[#roofs + 1] = f end end end
end
local place = nil                        -- the place now, with the same fields as a roof
local lamp, axis, long = { 0.0, 0.0, 0.0 }, { 0.0, 0.0, 1.0 }, math.sqrt(LEAN[1] ^ 2 + LEAN[2] ^ 2 + LEAN[3] ^ 2)
for i = 1, 3 do axis[i] = LEAN[i] / long end
local slide = nil                        -- the lamp on its way to a new roof: { from x, y, z, time }
local function settle(softly)            -- softly: it goes there in a second, else it is there at once
    if softly then slide = { lamp[1], lamp[2], lamp[3], 0.0 }
    else slide = nil; lamp[1], lamp[2], lamp[3] = place.x, place.y, place.z end
end
local function slide_on(dt)
    if not slide then return end
    slide[4] = slide[4] + dt
    local t = smooth(slide[4])
    lamp[1], lamp[2], lamp[3] = slide[1] + (place.x - slide[1]) * t, slide[2] + (place.y - slide[2]) * t, slide[3] + (place.z - slide[3]) * t
    if slide[4] >= 1.0 then slide = nil end
end
local hunt = nil                         -- the search for a roof that is going on
local function go_to(x, y)
    place, hunt = nil, nil
    for _, f in ipairs(roofs) do if math.abs(f.px - x) + math.abs(f.py - y) < 2.0 then place = f; break end end
    place = place or { px = x, py = y, x = x, y = y, z = HEIGHT, near = 9999.0 }
    settle(false)
end
if spot then go_to(spot.x, spot.y) else go_to(DOWNTOWN[1], DOWNTOWN[2]) end
local function pin()                     -- your blue pin on the map, or nil
    if game("MAP::IS_WAYPOINT_ACTIVE", "->b") ~= true then return nil end
    local x, y = game("MAP::_GET_WAYPOINT_COORDS", "->v3")
    if not x or x ~= x or y ~= y or math.abs(x) + math.abs(y) < 0.5 or math.abs(x) > 16000.0 or math.abs(y) > 16000.0 then return nil end
    return x, y
end
local function move()                    -- Page Down
    local x, y = pin()
    if x then
        spot = { x = x, y = y }
        keep("spot", spot)
        go_to(x, y)
        tell("Bat-Signal: moved to your blue pin")
    else
        spot = nil
        keep("spot", "")
        go_to(DOWNTOWN[1], DOWNTOWN[2])
        tell("Bat-Signal: back to downtown")
    end
    log(string.format("Page Down: %s, x %.1f, y %.1f. The lamp %s", x and "your blue pin" or "no pin, so downtown", place.px, place.py,
        place.near < 9000.0 and "goes on the roof it found there before" or "goes on the highest roof there as soon as you are near it"))
end
local hit_b, end_b, nrm_b, ent_b = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
local function roof(ped, x, y)           -- how high it is there (nil: not loaded, or nothing)
    buffer.fill(hit_b, 0, 0); buffer.fill(end_b, 0, 0)
    local id = game("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x, y, 700.0, x, y, -20.0, 17, ped, 7)
    if not id or id == 0 then return nil end
    if game("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf->i32", id, hit_b, end_b, nrm_b, ent_b) ~= 2 or buffer.readu8(hit_b, 0) == 0 then return nil end
    local z = buffer.readf32(end_b, 8)
    return z > -15.0 and z < 450.0 and z or nil
end
-- When you are close enough for the houses to be there, the lamp goes on the highest roof around the spot. It looks again when
-- you come much closer, because from far away only a rough shape of a house is loaded. Two looks a frame, so nothing jerks.
local LOOKS = { { 0.0, 0.0 } }
for ring = 1, 4 do for i = 0, ring * 6 - 1 do local a = (i + ring * 0.5) * math.pi / (ring * 3); LOOKS[#LOOKS + 1] = { math.cos(a) * ring / 4, math.sin(a) * ring / 4 } end end
local function look_for_roof(cx, cy)     -- every two seconds: is it time to look?
    if hunt then return end
    local far = math.sqrt((place.px - cx) ^ 2 + (place.py - cy) ^ 2)
    if far > 320.0 or far > place.near * 0.5 then return end
    hunt = { i = 0, far = far, hits = {} }
end
local function flat(ped, x, y, z)        -- a roof, not a mast, a crane or a cable: around it it is just as high
    local n = 0
    for _, o in ipairs({ { 2.5, 0.0 }, { -2.5, 0.0 }, { 0.0, 2.5 }, { 0.0, -2.5 } }) do
        local q = roof(ped, x + o[1], y + o[2])
        if q and math.abs(q - z) < 2.0 then n = n + 1 end
    end
    return n >= 3
end
local function hunt_on()                 -- one step of it, every frame while it goes on
    if not hunt then return end
    local ped = game("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then hunt = nil; return end
    local hits = hunt.hits
    if hunt.i < #LOOKS then
        for _ = 1, 2 do
            hunt.i = hunt.i + 1
            local o = LOOKS[hunt.i]
            if not o then break end
            local x, y = place.px + o[1] * ROUND, place.py + o[2] * ROUND
            local z = roof(ped, x, y)
            if z then hits[#hits + 1] = { x, y, z, z - 0.04 * ROUND * math.sqrt(o[1] ^ 2 + o[2] ^ 2) } end       -- about as high: then the nearer one
        end
        if hunt.i >= #LOOKS then table.sort(hits, function(a, b) return a[4] > b[4] end); hunt.top = hits[1] end
        return
    end
    -- the highest first, one a frame, until one is really a roof
    local b = table.remove(hits, 1)
    if b and not flat(ped, b[1], b[2], b[3]) then return end
    b = b or hunt.top
    local far = math.max(hunt.far, 1.0)
    hunt = nil
    if not b or b[3] < 20.0 and far > 60.0 then return end                                 -- the houses aren't loaded yet, only the ground
    local old = place.near < 9000.0 and place.z or nil
    place = { px = place.px, py = place.py, x = b[1], y = b[2], z = b[3] + 1.0, near = far }
    for i = #roofs, 1, -1 do if math.abs(roofs[i].px - place.px) + math.abs(roofs[i].py - place.py) < 2.0 then table.remove(roofs, i) end end
    table.insert(roofs, 1, place)
    roofs[7] = nil
    keep("roofs", roofs)
    settle(disc.state == "up")
    log(string.format("lamp: x %.1f, y %.1f, z %.1f, on the roof, %.0f m from the spot (looked from %.0f m away%s)", b[1], b[2], b[3],
        math.sqrt((b[1] - place.px) ^ 2 + (b[2] - place.py) ^ 2), far, old and string.format(", before that %.1f", old) or ""))
end

-- The soft light is drawn nearer, by the same part of the way for its place and its size: from the eye it is the same picture.
local eye = { x = 0.0, y = 0.0, z = 0.0, speed = 0.0 }
local function show(p, x, y, z, pitch, roll, yaw, alpha, k, size)
    if k and k < 1.0 then x, y, z = eye.x + (x - eye.x) * k, eye.y + (y - eye.y) * k, eye.z + (z - eye.z) * k end
    game("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", p.h, x, y, z, false, false, false, 0.0)
    game("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", p.h, pitch, roll, yaw, 2, false)
    if k then game("OBJECT::_SET_OBJECT_SCALE", "h,f32->", p.h, k * (size or 1.0)) end
    local a = math.floor(alpha * 255.0 + 0.5)
    if a ~= p.alpha then p.alpha = a; game("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", p.h, a, false) end
end
-- where the middle of the light is drawn, as seen from (cx, cy, cz)
local function where(cx, cy, cz)
    local dx, dy, dz = lamp[1] + LEAN[1] - cx, lamp[2] + LEAN[2] - cy, lamp[3] + LEAN[3] - cz
    if dx * dx + dy * dy < 1.0 then dx, dy = 1.0, 0.0 end                                -- right under it or in it: any side will do
    local flat = math.max(1.0, math.sqrt(dx * dx + dy * dy))
    local far = math.sqrt(flat * flat + dz * dz)
    local rise = math.max(math.atan2(dz, flat), math.min(math.rad(LOWEST), math.rad(LOWEST) * far / 700.0))
    local d = clamp(far, NEAREST, FARTHEST)
    local c = math.cos(rise) * d / flat
    return cx + dx * c, cy + dy * c, cz + math.sin(rise) * d, dx / flat * math.cos(rise), dy / flat * math.cos(rise), math.sin(rise), far
end

-- How near the soft light and its beam may hang: RAIN_NEAR metres, a little further when you are very fast (else it would shake), and behind
-- every house that stands in front of it. A few lines a frame are looked along, from the eye to points of the light; one that hits a mast or a wire alone doesn't count.
local function points(n, f) local t = { at = 0, d = 0.0 }; for i = 1, n do t[i] = f(i) end return t end
local ON_DISC = points(40, function(i) local r, a = 110.0 * math.sqrt((i - 0.5) / 40), i * 2.39996; return { across = math.cos(a) * r, up = math.sin(a) * r } end)
local ON_BEAM = points(14, function(i) local u = i / 15.0; return { along = u, across = (i % 2 * 2 - 1) * 45.0 * (1.0 - u) } end)
local function look_along(ped, set, x, y, z, dx, dy, dz, bx, by, bz)
    local n = math.max(0.01, math.sqrt(dx * dx + dy * dy))
    set.at = set.at % #set + 1
    local s = set[set.at]
    local up, along = s.up or 0.0, s.along or 0.0
    local gx = x + dy / n * s.across - dx * dz / n * up + bx * along
    local gy = y - dx / n * s.across - dy * dz / n * up + by * along
    local gz = z + n * up + bz * along
    buffer.fill(hit_b, 0, 0); buffer.fill(end_b, 0, 0)
    s.hit = nil
    local id = ped and game("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", eye.x, eye.y, eye.z, gx, gy, gz, 17, ped, 7)
    if id and id ~= 0 and game("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf->i32", id, hit_b, end_b, nrm_b, ent_b) == 2 and buffer.readu8(hit_b, 0) ~= 0 then
        s.hit = math.sqrt((buffer.readf32(end_b, 0) - eye.x) ^ 2 + (buffer.readf32(end_b, 4) - eye.y) ^ 2 + (buffer.readf32(end_b, 8) - eye.z) ^ 2)
    end
end
local function how_near(set, far, dt)
    local one, two = 0.0, 0.0                                                          -- the farthest and the second farthest
    for _, q in ipairs(set) do local h = q.hit or 0.0; if h > one then one, two = h, one elseif h > two then two = h end end
    set.house = two
    local goal = math.max(RAIN_NEAR, 3.0 * eye.speed, two > 0.0 and two * 1.04 + 4.0 or 0.0)
    if sky.fog > 0.0 then goal = goal + (clamp(goal - RAIN_NEAR + FOG_NEAR, FOG_NEAR, FOG_FAR) - goal) * sky.fog end
    goal = math.min(far, goal)
    if set.d <= 0.0 then set.d = goal end
    set.d = goal > set.d and math.min(goal, set.d * math.exp(8.0 * dt)) or math.max(goal, set.d * math.exp(-0.8 * dt))
    return clamp(set.d / far, 0.02, 1.0)
end
local ride = { on = false, k = 0.0, look = 0.0 }          -- does he sit in a vehicle?
local function sits()
    local ped = game("PLAYER::PLAYER_PED_ID", "->h")
    local car = ped and vise.native.handle_valid(ped) and game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    return car and vise.native.handle_valid(car) and true or false
end
local function look_from(dt)             -- the eye is the camera that is really shown
    local x, y, z = game("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    if not x or x ~= x then return end
    local v = eye.on and math.sqrt((x - eye.x) ^ 2 + (y - eye.y) ^ 2 + (z - eye.z) ^ 2) / dt or 0.0
    if v < 150.0 then eye.speed = eye.speed + (v - eye.speed) * math.min(1.0, 3.0 * dt) end        -- faster is a cut to another camera
    eye.on, eye.x, eye.y, eye.z = true, x, y, z
    return x, y, z
end

local level, look, hour, want = 0.0, 0.0, 12.0, 0.0
local up_time, checked, started, audit, every, dark = 0.0, false, 0.0, 0.0, 0.0, false
local WAIT = kept and 1.0 or 10.0       -- after a start the game gets time to finish loading; after a change of this file a second is enough
local lit, asked_for = true, nil        -- from the menu: signal.on, and what it asked for
local rest, told, tell_in = 0.0, nil, 0.0      -- batman_crimes.luau: seconds it stays out after a crime that ended badly, and what was said last
local function menu_asks()
    local what = asked_for
    asked_for = nil
    local x, y = nil, nil
    if what == "signal_here" then
        local ped = game("PLAYER::PLAYER_PED_ID", "->h")
        if ped and vise.native.handle_valid(ped) then x, y = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true) end
        if not x or x ~= x or y ~= y or math.abs(x) > 16000.0 or math.abs(y) > 16000.0 then return what, false, "No place found for the Bat-Signal" end
        spot = { x = x, y = y }
        keep("spot", spot)
        go_to(x, y)
    else
        spot = nil
        keep("spot", "")
        go_to(DOWNTOWN[1], DOWNTOWN[2])
    end
    every = 0.0
    log(string.format("menu: %s, x %.1f, y %.1f", what, place.px, place.py))
    return what, true, (what == "signal_here" and "The Bat-Signal shines here now" or "The Bat-Signal is downtown again") .. (want <= 0.0 and ". It shows after dark" or "")
end
local function frame(dt)
    started = started + dt
    if asked_for then
        local what, ok, text = menu_asks()
        pcall(vise.events.emit, "batman:done", { what = what, ok = ok, text = text })
    end
    if vise.input.just_pressed(MOVE_KEY) then
        move()
        every = 0.0
        if want <= 0.0 then tell(note .. ". It comes on after dark") end
    end
    look = look - dt
    if look <= 0.0 then
        want, hour = night()
        if not lit or rest > 0.0 then want = 0.0 end
        look = (want > 0.0 or level > 0.0) and 0.25 or 3.0
    end
    if guard_time then
        guard_time = guard_time + dt
        if guard_time > 8.0 then guard_time = nil; if guard == "testing" then guard = "ok"; vise.storage.set("models", "ok") end end
    end
    if trial_time then trial_time = trial_time - dt; if trial_time <= 0.0 then tried("ok") end end
    if want <= 0.0 and level <= 0.0 then                   -- day: it goes, and then nothing else happens
        if disc.state == "up" then log(string.format("out at %02d:%02d", math.floor(hour), math.floor(hour % 1.0 * 60.0))) end
        up_time, dark, hunt = 0.0, false, nil
        sky.soft, sky.out, sky.dry, eye.on = nil, 1.0, 0.0, false
        for _, p in ipairs(PARTS) do
            leave(p)
            p.refused = 0
            if p.state ~= "none" then turn(p, 0.0, 0.0, 0.0, dt) end
        end
        return
    end
    local cx, cy, cz = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
    if not cx then return end
    if not dark then dark = true; audit = 0.0 end           -- every evening it clears up first
    if started < WAIT then return end                      -- a version of this file that was running before has cleared up by now
    -- as long as one is on its way or lost, nothing is cleared away: it could be that one
    if audit <= 0.0 and not any("asked") and not any("lost") and not any("leaving") then
        audit = 15.0
        local n = 0
        if not any("up") then n = strangers(EVERY, cx, cy, cz, 20000.0)
        else
            corner = (corner + 1) % 4
            n = strangers(EVERY, cx + (corner % 2 * 2 - 1) * 5000.0, cy + (corner < 2 and -5000.0 or 5000.0), cz, 20000.0)
        end
        if n > 0 then log("took away " .. n .. " that didn't belong here"); disc.look, beam.look = math.max(disc.look, 0.5), math.max(beam.look, 0.5) end
    end
    audit = audit - dt
    every = every - dt
    if every <= 0.0 then every = 2.0; look_for_roof(cx, cy) end
    hunt_on()
    slide_on(dt)
    look_at_sky(dt)
    local pair, other = sky.soft and SOFT or BRIGHT, sky.soft and BRIGHT or SOFT
    if disc ~= pair[1] then              -- the weather asks for the other light: this one goes out first, in a second when it gets wet, and then it is taken away
        sky.out = sky.out - dt / (sky.soft and 1.0 or FADE)
        if sky.out <= 0.0 or disc.state ~= "up" then disc, beam = pair[1], pair[2]; level, up_time = 0.0, 0.0; ON_DISC.d, ON_BEAM.d = 0.0, 0.0; ON_DISC.at, ON_BEAM.at = 0, 0; for _, set in ipairs({ ON_DISC, ON_BEAM }) do for _, q in ipairs(set) do q.hit = nil end end end
    else sky.out = math.min(1.0, sky.out + dt / FADE) end
    if disc == pair[1] then for _, p in ipairs(other) do leave(p) end end
    for _, p in ipairs({ disc, beam }) do if p.state == "leaving" and p.tries >= 10 and exists(p.h) ~= false then adopt(p, p.h) end end     -- the one that wouldn't go
    if gone(other) and (disc == BRIGHT[1] or RAIN_LIGHT > 0.0) and soft_ready(dt) then ask(disc, cx, cy, cz, dt); ask(beam, cx + 6.0, cy, cz, dt) end
    for _, p in ipairs(PARTS) do turn(p, cx, cy, cz, dt) end
    if disc.state ~= "up" then level, up_time, sky.out = 0.0, 0.0, 1.0; return end
    local soft = disc == SOFT[1]
    if soft then
        local a, b, c = look_from(dt)
        if a then cx, cy, cz = a, b, c else eye.on, eye.x, eye.y, eye.z = true, cx, cy, cz end
    end
    local x, y, z, dx, dy, dz, far = where(cx, cy, cz)
    if up_time <= 0.0 then log(string.format("on at %02d:%02d, lamp at x %.1f, y %.1f, z %.1f, %.0f m away", math.floor(hour), math.floor(hour % 1.0 * 60.0), lamp[1], lamp[2], lamp[3], far)) end
    up_time = up_time + dt
    level = level + clamp(want - level, -dt / FADE, dt / FADE)
    if want <= 0.0 and level < 0.002 then level = 0.0 end
    -- the round light faces whoever looks at it; a lamp is never quite steady
    local bx, by, bz, ax, ay, az, size = -LEAN[1], -LEAN[2], -LEAN[3], axis[1], axis[2], axis[3], 1.0                          -- the beam: from the light down to the lamp
    local small = soft and RAIN_NEAR > 0.0 and may("scale")
    if small and far > NEAREST then                         -- from far away the light is lifted, so the soft beam is made longer: it ends where the lamp really stands
        local k = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2 + (z - cz) ^ 2) / far
        local t = smooth((far - NEAREST) / 150.0)
        bx, by, bz = bx + (cx + (lamp[1] - cx) * k - x - bx) * t, by + (cy + (lamp[2] - cy) * k - y - by) * t, bz + (cz + (lamp[3] - cz) * k - z - bz) * t
        local n = math.max(1.0, math.sqrt(bx * bx + by * by + bz * bz))
        ax, ay, az, size = -bx / n, -by / n, -bz / n, clamp(n / long, 0.7, 1.7)
        bx, by, bz = -ax * long * size, -ay * long * size, -az * long * size
    end
    local shine, near, near_beam = level * (0.965 + 0.025 * math.sin(up_time * 1.7) + 0.01 * math.sin(up_time * 5.3)), nil, nil
    if soft then                                           -- low clouds drift through it
        ride.look = ride.look - dt
        if ride.look <= 0.0 then ride.look = 0.2; ride.on = sits() end
        ride.k = clamp(ride.k + (ride.on and dt / 1.2 or -dt / 0.8), 0.0, 1.0)
        shine = level * clamp(RAIN_LIGHT * (1.0 + (sky.gain - 1.0) * sky.fog) * math.max(CAR_LIGHT, 0.0) ^ smooth(ride.k) * SOFT.gain, 0.0, 1.0)
        if SOFT.gain > 0.1 then shine = shine * (0.92 + 0.06 * math.sin(up_time * 0.41) + 0.02 * math.sin(up_time * 1.13)) end          -- the faint pair has too few steps for that
        if small then
            local ped, d = game("PLAYER::PLAYER_PED_ID", "->h"), math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2 + (z - cz) ^ 2)
            for _ = 1, 2 do look_along(ped, ON_DISC, x, y, z, dx, dy, dz, 0.0, 0.0, 0.0) end
            look_along(ped, ON_BEAM, x, y, z, dx, dy, dz, bx, by, bz)
            near, near_beam = how_near(ON_DISC, d, dt), how_near(ON_BEAM, d, dt)
        end
    end
    shine = shine * clamp(sky.out, 0.0, 1.0)
    show(disc, x, y, z, math.asin(clamp(-dz, -1.0, 1.0)), math.rad(-TILT), math.atan2(dx, -dy), shine, near)
    if beam.state == "up" then
        -- the beam runs from the roof to the light and turns about its own length to face you
        local mx, my, mz = x + bx * 0.5, y + by * 0.5, z + bz * 0.5
        local tx, ty, tz = cx - mx, cy - my, cz - mz
        local s = tx * ax + ty * ay + tz * az
        tx, ty, tz = tx - ax * s, ty - ay * s, tz - az * s
        local n = math.sqrt(tx * tx + ty * ty + tz * tz)
        if n > 1.0 then
            tx, ty, tz = tx / n, ty / n, tz / n
            local sz = tx * ay - ty * ax         -- how far its right side points up
            show(beam, mx, my, mz, math.asin(clamp(tz, -1.0, 1.0)), math.atan2(-sz, az), math.atan2(-tx, ty), shine, near_beam, size)
        end
    end
    if sky.last ~= sky.why then sky.last, sky.still = sky.why, 0.0 end
    sky.still = sky.still + dt
    if soft and up_time > 8.0 and sky.still > 6.0 and sky.told ~= sky.why .. tostring(ride.on) and sky.wet and (ride.k <= 0.0 or ride.k >= 1.0) then                                -- for the log, once for each weather
        sky.told = sky.why .. tostring(ride.on)
        log(string.format("soft light in %s%s: brightness %d of 255, %.0f m before you, beam %.0f m, farthest house in front %.0f m", sky.why, ride.on and ", in a vehicle" or "", disc.alpha, ON_DISC.d, ON_BEAM.d, ON_DISC.house or 0.0))
    end
    if up_time > 5.0 and not checked and not soft then                  -- for the log, once: is it where it should be, and does it face the right way?
        checked = true
        local ox, oy, oz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", disc.h, true)
        local fx, fy, fz = game("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", disc.h, 0.0, 1.0, 0.0)
        if ox and fx then
            local off = math.sqrt((ox - x) ^ 2 + (oy - y) ^ 2 + (oz - z) ^ 2)
            log(string.format("check: %.1f m off its place, turned %.0f degrees away from you, alpha %d, light %s, beam %s", off,
                math.deg(math.acos(clamp(-(fx - ox) * dx - (fy - oy) * dy - (fz - oz) * dz, -1.0, 1.0))), disc.alpha, disc.state, beam.state))
        end
    end
end
-- a mistake in here switches the light off, and nothing else
vise.on_tick(function(raw_dt)
    local dt = clamp(raw_dt > 0 and raw_dt or 1 / 60, 0.001, 0.1)
    note_time = math.max(0.0, note_time - dt)
    if not ON or not vise.native.available() then return end
    rest, tell_in = math.max(0.0, rest - dt), tell_in - dt
    local fine, why = pcall(frame, dt)
    sky.swap = fine and want > 0.0 and (sky.swap > 0.0 or told) and level <= 0.05 and sky.swap + dt or 0.0                -- between the two lights it is out for a moment: nobody has to know
    local burns = fine and want > 0.0 and (level > 0.05 or told == true and sky.swap < 10.0)
    if burns ~= told or tell_in <= 0.0 then told, tell_in = burns, 5.0; if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:signal", { on = burns }) end end
    if fine then return end
    ON = false
    log("switched off: " .. string.sub(tostring(why), 1, 180))
    tell("Bat-Signal: switched off after a mistake (see vise.log)")
    for _, p in ipairs(PARTS) do if p.h and exists(p.h) ~= false then pcall(game, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.h, false); pcall(wipe, p.h) end end
end)

vise.ui.on_hud(function()
    if note_time <= 0.0 then return end
    local w, h = vise.ui.viewport_size()
    if w <= 0 or h <= 0 then return end
    local size = math.max(18, h / 48)
    local x, y, a = w * 0.5 - size * math.max(3.0, #note * 0.24), h * 0.80, math.min(1.0, note_time)
    if vise.ui.draw_text_px then
        vise.ui.draw_text_px(x + 2, y + 2, note, size, 0.0, 0.0, 0.0, 0.8 * a)
        vise.ui.draw_text_px(x, y, note, size, 0.85, 0.92, 1.0, a)
    else vise.ui.draw_text(x, y, note, 0.85, 0.92, 1.0, a) end
end)

if vise.events and vise.events.on then
    vise.events.on("batman:set", function(p)
        if type(p) == "table" and p.key == "signal.on" and type(p.value) == "boolean" and p.value ~= lit then lit, look = p.value, 0.0; log("menu: the light is " .. (lit and "on" or "off")) end
    end)
    vise.events.on("batman:do", function(p)
        if type(p) == "table" and (p.what == "signal_here" or p.what == "signal_downtown") then asked_for = p.what end
    end)
    vise.events.on("batman:who", function() pcall(vise.events.emit, "batman:hello", { from = "signal" }) end)
    vise.events.on("batman:signal_rest", function(p) if type(p) == "table" and type(p.seconds) == "number" and p.seconds == p.seconds then rest = clamp(p.seconds, 0.0, 900.0); log(string.format("it stays out for %.0f s", rest)) end end)
    pcall(vise.events.emit, "batman:hello", { from = "signal" })
end

vise.on_unload(function(reason)
    if guard == "testing" then vise.storage.set("models", "") end       -- closed on purpose, not by a crash
    tried("")
    if reason ~= "shutdown" then for _, p in ipairs(PARTS) do if p.h and exists(p.h) ~= false then pcall(wipe, p.h) end end end
end)

log("test 13 loaded: " .. (ON and string.format("comes on after sunset, brightness %d, lamp at x %.1f, y %.1f, z %.1f (%s)", LEVEL, lamp[1], lamp[2], lamp[3], (spot and "your pin" or "downtown") .. (place.near < 9000.0 and ", on the roof it found" or ", roof not seen yet")) or "switched off"))
