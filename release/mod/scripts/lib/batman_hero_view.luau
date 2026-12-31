-- The picture during the landing on one knee. In a dive the game looks straight down, and then only his back would be seen.
-- 1. From about a second before he hits the ground the game's own view comes up softly, through the same control as the right stick.
-- 2. For the landing itself the picture comes from a camera of our own. It starts exactly where the game's is, falls with him, swings from above
--    him down to his side and a little behind, low, so that knee and fist are seen (from straight behind the cape hides them), and goes back into
--    the game's. No cut anywhere.
-- 3. After any other landing (out of a glide or a dive) the game leaves the view as it was, often straight down. Then it comes up gently too.
-- His own stick (or mouse) wins at once: then it goes back to the game's camera, and nothing turns the view any more.
-- batman_hero.luau makes it. It belongs in scripts\lib.
local V = {}

-- ===== change a number here, save, and it reloads while the game runs =====
V.set = {
    LIFT = 1,               -- 1: the view comes up before he lands. 0: it stays as the dive leaves it
    DOWN = 10.0,            -- so many degrees down it looks then
    FILM = 1.0,             -- the camera of our own: how far it goes from the game's to its place. 0 = none
    BACK = 3.6,             -- its place: so many metres away from him
    SIDE = 58.0,            -- so far round to his side (degrees). 0 = straight behind him, 90 = beside him
    HIGH = 1.05,            -- so high above the ground
    TILT = 1.0,             -- looking down by so many degrees
    SHAKE = 1.0,            -- how hard the hit shakes it
    SETTLE = 1,             -- 1: after an ordinary landing the view comes up from the ground as well. 0: it stays as it is
    STEEP = 30.0,           -- but only if it looks down by more than so many degrees then
}

