-- Vice Knight 1.1.0 by Christfitness
-- Batman's moves: the animation files and the table that says which one is used when.
-- batman_grapple_glide.luau reads this file. It has to be in the folder scripts\lib.
--
-- The motion of the throw on the ground was recorded from a real person: "The data used in this project was obtained from
-- mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217." It may be copied, changed and passed on.
-- Everything else is made by hand. Nothing in here comes from a Batman game.

local M = {}

-- ===== which move is used when =====
-- into: seconds from what he was doing into the move. back, out: when the way back starts, and how long it takes.
-- "live" means: not a fixed animation. It is worked out every frame from how he really moves, and that is better there.
M.map = {
    walk_cape   = "live",      -- the cape while he stands, walks and runs
    glide       = "live",      -- speed, turns, wings
    dive        = "live",      -- the way he falls, and how he comes round onto his feet
    throw_stand = { clip = "throw_stand", into = 0.09, back = 0.50, out = 0.32 },      -- the whole body, both feet stay where they are
    throw_move  = { clip = "throw_move", into = 0.09, back = 0.46, out = 0.34 },       -- hips and legs go on walking
    throw_air   = { clip = "throw_air", into = 0.08, back = 0.36, out = 0.42 },        -- the right arm only, past his head
    -- the grapple. from: where the move starts when he is in the air (there is no time to reach down to his hip)
    -- turn: from here on the arm is turned to where the hook really goes. The shot itself is the mark in the move
    grapple_fire = { clip = "grapple_fire", into = 0.08, from = 0.09, turn = 0.11, back = 0.36, out = 0.14 },
    grapple_fold = { clip = "grapple_fold", into = 0.08, back = 0.12, out = 0.28 },     -- the line lets go: the arm folds in front of him
}

-- ===== how he stands when nothing happens =====
M.idle = {
    skel_head = { -0.02222, -0.00071, -0.08109, 0.99646 },
    skel_l_calf = { 0.00082, -0.00003, -0.01907, 0.99982 },
    skel_l_clavicle = { -0.11112, -0.73010, -0.26401, 0.62041 },
    skel_l_finger00 = { 0.00445, -0.22523, 0.17230, 0.95894 },
    skel_l_finger01 = { -0.00171, -0.00018, -0.13151, 0.99131 },
    skel_l_finger02 = { -0.01361, -0.01267, -0.12122, 0.99245 },
    skel_l_finger10 = { -0.56427, -0.14784, 0.01391, 0.81213 },
    skel_l_finger11 = { -0.11158, 0.15846, -0.17592, 0.96514 },
    skel_l_finger12 = { 0.00001, -0.00001, -0.22346, 0.97471 },
    skel_l_finger13 = { 0.00001, -0.00000, -0.09395, 0.99558 },
    skel_l_finger20 = { -0.67205, -0.08394, -0.06167, 0.73315 },
    skel_l_finger21 = { -0.00163, 0.09313, -0.20326, 0.97468 },
    skel_l_finger22 = { 0.00001, -0.00002, -0.28370, 0.95891 },
    skel_l_finger23 = { 0.00001, -0.00001, -0.22919, 0.97338 },
    skel_l_finger30 = { -0.75209, -0.02915, -0.13871, 0.64364 },
    skel_l_finger31 = { 0.02120, 0.10059, -0.19971, 0.97445 },
    skel_l_finger32 = { -0.01750, -0.01061, -0.30732, 0.95139 },
    skel_l_finger33 = { -0.01704, -0.01239, -0.24724, 0.96873 },
    skel_l_finger40 = { -0.82695, 0.04129, -0.18572, 0.52911 },
    skel_l_finger41 = { 0.09187, 0.09276, -0.20790, 0.96940 },
    skel_l_finger42 = { -0.00000, 0.00058, -0.27986, 0.96004 },
    skel_l_finger43 = { -0.00805, -0.00327, -0.22633, 0.97401 },
    skel_l_foot = { -0.01313, -0.05221, 0.58329, 0.81048 },
    skel_l_forearm = { -0.01659, -0.00421, 0.24353, 0.96974 },
    skel_l_hand = { 0.07834, 0.05138, -0.06704, 0.99334 },
    skel_l_thigh = { -0.21851, 0.05138, -0.05916, 0.97268 },
    skel_l_upperarm = { 0.23004, -0.53370, 0.23641, 0.77869 },
    skel_neck0 = { -0.02406, -0.04373, 0.01934, 0.99857 },
    skel_neck1 = { -0.02502, -0.02921, -0.02760, 0.99888 },
    skel_neck2 = { -0.02387, -0.02063, -0.01652, 0.99937 },
    skel_pelvis = { 0.00000, 0.70710, 0.00000, 0.70711 },
    skel_r_calf = { 0.00091, -0.00008, -0.04730, 0.99888 },
    skel_r_clavicle = { 0.10686, 0.72453, -0.26445, 0.62746 },
    skel_r_finger00 = { -0.01117, 0.22284, 0.17542, 0.95888 },
    skel_r_finger01 = { 0.00273, 0.00037, -0.13224, 0.99121 },
    skel_r_finger02 = { 0.01306, 0.01292, -0.11973, 0.99264 },
    skel_r_finger10 = { 0.56083, 0.14615, 0.01655, 0.81476 },
    skel_r_finger11 = { 0.10571, -0.15957, -0.16365, 0.96777 },
    skel_r_finger12 = { -0.00001, 0.00001, -0.22968, 0.97327 },
    skel_r_finger13 = { -0.00001, 0.00000, -0.11773, 0.99305 },
    skel_r_finger20 = { 0.67048, 0.08319, -0.05938, 0.73485 },
    skel_r_finger21 = { 0.00344, -0.08836, -0.19981, 0.97584 },
    skel_r_finger22 = { -0.00001, 0.00002, -0.29348, 0.95597 },
    skel_r_finger23 = { -0.00001, 0.00001, -0.24471, 0.96960 },
    skel_r_finger30 = { 0.75215, 0.02909, -0.13718, 0.64390 },
    skel_r_finger31 = { -0.01307, -0.08351, -0.18402, 0.97928 },
    skel_r_finger32 = { 0.01793, 0.01007, -0.32276, 0.94626 },
    skel_r_finger33 = { 0.01649, 0.01181, -0.27560, 0.96106 },
    skel_r_finger40 = { 0.82708, -0.04057, -0.18416, 0.52950 },
    skel_r_finger41 = { -0.05147, -0.03207, -0.17870, 0.98203 },
    skel_r_finger42 = { -0.00006, -0.00027, -0.28203, 0.95941 },
    skel_r_finger43 = { 0.00676, 0.00276, -0.28716, 0.95785 },
    skel_r_foot = { 0.02909, 0.04378, 0.59897, 0.79904 },
    skel_r_forearm = { -0.01329, -0.00279, 0.21151, 0.97728 },
    skel_r_hand = { 0.04700, -0.04161, -0.13036, 0.98948 },
    skel_r_thigh = { 0.20774, -0.06536, -0.05481, 0.97446 },
    skel_r_upperarm = { -0.28491, 0.49866, 0.34686, 0.74152 },
    skel_spine0 = { 0.00523, -0.01209, 0.04708, 0.99880 },
    skel_spine1 = { 0.00250, -0.00744, -0.08279, 0.99654 },
    skel_spine2 = { 0.00316, -0.00571, -0.02418, 0.99969 },
    skel_spine3 = { 0.00350, -0.00409, -0.01757, 0.99983 },
    skel_spine4 = { 0.00418, -0.00210, 0.10713, 0.99423 },
    skel_spine5 = { 0.00436, -0.00030, 0.18882, 0.98200 },
    skel_spine6 = { 0.00046, 0.00072, 0.12307, 0.99240 },
    skel_spine_root = { -0.00000, -0.70710, -0.00000, 0.70711 },
}

