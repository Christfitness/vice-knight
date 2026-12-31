-- The cape as cloth: a net of 9 x 9 points that hangs on his shoulders and is moved by its weight, the air, his own movement
-- and his body. It is worked out in steps of about 1/120 s. The model hangs on 26 joints (rig 2): each is sent to where the
-- cloth is. Used by batman_grapple_glide.luau, only for suits that lib/batman_suits.luau calls rig 2.
local C = {}

-- ===== settings (the menu sends the first four) =====
C.set = {
    ON = true,               -- cape.physics
    STIFF = 0.5,             -- cape.stiff   0 = silk, 1 = leather
    WEIGHT = 0.5,            -- cape.weight  0 = light, 1 = heavy
    WIND = 1.0,              -- cape.wind    0 = no wind and no flutter, 2 = storm
    FOLDS = 1.0,             -- how deep it folds when he stands
    WING = 1.0,              -- how firmly the wing is held in the glide
}
local S = C.set

-- His space: x right, y ahead, z up, from his middle (his feet are at about -1.0). Where the net lies on the model at rest:
-- nine rows from the shoulder blades to the hem, each from the middle to his left edge. The right half is the mirror image.
local REST = {
    0, -0.262, 0.257, -0.102, -0.267, 0.248, -0.204, -0.246, 0.234, -0.31, -0.198, 0.233, -0.406, -0.146, 0.212,
    0, -0.298, 0.12, -0.106, -0.306, 0.118, -0.211, -0.29, 0.111, -0.324, -0.235, 0.109, -0.435, -0.169, 0.102,
    0, -0.346, -0.036, -0.106, -0.355, -0.044, -0.214, -0.342, -0.052, -0.343, -0.286, -0.067, -0.475, -0.209, -0.085,
    0, -0.39, -0.187, -0.113, -0.395, -0.194, -0.228, -0.38, -0.202, -0.367, -0.316, -0.217, -0.508, -0.235, -0.234,
    0, -0.432, -0.333, -0.121, -0.433, -0.341, -0.245, -0.41, -0.349, -0.391, -0.344, -0.365, -0.538, -0.262, -0.382,
    0, -0.473, -0.478, -0.132, -0.471, -0.491, -0.267, -0.439, -0.505, -0.418, -0.371, -0.518, -0.568, -0.284, -0.532,
    0, -0.51, -0.633, -0.143, -0.505, -0.651, -0.29, -0.463, -0.673, -0.443, -0.395, -0.683, -0.595, -0.306, -0.692,
    0, -0.534, -0.785, -0.161, -0.526, -0.809, -0.311, -0.487, -0.828, -0.464, -0.414, -0.832, -0.614, -0.319, -0.845,
    0, -0.554, -0.936, -0.163, -0.542, -0.943, -0.326, -0.503, -0.94, -0.489, -0.413, -0.926, -0.605, -0.335, -0.936,
}
-- the wing: where the same points are in the glide, and half closed in a steep one, as seen from his chest
local WING = {
    0, -0.284, 0.286, -0.144, -0.272, 0.266, -0.288, -0.233, 0.269, -0.409, -0.203, 0.316, -0.567, -0.168, 0.4,
    0, -0.339, 0.175, -0.187, -0.33, 0.18, -0.352, -0.302, 0.217, -0.521, -0.252, 0.235, -0.7, -0.165, 0.39,
    0, -0.419, 0.058, -0.227, -0.419, 0.059, -0.433, -0.383, 0.131, -0.624, -0.326, 0.1, -0.86, -0.17, 0.37,
    0, -0.5, -0.088, -0.295, -0.509, -0.109, -0.545, -0.464, 0.013, -0.809, -0.39, 0.075, -1.065, -0.2, 0.385,
    0, -0.584, -0.247, -0.353, -0.584, -0.258, -0.664, -0.537, -0.115, -0.939, -0.455, 0.03, -1.261, -0.24, 0.41,
    0, -0.657, -0.395, -0.41, -0.657, -0.41, -0.777, -0.601, -0.243, -1.095, -0.51, -0.03, -1.444, -0.28, 0.435,
    0, -0.72, -0.542, -0.462, -0.727, -0.563, -0.872, -0.678, -0.385, -1.217, -0.568, -0.121, -1.611, -0.32, 0.455,
    0, -0.788, -0.685, -0.51, -0.79, -0.698, -0.945, -0.739, -0.51, -1.318, -0.632, -0.233, -1.747, -0.36, 0.47,
    0, -0.842, -0.82, -0.56, -0.835, -0.805, -1.015, -0.779, -0.62, -1.413, -0.688, -0.329, -1.877, -0.39, 0.49,
}
local STEEP = {
    0, -0.278, 0.27, -0.115, -0.261, 0.247, -0.197, -0.249, 0.234, -0.315, -0.222, 0.239, -0.376, -0.227, 0.232,
    0, -0.318, 0.141, -0.14, -0.309, 0.128, -0.252, -0.285, 0.125, -0.386, -0.242, 0.138, -0.486, -0.206, 0.166,
    0, -0.375, 0.003, -0.165, -0.369, -0.017, -0.307, -0.332, -0.014, -0.441, -0.295, 0.002, -0.564, -0.258, 0.051,
    0, -0.427, -0.154, -0.195, -0.416, -0.187, -0.365, -0.382, -0.183, -0.52, -0.34, -0.152, -0.654, -0.312, -0.08,
    0, -0.484, -0.317, -0.223, -0.466, -0.355, -0.419, -0.429, -0.351, -0.585, -0.388, -0.314, -0.731, -0.354, -0.215,
    0, -0.529, -0.478, -0.253, -0.512, -0.526, -0.47, -0.468, -0.517, -0.651, -0.429, -0.475, -0.801, -0.389, -0.355,
    0, -0.57, -0.639, -0.283, -0.553, -0.695, -0.514, -0.512, -0.691, -0.707, -0.466, -0.644, -0.876, -0.426, -0.506,
    0, -0.619, -0.798, -0.306, -0.597, -0.864, -0.544, -0.55, -0.857, -0.754, -0.498, -0.802, -0.931, -0.458, -0.65,
    0, -0.654, -0.951, -0.321, -0.63, -1.025, -0.564, -0.58, -1.013, -0.787, -0.525, -0.951, -0.971, -0.483, -0.779,
}
-- Standing: it hangs straight down from his shoulder blades. By row: half as wide as it is there, and how deep the folds are; by column: which strips lie
-- further out (+) and which further in. As many folds as both nets, and the first one alone, can show
local HALF = { 0.406, 0.385, 0.372, 0.365, 0.366, 0.374, 0.386, 0.398, 0.410 }
local DEEP = { 0.0, 0.0, 0.014, 0.030, 0.045, 0.057, 0.066, 0.073, 0.078 }
local PLEAT = { -0.60, 0.15, 0.95, -0.05, -0.90, 0.10, 0.80, -0.10, -0.45 }
local LEAVE = 0.16                                                          -- how much of the model's own way out from his back is left then
local HAND = { { 0.72, -0.07, 0.32 }, { 0.50, -0.19, 0.0 } }                 -- where his right hand is then

-- What is read of his skeleton every frame: name, and where it is at rest
local POINT = {
    { "skel_pelvis", 0, -0.0121, 0.0561 }, { "skel_l_thigh", -0.0929, 0.0083, -0.0377 }, { "skel_r_thigh", 0.0929, 0.0083, -0.0377 },
    { "skel_spine0", 0, -0.0237, 0.0588 }, { "skel_spine1", 0, -0.0189, 0.118 }, { "skel_spine2", 0, -0.0286, 0.1795 }, { "skel_spine3", 0, -0.0455, 0.2451 }, { "skel_spine4", 0, -0.0688, 0.3223 },
    { "skel_spine6", 0, -0.0371, 0.5257 }, { "skel_l_clavicle", -0.0235, -0.0048, 0.4594 }, { "skel_r_clavicle", 0.0235, -0.0048, 0.4594 },
    { "skel_l_upperarm", -0.1861, -0.038, 0.4514 }, { "skel_r_upperarm", 0.1861, -0.038, 0.4514 }, { "skel_l_forearm", -0.4103, -0.007, 0.2553 }, { "skel_r_forearm", 0.4103, -0.007, 0.2553 },
    { "skel_l_hand", -0.563, 0.1388, 0.1055 }, { "skel_r_hand", 0.563, 0.1388, 0.1055 },
    { "skel_l_finger10", -0.5657, 0.168, 0.1058 }, { "skel_r_finger10", 0.5657, 0.168, 0.1058 }, { "skel_l_finger40", -0.5843, 0.1322, 0.0861 }, { "skel_r_finger40", 0.5843, 0.1322, 0.0861 },
    { "skel_l_calf", -0.1276, -0.0065, -0.4823 }, { "skel_r_calf", 0.1276, -0.0065, -0.4823 }, { "skel_l_foot", -0.1585, -0.0627, -0.9022 }, { "skel_r_foot", 0.1585, -0.0627, -0.9022 },
}
local PELVIS, L_THIGH, R_THIGH, SPINE0, SPINE1, SPINE2, SPINE3, SPINE4, SPINE6 = 1, 2, 3, 4, 5, 6, 7, 8, 9
local L_CLAV, R_CLAV, L_ARM, R_ARM, L_ELBOW, R_ELBOW, L_HAND, R_HAND = 10, 11, 12, 13, 14, 15, 16, 17
local L_KNEE, R_KNEE, L_FOOT, R_FOOT = 22, 23, 24, 25
-- the parts of him that the cape's joints hang on: how the joint is turned at rest, where it is, and by which part's movement
local PART = {
    skel_r_hand = { 0.1115, 0.3614, 0.2729, 0.8846, 0.563, 0.1388, 0.1055, "hand_r" }, skel_l_hand = { 0.2729, 0.8846, 0.1115, 0.3614, -0.563, 0.1388, 0.1055, "hand_l" },
    skel_r_clavicle = { -0.0173, 0.0259, -0.0998, 0.9945, 0.0235, -0.0048, 0.4594, "clav_r" }, skel_l_clavicle = { -0.0998, 0.9945, -0.0173, 0.0259, -0.0235, -0.0048, 0.4594, "clav_l" },
    skel_spine6 = { -0.1988, -0.6786, 0.1988, 0.6786, 0, -0.0371, 0.5257, "chest" }, ph_duffleplayer_sm = { -0.0546, 0.2117, 0.9691, 0.1138, -0.0059, -0.2528, 0.0217, "spine0" },
    bm_spine4 = { 0.0211, -0.7068, -0.0211, 0.7068, 0, -0.0688, 0.3224, "spine4" }, bm_spine3 = { 0.1034, -0.6995, -0.1034, 0.6995, 0, -0.0455, 0.2451, "spine3" },
    bm_spine2 = { 0.0884, -0.7016, -0.0884, 0.7016, 0, -0.0286, 0.1795, "spine2" }, bm_spine1 = { 0.0554, -0.7049, -0.0554, 0.7049, 0, -0.0189, 0.118, "spine1" },
    bm_spine0 = { -0.0285, -0.7065, 0.0285, 0.7065, 0, -0.0237, 0.0588, "spine0" }, bm_pelvis = { 0, 0.7071, 0, 0.7071, 0, -0.0121, 0.0561, "pelvis" },
}
-- The joints: name, what it hangs on, its place in the net (row, column 1 = his right edge .. 9 = his left), and how it sits on that at rest. The first ten
-- are carried by the game's own movements; the others are helpers of his body, and the script looks whether they do what they are told.
local FIRST, SECOND = 0.45, 0.55                                            -- each net's share of the cloth
local JOINT = {
    { "oh_r_hand", "skel_r_hand", 5, 1, 0, 0, 0, 0, 0, 0, 1 }, { "ph_r_carriableshoulder", "skel_r_clavicle", 5, 3, 0, 0, 0, 0, 0, 0, 1 },
    { "ph_carriablechest", "skel_spine6", 5, 5, 0, 0, 0, 0, 0, 0, 1 }, { "ph_l_carriableshoulder", "skel_l_clavicle", 5, 7, 0, 0, 0, 0, 0, 0, 1 },
    { "oh_l_hand", "skel_l_hand", 5, 9, 0, 0, 0, 0, 0, 0, 1 }, { "xh_r_hand00", "skel_r_hand", 9, 1, 0, 0, 0, 0, 0, 0, 1 },
    { "ch_r_hand", "skel_r_hand", 9, 3, 0.075, 0, 0, 0, 0, 0, 1 }, { "ph_duffleplayer", "ph_duffleplayer_sm", 9, 5, 0, 0, 0, 0, 0, 0, 1 },
    { "ch_l_hand", "skel_l_hand", 9, 7, 0.075, 0, 0, 0, 0, 0, 1 }, { "xh_l_hand00", "skel_l_hand", 9, 9, 0, 0, 0, 0, 0, 0, 1 },
    { "bm_r_spine3", "bm_spine3", 3, 2, -0.0035, 0.0059, -0.1011, 0, 0, 0.0683, 0.9977 }, { "bm_r_spine4", "bm_spine4", 3, 4, 0.0033, 0.0307, -0.112, 0, 0, 0.2012, 0.9796 },
    { "bm_l_spine4", "bm_spine4", 3, 6, 0.0033, 0.0307, 0.112, 0, 0, 0.2012, 0.9796 }, { "bm_l_spine3", "bm_spine3", 3, 8, -0.0035, 0.0059, 0.1014, 0, 0, 0.0683, 0.9977 },
    { "bm_r_spine1", "bm_spine1", 5, 2, 0.0001, 0, -0.1003, 0, 0, 0, 1 }, { "bm_r_spine2", "bm_spine2", 5, 4, 0, 0, -0.1009, 0, 0, 0, 1 },
    { "bm_l_spine2", "bm_spine2", 5, 6, 0, 0, 0.1009, 0, 0, 0, 1 }, { "bm_l_spine1", "bm_spine1", 5, 8, 0.0002, 0, 0.1005, 0, 0, 0, 1 },
    { "bm_r_spine0", "bm_spine0", 7, 2, 0.0078, 0.0126, -0.101, 0, 0, 0, 1 }, { "bm_r_rearspine0", "bm_spine0", 7, 4, 0.0213, -0.0594, -0.0689, 0, 0, -0.1185, 0.993 },
    { "bm_l_rearspine0", "bm_spine0", 7, 6, 0.0213, -0.0594, 0.0689, 0, 0, -0.1185, 0.993 }, { "bm_l_spine0", "bm_spine0", 7, 8, 0.0078, 0.0126, 0.1014, 0, 0, 0, 1 },
    { "bm_r_pelvis", "bm_pelvis", 9, 2, 0.0561, 0.0089, 0.1441, 0, 0, 0, 1 }, { "bm_r_butt", "bm_pelvis", 9, 4, 0.0938, 0.0205, 0.0929, 0.0227, -0.0393, -0.0157, 0.9988 },
    { "bm_l_butt", "bm_pelvis", 9, 6, 0.0938, 0.0205, -0.0929, -0.0227, 0.0393, -0.0157, 0.9988 }, { "bm_l_pelvis", "bm_pelvis", 9, 8, 0.056, 0.0089, -0.1442, 0, 0, 0, 1 },
}
local LOAD = { ph_r_carriableshoulder = true, ph_l_carriableshoulder = true, ph_carriablechest = true, ph_duffleplayer = true }
C.names = {}
for i, j in ipairs(JOINT) do C.names[i] = j[1] end

