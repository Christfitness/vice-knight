-- Batman grapple + glide (test 11) - story mode only
-- The moves of his throw are in scripts\lib\batman_moves.luau. Without that file he still flies and
-- throws, only his arm stays down.
--
--   GRAPPLE  G, or double-tap D-pad left
--            nothing held:       he is hauled in and climbs onto the roof
--            hold SPACE / X:     BOOST. The winch pulls harder, and at the top he is thrown on, up and forward,
--                                into a glide for as long as you keep holding
--            G again, or ONE press of D-pad left: let go, with a kick in the direction he is moving
--            stick back / S:     (pull it back after firing) the winch stops and he swings;
--                                SPACE / X out of a swing throws him off it. While X is held he never swings
--            left and right:     swing out to the side
--   GLIDE    hold SPACE / X in the air
--            left stick / WASD:  forward = dive, back = pull up, left and right = steer
--   FALL     let go of SPACE / X in the air: he dives, head first, the cape streaming behind him, and comes round
--            onto his feet just above the ground. SPACE / X opens the cape again, the grapple works too.
--            left stick / WASD:  steer, forward and back = further or shorter
--   BATARANG B, or double-tap D-pad right: on foot, gliding or falling. It goes where the middle of the screen is, or to
--            somebody close to it; it knocks people down and sticks in walls for a while
--            END switches a test display on and off: it shows on the screen what each one does and the way it took
--   ON FOOT  the cape trails and swings with his steps, folds run down it to the hem; a fall lifts it. It makes no sound;
--            the wind is only there while he glides
--   PAGE UP  glide without holding anything: press in the air to start, press again to stop.
--            On the ground it only shows the glide pose, so you can look at it from all sides
--   F9       everything off / on
--
-- To remove it: delete this file. Nothing in the game itself is changed.
-- The rope (it gives when it catches him, the winch eases in, the swing keeps its energy) and the way a swing
-- turns into a glide follow the ideas of the mod "Grapple Swing 2.2.0" for Arkham Knight, written new for this game.

-- ===== the three sounds: this is where to change them =====
-- Files go in bin\scripts\batman_sounds. The game's script loader plays .wav and .opus, not .mp3.
-- Only one of them is ever to be heard: the hook goes first, then whichever wind fits what he is doing.
local HOOK_SOUND = "batman_sounds/grapple_fire.wav"     -- once, on the frame the hook is fired
local WIND_SOUND = "batman_sounds/cape_wind.wav"        -- over and over while he glides
local WIND_SECONDS = 16.0   -- how long the wind file is; change this too if you put in another one
local HOOK_VOLUME = 0.85    -- 0 = off, 1 = as loud as the file, up to 4
local WIND_VOLUME = 0.90    -- at full speed; it is quieter when he glides slowly
local WIND_IN = 0.45        -- seconds to fade in when a glide starts
local WIND_OUT = 0.25       -- and out when he lands or stops gliding
local DIVE = {
    SOUND = "batman_sounds/dive_wind.wav",       -- over and over while he falls with the cape closed
    SECONDS = 15.2,         -- how long that file is
    VOLUME = 1.0,           -- at full speed
    IN = 0.30,              -- seconds to fade in when a dive starts
    OUT = 0.22,             -- and out when the cape opens or he lands
    STREAKS = 1.0,          -- the air streaking past at the edges of the screen in a fast dive (0 = none, 2 = strong)
}
local SWITCH_OUT = 0.10     -- from one wind to the other: the old one is gone this fast, only then the new one starts

-- ===== tuning: change a number, save, and it reloads while the game runs =====
-- glide
local GLIDE_ANGLE = 9.0     -- how steeply a hands-off glide goes down (degrees)
local DIVE_ANGLE = 52.0
local CLIMB_ANGLE = 28.0
local START_CLIMB = 25.0    -- opening the cape while flying up: no steeper than this
local DRAG = 0.0050         -- air drag; higher = slower glide (this gives about 17 m/s level)
local GLIDE_MAX = 40.0      -- fastest dive
local SINK_MAX = 24.0       -- never drops faster than this while gliding
local STEER = 1.5           -- turning speed
local STICK_EASE = 12.0     -- how fast the stick takes hold; lower = softer
local TURN_EASE = 6.0       -- how fast a turn builds up and dies away
local PATH_EASE = 3.2       -- how fast he pulls out of a fall or noses over into a dive
local GLIDE_KEY = "PGUP"    -- Page Up. (F10 is the game launcher's own menu, F1 is Kerosene's Ghost Observer)
-- body
local POSE_IN = 0.34        -- seconds from the fall into the glide pose (longer out of a steep fall)
local POSE_OUT = 0.50       -- and back out of it
local POSE_PITCH = 64.0     -- how far his body tips forward on a level path (degrees; 0 = upright, 90 = flat)
local POSE_BANK = 25.0      -- how far he leans into a turn
local BODY_EASE = 5.5       -- how fast the body follows; lower = heavier
-- cape
local CAPE_OPENS = true     -- his cape spreads into wings while he glides
local CAPE_OPEN = 0.36      -- seconds to spread
local CAPE_CLOSE = 0.26     -- and to fall back into place
local CAPE_SPAN = 1.0       -- how wide: 1 = 3.9 metres from tip to tip
local CAPE_ARMS = 2.2       -- how strongly the tips follow his hands
local CAPE_FLEX = 1.0       -- how much the tips bend when he rolls or pulls up (0 = stiff)
local CAPE_FLAP = 1.0       -- how strongly it flaps in the wind (0 = not at all, 1.5 = wild)
local CAPE_FLAP_RATE = 1.0  -- how fast it flaps; both also grow with his air speed by themselves
local CAPE_WALK = 1.0       -- how much it moves while he walks and runs (0 = not at all, 1.5 = a lot)
local CAPE_FOLDS = 1.0      -- and how deep the folds in it are then (0 = none, 1.5 = very deep)
-- falling
local FALL_DIVE = true      -- true: he also dives, and lands on his feet, when he jumps or falls off something high
                            -- without gliding first. false: such a fall stays the game's own, with its damage
local DIVE_LAND = 0.75      -- so many seconds above the ground he starts to come round onto his feet
local DIVE_TOUCH = 5.0      -- how fast he still falls when the game takes over for the landing, two metres up (metres per second)
local DIVE_STEER = 7.0      -- how strongly forward and back change his way in the air
-- grapple
local RANGE = 110.0         -- how far it reaches (metres)
local AIM_HELP = true       -- nothing right under the middle of the screen: look close around it
local HOOK_SPEED = 210.0    -- the hook flies out this fast (metres per second)
local ARM_UP = 0.085        -- only without the animation file: seconds before the hook leaves his hand. Else the file says when
local WEIGHT = 1.2          -- how heavy he hangs on the line (1 = plain gravity)
local YANK = 6.5            -- the jerk when the line catches him (metres per second)
local WINCH_EASE = 0.45     -- seconds until the winch pulls with full force
local WINCH_PULL = 34.0     -- how hard it pulls (metres per second, each second)
local WINCH_SPEED = 33.0    -- top speed on a long line; short ones stay slower
local DIP = 0.17           -- how deep he drops into a long line before it swings him up (part of its length, 9 metres at most)
local WINCH_BRAKE = 24.0    -- how hard he slows down before the end, when he is going to land there
local SIDE_SWING = 17.0     -- how hard he can swing out to the side
local SWING_DRAG = 0.05     -- swinging on the held line: how fast it dies away
-- the throw at the end of the line
local BOOST_PULL = 1.6      -- with the button held the winch pulls this much harder
local BOOST_SPEED = 1.27    -- and gets this much faster
local THROW = 29.0          -- how fast he leaves the top of a boosted line (at least; a faster pull gives more)
local THROW_ANGLE = 42.0    -- how steeply upwards (degrees)
local THROW_TIME = 0.75     -- flies free this long before the cape opens (sooner if he is already sinking)
local KICK = 7.0            -- letting go early: this much extra along the way he is moving, and half of it upwards
local LEDGE_SEARCH = 14     -- looks this many metres above the hit for the roof edge
-- batarang
local BLADE = {
    ON = true,
    KEY = "B",              -- on the keyboard
    PAD = "DPAD_RIGHT",     -- on the controller: pressed twice quickly
    TEST_KEY = "END",       -- shows on the screen what every batarang does, and the way it took; the same key switches it off
    SPEED = 48.0,           -- how fast it flies (metres per second)
    RANGE = 80.0,           -- and how far
    HELP = 5.0,             -- finds people this close to the middle of the screen (degrees; 0 = only what is right in it)
    DAMAGE = 35,            -- 0 = it only knocks them down
    STAYS = 12.0,           -- stays in a wall this long (seconds)
}
local DOUBLE_TAP = 0.35     -- longest gap between the two D-pad presses (seconds)
local RUMBLE = true         -- the controller shakes a little when the hook bites and the cape opens
-- =============================================================================

local N = vise.native.call
local TAG = "[bat-grapple] "
local G = 9.8
local FEET = 1.0            -- his position is this far above his feet
local enabled = true
local mode = "idle"         -- idle, zip, vault, throw, glide
local zip, vault, glide, throw = nil, nil, nil, nil
local protected, safe_time, renew = false, 0.0, 0.0
local message, message_time = "", 0.0
local glide_latch = false   -- gliding by the key: nothing has to be held
local status = nil
local last_ped = nil
local lx, ly, lz = nil, 0.0, 0.0          -- where he was last frame
local rvx, rvy, rvz = 0.0, 0.0, 0.0       -- how fast he really moved
local carry_known = vise.storage.get("carry") == "yes"   -- the game has held him back in the air before: from then on he is carried from the start

local function log(s) vise.log(TAG .. s) end
local function say(s) message = s; message_time = 1.6 end
local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
local function lerp(a, b, t) return a + (b - a) * t end
local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end

-- A value with weight: it goes to its target without a jump in place or in speed. s = { x = value, v = speed }
local function follow(s, target, rate, dt)
    local e = math.exp(-rate * dt)
    local d = s.x - target
    local t = (s.v + rate * d) * dt
    s.x = target + (d + t) * e
    s.v = (s.v - rate * t) * e
    return s.x
end
-- The same with some bounce, for the wing tips
local function bounce(s, target, rate, damp, dt)
    local n = math.max(1, math.ceil(dt * 120))
    local h = dt / n
    for _ = 1, n do
        s.v = s.v + (rate * rate * (target - s.x) - 2.0 * damp * rate * s.v) * h
        s.x = s.x + s.v * h
    end
    return s.x
end
local function at(x) return { x = x, v = 0.0 } end

-- one place for every game call: false on failure, and each failing call is logged once
local complained = {}
local meter = { now = vise.time and vise.time.clock or os.clock, top = 0.0, name = "", next = 0.0 }
local function answer(name, start, fine, a, b, c)
    local took = meter.now() - start
    if took > meter.top then meter.top, meter.name = took, name end
    if not fine then
        if not complained[name] then
            complained[name] = true
            log("call failed: " .. name .. ": " .. string.sub(tostring(a), 1, 120))
        end
        return nil
    end
    return a, b, c
end
local function game(name, sig, ...) return answer(name, meter.now(), pcall(N, name, sig, ...)) end

