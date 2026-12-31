-- The Batmobiles: which car of the game each one stands in for, and its measurements.
-- All places are metres in the car's own directions, seen from its middle: right, ahead, up. Every lib reads them from here (B.kind).
-- ready = false: the car's files are not finished, of() doesn't know it yet.

local P = {}

P.list = {
    {
        id = "mk2", name = "Batmobile", slot = "emerus", ready = true,
        model = "0x9132B1FA6B156C7C",
        exit = "roof",                                           -- he gets in and out through the canopy
        length = 6.77, width = 3.41, height = 2.32,              -- how big it really is; the workshop is told less
        side = 1.66, front = 3.21, back = -3.47, ground = -0.60, -- where its body ends
        seat = { 0.0, 1.06, 0.40 },
        door = 0,                                                -- the number of the door that opens: here the canopy
        over = { 0.0, 1.60, 1.66 }, rise = { 0.0, 1.55, 1.35 },  -- where he drops in, and where he comes out
        nozzle = { 0.0, -3.30, -0.14, joint = "afterburner", from_joint = { 0.0, 0.226, 0.04 }, rim = 0.24 },
        road = -0.59,
        boxes = { { -0.95, -3.10, -0.40, 0.95, 2.90, 1.35 }, { -1.62, -3.42, -0.50, -0.95, -1.70, 1.05 }, { 0.95, -3.42, -0.50, 1.62, -1.70, 1.05 } },
        gun = {
            muzzles = { { 0.0, 1.46, 1.53 } },
            low = { [0] = -30.0, -30.0, -30.0, -30.0, -30.0, -30.0, -28.0, -20.0, -18.0, -17.0, -16.0, -15.0, -15.0 },
            arc = 115.0, high = 28.0, tilt_high = 28.0,          -- arc: how far they turn to each side; further back the fins are in the way
            turn_low = { [0] = -30.0, -30.0, -30.0, -30.0, -19.0, -14.0, -8.0, -17.0, -25.0, -29.0, -30.0, -30.0, -30.0, -30.0, -30.0, -30.0, -30.0, -30.0, -30.0, -30.0, -30.0, -30.0, -30.0, -30.0 },
            tilt_low = { [0] = -4.0, -4.0, -4.0, -2.0, -3.0, -6.0, -10.0, -13.0, -16.0, -17.0, -20.0, -21.0, -22.0, -24.0, -27.0, -27.0, -29.0, -28.0, -26.0, -23.0, -21.0, -20.0, -19.0, -18.0 },
            turrets = { { joint = "turret_1barrel", pivot = { 0.0, -0.146, 1.339 }, tip = { 0.0, 1.60, 0.191 }, parts = {
                { name = "dk_gun1_base", flat = true }, { name = "dk_gun1_cradle" }, { name = "dk_gun1_barrel", kick = 0.06 },
                { name = "dk_gun1_pods", low = { [0] = 0.0, 5.0, 9.0, 10.0, 11.0, 11.0, 11.0, 11.0, 12.0, 12.0, 12.0, 12.0, 11.0, 9.0, 7.0, 4.0, 3.0, 0.0, -3.0, -5.0, -9.0, -9.0, -9.0, -7.0 } },
            } } },
        },
        light = { left = { -1.15, 2.84, 0.29 }, right = { 1.15, 2.84, 0.29 } },
        wheels = { front = 2.40, rear = -2.38, side_front = 1.15, side_rear = 1.22, radius = 0.65 },
    },
    {
        id = "b89", name = "Batmobile 1989", slot = "rebel", ready = true,      -- only together with this car's files
        model = "0xE6D023B848F1A02C",
        exit = "door",                                           -- two wings that swing up, each to its own side
        length = 6.66, width = 2.62, height = 1.52,
        side = 1.13, front = 3.87, back = -2.79, ground = -0.72,
        seat = { -0.383, 0.059, -0.179 },
        door = 0, door_right = 1, door_y = 0.30, door_time = 0.35,
        armour = true,                                           -- no visible dents (batmobile_drive.luau). false = as the game has it
        stand = { 1.55, 0.35 },                                  -- beside the car, on both sides
        sill = { 1.00, 0.30, 0.66, top = 0.68 },                 -- he goes over the edge, not through it: his hips there, and the highest they get
        over = { -0.86, 0.30, 0.90 }, rise = { -1.02, 0.30, 0.95 },
        nozzle = { 0.0, -2.50, -0.156, joint = "afterburner", from_joint = { 0.0, 0.0, 0.0 }, rim = 0.18, wide = 1.15 },
        road = -0.72,
        boxes = { { -1.10, -2.75, -0.55, 1.10, 3.80, 0.45 }, { -0.75, -0.50, 0.45, 0.75, 1.05, 0.80 } },
        gun = {
            muzzles = { { -0.822, 2.06, 0.335 }, { 0.822, 2.06, 0.335 } }, down = -5.0,
            arc = 30.0, high = 15.0, tilt_high = 15.0,
            skip = 1.9,                                          -- its own nose rises in front of the muzzles: the bullet starts beyond it
            turrets = {
                { joint = "weapon_1a", from_joint = { 0.0, -0.675, -0.054 }, pivot = { -0.822, 1.383, 0.281 }, tip = { 0.0, 0.70, 0.054 }, parts = { { name = "dk_gun2_l", kick = 0.02 } } },
                { joint = "weapon_1b", from_joint = { 0.0, -0.675, -0.054 }, pivot = { 0.822, 1.383, 0.281 }, tip = { 0.0, 0.70, 0.054 }, parts = { { name = "dk_gun2_r", kick = 0.02 } } },
            },
        },
        light = { left = { -0.617, 3.78, -0.335 }, right = { 0.617, 3.78, -0.335 } },
        wheels = { front = 2.596, rear = -1.353, side_front = 0.923, side_rear = 1.082, radius = 0.385 },
    },
}

local by = {}
for _, c in ipairs(P.list) do by[string.upper(c.model)] = c; by[c.id] = c end

-- the car with this model number ("0x..." as the game gives it), or nil
function P.of(model)
    local c = by[string.upper(tostring(model))]
    return c and c.ready and c or nil
end
-- the car with this id, also when it isn't ready
function P.get(id) return by[id] end

return P