local sqrt, sin, cos, exp, abs, min, max, floor = math.sqrt, math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.floor
local function mul(ax, ay, az, aw, bx, by, bz, bw)
    return aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz
end
local function turn(qx, qy, qz, qw, x, y, z)
    local tx, ty, tz = 2.0 * (qy * z - qz * y), 2.0 * (qz * x - qx * z), 2.0 * (qx * y - qy * x)
    return x + qw * tx + qy * tz - qz * ty, y + qw * ty + qz * tx - qx * tz, z + qw * tz + qx * ty - qy * tx
end
local function smooth(x) x = x < 0.0 and 0.0 or x > 1.0 and 1.0 or x; return x * x * (3.0 - 2.0 * x) end
local function clamp(x, a, b) return x < a and a or x > b and b or x end
-- The wind of Batman's weather: batman_weather.luau says it four times a second while it is on (metres a second). The cape goes by the stronger of the two.
-- Nobody says it: everything is as ever
local storm = { speed = 0.0, left = 0.0 }
if vise and vise.events and vise.events.on then
    pcall(vise.events.on, "batman:wind", function(p) if type(p) == "table" and type(p.speed) == "number" and p.speed == p.speed then storm.speed, storm.left = clamp(p.speed, 0.0, 25.0), 2.0 end end)
end
-- the turn that brings x, y, z onto: a, and b as well as it can. Two directions are enough
local function frame(a1, a2, a3, b1, b2, b3)
    local n = 1.0 / sqrt(a1 * a1 + a2 * a2 + a3 * a3 + 1e-18)
    a1, a2, a3 = a1 * n, a2 * n, a3 * n
    local c1, c2, c3 = a2 * b3 - a3 * b2, a3 * b1 - a1 * b3, a1 * b2 - a2 * b1
    n = 1.0 / sqrt(c1 * c1 + c2 * c2 + c3 * c3 + 1e-18)
    c1, c2, c3 = c1 * n, c2 * n, c3 * n
    local b1, b2, b3 = c2 * a3 - c3 * a2, c3 * a1 - c1 * a3, c1 * a2 - c2 * a1
    -- (a, b, c) are the columns
    local t = a1 + b2 + c3
    if t > 0.0 then
        local s = sqrt(t + 1.0) * 2.0
        return (b3 - c2) / s, (c1 - a3) / s, (a2 - b1) / s, 0.25 * s
    elseif a1 > b2 and a1 > c3 then
        local s = sqrt(1.0 + a1 - b2 - c3) * 2.0
        return 0.25 * s, (b1 + a2) / s, (c1 + a3) / s, (b3 - c2) / s
    elseif b2 > c3 then
        local s = sqrt(1.0 + b2 - a1 - c3) * 2.0
        return (b1 + a2) / s, 0.25 * s, (c2 + b3) / s, (c1 - a3) / s
    end
    local s = sqrt(1.0 + c3 - a1 - b2) * 2.0
    return (c1 + a3) / s, (c2 + b3) / s, 0.25 * s, (a2 - b1) / s
end
-- the shortest turn from one direction to another
local function arc(a1, a2, a3, b1, b2, b3)
    local c1, c2, c3 = a2 * b3 - a3 * b2, a3 * b1 - a1 * b3, a1 * b2 - a2 * b1
    local w = a1 * b1 + a2 * b2 + a3 * b3 + sqrt((a1 * a1 + a2 * a2 + a3 * a3) * (b1 * b1 + b2 * b2 + b3 * b3))
    local n = c1 * c1 + c2 * c2 + c3 * c3 + w * w
    if n < 1e-14 then return 0.0, 0.0, 0.0, 1.0 end
    n = 1.0 / sqrt(n)
    return c1 * n, c2 * n, c3 * n, w * n
end