local function shake(ms, strength)
    if RUMBLE and strength > 0 then game("PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, ms, math.floor(strength)) end
end

-- ===== raycast, with a crash guard =====
-- The first ever raycast is marked before it runs. If the game dies in it, the mark is still
-- there next time and raycasts stay off; the grapple then fires at a fixed distance instead.
local ray_state = vise.storage.get("ray")
if ray_state == "testing" then
    ray_state = "off"
    vise.storage.set("ray", "off")
    log("the game closed during the first raycast last time, so raycasts are off now")
end
local hit_b, end_b = buffer.create(64), buffer.create(64)
local nrm_b, ent_b = buffer.create(64), buffer.create(64)
local nx, ny, nz = nil, nil, nil          -- which way the last hit surface faces (nil: not known)

-- where a straight line from the first point to the second first meets the world (nil: it doesn't)
local function raycast(ped, x1, y1, z1, x2, y2, z2, mask)
    nx = nil
    if ray_state == "off" then return nil end
    if ray_state ~= "ok" then
        ray_state = "testing"
        vise.storage.set("ray", "testing")
    end
    buffer.fill(hit_b, 0, 0); buffer.fill(end_b, 0, 0); buffer.fill(nrm_b, 0, 0); buffer.fill(ent_b, 0, 0)
    -- 1 = world, 2 = cars, 4 and 8 = people, 16 = objects
    local id = game("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE",
        "v3,v3,i32,h,i32->i32", x1, y1, z1, x2, y2, z2, mask or 17, ped, 7)
    local res = nil
    if id and id ~= 0 then
        res = game("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf->i32", id, hit_b, end_b, nrm_b, ent_b)
    end
    if ray_state == "testing" then
        ray_state = "ok"
        vise.storage.set("ray", "ok")
        log("first raycast fine: id " .. tostring(id) .. ", result " .. tostring(res))
    end
    if res ~= 2 or buffer.readu8(hit_b, 0) == 0 then return nil end
    -- the hit has to lie on the ray
    local dx, dy, dz = x2 - x1, y2 - y1, z2 - z1
    local len2 = dx * dx + dy * dy + dz * dz
    local hx, hy, hz = buffer.readf32(end_b, 0), buffer.readf32(end_b, 4), buffer.readf32(end_b, 8)
    local t = ((hx - x1) * dx + (hy - y1) * dy + (hz - z1) * dz) / len2
    local ex, ey, ez = hx - (x1 + dx * t), hy - (y1 + dy * t), hz - (z1 + dz * t)
    if not (t > -0.01 and t < 1.01 and ex * ex + ey * ey + ez * ez < 0.25) then return nil end
    local a, b, c = buffer.readf32(nrm_b, 0), buffer.readf32(nrm_b, 4), buffer.readf32(nrm_b, 8)
    local l = a * a + b * b + c * c
    if l > 0.8 and l < 1.2 and a * dx + b * dy + c * dz < 0 then nx, ny, nz = a, b, c end
    return hx, hy, hz, t * math.sqrt(len2)
end

-- camera position, direction (this build gives the angles in radians) and heading
local function camera()
    local rx, _, rz = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
    local cx, cy, cz = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
    if not rx or not cx then return nil end
    local c = math.cos(rx)
    return { x = cx, y = cy, z = cz, fx = -math.sin(rz) * c, fy = math.cos(rz) * c, fz = math.sin(rx), pitch = rx, heading = rz }
end

-- no damage, no ragdoll. Renewed four times a second, because a trainer may set the same switch
local function set_protected(ped, on, dt)
    if on then
        renew = renew - (dt or 0.0)
        if protected and renew > 0 then return end
        renew = 0.25
    elseif not protected then
        return
    end
    protected = on
    game("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ped, on)
    game("PED::SET_PED_CAN_RAGDOLL", "h,b->", ped, not on)
end

local function velocity(ped, x, y, z)
    return (pcall(N, "ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, x, y, z))
end

local function place(ped, x, y, z)
    return (pcall(N, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, x, y, z, false, false, false, 0.0))
end

local function face(ped, h) game("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, h) end

-- how far his feet are above whatever is under him, and where that is (nil: nothing within 250 m)
local function below(ped, x, y, z)
    local _, _, gz = raycast(ped, x, y, z + 0.3, x, y, z - 250.0)
    if gz then return z - FEET - gz, gz end
    if ray_state == "off" then
        local h = game("ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND", "h->f32", ped)
        if h then return h - FEET, z - h end
    end
    return nil, nil
end

-- on his feet: the game forgets the fall it was counting, so it neither hurts nor knocks him over
local function stand(ped, x, y, gz, fx, fy)
    game("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, true, true)
    place(ped, x, y, gz + FEET + 0.03)
    velocity(ped, fx or 0.0, fy or 0.0, 0.0)
    rvx, rvy, rvz = fx or 0.0, fy or 0.0, 0.0
    lx = nil          -- the step onto the ground is not a fall
end

local function go_idle(why)
    if mode ~= "idle" then log(mode .. " ended: " .. why) end
    mode, zip, vault, glide, throw, status = "idle", nil, nil, nil, nil, nil
end

-- ===== the poses =====
-- He keeps the game's skeleton and the game keeps playing its own animation; every bone listed here is
-- turned to the pose as the last step before he is drawn, so walking and falling can't show through.
-- One line per bone: glide, dive, landing flare, on the line, over the edge; each as x, y, z, w.
local POSE = {
    skel_pelvis = { 0, 0.7071, 0, 0.7071, 0, 0.7071, 0, 0.7071, 0, 0.7071, 0, 0.7071, 0, 0.7071, 0, 0.7071, 0, 0.7071, 0, 0.7071 },
    skel_spine_root = { 0, -0.7071, 0, 0.7071, 0, -0.7071, 0, 0.7071, 0, -0.7071, 0, 0.7071, 0, -0.7071, 0, 0.7071, 0, -0.7071, 0, 0.7071 },
    skel_spine0 = { 0, 0, 0.0104, 0.9999, 0, 0, 0.0279, 0.9996, 0, 0, 0.0304, 0.9995, 0, 0, 0.0229, 0.9997, 0, 0, 0.0578, 0.9983 },
    skel_spine1 = { 0, 0, -0.1481, 0.989, 0, 0, -0.1308, 0.9914, 0, 0, -0.1284, 0.9917, 0, 0, -0.1358, 0.9907, 0, 0, -0.1011, 0.9949 },
    skel_spine2 = { 0, 0, -0.0768, 0.997, 0, 0, -0.0594, 0.9982, 0, 0, -0.0569, 0.9984, 0, 0, -0.0644, 0.9979, 0, 0, -0.0295, 0.9996 },
    skel_spine3 = { 0, 0, -0.0512, 0.9987, 0, 0, -0.0338, 0.9994, 0, 0, -0.0313, 0.9995, 0, 0, -0.0388, 0.9992, 0, 0, -0.0039, 1 },
    skel_spine4 = { 0, 0, 0.0868, 0.9962, 0, 0, 0.1042, 0.9946, 0, 0, 0.1067, 0.9943, 0, 0, 0.0993, 0.9951, 0, 0, 0.1339, 0.991 },
    skel_spine5 = { 0, 0, 0.1718, 0.9851, 0, 0, 0.189, 0.982, 0, 0, 0.1914, 0.9815, 0, 0, 0.1841, 0.9829, 0, 0, 0.2183, 0.9759 },
    skel_spine6 = { 0, 0, 0.0823, 0.9966, 0, 0, 0.0997, 0.995, 0, 0, 0.1022, 0.9948, 0, 0, 0.0947, 0.9955, 0, 0, 0.1294, 0.9916 },
    skel_neck0 = { 0, 0, -0.0785, 0.9969, 0, 0, -0.0567, 0.9984, 0, 0, -0.0044, 1, 0, 0, -0.0436, 0.999, 0, 0, -0.0523, 0.9986 },
    skel_neck1 = { 0, 0, -0.168, 0.9858, 0, 0, -0.1465, 0.9892, 0, 0, -0.0945, 0.9955, 0, 0, -0.1335, 0.9911, 0, 0, -0.1421, 0.9898 },
    skel_neck2 = { 0, 0, -0.1517, 0.9884, 0, 0, -0.1301, 0.9915, 0, 0, -0.0781, 0.9969, 0, 0, -0.1172, 0.9931, 0, 0, -0.1258, 0.9921 },
    skel_head = { 0, 0, -0.1982, 0.9802, 0, 0, -0.1768, 0.9843, 0, 0, -0.125, 0.9922, 0, 0, -0.1639, 0.9865, 0, 0, -0.1725, 0.985 },
    skel_r_clavicle = { 0.0803, 0.6922, -0.2938, 0.6543, 0.0597, 0.7486, -0.3095, 0.5833, 0.0824, 0.6462, -0.2975, 0.698, 0.0753, 0.5486, -0.3146, 0.771, 0.1408, 0.6741, -0.2407, 0.684 },
    skel_r_upperarm = { 0.1702, 0.1529, 0.0658, 0.9713, -0.0037, 0.3454, 0.0057, 0.9384, 0.1227, -0.027, 0.0952, 0.9875, 0.2423, -0.385, 0.2651, 0.8502, 0.1193, 0.5781, 0.2184, 0.7771 },
    skel_r_forearm = { 0.4215, 0.0573, 0.0427, 0.904, 0.1738, 0.0844, 0.0152, 0.981, 0.3868, 0.0163, 0.1384, 0.9116, 0.5196, -0.0604, 0.1054, 0.8457, 0.0876, 0.1102, 0.1772, 0.9741 },
    skel_r_hand = { 0.0698, 0, 0, 0.9976, 0.0698, 0, 0, 0.9976, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1 },
    skel_r_finger00 = { 0.1289, 0.164, 0.268, 0.9406, 0.1252, 0.1668, 0.2472, 0.9463, 0.1289, 0.164, 0.268, 0.9406, 0.1162, 0.1732, 0.1963, 0.9581, 0.1299, 0.1632, 0.2739, 0.9389 },
    skel_r_finger01 = { 0, 0, -0.2102, 0.9777, 0, 0, -0.2636, 0.9646, 0, 0, -0.2102, 0.9777, 0, 0, -0.3897, 0.921, 0, 0, -0.1948, 0.9808 },
    skel_r_finger02 = { 0, 0, -0.1203, 0.9927, 0, 0, -0.1746, 0.9846, 0, 0, -0.1203, 0.9927, 0, 0, -0.3041, 0.9526, 0, 0, -0.1046, 0.9945 },
    skel_r_finger10 = { 0.6424, 0.1553, -0.0116, 0.7504, 0.634, 0.1865, -0.0482, 0.7489, 0.6424, 0.1553, -0.0116, 0.7504, 0.6075, 0.2603, -0.1365, 0.738, 0.6445, 0.1463, -0.0011, 0.7505 },
    skel_r_finger11 = { 0.0029, -0.025, -0.3329, 0.9426, 0.0059, -0.0244, -0.4453, 0.895, 0.0029, -0.025, -0.3329, 0.9426, 0.0128, -0.0216, -0.6875, 0.7257, 0.002, -0.025, -0.2998, 0.9537 },
    skel_r_finger12 = { 0, 0, -0.5052, 0.863, 0, 0, -0.6066, 0.795, 0, 0, -0.5052, 0.863, 0, 0, -0.8125, 0.5829, 0, 0, -0.4748, 0.8801 },
    skel_r_finger13 = { 0, 0, -0.2825, 0.9593, 0, 0, -0.3973, 0.9177, 0, 0, -0.2825, 0.9593, 0, 0, -0.6483, 0.7614, 0, 0, -0.2489, 0.9685 },
    skel_r_finger20 = { 0.669, 0.0895, -0.0757, 0.734, 0.6638, 0.1221, -0.1115, 0.7294, 0.669, 0.0895, -0.0757, 0.734, 0.6447, 0.1998, -0.197, 0.7111, 0.6702, 0.0801, -0.0655, 0.735 },
    skel_r_finger21 = { 0, 0, -0.358, 0.9337, 0, 0, -0.4691, 0.8831, 0, 0, -0.358, 0.9337, 0, 0, -0.7068, 0.7074, 0, 0, -0.3252, 0.9456 },
    skel_r_finger22 = { -0.0003, 0.0011, -0.5084, 0.8611, -0.0004, 0.0011, -0.6095, 0.7928, -0.0003, 0.0011, -0.5084, 0.8611, -0.0007, 0.0009, -0.8147, 0.5799, -0.0003, 0.0011, -0.478, 0.8784 },
    skel_r_finger23 = { 0.0002, -0.0007, -0.3536, 0.9354, 0.0003, -0.0006, -0.465, 0.8853, 0.0002, -0.0007, -0.3536, 0.9354, 0.0005, -0.0005, -0.7035, 0.7107, 0.0002, -0.0007, -0.3208, 0.9472 },
    skel_r_finger30 = { 0.739, 0.0737, -0.1591, 0.6505, 0.7345, 0.1097, -0.1907, 0.642, 0.739, 0.0737, -0.1591, 0.6505, 0.7163, 0.1959, -0.2653, 0.6149, 0.7399, 0.0634, -0.15, 0.6527 },
    skel_r_finger31 = { 0.0026, -0.0175, -0.301, 0.9535, 0.0047, -0.0171, -0.4149, 0.9097, 0.0026, -0.0175, -0.301, 0.9535, 0.0095, -0.0149, -0.6627, 0.7486, 0.002, -0.0176, -0.2675, 0.9634 },
    skel_r_finger32 = { -0.0002, 0.0009, -0.467, 0.8843, -0.0003, 0.0009, -0.5713, 0.8208, -0.0002, 0.0009, -0.467, 0.8843, -0.0005, 0.0007, -0.7863, 0.6179, -0.0002, 0.0009, -0.4359, 0.9 },
    skel_r_finger33 = { 0.0001, -0.0004, -0.3357, 0.942, 0.0002, -0.0004, -0.448, 0.8941, 0.0001, -0.0004, -0.3357, 0.942, 0.0003, -0.0003, -0.6898, 0.724, 0.0001, -0.0004, -0.3026, 0.9531 },
    skel_r_finger40 = { 0.8308, 0.0192, -0.1909, 0.5225, 0.8288, 0.0598, -0.2162, 0.5125, 0.8308, 0.0192, -0.1909, 0.5225, 0.8159, 0.1575, -0.2754, 0.4833, 0.831, 0.0076, -0.1836, 0.5251 },
    skel_r_finger41 = { 0.0204, -0.0807, -0.3238, 0.9425, 0.0301, -0.0776, -0.4362, 0.896, 0.0204, -0.0807, -0.3238, 0.9425, 0.0514, -0.0654, -0.6791, 0.7293, 0.0175, -0.0813, -0.2907, 0.9532 },
    skel_r_finger42 = { 0, 0, -0.3625, 0.932, 0, 0, -0.4734, 0.8809, 0, 0, -0.3625, 0.932, 0, 0, -0.7102, 0.704, 0, 0, -0.3297, 0.9441 },
    skel_r_finger43 = { 0, 0, -0.3207, 0.9472, 0, 0, -0.4337, 0.901, 0, 0, -0.3207, 0.9472, 0, 0, -0.6782, 0.7348, 0, 0, -0.2875, 0.9578 },
    skel_r_thigh = { 0.0205, -0.059, 0.031, 0.9976, 0.023, -0.0304, -0.0193, 0.9991, 0.0132, -0.063, 0.2032, 0.977, 0.025, -0.0415, -0.078, 0.9958, 0.0075, -0.0608, 0.3282, 0.9426 },
    skel_r_calf = { -0.0074, -0.0127, -0.2823, 0.9592, 0.0011, 0.0018, -0.0691, 0.9976, -0.0107, -0.0065, -0.3875, 0.9218, -0.0006, -0.005, -0.1381, 0.9904, -0.0195, -0.018, -0.6376, 0.7699 },
    skel_r_foot = { -0.0053, 0.0263, 0.2469, 0.9687, -0.0063, 0.0258, 0.23, 0.9728, 0.0138, 0.0343, 0.5483, 0.8355, -0.0023, 0.0278, 0.2972, 0.9544, 0.0098, 0.0329, 0.4888, 0.8717 },
    skel_l_clavicle = { -0.0803, -0.6922, -0.2938, 0.6543, -0.0597, -0.7486, -0.3095, 0.5833, -0.0824, -0.6462, -0.2975, 0.698, -0.0794, -0.735, -0.2905, 0.6075, -0.1262, -0.6644, -0.2568, 0.6905 },
    skel_l_upperarm = { -0.1702, -0.1529, 0.0658, 0.9713, 0.0037, -0.3454, 0.0057, 0.9384, -0.1227, 0.027, 0.0952, 0.9875, 0.0912, -0.4388, -0.079, 0.8905, -0.063, -0.4215, 0.0522, 0.9031 },
    skel_l_forearm = { -0.4215, -0.0573, 0.0427, 0.904, -0.1738, -0.0844, 0.0152, 0.981, -0.3868, -0.0163, 0.1384, 0.9116, -0.0044, -0.097, 0.1492, 0.984, -0.1405, -0.159, 0.1658, 0.9631 },
    skel_l_hand = { -0.0698, 0, 0, 0.9976, -0.0698, 0, 0, 0.9976, 0, 0, 0, 1, -0.0436, 0, 0, 0.999, 0, 0, 0, 1 },
    skel_l_finger00 = { -0.1289, -0.164, 0.268, 0.9406, -0.1252, -0.1668, 0.2472, 0.9463, -0.1289, -0.164, 0.268, 0.9406, -0.1221, -0.1691, 0.2293, 0.9507, -0.1299, -0.1632, 0.2739, 0.9389 },
    skel_l_finger01 = { 0, 0, -0.2102, 0.9777, 0, 0, -0.2636, 0.9646, 0, 0, -0.2102, 0.9777, 0, 0, -0.3087, 0.9511, 0, 0, -0.1948, 0.9808 },
    skel_l_finger02 = { 0, 0, -0.1203, 0.9927, 0, 0, -0.1746, 0.9846, 0, 0, -0.1203, 0.9927, 0, 0, -0.2208, 0.9753, 0, 0, -0.1046, 0.9945 },
    skel_l_finger10 = { -0.6424, -0.1553, -0.0116, 0.7504, -0.634, -0.1865, -0.0482, 0.7489, -0.6424, -0.1553, -0.0116, 0.7504, -0.6257, -0.2129, -0.0795, 0.7463, -0.6445, -0.1463, -0.0011, 0.7505 },
    skel_l_finger11 = { -0.0029, 0.025, -0.3329, 0.9426, -0.0059, 0.0244, -0.4453, 0.895, -0.0029, 0.025, -0.3329, 0.9426, -0.0084, 0.0237, -0.5364, 0.8436, -0.002, 0.025, -0.2998, 0.9537 },
    skel_l_finger12 = { 0, 0, -0.5052, 0.863, 0, 0, -0.6066, 0.795, 0, 0, -0.5052, 0.863, 0, 0, -0.6864, 0.7272, 0, 0, -0.4748, 0.8801 },
    skel_l_finger13 = { 0, 0, -0.2825, 0.9593, 0, 0, -0.3973, 0.9177, 0, 0, -0.2825, 0.9593, 0, 0, -0.4911, 0.8711, 0, 0, -0.2489, 0.9685 },
    skel_l_finger20 = { -0.669, -0.0895, -0.0757, 0.734, -0.6638, -0.1221, -0.1115, 0.7294, -0.669, -0.0895, -0.0757, 0.734, -0.6581, -0.1498, -0.1419, 0.7241, -0.6702, -0.0801, -0.0654, 0.735 },
    skel_l_finger21 = { 0, 0, -0.358, 0.9337, 0, 0, -0.4691, 0.8831, 0, 0, -0.358, 0.9337, 0, 0, -0.5589, 0.8292, 0, 0, -0.3252, 0.9456 },
    skel_l_finger22 = { 0.0003, -0.0011, -0.5084, 0.8611, 0.0004, -0.0011, -0.6095, 0.7928, 0.0003, -0.0011, -0.5084, 0.8611, 0.0005, -0.001, -0.689, 0.7247, 0.0003, -0.0011, -0.478, 0.8784 },
    skel_l_finger23 = { -0.0002, 0.0007, -0.3536, 0.9354, -0.0003, 0.0006, -0.465, 0.8853, -0.0002, 0.0007, -0.3536, 0.9354, -0.0004, 0.0006, -0.555, 0.8319, -0.0002, 0.0007, -0.3208, 0.9472 },
    skel_l_finger30 = { -0.739, -0.0737, -0.1591, 0.6505, -0.7345, -0.1097, -0.1907, 0.642, -0.739, -0.0737, -0.1591, 0.6505, -0.7293, -0.1404, -0.2174, 0.6334, -0.7399, -0.0634, -0.15, 0.6527 },
    skel_l_finger31 = { -0.0026, 0.0175, -0.301, 0.9535, -0.0047, 0.0171, -0.4149, 0.9097, -0.0026, 0.0175, -0.301, 0.9535, -0.0065, 0.0165, -0.5077, 0.8613, -0.002, 0.0176, -0.2675, 0.9634 },
    skel_l_finger32 = { 0.0002, -0.0009, -0.467, 0.8843, 0.0003, -0.0009, -0.5713, 0.8208, 0.0002, -0.0009, -0.467, 0.8843, 0.0004, -0.0008, -0.6539, 0.7565, 0.0002, -0.0009, -0.4359, 0.9 },
    skel_l_finger33 = { -0.0001, 0.0004, -0.3357, 0.942, -0.0002, 0.0004, -0.448, 0.8941, -0.0001, 0.0004, -0.3357, 0.942, -0.0002, 0.0004, -0.539, 0.8423, -0.0001, 0.0004, -0.3026, 0.9531 },
    skel_l_finger40 = { -0.8308, -0.0192, -0.1909, 0.5225, -0.8288, -0.0598, -0.2162, 0.5125, -0.8308, -0.0192, -0.1909, 0.5225, -0.8256, -0.0944, -0.2375, 0.503, -0.831, -0.0076, -0.1836, 0.5251 },
    skel_l_finger41 = { -0.0204, 0.0807, -0.3238, 0.9425, -0.0301, 0.0776, -0.4362, 0.896, -0.0204, 0.0807, -0.3238, 0.9425, -0.038, 0.074, -0.5275, 0.8455, -0.0175, 0.0813, -0.2907, 0.9532 },
    skel_l_finger42 = { 0, 0, -0.3625, 0.932, 0, 0, -0.4734, 0.8809, 0, 0, -0.3625, 0.932, 0, 0, -0.5628, 0.8266, 0, 0, -0.3297, 0.9441 },
    skel_l_finger43 = { 0, 0, -0.3207, 0.9472, 0, 0, -0.4337, 0.901, 0, 0, -0.3207, 0.9472, 0, 0, -0.5256, 0.8508, 0, 0, -0.2875, 0.9578 },
    skel_l_thigh = { -0.0245, 0.0511, -0.068, 0.9961, -0.0237, 0.0308, -0.0391, 0.9985, -0.0078, 0.0596, 0.3225, 0.9447, -0.0148, 0.048, 0.1728, 0.9837, 0.0052, 0.1019, 0.5644, 0.8192 },
    skel_l_calf = { 0.0014, -0.0025, -0.0576, 0.9983, -0.0007, -0.004, -0.02, 0.9998, 0.0052, -0.0037, -0.3683, 0.9297, 0.0047, 0.0079, -0.4863, 0.8738, 0.0103, -0.0468, -0.613, 0.7887 },
    skel_l_foot = { 0.0053, -0.0263, 0.2469, 0.9687, 0.0063, -0.0258, 0.23, 0.9728, -0.0138, -0.0343, 0.5483, 0.8355, 0.0023, -0.0278, 0.2972, 0.9544, -0.0098, -0.0329, 0.4888, 0.8717 },
}
-- The cape is one piece of cloth on his shoulders. Its lower part also hangs, a little, on two spare bones a side that
-- every one of the game's own movements carries at rest: one on the collarbone (near), one on the hand (far). While they
-- rest, the cape hangs as always. In a glide the script moves them out, and the cloth goes with them: the hem corner to
-- the wing tip along his arm, the scalloped hem to the rear edge. A fifth one on his chest (mid) rests in the air and
-- swings the middle of the hem while he walks; shoulders: how the collarbones and the chest are turned as seen from the
-- line between his shoulders. Numbers: the arm's bones, where each spare bone sits as
-- seen from his lower back, how far tip and rear edge travel (glide, dive, landing), and where the wrist is then.
-- (On foot all five move too: see "the cape on foot".)
local CAPE = {
    mid = { name = "ph_carriablechest", rest = { 0, 0, 0 }, turn = { 0, 0, 0, 1 } },
    shoulders = {
        l = { 0.09247, -0.99505, 0.03289, 0.0157 }, r = { -0.0343, -0.0142, -0.09109, 0.99515 }, m = { -0.21563, -0.67734, 0.20803, 0.67189 },
    },
    spine = {
        { "skel_spine_root", { 0, 0, 0 } },
        { "skel_spine0", { 0.00275, -0.01158, 0 } },
        { "skel_spine1", { 0.0594, 0, 0 } },
        { "skel_spine2", { 0.06224, 0, 0 } },
        { "skel_spine3", { 0.06776, 0, 0 } },
        { "skel_spine4", { 0.08058, 0, 0 } },
        { "skel_spine5", { 0.09919, 0, 0 } },
        { "skel_spine6", { 0.11101, 0, 0 } },
    },
    l = {
        arm = {
            { "skel_l_clavicle", { -0.03846, 0.06299, 0.02348 } },
            { "skel_l_upperarm", { 0.16611, 0, 0 } },
            { "skel_l_forearm", { 0.29952, 0, 0 } },
            { "skel_l_hand", { 0.25879, 0, 0 } },
        },
        near = { name = "ph_l_carriableshoulder", rest = { 0, 0, 0 }, turn = { 0, 0, 0, 1 }, from = { 0.40078, -0.01345, 0.02348 }, facing = { 0.05365, -0.72433, -0.08592, 0.68197 } },
        far = { name = "xh_l_hand00", rest = { 0, 0, 0 }, turn = { 0, 0, 0, 1 }, from = { 0.05968, 0.1582, 0.56298 }, facing = { -0.3071, -0.86938, 0.09911, 0.37422 } },
        tip = { { -1.35, -0.157, 1.318 }, { -0.61, -0.077, 0.238 }, { -1.17, 0.343, 2.058 } },
        rear = { { -0.34, -0.02, -0.64 }, { -0.26, 0, -0.34 }, { -0.4, 0.1, -0.9 } },
        wrist = { { -0.72, -0.096, 0.254 }, { -0.492, -0.151, -0.075 }, { -0.711, -0.072, 0.587 } },
    },
    r = {
        arm = {
            { "skel_r_clavicle", { -0.03846, 0.06299, -0.02348 } },
            { "skel_r_upperarm", { 0.16611, 0, 0 } },
            { "skel_r_forearm", { 0.29952, 0, 0 } },
            { "skel_r_hand", { 0.25879, 0, 0 } },
        },
        near = { name = "ph_r_carriableshoulder", rest = { 0, 0, 0 }, turn = { 0, 0, 0, 1 }, from = { 0.40078, -0.01345, -0.02348 }, facing = { -0.05365, 0.72433, -0.08592, 0.68197 } },
        far = { name = "xh_r_hand00", rest = { 0, 0, 0 }, turn = { 0, 0, 0, 1 }, from = { 0.05968, 0.1582, -0.56298 }, facing = { 0.3071, 0.86938, 0.09911, 0.37422 } },
        tip = { { 1.35, -0.157, 1.318 }, { 0.61, -0.077, 0.238 }, { 1.17, 0.343, 2.058 } },
        rear = { { 0.34, -0.02, -0.64 }, { 0.26, 0, -0.34 }, { 0.4, 0.1, -0.9 } },
        wrist = { { 0.72, -0.096, 0.254 }, { 0.492, -0.151, -0.075 }, { 0.711, -0.072, 0.587 } },
    },
}
-- The flapping: two waves that run through the open cloth from the front edge back to the hem, a slow deep one and a quick
-- one at the hem. For each: how the two bones of the left side have to move and turn (near: x, y, z, turn x, y, z; then
-- far), first for the sine and then for the cosine of the wave. The right side is the mirror image.
local RIPPLE = {
    {
        { 0.001, 0.291, 0.013, -0.547, 0.001, 0, -0.01, -10.894, -0.17, 0.011, -0.001, 0.071 },
        { -0.009, -2.329, -0.046, 1.653, -0.005, -0.29, 0.084, 8.596, 0.632, 0.829, 0.003, 0.056 },
    },
    {
        { -0.006, -0.354, -0.028, 1.042, -0.003, -0.167, 0.064, 8.317, 0.373, 0.343, 0.002, -0.079 },
        { 0.003, 1.166, 0.024, -0.803, 0.002, 0.044, -0.026, -4.313, -0.322, -0.509, -0.002, 0.083 },
    },
}
-- a: how much of the throw is seen in the air (0..1), w: the weight it is sent with on foot. The rest is in the batarang part
local bat = { ok = BLADE.ON, guard = vise.storage.get("blade"), hits = vise.storage.get("blade_hit"), a = 0.0, w = 0.0, rest = 0.0, count = 0, hand = { 0.0, 0.0, 0.0 }, age = 9.0, was = false,
    rows = {}, keep = {}, opt = { weight = 0.0, ttl_ms = 400 }, shown = 0 }
if bat.guard == "testing" then bat.guard = "off"; vise.storage.set("blade", "off") end
if bat.hits == "testing" then bat.hits = "off"; vise.storage.set("blade_hit", "off"); log("batarang: the game closed at the first hit last time, so it only bounces off people now") end
if bat.guard == "off" then bat.ok = false; log("batarang: off, the game closed when its model came for the first time") end
local BARE = 0.10                        -- below this weight (3 % of the pose) nobody sees it: there the cape changes hands
local NEAR, FAR, MID = 0.34, 0.085, 0.12    -- the share of the cloth that hangs on each

local pose = {
    weight = 0.0, on = false, wait = 0.0, time = 0.0, steep = 0.0, open = 0.0,
    pitch = at(POSE_PITCH), bank = at(0.0), dive = at(0.0), flare = at(0.0), line = at(0.0), tuck = at(0.0), look = at(0.0),
    tip = { l = at(0.0), r = at(0.0) }, tail = { l = at(0.0), r = at(0.0) }, sweep = at(0.0),
    legs = at(0.0), trail = at(0.0), fall = at(0.0), hurry = nil, air = at(0.0), wave = 0.0, flick = 0.0, bank_was = 0.0, arm = 0.0, cape_rows = false,
}
local pose_show = false                  -- the pose on the ground, to look at
pose.sw = { fight = true, glide = true, grapple = true, batarang = true, wind_glide = 1.0, wind_dive = 1.0, hook = 1.0 }      -- what the menu can switch off
local pose_dead = nil                    -- why the pose can't be used
local pose_rows, pose_set = {}, {}
for name in pairs(POSE) do pose_rows[name] = { rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }; pose_set[name] = pose_rows[name] end
local cape_rows = {}
for _, side in ipairs({ "l", "r" }) do
    for _, k in ipairs({ "near", "far" }) do
        local b = CAPE[side][k]
        cape_rows[b.name] = { pos = { x = b.rest[1], y = b.rest[2], z = b.rest[3] }, rot = { x = b.turn[1], y = b.turn[2], z = b.turn[3], w = b.turn[4] } }
    end
end
cape_rows[CAPE.mid.name] = { pos = { x = 0.0, y = 0.0, z = 0.0 }, rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }
-- The cape on foot: how far the hem is moved on the left, in the middle and on the right (metres; x right, y forward, z up).
-- phase: where he is in his stride (0 = left foot furthest ahead), odd and even: how deep the two waves of folds are now
local foot = {
    ok = CAPE_WALK > 0.0, gain = 0.0, time = 0.0, phase = 0.0, vx = 0.0, vy = 0.0, ax = 0.0, ay = 0.0, turn = 0.0, was = nil, bones = nil, look = 0.0, busy = false, told = 0.0,
    pace = 0.0, odd = 0.0, even = 0.0, fold = at(0.0), hands = 0.0, up = at(0.0), down = 0.0, apart = nil, apart_v = 0.0, slow = 0.0, free = 1.0, loose = 0.0, drift = 0.0,
    l = { x = at(0.0), y = at(0.0), push = 0.0, out = { 0.0, 0.0, 0.0 } }, m = { x = at(0.0), y = at(0.0), push = 0.0, out = { 0.0, 0.0, 0.0 } }, r = { x = at(0.0), y = at(0.0), push = 0.0, out = { 0.0, 0.0, 0.0 } },
    rows = {}, opt = { weight = 1.0, ttl_ms = 400 },
}
local cape_ok = CAPE_OPENS               -- false only on a character that doesn't have these bones at all
local cape_looked, cape_time = false, 0.0
local pose_opt = { weight = 0.0, ttl_ms = 400 }      -- runs out by itself if this script ever stops

local function quat_mul(ax, ay, az, aw, bx, by, bz, bw)
    return aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
        aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz
end
local function quat_turn(qx, qy, qz, qw, x, y, z)            -- a vector turned by a quaternion
    local tx, ty, tz = 2.0 * (qy * z - qz * y), 2.0 * (qz * x - qx * z), 2.0 * (qx * y - qy * x)
    return x + qw * tx + qy * tz - qz * ty, y + qw * ty + qz * tx - qx * tz, z + qw * tz + qx * ty - qy * tx
end

-- a small extra turn of one bone about its own axes (degrees)
local function flex(name, dx, dy, dz)
    local r = pose_rows[name].rot
    local h = math.pi / 360
    if dx ~= 0.0 then r.x, r.y, r.z, r.w = quat_mul(r.x, r.y, r.z, r.w, math.sin(dx * h), 0.0, 0.0, math.cos(dx * h)) end
    if dy ~= 0.0 then r.x, r.y, r.z, r.w = quat_mul(r.x, r.y, r.z, r.w, 0.0, math.sin(dy * h), 0.0, math.cos(dy * h)) end
    if dz ~= 0.0 then r.x, r.y, r.z, r.w = quat_mul(r.x, r.y, r.z, r.w, 0.0, 0.0, math.sin(dz * h), math.cos(dz * h)) end
end

local function pose_clear(ped)
    if pose.on and ped then pcall(vise.anim.pose.clear, ped) end
    pose.on, pose.weight, pose.open, pose_show = false, 0.0, 0.0, false
    foot.gain, foot.was, foot.arm, foot.legs, bat.alone = 0.0, nil, nil, nil, nil
    if pose.nel then pose.nel.done() end
    for name in pairs(bat.rows) do foot.rows[name] = nil end
end

-- one bone further down a chain: s = { qx, qy, qz, qw, px, py, pz }
local function down_chain(s, name, t, r)
    local x, y, z = quat_turn(s[1], s[2], s[3], s[4], t[1], t[2], t[3])
    s[5], s[6], s[7] = s[5] + x, s[6] + y, s[7] + z
    r = r or pose_rows[name].rot
    s[1], s[2], s[3], s[4] = quat_mul(s[1], s[2], s[3], s[4], r.x, r.y, r.z, r.w)
end
local function mix(k, d, f)              -- glide, dive, landing
    local a, b, c = k[1], k[2], k[3]
    return lerp(lerp(a[1], b[1], d), c[1], f), lerp(lerp(a[2], b[2], d), c[2], f), lerp(lerp(a[3], b[3], d), c[3], f)
end
-- ===== the moves out of the file =====
-- A move is a recorded animation: for every bone its turn, 60 times a second. Here it is mixed with what he was doing before
-- and does afterwards, and a little of it stays alive: he turns to where he throws, and the fingers let go with the blade.
do
    local fine, m = pcall(require, "batman_moves")
    bat.moves = fine and type(m) == "table" and m.map and m or nil
    if not bat.moves then log("moves: " .. string.sub(tostring(m), 1, 150)) end
end
bat.clips, bat.turns, bat.from, bat.names = {}, {}, {}, { foot = {}, legs = {}, air = {} }
bat.kind, bat.grip, bat.t0 = "throw_", 0.0, 0.0
-- a turn between two others; k above 1 goes on past the second one
local function between(ax, ay, az, aw, bx, by, bz, bw, k)
    local d = ax * bx + ay * by + az * bz + aw * bw
    local g = 1.0
    if d < 0.0 then d, g = -d, -1.0 end
    local u, v = 1.0 - k, k * g
    if d < 0.9995 or k > 1.0 and d < 0.99999 then
        local a = math.acos(math.min(1.0, d))
        local s = 1.0 / math.sin(a)
        u, v = math.sin((1.0 - k) * a) * s, math.sin(k * a) * s * g
    end
    local x, y, z, w = ax * u + bx * v, ay * u + by * v, az * u + bz * v, aw * u + bw * v
    local n = 1.0 / math.sqrt(x * x + y * y + z * z + w * w)
    return x * n, y * n, z * n, w * n
end
if bat.moves then
    local M = bat.moves
    local fine, why = pcall(function()
        for _, n in ipairs({ "throw_stand", "throw_move", "throw_air" }) do bat.clips[n] = M.open(M.map[n].clip) end
        for name in pairs(POSE) do
            local stand, walk, air = bat.clips.throw_stand.bones[name], bat.clips.throw_move.bones[name], bat.clips.throw_air.bones[name]
            local finger = string.find(name, "skel_r_finger", 1, true) ~= nil
            if walk or finger then table.insert(bat.names.foot, name) elseif stand then table.insert(bat.names.legs, name) end
            if air or finger then table.insert(bat.names.air, name) end
            if (walk or stand or air or finger) and not M.idle[name] then error("no idle for " .. name) end
            if walk or stand or air or finger then
                bat.rows[name] = { rot = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }
                bat.keep[name] = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 }
                bat.turns[name], bat.from[name] = { 0.0, 0.0, 0.0, 1.0 }, { 0.0, 0.0, 0.0, 1.0 }
            end
        end
    end)
    if not fine then bat.moves = nil; log("moves: the file can't be used, " .. string.sub(tostring(why), 1, 150)) end
end
bat.spine = { "skel_spine1", "skel_spine2", "skel_spine3", "skel_spine4", "skel_spine5" }
-- the throw at this moment, bone by bone. rows: where the turns are written, air: he is flying. In the air the arm comes out
-- of the pose and goes back into it (by bat.a); on foot it is the whole turn, and bat.w says how much of it is seen
local function throw_arm(rows, air)
    local M, t = bat.moves, bat.time
    if not M or not t then return end
    local stand, walk = bat.clips[bat.kind .. "stand"], bat.clips[bat.kind .. "move"]
    local clip = air and bat.clips[bat.kind .. "air"] or stand
    local idle = M.idle
    local grip = smooth((t - (bat.grip or 0.0)) / 0.06)                                                              -- the hand closes on the blade
    local open = smooth((t - bat.release) / 0.05)                                              -- and lets it go
    for _, name in ipairs(air and bat.names.air or bat.names.foot) do
        local i, x, y, z, w = idle[name], nil, nil, nil, nil
        if clip.bones[name] then
            x, y, z, w = M.turn(clip, name, t)
            if not air and bat.walk > 0.0 then
                local a, b, c, d = M.turn(walk, name, t)
                x, y, z, w = between(x, y, z, w, a, b, c, d, bat.walk)
            end
        else                                                                                   -- a finger: closed, then open
            local p = POSE[name]
            x, y, z, w = between(i[1], i[2], i[3], i[4], p[13], p[14], p[15], p[16], grip)
            x, y, z, w = between(x, y, z, w, p[1], p[2], p[3], p[4], open)
        end
        if bat.into < 1.0 then
            local f = bat.again and bat.from[name] or i
            if not air or bat.again then x, y, z, w = between(f[1], f[2], f[3], f[4], x, y, z, w, bat.into) end
        end
        if not air then x, y, z, w = between(i[1], i[2], i[3], i[4], x, y, z, w, bat.back) end
        local l = bat.turns[name]
        l[1], l[2], l[3], l[4] = x, y, z, w
        local r = rows[name].rot
        if air then
            local k = bat.keep[name]
            k.x, k.y, k.z, k.w = r.x, r.y, r.z, r.w
            x, y, z, w = between(r.x, r.y, r.z, r.w, x, y, z, w, bat.a)
        end
        r.x, r.y, r.z, r.w = x, y, z, w
    end
    if air then
        -- his chest goes with it: it winds up and turns past
        local turn = 11.0 * math.sin(clamp(t / 0.20, 0.0, 1.0) * math.pi) - 9.0 * math.sin(clamp((t - 0.17) / 0.36, 0.0, 1.0) * math.pi)
        if turn ~= 0.0 then
            for _, name in ipairs({ "skel_spine3", "skel_spine5" }) do
                local r = rows[name].rot
                local a = math.rad(turn) * 0.25
                r.x, r.y, r.z, r.w = quat_mul(r.x, r.y, r.z, r.w, math.sin(a), 0.0, 0.0, math.cos(a))
            end
        end
        return
    end
    -- hips and legs: only while he stands. If he walks off in the middle of it they are given back to him
    if bat.walk < 1.0 then
        for _, name in ipairs(bat.names.legs) do
            local i = idle[name]
            local x, y, z, w = M.turn(stand, name, t)
            local f = bat.again and bat.from[name] or i
            if bat.into < 1.0 then x, y, z, w = between(f[1], f[2], f[3], f[4], x, y, z, w, bat.into) end
            x, y, z, w = between(i[1], i[2], i[3], i[4], x, y, z, w, bat.back * (1.0 - bat.walk))
            local l, r = bat.turns[name], rows[name].rot
            l[1], l[2], l[3], l[4] = x, y, z, w
            r.x, r.y, r.z, r.w = x, y, z, w
        end
    end
    -- towards the target: a little in every bone of his back
    local k = smooth(t / 0.14) * bat.back
    local yaw, up = math.rad(bat.yaw) * k * 0.1, -math.rad(bat.up) * k * 0.1
    local sx, cx, sz, cz = math.sin(yaw), math.cos(yaw), math.sin(up), math.cos(up)
    for _, name in ipairs(bat.spine) do
        local r = rows[name].rot
        local x, y, z, w = quat_mul(r.x, r.y, r.z, r.w, sx, 0.0, 0.0, cx)
        r.x, r.y, r.z, r.w = quat_mul(x, y, z, w, 0.0, 0.0, sz, cz)
    end
end
bat.free = table.create(7, 0.0)

-- puts a spare bone where the cloth needs it: his lower back's own turn, turned a little more by (ax, ay, az) about the
-- middle of the hanging cape, and moved by (x, y, z). part: 0 = at rest, 1 = all the way
CAPE.middle = { 0.0, -0.25, -0.25 }
local function hang(b, back, joint, x, y, z, part, ax, ay, az, rest_x, rest_y, rest_z, rest_1, rest_2, rest_3)
    local px, py, pz = quat_turn(back[1], back[2], back[3], back[4], b.from[1], b.from[2], b.from[3])
    px, py, pz = px + back[5], py + back[6], pz + back[7]
    local tx, ty, tz, tw = 0.0, 0.0, 0.0, 1.0
    local angle = math.sqrt(ax * ax + ay * ay + az * az)
    if angle > 1e-5 then
        local k = math.sin(angle * 0.5) / angle
        tx, ty, tz, tw = ax * k, ay * k, az * k, math.cos(angle * 0.5)
        px, py, pz = quat_turn(tx, ty, tz, tw, px - CAPE.middle[1], py - CAPE.middle[2], pz - CAPE.middle[3])
        px, py, pz = px + CAPE.middle[1], py + CAPE.middle[2], pz + CAPE.middle[3]
    end
    px, py, pz = px + x - joint[5], py + y - joint[6], pz + z - joint[7]
    local cx, cy, cz, cw = -joint[1], -joint[2], -joint[3], joint[4]
    px, py, pz = quat_turn(cx, cy, cz, cw, px, py, pz)
    local qx, qy, qz, qw = quat_mul(back[1], back[2], back[3], back[4], b.facing[1], b.facing[2], b.facing[3], b.facing[4])
    qx, qy, qz, qw = quat_mul(tx, ty, tz, tw, qx, qy, qz, qw)
    qx, qy, qz, qw = quat_mul(cx, cy, cz, cw, qx, qy, qz, qw)
    local row, r, t = cape_rows[b.name], b.rest, b.turn
    if qx * t[1] + qy * t[2] + qz * t[3] + qw * t[4] < 0 then qx, qy, qz, qw = -qx, -qy, -qz, -qw end
    -- (rest_x..: what is left of the swing of his steps, rest_1..: and of its folds)
    row.pos.x, row.pos.y, row.pos.z = lerp(r[1], px, part) + rest_x, lerp(r[2], py, part) + rest_y, lerp(r[3], pz, part) + rest_z
    qx, qy, qz, qw = lerp(t[1], qx, part), lerp(t[2], qy, part), lerp(t[3], qz, part), lerp(t[4], qw, part)
    local n = 1.0 / math.sqrt(qx * qx + qy * qy + qz * qz + qw * qw)
    row.rot.x, row.rot.y, row.rot.z, row.rot.w = qx * n, qy * n, qz * n, qw * n
    if rest_1 then foot.turned(row.rot, rest_1, rest_2, rest_3) end
end
-- a turn (its axis, as long as the angle) on top of another one
function foot.turned(rot, x, y, z)
    local angle = math.sqrt(x * x + y * y + z * z)
    if angle < 1e-6 then return end
    local k = math.sin(math.min(angle, 2.9) * 0.5) / angle
    rot.x, rot.y, rot.z, rot.w = quat_mul(x * k, y * k, z * k, math.cos(math.min(angle, 2.9) * 0.5), rot.x, rot.y, rot.z, rot.w)
end

-- The flapping of one side, as 12 numbers (see RIPPLE). It goes on from the frame before, so a change of speed never makes
-- the cloth jump: only how fast the two waves run on and how deep they are changes.
local SIDES = { "l", "r" }
local ripple = { l = table.create(12, 0.0), r = table.create(12, 0.0) }
local function flap(side, deep, quick)
    local out = ripple[side]
    local lag = side == "l" and 0.0 or 1.1 + 0.5 * math.sin(pose.time * 0.31)            -- the two sides are never quite together
    local a, b = pose.wave - lag, pose.flick - lag * 1.8
    local as, ac, bs, bc = deep * math.sin(a), deep * math.cos(a), quick * math.sin(b), quick * math.cos(b)
    local w, q = RIPPLE[1], RIPPLE[2]
    for i = 1, 12 do out[i] = as * w[1][i] + ac * w[2][i] + bs * q[1][i] + bc * q[2][i] end
    if side == "r" then
        out[1], out[5], out[6], out[7], out[11], out[12] = -out[1], -out[5], -out[6], -out[7], -out[11], -out[12]
    end
    return out
end

-- The cape for this frame. open: 0 = hangs, 1 = spread. share: how strongly the whole pose is applied (the rest is the
-- game's own movement, in which these bones are always at rest).
-- What is left of the swing of his steps when the pose takes over: as seen from the bone (s) it hangs on, which is itself
-- still on its way from how he walked into the pose
local function left_over(i, s, share)
    if foot.gain <= 0.0 then return 0.0, 0.0, 0.0 end
    local b = foot.five[i]
    local q = b.q
    local g = q[1] * s[1] + q[2] * s[2] + q[3] * s[3] + q[4] * s[4] < 0 and -1.0 or 1.0
    local x, y, z, w = lerp(q[1], s[1] * g, share), lerp(q[2], s[2] * g, share), lerp(q[3], s[3] * g, share), lerp(q[4], s[4] * g, share)
    local n = 1.0 / math.sqrt(x * x + y * y + z * z + w * w)
    x, y, z, w = -x * n, -y * n, -z * n, w * n
    local px, py, pz, r1, r2, r3 = foot.strong(b, 1.0 / math.max(share, 0.02))
    px, py, pz = quat_turn(x, y, z, w, px, py, pz)
    return px, py, pz, quat_turn(x, y, z, w, r1, r2, r3)
end
local chest, body, arm, joint = table.create(7, 0.0), table.create(7, 0.0), table.create(7, 0.0), table.create(7, 0.0)     -- used again every frame
local function same(to, from) for i = 1, 7 do to[i] = from[i] end end
local function cape_step(open, share, d, f, speed, trail, fall, dt)
    for i = 1, 7 do chest[i] = i == 4 and 1.0 or 0.0 end
    for i, c in ipairs(CAPE.spine) do
        down_chain(chest, c[1], c[2])
        if i == 2 then same(body, chest) end                 -- the lower back: the cape's own bone
    end
    local spread = smooth(open)
    if pose.opening and open > 0.55 and open < 1.0 then spread = spread + 0.06 * math.sin((open - 0.55) / 0.45 * math.pi) end     -- snaps taut
    local part = math.min(1.0, math.min(1.0, math.max(open * 4.0, trail * 2.0)) / math.max(share, 0.05))
    local t = pose.time
    -- the wind: his air speed sets how fast the cloth flaps and how deep. Gusts make it uneven, or it would look like a loop
    local air = follow(pose.air, speed, 5.0, dt)
    local rate = CAPE_FLAP_RATE * (0.9 + 0.105 * clamp(air, 0.0, 34.0)) * (1.0 - 0.25 * f)
    pose.wave = (pose.wave + 2 * math.pi * rate * dt) % (2 * math.pi)
    pose.flick = (pose.flick + 2 * math.pi * rate * 2.17 * dt) % (2 * math.pi)
    local fast = clamp(air / 17.0, 0.0, 1.9)
    local gust = 1.0 + 0.22 * math.sin(t * 1.27) + 0.16 * math.sin(t * 2.93 + 1.0)
    local free = spread + (0.38 + 0.26 * fall) * trail * (1.0 - spread)      -- closed it only streams behind him, and flutters less
    local deep = CAPE_FLAP * free * gust * (0.11 + 0.20 * math.min(fast, 1.2)) * (1.0 - 0.30 * d)
    local quick = CAPE_FLAP * free * (2.0 - gust) * (0.025 + 0.09 * fast)
    for _, side in ipairs(SIDES) do
        local c = CAPE[side]
        local s = side == "l" and -1.0 or 1.0                -- which way is out
        same(arm, chest)
        for i, a in ipairs(c.arm) do
            down_chain(arm, a[1], a[2])
            if i == 1 then same(joint, arm) end      -- the collarbone
        end
        local phase = side == "l" and 0.0 or 1.3
        -- the tip: its place for this mix of poses, and from there it goes with his hand
        local tx, ty, tz = mix(c.tip, d, f)
        local wx, wy, wz = mix(c.wrist, d, f)
        local hx, hy, hz = arm[5], arm[6], arm[7]
        if side == "r" and bat.a > 0.0 then                  -- the arm that throws lets go of the wing: that one stays where it was
            same(bat.free, chest)
            for _, a in ipairs(c.arm) do down_chain(bat.free, a[1], a[2], bat.keep[a[1]]) end
            hx, hy, hz = bat.free[5], bat.free[6], bat.free[7]
        end
        tx, ty, tz = tx + (hx - wx) * CAPE_ARMS, ty + (hy - wy) * CAPE_ARMS, tz + (hz - wz) * CAPE_ARMS
        local bend = pose.tip[side].x * CAPE_FLEX + (0.42 * deep * math.sin(pose.wave - phase + 1.2) + 0.20 * quick * math.sin(pose.flick - phase * 2.0)) * (1.0 - 0.5 * f)
        tx, ty = tx - s * math.abs(bend) * 0.25, ty - bend   -- up is towards his back
        tz = tz - pose.sweep.x
        -- the rear edge
        local rx, ry, rz = mix(c.rear, d, f)
        ry = ry - pose.tail[side].x * CAPE_FLEX
        local near, far = CAPE_SPAN * spread / NEAR, CAPE_SPAN * spread * (0.35 + 0.65 * spread) / FAR
        -- closed, on the line or thrown: it streams out behind him
        local loose = trail * (1.0 - spread) * CAPE_FLEX
        local r = flap(side, deep, quick)
        local ox, oy, oz, o1, o2, o3 = left_over(side == "l" and 1 or 2, joint, share)
        hang(c.near, body, joint, tx * near + s * loose * 0.05 / NEAR + r[1], ty * near - loose * 0.14 / NEAR + r[2], tz * near + r[3], part, r[4], r[5], r[6], ox, oy, oz, o1, o2, o3)
        ox, oy, oz, o1, o2, o3 = left_over(side == "l" and 3 or 4, arm, share)
        hang(c.far, body, arm, rx * far + r[7], ry * far - loose * 0.24 / FAR + r[8], rz * far - loose * 0.05 / FAR + r[9], part, r[10], r[11], r[12], ox, oy, oz, o1, o2, o3)
    end
    local row = cape_rows[CAPE.mid.name]
    local o1, o2, o3
    row.pos.x, row.pos.y, row.pos.z, o1, o2, o3 = left_over(5, chest, share)
    row.rot.x, row.rot.y, row.rot.z, row.rot.w = 0.0, 0.0, 0.0, 1.0
    if o1 then foot.turned(row.rot, o1, o2, o3) end
end

-- Only for the log, once: did the cape's bones go where they were sent? Nothing is ever switched off because of it.
local function bone_at(ped, name)
    local i = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat(name))
    if not i or i < 0 then return nil end
    return game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
end
local function cape_look(ped, dt)
    if cape_looked then return end
    cape_time = cape_time + dt
    if cape_time < 0.4 then return end
    cape_looked = true
    for _, side in ipairs({ "l", "r" }) do
        for i, k in ipairs({ "near", "far" }) do
            local b = CAPE[side][k]
            local ax, ay, az = bone_at(ped, CAPE[side].arm[i == 1 and 1 or 4][1])
            local x, y, z = bone_at(ped, b.name)
            local p = cape_rows[b.name].pos
            if ax and x then
                log(string.format("cape bone %s: %.2f m out, sent %.2f m out", b.name,
                    math.sqrt((x - ax) ^ 2 + (y - ay) ^ 2 + (z - az) ^ 2), math.sqrt(p.x * p.x + p.y * p.y + p.z * p.z)))
            else
                log("cape bone " .. b.name .. ": not found on this character")
            end
        end
    end
end

-- ===== the cape on foot =====
-- Two things on top of each other. The whole cloth hangs on three handles (left and right shoulder, chest) and each is a
-- heavy pendulum: it stays behind when he sets off, swings on when he stops, trails when he runs, is carried round in a turn,
-- and his legs push it with every step. And the folds: every leg that goes back starts a wave behind it, and that runs down
-- and out to its corner, so that parts of the hem always move against each other and it gathers and opens. For them all five
-- bones move and turn. All of it comes from how he really moves, so it always fits his pace. Nothing here makes a sound.
foot.names = { "skel_l_upperarm", "skel_r_upperarm", "skel_spine1", "skel_l_foot", "skel_r_foot", "skel_l_hand", "skel_l_finger10", "skel_l_finger40", "skel_r_hand", "skel_r_finger10", "skel_r_finger40" }
-- The folds as numbers: how each bone has to move (metres) and turn (radians) for them: shoulder x, y, z, turn x, y, z; hand the
-- same; chest. This is the left side, the right one is the mirror image. odd: left and right against each other, once a stride
-- (for the cosine and the sine of the wave); even: both alike, once a step (cosine, sine), then the standing folds beside his
-- legs, and the hem bent up behind him. For the chest odd means x, turn y, turn z and even y, z, turn x.
foot.FOLDS = {
    odd = {
        { -0.269, -0.014, -0.002, -0.093, 0.042, 0.153, -0.007, 0.482, 0.002, -0.005, 0.033, -0.066, 0.096, -0.003, -0.705 },
        { -0.026, 0.313, -0.004, 0.085, -0.006, -0.07, 0.605, -0.076, 0.009, 0.166, -0.032, -0.146, -0.062, 0.041, 0.589 },
    },
    even = {
        { 0.248, 0.16, 0.003, 0.054, -0.016, -0.045, 0.288, -0.145, 0.009, 0.032, -0.033, -0.069, -0.505, -0.02, -0.321 },
        { 0.182, -0.151, 0.007, -0.002, -0.015, -0.018, -0.543, -0.528, 0.009, -0.102, 0.006, 0.064, 0.268, -0.04, -0.639 },
        { 0.227, -0.094, 0.027, 0.001, 0.002, 0.051, 0.252, 1.056, -0.004, 0.024, -0.007, -0.043, -0.776, 0.129, -0.007 },
        { 0, 0.026, 0.026, -0.091, -0.009, 0.015, -0.006, 0.098, 0.028, -0.18, -0.015, 0.033, 0.047, -0.019, -0.56 },
    },
}
-- The five bones: how the bone each one hangs on is turned and where it is (hands: usually), and the point in the cloth it turns
-- about; all as seen from the middle between his shoulders. far: how far out it goes without getting stiff (its own metres). p, r: where it is moved and how it is turned now, pv, rv: how fast
foot.five = {
    { name = CAPE.l.near.name, q = table.clone(CAPE.shoulders.l), usual = CAPE.shoulders.l, far = 1.05, at = { -0.0234, 0.036, -0.0063 }, mid = { -0.375, -0.29, -0.92 } },
    { name = CAPE.r.near.name, q = table.clone(CAPE.shoulders.r), usual = CAPE.shoulders.r, far = 1.05, at = { 0.0234, 0.036, -0.0063 }, mid = { 0.375, -0.29, -0.92 } },
    { name = CAPE.l.far.name, q = { 0.0, 0.0, 0.0, 1.0 }, far = 1.6, at = { -0.2479, 0.1545, -0.3153 }, mid = { -0.265, -0.34, -0.945 }, usual = { 0.65387, 0.6207, 0.26442, 0.34245 }, palm = { 0.01219, -0.04189, -0.02509, 0.99873 }, hand = { 0.0, 0.0, 0.0 } },
    { name = CAPE.r.far.name, q = { 0.0, 0.0, 0.0, 1.0 }, far = 1.6, at = { 0.2315, 0.1838, -0.3052 }, mid = { 0.265, -0.34, -0.945 }, usual = { 0.17836, 0.35643, 0.73275, 0.55156 }, palm = { -0.01219, 0.04189, -0.02509, 0.99873 }, hand = { 0.0, 0.0, 0.0 } },
    { name = CAPE.mid.name, q = table.clone(CAPE.shoulders.m), usual = CAPE.shoulders.m, far = 3.0, at = { 0.0, 0.0055, 0.0606 }, mid = { 0.0, -0.37, -0.95 } },
}
for _, b in ipairs(foot.five) do b.was, b.p, b.r, b.pv, b.rv = table.clone(b.at), { 0.0, 0.0, 0.0 }, { 0.0, 0.0, 0.0 }, { 0.0, 0.0, 0.0 }, { 0.0, 0.0, 0.0 } end
foot.u, foot.o, foot.e = table.create(30, 0.0), table.create(15, 0.0), table.create(15, 0.0)
-- the folds of this moment, as six numbers for each of the five bones
function foot.folds(c1, s1, c2, s2, still, bend)
    local O, E, o, e, u = foot.FOLDS.odd, foot.FOLDS.even, foot.o, foot.e, foot.u
    local a, b, c, d, f, g = O[1], O[2], E[1], E[2], E[3], E[4]
    for i = 1, 15 do o[i], e[i] = a[i] * c1 + b[i] * s1, c[i] * c2 + d[i] * s2 + f[i] * still + g[i] * bend end
    for i = 1, 6 do
        local m = (i == 1 or i >= 5) and -1.0 or 1.0                                          -- the mirror image
        u[i], u[i + 6], u[i + 12], u[i + 18] = e[i] + o[i], m * (e[i] - o[i]), e[i + 6] + o[i + 6], m * (e[i + 6] - o[i + 6])
    end
    u[25], u[26], u[27], u[28], u[29], u[30] = o[13], e[13], e[14], e[15], o[14], o[15]
end
-- how a hand is turned and where it is, from its wrist and two knuckles (x, y, z of each, as seen from between his shoulders)
function foot.palm(b, h1, h2, h3, a1, a2, a3, c1, c2, c3)
    local x, y, z = a1 - c1, a2 - c2, a3 - c3
    local n = math.sqrt(x * x + y * y + z * z)
    if n < 0.02 or n > 0.09 then return false end
    x, y, z = x / n, y / n, z / n
    local u, v, w = (a1 + c1) * 0.5 - h1, (a2 + c2) * 0.5 - h2, (a3 + c3) * 0.5 - h3
    local k = u * x + v * y + w * z
    u, v, w = u - k * x, v - k * y, w - k * z
    n = math.sqrt(u * u + v * v + w * w)
    if n < 0.008 or n > 0.05 then return false end
    u, v, w = u / n, v / n, w / n
    local p, q, r = v * z - w * y, w * x - u * z, u * y - v * x
    -- three directions -> one turn
    local t, qx, qy, qz, qw = u + y + r, nil, nil, nil, nil
    if t > 0.0 then
        local s = math.sqrt(t + 1.0) * 2.0
        qx, qy, qz, qw = (z - q) / s, (p - w) / s, (v - x) / s, 0.25 * s
    elseif u > y and u > r then
        local s = math.sqrt(math.max(1e-9, 1.0 + u - y - r)) * 2.0
        qx, qy, qz, qw = 0.25 * s, (x + v) / s, (p + w) / s, (z - q) / s
    elseif y > r then
        local s = math.sqrt(math.max(1e-9, 1.0 + y - u - r)) * 2.0
        qx, qy, qz, qw = (x + v) / s, 0.25 * s, (q + z) / s, (p - w) / s
    else
        local s = math.sqrt(math.max(1e-9, 1.0 + r - u - y)) * 2.0
        qx, qy, qz, qw = (p + w) / s, (q + z) / s, 0.25 * s, (v - x) / s
    end
    b.q[1], b.q[2], b.q[3], b.q[4] = quat_mul(qx, qy, qz, qw, b.palm[1], b.palm[2], b.palm[3], b.palm[4])
    b.hand[1], b.hand[2], b.hand[3] = h1, h2, h3
    return true
end
-- Where his shoulders will be in this picture. What is read is the last one: in a throw he turns so fast that he is already further
-- round. In a fight they come from its pose as they are: mixed with what was read, the cape was flung up when it started (l.., r..: the shoulders, s..: his back)
foot.last, foot.spare, foot.link, foot.side = table.create(6, 0.0), table.create(6, 0.0), { x = 0.0, y = 0.0, z = 0.0, w = 1.0 }, table.create(7, 0.0)
-- his shoulders as the throw holds them, as seen from his back (x right, y ahead, z up). w: how much of it is seen, the rest is how he stands
function foot.back(into, w)
    if not foot.upper then foot.upper = {}; for _, name in ipairs(bat.names.foot) do foot.upper[name] = true end end
    local s, l = foot.side, foot.link
    for i = 1, 7 do s[i] = i == 4 and 1.0 or 0.0 end
    local function link(name)
        local i, row = bat.moves.idle[name] or POSE[name], bat.rows[name]
        l.x, l.y, l.z, l.w = i[1], i[2], i[3], i[4]
        if row and w > 0.0 and (foot.upper[name] or bat.walk < 1.0) then local q = row.rot; l.x, l.y, l.z, l.w = between(i[1], i[2], i[3], i[4], q.x, q.y, q.z, q.w, w) end
        return l
    end
    local x, y, z = 0.0, 0.0, 0.0
    for i, c in ipairs(CAPE.spine) do
        down_chain(s, c[1], c[2], link(c[1]))
        if i == 3 then x, y, z = s[5], s[6], s[7] end
    end
    local q1, q2, q3, q4, p1, p2, p3 = s[1], s[2], s[3], s[4], s[5], s[6], s[7]
    for i, side in ipairs({ "l", "r" }) do
        s[1], s[2], s[3], s[4], s[5], s[6], s[7] = q1, q2, q3, q4, p1, p2, p3
        local a = CAPE[side].arm
        down_chain(s, a[1][1], a[1][2], link(a[1][1]))
        down_chain(s, a[2][1], a[2][2], l)
        into[i * 3 - 2], into[i * 3 - 1], into[i * 3] = s[5] - x, s[6] - y, s[7] - z
    end
end
function foot.shoulders(ped, bones, fight, h, l1, l2, l3, r1, r2, r3, s1, s2, s3)
    l1, l2, l3, r1, r2, r3 = l1 - s1, l2 - s2, l3 - s3, r1 - s1, r2 - s2, r3 - s3
    if fight then foot.thrown = nil
    else
        local throws = bat.on == "foot" and bat.time and bat.moves and not bat.no_arm
        if throws or foot.thrown then                                                         -- the script turns his back itself: by how much more now
            if throws then throw_arm(bat.rows, false) end
            local now, before = foot.last, foot.spare
            if foot.thrown == now then now, before = before, now end
            foot.back(now, throws and math.max(BARE, bat.w) or 0.0)
            if not foot.thrown then foot.back(before, 0.0) end
            local c, d = math.cos(h or 0.0), math.sin(h or 0.0)
            local x, y = now[1] - before[1], now[2] - before[2]
            l1, l2, l3 = l1 + x * c - y * d, l2 + x * d + y * c, l3 + now[3] - before[3]
            x, y = now[4] - before[4], now[5] - before[5]
            r1, r2, r3 = r1 + x * c - y * d, r2 + x * d + y * c, r3 + now[6] - before[6]
            foot.thrown = throws and now or nil
        end
    end
    return l1 + s1, l2 + s2, l3 + s3, r1 + s1, r2 + s2, r3 + s3
end
-- his shoulders are turned to one side: the bones on them with them (s, c: sine and cosine of half the angle)
function foot.twist(s, c)
    for _, i in ipairs({ 1, 2, 5 }) do
        local b = foot.five[i]
        local q, u, a, o = b.q, b.usual, b.at, b.was
        q[1], q[2], q[3], q[4] = quat_mul(0.0, 0.0, s, c, u[1], u[2], u[3], u[4])
        a[1], a[2], a[3] = quat_turn(0.0, 0.0, s, c, o[1], o[2], o[3])
    end
end
-- one bone: its part of the folds (much: 0..1), and x, y, z of the whole cloth's movement (its own metres)
function foot.set(i, much, dt, x, y, z)
    local b, u, k = foot.five[i], foot.u, i * 6 - 6
    local mx, my, mz, r1, r2, r3 = u[k + 1], u[k + 2], u[k + 3], u[k + 4], u[k + 5], u[k + 6]
    local at_, mid, p, r = b.at, b.mid, b.p, b.r
    local angle = math.sqrt(r1 * r1 + r2 * r2 + r3 * r3)
    local qx, qy, qz, qw = 0.0, 0.0, 0.0, 1.0
    if angle > 1e-6 then
        local s = math.sin(angle * 0.5) / angle
        qx, qy, qz, qw = r1 * s, r2 * s, r3 * s, math.cos(angle * 0.5)
    end
    local vx, vy, vz = quat_turn(qx, qy, qz, qw, at_[1] - mid[1], at_[2] - mid[2], at_[3] - mid[3])
    local h = b.hand or at_
    vx, vy, vz = (vx + mid[1] + mx - h[1]) * much + (x or 0.0), (vy + mid[2] + my - h[2]) * much + (y or 0.0), (vz + mid[3] + mz - h[3]) * much + (z or 0.0)
    if b.hand then                                                                            -- a hand swings: the cloth stays where a hand usually is
        local q, a = b.q, b.usual
        qx, qy, qz, qw = quat_mul(qx, qy, qz, qw, a[1], a[2], a[3], a[4])
        qx, qy, qz, qw = quat_mul(qx, qy, qz, qw, -q[1], -q[2], -q[3], q[4])
        if qw < 0.0 then qx, qy, qz, qw = -qx, -qy, -qz, -qw end
        local n = math.sqrt(qx * qx + qy * qy + qz * qz)
        local s = n > 1e-6 and 2.0 * math.atan2(n, qw) / n or 0.0
        r1, r2, r3 = qx * s, qy * s, qz * s
    end
    r1, r2, r3 = r1 * much, r2 * much, r3 * much
    -- not further than the cloth can bear: the further out, the harder it gets. (In a fight it flies as far as it wants)
    local far, most = math.sqrt(vx * vx + vy * vy + vz * vz), b.far
    if far > most then
        local k = lerp(1.0, (most + 0.45 * most * math.tanh((far - most) / (0.45 * most))) / far, clamp(foot.fold.x, 0.0, 1.0))
        vx, vy, vz = vx * k, vy * k, vz * k
    end
    local pv, rv, k = b.pv, b.rv, 1.0 / dt                                                    -- how fast it goes, for when something else takes the cape
    pv[1], pv[2], pv[3] = clamp((vx - p[1]) * k, -12.0, 12.0), clamp((vy - p[2]) * k, -12.0, 12.0), clamp((vz - p[3]) * k, -12.0, 12.0)
    rv[1], rv[2], rv[3] = clamp((r1 - r[1]) * k, -9.0, 9.0), clamp((r2 - r[2]) * k, -9.0, 9.0), clamp((r3 - r[3]) * k, -9.0, 9.0)
    p[1], p[2], p[3], r[1], r[2], r[3] = vx, vy, vz, r1, r2, r3
end
-- Place and turn of a bone, k times as strong. When only a little of what is sent is seen it is sent that much stronger, and it
-- stays the same. But a turn ends at half a circle: what is missing then is made up by moving it, so that the hem stays there
function foot.strong(b, k)
    local p, r = b.p, b.r
    local p1, p2, p3, r1, r2, r3 = p[1], p[2], p[3], r[1], r[2], r[3]
    local angle = math.sqrt(r1 * r1 + r2 * r2 + r3 * r3)
    if angle * k > 2.9 then
        local less = 2.9 / k
        local x, y, z = b.mid[1] * 1.25 - b.at[1], b.mid[2] - b.at[2], b.mid[3] - 0.30 - b.at[3]     -- a point at the hem
        if b.hand then
            local u, q = b.usual, b.q
            x, y, z = quat_turn(-u[1], -u[2], -u[3], u[4], x, y, z)
            x, y, z = quat_turn(q[1], q[2], q[3], q[4], x, y, z)
        end
        local s, t = math.sin(angle * 0.5) / angle, math.sin(less * 0.5) / angle
        local ax, ay, az = quat_turn(r1 * s, r2 * s, r3 * s, math.cos(angle * 0.5), x, y, z)
        local bx, by, bz = quat_turn(r1 * t, r2 * t, r3 * t, math.cos(less * 0.5), x, y, z)
        p1, p2, p3 = p1 + ax - bx, p2 + ay - by, p3 + az - bz
        r1, r2, r3 = r1 * less / angle, r2 * less / angle, r3 * less / angle
    end
    return p1 * k, p2 * k, p3 * k, r1 * k, r2 * k, r3 * k
end
-- and what is sent for it, with this weight
function foot.send(weight)
    for _, b in ipairs(foot.five) do
        local row, q = cape_rows[b.name], b.q
        local p1, p2, p3, r1, r2, r3 = foot.strong(b, 1.0 / weight)
        row.pos.x, row.pos.y, row.pos.z = quat_turn(-q[1], -q[2], -q[3], q[4], p1, p2, p3)
        row.rot.x, row.rot.y, row.rot.z, row.rot.w = 0.0, 0.0, 0.0, 1.0
        foot.turned(row.rot, quat_turn(-q[1], -q[2], -q[3], q[4], r1, r2, r3))
    end
end
local function foot_out(s, side, x, y, up, gain)
    local o = s.out
    x, y = clamp(x * CAPE_WALK, -0.32, 0.32), y * CAPE_WALK
    local ahead = side == 0 and 0.03 or 0.09                                                  -- never through his legs; the corners hang beside them
    if y > 0.0 then y = ahead * math.tanh(y / ahead) elseif y < -0.34 then y = -0.34 - 0.24 * math.tanh((-y - 0.34) / 0.24) end
    o[1], o[2] = (x + side * 0.12 * math.max(0.0, -y - 0.05)) * gain, y * gain               -- running, it also spreads a little
    o[3] = (math.min(0.22, (x * x + y * y) * 0.42) + up * CAPE_WALK) * gain                   -- cloth doesn't get longer: swinging out, it rises
end
-- a bone on its way back to rest: it doesn't stop dead, it goes on the way it was going and dies away
function foot.fade(b, k, dt)
    local on = math.exp(-14.0 * dt)
    for a = 1, 3 do
        b.p[a], b.r[a] = (b.p[a] + b.pv[a] * dt) * k, (b.r[a] + b.rv[a] * dt) * k
        b.pv[a], b.rv[a] = b.pv[a] * on, b.rv[a] * on
    end
end
local function foot_fade(dt)                                                                  -- something else has the cape now
    if foot.gain <= 0.0 then return end
    local was = foot.gain
    foot.gain = math.max(0.0, foot.gain - dt / 0.30)
    local k = foot.gain / was
    for _, s in ipairs({ foot.l, foot.m, foot.r }) do s.out[1], s.out[2], s.out[3] = s.out[1] * k, s.out[2] * k, s.out[3] * k end
    for _, b in ipairs(foot.five) do foot.fade(b, k, dt) end
    foot.was = nil
end
local function foot_step(ped, px, py, pz, dt)
    foot.now = false
    if not foot.ok or not cape_ok or pose_dead then return end
    if foot.pause then
        foot.pause = foot.pause - dt
        if foot.pause > 0.0 then return end
        foot.pause = nil
    end
    if not foot.bones then
        foot.bones, foot.no_hands = {}, nil
        for i, name in ipairs(foot.names) do
            local b = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat(name))
            if (not b or b < 0) and i <= 5 then foot.ok = false; log("cape on foot: no " .. name .. " on this character"); return end
            foot.bones[i] = b
            if not b or b < 0 then foot.no_hands = true end
        end
    end
    -- things he carries hang on the same bones, and a knocked-out body has its own movement: hands off then
    foot.look = foot.look - dt
    if foot.look <= 0.0 then
        foot.look = 0.2
        local load = game("PED::_GET_FIRST_ENTITY_PED_IS_CARRYING", "h->h", ped)
        local loaded = load and vise.native.handle_valid(load)
        if loaded and not foot.loaded then foot.loaded = true; log("cape on foot: he carries something, so it hangs still until he puts it down") end
        foot.busy = loaded or game("PED::IS_PED_RAGDOLL", "h->b", ped) == true
    end
    if pose.cloth and pose.cloth.on then pose.cloth.foot(ped); return end                       -- the new suits: the cape is cloth
    local b = foot.bones
    local fight = bat.fight
    local fights = fight and fight.on and not fight.no
    local lx_, ly_, lz_, rx_, ry_, rz_, sx_, sy_, sz_, ax_, ay_, bx_, by_
    if fights then                                                                            -- in a fight he spins and flips: from the pose he is about to have
        fight.write()
        lx_, ly_, lz_, rx_, ry_, rz_, sx_, sy_, sz_ = fight.torso()
        ax_, ay_, bx_, by_ = px, py, px, py
    else
        lx_, ly_, lz_ = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, b[1])
        rx_, ry_, rz_ = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, b[2])
        sx_, sy_, sz_ = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, b[3])
        ax_, ay_ = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, b[4])
        bx_, by_ = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, b[5])
    end
    if not lx_ or not rx_ or not sx_ or not ax_ or not bx_ then foot_fade(dt); return end
    local h = fights and fight.heading or not fights and game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or nil
    if h and bat.draw and not fights then h = h + bat.draw.yaw end                            -- turned further than the game knows
    -- he has turned a little since the last picture, and his bones with him
    local more = h and foot.head and not fights and wrap(h - foot.head) or 0.0
    if math.abs(more) > 0.35 then more = 0.0 end
    local hc, hs = math.cos(more), math.sin(more)
    foot.head = h
    if more ~= 0.0 then
        local x, y = lx_ - sx_, ly_ - sy_
        lx_, ly_ = sx_ + x * hc - y * hs, sy_ + x * hs + y * hc
        x, y = rx_ - sx_, ry_ - sy_
        rx_, ry_ = sx_ + x * hc - y * hs, sy_ + x * hs + y * hc
    end
    lx_, ly_, lz_, rx_, ry_, rz_ = foot.shoulders(ped, b, fights and fight or nil, h, lx_, ly_, lz_, rx_, ry_, rz_, sx_, sy_, sz_)
    local hands = not fights and not bat.time and not foot.no_hands
    foot.far = foot.far or table.create(18, 0.0)
    local far = foot.far
    if hands then
        for i = 6, 11 do
            local x, y, z = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, b[i])
            if not x then hands = false; break end
            x, y = x - sx_, y - sy_
            far[i * 3 - 17], far[i * 3 - 16], far[i * 3 - 15] = x * hc - y * hs, x * hs + y * hc, z - sz_
        end
    end
    -- the line between his shoulders: X to his right, Y forward, Z up along his back
    local X1, X2, X3 = rx_ - lx_, ry_ - ly_, rz_ - lz_
    local n = math.sqrt(X1 * X1 + X2 * X2 + X3 * X3)
    local U1, U2, U3 = (lx_ + rx_) * 0.5 - sx_, (ly_ + ry_) * 0.5 - sy_, (lz_ + rz_) * 0.5 - sz_
    if n < 0.05 or n > 2.0 then foot_fade(dt); return end
    X1, X2, X3 = X1 / n, X2 / n, X3 / n
    local Y1, Y2, Y3 = U2 * X3 - U3 * X2, U3 * X1 - U1 * X3, U1 * X2 - U2 * X1
    n = math.sqrt(Y1 * Y1 + Y2 * Y2 + Y3 * Y3)
    local flat = math.sqrt(Y1 * Y1 + Y2 * Y2)
    if n < 0.02 or flat < n * 0.25 and not fights then foot_fade(dt); return end              -- he lies down or hangs upside down
    Y1, Y2, Y3 = Y1 / n, Y2 / n, Y3 / n
    local Z1, Z2, Z3 = X2 * Y3 - X3 * Y2, X3 * Y1 - X1 * Y3, X1 * Y2 - X2 * Y1
    local fx, fy = 0.0, 1.0
    -- the way he goes, not the way his shoulders point: they turn left and right with every step
    if h then fx, fy = -math.sin(h), math.cos(h) else fx, fy = Y1 * n / flat, Y2 * n / flat end
    -- and so does the cloth: it hangs along his back, but it doesn't turn with his shoulders. A and B: ahead and right for the cloth
    local A1, A2, A3, B1, B2, B3 = Y1, Y2, Y3, X1, X2, X3
    local up = fx * Z1 + fy * Z2
    n = math.sqrt(1.0 - math.min(1.0, up * up))
    if n > 0.2 then
        A1, A2, A3 = (fx - up * Z1) / n, (fy - up * Z2) / n, -up * Z3 / n
        B1, B2, B3 = A2 * Z3 - A3 * Z2, A3 * Z1 - A1 * Z3, A1 * Z2 - A2 * Z1
    end
    local half = math.atan2(X1 * A1 + X2 * A2 + X3 * A3, X1 * B1 + X2 * B2 + X3 * B3) * 0.5
    foot.twist(math.sin(half), math.cos(half))
    local rx, ry = fy, -fx

    foot.time = foot.time + dt
    local facing = math.atan2(-fx, fy)
    if not foot.was then
        foot.was, foot.vx, foot.vy, foot.ax, foot.ay, foot.turn = facing, rvx, rvy, 0.0, 0.0, 0.0
        foot.odd, foot.even, foot.fold, foot.hands, foot.up, foot.down, foot.apart = 0.0, 0.0, at(0.0), 0.0, at(0.0), 0.0, nil
        for _, s in ipairs({ foot.l, foot.m, foot.r }) do s.x, s.y = at(0.0), at(0.0) end
    end
    foot.gain = clamp(foot.gain + (foot.leave and -dt / 0.25 or foot.busy and -dt / 0.27 or dt / 0.6), 0.0, 1.0)
    if foot.gain <= 0.0 then
        if pose.on then pcall(vise.anim.pose.clear, ped); pose.on = false end
        foot.was = nil
        return
    end
    local e = 1.0 - math.exp(-9.0 * dt)
    foot.turn = foot.turn + (clamp(wrap(facing - foot.was) / dt, -6.0, 6.0) - foot.turn) * e  -- to his left is positive
    foot.ax = foot.ax + (clamp((rvx - foot.vx) / dt, -16.0, 16.0) - foot.ax) * e
    foot.ay = foot.ay + (clamp((rvy - foot.vy) / dt, -16.0, 16.0) - foot.ay) * e
    foot.was, foot.vx, foot.vy = facing, rvx, rvy
    local v = math.sqrt(rvx * rvx + rvy * rvy)
    if v > 14.0 then v = 14.0 end                                                             -- standing on something that drives
    local ahead, aside = rvx * fx + rvy * fy, rvx * rx + rvy * ry
    local part = v > 0.1 and 1.0 / math.max(v, 0.1) or 0.0
    local trail = 0.50 * v * v / (v * v + 4.5)
    local ty, tx = -trail * clamp(ahead * part, -0.2, 1.0), -trail * 0.55 * clamp(aside * part, -1.0, 1.0)
    -- his legs: the one that is behind him pushes its side of the cape back
    local back_l, back_r = clamp(-((ax_ - px) * fx + (ay_ - py) * fy) - 0.12, 0.0, 0.6), clamp(-((bx_ - px) * fx + (by_ - py) * fy) - 0.12, 0.0, 0.6)
    local move = v * v / (v * v + 0.8)                                                        -- from standing to walking, without a step in it
    local fast = math.min(1.0, v / 7.0)
    -- where he is in his stride: a clock with about his pace, and his real feet put it right. It runs on a little when he stops
    local two = 2.0 * math.pi
    local apart = (ax_ - bx_) * fx + (ay_ - by_) * fy                                         -- how far the left foot is ahead of the right one
    foot.apart_v = foot.apart and foot.apart_v + ((apart - foot.apart) / dt - foot.apart_v) * (1.0 - math.exp(-25.0 * dt)) or 0.0
    foot.apart = apart
    local usual = two * (0.80 + 0.14 * v)
    local cx, cy = apart, -foot.apart_v / (usual + foot.pace)
    foot.phase = (foot.phase + (usual + foot.pace) * dt) % two
    local sure = fights and 0.0 or clamp((math.sqrt(cx * cx + cy * cy) - 0.10) / 0.25, 0.0, 1.0) * move
    if sure > 0.0 then
        local off = wrap(math.atan2(cy, cx) - foot.phase)
        foot.phase = (foot.phase + off * (1.0 - math.exp(-7.0 * sure * dt))) % two
        foot.pace = clamp(foot.pace + off * 5.0 * sure * dt, -0.4 * usual, 0.5 * usual)
    end
    foot.pace = foot.pace * math.exp(-0.8 * dt)
    local soft, gain = 1.0 - math.exp(-14.0 * dt), smooth(foot.gain)
    -- up and down: falling, the air lifts it; he goes up, it is pressed to him; his feet are down, it settles and swings past
    bounce(foot.up, clamp((-rvz - 0.8) / 8.0, 0.0, 1.0), 7.5, 0.42, dt)
    foot.up.x = clamp(foot.up.x, -0.35, 1.2)
    foot.down = foot.down + (clamp((rvz - 0.8) / 4.0, 0.0, 1.0) - foot.down) * e
    local lift, settle = math.max(0.0, foot.up.x), math.max(0.0, -foot.up.x)
    -- backwards or sideways the cloth lies against him and has no room for them
    foot.free = foot.free + (clamp(ahead * part + 1.0 - move, 0.0, 1.0) - foot.free) * (1.0 - math.exp(-4.0 * dt))
    -- how deep the folds are: they come with his pace, and die away slowly when he stops
    local deep = CAPE_WALK * CAPE_FOLDS * (0.45 + 0.55 * foot.free)
    -- at a walk there is time for more: deeper folds, a softer hem, and a slow sway of its own that never keeps step with him. Gone at a run
    local low = 1.0 - smooth((v - 3.2) / 1.8)
    local stroll, calm = low * move * (1.0 - math.min(1.0, 2.0 * lift)), low * (1.0 - move)
    foot.loose = foot.loose + (stroll - foot.loose) * (1.0 - math.exp(-(stroll > foot.loose and 2.5 or 0.9 + 9.0 * (1.0 - low)) * dt))
    local loose = foot.loose
    local jog = smooth((v - 2.6) / 1.2) * (1.0 - smooth((v - 4.4) / 1.0))                     -- jogging, his heel comes up into the corner: more room there
    local want = 1.75 * move + 0.10 * fast + 0.25 * lift
    foot.odd = foot.odd + (want - foot.odd) * (1.0 - math.exp(-(want > foot.odd and 5.0 or 2.2) * dt))
    want = 1.35 * move + 0.35 * fast + 0.55 * lift + 1.2 * settle + 0.30 * loose
    foot.even = foot.even + (want - foot.even) * (1.0 - math.exp(-(want > foot.even and 5.0 or 2.2) * dt))
    follow(foot.fold, fights and 0.0 or 1.0, fights and 20.0 or 8.0, dt)
    -- standing it breathes
    foot.slow = (foot.slow + (0.85 + 1.6 * lift) * dt) % (20.0 * math.pi)
    foot.drift = (foot.drift + 2.35 * dt) % (20.0 * math.pi)
    local t, w1, w2 = foot.time, foot.slow, foot.drift
    local air = 0.010 * math.sin(t * 0.9) + 0.006 * math.sin(t * 2.1 + 1.0)
    local c1, s1, c2, s2 = math.cos(foot.phase), math.sin(foot.phase), math.cos(2.0 * foot.phase), math.sin(2.0 * foot.phase)
    local k = deep * clamp(foot.fold.x, 0.0, 1.0)
    local own, breath = 0.45 * loose, 0.09 * calm
    foot.folds(k * (foot.odd * c1 + (0.17 + breath) * math.cos(w1) + own * math.cos(w2)), k * (foot.odd * s1 + (0.17 + breath) * math.sin(w1) + own * math.sin(w2)),
        k * (foot.even * c2 + (0.15 + breath) * math.cos(w1 * 1.7 + 1.0) + 0.7 * own * math.cos(w2 * 1.4)), k * (foot.even * s2 + (0.15 + breath) * math.sin(w1 * 1.7 + 1.0) + 0.7 * own * math.sin(w2 * 1.4)),
        k * (0.35 + 0.30 * foot.odd + (0.16 + breath) * math.sin(t * 0.8) + 0.08 * math.sin(t * 1.9 + 1.0) + 0.25 * foot.even * (s2 * 0.8 + c2 * 0.6) + 0.45 * loose * math.sin(foot.phase + 0.6)),
        k * (0.30 * foot.even + 0.35 * fast + 0.30 * foot.odd * c2))
    local pull_y, pull_x = -(foot.ax * fx + foot.ay * fy) * (0.55 + 0.20 * loose), -(foot.ax * rx + foot.ay * ry) * (0.40 + 0.15 * loose)
    for i, s in ipairs({ foot.l, foot.m, foot.r }) do
        s.push = s.push + ((i == 1 and back_l or i == 3 and back_r or (back_l + back_r) * 0.5) * move - s.push) * soft
        local push, side = s.push, i - 2
        s.y.v, s.x.v = s.y.v + pull_y * dt, s.x.v + pull_x * dt
        local own_x, own_y = 0.065 * math.sin(t * 1.45 - 0.35 * side) + 0.030 * math.sin(t * 2.33 + 1.0 - 0.5 * side), 0.040 * (math.sin(t * 1.13 + 2.0 + 0.8 * side) - 1.0)
        bounce(s.y, ty - push * 0.24 + own_y * loose, 6.4 - 0.5 * (i % 2), 0.30 - 0.08 * loose, dt)
        -- it swings to the side of the leg that goes back, one side a little after the other
        bounce(s.x, tx - foot.turn * (0.055 + 0.025 * loose) - (0.085 - 0.03 * fast) * move * math.cos(foot.phase + 0.70 * side) - 0.085 * loose * math.cos(foot.phase + 0.70 * side - 1.2) + air * (1.0 + 0.5 * calm) + own_x * loose, 5.3, 0.27 - 0.07 * loose, dt)
        s.y.x, s.x.x = clamp(s.y.x, -0.8, 0.12), clamp(s.x.x, -0.4, 0.4)
        foot_out(s, side, s.x.x + side * (0.13 * lift + 0.10 * settle), s.y.x - push * (0.20 + 0.22 * loose + 0.26 * jog) - 0.10 * lift - 0.10 * settle + 0.04 * foot.down, (side == 0 and 0.36 or 0.30) * lift - 0.07 * foot.down, gain)
    end
    if fights then
        local hems = fight.hem(dt, (lx_ + rx_) * 0.5, (ly_ + ry_) * 0.5, (lz_ + rz_) * 0.5, X1, X2, X3, Y1, Y2, Y3, Z1, Z2, Z3, foot.fell or { foot.l.out, foot.m.out, foot.r.out })
        foot.fell = foot.fell or { { 0.0, 0.0, 0.0 }, { 0.0, 0.0, 0.0 }, { 0.0, 0.0, 0.0 } }
        local k = fight.out and fight.w or 1.0                                                -- and back to how it hangs when he walks
        for i, s in ipairs({ foot.l, foot.m, foot.r }) do
            for a = 1, 3 do
                s.out[a] = s.out[a] + (hems[i][a] * gain - s.out[a]) * k
                foot.fell[i][a] = s.out[a]
            end
        end
    else foot.fell = nil end
    -- from there to what the five bones have to be told
    for i, s in ipairs({ foot.l, foot.r, 0, 0, foot.m }) do
        if s ~= 0 then
            local o, k = s.out, 1.0 / (i == 5 and MID or NEAR)
            local wx, wy, wz = (rx * o[1] + fx * o[2]) * k, (ry * o[1] + fy * o[2]) * k, o[3] * k
            foot.set(i, gain, dt, wx * B1 + wy * B2 + wz * B3, wx * A1 + wy * A2 + wz * A3, wx * Z1 + wy * Z2 + wz * Z3)
            foot.rows[foot.five[i].name] = cape_rows[foot.five[i].name]
        end
    end
    -- the two on his hands, while his arms swing quietly. When he throws or fights they go back to rest, from where they are on the hand
    local before = foot.hands
    foot.hands = clamp(foot.hands + (hands and dt / 0.40 or -dt / 0.20), 0.0, 1.0)
    if hands then
        local c1_, c2_, c3_ = (lx_ + rx_) * 0.5 - sx_, (ly_ + ry_) * 0.5 - sy_, (lz_ + rz_) * 0.5 - sz_
        for i = 1, 16, 3 do
            local x, y, z = far[i] - c1_, far[i + 1] - c2_, far[i + 2] - c3_
            far[i], far[i + 1], far[i + 2] = x * B1 + y * B2 + z * B3, x * A1 + y * A2 + z * A3, x * Z1 + y * Z2 + z * Z3
        end
        for i = 3, 4 do
            local bone, j = foot.five[i], i * 9 - 26
            if foot.palm(bone, far[j], far[j + 1], far[j + 2], far[j + 3], far[j + 4], far[j + 5], far[j + 6], far[j + 7], far[j + 8]) then
                foot.set(i, gain * smooth(foot.hands), dt)
                foot.rows[bone.name] = cape_rows[bone.name]
            end
        end
    elseif before > 0.0 then
        foot.fade(foot.five[3], foot.hands / before, dt)
        foot.fade(foot.five[4], foot.hands / before, dt)
    end
    if not foot.out(ped) then return end
    -- for the log, once: does it move?
    if v > 1.0 and foot.told >= 0.0 then
        foot.told = foot.told + dt
        if foot.told > 2.0 then
            foot.told = -1.0
            local cx, cy, cz = bone_at(ped, CAPE.mid.name)
            local gx, gy, gz = bone_at(ped, "skel_spine6")
            local p = cape_rows[CAPE.mid.name].pos
            log(string.format("cape on foot at %.1f m/s: hem %.0f cm back, folds %.2f and %.2f, his pace off by %.0f %%, hands %s, middle bone %s", v, -foot.m.out[2] * 100, foot.odd, foot.even,
                100.0 * foot.pace / usual, foot.no_hands and "not found" or foot.hands > 0.0 and "in" or "out",
                cx and gx and string.format("%.2f m out, sent %.2f", math.sqrt((cx - gx) ^ 2 + (cy - gy) ^ 2 + (cz - gz) ^ 2), math.sqrt(p.x * p.x + p.y * p.y + p.z * p.z)) or "not found"))
        end
    end
