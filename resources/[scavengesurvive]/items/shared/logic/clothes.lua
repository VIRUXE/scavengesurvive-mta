-- Clothes types (core/char/clothes.pwn, the DefineClothesType rows in core/server/init.pwn) and the Clothes item.
-- A Clothes item stores the skin it holds as data.skin. Items created without one (loot, drops, crafting, staff)
-- hold a type rolled from their own id with upstream's rule, so the client label and the server swap agree without
-- every creation path writing data; the first swap persists it. Upstream's canWearHats/canWearMasks columns are not
-- carried: every ped model wears gear through skins.lua (#72) and headgear skins have hatless twins (#75).
local M = {}

-- M.tr(text): a label word in the reader's language; the client sets it to lib lang.text, identity elsewhere
M.tr = function(s)
    return s
end
local function tr(s)
    return M.tr(s)
end

M.MALE, M.FEMALE = 0, 1
M.HOLD_MS = 3000

-- { model, name, gender, spawn chance }: upstream's rows in its order, then the port's
-- lang:begin
M.TYPES = {
    { 60, "Civilian", 0, 1.0 },
    { 170, "Civilian", 0, 1.0 },
    { 250, "Civilian", 0, 1.0 },
    { 188, "Civilian", 0, 1.0 },
    { 206, "Civilian", 0, 1.0 },
    { 44, "Civilian", 0, 1.0 },
    { 289, "Civilian", 0, 1.0 },
    { 50, "Mechanic", 0, 0.6 },
    { 254, "Biker", 0, 0.3 },
    { 283, "Cop", 0, 0.3 },
    { 287, "Military", 0, 0.2 },
    { 285, "S.W.A.T.", 0, 0.1 },
    { 294, "Triad", 0, 0.2 },
    { 101, "Southclaws", 0, 0.1 },
    { 156, "Morgan Freeman", 0, 0.01 },
    { 192, "Civilian", 1, 1.0 },
    { 93, "Civilian", 1, 1.0 },
    { 233, "Civilian", 1, 1.0 },
    { 193, "Civilian", 1, 1.0 },
    { 90, "Civilian", 1, 1.0 },
    { 190, "Civilian", 1, 1.0 },
    { 195, "Civilian", 1, 1.0 },
    { 41, "Civilian", 1, 1.0 },
    { 131, "Indian", 1, 0.6 },
    { 157, "Country", 1, 0.7 },
    { 201, "Country", 1, 0.7 },
    { 298, "Country", 1, 0.6 },
    { 191, "Military", 1, 0.2 },
    { 141, "Business", 1, 0.1 },
    -- Every other human ped model (port, 2026-11-29): civilians as likely as upstream's, criminals at half, gangs,
    -- cops, medics and firefighters at 0.3 and the story characters (MTA's special slots, CJ) at 0.05, each under
    -- the role it plays in the story. Gender is skins.lua's.
    { 0, "Grove Street", 0, 0.05 }, -- cj
    { 1, "Civilian", 0, 0.05 }, -- truth
    { 2, "Civilian", 0, 0.05 }, -- maccer
    { 3, "Cop", 0, 0.3 }, -- cdeput
    { 4, "Cop", 0, 0.3 }, -- sfpdm1
    { 5, "Civilian", 0, 0.05 }, -- bb
    { 6, "Civilian", 1, 1.0 }, -- wfycrp
    { 7, "Civilian", 0, 1.0 }, -- male01
    { 8, "Civilian", 0, 1.0 }, -- wmycd2
    { 9, "Civilian", 1, 1.0 }, -- bfori
    { 10, "Civilian", 1, 1.0 }, -- bfost
    { 11, "Civilian", 1, 1.0 }, -- vbfycrp
    { 12, "Civilian", 1, 1.0 }, -- bfyri
    { 13, "Civilian", 1, 1.0 }, -- bfyst
    { 14, "Civilian", 0, 1.0 }, -- bmori
    { 15, "Civilian", 0, 1.0 }, -- bmost
    { 16, "Civilian", 0, 1.0 }, -- bmyap
    { 17, "Civilian", 0, 1.0 }, -- bmybu
    { 18, "Civilian", 0, 1.0 }, -- bmybe
    { 19, "Civilian", 0, 1.0 }, -- bmydj
    { 20, "Civilian", 0, 1.0 }, -- bmyri
    { 21, "Criminal", 0, 0.5 }, -- bmycr
    { 22, "Civilian", 0, 1.0 }, -- bmyst
    { 23, "Civilian", 0, 1.0 }, -- wmybmx
    { 24, "Civilian", 0, 1.0 }, -- wbdyg1
    { 25, "Civilian", 0, 1.0 }, -- wbdyg2
    { 26, "Civilian", 0, 1.0 }, -- wmybp
    { 27, "Civilian", 0, 1.0 }, -- wmycon
    { 28, "Criminal", 0, 0.5 }, -- bmydrug
    { 29, "Criminal", 0, 0.5 }, -- wmydrug
    { 30, "Criminal", 0, 0.5 }, -- hmydrug
    { 31, "Civilian", 1, 1.0 }, -- dwfolc
    { 32, "Civilian", 0, 1.0 }, -- dwmolc1
    { 33, "Civilian", 0, 1.0 }, -- dwmolc2
    { 34, "Civilian", 0, 1.0 }, -- dwmylc1
    { 35, "Civilian", 0, 1.0 }, -- hmogar
    { 36, "Civilian", 0, 1.0 }, -- wmygol1
    { 37, "Civilian", 0, 1.0 }, -- wmygol2
    { 38, "Civilian", 1, 1.0 }, -- hfori
    { 39, "Civilian", 1, 1.0 }, -- hfost
    { 40, "Civilian", 1, 1.0 }, -- hfyri
    { 42, "Civilian", 1, 1.0 }, -- suzie
    { 43, "Civilian", 0, 1.0 }, -- hmori
    { 45, "Civilian", 0, 1.0 }, -- hmybe
    { 46, "Civilian", 0, 1.0 }, -- hmyri
    { 47, "Criminal", 0, 0.5 }, -- hmycr
    { 48, "Civilian", 0, 1.0 }, -- hmyst
    { 49, "Civilian", 0, 1.0 }, -- omokung
    { 51, "Civilian", 0, 1.0 }, -- bmymoun
    { 52, "Civilian", 0, 1.0 }, -- wmymoun
    { 53, "Civilian", 1, 1.0 }, -- ofori
    { 54, "Civilian", 1, 1.0 }, -- ofost
    { 55, "Civilian", 1, 1.0 }, -- ofyri
    { 56, "Civilian", 1, 1.0 }, -- ofyst
    { 57, "Civilian", 0, 1.0 }, -- omori
    { 58, "Civilian", 0, 1.0 }, -- omost
    { 59, "Civilian", 0, 1.0 }, -- omyri
    { 61, "Civilian", 0, 1.0 }, -- wmyplt
    { 62, "Civilian", 0, 1.0 }, -- wmopj
    { 63, "Civilian", 1, 1.0 }, -- bfypro
    { 64, "Civilian", 1, 1.0 }, -- hfypro
    { 65, "Civilian", 0, 1.0 }, -- vwmyap
    { 66, "Civilian", 0, 1.0 }, -- bmypol1
    { 67, "Civilian", 0, 1.0 }, -- bmypol2
    { 68, "Civilian", 0, 1.0 }, -- wmoprea
    { 69, "Civilian", 1, 1.0 }, -- sbfyst
    { 70, "Civilian", 0, 1.0 }, -- wmosci
    { 71, "Civilian", 0, 1.0 }, -- wmysgrd
    { 72, "Civilian", 0, 1.0 }, -- swmyhp1
    { 73, "Civilian", 0, 1.0 }, -- swmyhp2
    { 75, "Civilian", 1, 1.0 }, -- swfopro
    { 76, "Civilian", 1, 1.0 }, -- wfystew
    { 77, "Civilian", 0, 1.0 }, -- swmotr1
    { 78, "Civilian", 0, 1.0 }, -- wmotr1
    { 79, "Civilian", 0, 1.0 }, -- bmotr1
    { 80, "Civilian", 0, 1.0 }, -- vbmybox
    { 81, "Civilian", 0, 1.0 }, -- vwmybox
    { 82, "Civilian", 0, 1.0 }, -- vhmyelv
    { 83, "Civilian", 0, 1.0 }, -- vbmyelv
    { 84, "Civilian", 0, 1.0 }, -- vimyelv
    { 85, "Civilian", 1, 1.0 }, -- vwfypro
    { 86, "Civilian", 1, 1.0 }, -- vhfyst
    { 87, "Civilian", 1, 1.0 }, -- vwfyst1
    { 88, "Civilian", 1, 1.0 }, -- wfori
    { 89, "Civilian", 1, 1.0 }, -- wfost
    { 91, "Civilian", 1, 1.0 }, -- wfyri
    { 92, "Civilian", 1, 1.0 }, -- wfyro
    { 94, "Civilian", 0, 1.0 }, -- wmori
    { 95, "Civilian", 0, 1.0 }, -- wmost
    { 96, "Civilian", 0, 1.0 }, -- wmyjg
    { 97, "Civilian", 0, 1.0 }, -- wmylg
    { 98, "Civilian", 0, 1.0 }, -- wmyri
    { 99, "Civilian", 0, 1.0 }, -- wmyro
    { 100, "Criminal", 0, 0.5 }, -- wmycr
    { 102, "Ballas", 0, 0.3 }, -- ballas1
    { 103, "Ballas", 0, 0.3 }, -- ballas2
    { 104, "Ballas", 0, 0.3 }, -- ballas3
    { 105, "Grove Street", 0, 0.3 }, -- fam1
    { 106, "Grove Street", 0, 0.3 }, -- fam2
    { 107, "Grove Street", 0, 0.3 }, -- fam3
    { 108, "Vagos", 0, 0.3 }, -- lsv1
    { 109, "Vagos", 0, 0.3 }, -- lsv2
    { 110, "Vagos", 0, 0.3 }, -- lsv3
    { 111, "Mafia", 0, 0.3 }, -- maffa
    { 112, "Mafia", 0, 0.3 }, -- maffb
    { 113, "Mafia", 0, 0.3 }, -- mafboss
    { 114, "Aztecas", 0, 0.3 }, -- vla1
    { 115, "Aztecas", 0, 0.3 }, -- vla2
    { 116, "Aztecas", 0, 0.3 }, -- vla3
    { 117, "Triad", 0, 0.3 }, -- triada
    { 118, "Triad", 0, 0.3 }, -- triadb
    { 119, "Cop", 0, 0.3 }, -- lvpdm1
    { 120, "Triad", 0, 0.3 }, -- triboss
    { 121, "Da Nang", 0, 0.3 }, -- dnb1
    { 122, "Da Nang", 0, 0.3 }, -- dnb2
    { 123, "Da Nang", 0, 0.3 }, -- dnb3
    { 124, "Mafia", 0, 0.3 }, -- vmaff1
    { 125, "Mafia", 0, 0.3 }, -- vmaff2
    { 126, "Mafia", 0, 0.3 }, -- vmaff3
    { 127, "Mafia", 0, 0.3 }, -- vmaff4
    { 128, "Civilian", 0, 1.0 }, -- dnmylc
    { 129, "Civilian", 1, 1.0 }, -- dnfolc1
    { 130, "Civilian", 1, 1.0 }, -- dnfolc2
    { 132, "Civilian", 0, 1.0 }, -- dnmolc1
    { 133, "Civilian", 0, 1.0 }, -- dnmolc2
    { 134, "Civilian", 0, 1.0 }, -- sbmotr2
    { 135, "Civilian", 0, 1.0 }, -- swmotr2
    { 136, "Civilian", 0, 1.0 }, -- sbmytr3
    { 137, "Civilian", 0, 1.0 }, -- swmotr3
    { 138, "Civilian", 1, 1.0 }, -- wfybe
    { 139, "Civilian", 1, 1.0 }, -- bfybe
    { 140, "Civilian", 1, 1.0 }, -- hfybe
    { 142, "Civilian", 0, 1.0 }, -- sbmyst
    { 143, "Criminal", 0, 0.5 }, -- sbmycr
    { 144, "Criminal", 0, 0.5 }, -- bmycg
    { 145, "Civilian", 1, 1.0 }, -- wfycrk
    { 146, "Criminal", 0, 0.5 }, -- hmycm
    { 147, "Civilian", 0, 1.0 }, -- wmybu
    { 148, "Civilian", 1, 1.0 }, -- bfybu
    { 150, "Civilian", 1, 1.0 }, -- wfybu
    { 151, "Civilian", 1, 1.0 }, -- dwfylc1
    { 152, "Civilian", 1, 1.0 }, -- wfypro
    { 153, "Civilian", 0, 1.0 }, -- wmyconb
    { 154, "Civilian", 0, 1.0 }, -- wmybe
    { 155, "Civilian", 0, 1.0 }, -- wmypizz
    { 158, "Civilian", 0, 1.0 }, -- cwmofr
    { 159, "Civilian", 0, 1.0 }, -- cwmohb1
    { 160, "Civilian", 0, 1.0 }, -- cwmohb2
    { 161, "Civilian", 0, 1.0 }, -- cwmyfr
    { 162, "Civilian", 0, 1.0 }, -- cwmyhb1
    { 163, "Civilian", 0, 1.0 }, -- bmyboun
    { 164, "Civilian", 0, 1.0 }, -- wmyboun
    { 165, "Civilian", 0, 1.0 }, -- wmomib
    { 166, "Civilian", 0, 1.0 }, -- bmymib
    { 167, "Civilian", 0, 1.0 }, -- wmybell
    { 168, "Civilian", 0, 1.0 }, -- bmochil
    { 169, "Civilian", 1, 1.0 }, -- sofyri
    { 171, "Civilian", 0, 1.0 }, -- vwmybjd
    { 172, "Civilian", 1, 1.0 }, -- vwfycrp
    { 173, "Rifa", 0, 0.3 }, -- sfr1
    { 174, "Rifa", 0, 0.3 }, -- sfr2
    { 175, "Rifa", 0, 0.3 }, -- sfr3
    { 176, "Civilian", 0, 1.0 }, -- bmybar
    { 177, "Civilian", 0, 1.0 }, -- wmybar
    { 178, "Civilian", 1, 1.0 }, -- wfysex
    { 179, "Civilian", 0, 1.0 }, -- wmyammo
    { 180, "Civilian", 0, 1.0 }, -- bmytatt
    { 181, "Criminal", 0, 0.5 }, -- vwmycr
    { 182, "Civilian", 0, 1.0 }, -- vbmocd
    { 183, "Criminal", 0, 0.5 }, -- vbmycr
    { 184, "Criminal", 0, 0.5 }, -- vhmycr
    { 185, "Civilian", 0, 1.0 }, -- sbmyri
    { 186, "Civilian", 0, 1.0 }, -- somyri
    { 187, "Civilian", 0, 1.0 }, -- somybu
    { 189, "Civilian", 0, 1.0 }, -- wmyva
    { 194, "Civilian", 1, 1.0 }, -- crogrl3
    { 196, "Civilian", 1, 1.0 }, -- cwfofr
    { 197, "Civilian", 1, 1.0 }, -- cwfohb
    { 198, "Civilian", 1, 1.0 }, -- cwfyfr1
    { 199, "Civilian", 1, 1.0 }, -- cwfyfr2
    { 200, "Civilian", 0, 1.0 }, -- cwmyhb2
    { 202, "Civilian", 0, 1.0 }, -- dwmylc2
    { 203, "Civilian", 0, 1.0 }, -- omykara
    { 204, "Civilian", 0, 1.0 }, -- wmykara
    { 205, "Civilian", 1, 1.0 }, -- wfyburg
    { 207, "Civilian", 1, 1.0 }, -- vhfypro
    { 209, "Civilian", 0, 1.0 }, -- omonood
    { 210, "Civilian", 0, 1.0 }, -- omoboat
    { 211, "Civilian", 1, 1.0 }, -- wfyclot
    { 212, "Civilian", 0, 1.0 }, -- vwmotr1
    { 213, "Civilian", 0, 1.0 }, -- vwmotr2
    { 214, "Civilian", 1, 1.0 }, -- vwfywai
    { 215, "Civilian", 1, 1.0 }, -- sbfori
    { 216, "Civilian", 1, 1.0 }, -- swfyri
    { 217, "Civilian", 0, 1.0 }, -- wmyclot
    { 218, "Civilian", 1, 1.0 }, -- sbfost
    { 219, "Civilian", 1, 1.0 }, -- sbfyri
    { 220, "Civilian", 0, 1.0 }, -- sbmocd
    { 221, "Civilian", 0, 1.0 }, -- sbmori
    { 222, "Civilian", 0, 1.0 }, -- sbmost
    { 223, "Criminal", 0, 0.5 }, -- shmycr
    { 224, "Civilian", 1, 1.0 }, -- sofori
    { 225, "Civilian", 1, 1.0 }, -- sofost
    { 226, "Civilian", 1, 1.0 }, -- sofyst
    { 227, "Civilian", 0, 1.0 }, -- somobu
    { 228, "Civilian", 0, 1.0 }, -- somori
    { 229, "Civilian", 0, 1.0 }, -- somost
    { 230, "Civilian", 0, 1.0 }, -- swmotr5
    { 231, "Civilian", 1, 1.0 }, -- swfori
    { 232, "Civilian", 1, 1.0 }, -- swfost
    { 234, "Civilian", 0, 1.0 }, -- swmocd
    { 235, "Civilian", 0, 1.0 }, -- swmori
    { 236, "Civilian", 0, 1.0 }, -- swmost
    { 237, "Civilian", 1, 1.0 }, -- shfypro
    { 238, "Civilian", 1, 1.0 }, -- sbfypro
    { 239, "Civilian", 0, 1.0 }, -- swmotr4
    { 240, "Civilian", 0, 1.0 }, -- swmyri
    { 241, "Civilian", 0, 1.0 }, -- smyst
    { 242, "Civilian", 0, 1.0 }, -- smyst2
    { 243, "Civilian", 1, 1.0 }, -- sfypro
    { 244, "Civilian", 1, 1.0 }, -- vbfyst2
    { 245, "Civilian", 1, 1.0 }, -- vbfypro
    { 246, "Civilian", 1, 1.0 }, -- vhfyst3
    { 247, "Civilian", 0, 1.0 }, -- bikera
    { 248, "Civilian", 0, 1.0 }, -- bikerb
    { 249, "Civilian", 0, 1.0 }, -- bmypimp
    { 251, "Civilian", 1, 1.0 }, -- wfylg
    { 252, "Civilian", 0, 1.0 }, -- wmyva2
    { 253, "Civilian", 0, 1.0 }, -- bmosec
    { 255, "Civilian", 0, 1.0 }, -- wmych
    { 256, "Civilian", 1, 1.0 }, -- sbfystr
    { 257, "Civilian", 1, 1.0 }, -- swfystr
    { 258, "Civilian", 0, 1.0 }, -- heck1
    { 259, "Civilian", 0, 1.0 }, -- heck2
    { 260, "Civilian", 0, 1.0 }, -- bmycon
    { 261, "Civilian", 0, 1.0 }, -- wmycd1
    { 262, "Civilian", 0, 1.0 }, -- bmocd
    { 263, "Civilian", 1, 1.0 }, -- vwfywa2
    { 264, "Civilian", 0, 1.0 }, -- wmoice
    { 265, "Cop", 0, 0.05 }, -- tenpen
    { 266, "Cop", 0, 0.05 }, -- pulaski
    { 267, "Cop", 0, 0.05 }, -- hern
    { 268, "Civilian", 0, 0.05 }, -- dwayne
    { 269, "Grove Street", 0, 0.05 }, -- smoke
    { 270, "Grove Street", 0, 0.05 }, -- sweet
    { 271, "Grove Street", 0, 0.05 }, -- ryder
    { 272, "Mafia", 0, 0.05 }, -- forelli
    { 273, "Civilian", 0, 1.0 }, -- mediatr
    { 274, "Medic", 0, 0.3 }, -- laemt1
    { 275, "Medic", 0, 0.3 }, -- lvemt1
    { 276, "Medic", 0, 0.3 }, -- sfemt1
    { 277, "Firefighter", 0, 0.3 }, -- lafd1
    { 278, "Firefighter", 0, 0.3 }, -- lvfd1
    { 279, "Firefighter", 0, 0.3 }, -- sffd1
    { 280, "Cop", 0, 0.3 }, -- lapd1
    { 281, "Cop", 0, 0.3 }, -- sfpd1
    { 282, "Cop", 0, 0.3 }, -- lvpd1
    { 284, "Cop", 0, 0.3 }, -- lapdm1
    { 286, "Cop", 0, 0.3 }, -- fbi
    { 288, "Cop", 0, 0.3 }, -- dsher
    { 290, "Business", 0, 0.05 }, -- rose (Ken Rosenberg)
    { 291, "Business", 0, 0.05 }, -- paul
    { 292, "Aztecas", 0, 0.05 }, -- cesar
    { 293, "Grove Street", 0, 0.05 }, -- ogloc
    { 295, "Business", 0, 0.05 }, -- torino
    { 296, "Business", 0, 0.05 }, -- jizzy
    { 297, "Civilian", 0, 0.05 }, -- maddogg
    { 299, "Civilian", 0, 0.05 }, -- claude
    { 300, "Grove Street", 0, 0.05 }, -- ryder2
    { 301, "Grove Street", 0, 0.05 }, -- ryder3
    { 302, "Grove Street", 0, 0.05 }, -- emmet
    { 303, "Business", 0, 0.05 }, -- andre
    { 304, "Civilian", 1, 0.05 }, -- kendl
    { 305, "Civilian", 0, 0.05 }, -- jethro
    { 306, "Civilian", 0, 0.05 }, -- zero
    { 307, "Rifa", 0, 0.05 }, -- tbone
    { 308, "Mafia", 0, 0.05 }, -- sindaco
    { 309, "Civilian", 0, 0.05 }, -- janitor
    { 310, "Civilian", 0, 0.05 }, -- bbthin
    { 311, "Grove Street", 0, 0.05 }, -- smokev
    { 312, "Civilian", 0, 0.05 }, -- psycho
}
-- lang:end

local byModel = {}
for _, row in ipairs(M.TYPES) do
    byModel[row[1]] = row
end

function M.isClothesSkin(model)
    return byModel[tonumber(model)] ~= nil
end

-- gender of a clothes skin, nil for a model outside the table
function M.gender(model)
    local row = byModel[tonumber(model)]
    return row and row[3] or nil
end

-- "Male Civilian"; a skin outside the table (an older character's) is plain "Male Clothes"
function M.label(model, female)
    local row = byModel[tonumber(model)]
    local isFemale = row and row[3] == M.FEMALE or (not row and female == true)
    return string.format(isFemale and tr("Female %s") or tr("Male %s"), tr(row and row[2] or "Clothes"))
end

-- Upstream OnItemCreate: every type passes its spawn chance, one of the passes is picked. gender limits the rows
-- (spawn skins); rand() returns [0, 1), randInt(n) an integer in [1, n].
function M.roll(rand, randInt, gender)
    local passed = {}
    for _, row in ipairs(M.TYPES) do
        if (gender == nil or row[3] == gender) and rand() < row[4] then
            passed[#passed + 1] = row[1]
        end
    end
    if #passed == 0 then
        return gender == M.FEMALE and 192 or 60
    end
    return passed[randInt(#passed)]
end

-- Park-Miller generator seeded by the item id: stays exact in Lua 5.1 doubles (16807 * 2^31 < 2^53)
function M.seeded(seed)
    local s = (math.floor(tonumber(seed) or 0) % 2147483646) + 1
    local function rand()
        s = (16807 * s) % 2147483647
        return (s - 1) / 2147483646
    end
    local function randInt(n)
        return math.min(n, math.floor(rand() * n) + 1)
    end
    return rand, randInt
end

-- the skin a Clothes item holds: its stored data.skin, else the type rolled from its id
function M.skinFor(itemId, data)
    local stored = type(data) == "table" and tonumber(data.skin) or nil
    if stored then
        return stored
    end
    local rand, randInt = M.seeded(itemId)
    return M.roll(rand, randInt)
end

return M