function V.new(d)                                    -- d: game, log, ray, guard
    local S, game = V.set, d.game
    local v = { cam = nil }
    local ask_first = d.guard("view_", d.log)
    local function try(name, call, sig, ...)
        if not ask_first(name) then return nil end
        local a, b, c = game(call, sig, ...)
        ask_first(name, true)
        return a, b, c
    end
    local function clamp(x, lo, hi) return math.max(lo, math.min(hi, x)) end
    local function smooth(t) t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) end
    local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
    local LOOK_UD = vise.joaat("INPUT_LOOK_UD")

    local function eye()                             -- the game's own camera now
        local x, y, z = game("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        local p, _, h = game("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        if not x or not p then return nil end
        return x, y, z, p, h, game("CAMERA::GET_GAMEPLAY_CAM_FOV", "->f32") or 50.0
    end
    local function gone(c)
        if not c or not c.id then return end
        pcall(function()
            game("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
            if game("CAMERA::DOES_CAM_EXIST", "i32->b", c.id) == true then
                game("CAMERA::SET_CAM_ACTIVE", "i32,b->", c.id, false)
                game("CAMERA::DESTROY_CAM", "i32,b->", c.id, false)
            end
        end)
    end

    -- ===== it begins: he will land in so many seconds =====
    -- cx, cy, cz: where on the ground. way: how he will look there
    function v.come(ped, left, cx, cy, cz, way)
        if v.cam and not v.cam.gentle then return end
        local x, y, z, p, h, f = eye()
        if not x then return end
        local c = { time = 0.0, over = clamp(left, 0.30, 1.0), k = 0.0, feed = 0.0, sign = 1.0, worse = 0 }
        -- to his right or to his left: his right hand and knee are on the ground, so rather the right; but not far round, and not where a wall is
        local best = 1e9
        for _, side in ipairs({ 1.0, -1.0 }) do
            local a = way + side * math.rad(S.SIDE)
            local ax, ay = cx + math.sin(a) * S.BACK, cy - math.cos(a) * S.BACK
            local _, _, _, l = d.ray(ped, cx, cy, cz + 1.1, ax, ay, cz + S.HIGH, 17)
            local cost = math.abs(wrap(a - h)) + (side < 0.0 and 0.5 or 0.0) + (l and (S.BACK - l) * 1.2 or 0.0)
            if cost < best then best, c.h = cost, a end
        end
        v.cam = c
        if S.FILM <= 0.0 then return end
        local a, b, e = game("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        if not a or (a - x) ^ 2 + (b - y) ^ 2 + (e - z) ^ 2 > 4.0 then return end      -- another camera shows the picture: that is left alone
        local id = try("make", "CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", 0x019286A9, x, y, z, p, 0.0, h, clamp(f, 5.0, 120.0), true, 2)
        if not id or id < 0 or game("CAMERA::DOES_CAM_EXIST", "i32->b", id) ~= true then d.log("superhero landing: no camera of our own, the game's stays"); return end
        c.id = id
        game("CAMERA::SET_CAM_ACTIVE", "i32,b->", id, true)
        game("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
        c.wide = clamp(math.tan(math.rad(23.0)) / math.tan(math.rad(clamp(f, 20.0, 90.0)) * 0.5), 0.8, 1.35)      -- a narrow lens has to stand further back
    end
    function v.hit(much) if v.cam then v.cam.hit, v.cam.much = 0.0, much end end
    -- He stands again after a glide or a dive. mode: what he does now, vz: how fast he goes up or down, held: he aims, or something else has the view
    local came = nil
    function v.stands(mode, vz, dt, held)
        if mode ~= "idle" then
            if mode == "glide" or mode == "throw" then came = 0.0 elseif mode ~= "hero" then came = nil end
            if v.cam and v.cam.gentle then v.cam = nil end
            return
        end
        if v.cam and v.cam.gentle and held then v.cam = nil end
        if not came then return end
        if math.abs(vz) > 1.5 then came = 0.0; return end                      -- not down yet
        came = came + dt
        if came < 0.12 or v.cam then if v.cam and v.cam.his or came > 4.0 then came = nil end return end
        came = nil
        if S.SETTLE <= 0 or held or math.abs(vise.input.pad_axis("RX") or 0.0) > 0.15 or math.abs(vise.input.pad_axis("RY") or 0.0) > 0.15 then return end
        local x, _, _, p = eye()
        if not x or math.deg(p) > -S.STEEP then return end
        v.cam = { gentle = true, from = math.deg(p), time = 0.0, feed = 0.0, sign = 1.0, worse = 0 }
    end
    function v.leave(over) local c = v.cam; if c and not c.out and not c.gentle then c.out, c.back = 0.0, over or 0.8 end end      -- back to the game's camera, softly
    function v.stop() local c = v.cam; v.cam = nil; gone(c) end                -- at once

    -- ===== every frame, after he has been moved =====
    -- px, py, pz: where he is now. ground: how high the ground is that he lands on
    local far = { 0.0, at = -1.0 }
    function v.step(ped, px, py, pz, ground, dt)
        local c = v.cam
        if not c then return end
        c.time = c.time + dt
        if c.hit then c.hit = c.hit + dt end
        if c.out then c.out = c.out + dt end
        local x, y, z, p, h, f = eye()
        if not x or c.time > 6.0 or c.out and c.out > c.back or c.id and game("CAMERA::DOES_CAM_EXIST", "i32->b", c.id) ~= true then v.stop(); return end
        -- his own stick or mouse
        local rx, ry = vise.input.pad_axis("RX") or 0.0, vise.input.pad_axis("RY") or 0.0
        local turned = c.lh and math.abs(wrap(h - c.lh)) / dt or 0.0
        c.turned = turned > 0.9 and (c.turned or 0) + 1 or 0
        c.lh = h
        if (math.abs(rx) > 0.15 or math.abs(ry) > 0.15 or c.turned >= 3) and not c.his then c.his = true; v.leave(0.30) end
        if c.gentle and (c.his or c.time > 3.0 or math.deg(p) > -S.DOWN - 2.0) then
            d.log(string.format("view: it looked %.0f degrees down after the landing, now %.0f, %.1f s%s", -c.from, -math.deg(p), c.time, c.his and ", then his own stick" or ""))
            v.cam = nil
            return
        end
        -- 1. the game's view comes up
        if (S.LIFT > 0 or c.gentle) and not c.his then
            local off = -S.DOWN - math.deg(p)
            if c.off and c.fed then                                            -- the wrong way (he plays with the stick turned round)? then the other way
                if math.abs(off) < math.abs(c.off) - 0.15 then c.good = true end
                if c.gentle and c.good and math.abs(off) > math.abs(c.off) + 0.15 then c.his = true; return end      -- it did go up and now goes down: that is his mouse
                if math.abs(off) > math.abs(c.off) + 0.15 then c.worse = c.worse + 1; if c.worse >= 4 then c.sign, c.worse = -c.sign, 0 end else c.worse = 0 end
            end
            c.off = off
            local want = math.abs(off) < 1.5 and 0.0 or c.gentle and clamp(off / 45.0, -0.45, 0.45) or clamp(off / 24.0, -1.0, 1.0)
            if want ~= 0.0 and math.abs(want) < 0.16 then want = want < 0.0 and -0.16 or 0.16 end
            c.feed = c.feed + (want - c.feed) * (1.0 - math.exp(-(c.gentle and 5.0 or 9.0) * dt))    -- it starts and ends softly
            c.fed = math.abs(c.feed) > 0.05
            if c.fed then try("look", "PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, LOOK_UD, -c.feed * c.sign) end      -- up is minus in the game
        end
        if not c.id then if c.out and c.out >= c.back then v.cam = nil end return end
        -- 2. our own: as far from him as the game's, and more and more as far as it should be
        local go = smooth(c.time / c.over) * S.FILM
        if c.out then c.k = (c.last or go) * (1.0 - smooth(c.out / c.back)) else c.k = go; c.last = go end
        local k = c.k
        local bx, by = math.sin(c.h), -math.cos(c.h)                           -- from him to its place
        local back = S.BACK * (c.wide or 1.0)
        local up = S.HIGH - 1.0                                                -- from the middle of him, which is a metre above the ground
        -- a wall behind him: nearer. Looked at ten times a second
        far.at = far.at - dt
        if far.at <= 0.0 or not c.free then
            far.at = 0.1
            local _, _, _, l = d.ray(ped, px, py, pz + 0.5, px + bx * (back + 0.4), py + by * (back + 0.4), pz + up, 17)
            c.want = l and math.max(1.2, l - 0.4) or back
            if ground and pz - ground < 2.0 then                               -- and the ground there may be higher
                local qx, qy = px + bx * c.want, py + by * c.want
                local _, _, g = d.ray(ped, qx, qy, ground + 2.6, qx, qy, ground - 1.0, 17)
                c.rise = g and math.max(0.0, g + 0.5 - (pz + up)) or 0.0
            end
            c.free = c.free or c.want
        end
        c.free = c.free + (c.want - c.free) * (1.0 - math.exp(-(c.want < c.free and 18.0 or 5.0) * dt))
        c.lift = (c.lift or 0.0) + ((c.rise or 0.0) - (c.lift or 0.0)) * (1.0 - math.exp(-8.0 * dt))
        back = c.free
        -- the hit: it sinks after him, comes back, and trembles for a third of a second
        local sink, tp, th = 0.0, 0.0, 0.0
        if c.hit then
            local much = S.SHAKE * (c.much or 1.0)
            sink = -0.16 * much * math.exp(-5.0 * c.hit) * math.sin(math.min(c.hit * 11.0, 9.0))
            local a = much * math.exp(-9.0 * c.hit)
            tp, th = a * 0.016 * math.sin(c.hit * 97.0), a * 0.011 * math.sin(c.hit * 71.0 + 1.0)
        end
        local ox, oy, oz = x - px, y - py, z - pz
        local nx, ny, nz = ox + (bx * back - ox) * k, oy + (by * back - oy) * k, oz + (up + c.lift - oz) * k + sink * k
        local tilt = -math.rad(S.TILT) - math.atan2(c.lift, back)
        game("CAMERA::SET_CAM_COORD", "i32,v3,b->", c.id, px + nx, py + ny, pz + nz, false)
        game("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", c.id, p + (tilt - p) * k + tp * k, 0.0, h + wrap(c.h - h) * k + th * k, 2, false)
    end
    return v
end

return V