end
-- what is sent on foot: the cape, and with it the arm that throws or his whole body in a fight. true: it was taken
function foot.out(ped)
    local fight = bat.fight
    -- the arm that throws goes with it. There is one weight for all of it: the cape is sent so much further that it stays the same
    foot.opt.weight = 1.0
    if foot.fights and not (fight and fight.on) then
        foot.fights = nil
        for name in pairs(fight.rows) do foot.rows[name] = nil end
        pcall(vise.anim.pose.clear, ped)
    end
    if fight and fight.on and not fight.no then
        foot.opt.weight = math.max(BARE, fight.w)
        if not foot.fights then
            foot.fights = true
            for name, row in pairs(fight.rows) do foot.rows[name] = row end
        end
    elseif bat.on == "foot" and bat.time and bat.moves and not bat.no_arm then
        foot.opt.weight = math.max(BARE, bat.w)
        if not foot.arm then
            foot.arm = true
            for _, name in ipairs(bat.names.foot) do foot.rows[name] = bat.rows[name] end
        end
        if (bat.walk < 1.0) ~= (foot.legs == true) then                                       -- his legs: with it while he stands, his own when he walks
            foot.legs = bat.walk < 1.0
            for _, name in ipairs(bat.names.legs) do
                foot.rows[name] = foot.legs and bat.rows[name] or nil
                if not foot.legs then pcall(vise.anim.pose.clear, ped, name) end
            end
        end
    elseif foot.arm then
        foot.arm, foot.legs = nil, nil
        for name in pairs(bat.rows) do foot.rows[name] = nil end
        pcall(vise.anim.pose.clear, ped)
    end
    if bat.draw then bat.draw.root(ped, foot.rows) end
    if pose.cloth and pose.cloth.on then pose.cloth.on_foot(foot.rows, foot.opt.weight) else foot.send(foot.opt.weight) end
    local fine, done, why = pcall(vise.anim.pose.set_many, ped, foot.rows, foot.opt)
    if (not fine or done == false) and foot.fights then
        fight.no, fight.retry, foot.fights = true, fight.now + 1.0, nil
        for name in pairs(fight.rows) do foot.rows[name] = nil end
        log("fight: his body can't be moved, " .. string.sub(tostring(fine and why or done), 1, 100))
        return
    end
    if (not fine or done == false) and foot.arm then                                          -- this character's arm has other bones: then only the cape
        bat.no_arm = true
        log("batarang: his arm can't be moved, " .. string.sub(tostring(fine and why or done), 1, 100))
        return
    end
    if fine and done == false and why == "bone_not_found" and pose.cloth and pose.cloth.on then pose.cloth.lacks("on foot"); return end
    if fine and done == false and why == "bone_not_found" and not foot.no_hands then             -- without the two on his hands, then
        foot.no_hands, foot.hands = true, 0.0
        foot.rows[CAPE.l.far.name], foot.rows[CAPE.r.far.name] = nil, nil
        log("cape on foot: this character has no spare bones on his hands")
        return
    end
    if not fine or done == false then
        foot.tries, foot.pause, foot.gain, foot.was = (foot.tries or 0) + 1, 2.0, 0.0, nil
        if foot.tries >= 5 then foot.ok = false end
        for _, s in ipairs({ foot.l, foot.m, foot.r }) do s.out[1], s.out[2], s.out[3] = 0.0, 0.0, 0.0 end
        for _, b in ipairs(foot.five) do for a = 1, 3 do b.p[a], b.r[a], b.pv[a], b.rv[a] = 0.0, 0.0, 0.0, 0.0 end end
        log("cape on foot: " .. (foot.ok and "off for 2 s, " or "off, ") .. string.sub(tostring(fine and why or done), 1, 120))
        return
    end
    pose.on, foot.now = true, true
    return true
end

-- the throwing arm when nothing else moves him: he carries something, or this character's cape can't be moved
function bat.solo(ped)
    if pose_dead then return end
    if bat.on == "foot" and bat.time and bat.moves and not foot.now and not bat.no_arm then
        bat.walk = 1.0                                         -- without the cape's part of it: the upper body only
        throw_arm(bat.rows, false)
        bat.opt.weight = math.max(BARE, bat.w)
        bat.few = bat.few or {}
        for _, name in ipairs(bat.names.foot) do bat.few[name] = bat.rows[name] end
        local fine, done = pcall(vise.anim.pose.set_many, ped, bat.few, bat.opt)
        if fine and done ~= false then pose.on, bat.alone = true, true else bat.no_arm = true end
    elseif bat.alone then
        bat.alone = nil
        if not foot.now then pcall(vise.anim.pose.clear, ped); pose.on = false end
    end
end

-- the same for a strike: he lies across, carries something, or this character's cape can't be moved
function bat.fight_solo(ped)
    local fight = bat.fight
    if not fight or pose_dead then return end
    if fight.on and not foot.now and not fight.no then
        fight.write()
        bat.opt.weight = math.max(BARE, fight.w)
        local fine, done = pcall(vise.anim.pose.set_many, ped, fight.rows, bat.opt)
        if fine and done ~= false then pose.on, fight.alone = true, true else fight.no, fight.retry = true, fight.now + 1.0; log("fight: his body can't be moved, " .. string.sub(tostring(done), 1, 100)) end
    elseif fight.alone and not fight.on then
        fight.alone = nil
        if not foot.now then pcall(vise.anim.pose.clear, ped); pose.on = false end
    end
