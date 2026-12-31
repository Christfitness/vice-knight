-- The roof gun of the Batmobile: hold the button at the wheel and it fires where the camera looks.
-- batmobile.luau calls step() every frame and draw() when the screen is drawn. To leave the gun out: GUN = 0 there.

local P = {}

-- ===== change a number here, save, and it reloads while the game runs =====
P.set = {
    PAD = "LB",             -- on the controller: hold it
    KEY = "MOUSE1",         -- on the keyboard: hold it
    AIM_KEY = "MOUSE2",     -- shows the crosshair without firing
    RATE = 11.0,            -- shots in a second
    DAMAGE = 55,            -- what one shot takes from a person
    RANGE = 260.0,          -- how far it reaches (metres)
    ARC = 35.0,             -- so far to each side it fires while its turning parts aren't there (degrees)
    HIGH = 28.0,            -- and so far up
    SPREAD = 0.22,          -- how much the shots scatter (degrees)
    FLASH = 1.0,            -- the fire at the muzzle. 0 = none
    LIGHT = 1.0,            -- the light it throws
    TRACER = 1.0,           -- the thin line of a shot
    SMOKE = 1.0,            -- the faint smoke at the muzzle. 0 = none, 2 = twice as thick
    CROSS = 1.0,            -- the crosshair, only while the button is held
    JOLT = 0.035,           -- how much the camera shakes with a shot
    RUMBLE = 70,            -- and the controller (0 to 255)
    VOLUME = 0.75,
    LB_WAY = 0,             -- 0 = hold LB to fire, and only if the wheel really opens each time: tap. 1 = always hold, 2 = always tap
    LATCH = 10.0,           -- after a tap it stops by itself after so many seconds
    FOLLOW = 1,             -- the guns follow his eyes all the time while he drives. 0 = only while the button is held
}
local WEAPON = 0xD1882243                        -- the game's own combat machine gun: its hits, its marks on walls
-- where the guns are: from the table of cars (batmobile_cars.luau, gun = ...). muzzles: the ends of the barrels, seen from the middle of the car: right,
-- ahead, up; several fire in turn. low: the lowest the shot may go, for each 5 degrees to the side, or it would hit the car's own body. This is the first car:
local FIRST = { muzzles = { { 0.0, 1.46, 1.53 } }, arc = P.set.ARC, high = P.set.HIGH,
    low = { [0] = -30.0, -30.0, -30.0, -30.0, -30.0, -30.0, -28.0, -20.0, -18.0, -17.0, -16.0, -15.0, -15.0 } }
-- the game's own shooting out of a car: held back while he sits at the wheel of this one
local OWN = { "INPUT_VEH_AIM", "INPUT_VEH_CAR_AIM", "INPUT_VEH_ATTACK", "INPUT_VEH_CAR_ATTACK", "INPUT_VEH_ATTACK2" }
-- LB is the game's weapon wheel as well: held for 0.3 s it opens, also when these are held back (his test 4). Held back they still keep a short press from drawing his pistol.
-- With TAB on the keyboard he still gets the wheel
local WHEEL = { "INPUT_OPEN_WHEEL_MENU", "INPUT_SELECT_ITEM_WHEEL", "INPUT_SELECT_WEAPON", "INPUT_TOGGLE_HOLSTER", "INPUT_VEH_TOGGLE_HOLSTER", "INPUT_VEH_SELECT_NEXT_WEAPON", "INPUT_VEH_SELECT_PREV_WEAPON" }
local LB_TAP = 0x9469BE68                        -- a short press of LB: draw or put away the weapon
local SHOTS = { "batmobile/gun_1.wav", "batmobile/gun_2.wav", "batmobile/gun_3.wav", "batmobile/gun_4.wav" }
local LAST = "batmobile/gun_end.wav"             -- the echo when he lets go

