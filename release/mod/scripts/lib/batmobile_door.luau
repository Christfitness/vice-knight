-- The side opening of a car with exit = "door" in lib\batmobile_cars.luau: which wing, where he goes through, where he lands. batmobile_canopy.luau does the moves,
-- the same ones as on the first car: a spring out of the seat, a low leap to the side, down in a crouch. The other way: a leap, feet first under the wing, into the seat.

local P = {}
-- metres in the car, for the left side; the right one is mirrored
P.EDGE = { -1.02, 0.30, 0.95 }                                   -- his hips over the edge of the opening, clear of the open wing
P.LAND = { { -2.30, 1.10 }, { -1.85, 0.75 } }                    -- where he comes down: the usual place, and a nearer one if there is no room
P.UP = 0.55                                                      -- so much higher he flies from there
P.ACROSS = 0.45                                                  -- seconds from one seat to the other
-- how his legs lie in the low seat: forward, the knees up
P.LEGS = {
    skel_l_thigh = { -0.05936, 0.02005, 0.91644, 0.39524 },
    skel_l_calf = { -0.05158, -0.04099, -0.78607, 0.61462 },
    skel_l_foot = { 0.04563, 0.04614, 0.41063, 0.90949 },
    skel_r_thigh = { 0.01331, -0.02994, 0.92532, 0.37777 },
    skel_r_calf = { 0.00439, 0.00348, -0.78780, 0.61590 },
    skel_r_foot = { -0.03687, -0.01303, 0.39753, 0.91675 },
}
function P.new(B, H)
    local M = { up = P.UP }
    -- a door that didn't move once is left out for as long as the car is there
    local still = {}
    function M.dead(car, d) still[tostring(car) .. d] = true end
    -- the wing on that side, nil: there is none, or it doesn't move
    function M.wing(car, sg)
        local d = B.kind.door_right
        if sg < 0 then d = B.kind.door or 0 end
        if not d or still[tostring(car) .. d] then return nil end
        if H.first("door_have") and H.game("VEHICLE::_DOES_VEHICLE_HAVE_DOOR", "h,i32->b", car, d) == false then return nil end
        return d
    end
    function M.edge(sg) return { P.EDGE[1] * -sg, P.EDGE[2], P.EDGE[3] } end
    -- is he on the other side of the car from his seat? Then he goes over to the other seat first, low, the middle of the roof stays above him
    function M.across(sg) return H.seat[1] * sg < -0.1 and P.ACROSS or 0.0 end
    -- which side he gets out on, and where he lands there: the side he wants, if its wing opens and there is room
    function M.land(car, want, spots)
        local ground = B.kind.ground or -0.72
        for _, sg in ipairs({ want, -want }) do
            local d = M.wing(car, sg)
            for _, at in ipairs(d and (spots or P.LAND) or {}) do
                local x, y = at[1] * -sg, at[2]
                local ax, ay, az = H.world(sg * ((B.kind.side or 1.0) - 0.1), P.EDGE[2], ground + 1.1)
                local bx, by, bz = H.world(x + sg * 0.45, y, ground + 1.1)
                if not H.ray(car, ax, ay, az, bx, by, bz, 19) then
                    local cx, cy, cz = H.world(x, y, ground + 1.6)
                    local _, _, g = H.ray(car, cx, cy, cz, cx, cy, cz - 3.6, 19)
                    local _, _, level = H.world(x, y, ground)
                    if g and g < level + 0.60 and g > level - 1.20 then return sg, d, x, y end
                end
            end
        end
        return nil
    end
    M.legs = function(name) local q = P.LEGS[name]; if q then return q[1], q[2], q[3], q[4] end end
    return M
end
return P
