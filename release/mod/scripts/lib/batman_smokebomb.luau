-- The smoke bomb: D-pad down twice, or N. He reaches to his belt, lets it drop at his feet or tosses it, and where it hits the ground the smoke comes up
-- (batman_smoke.luau). While he is in it nobody sees him: they stop, look about and find him again only some time after he has left it.
-- batman_grapple_glide.luau makes it (bat.bomb) and steps it. The motion of the draw was recorded from a real person: "The data used in this project was
-- obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217." It may be copied, changed and passed on.

local K = {}

-- ===== change a number here, save, and it reloads while the game runs. 0 switches it off =====
K.set = {
    ON = 1,
    KEY = "N", PAD = "DPAD_DOWN",      -- on the controller: two short presses
    SIZE = 4.5, SECONDS = 8.0,         -- how far the cloud reaches (metres), and how long it hides him
    EARLY = 0.20,                      -- the game's smoke needs time to get thick: when he drops it, it begins so many seconds into the draw
    WAIT = 6.0,                        -- seconds until he has the next one ready, counted from the last
    HIDE = 1,                          -- 1: people lose him in it. 0: only smoke
    FIND = 2.5,                        -- seconds until they find him again once he is out of it
    OUT = 1,                           -- 1: whoever he hits first out of the smoke is knocked out
    TOSS = 5.0,                        -- so far ahead he tosses it when he is on the move (metres). Standing, or in a fight, he drops it
    VOLUME = 0.8,
}
local HOLD, DROP, THROW, LAST = 0.36, 0.74, 0.84, 1.28       -- the marks in the move: at his belt, let go low, let go with the arm out, all of it over