-- ===== the moves themselves =====
-- One turn for each bone and frame, seen from the bone before it: x, y, z as whole numbers of 16 bits (32767 = 1), w is what
-- is missing to length 1. Written as text (base64), so that it can be in a script file.
M.clips = {
    throw_stand = {
        fps = 60, frames = 50, marks = { hold = 0.05, release = 0.205, again = 0.42, back = 0.5 },      -- CMU 79_92
        bones = { "skel_head", "skel_l_calf", "skel_l_clavicle", "skel_l_foot", "skel_l_forearm", "skel_l_hand", "skel_l_thigh", "skel_l_upperarm", "skel_neck0", "skel_neck1", "skel_neck2", "skel_pelvis", "skel_r_calf", "skel_r_clavicle", "skel_r_foot", "skel_r_forearm", "skel_r_hand", "skel_r_thigh", "skel_r_upperarm", "skel_spine0", "skel_spine1", "skel_spine2", "skel_spine3", "skel_spine4", "skel_spine5", "skel_spine6", "skel_spine_root" },
        data = "U/TKAtbsAAAAABHqdfNVpJ3ecPaD/mVQ9P68/7s79AHoBPkHZwppCyoJSxrQubEMsfaVBy78DPa3BrfwFfX/BM3ypepLVAwSAAAAAPT74A+4Uj/fBAtOAqxNAAAAAG9IsREd9tDZly3//yn1sBm4PUIQUQSg/8gG"
            .. "VQT3/3byRwSuAJ77OQT4AOb+TASQAIgQQQQv/1QbywPo/fQPCxLUo1sVs/MUAybtAAAAAE/qf/MKpIHeffaM/jxQ1P60/5Y4WwHGBeEFcwsPC+MIURvCuf8NQfYdCH38kPUzBwfxh/RmBRzzE+paVPwSAAAAAPT7"
            .. "SRF4VObfIAtmArlNAAAAAJtG6RRf77TXkC6q/8b0vh30RK8NnwR6/80GpgTX/3zynAScAKP7jwTsAOv+oAR8AI0QiwQC/1gbAwSm/fkP/BI0pO0V/vJnA0ftAAAAAHbqfPPGo3behvaU/hFQwP6v/9U2uQAmBr4E"
            .. "9gy6CskIyhtEuZUOwvW3CJz8BPXBByfx5fPbBTzzKOlJVDIUAAAAAPT7xBIoVtfgRAuFAspNAAAAAJRE+hYi6grV7y9s/2H0iSHGTOoK+wRV/+wGBAW6/5vy/gSPAML78QTmAAr/AgVsAKsQ4wTU/nYbSARf/RcQ"
            .. "MhSgpNgWffK1A/vsAAAAAJLqWPOIo3/ejvac/tlPt/6t/4o2Qf/tBqQDGw9WCgAJlBs9uLUOcPU0CU38p/Q3CNvwdvNABu/yrucWVLYVAAAAAPT7/hNiVynicgusAt5NAAAAANpDZRkO6oTT3jFA/xf0WSJiVP8I"
            .. "cgUn/zsHfwWV/+ryfQV+ABL8cQXeAFr/gAVYAPkQVQWZ/sIbogQE/WUQthUspVIYifLRAxHsAAAAAL3qMPNso6LelPan/oNPyv6x/7Y5vPsfCIYDvRHMCdUJvxqmtnMNh/VJCWH7vPRNCPDvh/NaBgTyfeXHUzQX"
            .. "AAAAAPT7rBTxV2vjpgvYAu1NAAAAACRGQh798KjTSTQl/0709Bx0WbILCAbp/skHGQZj/3jzHgZnAKD8EwbRAOj/IAY8AIUR4wVN/kscEgWP/PEQMxfgpYMa9/KjA6/qAAAAAA7rD/Nuo8jek/az/gZP5/65/30+"
            .. "SfhSCP4DfRQjCY8LGRpPtRIM1vXvCPz5E/X7B4zu6/MXBqDwl+JgUy0YAAAAAPT73BT8V9/j1Qv+Au9NAAAAAL9KYiUXAQrU5DYz/271ThH3WMIWpQaj/oQIuwYq/zX0xwZJAF39vga/AKUAyAYZAD8SeAb3/QEd"
            .. "hQUQ/KsRLRiopmkdfvMpA1PpAAAAAJHrAPNzo9bekPbA/nhO8P67/2BB9/YABz8DYRZ/CL4NOhr4tAEMG/ZHCJ34ZvVaBy/tV/SGBUPv1t8MUyUYAAAAAPT7xBRmVzfj7QsPA+FNAAAAAOlQNC+zFR/Vzzhe/1P3"
            .. "3wGjTyMpHwdm/j0JOQf2/u/0TAcrABf+RQeqAF8BTAf4//YS6wau/bUd3AWm+2ISJRhMpyog6/PLAmboAAAAAN7rBfN/o9Lej/bG/jJO8P67/5JCb/Y9BcsBUxZACGwPeRpmtUsMVPbDB673q/XcBkHssPQUBVTu"
            .. "pN78UvwWAAAAAPT7hBTsVePh3Qv+AslNAAAAAJxYEjrBIujX+Dih/x35dvNFPtY6Wwcz/sYJegfI/nj1kwcIAKD+jgeMAOgBkgfT/3wTIgd1/Tke/wVf++kS/BZep1whCPQqA+/nAAAAAGXrCvOUo87eh/a8/oBO"
            .. "7/67/+pCjfUsBJMAPxTKCC8QRBoMtlIMl/YMCDX36PUqB8rr3/RrBd3tld8LUwwVAAAAAPT7IRQRVJLgogvMArJNAAAAAIVg2UA8J9PaKDcyABX6mev7LS1DRwf6/QkKageN/rv1jQfM/+T+jAdQACsCiweX/78T"
            .. "CAc+/Xse1QUz+ywTDBWZpmsgsfNyBPDnAAAAACXqEPObo8Lea/ac/lxP5f64/5RBOfXyAxb/rxA6CtwPBBq7tqEM2PZZCTT3CvZ8CMrryfS/Bt3tfuIEU88SAAAAAPT7bxN+UoXfSQuDAqFNAAAAAE5mjEKQKX/d"
            .. "wjMkAej5oexUJrJA3wa9/QcKBwdI/rn1Nwd3/+L+PAf2/ykCMwdF/74TmwYM/XoeXQUl+yoTzxIUpYIdWfP1BXboAAAAAMLoM/Olo6LeOfZs/npQz/6z/ww/X/U2BDX9BwxODAMONxrOt1INMPfcCrn3P/YGClDs"
            .. "vfRLCGPuMefsUqEQAAAAAPT7VBJHUcHe4gowApNNAAAAADdmD0KUKgnfGy8pAnb4YPegJq42TAaJ/ckJeQYJ/nr1tQYi/6P+wAaX/+oBrgbz/oETAwbn/D4ewgQy++0SoRAvo88YyvOkBjrpAAAAACLodfPho33e"
            .. "BPZB/ltRxP6w//c9efTPBMb79AYlDv8KqBpaub4N4vdJC4D45vaCChXtTvXhCCjvnewBU5UOAAAAAPT7gxGRUFvegwrjAX5NAAAAAP5aoj5bJwbcBSquAn72zgqNKz0ruAVt/VQJ5wXi/QT1LAbj/i3+OwZP/3UB"
            .. "Iwa4/g0TbQXb/M4dLwRU+3oSlQ6ioWMTzvRaBsTpAAAAAJfotfOdpG3e7vUw/qZR3P62/99AbPBlBUf7vwK5DlwIghpEu2gNrPiVChD5v/fhCaHtP/ZmCLXvu/CBU7cMAAAAAPT7wxFCUDTeRgqvAV5NAAAAAIJD"
            .. "+jR+HNzU/SVSAmL1SCcXNG8iNAV3/cEIYwXh/XD0qgXM/pn9uwUw/+EAoQWl/nwS6wTy/D8duwOT++gRtwwNoUUPs/W+BfDpAAAAAILp0PP3pX7eAfY9/nVRGv/G/+NHBuk7Bf/7jgAHDmgH2RhTvVcMN/mlCUD5"
            .. "X/j+CM7tAfegB+LvNfJJVFgLAAAAAPT7ExICUAneNQqeAT1NAAAAAO4vDCjxC13OJyRoAbT1LD9POPUatQSk/S8I4AQE/t3zIwXZ/gb9NAUz/04AGwW1/usRcQQs/bEcWAPv+1cRWAtYocsNi/YiBQLqAAAAADTq"
            .. "pfNDp57eJvZU/iJRUP/T/2FNveOIBIj9NQDxDNkHzRW5vtoLtvm7CFX58/ggCOHtt/feBvbvtPHyVKsKAAAAAPT7JhHWT7ndPwqjAShNAAAAAAsu9CKRAanLJCSWAL72TUHFMg4YDATm/aQHMwQ5/lHzbwTw/nr8"
            .. "fwQ+/8L/ZwTR/mIRzwN//Ssc2QJw/M4QqwruoUwOlveIBEfqAAAAAKfqWPP5p67eQPZk/udQYP/X/1pOcOMlBAv/MAA0DDwImBJOv1sMY/q8B535tvkyByfun/gTBjzwL/FaVVUKAAAAAPT79A/ET2ndSAqqARxN"
            .. "AAAAAEYzbCaDAJXLVCQPAHX3jzlZKvcYQQMt/iIHYwNw/s7ymQME//f7qANE/z//kgPr/uEQDAPa/awbPAIE/U0QVQpYotEOrvgPBK7qAAAAADzrEfN3qKzeSPZr/sNQYP/X/6ZNJOVKBEAAL//UC5IH7g+1v3YN"
            .. "K/vVBgj6kvpfBo/um/lmBaTw9fG/VcoJAAAAAPT7ng+7T0XdRAqkAQ1NAAAAAM01xyfSAILLdyOO/3v3szhyJ5MZoQJu/r0GvwKk/mry7wIc/5L7/QJQ/9v+6AII/34QdQIr/ksbxAF//eoPygmGogsOl/m0AwHr"
            .. "AAAAACrssfL+qKneSPZv/plQYP/Y/99M2ubhBFgBJP14CyUGoA0LwI0P1fseBl/6TPu4BePubfrgBPnwvPNHVsUIAAAAAPT7tA+8TzndNAqVAfVMAAAAAAk20SSe/6nKmCHg/kT3iTygJzoZVQKk/oIGbgLU/i7y"
            .. "lwI+/1f7owJs/5/+kgIs/0MQLgJp/hEblAHQ/a8PxQiqokQMTPpYA0HrAAAAACXtQvJwqafeRvZz/mhQYf/Y/xpMTuixBYYC7PoOC+sEmAsvwBsSUPx9BaH61vsiBSTvDftiBDrxevXPVnUHAAAAAPT7jg/FTxzd"
            .. "IQqDAdVMAAAAAEI1lyLS/iLKkR83/lX3Uj9MJgkZLwLT/lcGRQIA/wPyaAJj/yz7cQKO/3T+YwJT/xgQDgKc/ucahgEK/oQPdQfUooYK9vr8AoPrAAAAANXt7fG9qaHeQfZ1/kZQYf/Y/5ZLYumcBqYDLvnHCjIE"
            .. "9Qk3wB4UwvzgBOX6VPyQBGbvovvnA33xuvYlV0wGAAAAAPT7Iw/XT/XcDwpyAblMAAAAACw1myI4/ynK9h3Q/ZH3lT+5I9gY/QEB/y0GDwIq/9nxKwKE/wH7MgKq/0n+KAJ1/+4P4AHP/r4aagFJ/loPTAbtokYJ"
            .. "qfufAsTrAAAAAEbut/HmqZ3eN/Zz/jVQYf/Y/2RL4umkB2IE8/e4Co8DvwgnwFcVOv0/BCj72/z6A6jvQPxpA7/xvfdMV48FAAAAAPT7uw7oT9rcAQpmAadMAAAAADo2WSM5AIHKyByg/ZD3HT/mITcYsAE1/w0G"
            .. "vwFX/7rx1AGj/+L62gHD/yr+0gGX/9APmQEK/58aOQGX/jsPjwXtokMIV/xCAgTsAAAAAJDulPH1qZzeJ/Zt/jJQYf/Y/2JL2umUCJcEEvfiCsQCIQgIwBsWrv2fA2n7Xf1mA+jv2PzsAv/xufhNVzwFAAAAAPT7"
            .. "ZA70T8zc9gldAaFMAAAAAIY38iMRAd3K3xuW/TD38D4MITMXWwFt//4FZQGI/6rxdAHF/9L6dwHe/xr+cgG7/8APSgFK/5AaAQHt/iwPPAXUokcH7PzvAT7sAAAAAObuevHyqZ7eGfZp/ilQYf/Y/2JLmelCCX0E"
            .. "TPYBC/QBSQjuv9kWEf4UA6X7zP3lAiPwW/1/Ajryo/lSV/4EAAAAAPT7BQ7/T8Lc7glVAZxMAAAAAIE4WiSBAR/LEBuF/cv2yT6XIMIVEQGd//MFGAGz/5/xIQHi/8f6IwH2/w/+IAHa/7UPBgGB/4Ya0gA3/yEP"
            .. "/gTEol0GbP2tAWvsAAAAAH/vYvHgqaXeFPZs/gJQYf/Y/1lLWumgCVgEcPXSCjcBEwnNv6AXZ/6iAtP7LP56AlDwy/0lAmjybfqBV5IEAAAAAPT7oQ0JULrc6AlQAZFMAAAAABA5cSSPAVzLPRo7/a32mj5YIBoU"
            .. "2QC9/+kF3gDP/5Xx4wD0/7364wADAAX+4gDu/6sP0QCn/3warABr/xcPkgTdopMF1v16AZfsAAAAACHwTvG3qbLeEfZv/tVPYf/Y/1JLYul2CVgEnPSVCosARgqMvzkYsf5FAgD8fv4kAn3wKf7eAZTyIvu1VyAE"
            .. "AAAAAPT7OA0QULjc5AlMAYVMAAAAAH45SCRjAYzLdRnp/KP2Nj5qIDgSrgDV/94FsQDj/4rxswABALL6swANAPr9swD8/6APqQDE/3EajgCS/wwPIAT/ot4EJ/5PAcnsAAAAAJ7wPvF2qcXeDPZx/rVPYf/Y/1BL"
            .. "9OnWCJYE6vNxCv7/wAshv4oY5/77ATL8uv7gAa/wcP6kAcfyvvvWV8EDAAAAAPT7ywwUULzc4AlHAXtMAAAAAPw5KCRSAZzLyhi0/JX2lD3kIAoQkADq/84FkQD1/3rxkQANAKL6kAAXAOv9kQAJAJEPjQDb/2Ia"
            .. "egCx//0OwQMTo0IEY/4oAfXsAAAAAMfwMfEhqdveAvZu/rBPYf/Y/0tL/uoaCA4FV/N9Cr7/Sg2OvpAYDf++AV/85f6mAdvwpP5yAfPyN/zVV2IDAAAAAPT7YgwYUMbc2AlAAXJMAAAAAIY6JSRgAZTLNxi0/Jj2"
            .. "2zyvIbkNfAABALwFewALAGjxeAAfAJD6dQAnANj9eQAbAH8PewD0/1AacQDP/+sOYgMJo8kDkP4FARXtAAAAANDwKPHFqPHe+fVq/rVPYf/Y/zRLJuyfB6cF7/KZCpn/xA7xvWoYJv+KAX/8A/91Afvwyv5HARPz"
            .. "kfzJVx8DAAAAAPT7+wsdUNLc0Qk6AWxMAAAAAAk7SiSIAaPLyxfG/JT2KDycIl8LbAAYALAFagAhAFzxYwAyAIT6YAA4AMz9ZQAvAHMPbgANAEQabQDq/94OHwP3om8DsP7mACjtAAAAACzxIvFtqAXf+vVu/phP"
            .. "Yf/Y//5KGu2tBzoGuvJyCjv/MhBkvToYNv9hAZP8F/9NAQ7x4/4iASbzzPzlVxQDAAAAAPT7ogslUNzc0gk7AWpMAAAAABA7jSTPAdTLmxeW/H32qjtxI0oJXQAmAK4FWgAtAFrxUQA7AIH6TQBAAMr9UwA5AHAP"
            .. "YAAcAEIaZAD9/9wOFAMQozQDyP7JADTtAAAAAIrxIfEZqBbf/vVy/ndPYf/Y/7lKn+0MCIoGmvJACub+jBHmvPwXPv88AZ78Iv8qARrx9P4BATLz8vwGWBQDAAAAAPT7XAsvUOTc1gk+AWlMAAAAAJ86tyTtAf7L"
            .. "gRdg/Gr2VDstJIwHUQAxAK4FTAA3AFrxQgBDAIL6PgBHAMr9RABBAHEPVQApAEMaXgAMAN0OFAMuow4D2P6vADntAAAAALvxJvHLpyTf//V0/mdPYf/Y/3lK0+1TCJ0GefIrCrj+zRJ4vKkXQf8eAaT8KP8MAR/x"
            .. "AP/lADfzEv0VWAcDAAAAAPT7GAs9UPDc1gk+AWhMAAAAAGU6viTOAQXMYhdI/GT26ToRJbgFSgA+AK0FRQBEAFnxOQBOAIH6MwBSAMn9OwBNAHAPUAA2AEEaXQAbANsOBwM6o+4C5P6eADztAAAAAOzxMvGDpy/f"
            .. "//V2/ldPYf/Y/0ZK9u1qCKYGVvIXCov+CRQdvEMXRf8JAab8Lv/3ACLxCP/SADrzMf0jWPgCAAAAAPT70wpSUP/c1wk+AWZMAAAAAIo6pySqAeTLQhcx/F72WjotJqwDRwBJAKwFQQBOAFjxNABYAID6LQBbAMj9"
            .. "NgBXAG8PTgBBAEEaXwAmANsO+AJGo88C7/6SADztAAAAACHyRfE9pzjf//V4/kZPYf/Y/yRKDe5mCK8GLfIBClz+OhXIu70WSf/6AKf8NP/pACLxEP/EADrzVv0yWOQCAAAAAPT7lApuUA/d1wk+AWRMAAAAAMo6"
            .. "hCSVAb/LGxcY/Fv2tDldJ5sBRwBSAK0FQQBXAFnxMgBhAID6KwBkAMn9NABfAG8PTwBKAEEaYwAuANsO5AJTo6oC+v6HADrtAAAAAGDyXvH1pj/fAPZ6/jFPYf/Y/w5KG+5ZCKcG+fHkCSr+UhZsuw4WTv/rAKX8"
            .. "Of/aACDxGf+3ADjzff1FWMcCAAAAAPT7WgqSUB/d1wk+AWBMAAAAAAU7eySNAb/L7Rb7+1/26jiFKKb/SQBZAK4FQQBfAFvxMQBoAIL6KgBrAMv9NABnAHEPUQBRAEMaZwA0AN0OxwJjo4MCAf97ADrtAAAAAKDy"
            .. "evGppkXfAfZ9/htPYf/Y//VJLe5RCIwGyPHDCQD+VxcEu0AVUP/eAKX8PP/NACDxHf+qADjzn/1aWKYCAAAAAPT7IArBUCzd1wk+AVxMAAAAADk7jiSJAdrLwRbb+2r23zeYKcv9SwBfAK8FRABkAFvxMgBuAIP6"
            .. "KwBxAMv9NQBtAHIPVQBXAEMaawA4AN0OpgJ1o2ECBf9yAD3tAAAAAMzymvFbpknfAfZ//gxPYv/Y/9BJTu5iCHkGpPGsCeL9UBiQulwUT//UAKj8Pf/DACPxIP+hADvzt/1oWI8CAAAAAPT77An4UDjd1wk9AVpM"
            .. "AAAAAGM7kyR9Ae/LoRbF+3H2sjaqKgj8TgBkAK0FRgBqAFrxNAB0AIH6LAB4AMr9NwBzAHAPWABcAEIacAA8ANwOjwKBo0kCB/9pAEHtAAAAANTyvfELpkvfAPZ//gtPYv/Y/6FJfe6ZCIQGkvGtCdr9NBkQumcT"
            .. "Tv/LAKz8PP+6ACfxIP+XAD/zxf1oWIICAAAAAPT7wwk3UUTd1gk8AVlMAAAAAIk7gCRsAeLLjhbF+3L2fjXAK136UQBtAKwFSABzAFjxNAB9AID6KwCAAMj9NwB7AG8PWwBkAEAadgBDANoOggKBozsCB/9dAELt"
            .. "AAAAAL7y4fG9pUzf/vV9/hRPYv/Y/2tJve7lCKoGjvG9Ceb9/BmGuWwSSP/AAK38N/+vACjxHv+MAEHzyf1fWH4CAAAAAPT7nQmDUU/d1Qk7AVhMAAAAANI7ZiRQAaLLiRbT+3H2OjTZLKv4UgB2AKsFSQB9AFfx"
            .. "MwCHAH/6KgCKAMf9NwCFAG4PXgBtAD8aewBLANkOfgJ3ozcCAv9RAELtAAAAAKLyBvJ0pUvf/PV7/h5PYv/Y/zBJEO8lCdIGlvHOCfb9qxr6uHERP/+3AK38L/+lACjxF/+AAEDzxf1UWIICAAAAAPT7ggncUVzd"
            .. "1Ak7AVlMAAAAACQ8PSQfAW7Ljhbk+272ETP8Lef2VACAAKsFSgCGAFfxMwCQAH76KQCTAMf9NwCPAG0PYQB2AD8agQBTANkOggJtozsC+/5EAELtAAAAAI3yLPIxpUjf+/V6/iZPYv/Y//FIau9OCeAGpPHcCQH+"
            .. "ShtuuH0QM/+vAK38JP+cACjxDv92AEDzv/1MWI0CAAAAAPT7dAk7Umvd0wk6AVpMAAAAAEA87SPPALzLmRbv+2j2FTIfLy71WACIAKoFTQCPAFfxNACaAH76KgCdAMf9OACYAG0PZQB/AD8ahwBZANkOjQJmo0EC"
            .. "8v44AD/tAAAAAHvyUPL0pEXf+/V5/ixPYv/Y/6pIt+9vCdQGtfHnCQj+zxvht5wPJf+oAKn8F/+UACXxAv9sAD3zt/1FWJsCAAAAAPT7bQmhUnnd1Ak7AVxMAAAAADc8ciNWAGbMpxb5+2D2FDEvMIvzXACRAKwF"
            .. "UQCYAFjxNwCjAID6KwCmAMj9OwCiAG8PawCHAEAajwBfANoOmwJgo0kC5f4sADbtAAAAAGfybfLApEHf/PV5/jJPYv/Y/1VI7++LCcsG0PHvCRb+MBxVt9wOFP+iAKD8Bv+MABzx8/5iADTzpP1AWK4CAAAAAPT7"
            .. "agkPU4Xd1Ak7AV5MAAAAACw8zSK6/73MwRYB/Fr2CzAtMfbxYgCaAK8FVgChAFzxOgCtAIP6LgCwAMz9PgCrAHIPcQCPAEQamABlAN4OrgJco1wC1P4eACntAAAAAFHyh/KVpD7f/vV5/jdPYv/Y//1HIfCdCdcG"
            .. "+/HwCTD+fhzUtjcO//6dAJT88v6GAA/x4P5YACfzf/0+WMgCAAAAAPT7bQmAU5Ld1gk9AWFMAAAAACA85iEB/3DM7BYF/Fv2Di8ZMm3waACiALQFWwCqAGDxPQC2AIf6MQC6AND9QgC1AHYPeACXAEgaoABqAOIO"
            .. "yAJco4ECwP4RABztAAAAADnyovJypDrfAvZ6/jtPYv/Y/7ZHVvCiCeYGMvLpCVf+zBxmtqMN5/6aAIb82v6AAALxyf5PABrzSv1AWOUCAAAAAPT7dAn0U53d2QlAAWNMAAAAACA8myAX/q7LJRcF/GX2Bi7zMvvu"
            .. "bgCqALYFYACyAGLxQgC/AIr6NADDANP9RwC9AHkPfwCeAEoaqQBvAOUO5QJgo7YCqP4GABDtAAAAACLytfJHpCzfB/Z8/j9PU//U/y1GdPGFCVIGb/LgCYL+IR1CtscNzf6aAHr8wP5+APbwsP5IAA7zDv1DWAUD"
            .. "AAAAAPT7ewlsVKfd3AlCAWZMAAAAAEI8Ah/y/N7KZBcE/HH20SzBM5rtdgCwALgFaAC5AGTxSADIAIz6OgDMANT9TQDGAHsPhwCjAEwaswByAOYOBQNmo/ICiv7+/wPtAAAAABDyvPIUpBPfDPZ9/kBPNf/N/1RD"
            .. "dfNGCSAFrPLWCaL+dB1utq0Or/6hAG38of6CAOnwkf5HAAHz1/xGWCkDAAAAAPT7ggnuVLDd4AlFAWlMAAAAAIg8VR2q+2HKoxcA/Hf2aiuGNDPsggC0ALsFcwC+AGfxUgDPAI/6RADUANf9WADMAH4PlACmAE8a"
            .. "wABwAOkOKQNsoykDaP79//XsAAAAAATyx/L4owXfEvZ//kBPJv/J/+dBefQaCX8E6/LKCb7+rR1/tgYPj/6uAF78gf6MANrwb/5MAPLyoPxLWFADAAAAAPT7jAl0Vbrd5AlJAW1MAAAAAOg8mxtN+kvK5Bf6+3r2"
            .. "6ClLNc3qkQC1AMAFggDAAGzxYQDTAJT6UgDZANz9ZgDQAIIPowCmAFQazgBrAO4OUAN0o2ADRf7//+TsAAAAAPHx1fLyowLfGPaB/kBPJv/J/+1BivQCCWEEL/O6Cer+wR1otskOcP7AAE78Yf6bAMrwTf5VAOLy"
            .. "XPxRWHQDAAAAAPT7oAn2Vcjd6AlMAXBMAAAAAGA9sRnT+HHKLBj0+4n2XygZNoXpoAC0AMQFkQDAAHHxbwDVAJj6YQDcAOH9dQDSAIcPsQCjAFga2wBkAPMOdAN+o6QDI/4DANLsAAAAANTx3fLuowDfHvaD/kRP"
            .. "Jv/J/wVCpfTjCBcEd/OsCSn/uB1WtpMOU/7SADz8Qv6rALjwLP5fANDyDvxVWJEDAAAAAPT7uglvVtjd6wlPAXJMAAAAAO89hhcp97bKdxjy+6T2wybpNm/orQCxAMgFnwC/AHXxfQDWAJz6bgDeAOX9gwDTAIsP"
            .. "vgCfAFwa5gBcAPcOkQOGo/IDAP4HAL/sAAAAALHx4fLro//eJPaF/kpPJv/J/zJCyvTCCKcDvvOfCW//mx1FtmIONv7kACn8I/66AKXwC/5qAL3yvftYWKsDAAAAAPT70wneVujd7wlSAXVMAAAAAJE+JhVY9RDL"
            .. "whj0+8L2DyWzN4XnuwCvAMwFrQC9AHjxiwDXAKD6fADgAOj9kQDTAI8PzACbAGAa8gBUAPoOqwONo0ME",
    },
    throw_move = {
        fps = 60, frames = 50, marks = { hold = 0.05, release = 0.205, again = 0.42, back = 0.5 },      -- CMU 79_92
        bones = { "skel_head", "skel_l_clavicle", "skel_l_forearm", "skel_l_hand", "skel_l_upperarm", "skel_neck0", "skel_neck1", "skel_neck2", "skel_r_clavicle", "skel_r_forearm", "skel_r_hand", "skel_r_upperarm", "skel_spine0", "skel_spine1", "skel_spine2", "skel_spine3", "skel_spine4", "skel_spine5", "skel_spine6" },
        data = "UPfOATjtdfNVpJ3e9P68/7s79AHoBPkHSxrQubEM9fhlBZn8gPi9BBzx0/dzAzPz4A+4Uj/fAAAAAG9IsREd9tDZsBm4PUIQEgbm/ggHJAZh/7jyKAZmAN/7HgbSACf/KwY7AMUQ7QVJ/o8bGwWI/DEQ2PYAAn7t"
            .. "f/MKpIHe1P60/5Y4WwHGBeEFURvCuf8Nn/jHBd/8IvgWBWLxaPe8A3nzSRF4VObfAAAAAJtG6RRf77TXvh30RK8NawbN/gEHfgZO/7PyhAZjANn7egbUACH/hgY1AL8QQwYm/ogbYQVN/CsQQ/Y4Ap7tfPPGo3be"
            .. "wP6v/9U2uQAmBr4EyhtEuZUOMfg6Bv78qfd/BYLx4PYQBJjzxBIoVtfgAAAAAJRE+hYi6grViSHGTOoK2Qaw/hMH7gY6/8Xy9gZiAOv76wbbADP/+AYxANAQrQb+/ZgbugUG/DwQevV+AmntWPOIo3/et/6t/4o2"
            .. "Qf/tBqQDlBs9uLUOm/fRBsb8BvcIBkvxKfZ8BGHz/hNiVyniAAAAANpDZRkO6oTTWSJiVP8IageH/lMHggcd/wbzjQddACz8ggfhAHP/jwcpAA8ROgfH/dUbLgam+3sQf/TPAr3sMPNso6Leyv6x/7Y5vPsfCIYD"
            .. "vxqmtnMN2/aHBxX8N/asBp7wQvX8BLTyrBTxV2vjAAAAACRGQh798KjT9Bx0WbILIAhU/tUHOwj4/orzSQhYALD8PgjoAPf/SwgeAI8R6QeC/VMcwAYu+/sQi/MLA7TrD/Nuo8je5/65/30+SfhSCP4DGRpPtRIM"
            .. "GvYmCAf7aPU6B5TvXvRmBajx3BT8V9/jAAAAAL9KYiUXAQrUThH3WMIW3wgk/pYI/gjX/kz0DwlXAHL9BAn1ALgAEAkYAE0Sowg+/QwdWwe0+rkRF/P5AqvqAPNzo9be8P67/2BB9/YABz8DOhr4tAEMqvVICPn5"
            .. "9fRRB4nu6fNqBZ3wxBRmVzfjAAAAAOlQNC+zFR/V3wGjTyMpcQkK/mQJkQnJ/hz1owlhAEH+lwkJAYcBpQkeABgTMQkV/dQd1gdh+oUSMfPJAvPpBfN/o9Le8P67/5JCb/Y9BcsBeRpmtUsMrPURCD/5/PQbB9Dt"
            .. "+fM2BeTvhBTsVePhAAAAAJxYEjrBIujXdvNFPtY6ogn6/QQKwwm9/rz11gleAOL+yQkJASgC1wkZALcTYAkB/W8e/Ac/+iMTd/MCA5PpCvOUo87e7/67/+pCjfUsBJMARBoMtlIMBPYnCN74UvU4B3DtSfRhBYPv"
            .. "IRQRVJLgAAAAAIVg2UA8J9Pamev7LS1DWwnP/VcKfwmM/g/2mwkiADX/kwnKAHsCmwnf/woUFQnd/MEeqgc0+nYTDPSgA3bpEPObo8Le5f64/5RBOfXyAxb/BBq7tqEMz/Z0CML4FfaYB1Pt+vTfBWbvbxN+UoXf"
            .. "AAAAAE5mjEKQKX/doexUJrJApgh8/VcK0ggr/g32AAmm/zT/AQlEAHsC/Qhn/wsUWAid/MMe4wYy+ngTK/U4BJzpM/Olo6Lez/6z/ww/X/U2BDX9NxrOt1INE/iACOv4V/fBB3rtMfY8Bo7vVBJHUcHeAAAAADdm"
            .. "D0KUKgnfYPegJq42rQcX/QIK4Qez/bX1JwgI/93+MwiX/yQCHwjP/rcTVgdR/HIe1gU6+iQTcPaEBPnpdfPho33exP6w//c9efTPBMb7qBpaub4NWfk4CEz5oviWB9jtfvdIBu3vgxGRUFveAAAAAP5aoj5bJwbc"
            .. "zgqNKz0rqAbP/GUJ4wZX/Rf1OweD/j/+UQcC/4YBMAdR/h0TSwYl/NsdygRi+okScfduBEnqtfOdpG3e3P62/99AbPBlBUf7ghpEu2gNN/q1B6D5i/knBynudvgBBj7wwxFCUDTeAAAAAIJD+jR+HNzUSCcXNG8i"
            .. "1AXQ/LgIDwZI/Wj0bQZR/pD9hgbC/tgAYQYl/nESeQU8/DQdCQS6+t4RKvgmBF/q0PP3pX7eGv/G/+NHBuk7Bf/72RhTvVcMvvojB7j5H/qjBkDuHvmWBVXwExICUAneAAAAAO4vDCjxC13OLD9POPUaRgUS/SwI"
            .. "fQV+/dvz1AVu/gT97AXV/ksAyAVG/ugR8wSL/K0cogMv+1QR2vjRA2jqpfNDp57eUP/T/2FNveOIBIj9zRW5vtoLOPuLBsL5pvoWBknuuvkhBV7wJhHWT7ndAAAAAAsu9CKRAanLTUHFMg4YzwRn/bwH/wTJ/Wvz"
            .. "SwWk/pP8YAUB/9v/QQV//nkRhATs/EEcVwOt++UQq/l0A6DqWPP5p67eYP/X/1pOcOMlBAv/mBJOv1sMzPvdBf35Sft1BYLudfqdBJjw9A/ET2ndAAAAAEYzbCaDAJXLjzlZKvcYQQSz/U8HbAQK/v3yrwTM/iX8"
            .. "wgQe/27/pgSr/g4R/wNG/dcb9QIs/HoQhPosA/vqEfN3qKzeYP/X/6ZNJOVKBEAA7g+1v3YNb/w9BVr6+vvlBN3uO/ssBPPwng+7T0XdAAAAAM01xyfSAILLszhyJ5MZswPz/e0G2QM//pryFgTo/sL7JwQw/wr/"
            .. "DgTL/qwQeQOV/XgbjQKg/BgQOPv1AknrsfL+qKneYP/Y/99M2ubhBFgBoA0LwI0P+/y9BKr6kPxzBCzv4vvUA0LxtA+8TzndAAAAAAk20SSe/6nKiTygJzoZRAMx/qgGZgN0/lXynAMJ/337qgNJ/8X+lAPw/mgQ"
            .. "EQPe/TUbQQIG/dQPxfu2AobrQvJwqafeYf/Y/xpMTuixBYYCmAsvwBsSXv1HBOn6/vwGBGrvYPx6A4Hxjg/FTxzdAAAAAEI1lyLS/iLKUj9MJgkZ7wJs/noGDAOo/ifyOgMu/0/7RgNm/5f+NAMX/zsQwQIh/ggb"
            .. "CgJf/acPRvxyAsXr7fG9qaHeYf/Y/5ZLYumcBqYD9Qk3wB4UtP3SAyn7X/2ZA6jv0fweA8DxIw/XT/XcAAAAACw1myI4/ynKlT+5I9gYmwKg/lMGtQLV/gDy3AJM/yj75wJ+/3D+1wI4/xQQdAJe/uMa0wGw/YAP"
            .. "zPwqAgLst/HmqZ3eYf/Y/2RL4umkB2IEvwgnwFcVDv5XA2j7w/0mA+bvR/2+Av7xuw7oT9rcAAAAADo2WSM5AIHKHT/mITcYQQLP/jIGVwL9/t7xeQJj/wb7gwKP/07+dQJS//MPHgKW/sIalAH//V8PTf3fAT7s"
            .. "lPH1qZzeYf/Y/2JL2umUCJcEIQgIwBsWYv7bAqX7If6zAiPwt/1bAjryZA70T8zcAAAAAIY38iMRAd3K8D4MITMX5wH6/hQG+gEh/8HxGAJ4/+n6IAKd/zH+FAJp/9YPygHK/qYaUwFL/kIPvP2cAXXsevHyqZ7e"
            .. "Yf/Y/2JLmelCCX0ESQjuv9kWqf5vAt37cv5OAlrwF/4FAnLyBQ7/T8LcAAAAAIE4WiSBAR/LyT6XIMIVmgEg//sFqgFB/6jxxAGK/9D6ywGp/xj+wAF+/74PgQH4/o4aHAGO/ikPG/5nAaDsYvHgqaXeYf/Y/1lL"
            .. "WumgCVgEEwnNv6AX5/4WAgj8uP77AYXwav6/AZ3yoQ0JULrcAAAAABA5cSSPAVzLmj5YIBoUWgFC/+kFZwFe/5bxfQGc/736gwG2/wb+egGR/6wPRAEg/3wa7wDH/hcPav4/AcnsTvG3qbLeYf/Y/1JLYul2CVgE"
            .. "RgqMvzkYHf/PATL89P65Aa7wsP6HAcbyOA0QULjcAAAAAH45SCRjAYzLNj5qIDgSJAFf/9kFMAF2/4XxQwGq/636SAHA//X9QAGh/5sPEgFC/2waygD2/gcPpv4dAfbsPvF2qcXeYf/Y/1BL9OnWCJYEwAshv4oY"
            .. "RP+WAWD8IP+EAdzw5P5aAfTyywwUULzcAAAAAPw5KCRSAZzLlD3kIAoQ/AB1/8UFBgGJ/3LxFgG2/5n6GgHJ/+L9FAGv/4gP7ABc/1kargAb//QO0/79AB7tMfEhqdveYf/Y/0tL/uoaCA4FSg2OvpAYX/9mAYj8"
            .. "P/9WAQTxCv8yARzzYgwYUMbcAAAAAIY6JSRgAZTL2zyvIbkN3QCJ/7MF5QCb/2Dx8wDC/4f69wDT/9D98QC7/3YPzwBz/0gamgA6/+IO9f7gADrtKPHFqPHeYf/Y/zRLJuyfB6cFxA7xvWoYcf8+AaX8Vf8wASDx"
            .. "Jf8QATjz+wsdUNLcAAAAAAk7SiSIAaPLKDycIl8LxgCb/6cFzQCr/1Px2ADO/3v62wDd/8P91wDI/2oPuwCH/zsajABT/9UODf/HAEztIvFtqAXfYf/Y//5KGu2tBzoGMhBkvToYe/8dAbf8Yv8QATLxOP/yAEvz"
            .. "ogslUNzcAAAAABA7jSTPAdTLqjtxI0oJtgCr/6AFvAC5/03xxQDZ/3T6xwDn/739xADU/2MPrACZ/zUahABp/88OHv+vAFftIfEZqBbfYf/Y/7lKn+0MCIoGjBHmvPwXgP//AML8av/zAD3xRP/XAFXzXAsvUOTc"
            .. "AAAAAJ86tyTtAf7LVDstJIwHqgC6/50FrwDH/0rxtgDl/3H6twDy/7r9tQDg/2APogCp/zIafwB7/8wOKv+ZAFztJvHLpyTfYf/Y/3lK0+1TCJ0GzRJ4vKkXgv/nAMf8bv/bAELxTP/AAFrzGAs9UPDcAAAAAGU6"
            .. "viTOAQXM6ToRJbgFogDH/5sFpgDU/0fxqwDw/2/6qwD8/7f9qgDs/14PmwC3/zAafQCL/8kONP+MAF7tMvGDpy/fYf/Y/0ZK9u1qCKYGCRQdvEMXhf/XAMn8cv/LAETxU/+xAFzz0wpSUP/cAAAAAIo6pySqAeTL"
            .. "WjotJqwDnQDT/5gFoADf/0XxowD6/2z6owAFALX9owD2/1sPlwDD/y0afQCX/8cOPP+EAF7tRfE9pzjfYf/Y/yRKDe5mCK8GOhXIu70Wif/MAMr8d//AAEXxWv+nAF3zlApuUA/dAAAAAMo6hCSVAb/LtDldJ5sB"
            .. "mQDd/5cFmwDp/0TxnQADAGv6nAAOALT9nQD//1sPlADO/ywafgCi/8YORf97AF3tXvH1pj/fYf/Y/w5KG+5ZCKcGUhZsuw4Wjf/AAMj8fP+1AEPxYP+dAFvzWgqSUB/dAAAAAAU7eySNAb/L6jiFKKb/lQDn/5gF"
            .. "lgDz/0TxlgAMAGz6lQAWALT9lwAHAFsPkQDY/y0afgCt/8cOS/9zAF3tevGppkXfYf/Y//VJLe5RCIwGVxcEu0AVjv+2AMj8f/+rAEPxZP+UAFvzIArBUCzdAAAAADk7jiSJAdrL3zeYKcv9kgDv/5gFkwD7/0Xx"
            .. "kgATAGz6kAAdALX9kgAPAFsPjwDg/y0afwC1/8cOTv9sAGDtmvFbpknfYv/Y/9BJTu5iCHkGUBiQulwUj/+vAMv8gP+kAEbxZ/+MAF7z7An4UDjdAAAAAGM7kyR9Ae/LsjaqKgj8kQD2/5cFkQACAEPxjwAaAGv6"
            .. "jQAjALP9kAAWAFoPjwDo/ywagQC9/8YOUP9lAGPtvfELpkvfYv/Y/6FJfe6ZCIQGNBkQumcTjv+nAM/8f/+cAEnxZ/+FAGLzwwk3UUTdAAAAAIk7gCRsAeLLfjXAK136kAD9/5UFkAAJAELxjQAhAGn6igAqALL9"
            .. "jgAdAFkPjwDv/ysagwDD/8QOUP9cAGXt4fG9pUzfYv/Y/2tJve7lCKoG/BmGuWwSif+fAND8fP+UAEvxZf98AGPznQmDUU/dAAAAANI7ZiRQAaLLOjTZLKv4kQAEAJUFkAAQAEHxjAAnAGn6iQAxALH9jQAjAFgP"
            .. "kQD1/yoahgDJ/8QOTf9RAGXtBvJ0pUvfYv/Y/zBJEO8lCdIGqxr6uHERgv+WAND8df+LAEvxYP9yAGPzggncUVzdAAAAACQ8PSQfAW7LETP8Lef2kwAKAJUFkgAWAEHxjAAuAGn6iQA3ALH9jgAqAFgPkwD7/yoa"
            .. "iwDO/8QOSP9GAGTtLPIxpUjfYv/Y//FIau9OCeAGShtuuH0Qef+PAND8bP+CAEvxWf9pAGPzdAk7UmvdAAAAAEA87SPPALzLFTIfLy71lwAQAJUFlQAcAEHxjgA0AGn6iwA+ALH9kAAwAFgPmAABACoakQDS/8QO"
            .. "Qf88AGLtUPL0pEXfYv/Y/6pIt+9vCdQGzxvht5wPbv+JAM38Yv97AEjxUP9gAGDzbQmhUnndAAAAADc8ciNWAGbMFDEvMIvznAAWAJYFmgAjAELxkgA7AGr6jQBFALL9kwA3AFkPnQAGACsamADV/8QON/8xAFrt"
            .. "bfLApEHfYv/Y/1VI7++LCcsGMBxVt9wOYf+EAMX8Vf91AEDxRf9XAFjzagkPU4XdAAAAACw8zSK6/73MCzAtMfbxowAdAJkFoAAqAEXxlwBDAG36kgBNALX9mQA/AFwPpQAMAC4aoADY/8gOK/8mAE/th/KVpD7f"
            .. "Yv/Y//1HIfCdCdcGfhzUtjcOUP9+ALr8Rv9uADXxNv9OAE3zbQmAU5LdAAAAACA85iEB/3DMDi8ZMm3wqwAjAJ4FqAAxAErxngBMAHL6mABWALr9oABIAGEPrgASADMaqwDb/80OHP8aAETtovJypDrfYv/Y/7ZH"
            .. "VvCiCeYGzBxmtqMNPv97AK/8NP9pACrxJv9GAELzdAn0U53dAAAAACA8myAX/q7LBi7zMvvutgAqAKMFsgA4AE/xpgBVAHf6oABgAL/9qQBQAGYPuQAXADcauADd/9EOC/8QADnttfJHpCzfU//U/y1GdPGFCVIG"
            .. "IR1CtscNKv95AKT8IP9mAB/xEv9AADfzewlsVKfdAAAAAEI8Ah/y/N7K0SzBM5rtwwAwAKcFvgA/AFPxsQBeAHv6qgBqAMP9tABZAGoPxwAcADwaxgDd/9YO9f4KAC7tvPIUpBPfNf/N/1RDdfNGCSAFdB1utq0O"
            .. "FP99AJn8Cf9nABTx/P49ACzzggnuVLDdAAAAAIg8VR2q+2HKaiuGNDPs0gA0AKwFzQBFAFjxvwBmAID6uAByAMj9wgBgAG8P1gAfAEAa1QDb/9oO3P4IACLtx/L4owXfJv/J/+dBefQaCX8ErR1/tgYP/P6HAIz8"
            .. "8f5vAAjx4/5BACDzjAl0VbrdAAAAAOg8mxtN+kvK6ClLNc3q5AA2ALIF3wBIAF7x0QBrAIX6yQB5AM790wBmAHQP6QAeAEYa5wDV/+AOwv4KABTt1fLyowLfJv/J/+1BivQCCWEEwR1otskO5v6TAH782v55APrw"
            .. "yv5HABLzoAn2VcjdAAAAAGA9sRnT+HHKXygZNoXp9wA2ALkF8gBJAGXx4gBwAI362gB/ANX95QBpAHwP+wAcAE0a9wDN/+cOqf4NAAXt3fLuowDfJv/J/wVCpfTjCBcEuB1WtpMO0f6hAG/8w/6FAOrwsv5PAALz"
            .. "uglvVtjdAAAAAO89hhcp97bKwybpNm/oCQE0AMEFBAFJAG3x9ABzAJX67ACDAN399wBsAIMPDQEZAFUaBwHF/+8OkP4PAPTs4fLro//eJv/J/zJCyvTCCKcDmx1FtmIOu/6uAF78rf6QANrwmv5WAPLy0wneVujd"
            .. "AAAAAJE+JhVY9RDLDyWzN4XnGwEzAMkFFgFJAHXxBgF2AJ36/QCIAOX9CQFvAIwPHgEWAF0aFwG8//cO",
    },
    throw_air = {
        fps = 60, frames = 50, marks = { hold = 0.05, release = 0.19, again = 0.42, back = 0.36 },      -- own
        bones = { "skel_r_clavicle", "skel_r_forearm", "skel_r_hand", "skel_r_upperarm" },
        data = "sxBvUjnfAAAAADVnsRC7AIkFtiCHPo0RJxI+U6rfAAAAANtoExk8AtQJaxWyP24fXxOsUz7gAAAAAL5ouyADBAMO7gskPyEtMBRgUxrhAAAAAMdmYSctBhISvwUbPQQ6ihQEUlfiAAAAAO1jIC3FCCMWXAPhOYBF"
            .. "dhRYT+/jAAAAACNh+jHKC14a3QRaNT1PBRSXS4rlAAAAAPRedDXfDpIe/QmgLzNWYBOpR3jmAAAAAE9d6DYyERIi6BEzKeBYuhK5RDPmAAAAALVbFTYGEjwktBtkIntWKBKFQ9zkAAAAAKxZ0TIcEfkkEydNG3tP"
            .. "hhECRBTjAAAAAFtWvyxxDsYjoTMYFKlFnBBjRXrhAAAAANFQGyRACskeRj/qDLU7Xg/IRkrgAAAAANRJChqeBfsUO0fHBZkz+w0FSFzfAAAAAIJDFxAcAlkIxkpF/3otzAx4SXTeAAAAAP4+xAdrAIv8cEv9+uUo"
            .. "EAxPS4bdAAAAACU8qQEXAK70PEs2+qYluwtGTazcAAAAAH46Rf1YAJXxPEuU/CYjkgvzTgTcAAAAAI85HfqoAIbxZUufAJMgYQscUJjbAAAAAPE4SfjPAIXyGEvMBIkdEAvGUF7bAAAAAGo46/fHANfz30lBCCIa"
            .. "qAoZUUXbAAAAAOg33fidAIX10kcPC6IWPAo6UULbAAAAAF03y/piALz3TUWZDUcT2AlAUU3bAAAAAL02U/0uAHT6nEIBED0QgQk5UWDbAAAAAA42FQAPAFL97T87EpwNNgkuUXTbAAAAAG01twIKANL/Xz0zFGkL"
            .. "9AglUYbbAAAAAO40/gQWAJwBATveFZkJuQghUZXbAAAAAIM07gYpALoCyjhBFx0IhAggUaHbAAAAAAQ0swg/AH0DqzZqGOgGVggiUavbAAAAAF0zawpYAB4EnzRnGfAFLwgmUbPbAAAAAJEyGQx0AK4EqDJAGi0F"
            .. "DggqUbrbAAAAAKwxtA2QACwFzzD5GpYE8wcvUb/bAAAAALkwMw+tAJgFHS+XGyIE3Ac1UcTbAAAAAMMvjRDIAPIFmC0cHMsDygc6UcjbAAAAANQuuRHfADgGSCyMHIcDuwc+UcvbAAAAAPUtrxLzAGsGNivpHFED"
            .. "rwdCUc3bAAAAAC0taRMBAYoGZSo2HSIDpgdGUc/bAAAAAHws6xMKAZgG0il0HfYCnQdJUdDbAAAAAN0rRhQQAZwGaSmmHc0ClQdMUdHbAAAAAEYrkBQUAZsGFSnQHagCjQdPUdLbAAAAALcq0hQXAZgGyyjzHYcC"
            .. "hgdSUdLbAAAAAC0qEBUZAZIGiCgQHmkCfwdVUdHbAAAAAK0pSBUbAYoGTSgnHk0CdwdYUdDbAAAAADcpexUbAX4GGSg5HjICcAdbUc/bAAAAAMwoqBUbAW4G7SdGHhgCaAdfUc7bAAAAAG8ozxUZAVgGxydQHv4B"
            .. "YAdiUczbAAAAACAo8BUWAT0GqSdVHuQBVwdlUcrbAAAAAOAnChYSARsGkSdXHskBTgdpUcfbAAAAALEnHhYLAfIFgSdXHqsBRAdtUcTbAAAAAJEnKxYDAcIFdydTHowBOgdxUcHbAAAAAH0nNBb6AIwFcidPHmwB",
    },
    grapple_fire = {
        fps = 60, frames = 31, marks = { coil = 0.09, shot = 0.2 },      -- own
        bones = { "skel_head", "skel_l_clavicle", "skel_l_forearm", "skel_l_hand", "skel_l_upperarm", "skel_neck1", "skel_neck2", "skel_r_clavicle", "skel_r_forearm", "skel_r_hand", "skel_r_upperarm", "skel_spine1", "skel_spine2", "skel_spine3", "skel_spine4", "skel_spine5" },
        data = "AAAAAAAAx/GNojXe4f12/ywfBwqUBmv3ch2wu0MeAAAAAAAAAAAAAAAArQ29XCfeTf6l/xIbBAat+lDviNvTP2YsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAwAABAG//VvFno4reRv6Q//4hKQhaBbH6"
            .. "NxteuhQdwAABAG//wAABAG//hg7tW+DetP66/20h+wp+/OH1heCRQronZf8BAH0AZf8BAH0AZf8BAH0AZf8BAH0AZf8BAH0AfgEEAOz+rvDupALf3v62/40oWgWCA1sAuhcauf8bfgEEAOz+fgEEAOz+Qg+GWqLf"
            .. "Qv/Y/8wxshOF/0sA/ea1RHEgzf4CAOwAzf4CAOwAzf4CAOwAzf4CAOwAzf4CAOwARQIHAIT+/e/gpnnfgP/f/30xXgKNATcHsBOUuKMbRQIHAIT+RQIHAIT+Rw/ZWPzfwf/z/yNKGR3iAiMLnuykRK0YMP4FAEIB"
            .. "MP4FAEIBMP4FAEIBMP4FAEIBMP4FAEIBIAMLAEP+lu9lqLff4//5/244iABZADwMxhACuQccIAMLAEP+IAMLAEP+9A5nV+Pf+P/+/+VevSJMBSYS7vH3Qn4Uhv0HAHcBhv0HAHcBhv0HAHcBhv0HAHcBhv0HAHcB"
            .. "+gMPACr+gu8Wqb7f//8AAHs7BAADAG4OeA+9uXcc+gMPACr++gMPACr+UQ8DVsPfAAAAAL9q4STpBnYWSvpOQf0U3vwKAIsB3vwKAIsB3vwKAIsB3vwKAIsB3vwKAIsBiAQRACv+pO9FqbbfAAAAAIw8AAAAADAP"
            .. "VQ9NugkciAQRACv+iAQRACv+ZRB9VKffAAAAAAhwQCX6B5UZdgWqP8QYcPwLAIkBcPwLAIkBcPwLAIkBcPwLAIkBcPwLAIkBSAQPADj+GPA7qbLfAAAAABo+AAAAAGwP5RD8utYZSAQPADj+SAQPADj+nREBU13f"
            .. "AAAAAGFxViTyBxwanxF6PYIeo/wKAH4Bo/wKAH4Bo/wKAH4Bo/wKAH4Bo/wKAH4B2QIKAE3+BfEVqaHfAAAAAHNAAAAAAPQOixQvvOIV2QIKAE3+2QIKAE3+rRKaUf/eAAAAAL9tViJvBmQWzR3POksmw/0GAGwB"
            .. "w/0GAGwBw/0GAGwBw/0GAGwBw/0GAGwBjwACAGr+RfL8qHPfAAAAABdCAAAAAJ8NORnSvWcRjwACAGr+jwACAGr+VBO9TwDfAAAAAPBhfh8aBI8PjSm9N6cvjv8BAFABjv8BAFABjv8BAFABjv8BAFABjv8BAFAB"
            .. "Rf77/5D+g/MDqSvfAAAAAPZBAAAAAJYLiB2Mv7UNRf77/5D+Rf77/5D+HBNjS0ngAAAAACxLLBwSAr8IoDflMgk4WAH+/xgBWAH+/xgBWAH+/xgBWAH+/xgBWAH+/xgB4/z4/8T+evQvqeDeAAAAAKxAAAAAAC0J"
            .. "kSAmwVkL4/z4/8T+4/z4/8T+6xFURe/iAAAAAK4r+xixACcDkUbkKgs+bQL9/7sAbQL9/7sAbQL9/7sAbQL9/7sAbQL9/7sA9Pz7/0z/MPWFqZreAAAAAJw/AAAAALsGYSLCwvAJ9Pz7/0z/9Pz7/0z/LREIQyLk"
            .. "AAAAAF4dYBZs/1H8nExJJSBAXQL//yAAXQL//yAAXQL//yAAXQL//yAAXQL//yAAFf4AAF4A0PXzqVDeAAAAAGM/AAAAAJYEmyOExM4IFf4AAF4AFf4AAF4AvhFaRYniAAAAAIMsMhTm/V3y2EjnJbo9dgEBAEL/"
            .. "dgEBAEL/dgEBAEL/dgEBAEL/dgEBAEL/KP8CAGUBSPZNqhXeAAAAAI0/AAAAABUDaiTwxfQHKP8CAGUBKP8CAGUBVhLiR+PgAAAAANE7JhLN/LPpWUQNJwE7mgABAIj+mgABAIj+mgABAIj+mgABAIj+mgABAIj+"
            .. "fP8CALkBa/ZoqgPeAAAAAII/AAAAAGMCaSRaxpkHfP8CALkBfP8CALkBYxI6SLrgAAAAABE9ZBDF/Izn/0NAJ9Q6WgABAFL+WgABAFL+WgABAFL+WgABAFL+WgABAFL+SP8CAIoBN/ZEqh3eAAD//+s+AAAAADwC"
            .. "SCOyxYwHSP8CAIoBSP8CAIoBQxLvRl/hAAAAALs3BQ9t/b7q50X6J3U7iQACAH3+iQACAH3+iQACAH3+iQACAH3+iQACAH3+7P4CADMByvXpqUve///o/3099f8AADkCDyFexHYH7P4CADMB7P4CADMBChITRUXi"
            .. "AAAAAH8wBg4u/s7vi0hwKA483AACAMj+3AACAMj+3AACAMj+3AACAMj+3AACAMj+jf4CANUAR/VQqWze+/+K/9c6zP8AACwCCx7gwgsHjf4CANUAjf4CANUAuxEwQxjjbQDz/3MpUg3J/pX09krDJ2A8MQECABv/"
            .. "MQECABv/MQECABv/MQECABv/MQECABv/SP4CAIsA1fSFqGXe8v/M/gM3eP8AABAC1Bq1wSgGSP4CAIsASP4CAIsAOxEJQnbjbgK4//sikgwx/yT4Pkx5JNM8cAECAGH/cAECAGH/cAECAGH/cAECAGH/cAECAGH/"
            .. "MP4BAGEAlfSjpzDe5v+5/Y4y/v4AAOcBFxg3wdcEMP4BAGEAMP4BAGEAbxALQi7j4wYz/0Qcegt8/9r66Et/HbQ9hAEBAI//hAEBAI//hAEBAI//hAEBAI//hAEBAI//Rv4BAEsAi/S9ptLd1v9p/N8taf4AALMB"
            .. "+BVnwSsDRv4BAEsARv4BAEsAbg+mQlLilw1s/qMVCAq2/xT97klsExg+cAEBAK3/cAEBAK3/cAEBAK3/cAEBAK3/cAEBAK3/ev4BADwAofTWpV3dxf/x+gspwf0AAHgBGhQFwjcBev4BADwAev4BADwAYQ5PQ/7g"
            .. "0xV3/Y8QYQjg/7D+OEasB+w8PwEBAMb/PwEBAMb/PwEBAMb/PwEBAMb/PwEBAMb/v/4AAC4AyvTypN3ctP9q+TAkEv0AADgBRxLjwhT/v/4AAC4Av/4AAC4AXw32Q1Hf3x5p/OcNpAb2/5n/rkB5++M5/gAAANv/"
            .. "/gAAANv//gAAANv//gAAANv//gAAANv/C/8AACMA/vQdpFvcov/p95AfZfwAAPUAixDrw+D8C/8AACMAC/8AACMAbAyRRHzdBShZ+wIN7gT///D/vzmd72A1uAAAAOz/uAAAAOz/uAAAAOz/uAAAAOz/uAAAAOz/"
            .. "Uv8AABgAOfVho+Dbkv+G9mgbxPsAALEA+Q4Fxb76Uv8AABgAUv8AABgAigsdRbTbkjBb+scMWAMAAAAAMTK65B8weQAAAPj/eQAAAPj/eQAAAPj/eQAAAPj/eQAAAPj/i/8AABAAc/XFonPbhP9U9fEXOPsAAHAA"
            .. "og0Vxtb4i/8AABAAi/8AABAAxQqSRR/a6jeA+dYM/AEAAAAA5yqI29sqSwAAAP7/SwAAAP7/SwAAAP7/SwAAAP7/SwAAAP7/tP8AAAkApfVRoh7bef9p9FoVzPoAADkAmwz5xk/3tP8AAAkAtP8AAAkALQrqReHY"
            .. "hT3Z+BQN8QAAAAAA0iSr1FcmLQAAAAAALQAAAAAALQAAAAAALQAAAAAALQAAAAAA0v8AAAQAxvULourac//Y880TivoAABMA+AuOx1n20v8AAAQA0v8AAAQAzwkfRhnY70B0+FQNTAAAAAAA5CCU0F4jGAAAAAAA"
            .. "GAAAAAAAGAAAAAAAGAAAAAAAGAAAAAAA6/8AAAEA1PXxodXacP+f8zMTcPoAAAMAuAvMx/X16/8AAAEA6/8AAAEAqgk0RsrXR0JM+HYNCwAAAAAASx//ziUiCgAAAAAACgAAAAAACgAAAAAACgAAAAAACgAAAAAA"
            .. "AAAAAAAA1vXsodHacP+W8xkTa/oAAAAArAvXx+T1AAAAAAAAAAAAAAAAowk4RrzXgkJF+H4NAAAAAAAAAx+5zu4hAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    },
    grapple_fold = {
        fps = 60, frames = 26, marks = { let = 0.12 },      -- own
        bones = { "skel_r_clavicle", "skel_r_forearm", "skel_r_hand", "skel_r_upperarm" },
        data = "fBDJQUjlAAAAALAOKAsAAAAAdVCDIfhB8RGHRaHiAAAAACEqgQ1nAIEDZkd9Ke490RJVSbTgAAAAABw9uw/cALsG+j4lLgU7OxNUTI7fAAAAAA9KyxFcAYIJ4TfqMEA4axNQTvDeAAAAAEBUrxPZAbkLljFiM6I0"
            .. "aRO2T7DeAAAAAKJcZBVLAmUNbivWNUowLBPNULreAAAAAMNj6Ba1AroOoyRcOB4rpxLHUfveAAAAAHNpNxgWA9oPpBznOkUl4BHKUlTfAAAAAP1sUBloA7gQtBM6PYgf/BDWU5rfAAAAABluMBqjAzgRuwr5PuAa"
            .. "GhDQVLjfAAAAACtt1RrEA2ERZgL3P6UXUQ+dVbffAAAAALtqOxvSA1wRGvthQKgVvw47VqzfAAAAABxnZRvUA0oRUvWYQKcUdA6zVqjfAAAAAKpiYRvMAysRW/HnQFIUZA4RV7HfAAAAALJdQRu9A/0QCu9kQU8U"
            .. "fw5dV8XfAAAAACNYCRumA7sQ8e0CQn0UvA6WV+PfAAAAANhRthqHA2IQuO2tQuoUEw++VwfgAAAAABVLRBpfA+8PJ+5UQ54VdQ/VVyzgAAAAAHxEsRktA18P+u7jQ4YWzw/cV0vgAAAAAMs++xjyAq0O4u9IRH8X"
            .. "HhDaV2TgAAAAABA6HBitAtYNufCKRHUYZxDUV3rgAAAAALQ1FBdfAtcMi/G9RG0ZrRDMV47gAAAAAIQx3RUKAqwLX/LsRGMa6xDEV5/gAAAAANEtdhSvAVAKIvMSRUAbFxG7V6vgAAAAAAsr2hJRAcAIvPMpRecb"
            .. "MxGzV7HgAAAAADUpFBHyAAYHKPQzRVMc",
    },
}

local code = {}
for i = 1, 64 do code[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1 end

-- reads a move once: { fps, frames, seconds, marks, bones = { name = first number of its row } , keys = { x, y, z, w, ... } }
function M.open(name)
    local c = M.clips[name]
    if not c then return nil end
    if c.ready then return c.ready end
    local s, keys, n = c.data, {}, 0
    local bytes, have = {}, 0
    for i = 1, #s, 4 do
        local a, b, d, e = string.byte(s, i, i + 3)
        local v = code[a] * 262144 + code[b] * 4096 + (code[d] or 0) * 64 + (code[e] or 0)
        bytes[have + 1], bytes[have + 2], bytes[have + 3] = math.floor(v / 65536), math.floor(v / 256) % 256, v % 256
        have = have + 3
    end
    local want = c.frames * #c.bones * 6
    for i = 1, want, 6 do
        local q = {}
        for k = 0, 2 do
            local v = bytes[i + k * 2] + bytes[i + k * 2 + 1] * 256
            q[k + 1] = (v >= 32768 and v - 65536 or v) / 32767
        end
        keys[n + 1], keys[n + 2], keys[n + 3] = q[1], q[2], q[3]
        keys[n + 4] = math.sqrt(math.max(0.0, 1.0 - q[1] * q[1] - q[2] * q[2] - q[3] * q[3]))
        n = n + 4
    end
    local r = { name = name, fps = c.fps, frames = c.frames, seconds = (c.frames - 1) / c.fps, marks = c.marks, bones = {}, keys = keys, step = #c.bones * 4 }
    for i, b in ipairs(c.bones) do r.bones[b] = (i - 1) * 4 end
    c.ready, c.data = r, nil
    return r
end

-- how one bone is turned at the time t (seconds from the start); before and after the move its first and last turn
function M.turn(r, bone, t)
    local f = math.max(0.0, math.min(r.frames - 1.0, t * r.fps))
    local i = math.min(r.frames - 2, math.floor(f))
    local k = f - i
    local a = i * r.step + r.bones[bone]
    local b = a + r.step
    local q = r.keys
    local x, y, z, w = q[a + 1], q[a + 2], q[a + 3], q[a + 4]
    local g = x * q[b + 1] + y * q[b + 2] + z * q[b + 3] + w * q[b + 4] < 0.0 and -k or k
    x, y, z, w = x * (1.0 - k) + q[b + 1] * g, y * (1.0 - k) + q[b + 2] * g, z * (1.0 - k) + q[b + 3] * g, w * (1.0 - k) + q[b + 4] * g
    local n = 1.0 / math.sqrt(x * x + y * y + z * z + w * w)
    return x * n, y * n, z * n, w * n
end

return M
