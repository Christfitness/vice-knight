-- How he really stands, walks or sits right now: every joint's own turn, read from the game. batmobile_canopy.luau starts its moves from there.
-- And how he sits in each car when he has settled down: there the way in ends. It belongs in scripts\lib.

local P = {}
-- the joint before each joint. A finger hangs on the one before it, the first one on the hand
local BEFORE = { skel_pelvis = "skel_root", skel_spine_root = "skel_root", skel_spine0 = "skel_spine_root", skel_spine1 = "skel_spine0", skel_spine2 = "skel_spine1", skel_spine3 = "skel_spine2",
    skel_spine4 = "skel_spine3", skel_spine5 = "skel_spine4", skel_spine6 = "skel_spine5", skel_neck0 = "skel_spine6", skel_neck1 = "skel_neck0", skel_neck2 = "skel_neck1", skel_head = "skel_neck2" }
for _, c in ipairs({ "l", "r" }) do
    for joint, before in pairs({ clavicle = "skel_spine6", upperarm = "clavicle", forearm = "upperarm", hand = "forearm", thigh = "skel_pelvis", calf = "thigh", foot = "calf", toe0 = "foot" }) do
        BEFORE["skel_" .. c .. "_" .. joint] = string.sub(before, 1, 5) == "skel_" and before or "skel_" .. c .. "_" .. before
    end
end
-- in the seat, read in the game. The root leans him back: 36 degrees in the 1989 car, 45 in the first one
P.SITS = {
    b89 = {
        at = { 0.001, 0.004, 0.0 },                                            -- so far his hips are beside the place the game says he sits at
        skel_root = { 0.3071, 0.0130, -0.0030, 0.9516 }, skel_pelvis = { -0.0000, 0.7071, 0.0000, 0.7071 }, skel_spine_root = { -0.0000, -0.7071, 0.0000, 0.7071 },
        skel_spine0 = { 0.0156, 0.0130, 0.0307, 0.9993 }, skel_spine1 = { -0.0031, 0.0060, -0.0202, 0.9998 }, skel_spine2 = { -0.0048, -0.0024, 0.0165, 0.9999 },
        skel_spine3 = { -0.0050, -0.0111, 0.0358, 0.9993 }, skel_spine4 = { -0.0010, -0.0189, 0.0878, 0.9960 }, skel_spine5 = { 0.0018, -0.0205, 0.2035, 0.9789 },
        skel_spine6 = { -0.0028, 0.0061, 0.0954, 0.9954 }, skel_neck0 = { -0.0180, 0.0613, 0.0311, 0.9975 }, skel_neck1 = { -0.0194, 0.0506, -0.0182, 0.9984 },
        skel_neck2 = { -0.0213, 0.0455, -0.0377, 0.9980 }, skel_head = { -0.0122, 0.0219, -0.1035, 0.9943 }, skel_l_clavicle = { -0.3042, -0.5643, -0.1780, 0.7466 },
        skel_l_upperarm = { 0.0769, 0.4100, -0.6246, -0.6602 }, skel_l_forearm = { -0.0249, -0.0009, -0.2919, -0.9561 }, skel_l_hand = { 0.5901, 0.1744, -0.0321, 0.7876 },
        skel_r_clavicle = { 0.1622, 0.7160, -0.2645, 0.6253 }, skel_r_upperarm = { -0.1020, 0.6126, 0.2794, 0.7323 }, skel_r_forearm = { 0.0059, -0.0155, 0.6164, 0.7872 },
        skel_r_hand = { 0.2174, -0.2493, -0.2097, 0.9201 }, skel_l_thigh = { -0.0594, 0.0200, 0.9164, 0.3952 }, skel_l_calf = { -0.0516, -0.0410, -0.7861, 0.6146 },
        skel_l_foot = { 0.0456, 0.0461, 0.4106, 0.9095 }, skel_l_toe0 = { -0.0136, -0.0022, 0.3053, 0.9521 }, skel_r_thigh = { 0.0133, -0.0299, 0.9253, 0.3778 },
        skel_r_calf = { 0.0044, 0.0035, -0.7878, 0.6159 }, skel_r_foot = { -0.0369, -0.0130, 0.3975, 0.9167 }, skel_r_toe0 = { -0.0289, 0.0133, 0.3524, 0.9353 },
    },
    mk2 = {
        at = { 0.004, -0.124, 0.026 },
        skel_root = { 0.3741, 0.0088, -0.0537, 0.9258 }, skel_pelvis = { 0.0000, 0.7071, 0.0000, 0.7071 }, skel_spine_root = { 0.0000, -0.7071, 0.0000, 0.7071 },
        skel_spine0 = { 0.0271, -0.0166, 0.0995, 0.9945 }, skel_spine1 = { 0.0017, 0.0093, 0.0406, 0.9991 }, skel_spine2 = { 0.0007, 0.0071, 0.0520, 0.9986 },
        skel_spine3 = { 0.0015, 0.0043, 0.0736, 0.9973 }, skel_spine4 = { 0.0060, 0.0003, 0.0469, 0.9989 }, skel_spine5 = { 0.0114, -0.0033, 0.1998, 0.9798 },
        skel_spine6 = { 0.0135, 0.0007, 0.1095, 0.9939 }, skel_neck0 = { -0.0234, -0.0094, 0.0290, 0.9993 }, skel_neck1 = { -0.0193, 0.0128, -0.0728, 0.9971 },
        skel_neck2 = { -0.0111, 0.0222, -0.0399, 0.9989 }, skel_head = { -0.0112, 0.0588, -0.0678, 0.9959 }, skel_l_clavicle = { -0.1723, -0.6619, -0.2733, 0.6764 },
        skel_l_upperarm = { -0.2068, -0.4846, 0.4966, 0.6897 }, skel_l_forearm = { 0.0060, 0.0009, -0.4496, -0.8932 }, skel_l_hand = { 0.0010, 0.1341, -0.2270, 0.9646 },
        skel_r_clavicle = { 0.0914, 0.7077, -0.1953, 0.6728 }, skel_r_upperarm = { 0.0120, 0.5278, 0.2600, 0.8085 }, skel_r_forearm = { -0.0088, -0.0075, 0.7707, 0.6371 },
        skel_r_hand = { -0.4586, 0.0358, 0.1611, 0.8732 }, skel_l_thigh = { -0.2696, -0.0512, 0.5973, 0.7536 }, skel_l_calf = { -0.0009, -0.0016, -0.6680, 0.7442 },
        skel_l_foot = { -0.1320, 0.1442, 0.8366, 0.5117 }, skel_l_toe0 = { -0.0003, 0.0008, 0.1726, 0.9850 }, skel_r_thigh = { 0.0893, 0.0111, 0.6019, 0.7935 },
        skel_r_calf = { 0.0008, 0.0167, -0.5941, 0.8042 }, skel_r_foot = { -0.0426, -0.0019, 0.7114, 0.7015 }, skel_r_toe0 = { 0.0020, -0.0083, 0.2211, 0.9752 },
    },
}
local function mul(a, b, c, d, x, y, z, w)
    return d * x + a * w + b * z - c * y, d * y - a * z + b * w + c * x, d * z + a * y - b * x + c * w, d * w - a * x - b * y - c * z
