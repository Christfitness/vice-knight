-- How he is taken out of the seat without the car's body pushing him away. batmobile_canopy.luau uses it (its number LEAVE: 3 = like this, 0 = as before).
-- It belongs in scripts\lib. The moment the game has him out of the seat he stands inside the car, and it throws him out: 1 m to the side, or under it.
-- So he is held fast from right before that until he lands, and he and the car don't touch each other. Tried in the game: he is where he is sent, to the centimetre.

local P = {}
local LONGEST = 4.0                                              -- seconds he is held fast at most
function P.new(K)
    local game, first = K.game, K.first
    local L = {}
    -- only for the frame it is called in, so nothing is left behind
    local function apart(ped, car)
        if K.real(car) and first("apart") then
            game("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", ped, car, true)
            game("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", car, ped, true)
        end
    end
    local function bare(ped) if first("solid") then game("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", ped, false, false, false) end end
    -- right before the game takes him out of the seat
    function L.before(s, ped, car)
        if s.leave ~= 3 then return end
        apart(ped, car)
        if first("fast") then
            vise.storage.set("canopy_fast", "1")                               -- should the script stop right here, the next start lets him go
            game("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, true)
            s.fast = true
        end
    end
    -- in the same tick right after it, and in every tick until he is down
    function L.tick(s, ped, car)
        if s.leave ~= 3 then return end
        if s.fast and s.time - (s.left or s.time) > LONGEST then L.over(s, ped); s.leave = 0; K.log("canopy: held fast for too long, so he is free"); return end
        bare(ped)
        apart(ped, car)
    end
    function L.free(ped)
        game("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, false)
        vise.storage.set("canopy_fast", "")
    end
    -- everything back: at the landing, at the end, and when it is broken off for whatever reason
    function L.over(s, ped) if s.fast then s.fast = nil; L.free(ped) end end
    -- at the start of the script: is he still held fast by one that was stopped in the middle?
    local asked = false
    function L.start(ped)
        if asked then return end
        asked = true
        if vise.storage.get("canopy_fast") ~= "1" then return end
        L.free(ped)
        game("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", ped, true, true, false)
        K.log("canopy: he was still held fast from the last time, now he is free")
    end
    return L
end
return P