function P.new(B)
    local S, game, log = P.set, B.game, B.log
    local input, ui, audio = vise.input, vise.ui, vise.audio
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
    local dice = 4711                            -- its own numbers, so that nothing else gets others than before
    local function rnd(a, b) dice = (dice * 16807) % 2147483647; return a + (b - a) * dice / 2147483647 end
    local own, wheel = {}, {}
    for i, n in ipairs(OWN) do own[i] = vise.joaat(n) end
    for i, n in ipairs(WHEEL) do wheel[i] = vise.joaat(n) end
    wheel[#wheel + 1] = LB_TAP
    local down, was_down = false, false
    local function no_wheel() for i = 1, #wheel do B.hold(wheel[i]) end end
    -- what the menu says. Without a menu: as in the settings
    local function menu(key) return B.menu and B.menu[key] end
    local function loud() local v = menu("gun.sound"); return v == false and 0.0 or type(v) == "number" and clamp(v, 0.0, 1.0) or 1.0 end
    local function on() local v = menu("gun.on"); return v ~= false and v ~= 0 end
    local function guns()                        -- the guns of the car he sits in, nil: it has none
        if B.kind == nil then return FIRST end
        local g = B.kind.gun
        return type(g) == "table" and g.muzzles and g.muzzles[1] and g or nil
    end
    local JOLT = vise.joaat("JOLT_SHAKE")
    local NOBODY = string.rep("\0", 16)
    local rest = 0.0                             -- seconds until the next shot
    local held, hot, burst, wisp = false, 0.0, 0, 0.0
    local timer, still = -1, 0.0
    local flash = { t = 9.0, size = 1.0, turn = 1 }
    local shots, puffs, spare = {}, {}, {}       -- tracers and smoke under way, and used up ones to take again
    local list, shown = {}, 0                    -- what draw() puts on the screen
    local dead = false

    -- ===== where the car stands, and the way its axes point =====
    local O, X, Y, Z = { 0.0, 0.0, 0.0 }, { 1.0, 0.0, 0.0 }, { 0.0, 1.0, 0.0 }, { 0.0, 0.0, 1.0 }
    local vx, vy, vz = 0.0, 0.0, 0.0
    local OFF = "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS"
    local function axis(t, x, y, z)
        local a, b, c = game(OFF, "h,v3->v3", B.car, x, y, z)
        if not a then return false end
        t[1], t[2], t[3] = a - O[1], b - O[2], c - O[3]
        return true
    end
    local function where()
        if not B.first("gun_place") then return false end
        local a, b, c = game(OFF, "h,v3->v3", B.car, 0.0, 0.0, 0.0)
        if not a then return false end
        O[1], O[2], O[3] = a, b, c
        if not (axis(X, 1.0, 0.0, 0.0) and axis(Y, 0.0, 1.0, 0.0) and axis(Z, 0.0, 0.0, 1.0)) then return false end
        local l = Y[1] * Y[1] + Y[2] * Y[2] + Y[3] * Y[3]
        return l > 0.8 and l < 1.2
    end
    local function out(x, y, z) return O[1] + X[1] * x + Y[1] * y + Z[1] * z, O[2] + X[2] * x + Y[2] * y + Z[2] * z, O[3] + X[3] * x + Y[3] * y + Z[3] * z end

    -- ===== a straight line through the world: where it ends, and at whom =====
    local hit_b, end_b, nrm_b, ent_b = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
    local function ray(x1, y1, z1, x2, y2, z2)
        if not B.first("gun_ray") then return nil end
        buffer.fill(hit_b, 0, 0); buffer.fill(end_b, 0, 0); buffer.fill(nrm_b, 0, 0); buffer.fill(ent_b, 0, 0)
        -- 31 = the world, cars, people, objects; his own car doesn't count
        local id = game("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x1, y1, z1, x2, y2, z2, 31, B.car, 7)
        if not id or id == 0 then return nil end
        if game("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf->i32", id, hit_b, end_b, nrm_b, ent_b) ~= 2 then return nil end
        if buffer.readu8(hit_b, 0) == 0 then return nil end
        local x, y, z = buffer.readf32(end_b, 0), buffer.readf32(end_b, 4), buffer.readf32(end_b, 8)
        if x ~= x or x == 0.0 and y == 0.0 then return nil end
        local e = buffer.readstring(ent_b, 0, 16)
        return x, y, z, B.there(e) and e or nil
    end

    -- ===== the camera, and where things are in the picture =====
    -- The game says where four spots ahead of the camera are on the screen; where all the rest is follows from that
    local bx, by = buffer.create(16), buffer.create(16)
    local function ask(x, y, z)
        if game("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, bx, by) ~= true then return nil end
        return buffer.readf32(bx, 0), buffer.readf32(by, 0)
    end
    local cx, cy, cz, fx, fy, fz, rx, ry, ux, uy, uz = 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0
    local a1, a2, a3, a4, b1, b2, b3, b4 = 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
    local lens = false
    local function camera()
        lens = false
        local p, _, h = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        local x, y, z = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        if not p or not x then return false end
        local c, s, ch, sh = math.cos(p), math.sin(p), math.cos(h), math.sin(h)
        cx, cy, cz, fx, fy, fz, rx, ry, ux, uy, uz = x, y, z, -sh * c, ch * c, s, ch, sh, sh * s, -ch * s, c
        return true
    end
    local function look()
        local u1, v1 = ask(cx + fx * 4.0, cy + fy * 4.0, cz + fz * 4.0)
        local u2, v2 = ask(cx + fx * 16.0, cy + fy * 16.0, cz + fz * 16.0)
        local u3, v3 = ask(cx + fx * 4.0 + rx * 0.8, cy + fy * 4.0 + ry * 0.8, cz + fz * 4.0)
        local u4, v4 = ask(cx + fx * 4.0 + ux * 0.8, cy + fy * 4.0 + uy * 0.8, cz + fz * 4.0 + uz * 0.8)
        if not u1 or not u2 or not u3 or not u4 then return end
        a1, a2, a3 = (u3 - u1) * 5.0, (u4 - u1) * 5.0, (u2 * 16.0 - u1 * 4.0) / 12.0
        b1, b2, b3 = (v3 - v1) * 5.0, (v4 - v1) * 5.0, (v2 * 16.0 - v1 * 4.0) / 12.0
        a4, b4 = (u1 - a3) * 4.0, (v1 - b3) * 4.0
        lens = true
    end
    local function see(x, y, z)                  -- on the screen (0 to 1), and how far ahead of the camera
        local dx, dy, dz = x - cx, y - cy, z - cz
        local w = dx * fx + dy * fy + dz * fz
        if w < 0.25 then return nil end
        local r, u = dx * rx + dy * ry, dx * ux + dy * uy + dz * uz
        return a3 + (a1 * r + a2 * u + a4) / w, b3 + (b1 * r + b2 * u + b4) / w, w
    end

    -- ===== sounds: one short bang for each shot, so they fit the flash =====
    local sound = { ok = audio ~= nil and audio.play_at ~= nil, warm = 0, last = 0, tell = {}, opts = { near = 1.0, far = 4000.0, volume = 1.0 } }
    local function play(file, volume)
        if not sound.ok or volume <= 0.0 then return nil end
        sound.opts.volume = volume
        local fine, id = pcall(audio.play_at, file, 0.0, 1.0, 0.0, sound.opts)
        if fine and id then return id end
        if not sound.tell[file] then sound.tell[file] = true; log("gun: no sound " .. file .. (fine and "" or ": " .. tostring(id))) end
        return nil
    end
    local function open_sounds()                 -- each file is read once, silently, so the first shot doesn't wait for the disk
        if not sound.ok or sound.warm > #SHOTS + 1 then return end
        if sound.warm == 0 then pcall(audio.listener, 0.0, 0.0, 0.0, 0.0) end
        if sound.id then audio.stop(sound.id); sound.id = nil end
        sound.warm = sound.warm + 1
        local file = SHOTS[sound.warm] or sound.warm == #SHOTS + 1 and LAST
        if file then sound.id = play(file, 0.0001) end
    end

    -- ===== does a shot do anything? =====
    -- The first shots at people and cars are looked at again a moment later. If nothing came of five of them, the next way is tried:
    -- 1 = the shot is his, 2 = the shot is nobody's and the damage is given to people directly, with him as the one who did it
    local way = tonumber(vise.storage.get("gun_way")) or 1
    local proof = { h = nil, was = 0.0, t = 0.0, none = 0, done = false, car = false }
    local function left(h, car)
        if car then return game("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", h) end
        return game("ENTITY::GET_ENTITY_HEALTH", "h->i32", h)
    end
    local function look_at(h, person, car)       -- before the shot
        if proof.done or proof.h or not (person or car) or car and not B.first("gun_body") then return end
        local v = left(h, car)
        if v and v > 0 then proof.h, proof.was, proof.t, proof.car = h, v, 0.3, car end
    end
    local function look_again()
        if not proof.h then return end
        proof.t = proof.t - B.dt
        if proof.t > 0.0 then return end
        local h, what = proof.h, proof.car and "car" or "person"
        proof.h = nil
        if not B.there(h) then return end
        local v = left(h, proof.car)
        if not v then return end
        if v < proof.was then
            proof.done = true
            log(string.format("gun: hits count (way %d): %s %.3g -> %.3g", way, what, proof.was, v))
            vise.storage.set("gun_way", way)
            return
        end
        proof.none = proof.none + 1
        if proof.none >= 5 then
            proof.none = 0
            log(string.format("gun: five hits at a %s did nothing on way %d%s", what, way, way == 1 and ", going on with way 2" or ""))
            if way == 1 then way = 2 else proof.done = true end
        end
    end

    -- ===== one shot =====
    local function shoot(ax, ay, az, x, y, z, skip)                                          -- from the muzzle along x, y, z (length 1). skip: so many metres ahead the bullet starts
        if S.SPREAD > 0.0 then
            local k = math.rad(S.SPREAD)
            x, y, z = x + rnd(-k, k), y + rnd(-k, k), z + rnd(-k, k)
            local l = math.sqrt(x * x + y * y + z * z)
            x, y, z = x / l, y / l, z / l
        end
        local ex, ey, ez, who = ray(ax, ay, az, ax + x * S.RANGE, ay + y * S.RANGE, az + z * S.RANGE)
        local far = S.RANGE
        if ex then far = clamp((ex - ax) * x + (ey - ay) * y + (ez - az) * z, 0.0, S.RANGE) end
        local person, car = false, false
        if who then
            person = game("ENTITY::IS_ENTITY_A_PED", "h->b", who) == true and who ~= B.ped
            car = not person and game("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", who) == true and who ~= B.car
        end
        if who then look_at(who, person, car) end
        if B.first("gun_shot") then
            local go = math.min(far + 1.5, S.RANGE)
            local on_ = skip and math.min(skip, math.max(0.0, far - 0.4)) or 0.0
            game("MISC::SHOOT_SINGLE_BULLET_BETWEEN_COORDS", "v3,v3,i32,b,u32,h,b,f32,b->", ax + x * on_, ay + y * on_, az + z * on_, ax + x * go, ay + y * go, az + z * go,
                S.DAMAGE, true, WEAPON, way == 1 and B.ped or NOBODY, true, -1.0, false)
        end
        if way == 2 and person and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", who, true) ~= true then
            game("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", who, S.DAMAGE, 0, B.ped, true, WEAPON)
        end
        if S.TRACER > 0.0 and far > 4.0 and #shots < 10 then
            local s = table.remove(spare.shot) or {}
            s.x, s.y, s.z, s.dx, s.dy, s.dz, s.far, s.at = ax, ay, az, x, y, z, far, rnd(0.0, 6.0)
            shots[#shots + 1] = s
        end
        return far, person
    end
    spare.shot, spare.puff = {}, {}
    local function puff(ax, ay, az, x, y, z, much)
        if S.SMOKE <= 0.0 or #puffs >= 22 then return end
        local p = table.remove(spare.puff) or {}
        local go = rnd(1.2, 3.0)
        p.x, p.y, p.z = ax + x * 0.15, ay + y * 0.15, az + z * 0.15
        p.vx, p.vy, p.vz = vx * 0.55 + x * go + rnd(-0.25, 0.25), vy * 0.55 + y * go + rnd(-0.25, 0.25), vz * 0.55 + z * go + rnd(0.1, 0.45)
        p.age, p.life, p.a, p.n, p.size = 0.0, rnd(0.7, 1.2), much * rnd(0.75, 1.15), math.floor(rnd(1.0, 3.999)), rnd(0.85, 1.2)
        puffs[#puffs + 1] = p
    end

    -- ===== what the screen gets. draw() may not ask the game anything, so it is all worked out here =====
    local function add(kind)
        shown = shown + 1
        local e = list[shown]
        if not e then e = {}; list[shown] = e end
        e.kind = kind
        return e
    end
    local night, looked = 1.0, -99.0
    local function light_of_day()                -- smoke that is as bright at night would shine
        if B.now - looked < 5.0 then return end
        looked = B.now
        local h = game("CLOCK::GET_CLOCK_HOURS", "->i32")
        if h then night = (h >= 21 or h < 5) and 0.38 or (h >= 19 or h < 7) and 0.65 or 1.0 end
    end
    local function picture(ax, ay, az, x, y, z)
        look()
        if not lens then return end
        for i = 1, #puffs do
            local p = puffs[i]
            local u, v, w = see(p.x, p.y, p.z)
            if u and u > -0.3 and u < 1.3 and v > -0.3 and v < 1.3 then
                local t = p.age / p.life
                local size = (0.16 + 0.95 * (1.0 - (1.0 - t) ^ 2)) * p.size
                local s = math.abs(b2) / w * size
                -- quickly there, long to go, and thin where it passes close to the camera
                local a = 0.20 * S.SMOKE * p.a * clamp(t / 0.10, 0.0, 1.0) * (1.0 - t) ^ 1.6 * smooth((w - 1.2) / 2.5) * clamp(1.3 - 1.4 * s, 0.0, 1.0)
                if a > 0.004 then
                    local e = add("smoke")
                    e.n, e.u, e.v, e.s, e.g, e.a = p.n, u, v, s, 0.74 * night, a
                end
            end
        end
        for i = 1, #shots do
            local s = shots[i]
            local from, to = math.max(0.0, s.at), math.min(s.far, s.at + 15.0)
            if to > from + 0.3 then
                local u, v = see(s.x + s.dx * from, s.y + s.dy * from, s.z + s.dz * from)
                local u2, v2 = see(s.x + s.dx * to, s.y + s.dy * to, s.z + s.dz * to)
                if u and u2 then
                    local e = add("tracer")
                    e.u, e.v, e.u2, e.v2, e.a = u, v, u2, v2, S.TRACER * clamp(1.0 - from / S.RANGE, 0.25, 1.0)
                end
            end
        end
        if flash.t < 0.05 and ax and S.FLASH > 0.0 then
            local u, v, w = see(ax + x * 0.12, ay + y * 0.12, az + z * 0.12)
            local u2, v2 = see(ax + x * 1.0, ay + y * 1.0, az + z * 1.0)
            if u then
                local e = add("flash")
                local k = 1.0 - flash.t / 0.05
                e.u, e.v, e.s, e.a, e.n, e.u2, e.v2 = u, v, math.abs(b2) / w * flash.size * (0.55 + 0.45 * k), S.FLASH * (0.35 + 0.65 * k), flash.turn, u2 or u, v2 or v
            end
        end
    end

    -- ===== every frame =====
    local function let_go()
        if held and hot > 0.0 and burst > 3 then play(LAST, S.VOLUME * 0.8 * loud()) end
        if burst > 0 then log(string.format("gun: %d shots, last one %s", burst, flash.far and string.format("%.0f m far%s", flash.far, flash.person and ", at a person" or "") or "-")) end
        held, burst = false, 0
    end
    local function go_on()                       -- smoke and tracers fly on for a frame
        local dt = B.dt
        flash.t = flash.t + dt
        for i = #puffs, 1, -1 do
            local p = puffs[i]
            p.age = p.age + dt
            if p.age >= p.life then spare.puff[#spare.puff + 1] = p; puffs[i] = puffs[#puffs]; puffs[#puffs] = nil
            else
                local k = math.exp(-3.4 * dt)    -- the air stops it: while he drives it stays behind
                p.vx, p.vy, p.vz = p.vx * k, p.vy * k, p.vz * k + 0.35 * dt
                p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
            end
        end
        for i = #shots, 1, -1 do
            local s = shots[i]
            s.at = s.at + 420.0 * dt
            if s.at >= s.far then spare.shot[#spare.shot + 1] = s; shots[i] = shots[#shots]; shots[#shots] = nil end
        end
    end
    -- ===== LB =====
    -- Way 1, hold: while LB is down the game is told every frame that this button has to be let go first (that goes for everything on the same button).
    -- Way 2, tap: if the wheel opens all the same, a short tap fires and the next one stops; a long press is the game's wheel, as always.
    -- While the wheel is open the game runs at a tenth of its speed: its own clock tells. But the game is slow at other moments too (a crash, somebody
    -- goes down). The wheel comes 0.3 s after the press and every time, so only that counts: slow from within 0.6 s of the press on, in three holds one
    -- after the other. Everything else is written down, and it goes on firing. It is found out anew at each start
    local DEBOUNCE, OPEN = "PAD::_DEBOUNCE_CONTROL_ACTION", vise.joaat("INPUT_OPEN_WHEEL_MENU")
    local lb = { way = S.LB_WAY ~= 0 and S.LB_WAY or 1, early = 0, seen = false, t = 0.0, latch = 0.0, real = 0.0, game = 0, last = nil, normal = false, told = false, say = 0.0 }
    local SHORT = 0.25
    local function lb_clock(now)                 -- true: the game got slow while LB is held
        if not now or B.paused then lb.last, lb.real, lb.game = nil, 0.0, 0; return false end
        if lb.last then lb.real, lb.game = lb.real + B.dt, lb.game + (now - lb.last) end
        lb.last = now
        if lb.real < 0.15 then return false end
        local k = lb.game / (lb.real * 1000.0)
        lb.real, lb.game = 0.0, 0
        if k > 0.7 then lb.normal = true end
        lb.k = k
        return lb.normal and k > 0.02 and k < 0.5
    end
    local function lb_fire()                     -- true: LB says fire
        local press, up = down and not was_down, was_down and not down
        was_down = down
        if press then lb.t, lb.last, lb.real, lb.game, lb.normal, lb.seen = 0.0, nil, 0.0, 0, false, false elseif down then lb.t = lb.t + B.dt end
        if lb.way == 1 then
            if not down then return false end
            if B.first("gun_lb") then game(DEBOUNCE, "i32,u32->", 0, OPEN) end
            if lb_clock(game("MISC::GET_GAME_TIMER", "->i32")) and not lb.seen then
                lb.seen = true                   -- once in each hold
                local from = math.max(0.0, lb.t - 0.15)
                local early = from <= 0.6
                lb.early = early and lb.early + 1 or 0
                log(string.format("gun: the game runs at %.0f %%, %.1f s after LB was pressed: %s", lb.k * 100.0, from, early and "that could be the weapon wheel (" .. lb.early .. " of 3)" or "too late for the weapon wheel, it goes on firing"))
                if lb.early >= 3 and S.LB_WAY == 0 then
                    log("gun: THE WEAPON WHEEL OPENS each time. From now on: tap LB to fire, tap again to stop")
                    lb.way, lb.latch, lb.say = 2, 0.0, 6.0
                    return false
                end
            end
            if lb.t > 1.2 and not lb.seen then lb.early = 0 end                                -- a hold without it: it wasn't the wheel
            if lb.t > 1.2 and not lb.seen and not lb.told then lb.told = true; log("gun: LB held for 1.2 s, the weapon wheel stays shut") end
            return true
        end
        if press then
            if lb.latch > 0.0 then lb.latch = 0.0 else lb.latch = S.LATCH end
        elseif down and lb.t > SHORT then lb.latch = 0.0                                       -- a long press: that is the wheel
        elseif not down and lb.latch > 0.0 then lb.latch = math.max(0.0, lb.latch - B.dt) end
        if up and not lb.told and lb.latch > 0.0 then lb.told = true; log(string.format("gun: LB tapped for %.2f s, it goes on firing", lb.t)) end
        return lb.latch > 0.0
    end

    -- the guns as parts of their own that turn: batmobile_gun_parts.luau. Without that file, or without the models, they fire as before, from where the muzzles are at rest
    local turrets = nil
    do
        local fine, m = pcall(function() return require("batmobile_gun_parts").new(B) end)
        if fine then turrets = m else log("gun: it doesn't turn, " .. tostring(m)) end
    end
    -- from a muzzle to the spot he looks at: the way of the shot (x, y, z), and whether this gun can point there
    local function aim_from(g, ax, ay, az, px, py, pz, wide)                                 -- wide: how far this gun turns; nil: it doesn't
        local dx, dy, dz = px - ax, py - ay, pz - az
        local right, ahead, up = dx * X[1] + dy * X[2] + dz * X[3], dx * Y[1] + dy * Y[2] + dz * Y[3], dx * Z[1] + dy * Z[2] + dz * Z[3]
        local flat = math.sqrt(right * right + ahead * ahead)
        local side, high = math.deg(math.atan2(right, ahead)), math.deg(math.atan2(up, math.max(flat, 0.01)))
        if math.abs(side) > (wide or math.min(g.arc or 25.0, S.ARC)) or flat <= 1.0 then return false, Y[1], Y[2], Y[3] end
        local low, most = g.down or -6.0, g.high or 20.0
        local list = wide and g.turn_low or g.low                                            -- a turned barrel has other things under it than one that stands still
        if list then
            local k = math.abs(side) / 5.0
            local n = math.floor(k)
            local a = list[n] or list[#list] or low
            local b = list[n + 1] or a
            low = a + (b - a) * (k - n)
        end
        if high <= low - 12.0 or high >= most + 12.0 then return false, Y[1], Y[2], Y[3] end
        high = clamp(high, low, most)
        local r, h, ch = math.rad(side), math.rad(high), math.cos(math.rad(high))
        local lx, ly, lz = math.sin(r) * ch, math.cos(r) * ch, math.sin(h)
        return true, X[1] * lx + Y[1] * ly + Z[1] * lz, X[2] * lx + Y[2] * ly + Z[2] * lz, X[3] * lx + Y[3] * ly + Z[3] * lz
    end
    local turn = 1                               -- which muzzle is next
    local gone = false                           -- he looks further back than the guns reach
    -- both guns to the spot he looks at. It has to be about 4 degrees inside again before they come back, so they don't change their mind at the edge
    local function follow(set, g, px, py, pz)
        local dx, dy, dz = px - O[1], py - O[2], pz - O[3]
        local lx, ly, lz = dx * X[1] + dy * X[2] + dz * X[3], dx * Y[1] + dy * Y[2] + dz * Y[3], dx * Z[1] + dy * Z[2] + dz * Z[3]
        local arc, most = g.arc or 25.0, 0.0
        for i, t in ipairs(set.t) do
            local a, b, c = lx - t.pivot[1], ly - t.pivot[2], lz - t.pivot[3]
            local flat = math.max(1.5, math.sqrt(a * a + b * b))
            local side = math.deg(math.atan2(-a, b))
            t.to = side
            t.to_up = math.deg(math.atan2(c, flat)) - math.deg(math.asin(clamp(t.tip[3] / math.sqrt(flat * flat + c * c), -0.5, 0.5)))      -- the barrel lies a little above its pivot
            most = math.max(most, math.abs(side))
        end
        if gone then gone = most > arc + 2.0 else gone = most > arc + 6.0 end
        for i, t in ipairs(set.t) do
            if gone then turrets.aim(set, i, nil, nil) else turrets.aim(set, i, clamp(t.to, -arc, arc), t.to_up) end
        end
    end
    local said = false
    local function step()
        shown = 0
        if dead then return end
        local g = B.car ~= nil and B.driving and not B.busy and guns() or nil           -- B.fight is only kept up to date on foot, so it isn't asked here
        local set = turrets and B.car and turrets.of(B.car) or nil
        if g and not on() then g = nil end       -- switched off in the menu: the guns go back to straight ahead and stay there
        local at_wheel = g ~= nil
        if not at_wheel then
            if held then let_go() end
            if set and B.busy and not B.paused then                                             -- he gets in or out: quickly out of his way
                for i = 1, #set.t do turrets.aim(set, i, nil, nil) end
                turrets.move(set, B.dt, true)
            end
            lb.latch, was_down = 0.0, false
            if down then                         -- still pressed as he gets out: the wheel would open then
                down = input.pad_is_down(S.PAD) == true
                if down then no_wheel(); if lb.way == 1 and B.first("gun_lb") then game(DEBOUNCE, "i32,u32->", 0, OPEN) end end
            end
            wisp = 0.0
            if #puffs == 0 and #shots == 0 then return end
            go_on()
            if camera() then picture() end
            return
        end
        if said ~= g then said = g; turn = 1; log("gun: ready, " .. #g.muzzles .. (#g.muzzles == 1 and " barrel. " or " barrels in turn. ") .. (lb.way == 1 and "Hold " or "Tap ") .. S.PAD .. " or hold " .. S.KEY .. ", way " .. way .. (set and ", they turn" or "")) end
        open_sounds()
        for i = 1, #own do B.hold(own[i]) end    -- all the time: on the first frame of a press it would be too late
        down = input.pad_is_down(S.PAD) == true
        if down or input.is_down("TAB") ~= true then no_wheel() end
        lb.say = math.max(0.0, lb.say - B.dt)
        local fire = lb_fire() or input.is_down(S.KEY) == true
        local aim = fire or input.is_down(S.AIM_KEY) == true
        look_again()
        if not aim and wisp <= 0.0 and #puffs == 0 and #shots == 0 then
            if held then let_go() end
            hot, rest = math.max(0.0, hot - B.dt), math.max(0.0, rest - B.dt)
            if set and not B.paused then
                if S.FOLLOW ~= 0 and camera() and where() then follow(set, g, cx + fx * 90.0, cy + fy * 90.0, cz + fz * 90.0)
                else for i = 1, #set.t do turrets.aim(set, i, nil, nil) end end
                turrets.move(set, B.dt)
            end
            return
        end
        -- the game is paused, but scripts still run: its own clock stands still
        local now = game("MISC::GET_GAME_TIMER", "->i32")
        if now and now == timer then still = still + B.dt else still = 0.0 end
        timer = now or -1
        if still > 0.12 or game("CAMERA::IS_SCREEN_FADED_OUT", "->b") == true then if held then let_go() end; return end
        if not camera() or not where() then if held then let_go() end; return end
        light_of_day()
        go_on()
        local mz_ = set and set.t or g.muzzles
        if turn > #mz_ then turn = 1 end
        local bx_, by_, bz_ = 0.0, 0.0, 0.0      -- the way the barrel points as it is drawn
        local function end_of(i)
            if not set then local m = mz_[i]; bx_, by_, bz_ = Y[1], Y[2], Y[3]; return out(m[1], m[2], m[3]) end
            local x, y, z, u, v, w = turrets.muzzle(set, i)
            bx_, by_, bz_ = X[1] * u + Y[1] * v + Z[1] * w, X[2] * u + Y[2] * v + Z[2] * w, X[3] * u + Y[3] * v + Z[3] * w
            return out(x, y, z)
        end
        local wide = set and (g.arc or 25.0) + 1.0 or nil
        local ax, ay, az = end_of(turn)
        local a, b, c = game("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", B.car, -1)
        if a then vx, vy, vz = a, b, c end
        local x, y, z = Y[1], Y[2], Y[3]         -- where the shot goes; without aiming: along the barrel
        local can, mx, my, mz, at_person = false, nil, nil, nil, false
        if aim then
            -- what is under the middle of the screen? The line starts level with the gun, so that nothing behind it counts
            local from = math.max(0.0, (ax - cx) * fx + (ay - cy) * fy + (az - cz) * fz) + 0.5
            local px, py, pz, who = nil, nil, nil, nil
            for _ = 1, 2 do
                px, py, pz, who = ray(cx + fx * from, cy + fy * from, cz + fz * from, cx + fx * (from + S.RANGE), cy + fy * (from + S.RANGE), cz + fz * (from + S.RANGE))
                if not px or who ~= B.ped then break end
                from = (px - cx) * fx + (py - cy) * fy + (pz - cz) * fz + 0.6                -- himself in his seat: look on behind him
            end
            if not px then px, py, pz = cx + fx * (from + S.RANGE), cy + fy * (from + S.RANGE), cz + fz * (from + S.RANGE) end
            if set then follow(set, g, px, py, pz); turrets.move(set, B.dt); ax, ay, az = end_of(turn) end
            can, x, y, z = aim_from(g, ax, ay, az, px, py, pz, wide)
            if gone then can = false end
            if can then
                at_person = who ~= nil and who ~= B.ped and game("ENTITY::IS_ENTITY_A_PED", "h->b", who) == true
                mx, my, mz = px, py, pz
            end
        elseif set then                          -- only smoke in the air: they go on following his eyes
            if S.FOLLOW ~= 0 then follow(set, g, cx + fx * 90.0, cy + fy * 90.0, cz + fz * 90.0) else for i = 1, #set.t do turrets.aim(set, i, nil, nil) end end
            turrets.move(set, B.dt)
            ax, ay, az = end_of(turn)
        end
        if not can then x, y, z = bx_, by_, bz_ end
        -- the barrel is still on its way: it has to be within 20 degrees to the side, or the shot would cross the car
        local there = not set or not can or math.abs((set.t[turn].to or 0.0) - set.t[turn].yaw.x) < 20.0
        if fire and can and not there then rest = math.max(0.0, rest - B.dt)
        elseif fire and can then
            held = true
            rest = rest - B.dt
            local n = 0
            while rest <= 0.0 and n < 2 do
                n = n + 1
                rest = rest + 1.0 / math.max(1.0, S.RATE)
                if #mz_ > 1 and burst > 0 then                                                -- the next barrel, if it can point there as well
                    local n2 = turn % #mz_ + 1
                    local nx_, ny_, nz_ = end_of(n2)
                    local ok, x2, y2, z2 = aim_from(g, nx_, ny_, nz_, mx, my, mz, wide)
                    if ok then turn, ax, ay, az, x, y, z = n2, nx_, ny_, nz_, x2, y2, z2 else end_of(turn) end
                end
                flash.far, flash.person = shoot(ax, ay, az, x, y, z, g.skip)
                burst, hot = burst + 1, math.min(1.6, hot + 0.16)
                if set then turrets.kick(set, turn) end
                if burst % 2 == 1 then puff(ax, ay, az, bx_, by_, bz_, 1.0) end
                if burst == 1 then log(string.format("gun: first shot from %.1f %.1f %.1f, %.0f m to the target, way %d", ax, ay, az, flash.far, way)) end
            end
            rest = math.max(rest, 0.0)
            if n > 0 then
                flash.t, flash.size, flash.turn = 0.0, rnd(0.75, 1.15), flash.turn % 2 + 1
                local i = math.floor(rnd(1.0, #SHOTS - 0.001))
                if i >= sound.last then i = i + 1 end                                        -- never the same one twice in a row
                sound.last = i
                play(SHOTS[i], S.VOLUME * rnd(0.88, 1.0) * loud())
                if S.JOLT > 0.0 and B.first("gun_jolt") then game("CAMERA::SHAKE_GAMEPLAY_CAM", "u32,f32->", JOLT, S.JOLT) end
                if S.RUMBLE > 0 then game("PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, 60, math.floor(S.RUMBLE)) end
            end
            wisp = clamp(hot, 0.0, 1.2)
        else
            if held then let_go() end
            rest, hot = math.max(0.0, rest - B.dt), math.max(0.0, hot - B.dt)
            if wisp > 0.0 then                                                                -- a hot barrel goes on smoking a little
                local was = wisp
                wisp = math.max(0.0, wisp - B.dt)
                if math.floor(was * 9.0) ~= math.floor(wisp * 9.0) then puff(ax, ay, az, bx_ * 0.2, by_ * 0.2, bz_ * 0.2, 0.55) end
            end
        end
        if flash.t < 0.05 and S.LIGHT > 0.0 and B.first("gun_light") then
            game("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", ax + bx_ * 0.5, ay + by_ * 0.5, az + bz_ * 0.5, 255, 196, 128, 7.0, 3.2 * S.LIGHT * (1.0 - flash.t / 0.05))
        end
        picture(ax, ay, az, bx_, by_, bz_)
        if aim and S.CROSS > 0.0 then
            local u, v = 0.5, 0.5
            if can and lens and mx then
                local far = math.sqrt((mx - ax) ^ 2 + (my - ay) ^ 2 + (mz - az) ^ 2)
                local su, sv = see(ax + x * far, ay + y * far, az + z * far)                  -- where the shot really goes
                if su then u, v = su, sv end
            end
            local e = add("cross")
            e.u, e.v, e.a, e.on, e.person, e.s = u, v, S.CROSS, can, at_person, 1.0 + 0.6 * clamp(1.0 - flash.t / 0.12, 0.0, 1.0)
        end
    end

    -- ===== drawing. The pictures are made here, once, and kept by the mod tool =====
    local SIZE, pics, made, tries = 64, {}, 0, 0
    local function noise(seed)                   -- soft lumps: a coarse grid of numbers, evened out
        local g = {}
        local s = seed
        for i = 0, 80 do s = (s * 16807) % 2147483647; g[i] = s / 2147483647 end
        return function(x, y)
            local i, j = math.floor(x), math.floor(y)
            local a, b = smooth(x - i), smooth(y - j)
            local function at(p, q) return g[(p % 9) + (q % 9) * 9] end
            local l, r = at(i, j) + (at(i, j + 1) - at(i, j)) * b, at(i + 1, j) + (at(i + 1, j + 1) - at(i + 1, j)) * b
            return l + (r - l) * a
        end
    end
    local ROWS, part = 4, nil                    -- a few rows a frame: the mod tool stops a script that does too much at once, and then nothing at all is drawn any more
    local function make(n)                       -- 1 to 3 smoke, 4 and 5 the flash, 6 a glow. nil: not finished yet
        if not part or part.n ~= n then part = { n = n, y = 0, b = buffer.create(SIZE * SIZE * 4), f = noise(7919 * n + 13) } end
        local b, half, f, from = part.b, SIZE * 0.5, part.f, part.y
        part.y = math.min(SIZE, from + ROWS)
        for y = from, part.y - 1 do
            for x = 0, SIZE - 1 do
                local px, py = (x + 0.5 - half) / half, (y + 0.5 - half) / half
                local d = math.sqrt(px * px + py * py)
                local a, r, g, bl = 0.0, 255, 255, 255
                if n <= 3 then
                    -- three sizes of lumps, each turned against the last, and the edges pushed about, so that no grid shows
                    local ox, oy = 0.42 * (f(px * 2.1 + 3.0, py * 2.1 + n) - 0.5), 0.42 * (f(py * 2.3 + 5.0, px * 2.3 + n) - 0.5)
                    local qx, qy = px + ox, py + oy
                    local v = 0.52 * f(qx * 2.2 + 4.0, qy * 2.2 + 4.0) + 0.31 * f((0.8 * qx - 0.6 * qy) * 4.3 + 4.5, (0.6 * qx + 0.8 * qy) * 4.3 + 4.5) + 0.17 * f((0.45 * qx + 0.89 * qy) * 8.1 + 9.0, (0.45 * qy - 0.89 * qx) * 8.1 + 9.0)
                    local e = math.sqrt(qx * qx + qy * qy)
                    a = smooth((1.0 - e) / 0.85) * clamp(0.42 + 1.1 * (v - 0.38), 0.0, 1.0)
                    local l = math.floor(205 + 50 * clamp(0.5 - 0.6 * py + 0.5 * (v - 0.5), 0.0, 1.0))
                    r, g, bl = l, l, l
                elseif n <= 5 then
                    -- a ball of fire with a ragged edge: a few uneven tongues, torn by the lumps, white in the middle
                    local w = math.atan2(py, px)
                    local v = 0.6 * f(px * 3.4 + 4.0, py * 3.4 + 4.0) + 0.4 * f(px * 7.0 + 9.0, py * 7.0 + 9.0)
                    local long = 0.44 + 0.17 * math.sin(3.0 * w + 1.7 * n) + 0.12 * math.sin(5.0 * w + 0.9 * n) + 0.09 * math.sin(8.0 * w + 2.3 * n) + 0.42 * (v - 0.5)
                    a = smooth((long - d) / math.max(0.16, 0.62 * long)) * clamp(0.55 + 0.9 * v, 0.0, 1.0)
                    local k = smooth((0.66 * long - d) / 0.34)
                    r, g, bl = 255, math.floor(138 + 104 * k), math.floor(46 + 168 * k)
                else
                    a = (1.0 - clamp(d, 0.0, 1.0)) ^ 2.4
                end
                a = a * smooth((1.0 - d) / 0.12)
                buffer.writeu32(b, (y * SIZE + x) * 4, r + g * 256 + bl * 65536 + math.floor(clamp(a, 0.0, 1.0) * 255) * 16777216)
            end
        end
        return part.y >= SIZE and b or nil
    end
    local function prepare()                     -- a piece of one a frame, when he gets in
        if ui.canvas_create then
            local b = make(made + 1)
            if not b then return end
            part = { n = made + 1, y = SIZE, b = b, f = part.f }                -- kept, in case the canvas has to be asked for again
        end
        tries = tries + 1
        if not ui.canvas_create then made = 6; return end
        local id = ui.canvas_create(SIZE, SIZE)
        if not id then if tries > 30 then made = 6; log("gun: no room for its pictures, it goes on without smoke") end; return end
        if ui.canvas_update(id, part.b) == true then made = made + 1; pics[made] = id
        else ui.canvas_destroy(id); if tries > 30 then made = 6 end end
    end
    local function show(n, x, y, w, h, r, g, b, a)
        local id = pics[n]
        if id and ui.canvas_draw(id, x - w * 0.5, y - h * 0.5, w, h, r, g, b, a) ~= true then pics[n] = nil end
    end
    local function draw(w, h)
        if dead then return end
        if lb.say > 0.0 and B.car and ui.draw_text_px then
            local a, size, text = clamp(lb.say, 0.0, 1.0), h / 40.0, "Roof gun: tap LB to fire, tap again to stop"
            ui.draw_text_px(w * 0.5 + 2.0, h * 0.80 + 2.0, text, size, 0.0, 0.0, 0.0, 0.8 * a, 1, 1)
            ui.draw_text_px(w * 0.5, h * 0.80, text, size, 0.92, 0.94, 0.97, a, 1, 1)
        end
        if made < 6 then if B.car then prepare() end; if made < 6 then return end end
        local px = h / 1080.0
        for i = 1, shown do
            local e = list[i]
            local x, y = e.u * w, e.v * h
            if e.kind == "smoke" then
                local s = e.s * h
                show(e.n, x, y, s, s, e.g, e.g, e.g * 1.02, e.a)
            elseif e.kind == "tracer" then
                ui.draw_line(x, y, e.u2 * w, e.v2 * h, 1.0, 0.55, 0.20, 0.16 * e.a, math.max(2.5, 4.6 * px))
                ui.draw_line(x, y, e.u2 * w, e.v2 * h, 1.0, 0.86, 0.62, 0.62 * e.a, math.max(1.0, 1.5 * px))
            elseif e.kind == "flash" then
                local s = e.s * h
                show(6, x, y, s * 2.8, s * 2.8, 1.0, 0.62, 0.30, 0.30 * e.a)
                show(3 + e.n, x, y, s * 1.05, s * 1.05, 1.0, 1.0, 1.0, e.a)
                local x2, y2 = e.u2 * w, e.v2 * h                                             -- and the tongue that goes ahead
                for k = 1, 3 do local t, q = k * 0.2, s * (0.62 - 0.13 * k); show(6, x + (x2 - x) * t, y + (y2 - y) * t, q, q, 1.0, 0.86, 0.62, 0.75 * e.a) end
            elseif e.kind == "cross" then
                local r, g, b, a = 0.94, 0.96, 0.98, 0.80 * e.a
                if e.person then r, g, b = 1.0, 0.30, 0.22 end
                if not e.on then a = 0.30 * e.a end
                local near, far, thick = 5.0 * px * e.s, 12.0 * px * e.s, math.max(1.0, 1.7 * px)
                for k = 0, 3 do
                    local dx, dy = k == 0 and 1 or k == 1 and -1 or 0, k == 2 and 1 or k == 3 and -1 or 0
                    ui.draw_line(x + dx * near, y + dy * near, x + dx * far, y + dy * far, 0.0, 0.0, 0.0, 0.45 * a, thick + 2.0 * px)
                    ui.draw_line(x + dx * near, y + dy * near, x + dx * far, y + dy * far, r, g, b, a, thick)
                end
                if e.on then ui.draw_rect(x - px, y - px, 2.0 * px, 2.0 * px, r, g, b, a) end
            end
        end
    end

    -- Nothing of it stays: the held back buttons are the game's again in the next frame by themselves, the bangs are short and end alone
    local function off(reason)
        if held then log("gun: stops, " .. tostring(reason)) end
        if turrets and reason == "script reload" then turrets.clear() end                    -- in all other cases the guns stay on their cars
        lb.latch, lb.say = 0.0, 0.0
        held, burst, hot, wisp, rest, shown, flash.t, proof.h = false, 0, 0.0, 0.0, 0.0, 0, 9.0, nil
        for i = #puffs, 1, -1 do spare.puff[#spare.puff + 1] = puffs[i]; puffs[i] = nil end
        for i = #shots, 1, -1 do spare.shot[#spare.shot + 1] = shots[i]; shots[i] = nil end
        if sound.id then audio.stop(sound.id); sound.id = nil end
    end
    local function close()                       -- only when the script itself is unloaded
        off("unload"); dead = true
        for i = 1, 6 do if pics[i] and ui.canvas_destroy then pcall(ui.canvas_destroy, pics[i]); pics[i] = nil end end
    end
    return { step = step, draw = draw, off = off, close = close, name = "gun", leave = function(car) if turrets then turrets.leave(car) end end }
end

return P