function K.new(d)
    local S, game, first, bat, log = K.set, d.game, d.first, d.bat, d.log
    local M = { set = S, on = false, rest = 0.0 }
    local clip = nil
    do
        local fine, r = pcall(function() bat.moves.clips.smoke_drop = K.clip; return bat.moves.open("smoke_drop") end)
        clip = fine and r or nil
        if not clip then log("smoke bomb: the move isn't there, " .. string.sub(tostring(r), 1, 100)) end
    end

    -- ===== the button: two short presses. A long one is the game's own =====
    local pad = { down = false, held = 0.0, age = 9.0 }
    local function pressed(real)
        if vise.input.just_pressed(S.KEY) then return true end
        local now, twice = vise.input.pad_is_down(S.PAD) and not vise.input.pad_is_down("VIEW"), false
        pad.age = pad.age + real
        if now then pad.held = pad.down and pad.held + real or 0.0
        elseif pad.down and pad.held < 0.25 then
            if pad.age < 0.45 then twice, pad.age = true, 9.0 else pad.age = 0.0 end
        end
        pad.down = now
        return twice
    end

    -- ===== the move. It runs in the batarang's own time (bat.time), so walking, cape and fight already know that his arm is busy =====
    local kept = nil
    local function borrow()
        kept = { bat.clips.throw_stand, bat.clips.throw_move }
        bat.clips.throw_stand, bat.clips.throw_move = clip, clip
    end
    local function lend_back()
        if kept then bat.clips.throw_stand, bat.clips.throw_move = kept[1], kept[2]; kept, bat.grip = nil, nil end
    end
    local move, ball, sown = nil, nil, nil
    local function begin(ped, px, py, pz, speed)
        borrow()
        local toss = speed > 0.8 and not M.fought                                  -- in a fight at his feet: it is his way out
        bat.again, bat.cut, bat.spin, bat.o, bat.on, bat.thrown = false, nil, nil, nil, "foot", true
        bat.was_a, bat.was_w, bat.yaw, bat.up, bat.walk = 0.0, 0.0, 0.0, 0.0, speed > 0.6 and 1.0 or 0.0
        bat.mv, bat.release = { into = 0.20, back = toss and 0.94 or 0.84, out = 0.36 }, toss and THROW or DROP
        bat.time, bat.rest, bat.grip = 0.0, LAST, HOLD - 0.05                    -- his hand closes at the belt, not before
        move = { toss = toss, gone = false, age = 0.0 }
        M.rest = S.WAIT
        log("smoke bomb: " .. (toss and "tossed" or "dropped") .. (M.fought and ", in a fight" or ""))
    end
    -- the game's own smoke, before the bomb is there: on the ground at x, y
    local function sow(ped, x, y, z)
        local q = d.smoke()
        local _, _, gz = d.raycast(ped, x, y, z + 0.4, x, y, z - 5.0, 17)
        if q and gz then move.x, move.y, move.sown = x, y, q.seed(x, y, gz, 5, "bomb") end
    end
    -- out of his hand
    local function let_go(ped, px, py, pz, vx, vy)
        local i = game("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat("skel_r_hand"))
        local x, y, z = nil, nil, nil
        if type(i) == "number" and i >= 0 then x, y, z = game("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i) end
        if not x or math.abs(x - px) + math.abs(y - py) + math.abs(z - pz) > 3.0 then x, y, z = px, py, pz end
        local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0
        local cam = move.toss and d.camera() or nil
        if cam then h = cam.heading end
        local ax, ay = -math.sin(h), math.cos(h)
        if move.toss then                                                        -- in a low bow, so that it comes down about TOSS metres ahead
            local up = 1.6
            local t = (up + math.sqrt(up * up + 2.0 * 9.8 * 1.1)) / 9.8
            ball = { x = x, y = y, z = z, vx = ax * S.TOSS / t + vx * 0.5, vy = ay * S.TOSS / t + vy * 0.5, vz = up, age = 0.0, low = pz - 1.0 }
        else ball = { x = x, y = y, z = z, vx = ax * 0.45 + vx, vy = ay * 0.45 + vy, vz = -0.8, age = 0.0, low = pz - 1.0 } end
        if move.toss then                                                        -- where will it come down? The smoke begins there while it is still flying
            local b = ball
            local t = (b.vz + math.sqrt(b.vz * b.vz + 2.0 * 9.8 * math.max(0.1, b.z - b.low))) / 9.8
            sow(ped, b.x + b.vx * t, b.y + b.vy * t, pz)
        end
        if (move.sown or 0) > 0 then sown = { x = move.x, y = move.y, n = move.sown } end
        move.gone = true
    end
    local function bang(x, y, z)
        ball = nil
        local q = d.smoke()
        local k = sown and (x - sown.x) ^ 2 + (y - sown.y) ^ 2 < 4.0 and sown.n or 0      -- it came down somewhere else: the smoke has to come here as well
        sown = nil
        if not q or not q.cloud(x, y, z, S.SIZE, S.SECONDS, { seeded = k }) then return end
        d.sound("batman_sounds/smoke_pop.wav", S.VOLUME, 1.0)
        d.sound("batman_sounds/smoke_hiss.wav", S.VOLUME * 0.7, 1.0)
        pcall(vise.events.emit, "batman:moment", { what = "smoke" })
        M.at = d.clock()
        log(string.format("smoke bomb: smoke, %.1f m from him", math.sqrt((x - M.px) ^ 2 + (y - M.py) ^ 2)))
    end
    local function fly(ped, dt)
        local b = ball
        b.age = b.age + dt
        b.vz = b.vz - 9.8 * dt
        local x, y, z = b.x + b.vx * dt, b.y + b.vy * dt, b.z + b.vz * dt
        local hx, hy, hz = d.raycast(ped, b.x, b.y, b.z, x, y, z - 0.03, 17)
        if hx then
            local gx, gy, gz = d.raycast(ped, hx - b.vx * 0.02, hy - b.vy * 0.02, hz + 0.3, hx - b.vx * 0.02, hy - b.vy * 0.02, hz - 4.0, 17)      -- against a wall it falls down in front of it
            bang(gx or hx, gy or hy, gz or hz)
        elseif b.age > 2.5 or z < b.low - 12.0 then bang(x, y, z)
        else b.x, b.y, b.z = x, y, z end
    end
    function M.ball() return ball end

    -- ===== they lose him =====
    local lost = { till = -1.0, on = false, look = 0.0, who = {}, n = 0 }
    local function ignore(ped, yes)
        if lost.on == yes then return end
        lost.on = yes
        if first("smoke_ignore") then game("PLAYER::SET_EVERYONE_IGNORE_PLAYER", "h,b->", ped, yes) end
        if yes then log("smoke bomb: they lose him") else log(string.format("smoke bomb: they can see him again, %d of them had lost him", lost.n)) end
    end
    local function give_back(ped)
        if lost.on and ped then ignore(ped, false) end
        lost.till, lost.n = -1.0, 0
        table.clear(lost.who)
    end
    -- for the fight: can this one see him now? Only a look into a table
    function M.blind(h, x, y, z)
        if S.HIDE == 0 or S.OUT == 0 or not lost.on then return false end
        return d.clock() < lost.till
    end
    local function lose(ped, px, py, pz, dt)
        local q, now = d.smoke(), d.clock()
        if q then q.ped = ped end
        if S.HIDE == 0 or not q then return end
        if q.hidden(px, py, pz) > 0.5 then lost.till = now + S.FIND end
        if now >= lost.till then if lost.on then give_back(ped) end return end
        ignore(ped, true)
        lost.look = lost.look - dt
        if lost.look > 0.0 then return end
        lost.look = 0.25
        local T = bat.target
        if not T then return end
        T.ask("smoke", { reach = 14.0, cone = 180, any = true })
        for i = 1, T.n do
            local p = T.list[i]
            local hurt = bat.fight and bat.fight.hurt[p.h]                       -- whom he has struck counts, whether that one fights back or not
            if (T.foe(p.h, ped) or hurt and hurt.n > 0) and not (bat.fight and (bat.fight.shook[p.h] or bat.fight.down[p.h])) then
                local w = lost.who[p.h]
                if not w then                                                    -- he stops, whatever he was at
                    w = { turn = now + 0.5 + 0.17 * (i % 5) }
                    lost.who[p.h], lost.n = w, lost.n + 1
                    if first("smoke_stop") then game("TASK::CLEAR_PED_TASKS", "h,b,b->", p.h, true, false) end
                    if first("stand") then game("TASK::TASK_STAND_STILL", "h,i32->", p.h, 2500) end
                elseif now >= w.turn then                                        -- and looks about
                    w.side = -(w.side or (i % 2 == 0 and 1.0 or -1.0))
                    w.turn = now + 0.9 + 0.23 * (i % 4)
                    local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", p.h)
                    if h and first("smoke_turn") then game("PED::SET_PED_DESIRED_HEADING", "h,f32->", p.h, h + w.side * (0.8 + 0.2 * (i % 3))) end
                    if first("stand") then game("TASK::TASK_STAND_STILL", "h,i32->", p.h, 1800) end
                end
            end
        end
    end

    -- ===== every frame. ok: he stands or walks, nothing else has him. Gives back true while he is at it =====
    function M.step(ped, px, py, pz, vx, vy, dt, real, ok, quiet)
        M.px, M.py, M.pz = px, py, pz
        M.rest = math.max(0.0, M.rest - real)
        local wants = pressed(real) and S.ON ~= 0 and not quiet
        if wants then
            if move or ball then wants = false
            elseif M.rest > 0.0 then log(string.format("smoke bomb: the next one in %.0f s", math.ceil(M.rest)))
            elseif not clip then log("smoke bomb: not there")
            else M.asked = bat.fight and bat.fight.on and 2.0 or 0.7 end      -- in a strike: right after it
        end
        if M.asked then
            M.asked = M.asked - real
            local f = bat.fight
            if M.asked <= 0.0 then M.asked = nil; log("smoke bomb: pressed, but he has no hand free")
            elseif ok and not bat.time and not (f and f.free and not f.free()) and game("PED::IS_PED_RAGDOLL", "h->b", ped) ~= true then
                if f and f.on then f.out, M.fought = f.out or 0.10, true         -- first his guard comes down
                else M.asked = nil; begin(ped, px, py, pz, math.sqrt(vx * vx + vy * vy)) end
            end
        end
        if move then
            move.age = move.age + dt
            if not move.toss and not move.sown and move.age >= S.EARLY then      -- he drops it: the place is known already
                local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0
                move.sown = 0
                sow(ped, px - math.sin(h) * 0.5, py + math.cos(h) * 0.5, pz)
            end
            if not bat.time or move.age > 2.5 then                               -- over, or something else needs his arm
                if not move.gone and (move.age > HOLD or (move.sown or 0) > 0) then let_go(ped, px, py, pz, vx, vy) end
                lend_back()
                local fought = M.fought
                move, M.fought = nil, nil
                if fought and ok and bat.fight and bat.fight.enter then pcall(bat.fight.enter, ped, px, py, pz) end
            elseif not move.gone and bat.time >= bat.release then let_go(ped, px, py, pz, vx, vy) end
        end
        if ball then fly(ped, dt) end
        if M.at or lost.on then lose(ped, px, py, pz, dt) end
        if M.at and d.clock() - M.at > S.SECONDS + S.FIND + 1.0 and not lost.on then M.at = nil end
        return move ~= nil
    end
    -- he is dead, in a car, in the water, or the script goes: everything back
    function M.clear(ped, why)
        if move then bat.time, bat.a, bat.w, bat.cut = nil, 0.0, 0.0, nil end
        lend_back()
        if (move or ball or lost.on) and why then log("smoke bomb: everything back, " .. why) end
        move, ball, sown, M.asked, M.fought, M.at = nil, nil, nil, nil, nil, nil
        give_back(ped)
    end
    return M
end

-- his turns, bone by bone, 60 times a second (the format of batman_moves.luau)
K.clip = {
    fps = 60, frames = 73, marks = { hold = 0.36, release = 0.74, toss = 0.84, back = 0.92 },
    bones = { "skel_head", "skel_l_calf", "skel_l_clavicle", "skel_l_foot", "skel_l_forearm", "skel_l_hand", "skel_l_thigh", "skel_l_upperarm", "skel_neck0", "skel_neck1", "skel_neck2", "skel_pelvis", "skel_r_calf", "skel_r_clavicle", "skel_r_foot", "skel_r_forearm", "skel_r_hand", "skel_r_thigh", "skel_r_upperarm", "skel_spine0", "skel_spine1", "skel_spine2", "skel_spine3", "skel_spine4", "skel_spine5", "skel_spine6", "skel_spine_root" },
    data = "GAAUAZTyAAAAADL2QvIBo4jeRva7/qlNaP6Z/wgh2A9lCAz31u0gBsD/JxyDuEYWjQDuAAoCdwD6AH/2TQAKAZn4Sf0yWlX9AAAAAF72shGtVT/gzQljAQdOAAAAAJdQTP5z8Ev/hhMq+WT+vgoPRb0X9P+9/xwE"
        .. "+v+9/8vvBQC9//D4CQC9/zj8AwC9/+IN7v+//7kY2v/I/00NVf1EpbcCbgD4AITyAAAAALj2QPIBo4jeOPa6/oVNaP6Z/94g8w94CAz32uwIBlb/HhyDuEcWzgCwAPoBvgDCAG/2nADeAIn4Af46Wpv8AAAAANP1"
        .. "LhFkVlDgwwlfAS1OAAAAADpUv/7N7+7/hBIR+dX+XwWRRcoVxf/E/x4Eyv/A/83v1f+4//L42v+1/zr81P+5/+QNwP/L/7sYsv/h/08Nm/xNpf8BxADbAHTyAAAAAEP3PvIBo4neKfa5/l9NaP6Z/7QgExCMCAr3"
        .. "4uvvBev+FhyAuEkWEAFwAOkBBAGIAF726wCxAHj4tv5BWuX7AAAAAFH1ohAXV1nguQlbAU5OAAAAACBX8P5V754AhxH7+ED/DAACRs4Tlf/M/yAEmf/E/8/vpf+0//T4qv+u/zz8o/+3/+YNkP/Y/70Yif/8/1EN"
        .. "5ftYpUoBGwG7AGTyAAAAANP3PPIAo4neGva4/jZNaP6Z/4wgPBCeCAT39OrWBX7+Dhx7uEkWUQEuANoBSwFMAE/2OgGBAGn4Zv9FWjb7AAAAANr0DhDFV1bgsAlXAWxOAAAAAAFZyP4V72MBkRDm+KT/2fpwRswR"
        .. "Yv/V/yIEZv/J/9Hvcf+x//b4d/+n/z78b/+1/+cNX//m/74YXv8ZAFMNNvtjpZoAcwGaAFfyAAAAAGn4O/IAo4reDPa4/gpNaP6Z/2ogbBCpCAD3EOq7BRH+CRx0uEcWkQHq/8wBkgEOAEL2igFPAFz4DgBJWo76"
        .. "AAAAAG30dA9mWEngqAlTAYdOAAAAANtZa/747ioCpg/T+AMA5vXmRsUPLf/f/yMEMP/P/9LvO/+t//j4Qv+g/0D8Of+z/+kNK//1/8AYMv83AFQNjvpwpfL/ywF4AEvyAAAAAAr5O/L/oore/fW4/thMaP6Z/1Mg"
        .. "nRCsCP/2NOmfBZ/9CBxtuEcW0QGl/8AB2AHP/zb22QEdAFD4sQBLWuz5AAAAAAn03w72WDXgoAlQAZ5OAAAAAMlZE/7n7sUCww7C+FoAXfFuR8AN9/7p/yUE+v7U/9TvBf+q//n4C/+Z/0H8Av+x/+oN9v4EAMEY"
        .. "Bf9WAFUN7Pl9pU//IgJVAELyAAAAAL/5O/L+oore7vW5/p9MaP6Z/0ggxBCsCAL3XOiBBSH9DxxouEoWEAJg/7cBHQKQ/y32KALq/0f4UwFMWk/5AAAAAK7zUw5sWR/gmQlMAbJOAAAAAOpY2v3E7h4D4w2y+KkA"
        .. "X+0MSMQLwf7z/ycEw/7a/9bvzv6n//v41f6S/0P8y/6v/+wNwv4UAMMY1/52AFcNT/mKpa3+dwIyAD7yAAAAAIj6O/L+oore3/W7/l1MaP6Z/0sg2hCuCAb3hedhBZb8HhxkuFMWTgIb/7MBYAJR/yn2dQK3/0P4"
        .. "+AFLWrX4AAAAAFrz1A3HWQrgkglIAcNOAAAAAGNXp/1w7moDAg2j+PEA9enBSNYJjf79/ykEjv7g/9jvmP6j//34n/6L/0X8lv6t/+4Njv4jAMUYq/6UAFoNtfiZpQj+yQIOAELyAAAAAEL7O/L9oore0PW8/iBM"
        .. "aP6Z/1og2xC1CAn3suZABQ78NBxiuGEWiQLX/rYBoQIT/yz2vgKE/0b4nQJLWiH4AAAAAArzYQ0HWvbfjAlFAdNOAAAAAGFVZ/3j7eoDJQyT+DIBFOeGSfQHWv4GACwEW/7l/9vvZf6g/wH5bP6E/0n8Yv6r//EN"
        .. "Xf4xAMgYgf6xAF0NIfippWP9FwPp/03yAAAAAL37O/L9oorewfW7/v5LaP6Z/3IgyhDBCAv36eUkBaL7URxiuHgWvgKU/sEB3ALV/jf2AwNR/1H4PwNLWpT3AAAAALzy+gwtWubfhglCAeNOAAAAAB5TM/1L7YIE"
        .. "TwuB+GwBtORWSh4GK/4OADAEK/7q/9/vNf6d/wX5Pf59/038M/6p//UNL/4+AMwYWf7LAGENlPe7pcH8XgPD/17yAAAAAOz7OvL9oores/W3/vpLaP6Z/5MgrBDRCAz3JuUNBVn7chxjuJgW7gJT/tIBEQOY/kj2"
        .. "QgMd/2L43wNMWgz3AAAAAHHyoAw9WtrfgQk/AfNOAAAAANRQOv3U7OAEfQpu+KUBzuIoS10EAf4WADUEAP7u/+TvCv6a/wn5E/54/1H8CP6n//oNBv5KANAYNf7kAGUNDPfPpSH8ngOa/3PyAAAAAPT7OPL8oove"
        .. "pPWx/gZMaP6Z/7ggiRDkCA/3ZeT5BCb7lRxiuL8WFgMS/ucBQANb/l72eQPo/nf4fARLWoP2AAAAACjyVAw7WtLffAk9AQFPAAAAAKFOeP1+7O8ErAlc+N4BUOHvS8kC3P0eADkE2/3z/+nv5f2Z/w757f10/1b8"
        .. "4/2n//4N4v1WANQYF/75AGoNg/bjpYT72QNu/43yAAAAAPT7NfL8oozelvWr/hVMaP6Z/98gZRD2CBf3puPpBPr6uRxfuOgWOAPR/QECZwMd/nf2qwOy/pH4FgVIWvn1AAAAAOPxFgwtWs7fdwk6AQ1PAAAAAIJM"
        .. "n/077NsE3QhO+BgCIeCjTHUBvf0mAD4EvP35/+3vxf2Z/xL5zf1y/1r8wv2p/wMOxP1hANkY/v0OAW4N+fX3per6DwRB/6ryAAAAAPT7MfL7oo3eh/Wk/iNMaP6Z/wMhPxAICSD37OLaBM/62xxauBMXVQOR/R4C"
        .. "igPg/ZT21wN7/q74rQVDWnP1AAAAAKXx5AsZWszfcgk4ARdPAAAAAHxKbf0q7L0EEwhC+E0CJ989TWgAof0vAEIEn/3///LvqP2a/xf5sP1y/1/8pf2r/wcOqf1sAN0Y6P0hAXINc/ULplP6QQQT/8nyAAAAAPT7"
        .. "LfL6oo7eefWe/jBMaP6Z/yIhFRAaCSn3POLOBKX6+hxTuD4XbgNR/T0CqAOj/bT2/gNE/s34PQY8WvX0AAAAAG7xugsCWsrfbgk1AR9PAAAAAKdID/1+7G4EUwc5+HwCRd67TaX/iP03AEcEhf0GAPbvjf2d/xv5"
        .. "lf1y/2P8i/2u/wsOkf14AOEY1f0zAXcN9fQdpsP5bgTl/uryAAAAAPT7KPL5oo/ea/WZ/j1MaP6Z/z0h6Q8vCTD3mOHEBHv6FB1IuGcXgwMU/V4CwwNo/dT2IgQO/u74xQY0WoD0AAAAAD/xlwvrWcjfagkyASVP"
        .. "AAAAABtHBP1L7a8DngYx+KMCWt0eTjX/cP1AAEwEbf0MAPvvdP2f/yD5ff1z/2j8cv2x/xAOev2DAOYYw/1EAXwNgPQupjv5mQS4/gvzAAAAAPT7I/L3opHeXvWT/khMaP6Z/1Qhww9CCTT3/uC7BFL6KB05uIsX"
        .. "lgPZ/H8C2wMv/fX2QwTa/Q/5RgcsWhT0AAAAABTxegvXWcXfZwkwASpPAAAAAM1Fhf197m8C9QUr+MUCUNxlTij/Wv1IAFAEVv0TAADwXf2i/yX5Zf10/238Wv21/xUOZf2NAOsYsv1VAYANFPQ+prr4wQSN/izz"
        .. "AAAAAPT7H/L2opLeUvWO/lNMaP6Z/2chqA9SCTb3cuCzBCv6Nx0ouKkXqAOh/J8C8gP5/Bb3YwSo/TD5vgckWrPzAAAAAO/wZwvIWcPfYwkuAS5PAAAAAJNELf7k7+0AWgUl+OACMduXTnf/RP1QAFUEQP0ZAATw"
        .. "Rf2k/yn5Tf11/3H8Q/24/xkOUP2XAO8Yof1lAYUNs/NNpkL45wRm/kvzAAAAAPT7GvL0opPeRvWJ/l1MaP6Z/3YhmA9cCTj39N+sBAX6Rx0VuMUXuQNu/L8CBwTI/DX3gAR7/U/5KwgdWlzzAAAAAM7wXgu+Wcbf"
        .. "YQksATFPAAAAAFpDd/4k8a3/zQQf+PcCPNrGTuX/L/1XAFgEKv0eAAjwL/2m/y35N/11/3X8Lf26/xwOO/2gAPIYkP10AYgNXPNbptX3CQVF/mjzAAAAAPT7F/LzopTePPWF/mVMaP6Z/38hkw9fCTz3g9+nBOL5"
        .. "XB0DuOQXyANB/NsCGwSc/FL3mwRT/Wz5jggWWg/zAAAAALLwYQu3Wc/fXgkqATRPAAAAAGRCsf7U8RH/TwQa+AoD0tkLTwQAG/1dAFoEFv0jAArwG/2n/y/5I/11/3f8Gf27/x8OKf2oAPQYgf2BAYoND/NopnL3"
        .. "JgUo/oDzAAAAAPT7FfLxopXeM/WB/m1MaP6Z/4Mhlw9ZCUL3IN+jBMX5eR3ytwUY1wMb/PMCLAR4/Gr3sgQy/YT55AgOWsvyAAAAAJzwbwuyWeDfXAkpATVPAAAAAB1C1///8bT+4QMY+BoDJdpqT6X/C/1iAFsE"
        .. "Bv0mAAvwCv2o/zD5Ev11/3j8CP29/yAOGf2vAPUYdP2MAYsNy/Jzphz3PwUR/pLzAAAAAPT7E/LwopbeK/V+/nNMaP6Z/4IhpA9LCUz3z96gBK75lx3htyMY4wP8+wUDOwRZ/H33xQQX/Zb5KQkIWpLyAAAAAInw"
        .. "hguzWfPfWwknATZPAAAAAH5C8AEq8uX9hwMX+CkD4tq7TyL//fxmAFsE+PwpAAvw+/yp/zD5A/10/3f8+fy+/x8ODP21APQYaf2WAYoNkvJ8ptf2UgUA/p3zAAAAAPT7E/LvopbeJvV8/ndMaP6Z/30hug83CVb3"
        .. "ld6cBJ75sh3NtzgY7QPj+xEDSARC/Ij31QQC/aL5WwkEWmnyAAAAAHrwnAu8Wf/fWQknATdPAAAAAOxCQwOV8hD9RgMU+DUDdNvRTwb/8fxpAFkE7PwsAAnw7/yp/y759/x0/3b87fy//x0OAP25APIYX/2eAYgN"
        .. "afKDpqX2YAX0/aHzAAAAAPT7FPLtopbeI/V6/npMaP6Z/3ch0Q8kCV33dN6XBJX5yB22t0IY9APT+xQDUAQz/Iz34AT0/Kb5dwkDWlLyAAAAAG3wqgvIWf/fWQknATpPAAAAAOtCRQIF80z9IQMQ+D8DjdurT2P/"
        .. "6fxrAFUE4/wtAAXw5/yp/yr57/xz/3L85fy+/xoO+Py7AO8YWf2iAYUNUvKJpon2YwXx/Z7zAAAAAPT7FvLsopbeI/V6/npMaP6Z/3Eh5A8aCV33b96TBJP52x2kt0cY9gPP+xEDUgQv/Ij34wTx/KL5ewkGWk/y"
        .. "AAAAAGbwrAvRWfnfWQknATxPAAAAAKFCxP9H83D+GwMM+EMDT9txT93/5/xrAFEE4fwsAAHw5fyo/yb57fxy/2784/y+/xUO9vy7AOsYV/2jAYENT/KMpoX2WwX3/ZLzAAAAAPT7F/LsopbeJvV8/nhMaP6Z/2wh"
        .. "8g8eCVn3it6PBJj56R2bt0wY8QPX+wUDTQQ3/H333AT3/Jb5ZgkLWmPyAAAAAGbwogvSWe/fWgkoAT9PAAAAAIBC9P1K8zz/OQMH+D8D8do+Ty8A7fxoAE0E5/wqAP3v6/yn/yH58/xx/2n86fy8/xEO/Py4AOYY"
        .. "W/2fAXwNY/KMppr2SAUD/n/zAAAAAPT7GPLsopbeLPV+/nVMaP6Z/2ghABAnCVf3xN6QBKP56x2Yt0wY5QPq+/ICQARJ/Gn3zAQH/YP5NwkRWo/yAAAAAHHwkQvPWePfXAkpAT9PAAAAAL5Cuv378jL/eQMF+DED"
        .. "k9oYT08A+fxlAEgE8/woAPjv9/ym/x35//xy/2X89fy8/w0OB/20AOIYZP2WAXgNj/KHpsn2LQUU/mTzAAAAAPT7GPLsopbeNPWB/m9MaP6Z/2shDBAqCVf3Ht+UBLP54x2bt0YY1AMG/NcCLARi/E73tQQd/Wj5"
        .. "8QgZWtLyAAAAAIfwfwvJWdnfXgkrAT5PAAAAAEVD6/1E8iL/2wME+BgDRtr6Tk8ACf1gAEQEBP0lAPTvCP2m/xn5EP1z/2H8Bv27/wkOF/2uAN4Ycf2MAXQN0vJ+pg/3CwUp/kPzAAAAAPT7F/LsopbeP/WF/mdM"
        .. "aP6Z/3ghERAhCVb3kt+YBMf52R2ktz8YvwMn/LYCFASB/C33mAQ4/Uf5lQgkWivzAAAAAKLwbwvEWc/fYQktAT1PAAAAAPRDCf3q8DAAXAQD+PcC/9naTlcAHP1cAEEEF/0iAPDvG/2m/xX5I/10/138Gf26/wUO"
        .. "Kf2nANsYgP2AAXANK/Nzpmv35QQ//h3zAAAAAPT7GPLtopbeTPWL/l1MaP6Z/5AhCxATCVH3IeCaBOD51h2ztzwYpgNL/JAC+AOj/Af3dwRV/SH5JAgyWpfzAAAAAMDwYwvEWcTfZQkwAT1PAAAAAN9E7vrA7rUC"
        .. "+AT+99ICm9mqTqEALv1XAD0EKv0eAO3vL/2m/xL5N/11/1r8LP25/wEOO/2gANcYj/10AW0Nl/Nnptv3vARV/vTyAAAAAPT7GfLuopXeW/WR/lJMaP6Z/7Ih+w8HCUr3yuCcBAD63R3Gtz0YigNx/GcC2QPG/N72"
        .. "UgRy/fj4ngdCWhX0AAAAAOTwYAvKWbvfaQk0AT1PAAAAAFVGsfgG7N0FsQX696cCEdlkTkwBQP1RADoEO/0aAOnvQf2l/w75Sf11/1b8P/24//4NTP2ZANQYnf1oAWoNFfRapmL4kARr/snyAAAAAPT7G/LvopTe"
        .. "bfWY/kRMaP6Z/9gh5Q/+CEb3keGiBCj65R3atz0YbAOY/DwCtwPq/LP2LASQ/c34/wZRWqn0AAAAABXxbwvZWbnfbwk4ATpPAAAAAJNIa/dM6YIIiwb493MCitgWTlgCTv1NADcES/0XAObvUP2k/wv5WP11/1P8"
        .. "Tv23//sNWv2TANEYqf1eAWcNqfRKpgH5YgSA/p/yAAAAAPT7HfLwopPegPWg/jNMaP6Z//8hzg/2CEL3duKqBFT66R3rtzgYTAO//BIClAMP/Yn2AgSv/aP4SQZgWlT1AAAAAFLxmwvxWcPfdQk9ATRPAAAAAIhL"
        .. "Zvf95jcKhQf69zMCPdjNTb4DW/1IADQEWP0TAOTvXv2i/wn5Zv11/1H8W/21//kNZv2NAM8Ysv1UAWQNVPU3prf5MASX/nfyAAAAAPT7IPLwopPelfWp/iJMaP6Z/yQiug/uCD73bOO0BIX65B33tywYKQPp/OoB"
        .. "bQM1/WH21gPO/Xr4hgVvWgr2AAAAAJbx6wsUWt7ffAlCAS1PAAAAANxOLfgx5UMLkAj99+4BWNiSTXwFaP1DADEEZf0PAOHvbP2h/wb5dP10/078af2z//YNc/2HAMwYvP1KAWENCvYjpnr6+gOv/lLyAAAAAPT7"
        .. "IfLxopLeqfWx/g9MaP6Z/0EirA/qCDr3Y+S/BLv61h3/txsYAgMW/cYBQgNf/T32pQPw/Vb4wAR6Wr32AAAAAN3xZQw+WgzggwlHASRPAAAAACtS+/jH4/ELnAkD+KwB99hqTZMHef09AC4Ed/0LAN7vfv2f/wL5"
        .. "hv10/0r8e/2x//MNg/1/AMkYyv0+AV4NvfYQpkD7vQPI/jTyAAAAAPT7IfLyopLevfW6/vxLaP6Z/1UipA/nCDj3XOXLBPX6vx0FuAoY1wJH/acBEwOL/R72bwMU/jf49QODWm/3AAAAACnyBg1qWkzgiwlMARlP"
        .. "AAAAACNVNvmU4mcMqQoM+GsBM9pSTfYJkP03ACoEjv0GANrvlv2e///4nv10/0f8k/2v/+8Nmf12AMUY3P0vAVoNb/f+pQv8egPi/hvyAAAAAPT7H/LyopPe0fXC/uhLaP6Z/18inw/jCDP3YObYBDH7ox0JuPwX"
        .. "pQJ8/Y8B3QK8/QX2MgM7/h/4IwOKWir4AAAAAH3yxw2OWpngkwlRAQxPAAAAAJBXrPiI4a8MwgsY+CUBG9xITZAMrP0vACcEq/0AANbvs/2e//v4u/12/0P8sP2u/+sNtP1sAMIY8/0dAVcNKvjspd38LwP9/gvy"
        .. "AAAAAOL7HPLzopPe5fXK/tpLaP6Z/2AinA/fCCr3cOfmBHf7hB0NuPEXbQK0/X8BoALv/fX17QJk/g/4SQKQWu34AAAAANXynQ6kWuzgnAlWAf1OAAAAAGBZhfez4LAM5Awj+NkAs95HTTwPzv0mACMEzf36/9Pv"
        .. "1f2d//f43f14/z/80/2t/+gN1f1gAL4YDv4HAVMN7fjbpbf93QIX/wXyAAAAAI77GPLzopTe+vXP/udLaP6Z/1oimA/dCB/3hOj5BNz7ZR0OuOoXLwLv/XgBXQIk/u/1ogKN/gj4bgGWWrL5AAAAADHzeA+lWj3h"
        .. "pglcAe1OAAAAAJdaEvYl4D4MCQ4v+IsA5eFFTeAR9v0dAB8E9f30/8/v/v2e//T4Bv57/zz8/P2s/+QN+/1SALsYLv7uAFANsvnOpZL+hwIv/wbyAAAAANv6FPL0opXeDvbR/htMaP6Z/1AilA/eCBT3mukSBW38"
        .. "Rx0PuOYX7AEr/noBFAJZ/vD1UgK2/gr4lQCZWnf6AAAAAJHzSxCLWoLhsAliAdtOAAAAADpbnvTZ30ELLA87+DoAk+U2TXEUIv4TABwEIv7u/8vvLP6f//D4NP6A/zj8Kf6s/+ENJ/5EALgYU/7TAEwNd/rCpWv/"
        .. "KwJG/wzyAAAAAPb5D/L0opbeIvbQ/mNMaP6Z/0MikA/lCA73seoxBRX9LB0PuOUXpAFo/oEBxwGP/vb1/QHe/hD4vv+aWj37AAAAAPnzDhFTWrfhugloAcVOAAAAAEhbWPPA378JTRBK+OP/pOkPTe0WVP4KABkE"
        .. "VP7o/8jvXv6i/+34Zv6G/zX8XP6t/94NV/42ALUYff63AEoNPfu3pUIAzAFd/xXyAAAAABT5C/L1opfeNPbP/qpMaP6Z/zEijw/tCA/3yetQBbr9FR0QuOgXWAGl/ooBdgHG/v/1pAEH/xn46P6XWgT8AAAAAG30"
        .. "vBH/WdjhxAluAatOAAAAALtaavLO39IHbhFe+IT/A+7RTE8Zif4BABcEiv7j/8bvlP6m/+v4m/6N/zP8kv6w/9wNi/4nALMYqf6ZAEcNBPyspRgBagFz/yDyAAAAAEP4B/L1opjeRvbO/ulMaP6Z/x4ikA/0CBr3"
        .. "5+xvBVj+AR0TuOsXCQHk/pUBIQH9/gr2SAEw/yT4Dv6QWtD8AAAAAPL0UhKQWebhzwlzAYpOAAAAAJNZ9/EB4KkFlBJ3+Bz/oPKCTIsbwP74/xUEwv7f/8TvzP6r/+n40v6W/zH8yv6z/9oNwf4ZALEY2f56AEUN"
        .. "0PygpfIBBQGK/yvyAAAAAH73A/L2opjeV/bO/iJNaP6Z/wsikg/3CCv3De6QBfD+8BwZuPAXuAAl/6EBywA2/xb26QBa/zD4Mf2FWqL9AAAAAIz10BIMWePh2wl4AWFOAAAAANFX8/FW4IMDwROX+KX+Z/cpTJgd"
        .. "+v7v/xME/P7b/8LvBv+w/+f4DP+g/y/8BP+3/9gN+v4KAK8YCv9bAEQNov2Upc8CngCj/zjyAAAAAMP2AfL3opneZ/bO/lZNaP6Z//shlA/1CED3Oe+yBYL/4xwjuPUXZQBn/64BcwBx/yP2iQCG/z34Uvx1Wnr+"
        .. "AAAAAED2NhN1WNDh5wl8AS5OAAAAAG9VD/LL4KEB8xS9+B/+SvzIS3EfNf/m/xIEOP/X/8LvQf+2/+f4R/+p/y/8P/+7/9gNNP/7/68YPP87AEMNev6Ipa4DNQC9/0byAAAAABX2//H5opned/bP/oVNaP6Z/+4h"
        .. "lg/uCFP3avDUBQ0A2RwzuPkXEgCt/7wBGgCv/zH2JwC0/0v4cvtiWlX/AAAAAAr3hhPRV67h9AmAAfJNAAAAAGlS5fFn4R4AKBbp+Iv9OgFeSw8hcv/d/xMEdf/S/8Lvfv+8/+f4g/+z/y/8fP+//9gNb//s/68Y"
        .. "cP8aAEMNVf99pY4Ey//a/1XyAAAAAHb1/vH7opnehfbQ/q5NaP6Z/+Uhlw/lCF/3nPHyBZMA0BxHuPwXwP/0/8sBwf/v/0D2xf/l/1r4kPpOWjAAAAAAAOn3wRMmV4PhAQqDAa5NAAAAAM5OYvEy4uf+XRcY+fD8"
        .. "IAboSmwir//T/xMEs//N/8LvvP/B/+f4wP+9/y/8uv/D/9gNq//c/68YpP/4/0QNMAB0pXAFYv/4/2TyAAAAAOf0//H+opjek/bR/tBNaP6Z/+EhlQ/dCGH3x/IMBhAByBxguPwXb/8+ANoBav8wAE/2ZP8XAGn4"
        .. "tPk4WgYBAAAAAN346hN6VlDhDwqFAV9NAAAAAMFK4PAg49b9ixhK+Uz85QpsSoUj7f/J/xQE8f/H/8Lv+//G/+j4///F/zD8+f/G/9kN5//L/7AY2P/V/0QNBQFupUwG+/4ZAHTyAAAAAGf0APICo5jeoPbT/u1N"
        .. "aP6Z/98hkg/WCGH35/MkBoIBvRx9uPUXIP+IAOoBFf9zAF/2Bf9LAHn44fghWtMBAAAAAOn5BRTTVRrhHQqGAQZNAAAAAF5GvvAO5OD8rBl/+Z77gQ/ySVokKwC9/xQEMADB/8PvOgDK/+j4PgDO/zH8OQDI/9oN"
        .. "JAC5/7EYDQCy/0UN0wFqpR8Hl/48AIXyAAAAAPLzA/IGo5feq/bU/gZOaP6Z/9khkQ/NCGf3+vQ7BuwBqxybuOYX1P7TAPsBw/63AHD2qf6BAIr4GvgJWpgCAAAAAOr6FxQzVebgKwqGAbBMAAAAAJ9Bz/DS5Bv8"
        .. "vhq2+ff6/xOGSfMkaQCy/xUEbwC6/8TveQDO/+n4fADW/zH8eADK/9sNYQCn/7IYQQCO/0YNmAJnpeYHN/5fAJjyAAAAAIXzBvIKo5XetPbV/h1OaP6Z/9Ahkg/DCG/3//VSBk4CjRy3uMoXjf4cAQ4Cdf75AIP2"
        .. "Uv62AJ34XvfuWVMDAAAAAJz7IxSZVLTgNwqKAXlMAAAAAF88VvBx5Zr7vxvm+Xb6eRgvSVolpQCm/xYErAC0/8XvtgDR/+r4uQDe/zL8tADM/9sNmwCW/7IYcwBr/0cNUwNlpaII3f2BAKzyAAAAACDzCvIOo5Te"
        .. "vPbW/jNOaP6Z/8Ihkw+7CHT39PZqBqgCZhzRuKMXS/5iASICLf45AZf2AP7pALH4sPbTWQIEAAAAAOb7KxQDVIbgQgqRAWxMAAAAAIU2j+4d5k77rBwN+in6Fx38SIMl3gCc/xcE5QCu/8bv7wDV/+v48gDl/zP8"
        .. "7gDO/9wN0gCG/7MYogBL/0gNAgRhpVAJiP2jAMHyAAAAAMPyDvISo5Pew/bW/kZOaP6Z/60hlA+2CHT31/eCBvkCNRznuHQXDv6mATcC6v13Aaz2tP0bAcb4EPa3WaUEAAAAAPT7LxRwU1zgTAqaAXVMAAAAABww"
        .. "T+v+5gX7hB0u+vn5EyIGSUUlFAGT/xgEHAGp/8fvJgHZ/+34KAHt/zX8JQHR/94NBwF3/7UY0AAt/0kNpQRepfAJN/3GANfyAAAAAHHyEfIWo5LeyfbX/ldOaP6Z/4khnw+yCHL3qviXBkED9Rv5uD8X0/3oAUwC"
        .. "qv2zAcL2a/1MAdz4ffWcWT4FAAAAAPT7MRTiUjjgVgqjAYRMAAAAAFYpDOf+54z6TR5L+tH5rCdtSVskSQGK/xkEUQGk/8nvWwHd/+74XQH1/zb8WgHU/98NOwFp/7YY/QAP/0oNPgVdpYMK6fzoAO3yAAAAACny"
        .. "E/Iao5HezvbX/mROaP6Z/1UhuA+sCG33cPmpBoMDphsHuQUXnf0oAmICbf3vAdf2Jf19AfL48/SCWcwFAAAAAPT7LxRZUhngXwqsAZFMAAAAAIMiLuLk6PX5CB9l+q35HS5JSnUiewGC/xoEhAGg/8nvjwHh/+74"
        .. "kAH8/zb8jgHW/98NbQFc/7YYKAHz/ksNzAVdpQ0LovwJAQLzAAAAAOjxFPIeo5De0/bY/m9OaP6Z/yAh2A+oCGD3KPq4BsEDVRsSucsWav1lAncCNv0nAu325fyrAQf5cfRrWU8GAAAAAPT7KxTWUf/faAq0AZ1M"
        .. "AAAAAAscVtx+6av5tx98+o35jzWiSzQfqgF6/xsEswGc/8rvvgHl/+/4vwEEADf8vQHZ/+ANmgFP/7cYTwHZ/ksNTwZepY8LYvwnARXzAAAAAK3xFvIho5De1/bY/npOaP6Z//Yg8w+nCEv30PrHBvsDEBscuZYW"
        .. "Pv2cAooCBf1aAv/2rfzVARn5+vNTWcYGAAAAAPT7JBRgUerfcAq7AadMAAAAAGwWxdTF6TT6ViCT+nL50z1STVca0gF0/xwE3AGZ/8vv5gHp//D45wEKADj85gHc/+ENwgFF/7gYcgHD/kwNxgZfpQYMLvxDASXz"
        .. "AAAAAHbxGvIjo4/e2vbY/oNOaP6Z/90gARCkCDT3ZPvVBjAE2xoluWYWG/3LApkC3fyGAg/3fvz6ASn5kfM9WS4HAAAAAPT7HBQAUdnfdwrCAbFMAAAAABoSxsvU6an74SCq+lr58kXoTjwU8wFw/x0E/AGY/8zv"
        .. "BwLt//H4BwIQADn8BgLf/+IN4QE+/7kYjQGy/k0NLgdgpW8MBPxaATHzAAAAAEfxHvIlo43e3PbY/oxOaP6Z/9EgAhCdCCL34fviBl0EtBotuTkW//zzAqYCv/yqAhz3WvwZAjb5OfMpWYUHAAAAAPT7FRTAUMzf"
        .. "fQrHAbhMAAAAAEsPMsPT6YD9VSG++kX5f0zzTzUOCwJt/x4EFQKX/87vHwLw//P4HgIVADv8HgLh/+MN+QE4/7oYogGm/k8NhQdfpccM5vttATrzAAAAACLxJPImo4ze3vbY/pNOaP6Z/9Ig9w+SCBP3RfzuBoAE"
        .. "mhozuQ0W7fwRA68CqfzHAiX3QPwyAj/59PIYWcsHAAAAAPT7ERSdUMPfgQrLAb9MAAAAANANC73Z6f/+siHP+jT5mFBnUM4JGgJr/yAEJAKW/9DvLgLy//X4LgIYAD38LgLj/+UNCAI1/7wYsAGe/lENywdfpQwN"
        .. "0vt8AUDzAAAAAAfxK/Imo4re3/bY/phOaP6Z/90g4A+GCAX3kfz1BpkEiRo1ueMV4fwnA7QCm/zcAir3L/xEAkT5v/IMWQIIAAAAAPT7DhSQUL/fhQrPAcNMAAAAADwNB7ro6c7/+CHa+ib5XFKHULQHIwJr/yME"
        .. "LQKW/9LvNwLz//f4NwIaAD/8NwLk/+cNEQIz/74YuAGa/lMNAghfpUENxPuIAUPzAAAAAPjwMfIlo4ne4PbY/ppOaP6Z/+4gvw98CPT2yfz5BqcEgRo3ub0V2vw4A7cCk/zsAi33JfxSAkf5mfIFWSsIAAAAAPT7"
        .. "DhSSUL/fiArRAcdMAAAAACkNkbn56QQALSLh+hr5fVKIUH8HKAJq/yUEMgKW/9XvPAL0//r4PAIbAEL8PALk/+oNFgIy/8EYvAGX/lYNKwhhpWcNu/uTAUTzAAAAAPHwOPIko4fe4fbZ/plOaP6Z/wAhmA9zCOH2"
        .. "8vz5Bq4Efxo5uZsV1vxFA7gCjvz5Ai/3HfxfAkn5f/IBWUoIAAAAAPT7EBSbUMDfigrTAcpMAAAAAFYNl7oF6uj/UyLi+hH5uFF8UFIILAJo/ygENgKU/9jvQALz//34PwIaAEX8PwLj/+0NGQIw/8MYvgGU/lgN"
        .. "SghkpYENtPudAUXzAAAAAPHwP/Iko4Xe4vbZ/pdOaP6Z/xAhbw9rCND2Df32Bq8Efxo8uXwV1PxSA7kCi/wFAy/3GPxqAkn5bfIAWV8IAAAAAPT7EhSoUMTfjArVActMAAAAAJwNH7wK6rn/bCLg+gr5pVByUG0J"
        .. "LwJm/ysEOQKS/9rvQwLx///4QwIZAEf8QwLi/+8NHAIu/8YYwAGR/lsNXwhopZMNr/umAUXzAAAAAPbwRvIko4Pe4/ba/pROaP6Z/xohSQ9jCML2HP3xBqwEgBpAuWAV1PxcA7kCivwPAzD3Fvx0Akr5Y/ICWWwI"
        .. "AAAAAPT7FBS1UMrfjgrWAcxMAAAAAN4Ne70M6pr/eyLc+gb5qk90UFoKMQJj/ywEOwKQ/9zvRgLv/wH5RgIXAEn8RQLf//ENHgIr/8gYwQGN/l0NbAhspZ0NrvuuAUXzAAAAAP3wS/Ijo4Le5Pbb/pFOaP6Z/yAh"
        .. "Kw9ZCLj2If3sBqcEgBpCuUYV1vxjA7kCjPwXAzD3Fvx8Akr5YfIFWXEIAAAAAPT7FxS+UNLfjwrXAcxMAAAAAA0OXr4W6o7/gSLX+gT58U6LUPQKMQJh/y4EPAKN/97vRwLt/wP5RwIVAEv8RgLd//MNHgIo/8kY"
        .. "wAGL/l4NcQhwpZ8NsPu0AUXzAAAAAAXxUPIjo4He5fbb/o9OaP6Z/yEhGA9QCLH2Hf3oBqEEgBpDuTAV2vxoA7kCj/wcAzD3GfyBAkn5ZPIIWXAIAAAAAPT7GhTEUNrfjwrXAcxMAAAAACcO0r4s6ob/fiLR+gT5"
        .. "ek6yUEULMAJf/y8EOwKL/9/vRgLr/wT5RgITAEz8RQLb//QNHAIm/8oYvgGK/mANcAhypZwNtPu3AUXzAAAAAA3xVPIio4De5fbb/oxOaP6Z/x0hDw9GCKz2Ef3kBpsEfhpCuR0V4PxqA7kClPweAy/3HvyEAkn5"
        .. "a/IMWWcIAAAAAPT7HRTHUOPfjgrXActMAAAAADMOE79P6nP/cyLN+gf5J07iUHILLgJd/zAEOQKJ/+DvRALp/wX5RQIRAE38RALZ//UNGgIl/8sYvAGJ/mENZwh0pZUNufu6AUTzAAAAABXxVvIio3/e5fbb/opO"
        .. "aP6Z/xUhEg88CKr2//zgBpUEfBpAuQ0V5vxpA7gCmvweAy/3I/yFAkn5ePIQWVoIAAAAAPT7IBTJUOzfjgrWAcpMAAAAADwOVL946k//YiLJ+gv53U0RUZwLKwJc/zEENgKI/+DvQgLn/wX5QgIPAE38QQLY//YN"
        .. "FwIk/8wYuQGK/mENWgh1pYgNwPu7AUPzAAAAAB3xWPIho3/e5Pbb/olOaP6Z/wshGw8yCKr25/zeBo8EeBo8uQIV7PxoA7gCofwdAy73KvyFAkj5h/ITWUgIAAAAAPT7IxTKUPXfjArVAclMAAAAAEgOr7+f6h7/"
        .. "TSLG+hH5jk08UdULJwJc/zIEMwKI/+HvPwLm/wb5PwINAE78PgLX//YNFAIk/80YtgGL/mINSAh1pXkNx/u8AULzAAAAACTxWPIgo3/e5Pbb/ohOaP6Z/wAhKg8oCKr2zPzcBokEdRo4ufsU8vxlA7YCp/wbAy33"
        .. "MfyEAkf5mPIXWTQIAAAAAPT7JhTLUP3fiwrUAcdMAAAAAFgOIsC96u3+NCLD+hf5Nk1gUR4MJAJc/zIELwKH/+LvPALl/wf5PAIMAE/8OwLW//cNEQIl/80YswGM/mMNNAh0pWgNzvu7AUHzAAAAACzxWPIfo3/e"
        .. "4/bb/odOaP6Z//YgOg8dCKz2r/zaBoMEcRo0ufcU+fxiA7UCrvwYAyv3OPyDAkX5q/IbWR4IAAAAAPT7KBTMUAXgiQrSAcVMAAAAAGwOo8DS6sP+GSLA+h752Ex9UXMMIQJc/zMELAKH/+LvOQLl/wf5OQIMAE/8"
        .. "OALV//gNDQIl/84YsAGN/mMNHghzpVUN1fu7AT/zAAAAADPxV/Ifo3/e4/bb/odOaP6Z/+wgSw8TCK32kfzZBn0EbhovufUU//xeA7MCtPwVAyn3P/yBAkP5v/IfWQcIAAAAAPT7KhTNUAvgiArRAcNMAAAAAIIO"
        .. "KcHf6qD+/SG9+ib5d0yWUc8MHgJc/zQEKQKH/+PvNgLk/wj5NgILAFD8NQLV//gNCgIm/88YrQGP/mQNBwhypUEN"
}

return K
