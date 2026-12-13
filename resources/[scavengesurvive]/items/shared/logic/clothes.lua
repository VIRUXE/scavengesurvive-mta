-- Clothes types (core/char/clothes.pwn, the DefineClothesType rows in core/server/init.pwn) and the Clothes item.
-- A Clothes item stores the skin it holds as data.skin. Items created without one (loot, drops, crafting, staff)
-- hold a type rolled from their own id with upstream's rule, so the client label and the server swap agree without
-- every creation path writing data; the first swap persists it. Upstream's canWearHats/canWearMasks columns are not
-- carried: every ped model wears gear through skins.lua (#72) and headgear skins have hatless twins (#75).
local M = {}

-- M.tr(key): a label word in the reader's language; the client sets it to lib lang.text, the server to English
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
    { 60, "items.outfit.civilian", 0, 1.0 },
    { 170, "items.outfit.civilian", 0, 1.0 },
    { 250, "items.outfit.civilian", 0, 1.0 },
    { 188, "items.outfit.civilian", 0, 1.0 },
    { 206, "items.outfit.civilian", 0, 1.0 },
    { 44, "items.outfit.civilian", 0, 1.0 },
    { 289, "items.outfit.civilian", 0, 1.0 },
    { 50, "items.outfit.mechanic", 0, 0.6 },
    { 254, "items.outfit.biker", 0, 0.3 },
    { 283, "items.outfit.cop", 0, 0.3 },
    { 287, "items.outfit.military", 0, 0.2 },
    { 285, "items.outfit.swat", 0, 0.1 },
    { 294, "items.outfit.triad", 0, 0.2 },
    { 101, "items.outfit.southclaws", 0, 0.1 },
    { 156, "items.outfit.morganFreeman", 0, 0.01 },
    { 192, "items.outfit.civilian", 1, 1.0 },
    { 93, "items.outfit.civilian", 1, 1.0 },
    { 233, "items.outfit.civilian", 1, 1.0 },
    { 193, "items.outfit.civilian", 1, 1.0 },
    { 90, "items.outfit.civilian", 1, 1.0 },
    { 190, "items.outfit.civilian", 1, 1.0 },
    { 195, "items.outfit.civilian", 1, 1.0 },
    { 41, "items.outfit.civilian", 1, 1.0 },
    { 131, "items.outfit.indian", 1, 0.6 },
    { 157, "items.outfit.country", 1, 0.7 },
    { 201, "items.outfit.country", 1, 0.7 },
    { 298, "items.outfit.country", 1, 0.6 },
    { 191, "items.outfit.military", 1, 0.2 },
    { 141, "items.outfit.business", 1, 0.1 },
    -- Every other human ped model (port, 2026-11-29): civilians as likely as upstream's, criminals at half, gangs,
    -- cops, medics and firefighters at 0.3 and the story characters (MTA's special slots, CJ) at 0.05, each under
    -- the role it plays in the story. Gender is skins.lua's.
    { 0, "items.outfit.groveStreet", 0, 0.05 }, -- cj
    { 1, "items.outfit.civilian", 0, 0.05 }, -- truth
    { 2, "items.outfit.civilian", 0, 0.05 }, -- maccer
    { 3, "items.outfit.cop", 0, 0.3 }, -- cdeput
    { 4, "items.outfit.cop", 0, 0.3 }, -- sfpdm1
    { 5, "items.outfit.civilian", 0, 0.05 }, -- bb
    { 6, "items.outfit.civilian", 1, 1.0 }, -- wfycrp
    { 7, "items.outfit.civilian", 0, 1.0 }, -- male01
    { 8, "items.outfit.civilian", 0, 1.0 }, -- wmycd2
    { 9, "items.outfit.civilian", 1, 1.0 }, -- bfori
    { 10, "items.outfit.civilian", 1, 1.0 }, -- bfost
    { 11, "items.outfit.civilian", 1, 1.0 }, -- vbfycrp
    { 12, "items.outfit.civilian", 1, 1.0 }, -- bfyri
    { 13, "items.outfit.civilian", 1, 1.0 }, -- bfyst
    { 14, "items.outfit.civilian", 0, 1.0 }, -- bmori
    { 15, "items.outfit.civilian", 0, 1.0 }, -- bmost
    { 16, "items.outfit.civilian", 0, 1.0 }, -- bmyap
    { 17, "items.outfit.civilian", 0, 1.0 }, -- bmybu
    { 18, "items.outfit.civilian", 0, 1.0 }, -- bmybe
    { 19, "items.outfit.civilian", 0, 1.0 }, -- bmydj
    { 20, "items.outfit.civilian", 0, 1.0 }, -- bmyri
    { 21, "items.outfit.criminal", 0, 0.5 }, -- bmycr
    { 22, "items.outfit.civilian", 0, 1.0 }, -- bmyst
    { 23, "items.outfit.civilian", 0, 1.0 }, -- wmybmx
    { 24, "items.outfit.civilian", 0, 1.0 }, -- wbdyg1
    { 25, "items.outfit.civilian", 0, 1.0 }, -- wbdyg2
    { 26, "items.outfit.civilian", 0, 1.0 }, -- wmybp
    { 27, "items.outfit.civilian", 0, 1.0 }, -- wmycon
    { 28, "items.outfit.criminal", 0, 0.5 }, -- bmydrug
    { 29, "items.outfit.criminal", 0, 0.5 }, -- wmydrug
    { 30, "items.outfit.criminal", 0, 0.5 }, -- hmydrug
    { 31, "items.outfit.civilian", 1, 1.0 }, -- dwfolc
    { 32, "items.outfit.civilian", 0, 1.0 }, -- dwmolc1
    { 33, "items.outfit.civilian", 0, 1.0 }, -- dwmolc2
    { 34, "items.outfit.civilian", 0, 1.0 }, -- dwmylc1
    { 35, "items.outfit.civilian", 0, 1.0 }, -- hmogar
    { 36, "items.outfit.civilian", 0, 1.0 }, -- wmygol1
    { 37, "items.outfit.civilian", 0, 1.0 }, -- wmygol2
    { 38, "items.outfit.civilian", 1, 1.0 }, -- hfori
    { 39, "items.outfit.civilian", 1, 1.0 }, -- hfost
    { 40, "items.outfit.civilian", 1, 1.0 }, -- hfyri
    { 42, "items.outfit.civilian", 1, 1.0 }, -- suzie
    { 43, "items.outfit.civilian", 0, 1.0 }, -- hmori
    { 45, "items.outfit.civilian", 0, 1.0 }, -- hmybe
    { 46, "items.outfit.civilian", 0, 1.0 }, -- hmyri
    { 47, "items.outfit.criminal", 0, 0.5 }, -- hmycr
    { 48, "items.outfit.civilian", 0, 1.0 }, -- hmyst
    { 49, "items.outfit.civilian", 0, 1.0 }, -- omokung
    { 51, "items.outfit.civilian", 0, 1.0 }, -- bmymoun
    { 52, "items.outfit.civilian", 0, 1.0 }, -- wmymoun
    { 53, "items.outfit.civilian", 1, 1.0 }, -- ofori
    { 54, "items.outfit.civilian", 1, 1.0 }, -- ofost
    { 55, "items.outfit.civilian", 1, 1.0 }, -- ofyri
    { 56, "items.outfit.civilian", 1, 1.0 }, -- ofyst
    { 57, "items.outfit.civilian", 0, 1.0 }, -- omori
    { 58, "items.outfit.civilian", 0, 1.0 }, -- omost
    { 59, "items.outfit.civilian", 0, 1.0 }, -- omyri
    { 61, "items.outfit.civilian", 0, 1.0 }, -- wmyplt
    { 62, "items.outfit.civilian", 0, 1.0 }, -- wmopj
    { 63, "items.outfit.civilian", 1, 1.0 }, -- bfypro
    { 64, "items.outfit.civilian", 1, 1.0 }, -- hfypro
    { 65, "items.outfit.civilian", 0, 1.0 }, -- vwmyap
    { 66, "items.outfit.civilian", 0, 1.0 }, -- bmypol1
    { 67, "items.outfit.civilian", 0, 1.0 }, -- bmypol2
    { 68, "items.outfit.civilian", 0, 1.0 }, -- wmoprea
    { 69, "items.outfit.civilian", 1, 1.0 }, -- sbfyst
    { 70, "items.outfit.civilian", 0, 1.0 }, -- wmosci
    { 71, "items.outfit.civilian", 0, 1.0 }, -- wmysgrd
    { 72, "items.outfit.civilian", 0, 1.0 }, -- swmyhp1
    { 73, "items.outfit.civilian", 0, 1.0 }, -- swmyhp2
    { 75, "items.outfit.civilian", 1, 1.0 }, -- swfopro
    { 76, "items.outfit.civilian", 1, 1.0 }, -- wfystew
    { 77, "items.outfit.civilian", 0, 1.0 }, -- swmotr1
    { 78, "items.outfit.civilian", 0, 1.0 }, -- wmotr1
    { 79, "items.outfit.civilian", 0, 1.0 }, -- bmotr1
    { 80, "items.outfit.civilian", 0, 1.0 }, -- vbmybox
    { 81, "items.outfit.civilian", 0, 1.0 }, -- vwmybox
    { 82, "items.outfit.civilian", 0, 1.0 }, -- vhmyelv
    { 83, "items.outfit.civilian", 0, 1.0 }, -- vbmyelv
    { 84, "items.outfit.civilian", 0, 1.0 }, -- vimyelv
    { 85, "items.outfit.civilian", 1, 1.0 }, -- vwfypro
    { 86, "items.outfit.civilian", 1, 1.0 }, -- vhfyst
    { 87, "items.outfit.civilian", 1, 1.0 }, -- vwfyst1
    { 88, "items.outfit.civilian", 1, 1.0 }, -- wfori
    { 89, "items.outfit.civilian", 1, 1.0 }, -- wfost
    { 91, "items.outfit.civilian", 1, 1.0 }, -- wfyri
    { 92, "items.outfit.civilian", 1, 1.0 }, -- wfyro
    { 94, "items.outfit.civilian", 0, 1.0 }, -- wmori
    { 95, "items.outfit.civilian", 0, 1.0 }, -- wmost
    { 96, "items.outfit.civilian", 0, 1.0 }, -- wmyjg
    { 97, "items.outfit.civilian", 0, 1.0 }, -- wmylg
    { 98, "items.outfit.civilian", 0, 1.0 }, -- wmyri
    { 99, "items.outfit.civilian", 0, 1.0 }, -- wmyro
    { 100, "items.outfit.criminal", 0, 0.5 }, -- wmycr
    { 102, "items.outfit.ballas", 0, 0.3 }, -- ballas1
    { 103, "items.outfit.ballas", 0, 0.3 }, -- ballas2
    { 104, "items.outfit.ballas", 0, 0.3 }, -- ballas3
    { 105, "items.outfit.groveStreet", 0, 0.3 }, -- fam1
    { 106, "items.outfit.groveStreet", 0, 0.3 }, -- fam2
    { 107, "items.outfit.groveStreet", 0, 0.3 }, -- fam3
    { 108, "items.outfit.vagos", 0, 0.3 }, -- lsv1
    { 109, "items.outfit.vagos", 0, 0.3 }, -- lsv2
    { 110, "items.outfit.vagos", 0, 0.3 }, -- lsv3
    { 111, "items.outfit.mafia", 0, 0.3 }, -- maffa
    { 112, "items.outfit.mafia", 0, 0.3 }, -- maffb
    { 113, "items.outfit.mafia", 0, 0.3 }, -- mafboss
    { 114, "items.outfit.aztecas", 0, 0.3 }, -- vla1
    { 115, "items.outfit.aztecas", 0, 0.3 }, -- vla2
    { 116, "items.outfit.aztecas", 0, 0.3 }, -- vla3
    { 117, "items.outfit.triad", 0, 0.3 }, -- triada
    { 118, "items.outfit.triad", 0, 0.3 }, -- triadb
    { 119, "items.outfit.cop", 0, 0.3 }, -- lvpdm1
    { 120, "items.outfit.triad", 0, 0.3 }, -- triboss
    { 121, "items.outfit.daNang", 0, 0.3 }, -- dnb1
    { 122, "items.outfit.daNang", 0, 0.3 }, -- dnb2
    { 123, "items.outfit.daNang", 0, 0.3 }, -- dnb3
    { 124, "items.outfit.mafia", 0, 0.3 }, -- vmaff1
    { 125, "items.outfit.mafia", 0, 0.3 }, -- vmaff2
    { 126, "items.outfit.mafia", 0, 0.3 }, -- vmaff3
    { 127, "items.outfit.mafia", 0, 0.3 }, -- vmaff4
    { 128, "items.outfit.civilian", 0, 1.0 }, -- dnmylc
    { 129, "items.outfit.civilian", 1, 1.0 }, -- dnfolc1
    { 130, "items.outfit.civilian", 1, 1.0 }, -- dnfolc2
    { 132, "items.outfit.civilian", 0, 1.0 }, -- dnmolc1
    { 133, "items.outfit.civilian", 0, 1.0 }, -- dnmolc2
    { 134, "items.outfit.civilian", 0, 1.0 }, -- sbmotr2
    { 135, "items.outfit.civilian", 0, 1.0 }, -- swmotr2
    { 136, "items.outfit.civilian", 0, 1.0 }, -- sbmytr3
    { 137, "items.outfit.civilian", 0, 1.0 }, -- swmotr3
    { 138, "items.outfit.civilian", 1, 1.0 }, -- wfybe
    { 139, "items.outfit.civilian", 1, 1.0 }, -- bfybe
    { 140, "items.outfit.civilian", 1, 1.0 }, -- hfybe
    { 142, "items.outfit.civilian", 0, 1.0 }, -- sbmyst
    { 143, "items.outfit.criminal", 0, 0.5 }, -- sbmycr
    { 144, "items.outfit.criminal", 0, 0.5 }, -- bmycg
    { 145, "items.outfit.civilian", 1, 1.0 }, -- wfycrk
    { 146, "items.outfit.criminal", 0, 0.5 }, -- hmycm
    { 147, "items.outfit.civilian", 0, 1.0 }, -- wmybu
    { 148, "items.outfit.civilian", 1, 1.0 }, -- bfybu
    { 150, "items.outfit.civilian", 1, 1.0 }, -- wfybu
    { 151, "items.outfit.civilian", 1, 1.0 }, -- dwfylc1
    { 152, "items.outfit.civilian", 1, 1.0 }, -- wfypro
    { 153, "items.outfit.civilian", 0, 1.0 }, -- wmyconb
    { 154, "items.outfit.civilian", 0, 1.0 }, -- wmybe
    { 155, "items.outfit.civilian", 0, 1.0 }, -- wmypizz
    { 158, "items.outfit.civilian", 0, 1.0 }, -- cwmofr
    { 159, "items.outfit.civilian", 0, 1.0 }, -- cwmohb1
    { 160, "items.outfit.civilian", 0, 1.0 }, -- cwmohb2
    { 161, "items.outfit.civilian", 0, 1.0 }, -- cwmyfr
    { 162, "items.outfit.civilian", 0, 1.0 }, -- cwmyhb1
    { 163, "items.outfit.civilian", 0, 1.0 }, -- bmyboun
    { 164, "items.outfit.civilian", 0, 1.0 }, -- wmyboun
    { 165, "items.outfit.civilian", 0, 1.0 }, -- wmomib
    { 166, "items.outfit.civilian", 0, 1.0 }, -- bmymib
    { 167, "items.outfit.civilian", 0, 1.0 }, -- wmybell
    { 168, "items.outfit.civilian", 0, 1.0 }, -- bmochil
    { 169, "items.outfit.civilian", 1, 1.0 }, -- sofyri
    { 171, "items.outfit.civilian", 0, 1.0 }, -- vwmybjd
    { 172, "items.outfit.civilian", 1, 1.0 }, -- vwfycrp
    { 173, "items.outfit.rifa", 0, 0.3 }, -- sfr1
    { 174, "items.outfit.rifa", 0, 0.3 }, -- sfr2
    { 175, "items.outfit.rifa", 0, 0.3 }, -- sfr3
    { 176, "items.outfit.civilian", 0, 1.0 }, -- bmybar
    { 177, "items.outfit.civilian", 0, 1.0 }, -- wmybar
    { 178, "items.outfit.civilian", 1, 1.0 }, -- wfysex
    { 179, "items.outfit.civilian", 0, 1.0 }, -- wmyammo
    { 180, "items.outfit.civilian", 0, 1.0 }, -- bmytatt
    { 181, "items.outfit.criminal", 0, 0.5 }, -- vwmycr
    { 182, "items.outfit.civilian", 0, 1.0 }, -- vbmocd
    { 183, "items.outfit.criminal", 0, 0.5 }, -- vbmycr
    { 184, "items.outfit.criminal", 0, 0.5 }, -- vhmycr
    { 185, "items.outfit.civilian", 0, 1.0 }, -- sbmyri
    { 186, "items.outfit.civilian", 0, 1.0 }, -- somyri
    { 187, "items.outfit.civilian", 0, 1.0 }, -- somybu
    { 189, "items.outfit.civilian", 0, 1.0 }, -- wmyva
    { 194, "items.outfit.civilian", 1, 1.0 }, -- crogrl3
    { 196, "items.outfit.civilian", 1, 1.0 }, -- cwfofr
    { 197, "items.outfit.civilian", 1, 1.0 }, -- cwfohb
    { 198, "items.outfit.civilian", 1, 1.0 }, -- cwfyfr1
    { 199, "items.outfit.civilian", 1, 1.0 }, -- cwfyfr2
    { 200, "items.outfit.civilian", 0, 1.0 }, -- cwmyhb2
    { 202, "items.outfit.civilian", 0, 1.0 }, -- dwmylc2
    { 203, "items.outfit.civilian", 0, 1.0 }, -- omykara
    { 204, "items.outfit.civilian", 0, 1.0 }, -- wmykara
    { 205, "items.outfit.civilian", 1, 1.0 }, -- wfyburg
    { 207, "items.outfit.civilian", 1, 1.0 }, -- vhfypro
    { 209, "items.outfit.civilian", 0, 1.0 }, -- omonood
    { 210, "items.outfit.civilian", 0, 1.0 }, -- omoboat
    { 211, "items.outfit.civilian", 1, 1.0 }, -- wfyclot
    { 212, "items.outfit.civilian", 0, 1.0 }, -- vwmotr1
    { 213, "items.outfit.civilian", 0, 1.0 }, -- vwmotr2
    { 214, "items.outfit.civilian", 1, 1.0 }, -- vwfywai
    { 215, "items.outfit.civilian", 1, 1.0 }, -- sbfori
    { 216, "items.outfit.civilian", 1, 1.0 }, -- swfyri
    { 217, "items.outfit.civilian", 0, 1.0 }, -- wmyclot
    { 218, "items.outfit.civilian", 1, 1.0 }, -- sbfost
    { 219, "items.outfit.civilian", 1, 1.0 }, -- sbfyri
    { 220, "items.outfit.civilian", 0, 1.0 }, -- sbmocd
    { 221, "items.outfit.civilian", 0, 1.0 }, -- sbmori
    { 222, "items.outfit.civilian", 0, 1.0 }, -- sbmost
    { 223, "items.outfit.criminal", 0, 0.5 }, -- shmycr
    { 224, "items.outfit.civilian", 1, 1.0 }, -- sofori
    { 225, "items.outfit.civilian", 1, 1.0 }, -- sofost
    { 226, "items.outfit.civilian", 1, 1.0 }, -- sofyst
    { 227, "items.outfit.civilian", 0, 1.0 }, -- somobu
    { 228, "items.outfit.civilian", 0, 1.0 }, -- somori
    { 229, "items.outfit.civilian", 0, 1.0 }, -- somost
    { 230, "items.outfit.civilian", 0, 1.0 }, -- swmotr5
    { 231, "items.outfit.civilian", 1, 1.0 }, -- swfori
    { 232, "items.outfit.civilian", 1, 1.0 }, -- swfost
    { 234, "items.outfit.civilian", 0, 1.0 }, -- swmocd
    { 235, "items.outfit.civilian", 0, 1.0 }, -- swmori
    { 236, "items.outfit.civilian", 0, 1.0 }, -- swmost
    { 237, "items.outfit.civilian", 1, 1.0 }, -- shfypro
    { 238, "items.outfit.civilian", 1, 1.0 }, -- sbfypro
    { 239, "items.outfit.civilian", 0, 1.0 }, -- swmotr4
    { 240, "items.outfit.civilian", 0, 1.0 }, -- swmyri
    { 241, "items.outfit.civilian", 0, 1.0 }, -- smyst
    { 242, "items.outfit.civilian", 0, 1.0 }, -- smyst2
    { 243, "items.outfit.civilian", 1, 1.0 }, -- sfypro
    { 244, "items.outfit.civilian", 1, 1.0 }, -- vbfyst2
    { 245, "items.outfit.civilian", 1, 1.0 }, -- vbfypro
    { 246, "items.outfit.civilian", 1, 1.0 }, -- vhfyst3
    { 247, "items.outfit.civilian", 0, 1.0 }, -- bikera
    { 248, "items.outfit.civilian", 0, 1.0 }, -- bikerb
    { 249, "items.outfit.civilian", 0, 1.0 }, -- bmypimp
    { 251, "items.outfit.civilian", 1, 1.0 }, -- wfylg
    { 252, "items.outfit.civilian", 0, 1.0 }, -- wmyva2
    { 253, "items.outfit.civilian", 0, 1.0 }, -- bmosec
    { 255, "items.outfit.civilian", 0, 1.0 }, -- wmych
    { 256, "items.outfit.civilian", 1, 1.0 }, -- sbfystr
    { 257, "items.outfit.civilian", 1, 1.0 }, -- swfystr
    { 258, "items.outfit.civilian", 0, 1.0 }, -- heck1
    { 259, "items.outfit.civilian", 0, 1.0 }, -- heck2
    { 260, "items.outfit.civilian", 0, 1.0 }, -- bmycon
    { 261, "items.outfit.civilian", 0, 1.0 }, -- wmycd1
    { 262, "items.outfit.civilian", 0, 1.0 }, -- bmocd
    { 263, "items.outfit.civilian", 1, 1.0 }, -- vwfywa2
    { 264, "items.outfit.civilian", 0, 1.0 }, -- wmoice
    { 265, "items.outfit.cop", 0, 0.05 }, -- tenpen
    { 266, "items.outfit.cop", 0, 0.05 }, -- pulaski
    { 267, "items.outfit.cop", 0, 0.05 }, -- hern
    { 268, "items.outfit.civilian", 0, 0.05 }, -- dwayne
    { 269, "items.outfit.groveStreet", 0, 0.05 }, -- smoke
    { 270, "items.outfit.groveStreet", 0, 0.05 }, -- sweet
    { 271, "items.outfit.groveStreet", 0, 0.05 }, -- ryder
    { 272, "items.outfit.mafia", 0, 0.05 }, -- forelli
    { 273, "items.outfit.civilian", 0, 1.0 }, -- mediatr
    { 274, "items.outfit.medic", 0, 0.3 }, -- laemt1
    { 275, "items.outfit.medic", 0, 0.3 }, -- lvemt1
    { 276, "items.outfit.medic", 0, 0.3 }, -- sfemt1
    { 277, "items.outfit.firefighter", 0, 0.3 }, -- lafd1
    { 278, "items.outfit.firefighter", 0, 0.3 }, -- lvfd1
    { 279, "items.outfit.firefighter", 0, 0.3 }, -- sffd1
    { 280, "items.outfit.cop", 0, 0.3 }, -- lapd1
    { 281, "items.outfit.cop", 0, 0.3 }, -- sfpd1
    { 282, "items.outfit.cop", 0, 0.3 }, -- lvpd1
    { 284, "items.outfit.cop", 0, 0.3 }, -- lapdm1
    { 286, "items.outfit.cop", 0, 0.3 }, -- fbi
    { 288, "items.outfit.cop", 0, 0.3 }, -- dsher
    { 290, "items.outfit.business", 0, 0.05 }, -- rose (Ken Rosenberg)
    { 291, "items.outfit.business", 0, 0.05 }, -- paul
    { 292, "items.outfit.aztecas", 0, 0.05 }, -- cesar
    { 293, "items.outfit.groveStreet", 0, 0.05 }, -- ogloc
    { 295, "items.outfit.business", 0, 0.05 }, -- torino
    { 296, "items.outfit.business", 0, 0.05 }, -- jizzy
    { 297, "items.outfit.civilian", 0, 0.05 }, -- maddogg
    { 299, "items.outfit.civilian", 0, 0.05 }, -- claude
    { 300, "items.outfit.groveStreet", 0, 0.05 }, -- ryder2
    { 301, "items.outfit.groveStreet", 0, 0.05 }, -- ryder3
    { 302, "items.outfit.groveStreet", 0, 0.05 }, -- emmet
    { 303, "items.outfit.business", 0, 0.05 }, -- andre
    { 304, "items.outfit.civilian", 1, 0.05 }, -- kendl
    { 305, "items.outfit.civilian", 0, 0.05 }, -- jethro
    { 306, "items.outfit.civilian", 0, 0.05 }, -- zero
    { 307, "items.outfit.rifa", 0, 0.05 }, -- tbone
    { 308, "items.outfit.mafia", 0, 0.05 }, -- sindaco
    { 309, "items.outfit.civilian", 0, 0.05 }, -- janitor
    { 310, "items.outfit.civilian", 0, 0.05 }, -- bbthin
    { 311, "items.outfit.groveStreet", 0, 0.05 }, -- smokev
    { 312, "items.outfit.civilian", 0, 0.05 }, -- psycho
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
    return string.format(
        isFemale and tr("items.outfit.femaleLabel") or tr("items.outfit.maleLabel"),
        tr(row and row[2] or "item.Clothes.name")
    )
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