end

-- The right arm and the line. First the arm goes up to the pose on the line, faster than the rest of him; then all of it is
-- turned so that shoulder, hand and hook are in one line. The shot kicks it back, and the catch pulls it straight.
pose.aim, pose.elbow, pose.stand, pose.dir, pose.kick = 0.0, at(3.0), 0.0, { 0.0, 0.0, 1.0 }, nil
pose.right, pose.below = {}, {}
for name in pairs(POSE) do
    if ({ skel_r_clavicle = 1, skel_r_upperarm = 1, skel_r_forearm = 1, skel_r_hand = 1 })[name] or string.find(name, "skel_r_finger", 1, true) then table.insert(pose.right, name) end
    if string.find(name, "thigh", 1, true) or string.find(name, "calf", 1, true) or string.find(name, "foot", 1, true) or string.find(name, "toe", 1, true) then table.insert(pose.below, name) end
end
-- The shot and the way back in are moves out of the animation file: down at the hip, in to the ribs, out, pushed back by the
-- shot, out on the line; and when the line lets go, folded in front of him. Only where the arm points is worked out here.
pose.left, pose.shown, pose.start, pose.since, pose.turn, pose.left_w, pose.gave = {}, {}, {}, 0.0, 0.0, 0.0, 0.0
if bat.moves then
    local M = bat.moves
    local fine, why = pcall(function()
        local fire, fold = M.open(M.map.grapple_fire.clip), M.open(M.map.grapple_fold.clip)
        for name in pairs(fire.bones) do if not POSE[name] then error("no pose for " .. name) end end
        for _, name in ipairs({ "skel_l_clavicle", "skel_l_upperarm", "skel_l_forearm", "skel_l_hand" }) do if fire.bones[name] then table.insert(pose.left, name) end end
        pose.extra = {}
        for name in pairs(fire.bones) do if string.find(name, "spine", 1, true) or string.find(name, "neck", 1, true) or name == "skel_head" then table.insert(pose.extra, name) end end
        for _, list in ipairs({ pose.left, pose.right }) do
            for _, name in ipairs(list) do pose.shown[name], pose.start[name] = { 0.0, 0.0, 0.0, 1.0 }, { 0.0, 0.0, 0.0, 1.0 } end
        end
        pose.fire, pose.fold = fire, fold
    end)
    if not fine then pose.fire = nil; log("moves: no grapple in the file, " .. string.sub(tostring(why), 1, 120)) end
end
function pose.line_arm(want, dt, l)
    local hook = want and want.hook or nil
    pose.hang = clamp((pose.hang or 0.0) + (want and want.pulled and dt or -dt) / 0.35, 0.0, 1.0)
    pose.stand = clamp(pose.stand + (want and want.ground and dt / 0.08 or -dt / 0.24), 0.0, 1.0)
    if hook then                                                               -- where the hook is, as he sees it: right, forward, up
        local b = hook.bite
        local x, y, z = (b and b[1] or hook.x) - want.px, (b and b[2] or hook.y) - want.py, (b and b[3] or hook.z) - want.pz - 0.45
        local n = math.max(0.3, math.sqrt(x * x + y * y + z * z))
        local fx, fy = -math.sin(want.heading), math.cos(want.heading)
        local d, k = pose.dir, (pose.hook ~= hook or pose.aim <= dt / 0.09 and not pose.fire) and 1.0 or 1.0 - math.exp((pose.nel and pose.nel.on and want.pulled and -11.0 or -22.0) * dt)      -- flying past the hook his arm doesn't whip round
        d[1], d[2], d[3] = lerp(d[1], (x * fy - y * fx) / n, k), lerp(d[2], (x * fx + y * fy) / n, k), lerp(d[3], z / n, k)
    end
    if pose.stand > 0.0 and bat.moves then                                     -- still on the ground: his legs stand
        for _, name in ipairs(pose.below) do
            local r, i = pose_rows[name].rot, bat.moves.idle[name]
            r.x, r.y, r.z, r.w = between(r.x, r.y, r.z, r.w, i[1], i[2], i[3], i[4], smooth(pose.stand))
        end
    end
    if not pose.fire then                                                      -- no animation file: straight up to the line
        pose.hook = hook
        pose.aim = clamp(pose.aim + (hook and dt / 0.09 or -dt / 0.22), 0.0, 1.0)
        pose.turn = pose.aim
        if pose.aim <= 0.0 then return nil end
        local k = clamp((smooth(pose.aim) - l) / math.max(0.001, 1.0 - l), 0.0, 1.0)
        if k > 0.0 then
            for _, name in ipairs(pose.right) do
                local r, q = pose_rows[name].rot, POSE[name]
                r.x, r.y, r.z, r.w = between(r.x, r.y, r.z, r.w, q[13], q[14], q[15], q[16], k)
            end
        end
        return pose.hang > 0.0 and smooth(pose.hang) * smooth(pose.aim) * l or nil
    end
    local M = bat.moves
    local clip, how = hook and pose.fire or pose.fold, hook and M.map.grapple_fire or M.map.grapple_fold
    if hook ~= pose.hook then                                                  -- one move ends, the other starts: on from the arms as they are
        pose.busy = pose.aim > 0.0
        if pose.busy then for name, q in pairs(pose.shown) do local o = pose.start[name]; o[1], o[2], o[3], o[4] = q[1], q[2], q[3], q[4] end end
        pose.late = pose.hook and pose.hook.close and 0.80 or M.map.grapple_fold.back       -- going over an edge the arm stays in until his feet are down
        pose.since, pose.hook, pose.gave = pose.new and 1.0 or 0.0, hook, pose.left_w
    end
    pose.new = nil
    if not hook and pose.aim <= 0.0 then pose.left_w = 0.0; return nil end
    pose.since = pose.since + dt
    local into, at_ = smooth(pose.since / how.into), pose.since
    if hook then
        at_ = hook.time + (hook.from or 0.0) + (pose.nel and pose.nel.on and 0.06 or 0.0)      -- his joints need a moment, so the move runs a little ahead
        pose.aim, pose.at = 1.0, at_
        pose.left_w = 1.0 - smooth((at_ - how.back) / how.out)
        pose.turn = clamp(pose.turn + (at_ > how.turn and dt or -dt) / 0.085, 0.0, 1.0)
    else
        pose.aim = 1.0 - smooth((at_ - pose.late) / how.out)
        pose.left_w = pose.gave * (1.0 - smooth(at_ / 0.14))
        pose.turn = clamp(pose.turn - dt / 0.17, 0.0, 1.0)
    end
    for _, name in ipairs(pose.right) do
        local r, q, f = pose_rows[name].rot, POSE[name], pose.start[name]
        local x, y, z, w = q[13], q[14], q[15], q[16]                          -- the fingers: closed, and open again when the arm is in
        if clip.bones[name] then x, y, z, w = M.turn(clip, name, at_)
        elseif not hook then local i = M.idle[name]; x, y, z, w = between(x, y, z, w, i[1], i[2], i[3], i[4], smooth((at_ - 0.18) / 0.22)) end
        if into < 1.0 then
            if pose.busy then x, y, z, w = between(f[1], f[2], f[3], f[4], x, y, z, w, into)
            else x, y, z, w = between(r.x, r.y, r.z, r.w, x, y, z, w, into) end
        end
        r.x, r.y, r.z, r.w = between(r.x, r.y, r.z, r.w, x, y, z, w, pose.aim)
    end
    if pose.left_w > 0.0 then
        for _, name in ipairs(pose.left) do                                    -- the other arm swings against it
            local r, f = pose_rows[name].rot, pose.start[name]
            local x, y, z, w = f[1], f[2], f[3], f[4]
            if hook then
                x, y, z, w = M.turn(clip, name, at_)
                if into < 1.0 then
                    if pose.busy then x, y, z, w = between(f[1], f[2], f[3], f[4], x, y, z, w, into)
                    else x, y, z, w = between(r.x, r.y, r.z, r.w, x, y, z, w, into) end
                end
            end
            r.x, r.y, r.z, r.w = between(r.x, r.y, r.z, r.w, x, y, z, w, pose.left_w)
        end
        local much = hook and into or pose.left_w                              -- and his chest and head go with it, on top of what they do anyway
        for _, name in ipairs(pose.extra) do
            local r = pose_rows[name].rot
            local x, y, z, w = M.turn(pose.fire, name, pose.at)
            x, y, z, w = between(0.0, 0.0, 0.0, 1.0, x, y, z, w, much)
            r.x, r.y, r.z, r.w = quat_mul(r.x, r.y, r.z, r.w, x, y, z, w)
        end
    end
    return pose.hang > 0.0 and smooth(pose.hang) * pose.aim * l or nil
end
-- the arms as they are now, for the next move to go on from
function pose.keep_arms()
    if not pose.fire or pose.aim <= 0.0 then return end
    for name, q in pairs(pose.shown) do
        local r = pose_rows[name].rot
        q[1], q[2], q[3], q[4] = r.x, r.y, r.z, r.w
    end
end
pose.arm_s, pose.arm_p = table.create(7, 0.0), table.create(7, 0.0)
function pose.point(dt)
    if pose.aim <= 0.0 then return end
    local how = smooth(pose.turn)
    -- the kick: hardest a blink after the shot, gone after a third of a second. What the elbow, the wrist and the chest do in
    -- it is in the animation file
    local kick, own = 0.0, pose.fire and 0.0 or 1.0
    if pose.kick then
        pose.kick = pose.kick + dt
        kick = pose.kick / 0.05 * math.exp(1.0 - pose.kick / 0.05)
        if pose.kick > 0.36 then pose.kick = nil end
    end
    if kick * own > 0.0 then flex("skel_spine4", -5.0 * kick, 0.0, -3.0 * kick); flex("skel_spine2", -3.0 * kick, 0.0, -2.0 * kick) end
    -- the whole body's tilt, as it is put on at the end
    local p, b = -math.rad(pose.pitch.x + 1.2 * math.sin(pose.time * 1.6)) / 2, math.rad(pose.bank.x + 1.6 * math.sin(pose.time * 1.15)) / 2
    local s, up = pose.arm_s, pose.arm_p
    s[1], s[2], s[3], s[4] = quat_mul(0.0, math.sin(b), 0.0, math.cos(b), math.sin(p), 0.0, 0.0, math.cos(p))
    s[5], s[6], s[7] = 0.0, 0.0, 0.0
    for _, c in ipairs(CAPE.spine) do down_chain(s, c[1], c[2]) end
    local arm_ = CAPE.r.arm
    down_chain(s, arm_[1][1], arm_[1][2])
    local q1, q2, q3, q4 = s[1], s[2], s[3], s[4]                              -- the collar bone: the arm hangs on it
    down_chain(s, arm_[2][1], arm_[2][2])
    for i = 1, 7 do up[i] = s[i] end
    down_chain(s, arm_[3][1], arm_[3][2]); down_chain(s, arm_[4][1], arm_[4][2])
    local ax, ay, az = s[5] - up[5], s[6] - up[6], s[7] - up[7]                -- from the shoulder to the hand
    local n = math.sqrt(ax * ax + ay * ay + az * az)
    local d = pose.dir
    local live = pose.hook and smooth(pose.hang or 0.0) or 0.0                 -- on the line the arm works a little, it is not a pole
    local bx, by, bz = d[1] + 0.05 * kick + live * 0.022 * math.sin(pose.time * 2.9), d[2], d[3] + 0.34 * kick + live * 0.018 * math.sin(pose.time * 4.3 + 1.0)
    local m = math.sqrt(bx * bx + by * by + bz * bz)
    if n > 0.05 and m > 0.05 then
        ax, ay, az, bx, by, bz = ax / n, ay / n, az / n, bx / m, by / m, bz / m
        local cx, cy, cz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
        local sin_ = math.sqrt(cx * cx + cy * cy + cz * cz)
        if sin_ > 0.001 then
            local a = math.min(math.atan2(sin_, ax * bx + ay * by + az * bz), math.rad(105.0)) * how * 0.5
            local k = math.sin(a) / sin_
            local x, y, z, w = quat_mul(cx * k, cy * k, cz * k, math.cos(a), up[1], up[2], up[3], up[4])
            local r = pose_rows.skel_r_upperarm.rot
            r.x, r.y, r.z, r.w = quat_mul(-q1, -q2, -q3, q4, x, y, z, w)
        end
    end
    bounce(pose.elbow, 3.0 + live * ((pose.nel and pose.nel.on and -9.0 or 3.0) + 3.0 * math.sin(pose.time * 3.4)), 10.0, 0.45, dt)      -- with the gun the line pulls his arm straight
    pose.elbow.x = clamp(pose.elbow.x, -11.0, 26.0)
    flex("skel_r_forearm", 0.0, 0.0, how * (pose.elbow.x + 9.0 * kick * own))
    flex("skel_r_hand", 0.0, 0.0, -how * 10.0 * kick * own)
    if pose.nel and pose.nel.on and pose.hook then
        pose.nel.hold(d, math.max(how, pose.fire and smooth((pose.at - 0.02) / 0.15) or 0.0), quat_mul(0.0, math.sin(b), 0.0, math.cos(b), math.sin(p), 0.0, 0.0, math.cos(p)))
    end
end

-- ===== the grapnel: scripts\lib\batman_grapnel.luau =====
-- Soft joints, weight on the line, the gun and the claw. Without the file everything is as before
do
    local fine, why = pcall(function()
        pose.nel = require("batman_grapnel").new({ pose = pose, rows = pose_rows, set = pose_set, cape = CAPE, bat = bat, idle = bat.moves and bat.moves.idle, mul = quat_mul, turn = quat_turn, between = between, chain = down_chain, flex = flex,
            bounce = bounce, follow = follow, clamp = clamp, smooth = smooth, wrap = wrap, game = game, log = log, raycast = raycast })
    end)
    if fine then log("grapnel: read") else pose.nel = nil; log("grapnel: off, " .. string.sub(tostring(why), 1, 160)) end
end

-- The car's script moves his body too when he gets in and out. It says when, and with what weight: there is only one for all his joints
if vise.events and vise.events.on then
    pcall(vise.events.on, "batman:body", function(p)
        if type(p) ~= "table" then return end
        if pose.cloth and not pose.cloth.partner then pose.cloth.partner = true; vise.storage.set("cape_car", "yes") end
        if type(p.weight) == "number" and p.weight > 0.0 then pose.held_at, pose.held_w, pose.held_g = vise.time.clock(), p.weight, type(p.gather) == "number" and clamp(p.gather, 0.0, 1.0) or 0.0 else pose.held_at = nil end
    end)