-- T: game(name, how, ...) one call of the game, joaat, log
function C.new(T)
    local N = { on = false, rows = {}, fresh = true, time = 0.0, open = 0.0, steep = 0.0, sit = 0.0, second = 1.0, told = 0.0, rounds = 2, gone = { 0.0, 0.0, 0.0 } }
    local COUNT = 81
    local game, log = T.game, T.log
    -- the net: where every point is (from his middle, not turned with him), how fast it is, and where it was
    local X, Y, Z, VX, VY, VZ, PX, PY, PZ = table.create(COUNT, 0.0), table.create(COUNT, 0.0), table.create(COUNT, 0.0), table.create(COUNT, 0.0), table.create(COUNT, 0.0), table.create(COUNT, 0.0), table.create(COUNT, 0.0), table.create(COUNT, 0.0), table.create(COUNT, 0.0)
    local NX, NY, NZ = table.create(COUNT, 0.0), table.create(COUNT, 0.0), table.create(COUNT, 0.0)
    local GX, GY, GZ, GK, GD = table.create(COUNT, 0.0), table.create(COUNT, 0.0), table.create(COUNT, 0.0), table.create(COUNT, 0.0), table.create(COUNT, 0.0)       -- where it should be, how hard it is pulled there
    local RX, RY, RZ, W1, W2, W3, D1, D2, D3 = {}, {}, {}, {}, {}, {}, {}, {}, {}
    local LEFT, RIGHT, UP, DOWN = {}, {}, {}, {}
    -- the threads: from, to, how long at rest / as a wing / half closed / when he stands, how hard it is pulled / pushed, how the two share it
    local CI, CJ, CL, CR, CW, CS, CH, KP, KS, WA, WB = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
    local TL, TR, TW, TS = {}, {}, {}, {}                                  -- how far a point can be from the row it hangs on
    local built = false
    local TAKE = { 1.0, 0.90, 0.80, 0.82, 0.85, 0.88, 0.91, 0.93, 0.95 }
    -- his skeleton: read (this frame, the one before) and where it will be drawn
    local bones, P, Q, E = nil, table.create(75, 0.0), table.create(75, 0.0), table.create(75, 0.0)
    local exact                                                            -- (below)
    local part, was, will = {}, {}, {}                                     -- the movement of each part since rest: turn and place
    local KEYS = { "pelvis", "spine0", "spine1", "spine2", "spine3", "spine4", "chest", "clav_l", "clav_r", "arm_l", "arm_r", "hand_l", "hand_r" }
    for _, k in ipairs(KEYS) do part[k], was[k], will[k] = { 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0 }, { 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0 }, { 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0 } end
    local joints, base = {}, {}
    N.X, N.Y, N.Z, N.will, N.joints = X, Y, Z, will, joints

    local function build()
        built = true
        local tables = { { REST, RX, RY, RZ }, { WING, W1, W2, W3 }, { STEEP, D1, D2, D3 } }
        for _, t in ipairs(tables) do
            for r = 0, 8 do
                for k = 0, 4 do
                    local at = (r * 5 + k) * 3
                    local i, m = r * 9 + 5 + k, r * 9 + 5 - k                  -- his left, his right
                    t[2][i], t[3][i], t[4][i] = t[1][at + 1], t[1][at + 2], t[1][at + 3]
                    t[2][m], t[3][m], t[4][m] = -t[1][at + 1], t[1][at + 2], t[1][at + 3]
                end
            end
        end
        for i = 1, COUNT do
            local c, r = (i - 1) % 9 + 1, (i - 1) // 9 + 1
            LEFT[i], RIGHT[i], UP[i], DOWN[i] = c > 1 and i - 1 or i, c < 9 and i + 1 or i, r > 1 and i - 9 or i, r < 9 and i + 9 or i
        end
        for _, j in ipairs(JOINT) do
            local p, node = PART[j[2]], (j[3] - 1) * 9 + j[4]
            local q1, q2, q3, q4 = mul(p[1], p[2], p[3], p[4], j[8], j[9], j[10], j[11])       -- how the joint is turned at rest
            local x, y, z = turn(p[1], p[2], p[3], p[4], j[5], j[6], j[7])
            x, y, z = x + p[5], y + p[6], z + p[7]
            local first = #joints < 10
            local b = { name = j[1], node = node, first = first, on = p[8], p = p, q = { q1, q2, q3, q4 }, at = { x, y, z },
                rest = { j[5], j[6], j[7] }, turn = { j[8], j[9], j[10], j[11] }, col = j[4], row_ = j[3],
                back = first and (j[3] == 5 and "spine1" or "pelvis") or nil,           -- how the other net's share moves there when it only goes with his body
                lever = { turn(-q1, -q2, -q3, q4, RX[node] - x, RY[node] - y, RZ[node] - z) },   -- the net's point as seen from the joint
                eff = { j[5], j[6], j[7] }, base = { j[5], j[6], j[7] }, base_turn = { j[8], j[9], j[10], j[11] }, told = { 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0 }, n = { RX[node], RY[node], RZ[node] }, score = first and 3 or 0, sent = false }
            -- the net's own directions there at rest
            local d = first and 2 or 1
            local c0, c1, r0, r1 = max(1, j[4] - d), min(9, j[4] + d), max(1, j[3] - 1), min(9, j[3] + 1)
            b.c0, b.c1, b.r0, b.r1 = (j[3] - 1) * 9 + c0, (j[3] - 1) * 9 + c1, (r0 - 1) * 9 + j[4], (r1 - 1) * 9 + j[4]
            local a1, a2, a3, a4 = frame(RX[b.r0] - RX[b.r1], RY[b.r0] - RY[b.r1], RZ[b.r0] - RZ[b.r1], RX[b.c1] - RX[b.c0], RY[b.c1] - RY[b.c0], RZ[b.c1] - RZ[b.c0])
            b.net = { mul(-a1, -a2, -a3, a4, q1, q2, q3, q4) }                 -- from the net's directions to the joint's turn
            joints[#joints + 1] = b
            b.row = { pos = { x = j[5], y = j[6], z = j[7] }, rot = { x = j[8], y = j[9], z = j[10], w = j[11] } }
        end
        for i = 1, COUNT do RX[i] = RX[i] * TAKE[(i - 1) // 9 + 1] end
        local function far(x, y, z, i, j) return sqrt((x[i] - x[j]) ^ 2 + (y[i] - y[j]) ^ 2 + (z[i] - z[j]) ^ 2) end
        local function thread(i, j, kind, r)
            local k = #CI + 1
            CI[k], CJ[k] = i, j
            CR[k], CW[k], CS[k] = far(RX, RY, RZ, i, j), far(W1, W2, W3, i, j), far(D1, D2, D3, i, j)
            CL[k], KP[k], KS[k] = CR[k], kind, r
            local a, b = i <= 9 and 0.0 or 1.0, j <= 9 and 0.0 or 1.0
            if a + b == 0.0 then a, b = 0.0, 0.0 else a, b = a / (a + b), b / (a + b) end
            WA[k], WB[k] = a, b
        end
        -- kinds: 1 down, 2 across, 3 slanting, 4 bend down, 5 bend across, 6 how narrow a row can get. From the shoulders to the hem, so that the weight is passed on
        for r = 2, 9 do
            for c = 1, 9 do
                local i = (r - 1) * 9 + c
                thread(i - 9, i, 1, r)
                if c < 9 then thread(i, i + 1, 2, r); thread(i - 9, i + 1, 3, r); thread(i - 8, i, 3, r) end
                if r > 2 then thread(i - 18, i, 4, r) end
                if c < 8 then thread(i, i + 2, 5, r) end
            end
            for _, p in ipairs({ { 1, 5 }, { 5, 9 }, { 3, 7 }, { 2, 8 }, { 1, 9 } }) do thread((r - 1) * 9 + p[1], (r - 1) * 9 + p[2], 6, r) end      -- it doesn't roll up into a rope
        end
        local h1, h2, h3 = {}, {}, {}                                          -- as it hangs when he stands
        for i = 1, COUNT do
            local c, r = (i - 1) % 9, (i - 1) // 9
            local o = c + 10
            if r < 2 then h1[i], h2[i], h3[i] = RX[i], RY[i], RZ[i]
            else h1[i], h2[i], h3[i] = HALF[r + 1] * (4 - c) * 0.25, RY[o] + (RY[i] - RY[o]) * LEAVE - DEEP[r + 1] * PLEAT[c + 1], h3[i - 9] - far(RX, RY, RZ, i - 9, i) end
        end
        for k = 1, #CI do CH[k] = far(h1, h2, h3, CI[k], CJ[k]) end
        for i = 10, COUNT do
            TR[i], TW[i], TS[i] = (TR[i - 9] or 0.0) + far(RX, RY, RZ, i - 9, i), (TW[i - 9] or 0.0) + far(W1, W2, W3, i - 9, i), (TS[i - 9] or 0.0) + far(D1, D2, D3, i - 9, i)
            TL[i] = TR[i]
        end
        -- the turn of each part comes from two directions: what they are at rest
        local function rest(k, a, b, c, d)                                     -- from point a to b, and from c to d
            local u, v, w, o = POINT[a], POINT[b], POINT[c], POINT[d]
            local x, y, z, q = frame(v[2] - u[2], v[3] - u[3], v[4] - u[4], o[2] - w[2], o[3] - w[3], o[4] - w[4])
            base[k] = { -x, -y, -z, q }
        end
        rest("pelvis", L_THIGH, R_THIGH, L_THIGH, PELVIS); rest("chest", L_CLAV, R_CLAV, L_CLAV, SPINE6)
        rest("hand_l", 20, 18, L_HAND, 18); rest("hand_r", 21, 19, R_HAND, 19)
    end

    -- ===== where he is =====
    local function put(k, x, y, z, w, at, rx, ry, rz)                         -- turn, and a point: where it is now and at rest
        local p = part[k]
        local ax, ay, az = turn(x, y, z, w, rx, ry, rz)
        p[1], p[2], p[3], p[4], p[5], p[6], p[7] = x, y, z, w, P[at] - ax, P[at + 1] - ay, P[at + 2] - az
    end
    local SPINES = { "bm_spine0", "bm_spine1", "bm_spine2", "bm_spine3", "bm_spine4" }
    local sure = {}
    local function parts()
        local function dir(a, b) a, b = a * 3 - 2, b * 3 - 2; return P[b] - P[a], P[b + 1] - P[a + 1], P[b + 2] - P[a + 2] end
        local function two(k, a, b, c, d)
            local a1, a2, a3 = dir(a, b)
            local x, y, z, w = frame(a1, a2, a3, dir(c, d))
            local e = base[k]
            return mul(x, y, z, w, e[1], e[2], e[3], e[4])
        end
        local p1, p2, p3, p4 = exact("pelvis", PELVIS, PART.bm_pelvis, two("pelvis", L_THIGH, R_THIGH, L_THIGH, PELVIS))
        put("pelvis", p1, p2, p3, p4, 1, 0, -0.0121, 0.0561)
        local c1, c2, c3, c4 = exact("chest", SPINE6, PART.skel_spine6, two("chest", L_CLAV, R_CLAV, L_CLAV, SPINE6))
        put("chest", c1, c2, c3, c4, 25, 0, -0.0371, 0.5257)
        -- his back: up along the spine, and what is right goes over from his hips to his chest
        local g = p1 * c1 + p2 * c2 + p3 * c3 + p4 * c4 < 0.0 and -1.0 or 1.0
        for i = 0, 4 do
            local at, k = SPINE0 + i, (i + 1) / 6.0
            local x, y, z, w = p1 + (c1 * g - p1) * k, p2 + (c2 * g - p2) * k, p3 + (c3 * g - p3) * k, p4 + (c4 * g - p4) * k
            local n = 1.0 / sqrt(x * x + y * y + z * z + w * w + 1e-12)
            x, y, z, w = x * n, y * n, z * n, w * n
            local a, b = POINT[at], POINT[at + 1]
            local u1, u2, u3 = turn(x, y, z, w, b[2] - a[2], b[3] - a[3], b[4] - a[4])
            local v1, v2, v3 = dir(at, at + 1)
            local a1, a2, a3, a4 = arc(u1, u2, u3, v1, v2, v3)
            x, y, z, w = exact(KEYS[i + 2], at, PART[SPINES[i + 1]], mul(a1, a2, a3, a4, x, y, z, w))
            put(KEYS[i + 2], x, y, z, w, at * 3 - 2, a[2], a[3], a[4])
        end
        for s = 0, 1 do
            local clav, arm, elbow, hand = L_CLAV + s, L_ARM + s, L_ELBOW + s, L_HAND + s
            local a, b, c = POINT[clav], POINT[arm], POINT[elbow]
            local u1, u2, u3 = turn(c1, c2, c3, c4, b[2] - a[2], b[3] - a[3], b[4] - a[4])
            local a1, a2, a3, a4 = arc(u1, u2, u3, dir(clav, arm))
            local x, y, z, w = exact(s == 0 and "clav_l" or "clav_r", clav, PART[s == 0 and "skel_l_clavicle" or "skel_r_clavicle"], mul(a1, a2, a3, a4, c1, c2, c3, c4))
            put(s == 0 and "clav_l" or "clav_r", x, y, z, w, clav * 3 - 2, a[2], a[3], a[4])
            u1, u2, u3 = turn(x, y, z, w, c[2] - b[2], c[3] - b[3], c[4] - b[4])
            a1, a2, a3, a4 = arc(u1, u2, u3, dir(arm, elbow))
            x, y, z, w = mul(a1, a2, a3, a4, x, y, z, w)
            put(s == 0 and "arm_l" or "arm_r", x, y, z, w, arm * 3 - 2, b[2], b[3], b[4])
            local k = s == 0 and "hand_l" or "hand_r"
            local e = sure[k]
            if e and e.ok then x, y, z, w = part[k][1], part[k][2], part[k][3], part[k][4]      -- (his fingers aren't read any more)
            else x, y, z, w = two(k, 20 + s, 18 + s, hand, 18 + s) end
            x, y, z, w = exact(k, hand, PART[s == 0 and "skel_l_hand" or "skel_r_hand"], x, y, z, w)
            a = POINT[hand]
            put(k, x, y, z, w, hand * 3 - 2, a[2], a[3], a[4])
        end
    end
    local learn_, loose_
    -- Before anything moves him this frame: his skeleton as it was drawn last, from where he stood then
    function N.read(ped, px, py, pz, dt)
        N.good = false
        if not built then build() end
        if not bones or N.ped ~= ped then
            bones, N.ped, N.fresh = {}, ped, true
            for k in pairs(sure) do sure[k] = nil end
            N.forget()
            for i, b in ipairs(POINT) do
                local at = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, T.joaat(b[1]))
                if not at or at < 0 then bones = nil; N.lacks_ = b[1]; return false end
                bones[i] = at
            end
            for _, j in ipairs(joints) do
                local at = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, T.joaat(j.name))
                j.index = at and at >= 0 and at or nil
            end
        end
        local fingers = not (sure.hand_l and sure.hand_l.ok and sure.hand_r and sure.hand_r.ok)
        for i = 1, 25 do
            if i >= 18 and i <= 21 and not fingers then continue end
            local x, y, z = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, bones[i])
            if not x then return false end
            x, y, z = x - px, y - py, z - pz
            if x * x + y * y + z * z > 16.0 then return false end               -- not his skeleton: he was moved in between
            i = i * 3 - 2
            P[i], P[i + 1], P[i + 2] = x, y, z
        end
        N.who = ped
        parts()
        N.look(ped, px, py, pz, dt)
        learn_(ped)
        loose_(ped, px, py, pz)
        -- and a frame further: that is where it will be drawn. Not on foot: there his arms and legs turn back all the time, going on as in
        -- the last frame is wrong every time they do, and the hem jumps (ten degrees of his hand are seven centimetres there). One frame late it is smooth
        local on_foot = N.how and N.how.ground and (N.how.open or 0.0) <= 0.0
        N.ahead = clamp((N.ahead or 1.0) + (on_foot and -6.0 or 6.0) * dt, 0.0, 1.0)
        local k = N.fresh and 0.0 or clamp(dt / max(N.dt or dt, 0.002), 0.4, 1.6) * N.ahead
        for i = 1, 75, 3 do
            local x, y, z = P[i] - Q[i], P[i + 1] - Q[i + 1], P[i + 2] - Q[i + 2]
            local g = x * x + y * y + z * z < 0.16 and k or 0.0
            E[i], E[i + 1], E[i + 2] = P[i] + x * g, P[i + 1] + y * g, P[i + 2] + z * g
            Q[i], Q[i + 1], Q[i + 2] = P[i], P[i + 1], P[i + 2]
        end
        for _, key in ipairs(KEYS) do
            local a, b, w = part[key], was[key], will[key]
            local d = a[1] * b[1] + a[2] * b[2] + a[3] * b[3] + a[4] * b[4]
            local g = d < 0.0 and -1.0 or 1.0
            local f = abs(d) > 0.85 and k or 0.0
            local x, y, z, q = a[1] + (a[1] - b[1] * g) * f, a[2] + (a[2] - b[2] * g) * f, a[3] + (a[3] - b[3] * g) * f, a[4] + (a[4] - b[4] * g) * f
            local n = 1.0 / sqrt(x * x + y * y + z * z + q * q)
            w[1], w[2], w[3], w[4] = x * n, y * n, z * n, q * n
            w[5], w[6], w[7] = a[5] + (a[5] - b[5]) * f, a[6] + (a[6] - b[6]) * f, a[7] + (a[7] - b[7]) * f
            for i = 1, 7 do b[i] = a[i] end
        end
        N.dt, N.good = dt, true
        N.hold = clamp((N.hold or 0.0) + (N.armed and dt or -dt) / 0.3, 0.0, 1.0)
        return true
    end
    -- Did the joints go where they were sent? One is looked at every frame, five while it isn't known yet whether the second net obeys at all
    local ear = 0.0                                                            -- how surely the first ten do (1: they do, -1: they stay at rest)
    local TRY = 0.035                                                          -- for that they are first moved by this much
    local function look_at(j, ped, px, py, pz)
        if not j.index then j.score = -9 return end
        if not j.sent then return end
        local x, y, z = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, j.index)
        if not x then return end
        local p, m = j.p, part[j.on]
        local q1, q2, q3, q4 = mul(m[1], m[2], m[3], m[4], p[1], p[2], p[3], p[4])
        local ox, oy, oz = turn(m[1], m[2], m[3], m[4], p[5], p[6], p[7])
        ox, oy, oz = x - px - ox - m[5], y - py - oy - m[6], z - pz - oz - m[7]
        local function off(e)
            local a, b, c = turn(q1, q2, q3, q4, e[1], e[2], e[3])
            return sqrt((ox - a) ^ 2 + (oy - b) ^ 2 + (oz - c) ^ 2)
        end
        local a, r = off(j.eff), off(j.rest)
        local out = sqrt((j.eff[1] - j.rest[1]) ^ 2 + (j.eff[2] - j.rest[2]) ^ 2 + (j.eff[3] - j.rest[3]) ^ 2)
        j.off, j.out = a, out
        if not N.known and not j.first and out < 0.05 and N.second <= 0.0 then                     -- moved to and fro: what stays the same in it is only that his back isn't where it was reckoned
            local u, v, w = turn(q1, q2, q3, q4, (j.eff[1] - j.rest[1]) / out, (j.eff[2] - j.rest[2]) / out, (j.eff[3] - j.rest[3]) / out)
            local b1, b2, b3 = turn(q1, q2, q3, q4, j.rest[1], j.rest[2], j.rest[3])
            local g = (ox - b1) * u + (oy - b2) * v + (oz - b3) * w
            if abs(g) > 0.3 then return end
            j.sum, j.count = (j.sum or 0.0) + g / out, (j.count or 0) + 1
            if j.count >= 10 then j.score = j.sum / j.count > 0.5 and 3 or -3; j.last = j.score > 0 and 1 or -1 end
            return
        end
        if out < 0.06 then return end
        local k = a < 0.35 * out + 0.01 and a < r and 1 or r < 0.35 * out + 0.01 and -1 or 0
        j.last = k
        if j.first then
            if k ~= 0 and j.name ~= "ph_carriablechest" and j.name ~= "ph_duffleplayer" then ear = ear * 0.8 + k * 0.2 end      -- (these two are missing in some falls)
        elseif ear <= 0.5 then return end
        j.score = clamp(j.score + k, -6, 6)
    end
    -- Whether the second net obeys is found out for every place by itself: on foot and in the air, and on the seat of a car, where the
    -- game may work his body out in another way. A place starts clean, and it begins with all 26. It is only judged while the first ten
    -- do go where they are sent: when they don't either, nothing of the cape is shown, and that says nothing about the second net
    local nets = { foot = { wants = 1.0, tries = 0, name = "on foot" }, seat = { wants = 1.0, tries = 0, name = "in the car" } }
    local net, here, calm, again, deaf, seat = nets.foot, "foot", 0.0, 0.0, true, 0.0
    local function clean(all)
        for i, j in ipairs(joints) do if all or i > 10 then j.score, j.sum, j.count = 0, nil, nil end end
        if all then ear, deaf = 0.0, true; for _, j in ipairs(joints) do j.last = nil end end
    end
    local function heard(from, to)                                             -- how many go where they are sent, how many stay where they are
        local go, stay = 0, 0
        for i = from, to do local k = joints[i].last; if k == 1 then go = go + 1 elseif k == -1 then stay = stay + 1 end end
        return go, stay
    end
    function N.forget() for _, n in pairs(nets) do n.wants, n.tries, n.known, n.ok = 1.0, 0, nil, nil end; clean(true) end
    function N.look(ped, px, py, pz, dt)
        local place = N.place or "foot"
        if place ~= here then
            here, net, calm = place, nets[place], 0.0
            if place == "seat" and net.known and not net.ok and net.tries < 3 then net.known, net.wants, net.tries = nil, 1.0, net.tries + 1 end
            clean(true)
        end
        calm = N.wrote and N.judge and (N.weight or 0.0) >= 0.95 and calm + dt or 0.0
        if calm > 0.5 then
            N.turn_ = (N.turn_ or 0) % (net.known and #joints or 10) + 1
            look_at(joints[N.turn_], ped, px, py, pz)
            if not net.known then
                N.frames = (N.frames or 0) + 1
                for i = 11, #joints do if (i + N.frames) % 4 == 0 then look_at(joints[i], ped, px, py, pz) end end
            end
            if ear <= 0.5 then
                if not deaf then deaf = true; clean(false) end
            else
                deaf = false
                local yes, no = 0, 0
                for i = 11, #joints do local k = joints[i].score; if k >= 2 then yes = yes + 1 elseif k <= -2 then no = no + 1 end end
                if no > 4 or not net.known and (yes + no >= 14 or yes >= 8 and no == 0) then
                    local ok = no <= 2
                    if ok ~= net.ok or not net.known then
                        local go, stay = heard(1, 10)
                        log(string.format("cape: %s: second net %s (%d of 16 joints go where they are sent, %d don't; of the first ten %d do, %d don't)%s", net.name,
                            ok and "obeys, so all 26 joints carry it" or "stays on his back, so ten joints carry it", yes, no, go, stay, net.tries > 0 and ", look " .. net.tries + 1 or ""))
                    end
                    net.known, net.ok, net.wants, again = true, ok, ok and 1.0 or 0.0, 30.0
                    if not ok then clean(false) end
                    if ok and here == "foot" and T.store then T.store() end
                elseif net.known and not net.ok and here == "foot" and net.tries < 5 then      -- switched off on foot: now and then it is looked at again
                    again = again - dt
                    if again <= 0.0 then net.known, net.tries, again = nil, net.tries + 1, 30.0; clean(false) end
                end
            end
            if here == "seat" and seat < 3.0 then                               -- once, for the log: what is seen of it in a car
                seat = seat + dt
                if seat >= 3.0 then
                    local a, b = heard(1, 10)
                    local c, d = heard(11, #joints)
                    log(string.format("cape: in the car, after 3 s on the seat: of the first ten joints %d go where they are sent and %d stay at rest, of the other 16 %d and %d (sent %.0f %%)", a, b, c, d, N.second * 100.0))
                end
            end
        end
        N.known, N.trying = net.known, calm > 0.5
        N.second = clamp(N.second + clamp(net.wants - N.second, -2.0 * dt, 2.0 * dt), 0.0, 1.0)
    end

    -- ===== the cloth =====
    -- Four joints on his hands (xh, ch) aren't always at rest in the game's own movements. That matters while what is sent is only
    -- partly seen: then how they sit has to be known. A game call tells how a joint is turned. It isn't known in which form, so it is
    -- first held against how his hands are really turned, and only used when it fits
    local LOOSE = { 6, 7, 9, 10 }
    local form, tried, asked = nil, { 0, 0, 0, 0 }, 0
    local function told(ped, index, how)                                       -- how: 1, 2 radians; 3, 4 degrees; the odd ones ask with false
        local a, b, c = game("ENTITY::_GET_WORLD_ROTATION_OF_ENTITY_BONE", "h,i32,b,i32->v3", ped, index, how % 2 == 0, 2)
        if type(a) ~= "number" or type(c) ~= "number" or a ~= a or b ~= b or c ~= c then return nil end
        local k = how > 2 and math.pi / 360.0 or 0.5
        a, b, c = a * k, b * k, c * k
        local x, y, z, w = mul(0.0, 0.0, sin(c), cos(c), sin(a), 0.0, 0.0, cos(a))
        return mul(x, y, z, w, 0.0, sin(b), 0.0, cos(b))
    end
    -- How a bone of his is turned: as the game says it, once that has been right a few times. (Worked out from points that the game
    -- gives to about half a millimetre it shakes by up to a degree, and at the hem that is one or two centimetres)
    function exact(k, bone, rest, x, y, z, w)
        if not form then return x, y, z, w end
        local e = sure[k]
        if not e then e = { hits = 0, asked = 0 }; sure[k] = e end
        if not e.ok and e.asked >= 40 then return x, y, z, w end
        local a, b, c, d = told(N.who, bones[bone], form)
        if not a then e.ok = nil; e.asked = e.asked + 1; return x, y, z, w end
        a, b, c, d = mul(a, b, c, d, -rest[1], -rest[2], -rest[3], rest[4])
        if not e.ok then
            e.asked = e.asked + 1
            e.hits = abs(a * x + b * y + c * z + d * w) > 0.985 and e.hits + 1 or 0
            if e.hits < 5 then return x, y, z, w end
            e.ok = true
        end
        return a, b, c, d
    end
    local function learn(ped)
        if form or asked >= 24 or not T.guard or not T.guard("cape_turn") then return end
        asked = asked + 1
        local hand = asked % 2 == 0 and "hand_l" or "hand_r"
        local index, m, p = bones[hand == "hand_l" and L_HAND or R_HAND], part[hand], PART[hand == "hand_l" and "skel_l_hand" or "skel_r_hand"]
        local q1, q2, q3, q4 = mul(m[1], m[2], m[3], m[4], p[1], p[2], p[3], p[4])
        for how = 1, 4 do
            local a, b, c, d = told(ped, index, how)
            if a and abs(a * q1 + b * q2 + c * q3 + d * q4) > 0.992 then tried[how] = tried[how] + 1 end
            if tried[how] >= 8 then form = how; break end
        end
        if form then T.guard("cape_turn", true); log("cape: how his joints are turned can be read (form " .. form .. ")")
        elseif asked == 24 then T.guard("cape_turn", true); log(string.format("cape: how his joints are turned can't be read (%d %d %d %d of 24)", tried[1], tried[2], tried[3], tried[4])) end
    end
    local function loose(ped, px, py, pz)
        local w = N.weight
        if not form or not w or w > 0.985 then return end
        for _, n in ipairs(LOOSE) do
            local j = joints[n]
            local s = j.told
            if j.sent and j.index and s then
                local m, p = part[j.on], j.p
                local h1, h2, h3, h4 = mul(m[1], m[2], m[3], m[4], p[1], p[2], p[3], p[4])
                local a, b, c, d = told(ped, j.index, form)
                if a then
                    a, b, c, d = mul(-h1, -h2, -h3, h4, a, b, c, d)            -- as it is drawn; from there away from what was sent
                    local u1, u2, u3, u4 = mul(-s[1], -s[2], -s[3], s[4], a, b, c, d)
                    if u4 < 0.0 then u1, u2, u3, u4 = -u1, -u2, -u3, -u4 end
                    local v = sqrt(u1 * u1 + u2 * u2 + u3 * u3)
                    if v > 1e-4 then
                        local k = 2.0 * math.atan2(v, u4) / (1.0 - w) * 0.5
                        local e = sin(k) / v
                        a, b, c, d = mul(s[1], s[2], s[3], s[4], u1 * e, u2 * e, u3 * e, cos(k))
                    end
                    local t, r = j.base_turn, j.turn
                    if abs(a * r[1] + b * r[2] + c * r[3] + d * r[4]) > 0.99 then a, b, c, d = r[1], r[2], r[3], r[4] end
                    if n == 6 then N.steady = (N.steady or 0) + 1 end
                    if abs(t[1] * a + t[2] * b + t[3] * c + t[4] * d) < 0.996 then N.steady = 0 end
                    t[1], t[2], t[3], t[4] = a, b, c, d
                end
                local x, y, z = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, j.index)
                if x then
                    local ox, oy, oz = turn(m[1], m[2], m[3], m[4], p[5], p[6], p[7])
                    x, y, z = turn(-h1, -h2, -h3, h4, x - px - ox - m[5], y - py - oy - m[6], z - pz - oz - m[7])
                    local r, k = j.base, 1.0 / (1.0 - w)
                    r[1], r[2], r[3] = (x - s[5] * w) * k, (y - s[6] * w) * k, (z - s[7] * w) * k
                    if abs(r[1]) + abs(r[2]) + abs(r[3]) > 4.0 or abs(r[1] - j.rest[1]) + abs(r[2] - j.rest[2]) + abs(r[3] - j.rest[3]) < 0.12 then r[1], r[2], r[3] = j.rest[1], j.rest[2], j.rest[3] end
                end
            end
        end
    end

    local function place(k, x, y, z)                                          -- a point of his body at rest, where it will be
        local w = will[k]
        local a, b, c = turn(w[1], w[2], w[3], w[4], x, y, z)
        return a + w[5], b + w[6], c + w[7]
    end
    learn_, loose_ = learn, loose
    -- the top row is held by his back and, outside, by his upper arms
    local ARM = { 0.72, 0.30, 0.25, 0.0, 0.0, 0.0, 0.25, 0.30, 0.72 }
    local TX, TY, TZ = table.create(18, 0.0), table.create(18, 0.0), table.create(18, 0.0)
    local function held()
        for i = 1, 18 do
            local c = (i - 1) % 9 + 1
            local x, y, z = place(i <= 9 and "spine3" or "spine1", RX[i], RY[i], RZ[i])
            local k = ARM[c] * (i <= 9 and 1.0 or 0.45)
            if k > 0.0 then
                local a, b, d = place(c < 5 and "arm_r" or "arm_l", RX[i], RY[i], RZ[i])
                x, y, z = x + (a - x) * k, y + (b - y) * k, z + (d - z) * k
            end
            TX[i], TY[i], TZ[i] = x, y, z
        end
    end
    local function start(vx, vy, vz)                                          -- as on the model, going the way he goes
        for i = 1, COUNT do
            local r = (i - 1) // 9
            local x, y, z = place(r < 2 and "spine3" or r < 5 and "spine1" or "pelvis", RX[i], RY[i], RZ[i])
            X[i], Y[i], Z[i], VX[i], VY[i], VZ[i] = x, y, z, vx, vy, vz
        end
        for i = 1, 18 do X[i], Y[i], Z[i] = TX[i], TY[i], TZ[i] end
    end
    -- his body as round bars: from, to, how thick. (torso, seat, thighs, lower legs, arms)
    local BAR = {}
    local reach = { 0.12, 0.22, 0.34, 0.40, 0.40, 0.40, 0.34, 0.22, 0.12 }      -- how far in front of a leg a strip can have got and still be brought back
    local function bars()
        local function bar(k, a1, a2, a3, b1, b2, b3, r)
            local b = BAR[k]
            if not b then b = {}; BAR[k] = b end
            local x, y, z = b1 - a1, b2 - a2, b3 - a3
            local l = 1.0 / (x * x + y * y + z * z + 1e-9)
            b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8] = a1, a2, a3, x, y, z, l, r
            -- which way his back is, square to the bar; the last number: how much of it is left
            local w = will.pelvis
            local u1, u2, u3 = turn(w[1], w[2], w[3], w[4], 0.0, -1.0, 0.0)
            local k = (u1 * x + u2 * y + u3 * z) * l
            u1, u2, u3 = u1 - x * k, u2 - y * k, u3 - z * k
            l = sqrt(u1 * u1 + u2 * u2 + u3 * u3)
            k = 1.0 / (l + 1e-9)
            b[9], b[10], b[11], b[12] = u1 * k, u2 * k, u3 * k, l
        end
        local function at(i) i = i * 3 - 2; return E[i], E[i + 1], E[i + 2] end
        local x, y, z = place("pelvis", 0.0, -0.045, 0.02)
        bar(1, x, y, z, place("spine4", 0.0, -0.075, 0.36))
        BAR[1][8] = 0.165
        x, y, z = place("pelvis", -0.075, -0.075, -0.05)
        local a, b, c = place("pelvis", 0.075, -0.075, -0.05)
        bar(2, x, y, z, a, b, c, 0.125)
        for s = 0, 1 do
            x, y, z = at(L_THIGH + s); a, b, c = at(L_KNEE + s)
            bar(3 + s, x, y, z, a, b, c, 0.135)
            x, y, z = at(L_FOOT + s)
            local h1, h2, h3 = will.pelvis[1], will.pelvis[2], will.pelvis[3]
            h1, h2, h3 = turn(h1, h2, h3, will.pelvis[4], 0.0, -0.035, -0.03)
            bar(5 + s, a, b, c, x + h1, y + h2, z + h3, 0.122)
            x, y, z = at(L_ARM + s); a, b, c = at(L_ELBOW + s)
            bar(7 + s, x, y, z, a, b, c, 0.075)
            x, y, z = at(L_HAND + s)
            bar(9 + s, a, b, c, x, y, z, 0.065)
        end
    end

    -- ===== the wind in the cloth =====
    -- Three things push on every bit of it, always square to the cloth: a slow swell that fills the panels between the ribs, the
    -- flapping (a long wave that runs from the front edge to the hem) and the flutter of the last rows. Gusts run through the
    -- cloth with them: they are drawn anew all the time, so nothing repeats.
    local AIR, SOFT = table.create(COUNT, 0.0), table.create(9, 1.0)
    local breeze = { flap = 0.0, flick = 2.0, swell = 1.0, drift = 0.0, load = 0.0, at = 0.0, seed = 48271, knots = {} }
    for k = 1, 4 do breeze.knots[k] = { 0.5, 0.4, 0.6 } end
    local FLAP = { 0.0, 0.05, 0.16, 0.38, 0.62, 0.80, 0.92, 1.0, 1.0 }        -- by row: the front edge is held, the hem is free
    local EDGE = { 0.0, 0.0, 0.0, 0.04, 0.10, 0.22, 0.45, 0.75, 1.0 }
    local FULL = { 0.0, 0.25, 0.60, 0.90, 1.0, 0.95, 0.80, 0.55, 0.30 }
    local SIDE = { 0.95, 1.05, 0.95, 0.80, 0.42, 0.80, 0.95, 1.05, 0.95 }      -- by column, in the open wing: least over his back and at the tips
    local PANEL = { 0.0, 1.0, 0.25, 1.0, 0.0, 1.0, 0.25, 1.0, 0.0 }
    local function gusty(k, back)                                              -- 0..1, back: how much earlier (1 = one knot)
        local n, p = breeze.knots[k], breeze.at - back
        local a, b = n[2], n[3]
        if p < 0.0 then p = p + 1.0; a, b = n[1], n[2] end
        return a + (b - a) * p * p * (3.0 - 2.0 * p)
    end
    -- air: how much wind (0 = none), speed: m/s, bank: how fast he turns (left is more than 0), gust: the weather's wind in m/s
    local function blow(air, dt, speed, open, steep, sink, bank, gust)
        local b = breeze
        b.at = b.at + dt * (1.5 + 0.03 * min(speed, 40.0))
        while b.at >= 1.0 do
            b.at = b.at - 1.0
            for k = 1, 4 do
                local n = b.knots[k]
                b.seed = b.seed * 16807 % 2147483647
                n[1], n[2], n[3] = n[2], n[3], b.seed / 2147483647
            end
        end
        local beat = min(1.2 + 0.095 * speed, 4.4) * (0.80 + 0.40 * gusty(3, 0.0))
        b.flap = (b.flap + 6.2832 * beat * dt) % 628.32
        b.flick = (b.flick + 6.2832 * min(beat * 1.9, 7.0) * dt) % 628.32
        b.swell = (b.swell + 6.2832 * (0.45 + 0.012 * speed) * dt) % 628.32
        b.drift = (b.drift + 0.9 * dt) % 6.2832
        b.load = b.load + (clamp(bank, -1.5, 1.5) - b.load) * (1.0 - exp(-5.0 * dt))
        local much = air * S.WIND
        if much <= 0.0 then
            for i = 1, COUNT do AIR[i] = 0.0 end
            for r = 1, 9 do SOFT[r] = 1.0 end
            return 0.0
        end
        much = much * (1.15 - 0.3 * S.WEIGHT) * (1.1 - 0.2 * S.STIFF)
        local flat = smooth(open)
        local tight = flat * steep
        local fast = min(speed, 45.0) / 16.0
        -- how hard each of the three pushes (m/s2)
        local flap = much * (min((2.6 + 0.05 * speed) * speed, 45.0) * (1.0 - flat) + flat * (44.0 + 38.0 * min(fast, 1.8)) * (1.0 - 0.55 * tight))
        local flick = much * (min((1.0 + 0.02 * speed) * speed, 20.0) * (1.0 - flat) + flat * 20.0 * min(fast, 1.8) * (1.0 + 0.3 * tight))
        local swell = much * flat * 9.0 * (1.35 - 0.35 * min(fast, 1.6)) * (1.0 - 0.7 * tight)
        for r = 1, 9 do SOFT[r] = 1.0 - air * flat * (0.09 * (r - 1)) * (1.0 - 0.45 * steep) end
        local run, close = 0.60 + 0.20 * clamp((speed - 10.0) / 20.0, 0.0, 1.0), 1.0
        local lean, slip = 0.34, 0.17 + 0.20 * sin(b.drift)                    -- the wave runs outwards too, and the two sides are never quite together
        local sw = sin(b.swell)
        for r = 2, 9 do
            local back = 0.085 * (r - 1)
            local right, left = 0.45 + 1.1 * gusty(1, back), 0.45 + 1.1 * gusty(2, back)
            local a, q = b.flap - run * (r - 1), b.flick - close * (r - 1)
            local as, ac, qs, qc = sin(a) * flap * FLAP[r], cos(a) * flap * FLAP[r], sin(q) * flick * EDGE[r], cos(q) * flick * EDGE[r]
            local full = swell * FULL[r]
            local press = b.load * 6.0 * much * flat * FULL[r]
            for c = 1, 9 do
                local k = c - 5
                local o = k < 0 and -k or k
                local g = k < 0 and right or k > 0 and left or (right + left) * 0.5
                local p, s = -lean * o - slip * k, 1.35 * o + 0.6 * k
                AIR[(r - 1) * 9 + c] = (as * cos(p) + ac * sin(p)) * g * (1.0 + (SIDE[c] - 1.0) * flat)
                    + (qs * cos(s) - qc * sin(s)) * (1.6 - g * 0.6)
                    + full * PANEL[c] * (sw * 0.6 + (g - 1.0) * 1.4) - press * k * 0.25
            end
        end
        return flat * much * 0.017 * min(speed * speed, 800.0) * (0.8 + 0.4 * gusty(4, 0.0))
    end

    -- the wing: every point's place, and how hard it is pulled there. The middle bars hold it like the ribs of an umbrella, the cloth between them bulges
    local RIB = { 1.0, 0.42, 0.75, 0.40, 0.85, 0.40, 0.75, 0.42, 1.0 }
    local function wing(open, steep, sit, how_r)            -- how_r: his right hand is busy throwing: the wing doesn't go with it
        local m = will.chest
        local q1, q2, q3, q4, mx, my, mz = m[1], m[2], m[3], m[4], m[5], m[6], m[7]
        if open > 0.0 then
            local h, d = HAND[1], HAND[2]
            local hx, hy, hz = h[1] + (d[1] - h[1]) * steep, h[2] + (d[2] - h[2]) * steep, h[3] + (d[3] - h[3]) * steep
            local lx, ly, lz = E[46] - mx, E[47] - my, E[48] - mz
            lx, ly, lz = turn(-q1, -q2, -q3, q4, lx, ly, lz)
            local rx, ry, rz = E[49] - mx, E[50] - my, E[51] - mz
            rx, ry, rz = turn(-q1, -q2, -q3, q4, rx, ry, rz)
            lx, ly, lz, rx, ry, rz = clamp(lx + hx, -0.6, 0.6), clamp(ly - hy, -0.6, 0.6), clamp(lz - hz, -0.6, 0.6), clamp(rx - hx, -0.6, 0.6), clamp(ry - hy, -0.6, 0.6), clamp(rz - hz, -0.6, 0.6)
            local spread = smooth(open)
            local hard = S.WING * spread * (1.0 - 0.45 * steep)
            for i = 10, COUNT do
                local c, r = (i - 1) % 9 - 4, (i - 1) // 9
                local x, y, z = W1[i] + (D1[i] - W1[i]) * steep, W2[i] + (D2[i] - W2[i]) * steep, W3[i] + (D3[i] - W3[i]) * steep
                local k = (abs(c) * 0.25) ^ 1.5 * min(1.0, 0.45 + 0.08 * r)
                if c > 0 then x, y, z = x + lx * k, y + ly * k, z + lz * k else k = k * (1.0 - (how_r or 0.0)); x, y, z = x + rx * k, y + ry * k, z + rz * k end
                x, y, z = turn(q1, q2, q3, q4, x, y, z)
                x, y, z = x + mx, y + my, z + mz
                local w = RIB[c + 5] * hard
                w = 26.0 * w * (1.0 - 0.035 * r) * sqrt(SOFT[r + 1])
                local a, b = w * w, GK[i] * (1.0 - spread)
                local f = b / (a + b + 1e-6)
                GX[i], GY[i], GZ[i] = x + (GX[i] - x) * f, y + (GY[i] - y) * f, z + (GZ[i] - z) * f
                GK[i], GD[i] = a + b, 1.5 * w + GD[i] * (1.0 - spread)
            end
        end
        if sit > 0.0 then                                                     -- in the car he sits on it: down his back, then folded on the seat
            for i = 10, COUNT do
                local r = (i - 1) // 9
                local x, y, z
                if r < 3 then x, y, z = place("spine1", RX[i] * 0.9, max(RY[i], -0.24), RZ[i])
                else
                    local k = (r - 3) / 5.0
                    x, y, z = place("pelvis", RX[i] * (0.62 - 0.10 * k), -0.20 + 0.10 * k, -0.115 - 0.03 * k)
                end
                GX[i], GY[i], GZ[i] = open > 0.0 and GX[i] + (x - GX[i]) * sit or x, open > 0.0 and GY[i] + (y - GY[i]) * sit or y, open > 0.0 and GZ[i] + (z - GZ[i]) * sit or z
                local w = 16.0 * sit
                GK[i], GD[i] = max(GK[i], w * w), max(GD[i], 1.8 * w)
            end
        end
    end
    -- Gathered (he climbs into a car or out of it): drawn up close to his back, narrow, the hem no lower than his hips
    local function gather(much)
        local g = smooth(much)
        for i = 19, COUNT do
            local c, r = (i - 1) % 9, (i - 1) // 9
            local k = (r - 1) / 7.0
            local o = c + 10
            local x, y, z = place("spine1", RX[o] * (0.88 - 0.30 * k), RY[o] * (1.0 - 0.10 * k) - 0.02 * k * PLEAT[c + 1], 0.11 - 0.23 * k)
            GX[i], GY[i], GZ[i] = GX[i] + (x - GX[i]) * g, GY[i] + (y - GY[i]) * g, GZ[i] + (z - GZ[i]) * g
            local w = 20.0 * min(1.0, 2.5 * much)
            GK[i], GD[i] = max(GK[i], w * w), max(GD[i], 1.8 * w)
        end
    end
    -- How it would lie if nothing disturbed it: one broad sheet from his shoulders along the way that its weight and the air
    -- together pull it. It is drawn there gently: that keeps it from crumpling, and everything else in it is its own movement
    -- Standing (hang = 1) that sheet is narrower and falls straight down in a few long folds, behind his hips and never under the ground
    local flow = { 0.0, 0.0, 0.0 }
    local pleat = table.create(9, 0.0)
    -- lull 0..1: he crouches on an edge, bent and turned so far that his chest looks 50 degrees past: there his hips say where behind and where right is
    local function stream(sx, sy, sz, speed, b1, b2, b3, heavy, dt, much, hang, still, low, lull)
        local k = 0.285 * heavy * speed
        local e = 1.0 - exp(-7.0 * dt)
        flow[1], flow[2], flow[3] = flow[1] + (-sx * k - flow[1]) * e, flow[2] + (-sy * k - flow[2]) * e, flow[3] + (-sz * k - flow[3]) * e
        local d1, d2, d3 = flow[1], flow[2], flow[3] - 9.81
        local n = 1.0 / sqrt(d1 * d1 + d2 * d2 + d3 * d3 + 1e-6)
        d1, d2, d3 = d1 * n, d2 * n, d3 * n
        local u1, u2 = b1, b2                                                  -- straight back, however he bends
        n = sqrt(u1 * u1 + u2 * u2)
        if n > 0.05 then u1, u2 = u1 / n, u2 / n end
        local h1, h2 = 0.0, 0.0
        if lull then
            local q = will.pelvis
            h1, h2 = turn(q[1], q[2], q[3], q[4], 1.0, 0.0, 0.0)
            n = 1.0 / max(sqrt(h1 * h1 + h2 * h2), 0.05)
            h1, h2 = h1 * n, h2 * n
            u1, u2 = u1 + (h2 - u1) * lull, u2 + (-h1 - u2) * lull
            n = 1.0 / max(sqrt(u1 * u1 + u2 * u2), 0.05)
            u1, u2 = u1 * n, u2 * n
        end
        if hang > 0.0 then
            b1, b2, b3 = b1 + (u1 - b1) * hang, b2 + (u2 - b2) * hang, b3 * (1.0 - hang)
            n = 1.0 / sqrt(b1 * b1 + b2 * b2 + b3 * b3 + 1e-6)
            b1, b2, b3 = b1 * n, b2 * n, b3 * n
        end
        local f, least = d1 * b1 + d2 * b2 + d3 * b3, 0.05 - 0.03 * hang       -- never into his back
        if f < least then
            local flat = 1.0 - f * f                                           -- lying on his front nearly nothing is left of it, and that rest pointed up: then towards his feet
            f = least - f
            d1, d2, d3 = d1 + b1 * f, d2 + b2 * f, d3 + b3 * f
            if flat < 0.16 and N.lying then                                     -- (in the water or on the ground. In the air it stays as it was)
                local c, k = will.chest, smooth(1.0 - sqrt(max(flat, 0.0)) * 2.5)
                local f1, f2, f3 = turn(c[1], c[2], c[3], c[4], 0.0, 0.0, -1.0)
                d1, d2, d3 = d1 + f1 * k, d2 + f2 * k, d3 + f3 * k
            end
            n = 1.0 / sqrt(d1 * d1 + d2 * d2 + d3 * d3 + 1e-6)
            d1, d2, d3 = d1 * n, d2 * n, d3 * n
        end
        local c = will.chest
        local r1, r2, r3 = turn(c[1], c[2], c[3], c[4], 1.0, 0.0, 0.0)
        if lull then r1, r2, r3 = r1 + (h1 - r1) * lull, r2 + (h2 - r2) * lull, r3 * (1.0 - lull) end
        f = r1 * d1 + r2 * d2 + r3 * d3
        r1, r2, r3 = r1 - d1 * f, r2 - d2 * f, r3 - d3 * f
        n = 1.0 / sqrt(r1 * r1 + r2 * r2 + r3 * r3 + 1e-6)
        r1, r2, r3 = r1 * n, r2 * n, r3 * n
        f = b1 * d1 + b2 * d2 + b3 * d3
        local n1, n2, n3 = b1 - d1 * f, b2 - d2 * f, b3 - d3 * f               -- out from it, on the side away from him
        n = 1.0 / sqrt(n1 * n1 + n2 * n2 + n3 * n3 + 1e-6)
        n1, n2, n3 = n1 * n, n2 * n, n3 * n
        local wide = 0.90 - 0.30 * smooth((speed - 13.0) / 17.0)               -- fast, the air pulls it together
        local w = (1.5 + 6.6 * S.STIFF) * much * (1.0 + 0.55 * still)
        local free = 1.0 - 0.55 * smooth((speed - 1.5) / 5.0)                  -- how much of the way it hangs on the model is left
        local t = N.time
        for c = 1, 9 do pleat[c] = S.FOLDS * (PLEAT[c] + 0.12 * sin(t * 0.55 + c * 1.9)) end      -- (they breathe a little)
        local hx, hy, hz = place("pelvis", 0.0, -0.01, -0.02)
        local leave = 1.1 + (LEAVE - 1.1) * still                            -- (walking, his legs need the room)
        for i = 19, COUNT do
            local c, r = (i - 1) % 9, (i - 1) // 9
            local o = c + 10
            local l, x, z = TR[i] - TR[o], RX[i] * wide - RX[o], (RY[o] - RY[i]) * free
            if hang > 0.0 then
                x = x + (HALF[r + 1] * (4 - c) * 0.25 - RX[o] - x) * hang
                z = z + ((RY[o] - RY[i]) * leave + DEEP[r + 1] * pleat[c + 1] - z) * hang
            end
            local x1, y1, z1 = TX[o] + d1 * l + r1 * x + n1 * z, TY[o] + d2 * l + r2 * x + n2 * z, TZ[o] + d3 * l + r3 * x + n3 * z
            if hang > 0.0 then
                local side = (c - 4) * 0.25
                local d = (0.21 - 0.15 * side * side) * min(1.0, (hz + 0.12 - z1) * 4.0) - (x1 - hx) * u1 - (y1 - hy) * u2 + DEEP[r + 1] * pleat[c + 1] * 0.6      -- bent over, it falls over his seat
                if d > 0.0 and z1 < hz + 0.12 then d = d * hang; x1, y1 = x1 + u1 * d, y1 + u2 * d end
                if still > 0.0 and side ~= 0.0 then                            -- and behind his heels, wherever he has put them
                    local f = side < 0.0 and R_FOOT * 3 or L_FOOT * 3
                    local k = 1.35 - (z1 - E[f]) * 4.0
                    if k > 0.0 then
                        d = (E[f - 2] - x1) * u1 + (E[f - 1] - y1) * u2 + 0.17
                        if d > 0.0 then d = d * still * hang * min(k, 1.0) * (1.0 - 0.5 * side * side); x1, y1 = x1 + u1 * d, y1 + u2 * d end
                    end
                end
                if low then                                                    -- what is too long for him lies on the ground behind him
                    d = low + 0.03 + N.tilt * (x1 * u1 + y1 * u2) - z1
                    if d > 0.0 then z1 = z1 + d * hang; d = d * hang * 0.8; x1, y1 = x1 + u1 * d, y1 + u2 * d end
                end
            end
            GX[i], GY[i], GZ[i] = x1, y1, z1
            local k = w * (1.12 - 0.05 * r)
            GK[i], GD[i] = k * k, (0.9 + 0.6 * still) * k
            if lull then GK[i], GD[i] = GK[i] * (1.0 + 3.0 * lull), GD[i] * (1.0 + lull) end      -- and it lies firmer there
        end
        for i = 10, 18 do GX[i], GY[i], GZ[i], GK[i], GD[i] = TX[i], TY[i], TZ[i], w * w * 2.0, w end
    end
    local FOLD = table.create(9, 0.0)
    local lengths = { -1.0, -1.0, -1.0, -1.0, -1.0 }
    local PULL, PUSH = { 1.0, 0.9, 0.55, 0.0, 0.0, 0.0 }, { 0.55, 0.45, 0.14, 0.10, 0.16, 0.45 }
    local pull, push = table.create(6, 0.0), table.create(6, 0.0)
    local PA, PB, SA, SB = {}, {}, {}, {}                                  -- pulled and pushed: each end's part
    local function threads(open, steep, fold, hang)
        local l = lengths
        if abs(l[1] - open) + abs(l[2] - steep) + abs(l[3] - fold) + abs(l[4] - S.STIFF) + abs(l[5] - hang) * 0.25 < 0.004 then return end
        l[1], l[2], l[3], l[4], l[5] = open, steep, fold, S.STIFF, hang
        local e = smooth(open)
        for k = 1, #CI do
            local a = CR[k]
            if KP[k] == 5 then a = a * (1.0 - 0.10 * fold * (KS[k] - 2) / 7.0) end                  -- at rest it wants to lie in folds, deeper down to the hem
            if KP[k] == 6 then a = a * 0.80 end
            a = a + (CH[k] - a) * hang
            CL[k] = a + (CW[k] + (CS[k] - CW[k]) * steep - a) * e
        end
        for i = 10, COUNT do TL[i] = (TR[i] + (TW[i] + (TS[i] - TW[i]) * steep - TR[i]) * e) * (1.02 + 0.04 * e) end
        local s = S.STIFF
        for k = 1, 6 do pull[k], push[k] = PULL[k], PUSH[k] * (k >= 4 and 0.3 + 1.4 * s or 0.6 + 0.8 * s) end
        pull[2], pull[3] = pull[2] * (1.0 - 0.6 * e), pull[3] * (1.0 - 0.7 * e)
        for k = 1, #CI do
            local a, b, c, d = WA[k], WB[k], pull[KP[k]], push[KP[k]]
            PA[k], PB[k], SA[k], SB[k] = a * c, b * c, a * d, b * d
        end
    end

    -- how: open 0..1 the wing, steep 0..1 half closed, sit 0..1 in the car, ground: he stands on something, wet 0..1, free_r 0..1: his right hand throws
    local function step(px, py, pz, vx, vy, vz, dt, how)
        if not N.good then return false end
        dt = clamp(dt, 0.001, 0.05)
        N.time = N.time + dt
        held(); bars()
        -- how he moved since the last frame. A jump from one place to another is none
        local mx, my, mz = vx, vy, vz
        if mx * mx + my * my + mz * mz > 6400.0 then mx, my, mz = 0.0, 0.0, 0.0 end
        if N.px and not N.fresh then
            local x, y, z = px - N.px, py - N.py, pz - N.pz
            local ax, ay, az = x / dt, y / dt, z / dt
            local was = N.mx and (ax - N.mx) ^ 2 + (ay - N.my) ^ 2 + (az - N.mz) ^ 2 or 1e9
            if min(was, (ax - vx) ^ 2 + (ay - vy) ^ 2 + (az - vz) ^ 2) < 400.0 and ax * ax + ay * ay + az * az < 6400.0 then mx, my, mz = ax, ay, az
            elseif x * x + y * y + z * z > 6.0 then N.fresh, mx, my, mz = true, 0.0, 0.0, 0.0      -- the game took him somewhere else: it hangs on him there from the start
            else mx, my, mz = N.mx, N.my, N.mz end
        end
        N.px, N.py, N.pz = px, py, pz
        if N.fresh then start(mx, my, mz); N.fresh = false; N.mx, N.my, N.mz = mx, my, mz end
        local ox, oy, oz = N.mx, N.my, N.mz                                    -- the speed goes over evenly inside the frame
        N.mx, N.my, N.mz = mx, my, mz

        local open, steep, sit = how.open or 0.0, how.steep or 0.0, how.sit or 0.0
        local bk1, bk2, bk3 = turn(will.chest[1], will.chest[2], will.chest[3], will.chest[4], 0.0, -1.0, 0.0)
        N.open, N.steep, N.sit = open, steep, sit
        N.calm = (N.calm or 0.0) + (1.0 - smooth((sqrt(mx * mx + my * my + mz * mz) - 1.0) / 5.0) - (N.calm or 0.0)) * (1.0 - exp(-3.0 * dt))
        local pulled = true
        local gone = N.gone
        local own, wet = sqrt(mx * mx + my * my + mz * mz), how.wet or 0.0
        local fast = sqrt((mx - gone[1]) ^ 2 + (my - gone[2]) ^ 2 + (mz - gone[3]) ^ 2)
        local yaw = math.atan2(bk2, bk1)
        local spin = N.yaw and abs((yaw - N.yaw + math.pi) % (2.0 * math.pi) - math.pi) / dt or 0.0
        N.yaw = yaw
        local still = (1.0 - smooth((own - 0.3) / 1.2)) * (1.0 - smooth((spin - 0.8) / 2.0))      -- (turning on the spot, his legs need the room too)
        N.still = (N.still or 0.0) + (still - (N.still or 0.0)) * (1.0 - exp(-4.0 * dt))
        local drawn, gathers = N.drawn or 0.0, how.gather or 0.0
        if N.place == "seat" and gathers < drawn then gathers = max(gathers, min(drawn, 1.0 - sit)) end      -- in the car it is let go as it comes to lie on the seat
        drawn = drawn + clamp(gathers - drawn, -10.0 * dt, 10.0 * dt)
        N.drawn = drawn
        N.folded = drawn >= 0.3 or N.folded == true and N.place == "seat"     -- then nothing pulls it straight until it lies there
        local folded = N.folded
        N.hangs = (N.hangs or 0.0) + (1.0 - smooth((own - 0.7) / 2.6) - (N.hangs or 0.0)) * (1.0 - exp(-3.0 * dt))
        local hang = N.hangs * (1.0 - smooth(open)) * (1.0 - wet) * (1.0 - drawn)
        N.tilt = (N.tilt or 0.0) + ((how.tilt or 0.0) - (N.tilt or 0.0)) * (1.0 - exp(-4.0 * dt))
        N.lying = wet > 0.0 or how.ground == true
        local floor_ = how.ground and min(E[L_FOOT * 3], E[R_FOOT * 3]) - 0.095 + 0.06 or nil
        stream(mx - gone[1], my - gone[2], mz - gone[3], fast, bk1, bk2, bk3, 1.45 - 0.9 * S.WEIGHT, dt, (1.0 - 0.6 * wet) * (1.0 - smooth(sit)), hang, N.still, floor_, how.lull)
        -- the wind of his own speed: none up to a walk, all of it from a sprint on and whenever the wing is out
        local go = math.atan2(-mx, my)
        local bank = own > 3.0 and N.go and ((go - N.go + math.pi) % (2.0 * math.pi) - math.pi) / dt or 0.0
        N.go = go
        local lift = blow(max(smooth((own - 2.0) / 5.0), smooth(open)) * (1.0 - smooth(max(sit, drawn) * 1.2)) * (1.0 - wet), dt, fast, open, steep, -mz, clamp(bank, -3.0, 3.0), N.blows or 1.0)
        if open > 0.0 or sit > 0.0 then wing(open, steep, sit, how.free_r) end
        if drawn > 0.0 then gather(drawn) end
        if not S.ON then                                                       -- switched off: it hangs still, and only the wing opens
            local k, e = 1.0 - exp(-14.0 * dt), smooth(max(open, sit))
            for i = 1, COUNT do
                local x, y, z = TX[i], TY[i], TZ[i]
                if i > 18 then x, y, z = place("pelvis", RX[i], RY[i], RZ[i]) end
                if i > 9 and e > 0.0 then x, y, z = x + (GX[i] - x) * e, y + (GY[i] - y) * e, z + (GZ[i] - z) * e end
                local f = i <= 9 and 1.0 or k
                X[i], Y[i], Z[i], VX[i], VY[i], VZ[i] = X[i] + (x - X[i]) * f, Y[i] + (y - Y[i]) * f, Z[i] + (z - Z[i]) * f, mx, my, mz
            end
            return true
        end
        threads(open, steep, S.FOLDS * (1.0 - smooth((sqrt(mx * mx + my * my) - 2.0) / 5.0) * 0.6), hang)

        -- the air: his own speed, the wind, and gusts
        local t, wind = N.time, S.WIND
        N.ask = (N.ask or 0.0) - dt
        if N.ask <= 0.0 then
            N.ask = 2.0
            if T.guard and T.guard("cape_wind") then
                local v = game("MISC::GET_WIND_SPEED", "->f32")
                T.guard("cape_wind", true)
                N.blows = type(v) == "number" and v == v and clamp(v, 0.0, 12.0) or nil
                if not N.blew then N.blew = true; log("cape: the wind blows at " .. tostring(N.blows and floor(N.blows * 10.0) / 10.0) .. " m/s") end
            end
        end
        local blows = N.blows or 1.0
        if storm.left > 0.0 then storm.left = storm.left - dt; blows = max(blows, storm.speed) end
        N.wind = (N.wind or 1.0) + (0.5 + 0.55 * blows - (N.wind or 1.0)) * (1.0 - exp(-0.8 * dt))
        local W = N.wind * wind
        local gust = 0.6 + 0.4 * sin(t * 0.63) * sin(t * 0.41 + 1.0)
        local a = 0.9 + 0.35 * sin(t * 0.13) + (N.way or 0.0)
        local ux, uy, uz = cos(a) * W * gust, sin(a) * W * gust, 0.12 * W * sin(t * 0.9)
        local sx, sy, sz = mx - ux, my - uy, mz - uz
        N.gone[1], N.gone[2], N.gone[3] = ux, uy, uz                         -- the wind of this moment
        local speed = sqrt(sx * sx + sy * sy + sz * sz)
        local heavy = 1.45 - 0.9 * S.WEIGHT                                    -- what the air can do to it
        local kn, kt = 0.36 * heavy, 0.022 * heavy
        local calm = 1.0 - smooth(max(sit, drawn) * 1.2)
        kn, kt = kn * calm * (1.0 - 0.72 * smooth(open)), kt * calm
        local flat = smooth(open)
        -- which way his back and his right are: the air in his lee is slower
        local chest = will.chest
        local b1, b2, b3 = turn(chest[1], chest[2], chest[3], chest[4], 0.0, -1.0, 0.0)
        local up1, up2, up3 = turn(chest[1], chest[2], chest[3], chest[4], 0.0, 0.0, 1.0)
        local lee = speed > 0.1 and clamp((-(sx * b1 + sy * b2 + sz * b3)) / speed, 0.0, 1.0) * (1.0 - 0.7 * flat) or 0.0
        local hx, hy, hz = place("pelvis", 0.0, -0.01, -0.02)
        local h1, h2, h3 = turn(will.pelvis[1], will.pelvis[2], will.pelvis[3], will.pelvis[4], 0.0, -1.0, 0.0)
        local cx, cy, cz = place("spine4", 0.0, -0.02, 0.33)                    -- the plane of his back: the cloth never goes round to his front

        -- the folds: every fourth strip lies further out, and they wander slowly
        do
            local slow = 1.0 - 0.75 * smooth((speed - 2.5) / 4.0)
            local much = S.FOLDS * (1.0 - flat) * calm * slow * (1.0 - 0.5 * S.STIFF) * (1.0 - hang)      -- (standing, the way it hangs has them)
            for c = 0, 8 do
                local k = c - 4
                FOLD[c + 1] = 8.5 * much * cos(math.pi * 0.5 * k + 0.35 * sin(t * 0.23 + 1.0) + 0.3 * sin(t * 0.31 + k * 0.7))
            end
        end
        local tilt, lie1, lie2 = N.tilt, bk1, bk2
        do local n = 1.0 / max(sqrt(lie1 * lie1 + lie2 * lie2), 0.05); lie1, lie2 = lie1 * n, lie2 * n end
        if abs(tilt) < 0.02 then tilt = 0.0 end
        local steps = clamp(floor(dt * 120.0 + 0.5), 1, 4)
        if N.few then steps = max(1, floor(steps * 0.5 + 0.5)) end
        local h = dt / steps
        local damp = min(0.5, (4.0 + 16.0 * S.STIFF) * h)
        local keep = exp(-(0.7 + 1.1 * S.STIFF + 5.0 * wet + 1.4 * N.calm + 1.2 * N.still + 12.0 * (1.0 - flat) * smooth((speed - 12.0) / 18.0)) * h)                          -- it loses a little by itself
        local g = -9.81 * (1.0 - 0.9 * smooth(max(sit, drawn))) * (1.0 - 0.75 * flat) * (1.0 - 0.85 * wet)
        local surf = wet > 0.0 and how.surf or nil                             -- how high the water stands: what sticks out of it is as heavy as ever
        local X, Y, Z, VX, VY, VZ, PX, PY, PZ, NX, NY, NZ, I, J, L, PA_, PB_, SA_, SB_, threads_ = X, Y, Z, VX, VY, VZ, PX, PY, PZ, NX, NY, NZ, CI, CJ, CL, PA, PB, SA, SB, #CI
        local rounds = steps >= 2 and N.rounds or 2
        for step = 1, steps do
            local f = step / steps
            local rx, ry, rz = ox + (mx - ox) * f, oy + (my - oy) * f, oz + (mz - oz) * f
            local ax, ay, az = rx - ux, ry - uy, rz - uz                       -- (air that comes at him)
            f = 1.0 / (steps - step + 1)
            for i = 1, 18 do
                if i <= 9 then
                    PX[i], PY[i], PZ[i] = X[i], Y[i], Z[i]
                    X[i], Y[i], Z[i] = X[i] + (TX[i] - X[i]) * f, Y[i] + (TY[i] - Y[i]) * f, Z[i] + (TZ[i] - Z[i]) * f
                end
            end
            -- which way every bit of cloth faces
            for i = 10, COUNT do
                local l, r, u, d = LEFT[i], RIGHT[i], UP[i], DOWN[i]
                local x1, y1, z1, x2, y2, z2 = X[r] - X[l], Y[r] - Y[l], Z[r] - Z[l], X[d] - X[u], Y[d] - Y[u], Z[d] - Z[u]
                local x, y, z = y1 * z2 - z1 * y2, z1 * x2 - x1 * z2, x1 * y2 - y1 * x2
                local n = 1.0 / sqrt(x * x + y * y + z * z + 1e-12)
                NX[i], NY[i], NZ[i] = x * n, y * n, z * n
            end
            for i = 10, COUNT do
                local r, c = (i - 1) // 9, (i - 1) % 9
                local vx_, vy_, vz_ = VX[i], VY[i], VZ[i]
                do                                                             -- heavy cloth: what one bit does its neighbours do a little later
                    local l, r_, u, d = LEFT[i], RIGHT[i], UP[i], DOWN[i]
                    local w = u > 9 and damp or 0.0
                    if w > 0.0 then
                        vx_ = vx_ + ((VX[l] + VX[r_] + VX[u] + VX[d]) * 0.25 - vx_) * w
                        vy_ = vy_ + ((VY[l] + VY[r_] + VY[u] + VY[d]) * 0.25 - vy_) * w
                        vz_ = vz_ + ((VZ[l] + VZ[r_] + VZ[u] + VZ[d]) * 0.25 - vz_) * w
                    end
                end
                local shelter = 1.0 - lee * (0.72 - 0.075 * r - 0.02 * abs(c - 4))
                -- the air against this bit: across it pushes hard, along it only drags
                local x, y, z = vx_ + (ux - rx) * 0.0 - ux * shelter - rx * (1.0 - shelter), vy_ - uy * shelter - ry * (1.0 - shelter), vz_ - uz * shelter - rz * (1.0 - shelter)
                local n1, n2, n3 = NX[i], NY[i], NZ[i]
                local s = sqrt(x * x + y * y + z * z)
                local across = x * n1 + y * n2 + z * n3
                local k = across * (1.0 - exp(-kn * s * h * 1.6))
                k = k - AIR[i] * shelter * h + FOLD[c + 1] * r * 0.125 * h
                if lift > 0.0 then
                    local up = lift * (1.0 - RIB[c + 1]) * h
                    vx_, vy_, vz_ = vx_ + b1 * up, vy_ + b2 * up, vz_ + b3 * up
                end
                local drag = kt * s * h
                drag = drag / (1.0 + drag)
                vx_, vy_, vz_ = (vx_ - n1 * k - x * drag), (vy_ - n2 * k - y * drag), (vz_ - n3 * k - z * drag) + g * h
                if surf and Z[i] > surf then vz_ = vz_ - 8.3 * wet * min(1.0, (Z[i] - surf) * 12.0) * h end
                -- what it loses it loses against him, not against the world
                vx_, vy_, vz_ = rx + (vx_ - rx) * keep, ry + (vy_ - ry) * keep, rz + (vz_ - rz) * keep
                local xi, yi, zi = X[i], Y[i], Z[i]
                if pulled then
                    local w, d = GK[i] * h, GD[i] * h
                    d = 1.0 / (1.0 + d + w * h)
                    vx_, vy_, vz_ = rx + (vx_ - rx + (GX[i] - xi) * w) * d, ry + (vy_ - ry + (GY[i] - yi) * w) * d, rz + (vz_ - rz + (GZ[i] - zi) * w) * d
                end
                PX[i], PY[i], PZ[i] = xi, yi, zi
                X[i], Y[i], Z[i] = xi + (vx_ - rx) * h, yi + (vy_ - ry) * h, zi + (vz_ - rz) * h
            end
            -- the second row lies on his back
            for i = 10, 18 do
                local k = i == 10 and 0.10 or i == 18 and 0.10 or 0.22
                k = k * (1.0 - 0.8 * flat)
                X[i], Y[i], Z[i] = X[i] + (TX[i] - X[i]) * k, Y[i] + (TY[i] - Y[i]) * k, Z[i] + (TZ[i] - Z[i]) * k
            end
            if sit < 0.98 and not folded then
                -- the threads
                for _ = 1, rounds do
                    for k = 1, threads_ do
                        local i, j = I[k], J[k]
                        local x1, y1, z1, x2, y2, z2 = X[i], Y[i], Z[i], X[j], Y[j], Z[j]
                        local x, y, z = x2 - x1, y2 - y1, z2 - z1
                        local e = 1.0 - L[k] / sqrt(x * x + y * y + z * z + 1e-12)
                        local p, q
                        if e > 0.0 then p, q = e * PA_[k], e * PB_[k] else p, q = e * SA_[k], e * SB_[k] end
                        X[i], Y[i], Z[i], X[j], Y[j], Z[j] = x1 + x * p, y1 + y * p, z1 + z * p, x2 - x * q, y2 - y * q, z2 - z * q
                    end
                end
                -- never longer than it is
                for i = 19, COUNT do
                    local j = (i - 1) % 9 + 1
                    local x, y, z, l = X[i] - X[j], Y[i] - Y[j], Z[i] - Z[j], TL[i]
                    local d = x * x + y * y + z * z
                    if d > l * l then d = l / sqrt(d); X[i], Y[i], Z[i] = X[j] + x * d, Y[j] + y * d, Z[j] + z * d end
                end
            end
            -- his body and the ground
            for i = 10, COUNT do
                local c, r = (i - 1) % 9 + 1, (i - 1) // 9 + 1
                local x, y, z = X[i], Y[i], Z[i]
                local x0, y0, z0 = x, y, z
                local hit = false
                -- behind his back
                local dx, dy, dz = x - cx, y - cy, z - cz
                local up = dx * up1 + dy * up2 + dz * up3
                local side = abs(c - 5) * 0.25
                if up > -0.40 then
                    local d = dx * b1 + dy * b2 + dz * b3 - (0.10 - 0.16 * side * side)
                    if d < 0.0 then
                        if up < -0.25 then d = d * (up + 0.40) / 0.15 end
                        if d < -0.09 then d = -0.09 end
                        x, y, z = x - b1 * d, y - b2 * d, z - b3 * d
                    end
                end
                if r > 4 and sit < 0.5 then                                    -- further down: to the side of his leg at most
                    local d = (x - hx) * h1 + (y - hy) * h2 + (z - hz) * h3 + 0.02 + 0.15 * side * side
                    if d < 0.0 and up < -0.25 then
                        d = max(d * 0.25, -0.05)
                        x, y, z = x - h1 * d, y - h2 * d, z - h3 * d
                    end
                end
                if sit < 0.5 then
                    if r > 3 then
                        for b = 3, 6 do                                        -- his legs: it stays behind them, even when one swings back into it
                            local q = BAR[b]
                            if q[12] > 0.35 then
                                local d1, d2, d3 = q[4], q[5], q[6]
                                local x1, y1, z1 = x - q[1], y - q[2], z - q[3]
                                local s = (x1 * d1 + y1 * d2 + z1 * d3) * q[7]
                                if s > -0.08 and s < 1.12 then
                                    s = s < 0.0 and 0.0 or s > 1.0 and 1.0 or s
                                    x1, y1, z1 = x1 - d1 * s, y1 - d2 * s, z1 - d3 * s
                                    local n1, n2, n3 = q[9], q[10], q[11]
                                    local deep = x1 * n1 + y1 * n2 + z1 * n3
                                    local l = q[8]
                                    local side = l * l - (x1 * x1 + y1 * y1 + z1 * z1 - deep * deep)
                                    if side > 0.0 then
                                        side = sqrt(side) - deep               -- how far it is to his heel side
                                        if side > 0.0 and side < reach[c] then
                                            side = min(side * smooth((q[12] - 0.35) / 0.4), 0.045)      -- (softly: a heel that flies up behind him doesn't throw it)
                                            x, y, z = x + n1 * side, y + n2 * side, z + n3 * side
                                            hit = true
                                        end
                                    end
                                end
                            end
                        end
                    end
                    for b = 1, 2 do
                        local q = BAR[b]
                        local d1, d2, d3 = q[4], q[5], q[6]
                        local x1, y1, z1 = x - q[1], y - q[2], z - q[3]
                        local s = (x1 * d1 + y1 * d2 + z1 * d3) * q[7]
                        s = s < 0.0 and 0.0 or s > 1.0 and 1.0 or s
                        x1, y1, z1 = x1 - d1 * s, y1 - d2 * s, z1 - d3 * s
                        local d, l = x1 * x1 + y1 * y1 + z1 * z1, q[8]
                        if d < l * l then
                            -- out the way it came, and rather to the back than through him
                            x1, y1, z1 = x1 + b1 * l * 0.45, y1 + b2 * l * 0.45, z1 + b3 * l * 0.45
                            local n = 1.0 / sqrt(x1 * x1 + y1 * y1 + z1 * z1 + 1e-9)
                            local m = l - sqrt(d)
                            x, y, z = x + x1 * n * m, y + y1 * n * m, z + z1 * n * m
                            hit = true
                        end
                    end
                end
                if (c <= 2 or c >= 8) and flat < 0.5 and sit < 0.5 then
                    local s_ = c <= 2 and 1 or 0
                    for b = 7 + s_, 9 + s_, 2 do
                        local q = BAR[b]
                        local a1, a2, a3, d1, d2, d3 = q[1], q[2], q[3], q[4], q[5], q[6]
                        local x1, y1, z1 = x - a1, y - a2, z - a3
                        local s = (x1 * d1 + y1 * d2 + z1 * d3) * q[7]
                        s = s < 0.0 and 0.0 or s > 1.0 and 1.0 or s
                        x1, y1, z1 = x1 - d1 * s, y1 - d2 * s, z1 - d3 * s
                        local d, l = x1 * x1 + y1 * y1 + z1 * z1, q[8]
                        if d < l * l then
                            x1, y1, z1 = x1 + b1 * l * 0.8, y1 + b2 * l * 0.8, z1 + b3 * l * 0.8
                            local n = 1.0 / sqrt(x1 * x1 + y1 * y1 + z1 * z1 + 1e-9)
                            local m = l - sqrt(d)
                            x, y, z = x + x1 * n * m, y + y1 * n * m, z + z1 * n * m
                            hit = true
                        end
                    end
                end
                local deep_ = floor_ and (tilt == 0.0 and floor_ or floor_ + tilt * (x * lie1 + y * lie2))
                if deep_ and z < deep_ then
                    z = deep_
                    local k = 1.0 - 0.35
                    x, y = PX[i] - rx * h + (x - PX[i] + rx * h) * k, PY[i] - ry * h + (y - PY[i] + ry * h) * k      -- it drags over the ground
                end
                X[i], Y[i], Z[i] = x, y, z
                local n = 1.0 / h
                local a, b, c_ = rx + (x - PX[i]) * n, ry + (y - PY[i]) * n, rz + (z - PZ[i]) * n
                local u, v, w = a - rx, b - ry, c_ - rz
                n = n * 0.6
                u, v, w = u - (x - x0) * n, v - (y - y0) * n, w - (z - z0) * n   -- being pushed aside isn't being thrown
                if hit then u, v, w = u * 0.90, v * 0.90, w * 0.90 end           -- cloth on him goes with him a little
                n = u * u + v * v + w * w
                if n > 42.0 then n = (6.5 + 4.0 * math.tanh((sqrt(n) - 6.5) * 0.25)) / sqrt(n); u, v, w = u * n, v * n, w * n end      -- and it isn't a whip
                a, b, c_ = rx + u, ry + v, rz + w
                VX[i], VY[i], VZ[i] = a, b, c_
            end
        end
        return true
    end

    -- The weapon in his hand (where it is). If it isn't in his hand but goes with a joint of the cape, that joint stays with his hand while he is armed
    -- how.lull 0..1: he crouches on the edge of a roof, there it lies heavy and the wind gets little of it. Only for this one step; without it nothing is different
    function N.step(px, py, pz, vx, vy, vz, dt, how)
        local r = how.lull or 0.0
        if r <= 0.0 then return step(px, py, pz, vx, vy, vz, dt, how) end
        local wind, weight = S.WIND, S.WEIGHT
        S.WIND, S.WEIGHT = wind * (1.0 - 0.80 * r), weight + (1.0 - weight) * r
        local fine, done = pcall(step, px, py, pz, vx, vy, vz, dt, how)
        S.WIND, S.WEIGHT = wind, weight
        if not fine then error(done, 0) end
        -- how it lies there, said after 2 and after 12 seconds: his right corner of the hem should be on his right
        local was = N.sat or 0.0
        N.sat = r < 1.0 and 0.0 or was + dt
        if done and (was < 2.0 and N.sat >= 2.0 or was < 12.0 and N.sat >= 12.0) then
            local rx, ry = P[R_THIGH * 3 - 2] - P[L_THIGH * 3 - 2], P[R_THIGH * 3 - 1] - P[L_THIGH * 3 - 1]
            local w = ((X[73] - X[81]) * rx + (Y[73] - Y[81]) * ry) / sqrt(rx * rx + ry * ry + 1e-9)
            log(string.format("cape: on the edge the hem lies %d cm wide%s, wind %.1f m/s", floor(abs(w) * 100.0), w < 0.0 and ", TURNED OVER" or "", N.blows or -1.0))
        end
        return done
    end
    function N.weapon(ped, x, y, z, px, py, pz)
        N.armed = true
        x, y, z = x - px, y - py, z - pz
        for _, h in ipairs({ L_HAND, R_HAND }) do
            local i = h * 3 - 2
            if (P[i] - x) ^ 2 + (P[i + 1] - y) ^ 2 + (P[i + 2] - z) ^ 2 < 0.16 then return end
        end
        local best, near = nil, 0.06
        for _, j in ipairs(joints) do
            if j.first and j.index and j.sent and not j.gun then
                local a, b, c = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, j.index)
                if a then
                    local d = (a - px - x) ^ 2 + (b - py - y) ^ 2 + (c - pz - z) ^ 2
                    if d < near then best, near = j, d end
                end
            end
        end
        if not best then return end
        best.near = (best.near or 0) + 1
        if best.near >= 2 then best.gun = true; log("cape: his weapon hangs on " .. best.name .. ", so that joint stays with his hand while he is armed") end
    end
    -- for the log: how many joints go where they are sent, and how far off they are
    function N.report(ms)
        local good, bad, off, n = 0, {}, 0.0, 0
        for i, j in ipairs(joints) do
            if j.first or N.second > 0.5 then
                if j.last == 1 then good = good + 1 elseif j.last == -1 then bad[#bad + 1] = j.name end
                if j.off and j.last == 1 then off, n = off + j.off, n + 1 end
            end
        end
        return string.format("cape: %.2f ms a frame, %d joints go where they are sent, off by %.1f cm%s", ms, good, n > 0 and off / n * 100.0 or 0.0, #bad > 0 and ", not: " .. string.sub(table.concat(bad, " "), 1, 120) or "")
    end
    function N.sits()                                                          -- his knees are nearly as high as his hips
        return N.good and (P[L_KNEE * 3] + P[R_KNEE * 3]) * 0.5 > (P[L_THIGH * 3] + P[R_THIGH * 3]) * 0.5 - 0.24
    end

    -- On foot everything is seen in full. Every few frames a hair less, so that it can be seen how those four sit when nobody moves them
    function N.nearly(weight)
        N.probe = (N.probe or 0) + 1
        if weight < 1.0 or not form then return weight end
        if (N.still or 0.0) <= 0.7 then N.steady = 0 elseif (N.steady or 0) >= 3 then return weight end      -- he stands and it is known: nothing twitches
        return N.probe % 5 == 0 and 0.98 or weight
    end

    -- When the script holds his arms itself it is known how they will be turned in this picture: better than reckoned from the last one
    local CHAIN = { { "clavicle", -0.03846, 0.06299, 0.02348, "clav" }, { "upperarm", 0.16611, 0.0, 0.0 }, { "forearm", 0.29952, 0.0, 0.0 }, { "hand", 0.25879, 0.0, 0.0, "hand" } }
    local NAMES = { { "skel_l_clavicle", "skel_l_upperarm", "skel_l_forearm", "skel_l_hand" }, { "skel_r_clavicle", "skel_r_upperarm", "skel_r_forearm", "skel_r_hand" } }
    function N.arms(rows)
        for s = 1, 2 do
            local names = NAMES[s]
            if rows[names[1]] and rows[names[2]] and rows[names[3]] and rows[names[4]] then
                local c, p = will.chest, PART.skel_spine6
                local q1, q2, q3, q4 = mul(c[1], c[2], c[3], c[4], p[1], p[2], p[3], p[4])
                local x, y, z = place("chest", p[5], p[6], p[7])
                for i, l in ipairs(CHAIN) do
                    local a, b, d = turn(q1, q2, q3, q4, l[2], l[3], s == 1 and l[4] or -l[4])
                    x, y, z = x + a, y + b, z + d
                    local r = rows[names[i]].rot
                    q1, q2, q3, q4 = mul(q1, q2, q3, q4, r.x, r.y, r.z, r.w)
                    if l[5] then
                        local w, o = will[l[5] .. (s == 1 and "_l" or "_r")], PART[names[i]]
                        w[1], w[2], w[3], w[4] = mul(q1, q2, q3, q4, -o[1], -o[2], -o[3], o[4])
                        a, b, d = turn(w[1], w[2], w[3], w[4], o[5], o[6], o[7])
                        w[5], w[6], w[7] = x - a, y - b, z - d
                    end
                end
            end
        end
    end

    -- ===== from the cloth to the joints =====
    -- weight: how much of what is sent is seen (one number for all his joints). The rest is where the joint sits by itself
    -- Where every joint has to go so that the two nets together show the cloth. The first one goes to its points, a little past
    -- them where the cloth is bent (the other one smooths that out), and its edges far enough out for both. The second one makes up the rest
    local AX, AY, AZ, A1, A2, A3, A4 = table.create(26, 0.0), table.create(26, 0.0), table.create(26, 0.0), table.create(26, 0.0), table.create(26, 0.0), table.create(26, 0.0), table.create(26, 0.0)
    local function aims(second)
        for n = 1, 26 do
            local j = joints[n]
            local a, b, c, d, e = j.c0, j.c1, j.r0, j.r1, j.net
            local q1, q2, q3, q4 = frame(X[c] - X[d], Y[c] - Y[d], Z[c] - Z[d], X[b] - X[a], Y[b] - Y[a], Z[b] - Z[a])
            A1[n], A2[n], A3[n], A4[n] = mul(q1, q2, q3, q4, e[1], e[2], e[3], e[4])
            AX[n], AY[n], AZ[n] = X[j.node], Y[j.node], Z[j.node]
        end
        if second <= 0.0 then return end
        local g = 0.7 * second
        for r = 0, 5, 5 do
            for k = r + 2, r + 4 do
                local i = joints[k].node
                AX[k], AY[k], AZ[k] = AX[k] + (AX[k] - (X[i - 1] + X[i + 1]) * 0.5) * g, AY[k] + (AY[k] - (Y[i - 1] + Y[i + 1]) * 0.5) * g, AZ[k] + (AZ[k] - (Z[i - 1] + Z[i + 1]) * 0.5) * g
            end
            for side = 0, 1 do
                local k, m = side == 0 and r + 1 or r + 5, side == 0 and r + 2 or r + 4
                local i = joints[k].node
                local o = side == 0 and i + 1 or i - 1
                local x, y, z = X[i] - X[o], Y[i] - Y[o], Z[i] - Z[o]
                local rest = sqrt((RX[i] - RX[o]) ^ 2 + (RY[i] - RY[o]) ^ 2 + (RZ[i] - RZ[o]) ^ 2)
                local f = 2.0 / FIRST * (1.0 - SECOND * clamp(rest / sqrt(x * x + y * y + z * z + 1e-6), 0.15, 1.1))
                AX[k], AY[k], AZ[k] = AX[k] + (AX[m] + x * f - AX[k]) * second, AY[k] + (AY[m] + y * f - AY[k]) * second, AZ[k] + (AZ[m] + z * f - AZ[k]) * second
            end
        end
        for n = 11, 26 do
            local j = joints[n]
            local k, row = j.col * 0.5, j.row_
            local x, y, z = 0.0, 0.0, 0.0
            if row == 3 then                                                   -- above the first net's upper row: that one carries it like a stiff board
                for c = k, k + 1 do
                    local o = joints[c]
                    local q = o.q
                    local a, b, e, f = mul(A1[c], A2[c], A3[c], A4[c], -q[1], -q[2], -q[3], q[4])
                    a, b, e = turn(a, b, e, f, j.n[1] - o.n[1], j.n[2] - o.n[2], j.n[3] - o.n[3])
                    x, y, z = x + (AX[c] + a) * 0.5, y + (AY[c] + b) * 0.5, z + (AZ[c] + e) * 0.5
                end
            elseif row == 7 then
                x, y, z = (AX[k] + AX[k + 1] + AX[k + 5] + AX[k + 6]) * 0.25, (AY[k] + AY[k + 1] + AY[k + 5] + AY[k + 6]) * 0.25, (AZ[k] + AZ[k + 1] + AZ[k + 5] + AZ[k + 6]) * 0.25
            else
                local c = row == 5 and k or k + 5
                x, y, z = (AX[c] + AX[c + 1]) * 0.5, (AY[c] + AY[c + 1]) * 0.5, (AZ[c] + AZ[c + 1]) * 0.5
            end
            local f, h = FIRST / SECOND, 0.9 * second
            AX[n], AY[n], AZ[n] = AX[n] + (AX[n] - x) * f * h, AY[n] + (AY[n] - y) * f * h, AZ[n] + (AZ[n] - z) * f * h
            if row == 3 and N.open > 0.0 then                                  -- in the wing its front edge has to lie over his arms, not in them
                local up = ((k == 1 or k == 4) and 0.20 or 0.06) * smooth(N.open) * (1.0 - 0.5 * N.steep) * second
                local w = will.chest
                x, y, z = turn(w[1], w[2], w[3], w[4], 0.0, -up, 0.0)
                AX[n], AY[n], AZ[n] = AX[n] + x, AY[n] + y, AZ[n] + z
            end
        end
    end
    function N.write(weight, load, away)
        weight = clamp(weight, 0.004, 1.0)
        local second = N.second
        aims(second)
        for n = 1, #joints do
            local j = joints[n]
            local row = j.row
            N.rows[j.name] = row
            local stays = false
            local m, p = will[j.on], j.p
            local q1, q2, q3, q4 = A1[n], A2[n], A3[n], A4[n]
            local x, y, z = AX[n], AY[n], AZ[n]
            if j.first then
                if second < 1.0 then                                           -- the other net stays on his back: this one goes further for it
                    local w = will[j.back]
                    local r1, r2, r3 = turn(w[1], w[2], w[3], w[4], j.n[1], j.n[2], j.n[3])
                    local k = SECOND * (1.0 - second) / FIRST
                    x, y, z = x + (x - r1 - w[5]) * k, y + (y - r2 - w[6]) * k, z + (z - r3 - w[7]) * k
                end
            elseif second < 1.0 then
                local w = will[j.on]
                local r1, r2, r3 = turn(w[1], w[2], w[3], w[4], j.n[1], j.n[2], j.n[3])
                x, y, z = r1 + w[5] + (x - r1 - w[5]) * second, r2 + w[6] + (y - r2 - w[6]) * second, r3 + w[7] + (z - r3 - w[7]) * second
            end
            -- as seen from what the joint hangs on
            local h1, h2, h3, h4 = mul(m[1], m[2], m[3], m[4], p[1], p[2], p[3], p[4])
            local o1, o2, o3 = turn(m[1], m[2], m[3], m[4], p[5], p[6], p[7])
            q1, q2, q3, q4 = mul(-h1, -h2, -h3, h4, q1, q2, q3, q4)
            x, y, z = turn(-h1, -h2, -h3, h4, x - o1 - m[5], y - o2 - m[6], z - o3 - m[7])
            local r, t = j.rest, j.turn
            if weight < 0.999 then r, t = j.base, j.base_turn end
            if q1 * t[1] + q2 * t[2] + q3 * t[3] + q4 * t[4] < 0.0 then q1, q2, q3, q4 = -q1, -q2, -q3, -q4 end
            if second < 1.0 and not j.first then                               -- and its turn goes back with it
                local a = 1.0 - second
                q1, q2, q3, q4 = q1 * second + t[1] * a, q2 * second + t[2] * a, q3 * second + t[3] * a, q4 * second + t[4] * a
                a = 1.0 / sqrt(q1 * q1 + q2 * q2 + q3 * q3 + q4 * q4 + 1e-9)
                q1, q2, q3, q4 = q1 * a, q2 * a, q3 * a, q4 * a
            end
            local s1, s2, s3, s4 = q1, q2, q3, q4
            if weight < 0.999 then
                -- sent that much stronger. A turn ends at half a circle: what is missing then is made up by the place
                local u1, u2, u3, u4 = mul(-t[1], -t[2], -t[3], t[4], q1, q2, q3, q4)
                local v = sqrt(u1 * u1 + u2 * u2 + u3 * u3)
                if v > 1e-5 then
                    local angle = 2.0 * math.atan2(v, u4)
                    local more = min(angle / weight, 2.5)          -- (nearer to half a circle it could go round the other way)
                    local s = sin(more * 0.5) / v
                    s1, s2, s3, s4 = mul(t[1], t[2], t[3], t[4], u1 * s, u2 * s, u3 * s, cos(more * 0.5))
                    s = sin(more * weight * 0.5) / v
                    q1, q2, q3, q4 = mul(t[1], t[2], t[3], t[4], u1 * s, u2 * s, u3 * s, cos(more * weight * 0.5))
                end
            end
            local l = j.lever
            local l1, l2, l3 = turn(q1, q2, q3, q4, l[1], l[2], l[3])
            x, y, z = x - l1, y - l2, z - l3
            -- on its way back to where it sits by itself; and what he carries hangs on these joints, so they stay there then
            local k = load and LOAD[j.name] and 1.0 or max(j.gun and smooth(N.hold or 0.0) or 0.0, away or 0.0)
            if k > 0.0 then
                local r, t = j.base, j.base_turn
                local g = s1 * t[1] + s2 * t[2] + s3 * t[3] + s4 * t[4] < 0.0 and -k or k
                x, y, z = x + (r[1] - x) * k, y + (r[2] - y) * k, z + (r[3] - z) * k
                s1, s2, s3, s4 = s1 * (1.0 - k) + t[1] * g, s2 * (1.0 - k) + t[2] * g, s3 * (1.0 - k) + t[3] * g, s4 * (1.0 - k) + t[4] * g
            end
            if second <= 0.0 and not j.first then                              -- not told to go anywhere: only moved a little, to see whether it does
                local still = N.known or not N.trying
                if still and not j.sent then N.rows[j.name] = nil; continue end
                x, y, z, s1, s2, s3, s4 = r[1], r[2] + (still and 0.0 or (N.frames or 0) % 10 < 5 and TRY or -TRY), r[3], t[1], t[2], t[3], t[4]
                stays = still
            end
            local e = j.eff
            e[1], e[2], e[3] = x, y, z
            local k = 1.0 / weight
            row.pos.x, row.pos.y, row.pos.z = r[1] + (x - r[1]) * k, r[2] + (y - r[2]) * k, r[3] + (z - r[3]) * k
            local n_ = 1.0 / sqrt(s1 * s1 + s2 * s2 + s3 * s3 + s4 * s4)
            row.rot.x, row.rot.y, row.rot.z, row.rot.w = s1 * n_, s2 * n_, s3 * n_, s4 * n_
            local o = j.told
            o[1], o[2], o[3], o[4], o[5], o[6], o[7] = row.rot.x, row.rot.y, row.rot.z, row.rot.w, row.pos.x, row.pos.y, row.pos.z
            j.sent = not stays                                                 -- told once more to stay at rest, then not told anything
        end
        N.wrote, N.weight = true, weight
    end
    return N
end

return C