end
P.mul = mul
-- the turn that the game says with three angles: first the direction, then up and down, then to the side
function P.turn(p, r, h)
    local a, b, c, d, e, f = math.sin(h * 0.5), math.cos(h * 0.5), math.sin(p * 0.5), math.cos(p * 0.5), math.sin(r * 0.5), math.cos(r * 0.5)
    local x, y, z, w = mul(0.0, 0.0, a, b, c, 0.0, 0.0, d)
    return mul(x, y, z, w, 0.0, e, 0.0, f)
end
function P.new(K)
    local game, first = K.game, K.first
    local S, bones, of = {}, nil, nil
    -- names: the joints wanted. e1..e4: how he himself is turned (on foot only his direction, in the seat like the car). Back: joint > its own turn, or nil if the game can't be asked
    function S.read(ped, names, e1, e2, e3, e4)
        if not first("bones") or not first("bone_turn") then return nil end
        if of ~= ped then bones, of = {}, ped end
        local whole, own = {}, {}
        local function get(name)
            local q = whole[name]
            if q ~= nil then return q end
            local b = bones[name]
            if not b then b = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat(name)) or -1; bones[name] = b end
            local p, r, h
            if b >= 0 then p, r, h = game("ENTITY::_GET_WORLD_ROTATION_OF_ENTITY_BONE", "h,i32,b,i32->v3", ped, b, false, 2) end
            if not p or p ~= p or r ~= r or h ~= h then whole[name] = false; return false end
            q = { P.turn(p, r, h) }
            whole[name] = q
            return q
        end
        local r = get("skel_root")
        if not r then return nil end
        own.skel_root = { mul(-e1, -e2, -e3, e4, r[1], r[2], r[3], r[4]) }
        local n = 0
        for _, name in ipairs(names) do
            local before = BEFORE[name]
            if not before then                                                 -- a finger
                local side, i, j = string.match(name, "^skel_([lr])_finger(%d)(%d)$")
                if side then before = j == "0" and "skel_" .. side .. "_hand" or "skel_" .. side .. "_finger" .. i .. (tonumber(j) - 1) end
            end
            local a, b = before and get(before), get(name)
            if a and b then own[name] = { mul(-a[1], -a[2], -a[3], a[4], b[1], b[2], b[3], b[4]) }; n = n + 1 end
        end
        return n >= 20 and own or nil
    end
    -- where his hips really are. On foot and in the seat the game's own pose has them up to 12 cm beside his own place
    function S.hips(ped)
        if not first("bones") then return nil end
        local b = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat("skel_root")) or -1
        if b < 0 then return nil end
        return game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, b)
    end
    return S
end
return P