end
-- ===== the cape as cloth: scripts\lib\batman_cape.luau =====
-- Only on suits that scripts\lib\batman_suits.luau calls rig 2. Without either file, or with the old suit, all of the above stays as it was
do
    local suits, why = nil, nil
    local fine, lib = pcall(require, "batman_suits")
    if fine and type(lib) == "table" and lib.worn and lib.list then suits = lib end
    fine, lib = pcall(require, "batman_cape")
    -- a call of the game that hasn't been used before: if the game closes at it twice, it is never made again
    local guard = {}
    local function first(name, sure)
        local v = guard[name]
        if v == nil then
            v = vise.storage.get(name)
            if v == "testing again" then v = "off"; vise.storage.set(name, "off"); log("cape: " .. name .. " stays off, the game closed at it") end
            if v ~= "ok" and v ~= "off" then v = v == "testing" and "testing again" or "testing"; vise.storage.set(name, v) end
            guard[name] = v
        end
        if sure and v ~= "off" and v ~= "ok" then guard[name] = "ok"; vise.storage.set(name, "ok") end
        return v ~= "off"
    end
    local made = fine and type(lib) == "table" and lib.new and { pcall(lib.new, { game = game, joaat = vise.joaat, log = log, guard = first, store = function() if vise.storage.get("cape_net") ~= "yes" then vise.storage.set("cape_net", "yes") end end }) } or { false, lib }
    if not suits then log("cape: the one that hangs on five joints (" .. (fine and "no list of suits" or "no cloth, no list of suits") .. ")")
    elseif not made[1] then log("cape: no cloth, " .. string.sub(tostring(made[2]), 1, 150))
    else
        local cloth = made[2]
        pose.cloth, cloth.lib, cloth.look_, cloth.tries, cloth.how = cloth, lib, 0.0, 0, {}
        log("cape: cloth is ready for the new suits")
        -- which suit he wears. The joints of the other kind are given back when it changes
        local function rig()
            local got, all = pcall(suits.list)
            if not got or type(all) ~= "table" or not all[1] then return nil end
            local one = all[1].rig                                              -- all of one kind: then he need not be looked at
            for _, s in ipairs(all) do if s.rig ~= one then one = nil; break end end
            if one then return one, #all > 1 and "all " .. #all .. " suits" or all[1].id end
            cloth.seen = (cloth.seen or 0) + 1
            local ok, id = pcall(suits.worn, cloth.seen % 4 == 1)               -- (true: looked at now. Every two seconds is enough)
            if not ok then return nil end
            for _, s in ipairs(all) do if s.id == (id or "classic") then return s.rig, id end end
            return nil
        end
        local function give_back(ped)
            if ped then for _, name in ipairs(lib.names) do pcall(vise.anim.pose.clear, ped, name) end end
            for _, name in ipairs(lib.names) do foot.rows[name], pose_set[name] = nil, nil end
            for name in pairs(cape_rows) do foot.rows[name], pose_set[name] = nil, nil end
            if ped then for name in pairs(cape_rows) do pcall(vise.anim.pose.clear, ped, name) end end
            pose.cape_rows, foot.was, foot.gain = false, nil, cloth.on and 1.0 or 0.0
            cloth.fresh, cloth.wrote = true, false
        end
        function cloth.wears(ped, dt)
            cloth.look_ = cloth.look_ - dt
            if cloth.look_ > 0.0 and cloth.who == ped then return cloth.on end
            cloth.look_, cloth.who = 0.5, ped
            local r, id = rig()
            local on = r == 2 and not cloth.dead
            if on ~= cloth.on then
                cloth.on = on
                give_back(ped)
                log("cape: " .. (on and "cloth, for " .. tostring(id) or "on five joints" .. (id and ", for " .. tostring(id) or "")))
            end
            return on
        end
        local function broken(where, what)
            cloth.dead, cloth.on = true, false
            give_back(last_ped)
            log("cape: the cloth is off, " .. where .. ": " .. string.sub(tostring(what), 1, 140))
        end
        function cloth.lacks(where) broken(where, "this character lacks its joints") end
        local function work(ped, px, py, pz, vx, vy, vz, dt)
            if not cloth.read(ped, px, py, pz, dt) then
                if cloth.lacks_ then broken("bones", "no " .. cloth.lacks_) end
                cloth.wait = (cloth.wait or 0.0) + dt
                return cloth.wait < 0.3 and not cloth.fresh
            end
            cloth.wait = 0.0
            return cloth.step(px, py, pz, vx, vy, vz, dt, cloth.how)
        end
        -- before anything moves him this frame
        function cloth.frame(ped, px, py, pz, vx, vy, vz, dt)
            if not cloth.wears(ped, dt) then return end
            cloth.away = 0.0
            local how = cloth.how
            local air = mode == "glide" or mode == "throw" or mode == "zip"
            how.open, how.steep, how.free_r = pose.open, clamp(pose.dive.x, 0.0, 1.0) * (pose.weight > 0.0 and 1.0 or 0.0), bat.a or 0.0
            how.sit = clamp((how.sit or 0.0) - dt / 0.35, 0.0, 1.0)
            how.ground = not air and mode ~= "vault" and vz > -2.5 and not bat.hang
            how.lull = bat.lull
            how.wet, how.load = 0.0, foot.loaded and foot.busy or false
            how.gather = pose.held_at and vise.time.clock() - pose.held_at < 0.12 and pose.held_g or 0.0
            cloth.place, cloth.judge = "foot", not pose.held_at and not foot.busy and not cloth.dies
            -- he stands: how much higher or lower the ground is behind him, where the hem comes to. Looked at now and then
            if how.ground and how.gather <= 0.0 and vx * vx + vy * vy + vz * vz < 1.0 then
                cloth.lies = (cloth.lies or 0.3) - dt
                if cloth.lies <= 0.0 then
                    cloth.lies = 0.6
                    local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
                    local a, b, c = nx, ny, nz
                    if h then
                        local x, y = px + math.sin(h) * 0.5, py - math.cos(h) * 0.5
                        local _, _, z1 = raycast(ped, px, py, pz, px, py, pz - 1.8, 1)
                        local _, _, z2 = raycast(ped, x, y, pz, x, y, pz - 1.8, 1)
                        how.tilt = z1 and z2 and math.abs(z2 - z1) < 0.35 and (z2 - z1) / 0.5 or 0.0
                    end
                    nx, ny, nz = a, b, c
                end
            else how.tilt, cloth.lies = 0.0, 0.3 end
            local start = vise.time.clock()
            local fine_, ok = pcall(work, ped, px, py, pz, vx, vy, vz, dt)
            if not fine_ then broken("step", ok) return end
            cloth.ready = ok == true
            cloth.gun_ = (cloth.gun_ or 1.0) - dt                              -- does his weapon hang on a joint of the cape?
            if cloth.gun_ <= 0.0 then
                local armed = game("WEAPON::IS_PED_ARMED", "h,i32->b", ped, 7) == true
                cloth.gun_, cloth.armed = armed and 0.15 or 0.4, armed
                cloth.dies = game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) == true
                if cloth.armed and first("cape_gun") then
                    local gun = game("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", ped, 0)
                    if gun and vise.native.handle_valid(gun) then
                        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", gun, false)
                        if x and (x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2 < 36.0 then cloth.weapon(ped, x, y, z, px, py, pz) end
                        first("cape_gun", true)
                    end
                end
            end
            if (cloth.frames_ or 0) < 1500 then                                -- once, for the log
                cloth.frames_, cloth.took = (cloth.frames_ or 0) + 1, (cloth.took or 0.0) + vise.time.clock() - start
                if cloth.frames_ == 1500 then log(cloth.report(cloth.took / 1.5)) end
            end
        end
        function cloth.send(rows, weight)
            if not cloth.ready then return end
            if weight >= 0.999 then cloth.arms(rows) end
            cloth.write(weight, cloth.how.load)
            for name, row in pairs(cloth.rows) do rows[name] = row end
        end
        function cloth.on_foot(rows, weight)
            if pose.held_at then weight = clamp(pose.held_w, 0.02, 1.0) elseif not foot.fights and not foot.arm then weight = cloth.nearly(weight) end
            foot.opt.weight = weight
            cloth.send(rows, weight)
        end
        function cloth.foot(ped)
            local fight = bat.fight
            if fight and fight.on and not fight.no then fight.write()          -- a strike is worked out here, as it was before
            elseif bat.on == "foot" and bat.time and bat.moves and not bat.no_arm then throw_arm(bat.rows, false) end      -- and so is the arm that throws
            foot.gain, foot.was = 1.0, nil
            if cloth.ready or foot.fights or foot.arm or fight and fight.on or bat.time then foot.out(ped) end
        end
        -- grapple and glide are switched off (F9): the cape stays cloth, or it would hang on his hands
        function cloth.alone(dt)
            local ped = game("PLAYER::PLAYER_PED_ID", "->h")
            if not ped or not vise.native.handle_valid(ped) or not cloth.wears(ped, dt) then return end
            local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
            if not x then return end
            local car = game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
            if car and vise.native.handle_valid(car) then cloth.seated(ped, false, dt); return end
            local vx, vy, vz = 0.0, 0.0, 0.0
            if cloth.px and not cloth.fresh then vx, vy, vz = (x - cloth.px) / dt, (y - cloth.py) / dt, (z - cloth.pz) / dt end
            cloth.frame(ped, x, y, z, vx, vy, vz, dt)
            foot_step(ped, x, y, z, dt)
            last_ped = ped
        end
        -- In the car he sits on it, in the water it floats. There the car's script may be moving his body, and there is one weight
        -- for all his joints: that script says which ("batman:body"). Without that word the joints are given back, as it always was
        function cloth.seated(ped, swims, dt)
            local how = cloth.how
            local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
            if not x then return end
            local told = pose.held_at and vise.time.clock() - pose.held_at < 0.12
            if not swims and not cloth.partner then
                cloth.away = math.min(1.0, (cloth.away or 0.0) + dt / 0.25)
                if cloth.away >= 1.0 then
                    if pose.on then give_back(ped); pose.on = false end
                    return
                end
            else cloth.away = 0.0 end
            local vx, vy, vz = 0.0, 0.0, 0.0
            if cloth.px and not cloth.fresh then vx, vy, vz = (x - cloth.px) / dt, (y - cloth.py) / dt, (z - cloth.pz) / dt end
            how.open, how.steep, how.free_r, how.ground, how.load, how.wet = 0.0, 0.0, 0.0, false, false, swims and 1.0 or 0.0
            cloth.surf_ = (cloth.surf_ or 0.0) - dt
            if swims and cloth.surf_ <= 0.0 and first("cape_water") then       -- how high the water stands beside him
                cloth.surf_ = 0.1
                how.surf = game("WATER::GET_WATER_HEIGHT", "v3,buf->b", x, y, z + 0.5, hit_b) == true and buffer.readf32(hit_b, 0) - z or nil
                first("cape_water", true)
            end
            local sits = not swims and cloth.sits()
            how.sit = clamp((how.sit or 0.0) + (sits and dt / 0.5 or -dt / 0.35), 0.0, 1.0)
            how.tilt, how.gather = 0.0, told and not swims and pose.held_g or 0.0
            cloth.place, cloth.judge = swims and "foot" or "seat", not swims and not told and how.sit >= 1.0      -- not while he swims, or is on his way in or out
            local fine_, ok = pcall(work, ped, x, y, z, vx, vy, vz, dt)
            if not fine_ then broken("seat", ok) return end
            if ok ~= true then return end
            cloth.opt = cloth.opt or { weight = 1.0, ttl_ms = 400 }
            cloth.opt.weight = told and clamp(pose.held_w, 0.02, 1.0) or cloth.nearly(1.0)
            cloth.write(cloth.opt.weight, false, cloth.away)
            local took, done, what = pcall(vise.anim.pose.set_many, ped, cloth.rows, cloth.opt)
            if took and done ~= false then pose.on = true
            elseif took and what == "bone_not_found" then cloth.lacks("in the car")
            elseif not cloth.said then cloth.said = true; log("cape: in the car it can't be set: " .. string.sub(tostring(took and what or done), 1, 120)) end
        end
        cloth.partner = vise.storage.get("cape_car") == "yes"                   -- the car's script is one that says it
    end
end

-- Every frame. want: nil = blend out, or what he is doing:
--   glide: { angle = flight path (radians), turn = rad/s to the right, height, speed, load }
--   throw: { throw = true, angle, turn, land = 0..1, fall = 0..1, brake }: flying free after a boosted line or falling:
--          stretched out head first, the cape closed. land: he comes round onto his feet; brake: the cape opens for it
--   line:  { pitch, bank (degrees), tuck = 0..1, arm = 0..1 (the arm on the line), flare = 0..1 (ready to stand),
--            hook, px, py, pz, heading: what his arm points at. ground: he still stands. pulled: the line has caught him,
--            go: his speed (vx, vy, vz), feet: 0..1, how much his feet are on the roof already }
local function pose_step(ped, dt, want)
    if pose_dead then return end
    if pose.wait > 0.0 then pose.wait = pose.wait - dt; return end
    local fresh = pose.weight <= 0.0
    if fresh then
        if not want then return end
        if pose.on and foot.gain > 0.0 then pose.weight = BARE end          -- it takes over the cape in mid-swing
        pose.from = nil
        if foot.arm and bat.w > 0.3 or foot.fights and bat.fight.shown_w > 0.3 then      -- and the arm in the middle of a throw, or all of him in a strike
            pose.weight, pose.from, pose.over = 0.66, {}, 0.0
            for name in pairs(POSE) do                                      -- what the throw doesn't move is taken as standing
                local row, i = foot.rows[name], bat.moves.idle[name]
                local r = row and row.rot
                pose.from[name] = r and { r.x, r.y, r.z, r.w } or { i[1], i[2], i[3], i[4] }
            end
        end
        if foot.fights then
            foot.fights = nil
            for name in pairs(bat.fight.rows) do
                foot.rows[name] = nil
                if not POSE[name] then pcall(vise.anim.pose.clear, ped, name) end
            end
        end
        pose.hurry = nil
        if pose.nel and not want.angle then pose.nel.begin(true) end
        pose.time, pose.steep = 0.0, want.angle and clamp((-math.deg(want.angle) - 25.0) / 50.0, 0.0, 1.0) or 0.0
    end
    foot_fade(dt)
    pose.time = pose.time + dt
    local over = want and POSE_IN * (1.0 + 0.5 * pose.steep) or POSE_OUT       -- out of a steep fall it takes longer
    if want and not want.angle then over = want.pulled and 0.16 or pose.nel and 0.14 or 0.10 end    -- the arm has to be up before the hook leaves
    if want and want.throw then over = 0.30 end
    if want then pose.hurry = want.hurry end
    if not want and pose.open > 0.3 then over = POSE_OUT * 2.5 end             -- the cape falls back first, then his arms
    if not want and pose.hurry then over = pose.hurry end                      -- the game's own landing is to be seen
    pose.weight = clamp(pose.weight + (want and dt or -dt) / over, 0.0, 1.0)
    if pose.weight <= 0.0 or not want and foot.ok and pose.open <= 0.0 and pose.weight <= BARE then
        pose.weight = 0.0
        pcall(vise.anim.pose.clear, ped)
        pose.on, pose.open, foot.arm = false, 0.0, nil
        if pose.nel then pose.nel.done() end
        for name in pairs(bat.rows) do foot.rows[name] = nil end
        foot.legs = nil
        return
    end

    -- what the body should do, and then its way there
    local pitch, bank, dive, flare, line, tuck, look, speed = 12.0, 0.0, 0.0, pose.flare.x, pose.line.x, pose.tuck.x * 0.5, 0.0, 12.0
    local ease = BODY_EASE * 0.8
    local open, fall = false, 0.0
    if want and want.angle then
        local deg = math.deg(want.angle)
        local height = want.height
        bank = clamp(want.turn * POSE_BANK, -42.0, 42.0)
        look = clamp(want.turn * 13.0, -18.0, 18.0)
        line, tuck, ease, speed = 0.0, 0.0, BODY_EASE, want.speed or 17.0
        if want.throw then
            local land = smooth(want.land or 0.0)
            fall = want.fall or 0.0
            dive, flare = 1.0, land
            pitch = lerp(clamp(90.0 - deg * 0.95, 8.0, 118.0 + 26.0 * fall), 10.0, land)      -- the steeper he falls, the more he stands on his head
            bank = clamp(bank * (1.0 + 0.5 * fall), -34.0, 34.0) * (1.0 - land)
            ease = BODY_EASE * (1.4 - 0.55 * fall + 1.7 * land)
            open = cape_ok and want.brake == true
        else
            dive = smooth((-deg - 13.0) / 33.0)
            flare = height and pose.time > 0.4 and smooth((8.5 - height) / 7.0) or 0.0
            pitch = lerp(clamp(POSE_PITCH - deg * 0.78, 30.0, 112.0), 14.0, flare)
            bank = bank * (1.0 - flare * 0.7)
            open = cape_ok
        end
    elseif want then
        pitch, bank, line, tuck, flare, speed = want.pitch, want.bank, want.arm or 1.0, want.tuck or 0.0, want.flare or 0.0, want.speed or 0.0
        if want.jolt and want.jolt > 0.0 then                                   -- the line jerks his arm straight, the rest of him comes after
            pose.pitch.v = pose.pitch.v + 115.0 * want.jolt
            pose.elbow.v = pose.elbow.v - 210.0 * math.min(want.jolt, 1.0)
        end
    end
    if fresh then                          -- nothing of it shows yet: straight there
        pose.pitch, pose.bank, pose.dive, pose.flare = at(pitch), at(0.0), at(dive), at(flare)
        pose.line, pose.tuck, pose.look, pose.sweep, pose.legs, pose.trail, pose.bank_was = at(line), at(tuck), at(0.0), at(0.0), at(0.0), at(0.0), 0.0
        pose.fall = at(fall)
        pose.air = at(speed)
        pose.aim, pose.elbow, pose.stand, pose.kick = 0.0, at(3.0), want.ground and 1.0 or 0.0, nil
        pose.hook, pose.new, pose.turn, pose.left_w = nil, true, 0.0, 0.0
        for _, s in ipairs({ "l", "r" }) do pose.tip[s], pose.tail[s] = at(0.0), at(0.0) end
        if pose.nel then
            pose.nel.fresh(want.ground, pitch)
            if pose.nel.given and pose.nel.take_over(ped) then pose.weight = 1.0 end      -- out of the car: from that pose, nothing in between
        end
    end
    if want and not want.angle then        -- on the line he has weight: his body swings past and comes back
        bounce(pose.pitch, pitch, 8.0, 0.42, dt); bounce(pose.bank, bank, 6.5, 0.40, dt)
    else
        follow(pose.pitch, pitch, ease, dt); follow(pose.bank, bank, ease * 0.9, dt)
    end
    -- his legs are heavy: they stay behind when his body turns, swing past it and settle
    bounce(pose.legs, clamp(pose.pitch.v * 0.12, -24.0, 30.0) * (want and not want.angle and 1.0 or 0.35), 8.5, 0.32, dt)
    follow(pose.dive, dive, ease, dt); follow(pose.flare, flare, ease, dt)
    follow(pose.line, line, 9.0, dt); follow(pose.tuck, tuck, 11.0, dt); follow(pose.look, look, 6.0, dt)
    pose.arm = clamp(pose.bank.x / 5.0, -7.0, 7.0)
    follow(pose.fall, fall, 5.0, dt)

    -- glide -> dive -> flare -> on the line -> over the edge
    local d, f, l, k = clamp(pose.dive.x, 0.0, 1.0), clamp(pose.flare.x, 0.0, 1.0), clamp(pose.line.x, 0.0, 1.0), clamp(pose.tuck.x, 0.0, 1.0)
    for name, q in pairs(POSE) do
        local r = pose_rows[name].rot
        local x, y, z, w = q[1] + (q[5] - q[1]) * d, q[2] + (q[6] - q[2]) * d, q[3] + (q[7] - q[3]) * d, q[4] + (q[8] - q[4]) * d
        x, y, z, w = x + (q[9] - x) * f, y + (q[10] - y) * f, z + (q[11] - z) * f, w + (q[12] - w) * f
        if l > 0.0 then x, y, z, w = x + (q[13] - x) * l, y + (q[14] - y) * l, z + (q[15] - z) * l, w + (q[16] - w) * l end
        if k > 0.0 then x, y, z, w = x + (q[17] - x) * k, y + (q[18] - y) * k, z + (q[19] - z) * k, w + (q[20] - w) * k end
        local n = 1.0 / math.sqrt(x * x + y * y + z * z + w * w)
        r.x, r.y, r.z, r.w = x * n, y * n, z * n, w * n
    end
    local hangs = pose.line_arm(want, dt, l)
    -- the air moves him a little, and in a turn the outer arm goes up and he looks where he is going
    local t, free = pose.time, 1.0 - l
    flex("skel_l_upperarm", 0.0, 1.2 * math.sin(t * 2.1) + pose.arm * free, 0.0)
    flex("skel_r_upperarm", 0.0, 1.2 * math.sin(t * 2.1 + 0.5) + pose.arm * free, 0.0)
    flex("skel_l_calf", 0.0, 0.0, 3.0 * math.sin(t * 2.7) - 1.5 + pose.bank.x * 0.12 - math.abs(pose.legs.x) * 0.5)
    flex("skel_r_calf", 0.0, 0.0, 3.5 * math.sin(t * 2.3 + 1.7) - 1.5 - pose.bank.x * 0.12 - math.abs(pose.legs.x) * 0.3)
    local w = clamp(pose.fall.x, 0.0, 1.0) * (1.0 - f) * free
    if w > 0.001 then                    -- in a long fall he is never quite still: the air pulls at his arms, he steers with them and one knee
        local steer = clamp(pose.bank.x / 24.0, -1.0, 1.0)
        flex("skel_l_upperarm", w * 2.0 * math.sin(t * 7.3), w * (7.0 + 5.0 * steer + 2.2 * math.sin(t * 3.1)), w * 2.0 * math.sin(t * 5.1 + 1.0))
        flex("skel_r_upperarm", w * 2.0 * math.sin(t * 6.7 + 2.0), w * (-7.0 + 5.0 * steer - 2.2 * math.sin(t * 2.8 + 0.6)), w * 2.0 * math.sin(t * 5.7))
        flex("skel_l_calf", 0.0, 0.0, -w * (13.0 + 7.0 * steer + 3.0 * math.sin(t * 2.4)))
        flex("skel_r_calf", 0.0, 0.0, -w * (6.0 - 5.0 * steer + 3.0 * math.sin(t * 2.9 + 1.2)))
        flex("skel_neck1", 0.0, 0.0, w * 6.0)
    end
    flex("skel_l_thigh", 0.0, 0.0, pose.legs.x)
    flex("skel_r_thigh", 0.0, 0.0, pose.legs.x * 0.8)
    local nel = pose.nel and pose.nel.on and pose.nel or nil
    if nel then nel.weigh(want and want.go, want and want.heading or pose.yaw or 0.0, dt) end
    flex("skel_neck1", -pose.look.x * 0.5 * free, 0.0, 0.0)
    flex("skel_neck2", -pose.look.x * 0.5 * free, 0.0, 0.0)
    flex("skel_spine4", -pose.look.x * 0.3 * free, 0.0, 0.0)
    local share = smooth(pose.weight)
    pose_opt.weight = share
    if hangs then                                                           -- on the line: the free arm and his head are never quite still
        flex("skel_l_upperarm", 0.0, hangs * 5.0 * math.sin(t * 2.6 + 0.4), hangs * 4.0 * math.sin(t * 1.9))
        flex("skel_l_forearm", 0.0, 0.0, hangs * (6.0 + 5.0 * math.sin(t * 2.2 + 1.0)))
        flex("skel_neck2", 0.0, 0.0, -6.0 * hangs)
        flex("skel_head", 0.0, 0.0, -6.0 * hangs)
    end
    pose.point(dt)
    pose.keep_arms()
    if bat.a > 0.0 then throw_arm(pose_rows, true) end
    if pose.from then                                                       -- out of the throw he was in the middle of
        pose.over = pose.over + dt
        local k, m = smooth(pose.over / 0.16), 1.0 / math.max(share, 0.6)
        for name, f in pairs(pose.from) do
            local r, i = pose_rows[name].rot, bat.moves.idle[name]
            local x, y, z, w = between(f[1], f[2], f[3], f[4], r.x, r.y, r.z, r.w, k)
            r.x, r.y, r.z, r.w = between(i[1], i[2], i[3], i[4], x, y, z, w, 1.0 + (m - 1.0) * (1.0 - k))
        end
        if pose.over >= 0.16 then pose.from = nil end
    end
    if nel then                                                             -- no joint jumps: each goes there with its own weight
        nel.settle(want and not want.angle, bat.a > 0.0, dt)
        nel.jolts(dt)
        local p, b = -math.rad(pose.pitch.x + (nel.waist or 0.0)) / 2, math.rad(pose.bank.x) / 2
        local tx, ty, tz, tw = quat_mul(0.0, math.sin(b), 0.0, math.cos(b), math.sin(p), 0.0, 0.0, math.cos(p))
        nel.feet(want and (want.ground and 1.0 or want.feet) or not want and nel.landing and 1.0 or 0.0, nel.knees(want, dt), tx, ty, tz, tw, dt)
    end

    if bat.hero then bat.hero.put(pose_rows, pose_set, dt, pose.time) end
    if bat.swoop then bat.swoop.put(ped, pose_rows, pose_set, dt, pose.time) end
    -- the cape: it waits until his arms are out, bends against the air when he rolls or pulls up, and falls back first
    if cape_ok then
        pose.opening = open
        if open and (pose.open > 0.0 or share > 0.88) then
            if pose.open <= 0.0 then
                shake(70, 90)
                pose.tip.l.v, pose.tip.r.v = -3.0, -3.0                      -- the first beat goes down
                pose.sweep.v = 1.6
            end
            pose.open = math.min(1.0, pose.open + dt / CAPE_OPEN)
        elseif not open then
            pose.open = math.max(0.0, pose.open - dt / CAPE_CLOSE)
        end
        local roll = clamp((pose.bank.x - pose.bank_was) / dt, -160.0, 160.0) / 160.0
        local load = want and want.load or 0.0
        for _, s in ipairs(SIDES) do
            local side = s == "l" and -1.0 or 1.0
            bounce(pose.tip[s], clamp(0.16 * load + side * 0.26 * roll, -0.40, 0.42), 9.0, 0.45, dt)
            bounce(pose.tail[s], clamp(0.09 * load + side * 0.14 * roll, -0.24, 0.24), 7.0, 0.5, dt)
        end
        bounce(pose.sweep, 0.0, 9.0, 0.5, dt)
        follow(pose.trail, (l > 0.01 or want and want.throw) and want and clamp(speed / 24.0, 0.0, 1.0) or 0.0, 6.0, dt)
        if pose.cloth and pose.cloth.on then pose.cloth.send(pose_set, share)
        else cape_step(pose.open, share, d, f, speed, clamp(pose.trail.x, 0.0, 1.0), clamp(pose.fall.x, 0.0, 1.0), dt) end
        if not pose.cape_rows and not (pose.cloth and pose.cloth.on) then
            for name, row in pairs(cape_rows) do pose_set[name] = row end
            pose.cape_rows = true
        end
    end
    pose.bank_was = pose.bank.x

    -- the whole body: tip forward, then lean. Hips and spine both hang off the root, so both get it. (After the cape: its
    -- bones hang on his chest and hands, so they come along by themselves.)
    local p, b = -math.rad(pose.pitch.x + 1.2 * math.sin(t * 1.6)) / 2, math.rad(pose.bank.x + 1.6 * math.sin(t * 1.15)) / 2
    local tx, ty, tz, tw = quat_mul(0.0, math.sin(b), 0.0, math.cos(b), math.sin(p), 0.0, 0.0, math.cos(p))
    for _, name in ipairs({ "skel_pelvis", "skel_spine_root" }) do
        local r = pose_rows[name].rot
        if nel and nel.waist and name == "skel_pelvis" then                    -- his hips come after his chest
            local a = p - math.rad(nel.waist) / 2
            tx, ty, tz, tw = quat_mul(0.0, math.sin(b), 0.0, math.cos(b), math.sin(a), 0.0, 0.0, math.cos(a))
        elseif nel then tx, ty, tz, tw = quat_mul(0.0, math.sin(b), 0.0, math.cos(b), math.sin(p), 0.0, 0.0, math.cos(p)) end
        r.x, r.y, r.z, r.w = quat_mul(tx, ty, tz, tw, r.x, r.y, r.z, r.w)
    end
    if bat.hero then bat.hero.waist(pose_rows) end
    if bat.swoop then bat.swoop.waist(pose_rows) end

    local ok, done, why = pcall(vise.anim.pose.set_many, ped, pose_set, pose_opt)
    if ok and done == false and why == "bone_not_found" and pose.cloth and pose.cloth.on then pose.cloth.lacks("in the air"); return end
    if ok and done == false and why == "bone_not_found" and pose.cape_rows then
        for name in pairs(cape_rows) do pose_set[name] = nil end
        cape_ok, pose.cape_rows, pose.open = false, false, 0.0
        log("cape: this character doesn't have the bones for it")
        return
    end
    if ok and done == false and why == "bone_not_found" and pose_set["skel_l_finger00"] then
        for name in pairs(pose_rows) do if string.find(name, "finger", 1, true) then pose_set[name] = nil end end
        log("pose: this character has other fingers, so they stay as they are")
        return
    end
    if not ok or done == false then                  -- try again in a moment; the log says why, once per reason
        local reason = tostring(ok and why or done)
        pose.wait, pose.weight, pose.open = 1.5, 0.0, 0.0
        if not complained[reason] then complained[reason] = true; log("pose: could not be set: " .. string.sub(reason, 1, 150)); say("Glide pose not available") end
        return
    end
    pose.on = true
    if pose.open >= 1.0 and share >= 1.0 and not (pose.cloth and pose.cloth.on) then cape_look(ped, dt) end
end
if not (vise.anim and vise.anim.pose and vise.anim.pose.set_many) then
    pose_dead = "this VISE has no pose functions"
    log("pose: " .. pose_dead)
end

-- ===== the three sounds =====
-- They play through the script loader's own sound player, next to the game's sound. It can't change the loudness of a sound
-- that is already playing, but it does make sounds quieter with distance: so his ears are put at one spot, and every sound
-- sits straight ahead of them, closer or further away. That is the volume knob, and all fades are made with it.
--
-- There is one place to be heard from, and one sound in it at a time:
--    the hook     takes it the moment it is fired; a wind that was playing is silent from that very frame
--    glide wind   only while he glides
--    dive wind    only while he falls with the cape closed (not on the last metres, where the cape catches him)
-- A wind starts only when the place is empty: the other wind has faded out, the hook has ended or faded.
local AUDIO = vise.audio
local FAR_OFF = { near = 1.0, far = 4000.0, volume = 1.0 }
local WINDS = {
    mix = 1.4,                           -- seconds the end of a wind file and its own next start run together
    glide = { file = WIND_SOUND, seconds = WIND_SECONDS, volume = WIND_VOLUME, rise = WIND_IN, fall = WIND_OUT, floor = 0.32, from = 7.0, span = 25.0 },
    dive = { file = DIVE.SOUND, seconds = DIVE.SECONDS, volume = DIVE.VOLUME, rise = DIVE.IN, fall = DIVE.OUT, floor = 0.22, from = 8.0, span = 30.0 },
}
local sound = { ok = AUDIO ~= nil and AUDIO.play_at ~= nil and AUDIO.move ~= nil, ready = 0, hook = nil, hook_time = 0.0, hook_gain = 1.0,
    track = nil, wind = {}, level = 0.0, seen = 0.0, again = 0.0, timer = -1, still = 0.0 }
local function clock() return vise.time and vise.time.clock and vise.time.clock() or os.clock() end

local function start_sound(file, volume, gain)
    if not sound.ok or volume <= 0.0 then return nil end
    FAR_OFF.volume = math.min(volume, 4.0)
    local fine, id = pcall(AUDIO.play_at, file, 0.0, 1.0 / clamp(gain, 0.0008, 1.0), 0.0, FAR_OFF)
    if fine and id then return id end
    if not complained[file] then complained[file] = true; log("sound: can't play " .. file .. (fine and "" or ": " .. string.sub(tostring(id), 1, 100))) end
    return nil
end
local function set_gain(id, gain) return AUDIO.move(id, 0.0, 1.0 / clamp(gain, 0.0008, 1.0), 0.0) end

local function hush()                    -- everything off, at once
    if sound.hook then AUDIO.stop(sound.hook); sound.hook = nil end
    for i = #sound.wind, 1, -1 do AUDIO.stop(sound.wind[i].id); sound.wind[i] = nil end
    sound.level, sound.track = 0.0, nil
end

-- Called once for every hook that is really fired, on that very frame. If the last one is still ringing out, it ends here:
-- there is never more than one. The bang of the hook covers the end of the wind.
local function hook_sound()
    for _, w in ipairs(sound.wind) do set_gain(w.id, 0.0); w.silent = true end
    sound.level = 0.0
    if sound.hook then AUDIO.stop(sound.hook) end
    sound.hook, sound.hook_time, sound.hook_gain = start_sound(HOOK_SOUND, HOOK_VOLUME * pose.sw.hook, 1.0), 0.0, 1.0
end

-- In the first two frames after loading: opens the sound player and reads the files, silently, so that the first grapple,
-- glide or dive doesn't have to wait for the disk.
local function sound_open()
    sound.ready = sound.ready + 1
    if sound.ready == 1 then
        pcall(AUDIO.listener, 0.0, 0.0, 0.0, 0.0)
        sound.test = {}
        for _, f in ipairs({ HOOK_SOUND, WIND_SOUND, DIVE.SOUND }) do sound.test[#sound.test + 1] = start_sound(f, 0.0001, 0.0) end
    elseif sound.test then
        for _, id in pairs(sound.test) do AUDIO.stop(id) end
        sound.test = nil
    end
end

-- Every frame, whatever he does. want: "glide", "dive" or nil. line: the grapple line is out.
local function sound_step(want, line, speed, dt)
    if not sound.ok then return end
    sound.seen = clock()
    if not want and not sound.hook and #sound.wind == 0 then sound.level, sound.track = 0.0, nil; return end       -- nothing plays, nothing to do

    -- the game is paused, but scripts still run: its own clock stands still
    local now = game("MISC::GET_GAME_TIMER", "->i32")
    if now and now == sound.timer then sound.still = sound.still + dt else sound.still = 0.0 end
    sound.timer = now
    if sound.still > 0.25 then hush(); return end

    -- the hook: plays to its end, but the winch doesn't go on humming without a line, and it makes way for a wind
    if sound.hook then
        sound.hook_time = sound.hook_time + dt
        if not line and (sound.hook_time > 0.6 or want and sound.hook_time > 0.15) then sound.hook_gain = sound.hook_gain - dt / (want and 0.18 or 0.30) end
        if sound.hook_gain <= 0.0 then
            AUDIO.stop(sound.hook)
            sound.hook = nil
        elseif sound.hook_gain < 1.0 then
            if not set_gain(sound.hook, sound.hook_gain * sound.hook_gain) then sound.hook = nil end
        elseif sound.hook_time > 0.6 and not AUDIO.playing(sound.hook) then
            sound.hook = nil
        end
    end

    -- the wind: louder the faster he goes. Every fade starts from where the loudness is now, so nothing ever clicks or jumps
    local wind = sound.wind
    local on = want ~= nil and want == sound.track and not sound.hook
    local t = WINDS[sound.track or want or "glide"]
    if on then
        sound.level = sound.level + clamp(t.floor + (1.0 - t.floor) * clamp((speed - t.from) / t.span, 0.0, 1.0) - sound.level, -dt / 0.8, dt / t.rise)
    else
        sound.level = math.max(0.0, sound.level - dt / (want and SWITCH_OUT or t.fall))
        if sound.level <= 0.0 then
            for i = #wind, 1, -1 do                             -- first silent, then, one frame later, really off: no click
                local w = wind[i]
                if w.silent then AUDIO.stop(w.id); wind[i] = nil else set_gain(w.id, 0.0); w.silent = true end
            end
            if #wind == 0 then sound.track = not sound.hook and want or nil end                 -- the place is empty: from the next frame the other one may start
            return
        end
    end
    for i = #wind, 1, -1 do
        local w = wind[i]
        w.silent = false
        w.time = sound.seen - w.start                                                          -- real time: the file doesn't wait for a slow frame
        local fade = (w.first and 1.0 or math.sin(math.min(1.0, w.time / WINDS.mix) * math.pi / 2))
            * math.cos(clamp((w.time - (t.seconds - WINDS.mix)) / WINDS.mix, 0.0, 1.0) * math.pi / 2)
        if not set_gain(w.id, sound.level * fade) then table.remove(wind, i) end               -- it has played to its end
    end
    local last = wind[#wind]
    if on and #wind < 2 and (not last or last.time > t.seconds - WINDS.mix) and sound.seen > sound.again then
        local id = start_sound(t.file, t.volume * (t == WINDS.dive and pose.sw.wind_dive or pose.sw.wind_glide), 0.0)
        if id then wind[#wind + 1] = { id = id, start = sound.seen, time = 0.0, first = last == nil }
        else sound.again = sound.seen + 3.0 end                                                -- no file or no sound device: not every frame
    end
end

-- ===== the stick =====
-- right and forward are positive; the keys count as a full push
local function stick()
    local x, y = vise.input.pad_axis("LX") or 0.0, vise.input.pad_axis("LY") or 0.0
    if math.abs(x) < 0.12 then x = 0.0 end
    if math.abs(y) < 0.12 then y = 0.0 end
    if vise.input.is_down("D") then x = 1.0 elseif vise.input.is_down("A") then x = -1.0 end
    if vise.input.is_down("W") then y = 1.0 elseif vise.input.is_down("S") then y = -1.0 end
    return x, y
end

-- ===== which way he looks =====
-- Always the way he flies. But that way can jump: thrown back off a wall, off a swing to the side, the cape opened in a fall
-- straight down. His body doesn't jump with it, it comes round in less than half a second. pose.yaw: how he was turned last,
-- pose.round: how far he still has to come round
function pose.come(h)                    -- from now on he flies this way: the degrees he has to come round, for the log ("" = none)
    local was = pose.yaw
    if mode == "idle" then was, pose.round = last_ped and game("ENTITY::GET_ENTITY_HEADING", "h->f32", last_ped) or nil, nil; pose.yaw = was end
    local d = was and wrap(was - h) or 0.0
    if not pose.round and math.abs(d) < 0.3 then return "" end
    pose.round = { x = d, v = pose.round and pose.round.v or 0.0 }
    return math.abs(d) < 0.3 and "" or string.format(", turns round by %.0f", math.abs(math.deg(d)))
end
function pose.face(ped, h, dt, line)     -- line: on the rope he turns as fast as the rope wants
    local o = pose.round
    if not line and pose.yaw then        -- his way is bent faster than anybody can turn: the same
        local d = wrap(h + (o and o.x or 0.0) - pose.yaw)
        if math.abs(d) > math.max(0.3, 9.0 * dt) then
            o = { x = wrap(pose.yaw - h), v = o and o.v or 0.0 }
            pose.round, pose.bent = o, d
        end
    end
    if o then
        h = wrap(h + follow(o, 0.0, 11.0, dt))
        if math.abs(o.x) < 0.004 and math.abs(o.v) < 0.05 then pose.round = nil end
    end
    pose.yaw = h
    face(ped, h)
end
-- One line in the log for every glide or throw (f) in which something is wrong: the game has turned him or lets him go limp, his
-- body isn't where it was sent, or the stick is held to one side and his way doesn't turn
function pose.watch(ped, f, rx, dt, wall)
    if f.told and f.faced then return end
    local why = pose.bent and string.format("his way was bent by %.0f in one frame", math.abs(math.deg(pose.bent))) or nil
    local yaw = pose.yaw
    pose.bent = nil
    if yaw and not f.told and f.time > 0.05 then
        local h = not pose.round and game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
        local off = h and math.abs(math.deg(wrap(h - yaw))) or 0.0
        f.off_ = off > 10.0 and (f.off_ or 0) + 1 or 0
        if not why and f.off_ > 2 then why = string.format("the game has turned him by %.0f", off) end
        local b = foot.bones
        if not why and b and pose.weight >= 1.0 then       -- from shoulder to shoulder: across the way he looks
            local ax, ay = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, b[1])
            local bx, by = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, b[2])
            if ax and bx and (bx - ax) ^ 2 + (by - ay) ^ 2 > 0.02 then
                off = math.abs(math.deg(wrap(math.atan2(by - ay, bx - ax) - yaw)))
                f.odd = off > 75.0 and (f.odd or 0) + 1 or 0
                if f.odd > 1 then why = string.format("his body is turned %.0f from where it was sent", off) end
            end
        end
        if not why and game("PED::IS_PED_RAGDOLL", "h->b", ped) == true then why = "the game lets him go limp"; renew = 0.0 end
    end
    local side = math.abs(rx) > 0.6 and (rx > 0 and 1.0 or -1.0) or 0.0
    local way = math.atan2(-rvx, rvy)
    if f.side_ ~= side then f.side_, f.push_, f.way_ = side, 0.0, nil end
    f.push_ = (f.push_ or 0.0) + dt
    if side ~= 0.0 and f.push_ > 0.6 then                  -- by then a turn to the other side is over
        if not f.way_ then f.way_, f.wall_ = way, false end
        f.wall_ = f.wall_ or wall
    end
    local cam, face_ = nil, nil                            -- face_: not a mistake, so it has a line of its own
    if not why and f.way_ and f.push_ > 1.0 then           -- 0.4 s of it is 30 degrees
        local got = -math.deg(wrap(way - f.way_)) * side
        cam = camera()
        if got < 6.0 then why = string.format("stick to the side, but his way turns by %.0f%s", got, f.wall_ and ", a wall is close" or "")
        elseif not f.faced and cam and yaw and math.cos(cam.heading - yaw) < -0.5 then face_ = "he is steered while the camera looks at his face, so in the picture left is right" end
        f.push_, f.way_ = 0.6, nil
    end
    if f.told then why = nil end
    if why then f.told = true elseif face_ then f.faced, why = true, face_ else return end
    cam = cam or camera()
    log(string.format("%s, %.1f s in, %.1f s after the grapple: %s. Looks %.0f, flies %.0f, camera %.0f, lean %.0f, stick %.1f, %.0f ms", mode, f.time, math.min(99.0, meter.now() - (pose.hooked or -99.0)),
        why, math.deg(yaw or 0.0), math.deg(way), cam and math.deg(cam.heading) or 0.0, pose.bank.x, rx, dt * 1000.0))
end

-- ===== glide: a simple glider. Diving turns height into speed, pulling up turns it back =====
local function start_glide(ped, cam, vx, vy, vz, from, steep)
    -- it goes on exactly the way he is moving, so opening the cape is never a jolt: at most START_CLIMB upwards, never faster
    local flat = math.sqrt(vx * vx + vy * vy)
    local v = math.sqrt(flat * flat + vz * vz)
    local angle = math.atan2(vz, math.max(flat, 0.5))
    local top = math.rad(steep or START_CLIMB)
    if angle > top then
        angle = top
        v = math.min(v, flat * math.cos(top) + vz * math.sin(top))
    end
    glide = {
        v = clamp(v, 5.0, math.max(GLIDE_MAX, pose.nel and pose.nel.sure and from == "fall" and math.min(v, 60.0) or 0.0)), top = pose.nel and pose.nel.sure and from == "fall" and math.max(GLIDE_MAX, math.min(v, 60.0)) or GLIDE_MAX, low = clamp(v, 5.0, 11.0),
        angle = at(math.max(angle, -math.rad(78))), turn = at(0.0), sx = at(0.0), sy = at(0.0),
        heading = (flat > 3.0 or throw and throw.wall and throw.time < 1.5 and flat > 0.5) and math.atan2(-vx, vy) or cam and cam.heading or 0.0,
        from = { vx, vy, vz }, time = 0.0, report = 0.0, slow = 0.0, carry = 0.0, coords = carry_known, wall = 0.0,
    }
    if glide.coords then glide.carry = 1.0 end
    local round = pose.come(glide.heading)
    mode, zip, throw = "glide", nil, nil
    pose_show = false
    log(string.format("glide from %s at %.0f m/s, path %.0f degrees%s", from, v, math.deg(glide.angle.x), round))
end

-- something in the way: how hard to turn and to which side (right is positive), or "hit"
local function dodge(ped, px, py, pz, g, flat, sink, cam)
    local fx, fy = -math.sin(g.heading), math.cos(g.heading)
    local reach = 2.2 + flat * 0.55
    local dz = clamp(sink / math.max(flat, 1.0), -0.6, 0.6) * reach * 0.5
    local hx, hy, _, dist = raycast(ped, px, py, pz, px + fx * reach, py + fy * reach, pz + dz)
    if not hx then g.side = nil; return nil end
    if nx and nz > 0.55 then return nil end                          -- a roof or the street: the landing deals with it
    local bx, by = nx, ny
    local into, along = 1.0, 0.0                                     -- how squarely he meets it, and which way it leads on
    if nx then
        local l = math.max(0.05, math.sqrt(nx * nx + ny * ny))
        local ax, ay = nx / l, ny / l
        into = clamp(-(fx * ax + fy * ay), 0.0, 1.0)
        along = fx * ay - fy * ax                                    -- > 0: he slides along it to the left of its face
        along = along > 0 and -1.0 or 1.0
        if into > 0.96 then along = 0.0 end
    else
        along = 0.0
    end
    if into > 0.9 and math.abs(g.sx.x) > 0.5 then                    -- nearly square on and he steers: that side, if there is room
        local s = g.sx.x > 0 and 1.0 or -1.0
        if g.side ~= s and dist > 1.5 + flat * 0.4 then
            local a = g.heading - s * 0.9
            local _, _, _, d = raycast(ped, px, py, pz, px - math.sin(a) * reach, py + math.cos(a) * reach, pz)
            if not d or d > reach * 0.6 then along = s end
        elseif g.side == s then along = s end
    end
    if along == 0.0 then                                             -- square on: the side with more room
        if not g.side then
            local free = {}
            for i, s in ipairs({ -1.0, 1.0 }) do
                local a = g.heading - s * 0.9
                local _, _, _, d = raycast(ped, px, py, pz, px - math.sin(a) * reach, py + math.cos(a) * reach, pz)
                free[i] = d or reach * 1.2
            end
            g.side = free[1] > free[2] and -1.0 or 1.0
        end
        along = g.side
    else
        g.side = along
    end
    if dist < 1.0 + flat * 0.03 and into > 0.45 then return "hit", bx, by end
    local urgent = clamp(1.25 - dist / reach, 0.0, 1.0)
    return along * urgent * (1.2 + 3.4 * into), nil, nil, dist
end

local function glide_step(ped, cam, px, py, pz, height, ground, dt)
    local g = glide
    g.time = g.time + dt
    if height and height < 0.7 and g.time > 0.2 then            -- touch down, keeping a few steps of speed
        local f = math.min(g.v * 0.4, 4.0)
        shake(110, 120)
        stand(ped, px, py, ground, -math.sin(g.heading) * f, math.cos(g.heading) * f)
        if pose.nel then pose.nel.dip(ped, clamp(12.0 - rvz * 2.0 + g.v * 0.6, 14.0, 30.0)) end
        go_idle("landed")
        bat.touch(ped, "glide", px, py, ground, rvx, rvy)
        return
    end
    local rx, ry = stick()
    local sx, sy = follow(g.sx, rx, STICK_EASE, dt), follow(g.sy, ry, STICK_EASE, dt)
    local flat = math.cos(g.angle.x) * g.v
    local sink = math.sin(g.angle.x) * g.v
    if bat.hero then                                            -- from high up: he closes the cape and drops onto one knee
        local x, y, z = bat.hero.over(ped, g, px, py, pz, height, sink, ry < -0.3)
        if x then g.bump, g.hero = { x, y, z }, true; return end
    end

    -- steering: the stick turns him; hands off, he slowly comes round to where the camera looks
    local turn = sx * STEER
    if rx == 0.0 and cam then
        turn = turn - clamp(wrap(cam.heading - g.heading) * 1.15, -0.85, 0.85) * (1.0 - math.min(1.0, math.abs(sx) * 3.0)) * (bat.steer or 1.0)
    end
    local ease = TURN_EASE
    local push, wx, wy = dodge(ped, px, py, pz, g, flat, sink, cam)
    if push == "hit" then                                       -- too late to turn: he pushes off and falls free
        shake(120, 160)
        g.bump = { wx and wx * 3.0 or math.sin(g.heading) * 3.0, wy and wy * 3.0 or -math.cos(g.heading) * 3.0, 1.0 }
        return
    elseif push then
        turn, ease = clamp(push + turn * 0.3, -4.0, 4.0), 11.0
        g.wall = g.wall + dt
    end
    follow(g.turn, turn, ease, dt)
    g.heading = wrap(g.heading - g.turn.x * dt)

    -- the path he aims for; the camera's own tilt is left out, the game tips it down in every fall
    local want = -math.rad(GLIDE_ANGLE)
    if sy > 0 then want = want - (math.rad(DIVE_ANGLE) + want) * sy
    elseif sy < 0 then want = want - (math.rad(CLIMB_ANGLE) - want) * sy end
    want = want - math.rad(3.5) * math.min(1.5, math.abs(g.turn.x) / STEER)                    -- a turn costs height
    if g.v < 13.0 then want = math.min(want, math.rad((g.v - 11.0) * 4.0 - GLIDE_ANGLE)) end   -- too slow to climb
    if height and height < 11.0 then want = math.max(want, -math.rad(4.0 + height * 2.6)) end  -- flare
    follow(g.angle, want, PATH_EASE, dt)

    -- speed: height into speed and back, air drag, and he slows down for the last metres
    g.low = math.min(11.0, g.low + 14.0 * dt)
    local slow = height and height < 7.0 and g.v > 9.0 and (g.v - 9.0) * 1.1 * (1.0 - height / 7.0) or 0.0
    g.v = g.v + (-G * math.sin(g.angle.x) - DRAG * g.v * g.v - slow) * dt
    g.top = math.max(GLIDE_MAX, math.min(g.top, g.v))                      -- faster than a dive only as long as he brings it along
    g.v = clamp(g.v, math.min(g.low, 8.0), g.top)
    if g.v < g.low then g.v = math.min(g.low, g.v + 16.0 * dt) end
    sink = math.max(math.sin(g.angle.x) * g.v, -SINK_MAX)
    if height then sink = math.max(sink, -math.max(2.0, height * 2.2)) end
    flat = math.cos(g.angle.x) * g.v
    local fx, fy = -math.sin(g.heading), math.cos(g.heading)

    -- the first moment runs over from the way he was moving
    local vx, vy, vz = fx * flat, fy * flat, sink
    if g.time < 0.4 then
        local k = smooth(g.time / 0.4)
        vx, vy, vz = lerp(g.from[1], vx, k), lerp(g.from[2], vy, k), lerp(g.from[3], vz, k)
    end

    -- does he really move? if not, the game holds him, and the script carries him instead
    local ahead = rvx * fx + rvy * fy
    if not g.coords then
        local asked = g.out and g.out[1] * fx + g.out[2] * fy or 0.0
        g.slow = (g.time > 0.25 and asked > 5.0 and ahead < asked * 0.55) and g.slow + dt or 0.0
        if g.slow > 0.12 then
            g.coords, carry_known = true, true
            vise.storage.set("carry", "yes")
            g.carry = clamp(ahead / math.max(flat, 1.0), 0.0, 1.0)
            log("the game holds him back: carrying him, from now on from the start")
        end
    end
    if g.coords then
        g.carry = math.min(1.0, g.carry + dt / 0.35)            -- and gets up to speed again without a jerk
        local k = smooth(g.carry)
        local mx, my, mz = vx * k * dt, vy * k * dt, vz * dt
        local step = math.sqrt(mx * mx + my * my)
        if step > 0.001 then                                    -- never into a wall
            local ux, uy = mx / step, my / step
            local hx, _, _, dist = raycast(ped, px, py, pz, px + ux * (step + 0.8), py + uy * (step + 0.8), pz)
            if hx and not (nx and nz > 0.55) then
                local ok = math.max(0.0, dist - 0.75)
                if nx then                                      -- slide along it
                    local l = math.max(0.05, math.sqrt(nx * nx + ny * ny))
                    local into = (mx * nx + my * ny) / l
                    if into < 0 then mx, my = mx - nx / l * into, my - ny / l * into end
                    step = math.sqrt(mx * mx + my * my)
                    if step > 0.001 and raycast(ped, px, py, pz, px + mx / step * (step + 0.7), py + my / step * (step + 0.7), pz) then mx, my = 0.0, 0.0 end
                else
                    mx, my = ux * math.min(step, ok), uy * math.min(step, ok)
                end
            end
        end
        local z = pz + mz
        if ground then z = math.max(z, ground + FEET) end
        place(ped, px + mx, py + my, z)
        velocity(ped, 0.0, 0.0, 0.0)          -- he is being moved already; any speed on top would count twice
    else
        velocity(ped, vx, vy, vz)
    end
    g.out = { vx, vy, vz }
    local load = clamp(g.angle.v * g.v / G + math.abs(g.turn.x) * flat / G * 0.5, -1.0, 2.0)
    pose_step(ped, dt, { angle = math.atan2(sink, math.max(flat, 1.0)), turn = g.turn.x, height = height, speed = g.v, load = load })
    pose.watch(ped, g, rx, dt, push ~= nil)
    pose.face(ped, g.heading, dt)
    status = string.format("GLIDE  %d km/h", math.floor(g.v * 3.6 + 0.5))
    g.report = g.report + dt
    if g.report > 2.0 then
        g.report = 0.0
        log(string.format("glide wants %.0f/%.0f, does %.0f/%.0f, height %.0f, stick %.1f/%.1f%s", flat, sink,
            math.sqrt(rvx * rvx + rvy * rvy), rvz, height or -1, rx, ry, g.coords and ", carried" or ""))
    end
end

local held = 0.0                         -- X / space, and a moment longer: a dropped button frame must not end a glide

-- ===== grapple =====
local function fire(ped, px, py, pz)
    local cam = camera()
    if not cam then return end
    -- where it goes: scripts\lib\batman_hook.luau, the same search as for the mark
    if not bat.hook then say("Grapple: batman_hook.luau is missing"); return end
    local f, q = bat.hook.find(ped, px, py, pz, cam)
    if not f and (ray_state ~= "off" or not q) then say("Nothing in range"); log("nothing in range"); return end
    if not f then local d = 40.0; f = { x = q.x + q.fx * d, y = q.y + q.fy * d, z = q.z + math.max(q.fz * d, 4.0), dx = q.fx, dy = q.fy, kind = "wall" } end
    local hx, hy, hz, dx, dy, kind, land, nux, nuy = f.x, f.y, f.z, f.dx, f.dy, f.kind, f.land, f.nx, f.ny
    local l = nux and math.sqrt(nux * nux + nuy * nuy) or 0.0
    local tx, ty, tz = hx - px, hy - py, hz - pz
    local dist = math.sqrt(tx * tx + ty * ty + tz * tz)
    if dist < 4.0 then say("Too close"); return end
    -- he starts with the speed he has: out of a run, a fall or a glide
    local vx, vy, vz = rvx, rvy, rvz
    if mode == "glide" and glide and glide.out then vx, vy, vz = glide.out[1], glide.out[2], glide.out[3] end
    if mode == "throw" and throw then vx, vy, vz = throw.vx, throw.vy, throw.vz end
    local speed = math.sqrt(vx * vx + vy * vy + vz * vz)
    if speed > 45.0 then vx, vy, vz = vx / speed * 45.0, vy / speed * 45.0, vz / speed * 45.0 end
    local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    -- the hook leaves his hand where the animation says so. In the air he has the hand up already, so it starts further on
    local from, wait = 0.0, ARM_UP
    if pose.fire then
        local high = below(ped, px, py, pz)
        if mode ~= "idle" or not high or high > 0.9 then from = bat.moves.map.grapple_fire.from end
        wait = pose.fire.marks.shot - from
    end
    zip = {
        x = hx, y = hy, z = hz, x0 = px, y0 = py, z0 = pz, total = dist, vx = vx, vy = vy, vz = vz, kind = kind, land = land,
        time = 0.0, from = from, wait = wait, fly = wait + clamp(dist / HOOK_SPEED, 0.07, 0.36), pull = 0.0, best = dist, stuck = 0.0, long = dist,
        heading = h or math.atan2(-tx, ty), sx = at(0.0), pitch = 0.0, bank = 0.0,
        top = clamp(17.0 + dist * 0.27, 20.0, WINCH_SPEED), swing = false, free = false, back = 0.0, spot = 0.0, reel = 0.0, reach = land and 1.1 or 1.8,
        ax = dx, ay = dy, lift = 0.0, kick = 0.0, jolt = 0.0, boosting = false,
        wx = l > 0.3 and nux / l or -dx, wy = l > 0.3 and nuy / l or -dy,
    }
    bat.try(bat.quick, ped)
    if mode == "glide" and glide then zip.heading = pose.round and pose.yaw or glide.heading end
    if pose.nel then pose.nel.fire(ped, zip, pose.on and pose.weight > 0.0) end
    if f.e then zip.bite = { f.mx, f.my, f.mz }; bat.hook.hold(zip, f) end
    pose.round = nil
    mode, glide, throw, status = "zip", nil, nil, nil
    say("Grapple  -  hold X / SPACE: boost")
    log(string.format("grapple %.0f m, %s%s, at %.0f m/s", dist, f.e and (f.car and "vehicle, " or "moving thing, ") .. (land and "onto it" or "to it") or kind, f.helped and " (aim help)" or "", speed))
end

-- an edge under his feet: up onto it within a few frames, not in one
local function step_up(zz, pz, ground, dt)
    return math.min(ground + FEET + 0.05, math.max(zz, pz, ground + FEET - 1.1) + 16.0 * dt)
end

-- moving him by hand: along a corner that is in the way, or up it, never through it. s carries his speed.
local function carry(ped, s, px, py, pz, x, y, zz, climb, dt)
    local mx, my, mz = x - px, y - py, zz - pz
    local step = math.sqrt(mx * mx + my * my + mz * mz)
    if step > 0.001 then
        local reach = step + 0.8
        local hx, _, _, far = raycast(ped, px, py, pz, px + mx / step * reach, py + my / step * reach, pz + mz / step * reach)
        if hx then
            if nx then
                local into = s.vx * nx + s.vy * ny + s.vz * nz
                if into < 0 then s.vx, s.vy, s.vz = s.vx - nx * into, s.vy - ny * into, s.vz - nz * into end
            else
                s.vx, s.vy = s.vx * 0.3, s.vy * 0.3
            end
            if climb then s.vz = math.min(12.0, s.vz + 30.0 * dt) end
            s.touch = 0.25
            local k = math.max(0.0, far - 0.75) / step
            if k < 1.0 then x, y, zz = px + mx * k, py + my * k, pz + mz * k end
            local vv = math.sqrt(s.vx * s.vx + s.vy * s.vy + s.vz * s.vz)
            local rest = dt * (1.0 - math.min(1.0, k))                                       -- what is left of this frame goes along the wall
            if vv > 0.1 and not raycast(ped, x, y, zz, x + s.vx / vv * (vv * rest + 0.6), y + s.vy / vv * (vv * rest + 0.6), zz + s.vz / vv * (vv * rest + 0.6)) then
                x, y, zz = x + s.vx * rest, y + s.vy * rest, zz + s.vz * rest
            end
            return x, y, zz, true
        end
        -- just off a wall: his feet have to be over the edge too before he goes on
        if s.touch and s.touch > 0.0 then
            s.touch = s.touch - dt
            local flat = math.sqrt(mx * mx + my * my)
            if flat > 0.001 then
                local r = flat + 0.6
                if raycast(ped, px, py, pz - 0.9, px + mx / flat * r, py + my / flat * r, pz - 0.9) then return px, py, climb and math.max(zz, pz + 4.0 * dt) or zz, false end
            end
        end
    end
    return x, y, zz, false
end

-- Flying free: thrown off the top of a boosted line, off a swing, or let go. He is carried here too, because the game
-- would stop him in the air. ox..oz: his speed until now, vx..vz: the speed he is thrown with, over: seconds until the cape
-- may open.
local function start_throw(ox, oy, oz, vx, vy, vz, why, over, loose)
    local h, flat = math.atan2(-vx, vy), math.sqrt(vx * vx + vy * vy)
    if flat < 1.0 then                                              -- straight down: that is no way to look, he stays as he is
        if mode == "idle" then h = last_ped and game("ENTITY::GET_ENTITY_HEADING", "h->f32", last_ped) or h else h = pose.yaw or h end
    end
    if mode == "zip" then pose.hooked = meter.now() end
    local round = pose.come(h)
    throw = { loose = loose, free = loose, land = 0.0, sy = at(0.0), fall = 0.0, vx = ox, vy = oy, vz = oz, tx = vx, ty = vy, tz = vz, ox = ox, oy = oy, oz = oz, time = 0.0, over = over,
        heading = h, sx = at(0.0), other = flat > 1.0 and ox * ox + oy * oy > 1.0 and math.abs(wrap(h - math.atan2(-ox, oy))) > 0.3 }
    mode, zip, vault, glide, status = "throw", nil, nil, nil, nil
    log(string.format("%s: from %.0f to %.0f m/s, %.0f of it up%s", why, math.sqrt(ox * ox + oy * oy + oz * oz), math.sqrt(vx * vx + vy * vy + vz * vz), vz, round))
end

-- the end of a boosted line: on, up and forward, over the edge, where the line was going or where the camera looks
local function launch(ped, cam, px, py, pz)
    local z = zip
    local dx, dy, dz = z.x - px, z.y - py, z.z - pz
    local ahead = math.atan2(-z.ax, z.ay)
    if dx * dx + dy * dy > 1.0 then ahead = math.atan2(-dx, dy) end
    local up = math.rad(THROW_ANGLE)
    if z.kind == "wall" and z.wx then                               -- a bare wall: along it or away from it, and steeper
        local h = cam and cam.heading or ahead
        local fx, fy = -math.sin(h), math.cos(h)
        local into = fx * z.wx + fy * z.wy
        if into < 0.35 then fx, fy = fx + z.wx * (0.35 - into), fy + z.wy * (0.35 - into) end
        ahead, up = math.atan2(-fx, fy), math.rad(58)
    else
        if cam then ahead = ahead + clamp(wrap(cam.heading - ahead), -1.0, 1.0) * 0.8 end
        up = math.max(up, math.min(math.rad(66), math.asin(clamp(dz / math.max(1.0, math.sqrt(dx * dx + dy * dy + dz * dz)), -1.0, 1.0)) * 0.9))
    end
    local v = math.sqrt(z.vx * z.vx + z.vy * z.vy + z.vz * z.vz)
    local speed = clamp(v * 0.85, THROW, THROW * 1.3)
    local vx, vy, vz = 0.0, 0.0, speed
    for _, steep in ipairs({ up, math.rad(60), math.rad(74) }) do   -- something in the way there? steeper
        if steep >= up then
            local c = math.cos(steep)
            local ux, uy, uz = -math.sin(ahead) * c, math.cos(ahead) * c, math.sin(steep)
            vx, vy, vz = ux * speed, uy * speed, uz * speed
            if not raycast(ped, px, py, pz, px + ux * 11.0, py + uy * 11.0, pz + uz * 11.0) then break end
        end
    end
    shake(220, 240)
    say("BOOST")
    start_throw(z.vx, z.vy, z.vz, vx, vy, vz, "boost off the line", THROW_TIME)
end

local function let_go(ped, why, bare, soon)
    local z = zip
    if not z or not z.bites then
        if z and z.air then start_throw(z.vx, z.vy, z.vz, z.vx, z.vy, z.vz, why, 0.12, true) else go_idle(why) end
        return
    end
    local v = math.sqrt(z.vx * z.vx + z.vy * z.vy + z.vz * z.vz)
    local k = (bare or v < 1.0) and 0.0 or KICK
    local vx, vy, vz = z.vx * (1.0 + k / math.max(v, 1.0)), z.vy * (1.0 + k / math.max(v, 1.0)), z.vz * (1.0 + k / math.max(v, 1.0)) + k * 0.5
    if k > 0.0 then shake(120, 170) end
    if bare then start_throw(vx, vy, vz, vx, vy, vz, why, soon or 0.3) else start_throw(z.vx, z.vy, z.vz, vx, vy, vz, why, soon or 0.3) end
end

local function turn_to(h, target, rate, dt) return wrap(h + wrap(target - h) * (1.0 - math.exp(-rate * dt))) end

-- held on a line of fixed length: gravity swings him, the line only takes away what pulls outwards, never the speed
local function swing(z, px, py, pz, sx, height, dt)
    local n = 4
    local h = dt / n
    local x, y, zz = px, py, pz
    if height and height < 1.8 then z.long = math.max(3.0, z.long - 7.0 * dt) end          -- never through the street
    -- the winch runs out softly: the line goes on getting shorter with the speed he had, and slack is taken up
    z.reel = z.reel * math.exp(-3.2 * dt)
    if z.long > z.short then
        local rx_, ry_, rz_ = x - z.x, y - z.y, zz - z.z
        local r = math.sqrt(rx_ * rx_ + ry_ * ry_ + rz_ * rz_)
        z.long = math.max(z.short, z.long - z.reel * dt, math.min(z.long, r))
        if r < z.long then z.long = math.max(z.short, r, z.long - 9.0 * dt) end
    end
    for _ = 1, n do
        local ox, oy, oz = x - z.x, y - z.y, zz - z.z
        local r = math.max(0.5, math.sqrt(ox * ox + oy * oy + oz * oz))
        ox, oy, oz = ox / r, oy / r, oz / r
        local v = math.sqrt(z.vx * z.vx + z.vy * z.vy + z.vz * z.vz)
        local low = math.max(0.0, -oz)
        -- a little lighter on the way up, and a small push at the bottom: that is what makes it carry
        local g = G * WEIGHT * (z.vz > 0 and 1.0 - 0.30 * low * math.min(1.0, v / 15.0) or 1.0)
        local ax, ay, az = 0.0, 0.0, -g
        if v > 1.0 then
            local p = 2.2 * low / v
            ax, ay, az = ax + z.vx * p, ay + z.vy * p, az + z.vz * p
        end
        local side = math.max(0.1, math.sqrt(z.vx * z.vx + z.vy * z.vy))
        local rx, ry = z.vy / side, -z.vx / side
        if side < 2.0 then rx, ry = math.cos(z.heading), math.sin(z.heading) end
        ax, ay = ax + rx * sx * 9.0, ay + ry * sx * 9.0
        local before = 0.5 * v * v + (ax * z.vx + ay * z.vy + (az + g) * z.vz) * h
        local was = zz
        z.vx, z.vy, z.vz = z.vx + ax * h, z.vy + ay * h, z.vz + az * h
        x, y, zz = x + z.vx * h, y + z.vy * h, zz + z.vz * h
        ox, oy, oz = x - z.x, y - z.y, zz - z.z
        r = math.sqrt(ox * ox + oy * oy + oz * oz)
        if r > z.long then
            ox, oy, oz = ox / r, oy / r, oz / r
            x, y, zz = z.x + ox * z.long, z.y + oy * z.long, z.z + oz * z.long
            local out = z.vx * ox + z.vy * oy + z.vz * oz
            z.give = (z.give or 0.0) * math.exp(-9.0 * h)                                    -- the line gives when it catches him
            if out > z.give then
                z.vx, z.vy, z.vz = z.vx - ox * (out - z.give), z.vy - oy * (out - z.give), z.vz - oz * (out - z.give)
            end
            local s = math.sqrt(z.vx * z.vx + z.vy * z.vy + z.vz * z.vz)
            local keep = before - g * (zz - was)
            if s > 0.5 and keep > 0 and z.taut then
                local k = clamp(math.sqrt(2.0 * keep) / s, 0.9, 1.1)
                z.vx, z.vy, z.vz = z.vx * k, z.vy * k, z.vz * k
            end
            z.taut = true
        else
            z.taut = false
        end
        local k = math.exp(-SWING_DRAG * h)
        z.vx, z.vy, z.vz = z.vx * k, z.vy * k, z.vz * k
    end
    return x, y, zz
end

-- The winch. It only ever pulls: his weight acts on him all the way, so he drops into the line, swings under it and is
-- hauled up out of the swing. boost: the button is held, so it pulls harder and doesn't slow down for the end.
local function haul(z, px, py, pz, sx, boost, height, dt)
    z.pull = z.pull + dt
    local n = math.max(2, math.ceil(dt * 120))
    local h = dt / n
    local x, y, zz = px, py, pz
    local bite = smooth(z.pull / WINCH_EASE)
    local power = WINCH_PULL * (boost and BOOST_PULL or 1.0) * (0.25 + 0.75 * bite)
    local most = z.top * (boost and BOOST_SPEED or 1.0)
    -- how deep he may hang below the straight line at this point of the way: he drops into it, and the second half swings
    -- him up again, because he has to arrive over the edge and not under it
    local deep = clamp(z.total * DIP, 0.8, 9.0)
    local leap = 0.0
    if z.room then deep = math.min(deep, math.max(0.2, z.room * 0.55)) end                  -- never deeper than there is room under him
    if z.kind == "floor" then leap = math.min(2.8, z.total * 0.09) end                       -- onto the ground: off his feet and down in an arc
    local function lowest(part)
        return lerp(z.z0, z.z, part) - deep * (1.0 - smooth((part - 0.28) / 0.44)) - 0.25 + leap * 4.0 * part * (1.0 - part)
    end
    for _ = 1, n do
        local dx, dy, dz = z.x - x, z.y - y, z.z - zz
        local dist = math.max(0.3, math.sqrt(dx * dx + dy * dy + dz * dz))
        local ux, uy, uz = dx / dist, dy / dist, dz / dist
        -- his weight
        z.vz = z.vz - G * WEIGHT * h
        -- the line: along it he is pulled in, and it never lets him further out
        local along = z.vx * ux + z.vy * uy + z.vz * uz
        local ax, ay, az = z.vx - ux * along, z.vy - uy * along, z.vz - uz * along
        if along < 0 then along = along * math.exp(-(4.0 + 8.0 * bite) * h) end              -- it gives while it catches him
        local kick = z.kick * (1.0 - math.exp(-10.0 * h))
        z.kick = z.kick - kick
        along = along + kick
        local top = boost and most or math.min(most, 5.5 + math.sqrt(2 * WINCH_BRAKE * math.max(0.0, dist - z.reach)))
        if along < top then along = math.min(top, along + power * h)
        else along = top + (along - top) * math.exp(-(boost and 3.0 or 12.0) * h) end
        -- across it he swings; the shorter the line gets, the more of that dies away, or he would whirl round the hook
        local damp = math.exp(-(0.45 + 7.0 / math.max(dist, 1.0)) * h)
        ax, ay, az = ax * damp, ay * damp, az * damp
        local flat = math.sqrt(ux * ux + uy * uy)
        if flat > 0.15 and sx ~= 0.0 then                                                    -- out to the side
            local ox, oy = uy / flat * sx, -ux / flat * sx
            local reach = clamp((dist - 5.0) / 12.0, 0.0, 1.0) * clamp(1.6 - (ax * ox + ay * oy) / 9.0, 0.0, 1.0)     -- up to 14 m/s
            ax, ay = ax + ox * SIDE_SWING * reach * h, ay + oy * SIDE_SWING * reach * h
        end
        z.vx, z.vy, z.vz = ux * along + ax, uy * along + ay, uz * along + az
        local part = clamp(1.0 - dist / z.total, 0.0, 1.0)
        local low = lowest(part)
        if zz < low then
            local goes = (lowest(math.min(1.0, part + 0.02)) - low) / 0.02 * math.max(along, 0.0) / z.total
            z.vz = z.vz + clamp((low - zz) * 34.0 + (goes - z.vz) * 8.0, 0.0, 75.0) * h
        end
        if z.lift > 0.0 then z.vz = z.vz + z.lift * 60.0 * h end                              -- something in the way: over it
        x, y, zz = x + z.vx * h, y + z.vy * h, zz + z.vz * h
    end
    -- a swing may go low, but he pulls his legs up over the street: a soft push from below, stronger the closer it gets
    if height then
        local clear = height + (zz - pz)
        if clear < 2.2 then
            local push = clamp((2.2 - clear) / 2.2, 0.0, 1.0)
            z.vz = z.vz + push * (14.0 + math.max(0.0, -z.vz) * 9.0) * dt
        end
    end
    return x, y, zz
end

local vault_step                      -- further down
local function zip_step(ped, cam, px, py, pz, height, ground, boost, dt)
    local z = zip
    z.time = z.time + dt
    local rx, ry = stick()
    local sx = follow(z.sx, rx, 9.0, dt)
    boost = boost and not z.swing
    if ry > -0.3 then z.free = true end                       -- the stick has been let go since he fired
    local ox, oy, oz = px, py, pz
    if z.e then                                               -- it sits in something that moves: he and the line go along
        local ax, ay, az = bat.hook.follow(z, dt)
        if not ax then let_go(ped, "what it held on to is gone", true); return end
        if z.bites then px, py, pz = px + ax, py + ay, pz + az end
    end
    local dx, dy, dz = z.x - px, z.y - py, z.z - pz
    local dist = math.max(0.01, math.sqrt(dx * dx + dy * dy + dz * dz))
    local ux, uy, uz = dx / dist, dy / dist, dz / dist
    local ahead = math.atan2(-dx, dy)

    if not z.shot and z.time >= z.wait then                   -- his arm is up: the hook leaves his hand on this frame
        z.shot = true
        hook_sound()
        shake(80, 140)
        if pose.nel and pose.nel.on then pose.nel.shot = 0.0 else pose.kick = 0.0 end
    end
    -- the line goes tight a moment before he moves
    if pose.nel and pose.nel.on and not z.tight and z.time >= z.fly - 0.05 then z.tight = true; pose.nel.catch = 0.0 end
    if z.time < z.fly then                                    -- the hook is in the air; he carries on as he was
        local air = height and (height > 0.6 or z.air)          -- skimming the ground he slides on, he doesn't stop dead
        z.air = air
        if air then
            z.vz = z.vz - (z.water and 0.0 or G * 0.6 * dt)
            local x, y, zz = px + z.vx * dt, py + z.vy * dt, pz + z.vz * dt
            if ground and zz < ground + FEET + 0.05 then
                zz = step_up(zz, pz, ground, dt)
                z.vz = math.max(z.vz, 0.0)
                z.vx, z.vy = z.vx * math.exp(-1.5 * dt), z.vy * math.exp(-1.5 * dt)
            end
            x, y, zz = carry(ped, z, px, py, pz, x, y, zz, false, dt)
            place(ped, x, y, zz)
            velocity(ped, 0.0, 0.0, 0.0)
        end
        if pose.nel then pose.nel.face(z, ahead, 7.0, dt) else z.heading = turn_to(z.heading, ahead, 7.0, dt) end
        pose.face(ped, z.heading, dt, true)
        local lean = 90.0 - math.deg(math.asin(clamp(uz, -1.0, 1.0)))
        pose_step(ped, dt, { pitch = air and lean * 0.6 or lean * lerp(0.04, 0.18, smooth((z.time - z.wait) / math.max(0.05, z.fly - z.wait))), bank = 0.0, ground = not air, hook = z, go = air and z or nil, px = px, py = py, pz = pz, heading = z.heading })
        return
    end
    if not z.bites then
        z.bites = true
        shake(170, 230)
        if height and height < 0.6 then z.vz = math.max(z.vz, clamp(2.0 + dist * 0.09, 3.2, 6.5)) end      -- off his feet
        z.kick, z.jolt = YANK, 1.0                                                            -- the line catches him
        z.x0, z.y0, z.z0, z.total, z.best, z.stuck = px, py, pz, dist, dist, 0.0
        z.room = z.water and 0.4 or height                                                   -- (never down under the water)
    end

    -- the button: the winch goes to full power, and he is thrown on at the end
    if boost and not z.boosting then
        z.boosting, z.kick, z.jolt = true, z.kick + YANK, z.jolt + 0.6
        shake(140, 200)
        log(string.format("boost, %.0f m to go", dist))
    elseif not boost then
        z.boosting = false
    end
    local speed = math.sqrt(z.vx * z.vx + z.vy * z.vy + z.vz * z.vz)
    if boost and (dist < 2.6 or speed > 9.0 and dist < 3.0 + speed * 0.09 and uz < 0.75) then
        launch(ped, cam, px, py, pz)
        return
    end

    -- he is there
    local there = dist < z.reach or (z.last and z.last < 4.0 and dist > z.last + 0.05 and not z.swing)
    if not there and z.stuck > 0.5 and z.land and dist < 5.0 and z.land.z + FEET - pz < 2.5 then there = true end          -- almost: up the last bit
    -- a hook in the street and he is down there already: he runs on, he isn't dragged along
    z.spot = z.kind == "floor" and not boost and z.pull > 0.45 and height and height < 0.55 and z.vz < 1.0 and z.spot + dt or 0.0
    if z.spot > 0.12 and ground then
        local flat = math.max(1.0, math.sqrt(z.vx * z.vx + z.vy * z.vy))
        local f = math.min(flat * 0.5, 5.0) / flat
        shake(90, 110)
        stand(ped, px, py, ground, z.vx * f, z.vy * f)
        go_idle("down on his feet")
        bat.touch(ped, "line", px, py, ground, rvx, rvy)
        return
    end
    if there then
        if z.land then
            local far = math.sqrt((z.land.x - px) ^ 2 + (z.land.y - py) ^ 2 + (z.land.z + FEET - pz) ^ 2)
            vault = { x0 = px, y0 = py, z0 = pz, x = z.land.x, y = z.land.y, z = z.land.z + FEET, time = 0.0, vx = z.vx, vy = z.vy, vz = z.vz,
                over = clamp(far / 4.5, 0.38, 0.6), heading = z.heading, kind = z.kind }
            local fx, fy = -math.sin(ahead), math.cos(ahead)
            vault.ex, vault.ey = fx * 2.2, fy * 2.2
            if z.e then vault.e, vault.o, vault.ex_, vault.ey_, vault.ez_, vault.mvx, vault.mvy, vault.mvz, vault.ex, vault.ey = z.e, z.o, z.ex_, z.ey_, z.ez_, z.mvx, z.mvy, z.mvz, 0.0, 0.0 end
            if bat.hero and bat.hero.perch(ped, vault, z) then return end
            mode, zip = "vault", nil
            vault_step(ped, dt)
        else                                                  -- a bare wall: he pushes off upwards, free to glide on
            z.vx, z.vy, z.vz = -ux * 3.0 + (z.mvx or 0.0), -uy * 3.0 + (z.mvy or 0.0), z.e and 4.5 + math.max(z.mvz, 0.0) or 7.5
            shake(90, 130)
            let_go(ped, z.e and "pushes off it" or "pushes off the wall", true)
            if throw then throw.wall = true end
        end
        return
    end
    z.last = dist

    -- stick back: the winch stops and he swings. Only if it is meant: pulled back anew since the hook was fired (it may still be
    -- back from pulling up a glide), held a moment, the button not pressed, and the hook high enough above him to swing on
    z.back = ry < -0.55 and z.free and z.back + dt or 0.0
    local hold
    if z.swing then hold = ry < -0.3
    else hold = z.back > 0.14 and held <= 0.0 and z.kind ~= "floor" and uz > 0.38 and dist > 7.0 and (not height or height > 2.5) end
    if hold and not z.swing then
        z.swing, z.long, z.taut = true, dist, false
        local along = z.vx * ux + z.vy * uy + z.vz * uz
        z.give, z.reel, z.short = math.max(0.0, -along), clamp(along, 0.0, 26.0), math.max(6.0, dist * 0.74)
        log(string.format("swinging on %.0f m", dist))
    elseif not hold and z.swing then
        z.swing, z.pull, z.free, z.back, z.room = false, 0.0, false, 0.0, height
        z.x0, z.y0, z.z0, z.total, z.best, z.stuck = px, py, pz, dist, dist, 0.0
        z.last = nil
    end
    if not z.swing then
        if dist < z.best - 0.2 then z.best = dist; z.stuck = 0.0 else z.stuck = z.stuck + dt end
        if z.stuck > 1.3 or z.time > 12.0 then let_go(ped, string.format("stuck %.0f m short", dist)); return end
    end
    if dist > math.max(z.total, z.long) + 25.0 or dist > RANGE * 1.4 then let_go(ped, "the line is at its end"); return end

    -- look half a second ahead: a roof edge in the way is taken from above
    z.lift = 0.0
    if not z.swing and speed > 6.0 and dist > 6.0 then
        local far = math.min(speed * 0.5, dist - 3.0) / speed
        local hx, _, hz, at_ = raycast(ped, px, py, pz - 0.6, px + z.vx * far, py + z.vy * far, pz - 0.6 + z.vz * far)
        if hx and (not nx or nz < 0.6) and z.vz < 16.0 then z.lift = 1.0 - 0.5 * at_ / (speed * far) end
    end

    local x, y, zz
    if z.e then z.vx, z.vy, z.vz = z.vx - z.mvx, z.vy - z.mvy, z.vz - z.mvz end
    if z.swing then x, y, zz = swing(z, px, py, pz, sx, height, dt)
    else x, y, zz = haul(z, px, py, pz, sx, boost, height, dt) end
    if z.e then z.vx, z.vy, z.vz = z.vx + z.mvx, z.vy + z.mvy, z.vz + z.mvz end
    if ground and zz < ground + FEET + 0.05 then zz = step_up(zz, pz, ground, dt); z.vz = math.max(z.vz, 0.0) end

    x, y, zz = carry(ped, z, ox, oy, oz, x, y, zz, not z.swing and dist > 2.0, dt)
    if not place(ped, x, y, zz) then let_go(ped, "could not move him"); return end
    velocity(ped, 0.0, 0.0, 0.0)          -- he is being moved already

    -- the body hangs along the line and leans with the swing
    local flat = math.sqrt(z.vx * z.vx + z.vy * z.vy)
    -- which way he looks: up the line. Right under the hook that means nothing, so he keeps his direction there; swinging he
    -- stays in line with the swing and goes back the way he came backwards, he doesn't spin round at every turning point
    local target = ahead
    if dx * dx + dy * dy < 4.0 then target = z.heading end
    if z.swing then
        target = z.heading
        if flat > 3.5 then
            target = math.atan2(-z.vx, z.vy)
            if math.abs(wrap(target - z.heading)) > math.pi / 2 then target = wrap(target + math.pi) end
        end
    end
    local quick = z.swing and 2.6 * smooth((flat - 3.5) / 6.0) or 8.0
    if pose.nel then pose.nel.face(z, target, quick, dt) else z.heading = turn_to(z.heading, target, quick, dt) end
    pose.face(ped, z.heading, dt, true)
    local fx, fy = -math.sin(z.heading), math.cos(z.heading)
    local fwd, right = ux * fx + uy * fy, ux * fy - uy * fx
    local pitch = clamp(math.deg(math.atan2(fwd, math.max(uz, z.swing and 0.30 or 0.02))) * 0.94, -50.0, 98.0)
    local out = z.vx * fy - z.vy * fx                                                       -- drifting to the right
    local bank = clamp(math.deg(math.atan2(right, math.max(uz, 0.35))) * (z.swing and 0.8 or 0.4) + out * 1.4, -38.0, 38.0)
    if height and height < 2.6 then pitch = math.min(pitch, lerp(16.0, math.max(pitch, 16.0), clamp((height - 0.3) / 2.3, 0.0, 1.0))) end      -- close to the ground his feet are below him
    local near = z.land and not z.swing and smooth((4.5 - dist) / 3.5) or 0.0
    z.close = near >= 0.5 and not boost
    pose_step(ped, dt, { pitch = lerp(pitch, 24.0, near), bank = bank, tuck = near * 0.7, jolt = z.jolt, speed = speed,
        hook = near < 0.5 and dist > 2.2 and z or nil, go = z, px = x, py = y, pz = zz, heading = z.heading, pulled = true })
    z.jolt = 0.0
end

local function throw_step(ped, cam, px, py, pz, height, ground, open, now, dt)
    local t = throw
    t.time = t.time + dt
    local rx, ry = stick()
    local turn = follow(t.sx, rx, 6.0, dt) * (t.loose and 1.3 or 0.9)
    -- lighter than a fall: the push still carries him
    t.tz = t.tz - G * (t.tz > 0 and 0.80 or 1.0) * dt
    if turn ~= 0.0 then
        local c, s = math.cos(-turn * dt), math.sin(-turn * dt)
        t.tx, t.ty = t.tx * c - t.ty * s, t.tx * s + t.ty * c
    end
    local k = smooth(t.time / 0.24)
    t.vx, t.vy, t.vz = lerp(t.ox, t.tx, k), lerp(t.oy, t.ty, k), lerp(t.oz, t.tz, k)
    if bat.hero and bat.hero.touch(ped, t, px, py, pz, height, ground, dt) then return end
    if height and height < 0.7 and t.vz <= 0.5 and t.time > 0.2 and not t.hero then
        shake(110, 120)
        local flat = math.max(1.0, math.sqrt(t.vx * t.vx + t.vy * t.vy))
        local f = math.min(flat * 0.4, 4.0) / flat
        stand(ped, px, py, ground, t.vx * f, t.vy * f)
        if pose.nel then pose.nel.dip(ped, 26.0) end
        go_idle("landed")
        bat.touch(ped, "dive", px, py, ground, rvx, rvy)
        return
    end
    -- the cape: at once if the button is pressed now, otherwise when the throw has done its work
    local room = (not height or height > 2.5) and not t.hero
    if room and (now and t.time > 0.12 or open and (t.time > t.over or t.time > 0.3 and t.vz < 5.0)) then
        start_glide(ped, cam, t.vx, t.vy, t.vz, t.loose and "the dive" or "the throw", 44.0)
        return true
    end
    -- nobody opens it: he falls, and that is a dive. He stays in this state until he is down, opens the cape or fires again
    if not t.loose and not (open and room) and (t.time > 1.0 or t.vz < -8.0 and t.time > 0.4) then t.loose = true end
    local vx, vy = t.vx, t.vy
    local flat = math.sqrt(vx * vx + vy * vy)
    if t.loose then
        t.fall = math.min(1.0, t.fall + dt / 0.6)
        local sy = follow(t.sy, ry, 6.0, dt)
        local fx, fy = -math.sin(t.heading), math.cos(t.heading)
        local push = sy * DIVE_STEER * (1.0 - t.land) * clamp(1.0 - (t.tx * fx + t.ty * fy) * sy / 24.0, 0.0, 1.0)
        local c = math.exp(-0.24 * dt)
        t.tx, t.ty = t.tx * c + fx * push * dt, t.ty * c + fy * push * dt
        -- the ground comes: he turns his feet down, and the cape opens for a moment and catches him
        local left = height and (t.vz + math.sqrt(math.max(0.0, t.vz * t.vz + 2.0 * G * math.max(0.0, height)))) / G or 9.0
        if t.short == nil then t.short = left < 1.25; if t.short then t.land = 0.5 end end                 -- a small drop is no dive: feet first at once
        if t.vz < 2.0 and (left < DIVE_LAND or t.short and left < 1.4 or t.catch and left < 1.6) then t.land = math.min(1.0, t.land + dt / 0.34)
        elseif left > 1.0 then t.land = math.max(0.0, t.land - dt / 0.4) end
        t.hero = bat.hero and bat.hero.coming(ped, t, px, py, pz, height, left, dt)
        t.catch = not t.hero and height ~= nil and (t.catch or left < DIVE_LAND * 0.92) and left < 1.6
        if t.catch and t.tz < -DIVE_TOUCH then
            local a = (t.tz * t.tz - DIVE_TOUCH * DIVE_TOUCH) / (2.0 * math.max(0.4, height - 2.2))
            t.tz = math.min(-DIVE_TOUCH, t.tz + (math.min(a, 110.0) + G) * dt)
            if a > 30.0 and not t.hard then t.hard = true; shake(140, 150) end
            local k2 = math.exp(-math.max(0.0, 1.0 - 4.0 / math.max(flat, 1.0)) * 6.0 * dt)
            t.tx, t.ty = t.tx * k2, t.ty * k2
        else
            t.tz = math.max(t.tz, -45.0)
        end
        if t.time > 0.24 then t.vz = t.tz end
        if height and height < 2.2 and t.vz > -DIVE_TOUCH - 2.0 and t.vz < 0.0 and not t.hero then                   -- the last bit is the game's own landing
            local c2 = math.min(1.0, 8.0 / math.max(flat, 0.1))
            velocity(ped, t.vx * c2, t.vy * c2, t.vz)
            rvx, rvy, rvz = t.vx * c2, t.vy * c2, t.vz                    -- the braking is over: this is how fast he is now
            pose.hurry = 0.32
            go_idle("falls on")
            bat.fell.dives = 3.0
            return
        end
    end
    local x, y, zz = px + t.vx * dt, py + t.vy * dt, pz + t.vz * dt
    if ground and zz < ground + FEET + 0.05 then zz = step_up(zz, pz, ground, dt); t.tz = math.max(t.tz, 0.0) end
    local hit
    x, y, zz, hit = carry(ped, t, px, py, pz, x, y, zz, false, dt)
    if hit then t.tx, t.ty, t.tz, t.ox, t.oy, t.oz = t.vx, t.vy, t.vz, t.vx, t.vy, t.vz end
    place(ped, x, y, zz)
    velocity(ped, 0.0, 0.0, 0.0)
    if t.other and t.time < 0.24 then t.heading = turn_to(t.heading, math.atan2(-t.tx, t.ty), 9.0, dt)      -- his speed still turns over from the old way to the new one
    elseif flat > 2.0 then t.heading = turn_to(t.heading, math.atan2(-t.vx, t.vy), 9.0 * smooth((flat - 2.0) / 3.0), dt) end
    pose.watch(ped, t, 0.0, dt)
    pose.face(ped, t.heading, dt)
    pose_step(ped, dt, { throw = true, angle = math.atan2(t.vz, math.max(flat, 1.0)), turn = turn, speed = math.sqrt(flat * flat + t.vz * t.vz), load = 0.0,
        land = t.land, fall = t.fall, brake = t.catch and t.vz < -12.0 or t.open_, hurry = t.land > 0.3 and 0.32 or nil })
    if t.catch and t.vz < -12.0 then t.open_ = true end                                                -- once open it stays open until he is down
end

-- up and over the edge in one curve: it leaves with the speed he came with and ends in a walk
function vault_step(ped, dt)
    local v = vault
    v.time = v.time + dt
    if v.e then
        if not bat.hook.follow(v, dt) then start_throw(v.vx, v.vy, 2.0, v.vx, v.vy, 2.0, "it is gone", 0.12, true); return end
    end
    local t = clamp(v.time / v.over, 0.0, 1.0)
    if t >= 1.0 then
        shake(110, 110)
        stand(ped, v.x, v.y, v.z - FEET, v.ex + (v.mvx or 0.0), v.ey + (v.mvy or 0.0))
        if pose.nel then pose.nel.landing = 0.0 end
        go_idle(v.e and "on the vehicle" or v.kind == "floor" and "on the ground" or "on the roof")
        if v.e then bat.fell_over() else bat.touch(ped, "line", v.x, v.y, v.z - FEET, rvx, rvy) end
        return
    end
    -- a curve through both ends with both speeds; the height gets there first, so that his feet clear the edge
    local function curve(p0, v0, p1, v1, u, over)
        local u2, u3 = u * u, u * u * u
        return (2 * u3 - 3 * u2 + 1) * p0 + (u3 - 2 * u2 + u) * over * v0 + (3 * u2 - 2 * u3) * p1 + (u3 - u2) * over * v1
    end
    local part = v.kind == "roof" and 0.45 or 1.0
    local x, y = curve(v.x0, v.vx, v.x, v.ex, t, v.over), curve(v.y0, v.vy, v.y, v.ey, t, v.over)
    local z = curve(v.z0, clamp(v.vz, -8.0, 12.0), v.z, 0.0, math.min(1.0, t / part), v.over * part)
    place(ped, x, y, math.max(z, math.min(v.z0, v.z) - 0.05))
    velocity(ped, 0.0, 0.0, 0.0)
    face(ped, v.heading)
    pose_step(ped, dt, { pitch = lerp(24.0, 6.0, smooth(t)), bank = 0.0, tuck = 1.0 - 0.75 * smooth((t - 0.5) / 0.5), arm = 1.0 - smooth(t / 0.45), flare = 1.0, hurry = 0.34, vault = t, heading = v.heading, feet = smooth((t - 0.35) / 0.45) })
end

-- ===== the cable: a line from his hand to the hook, in pieces, so that it can sag and whip =====
local cable = { on = false, n = 0, pts = {}, hook = {}, pieces = 24, x = buffer.create(16), y = buffer.create(16) }
function cable.see(x, y, z)
    local ok = game("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, cable.x, cable.y)
    if ok ~= true then return nil end
    return { buffer.readf32(cable.x, 0), buffer.readf32(cable.y, 0) }
end
local hand_bone = nil
function cable.step(ped, px, py, pz)
    cable.on = false
    local z = zip
    if not z then return end
    if z.e then bat.hook.at(z) end
    if not hand_bone then hand_bone = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat("skel_r_hand")) or -1 end
    local ax, ay, az = nil, nil, nil
    if hand_bone >= 0 then ax, ay, az = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, hand_bone) end
    if not ax or math.abs(ax - px) + math.abs(ay - py) + math.abs(az - pz) > 5.0 then ax, ay, az = px, py, pz + 0.7 end
    if pose.nel then pose.nel.rope(cable, z, ax, ay, az); return end
    local dx, dy, dz = z.x - ax, z.y - ay, z.z - az
    local len = math.max(0.1, math.sqrt(dx * dx + dy * dy + dz * dz))
    if not z.shot then return end                                                         -- his arm is still on its way up
    local gone = clamp((z.time - z.wait) / math.max(0.02, z.fly - z.wait), 0.0, 1.0)
    local out = 1.0 - (1.0 - gone) ^ 1.6
    local flat = math.max(0.05, math.sqrt(dx * dx + dy * dy))
    local rx, ry = dy / flat, -dx / flat                                                  -- to the right of the line
    local since = math.max(0.0, z.time - z.fly)
    local whip = gone < 1.0 and 0.022 * len * out or 0.016 * len * math.exp(-8.0 * since)
    local sag = gone < 1.0 and 0.03 * len * out or 0.02 * len * math.exp(-8.0 * since) + (z.swing and not z.taut and 0.04 * len or 0.0)
    whip, sag = math.min(whip, 0.30), math.min(sag, 1.2)
    for i = 0, cable.pieces do
        local q = (i / cable.pieces) ^ 1.7                                                     -- closer together near his hand: there each piece is big on the screen
        local w = whip * math.sin(q * 7.0 - z.time * 26.0) * 4.0 * q * (1.0 - q)
        local s = -sag * 4.0 * q * (1.0 - q)
        cable.pts[i + 1] = cable.see(ax + dx * out * q + rx * w, ay + dy * out * q + ry * w, az + dz * out * q + s + w * 0.4) or false
    end
    -- the hook: three claws, swept back
    local hx, hy, hz = ax + dx * out, ay + dy * out, az + dz * out
    local ux, uy, uz = dx / len, dy / len, dz / len
    local vx, vy, vz = -ry * uz, rx * uz, rx * -uy + ry * ux
    cable.hook[1] = cable.see(hx + ux * 0.16, hy + uy * 0.16, hz + uz * 0.16) or false
    for i = 1, 3 do
        local a = i * 2.094 + z.time * (gone < 1.0 and 16.0 or 0.0)
        local c, s = math.cos(a) * 0.2, math.sin(a) * 0.2
        cable.hook[i + 1] = cable.see(hx - ux * 0.12 + rx * c + vx * s, hy - uy * 0.12 + ry * c + vy * s, hz - uz * 0.12 + vz * s) or false
    end
    cable.on = true
end

-- ===== the batarang =====
-- A thing of its own: the game's weapons, inventory and saves know nothing about it. The script makes the model, flies it
-- and looks what it hits. Up to four are there at once; they are used again, so nothing piles up.
(function()
    local BLADES = { "dk_wingblade", "w_me_knife_01" }           -- the first one the game knows
    local PEOPLE, WALLS = 31, 17                                  -- what a ray looks for: everything, or only the world and objects
    local model, model_name, checked = nil, nil, 0.0
    local pool, flying = {}, {}
    for i = 1, 4 do pool[i] = { n = i, wait = 0.0 } end
    local who = buffer.create(16)
    local spare = {}
    -- What happens to every one of them is written to vise.log. With the test switched on it is on the screen too, and the
    -- whole way it took stays drawn for a few seconds.
    bat.paths = {}
    local function report(b, text)
        log(string.format("batarang %d: %s", b.n, text))
        bat.last = text
        if bat.test then say("Batarang: " .. text) end
    end

    local function alive(o) return o.h ~= nil and vise.native.handle_valid(o.h) end
    -- after a loaded save the handle is still there, but the thing it stands for isn't: the game is asked now and then
    local function check(o, dt)
        o.look = (o.look or 0.0) - dt
        if o.h and o.look <= 0.0 then
            o.look = 1.0
            if game("ENTITY::DOES_ENTITY_EXIST", "h->b", o.h) == false then o.h, o.shown = nil, false; log("batarang: the game took a model away, so a new one is asked for") end
        end
    end
    local function drop(o)
        if alive(o) then game("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(o.h)) end
        o.h, o.asked = nil, nil
    end
    local function hide(o)
        if o.shown then o.shown = false; if alive(o) then game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o.h, false) end end
    end
    -- the game makes a model some frames after it was asked for, and doesn't say so: it is looked for where it was wanted,
    -- deep under his feet, where nobody sees it come
    local function make(o, px, py, pz, dt)
        if o.h and not alive(o) then o.h, o.shown = nil, false end
        if o.h or not model then return end
        o.wait = o.wait - dt
        if o.asked then
            local a = o.asked
            for _, mission in ipairs({ true, false }) do
                local h = game("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", a[1], a[2], a[3], 0.8, model, 0, mission)
                if type(h) == "string" and vise.native.handle_valid(h) and string.upper(tostring(game("ENTITY::GET_ENTITY_MODEL", "h->u64", h))) == string.upper(tostring(model)) then
                    o.h, o.asked, o.shown = h, nil, true
                    game("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
                    game("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 400)
                    hide(o)
                    o.tries, o.wait = 0, 0.3
                    if not bat.told then
                        bat.told = true
                        log("batarang: ready (" .. model_name .. "). Throw: " .. BLADE.KEY .. ", or " .. BLADE.PAD .. " twice quickly. Test display: " .. BLADE.TEST_KEY)
                        if mode == "idle" then say("Batarang ready: press " .. BLADE.KEY .. ", or D-pad right twice"); message_time = 6.0 end
                    end
                    return
                end
            end
            if o.wait <= 0.0 then
                o.tries = (o.tries or 0) + 1
                o.asked, o.wait, o.lost = nil, 5.0, o.tries >= 3
                log("batarang: a model was asked for, but the game doesn't hand it over" .. (o.lost and ". This place stays empty" or ", so it is asked again"))
            end
        elseif o.wait <= 0.0 and not o.lost then                                 -- never a second one while one is on its way
            if bat.guard ~= "ok" and bat.guard ~= "testing" then bat.guard = "testing"; bat.guard_time = 0.0; vise.storage.set("blade", "testing") end
            local x, y, z = px + o.n * 2.0 - 5.0, py, pz - 45.0
            local took = game("VISE::_CREATE_OBJECT", "u64,v3,b->i32", model, x, y, z, false)
            if took == nil or took == 0 then                                     -- refused: nothing was made, so it can be asked again
                o.wait, o.refused = 1.0, (o.refused or 0) + 1
                if o.refused == 1 then log("batarang: the game didn't take the wish for a model, so it is asked again") end
                if o.refused >= 30 then o.lost = true end
                return
            end
            o.asked, o.wait, o.refused = { x, y, z }, 6.0, 0
        end
    end
    -- lies in the air with its front along (ax, ay, az) and its top along (ux, uy, uz), turned by spin about its middle
    local function put(o, x, y, z, ax, ay, az, ux, uy, uz, spin)
        if not alive(o) then return end
        local s = ax * ux + ay * uy + az * uz
        ax, ay, az = ax - ux * s, ay - uy * s, az - uz * s
        local n = math.sqrt(ax * ax + ay * ay + az * az)
        if n < 1e-3 then return end
        ax, ay, az = ax / n, ay / n, az / n
        local rx, ry, rz = ay * uz - az * uy, az * ux - ax * uz, ax * uy - ay * ux                    -- to its right
        local c, k = math.cos(spin), math.sin(spin)
        local fx, fy, fz = ax * c - rx * k, ay * c - ry * k, az * c - rz * k
        local gz = rz * c + az * k
        game("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", o.h, x, y, z, false, false, false, 0.0)
        game("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", o.h, math.asin(clamp(fz, -1.0, 1.0)), math.atan2(-gz, uz), math.atan2(-fx, fy), 2, false)
        if not o.shown then o.shown = true; game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o.h, true) end
    end
    local function chest_of(h)
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if not x then return nil end
        return x, y, z + 0.25
    end
    local function dead(h) return game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true) == true end

    -- where he throws: what is under the middle of the screen, or somebody close to it
    local function aim(ped, sx, sy, sz)
        local cam = camera()
        if not cam then return nil end
        local out = 0.0                                                          -- the camera is behind him: start level with him
        out = math.max(0.0, (sx - cam.x) * cam.fx + (sy - cam.y) * cam.fy + (sz - cam.z) * cam.fz)
        local ax, ay, az = cam.x + cam.fx * out, cam.y + cam.fy * out, cam.z + cam.fz * out
        local tx, ty, tz = ax + cam.fx * BLADE.RANGE, ay + cam.fy * BLADE.RANGE, az + cam.fz * BLADE.RANGE
        local hx, hy, hz, far = raycast(ped, ax, ay, az, tx, ty, tz, PEOPLE)
        local who_ = nil
        if hx then
            tx, ty, tz = hx, hy, hz
            local e = buffer.readstring(ent_b, 0, 16)
            if vise.native.handle_valid(e) and game("ENTITY::IS_ENTITY_A_PED", "h->b", e) == true and not dead(e) then who_ = e end
        end
        far = far or BLADE.RANGE
        if not who_ and BLADE.HELP > 0.0 then
            local best = math.cos(math.rad(BLADE.HELP))
            for _, d in ipairs({ 4.0, 8.0, 13.0, 19.0, 26.0, 35.0, 46.0, 60.0 }) do
                if d < far + 6.0 then
                    buffer.fill(who, 0, 0)
                    if game("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", ax + cam.fx * d, ay + cam.fy * d, az + cam.fz * d, 1.2 + d * 0.16, true, true, who, false, false, false, false) == true then
                        local h = buffer.readstring(who, 0, 16)
                        if h ~= ped and vise.native.handle_valid(h) and not dead(h) then
                            local x, y, z = chest_of(h)
                            if x then
                                local dx, dy, dz = x - ax, y - ay, z - az
                                local l = math.sqrt(dx * dx + dy * dy + dz * dz)
                                local fit = l > 1.0 and (dx * cam.fx + dy * cam.fy + dz * cam.fz) / l or 0.0
                                if fit > best and not raycast(ped, sx, sy, sz, x, y, z, WALLS) then best, who_, tx, ty, tz = fit, h, x, y, z end
                            end
                        end
                    end
                end
            end
        end
        return tx, ty, tz, who_
    end

    -- somebody is hit: down he goes for a few seconds, and it hurts him
    local relax = buffer.create(128)
    local function strike(ped, h, dx, dy, dz)
        if bat.hits == "off" or bat.target and bat.target.victim(h) then return end
        if bat.hits ~= "ok" and bat.hits ~= "testing" then bat.hits = "testing"; bat.guard_time = 0.0; vise.storage.set("blade_hit", "testing") end
        buffer.fill(relax, 0, 0)
        buffer.writeu32(relax, 0, 0x4349E22B); buffer.writei32(relax, 4, 2600); buffer.writei32(relax, 8, 4600)
        local down = game("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", h, relax)
        if bat.fight and bat.fight.let then bat.fight.let(h); bat.fight.also(h) end
        if BLADE.DAMAGE > 0 then game("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", h, math.floor(BLADE.DAMAGE), 0, ped, true, 0x5595784F) end
        velocity(h, dx * 3.2, dy * 3.2, math.max(0.0, dz) * 2.0 + 1.0)
        shake(90, 130)
        return down
    end

    local function finish(b, why)
        hide(b.o)
        b.o.busy = false
        if b.path then b.path.time = 5.0 end
        for i = #flying, 1, -1 do if flying[i] == b then table.remove(flying, i) end end
        b.trail = nil
        if why then report(b, why .. ". Cleared away, " .. #flying .. " left") end
    end

    function bat.sparks(what, ...)                                               -- nx, ny, nz: which way that side of it faces, if the game said so. Then the way it came
        local fx = bat.fight and bat.fight.fx
        if fx and fx.blade then fx.blade(what, ...) end
    end

    -- the throw itself, when his arm is out
    local function release(ped, o)
        local sx, sy, sz = bat.hand[1], bat.hand[2], bat.hand[3]
        local tx, ty, tz, h = nil, nil, nil, bat.goal
        if h and vise.native.handle_valid(h) and not dead(h) then tx, ty, tz = chest_of(h) end
        if not tx then tx, ty, tz, h = aim(ped, sx, sy, sz) end
        bat.goal = nil
        if not tx then return end
        local dx, dy, dz = tx - sx, ty - sy, tz - sz
        local l = math.max(0.1, math.sqrt(dx * dx + dy * dy + dz * dz))
        dx, dy, dz = dx / l, dy / l, dz / l
        local own = math.max(0.0, rvx * dx + rvy * dy + rvz * dz)
        local v = math.max(BLADE.SPEED, own + 26.0)
        local bend = math.min(0.10, l * 0.006)                                   -- it leaves a little to the right and curves in
        local flat = math.max(0.05, math.sqrt(dx * dx + dy * dy))
        local vx, vy, vz = dx + dy / flat * bend, dy - dx / flat * bend, dz + bend * 0.35
        local n = v / math.sqrt(vx * vx + vy * vy + vz * vz)
        flying[#flying + 1] = { o = o, x = sx, y = sy, z = sz, vx = vx * n, vy = vy * n, vz = vz * n, v = v, tx = tx, ty = ty, tz = tz, who = h, time = 0.0, left = BLADE.RANGE * 1.25,
            spin = 0.0, state = "fly", trail = {}, first = true, hold = true }
        bat.count = bat.count + 1
        local b = flying[#flying]
        b.n, b.way = bat.count, 0.0
        if bat.test then b.path = { { sx, sy, sz }, time = 99.0 }; table.insert(bat.paths, 1, b.path); bat.paths[4] = nil end
        report(b, string.format("thrown with %s at %s, %.0f m%s", bat.by or "?", h and "somebody" or "a point", l, alive(o) and "" or ", but its model isn't there yet"))
    end

    local function fly_one(ped, b, px, py, pz, dt)
        if b.hold then                                                           -- the frame it leaves his hand: it is seen there first
            b.hold = nil
            put(b.o, b.x, b.y, b.z, b.vx, b.vy, b.vz, 0.0, 0.0, 1.0, 0.0)
            b.trail = { { b.x, b.y, b.z } }
            return
        end
        b.time = b.time + dt
        if b.state == "stuck" then
            if b.time > BLADE.STAYS or (b.x - px) ^ 2 + (b.y - py) ^ 2 + (b.z - pz) ^ 2 > 150.0 ^ 2 then finish(b, b.time > BLADE.STAYS and string.format("its %.0f seconds are over", BLADE.STAYS) or "too far away from you")
            elseif b.fresh or not b.o.shown then b.fresh = false; put(b.o, b.x, b.y, b.z, b.ax, b.ay, b.az, b.ux, b.uy, b.uz, b.spin) end
            return
        end
        if b.state == "fly" then
            if b.who then
                local x, y, z = nil, nil, nil
                if vise.native.handle_valid(b.who) then x, y, z = chest_of(b.who) end
                if x then b.tx, b.ty, b.tz = x, y, z else b.who = nil end
            end
            local dx, dy, dz = b.tx - b.x, b.ty - b.y, b.tz - b.z
            local l = math.sqrt(dx * dx + dy * dy + dz * dz)
            if not b.past and l > 0.3 and (dx * b.vx + dy * b.vy + dz * b.vz) > 0.0 then
                local k = math.min(1.0, (3.0 + b.time * 16.0) * dt * math.max(1.0, 12.0 / l))
                local n = b.v / l
                b.vx, b.vy, b.vz = lerp(b.vx, dx * n, k), lerp(b.vy, dy * n, k), lerp(b.vz, dz * n, k)
                n = b.v / math.max(1.0, math.sqrt(b.vx * b.vx + b.vy * b.vy + b.vz * b.vz))
                b.vx, b.vy, b.vz = b.vx * n, b.vy * n, b.vz * n
            else
                b.past = true
                b.vz = b.vz - 7.0 * dt
            end
            b.spin = (b.spin + 34.0 * dt) % (2.0 * math.pi)
        else                                                                     -- it falls down after a hit
            b.vz = b.vz - G * dt
            b.spin = (b.spin + 12.0 * dt) % (2.0 * math.pi)
        end
        local speed = math.max(0.1, math.sqrt(b.vx * b.vx + b.vy * b.vy + b.vz * b.vz))
        local dx, dy, dz = b.vx / speed, b.vy / speed, b.vz / speed
        local ax, ay, az = b.x, b.y, b.z
        if b.first then b.first = false; ax, ay, az = px, py, pz + 0.5 end         -- not through a wall he stands at
        local nx_, ny_, nz_ = b.x + b.vx * dt, b.y + b.vy * dt, b.z + b.vz * dt
        local hx, hy, hz = raycast(ped, ax, ay, az, nx_ + dx * 0.12, ny_ + dy * 0.12, nz_ + dz * 0.12, b.state == "fly" and PEOPLE or WALLS)
        local wx, wy, wz = nx, ny, nz
        local victim, car = nil, false
        if hx and b.state == "fly" then
            local e = buffer.readstring(ent_b, 0, 16)
            if vise.native.handle_valid(e) then
                if game("ENTITY::IS_ENTITY_A_PED", "h->b", e) == true then victim = e
                elseif game("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", e) == true then car = true end
            end
        end
        if b.state == "fly" and not victim and b.who then                          -- right past him counts too: the ray may miss a thin arm
            local qx, qy, qz = b.tx - b.x, b.ty - b.y, b.tz - b.z
            local s = clamp((qx * dx + qy * dy + qz * dz), 0.0, speed * dt)
            local ex, ey, ez = qx - dx * s, qy - dy * s, qz - dz * s
            if ex * ex + ey * ey + ez * ez < 0.40 ^ 2 and (not hx or (hx - b.x) * dx + (hy - b.y) * dy + (hz - b.z) * dz > s - 0.3) then
                victim = b.who
                hx, hy, hz = b.x + dx * s, b.y + dy * s, b.z + dz * s
            end
        end
        if b.state == "fly" then b.way = b.way + (hx and math.sqrt((hx - b.x) ^ 2 + (hy - b.y) ^ 2 + (hz - b.z) ^ 2) or speed * dt) end
        if b.path and b.state == "fly" and #b.path < 200 then b.path[#b.path + 1] = { hx or nx_, hy or ny_, hz or nz_ } end
        if victim or car then
            local text = "HIT a car"
            if victim then
                local before = game("ENTITY::GET_ENTITY_HEALTH", "h->i32", victim)
                local down = strike(ped, victim, dx, dy, dz)
                text = string.format("HIT a person, knocked down: %s, health %s to %s", down == true and "yes" or down == false and "no" or "unknown", tostring(before), tostring(game("ENTITY::GET_ENTITY_HEALTH", "h->i32", victim)))
            else shake(60, 70) end
            bat.sparks(victim and "person" or "car", hx, hy, hz, not victim and wx or nil, wy, wz, dx, dy, dz)
            report(b, string.format("%s, after %.0f m and %.2f s", text, b.way, b.time))
            b.x, b.y, b.z = hx - dx * 0.15, hy - dy * 0.15, hz - dz * 0.15
            b.vx, b.vy, b.vz = -dx * 2.0 + dy * 1.0, -dy * 2.0 - dx * 1.0, 2.2
            b.state, b.time, b.who = "fall", 0.0, nil
        elseif hx then
            local lies = b.state == "fall" or (wz and wz > 0.75 and dz > -0.35)     -- flat on the ground
            b.x, b.y, b.z = hx - dx * 0.10, hy - dy * 0.10, hz - dz * 0.10
            b.ax, b.ay, b.az = dx, dy, dz
            if lies then
                b.ux, b.uy, b.uz, b.z = 0.0, 0.0, 1.0, hz + 0.02
                b.ax, b.ay, b.az = 1.0, 0.0, 0.0
            else                                                                 -- in the wall, on edge
                b.ux, b.uy, b.uz = b.ux or 0.0, b.uy or 0.0, b.uz or 1.0
                b.spin = 1.35                                                    -- a tip first
                shake(50, 50)
            end
            if b.state == "fly" then bat.sparks(lies and "ground" or "wall", hx, hy, hz, wx, wy, wz, dx, dy, dz) end
            if b.state == "fly" then report(b, string.format("%s after %.0f m and %.2f s", lies and "landed on the ground" or "STUCK in a wall", b.way, b.time)) end
            b.state, b.time, b.fresh, b.trail = "stuck", 0.0, true, nil
            if b.path then b.path.time = 5.0 end
            put(b.o, b.x, b.y, b.z, b.ax, b.ay, b.az, b.ux, b.uy, b.uz, b.spin)
            return
        else
            b.x, b.y, b.z = nx_, ny_, nz_
        end
        b.left = b.left - speed * dt
        if b.left <= 0.0 or b.state == "fall" and b.time > 3.0 then finish(b, b.left <= 0.0 and string.format("flew %.0f m and hit nothing", b.way) or "fell down"); return end
        -- it lies a little over to the side while it flies
        local flat = math.max(0.05, math.sqrt(dx * dx + dy * dy))
        local ux, uy, uz = dy / flat * 0.36, -dx / flat * 0.36, 0.93
        b.ux, b.uy, b.uz = ux, uy, uz
        put(b.o, b.x, b.y, b.z, dx, dy, dz, ux, uy, uz, b.spin)
        if b.trail and b.state == "fly" then
            table.insert(b.trail, 1, { b.x, b.y, b.z })
            b.trail[7] = nil
        else b.trail = nil end
    end

    -- Every frame. ped: nil when there is nobody to throw. wants: the button was pressed. ready: he has a hand free
    function bat.step(ped, px, py, pz, wants, ready, dt)
        if not bat.ok or not ped then bat.time, bat.a, bat.w = nil, 0.0, 0.0; return end
        if bat.guard_time then
            bat.guard_time = bat.guard_time + dt
            if bat.guard_time > 3.0 then
                bat.guard_time = nil
                if bat.guard == "testing" then bat.guard = "ok"; vise.storage.set("blade", "ok") end
                if bat.hits == "testing" then bat.hits = "ok"; vise.storage.set("blade_hit", "ok") end
            end
        end
        if not model then
            checked = checked - dt
            if checked <= 0.0 then
                checked = 3.0
                for _, n in ipairs(BLADES) do
                    if not model and game("STREAMING::IS_MODEL_VALID", "u64->b", vise.mm3_64(n)) == true then model, model_name = vise.mm3_64(n), n end
                end
                bat.looked = (bat.looked or 0) + 1
                if not model and bat.looked == 6 then log("batarang: the game doesn't know the model, so it flies unseen. Is the folder bin\\mods\\stream\\batman_gadgets there?") end
            end
        end
        for _, o in ipairs(pool) do check(o, dt) end
        local ready_ = 0                                                        -- two are always kept ready
        for _, o in ipairs(pool) do
            if ready_ < 2 and not o.lost and not o.busy then
                make(o, px, py, pz, dt)
                if o.h then ready_ = ready_ + 1 else break end
            end
        end
        bat.rest = math.max(0.0, bat.rest - dt)
        if wants then                                                           -- pressed, but it can't be: say why
            local why = not ready and "not on the grapple line" or game("PED::IS_PED_RAGDOLL", "h->b", ped) == true and "not while he is knocked down" or nil
            if why then log("batarang: pressed, but " .. why); say("Batarang: " .. why) end
        end
        local speed = math.sqrt(rvx * rvx + rvy * rvy)
        if bat.draw then wants = bat.draw.before(wants, ready, dt, mode == "idle" and pose.weight <= 0.0) end
        if wants and ready and bat.rest <= 0.0 and (not bat.time or bat.time > (bat.next or 0.40)) and game("PED::IS_PED_RAGDOLL", "h->b", ped) ~= true then
            local o, oldest = nil, nil
            for _, p in ipairs(pool) do if not p.busy and not p.lost and not (o and alive(o)) then o = (alive(p) or not o) and p or o end end
            if not o or not alive(o) then                                       -- all of them are out: the oldest comes back
                for _, b in ipairs(flying) do if alive(b.o) and (not oldest or b.time > oldest.time and b.state ~= "fly") then oldest = b end end
                if oldest then o = oldest.o; finish(oldest) end
            end
            o = o or pool[1]
            o.busy = true
            -- the move: what he does now decides which one
            local on = mode == "idle" and pose.weight <= 0.0 and "foot" or "air"
            bat.again = bat.time ~= nil and bat.on == on and not bat.cut         -- straight out of the last throw into this one
            if bat.again then for name, l in pairs(bat.turns) do local f = bat.from[name]; f[1], f[2], f[3], f[4] = l[1], l[2], l[3], l[4] end end
            bat.was_a, bat.was_w = bat.again and bat.a or 0.0, bat.again and bat.w or 0.0
            bat.on, bat.cut, bat.spin = on, nil, nil
            bat.walk = (speed > (bat.draw and bat.draw.pace(0.6) or 0.6) or foot.busy) and 1.0 or 0.0
            local name = bat.kind .. (on == "air" and "air" or bat.walk > 0.0 and "move" or "stand")
            bat.mv = bat.moves and bat.moves.map[name] or { into = 0.09, back = 0.40, out = 0.20 }
            bat.release = bat.moves and bat.clips[name].marks.release or 0.165
            -- where he throws: how far to his left, and how far up
            bat.yaw, bat.up = 0.0, 0.0
            bat.goal, bat.at = bat.at, nil
            local cam = on == "foot" and camera() or nil
            if cam and bat.goal and bat.draw then bat.draw.look(cam, px, py, pz) end
            local h = cam and game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
            if h then
                local left = wrap(cam.heading - h)
                bat.yaw, bat.up = clamp(math.deg(left), -32.0, 32.0), clamp(math.deg(math.asin(clamp(cam.fz, -1.0, 1.0))), -16.0, 16.0)
                local more = left - math.rad(bat.yaw)
                if bat.walk <= 0.0 and math.abs(more) > 0.02 then bat.spin = more end        -- standing he turns round to it
            end
            bat.o, bat.time, bat.rest, bat.thrown, bat.seen = o, 0.0, 0.42, false, nil
            if bat.draw then bat.draw.begins(on) end
        end
        for _, o in ipairs(pool) do if o.busy or o.asked then make(o, px, py, pz, dt) end end
        if not bat.time then bat.a, bat.w = 0.0, 0.0; return end
        local before, mv = bat.time, bat.mv
        if bat.draw then bat.draw.toward(ped, px, py, pz, dt); mv = bat.mv end
        bat.time = bat.draw and bat.draw.time(before, dt) or before + dt
        local t, last = bat.time, mv.back + mv.out
        bat.into = smooth((t - bat.t0) / mv.into)
        bat.back = 1.0 - smooth((t - mv.back) / mv.out)
        bat.a = math.max(bat.was_a * (1.0 - bat.into), bat.into) * bat.back
        bat.w = BARE + (1.0 - BARE) * math.max(bat.was_w, smooth(t / 0.07)) * (1.0 - smooth((t - last + 0.14) / 0.14))
        if bat.cut then
            bat.a = bat.a * (1.0 - smooth((t - bat.cut) / 0.12))
            if bat.kind == "aim_" then bat.w = bat.w * (1.0 - smooth((t - bat.cut) / 0.12)) end
        end
        if bat.walk > 0.0 and bat.walk < 1.0 or bat.walk <= 0.0 and speed > (bat.draw and bat.draw.pace(0.9) or 0.9) then bat.walk = math.min(1.0, bat.walk + dt / 0.12) end
        if bat.spin and before < 0.20 and bat.on == "foot" and mode == "idle" then
            local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
            if h then face(ped, wrap(h + bat.spin * (smooth(t / 0.20) - smooth(before / 0.20)))) end
        end
        if t >= last or bat.cut and t > bat.cut + 0.12 then bat.time, bat.a, bat.w, bat.cut = nil, 0.0, 0.0, nil end
        if not bat.thrown then
            if not hand_bone then hand_bone = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat("skel_r_hand")) or -1 end
            local x, y, z = nil, nil, nil
            if hand_bone >= 0 then x, y, z = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, hand_bone) end
            if not x or math.abs(x - px) + math.abs(y - py) + math.abs(z - pz) > 3.0 then x, y, z = px, py, pz + 0.5; bat.seen = nil end
            -- that is where his hand was in the last picture. In the next one it is as much further on
            local s = bat.seen
            bat.seen = { x, y, z }
            if s then
                local dx, dy, dz = x - s[1], y - s[2], z - s[3]
                local k = math.min(1.0, 1.2 / math.max(0.01, math.sqrt(dx * dx + dy * dy + dz * dz)))
                x, y, z = x + dx * k, y + dy * k, z + dz * k
            end
            bat.hand[1], bat.hand[2], bat.hand[3] = x, y, z
            if t >= bat.release then bat.let_go(ped)
            elseif t > 0.05 + (bat.grip or 0.0) then
                put(bat.o, x, y, z, -(y - py), x - px, 0.2, 0.2, 0.2, 0.96, 0.0)
            end
        end
    end
    function bat.let_go(ped)
        bat.thrown = true
        release(ped, bat.o)
        if not (flying[#flying] and flying[#flying].o == bat.o) then bat.o.busy = false; hide(bat.o) end
    end
    -- the grapple is fired in the middle of a throw: the blade goes now, and the arm is wanted elsewhere
    function bat.quick(ped)
        if not bat.time or bat.draw and bat.draw.drop() then return end
        if not bat.thrown then bat.let_go(ped) end
        bat.cut = bat.cut or bat.time
    end
    function bat.fly(ped, px, py, pz, dt)
        for i = #flying, 1, -1 do local b = flying[i]; if b then fly_one(ped, b, px, py, pz, dt) end end
    end
    -- for the drawing: where the last pieces of its way are on the screen
    function bat.look(dt)
        local n = 0
        for i = #bat.paths, 1, -1 do
            local p = bat.paths[i]
            p.time = p.time - dt
            if p.time <= 0.0 or not bat.test then table.remove(bat.paths, i)
            else
                n = n + 1
                local s = spare[n] or {}
                spare[n] = s
                s.n, s.test = #p, true
                for k, q in ipairs(p) do s[k] = cable.see(q[1], q[2], q[3]) or false end
            end
        end
        for _, b in ipairs(flying) do
            if b.trail and #b.trail > 1 then
                n = n + 1
                local s = spare[n] or {}
                spare[n] = s
                s.n, s.test = #b.trail, false
                for i, p in ipairs(b.trail) do s[i] = cable.see(p[1], p[2], p[3]) or false end
            end
        end
        bat.lines, bat.shown = spare, n
    end
    -- for the test display
    function bat.status()
        local fly, stuck = 0, 0
        for _, b in ipairs(flying) do if b.state == "stuck" then stuck = stuck + 1 else fly = fly + 1 end end
        return string.format("BATARANG TEST   model: %s   thrown: %d   flying: %d   lying or stuck: %d   last: %s", bat.told and "ready" or "loading", bat.count, fly, stuck, bat.last or "-")
    end
    function bat.cancel()                                                        -- in a car, in the water, nobody there
        if bat.time and not bat.thrown and bat.o then bat.o.busy = false; hide(bat.o) end
        if bat.aim then bat.aim.cancel("not now") end
        bat.time, bat.a, bat.w, bat.cut = nil, 0.0, 0.0, nil
    end
    -- choosing, drawing and aiming: scripts\lib\batman_throw.luau
    pcall(function()
        bat.draw = require("batman_throw").new({ bat = bat, between = between, game = game, log = log, moves = bat.moves, face = face, chest = chest_of, hide = hide, target = function() return bat.target end,
            clear = function(ped, name) pcall(vise.anim.pose.clear, ped, name) end })
    end)
    function bat.clear()
        bat.paths = {}
        for i = #flying, 1, -1 do finish(flying[i]) end
        for _, o in ipairs(pool) do drop(o); o.busy, o.shown = false, false end
        bat.time, bat.a, bat.w, bat.cut, bat.shown = nil, 0.0, 0.0, nil, 0
    end
    -- a mistake in here must never stop him from flying: then the batarang switches itself off, and only that
    function bat.try(f, ...)
        if not bat.ok then return end
        local fine, why = pcall(f, ...)
        if not fine then
            bat.ok, bat.time, bat.a, bat.w, bat.shown = false, nil, 0.0, 0.0, 0
            log("batarang: switched off, " .. string.sub(tostring(why), 1, 160))
        end
    end
    bat.pool, bat.flying = pool, flying
end)()

-- ===== the rush of a dive =====
-- The faster he falls, the more the air streaks past at the edges of the screen, and the controller starts to tremble. The
-- middle of the screen stays free.
local rush = { level = 0.0, x = 0.0, y = 0.0, beat = 0.0, seed = {} }
for i = 1, 30 do rush.seed[i] = { a = (i * 0.618034) % 1.0, r = (i * 0.754878) % 1.0, s = 0.6 + 0.8 * ((i * 0.569840) % 1.0), t = (i * 0.381966) % 1.0 } end
function rush.step(on, vx, vy, vz, speed, dt)
    local aim = on and smooth((speed - 13.0) / 22.0) or 0.0
    rush.level = rush.level + clamp(aim - rush.level, -dt / 0.22, dt / 0.5)
    if rush.level <= 0.0 then return end
    rush.time = ((rush.time or 0.0) + dt * (1.6 + 1.6 * rush.level)) % 1000.0
    if on then
        -- the point he is flying to, as the camera sees it: everything streams away from there
        local cam = camera()
        if cam then
            local rx, ry = cam.fy, -cam.fx
            local n = math.max(0.05, math.sqrt(rx * rx + ry * ry))
            rx, ry = rx / n, ry / n
            local ux, uy, uz = ry * cam.fz, -rx * cam.fz, n                         -- up in the picture
            local ahead = math.max(0.18 * speed, vx * cam.fx + vy * cam.fy + vz * cam.fz)
            local k = 1.0 - math.exp(-10.0 * dt)
            rush.x = rush.x + (clamp((vx * rx + vy * ry) / ahead, -4.0, 4.0) - rush.x) * k
            rush.y = rush.y + (clamp(-(vx * ux + vy * uy + vz * uz) / ahead, -4.0, 4.0) - rush.y) * k
        end
        rush.beat = rush.beat - dt
        if rush.beat <= 0.0 and rush.level > 0.35 then rush.beat = 0.11; shake(130, 18 + 52 * rush.level) end
    end
end
function rush.draw(w, h)
    local thick = math.max(1.0, h / 900)
    local cx, cy = w * 0.5 + rush.x * h * 0.85, h * 0.5 + rush.y * h * 0.85
    for i, q in ipairs(rush.seed) do
        local life = (rush.time * q.s + q.t) % 1.0
        local turn = math.floor(rush.time * q.s + q.t)
        local a = (q.a + turn * 0.7548) % 1.0 * 2.0 * math.pi
        local r = 0.40 + 0.42 * ((q.r + turn * 0.5698) % 1.0) + life * 0.16
        local x, y = w * 0.5 + math.cos(a) * r * w * 0.72, h * 0.5 + math.sin(a) * r * h * 1.05
        local dx, dy = x - cx, y - cy
        local n = math.sqrt(dx * dx + dy * dy)
        if n > 1.0 then
            local long = h * (0.05 + 0.13 * rush.level) * (0.6 + 0.6 * q.r)
            local shine = DIVE.STREAKS * 0.15 * rush.level * math.sin(life * math.pi) * (0.5 + 0.5 * q.a)
            vise.ui.draw_line(x, y, x + dx / n * long, y + dy / n * long, 0.82, 0.88, 0.95, math.min(shine, 0.6), thick * (0.8 + q.r))
        end
    end
end

-- ===== the fight: scripts\lib\batman_fight.luau =====
do
    local fine, why = pcall(function()
        local F = require("batman_fight")
        if not F.set.ON or not (vise.anim and vise.anim.pose and vise.anim.pose.set_many) then return end
        bat.fight = F.new({ moves = require("batman_fight_moves"), air = require("batman_fight_air"), impact = require("batman_fight_impact"), show = require("batman_fight_show"), sound = start_sound, hush = function(id) AUDIO.stop(id) end, gain = function(id, g) return set_gain(id, g) end, clock = clock, game = game, log = log, say = function(s, t) say(s); message_time = t or 5.0 end, place = place, velocity = velocity, face = face,
            raycast = raycast, below = below, camera = camera, stick = stick, shake = shake, between = between, bone_at = bone_at, turn = quat_turn,
            protect = function(ped, dt) set_protected(ped, true, dt); safe_time = math.max(safe_time, 0.25) end,
            struck = function(h) if bat.target and bat.target.hurt then bat.target.hurt(h) end end })
        bat.fight.shown_w = 0.0
        local fx = bat.fight.fx
        local there, list = pcall(function() return require("batman_fight_smoke") end)
        if not there then log("effects: batman_fight_smoke.luau isn't in scripts\\lib, so dust and smoke are the old pictures") end
        if fx.more then fx.more(function() return bat.fight.count end, there and list or nil) end
        local ok, smoke = pcall(function() return require("batman_smoke").new({ game = game, clock = clock, log = log, ray = raycast }, fx.first) end)
        if ok then bat.smoke = smoke; fx.smoke = smoke else log("smoke: not there, " .. string.sub(tostring(smoke), 1, 140)) end
        local there_, bomb = pcall(function() return require("batman_smokebomb").new({ game = game, clock = clock, log = log, first = fx.first, bat = bat, raycast = raycast, camera = camera, sound = start_sound, smoke = function() return bat.smoke end }) end)
        if there_ then bat.bomb = bomb; bat.fight.blind = bomb.blind else log("smoke bomb: not there, " .. string.sub(tostring(bomb), 1, 140)) end
    end)
    if not fine then bat.fight = nil; log("fight: off, " .. string.sub(tostring(why), 1, 160)) end
end
pcall(function()
    bat.hook = require("batman_hook").new({ game = game, log = log, ray = raycast, normal = function() return nx, ny, nz end, entity = function() return buffer.readstring(ent_b, 0, 16) end, camera = camera,
        feet = FEET, range = RANGE, help = AIM_HELP and ray_state ~= "off", ledge = LEDGE_SEARCH, target = function() return bat.target end })
    local step, find = bat.hook.step, bat.hook.find
    bat.hook.step = function(...) local ok, why = pcall(step, ...); if not ok then bat.hook.step = function() end; log("grapple mark: off, " .. string.sub(tostring(why), 1, 160)) end end
    bat.hook.find = function(...) local ok, a, b = pcall(find, ...); if ok then return a, b end; log("grapple: " .. string.sub(tostring(a), 1, 160)) end
end)
-- the landing on one knee and one fist: scripts\lib\batman_hero.luau. A mistake in there switches only that off
do
    local fine, why = pcall(function()
        local m = require("batman_fight_moves")
        local guard = require("batman_hook").guard
        local seen, view = pcall(function() return require("batman_hero_view").new({ game = game, log = log, ray = raycast, guard = guard }) end)
        local h = require("batman_hero").new({ view = seen and view or nil, clip = require("batman_hero_moves"), turn = m.turn, hips = m.hips, game = game, log = log, ray = raycast, normal = function() return nx, ny, nz end, between = between, stick = stick, shake = shake,
            place = place, face = face, bat = bat, guard = guard, entity = function() return buffer.readstring(ent_b, 0, 16) end, sound = start_sound, who = function() return last_ped end,
            stand = function(...) stand(...); bat.fell_over(); bat.fell.calm = 0.5 end,
            mode = function(m, why) if m == "idle" then go_idle(why) elseif m then mode, zip, vault, glide, throw, status = m, nil, nil, nil, nil, nil end return mode end,
            throw = start_throw, pose = function(ped, dt, out, land) pose_step(ped, dt, { throw = true, angle = -1.2, turn = 0.0, speed = 0.0, load = 0.0, land = land or 1.0, fall = 0.0, hurry = out }) end })
        for _, k in ipairs({ "put", "waist", "over", "touch", "coming", "watch", "step", "land", "late", "perch" }) do
            local f = h[k]
            h[k] = function(...)
                local ok, a, b, c = pcall(f, ...)
                if ok then return a, b, c end
                log("superhero landing: off, " .. string.sub(tostring(a), 1, 160))
                h.clean(pose_set); bat.hero = nil
                if mode == "hero" then go_idle("a mistake") end
            end
        end
        bat.hero = h
    end)
    if not fine then log("superhero landing: not there, " .. string.sub(tostring(why), 1, 140)) end
end
-- a mistake in there must never stop him from flying: then only the fight takes a break, and after three within two minutes it stays off
-- who is there, who is chosen, and the marks: scripts\lib\batman_target.luau
pcall(function() bat.target = require("batman_target").new({ game = game, log = log, ray = raycast, clock = clock })
    bat.target.veil = function(x, y, z) return bat.smoke ~= nil and bat.smoke.hidden(x, y, z) > 0.5 end
    -- whom the batarangs go to: scripts\lib\batman_aim.luau
    bat.aim = require("batman_aim").new({ game = game, log = log, target = bat.target, pad = BLADE.PAD, key = BLADE.KEY, quiet = function() return bat.quiet() end })
end)
-- the takedown out of the glide: scripts\lib\batman_swoop.luau
do
    local fine, why = pcall(function()
        bat.swoop = require("batman_swoop").new({ body = pose, cable = cable, bat = bat, game = game, log = log, ray = raycast, normal = function() return nx, ny, nz end, place = place, face = pose.face, turn_to = face, stick = stick, shake = shake,
            between = between, moves = require("batman_fight_moves"), set = pose_set, pose = pose_step, foot = foot_step, quiet = function() return bat.quiet() end,
            stand = function(...) stand(...); bat.fell_over(); bat.fell.calm = 0.5 end, fall = function(x, y, z) start_throw(x, y, z, x, y, z, "takedown", 0.12, true) end,
            mode = function(m, why) if m == "idle" then go_idle(why) elseif m then mode, zip, vault, glide, throw, status = m, nil, nil, nil, nil, nil end return mode end,
            give = function(ped, dt) pose.hurry = 0.001; pose_step(ped, dt, nil) end, clear = function(ped, name) pcall(vise.anim.pose.clear, ped, name) end })
    end)
    if not fine then log("glide takedown: not there, " .. string.sub(tostring(why), 1, 140)) end
end
function bat.fight_step(ped, px, py, pz, dt, free, calm)
    if not bat.fight then return false end
    if bat.fight.rest_till then
        bat.fight.rest_till = bat.fight.rest_till - dt
        if bat.fight.rest_till > 0.0 then return false end
        bat.fight.rest_till, bat.fight.no = nil, nil
    end
    local fine, busy = pcall(bat.fight.step, ped, px, py, pz, dt, free, calm)
    if not fine then
        bat.fight.wrong = bat.fight.now - (bat.fight.wrong_at or -999.0) < 120.0 and bat.fight.wrong + 1 or 1
        bat.fight.wrong_at = bat.fight.now
        log("fight: " .. (bat.fight.wrong < 3 and "a break of 5 s, " or "switched off, ") .. string.sub(tostring(busy), 1, 200))
        pcall(bat.fight.clear, ped)
        bat.fight.on, bat.fight.no = false, true
        if bat.fight.wrong < 3 then bat.fight.rest_till = 5.0 else bat.fight.step = function() return false end end
        return false
    end
    if bat.fight.on then bat.fight.shown_w = bat.fight.w end
    return busy
end

-- ===== dust where he comes down =====
-- How fast he came down in the last two seconds, in pieces of 0.2 s. At the very end he is slow, the cape has caught him by then, so that says nothing.
-- was, before: the last two frames. dives: he has let himself fall out of a dive, and the game does the last two metres. calm: he has only just come down
bat.fell = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, at = 1, time = 0.0, was = 0.0, before = 0.0, dives = nil, calm = 0.0 }
function bat.fastest(seconds)
    local t, best = bat.fell, 0.0
    for i = 0, math.min(9, math.ceil(seconds / 0.2)) do best = math.max(best, t[(t.at - 1 - i) % 10 + 1]) end
    return best
end
function bat.fell_over()                 -- nothing of it counts any more
    local t = bat.fell
    for i = 1, 10 do t[i] = 0.0 end
    t.was, t.before, t.dives = 0.0, 0.0, nil
end
-- All landings come here. how: "glide", "line" (off the grapple), "dive", "fall" (the game's own). x, y: where. ground: how high it is there.
-- vx, vy: how he goes on. Each landing makes its dust once
function bat.touch(ped, how, x, y, ground, vx, vy)
    local fx, t = bat.fight and bat.fight.fx, bat.fell
    if not fx or not fx.land then return end
    local v = bat.fastest(how == "dive" and 2.0 or 0.4)
    bat.fell_over()
    if t.calm > 0.0 or how == "fall" and v < 6.5 then return end                 -- a jump, a kerb, a low wall: nothing
    t.calm, t.x, t.y, t.z = 0.5, x, y, ground + FEET
    if fx.wet(ped) then log(string.format("dust: none, he came down in the water (%s, %.0f m/s)", how, v)); return end
    local much = fx.land(how, x, y, ground, v, vx, vy)
    if much and much > 0.0 then log(string.format("dust: %s, came down at %.0f m/s: %.0f %%", how, v, much * 100.0)) end
end
-- Every frame. v: how fast he comes down now. One frame alone can be wrong, so the slower one of two counts
function bat.falling(ped, px, py, pz, v, dt)
    local t = bat.fell
    if not bat.fight or not bat.fight.fx.land then return end
    t.time, t.calm = t.time + dt, math.max(0.0, t.calm - dt)
    if t.time >= 0.2 then t.time = 0.0; t.at = t.at % 10 + 1; t[t.at] = 0.0 end
    local both, top = math.min(v, t.was), math.max(t.was, t.before)
    if both > t[t.at] and both < 70.0 then t[t.at] = both end
    t.before, t.was = t.was, v
    if mode ~= "idle" then t.dives = nil; return end
    if t.dives then t.dives = t.dives - dt; if t.dives <= 0.0 then t.dives = nil end end
    if top < 4.0 or v > 0.35 * top then return end
    -- he was falling and isn't any more. On the ground, or on something else (a car)?
    if not t.dives and bat.fastest(0.4) < 6.5 then return end
    local high, ground = below(ped, px, py, pz)
    if high and high < 0.6 then bat.touch(ped, t.dives and "dive" or "fall", px, py, ground, rvx, rvy) else bat.fell_over() end
end
-- the last thing in a frame: what flies about is worked out and put on the screen
function bat.effects(dt)
    local fx = bat.fight and bat.fight.fx
    local t = bat.fell
    if not fx or not fx.late then return end
    if lx then fx.late(dt, lx, ly, lz)
    elseif t.calm > 0.4 then fx.late(dt, t.x, t.y, t.z)                          -- the very frame he has come down in
    else fx.late(dt) end
end

local function stop_all(ped, why, keep)
    if bat.bomb then pcall(bat.bomb.clear, ped, why) end
    if bat.fight then
        if foot.fights then foot.fights = nil; for name in pairs(bat.fight.rows) do foot.rows[name] = nil end end
        pcall(bat.fight.clear, ped)
    end
    pose_clear(ped)
    if not keep then bat.clear() end                          -- keep: the batarangs that are out stay out, and the ready ones ready
    glide_latch = false
    cable.on = false
    if bat.hero then bat.hero.drop(); bat.hero.clean(pose_set) end
    if bat.swoop then bat.swoop.drop(ped) end
    go_idle(why)
    safe_time = 0.0
    if ped then set_protected(ped, false) end
    protected = false
end

-- ===== the menu: scripts\lib\batman_switches.luau =====
do
    local fine, why = pcall(function()
        pose.menu = require("batman_switches").new({ game = game, log = log, on = pose.sw, cloth = pose.cloth and pose.cloth.lib, raycast = raycast, idle = function() return mode == "idle" and pose.weight <= 0.0 end,
            lift = function(ped, x, y, z)                                      -- up there, and he falls. Nothing hurts him until he has stood for a second
                set_protected(ped, true, 1.0)
                safe_time = 1.0
                place(ped, x, y, z)
                velocity(ped, 0.0, 0.0, -1.5)
                rvx, rvy, rvz, lx = 0.0, 0.0, -1.5, nil
            end })
    end)
    if not fine then pose.menu = nil; log("menu: not there, " .. string.sub(tostring(why), 1, 140)) end
end

-- the menu is open (it says so every second): then the D-pad is not for the grapple and the batarang
-- The same with the phone in his hand, in a cutscene and when he is dead: asked four times a second
function bat.quiet()
    local now = vise.time.clock()
    if now >= (bat.asks or 0.0) then
        bat.asks = now + 0.25
        local phone = vise.gameui and vise.gameui.phone and vise.gameui.phone.is_open
        local fine, open = false, false
        if phone then fine, open = pcall(phone) end
        bat.away = fine and open == true or game("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true
            or last_ped ~= nil and vise.native.handle_valid(last_ped) and game("PED::IS_PED_DEAD_OR_DYING", "h,b->b", last_ped, true) == true
    end
    return bat.away or bat.menu ~= nil and now - bat.menu < 2.5
end
if vise.events and vise.events.on then
    pcall(vise.events.on, "batman:menu", function(p) bat.menu = type(p) == "table" and p.open == true and vise.time.clock() or nil end)
end
-- ===== every frame =====
local was = { tap = false, x = false, age = 9.0, fallen = 0.0 }     -- buttons a frame ago; seconds since the last D-pad left press; how long he has been falling fast
local function frame(dt, real)
    message_time = math.max(0.0, message_time - real)
    if not vise.native.available() then return end

    local grapple = vise.input.just_pressed("G")
    -- two quick presses of D-pad left; holding it or a single press does nothing
    local tap = vise.input.pad_is_down("DPAD_LEFT") and not bat.quiet()
    was.age = was.age + real
    if tap and not was.tap then
        if mode == "zip" and zip and zip.time > 0.35 then grapple = true; was.age = 9.0       -- on the line one press lets go
        elseif was.age < DOUBLE_TAP then grapple = true; was.age = 9.0 else was.age = 0.0 end
    end
    was.tap = tap
    -- the same on the other side: a batarang
    local blade = not bat.aim and vise.input.just_pressed(BLADE.KEY)
    tap = vise.input.pad_is_down(BLADE.PAD) and not vise.input.pad_is_down("VIEW") and not bat.quiet()
    bat.age = bat.age + real
    if blade then bat.by = BLADE.KEY end
    if tap and not bat.was then if bat.age < DOUBLE_TAP + 0.10 then blade = true; bat.age = 9.0; bat.by = "D-pad right" else bat.age = 0.0 end end
    bat.was = tap
    if vise.input.just_pressed(BLADE.TEST_KEY) then
        bat.test = not bat.test
        log("batarang: test display " .. (bat.test and "on" or "off"))
        say(bat.test and "Batarang test ON: press " .. BLADE.KEY .. " or D-pad right twice" or "Batarang test off"); message_time = 4.0
    end
    if not pose.sw.grapple and mode ~= "zip" then grapple = false end
    if not pose.sw.batarang then blade = false end
    local down = pose.sw.glide and (vise.input.is_down("SPACE") or vise.input.pad_is_down("X"))
    local pressed = down and not was.x
    was.x = down
    held = down and 0.15 or math.max(0.0, held - real)
    if vise.input.just_pressed("F9") then
        enabled = not enabled
        say(enabled and "Grapple + glide ON" or "Grapple + glide OFF")
        if not enabled then stop_all(last_ped, "switched off") end
    end
    local key = vise.input.just_pressed(GLIDE_KEY) and pose.sw.glide
    if not enabled then if pose.cloth then pose.cloth.alone(dt) end return end

    local ped = game("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then stop_all(nil, "no player"); last_ped = nil; lx = nil; hand_bone, foot.bones = nil, nil; return end
    if last_ped and last_ped ~= ped then stop_all(last_ped, "other character"); lx = nil; hand_bone, foot.bones, foot.ok = nil, nil, CAPE_WALK > 0.0 end
    last_ped = ped
    -- not "is he on foot": the game answers no to that as soon as he flails in a long fall
    local car = game("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    local swims = game("PED::IS_PED_SWIMMING", "h->b", ped) == true
    car = car and vise.native.handle_valid(car)
    if swims and not car and mode == "idle" and bat.hook and pose.sw.grapple then      -- out of the water, up to something
        local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if x and grapple then
            grapple = false
            rvx, rvy, rvz = 0.0, 0.0, 0.0
            fire(ped, x, y, z)
            if zip then zip.water = true end
        elseif x then bat.hook.step(ped, x, y, z, dt, bat.quiet(), true) end
    end
    if car or swims and not (mode == "zip" and zip.water or mode == "vault") then
        if bat.bomb then bat.bomb.clear(ped, "car or water") end
        if pose.menu then                                                       -- the opponents from the menu, and the police that leaves him alone because of them
            local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
            if x then pose.menu.step(ped, x, y, z, dt) end
        end
        if grapple then was.late = clock() + 0.8 end
        if pose.cloth and pose.cloth.wears(ped, dt) then
            if bat.fight and bat.fight.slow then bat.fight.slow.off("car or water") end
            if bat.fight and (next(bat.fight.shook) or bat.fight.testing) then pcall(bat.fight.clear, ped) end
            if mode ~= "idle" or protected or pose.weight > 0.0 then stop_all(ped, "car or water", true) end
            pose.cloth.seated(ped, swims, dt)
            lx = nil
            return
        end
        if bat.fight and bat.fight.slow then bat.fight.slow.off("car or water") end
        if bat.fight and (next(bat.fight.shook) or bat.fight.testing) then pcall(bat.fight.clear, ped) end
        if mode == "idle" and not protected and pose.weight <= 0.0 and foot.gain > 0.0 and foot.ok then
            local x, y, z = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
            foot.leave = true
            local k = math.exp(-6.0 * dt)
            rvx, rvy, rvz = rvx * k, rvy * k, rvz * k
            if x then foot_step(ped, x, y, z, dt) end
            if foot.gain > 0.0 and foot.now then lx = nil; return end
            foot.gain = 0.0
        end
        if mode ~= "idle" or protected or pose.on then stop_all(ped, "car or water", true) end
        lx = nil
        return
    end
    foot.leave = nil
    if pose.held_at then
        if clock() - pose.held_at < 0.10 then
            if grapple then was.late = clock() + 0.8 end
            grapple, blade, down, pressed, key, held = false, false, false, false, false, 0.0
        else pose.held_at = nil end
    end
    if was.late and not pose.held_at then
        if clock() < was.late then grapple = true end                           -- not one from long ago, while he sat in the car
        was.late = nil
    end
    local px, py, pz = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not px then stop_all(ped, "no position"); return end
    if lx then
        local k = math.min(1.0, 12.0 * dt)
        rvx, rvy, rvz = rvx + ((px - lx) / dt - rvx) * k, rvy + ((py - ly) / dt - rvy) * k, rvz + ((pz - lz) / dt - rvz) * k
        if math.abs(rvx) + math.abs(rvy) + math.abs(rvz) > 200 then rvx, rvy, rvz = 0.0, 0.0, 0.0 end   -- teleported
    end
    if lx then bat.falling(ped, px, py, pz, (lz - pz) / dt, dt) else bat.fell_over() end
    if pose.nel then
        if lx then pose.nel.moved(px - lx, py - ly, pz - lz, dt) else pose.nel.moved() end
        pose.nel.step(px, py, pz, real)
    end
    if pose.cloth then pose.cloth.frame(ped, px, py, pz, rvx, rvy, rvz, dt) end
    lx, ly, lz = px, py, pz

    if pose.menu then pose.menu.step(ped, px, py, pz, dt) end
    if bat.target then bat.target.step(ped, px, py, pz, dt) end
    if bat.hook then
        local fight = bat.fight
        bat.hook.step(ped, px, py, pz, dt, not pose.sw.grapple or bat.quiet() or pose.held_at ~= nil or mode ~= "idle" and mode ~= "glide" and mode ~= "throw" or fight and (fight.on or (fight.last or 0.0) > 0.0), mode ~= "idle" or rvz < -3.0)
    end
    if bat.hero then
        bat.hero.watch(ped, px, py, pz, rvz, dt, throw)
    end
    if bat.aim then blade = bat.aim.frame(bat, ped, px, py, pz, real, mode, pose.sw.batarang, blade) end
    -- the glide key: in the air it starts and stops a glide, on the ground it shows the pose
    if key then
        if glide_latch or pose_show or (mode == "glide" and not down) then
            glide_latch, pose_show = false, false
        else
            local up = below(ped, px, py, pz)
            if mode ~= "idle" or not up or up > 2.0 then
                glide_latch = true
                log("glide key: in the air")
            else
                pose_show = true
                say("Glide pose (Page Up again: off)")
                log("glide key: pose on the ground")
            end
        end
    end
    if grapple then pose_show = false end
    if glide_latch then held = 0.15 end

    if bat.bomb then
        local fine, why = pcall(bat.bomb.step, ped, px, py, pz, rvx, rvy, dt, real, mode == "idle" and pose.weight <= 0.0 and not pose_show and not foot.busy and math.abs(rvz) < 4.5, bat.quiet())
        if not fine then pcall(bat.bomb.clear, ped, "a mistake: " .. string.sub(tostring(why), 1, 160)); bat.bomb = nil end
    end
    -- X near somebody. What he presses in the middle of a strike comes right after it
    if bat.fight then
        if bat.fight.slow and bat.fight.slow.on and (grapple or blade or mode ~= "idle" and mode ~= "swoop") then bat.fight.slow.off(blade and "batarang" or "grapple or glide") end
        local busy = bat.fight_step(ped, px, py, pz, dt, mode == "idle" and (pose.sw.fight or bat.fight.on) and pose.weight <= 0.0 and not bat.time and not pose_show
            and not foot.busy and game("PED::IS_PED_RAGDOLL", "h->b", ped) ~= true, math.abs(rvz) < 4.5)
        local later = bat.fight
        if busy then
            if grapple then later.grapple = true end
            if blade then later.blade = true end
            grapple, blade = false, false
        elseif later.grapple or later.blade then
            grapple, blade = grapple or later.grapple == true, blade or later.blade == true
            later.grapple, later.blade = nil, nil
        end
        if later.on and blade and later.w > 0.25 then later.out, later.blade, blade = 0.10, true, false end      -- the arm first comes back, then it throws
        if later.on and (grapple or blade) then later.stop(grapple and "grapple" or "batarang") end
    end

    if mode == "hero" and not bat.hero.free() then              -- not in the first moment on the ground: right after it
        if grapple then was.late = clock() + 0.8 end
        was.blade, grapple, blade = was.blade or blade, false, false
    elseif was.blade then was.blade, blade = nil, true end
    if grapple and mode ~= "vault" then
        if mode == "zip" then let_go(ped, "let go") elseif not (bat.claw and bat.claw.fire(ped, px, py, pz)) then fire(ped, px, py, pz) end
    end

    bat.stepped = true
    bat.try(bat.step, ped, px, py, pz, blade, mode ~= "zip" and mode ~= "vault", dt)

    if mode == "idle" then               -- blend out, or show it on the ground
        pose_step(ped, dt, pose_show and { angle = -math.rad(GLIDE_ANGLE), turn = 0.0, speed = 17.0, load = 0.0 } or nil)
        if pose.weight <= 0.0 then foot_step(ped, px, py, pz, dt); bat.solo(ped); bat.fight_solo(ped) end
        -- a real fall that didn't start with a glide: a dive too
        was.fallen = FALL_DIVE and rvz < -10.5 and was.fallen + dt or 0.0
        if was.fallen > 0.15 and not down and not glide_latch and game("PED::IS_PED_FALLING", "h->b", ped) == true
            and game("PED::IS_PED_RAGDOLL", "h->b", ped) ~= true and (game("PED::GET_PED_PARACHUTE_STATE", "h->i32", ped) or -1) <= 0
            and game("PED::IS_PED_IN_PARACHUTE_FREE_FALL", "h->b", ped) ~= true then
            local up = below(ped, px, py, pz)
            if not up or up > 9.0 then start_throw(rvx, rvy, rvz, rvx, rvy, rvz, "falling", 0.12, true) end
            was.fallen = 0.0
        end
    end

    if mode == "hero" then set_protected(ped, true, dt); safe_time = 1.0; bat.hero.step(ped, px, py, pz, dt); return end
    if mode == "swoop" and bat.swoop then set_protected(ped, true, dt); safe_time = 1.0; bat.swoop.step(ped, px, py, pz, dt); return end
    if mode == "zip" or mode == "vault" then
        set_protected(ped, true, dt)
        safe_time = 1.0
        if mode == "vault" then vault_step(ped, dt); return end
        if zip.swing and (pressed or key and glide_latch) then      -- thrown off a swing: his own speed and some more
            local z = zip
            local flat = math.max(1.0, math.sqrt(z.vx * z.vx + z.vy * z.vy))
            shake(180, 220)
            start_throw(z.vx, z.vy, z.vz, z.vx * 1.15 + z.vx / flat * 4.0, z.vy * 1.15 + z.vy / flat * 4.0, z.vz * 1.12 + 6.0, "off the swing", 0.35)
        else
            local height, ground = below(ped, px, py, pz)
            -- The rope comes first, while he, his hand and the camera are still where the last picture showed them. Worked out
            -- after he has been moved, it starts a step ahead of his glove, because the camera only follows later
            cable.step(ped, px, py, pz)
            zip_step(ped, camera(), px, py, pz, height, ground, held > 0.0, dt)
            if mode ~= "zip" then cable.on = false end
            if mode ~= "throw" then return end
        end
    end
    if mode == "throw" then
        set_protected(ped, true, dt)
        safe_time = 1.0
        local height, ground = below(ped, px, py, pz)
        if not throw_step(ped, camera(), px, py, pz, height, ground, held > 0.0, pressed or key and glide_latch, dt) then return end
    end

    if mode ~= "glide" and not down and not glide_latch and not protected then return end      -- nothing to do: no raycasts
    local height, ground = below(ped, px, py, pz)

    if mode ~= "glide" and glide_latch and height and height < 1.0 and rvz > -1.0 then glide_latch = false end   -- landed
    if mode ~= "glide" and (down or glide_latch) and (not height or height > 2.0) and (rvz < -1.0 or glide_latch) then
        -- with X or space only once he is falling and has room, so a normal jump stays a normal jump
        local cam = camera()
        if cam then
            local vx, vy, vz = rvx, rvy, rvz
            if pose.nel then vx, vy, vz = pose.nel.speed(ped, rvx, rvy, rvz) end
            start_glide(ped, cam, vx, vy, vz, "fall")
        end
    end
    if mode == "glide" then
        set_protected(ped, true, dt)
        safe_time = 1.0
        if held <= 0 then
            local out = glide.out or { rvx, rvy, rvz }                 -- he falls on with the speed he had
            start_throw(out[1], out[2], out[3], out[1], out[2], out[3], "button released", 0.12, true)
            throw_step(ped, nil, px, py, pz, height, ground, false, false, dt)
        else
            if bat.swoop and bat.swoop.watch(ped, glide, px, py, pz, height, ground, dt) then return end
            glide_step(ped, camera(), px, py, pz, height, ground, dt)
            local b = mode == "glide" and glide and glide.bump
            if b then                                                  -- off the wall, and down
                local hero = glide.hero
                start_throw(b[1], b[2], b[3], b[1], b[2], b[3], hero and "superhero landing" or "wall", hero and 9.0 or 0.4, true)
                if hero then throw.wings, throw.short, throw.land = true, true, 0.5 else throw.wall = true end
                throw_step(ped, nil, px, py, pz, height, ground, false, false, dt)
            end
        end
        return
    end

    -- after a grapple or a glide he stays safe until he has stood still on something for a second
    if protected then
        set_protected(ped, true, dt)
        if height and rvz < -10.5 and height < math.max(0.8, -rvz * dt * 1.8) then stand(ped, px, py, ground); log("caught a hard landing"); bat.touch(ped, bat.fell.dives and "dive" or "fall", px, py, ground, 0.0, 0.0) end
        -- the last bit of a dive: in the next picture he stands
        if bat.fell.dives and height and height - bat.fell.was * dt < 0.08 and mode == "idle" then bat.touch(ped, "dive", px, py, ground, rvx, rvy) end
        if height and height < 0.6 and math.abs(rvz) < 1.0 then safe_time = safe_time - dt else safe_time = 1.0 end
        if safe_time <= 0 then set_protected(ped, false) end
    end
end
if bat.fight and bat.fight.slow then vise.on_tick(function(raw_dt) bat.fight.slow.step(raw_dt) end) end
vise.on_tick(function(raw_dt)
    local real = clamp(raw_dt > 0 and raw_dt or 1 / 60, 0.001, 0.1)
    local dt = bat.fight and bat.fight.slow and real * bat.fight.slow.k or real      -- as fast as the game goes
    local start = meter.now()
    meter.top = 0.0
    if sound.ok and sound.ready < 2 then sound_open() end
    bat.stepped, cable.on = false, false      -- the line is there only in a frame in which somebody has put it there
    frame(dt, real)
    if bat.fight and bat.fight.slow then bat.fight.slow.guard() end
    if pose.nel and vise.native.available() then                      -- he is where he will be seen now: the gun goes with his hand
        local fine, why = pcall(pose.nel.late, last_ped, mode == "zip" and zip or bat.claw and bat.claw.z or nil, cable, dt, mode == "idle", rvx, rvy, rvz)
        if not fine then pose.nel.late = function() end; pcall(pose.nel.away); log("grapnel: the gun is put away for good, " .. string.sub(tostring(why), 1, 160)) end
    end
    if not bat.stepped then bat.cancel(); bat.fell_over() end
    if (bat.flying[1] or bat.paths[1]) and last_ped and vise.native.available() then
        if lx then bat.px, bat.py, bat.pz = lx, ly, lz end
        bat.try(bat.fly, last_ped, bat.px or 0.0, bat.py or 0.0, bat.pz or 0.0, dt)
        bat.try(bat.look, dt)
    else bat.shown = 0 end
    if bat.hero and last_ped and vise.native.available() then bat.hero.late(last_ped, dt) end
    if vise.native.available() then bat.effects(dt); if bat.target then bat.target.late(dt) end end
    -- after it, so it knows about a landing in the same frame
    local t = mode == "throw" and throw or nil
    local dives = t and t.loose and not t.short and not t.open_ and not t.catch and (t.free or t.vz < -4.0)
    sound_step((mode == "glide" or mode == "swoop") and "glide" or dives and "dive" or nil, mode == "zip",
        glide and glide.v or t and math.sqrt(t.vx * t.vx + t.vy * t.vy + t.vz * t.vz) or mode == "swoop" and bat.swoop and bat.swoop.v or 0.0, real)
    if dives or rush.level > 0.0 then
        rush.step(dives, t and t.vx or 0.0, t and t.vy or 0.0, t and t.vz or 0.0, t and math.sqrt(t.vx * t.vx + t.vy * t.vy + t.vz * t.vz) or 0.0, dt)
        rush.seen = clock()
    end
    local took = meter.now() - start
    if took > 0.010 and start > meter.next then
        meter.next = start + 5.0
        log(string.format("slow frame: %.0f ms in here, the longest call %.0f ms: %s", took * 1000, meter.top * 1000, meter.name))
    end
end)

vise.ui.on_hud(function()
    -- the pause menu can stop scripts altogether, but not this drawing: then the sounds are switched off from here
    if (sound.hook or sound.wind[1]) and clock() - sound.seen > 0.35 then hush() end
    local w, h = vise.ui.viewport_size()
    if w <= 0 or h <= 0 then return end
    if cable.on and clock() - sound.seen < 0.35 then
        local thick = math.max(2.0, h / 520)
        local last = nil
        for i = 1, cable.pieces + 1 do
            local p = cable.pts[i]
            if p and last then
                vise.ui.draw_line(last[1] * w, last[2] * h, p[1] * w, p[2] * h, 0.03, 0.03, 0.04, 1.0, thick * 1.7)
                vise.ui.draw_line(last[1] * w, last[2] * h, p[1] * w, p[2] * h, 0.20, 0.21, 0.24, 1.0, thick * 0.6)
            end
            last = p or nil
        end
        local tip = cable.hook[1]
        for i = 2, 4 do
            local p = cable.hook[i]
            if tip and p then vise.ui.draw_line(tip[1] * w, tip[2] * h, p[1] * w, p[2] * h, 0.05, 0.05, 0.06, 1.0, thick * 1.5) end
        end
    end
    if bat.fight then
        bat.fight.fx.draw(w, h)
        if bat.fight.show then bat.fight.show.draw(w, h) end
    end
    if bat.target then bat.target.draw(w, h) end
    if rush.level > 0.02 and DIVE.STREAKS > 0.0 and clock() - (rush.seen or 0.0) < 0.35 then rush.draw(w, h) end
    for i = 1, bat.shown do                                                    -- the way a batarang took, for a blink
        local s = bat.lines[i]
        for k = 1, s.n - 1 do
            local p, q = s[k], s[k + 1]
            if p and q and s.test then vise.ui.draw_line(p[1] * w, p[2] * h, q[1] * w, q[2] * h, 0.25, 0.85, 1.0, 0.9, math.max(2.0, h / 480))
            elseif p and q then vise.ui.draw_line(p[1] * w, p[2] * h, q[1] * w, q[2] * h, 0.62, 0.68, 0.76, 0.42 * (1.0 - k / s.n), math.max(1.0, h / 700)) end
        end
        local p = s.test and s[s.n]
        if p then                                                              -- a cross where it hit
            local x, y, r = p[1] * w, p[2] * h, h / 90
            vise.ui.draw_line(x - r, y - r, x + r, y + r, 1.0, 0.35, 0.2, 1.0, math.max(2.0, h / 400))
            vise.ui.draw_line(x - r, y + r, x + r, y - r, 1.0, 0.35, 0.2, 1.0, math.max(2.0, h / 400))
        end
    end
    if bat.test and vise.ui.draw_text_px then
        local size = math.max(16, h / 60)
        vise.ui.draw_text_px(w * 0.03 + 2, h * 0.05 + 2, bat.status(), size, 0.0, 0.0, 0.0, 0.8)
        vise.ui.draw_text_px(w * 0.03, h * 0.05, bat.status(), size, 0.25, 0.85, 1.0, 1.0)
    end
    local text = status or (message_time > 0 and message) or nil
    if text then
        local size = math.max(18, h / 48)
        local x, y = w * 0.5 - size * math.max(3.0, #text * 0.24), h * 0.86
        if vise.ui.draw_text_px then
            vise.ui.draw_text_px(x + 2, y + 2, text, size, 0.0, 0.0, 0.0, 0.8)
            vise.ui.draw_text_px(x, y, text, size, 1.0, 0.85, 0.25, 1.0)
        else
            vise.ui.draw_text(x, y, text, 1.0, 0.85, 0.25, 1.0)
        end
    end
end)

vise.on_unload(function(reason)
    if bat.fight and bat.fight.slow then pcall(bat.fight.slow.off, "script reload") end
    if sound.ok then pcall(hush) end
    if bat.guard == "testing" then vise.storage.set("blade", "") end            -- closed on purpose, not by a crash
    if bat.hits == "testing" then vise.storage.set("blade_hit", "") end
    if bat.fight then pcall(bat.fight.unload) end
    if bat.target then pcall(bat.target.unload) end
    if reason ~= "shutdown" then pcall(bat.clear) end
    if pose.menu and reason ~= "shutdown" then pcall(pose.menu.close) end
    if pose.nel then pcall(pose.nel.stopped); if reason ~= "shutdown" then pcall(pose.nel.clear) end end
    if reason ~= "shutdown" and last_ped then stop_all(last_ped, "script reload") end
end)

log("fight: " .. (bat.fight and "read. " .. "X, or R on the keyboard, near somebody" or "NOT THERE"))
log("test 23 loaded: B / D-pad right twice = batarang (End = test display), G / D-pad left twice = grapple (X held = boost), X in the air = glide, let go = dive, Page Up, F9 off/on; cape " .. (CAPE_OPENS and "opens" or "stays closed") .. ", sounds " .. (sound.ok and "on" or "off: this VISE has none") .. ", raycasts " .. tostring(ray_state or "not tried yet") .. ", moves " .. (bat.moves and (pose.fire and "read" or "read, but without the grapple") or "NOT FOUND (scripts\\lib\\batman_moves.luau)"))
