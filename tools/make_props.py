"""Port prop models for the prop_models resource (ids 20201+): one table row, one build function each.

    python -m tools.make_props [--gta DIR] [--blender EXE] [name ...]

Outside Blender it cuts each prop's vanilla TXD from gta3.img down to the textures the prop uses (as
tools/extract_samp_models.py trims vanilla TXDs), writes prop_models/props.lua (every row) and prop_models/meta.xml,
then runs itself in Blender (DragonFF) for each prop's dff and col.

    ls_hatch  20201  the Ganton ladder entrance's cast-iron hatch: a 1 m square plate, 4 cm thick, wearing pave_manhole1
                     (a square "BO-NESS IRON CO LTD / METER" cover from zombtest1.txd) on top and the cover's rim on
                     its edges, dim day/night prelight, one box of collision (world/puzzles/ranch.pwn "LS entrance").
    welder    20202  a portable welder: red body with a carry handle and louvres, yellow control panel on the +Y face
                     with the torch lead's plug (its end at WELDER_SOCKET), an earth lead with a clamp on the floor and
                     a holster collar on the -X side that welder_torch stands in at TORCH_STOWED.

    gas_bottle 20203 a propane bottle: the Airstream's own right-hand tank (the faces of the vanilla sm_airstrm_med_.dff
                     textured sm_airstreamside2 on the A-frame), stood on its base; one box of collision.

    generator 20204  a portable inverter generator after the Honda EU2200i: rounded red shell between black end caps, a
                     carry handle along X on top (centre at GENERATOR_HANDLE_Z), a fuel cap, a control panel with two
                     sockets on +Y, louvres on -Y; every surface a vanilla texture (GEN_TEXTURES, from five TXDs, merged);
                     0.52 x 0.32 x 0.45 m, one box of collision.

    welder_torch 20205  a hand-held MIG gun, 0.32 m: black grip with a trigger, rubber gooseneck, chrome collars, a
                     brass nozzle, a stub of lead (its end at TORCH_LEAD; the rest is drawn in game). Origin at the
                     grip's centre, the grip along Y, the nozzle forward (+Y) and bent down 50 degrees, trigger on -Z.

    grinder  20206   a cordless 115 mm angle grinder, 0.33 m: yellow motor housing (rubber grip band, paddle switch, vents),
                     a black battery under the tail, a cast gear head with the disc under it at GRINDER_DISC, a guard over
                     the disc's rear half and a side handle out of +X; every surface a vanilla texture (GRINDER_TEXTURES,
                     found with gta-scout). Origin at the grip's centre, the housing along Y, the disc forward (+Y) and
                     down (-Z); its lowest point at GRINDER_LOW.
    grind_disc 20207  a spare grinding disc for the grinder, lying flat: GRINDER_DISC's disc on its own.

    car_battery 20208 a 12 V lead-acid car battery, 0.26 x 0.17 m, 0.2 m with its strap: black case with ribs and a warning label,
                     a lid with a red (+) and a black (-) lead post, vent plugs and a carry strap along X (top at
                     BATTERY_HANDLE_Z); vanilla textures (BATTERY_TEXTURES, found with gta-scout). The Battery item.
    tool_battery 20209 a cordless tool's slide-on 18 V pack, the one under the grinder's tail (tool_pack), standing on its foot:
                     black body, yellow latch band, charge lamps on +Y; GRINDER_TEXTURES' subset (TOOL_BATTERY_TEXTURES).

    ratchet  20236   a socket ratchet, 0.25 m: a chrome handle along Y with a knurled rubber grip (the origin at the grip's
                     centre), a round head toward +Y, a reversing lever on the head and a square drive under it with a
                     socket fitted; vanilla textures (RATCHET_TEXTURES, found with gta-scout). One box of collision.

    locksmith_kit 20257  a lock-pick case, 0.26 x 0.18 x 0.045 m, its lid open on a hinge along +Y: picks, tension wrenches,
                     a brass practice padlock and key blanks in the base's foam, two spare picks under a strap on the lid's
                     red lining, latches on the front (-Y); vanilla textures (KIT_TEXTURES, found with gta-scout). Two
                     boxes of collision, the base and the open lid. The Locksmith Kit item.

    weapon_rack 20349  a free-standing wooden gun rack, 1.2 x 0.38 x 1.0 m: two planks cut back above the shelf, a lip that keeps
                     the butts in and a notched rail for five barrels, front -Y; two vanilla woods (RACK_TEXTURES, found with
                     gta-scout), light baked by sa_prelight. The Weapon Rack item.

    chain    20258   about 0.6 m of steel chain lying in a loose S: oval links of 8 mm wire, 46 x 28 mm, flat and upright by
                     turns, chrome pipe wrapped round the wire. The Chain item.
    padlock  20259   a laminated steel padlock, 0.05 x 0.026 x 0.042 m body standing on its base: seven galvanised plates
                     with grooves between them, rivets, a brass key cylinder and keyway underneath, a chrome shackle on
                     top. The Padlock item.
    lock_chain 20260 the chain closed into a 0.25 m loop by the padlock, which lies on its back with the shackle through the
                     two end links. The Lock and Chain item (WheelLock).
    combo_padlock 20261  a four-dial combination padlock, 0.046 x 0.024 x 0.05 m red die-cast body standing on its base:
                     four steel dials across the front in a chrome bezel, a digit on each (the motel's door numbers from
                     gta_int.img, alpha, so the prop is drawn last), a chrome shackle on top, open: raised and turned out
                     on its long leg. The Combination Padlock item; combo_padlock_shut (20263) is the same lock shut.
    combo_padlock_body 20264, combo_shackle 20265  the two parts of combo_padlock_shut apart, for the close-up the
                     items client shows while the dials are set (it raises and turns the shackle).
    combo_lock_chain 20262  the chain closed into a loop by the combination padlock lying dials up. The Combination
                     Lock and Chain item (ComboLockChain).

    tow_bar  20266   a ball-type receiver hitch, 0.45 m long: a 50 mm chrome ball on a galvanised ball mount, its shank in
                     a black square receiver tube with a chrome hitch pin, and a mounting bar rising into the car. Origin
                     at the ball's centre, the bar forward (+Y) from it: vehicles fit it at a model's trailer_attach
                     dummy. Vanilla textures (TOWBAR_TEXTURES, found with gta-scout). The Tow Bar item.
    rope_coil 20267  about 5 m of twisted hemp rope (gta_int.img's Gym_rope) in a 0.27 m coil lying on the ground, six
                     hand-wound turns, the free end trailing out to +Y and a tie round the bundle. The Rope item.

    Crafting parts and gadgets (20268-20283), every surface a vanilla texture found with gta-scout, cylinders through _tube
    (the texture wrapped once round): motor (blue finned induction motor), starter_motor (car starter with solenoid),
    power_supply (ATX box with its loom), fluctuator (coil and rod on a project box), tnt (seven taped sticks), ied (pipe
    bomb with clock and battery), fireworks (open carton of rockets and cakes), emp (pancake coil, capacitor bank and
    tool battery on a board), storage_unit (3.5 inch hard drive), io_unit (phone keypad in a project box), flux_cap (three
    can capacitors in a tray), hack_device (rugged netbook with clip leads), advanced_keypad (access-control keypad, face
    +Y), lockpick (electric pick gun, origin at the grip's foot), clothes (three folded garments), pills (pharmacy vial).

    shutter_chain 20306  the hand chain of a manual roller door: an endless loop of steel chain, 3.4 m deep, over a pocket
                     wheel on a wall bracket; origin under the wheel at the loop's lowest point, the wall at -y (HOIST_*).
                     Harry Plums' warehouse door in Doherty (world/shared/logic/doors.lua).

    mains_box 20307  a worn 0.40 x 0.50 x 0.18 m wall isolator enclosure, hinged door, warning plate, blue CEE inlet
                     and 0.25 m conduit. Origin at the centre of the back, wall Y=0, front +Y. Separate handle at
                     MAINS_LEVER_PIVOT = (-0.085, 0.209, -0.015); cord starts at MAINS_INLET = (0.11, 0.247, -0.14).
                     One enclosing collision box, including conduit and inlet; vanilla textures in MAINS_TEXTURES.
    mains_lever 20308  a red 0.18 m isolator handle with black hub; origin at the pivot, OFF points +Z, ON is a
                     +90 degree rotation about Y (points +X). A tiny collision box confined to the hub.
    cord_coil 20309  a roughly 0.30 m coil of 12 mm yellow-orange cable, four hand-wound turns with two trailing
                     ends: blue three-pin CEE plug and black/orange covered socket. Origin on the floor, one box
                     of collision; vanilla yellow with orange prelight and blue plastic (CORD_TEXTURES).

    dust_mask 20310  a white disposable FFP2 cup mask with an aluminium nose clip and two elastic straps round the head;
                     the Dust Mask item. half_respirator 20311  a black rubber half-face respirator with a P100 filter
                     cartridge on each cheek, an exhalation valve and a harness; the Half Respirator item. Both are
                     modelled on a reference head (FACE) and stored in the frame of the model each replaced (_to_worn),
                     so the items keep their per-skin wear rows. filter_cartridge 20312  one of those cartridges lying
                     grille up; the Filter item.

    flood_light 20300  a halogen site work light on a tripod, 1.57 m tall: black legs and lower mast, a chrome upper mast,
                     a yellow lamp head on a black yoke, its face (the SF light tower's ws_floodlight reflector) toward +Y
                     and FLOOD_TILT degrees down; the light comes from FLOOD_LAMP along FLOOD_AIM. The Flood Light item.

    fusebox 20327  a portable five-breaker consumer unit, 0.30 m wide, lying door up on four pierced mounting ears.
                     A folded steel door and gasket surround the breaker opening; two cut cables leave the +Y end.

    jet_pump 20328  an airfield jet fuel dispenser, 1.46 m: riveted aviation-paint cabinet on a plinth, the stencilled
                     JET A-1 panel, a meter window and an emergency stop on +Y, a hose reel on +X paying out at
                     JET_HOSE_OUT, a nozzle hook at JET_HOLSTER, the flat back (-Y) for the mains box (JET_MAINS_BOX).
                     Two collision boxes. The vehicles resource's airfield pumps (vehicles/shared/logic/jet-pumps.lua).
    jet_nozzle 20329  the pump's overwing nozzle, 0.40 m: pistol grip, lever in a guard, chrome spout bent down, the
                     hose's swivel at JET_NOZZLE_HOSE. Origin at the grip's centre like welder_torch.
    scrap_machine 20330  a skid-mounted twin-shaft shredder with an open hopper, a side-mounted Motor and fuel
                     cylinder, and a discharge chute and controls on +Y. SCRAP_EXHAUST and SCRAP_FUEL_CAP are in metres.
    scrap_metal 20331  a pressed bale of folded offcuts with a single binding around its waist.
    refined_metal 20332  a draft-sided steel casting with a recessed foundry mark. Both metals fit GoldBar1's base and grip.

Origin (except welder_torch, jet_nozzle, grinder, ratchet, tow_bar, mains_box, mains_lever, dust_mask and half_respirator): the centre of the base (x, y) with z = 0 at the lowest point; the front faces +Y.
"""
from __future__ import annotations

import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROP_MODELS = ROOT / "resources" / "[scavengesurvive]" / "prop_models"
FILES = PROP_MODELS / "files"
PROPS = PROP_MODELS / "props.lua"

SIZE, THICK, RIM = 1.0, 0.04, 0.04  # ls_hatch, metres; RIM: the share of the texture the edges show
DAY, NIGHT = (0.38, 0.38, 0.38, 1.0), (0.12, 0.12, 0.13, 1.0)


def build_ls_hatch(ctx):
    bm, h = ctx["bm"], SIZE / 2
    corners = [(-h, -h), (h, -h), (h, h), (-h, h)]
    top = [bm.verts.new((x, y, THICK)) for x, y in corners]
    low = [bm.verts.new((x, y, 0.0)) for x, y in corners]
    faces = [(bm.faces.new(top), [(0, 0), (1, 0), (1, 1), (0, 1)])]
    for i in range(4):
        j = (i + 1) % 4
        faces.append((bm.faces.new((low[i], low[j], top[j], top[i])), [(0, 0), (1, 0), (1, RIM), (0, RIM)]))
    for face, uvs in faces:
        ctx["paint"](face, uvs, DAY, NIGHT, 0)
    return [((0.0, 0.0, THICK / 2), (h, h, THICK / 2))]


WELDER_SOCKET = (-0.1, 0.195, 0.08)  # welder.dff: the end of the torch lead's plug on the +Y panel
TORCH_STOWED = (-0.27, -0.07, 0.18, -90, 0, 0)  # welder_torch in the welder's holster: x, y, z, rx, ry, rz (degrees)
TORCH_LEAD = (0.0, -0.155, 0.0)  # welder_torch.dff: the end of the lead stub out of the back of the grip
# (source TXD, texture) per welder_torch material: black grip, rubber neck and lead, chrome collars, brass nozzle
TORCH_TEXTURES = [("ballys01.txd", "CJ_blackplastic"), ("cj_airprt.txd", "CJ_RUBBER"), ("industrialext.txd", "cj_chromepipe"), ("vgsedragon.txd", "buddha_gold")]


def build_welder_torch(ctx):
    """A MIG welding gun, the grip along Y with the origin at its centre, the trigger under it (-Z), a gooseneck
    bending the nozzle down from +Y and a stub of lead out of the back (-Y, ending at TORCH_LEAD)."""
    box, tube = ctx["box"], ctx["tube"]
    grip, rubber, chrome, brass = 0, 1, 2, 3
    white, dim, dark = (0.9, 0.9, 0.9, 1.0), (0.55, 0.55, 0.55, 1.0), (0.12, 0.1, 0.08, 1.0)
    lead, neck = (0.35, 0.35, 0.36, 1.0), (0.7, 0.7, 0.72, 1.0)
    # the lead stub and its strain-relief boot behind the grip
    tube(TORCH_LEAD, (0.0, -0.118, 0.0), 0.008, 8, rubber, lead)
    tube((0.0, -0.118, 0.0), (0.0, -0.098, 0.0), 0.012, 10, rubber, lead)
    tube((0.0, -0.098, 0.0), (0.0, -0.08, 0.0), 0.016, 10, rubber, lead)
    # the grip, the trigger under its front half, the chrome collar the neck screws into
    tube((0.0, -0.075, 0.0), (0.0, 0.052, 0.0), 0.019, 12, grip, None)
    box((0.0, 0.018, -0.021), (0.009, 0.032, 0.016), grip, dim)
    tube((0.0, 0.052, 0.0), (0.0, 0.066, 0.0), 0.015, 12, chrome, white)
    # the gooseneck: a 50 degree arc of radius 0.08 bending down, then the nozzle along its end
    r, n, sweep = 0.08, 6, math.radians(50)
    arc = [(0.0, 0.066 + r * math.sin(sweep * i / n), -r + r * math.cos(sweep * i / n)) for i in range(n + 1)]
    for a, b in zip(arc, arc[1:]):
        tube(a, b, 0.009, 8, rubber, neck)
    d = (0.0, math.cos(sweep), -math.sin(sweep))
    at = lambda t: (arc[-1][0], arc[-1][1] + d[1] * t, arc[-1][2] + d[2] * t)
    tube(arc[-1], at(0.006), 0.011, 10, chrome, white)
    tube(at(0.006), at(0.034), 0.0125, 12, brass, None)
    tube(at(0.034), at(0.05), 0.0105, 12, brass, None)
    tube(at(0.05), at(0.052), 0.007, 8, brass, dark)
    return [((0.0, 0.0, -0.02), (0.02, 0.16, 0.05))]


def build_welder(ctx):
    box, tube, red, panel, alu = ctx["box"], ctx["tube"], 0, 1, 2
    dark, mid = (0.16, 0.16, 0.17, 1.0), (0.6, 0.6, 0.6, 1.0)
    for x in (-0.17, 0.17):
        box((x, 0.0, 0.015), (0.05, 0.25, 0.03), alu, mid)
    box((0.0, 0.0, 0.15), (0.45, 0.25, 0.24), red, None)
    for x in (-0.15, 0.15):
        box((x, 0.0, 0.31), (0.03, 0.03, 0.08), alu, mid)
    box((0.0, 0.0, 0.335), (0.33, 0.03, 0.03), alu, mid)
    for side in (-1, 1):
        for i in range(4):
            box((side * 0.2275, -0.03 + i * 0.025, 0.2), (0.005, 0.012, 0.1), alu, dark)
    box((0.0, 0.13, 0.15), (0.37, 0.01, 0.19), panel, None)
    tube((-0.08, 0.135, 0.19), (-0.08, 0.152, 0.19), 0.04, 10, alu, mid)
    tube((-0.08, 0.152, 0.19), (-0.08, 0.158, 0.19), 0.028, 10, alu, dark)
    tube((0.08, 0.135, 0.19), (0.08, 0.158, 0.19), 0.025, 8, alu, dark)
    tube((-0.1, 0.135, 0.08), (-0.1, 0.165, 0.08), 0.018, 8, alu, mid)
    tube((0.1, 0.135, 0.08), (0.1, 0.165, 0.08), 0.018, 8, alu, dark)
    # the torch lead's plug in the left socket; the lead itself is drawn in game from WELDER_SOCKET
    tube((-0.1, 0.165, 0.08), (-0.1, WELDER_SOCKET[1] - 0.006, 0.08), 0.012, 8, alu, dark)
    earth = [(0.1, 0.165, 0.08), (0.1, 0.2, 0.05), (0.14, 0.26, 0.01), (0.24, 0.28, 0.01)]
    for a, b in zip(earth, earth[1:]):
        tube(a, b, 0.008, 6, alu, dark)
    box((0.28, 0.28, 0.012), (0.06, 0.035, 0.024), alu, mid)
    # the torch holster on -X: a square collar the grip stands in (front down), on a bracket bolted to the side
    hx, hy, hz = TORCH_STOWED[0], TORCH_STOWED[1], 0.16
    inner, wall, tall = 0.021, 0.006, 0.04
    box((-0.234, hy, hz), (0.018, 0.05, tall), alu, mid)
    for s in (-1, 1):
        box((hx + s * (inner + wall / 2), hy, hz), (wall, 2 * (inner + wall), tall), alu, mid)
        box((hx, hy + s * (inner + wall / 2), hz), (2 * inner, wall, tall), alu, mid)
    return [((0.0, 0.0, 0.15), (0.225, 0.125, 0.15))]


TANK_SHELL = ROOT / "tools" / "trailer_shells" / "build" / "vanilla" / "sm_airstrm_med_.dff"  # tools/trailer_shells/prep.py
TANK_TEXTURE = "sm_airstreamside2"


def tank_faces(texture_name, centre):
    """The Airstream's right-hand propane tank: the A-frame's faces in the tank texture, x > 0 (towable.py splits the same)."""
    return texture_name == TANK_TEXTURE and centre.y > 4.08 and centre.z < 1.4 and centre.x > 0


def build_gas_bottle(ctx):
    lo, hi = ctx["graft"](str(TANK_SHELL), "sm_airstrm_med_", tank_faces, 0)
    return [(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2), ((hi[0] - lo[0]) / 2, (hi[1] - lo[1]) / 2, (hi[2] - lo[2]) / 2))]


GENERATOR_HANDLE_Z = 0.42  # height of the carry bar's centre above the base (generator.dff, bar along X, x -0.15 .. 0.15, y 0)
GEN_HX, GEN_HY, GEN_Z0, GEN_Z1 = 0.25, 0.15, 0.06, 0.33  # the red shell's half length, half width, bottom and top
# (source TXD, texture) per material, all vanilla: glossy red plastic, black plastic, a louvred vent, a double socket, rubber
GEN_TEXTURES = [("cj_airprt.txd", "CJ_red_COUNTER"), ("ballys01.txd", "CJ_blackplastic"), ("a51.txd", "ventb64"), ("des_airfieldhus.txd", "cj_socket"), ("cj_airprt.txd", "CJ_RUBBER")]


def gen_profile(scale):
    """The shell's rounded-rectangle section (y, z), 16 points: big top corners, small bottom ones, shrunk about its centre."""
    zc = (GEN_Z0 + GEN_Z1) / 2
    out = []
    for cy, cz, r, a0 in ((1, 1, 0.08, 0), (-1, 1, 0.08, 90), (-1, -1, 0.03, 180), (1, -1, 0.03, 270)):
        for k in range(4):
            a = math.radians(a0 + 30 * k)
            y = cy * (GEN_HY - r) + r * math.cos(a)
            z = (GEN_Z1 - r if cz > 0 else GEN_Z0 + r) + r * math.sin(a)
            out.append((y * scale, zc + (z - zc) * scale))
    return out


def build_generator(ctx):
    """A portable inverter generator after the Honda EU2200i: a rounded red shell between black end caps on a black base,
    the carry handle moulded into the top, a flat fuel cap at one end, the control panel (two sockets, switch, lamps) on
    +Y, louvres on -Y and an exhaust grille on -X, the pull-start handle on +X."""
    bm, box, tube, paint = ctx["bm"], ctx["box"], ctx["tube"], ctx["paint"]
    red, black, vent, socket, rubber = 0, 1, 2, 3, 4
    white, grey = (0.95, 0.95, 0.95, 1.0), (0.7, 0.7, 0.7, 1.0)
    night = lambda c: (c[0] * 0.3, c[1] * 0.3, c[2] * 0.32, 1.0)
    # the shell: the section lofted along X; the outer bands taper in and are the black end caps
    stations = ((-GEN_HX, 0.86), (-GEN_HX + 0.02, 0.96), (-0.215, 1.0), (0.215, 1.0), (GEN_HX - 0.02, 0.96), (GEN_HX, 0.86))
    rings = [[bm.verts.new((x, y, z)) for y, z in gen_profile(s)] for x, s in stations]
    n = len(rings[0])
    for i in range(len(rings) - 1):
        cap = i != 2
        for j in range(n):
            k = (j + 1) % n
            face = bm.faces.new((rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]))
            u0, u1 = (stations[i][0] + GEN_HX) / (2 * GEN_HX), (stations[i + 1][0] + GEN_HX) / (2 * GEN_HX)
            paint(face, [(u0, j / n), (u0, (j + 1) / n), (u1, (j + 1) / n), (u1, j / n)], white, night(white), black if cap else red)
    for ring in (rings[0], rings[-1]):
        face = bm.faces.new(ring)
        paint(face, [(0.5 + 0.5 * math.cos(2 * math.pi * i / n), 0.5 + 0.5 * math.sin(2 * math.pi * i / n)) for i in range(n)], white, night(white), black)
    # the black base band under the shell, rubber feet
    box((0.0, 0.0, 0.045), (0.47, 0.27, 0.05), black, None)
    for x in (-0.19, 0.19):
        for y in (-0.1, 0.1):
            tube((x, y, 0.0), (x, y, 0.022), 0.022, 8, rubber, None)
    # the control panel on +Y: a black plate on the lower half with two sockets, the eco switch and three lamps
    box((0.03, GEN_HY + 0.002, 0.15), (0.3, 0.012, 0.13), black, None)
    for x in (-0.06, 0.07):
        box((x, GEN_HY + 0.01, 0.14), (0.09, 0.006, 0.07), socket, None)
    box((0.15, GEN_HY + 0.011, 0.18), (0.03, 0.008, 0.02), black, grey)
    for i, z in enumerate((0.2, 0.18, 0.16)):
        box((-0.13, GEN_HY + 0.01, z), (0.012, 0.006, 0.012), red if i else black, None)
    # louvres on -Y, the exhaust grille on the -X end, the pull-start handle on the +X end
    box((-0.03, -GEN_HY - 0.001, 0.19), (0.24, 0.006, 0.14), vent, None)
    box((-GEN_HX - 0.001, 0.0, 0.17), (0.006, 0.17, 0.1), vent, None)
    box((GEN_HX + 0.012, 0.03, 0.2), (0.016, 0.08, 0.02), black, None)
    # the fuel cap: a flat black disc on the top at the +X end; a fuel gauge window beside it
    tube((0.195, 0.0, GEN_Z1 - 0.004), (0.195, 0.0, GEN_Z1 + 0.012), 0.036, 12, black, None)
    tube((0.195, 0.0, GEN_Z1 + 0.012), (0.195, 0.0, GEN_Z1 + 0.022), 0.024, 12, black, grey)
    # the carry handle moulded into the top: two red posts and a black grip bar along X at GENERATOR_HANDLE_Z
    for x in (-0.12, 0.12):
        box((x, 0.0, (GEN_Z1 + GENERATOR_HANDLE_Z) / 2), (0.05, 0.07, GENERATOR_HANDLE_Z - GEN_Z1 + 0.02), red, None)
    tube((-0.145, 0.0, GENERATOR_HANDLE_Z), (0.145, 0.0, GENERATOR_HANDLE_Z), 0.022, 10, black, None)
    return [((0.0, 0.0, 0.22), (0.26, 0.16, 0.22))]


GRINDER_DISC = (0.0, 0.1, -0.0485)  # grinder.dff: the cutting disc's centre, the spindle along -Z
GRINDER_LOW = -0.058  # grinder.dff: the lowest point (the battery's foot and the guard's rim), its item type's modelz
# (source TXD, texture) per grinder material, all vanilla and found with gta-scout: yellow painted housing, black plastic,
# rubber grip, dark cast metal (gear head, guard), a dark wheel with a bright hub (the disc), chrome, louvred vent
GRINDER_TEXTURES = [("helixbarrier.txd", "yellow"), ("ballys01.txd", "CJ_blackplastic"), ("cj_airprt.txd", "CJ_RUBBER"), ("des_clifftown.txd", "drvin_metal"), ("trailers.txd", "trail_wheel"), ("industrialext.txd", "cj_chromepipe"), ("bistro.txd", "vent_64")]


def tool_pack(ctx, centre, black, yellow, dim):
    """The cordless tool's battery pack: a black body around `centre`, a wider foot under it (the pack's lowest point is
    TOOL_PACK_LOW below the centre) and a yellow latch band on top. Shared by the grinder and the loose Tool Battery."""
    box = ctx["box"]
    cx, cy, cz = centre
    box((cx, cy, cz), (0.058, 0.05, 0.05), black, None)
    box((cx, cy, cz - 0.034), (0.064, 0.056, 0.024), black, dim)
    box((cx, cy, cz + 0.027), (0.052, 0.044, 0.006), yellow, None)


TOOL_PACK_LOW = 0.046  # tool_pack: the body centre's height above the foot's underside
# UV rectangles (u0, v0, u1, v1; u0 > u1 mirrors) cut out of a texture: the "dude" brand logo on the right half of the garage
# welder's panel, the hazard triangle on the yellow barrel paint, the green swatch of the colour boxes
DUDE_LOGO = (1.0, 0.4, 0.5, 0.68)  # on a +Y face (its u runs along -X seen from the front)
HAZARD = (0.74, 0.81, 0.3, 0.37)  # on a top face, turned to read from +Y
GREEN = (0.4, 0.42, 0.6, 0.58)
# (source TXD, texture) per tool_battery material, all vanilla and found with gta-scout: black plastic, the grinder's yellow,
# the colour boxes (green charge lamps), chrome contacts, the "dude" label
TOOL_BATTERY_TEXTURES = [("ballys01.txd", "CJ_blackplastic"), ("helixbarrier.txd", "yellow"), ("helixbarrier.txd", "colourboxes"), ("industrialext.txd", "cj_chromepipe"), ("hubprops2_sfse.txd", "welder")]
BATTERY_HANDLE_Z = 0.2  # car_battery.dff: the top of the carry strap
# (source TXD, texture) per car_battery material, all vanilla and found with gta-scout: black case, red cap, dull lead posts,
# rubber strap, the "dude" brand label (the garage welder's panel), the hazard triangle (the yellow barrels' paint)
BATTERY_TEXTURES = [("ballys01.txd", "CJ_blackplastic"), ("cj_airprt.txd", "CJ_red_COUNTER"), ("hubprops2_sfse.txd", "Alumox64b"), ("cj_airprt.txd", "CJ_RUBBER"), ("hubprops2_sfse.txd", "welder"), ("dynbarrels.txd", "yellowmetal")]


def build_car_battery(ctx):
    """A 12 V car battery: a black case 0.26 x 0.17 x 0.14 ribbed at the back, the blue "dude" label across the front (+Y),
    an inset lid with a hazard sticker, a row of vent plugs, a red (+) and a black (-) capped lead post at the front corners
    and a rubber strap along X with its top at BATTERY_HANDLE_Z. Origin at the base's centre."""
    box, tube = ctx["box"], ctx["tube"]
    black, red, lead, rubber, label, hazard = 0, 1, 2, 3, 4, 5
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    box((0.0, 0.0, 0.07), (0.26, 0.17, 0.14), black, dim)
    box((0.0, 0.0, 0.147), (0.25, 0.16, 0.014), black, None)  # the lid, inset
    for i in range(5):  # ribs down the back
        box((-0.09 + i * 0.045, -0.087, 0.07), (0.02, 0.004, 0.12), black, None)
    box((0.0, 0.0855, 0.072), (0.22, 0.002, 0.1), label, white, DUDE_LOGO)
    box((0.0, 0.02, 0.1545), (0.044, 0.044, 0.001), hazard, white, HAZARD)
    for x in (-0.06, -0.02, 0.02, 0.06):  # vent plugs behind the strap
        tube((x, -0.066, 0.154), (x, -0.066, 0.16), 0.01, 10, black, dim, False)
    for x, cap in ((-0.095, red), (0.095, black)):  # lead posts, capped
        tube((x, 0.052, 0.154), (x, 0.052, 0.172), 0.014, 10, lead, white, False)
        tube((x, 0.052, 0.172), (x, 0.052, 0.18), 0.019, 12, cap, None, False)
    for x in (-0.07, 0.07):  # the strap: two posts and the bar
        box((x, -0.035, 0.17), (0.02, 0.03, 0.05), rubber, None)
    tube((-0.07, -0.035, BATTERY_HANDLE_Z - 0.01), (0.07, -0.035, BATTERY_HANDLE_Z - 0.01), 0.011, 8, rubber, None)
    return [((0.0, 0.0, 0.1), (0.13, 0.085, 0.1))]


def build_tool_battery(ctx):
    """The grinder's slide-on 18 V pack standing on its foot: the "dude" label and four green charge lamps on +Y, slide rails
    and a chrome contact block on the yellow latch band. Origin at the foot's centre."""
    box = ctx["box"]
    black, yellow, lamp, chrome, label = 0, 1, 2, 3, 4
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    tool_pack(ctx, (0.0, 0.0, TOOL_PACK_LOW), black, yellow, dim)
    box((0.0, 0.0255, 0.039), (0.048, 0.001, 0.02), label, white, DUDE_LOGO)
    for i in range(4):
        box((-0.0135 + i * 0.009, 0.0255, 0.061), (0.006, 0.0012, 0.004), lamp, white, GREEN)
    for x in (-0.021, 0.021):
        box((x, 0.0, 0.0755), (0.004, 0.044, 0.003), black, None)
    box((0.0, 0.006, 0.0755), (0.02, 0.02, 0.003), chrome, None)
    return [((0.0, 0.0, 0.0385), (0.032, 0.028, 0.0385))]


def build_grinder(ctx):
    """A cordless 115 mm angle grinder, 0.33 m: the yellow motor housing along Y with a rubber grip band and a paddle
    switch under it, a black battery pack under the tail, the cast gear head in front with the spindle down (-Z), the
    disc under it at GRINDER_DISC, a guard over its rear half and a side handle out of +X. Origin at the grip's centre."""
    bm, box, tube, paint = ctx["bm"], ctx["box"], ctx["tube"], ctx["paint"]
    yellow, black, rubber, cast, disc, chrome, vent = 0, 1, 2, 3, 4, 5, 6
    white, dim, dark = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0), (0.3, 0.3, 0.32, 1.0)
    night = lambda c: (c[0] * 0.3, c[1] * 0.3, c[2] * 0.32, 1.0)

    def sector(r0, r1, z0, z1, a0, a1, n, material, col):
        """A closed ring sector about the disc's axis: radii r0..r1, heights z0..z1, angles a0..a1 (degrees)."""
        cx, cy = GRINDER_DISC[0], GRINDER_DISC[1]
        at = lambda r, a, z: bm.verts.new((cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a)), z))
        cols = [[at(r, a0 + (a1 - a0) * i / n, z) for r, z in ((r0, z0), (r1, z0), (r1, z1), (r0, z1))] for i in range(n + 1)]
        uvs = [(0, 0), (1, 0), (1, 1), (0, 1)]
        for i in range(n):
            for k in range(4):
                face = bm.faces.new((cols[i][k], cols[i][(k + 1) % 4], cols[i + 1][(k + 1) % 4], cols[i + 1][k]))
                paint(face, uvs, col, night(col), material)
        for end in (cols[0], cols[-1]):
            paint(bm.faces.new(end), uvs, col, night(col), material)

    # the tail: a black end cap with vents, the battery pack hanging under it (yellow latch band on top)
    tube((0.0, -0.105, 0.0), (0.0, -0.088, 0.0), 0.028, 12, black, None, False)
    tool_pack(ctx, (0.0, -0.124, -0.012), black, yellow, dim)
    # the motor housing: yellow, a rubber grip band round its rear half, vents on both sides, the paddle switch underneath
    tube((0.0, -0.088, 0.0), (0.0, 0.055, 0.0), 0.03, 14, yellow, None)
    tube((0.0, -0.072, 0.0), (0.0, -0.018, 0.0), 0.0315, 14, rubber, None, False)
    for x in (-0.0285, 0.0285):
        box((x, 0.024, 0.004), (0.004, 0.032, 0.024), vent, None)
    box((0.0, -0.04, -0.031), (0.018, 0.075, 0.008), black, None)
    box((0.0, 0.012, 0.03), (0.012, 0.018, 0.006), black, dim)  # the spindle lock button
    # the gear head: a cast neck, a squat drum round the spindle, the spindle and the flange nut under the disc
    tube((0.0, 0.05, 0.0), (0.0, 0.075, 0.0), 0.027, 12, cast, None)
    tube((0.0, GRINDER_DISC[1], -0.03), (0.0, GRINDER_DISC[1], 0.016), 0.031, 14, cast, None, False)
    tube((0.0, GRINDER_DISC[1], -0.03), (0.0, GRINDER_DISC[1], -0.044), 0.018, 12, cast, dim, False)
    tube((0.0, GRINDER_DISC[1], -0.044), (0.0, GRINDER_DISC[1], -0.054), 0.007, 8, chrome, white)
    # the disc, 115 mm, and its flange nut
    dz = GRINDER_DISC[2]
    tube((0.0, GRINDER_DISC[1], dz - 0.0015), (0.0, GRINDER_DISC[1], dz + 0.0015), 0.0575, 24, disc, None, False)
    tube((0.0, GRINDER_DISC[1], dz - 0.0045), (0.0, GRINDER_DISC[1], dz - 0.0015), 0.013, 12, chrome, white, False)
    # the guard over the rear half: a plate above the disc and a rim down past it, clamped to the drum by a collar
    sector(0.03, 0.065, -0.044, -0.041, 180, 360, 12, cast, dark)
    sector(0.062, 0.065, GRINDER_LOW, -0.041, 180, 360, 12, cast, dark)
    sector(0.033, 0.037, -0.044, -0.024, 150, 390, 12, cast, dim)
    # the side handle screwed into +X of the gear head: a stud and a black grip with a rubber end
    tube((0.03, GRINDER_DISC[1], -0.004), (0.05, GRINDER_DISC[1], -0.004), 0.007, 8, chrome, dim)
    tube((0.05, GRINDER_DISC[1], -0.004), (0.13, GRINDER_DISC[1], -0.004), 0.014, 10, black, None)
    tube((0.13, GRINDER_DISC[1], -0.004), (0.14, GRINDER_DISC[1], -0.004), 0.016, 10, rubber, None, False)
    return [((0.04, 0.0, -0.01), (0.105, 0.165, 0.048))]


GRIND_DISC_TEXTURES = [("trailers.txd", "trail_wheel")]


def build_grind_disc(ctx):
    """A spare 115 mm grinding disc lying flat: the grinder's disc (trail_wheel on both faces), 3 mm thick, its centre
    hole's bright hub up. Origin at the centre of its underside."""
    ctx["tube"]((0.0, 0.0, 0.0), (0.0, 0.0, 0.003), 0.0575, 24, 0, None, False)
    return [((0.0, 0.0, 0.0015), (0.0575, 0.0575, 0.0015))]


# 0.25 m overall: the butt face at y = -0.132, the head's front face at y = +0.118. The head's axis is Z (the drive).
RATCHET_HEAD_Y, RATCHET_HEAD_R = 0.094, 0.024
# (source TXD, texture) per ratchet material, all vanilla and found with gta-scout: chrome pipe (handle, head, drive
# and socket), the airport's bumpy black rubber (the knurled grip), smooth black plastic (the reversing lever)
RATCHET_TEXTURES = [("cj_airprt.txd", "cj_chromepipe"), ("cj_airprt.txd", "CJ_BLACK_RUB2"), ("ballys01.txd", "CJ_blackplastic")]


def build_ratchet(ctx):
    """A 1/2 inch socket ratchet, 0.25 m: the chrome handle along Y, a knurled rubber grip centred on the origin, a round
    head toward +Y with the reversing lever on top (+Z) and the square drive under it (-Z) holding a hex socket."""
    bm, box, paint = ctx["bm"], ctx["box"], ctx["paint"]
    chrome, rubber, lever = 0, 1, 2
    white, dim = (0.92, 0.92, 0.93, 1.0), (0.55, 0.55, 0.56, 1.0)
    night = lambda c: (c[0] * 0.3, c[1] * 0.3, c[2] * 0.32, 1.0)
    hy, hr = RATCHET_HEAD_Y, RATCHET_HEAD_R

    def y_tube(y0, y1, radius, segs, material, col, u_rep=1.0, v_rep=1.0):
        """A closed cylinder along Y. `u_rep` / `v_rep` tile the texture around it and along it."""
        rings = []
        for y in (y0, y1):
            ring = [bm.verts.new((radius * math.cos(2 * math.pi * i / segs), y, radius * math.sin(2 * math.pi * i / segs))) for i in range(segs)]
            rings.append(ring)
        for i in range(segs):
            j = (i + 1) % segs
            u0, u1 = u_rep * i / segs, u_rep * (i + 1) / segs
            paint(bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i])), [(u0, 0), (u1, 0), (u1, v_rep), (u0, v_rep)], col, night(col), material)
        for ring, flip in ((rings[0], True), (rings[1], False)):
            order = list(reversed(ring)) if flip else ring
            uvs = [(0.5 + 0.5 * math.cos(2 * math.pi * i / segs), 0.5 + 0.5 * math.sin(2 * math.pi * i / segs)) for i in range(segs)]
            paint(bm.faces.new(order), uvs, col, night(col), material)

    def z_tube(z0, z1, radius, segs, material, col):
        """A closed cylinder along Z at the head. The chrome wraps once, so the rim is not a stack of stripes."""
        rings = [[bm.verts.new((radius * math.cos(2 * math.pi * i / segs), hy + radius * math.sin(2 * math.pi * i / segs), z)) for i in range(segs)] for z in (z0, z1)]
        for i in range(segs):
            j = (i + 1) % segs
            u0, u1 = i / segs, (i + 1) / segs
            paint(bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i])), [(u0, 0), (u1, 0), (u1, 1), (u0, 1)], col, night(col), material)
        for ring, flip in ((rings[0], True), (rings[1], False)):
            order = list(reversed(ring)) if flip else ring
            uvs = [(0.5 + 0.5 * math.cos(2 * math.pi * i / segs), 0.5 + 0.5 * math.sin(2 * math.pi * i / segs)) for i in range(segs)]
            paint(bm.faces.new(order), uvs, col, night(col), material)

    # the handle, a rounded butt past the grip, and the grip itself (its centre is the origin) with a collar each end
    y_tube(-0.118, 0.076, 0.010, 12, chrome, white)
    y_tube(-0.132, -0.112, 0.013, 12, chrome, white)
    y_tube(-0.046, 0.046, 0.0155, 16, rubber, dim, 4.0, 2.0)
    y_tube(-0.054, -0.040, 0.0175, 16, chrome, white)
    y_tube(0.040, 0.054, 0.0175, 16, chrome, white)
    # the head: a round housing the handle runs into, and a smaller cover the lever sits on.
    # overlapping shells stay more than 1 mm off any parallel face so the caps do not z-fight
    z_tube(-0.010, 0.009, hr, 20, chrome, white)
    z_tube(0.006, 0.015, 0.020, 16, chrome, white)
    z_tube(0.011, 0.021, 0.0025, 8, chrome, dim)  # the lever's pivot, inside the lever's width
    box((0.007, hy, 0.016), (0.026, 0.010, 0.006), lever, dim)  # flipped toward +X
    # the square drive (its top buried in the head), then the socket stepped down over it
    box((0.0, hy, -0.017), (0.0127, 0.0127, 0.020), chrome, white)
    z_tube(-0.050, -0.022, 0.014, 6, chrome, white)
    z_tube(-0.060, -0.046, 0.012, 6, chrome, dim)
    # butt y=-0.132 to head front y=0.118; the socket's nose is the low point, the pivot the high one
    return [((0.0, -0.007, -0.0195), (0.026, 0.125, 0.0405))]


KIT_W, KIT_D, KIT_H = 0.26, 0.18, 0.04  # locksmith_kit: the base shell (x, y, z)
KIT_LID_H = 0.016  # the lid: the base's footprint, this deep, hinged along the back
KIT_FOAM_Z = 0.031  # the top of the base's foam insert
KIT_LID_OPEN = 100  # degrees the lid stands open from shut
# (source TXD, texture) per locksmith_kit material, all vanilla and found with gta-scout: black plastic shell, the airport's
# dark rubber (the foam), the counter's red (the lid lining), chrome pipe (picks and wrenches), a brass bullet casing (the
# practice padlock and key blanks), dull aluminium (latches and hinge)
KIT_TEXTURES = [
    ("ballys01.txd", "CJ_blackplastic"),
    ("cj_airprt.txd", "CJ_RUBBER"),
    ("cj_airprt.txd", "CJ_red_COUNTER"),
    ("cj_airprt.txd", "cj_chromepipe"),
    ("light_fit_ext.txd", "CJ_BULLETBRASS"),
    ("hubprops2_sfse.txd", "Alumox64b"),
]


def build_locksmith_kit(ctx):
    """A lock-pick case, 0.26 x 0.18 m, 0.056 deep shut: a black shell with its lid open KIT_LID_OPEN degrees on a hinge along
    the back edge. In the base's dark foam lie a fan of picks (black handles toward the front), two tension wrenches, a
    brass practice padlock with its chrome shackle and three brass key blanks; the lid's red lining holds two more picks
    under a black strap. Two latches on the front. Built with the front toward +Y, then turned so it faces -Y. Origin at
    the base's centre, z = 0 underneath."""
    bm, box = ctx["bm"], ctx["box"]
    shell, foam, lining, chrome, brass, alum = 0, 1, 2, 3, 4, 5
    white, dim, dark = (0.92, 0.92, 0.93, 1.0), (0.62, 0.62, 0.64, 1.0), (0.4, 0.4, 0.42, 1.0)
    w, d, h, wall = KIT_W, KIT_D, KIT_H, 0.005
    fz = KIT_FOAM_Z

    def tray(z0, z1, floor_z):
        """A shell half between z0 and z1: four walls and a floor `wall` thick centred on floor_z."""
        box((0.0, 0.0, floor_z), (w, d, wall), shell, dim)
        cz, hz = (z0 + z1) / 2, z1 - z0
        for y in (d / 2 - wall / 2, -d / 2 + wall / 2):
            box((0.0, y, cz), (w, wall, hz), shell, dim)
        for x in (w / 2 - wall / 2, -w / 2 + wall / 2):
            box((x, 0.0, cz), (wall, d - 2 * wall, hz), shell, dim)

    def pick(x, y0, length, tip, mat=chrome, z=fz, handle=True):
        """A pick lying along Y on the foam: a flat shaft from y0 toward -Y, a black handle at y0 and a `tip` at the far
        end ("hook", "diamond", "rake", "ball")."""
        t = 0.0014
        y1 = y0 - length
        box((x, (y0 + y1) / 2, z + t / 2), (0.0028, length, t), mat, white)
        if handle:
            box((x, y0 - 0.025, z + 0.0025), (0.008, 0.055, 0.005), shell, dark)
        if tip == "hook":
            box((x, y1 + 0.001, z + 0.0035), (0.0028, 0.0024, 0.006), mat, white)
        elif tip == "diamond":
            box((x, y1 + 0.003, z + t / 2), (0.006, 0.006, t), mat, white)
        elif tip == "rake":
            for i in range(3):
                box((x, y1 + 0.003 + i * 0.006, z + 0.0025), (0.0028, 0.0022, 0.004), mat, white)
        elif tip == "ball":
            box((x, y1 + 0.002, z + 0.002), (0.005, 0.005, 0.004), mat, white)

    # the base: shell, a foam insert inside its walls and two latches on the front
    tray(0.0, h, wall / 2)
    box((0.0, 0.0, (wall + fz) / 2), (w - 2 * wall - 0.001, d - 2 * wall - 0.001, fz - wall), foam, white)
    for x in (-0.075, 0.075):
        box((x, d / 2 + 0.003, h - 0.008), (0.026, 0.006, 0.016), alum, white)
        box((x, d / 2 + 0.0065, h - 0.004), (0.012, 0.002, 0.01), shell, dark)
    # picks fanned across the left of the foam, handles toward the front
    tips = ["hook", "hook", "diamond", "rake", "rake", "ball", "diamond", "hook"]
    for i, tip in enumerate(tips):
        pick(-0.112 + i * 0.0125, 0.068, 0.105, tip)
    # two tension wrenches: an L of flat chrome each, in front of the padlock
    for i in range(2):
        y = 0.052 - i * 0.014
        box((0.035, y, fz + 0.0008), (0.07, 0.003, 0.0016), chrome, white)
        box((0.0015, y - 0.006, fz + 0.0008), (0.003, 0.012, 0.0016), chrome, white)
    # the practice padlock lying on its back: a brass body, its chrome shackle and a keyway, right of centre
    px, py = 0.035, -0.025
    box((px, py, fz + 0.009), (0.05, 0.04, 0.018), brass, white)
    box((px, py + 0.0205, fz + 0.011), (0.006, 0.001, 0.012), shell, dark)  # the keyway on the +Y face
    for sx in (-0.016, 0.016):
        box((px + sx, py - 0.032, fz + 0.009), (0.007, 0.026, 0.007), chrome, white)
    box((px, py - 0.0485, fz + 0.009), (0.039, 0.007, 0.007), chrome, white)
    # three cut keys along the right edge: a round brass bow, a blade toward -X and its bitting on the +Y edge
    for i in range(3):
        kx, ky = 0.103, -0.058 + i * 0.03
        ctx["tube"]((kx, ky, fz), (kx, ky, fz + 0.002), 0.0115, 12, brass, white, False)
        box((kx - 0.03, ky - 0.001, fz + 0.001), (0.04, 0.006, 0.002), brass, white)
        for j in range(4):
            box((kx - 0.044 + j * 0.008, ky + 0.0028, fz + 0.001), (0.004, 0.003 + 0.0015 * ((i + j) % 3), 0.002), brass, white)

    # the lid, built shut over the base (its outside up), then swung open on the hinge
    before = set(bm.verts)
    lz = h + KIT_LID_H  # the lid's outer face when shut
    tray(h, lz, lz - wall / 2)
    lining_z = lz - wall - 0.004
    box((0.0, 0.0, lining_z), (w - 2 * wall - 0.001, d - 2 * wall - 0.001, 0.008), lining, white)
    for i, tip in enumerate(("rake", "hook")):  # two spare picks on the lining, face down while shut
        pick(-0.03 + i * 0.06, 0.06, 0.1, tip, z=lining_z - 0.004 - 0.0014, handle=False)
        box((-0.03 + i * 0.06, 0.035, lining_z - 0.006), (0.008, 0.055, 0.004), shell, dark)
    box((0.0, -0.01, lining_z - 0.0055), (w - 2 * wall - 0.02, 0.018, 0.003), shell, dark)  # the strap
    lid = [v for v in bm.verts if v not in before]
    # the hinge: rotate about the X axis through the back edge at the rim (y = -d/2, z = h)
    a = math.radians(KIT_LID_OPEN)
    ca, sa = math.cos(a), math.sin(a)
    for v in lid:
        y, z = v.co.y + d / 2, v.co.z - h
        v.co.y, v.co.z = -d / 2 + y * ca - z * sa, h + y * sa + z * ca
    # the hinge barrel along the back edge
    ctx["tube"]((-w / 2 + 0.02, -d / 2 - 0.002, h), (w / 2 - 0.02, -d / 2 - 0.002, h), 0.004, 8, alum, white)
    # turned half round so the open side faces -Y, toward the item renders' camera (tools/render_item_models.py)
    for v in bm.verts:
        v.co.x, v.co.y = -v.co.x, -v.co.y
    # collision: the base, and the open lid as a slab standing behind the hinge (+Y)
    lid_top, lid_y = h + d * sa, d / 2 - min(d * ca, 0.0) + KIT_LID_H * sa
    return [
        ((0.0, 0.0, h / 2), (w / 2, d / 2, h / 2)),
        ((0.0, (lid_y + d / 2) / 2, (h + lid_top) / 2), (w / 2, (lid_y - d / 2) / 2, (lid_top - h) / 2)),
    ]


CHAIN_WIRE = 0.004  # chain, lock_chain: the links' wire radius
CHAIN_LINK = (0.046, 0.028)  # a link's outside length and width; links interlock one inside length apart
CHAIN_PITCH = CHAIN_LINK[0] - 4 * CHAIN_WIRE
PAD_W, PAD_D, PAD_H = 0.05, 0.026, 0.042  # padlock: the laminated body (x, y, z)
PAD_SHACKLE = (0.0042, 0.0155, 0.02)  # the shackle's wire radius, half its centre-line span and its legs' height above the body
# (source TXD, texture) per chain / padlock material, all vanilla: chrome pipe (the links and the shackle), galvanised
# steel (the padlock's plates), a brass bullet casing (its key cylinder), black plastic (the keyway)
LOCK_TEXTURES = [
    ("industrialext.txd", "cj_chromepipe"),
    ("metalbarrier_cj.txd", "CJ_GALVANISED"),
    ("light_fit_ext.txd", "CJ_BULLETBRASS"),
    ("ballys01.txd", "CJ_blackplastic"),
]
CHAIN_TEXTURES = LOCK_TEXTURES[:1]


def _sweep(ctx, path, radius, sides, material, col, closed=False, frames=None):
    """A tube of `sides` round a centre-line `path` (Vectors), closed into a ring or capped at both ends; u runs round
    the wire, so a striped chrome texture lights one side of it. `frames` gives each point's (normal, binormal)."""
    from mathutils import Vector

    bm, paint = ctx["bm"], ctx["paint"]
    n = len(path)
    rings = []
    nrm = None
    for i, p in enumerate(path):
        if frames:
            nrm, bin_ = frames[i]
        else:  # parallel transport: each ring keeps the last one's turn, so a bend never twists the wire
            a, b = path[(i - 1) % n if closed else max(i - 1, 0)], path[(i + 1) % n if closed else min(i + 1, n - 1)]
            t = (b - a).normalized()
            if nrm is None:
                helper = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
                nrm = t.cross(helper).normalized()
            else:
                nrm = (nrm - t * nrm.dot(t)).normalized()
            bin_ = t.cross(nrm).normalized()
        rings.append([bm.verts.new(p + (nrm * math.cos(2 * math.pi * k / sides) + bin_ * math.sin(2 * math.pi * k / sides)) * radius) for k in range(sides)])
    c = col or (0.9, 0.9, 0.9, 1.0)
    night = (c[0] * 0.3, c[1] * 0.3, c[2] * 0.32, 1.0)
    segs = n if closed else n - 1
    for i in range(segs):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for k in range(sides):
            j = (k + 1) % sides
            face = bm.faces.new((r0[k], r0[j], r1[j], r1[k]))
            v0, v1 = i / segs * 2, (i + 1) / segs * 2
            paint(face, [(k / sides, v0), ((k + 1) / sides, v0), ((k + 1) / sides, v1), (k / sides, v1)], c, night, material)
    if not closed:
        for ring in (rings[0], rings[-1]):
            face = bm.faces.new(ring)
            paint(face, [(0.5 + 0.5 * math.cos(2 * math.pi * k / sides), 0.5 + 0.5 * math.sin(2 * math.pi * k / sides)) for k in range(sides)], c, night, material)


def _link(ctx, centre, along, normal, material=0, col=None, size=None):
    """One oval chain link round `centre`: its long axis `along`, its plane's normal `normal` (unit Vectors); `size`
    (wire radius, outside length, outside width, sides round the wire) for another chain than the Chain item's."""
    r, link_l, link_w, sides = size or (CHAIN_WIRE, CHAIN_LINK[0], CHAIN_LINK[1], 6)
    length, width = link_l - 2 * r, link_w - 2 * r  # the wire's centre line
    a, straight = width / 2, length - width
    side = normal.cross(along).normalized()
    pts, frames = [], []
    per_end, per_side = 4, 0
    for end in (1, -1):  # a half circle round each end, then the straight side back
        cy = end * straight / 2
        for k in range(per_end + 1):
            t = math.pi * k / per_end
            dx, dy = a * math.cos(t) * end, a * math.sin(t) * end
            pts.append((dx, cy + dy))
        for k in range(1, per_side + 1):
            pts.append((-a * end, cy - end * straight * k / (per_side + 1)))
    # (x across, y along) -> world; the frame's normal points out of the oval in its plane, the binormal along `normal`
    path = [centre + side * x + along * y for x, y in pts]
    n = len(path)
    for i in range(n):
        t = (path[(i + 1) % n] - path[i - 1]).normalized()
        frames.append((t.cross(normal).normalized(), normal))
    _sweep(ctx, path, r, sides, material, col, closed=True, frames=frames)


def _chain(ctx, centres, first_flat=True, ends=None):
    """Links through `centres` (Vectors), each pointing at its neighbours, lying flat and standing upright by turns; a
    flat one rests on z = wire radius, an upright one on its edge. `ends` {index: (along, normal)} fixes a link's frame."""
    from mathutils import Vector

    up = Vector((0, 0, 1))
    n = len(centres)
    for i, c in enumerate(centres):
        if ends and i in ends:
            along, normal = ends[i]
        else:
            along = (centres[min(i + 1, n - 1)] - centres[max(i - 1, 0)]).normalized()
            flat = (i % 2 == 0) == first_flat
            normal = (up - along * along.dot(up)).normalized() if flat else along.cross(up).normalized()
            if not flat:
                c = Vector((c.x, c.y, CHAIN_LINK[1] / 2))
        _link(ctx, c, along, normal, 0, (0.88, 0.88, 0.9, 1.0) if i % 2 else (0.78, 0.78, 0.8, 1.0))


def _spaced(points, step, count=None):
    """Points along the polyline `points` `step` apart (or `count` of them spread over its whole length)."""
    seg = [(points[i + 1] - points[i]).length for i in range(len(points) - 1)]
    total = sum(seg)
    if count:
        step = total / (count - 1)
    out, want, run = [], 0.0, 0.0
    for i, s in enumerate(seg):
        while want <= run + s + 1e-9 and (not count or len(out) < count):
            f = (want - run) / s if s else 0.0
            out.append(points[i].lerp(points[i + 1], f))
            want += step
        run += s
    if count and len(out) < count:
        out.append(points[-1].copy())
    return out


def _padlock(ctx, xf):
    """The padlock in its own frame, mapped through xf(Vector) -> Vector: a laminated steel body PAD_W x PAD_D x PAD_H
    with z = 0 underneath, a brass key cylinder and a black keyway in the bottom, four rivets on each face, and a
    chrome shackle standing on the top, its arc in the x-z plane. Returns the shackle's centre line (local)."""
    from mathutils import Vector

    bm, paint = ctx["bm"], ctx["paint"]
    chrome, steel, brass, black = 0, 1, 2, 3

    def block(c, s, mat, col):
        cx, cy, cz = c
        hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2
        p = [bm.verts.new(xf(Vector((cx + sx * hx, cy + sy * hy, cz + sz * hz)))) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
        night = (col[0] * 0.3, col[1] * 0.3, col[2] * 0.32, 1.0)
        for a, b, cc, d in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)):
            paint(bm.faces.new((p[a], p[b], p[cc], p[d])), [(0, 0), (1, 0), (1, 1), (0, 1)], col, night, mat)

    def cyl(c0, c1, r, sides, mat, col):
        _sweep(ctx, [xf(Vector(c0)), xf(Vector(c1))], r, sides, mat, col)

    # seven plates, every other one a hair narrower: the grooves of a laminated lock
    plates = 7
    ph = PAD_H / plates
    for i in range(plates):
        inset = 0.0006 if i % 2 else 0.0
        shade = (0.86, 0.86, 0.88, 1.0) if i % 2 else (0.7, 0.7, 0.72, 1.0)
        block((0.0, 0.0, ph * (i + 0.5)), (PAD_W - 2 * inset, PAD_D - 2 * inset, ph), steel, shade)
    for x in (-PAD_W / 2 + 0.006, PAD_W / 2 - 0.006):  # rivets through the plates
        for z in (0.007, PAD_H - 0.007):
            cyl((x, -PAD_D / 2 - 0.0008, z), (x, PAD_D / 2 + 0.0008, z), 0.0024, 8, chrome, (0.95, 0.95, 0.95, 1.0))
    # the key cylinder and its keyway in the bottom face
    cyl((0.0, 0.0, -0.0004), (0.0, 0.0, 0.0006), 0.0075, 12, brass, (0.92, 0.9, 0.86, 1.0))
    block((0.0, 0.0, -0.0006), (0.0015, 0.0085, 0.0008), black, (0.25, 0.25, 0.26, 1.0))
    # the shackle: two legs out of the top, joined by a half circle
    r, a, legs = PAD_SHACKLE
    top = PAD_H + legs
    line = [Vector((-a, 0.0, PAD_H - 0.004)), Vector((-a, 0.0, PAD_H)), Vector((-a, 0.0, top))]
    line += [Vector((-a * math.cos(math.pi * k / 10), 0.0, top + a * math.sin(math.pi * k / 10))) for k in range(1, 10)]
    line += [Vector((a, 0.0, top)), Vector((a, 0.0, PAD_H)), Vector((a, 0.0, PAD_H - 0.004))]
    _sweep(ctx, [xf(p) for p in line], r, 8, chrome, (0.95, 0.95, 0.96, 1.0))
    return line


def _ground(ctx):
    """Moves the model so its base is centred on x and y with z = 0 at the lowest point; returns its half extents."""
    vs = ctx["bm"].verts
    lo = [min(v.co[i] for v in vs) for i in range(3)]
    hi = [max(v.co[i] for v in vs) for i in range(3)]
    shift = ((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2])
    for v in vs:
        v.co.x, v.co.y, v.co.z = v.co.x - shift[0], v.co.y - shift[1], v.co.z - shift[2]
    return [(hi[i] - lo[i]) / 2 for i in range(3)]


def build_chain(ctx):
    """About 0.6 m of steel chain lying in a loose S on the ground: 20 links, flat and upright by turns."""
    from mathutils import Vector

    curve = [Vector((-0.24 + 0.48 * t / 40, 0.07 * math.sin(t / 40 * 2 * math.pi) * (0.6 + 0.4 * t / 40), 0.0)) for t in range(41)]
    centres = [Vector((p.x, p.y, CHAIN_WIRE)) for p in _spaced(curve, CHAIN_PITCH)][:20]
    _chain(ctx, centres)
    hx, hy, hz = _ground(ctx)
    return [((0.0, 0.0, hz), (hx, hy, hz))]


def build_padlock(ctx):
    """A laminated steel padlock standing on its base, 0.05 x 0.026 m, 0.078 m to the top of its shackle."""
    _padlock(ctx, lambda v: v)
    _ground(ctx)
    r, a, legs = PAD_SHACKLE
    return [((0.0, 0.0, PAD_H / 2), (PAD_W / 2, PAD_D / 2, PAD_H / 2)), ((0.0, 0.0, PAD_H + (legs + a + r) / 2), (a + r, r, (legs + a + r) / 2))]


def _lock_chain(ctx, padlock, depth):
    """The chain closed into a loop on the ground by a padlock lying on its back (its front face up), the shackle through
    the two end links. `padlock(ctx, xf)` builds the lock through xf and returns its shackle's centre line (two legs of
    three points, a nine-point arc) and wire radius; `depth` is its body's front-to-back size."""
    from mathutils import Vector

    # the padlock on its back: local z (up the lock) -> world +y, its front (-y) -> world up
    lift = depth / 2
    base = Vector((0.0, -0.17, 0.0))
    xf = lambda v: base + Vector((v.x, v.z, -v.y + lift))  # noqa: E731
    line, r = padlock(ctx, xf)
    # the end links sit on the shackle's arc either side of its crown, their holes round the wire
    picks = (5, 9)  # 54 degrees round the arc from each leg
    shackle = [xf(p) for p in line]
    anchors = []
    for k in picks:
        p = shackle[k]
        tangent = (shackle[k + 1] - shackle[k - 1]).normalized()
        along = Vector((0, 0, 1)).cross(tangent).normalized()  # flat on the ground, square to the wire
        if along.y < 0:
            along = -along
        anchors.append((p, along, tangent))
    # the loop: from one end link out round a circle and back to the other
    (p0, al0, t0), (p1, al1, t1) = anchors
    centre, radius = Vector((0.0, 0.03, 0.0)), 0.12
    ang0, ang1 = math.atan2(p0.y - centre.y, p0.x - centre.x), math.atan2(p1.y - centre.y, p1.x - centre.x)
    if ang1 > ang0:
        ang1 -= 2 * math.pi
    # an end link hangs on the wire by its inner end, so its centre sits out from the shackle
    hang = (CHAIN_LINK[0] - 4 * CHAIN_WIRE) / 2 - r
    s0, s1 = p0 + al0 * hang, p1 + al1 * hang
    steps = 48
    arc = [s0]
    for s in range(1, steps):
        ang = ang0 + (ang1 - ang0) * s / steps
        arc.append(Vector((centre.x + radius * math.cos(ang), centre.y + radius * math.sin(ang), 0.0)))
    arc.append(s1)
    total = sum((arc[i + 1] - arc[i]).length for i in range(len(arc) - 1))
    count = max(3, round(total / CHAIN_PITCH) + 1)
    if count % 2 == 0:
        count += 1  # both end links stand upright on the shackle, so the count is odd
    centres = [Vector((c.x, c.y, CHAIN_WIRE)) for c in _spaced(arc, 0, count)]
    centres[0], centres[-1] = s0, s1
    ends = {0: (al0, t0), count - 1: (al1, t1)}
    _chain(ctx, centres, first_flat=False, ends=ends)
    hx, hy, hz = _ground(ctx)
    return [((0.0, 0.0, hz), (hx, hy, hz))]


def build_lock_chain(ctx):
    """The chain closed into a loop by the keyed padlock."""
    return _lock_chain(ctx, lambda c, xf: (_padlock(c, xf), PAD_SHACKLE[0]), PAD_D)


HOIST_LINK = (0.01, 0.085, 0.052, 6)  # shutter_chain: the hand chain's wire radius, link length and width, sides round the wire
HOIST_WHEEL = 0.12  # the pocket wheel's radius to the chain's centre line; the two falls hang this far either side
HOIST_DROP = 3.4  # from the bottom of the loop up to the wheel's axle
HOIST_STANDOFF = 0.14  # from the chain's plane back to the wall the bracket is fixed to (-y)
HOIST_TEXTURES = LOCK_TEXTURES[:2]  # chrome chain, galvanised wheel and bracket


def build_shutter_chain(ctx):
    """The hand chain of a manual roller door: an endless loop of steel chain over a pocket wheel on a wall bracket,
    hanging HOIST_DROP to the bottom of its loop. Origin under the wheel at the loop's lowest point; the falls are
    either side of x = 0 in the x-z plane, the bracket goes back to a wall plate at y = -HOIST_STANDOFF."""
    from mathutils import Vector

    tube, box = ctx["tube"], ctx["box"]
    wire, link_l = HOIST_LINK[0], HOIST_LINK[1]
    pitch = link_l - 4 * wire
    r, top = HOIST_WHEEL, HOIST_DROP
    bottom = r + wire  # the centre of the loop's lower turn
    # the loop's centre line: down the -x fall, round the bottom, up the +x fall, over the wheel
    path = [Vector((-r, 0.0, top))]
    path += [Vector((-r, 0.0, bottom))]
    path += [Vector((-r * math.cos(math.pi * k / 12), 0.0, bottom - r * math.sin(math.pi * k / 12))) for k in range(1, 12)]
    path += [Vector((r, 0.0, bottom)), Vector((r, 0.0, top))]
    path += [Vector((r * math.cos(math.pi * k / 16), 0.0, top + r * math.sin(math.pi * k / 16))) for k in range(1, 17)]
    total = sum((path[i + 1] - path[i]).length for i in range(len(path) - 1))
    count = int(total / pitch) // 2 * 2  # even, so the loop closes flat to upright
    centres = _spaced(path, 0, count + 1)[:count]
    ahead = Vector((0.0, 1.0, 0.0))
    for i, c in enumerate(centres):
        along = (centres[(i + 1) % count] - centres[i - 1]).normalized()
        normal = ahead if i % 2 == 0 else along.cross(ahead).normalized()
        _link(ctx, c, along, normal, 0, (1.0, 1.0, 1.0, 1.0) if i % 2 else (0.92, 0.92, 0.94, 1.0), HOIST_LINK)
    grey, dark = (0.95, 0.95, 0.97, 1.0), (0.7, 0.7, 0.72, 1.0)
    # the pocket wheel: a rim either side of the chain, a hub, the axle back into the bracket
    for y in (-0.032, 0.032):
        tube((0.0, y - 0.006, top), (0.0, y + 0.006, top), r + 0.03, 20, 1, grey, False)
    tube((0.0, -0.016, top), (0.0, 0.016, top), r - 0.02, 16, 1, dark, False)
    tube((0.0, -HOIST_STANDOFF + 0.01, top), (0.0, 0.03, top), 0.022, 10, 1, dark)
    # the bracket: an arm from the axle down and back to a plate on the wall
    box((0.0, -HOIST_STANDOFF / 2 - 0.02, top - 0.03), (0.05, HOIST_STANDOFF - 0.03, 0.1), 1, grey)
    box((0.0, -HOIST_STANDOFF + 0.006, top - 0.02), (0.22, 0.012, 0.3), 1, grey)
    for x in (-0.08, 0.08):  # the plate's bolts
        for z in (-0.13, 0.09):
            tube((x, -HOIST_STANDOFF + 0.012, top + z), (x, -HOIST_STANDOFF + 0.022, top + z), 0.012, 6, 0, dark, False)
    # collision only round the wheel and bracket, so the hanging chain never stops a player
    return [((0.0, -HOIST_STANDOFF / 2 + 0.02, top), (r + 0.03, HOIST_STANDOFF / 2 + 0.02, r + 0.03))]


COMBO_W, COMBO_D, COMBO_H = 0.046, 0.024, 0.05  # combo_padlock: the die-cast body (x, y, z)
COMBO_DIAL = (0.009, 0.0096, 0.0108, 0.018)  # a dial wheel's radius and width, the wheels' spacing and their axis' height
COMBO_SHOWN = (2, 7, 4, 9)  # the digits the four wheels show to the front
# (source TXD, texture) per combo_padlock material, all vanilla: chrome pipe (shackle, bezel), the counter's red (the
# body), galvanised steel (the dials' cores), the motel's door numbers (black 1 to 9 over alpha, round the dials)
COMBO_TEXTURES = [
    ("industrialext.txd", "cj_chromepipe"),
    ("cj_airprt.txd", "CJ_red_COUNTER"),
    ("metalbarrier_cj.txd", "CJ_GALVANISED"),
    ("imy_motel.txd", "mp_motel_numbers"),
]


COMBO_SHACKLE = (0.004, 0.0145, 0.022)  # the shackle's wire radius, half its span and its legs' height above the body
# the shackle's long leg (-X) reaches COMBO_LONG_LEG into the body and turns there; the short one (+X) goes
# COMBO_SHORT_LEG into its hole when shut. Open, the shackle stands COMBO_RAISE higher (the short leg clear of the body)
# and has turned COMBO_TURN degrees on the long leg. items/client/combo.lua moves combo_shackle by the same numbers.
COMBO_LONG_LEG, COMBO_SHORT_LEG, COMBO_RAISE, COMBO_TURN = 0.016, 0.004, 0.01, 90.0


def _combo_padlock(ctx, xf, body=True, shackle=True, raise_=0.0, turn=0.0, shift=0.0):
    """The four-dial combination padlock in its own frame, mapped through xf(Vector) -> Vector: a red die-cast body
    COMBO_W x COMBO_D x COMBO_H with z = 0 underneath, its four dials across the front (-Y) in a chrome bezel, each a
    nine-sided steel drum with its COMBO_SHOWN digit on the facet that faces the front, and a chrome shackle on top, its
    arc in the x-z plane when shut. `body` / `shackle` leave either part out; the shackle stands `raise_` higher and has
    turned `turn` degrees on its long leg, and moves `shift` along X (the shackle alone, its long leg on the origin).
    Returns the shackle's centre line (local, shut) and its wire radius."""
    from mathutils import Vector

    bm, paint = ctx["bm"], ctx["paint"]
    chrome, red, steel, digits = 0, 1, 2, 3
    white = (0.92, 0.92, 0.92, 1.0)
    night = (0.28, 0.28, 0.29, 1.0)
    w, d, h = COMBO_W, COMBO_D, COMBO_H
    r, dw, pitch, az = COMBO_DIAL

    def block(c, s, mat, rect=(0, 0, 1, 1)):
        cx, cy_, cz = c
        hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2
        v = [bm.verts.new(xf(Vector((cx + sx * hx, cy_ + sy * hy, cz + sz * hz)))) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
        u0, v0, u1, v1 = rect
        for a, b, cc, e in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)):
            paint(bm.faces.new((v[a], v[b], v[cc], v[e])), [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], white, night, mat)

    sr, sa, legs = COMBO_SHACKLE
    top = h + legs
    line = [Vector((-sa, 0.0, h - COMBO_LONG_LEG)), Vector((-sa, 0.0, h)), Vector((-sa, 0.0, top))]
    line += [Vector((-sa * math.cos(math.pi * k / 10), 0.0, top + sa * math.sin(math.pi * k / 10))) for k in range(1, 10)]
    line += [Vector((sa, 0.0, top)), Vector((sa, 0.0, h)), Vector((sa, 0.0, h - COMBO_SHORT_LEG))]
    if shackle:
        ca, sn = math.cos(math.radians(turn)), math.sin(math.radians(turn))

        def moved(p):  # turned on the long leg's axis (x = -sa, y = 0), raised, shifted
            x, y = p.x + sa, p.y
            return Vector((-sa + x * ca - y * sn + shift, x * sn + y * ca, p.z + raise_))

        _sweep(ctx, [xf(moved(p)) for p in line], sr, 8, chrome, (0.95, 0.95, 0.96, 1.0))
    if not body:
        return line, sr
    block((0.0, 0.0, h / 2), (w, d, h), red)
    sides = 9
    step = 2 * math.pi / sides
    # the dials: a wheel's axis along X, set into the body so the facet facing the front stands just proud of it
    front = -d / 2
    cy = front + r * math.cos(step / 2) - 0.0015
    # the bezel: a chrome window round that row of facets, flatter than the dials stand out so it hides no digit
    half = r * math.sin(step / 2)
    for z in (az + half + 0.0016, az - half - 0.0016):
        block((0.0, front - 0.0005, z), (4 * pitch + 0.004, 0.001, 0.0018), chrome)
    for x in (-2 * pitch - 0.0008, 2 * pitch + 0.0008):
        block((x, front - 0.0005, az), (0.0024, 0.001, 2 * half + 0.005), chrome)

    def at(x, a, rad):  # a = 0 faces the front (-Y), growing upward
        return xf(Vector((x, cy - rad * math.cos(a), az + rad * math.sin(a))))

    for i, shown in enumerate(COMBO_SHOWN):
        xc = (i - 1.5) * pitch
        x0, x1 = xc - dw / 2, xc + dw / 2
        # the wheel, a closed nine-sided steel drum with a facet square to the front
        rings = [[bm.verts.new(at(x, (k - 0.5) * step, r)) for k in range(sides)] for x in (x0, x1)]
        for k in range(sides):
            j = (k + 1) % sides
            face = bm.faces.new((rings[0][k], rings[1][k], rings[1][j], rings[0][j]))
            paint(face, [(0, 0), (1, 0), (1, 0.25), (0, 0.25)], white, night, steel)
        for ring in rings:
            paint(bm.faces.new(ring), [(0.5, 0.5)] * sides, white, night, steel)
        # its shown digit on that facet: one cell of the motel numbers (a 3 x 3 grid, each cell twice as tall as wide)
        col, row = (shown - 1) % 3, (shown - 1) // 3
        rect = (col / 3, 1 - (row + 1) / 3, (col + 1) / 3, 1 - row / 3)
        facet_y = cy - r * math.cos(step / 2)
        block((xc, facet_y - 0.0002, az), (half, 0.0003, 2 * half), digits, rect)
    return line, sr


def _combo_boxes(raise_=0.0):
    w, d, h = COMBO_W, COMBO_D, COMBO_H
    sr, sa, legs = COMBO_SHACKLE
    tall = legs + sa + sr
    return [((0.0, 0.0, h / 2), (w / 2, d / 2, h / 2)), ((0.0, 0.0, h + raise_ + tall / 2), (sa + sr, sa + sr, tall / 2))]


def build_combo_padlock(ctx):
    """The four-dial combination padlock standing on its base, its dials to the front (-Y), open: the shackle up and
    turned out on its long leg. The item model; a shut one is combo_padlock_shut."""
    _combo_padlock(ctx, lambda v: v, raise_=COMBO_RAISE, turn=COMBO_TURN)
    return _combo_boxes(COMBO_RAISE)


def build_combo_padlock_shut(ctx):
    """The combination padlock shut: the shackle down, its short leg in its hole."""
    _combo_padlock(ctx, lambda v: v)
    return _combo_boxes()


def build_combo_padlock_body(ctx):
    """The combination padlock without its shackle, for the close-up that moves combo_shackle (items client)."""
    _combo_padlock(ctx, lambda v: v, shackle=False)
    return _combo_boxes()[:1]


def build_combo_shackle(ctx):
    """The combination padlock's shackle alone, shut, its long leg's axis on the origin (x = 0, y = 0) and z as the
    body's: the close-up turns it about Z and raises it."""
    _combo_padlock(ctx, lambda v: v, body=False, shift=COMBO_SHACKLE[1])
    sr, sa, legs = COMBO_SHACKLE
    tall = legs + sa + sr + COMBO_LONG_LEG
    return [((sa, 0.0, COMBO_H - COMBO_LONG_LEG + tall / 2), (sa + sr, sr, tall / 2))]


def build_combo_lock_chain(ctx):
    """The chain closed into a loop by the combination padlock, its dials up."""
    return _lock_chain(ctx, _combo_padlock, COMBO_D)


# (source TXD, texture) per tow_bar material, all vanilla (found with gta-scout): black steel (the receiver and its
# mounting bar), galvanised steel (the ball mount), chrome pipe (the ball, its nut and the hitch pin)
TOWBAR_TEXTURES = [("fences.txd", "blackmetal"), ("metalbarrier_cj.txd", "CJ_GALVANISED"), ("industrialext.txd", "cj_chromepipe")]
TOWBAR_BALL = 0.025  # tow_bar: the ball's radius; its centre is the model's origin
# rope_coil: a twisted hemp rope (gta_int.img's gym rope, its strands along u), wound into a coil
ROPE_TEXTURES = [("dogsgym.txd", "Gym_rope")]
ROPE_R = 0.012  # the rope's radius
ROPE_BAND = (0.16, 0.84)  # the part of Gym_rope's height the rope fills (black above and below it)


def _sphere(ctx, centre, radius, rings, sides, material, col):
    """A UV sphere; its texture wraps once round it."""
    bm, paint = ctx["bm"], ctx["paint"]
    cx, cy, cz = centre
    night = (col[0] * 0.3, col[1] * 0.3, col[2] * 0.32, 1.0)
    grid = []
    for i in range(rings + 1):
        phi = math.pi * i / rings
        z, r = -math.cos(phi) * radius, math.sin(phi) * radius
        grid.append([bm.verts.new((cx + r * math.cos(2 * math.pi * k / sides), cy + r * math.sin(2 * math.pi * k / sides), cz + z)) for k in range(sides)])
    for i in range(rings):
        for k in range(sides):
            j = (k + 1) % sides
            quad = [grid[i][k], grid[i][j], grid[i + 1][j], grid[i + 1][k]]
            uvs = [(k / sides, i / rings), ((k + 1) / sides, i / rings), ((k + 1) / sides, (i + 1) / rings), (k / sides, (i + 1) / rings)]
            if i == 0:  # the poles' rings collapse to one point: drop the duplicate corner
                quad, uvs = quad[1:], uvs[1:]
            elif i == rings - 1:
                quad, uvs = quad[:2] + quad[3:], uvs[:2] + uvs[3:]
            paint(bm.faces.new(quad), uvs, col, night, material)
    # the collapsed pole rings left duplicate vertices: merge them
    import bmesh

    bmesh.ops.remove_doubles(bm, verts=grid[0] + grid[-1], dist=1e-6)


def build_tow_bar(ctx):
    """A ball-type tow bar (class II receiver hitch), the ball at the origin and the bar running forward (+Y) under the
    car from it: a 50 mm chrome ball on a neck and nut, a galvanised ball mount whose shank slides into a black square
    receiver tube, a chrome hitch pin through the tube, and the receiver's mounting bar rising into the car's underside.
    Fitted at a vehicle's trailer_attach dummy, so a hitched trailer's coupler lands on the ball."""
    box, tube = ctx["box"], ctx["tube"]
    black, galv, chrome = 0, 1, 2
    white, dim = (0.95, 0.95, 0.96, 1.0), (0.62, 0.62, 0.64, 1.0)
    _sphere(ctx, (0.0, 0.0, 0.0), TOWBAR_BALL, 8, 16, chrome, white)
    tube((0.0, 0.0, -0.05), (0.0, 0.0, -0.012), 0.012, 12, chrome, white)  # the neck
    tube((0.0, 0.0, -0.075), (0.0, 0.0, -0.062), 0.022, 6, chrome, dim)  # the nut under the mount
    # the ball mount: a plate under the ball, dropping to a shank that runs forward into the receiver
    box((0.0, 0.015, -0.056), (0.075, 0.11, 0.012), galv, None)
    box((0.0, 0.08, -0.04), (0.05, 0.035, 0.045), galv, None)
    box((0.0, 0.2, -0.04), (0.044, 0.25, 0.044), galv, None)
    # the receiver tube round the shank, its square mouth a little bigger, the pin across it
    box((0.0, 0.25, -0.04), (0.062, 0.24, 0.062), black, None)
    box((0.0, 0.135, -0.04), (0.07, 0.012, 0.07), black, None)
    tube((-0.05, 0.2, -0.04), (0.05, 0.2, -0.04), 0.007, 8, chrome, white)
    tube((0.05, 0.2, -0.04), (0.05, 0.2, -0.06), 0.003, 6, chrome, dim)  # the pin's clip
    # the mounting bar: up from the receiver's back end into the car, then across under the bumper
    box((0.0, 0.39, 0.0), (0.06, 0.05, 0.14), black, None)
    box((0.0, 0.39, 0.085), (0.34, 0.04, 0.04), black, None)
    for x in (-0.15, 0.15):  # the brackets that bolt it to the chassis
        box((x, 0.39, 0.125), (0.04, 0.07, 0.04), galv, None)
    return [((0.0, 0.2, -0.02), (0.04, 0.22, 0.06))]


def _rope_sweep(ctx, path, radius, sides, col):
    """The rope along `path` (Vectors), capped at both ends: Gym_rope's strands run along it (u by arc length, one
    tile per 2.8 radii) and its band of rope wraps once round it."""
    from mathutils import Vector

    bm, paint = ctx["bm"], ctx["paint"]
    night = (col[0] * 0.3, col[1] * 0.3, col[2] * 0.32, 1.0)
    rings, nrm, run, us = [], None, 0.0, []
    for i, p in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        t = (b - a).normalized()
        if nrm is None:
            nrm = t.cross(Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))).normalized()
        else:
            nrm = (nrm - t * nrm.dot(t)).normalized()
        bin_ = t.cross(nrm).normalized()
        rings.append([bm.verts.new(p + (nrm * math.cos(2 * math.pi * k / sides) + bin_ * math.sin(2 * math.pi * k / sides)) * radius) for k in range(sides)])
        if i:
            run += (p - path[i - 1]).length
        us.append(run / (radius * 2.8))
    v0, v1 = ROPE_BAND
    for i in range(len(path) - 1):
        for k in range(sides):
            j = k + 1
            va, vb = v0 + (v1 - v0) * k / sides, v0 + (v1 - v0) * j / sides
            face = bm.faces.new((rings[i][k], rings[i][j % sides], rings[i + 1][j % sides], rings[i + 1][k]))
            paint(face, [(us[i], va), (us[i], vb), (us[i + 1], vb), (us[i + 1], va)], col, night, 0)
    for ring in (rings[0], rings[-1]):
        face = bm.faces.new(ring)
        paint(face, [(0.5 + 0.1 * math.cos(2 * math.pi * k / sides), 0.5 + 0.1 * math.sin(2 * math.pi * k / sides)) for k in range(sides)], col, night, 0)


def build_rope_coil(ctx):
    """About 5 m of hemp rope wound into a coil lying on the ground: six turns of 0.13 m, each one a little higher and
    wider where it crosses the last, the outer end trailing out and its tail tied round the coil."""
    from mathutils import Vector

    turns, per_turn, r0 = 6, 24, 0.13
    pts = []
    for s in range(turns * per_turn + 1):
        a = 2 * math.pi * s / per_turn
        lap = s / per_turn
        r = r0 + 0.011 * lap + 0.006 * math.sin(a * 2 + lap * 1.7)  # hand-wound: not quite round, turns apart
        z = ROPE_R + 0.004 * lap + 0.014 * (0.5 + 0.5 * math.sin(a + lap * 2.1))  # each turn rides over the last somewhere
        pts.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    # the free end runs out across the floor in a lazy curve
    end = pts[-1]
    for s in range(1, 13):
        f = s / 12
        pts.append(Vector((end.x + 0.03 * f, end.y + 0.22 * f, ROPE_R + (end.z - ROPE_R) * (1 - f) ** 2)) + Vector((0.04 * math.sin(f * math.pi), 0, 0)))
    _rope_sweep(ctx, pts, ROPE_R, 8, (0.92, 0.86, 0.74, 1.0))
    # a tie of the same rope round the coil's bundle on the -X side
    mid, tr = r0 + 0.0055 * turns, 0.0055 * turns + 2.2 * ROPE_R  # round the bundle's middle
    tie = [Vector((-mid + tr * math.cos(2 * math.pi * k / 16), 0.0, 0.03 + 0.8 * tr * math.sin(2 * math.pi * k / 16))) for k in range(17)]
    _rope_sweep(ctx, tie, ROPE_R * 0.7, 6, (0.85, 0.79, 0.67, 1.0))
    hx, hy, hz = _ground(ctx)
    return [((0.0, 0.0, hz), (hx, hy, hz))]


def _tube(ctx):
    """ctx["tube"] with the texture wrapped once round the cylinder (u round, v along) instead of whole on every side face,
    so paper, plated and painted cylinders read as one surface. Same arguments: (start, end, radius, segs, material, col,
    extend=True)."""
    from mathutils import Vector
    bm, paint = ctx["bm"], ctx["paint"]

    def tube(start, end, radius, segs, material, col, extend=True):
        a, b = Vector(start), Vector(end)
        axis = (b - a).normalized()
        if extend:
            a, b = a - axis * radius * 0.5, b + axis * radius * 0.5
        helper = Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))
        u = axis.cross(helper).normalized()
        w = axis.cross(u)
        c = col or (0.9, 0.9, 0.9, 1.0)
        night = (c[0] * 0.3, c[1] * 0.3, c[2] * 0.32, 1.0)
        rings = [[bm.verts.new(p + (u * math.cos(2 * math.pi * i / segs) + w * math.sin(2 * math.pi * i / segs)) * radius) for i in range(segs)] for p in (a, b)]
        for i in range(segs):
            j = (i + 1) % segs
            paint(bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i])), [(i / segs, 0), ((i + 1) / segs, 0), ((i + 1) / segs, 1), (i / segs, 1)], c, night, material)
        disc = [(0.5 + 0.5 * math.cos(2 * math.pi * i / segs), 0.5 + 0.5 * math.sin(2 * math.pi * i / segs)) for i in range(segs)]
        for ring in rings:
            paint(bm.faces.new(ring), disc, c, night, material)

    return tube


def _torus(ctx, centre, big, small, segs, sides, material, col, axis="z", repeats=None):
    """A ring of tube `small` round a circle of radius `big` about `centre`, its plane normal to Z (or Y), the texture wrapped
    once round the tube and `segs` times along the ring (or `repeats` if supplied)."""
    from mathutils import Vector
    bm, paint = ctx["bm"], ctx["paint"]
    c = col or (0.9, 0.9, 0.9, 1.0)
    night = (c[0] * 0.3, c[1] * 0.3, c[2] * 0.32, 1.0)
    o = Vector(centre)
    up = Vector((0, 0, 1)) if axis == "z" else Vector((0, 1, 0))
    def at(i, k):
        a, b = 2 * math.pi * i / segs, 2 * math.pi * k / sides
        radial = Vector((math.cos(a), math.sin(a), 0.0)) if axis == "z" else Vector((math.cos(a), 0.0, math.sin(a)))
        return o + radial * (big + small * math.cos(b)) + up * small * math.sin(b)
    grid = [[bm.verts.new(at(i, k)) for k in range(sides)] for i in range(segs)]
    for i in range(segs):
        for k in range(sides):
            i2, k2 = (i + 1) % segs, (k + 1) % sides
            u0, u1 = (0, 1) if repeats is None else (i * repeats / segs, (i + 1) * repeats / segs)
            paint(bm.faces.new((grid[i][k], grid[i2][k], grid[i2][k2], grid[i][k2])), [(u0, k / sides), (u1, k / sides), (u1, (k + 1) / sides), (u0, (k + 1) / sides)], c, night, material)


def _obox(ctx, centre, axes, size, material, col, rect=None):
    """A box along three orthonormal `axes` (Vectors), `size` measured along them, every face mapped to `rect`."""
    from mathutils import Vector
    bm, paint = ctx["bm"], ctx["paint"]
    c = Vector(centre)
    h = [a * (s / 2) for a, s in zip(axes, size)]
    v = [bm.verts.new(c + sx * h[0] + sy * h[1] + sz * h[2]) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    col = col or (0.9, 0.9, 0.9, 1.0)
    u0, v0, u1, v1 = rect or (0, 0, 1, 1)
    for a, b, cc, d in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)):
        paint(bm.faces.new((v[a], v[b], v[cc], v[d])), [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], col, (col[0] * 0.3, col[1] * 0.3, col[2] * 0.32, 1.0), material)


def _radial(angle, axis="y"):
    """The (radial, tangential, axial) unit vectors at `angle` (degrees) round an axis along Y or Z."""
    from mathutils import Vector
    a = math.radians(angle)
    if axis == "y":
        return Vector((math.cos(a), 0.0, math.sin(a))), Vector((-math.sin(a), 0.0, math.cos(a))), Vector((0.0, 1.0, 0.0))
    return Vector((math.cos(a), math.sin(a), 0.0)), Vector((-math.sin(a), math.cos(a), 0.0)), Vector((0.0, 0.0, 1.0))


MOTOR_AXIS_Z = 0.085  # motor.dff: the shaft's height above the feet
# (source TXD, texture) per motor material, all vanilla and found with gta-scout: the blue container paint (its ribs read as
# the frame's cooling fins), a cast end bell, chrome shaft, black fan cowl, the bistro's louvre on the cowl, rubber gland
MOTOR_TEXTURES = [("continx.txd", "frate64_blue"), ("hubprops2_sfse.txd", "Alumox64b"), ("industrialext.txd", "cj_chromepipe"), ("ballys01.txd", "CJ_blackplastic"), ("bistro.txd", "vent_64"), ("cj_airprt.txd", "CJ_RUBBER")]


def build_motor(ctx):
    """A small three-phase induction motor, 0.31 m: a blue finned frame along Y on two cast feet, a terminal box on top with
    a cable gland out of +X, the cast drive-end bell and a keyed chrome shaft out of +Y, a black fan cowl with a louvred
    end on -Y and an aluminium rating plate on -X. Origin at the base's centre."""
    from mathutils import Vector

    box, tube = ctx["box"], _tube(ctx)
    blue, cast, chrome, black, vent, rubber = 0, 1, 2, 3, 4, 5
    white, dim, dark = (0.9, 0.9, 0.9, 1.0), (0.65, 0.65, 0.65, 1.0), (0.4, 0.4, 0.42, 1.0)
    z = MOTOR_AXIS_Z
    tube((0.0, -0.1, z), (0.0, 0.08, z), 0.066, 16, blue, None, False)
    for k in range(16):  # cooling fins round the frame, none over the feet
        angle = k * 22.5 + 11.25
        if 225 < angle < 315:
            continue
        radial, tangent, axial = _radial(angle)
        _obox(ctx, (radial * 0.074) + Vector((0.0, -0.01, z)), (radial, tangent, axial), (0.018, 0.005, 0.17), blue, dim)
    for y in (-0.065, 0.045):  # the feet: a pad and a web up to the frame
        box((0.0, y, 0.008), (0.15, 0.035, 0.016), blue, dim)
        box((0.0, y, 0.03), (0.09, 0.028, 0.04), blue, dim)
    tube((0.0, 0.08, z), (0.0, 0.102, z), 0.062, 16, cast, None, False)
    tube((0.0, 0.102, z), (0.0, 0.114, z), 0.032, 12, cast, dim, False)
    for k in range(4):  # the bell's through-bolts
        radial, _, _ = _radial(45 + k * 90)
        p = radial * 0.05
        tube((p.x, 0.1, z + p.z), (p.x, 0.106, z + p.z), 0.006, 6, chrome, dim, False)
    tube((0.0, 0.114, z), (0.0, 0.165, z), 0.011, 10, chrome, white, False)
    box((0.0, 0.142, z + 0.0105), (0.006, 0.04, 0.003), black, None)  # the key
    tube((0.0, -0.1, z), (0.0, -0.145, z), 0.068, 16, black, dark, False)
    tube((0.0, -0.145, z), (0.0, -0.147, z), 0.06, 16, vent, white, False)  # the cowl's louvred end
    tz = z + 0.066 + 0.016
    box((0.0, 0.005, tz), (0.07, 0.08, 0.04), blue, None)
    box((0.0, 0.005, tz + 0.022), (0.076, 0.086, 0.006), blue, dim)
    for x, y in ((-0.03, -0.034), (0.03, -0.034), (-0.03, 0.044), (0.03, 0.044)):
        tube((x, y, tz + 0.025), (x, y, tz + 0.028), 0.004, 6, chrome, dim, False)
    tube((0.035, 0.005, tz - 0.002), (0.055, 0.005, tz - 0.002), 0.011, 10, rubber, None, False)  # the gland
    tube((0.055, 0.005, tz - 0.002), (0.075, 0.005, tz - 0.012), 0.006, 8, rubber, dark)
    box((-0.0745, -0.01, z + 0.01), (0.002, 0.06, 0.035), cast, white)  # the rating plate
    return [((0.0, 0.0, 0.095), (0.085, 0.155, 0.095))]


STARTER_AXIS_Z = 0.045  # starter_motor.dff: the armature's height above the lowest point
# (source TXD, texture) per starter_motor material, all vanilla and found with gta-scout: black-painted field frame,
# cast aluminium nose and end cap, zinc-plated solenoid and bolts, copper studs and strap (the strip club's gold), red boot
STARTER_TEXTURES = [("ballys01.txd", "CJ_blackplastic"), ("hubprops2_sfse.txd", "Alumox64b"), ("industrialext.txd", "cj_chromepipe"), ("lee_strip2.txd", "Strip_Gold"), ("cj_airprt.txd", "CJ_red_COUNTER")]


def build_starter_motor(ctx):
    """A car's pre-engaged starter motor, 0.25 m along Y: the black field frame between a cast end cap (-Y) and the cast
    drive housing (+Y) with a two-ear mounting flange and the pinion gear in its open snout, the zinc solenoid riding on
    top with two copper studs (the battery one in a red boot) and a copper strap down into the frame. Origin at the
    base's centre."""
    from mathutils import Vector

    box, tube = ctx["box"], _tube(ctx)
    black, cast, zinc, copper, red = 0, 1, 2, 3, 4
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    z = STARTER_AXIS_Z
    tube((0.0, -0.085, z), (0.0, 0.035, z), 0.045, 16, black, dim, False)
    tube((0.0, -0.103, z), (0.0, -0.085, z), 0.04, 16, cast, None, False)
    tube((0.0, -0.11, z), (0.0, -0.103, z), 0.016, 10, cast, dim, False)
    for x in (-0.028, 0.028):  # through-bolt heads on the end cap
        tube((x, -0.106, z + 0.02), (x, -0.101, z + 0.02), 0.005, 6, zinc, white, False)
    tube((0.0, 0.035, z), (0.0, 0.07, z), 0.043, 16, cast, None, False)
    box((0.0, 0.058, z), (0.15, 0.012, 0.042), cast, dim)  # the flange's ears
    for x in (-0.06, 0.06):
        tube((x, 0.046, z), (x, 0.072, z), 0.007, 8, zinc, white, False)
    tube((0.0, 0.07, z), (0.0, 0.1, z), 0.03, 14, cast, None, False)
    box((0.0, 0.115, z + 0.018), (0.05, 0.03, 0.02), cast, dim)  # the snout, open underneath
    tube((0.0, 0.1, z), (0.0, 0.128, z), 0.016, 12, zinc, white, False)
    for k in range(10):  # the pinion's teeth
        radial, tangent, axial = _radial(k * 36)
        _obox(ctx, radial * 0.018 + Vector((0.0, 0.114, z)), (radial, tangent, axial), (0.006, 0.005, 0.026), zinc, white)
    sz = z + 0.045 + 0.022
    tube((0.0, -0.035, sz), (0.0, 0.07, sz), 0.024, 14, zinc, None, False)
    tube((0.0, -0.047, sz), (0.0, -0.035, sz), 0.026, 14, black, None, False)  # the solenoid's moulded cap
    for x, boot in ((-0.011, True), (0.011, False)):
        tube((x, -0.047, sz + 0.004), (x, -0.062, sz + 0.004), 0.004, 8, copper, white, False)
        tube((x, -0.05, sz + 0.004), (x, -0.053, sz + 0.004), 0.0065, 6, copper, white, False)  # the nut
        if boot:
            tube((x, -0.054, sz + 0.004), (x, -0.066, sz + 0.004), 0.008, 10, red, None, False)
    box((0.011, -0.07, sz - 0.012), (0.008, 0.004, 0.032), copper, white)  # the strap into the frame
    box((0.011, -0.075, z + 0.03), (0.008, 0.012, 0.004), copper, white)
    tube((0.0, 0.0, z + 0.04), (0.0, 0.0, sz - 0.018), 0.008, 8, zinc, dim, False)  # the solenoid's saddle
    return [((0.0, -0.005, 0.05), (0.075, 0.12, 0.05))]


PSU_W, PSU_D, PSU_H = 0.15, 0.14, 0.086  # power_supply.dff, an ATX box (x, y, z)
CJ_PANEL_DANGER = (0.5, 0.58, 0.98, 0.96)  # industrialext CJ_PANEL: the "DANGER HIGH VOLTAGE" plate
SWATCH_RED, SWATCH_YELLOW = (0.04, 0.7, 0.29, 0.96), (0.04, 0.37, 0.29, 0.63)
# (source TXD, texture) per power_supply material, all vanilla and found with gta-scout: galvanised sheet metal, black
# plastic (fan, sockets, plug), chrome fan guard, the bistro's louvre, the substation's danger plate, red switch, wire colours
PSU_TEXTURES = [("industrialext.txd", "cj_sheetmetal"), ("ballys01.txd", "CJ_blackplastic"), ("industrialext.txd", "cj_chromepipe"), ("bistro.txd", "vent_64"), ("industrialext.txd", "CJ_PANEL"), ("texttest.txd", "kb_red"), ("helixbarrier.txd", "colourboxes")]


def build_power_supply(ctx):
    """A computer power supply, 0.15 x 0.14 x 0.086 m: a galvanised box with a 120 mm fan under a chrome wire guard on
    top, the mains socket, red rocker switch and a louvre on the back (-Y), a danger plate on +X and a loom of red,
    yellow and black wires out of the front (+Y) into a 24-pin plug lying on the floor. Origin at the base's centre."""
    box, tube = ctx["box"], _tube(ctx)
    metal, black, chrome, vent, danger, red, colours = 0, 1, 2, 3, 4, 5, 6
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    w, d, h = PSU_W, PSU_D, PSU_H
    box((0.0, 0.0, h / 2), (w, d, h), metal, None)
    tube((0.0, 0.0, h - 0.002), (0.0, 0.0, h + 0.001), 0.056, 24, black, dim, False)  # the fan
    tube((0.0, 0.0, h + 0.001), (0.0, 0.0, h + 0.004), 0.018, 12, black, white, False)  # its hub sticker
    for i in range(-5, 6):  # the guard's wires
        half = math.sqrt(max(0.0, 0.057 ** 2 - (i * 0.0095) ** 2))
        box((i * 0.0095, 0.0, h + 0.004), (0.0018, 2 * half, 0.0018), chrome, white)
    box((0.0, 0.0, h + 0.004), (0.114, 0.0018, 0.0018), chrome, white)
    for x, y in ((-0.06, -0.06), (0.06, -0.06), (-0.06, 0.06), (0.06, 0.06)):
        tube((x, y, h), (x, y, h + 0.003), 0.004, 6, chrome, dim, False)
    by = -d / 2
    box((-0.03, by - 0.001, 0.045), (0.07, 0.002, 0.055), vent, white)  # the louvre
    box((0.035, by - 0.004, 0.05), (0.028, 0.008, 0.022), black, None)  # the mains socket
    box((0.035, by - 0.009, 0.05), (0.018, 0.002, 0.012), black, dim)
    box((0.055, by - 0.004, 0.024), (0.014, 0.008, 0.018), red, None)  # the rocker switch
    box((w / 2 + 0.001, 0.0, h / 2), (0.002, 0.08, 0.06), danger, white, CJ_PANEL_DANGER)
    # the loom: wires out of a grommet on +Y, down to the floor and along it into the plug
    gy = d / 2
    tube((0.0, gy, 0.06), (0.0, gy + 0.008, 0.06), 0.016, 12, black, None, False)
    for i, rect in enumerate([SWATCH_RED, SWATCH_YELLOW, None] * 2):
        x = -0.0125 + i * 0.005
        mat, col = (colours, white) if rect else (black, None)
        pts = [(x, gy + 0.006, 0.06), (x, gy + 0.035, 0.052), (x, gy + 0.055, 0.025), (x, gy + 0.065, 0.004), (x, gy + 0.11, 0.004)]
        for a, b in zip(pts, pts[1:]):
            _wire(ctx, a, b, 0.0022, mat, col, rect)
    box((0.0, gy + 0.125, 0.008), (0.05, 0.03, 0.016), black, None)  # the plug
    return [((0.0, 0.0, h / 2 + 0.002), (w / 2, d / 2, h / 2 + 0.002))]


def _wire(ctx, a, b, radius, material, col, rect=None):
    """A thin six-sided wire from a to b, every face mapped to `rect`."""
    from mathutils import Vector
    a, b = Vector(a), Vector(b)
    axis = (b - a).normalized()
    helper = Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))
    u = axis.cross(helper).normalized()
    w = axis.cross(u)
    length = (b - a).length + radius
    _obox(ctx, (a + b) / 2, (u, w, axis), (radius * 2, radius * 2, length), material, col, rect)


# (source TXD, texture) per fluctuator material, all vanilla and found with gta-scout: black project box, the substation's
# knob-and-meter panel, copper windings, chrome rod and electrodes, the keypad's green lamp, pale ceramic, red wire
FLUCT_TEXTURES = [("ballys01.txd", "CJ_blackplastic"), ("industrialext.txd", "CJ_Panel2"), ("lee_strip2.txd", "Strip_Gold"), ("industrialext.txd", "cj_chromepipe"), ("kmb_keypadx.txd", "keypad_light"), ("des_telescopestuff.txd", "dish_panel_a"), ("cj_airprt.txd", "CJ_red_COUNTER")]


def build_fluctuator(ctx):
    """The Fluctuator Unit, a stun gun's guts and a radio pole bodged into a project box, 0.16 x 0.09 m and 0.25 m tall: a
    knob-and-meter panel across the front (+Y), a copper-wound coil on a ceramic foot standing on the lid with the
    radio's chrome rod and ball out of it, a green lamp and a toggle beside it, and the stun gun's two prongs out of +X.
    Origin at the base's centre."""
    box, tube = ctx["box"], _tube(ctx)
    black, panel, copper, chrome, lamp, ceramic, red = 0, 1, 2, 3, 4, 5, 6
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    box((0.0, 0.0, 0.03), (0.16, 0.09, 0.06), black, None)
    box((0.0, 0.0, 0.0615), (0.164, 0.094, 0.004), black, dim)  # the lid
    box((0.0, 0.0455, 0.03), (0.15, 0.002, 0.052), panel, white, (1.0, 0.0, 0.0, 1.0))
    for x in (-0.076, 0.076):  # feet
        for y in (-0.04, 0.04):
            tube((x * 0.9, y * 0.85, 0.0), (x * 0.9, y * 0.85, 0.004), 0.006, 8, black, dim, False)
    cx = -0.035
    for z0, r in ((0.0635, 0.03), (0.07, 0.024), (0.0765, 0.03)):  # the ceramic foot's sheds
        tube((cx, 0.0, z0), (cx, 0.0, z0 + 0.0065), r, 16, ceramic, white, False)
    tube((cx, 0.0, 0.083), (cx, 0.0, 0.145), 0.018, 14, black, None, False)
    for i in range(9):  # the windings
        z0 = 0.087 + i * 0.0062
        tube((cx, 0.0, z0), (cx, 0.0, z0 + 0.0048), 0.0215, 16, copper, white, False)
    tube((cx, 0.0, 0.145), (cx, 0.0, 0.151), 0.024, 16, ceramic, white, False)
    tube((cx, 0.0, 0.151), (cx, 0.0, 0.235), 0.0035, 8, chrome, white, False)
    tube((cx, 0.0, 0.235), (cx, 0.0, 0.249), 0.008, 10, chrome, white, False)
    _wire(ctx, (cx + 0.02, 0.0, 0.09), (0.012, 0.012, 0.0635), 0.0022, red, None)
    tube((0.04, 0.02, 0.0635), (0.04, 0.02, 0.071), 0.007, 10, chrome, dim, False)
    tube((0.04, 0.02, 0.071), (0.04, 0.02, 0.078), 0.0055, 10, lamp, white, False)
    tube((0.06, -0.018, 0.0635), (0.06, -0.018, 0.068), 0.006, 8, chrome, dim, False)
    _wire(ctx, (0.06, -0.018, 0.068), (0.064, -0.018, 0.083), 0.0018, chrome, white)  # the toggle
    for y in (-0.016, 0.016):
        tube((0.08, y, 0.03), (0.084, y, 0.03), 0.007, 8, black, dim, False)
        tube((0.084, y, 0.03), (0.108, y, 0.03), 0.0028, 6, chrome, white, False)
    return [((-0.005, 0.0, 0.035), (0.085, 0.047, 0.035)), ((cx, 0.0, 0.16), (0.03, 0.03, 0.09))]


def _cone(ctx, base, radius, height, segs, material, col):
    """An upright cone from a ring at `base` (its centre) up to a point `height` above."""
    bm, paint = ctx["bm"], ctx["paint"]
    x, y, z = base
    ring = [bm.verts.new((x + radius * math.cos(2 * math.pi * i / segs), y + radius * math.sin(2 * math.pi * i / segs), z)) for i in range(segs)]
    tip = bm.verts.new((x, y, z + height))
    night = (col[0] * 0.3, col[1] * 0.3, col[2] * 0.32, 1.0)
    for i in range(segs):
        paint(bm.faces.new((ring[i], ring[(i + 1) % segs], tip)), [(i / segs, 0), ((i + 1) / segs, 0), (0.5, 1)], col, night, material)
    paint(bm.faces.new(ring), [(0.5 + 0.5 * math.cos(2 * math.pi * i / segs), 0.5 + 0.5 * math.sin(2 * math.pi * i / segs)) for i in range(segs)], col, night, material)


# The explosives' triggers (Timed, Trip Mine, Proximity, Phone Remote): each variant is its explosive with the trigger device
# taped on and leads to its detonator. (source TXD, texture) per trigger material, all vanilla and found with gta-scout:
# black plastic, the keypad's dark LCD glass, red LED, pale sensor housing, the payphone's keys, chrome, grey tape, wire colours
TRIGGER_TEXTURES = [("ballys01.txd", "CJ_blackplastic"), ("kmb_keypadx.txd", "keypad_glass"), ("texttest.txd", "kb_red"), ("des_telescopestuff.txd", "dish_panel_a"), ("keypad.txd", "nt_phone3"), ("industrialext.txd", "cj_chromepipe"), ("cj_airprt.txd", "CJ_RUBBER"), ("helixbarrier.txd", "colourboxes")]
TRIGGERS = {"timer": "Timebomb", "trip": "TripMine", "prox": "ProxMine", "phone": "PhoneBomb"}


def with_triggers(sources):
    """An explosive's sources plus the trigger textures it lacks (a texture twice would export as name.png.001)."""
    have = {t.lower() for _, t in sources}
    return list(sources) + [s for s in TRIGGER_TEXTURES if s[1].lower() not in have]


def _trigger(ctx, kind, at, sources):
    """Builds trigger `kind` sitting on the point `at` (x, y, z), lengthwise along X; returns the point its leads leave."""
    from mathutils import Vector
    box, tube = ctx["box"], _tube(ctx)
    names = [t.lower() for _, t in sources]
    m = lambda tex: names.index(tex.lower())
    black, glass, led, pale, keys, chrome, tape = (m(n) for n in ("CJ_blackplastic", "keypad_glass", "kb_red", "dish_panel_a", "nt_phone3", "cj_chromepipe", "CJ_RUBBER"))
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    x, y, z = at
    if kind == "timer":  # a digital countdown timer: red LED digits behind dark glass, three buttons, taped down at the ends
        box((x, y, z + 0.011), (0.064, 0.036, 0.022), black, None)
        box((x, y + 0.004, z + 0.0225), (0.046, 0.018, 0.001), glass, white)
        for dx in (-0.017, -0.007, 0.007, 0.017):
            box((x + dx, y + 0.004, z + 0.0232), (0.007, 0.012, 0.0006), led, white)
        for dz in (-0.003, 0.003):
            box((x, y + 0.004 + dz, z + 0.0232), (0.0015, 0.0015, 0.0006), led, white)
        for dx in (-0.012, 0.0, 0.012):
            tube((x + dx, y - 0.012, z + 0.022), (x + dx, y - 0.012, z + 0.0245), 0.0028, 8, black, dim, False)
        for dx in (-0.029, 0.029):
            box((x + dx, y, z + 0.011), (0.009, 0.038, 0.0235), tape, None)
        return Vector((x + 0.033, y, z + 0.01))
    if kind == "phone":  # an old candybar phone face up: green screen, the keypad, a stub aerial, a band of tape round it
        box((x, y, z + 0.009), (0.105, 0.046, 0.018), black, None)
        box((x + 0.03, y, z + 0.0185), (0.032, 0.034, 0.001), glass, white)
        box((x - 0.024, y, z + 0.0185), (0.045, 0.036, 0.001), keys, white, PHONE_KEYS)
        tube((x + 0.052, y + 0.014, z + 0.011), (x + 0.066, y + 0.014, z + 0.011), 0.004, 8, black, dim, False)
        box((x + 0.006, y, z + 0.009), (0.012, 0.048, 0.0195), tape, None)
        return Vector((x - 0.053, y, z + 0.006))
    if kind == "prox":  # a PIR motion sensor: pale housing, the faceted lens looking out of +Y, a red LED, taped down
        box((x, y, z + 0.017), (0.05, 0.042, 0.034), pale, None)
        tube((x, y + 0.021, z + 0.019), (x, y + 0.029, z + 0.019), 0.013, 12, pale, white, False)
        tube((x, y + 0.029, z + 0.019), (x, y + 0.033, z + 0.019), 0.011, 12, pale, white, False)
        tube((x, y + 0.033, z + 0.019), (x, y + 0.035, z + 0.019), 0.007, 12, pale, white, False)
        tube((x + 0.017, y + 0.021, z + 0.029), (x + 0.017, y + 0.023, z + 0.029), 0.002, 6, led, white, False)
        for dx in (-0.019, 0.019):
            box((x + dx, y, z + 0.017), (0.008, 0.044, 0.0355), tape, None)
        return Vector((x - 0.026, y, z + 0.01))
    if kind == "trip":  # a tilt switch box with a pull pin; the tripwire runs off +Y to a stake in the ground
        box((x, y, z + 0.011), (0.042, 0.032, 0.022), black, None)
        box((x, y, z + 0.011), (0.01, 0.034, 0.0235), tape, None)
        _wire(ctx, (x + 0.012, y + 0.016, z + 0.012), (x + 0.012, y + 0.026, z + 0.012), 0.0012, chrome, white)
        _torus(ctx, (x + 0.012, y + 0.033, z + 0.012), 0.007, 0.0012, 12, 4, chrome, white)
        sx, sy = x + 0.03, y + 0.24
        _wire(ctx, (x + 0.012, y + 0.04, z + 0.012), (sx, sy, 0.035), 0.0005, chrome, white)
        tube((sx, sy, 0.0), (sx, sy, 0.04), 0.003, 6, chrome, dim, False)
        return Vector((x - 0.021, y, z + 0.01))
    raise ValueError(kind)


def _leads(ctx, a, b, sources, arch=0.012):
    """A red and a black lead from `a` to `b`, arched up over the gap."""
    from mathutils import Vector
    names = [t.lower() for _, t in sources]
    colours, black = names.index("colourboxes"), names.index("cj_blackplastic")
    a, b = Vector(a), Vector(b)
    for k, (mat, rect) in enumerate(((colours, SWATCH_RED), (black, None))):
        off = Vector((0.0, -0.002 + 0.004 * k, 0.0))
        mid = (a + b) / 2 + Vector((0.0, 0.0, arch)) + off
        for p, q in ((a + off, mid), (mid, b + off)):
            _wire(ctx, tuple(p), tuple(q), 0.0014, mat, (0.9, 0.9, 0.9, 1.0) if rect else (0.6, 0.6, 0.6, 1.0), rect)


STICK_R = 0.0145  # tnt.dff: a stick of dynamite's radius
# (source TXD, texture) per tnt material, all vanilla and found with gta-scout: the dynamite pickup's red paper, grey
# rubber for the tape, a chrome blasting cap, wire colours
TNT_TEXTURES = [("dynamite.txd", "redcan"), ("cj_airprt.txd", "CJ_RUBBER"), ("industrialext.txd", "cj_chromepipe"), ("helixbarrier.txd", "colourboxes")]
SWATCH_BLUE = (0.71, 0.04, 0.96, 0.29)


def build_tnt(ctx, trigger=None, sources=None):
    """A bundle of seven 0.2 m sticks of dynamite lying along X, bound by two bands of grey tape, a blasting cap in the
    middle stick's +X end with a red and a blue lead trailing out of it; with a `trigger` (and its `sources`) the device
    sits on top and the cap's leads run up to it. Origin at the base's centre."""
    tube = _tube(ctx)
    paper, tape, cap, colours = 0, 1, 2, 3
    white = (0.9, 0.9, 0.9, 1.0)
    r = STICK_R
    cz = 3 * r
    for k in range(7):
        a = math.radians(90 + 60 * k)
        y, z = (0.0, cz) if k == 6 else (2 * r * math.cos(a), cz + 2 * r * math.sin(a))
        tube((-0.1, y, z), (0.1, y, z), r, 10, paper, None, False)
    for x in (-0.055, 0.055):
        tube((x - 0.013, 0.0, cz), (x + 0.013, 0.0, cz), 3 * r + 0.0012, 14, tape, None, False)
    tube((0.1, 0.0, cz), (0.118, 0.0, cz), 0.004, 8, cap, white, False)
    if trigger:
        end = _trigger(ctx, trigger, (-0.02, 0.0, 6 * r), sources)
        _leads(ctx, end, (0.118, 0.0, cz), sources, 0.03)
        return [((0.0, 0.0, cz), (0.1, 3 * r, cz))]
    for dy, rect in ((-0.002, SWATCH_RED), (0.002, SWATCH_BLUE)):
        pts = [(0.118, dy, cz), (0.14, dy, cz - 0.004), (0.155, dy + 0.012, 0.012), (0.165, dy + 0.04, 0.002), (0.17, dy + 0.09, 0.002)]
        for a, b in zip(pts, pts[1:]):
            _wire(ctx, a, b, 0.0013, colours, white, rect)
    return [((0.0, 0.0, cz), (0.1, 3 * r, cz))]


# (source TXD, texture) per ied material, all vanilla and found with gta-scout: galvanised pipe and caps, grey tape, black
# plastic, wire colours, the "dude" brand label on the battery
IED_TEXTURES = [("industrialext.txd", "cj_chromepipe"), ("cj_airprt.txd", "CJ_RUBBER"), ("ballys01.txd", "CJ_blackplastic"), ("helixbarrier.txd", "colourboxes"), ("hubprops2_sfse.txd", "welder")]


def build_ied(ctx, trigger=None, sources=None):
    """A pipe bomb, 0.26 m along X: a galvanised pipe between two hex caps, a 9 V battery taped on top with grey tape and
    red and yellow leads from it into a hole in the +X cap; with a `trigger` (and its `sources`) the device is taped on
    the -X half and its leads run to the cap too. Origin at the base's centre."""
    box, tube = ctx["box"], _tube(ctx)
    pipe, tape, black, colours, label = 0, 1, 2, 3, 4
    white, dim, galv = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0), (0.55, 0.56, 0.58, 1.0)
    z = 0.03
    tube((-0.1, 0.0, z), (0.1, 0.0, z), 0.024, 14, pipe, galv, False)
    for x0, x1 in ((-0.13, -0.098), (0.098, 0.13)):
        tube((x0, 0.0, z), (x1, 0.0, z), 0.03, 6, pipe, dim, False)
    for x in (-0.06, 0.035):
        tube((x - 0.012, 0.0, z), (x + 0.012, 0.0, z), 0.0255, 14, tape, None, False)
    box((0.05, 0.0, z + 0.024 + 0.009), (0.048, 0.026, 0.017), black, None)  # the battery, lying down
    box((0.05, 0.0131, z + 0.033), (0.04, 0.0012, 0.013), label, white, DUDE_LOGO)
    for dy in (-0.006, 0.006):
        tube((0.074, dy, z + 0.033), (0.08, dy, z + 0.033), 0.0035, 6, pipe, white, False)
    for dy, rect in ((-0.003, SWATCH_RED), (0.003, SWATCH_YELLOW)):
        pts = [(0.08, dy - 0.006, z + 0.033), (0.1, dy, z + 0.04), (0.124, dy, z + 0.02), (0.131, dy, z)]
        for a, b in zip(pts, pts[1:]):
            _wire(ctx, a, b, 0.0014, colours, white, rect)
    if trigger:
        end = _trigger(ctx, trigger, (-0.04, 0.0, z + 0.0235), sources)
        _leads(ctx, end, (0.131, 0.0, z + 0.008), sources, 0.04)
    return [((0.0, 0.0, 0.036), (0.13, 0.03, 0.036))]


FIREWORKS_W, FIREWORKS_D, FIREWORKS_H = 0.26, 0.18, 0.1
# (source TXD, texture) per fireworks material, all vanilla and found with gta-scout: cardboard, the drug packets' glossy
# red, blue, green and yellow wraps for the tubes, the barrels' hazard sticker, black fuse
FIREWORKS_TEXTURES = [("cj_banner2.txd", "CJ_CARDBOARD"), ("dyn_drugs.txd", "drugs6"), ("dyn_drugs.txd", "drugs5"), ("dyn_drugs.txd", "drugs4"), ("dyn_drugs.txd", "drugs3"), ("dynbarrels.txd", "yellowmetal"), ("ballys01.txd", "CJ_blackplastic")]


def build_fireworks(ctx):
    """A cardboard box of fireworks, 0.26 x 0.18 x 0.1 m with its two long flaps folded out: rockets with cone heads and
    stick tails, fat roman candles and cake tubes inside, wrapped in red, blue, green and yellow, black fuses, a hazard
    sticker on the front (+Y). Origin at the base's centre."""
    from mathutils import Vector
    box, tube = ctx["box"], _tube(ctx)
    card, red, blue, green, yellow, hazard, fuse = 0, 1, 2, 3, 4, 5, 6
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.65, 0.65, 0.65, 1.0)
    w, d, h, t = FIREWORKS_W, FIREWORKS_D, FIREWORKS_H, 0.004
    box((0.0, 0.0, t / 2), (w, d, t), card, dim)
    for y in (-d / 2 + t / 2, d / 2 - t / 2):
        box((0.0, y, h / 2), (w, t, h), card, None)
    for x in (-w / 2 + t / 2, w / 2 - t / 2):
        box((x, 0.0, h / 2), (t, d, h), card, None)
    for s in (-1, 1):  # the flaps, folded out and down
        a = math.radians(35)
        out = Vector((0.0, s * math.cos(a), -math.sin(a)))
        _obox(ctx, Vector((0.0, s * d / 2, h)) + out * 0.045, (Vector((1, 0, 0)), out, Vector((0.0, s * math.sin(a), math.cos(a)))), (w - 0.004, 0.09, t), card, dim)
    box((0.0, d / 2 + 0.0005, 0.05), (0.06, 0.001, 0.06), hazard, white, HAZARD)
    wraps = [red, blue, green, yellow]
    k = 0
    for i, x in enumerate((-0.09, -0.045, 0.0, 0.045, 0.09)):  # cakes and candles: tubes standing in two rows
        for j, y in enumerate((-0.04, 0.04)):
            r = 0.02 if (i + j) % 2 else 0.014
            top = 0.12 + 0.035 * ((i * 3 + j) % 3)
            tube((x, y, t), (x, y, top), r, 10, wraps[k % 4], None, False)
            tube((x, y, top), (x, y, top + 0.003), r * 0.8, 10, fuse, dim, False)
            _wire(ctx, (x, y, top + 0.003), (x + 0.004, y, top + 0.022), 0.0015, fuse, None)
            k += 1
    for x, y, top in ((-0.068, 0.0, 0.2), (0.022, 0.0, 0.24), (0.11, 0.0, 0.22)):  # rockets, their sticks down into the box
        tube((x, y, top - 0.09), (x, y, top), 0.011, 10, wraps[k % 4], None, False)
        _cone(ctx, (x, y, top), 0.013, 0.03, 10, wraps[(k + 1) % 4], white)
        _wire(ctx, (x + 0.012, y, t), (x + 0.012, y, top - 0.05), 0.0025, card, dim)
        k += 1
    return [((0.0, 0.0, h / 2), (w / 2, d / 2, h / 2))]


# (source TXD, texture) per emp material, all vanilla and found with gta-scout: black hard-case plastic, the barber's bumpy
# rubber as egg-crate foam, copper winding and bus bars, cast aluminium can tops and panel, the keypad's green lamp, chrome
# toggles, wire colours, the "dude" label on the battery, the substation's danger plate
EMP_TEXTURES = [("ballys01.txd", "CJ_blackplastic"), ("genintintbarb.txd", "CJ_BLACK_RUB2"), ("lee_strip2.txd", "Strip_Gold"), ("hubprops2_sfse.txd", "Alumox64b"), ("kmb_keypadx.txd", "keypad_light"), ("industrialext.txd", "cj_chromepipe"), ("helixbarrier.txd", "colourboxes"), ("hubprops2_sfse.txd", "welder"), ("industrialext.txd", "CJ_PANEL")]
EMP_W, EMP_D, EMP_H = 0.34, 0.24, 0.085  # emp.dff: the hard case's base (x, y, z)
EMP_FOAM = 0.05  # the foam bed's top
EMP_LID = 0.07  # the lid's depth: the coil and bank stand up into it when the case is shut
EMP_FOAM_COL = (0.75, 0.75, 0.78, 1.0)


def build_emp(ctx, trigger=None, sources=None):
    """An EMP charge built into an open black hard case, 0.34 x 0.24 m, its lid up at 100 degrees on the back (-Y) hinge:
    egg-crate foam holding a sealed 12 V battery, a 2 x 2 bank of capacitors on copper bus bars and a copper-wound
    solenoid coil lying along Y, heavy red and black cables between them; the lid's foam carries an aluminium switch
    panel (two toggles, a green armed lamp, a danger plate). The front foam slot holds a coiled spare lead, or the
    `trigger` (with its `sources`) wired to the bus bars. Latches and a carry handle on the front (+Y). Origin at the
    base's centre."""
    from mathutils import Vector
    box, tube = ctx["box"], _tube(ctx)
    case, foam, copper, alu, lamp, chrome, colours, label, danger = range(9)
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    w, d, h, t = EMP_W, EMP_D, EMP_H, 0.006
    box((0.0, 0.0, t / 2), (w, d, t), case, None)
    for y in (-d / 2 + t / 2, d / 2 - t / 2):
        box((0.0, y, h / 2), (w, t, h), case, None)
    for x in (-w / 2 + t / 2, w / 2 - t / 2):
        box((x, 0.0, h / 2), (t, d, h), case, None)
    for z in (0.02, 0.065):  # moulded bumper ribs round the outside
        box((0.0, 0.0, z), (w + 0.006, d + 0.006, 0.008), case, dim)
    f = EMP_FOAM
    box((0.0, 0.0, (t + f) / 2), (w - 2 * t, d - 2 * t, f - t), foam, EMP_FOAM_COL)
    for x in (-0.1, 0.1):  # latches and the handle on the front
        box((x, d / 2 + 0.006, h - 0.015), (0.03, 0.008, 0.03), case, dim)
    for x in (-0.04, 0.04):
        box((x, d / 2 + 0.01, h - 0.02), (0.012, 0.016, 0.014), case, dim)
    tube((-0.045, d / 2 + 0.02, h - 0.02), (0.045, d / 2 + 0.02, h - 0.02), 0.008, 10, case, None)
    # the sealed battery, back left
    bx, by = -0.11, -0.045
    box((bx, by, f + 0.032), (0.09, 0.065, 0.064), case, None)
    box((bx, by + 0.0326, f + 0.032), (0.08, 0.0012, 0.045), label, white, DUDE_LOGO)
    for dx in (-0.03, 0.03):
        box((bx + dx, by - 0.015, f + 0.068), (0.012, 0.004, 0.008), copper, white)
    # the capacitor bank, 2 x 2, bus bars across the tops
    for x in (-0.035, 0.012):
        for y in (-0.05, -0.004):
            tube((x, y, f), (x, y, f + 0.058), 0.02, 16, case, dim, False)
            tube((x, y, f + 0.058), (x, y, f + 0.06), 0.019, 16, alu, white, False)
            for dx in (-0.007, 0.007):
                tube((x + dx, y, f + 0.06), (x + dx, y, f + 0.065), 0.0025, 6, copper, white, False)
    for dx in (-0.007, 0.007):
        for y in (-0.05, -0.004):
            box((-0.0115 + dx, y, f + 0.066), (0.06, 0.006, 0.002), copper, white)
    # the coil: a black former along Y wound with copper, flanged ends, in two saddles on the right
    cx, cz, r = 0.1, f + 0.04, 0.03
    tube((cx, -0.085, cz), (cx, 0.065, cz), r, 20, case, dim, False)
    for y in (-0.08, 0.06):
        tube((cx, y - 0.003, cz), (cx, y + 0.003, cz), r + 0.01, 20, case, None, False)
    for k in range(17):
        _torus(ctx, (cx, -0.072 + k * 0.0078, cz), r + 0.004, 0.0038, 20, 6, copper, white, axis="y")
    for y in (-0.03, 0.03):
        box((cx, y, f + 0.006), (0.06, 0.012, 0.012), case, dim)
    # heavy cables: battery to the bank, the bank to the coil's ends
    cables = [
        ([(bx - 0.03, by - 0.015, f + 0.072), (-0.09, -0.07, f + 0.09), (-0.042, -0.05, f + 0.068)], SWATCH_RED),
        ([(bx + 0.03, by - 0.015, f + 0.072), (-0.05, 0.02, f + 0.085), (-0.028, -0.004, f + 0.068)], None),
        ([(0.019, -0.05, f + 0.068), (0.06, -0.085, f + 0.07), (cx - 0.02, -0.08, cz + 0.02)], SWATCH_RED),
        ([(0.019, -0.004, f + 0.068), (0.055, 0.04, f + 0.075), (cx - 0.02, 0.06, cz + 0.02)], None),
    ]
    for pts, rect in cables:
        for a, b in zip(pts, pts[1:]):
            _wire(ctx, a, b, 0.0035, colours if rect else case, white if rect else dim, rect)
    if trigger:  # the trigger in the front slot, wired to the bus bars
        end = _trigger(ctx, trigger, (-0.09, 0.07, f), sources)
        _leads(ctx, end, (-0.0115, -0.004, f + 0.067), sources, 0.03)
    else:  # a coiled spare lead in the front slot
        for k in range(4):
            _torus(ctx, (-0.09, 0.07, f + 0.003 + k * 0.004), 0.028, 0.0028, 20, 6, colours, white)
    # the lid, open 100 degrees about the back hinge
    a = math.radians(100)
    ex, ey, ez = Vector((1, 0, 0)), Vector((0.0, math.cos(a), math.sin(a))), Vector((0.0, -math.sin(a), math.cos(a)))
    lh = EMP_LID
    lid = Vector((0.0, -d / 2, h)) + ey * (d / 2) + ez * (lh / 2)
    _obox(ctx, lid, (ex, ey, ez), (w, d, lh), case, None)
    _obox(ctx, lid, (ex, ey, ez), (w + 0.006, d + 0.006, 0.008), case, dim)
    _obox(ctx, lid - ez * (lh / 2 + 0.0005 - 0.0035), (ex, ey, ez), (w - 0.012, d - 0.012, 0.007), foam, EMP_FOAM_COL)
    panel = lid - ez * (lh / 2 + 0.002) + ey * 0.01
    _obox(ctx, panel, (ex, ey, ez), (0.16, 0.09, 0.003), alu, white)
    _obox(ctx, panel - ez * 0.002 + ex * 0.045, (-ex, ey, -ez), (0.05, 0.04, 0.001), danger, white, CJ_PANEL_DANGER)
    for dx in (-0.06, -0.035):  # the toggles
        base = panel + ex * dx - ey * 0.015
        tube(tuple(base), tuple(base - ez * 0.006), 0.005, 8, chrome, dim, False)
        _wire(ctx, tuple(base - ez * 0.006), tuple(base - ez * 0.018 + ey * 0.004), 0.0015, chrome, white)
    lp = panel - ex * 0.0475 + ey * 0.022
    tube(tuple(lp), tuple(lp - ez * 0.006), 0.0055, 10, lamp, white, False)
    return [((0.0, 0.0, h / 2), (w / 2, d / 2, h / 2)), (tuple(lid), (w / 2, lh / 2 + 0.01, d / 2))]


CJ_PANEL_DANGER_FRONT = (0.98, 0.58, 0.5, 0.96)  # on a +Y face
HAZARD_FRONT = (0.3, 0.6, 0.74, 0.88)  # on a -Y face


PHONE_KEYS = (0.53, 0.28, 0.93, 0.97)  # keypad nt_phone3: the orange keys
VEND_KEYS = (0.6, 0.38, 0.8, 0.95)  # keypad kb_vend1: the black key column
DATA_ROWS = (0.02, 0.55, 0.48, 0.98)  # otb_machine ap_screens1: a departures board's rows, read as a terminal
DIAL_FACE = (0.0, 0.0, 1.0, 1.0)


def _flip(rect):
    """A rect for a +Y face (whose u runs along -X seen from the front)."""
    u0, v0, u1, v1 = rect
    return (u1, v0, u0, v1)


# (source TXD, texture) per storage_unit material, all vanilla and found with gta-scout: cast aluminium top, green circuit
# board, black plastic connectors, chrome screws, the "dude" brand label
STORAGE_TEXTURES = [("hubprops2_sfse.txd", "Alumox64b"), ("dkcargoshp_las2.txd", "green_64"), ("ballys01.txd", "CJ_blackplastic"), ("industrialext.txd", "cj_chromepipe"), ("hubprops2_sfse.txd", "welder")]


def build_storage_unit(ctx):
    """A 3.5 inch hard drive, 0.147 x 0.102 x 0.026 m lying label up: a cast aluminium base and lid, the brand label, six
    lid screws, the green board underneath and the data and power sockets on the -Y end. Origin at the base's centre."""
    box, tube = ctx["box"], _tube(ctx)
    alu, board, black, chrome, label = 0, 1, 2, 3, 4
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    box((0.0, 0.0, 0.0015), (0.096, 0.14, 0.003), board, None)
    box((0.0, 0.0, 0.014), (0.102, 0.147, 0.02), alu, dim)
    box((0.0, 0.004, 0.0245), (0.098, 0.138, 0.002), alu, None)  # the lid
    box((0.0, 0.025, 0.0256), (0.07, 0.065, 0.0004), label, white, (0.5, 0.25, 1.0, 0.85))
    for x in (-0.044, 0.044):
        for y in (-0.06, 0.0, 0.065):
            tube((x, y, 0.0255), (x, y, 0.0262), 0.0025, 8, chrome, white, False)
    tube((0.0, -0.035, 0.0255), (0.0, -0.035, 0.0262), 0.004, 10, chrome, white, False)  # the spindle screw
    box((-0.02, -0.0745, 0.009), (0.03, 0.004, 0.007), black, None)  # data and power sockets
    box((0.022, -0.0745, 0.009), (0.022, 0.004, 0.007), black, None)
    return [((0.0, 0.0, 0.013), (0.051, 0.0735, 0.013))]


# (source TXD, texture) per io_unit material, all vanilla and found with gta-scout: grey project box plastic, the payphone's
# orange keys, the keypad's dark green LCD, black plastic, chrome connector shell, ribbon colours
IO_TEXTURES = [("des_telescopestuff.txd", "dish_panel_a"), ("keypad.txd", "nt_phone3"), ("kmb_keypadx.txd", "keypad_glass"), ("ballys01.txd", "CJ_blackplastic"), ("industrialext.txd", "cj_chromepipe"), ("helixbarrier.txd", "colourboxes")]


def build_io_unit(ctx):
    """The I/O Unit, a phone's keypad and screen rehoused in a grey project box, 0.12 x 0.08 x 0.035 m: the orange keys and
    a green LCD on the lid, a serial port and a ribbon cable out of +X, a stub aerial at the back. Origin at the base's
    centre."""
    box, tube = ctx["box"], _tube(ctx)
    grey, keys, lcd, black, chrome, colours = 0, 1, 2, 3, 4, 5
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    box((0.0, 0.0, 0.0175), (0.12, 0.08, 0.035), grey, None)
    box((0.0, 0.0, 0.0355), (0.116, 0.076, 0.001), grey, dim)
    box((-0.018, 0.0, 0.0363), (0.045, 0.06, 0.001), keys, white, PHONE_KEYS)
    box((0.032, 0.012, 0.0363), (0.04, 0.026, 0.001), lcd, white)
    for i in range(3):
        tube((0.02 + i * 0.012, -0.022, 0.036), (0.02 + i * 0.012, -0.022, 0.0385), 0.0035, 8, black, None, False)
    box((0.0605, -0.01, 0.017), (0.003, 0.03, 0.012), chrome, white)  # the serial port
    box((0.062, 0.022, 0.012), (0.006, 0.022, 0.004), black, None)
    for k in range(4):  # the ribbon, flat and slack
        x = 0.065 + k * 0.012
        box((x, 0.022, 0.012 - k * 0.0028), (0.0125, 0.02, 0.0012), grey, dim)
    tube((-0.045, -0.03, 0.035), (-0.045, -0.03, 0.075), 0.004, 8, black, None, False)
    return [((0.0, 0.0, 0.018), (0.06, 0.04, 0.018))]


# (source TXD, texture) per flux_cap material, all vanilla and found with gta-scout: galvanised case, the drug wraps' glossy
# blue (the capacitors' sleeves), cast can tops, copper bus bars, black and red cable, the cooker's numbered dial, the
# substation's danger plate
FLUX_TEXTURES = [("otb_machine.txd", "mp_CJ_GALVANISED"), ("dyn_drugs.txd", "drugs5"), ("hubprops2_sfse.txd", "Alumox64b"), ("lee_strip2.txd", "Strip_Gold"), ("ballys01.txd", "CJ_blackplastic"), ("cj_airprt.txd", "CJ_red_COUNTER"), ("lee_kitch.txd", "Cooker_Dial"), ("industrialext.txd", "CJ_PANEL")]


def build_flux_cap(ctx):
    """The Flux Capacitor, a bank of three large screw-terminal capacitors (blue sleeves, cast tops) standing in a
    galvanised tray, 0.21 x 0.12 m and 0.17 m tall: copper links across their terminals, heavy red and black leads out of
    the end ones to studs on the tray, a selector dial and a danger plate on the front (+Y). Origin at the base's centre."""
    box, tube = ctx["box"], _tube(ctx)
    galv, sleeve, cast, copper, black, red, dial, danger = 0, 1, 2, 3, 4, 5, 6, 7
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    box((0.0, 0.0, 0.002), (0.21, 0.12, 0.004), galv, None)
    for y in (-0.058, 0.058):
        box((0.0, y, 0.025), (0.21, 0.004, 0.05), galv, None)
    for x in (-0.103, 0.103):
        box((x, 0.0, 0.025), (0.004, 0.12, 0.05), galv, None)
    box((0.0, 0.0605, 0.025), (0.06, 0.001, 0.04), danger, white, _flip(CJ_PANEL_DANGER))
    tube((0.06, 0.06, 0.025), (0.06, 0.068, 0.025), 0.013, 16, dial, white, False)
    caps = (-0.065, 0.0, 0.065)
    for x in caps:
        tube((x, -0.008, 0.004), (x, -0.008, 0.15), 0.031, 24, sleeve, white, False)
        tube((x, -0.008, 0.15), (x, -0.008, 0.156), 0.029, 24, cast, white, False)
        for dx in (-0.012, 0.012):
            tube((x + dx, -0.008, 0.156), (x + dx, -0.008, 0.162), 0.005, 8, cast, dim, False)
            tube((x + dx, -0.008, 0.162), (x + dx, -0.008, 0.166), 0.0065, 6, copper, white, False)
    for x0, x1 in ((-0.053, -0.012), (0.012, 0.053)):  # the links, + to -
        box(((x0 + x1) / 2, -0.008, 0.167), (x1 - x0 + 0.014, 0.012, 0.003), copper, white)
    leads = [((-0.077, -0.008, 0.167), (-0.095, -0.008, 0.12), (-0.09, -0.04, 0.05), (-0.08, -0.045, 0.012), red),
             ((0.077, -0.008, 0.167), (0.095, -0.008, 0.12), (0.09, -0.04, 0.05), (0.08, -0.045, 0.012), black)]
    for *pts, mat in leads:
        for a, b in zip(pts, pts[1:]):
            _wire(ctx, a, b, 0.0045, mat, None)
        tube((pts[-1][0], pts[-1][1], 0.004), (pts[-1][0], pts[-1][1], 0.014), 0.006, 6, copper, white, False)
    return [((0.0, 0.0, 0.085), (0.105, 0.06, 0.085))]


# (source TXD, texture) per hack_device material, all vanilla and found with gta-scout: black rugged plastic, the keyboard,
# the departures board as a terminal screen, rubber corners, chrome clips, red and black leads, the keypad's green lamp
HACK_TEXTURES = [("ballys01.txd", "CJ_blackplastic"), ("a51_detailstuff.txd", "Gen_Keyboard"), ("otb_machine.txd", "ap_screens1"), ("cj_airprt.txd", "CJ_RUBBER"), ("industrialext.txd", "cj_chromepipe"), ("cj_airprt.txd", "CJ_red_COUNTER"), ("kmb_keypadx.txd", "keypad_glass")]


def build_hack_device(ctx):
    """The Hack Interface, a rugged netbook, 0.24 x 0.17 m, open with the screen at 110 degrees: a terminal on the screen,
    the keyboard in the base, rubber corner bumpers, and a lead out of +X to a pair of alligator clips. Origin at the
    base's centre; the screen hinges along the back (-Y) edge."""
    from mathutils import Vector
    box, tube = ctx["box"], _tube(ctx)
    black, keyboard, screen, rubber, chrome, red, lcd = 0, 1, 2, 3, 4, 5, 6
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    w, d, h = 0.24, 0.17, 0.022
    box((0.0, 0.0, h / 2), (w, d, h), black, None)
    box((0.0, 0.018, h + 0.0005), (0.21, 0.085, 0.001), keyboard, white, (0.0, 0.55, 1.0, 1.0))
    box((0.0, -0.06, h + 0.0005), (0.06, 0.035, 0.001), black, dim)  # the touchpad
    for x in (-w / 2, w / 2):
        for y in (-d / 2, d / 2):
            box((x * 0.98, y * 0.98, h / 2), (0.016, 0.016, h + 0.002), rubber, None)
    a = math.radians(110 - 90)
    up = Vector((0.0, math.sin(a), math.cos(a)))  # along the lid, away from the hinge
    up = Vector((0.0, -math.sin(a), math.cos(a)))
    out = Vector((0.0, math.cos(a), math.sin(a)))  # the screen's normal, toward the user
    hinge = Vector((0.0, d / 2 - 0.005, h))
    hinge = Vector((0.0, -d / 2 + 0.005, h))
    lid = hinge + up * 0.075
    _obox(ctx, lid, (Vector((1, 0, 0)), out, up), (w, 0.012, 0.15), black, None)
    _obox(ctx, lid + out * 0.0065, (Vector((1, 0, 0)), out, up), (0.2, 0.001, 0.12), screen, white, _flip(DATA_ROWS))
    tube((-w / 2 + 0.02, -d / 2 + 0.005, h), (w / 2 - 0.02, -d / 2 + 0.005, h), 0.007, 10, black, dim, False)
    box((0.09, 0.07, h + 0.0008), (0.012, 0.004, 0.0015), lcd, white)
    tube((w / 2, 0.03, 0.011), (w / 2 + 0.01, 0.03, 0.011), 0.005, 8, black, None, False)
    pts = [(w / 2 + 0.01, 0.03, 0.011), (w / 2 + 0.04, 0.045, 0.003), (w / 2 + 0.07, 0.07, 0.003)]
    for a_, b_ in zip(pts, pts[1:]):
        _wire(ctx, a_, b_, 0.003, black, None)
    for k, (mat, y) in enumerate(((red, 0.06), (black, 0.085))):
        _wire(ctx, (w / 2 + 0.07, 0.07, 0.003), (w / 2 + 0.1, y + 0.01, 0.003), 0.002, mat, None)
        box((w / 2 + 0.115, y + 0.012, 0.004), (0.03, 0.008, 0.007), mat, None)  # the clip's sleeve
        box((w / 2 + 0.136, y + 0.012, 0.004), (0.014, 0.007, 0.004), chrome, white)  # its jaws
    return [((0.0, 0.0, h / 2), (w / 2, d / 2, h / 2)), ((0.0, -d / 2 + 0.03, 0.09), (w / 2, 0.03, 0.075))]


# (source TXD, texture) per advanced_keypad material, all vanilla and found with gta-scout: brushed steel housing, the vending
# machine's key column, the keypad's green LCD and lamp, black plastic, chrome screws
ADV_KEYPAD_TEXTURES = [("otb_machine.txd", "mp_CJ_GALVANISED"), ("keypad.txd", "kb_vend1"), ("kmb_keypadx.txd", "keypad_glass"), ("kmb_keypadx.txd", "keypad_light"), ("ballys01.txd", "CJ_blackplastic"), ("industrialext.txd", "cj_chromepipe")]


def build_advanced_keypad(ctx):
    """An access-control keypad, 0.085 x 0.032 x 0.16 m, standing with its face to +Y: a steel housing, a recessed black
    face with a green LCD, the key column, a card reader pad and a green status lamp, four tamper screws. Origin at the
    base's centre (the back plate on -Y)."""
    box, tube = ctx["box"], _tube(ctx)
    steel, keys, lcd, lamp, black, chrome = 0, 1, 2, 3, 4, 5
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    box((0.0, 0.0, 0.08), (0.085, 0.032, 0.16), steel, None)
    box((0.0, 0.0165, 0.08), (0.07, 0.002, 0.145), black, None)
    box((0.0, 0.018, 0.128), (0.05, 0.001, 0.022), lcd, white)
    box((0.0, 0.018, 0.07), (0.05, 0.001, 0.07), keys, white, _flip(VEND_KEYS))
    box((0.0, 0.018, 0.022), (0.05, 0.001, 0.022), black, dim)  # the card pad
    tube((0.0, 0.0165, 0.022), (0.0, 0.0185, 0.022), 0.008, 12, steel, dim, False)
    tube((0.025, 0.0165, 0.148), (0.025, 0.02, 0.148), 0.003, 8, lamp, white, False)
    for x in (-0.037, 0.037):
        for z in (0.006, 0.154):
            tube((x, 0.016, z), (x, 0.0175, z), 0.0025, 6, chrome, white, False)
    return [((0.0, 0.0, 0.08), (0.0425, 0.016, 0.08))]


# (source TXD, texture) per lockpick material, all vanilla and found with gta-scout: black plastic, rubber grip, chrome pick
# and tension wrench, the keypad's green LCD and lamp, the grinder's yellow
LOCKPICK_TEXTURES = [("ballys01.txd", "CJ_blackplastic"), ("cj_airprt.txd", "CJ_RUBBER"), ("industrialext.txd", "cj_chromepipe"), ("kmb_keypadx.txd", "keypad_glass"), ("kmb_keypadx.txd", "keypad_light"), ("helixbarrier.txd", "yellow")]


def build_lockpick(ctx):
    """An electric pick gun, 0.2 m: a black body along Y with a rubber pistol grip under its tail, a trigger, a tension
    knob and a small LCD on top, a chrome needle pick out of the nose (+Y) and an L-shaped tension wrench clipped beside it,
    a yellow battery cap under the grip. Origin at the grip's foot."""
    from mathutils import Vector
    box, tube = ctx["box"], _tube(ctx)
    black, rubber, chrome, lcd, lamp, yellow = 0, 1, 2, 3, 4, 5
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.6, 0.6, 0.6, 1.0)
    bz = 0.11
    box((0.0, 0.0, bz), (0.032, 0.13, 0.045), black, None)
    tube((0.0, 0.065, bz), (0.0, 0.085, bz), 0.012, 12, black, dim, False)
    tube((0.0, 0.085, bz), (0.0, 0.095, bz), 0.006, 10, chrome, white, False)
    _wire(ctx, (0.0, 0.095, bz), (0.0, 0.16, bz), 0.0012, chrome, white)  # the needle
    _wire(ctx, (0.0, 0.16, bz), (0.0, 0.166, bz + 0.003), 0.0012, chrome, white)
    _wire(ctx, (0.0, 0.07, bz - 0.02), (0.0, 0.13, bz - 0.02), 0.0012, chrome, white)  # the tension wrench
    _wire(ctx, (0.0, 0.13, bz - 0.02), (0.0, 0.13, bz - 0.01), 0.0012, chrome, white)
    tilt = math.radians(15)
    up = Vector((0.0, math.sin(tilt), math.cos(tilt)))
    _obox(ctx, Vector((0.0, -0.035, bz - 0.0225)) - up * 0.045, (Vector((1, 0, 0)), Vector((0.0, math.cos(tilt), -math.sin(tilt))), up), (0.03, 0.035, 0.09), rubber, None)
    tube((0.0, -0.035 - math.sin(tilt) * 0.09, 0.0), (0.0, -0.035 - math.sin(tilt) * 0.09, 0.012), 0.017, 12, yellow, None, False)
    _obox(ctx, (0.0, 0.0, bz - 0.032), (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))), (0.008, 0.012, 0.025), black, dim)  # the trigger
    box((0.0, -0.02, bz + 0.0228), (0.024, 0.035, 0.001), lcd, white)
    tube((0.0, 0.03, bz + 0.0225), (0.0, 0.03, bz + 0.032), 0.009, 12, black, dim, False)  # the tension knob
    tube((0.01, 0.01, bz + 0.0225), (0.01, 0.01, bz + 0.025), 0.0025, 8, lamp, white, False)
    return [((0.0, 0.0, 0.07), (0.016, 0.085, 0.07))]


def _folded(ctx, centre, size, material, col, rect=None, round_front=0.45, round_back=0.15, sides=5):
    """A folded garment: a soft slab `size` (x, y, z) about `centre`, its cross-section (Y-Z) a rectangle with the front
    (+Y, the fold) corners rounded by `round_front` x the height and the back ones by `round_back`, extruded along X with
    capped ends; every face mapped to `rect`, u along X."""
    from mathutils import Vector
    bm, paint = ctx["bm"], ctx["paint"]
    cx, cy, cz = centre
    w, d, h = size
    prof = []
    for (sy, sz, r, a0) in ((1, -1, round_front, -90), (1, 1, round_front, 0), (-1, 1, round_back, 90), (-1, -1, round_back, 180)):
        rad = r * h
        oy, oz = sy * (d / 2 - rad), sz * (h / 2 - rad)
        for k in range(sides + 1):
            a = math.radians(a0 + 90 * k / sides)
            prof.append((oy + rad * math.cos(a), oz + rad * math.sin(a)))
    c = col or (0.9, 0.9, 0.9, 1.0)
    night = (c[0] * 0.3, c[1] * 0.3, c[2] * 0.32, 1.0)
    u0, v0, u1, v1 = rect or (0, 0, 1, 1)
    n = len(prof)
    ends = [[bm.verts.new((cx + x, cy + py, cz + pz)) for py, pz in prof] for x in (-w / 2, w / 2)]
    run = [0.0]  # distance round the profile, so the flat top and bottom carry most of the texture
    for i in range(n):
        (ya, za), (yb, zb) = prof[i], prof[(i + 1) % n]
        run.append(run[-1] + math.hypot(yb - ya, zb - za))
    for i in range(n):
        j = (i + 1) % n
        va, vb = v0 + (v1 - v0) * run[i] / run[-1], v0 + (v1 - v0) * run[i + 1] / run[-1]
        paint(bm.faces.new((ends[0][i], ends[1][i], ends[1][j], ends[0][j])), [(u0, va), (u1, va), (u1, vb), (u0, vb)], c, night, material)
    for ring in ends:
        uvs = [(u0 + (u1 - u0) * (0.5 + py / d), v0 + (v1 - v0) * (0.5 + pz / h)) for py, pz in prof]
        paint(bm.faces.new(ring), uvs, c, night, material)


# (source TXD, texture) per clothes material, all vanilla and found with gta-scout: the clothes shops' white sweatshirt (its
# body), the short-sleeved blue check shirt (its body), the blue trackies with their side stripes
CLOTHES_TEXTURES = [("cloth_track_t.txd", "sweatrstar"), ("cloth_track_t.txd", "shirtshortblu"), ("cloth_trackies.txd", "trackTrblue")]


def build_clothes(ctx):
    """A pile of folded clothes, 0.33 x 0.26 m: blue track pants at the bottom, a blue check shirt on them, a white
    sweatshirt on top, each a soft slab with its fold toward +Y, stacked a little askew. Origin at the base's centre."""
    from mathutils import Matrix, Vector
    sweat, check, pants = 0, 1, 2
    z = 0.0
    for mat, (w, d, h), rect, (dx, dy), turn in (
        (pants, (0.32, 0.24, 0.034), (0.1, 0.05, 0.6, 0.95), (0.0, 0.0), 0),
        (check, (0.3, 0.23, 0.028), (0.1, 0.08, 0.9, 0.5), (0.01, -0.006), 4),
        (sweat, (0.29, 0.22, 0.036), (0.1, 0.05, 0.9, 0.5), (-0.008, 0.005), -3),
    ):
        first = len(ctx["bm"].verts)
        _folded(ctx, (dx, dy, z + h / 2), (w, d, h), mat, (0.9, 0.9, 0.9, 1.0), rect, round_front=0.5, round_back=0.3)
        ctx["bm"].verts.ensure_lookup_table()
        rot = Matrix.Rotation(math.radians(turn), 3, "Z")
        for v in ctx["bm"].verts[first:]:
            v.co = rot @ v.co
        z += h * 0.92  # the next one sinks in a little
    return [((0.0, 0.0, z / 2), (0.165, 0.125, z / 2))]


PILL_TEXTURES = [("dyn_drugs.txd", "drugs2"), ("dyn_drugs.txd", "drugs1"), ("lee_kitch.txd", "mp_snow"), ("icons.txd", "pill_32")]
# (source TXD, texture) per pills material, all vanilla and found with gta-scout: the drug packets' glossy orange (an amber
# pharmacy vial) and white (its cap), white paper for the label, the HUD's red-and-white capsule


def build_pills(ctx):
    """A pharmacy pill jar, 0.085 m tall: an amber vial with a white paper label round it, a white push-and-turn cap with
    grip ribs, and three red-and-white capsules spilled beside it. Origin at the vial's base centre."""
    from mathutils import Vector
    tube = _tube(ctx)
    amber, white_m, label, capsule = 0, 1, 2, 3
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.7, 0.7, 0.7, 1.0)
    r = 0.019
    tube((0.0, 0.0, 0.0), (0.0, 0.0, 0.066), r, 24, amber, white, False)
    tube((0.0, 0.0, 0.066), (0.0, 0.0, 0.07), r - 0.002, 24, amber, dim, False)  # the neck
    tube((0.0, 0.0, 0.016), (0.0, 0.0, 0.05), r + 0.0006, 24, label, white, False)
    tube((0.0, 0.0, 0.068), (0.0, 0.0, 0.085), r + 0.0025, 24, white_m, white, False)
    for k in range(24):  # the cap's grip ribs
        radial, tangent, axial = _radial(k * 15, "z")
        _obox(ctx, radial * (r + 0.0028) + Vector((0.0, 0.0, 0.0755)), (radial, tangent, axial), (0.0012, 0.0016, 0.013), white_m, dim)
    for x, y, a in ((0.032, 0.012, 20), (0.04, -0.008, 75), (0.026, -0.022, 140)):
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0.0)) * 0.0085
        tube((x - d.x, y - d.y, 0.0035), (x + d.x, y + d.y, 0.0035), 0.0035, 10, capsule, white, True)
    return [((0.0, 0.0, 0.0425), (r + 0.003, r + 0.003, 0.0425))]


def _prism(ctx, prof, x0, x1, material, col, uv_scale=(1.0, 1.0)):
    """A closed prism: the Y-Z polygon `prof` (counter-clockwise seen from +X) from x0 to x1, the sides mapped by distance
    round the profile (v) and along X (u), the end caps planar."""
    bm, paint = ctx["bm"], ctx["paint"]
    c = col or (0.9, 0.9, 0.9, 1.0)
    night = (c[0] * 0.3, c[1] * 0.3, c[2] * 0.32, 1.0)
    n = len(prof)
    ends = [[bm.verts.new((x, y, z)) for y, z in prof] for x in (x0, x1)]
    run = [0.0]
    for i in range(n):
        (ya, za), (yb, zb) = prof[i], prof[(i + 1) % n]
        run.append(run[-1] + math.hypot(yb - ya, zb - za))
    su, sv = uv_scale
    for i in range(n):
        j = (i + 1) % n
        va, vb = run[i] / run[-1] * sv, run[i + 1] / run[-1] * sv
        paint(bm.faces.new((ends[0][i], ends[1][i], ends[1][j], ends[0][j])), [(0, va), (su, va), (su, vb), (0, vb)], c, night, material)
    ys, zs = [p[0] for p in prof], [p[1] for p in prof]
    for ring in ends:
        uvs = [((y - min(ys)) / (max(ys) - min(ys)), (z - min(zs)) / (max(zs) - min(zs))) for y, z in prof]
        paint(bm.faces.new(ring), uvs, c, night, material)


def _rounded(w, h, r, sides=4, cy=0.0, cz=0.0):
    """A rounded rectangle w x h (corner radius r) centred on (cy, cz), counter-clockwise from the bottom right."""
    pts = []
    for sy, sz, a0 in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
        oy, oz = cy + sy * (w / 2 - r), cz + sz * (h / 2 - r)
        for k in range(sides + 1):
            a = math.radians(a0 + 90 * k / sides)
            pts.append((oy + r * math.cos(a), oz + r * math.sin(a)))
    return pts


# (source TXD, texture) per medkit material, all vanilla and found with gta-scout: red moulded plastic, white (the cross),
# grey latch plastic, black rubber
MEDKIT_TEXTURES = [("cj_airprt.txd", "CJ_red_COUNTER"), ("crack_intkb.txd", "white"), ("des_telescopestuff.txd", "dish_panel_a"), ("cj_airprt.txd", "CJ_RUBBER")]


def build_medkit(ctx):
    """A first aid kit lying on its back, 0.26 x 0.18 x 0.085 m: a red moulded case with rounded edges and its lid seam,
    a white cross on the lid, two grey snap latches and a fold-down black handle on the front (+Y), hinge knuckles on the
    back. Origin at the base's centre."""
    box, tube = ctx["box"], _tube(ctx)
    red, white_m, grey, rubber = 0, 1, 2, 3
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.55, 0.55, 0.55, 1.0)
    w, d, h = 0.26, 0.18, 0.085
    _prism(ctx, _rounded(d, h, 0.012, 3, 0.0, h / 2), -w / 2, w / 2, red, None)
    box((0.0, 0.0, 0.052), (w + 0.002, d + 0.002, 0.003), red, dim)  # the lid seam
    box((0.0, 0.0, h + 0.0005), (0.075, 0.022, 0.001), white_m, white)
    box((0.0, 0.0, h + 0.0005), (0.022, 0.075, 0.001), white_m, white)
    for x in (-0.08, 0.08):
        box((x, d / 2 + 0.003, 0.052), (0.024, 0.006, 0.022), grey, None)
    for x in (-0.035, 0.035):
        box((x, d / 2 + 0.004, 0.06), (0.01, 0.008, 0.012), rubber, None)
    tube((-0.035, d / 2 + 0.008, 0.052), (0.035, d / 2 + 0.008, 0.052), 0.006, 10, rubber, None)
    for x in (-0.09, 0.0, 0.09):
        tube((x - 0.02, -d / 2 - 0.002, 0.052), (x + 0.02, -d / 2 - 0.002, 0.052), 0.0045, 8, red, dim, False)
    return [((0.0, 0.0, h / 2), (w / 2, d / 2, h / 2))]


DOCBAG_LEATHER = (0.62, 0.36, 0.26, 1.0)  # day colour over the red leather: an oxblood-brown hide
# (source TXD, texture) per doctor's bag material, all vanilla and found with gta-scout: the ship's red leather (tinted
# brown by its vertex colour), brass fittings, black leather for the handles, the frame's dull steel
DOCBAG_TEXTURES = [("sfeship1.txd", "CJ_RED_LEATHER"), ("lee_strip2.txd", "Strip_Gold"), ("cj_airprt.txd", "CJ_RUBBER"), ("industrialext.txd", "cj_chromepipe")]


def build_doctor_bag(ctx):
    """A Gladstone doctor's bag, 0.4 m long, 0.26 m tall to its handles: a leather body flaring to a flat base, the hinged
    metal frame closed along the top with a brass clasp and lock plate, two rolled leather handles, brass base studs, a
    welt at each end. Origin at the base's centre, the bag lengthwise along X."""
    from mathutils import Vector
    box, tube = ctx["box"], _tube(ctx)
    leather, brass, black, steel = 0, 1, 2, 3
    white, dark = (0.9, 0.9, 0.9, 1.0), (0.35, 0.22, 0.17, 1.0)
    L, base_d, top_d, H = 0.4, 0.2, 0.06, 0.2
    half = [(base_d / 2 - 0.02, 0.0)]
    for k in range(1, 4):  # the rounded bottom edge
        a = math.radians(-90 + 90 * k / 4)
        half.append((base_d / 2 - 0.02 + 0.02 * math.cos(a), 0.02 + 0.02 * math.sin(a)))
    half += [(base_d / 2 + 0.006, 0.06), (base_d / 2 - 0.01, 0.13), (top_d / 2 + 0.012, H - 0.01), (top_d / 2, H)]
    prof = half + [(-y, z) for y, z in reversed(half)]
    _prism(ctx, prof, -L / 2, L / 2, leather, DOCBAG_LEATHER, (2.0, 2.0))
    for x in (-L / 2 - 0.002, L / 2 + 0.002):  # the welts
        box((x, 0.0, H / 2), (0.004, base_d * 0.9, 0.01), leather, dark)
    box((0.0, 0.0, H + 0.004), (L - 0.02, top_d + 0.004, 0.008), steel, (0.5, 0.48, 0.45, 1.0))  # the frame
    box((0.0, top_d / 2 + 0.003, H - 0.02), (0.05, 0.003, 0.03), brass, white)  # lock plate
    box((0.0, top_d / 2 + 0.006, H - 0.003), (0.03, 0.006, 0.014), brass, white)  # clasp
    for x in (-0.06, 0.06):  # the handles: posts in brass rings, a rolled grip arching between
        for y in (-0.012, 0.012):
            tube((x, y, H + 0.008), (x, y, H + 0.016), 0.005, 8, brass, white, False)
    for y in (-0.012, 0.012):
        pts = [Vector((-0.06 + 0.12 * k / 8, y, H + 0.016 + 0.045 * math.sin(math.pi * k / 8))) for k in range(9)]
        for a, b in zip(pts, pts[1:]):
            tube(tuple(a), tuple(b), 0.0065, 8, black, None, True)
    for x in (-0.15, 0.15):  # base studs
        for y in (-0.07, 0.07):
            tube((x, y, -0.004), (x, y, 0.0), 0.006, 8, brass, white, False)
    return [((0.0, 0.0, H / 2), (L / 2, base_d / 2, H / 2))]


# (source TXD, texture) per bandage material, all vanilla and found with gta-scout: the clothes shop's white cloth (gauze),
# and a red for the blood on the used one
BANDAGE_TEXTURES = [("cj_exp.txd", "mp_cloth_wall"), ("texttest.txd", "kb_red")]
GRIME, BLOOD = (0.78, 0.68, 0.5, 1.0), (0.42, 0.09, 0.08, 1.0)  # dirty_bandage day colours


def _strip(ctx, path, width, material, col, waves=0.0, seed=0):
    """A flat cloth strip `width` wide along the polyline `path`, both faces, its edges crumpled up by up to `waves`.
    Mapped by length."""
    from mathutils import Vector
    import random
    rnd = random.Random(seed)
    bm, paint = ctx["bm"], ctx["paint"]
    night = (col[0] * 0.3, col[1] * 0.3, col[2] * 0.32, 1.0)
    pts = [Vector(p) for p in path]
    rows, s = [], 0.0
    for i, p in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        along = (b - a).normalized()
        side = Vector((-along.y, along.x, 0.0)).normalized() * (width / 2)
        if i:
            s += (p - pts[i - 1]).length
        rows.append((bm.verts.new(p - side + Vector((0, 0, rnd.uniform(0, waves)))), bm.verts.new(p + side + Vector((0, 0, rnd.uniform(0, waves)))), s))
    drop = Vector((0.0, 0.0, -0.0004))  # the underside: its own vertices just below, so a flipped normal cannot z-fight
    back = [(bm.verts.new(a.co + drop), bm.verts.new(b.co + drop), s) for a, b, s in rows]
    for (a0, a1, s0), (b0, b1, s1) in zip(rows, rows[1:]):
        paint(bm.faces.new((a0, b0, b1, a1)), [(0, s0 * 8), (0, s1 * 8), (1, s1 * 8), (1, s0 * 8)], col, night, material)
    for (a0, a1, s0), (b0, b1, s1) in zip(back, back[1:]):
        paint(bm.faces.new((a1, b1, b0, a0)), [(1, s0 * 8), (1, s1 * 8), (0, s1 * 8), (0, s0 * 8)], col, night, material)


def build_bandage(ctx):
    """A clean roll of gauze bandage, 75 mm wide, lying on its side along X: the roll, 0.055 m across, its end unrolled
    about 0.13 m along the ground toward +Y. Origin at the base's centre."""
    tube = _tube(ctx)
    gauze = 0
    white = (0.95, 0.95, 0.95, 1.0)
    r, w = 0.0275, 0.075
    tube((-w / 2, 0.0, r), (w / 2, 0.0, r), r, 24, gauze, white, False)
    tube((-w / 2 - 0.0005, 0.0, r), (w / 2 + 0.0005, 0.0, r), 0.006, 12, gauze, (0.7, 0.7, 0.7, 1.0), False)  # the core
    path = [(0.0, 0.004, 0.0006), (0.0, 0.03, 0.0008), (0.0, 0.07, 0.002), (0.0, 0.1, 0.0008), (0.0, 0.13, 0.0006)]
    _strip(ctx, path, w * 0.98, gauze, white, 0.002, 1)
    return [((0.0, 0.0, r), (w / 2, r, r))]


def build_dirty_bandage(ctx):
    """A used bandage, unwound and dropped: about 0.7 m of gauze lying in a loose crumpled loop, grimy yellow-brown, a
    small roll left at the end, dried blood soaked through in patches. Origin at the base's centre."""
    from mathutils import Vector
    tube = _tube(ctx)
    gauze, blood = 0, 1
    w = 0.07
    path = []
    for k in range(48):  # a loose, lopsided loop that crosses itself, kinked where it was pulled off
        s = k / 47
        a = s * 2.2 * math.pi
        rad = 0.045 + 0.08 * s + 0.018 * math.sin(a * 3.1 + 1.0)
        path.append((rad * math.cos(a) * 1.25 - 0.02, rad * math.sin(a) * 0.85, 0.001 + 0.003 * k / 47 + 0.007 * abs(math.sin(a * 2.3))))
    _strip(ctx, path, w, gauze, GRIME, 0.008, 7)
    end = Vector(path[-1])
    tube((end.x - w / 2, end.y, 0.016), (end.x + w / 2, end.y, 0.016), 0.016, 16, gauze, GRIME, False)
    for k0, k1 in ((3, 7), (16, 19), (30, 35)):  # blood soaked through: a layer just over the cloth
        _strip(ctx, [(p[0], p[1], p[2] + 0.0035) for p in path[k0:k1]], w * 0.7, blood, BLOOD, 0.0, 7)
    return [((-0.02, 0.0, 0.01), (0.13, 0.13, 0.01))]


FLOOD_HEAD = (0.0, 0.0, 1.45)  # flood_light.dff: the lamp head's centre (on its pivot), the head tilted FLOOD_TILT down
FLOOD_TILT = 15  # degrees the head's face is turned down from +Y
FLOOD_LAMP = (0.0, 0.058, 1.4345)  # flood_light.dff: the centre of the lamp face, where the light comes from
FLOOD_AIM = (0.0, 0.966, -0.259)  # flood_light.dff: the beam's direction, the face's normal
# (source TXD, texture) per flood light material, all vanilla and found with gta-scout: yellow painted housing, black
# plastic (yoke, legs, handle), chrome pipe (the telescoping mast), the SF light tower's own lamp (ws_floodlight: the
# halogen reflector on its left half, the cooling fins on its right), rubber feet
FLOOD_TEXTURES = [("helixbarrier.txd", "yellow"), ("ballys01.txd", "CJ_blackplastic"), ("industrialext.txd", "cj_chromepipe"), ("sfse_hubstuff.txd", "ws_floodlight"), ("cj_airprt.txd", "CJ_RUBBER")]
FLOOD_REFLECTOR = (0.03, 0.05, 0.47, 0.96)  # ws_floodlight: the lamp's face
FLOOD_FINS = (0.55, 0.12, 0.92, 0.88)  # ws_floodlight: the fins


def build_flood_light(ctx):
    """A halogen site work light on a tripod, 1.57 m to the top of its handle: three black legs splayed 0.42 m from a collar
    0.55 m up, a black lower mast and a chrome upper one with a clamp knob between, a black yoke holding a yellow lamp
    head (0.28 x 0.11 x 0.22 m) on side pivots, its face (+Y) turned FLOOD_TILT degrees down, fins on its back and a
    carry handle on top. Origin at the ground under the mast."""
    from mathutils import Vector
    box, tube = ctx["box"], _tube(ctx)
    yellow, black, chrome, lamp, rubber = 0, 1, 2, 3, 4
    white = (0.95, 0.95, 0.95, 1.0)
    collar = 0.55
    tube((0.0, 0.0, collar - 0.05), (0.0, 0.0, collar + 0.05), 0.03, 12, black, None, False)
    for k in range(3):  # the legs, a brace from each to the mast, a rubber foot
        a = math.radians(90 + 120 * k)
        out = Vector((math.cos(a), math.sin(a), 0.0))
        top, foot = out * 0.03 + Vector((0.0, 0.0, collar)), out * 0.42 + Vector((0.0, 0.0, 0.02))
        tube(tuple(top), tuple(foot), 0.012, 8, black, None)
        mid = top.lerp(foot, 0.55)
        tube((0.0, 0.0, 0.27), tuple(mid), 0.007, 6, black, None)
        tube(tuple(foot - Vector((0.0, 0.0, 0.02))), tuple(foot + Vector((0.0, 0.0, 0.01))), 0.02, 8, rubber, None, False)
    tube((0.0, 0.0, 0.25), (0.0, 0.0, 0.95), 0.018, 10, black, None, False)  # the lower mast
    tube((0.0, 0.0, 0.9), (0.0, 0.0, 1.31), 0.013, 10, chrome, white, False)  # the upper mast
    tube((0.0, 0.0, 0.93), (0.0, 0.0, 0.97), 0.024, 10, black, None, False)  # the clamp, its knob out of +X
    tube((0.024, 0.0, 0.95), (0.06, 0.0, 0.95), 0.006, 6, black, None, False)
    tube((0.06, 0.0, 0.95), (0.068, 0.0, 0.95), 0.014, 8, black, None, False)
    hz = FLOOD_HEAD[2]
    box((0.0, 0.0, 1.31), (0.36, 0.03, 0.02), black, None)  # the yoke: a bar across the mast's top, an arm up each side
    for x in (-0.17, 0.17):
        box((x, 0.0, (1.31 + hz) / 2), (0.02, 0.03, hz - 1.31 + 0.02), black, None)
        tube((x, 0.0, hz), (x + math.copysign(0.03, x), 0.0, hz), 0.022, 10, black, None, False)  # the pivot knob
    t = math.radians(FLOOD_TILT)
    ax, ay, az = Vector((1.0, 0.0, 0.0)), Vector((0.0, math.cos(t), -math.sin(t))), Vector((0.0, math.sin(t), math.cos(t)))
    head = Vector(FLOOD_HEAD)
    _obox(ctx, head, (ax, ay, az), (0.28, 0.11, 0.22), yellow, None)
    _obox(ctx, head + ay * 0.0565, (ax, ay, az), (0.24, 0.004, 0.18), lamp, white, FLOOD_REFLECTOR)  # the reflector
    for sx in (-1, 1):  # the bezel round the face, black
        _obox(ctx, head + ay * 0.058 + ax * (sx * 0.13), (ax, ay, az), (0.02, 0.006, 0.22), black, None)
    for sz in (-1, 1):
        _obox(ctx, head + ay * 0.058 + az * (sz * 0.1), (ax, ay, az), (0.28, 0.006, 0.02), black, None)
    _obox(ctx, head - ay * 0.0565, (ax, ay, az), (0.24, 0.004, 0.18), lamp, white, FLOOD_FINS)  # the fins on the back
    top = head + az * 0.11
    for sx in (-0.09, 0.09):  # the carry handle
        tube(tuple(top + ax * sx), tuple(top + ax * sx + az * 0.06), 0.01, 8, black, None, False)
    tube(tuple(top + ax * -0.1 + az * 0.06), tuple(top + ax * 0.1 + az * 0.06), 0.014, 10, black, None)
    return [((0.0, 0.0, 0.67), (0.05, 0.05, 0.67)), ((0.0, 0.0, hz), (0.2, 0.09, 0.15))]


MAINS_LEVER_PIVOT = (-0.085, 0.209, -0.015)  # back-centred mains_box space, axis +Y
MAINS_INLET = (0.11, 0.247, -0.14)  # centre of the blue inlet's mouth, facing +Y
# GTA Scout comparison: plasticdrum1_128 has saturated blue moulded plastic, fine grain and broad highlights;
# frate64_blue has container ribs, bluemetal02/05 have rust, and lightblue_64 has almost no surface detail.
# Both CEE connectors use the drum's wall between its bands, with a quieter, darker patch on the inlet cover.
POWER_PLASTIC = ("landjump.txd", "plasticdrum1_128")
MAINS_TEXTURES = [("ship_brijsfw.txd", "fusebox2_128"), ("ballys01.txd", "CJ_blackplastic"), POWER_PLASTIC, ("cj_airprt.txd", "CJ_red_COUNTER"), ("gazsfnlite.txd", "fusebox1_128"), ("industrialext.txd", "cj_chromepipe"), ("helixbarrier.txd", "yellow")]
LEVER_TEXTURES = [("ballys01.txd", "CJ_blackplastic"), ("cj_airprt.txd", "CJ_red_COUNTER"), ("industrialext.txd", "cj_chromepipe")]
CORD_TEXTURES = [("helixbarrier.txd", "yellow"), ("ballys01.txd", "CJ_blackplastic"), ("industrialext.txd", "cj_chromepipe"), POWER_PLASTIC]
POWER_BLUE = (0.78, 0.78, 0.78, 1.0)  # neutral prelight: the texture supplies the blue; night stays at 30/32 percent
POWER_COVER = (0.60, 0.60, 0.60, 1.0)


def _power_plastic(ctx, centre, rect=(0.02, 0.22, 0.98, 0.78), ring_radius=0.0):
    """CEE plastic only: crop out the drum bands and bake soft directional relief into both prelight sets.
    Each primitive supplies its centre so outward normals are reliable before the final winding pass."""
    from mathutils import Vector
    origin, light = Vector(centre), Vector((-0.35, 0.45, 0.82)).normalized()
    u0, v0, u1, v1 = rect

    def paint(face, uvs, day, night, material):
        face.normal_update()
        normal = face.normal.copy()
        outward = face.calc_center_median() - origin
        if ring_radius:  # the Y-axis inlet lip shades about its tube, including the inside of the ring
            outward -= Vector((outward.x, 0, outward.z)).normalized() * ring_radius
        if normal.dot(outward) < 0:
            normal.negate()
        shade = 0.58 + 0.42 * max(0.0, normal.dot(light))
        colours = [tuple(c * shade for c in col[:3]) + (col[3],) for col in (day, night)]
        ctx["paint"](face, [(u0 + u * (u1 - u0), v0 + v * (v1 - v0)) for u, v in uvs], *colours, material)

    return {**ctx, "paint": paint}


def build_mains_box(ctx):
    """Wall at Y=0, front +Y, back-centred origin. MAINS_LEVER_PIVOT=(-0.085, 0.209, -0.015),
    MAINS_INLET=(0.11, 0.247, -0.14). The lever is a separate DFF, with a clear 90 degree +Y sweep."""
    bm, box, paint = ctx["bm"], ctx["box"], ctx["paint"]
    steel, black, plastic, red, label, chrome, yellow = range(7)
    tube = _tube(ctx)
    white, dim = (0.92, 0.92, 0.90, 1.0), (0.50, 0.50, 0.48, 1.0)
    # Folded steel housing with a narrow dark gasket behind the raised door; all back faces on/inside Y=0.
    box((0.0, 0.082, 0.0), (0.40, 0.164, 0.50), steel, white)
    box((0.0, 0.166, 0.0), (0.378, 0.008, 0.478), black, None)
    box((0.0, 0.175, 0.0), (0.368, 0.010, 0.468), steel, white)
    for z in (-0.16, 0.16):
        tube((-0.19, 0.176, z - 0.025), (-0.19, 0.176, z + 0.025), 0.009, 8, steel, dim, False)
    box((0.166, 0.185, 0.015), (0.015, 0.010, 0.042), black, None)  # door latch
    tube((0.166, 0.190, 0.015), (0.166, 0.194, 0.015), 0.004, 6, chrome, dim, False)
    # Small identification plate: the printed lower strip of the vanilla fusebox, only on the front.
    box((0.0, 0.184, 0.188), (0.146, 0.006, 0.044), black, None)
    f = bm.faces.new([bm.verts.new(p) for p in ((0.068, 0.188, 0.169), (-0.068, 0.188, 0.169), (-0.068, 0.188, 0.207), (0.068, 0.188, 0.207))])
    paint(f, [(0.29, 0.04), (0.71, 0.04), (0.71, 0.17), (0.29, 0.17)], white, (0.28, 0.28, 0.28, 1.0), label)
    # Red-bordered yellow electrical hazard label; a black lightning silhouette made from two convex faces.
    box((0.095, 0.184, 0.085), (0.100, 0.006, 0.100), red, None)
    box((0.095, 0.188, 0.085), (0.088, 0.003, 0.088), yellow, white)
    for points in (((0.010, 0.032), (-0.018, -0.005), (0.006, -0.005)), ((-0.006, 0.005), (0.018, 0.005), (-0.010, -0.032))):
        face = bm.faces.new([bm.verts.new((0.095 + x, 0.190, 0.085 + z)) for x, z in points])
        paint(face, [(0, 0), (1, 0), (1, 1)], (0.15, 0.15, 0.15, 1.0), (0.045, 0.045, 0.045, 1.0), black)
    # Yellow isolator bezel, black stationary boss; no handle geometry in this model.
    x, y, z = MAINS_LEVER_PIVOT
    box((x, 0.184, z), (0.126, 0.006, 0.126), yellow, white)
    tube((x, 0.187, z), (x, 0.201, z), 0.044, 16, black, None, False)
    tube((x, 0.201, z), (x, y, z), 0.022, 12, chrome, dim, False)
    # CEE 16 A inlet: mounting flange, blue barrel, dark inset mouth and three metal pins.
    x, y, z = MAINS_INLET
    from mathutils import Vector
    blue = _power_plastic(ctx, (x, 0.187, z), (0.72, 0.22, 0.98, 0.78))
    axes = (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)))
    _obox(blue, Vector((x, 0.187, z)), axes, (0.092, 0.014, 0.106), plastic, POWER_BLUE)
    _tube(_power_plastic(ctx, (x, 0.2145, z)))((x, 0.194, z), (x, y - 0.012, z), 0.037, 16, plastic, POWER_BLUE, False)
    _torus(_power_plastic(ctx, (x, y - 0.003, z), ring_radius=0.0335), (x, y - 0.003, z), 0.0335, 0.004, 16, 6, plastic, POWER_BLUE, axis="y", repeats=1)
    tube((x, y - 0.009, z), (x, y - 0.008, z), 0.029, 16, black, None, False)
    for dx, dz in ((-0.012, 0.009), (0.012, 0.009), (0.0, -0.013)):
        tube((x + dx, y - 0.008, z + dz), (x + dx, y - 0.002, z + dz), 0.003, 6, chrome, white, False)
    # Flip cover hinged above the mouth, visibly raised rather than obscuring the connection point.
    _tube(_power_plastic(ctx, (x, 0.215, z + 0.041)))((x - 0.040, 0.215, z + 0.041), (x + 0.040, 0.215, z + 0.041), 0.006, 8, plastic, POWER_COVER, False)
    _tube(_power_plastic(ctx, (x, 0.216, z + 0.070), (0.72, 0.22, 0.98, 0.78)))((x, 0.212, z + 0.070), (x, 0.220, z + 0.070), 0.035, 16, plastic, POWER_COVER, False)
    # Top cable gland and grey conduit, 0.25 m beyond the cabinet; open dark cut end.
    tube((0.075, 0.075, 0.245), (0.075, 0.075, 0.271), 0.024, 10, steel, dim, False)
    tube((0.075, 0.075, 0.265), (0.075, 0.075, 0.500), 0.016, 10, steel, white, False)
    tube((0.075, 0.075, 0.500), (0.075, 0.075, 0.501), 0.012, 10, black, None, False)
    return [((0.0, 0.124, 0.1255), (0.20, 0.124, 0.3755))]


def build_mains_lever(ctx):
    """Origin exactly at the Y-axis pivot; OFF points +Z, ON rotates +90 degrees about Y to +X.
    Fit without offset/rotation at MAINS_LEVER_PIVOT on the box. Overall height 0.18 m including the hub."""
    box, tube = ctx["box"], _tube(ctx)
    black, red, chrome = 0, 1, 2
    tube((0, 0, 0), (0, 0.026, 0), 0.027, 16, black, None, False)
    tube((0, 0.027, 0), (0, 0.030, 0), 0.009, 8, chrome, (0.7, 0.7, 0.7, 1), False)
    box((0, 0.018, 0.058), (0.021, 0.022, 0.100), black, None)
    box((0, 0.020, 0.106), (0.034, 0.030, 0.060), red, None)
    tube((0, 0.005, 0.136), (0, 0.035, 0.136), 0.017, 12, red, None, False)
    return [((0.0, 0.013, 0.0), (0.018, 0.013, 0.018))]


def _cord_sweep(ctx, points, material, col):
    """Continuous six-sided 12 mm cable with shared bend rings, closed end caps, no overlapping cylinders."""
    from mathutils import Vector
    path = [Vector(p) for p in points]
    bm, paint, rings = ctx["bm"], ctx["paint"], []
    night = (col[0] * 0.3, col[1] * 0.3, col[2] * 0.32, 1.0)
    for i, p in enumerate(path):
        tangent = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        side = tangent.cross(Vector((0, 0, 1))).normalized()
        up = side.cross(tangent).normalized()
        rings.append([bm.verts.new(p + 0.006 * (side * math.cos(k * math.tau / 6) + up * math.sin(k * math.tau / 6))) for k in range(6)])
    run = 0.0
    for i, (a, b) in enumerate(zip(rings, rings[1:])):
        u0 = run / 0.30
        run += (path[i + 1] - path[i]).length
        u1 = run / 0.30
        for k in range(6):
            j = (k + 1) % 6
            paint(bm.faces.new((a[k], a[j], b[j], b[k])), [(u0, k / 6), (u0, (k + 1) / 6), (u1, (k + 1) / 6), (u1, k / 6)], col, night, material)
    for ring in (rings[0], rings[-1]):
        paint(bm.faces.new(ring), [(0.5, 0.5)] * 6, col, night, material)


def build_cord_coil(ctx):
    """Four turns of 12 mm orange rubber cable, coil about 0.30 m across, blue CEE male and black/orange
    covered female heads on opposite trailing ends. Ground-centred origin and one collision box."""
    tube = _tube(ctx)
    white = (0.95, 0.95, 0.95, 1.0)
    orange = (1.0, 0.66, 0.32, 1.0)  # warm yellow-orange cable, using SA's day/night prelight
    path = [(-0.182, -0.178, 0.025), (-0.147, -0.164, 0.016), (-0.105, -0.128, 0.006), (-0.040, -0.103, 0.006)]
    for i in range(4 * 28 + 1):
        a = -math.pi / 2 + math.tau * i / 28
        lap = i / 28
        r = 0.090 + 0.014 * lap + 0.002 * math.sin(3 * a + lap)
        path.append((r * math.cos(a), r * math.sin(a), 0.006 + 0.0035 * lap + 0.001 * math.sin(a) ** 2))
    path += [(0.068, -0.159, 0.009), (0.146, -0.148, 0.012), (0.184, -0.108, 0.027)]
    _cord_sweep(ctx, path, 0, orange)
    # Male plug axis follows its cable tail, with a moulded strain relief, blue locking collar and three pins.
    from mathutils import Vector
    def at(p, direction, t):
        return Vector(p) + Vector(direction) * t
    p, direction = path[0], (-0.94, -0.34, 0)
    tube(at(p, direction, -0.004), at(p, direction, 0.018), 0.010, 8, 1, None, False)
    _tube(_power_plastic(ctx, at(p, direction, 0.038)))(at(p, direction, 0.016), at(p, direction, 0.060), 0.023, 12, 3, POWER_BLUE, False)
    _tube(_power_plastic(ctx, at(p, direction, 0.063)))(at(p, direction, 0.055), at(p, direction, 0.071), 0.027, 12, 3, POWER_BLUE, False)
    tube(at(p, direction, 0.071), at(p, direction, 0.073), 0.021, 12, 1, None, False)
    side = Vector((0.34, -0.94, 0))
    for dx, dz in ((-0.009, 0.006), (0.009, 0.006), (0, -0.010)):
        offset = side * dx + Vector((0, 0, dz))
        tube(at(p, direction, 0.073) + offset, at(p, direction, 0.086) + offset, 0.003, 6, 2, white, False)
    # Female head: rubber boot, orange safety collar and a closed black weather flap with thumb tab.
    p, direction = path[-1], (0.60, 0.80, 0)
    tube(at(p, direction, -0.004), at(p, direction, 0.021), 0.011, 8, 1, None, False)
    tube(at(p, direction, 0.018), at(p, direction, 0.065), 0.026, 12, 1, None, False)
    tube(at(p, direction, 0.046), at(p, direction, 0.062), 0.028, 12, 0, orange, False)
    tube(at(p, direction, 0.064), at(p, direction, 0.071), 0.027, 12, 1, None, False)
    ctx["box"](at(p, direction, 0.067) + Vector((0, 0, 0.026)), (0.018, 0.014, 0.008), 1, None)
    hx, hy, hz = _ground(ctx)
    return [((0.0, 0.0, hz), (hx, hy, hz))]


# The toxic cloud's masks. A worn mask is placed by its item type's per-skin wearOffsets row on the head bone
# (items/shared/logic/apparel.lua, items/client/attach.lua). The two masks keep the rows of the models they replaced
# (DustMask: the bandana mask9, HalfRespirator: the Gas Mask's gasmask01), so they are modelled in head-bone space on
# one reference head, then moved into the old model's frame by the inverse of the reference skin's row (_to_worn):
# every other skin's row fits them as it fitted the old model.
#
# FACE: omyst.dff (skin 60, the reference) in head-bone space (GTA node 5: x up the skull, y out of the face, z to the
# side), ray cast on the rest-pose mesh in Blender: the distance in mm from the axis (x, FACE_CY, 0) to the skin, a row
# per x from FACE_X0 in 0.01 m steps, a column per angle round the axis from -180 degrees in 10 degree steps
# (0 = straight out of the face, +90 = toward +z).
FACE_CY, FACE_X0 = 0.02, -0.06
FACE = (
    (88, 88, 87, 87, 87, 84, 81, 71, 70, 64, 56, 51, 48, 47, 45, 44, 45, 47, 44, 41, 40, 39, 39, 40, 41, 43, 48, 56, 63, 64, 70, 75, 78, 85, 84, 85),
    (82, 79, 76, 75, 75, 76, 75, 72, 71, 63, 55, 50, 47, 46, 44, 43, 44, 46, 43, 40, 39, 38, 39, 39, 41, 43, 48, 55, 64, 65, 68, 71, 73, 78, 79, 79),
    (83, 81, 77, 76, 76, 77, 76, 73, 71, 62, 54, 50, 47, 46, 51, 59, 72, 86, 91, 80, 58, 46, 38, 39, 40, 43, 47, 54, 63, 65, 68, 71, 74, 78, 80, 80),
    (83, 81, 78, 77, 77, 77, 76, 74, 70, 61, 54, 49, 52, 61, 68, 77, 83, 93, 97, 89, 78, 67, 56, 48, 42, 42, 46, 53, 62, 66, 69, 71, 74, 79, 80, 80),
    (84, 82, 79, 78, 78, 77, 76, 74, 70, 61, 55, 58, 64, 75, 78, 84, 85, 95, 99, 90, 81, 75, 69, 62, 54, 49, 46, 52, 61, 67, 69, 71, 75, 79, 80, 81),
    (84, 82, 80, 79, 79, 77, 76, 75, 69, 63, 64, 68, 72, 76, 83, 87, 88, 96, 101, 91, 83, 81, 72, 67, 64, 60, 56, 54, 59, 67, 69, 71, 74, 80, 81, 81),
    (84, 82, 80, 81, 80, 77, 76, 76, 69, 68, 70, 72, 73, 77, 84, 89, 91, 99, 105, 93, 85, 83, 74, 69, 66, 64, 62, 60, 60, 67, 69, 70, 74, 81, 81, 81),
    (85, 83, 81, 81, 80, 76, 76, 77, 73, 72, 72, 73, 75, 79, 86, 91, 93, 100, 90, 94, 88, 84, 77, 71, 67, 65, 64, 64, 64, 68, 69, 70, 74, 81, 81, 82),
    (86, 85, 83, 84, 83, 80, 80, 93, 76, 73, 73, 74, 76, 80, 87, 92, 92, 104, 107, 94, 89, 86, 79, 72, 69, 66, 65, 65, 67, 82, 74, 74, 78, 83, 84, 84),
    (93, 92, 91, 92, 88, 86, 88, 92, 76, 75, 75, 76, 78, 82, 89, 92, 91, 101, 105, 93, 88, 87, 80, 74, 70, 68, 66, 66, 68, 82, 86, 80, 83, 87, 89, 89),
    (100, 99, 99, 99, 94, 91, 98, 92, 77, 76, 76, 77, 80, 84, 89, 92, 91, 103, 112, 91, 89, 87, 82, 76, 71, 69, 68, 67, 69, 81, 96, 84, 87, 92, 95, 96),
    (106, 104, 105, 104, 97, 93, 99, 91, 78, 77, 77, 78, 81, 86, 90, 92, 89, 107, 116, 90, 90, 88, 84, 77, 73, 70, 69, 68, 70, 81, 98, 86, 89, 95, 101, 102),
    (107, 106, 107, 106, 99, 95, 98, 96, 79, 78, 78, 79, 82, 85, 89, 90, 86, 102, 107, 84, 87, 87, 82, 77, 73, 70, 69, 69, 71, 82, 99, 88, 91, 97, 103, 103),
    (109, 108, 108, 106, 101, 97, 94, 87, 80, 77, 77, 78, 82, 84, 88, 87, 84, 97, 102, 81, 83, 85, 80, 77, 73, 70, 69, 69, 71, 78, 85, 90, 93, 99, 105, 105),
    (110, 109, 110, 107, 102, 99, 94, 87, 80, 77, 76, 77, 81, 85, 87, 84, 81, 91, 96, 78, 79, 83, 80, 78, 72, 69, 68, 69, 71, 77, 84, 91, 95, 100, 107, 107),
    (112, 111, 112, 107, 103, 100, 93, 86, 80, 76, 75, 76, 80, 88, 92, 96, 93, 94, 100, 91, 90, 91, 85, 78, 71, 68, 67, 68, 71, 76, 83, 93, 96, 100, 108, 109),
    (112, 111, 113, 108, 104, 102, 93, 85, 79, 76, 74, 76, 79, 86, 92, 98, 97, 98, 100, 95, 94, 91, 83, 77, 70, 67, 66, 67, 70, 76, 83, 94, 97, 101, 109, 110),
    (109, 108, 110, 105, 102, 101, 91, 84, 78, 75, 74, 75, 79, 82, 88, 93, 92, 94, 96, 91, 89, 89, 79, 74, 70, 66, 65, 66, 69, 75, 82, 92, 95, 99, 105, 107),
    (106, 105, 106, 101, 99, 96, 88, 81, 76, 73, 72, 74, 75, 78, 84, 88, 87, 89, 90, 86, 84, 83, 75, 70, 68, 65, 64, 64, 67, 72, 79, 87, 92, 96, 100, 104),
)
# the reference skin's row of the model each mask replaced (x, y, z, rx, ry, rz, sx, sy, sz): DustMask "60" (the
# bandana's), HalfRespirator "60" (the Gas Mask's), data/generated/item_types.lua
MASK_REF = {
    "dust_mask": (0.088999, 0.034, -0.002999, -85.499992, 8.599997, -92.800048, 0.998, 1.0, 0.914),
    "half_respirator": (0.009, 0.137999, -0.003999, 90.0, 90.0, 0.0, 1.0, 1.19, 1.0),
}
# a dropped mask's rotx, roty, rotz (its item type's): lying on its rim, the face side up, the straps under the ground
MASK_GROUND = {"dust_mask": (0, 0, 0), "half_respirator": (0, 270, 0)}


def _face_r(x, a):
    """The reference skin's distance (m) from the axis at height x and angle a (degrees), bilinear in FACE."""
    fx = min(max((x - FACE_X0) / 0.01, 0.0), len(FACE) - 1.001)
    i, tx = int(fx), fx - int(fx)
    fa = ((a + 180.0) % 360.0) / 10.0
    j, ta = int(fa) % 36, fa - int(fa)
    k = (j + 1) % 36
    r0 = FACE[i][j] * (1 - ta) + FACE[i][k] * ta
    r1 = FACE[i + 1][j] * (1 - ta) + FACE[i + 1][k] * ta
    return (r0 * (1 - tx) + r1 * tx) / 1000.0


def _face_hi(x, a):
    """_face_r's highest value round (x, a), with room for the nose: FACE's 1 cm, 10 degree grid cuts the top off it."""
    nose = 0.007 * math.exp(-(((x - 0.05) / 0.016) ** 2) - (a / 14) ** 2)
    return max(_face_r(x + dx, a + da) for dx in (-0.006, 0.0, 0.006) for da in (-7, 0, 7)) + nose


def _face_at(x, a, r):
    """The head-space point at height x, angle a (degrees), distance r from the axis."""
    from mathutils import Vector
    return Vector((x, FACE_CY + r * math.cos(math.radians(a)), r * math.sin(math.radians(a))))


def _dome_r(x, a, centre, semi):
    """Distance from the axis (x, FACE_CY, 0) along angle a to the ellipsoid (centre, semi-axes), or 0 if it misses."""
    d = (0.0, math.cos(math.radians(a)), math.sin(math.radians(a)))
    o = (x - centre[0], FACE_CY - centre[1], -centre[2])
    qa = sum((d[i] / semi[i]) ** 2 for i in range(3))
    qb = 2 * sum(o[i] * d[i] / semi[i] ** 2 for i in range(3))
    qc = sum((o[i] / semi[i]) ** 2 for i in range(3)) - 1
    disc = qb * qb - 4 * qa * qc
    return max(0.0, (-qb + math.sqrt(disc)) / (2 * qa)) if disc > 0 else 0.0


def _cup(ctx, rim, centre_x, radius, thickness, material, col, rings=8):
    """A closed shell over the face: `rim(t)` -> (x, a) for t in [0, 1) is its edge on the skin, `radius(x, a, s)` its
    outer distance from the axis at (x, a), s running 0 at the middle to 1 at the rim, the inner surface `thickness`
    under it. The texture is mapped flat across the front. Returns the outer surface's points by ring."""
    bm, paint = ctx["bm"], ctx["paint"]
    night = (col[0] * 0.3, col[1] * 0.3, col[2] * 0.32, 1.0)
    n = 40
    edge = [rim(k / n) for k in range(n)]
    xs, as_ = [p[0] for p in edge], [p[1] for p in edge]
    x0, x1, a0, a1 = min(xs), max(xs), min(as_), max(as_)

    def uv(x, a):
        return ((a - a0) / (a1 - a0), (x - x0) / (x1 - x0))

    outer, inner, uvs = [], [], []
    for i in range(1, rings + 1):
        s = i / rings
        ro, ri, ru = [], [], []
        for x, a in edge:
            px, pa = centre_x + s * (x - centre_x), s * a
            r = radius(px, pa, s)
            ro.append(bm.verts.new(_face_at(px, pa, r)))
            ri.append(bm.verts.new(_face_at(px, pa, r - thickness)))
            ru.append(uv(px, pa))
        outer.append(ro)
        inner.append(ri)
        uvs.append(ru)
    for surface in (outer, inner):
        paint(bm.faces.new(surface[0]), uvs[0], col, night, material)
        for i in range(rings - 1):
            for k in range(n):
                j = (k + 1) % n
                paint(bm.faces.new((surface[i][k], surface[i][j], surface[i + 1][j], surface[i + 1][k])), [uvs[i][k], uvs[i][j], uvs[i + 1][j], uvs[i + 1][k]], col, night, material)
    for k in range(n):
        j = (k + 1) % n
        paint(bm.faces.new((outer[-1][k], outer[-1][j], inner[-1][j], inner[-1][k])), [uvs[-1][k], uvs[-1][j], uvs[-1][j], uvs[-1][k]], col, night, material)
    return outer


def _strap(ctx, start, x_at, lift, radius, material, col, sides=4):
    """A strap round the back of the head from angle `start` (degrees, on the +z side) to -`start`: at angle a it runs
    at height x_at(a), `lift` off the skin."""
    steps = 40
    angles = [start + (360 - 2 * start) * k / steps for k in range(steps + 1)]
    path = [_face_at(x_at(a), a, _face_r(x_at(a), a) + lift) for a in angles]
    _sweep(ctx, path, radius, sides, material, col)


def _to_worn(ctx, name, body):
    """Moves everything built so far from head-bone space into the replaced model's frame: the inverse of the reference
    row MASK_REF[name] as items/client/attach.lua applies it (translation, rotation Rx Ry Rz, then scale). Returns one
    collision box round `body` (the mask without its straps, which a dropped mask lays below the ground) and prints the
    item type's modelz for its ground rotation MASK_GROUND[name]."""
    import bmesh
    from mathutils import Euler, Matrix
    x, y, z, rx, ry, rz, sx, sy, sz = MASK_REF[name]
    worn = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rx), 4, "X") @ Matrix.Rotation(math.radians(ry), 4, "Y") @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Diagonal((sx, sy, sz, 1.0))
    bmesh.ops.transform(ctx["bm"], matrix=worn.inverted(), verts=list(ctx["bm"].verts))
    lo = [min(v.co[i] for v in body) for i in range(3)]
    hi = [max(v.co[i] for v in body) for i in range(3)]
    ground = Euler([math.radians(r) for r in MASK_GROUND[name]], "ZXY").to_matrix()
    print(f"make_props: {name} modelz {-min((ground @ v.co).z for v in body):.4f} at rotx/roty/rotz {MASK_GROUND[name]}")
    return [(tuple((lo[i] + hi[i]) / 2 for i in range(3)), tuple((hi[i] - lo[i]) / 2 for i in range(3)))]


# (source TXD, texture) per dust mask material, all vanilla and found with gta-scout: the clothes shop's white cloth
# (the bandage's gauze) for the moulded fibre cup, brushed aluminium for the nose clip, white paper for the elastic
# straps (a texture of their own, so tools/render_item_models.py can leave them out of the icon)
DUST_MASK_TEXTURES = [("cj_exp.txd", "mp_cloth_wall"), ("hubprops2_sfse.txd", "Alumox64b"), ("lee_kitch.txd", "mp_snow")]
DUST_RIM = (0.014, 0.059, 0.058, 64.0)  # the cup's edge on the skin: middle height, rise to the nose bridge, drop under the chin, half width (degrees)
DUST_DOME = ((0.018, 0.035, -0.003), (0.085, 0.112, 0.088))  # the cup's front: an ellipsoid's centre and semi-axes, head space


def _dust_rim(t):
    xc, up, down, w = DUST_RIM
    s, c = math.sin(2 * math.pi * t), math.cos(2 * math.pi * t)
    return xc + (up if s > 0 else down) * s, w * c * (1 - 0.5 * max(0.0, s) ** 2)


def build_dust_mask(ctx):
    """A disposable FFP2 dust mask as worn: a white moulded fibre cup from the nose bridge to under the chin, a bent
    aluminium nose clip along its top edge, two thin elastic straps round the head (over the crown and round the neck).
    Built on the reference head and moved into the bandana's frame (_to_worn)."""
    cloth, alu, elastic = 0, 1, 2
    white, strap = (0.96, 0.96, 0.95, 1.0), (0.86, 0.86, 0.84, 1.0)
    xc = DUST_RIM[0]
    centre, semi = DUST_DOME

    def radius(x, a, s):
        seal = _face_hi(x, a) + 0.0025
        return seal + (1 - s ** 3) * max(0.0, _dome_r(x, a, centre, semi) - seal)

    _cup(ctx, _dust_rim, xc, radius, 0.0018, cloth, white)
    # the nose clip: a strip of aluminium just inside the top edge, bent over the bridge
    bm, paint = ctx["bm"], ctx["paint"]
    rows = []
    for s in (0.86, 0.95):
        row = []
        for k in range(9):
            x, a = _dust_rim(0.17 + 0.16 * k / 8)
            px, pa = xc + s * (x - xc), s * a
            r = radius(px, pa, s) + 0.0008
            row.append((bm.verts.new(_face_at(px, pa, r)), bm.verts.new(_face_at(px, pa, r - 0.0012))))
        rows.append(row)
    grey = (0.8, 0.8, 0.82, 1.0)
    night = (0.24, 0.24, 0.26, 1.0)
    for side in (0, 1):
        for k in range(8):
            q = (rows[0][k][side], rows[0][k + 1][side], rows[1][k + 1][side], rows[1][k][side])
            paint(bm.faces.new(q), [(k / 8, 0), ((k + 1) / 8, 0), ((k + 1) / 8, 1), (k / 8, 1)], grey, night, alu)
    for k in range(8):
        for r in (0, 1):
            paint(bm.faces.new((rows[r][k][0], rows[r][k + 1][0], rows[r][k + 1][1], rows[r][k][1])), [(0, 0), (1, 0), (1, 1), (0, 1)], grey, night, alu)
    for k in (0, 8):
        paint(bm.faces.new((rows[0][k][0], rows[1][k][0], rows[1][k][1], rows[0][k][1])), [(0, 0), (1, 0), (1, 1), (0, 1)], grey, night, alu)
    # the straps leave the cup's sides and run round the back of the head: one over the crown, one round the neck
    def back(a):  # 0 at the cup's side, 1 from behind the ear on
        a = abs((a + 180) % 360 - 180)
        return min(1.0, max(0.0, (a - 52) / 70))

    body = list(bm.verts)
    _strap(ctx, 52, lambda a: 0.045 + 0.04 * back(a), 0.001, 0.0013, elastic, strap)
    _strap(ctx, 52, lambda a: -0.015 - 0.025 * back(a), 0.0015, 0.0013, elastic, strap)
    return _to_worn(ctx, "dust_mask", body)


# (source TXD, texture) per half respirator and filter material, all vanilla and found with gta-scout: black rubber
# (the face piece, its harness), black plastic (bayonet mounts, the valve cover), light grey plastic (the cartridge
# shells), a pink rendered wall (the P100 filter pads' colour code), a vent grille (the valve's and filters' faces), a
# second black rubber for the harness (a texture of its own, so tools/render_item_models.py can leave it out of the icon)
RESPIRATOR_TEXTURES = [("cj_airprt.txd", "CJ_RUBBER"), ("ballys01.txd", "CJ_blackplastic"), ("des_telescopestuff.txd", "dish_panel_a"), ("pinkcarpark_sfs.txd", "ws_pink_wall1"), ("bistro.txd", "vent_64"), ("cj_airprt.txd", "CJ_BLACK_RUB2")]
RESP_RIM = (0.018, 0.054, 0.06, 56.0)  # as DUST_RIM
RESP_DOME = ((0.022, 0.03, -0.003), (0.086, 0.11, 0.085))
FILTER_MAGENTA = (0.95, 0.62, 0.84, 1.0)  # day colour over the pink: deepens it toward the P100 magenta
FILTER_R, FILTER_DEPTH = 0.033, 0.026  # a cartridge's radius and its depth from the mount's face


def _resp_rim(t):
    xc, up, down, w = RESP_RIM
    s, c = math.sin(2 * math.pi * t), math.cos(2 * math.pi * t)
    return xc + (up if s > 0 else down) * s, w * c * (1 - 0.6 * max(0.0, s) ** 2)


def _cartridge(ctx, base, n):
    """A round bayonet filter cartridge (3M 6000 series style) standing on `base` along the unit vector `n`: a black
    bayonet mount, a light grey shell, a magenta filter pad and a grille on its face."""
    tube = _tube(ctx)
    black, shell, white, vent = 1, 2, 3, 4
    grey = (0.85, 0.85, 0.85, 1.0)
    at = lambda t: base + n * t  # noqa: E731
    tube(at(0.0), at(0.007), 0.019, 16, black, None, False)
    tube(at(0.006), at(0.02), FILTER_R, 20, shell, grey, False)
    tube(at(0.0185), at(FILTER_DEPTH - 0.002), FILTER_R + 0.0012, 20, white, FILTER_MAGENTA, False)
    tube(at(FILTER_DEPTH - 0.0025), at(FILTER_DEPTH), FILTER_R - 0.006, 20, vent, (0.7, 0.7, 0.7, 1.0), False)


def build_half_respirator(ctx):
    """A reusable half-face respirator as worn: a black rubber face piece from the nose bridge to under the chin, a
    round magenta-coded filter cartridge on each cheek, an exhalation valve under the nose and a rubber harness over
    the crown and round the neck. Built on the reference head and moved into the Gas Mask's frame (_to_worn)."""
    from mathutils import Vector
    rubber, black, vent = 0, 1, 4
    dark = (0.8, 0.8, 0.8, 1.0)
    xc = RESP_RIM[0]
    centre, semi = RESP_DOME

    def radius(x, a, s):
        seal = _face_hi(x, a) + 0.003
        return seal + (1 - s ** 2.5) * max(0.0, _dome_r(x, a, centre, semi) - seal)

    _cup(ctx, _resp_rim, xc, radius, 0.004, rubber, dark)
    for side in (1, -1):
        a, x = 48 * side, 0.004
        p = _face_at(x, a, radius(x, a, 0.75) - 0.004)
        n = Vector((-0.2, math.cos(math.radians(64)), side * math.sin(math.radians(64)))).normalized()
        _cartridge(ctx, p, n)
    # the exhalation valve under the nose, its cover's grille facing forward and down
    tube = _tube(ctx)
    p = _face_at(-0.004, 0, radius(-0.004, 0, 0.0) - 0.003)
    n = Vector((-0.35, 1.0, 0.0)).normalized()
    tube(p, p + n * 0.016, 0.017, 16, black, None, False)
    tube(p + n * 0.015, p + n * 0.0175, 0.014, 16, vent, (0.6, 0.6, 0.6, 1.0), False)

    def back(a):
        a = abs((a + 180) % 360 - 180)
        return min(1.0, max(0.0, (a - 50) / 70))

    body = list(ctx["bm"].verts)
    harness = 5
    _strap(ctx, 50, lambda a: 0.05 + 0.04 * back(a), 0.002, 0.0028, harness, dark)
    _strap(ctx, 50, lambda a: -0.02 - 0.025 * back(a), 0.0025, 0.0028, harness, dark)
    return _to_worn(ctx, "half_respirator", body)


def build_filter_cartridge(ctx):
    """One respirator filter cartridge as a loose item, lying on its bayonet mount with the magenta pad and grille up
    (_cartridge). Origin at the base's centre."""
    from mathutils import Vector
    _cartridge(ctx, Vector((0.0, 0.0, 0.0)), Vector((0.0, 0.0, 1.0)))
    hx, hy, hz = _ground(ctx)
    return [((0.0, 0.0, hz), (hx, hy, hz))]


MANUAL_KIT_TEXTURES = [
    ("cj_bathroom.txd", "CJ_CANVAS"),
    ("cj_barb.txd", "ab_leather_strips"),
    ("hubprops2_sfse.txd", "Alumox64b"),
]


def build_manual_lockpick_kit(ctx):
    """A partially unrolled canvas tool wrap with leather retainers and six tools."""
    from mathutils import Vector

    box = ctx["box"]
    canvas = (0.33, 0.32, 0.26, 1.0)
    leather = (0.64, 0.51, 0.40, 1.0)
    steel = (0.68, 0.68, 0.65, 1.0)
    # Pair the inner and outer edges explicitly so the spiral ends can be quadded.
    edges = [((-0.045, 0.0), (-0.045, 0.0015))]
    for i in range(17):
        angle = -math.pi / 2 + i * math.tau / 13
        radius = 0.012 - i * 0.00044
        edges.append(tuple((0.032 + r * math.cos(angle), 0.01275 + r * math.sin(angle))
                           for r in (radius + 0.00075, radius - 0.00075)))
    bm, paint = ctx["bm"], ctx["paint"]
    rings = [[bm.verts.new((x, y, z)) for x, (y, z) in
              ((-0.09, outer), (0.09, outer), (0.09, inner), (-0.09, inner))]
             for outer, inner in edges]
    night = tuple(c * 0.3 for c in canvas[:3]) + (1.0,)
    run = 0.0
    for i, (a, b) in enumerate(zip(rings, rings[1:])):
        end = run + math.dist(edges[i][0], edges[i + 1][0]) / 0.09
        for k in range(4):
            j = (k + 1) % 4
            face = bm.faces.new((a[k], a[j], b[j], b[k]))
            paint(face, ((0, run), (2, run), (2, end), (0, end)), canvas, night, 0)
        run = end
    for ring in (rings[0], rings[-1]):
        paint(bm.faces.new(ring), ((0, 0), (2, 0), (2, 0.02), (0, 0.02)), canvas, night, 0)
    box((0, -0.0426, 0.0013), (0.179, 0.004, 0.0022), 1, leather)
    box((0, -0.015, 0.0014), (0.166, 0.009, 0.0022), 1, leather)

    for i, x in enumerate((-0.067, -0.041, -0.015, 0.011, 0.037, 0.067)):
        tip = 0.030 - (i % 3) * 0.003
        if i < 5:
            box((x, -0.023, 0.0033), (0.0075, 0.034, 0.0032), 1, leather)
            lift = (0.005, 0.007, 0.003, 0.006, 0.004)[i]
            shape = [(-0.008, 0.0024), (tip - 0.007, 0.0026), (tip, lift),
                     (tip - 0.001, lift + 0.0015), (tip - 0.009, 0.0042), (-0.008, 0.0044)]
            _prism(ctx, shape, x - 0.00085, x + 0.00085, 2, steel)
        else:
            shape = [(-0.038, 0.002), (0.024, 0.002), (0.024, 0.012),
                     (0.022, 0.012), (0.022, 0.004), (-0.038, 0.004)]
            _prism(ctx, shape, x - 0.0015, x + 0.0015, 2, steel)
        loop = [Vector((x + dx, -0.015, z)) for dx, z in
                ((-0.006, 0.002), (-0.004, 0.0057), (0.004, 0.0057), (0.006, 0.002))]
        _sweep(ctx, loop, 0.0011, 4, 1, leather)
    return [((0, 0, 0.0125), (0.09, 0.045, 0.0125))]


# Vanilla GTA Scout picks: enamel from the bridge fuse box, the substation warning plate, moulded black plastic,
# oxidised aluminium, switch red and the service sticker at the foot of the gas station's fuse box.
FUSEBOX_TEXTURES = [
    ("ship_brijsfw.txd", "fusebox2_128"), ("industrialext.txd", "CJ_PANEL"),
    ("ballys01.txd", "CJ_blackplastic"), ("hubprops2_sfse.txd", "Alumox64b"),
    ("cj_airprt.txd", "CJ_red_COUNTER"), ("gazsfnlite.txd", "fusebox1_128"),
]


def build_fusebox(ctx):
    """Wall contact at z=0, hinged service door up, cut cable stubs at +Y."""
    bm, paint, box, tube = ctx["bm"], ctx["paint"], ctx["box"], _tube(ctx)
    enamel, warning, black, zinc, red, sticker = range(6)
    day = (0.90, 0.90, 0.90, 1.0)
    night = (0.27, 0.27, 0.29, 1.0)

    def ring(points, z):
        return [bm.verts.new((x, y, z)) for x, y in points]

    def rect(w, h, corner, z, y=0):
        return ring(_rounded(w, h, corner, sides=1, cz=y), z)

    def face(verts, material, planar=False):
        # Project the door as a single sheet, continuous around its opening. The returns sample plain enamel.
        uv = [(0.5 + v.co.x / 0.315, 0.5 + v.co.y / 0.230) for v in verts] if planar else [
            (0.10, 0.25), (0.90, 0.25), (0.90, 0.65), (0.10, 0.65)]
        paint(bm.faces.new(verts), uv, day, night, material)

    def join(a, b, mat, planar=False):
        for i in range(len(a)):
            j = (i + 1) % len(a)
            face([a[i], a[j], b[j], b[i]], mat, planar)

    def decal(x, y, z, width, height, material, uv):
        dx, dy = width / 2, height / 2
        verts = ring([(x - dx, y - dy), (x + dx, y - dy), (x + dx, y + dy), (x - dx, y + dy)], z)
        u0, v0, u1, v1 = uv
        paint(bm.faces.new(verts), [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], day, night, material)

    # The folded back pan, gasket and door share edges at each change of section. The door folds inward
    # at the cutout to meet the dark insulating bed below the toggles.
    back = rect(0.290, 0.204, 0.006, 0.004)
    face(back, enamel, True)
    outer = back
    for w, h, r, z, mat in (
        (0.302, 0.216, 0.008, 0.010, enamel), (0.302, 0.216, 0.008, 0.079, enamel),
        (0.296, 0.210, 0.007, 0.083, enamel), (0.287, 0.201, 0.006, 0.083, zinc),
        (0.287, 0.201, 0.006, 0.086, black), (0.296, 0.209, 0.007, 0.087, enamel),
        (0.296, 0.209, 0.007, 0.093, enamel), (0.284, 0.197, 0.005, 0.099, enamel),
    ):
        edge = rect(w, h, r, z)
        join(outer, edge, mat)
        outer = edge
    cutout = rect(0.215, 0.069, 0.004, 0.099, -0.024)
    bed = rect(0.211, 0.065, 0.003, 0.091, -0.024)
    join(outer, cutout, enamel, True)
    join(cutout, bed, black)
    face(bed, black, True)

    # Five stepped breaker shoulders with separate paddles. The wide red main and one tripped branch
    # break the repetition and make the operating positions legible at icon size.
    for i, (x, width) in enumerate(((-0.075, 0.051), (-0.028, 0.036), (0.010, 0.036),
                                    (0.048, 0.036), (0.086, 0.032))):
        section = [(-0.054, 0.091), (0.006, 0.091), (0.006, 0.100), (-0.003, 0.104),
                   (-0.014, 0.104), (-0.018, 0.108), (-0.038, 0.108), (-0.054, 0.100)]
        _prism(ctx, section, x - width / 2, x + width / 2, zinc, day)
        decal(x, -0.0085, 0.1045, width * 0.70, 0.010, sticker, (0.609, 0.878, 0.763, 0.988))
        y = -0.028
        sign = -1 if i == 3 else 1
        paddle = [(y + sign * dy, z) for dy, z in (
            (-0.010, 0.106), (0.009, 0.106), (0.013, 0.118), (0.011, 0.121), (0.001, 0.121))]
        _prism(ctx, paddle, x - width * 0.39, x + width * 0.39, red if i == 0 else black, day)

    # UV crops are on the visible face only. The warning is printed above the breakers, the service card below.
    decal(0, 0.046, 0.0996, 0.088, 0.055, warning, CJ_PANEL_DANGER)
    decal(0, -0.078, 0.0996, 0.084, 0.020, sticker, (0.306, 0.036, 0.686, 0.161))
    for y in (-0.062, 0.062):
        tube((-0.146, y - 0.016, 0.090), (-0.146, y + 0.016, 0.090), 0.006, 8, zinc, day, False)
    box((0.136, -0.005, 0.100), (0.012, 0.035, 0.006), black, None)
    box((0.136, -0.002, 0.104), (0.008, 0.022, 0.003), zinc, day)

    # Four pressed mounting ears, flat on the ground. Bridge a chamfered outline to a round through-hole.
    for x in (-0.106, 0.106):
        for side in (-1, 1):
            rim = _rounded(0.030, 0.038, 0.006, sides=1, cy=x, cz=side * 0.110)
            angles = [math.radians(45 * i - 67.5) for i in range(8)]
            bore = [(x + 0.0045 * math.cos(a), side * 0.118 + 0.0045 * math.sin(a)) for a in angles]
            lo, hi = ring(rim, 0.0), ring(rim, 0.005)
            hole_lo, hole_hi = ring(bore, 0.0), ring(bore, 0.005)
            join(lo, hi, zinc)
            join(hi, hole_hi, zinc, True)
            join(hole_hi, hole_lo, zinc)
            join(hole_lo, lo, zinc, True)

    for x, dx, length in ((-0.074, -0.010, 0.035), (0.052, 0.007, 0.023)):
        tube((x, 0.106, 0.047), (x, 0.119, 0.047), 0.014, 6, zinc, day, False)
        tube((x, 0.118, 0.047), (x, 0.129, 0.047), 0.010, 8, black, day, False)
        end = (x + dx, 0.129 + length, 0.051)
        tube((x, 0.127, 0.047), end, 0.005, 8, black, day, False)
        for offset, mat in ((-0.002, red), (0.002, zinc)):
            tube((end[0] + offset, end[1] - 0.001, end[2]), (end[0] + 2 * offset, end[1] + 0.006, end[2] + offset),
                 0.0016, 6, mat, day, False)
    return [((0, 0, 0.050), (0.151, 0.108, 0.050)), ((0, -0.024, 0.1105), (0.106, 0.0345, 0.0105))]


# jet_pump.dff (ground-centred, front +Y): where the drawn hose leaves the reel's guide rollers, heading +Y and down;
# where a hung-up jet_nozzle sits (its grip centre) and its rotation; the mains box's back on the cabinet's back (-Y)
JET_HOSE_OUT = (0.52, 0.215, 0.43)
JET_HOLSTER = (0.34, 0.30, 1.02)
JET_HOLSTER_ROT = (-90.0, 0.0, 0.0)  # about X: the nozzle's spout pointing down into the boot, the grip on top
JET_MAINS_BOX = (-0.12, -0.25, 0.95)  # mains_box origin, turned 180 degrees so its front faces -Y
JET_NOZZLE_HOSE = (0.0, -0.13, -0.012)  # jet_nozzle.dff: the end of the swivel the hose screws onto
# The cabinet wears the SF airport fuel tanks' own riveted aviation paint and their stencilled panel (airportbits_sfse),
# so it reads as part of the same fuel farm; the rest are the stock black plastic, chrome, rubber, red and hazard yellow.
JET_PUMP_TEXTURES = [("airportbits_sfse.txd", "ap_fuel2"), ("airportbits_sfse.txd", "ap_fuel3"), ("ballys01.txd", "CJ_blackplastic"), ("industrialext.txd", "cj_chromepipe"), ("cj_airprt.txd", "CJ_RUBBER"), ("cj_airprt.txd", "CJ_red_COUNTER"), ("helixbarrier.txd", "yellow")]
JET_NOZZLE_TEXTURES = [("industrialext.txd", "cj_chromepipe"), ("ballys01.txd", "CJ_blackplastic"), ("cj_airprt.txd", "CJ_RUBBER"), ("cj_airprt.txd", "CJ_red_COUNTER")]


def build_jet_pump(ctx):
    """An airfield jet fuel dispenser, 1.46 m tall: a 0.80 x 0.50 m riveted steel cabinet on a plinth, a roof cap, the
    stencilled JET A-1 panel and a dark meter window on its front (+Y) with a red emergency stop, a hose reel on its +X
    side (the hose wound on it, guide rollers at JET_HOSE_OUT), a nozzle boot on the front by the reel (JET_HOLSTER);
    the back (-Y) is flat for the mains box. Origin at the ground under the cabinet's centre."""
    box, tube = ctx["box"], _tube(ctx)
    paint, stencil, black, chrome, rubber, red, yellow = range(7)  # JET_PUMP_TEXTURES
    white, dim, dark = (0.92, 0.92, 0.9, 1.0), (0.6, 0.6, 0.58, 1.0), (0.18, 0.18, 0.2, 1.0)
    box((0.0, 0.0, 0.05), (0.92, 0.62, 0.10), black, dim)  # the plinth
    box((0.0, 0.0, 0.10 + 0.04), (0.84, 0.54, 0.08), yellow, dim)  # a hazard kick band round the foot
    box((0.0, 0.0, 0.18 + 0.60), (0.80, 0.50, 1.20), paint, white)  # the cabinet
    box((0.0, 0.0, 1.38 + 0.025), (0.88, 0.58, 0.05), paint, dim)  # the roof cap, overhanging
    box((0.0, 0.0, 1.43 + 0.015), (0.70, 0.40, 0.03), black, dim)  # a vent box on the roof
    # the front: the stencilled NO SMOKING / AVIATION JET A FUEL plate (ap_fuel3's lettering, cropped, read from the
    # front: its first corner on +X, the viewer's left), the meter's bezel and window, the emergency stop
    box((-0.02, 0.252, 0.84), (0.52, 0.006, 0.20), black, dim)
    f = ctx["bm"].faces.new([ctx["bm"].verts.new(v) for v in ((0.24, 0.256, 0.75), (-0.28, 0.256, 0.75), (-0.28, 0.256, 0.93), (0.24, 0.256, 0.93))])
    ctx["paint"](f, [(0.22, 0.47), (0.97, 0.47), (0.97, 0.75), (0.22, 0.75)], white, (0.3, 0.3, 0.3, 1.0), stencil)
    box((0.0, 0.254, 1.20), (0.42, 0.010, 0.22), black, dim)
    box((0.0, 0.258, 1.20), (0.36, 0.004, 0.16), black, dark)
    box((-0.12, 0.256, 1.10), (0.08, 0.006, 0.03), yellow, white)  # the litres and price labels under the window
    box((0.12, 0.256, 1.10), (0.08, 0.006, 0.03), yellow, white)
    box((-0.26, 0.254, 0.50), (0.10, 0.010, 0.10), yellow, white)
    tube((-0.26, 0.259, 0.50), (-0.26, 0.285, 0.50), 0.03, 12, red, None, False)
    # the boot a hung-up nozzle's spout sits in: a bracket off the front by the reel, a cup open upward
    hx, hy, hz = JET_HOLSTER
    box((hx, 0.275, hz - 0.16), (0.05, 0.05, 0.04), black, dim)
    tube((hx, hy + 0.03, hz - 0.22), (hx, hy + 0.03, hz - 0.12), 0.03, 10, black, dim, False)
    # the hose reel on the +X side: two side plates, the hose wound between them, a frame to the cabinet
    cx, cz, wound = 0.52, 0.62, 0.17
    for x in (0.42, 0.62):
        tube((x - 0.008, 0.0, cz), (x + 0.008, 0.0, cz), 0.24, 16, chrome, dim, False)
    tube((0.43, 0.0, cz), (0.61, 0.0, cz), wound, 16, rubber, (0.55, 0.55, 0.55, 1.0), False)
    tube((0.40, 0.0, cz), (0.64, 0.0, cz), 0.03, 8, chrome, white, False)  # the axle
    for y in (-0.16, 0.16):  # the frame's legs from the plinth, the arms to the axle
        box((0.66, y, (0.10 + cz) / 2), (0.03, 0.03, cz - 0.10), black, dim)
        box((0.53, y * 0.5, cz), (0.26, 0.02, 0.025), black, dim)
    box((0.66, 0.0, 0.12), (0.04, 0.40, 0.04), black, dim)
    # the guide rollers the hose pays out between, low on the reel's front
    ox, oy, oz = JET_HOSE_OUT
    box((ox, oy - 0.04, oz), (0.22, 0.05, 0.03), black, dim)
    for z in (oz - 0.03, oz + 0.03):
        tube((ox - 0.08, oy - 0.02, z), (ox + 0.08, oy - 0.02, z), 0.014, 8, chrome, white, False)
    tube((ox, oy - 0.09, cz - wound + 0.02), (ox, oy, oz), 0.022, 8, rubber, (0.5, 0.5, 0.5, 1.0))  # off the drum
    return [((0.0, 0.0, 0.73), (0.46, 0.31, 0.73)), ((0.53, 0.0, cz), (0.13, 0.24, 0.26))]


def build_jet_nozzle(ctx):
    """An overwing aviation refuelling nozzle, 0.40 m: a cast body with a pistol grip, a squeeze lever under it in a
    guard, a chrome spout forward (+Y) bent down 25 degrees with a dust cap's red tether, and a swivel out of the back
    (-Y) the hose screws onto (JET_NOZZLE_HOSE). Origin at the grip's centre (as welder_torch), the grip along Y."""
    box, tube = ctx["box"], _tube(ctx)
    chrome, black, rubber, red = range(4)
    white, dim = (0.9, 0.9, 0.9, 1.0), (0.55, 0.55, 0.55, 1.0)
    tube((0.0, -0.06, 0.0), (0.0, 0.05, 0.0), 0.02, 10, rubber, dim)  # the grip
    box((0.0, 0.07, 0.025), (0.05, 0.08, 0.075), chrome, dim)  # the body
    box((0.0, 0.0, -0.035), (0.01, 0.09, 0.012), chrome, white)  # the lever under the grip
    for y in (-0.055, 0.045):  # the guard's two posts and bar
        box((0.0, y, -0.03), (0.008, 0.008, 0.05), black, dim)
    box((0.0, -0.005, -0.056), (0.008, 0.108, 0.008), black, dim)
    a = math.radians(25)
    s0 = (0.0, 0.11, 0.03)
    s1 = (0.0, s0[1] + 0.20 * math.cos(a), s0[2] - 0.20 * math.sin(a))
    tube(s0, s1, 0.016, 10, chrome, white)  # the spout
    tube(s1, (0.0, s1[1] + 0.012 * math.cos(a), s1[2] - 0.012 * math.sin(a)), 0.019, 10, chrome, dim, False)
    tube((0.0, 0.12, 0.02), (0.0, 0.17, -0.02), 0.003, 6, red, None, False)  # the dust cap's tether
    tube((0.0, -0.06, 0.0), (0.0, -0.10, -0.006), 0.022, 10, chrome, white, False)  # the swivel
    tube((0.0, -0.10, -0.006), JET_NOZZLE_HOSE, 0.024, 10, black, dim, False)
    return [((0.0, 0.06, 0.0), (0.03, 0.18, 0.06))]


SCRAP_EXHAUST = (-0.331, -0.231, 1.09)
SCRAP_FUEL_CAP = (-0.447, 0.118, 0.779)
SCRAP_TEXTURES = MOTOR_TEXTURES + [
    ("vgssairport02.txd", "yellowrust_64"),
    ("des_damquay.txd", "des_rustpanel"),
    ("dynbarrels.txd", "redmetal"),
    ("vgssairport02.txd", "chevronYB_64"),
    ("industrialext.txd", "CJ_Panel2"),
    ("dynbarrels.txd", "redallu"),
    ("cw_junkbuildcs_t.txd", "Was_scrpyd_bodywk_edge"),
]


def build_scrap_machine(ctx):
    """A folded feed hopper over two interleaved cutter shafts. +Y is the low loading lip and discharge side."""
    from mathutils import Vector

    bm, paint, box = ctx["bm"], ctx["paint"], ctx["box"]
    tube = _tube(ctx)
    steel, black, rubber = 1, 3, 5  # shared with the Motor
    ochre, rust, red, stripes, panel, fuel_paint, worn_plate = range(len(MOTOR_TEXTURES), len(SCRAP_TEXTURES))
    light = (0.92, 0.90, 0.85, 1.0)
    iron = (0.50, 0.46, 0.42, 1.0)
    shadow = (0.32, 0.30, 0.29, 1.0)

    # Fit the recipe's Motor on a cross-slide, its keyed shaft pointing into the belt cover on +X.
    build_motor(ctx)
    for v in bm.verts:
        x, y, z = v.co
        v.co = (-0.408 + 1.16 * y, -0.067 - 1.16 * x, 0.216 + 1.16 * z)

    def bar(a, b, width, depth, mat=steel, colour=iron):
        """Rectangular stock, its width along the first transverse axis."""
        a, b = Vector(a), Vector(b)
        axis = (b - a).normalized()
        across = Vector((1, 0, 0)) if abs(axis.x) < 0.001 else axis.cross(Vector((0, 0, 1))).normalized()
        _obox(ctx, (a + b) * 0.5, (across, axis.cross(across), axis),
              (width, depth, (b - a).length), mat, colour)

    # Two rolled channel skids, welded uprights and diagonal knee braces. The tray sits between the rails.
    for y in (-0.278, 0.278):
        box((0, y, 0.025), (1.16, 0.040, 0.050), steel, iron)
        box((0, y, 0.007), (1.16, 0.066, 0.014), steel, iron)
    for x in (-0.503, -0.15, 0.423):
        box((x, 0, 0.062), (0.039, 0.574, 0.038), steel, iron)
    for x in (-0.15, 0.423):
        for y in (-0.175, 0.175):
            box((x, y, 0.258), (0.042, 0.039, 0.382), steel, iron)
            bar((x, y, 0.286), (x, y * 0.25, 0.441), 0.03, 0.018)
    box((-0.392, -0.067, 0.197), (0.364, 0.236, 0.038), steel, iron)
    for x in (-0.503, -0.25):
        box((x, -0.067, 0.128), (0.038, 0.214, 0.103), steel, iron)

    # The chamber has an open throat. Its front apron stops above the discharge slot.
    for x in (-0.184, 0.448):
        box((x, 0, 0.611), (0.032, 0.366, 0.354), rust, light)
    box((0.132, -0.170, 0.614), (0.610, 0.028, 0.348), rust, iron)
    box((0.132, 0.17, 0.650), (0.610, 0.028, 0.254), rust, light)

    # Ring sections form a continuous sheet with a turned lip and a scoured inner lining.
    # The back wall is taller to catch tossed junk. UV distances stay consistent across the tapered plates.
    def hopper_ring(left, right, back, front, rear_z, front_z):
        return [bm.verts.new(p) for p in ((left, back, rear_z), (right, back, rear_z),
                                          (right, front, front_z), (left, front, front_z))]

    def join_rings(lower, upper, mat, colour):
        night = (0.3 * colour[0], 0.3 * colour[1], 0.32 * colour[2], 1)
        for i in range(4):
            j = (i + 1) % 4
            a, b, c, d = (lower[i], lower[j], upper[j], upper[i])
            along = (b.co - a.co).normalized()
            up = along.cross(d.co - a.co).normalized().cross(along)
            uvs = [((v.co - a.co).dot(along) * 2.2, (v.co - a.co).dot(up) * 2.2) for v in (a, b, c, d)]
            paint(bm.faces.new((a, b, c, d)), uvs, colour, night, mat)

    base = hopper_ring(-0.20, 0.464, -0.184, 0.184, 0.773, 0.773)
    outer = hopper_ring(-0.275, 0.535, -0.298, 0.267, 1.098, 0.968)
    lip = hopper_ring(-0.276, 0.536, -0.299, 0.268, 1.113, 0.983)
    inner = hopper_ring(-0.260, 0.520, -0.284, 0.253, 1.113, 0.983)
    throat = hopper_ring(-0.170, 0.434, -0.161, 0.161, 0.775, 0.775)
    for a, b, mat, colour in ((base, outer, ochre, light), (outer, lip, steel, iron),
                              (lip, inner, steel, light), (inner, throat, worn_plate, light), (throat, base, steel, iron)):
        join_rings(a, b, mat, colour)
    # A replaceable hazard nosing on the low edge and welded stiffeners on both wide faces.
    box((0.13, 0.267, 0.958), (0.80, 0.017, 0.042), stripes, light, (0, 0, 8, 0.48))
    for x in (-0.126, 0.39):
        bar((x, -0.184, 0.779), (x, -0.297, 1.098), 0.022, 0.015, ochre, iron)
        bar((x, 0.183, 0.779), (x, 0.257, 0.94), 0.022, 0.015, ochre, iron)

    # Offset packs of hooked cutters. The teeth overlap across the nip but pass in alternate X slots.
    def cutter_face(face, uvs, day, night, material):
        # The leading edges polish bright. The recessed cheeks retain their dark mill scale.
        if len(face.verts) > 4:
            day, night = iron, (0.15, 0.14, 0.13, 1)
        paint(face, uvs, day, night, material)

    cutter_ctx = {**ctx, "paint": cutter_face}
    for row, y in enumerate((-0.073, 0.073)):
        tube((-0.190, y, 0.802), (0.470, y, 0.802), 0.047, 12, steel, iron, False)
        for k in range(7):
            x = -0.162 + 0.081 * k + 0.039 * row
            outline = []
            for tooth in range(3):
                for offset, radius in ((0, 0.050), (48, 0.067), (81, 0.096), (90, 0.096), (80, 0.058)):
                    angle = math.radians((1 - 2 * row) * (120 * tooth + offset + 19 * k))
                    outline.append((y + radius * math.cos(angle), 0.802 + radius * math.sin(angle)))
            _prism(cutter_ctx, outline, x, x + 0.035, steel, light)
        # Shaft ends and the cast bearing bosses on the accessible side.
        tube((0.44, y, 0.802), (0.48, y, 0.802), 0.055, 10, steel, iron, False)
        tube((0.48, y, 0.802), (0.493, y, 0.802), 0.027, 6, steel, light, False)

    # Pressed belt cover spans the motor pulley and both upper shaft ends.
    guard = [(-0.123, 0.285), (-0.093, 0.258), (-0.035, 0.263), (0.129, 0.758),
             (0.138, 0.830), (0.101, 0.860), (-0.096, 0.860), (-0.134, 0.816)]
    _prism(ctx, guard, -0.243, -0.193, ochre, light)
    for y, z in ((-0.067, 0.315), (-0.073, 0.802), (0.073, 0.802)):
        tube((-0.249, y, z), (-0.242, y, z), 0.016, 6, steel, light, False)

    # A salvaged cylinder in strap saddles. Each shoulder narrows to the end boss.
    tx, cap_y, _ = SCRAP_FUEL_CAP
    tz = 0.627
    profile = [(-0.248, 0.041), (-0.238, 0.073), (-0.212, 0.099), (-0.183, 0.107),
               (0.183, 0.107), (0.212, 0.099), (0.238, 0.073), (0.248, 0.041)]
    rings = []
    for y, r in profile:
        rings.append([bm.verts.new((tx - r * math.sin(i * math.tau / 12), y,
                                    tz + r * math.cos(i * math.tau / 12))) for i in range(12)])
    for j, (a, b) in enumerate(zip(rings, rings[1:])):
        for i in range(12):
            n = (i + 1) % 12
            paint(bm.faces.new((a[i], a[n], b[n], b[i])),
                  [(0.5 - profile[v][0] * 2, 1 - u / 12) for u, v in ((i, j), (i+1, j), (i+1, j+1), (i, j+1))],
                  light, (0.28, 0.27, 0.26, 1), fuel_paint)
    for ring in (rings[0], rings[-1]):
        paint(bm.faces.new(ring), [(0.5 + (v.co.x - tx)*6, 0.5 + (v.co.z - tz)*6) for v in ring],
              iron, (0.15, 0.14, 0.13, 1), steel)
    for y in (-0.135, 0.065):
        tube((tx, y - 0.013, tz), (tx, y + 0.013, tz), 0.111, 12, steel, iron, False)
        box((tx, y, 0.505), (0.159, 0.030, 0.060), steel, iron)
        box((tx + 0.10, y, 0.470), (0.27, 0.035, 0.025), steel, iron)
        box((tx + 0.204, y, 0.337), (0.029, 0.035, 0.26), steel, iron)
    tube((tx, cap_y, 0.724), (tx, cap_y, 0.755), 0.033, 12, steel, iron, False)
    tube((tx, cap_y, 0.755), (tx, cap_y, 0.770), 0.048, 10, black, light, False)
    box((tx, cap_y, SCRAP_FUEL_CAP[2] - 0.005), (0.074, 0.016, 0.010), steel, iron)
    # Fuel cock and feed hose under the front shoulder of the cylinder.
    tube((tx, 0.246, tz), (tx, 0.267, tz), 0.026, 6, steel, light, False)
    _sweep(ctx, [Vector(p) for p in ((tx, 0.263, tz), (tx, 0.268, 0.596), (tx, 0.227, 0.48),
                                     (-0.416, 0.13, 0.318), (-0.404, 0.01, 0.32))], 0.008, 6, rubber, iron)

    # Exhaust elbow, muffler and open blackened pipe with a rolled edge.
    ex, ey, ez = SCRAP_EXHAUST
    _sweep(ctx, [Vector(p) for p in ((-0.39, -0.131, 0.33), (ex, -0.208, 0.365),
                                     (ex, ey, 0.394), (ex, ey, 0.70))], 0.021, 8, steel, iron)
    tube((ex, ey, 0.47), (ex, ey, 0.68), 0.041, 10, steel, iron, False)
    # Revolve the outside, rim and inner bore together so smoke leaves an open mouth.
    stack = []
    for z, r in ((0.676, 0.024), (ez - 0.012, 0.024), (ez, 0.027), (ez, 0.019), (ez - 0.075, 0.019)):
        stack.append([bm.verts.new((ex + r * math.cos(i * math.tau / 10), ey + r * math.sin(i * math.tau / 10), z))
                      for i in range(10)])
    for j, (a, b) in enumerate(zip(stack, stack[1:])):
        for i in range(10):
            n = (i + 1) % 10
            paint(bm.faces.new((a[i], a[n], b[n], b[i])), [(i/10, 0), ((i+1)/10, 0), ((i+1)/10, 1), (i/10, 1)],
                  iron, (0.15, 0.14, 0.13, 1), black if j == 3 else steel)

    # Sloping discharge pan runs from inside the apron to a separate shallow catch tray.
    _prism(ctx, [(-0.15, 0.47), (0.239, 0.271), (0.239, 0.295), (-0.15, 0.502)], -0.113, 0.375, worn_plate, light)
    for x in (-0.117, 0.375):
        _prism(ctx, [(-0.148, 0.480), (0.240, 0.285), (0.240, 0.336), (-0.148, 0.554)], x, x + 0.010, rust, light)
    box((0.132, 0.167, 0.094), (0.52, 0.333, 0.018), worn_plate, light)
    for x in (-0.129, 0.393):
        box((x, 0.167, 0.122), (0.014, 0.343, 0.067), steel, iron)
    box((0.132, 0.333, 0.117), (0.535, 0.014, 0.056), steel, iron)
    box((0.132, 0.005, 0.122), (0.535, 0.014, 0.066), steel, iron)

    # Galvanised PSU enclosure with the Fluctuator faceplate, a pushbutton and a mechanical gauge.
    box((0.262, 0.205, 0.65), (0.311, 0.078, 0.181), steel, light)
    box((0.262, 0.249, 0.65), (0.289, 0.011, 0.162), black, iron)
    box((0.262, 0.256, 0.65), (0.273, 0.006, 0.147), panel, light, (1, 0, 0, 1))
    for x, radius in ((0.195, 0.037), (0.321, 0.048)):
        tube((x, 0.258, 0.656), (x, 0.273, 0.656), radius, 14, steel, iron, False)
    tube((0.195, 0.271, 0.656), (0.195, 0.292, 0.656), 0.028, 12, red, light, False)
    tube((0.321, 0.273, 0.656), (0.321, 0.276, 0.656), 0.040, 16, steel, light, False)
    bar((0.322, 0.278, 0.652), (0.344, 0.278, 0.676), 0.004, 0.004, black, shadow)
    for angle in range(30, 151, 30):
        a = math.radians(angle)
        pts = [(0.321 + r*math.cos(a), 0.278, 0.656 + r*math.sin(a)) for r in (0.028, 0.035)]
        bar(*pts, 0.003, 0.003, black, shadow)
    _sweep(ctx, [Vector(p) for p in ((0.137, 0.219, 0.58), (0.102, 0.220, 0.544), (-0.11, 0.217, 0.529),
                                     (-0.19, 0.196, 0.502), (-0.27, 0.131, 0.43), (-0.398, -0.032, 0.405))],
           0.009, 6, rubber, iron)

    return [
        ((0, 0, 0.071), (0.58, 0.308, 0.071)),                # skid and tray
        ((0.132, 0.015, 0.466), (0.330, 0.203, 0.324)),       # chamber, legs and discharge
        ((0.130, -0.016, 0.887), (0.383, 0.251, 0.103)),     # hopper
        ((-0.397, -0.006, 0.443), (0.166, 0.232, 0.295)),    # drive bay and tank
    ]


# GoldBar1's local bounding box (19941), base centred, long axis along X.
METAL_HALF_X, METAL_HALF_Y, METAL_HEIGHT = 0.088696316, 0.0379116945, 0.04445


def _metal_box():
    return [((0, 0, METAL_HEIGHT / 2), (METAL_HALF_X, METAL_HALF_Y, METAL_HEIGHT / 2))]


def _metal_face(ctx, verts, colour, tile, offset=(0.0, 0.0), axis=None):
    """Planar UVs in metres. Adjacent facets can share a sheet or sample a small patch of its paint."""
    face = ctx["bm"].faces.new(verts)
    face.normal_update()
    if axis is None:
        axis = max(range(3), key=lambda i: abs(face.normal[i]))
    u, v = ((1, 2), (0, 2), (0, 1))[axis]
    uvs = [(offset[0] + p.co[u] / tile, offset[1] + p.co[v] / tile) for p in verts]
    r, g, b = colour
    ctx["paint"](face, uvs, (r, g, b, 1), (r * 0.3, g * 0.3, b * 0.32, 1), 0)


def build_scrap_metal(ctx):
    import random
    from mathutils import Vector

    bm = ctx["bm"]
    rng = random.Random(20331)
    # Cross sections in mm. The wire cinches a narrower, lower section of the bale.
    section = [(-32, 2), (27, 2), (35, 7), (29, 17), (36, 20), (35, 32),
               (29, 39), (-25, 40), (-34, 35), (-29, 22), (-36, 18), (-35, 10)]
    rings = []
    for x in (-84, -61, -31, 4, 45, 84):
        ring = []
        for y, z in section:
            if x == 4:
                p = (x + 0.055 * y, y * 0.92, 2 + z * 0.91)
            else:
                p = (x + rng.uniform(-4, 4), y + rng.uniform(-3, 3), z + rng.uniform(-3, 3))
            ring.append(bm.verts.new(Vector(p) * 0.001))
        rings.append(ring)

    grey = (0.94, 0.94, 0.91)
    for ring in (rings[0], rings[-1]):
        _metal_face(ctx, ring, grey, 0.075, (0.5, 0.12))
    for a, b in zip(rings, rings[1:]):
        for i in range(len(section)):
            j = (i + 1) % len(section)
            # The exposed return of a pleat catches light; the sheet behind it is oxidised.
            colour = (0.72, 0.66, 0.60) if i in (2, 8) else grey
            _metal_face(ctx, [a[i], b[i], b[j], a[j]], colour, 0.113, (0.32, 0.18))

    # Exposed folds: two torn lips meeting at a crease. The cut ends tuck back into the bale.
    # Local sheet coordinates are millimetres along and across the visible face.
    steel, rust, teal, oxide = (0.92, 0.94, 0.93), (0.90, 0.67, 0.50), (0.63, 0.77, 0.75), (0.77, 0.70, 0.59)
    def fold(origin, along, across, normal, length, width, colour):
        centre, tangent, cross, out = map(Vector, (origin, along, across, normal))
        ridge = rng.uniform(-0.18, 0.18)
        points = [(-0.58, -0.18, -3.7), (ridge, -0.52, 3.3), (0.36, -0.42, -2.8),
                  (0.53, 0.25, -3.8), (ridge + 0.15, 0.46, 2.6), (-0.32, 0.51, -2.5)]
        def layer(depth):
            return [bm.verts.new((centre + tangent * (a * length) + cross * (b * width) + out * (c + depth)) * 0.001)
                    for a, b, c in points]
        top, back = layer(0), layer(-1.1)
        for row in (top, back):
            for ids in ((0, 1, 4, 5), (1, 2, 3, 4)):
                _metal_face(ctx, [row[i] for i in ids], colour, 0.085, (0.62, 0.88))
        for i in range(6):
            j = (i + 1) % 6
            _metal_face(ctx, [top[i], top[j], back[j], back[i]], steel, 0.12, (0.62, 0.89))

    for x, y, z, length, width, angle, colour in (
        (-55, -10, 39, 61, 18, -33, rust), (-36, 7, 39, 65, 26, 13, steel),
        (30, -11, 39, 57, 29, 31, oxide), (55, 4, 39, 56, 16, -38, teal),
    ):
        c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
        fold((x, y, z), (c, s, 0), (-s, c, 0), (0, 0, 1), length, width, colour)
    for x, side, z, slope, length, width, colour in (
        (-48, -1, 17, 0.18, 69, 13, steel), (43, -1, 22, -0.19, 78, 12, rust),
        (-41, 1, 23, -0.34, 62, 17, teal),
    ):
        fold((x, side * 34, z), (1, 0, slope), (-slope, 0, 1), (0, side, 0), length, width, colour)
    for side, colour in ((-1, rust), (1, steel)):
        fold((84 * side, 0, 21), (0, 1, 0.21), (0, -0.21, 1), (side, 0, 0), 46, 16, colour)

    # A worn flat-steel binding follows the pinched section, with a bright rolled edge.
    belt = []
    for dx, lift in ((-0.0021, 0), (-0.0015, 0.0012), (0.0015, 0.0012), (0.0021, 0)):
        rim = []
        for i in (0, 1, 2, 5, 6, 7, 8, 11):
            p = rings[3][i]
            radial = Vector((0, p.co.y, p.co.z - 0.020)).normalized()
            rim.append(bm.verts.new(p.co + Vector((dx, 0, 0)) + radial * (0.0008 + lift)))
        belt.append(rim)
    for k, a in enumerate(belt):
        b = belt[(k + 1) % len(belt)]
        for i in range(len(a)):
            j = (i + 1) % len(a)
            binding = (0.61, 0.63, 0.62) if k == 1 else steel
            _metal_face(ctx, [a[i], a[j], b[j], b[i]], binding, 0.23, (0.55, 0.88))

    # Include the tips of the folded sheets in the reference envelope.
    for axis, (lo, hi) in enumerate(((-METAL_HALF_X, METAL_HALF_X), (-METAL_HALF_Y, METAL_HALF_Y), (0, METAL_HEIGHT))):
        coords = [v.co[axis] for v in bm.verts]
        low, high = min(coords), max(coords)
        for v in bm.verts:
            v.co[axis] = lo + (hi - lo) * (v.co[axis] - low) / (high - low)
    return _metal_box()


def build_refined_metal(ctx):
    bm = ctx["bm"]
    steel, lip, scale = (0.82, 0.84, 0.86), (0.98, 0.99, 1.0), (0.54, 0.56, 0.59)
    def outline(width, depth, radius, z):
        return [bm.verts.new((x, y, z)) for x, y in _rounded(width, depth, radius, sides=3)]

    def bridge(a, b, colour, axis=None):
        for i in range(len(a)):
            j = (i + 1) % len(a)
            _metal_face(ctx, [a[i], a[j], b[j], b[i]], colour, 0.245, (0.55, 0.43), axis)

    # The casting widens below the shoulder. Small changes in draft roll both perimeter edges.
    w, d, h = 2 * METAL_HALF_X, 2 * METAL_HALF_Y, METAL_HEIGHT
    ring = outline(w - 0.004, d - 0.004, 0.006, 0)
    _metal_face(ctx, ring, scale, 0.165)
    for width, depth, radius, z, colour, axis in (
        (w, d, 0.007, 0.002, scale, None), (w, d, 0.007, 0.004, steel, None),
        (w - 0.020, d - 0.016, 0.007, h - 0.003, (0.71, 0.74, 0.77), None),
        (w - 0.022, d - 0.018, 0.006, h - 0.001, lip, 2),
        (w - 0.025, d - 0.021, 0.005, h, lip, 2),
        (0.044, 0.023, 0.006, h, steel, 2), (0.040, 0.019, 0.005, h - 0.002, scale, 2),
    ):
        following = outline(width, depth, radius, z)
        bridge(ring, following, colour, axis)
        ring = following
    _metal_face(ctx, ring, scale, 0.245, (0.55, 0.43))

    # A raised I-section maker's mark sits below the surrounding top, protected inside the struck recess.
    mark = [(-11, -6), (11, -6), (11, -3), (2, -3), (2, 3), (11, 3),
            (11, 6), (-11, 6), (-11, 3), (-2, 3), (-2, -3), (-11, -3)]
    base, face = [[bm.verts.new((x * 0.001, y * 0.001, z)) for x, y in mark] for z in (h - 0.0023, h - 0.0004)]
    bridge(base, face, scale)
    _metal_face(ctx, base, scale, 0.165)
    _metal_face(ctx, face, lip, 0.165, (0.47, 0.43))
    return _metal_box()


# The Weapon Rack (WeaponRack): five long guns stand upright side by side, butts on the shelf, barrels in the notched rail.
# items/shared/logic/weaponrack.lua places the guns by the same bays, shelf and rail. Front is -Y (the builder's side).
RACK_TEXTURES = [("cj_furniture.txd", "CJ_WOOD6"), ("cj_furniture.txd", "CJ_WOOD_DARK")]
RACK_BAYS = [-0.44, -0.22, 0.0, 0.22, 0.44]
RACK_SHELF_Z = 0.085


def build_weapon_rack(ctx):
    bm, paint = ctx["bm"], ctx["paint"]
    WOOD, DARK = 0, 1
    white = (1.0, 1.0, 1.0, 1.0)  # sa_prelight.bake paints the real light (the row's `bake`)
    count = [0]

    def face(verts, along, material, across=None):
        """One flat face, the grain (the texture's v) running along axis `along`, 0.6 m a tile."""
        lo = [min(v[i] for v in verts) for i in range(3)]
        hi = [max(v[i] for v in verts) for i in range(3)]
        spans = sorted((i for i in range(3) if i != along), key=lambda i: hi[i] - lo[i])
        across = spans[-1] if across is None else across
        if hi[along] - lo[along] < 1e-6:  # a board's end: end grain, no length to follow
            along, across = spans[-1], spans[0]
        shift = count[0] * 0.37
        uvs = [((v[across] - lo[across]) / 0.6 + shift, (v[along] - lo[along]) / 0.6 + shift * 0.7) for v in verts]
        paint(bm.faces.new([bm.verts.new(v) for v in verts]), uvs, white, white, material)

    def board(x0, x1, y0, y1, z0, z1, along, material=WOOD, skip=""):
        count[0] += 1
        p = {(i, j, k): ((x0, x1)[i], (y0, y1)[j], (z0, z1)[k]) for i in (0, 1) for j in (0, 1) for k in (0, 1)}
        sides = {
            "x": [(0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)], "X": [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)],
            "y": [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)], "Y": [(0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0)],
            "z": [(0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0)], "Z": [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)],
        }
        for key, corners in sides.items():
            if key not in skip:
                face([p[c] for c in corners], along, material)

    # the two ends: a plank cut back above the shelf, as deep at the foot as a gun needs and slim at the rail
    profile = [(-0.21, 0.0), (0.17, 0.0), (0.17, 1.0), (0.0, 1.0), (-0.03, 0.93), (-0.21, 0.2)]
    for x0, x1 in ((-0.6, -0.56), (0.56, 0.6)):
        count[0] += 1
        face([(x0, y, z) for y, z in reversed(profile)], 2, WOOD)
        face([(x1, y, z) for y, z in profile], 2, WOOD)
        for i, (y, z) in enumerate(profile):
            y2, z2 = profile[(i + 1) % len(profile)]
            if z == z2 == 0.0:
                continue  # stands on the floor
            face([(x0, y2, z2), (x1, y2, z2), (x1, y, z), (x0, y, z)], 1 if abs(y2 - y) > abs(z2 - z) else 2, WOOD, 0)
    board(-0.56, 0.56, -0.17, 0.14, 0.05, RACK_SHELF_Z, 0, DARK, "xXyY")  # the shelf
    board(-0.56, 0.56, -0.2, -0.17, 0.03, 0.15, 0, WOOD, "xX")  # the lip that keeps the butts in
    board(-0.56, 0.56, 0.14, 0.165, 0.03, 0.2, 0, WOOD, "xX")
    board(-0.56, 0.56, 0.1, 0.13, 0.4, 0.5, 0, WOOD, "xX")  # the middle rail, notched for the stocks
    board(-0.56, 0.56, 0.1, 0.14, 0.85, 0.96, 0, WOOD, "xX")  # the top rail and its fingers, a barrel between two
    mid = [(a + b) / 2 for a, b in zip(RACK_BAYS, RACK_BAYS[1:])]
    for x in mid:
        board(x - 0.075, x + 0.075, 0.0, 0.1, 0.87, 0.92, 0, WOOD, "Y")
        board(x - 0.05, x + 0.05, 0.0, 0.1, 0.42, 0.48, 0, WOOD, "Y")
        board(x - 0.012, x + 0.012, -0.17, 0.14, RACK_SHELF_Z, 0.13, 1, WOOD, "yYz")
    for x0, x1, hide in ((-0.56, -0.475, "xY"), (0.475, 0.56, "XY")):
        board(x0, x1, 0.0, 0.1, 0.87, 0.92, 0, WOOD, hide)
    for x0, x1, hide in ((-0.56, -0.5, "xY"), (0.5, 0.56, "XY")):
        board(x0, x1, 0.0, 0.1, 0.42, 0.48, 0, WOOD, hide)
    return [((0.0, -0.02, 0.5), (0.6, 0.19, 0.5))]


PROPS_TABLE = [
    {"name": "ls_hatch", "id": 20201, "dist": 150, "source": "zombtest1.txd", "textures": ["pave_manhole1"], "build": build_ls_hatch},
    {"name": "welder", "id": 20202, "dist": 100, "source": "dynbarrels.txd", "textures": ["redmetal", "yellowmetal", "alumplat64"], "build": build_welder},
    {"name": "gas_bottle", "id": 20203, "dist": 100, "source": "trailers.txd", "textures": [TANK_TEXTURE], "build": build_gas_bottle},
    {"name": "generator", "id": 20204, "dist": 100, "sources": GEN_TEXTURES, "build": build_generator},
    {"name": "welder_torch", "id": 20205, "dist": 60, "sources": TORCH_TEXTURES, "build": build_welder_torch},
    {"name": "grinder", "id": 20206, "dist": 60, "sources": GRINDER_TEXTURES, "build": build_grinder},
    {"name": "grind_disc", "id": 20207, "dist": 40, "sources": GRIND_DISC_TEXTURES, "build": build_grind_disc},
    {"name": "car_battery", "id": 20208, "dist": 60, "sources": BATTERY_TEXTURES, "build": build_car_battery},
    {"name": "tool_battery", "id": 20209, "dist": 40, "sources": TOOL_BATTERY_TEXTURES, "build": build_tool_battery},
    {"name": "ratchet", "id": 20236, "dist": 40, "sources": RATCHET_TEXTURES, "build": build_ratchet},
    {"name": "locksmith_kit", "id": 20257, "dist": 40, "sources": KIT_TEXTURES, "build": build_locksmith_kit},
    {"name": "chain", "id": 20258, "dist": 40, "sources": CHAIN_TEXTURES, "build": build_chain},
    {"name": "padlock", "id": 20259, "dist": 30, "sources": LOCK_TEXTURES, "build": build_padlock},
    {"name": "lock_chain", "id": 20260, "dist": 40, "sources": LOCK_TEXTURES, "build": build_lock_chain},
    # drawn last (IDE flag 4) for the dials' alpha digits
    {"name": "combo_padlock", "id": 20261, "dist": 30, "sources": COMBO_TEXTURES, "build": build_combo_padlock, "ideFlags": 4},
    {"name": "combo_lock_chain", "id": 20262, "dist": 40, "sources": COMBO_TEXTURES, "build": build_combo_lock_chain, "ideFlags": 4},
    {"name": "combo_padlock_shut", "id": 20263, "dist": 30, "sources": COMBO_TEXTURES, "build": build_combo_padlock_shut, "ideFlags": 4},
    {"name": "combo_padlock_body", "id": 20264, "dist": 30, "sources": COMBO_TEXTURES, "build": build_combo_padlock_body, "ideFlags": 4},
    {"name": "combo_shackle", "id": 20265, "dist": 30, "sources": COMBO_TEXTURES[:1], "build": build_combo_shackle},
    {"name": "tow_bar", "id": 20266, "dist": 80, "sources": TOWBAR_TEXTURES, "build": build_tow_bar},
    {"name": "rope_coil", "id": 20267, "dist": 50, "sources": ROPE_TEXTURES, "build": build_rope_coil},
    {"name": "motor", "id": 20268, "dist": 60, "sources": MOTOR_TEXTURES, "build": build_motor},
    {"name": "starter_motor", "id": 20269, "dist": 50, "sources": STARTER_TEXTURES, "build": build_starter_motor},
    {"name": "power_supply", "id": 20270, "dist": 50, "sources": PSU_TEXTURES, "build": build_power_supply},
    {"name": "fluctuator", "id": 20271, "dist": 50, "sources": FLUCT_TEXTURES, "build": build_fluctuator},
    {"name": "tnt", "id": 20272, "dist": 50, "sources": TNT_TEXTURES, "build": build_tnt},
    {"name": "ied", "id": 20273, "dist": 50, "sources": IED_TEXTURES, "build": build_ied},
    {"name": "fireworks", "id": 20274, "dist": 60, "sources": FIREWORKS_TEXTURES, "build": build_fireworks},
    {"name": "emp", "id": 20275, "dist": 60, "sources": EMP_TEXTURES, "build": build_emp},
    {"name": "storage_unit", "id": 20276, "dist": 40, "sources": STORAGE_TEXTURES, "build": build_storage_unit},
    {"name": "io_unit", "id": 20277, "dist": 40, "sources": IO_TEXTURES, "build": build_io_unit},
    {"name": "flux_cap", "id": 20278, "dist": 50, "sources": FLUX_TEXTURES, "build": build_flux_cap},
    {"name": "hack_device", "id": 20279, "dist": 50, "sources": HACK_TEXTURES, "build": build_hack_device},
    {"name": "advanced_keypad", "id": 20280, "dist": 40, "sources": ADV_KEYPAD_TEXTURES, "build": build_advanced_keypad},
    {"name": "lockpick", "id": 20281, "dist": 40, "sources": LOCKPICK_TEXTURES, "build": build_lockpick},
    {"name": "clothes", "id": 20282, "dist": 50, "sources": CLOTHES_TEXTURES, "build": build_clothes},
    {"name": "pills", "id": 20283, "dist": 30, "sources": PILL_TEXTURES, "build": build_pills},
    {"name": "medkit", "id": 20296, "dist": 40, "sources": MEDKIT_TEXTURES, "build": build_medkit},
    {"name": "doctor_bag", "id": 20297, "dist": 50, "sources": DOCBAG_TEXTURES, "build": build_doctor_bag},
    {"name": "bandage", "id": 20298, "dist": 30, "sources": BANDAGE_TEXTURES[:1], "build": build_bandage},
    {"name": "dirty_bandage", "id": 20299, "dist": 30, "sources": BANDAGE_TEXTURES, "build": build_dirty_bandage},
    {"name": "manual_lockpick_kit", "id": 20326, "dist": 30, "sources": MANUAL_KIT_TEXTURES, "build": build_manual_lockpick_kit},
    {"name": "fusebox", "id": 20327, "dist": 50, "sources": FUSEBOX_TEXTURES, "build": build_fusebox},
    {"name": "jet_pump", "id": 20328, "dist": 150, "sources": JET_PUMP_TEXTURES, "build": build_jet_pump},
    {"name": "jet_nozzle", "id": 20329, "dist": 40, "sources": JET_NOZZLE_TEXTURES, "build": build_jet_nozzle},
    {"name": "scrap_machine", "id": 20330, "dist": 100, "sources": SCRAP_TEXTURES, "build": build_scrap_machine},
    {"name": "scrap_metal", "id": 20331, "dist": 40, "source": "cs_scrapyard.txd", "textures": ["Was_scrpyd_bale_exh"], "build": build_scrap_metal},
    {"name": "refined_metal", "id": 20332, "dist": 40, "source": "hubprops2_sfse.txd", "textures": ["Alumox64b"], "build": build_refined_metal},
    {"name": "weapon_rack", "id": 20349, "dist": 100, "sources": RACK_TEXTURES, "build": build_weapon_rack, "bake": True, "wound": True},
    {"name": "flood_light", "id": 20300, "dist": 120, "sources": FLOOD_TEXTURES, "build": build_flood_light},
    {"name": "shutter_chain", "id": 20306, "dist": 80, "sources": HOIST_TEXTURES, "build": build_shutter_chain},
    {"name": "mains_box", "id": 20307, "dist": 80, "sources": MAINS_TEXTURES, "build": build_mains_box},
    {"name": "mains_lever", "id": 20308, "dist": 50, "sources": LEVER_TEXTURES, "build": build_mains_lever},
    {"name": "cord_coil", "id": 20309, "dist": 50, "sources": CORD_TEXTURES, "build": build_cord_coil},
    {"name": "dust_mask", "id": 20310, "dist": 40, "sources": DUST_MASK_TEXTURES, "build": build_dust_mask},
    {"name": "half_respirator", "id": 20311, "dist": 40, "sources": RESPIRATOR_TEXTURES, "build": build_half_respirator},
    {"name": "filter_cartridge", "id": 20312, "dist": 30, "sources": RESPIRATOR_TEXTURES[:5], "build": build_filter_cartridge},
    # the explosives' trigger variants (items <Base><TRIGGERS[kind]>, e.g. TntTimebomb)
    {"name": "tnt_timer", "id": 20284, "dist": 50, "sources": with_triggers(TNT_TEXTURES), "build": lambda ctx, k="timer", s=with_triggers(TNT_TEXTURES): build_tnt(ctx, k, s)},
    {"name": "tnt_trip", "id": 20285, "dist": 50, "sources": with_triggers(TNT_TEXTURES), "build": lambda ctx, k="trip", s=with_triggers(TNT_TEXTURES): build_tnt(ctx, k, s)},
    {"name": "tnt_prox", "id": 20286, "dist": 50, "sources": with_triggers(TNT_TEXTURES), "build": lambda ctx, k="prox", s=with_triggers(TNT_TEXTURES): build_tnt(ctx, k, s)},
    {"name": "tnt_phone", "id": 20287, "dist": 50, "sources": with_triggers(TNT_TEXTURES), "build": lambda ctx, k="phone", s=with_triggers(TNT_TEXTURES): build_tnt(ctx, k, s)},
    {"name": "ied_timer", "id": 20288, "dist": 50, "sources": with_triggers(IED_TEXTURES), "build": lambda ctx, k="timer", s=with_triggers(IED_TEXTURES): build_ied(ctx, k, s)},
    {"name": "ied_trip", "id": 20289, "dist": 50, "sources": with_triggers(IED_TEXTURES), "build": lambda ctx, k="trip", s=with_triggers(IED_TEXTURES): build_ied(ctx, k, s)},
    {"name": "ied_prox", "id": 20290, "dist": 50, "sources": with_triggers(IED_TEXTURES), "build": lambda ctx, k="prox", s=with_triggers(IED_TEXTURES): build_ied(ctx, k, s)},
    {"name": "ied_phone", "id": 20291, "dist": 50, "sources": with_triggers(IED_TEXTURES), "build": lambda ctx, k="phone", s=with_triggers(IED_TEXTURES): build_ied(ctx, k, s)},
    {"name": "emp_timer", "id": 20292, "dist": 50, "sources": with_triggers(EMP_TEXTURES), "build": lambda ctx, k="timer", s=with_triggers(EMP_TEXTURES): build_emp(ctx, k, s)},
    {"name": "emp_trip", "id": 20293, "dist": 50, "sources": with_triggers(EMP_TEXTURES), "build": lambda ctx, k="trip", s=with_triggers(EMP_TEXTURES): build_emp(ctx, k, s)},
    {"name": "emp_prox", "id": 20294, "dist": 50, "sources": with_triggers(EMP_TEXTURES), "build": lambda ctx, k="prox", s=with_triggers(EMP_TEXTURES): build_emp(ctx, k, s)},
    {"name": "emp_phone", "id": 20295, "dist": 50, "sources": with_triggers(EMP_TEXTURES), "build": lambda ctx, k="phone", s=with_triggers(EMP_TEXTURES): build_emp(ctx, k, s)},
]

# Props modelled by hand outside this tool (Blender scenes under work/): their DFF, COL and TXD are committed in
# prop_models/files as delivered, and only their manifest rows come from here. Never built or retextured by a run.
PREBUILT = [
    # the drive-in's 35 mm projector (work/drvin-projhut, scripts/build.py), on the plinth of drvin_projhut
    {"name": "film_projector", "id": 20333, "dist": 100},
]


def prop_sources(prop):
    """(source TXD, texture) per material: a row's `sources`, or its one `source` with each of its `textures`."""
    return prop.get("sources") or [(prop["source"], t) for t in prop["textures"]]


def prop_textures(prop):
    return [t for _, t in prop_sources(prop)]


def render_props() -> str:
    lines = [
        "-- Generated by tools/make_props.py; do not edit. Port model id -> a prop the port adds to the world,",
        "-- in prop_models/files/ with its own TXD and collision.",
        "return {",
    ]
    from tools.bobcat_parts import PARTS
    from tools.build_capitol_shaft import props_rows as shaft_rows
    from tools.build_prison_roof_net import props_row as prison_roof_row
    from tools.make_vending import props_rows
    from tools.make_bags import props_rows as bag_rows
    from tools.make_carry_gear import props_rows as carry_rows
    from tools.stock_wheels import props_rows as wheel_rows
    from tools.vanilla_props import COPIES
    entries = PROPS_TABLE + PREBUILT + [dict(id=p["model"], name=p["asset"], dist=80, prop_txd="bobcat_parts") for p in PARTS] + COPIES + props_rows() + wheel_rows() + bag_rows() + carry_rows() + shaft_rows()
    entries.append(prison_roof_row())
    entries.append(dict(id=20346, name="zt_shaft", dist=299))  # tools/build_zombotech.py
    # 20347, 20348: East Beach shutters' server collision ids (world/files/eb_*.col); 20349 is weapon_rack, the next prop is 20350
    def extra(p):  # a vanilla model whose physical properties it takes, IDE flags it is drawn with
        return "".join(f", {k} = {p[k]}" for k in ("parent", "ideFlags") if p.get(k) is not None)

    def txd_name(p):
        # prop_txd is the file in prop_models/files. `txd` on a vanilla copy is the GTA source, not that file.
        return p.get("prop_txd") or p["name"]

    lines += [f'    [{p["id"]}] = {{ dff = "{p["name"]}", txd = "{txd_name(p)}", dist = {p["dist"]}{extra(p)} }},' for p in entries]
    lines.append("    -- 20347, 20348 are taken: the East Beach shutters' server collision (world/files/eb_*.col, world/geom/overlay.toml)")
    return "\n".join(lines + ["}", ""])


def render_meta(out_dir: Path) -> str:
    props_lua = out_dir / "props.lua"
    text = props_lua.read_text(encoding="ascii") if props_lua.is_file() else ""
    # A row may share another row's TXD (the stock wheels share stock_wheels.txd). Collision defaults to the dff name.
    names = {"special_armour.txd"}  # standalone vanilla-model repaint loaded by client/main.lua
    for dff in re.findall(r'dff = "([^"]+)"', text):
        names.add(f"{dff}.col")
        names.add(f"{dff}.dff")
    for txd in re.findall(r'txd = "([^"]+)"', text):
        names.add(f"{txd}.txd")
    for col in re.findall(r'\bcol = "([^"]+)"', text):
        names.add(f"{col}.col")
    files = sorted(names)
    lines = [
        "<meta>",
        '    <info author="scavengesurvive-mta" type="script" name="prop_models" '
        'description="Port prop models added to the world" version="0.1.0"/>',
        '    <min_mta_version server="1.6.0" client="1.6.0-9.21695"/>',
        "    <download_priority_group>90</download_priority_group>",
        '    <include resource="lib"/>',
        '    <script src="server/main.lua" type="server"/>',
        '    <script src="client/main.lua" type="client"/>',
        '    <file src="props.lua"/>',
    ]
    lines += [f'    <file src="files/{name}"/>' for name in files]
    lines += [
        '    <export function="resolve" type="client"/>',
        '    <export function="modelDff" type="server"/>',
        '</meta>',
    ]
    return "\n".join(lines) + "\n"


def write_meta(out_dir: Path) -> None:
    (out_dir / "meta.xml").write_text(render_meta(out_dir), encoding="ascii", newline="\n")


def build_in_blender(out_dir: Path, names) -> None:
    import bmesh
    import bpy
    from mathutils import Vector

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module="DragonFF")
    for prop in PROPS_TABLE:
        if prop["name"] not in names:
            continue
        for obj in list(bpy.data.objects):
            bpy.data.objects.remove(obj)
        # a texture an earlier prop used would come back as "name.png.001", and DragonFF writes "name.png" into the DFF
        for block in (bpy.data.meshes, bpy.data.materials, bpy.data.images):
            for item in list(block):
                block.remove(item)
        name, textures = prop["name"], prop_textures(prop)
        scene = bpy.context.scene
        model = bpy.data.collections.new(name)
        scene.collection.children.link(model)

        mesh = bpy.data.meshes.new(name)
        bm = bmesh.new()
        uv = bm.loops.layers.uv.new("UVMap")
        day = bm.loops.layers.color.new("Day")
        night = bm.loops.layers.color.new("Night")

        def paint(face, uvs, day_col, night_col, material):
            face.material_index = material
            for loop, (u, v) in zip(face.loops, uvs):
                loop[uv].uv = (u, v)
                loop[day] = day_col
                loop[night] = night_col

        def quad(verts, material, col, rect=None):
            face = bm.faces.new(verts)
            c = col if col else (0.9, 0.9, 0.9, 1.0)
            u0, v0, u1, v1 = rect or (0, 0, 1, 1)
            uvs = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)][: len(verts)]
            if len(verts) > 4:
                uvs = [(0.5 + 0.5 * math.cos(2 * math.pi * i / len(verts)), 0.5 + 0.5 * math.sin(2 * math.pi * i / len(verts))) for i in range(len(verts))]
            paint(face, uvs, c, (c[0] * 0.3, c[1] * 0.3, c[2] * 0.32, 1.0), material)

        def box(centre, size, material, col, rect=None):
            """An axis-aligned box; `rect` (u0, v0, u1, v1) maps every face to that part of the texture."""
            cx, cy, cz = centre
            hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2
            v = [bm.verts.new((cx + sx * hx, cy + sy * hy, cz + sz * hz)) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
            for a, b, c, d in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)):
                quad([v[a], v[b], v[c], v[d]], material, col, rect)

        def tube(start, end, radius, segs, material, col, extend=True):
            """A closed cylinder; `extend` runs each end on by half the radius so joined tubes leave no gap."""
            a, b = Vector(start), Vector(end)
            axis = b - a
            axis.normalize()
            if extend:
                a, b = a - axis * radius * 0.5, b + axis * radius * 0.5
            helper = Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))
            u = axis.cross(helper)
            u.normalize()
            w = axis.cross(u)
            rings = []
            for end_point in (a, b):
                ring = []
                for i in range(segs):
                    t = 2 * math.pi * i / segs
                    ring.append(bm.verts.new(end_point + (u * math.cos(t) + w * math.sin(t)) * radius))
                rings.append(ring)
            for i in range(segs):
                j = (i + 1) % segs
                quad([rings[0][i], rings[0][j], rings[1][j], rings[1][i]], material, col)
            for ring in rings:
                quad(list(ring), material, col)

        def graft(path, mesh_name, keep, material, place=None):
            """Copies the faces `keep(texture, centre)` picks out of a vanilla DFF into the prop, centred on x and y with
            its lowest point at z 0, then moved by `place(co) -> (x, y, z)` if given, painted like the other props;
            `material` is the prop's material index, or a {texture: index} map. Returns the bounds (lo, hi) before
            `place`."""
            bpy.ops.import_scene.dff(filepath=path, read_mat_split=True, remove_doubles=False, load_images=False)
            src = bpy.data.objects[mesh_name].data

            def texture_of(index):
                mat = src.materials[index]
                nodes = [n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE"] if mat and mat.node_tree else []
                return ((nodes[0].image.name if nodes[0].image else nodes[0].label or nodes[0].name) if nodes else "").split(".")[0]

            polys = [p for p in src.polygons if keep(texture_of(p.material_index), p.center)]
            used = sorted({v for p in polys for v in p.vertices})
            co = [src.vertices[v].co for v in used]
            lo = Vector((min(c.x for c in co), min(c.y for c in co), min(c.z for c in co)))
            hi = Vector((max(c.x for c in co), max(c.y for c in co), max(c.z for c in co)))
            shift = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
            move = place or (lambda co: co)
            verts = {v: bm.verts.new(move(src.vertices[v].co - shift)) for v in used}
            uv_layer = src.uv_layers[0].data
            for poly in polys:
                face = bm.faces.new([verts[v] for v in poly.vertices])
                uvs = [tuple(uv_layer[i].uv) for i in poly.loop_indices]
                index = material[texture_of(poly.material_index).lower()] if isinstance(material, dict) else material
                paint(face, uvs, (0.9, 0.9, 0.9, 1.0), (0.27, 0.27, 0.29, 1.0), index)
                grafted.add(face)
            for obj in list(bpy.data.objects):
                bpy.data.objects.remove(obj)
            return (lo - shift, hi - shift)

        grafted = set()  # vanilla faces keep their own winding
        ctx = {"bm": bm, "paint": paint, "box": box, "tube": tube, "graft": graft}
        boxes = prop["build"](ctx)
        # `wound`: the builder winds every face outwards itself; recalc guesses wrong on faces that share no vertices
        if name != "ls_hatch" and not prop.get("wound"):
            bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if f not in grafted])
        bm.normal_update()
        bm.to_mesh(mesh)
        bm.free()

        for texture in textures:
            image = bpy.data.images.new(texture + ".png", 8, 8)  # DragonFF writes the name; the pixels are the TXD's
            material = bpy.data.materials.new(texture)
            material.use_nodes = True
            bsdf = next(n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            node = material.node_tree.nodes.new("ShaderNodeTexImage")
            node.image = image
            if prop.get("bake"):  # vanilla materials are white, the colour is the texture's
                bsdf.inputs["Base Color"].default_value = (1.0, 1.0, 1.0, 1.0)
            material.node_tree.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
            mesh.materials.append(material)

        obj = bpy.data.objects.new(name, mesh)
        obj.dff.type = "OBJ"
        obj.dff.day_cols = True
        obj.dff.night_cols = True
        model.objects.link(obj)
        if prop.get("bake"):  # vanilla-like day and night light instead of the build function's colours
            sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
            from tools.sa_prelight import bake

            bpy.context.view_layer.update()
            bake([obj], interior=True)

        for i, (centre, half) in enumerate(boxes):
            col = bpy.data.objects.new(f"{name}_col" if i == 0 else f"{name}_col{i}", None)
            col.empty_display_type = "CUBE"
            col.location = centre
            col.scale = half
            col.dff.type = "COL"
            model.objects.link(col)

        dff_path, col_path = out_dir / f"{name}.dff", out_dir / f"{name}.col"
        bpy.ops.export_dff.scene(filepath=str(dff_path), export_coll=False, only_selected=False, export_version="0x36003")
        bpy.ops.export_col.scene(filepath=str(col_path), export_version="3", only_selected=False)
        print(f"make_props: wrote {dff_path.name} and {col_path.name}")
        bpy.data.collections.remove(model)


def main(argv=None) -> int:
    import argparse
    import subprocess

    from tools.dff_facing import holes
    from tools.extract_ped_models import find_blender
    from tools.extract_samp_models import detect_gta, merge_txd, read_img_entry, read_img_index, trim_txd
    from tools.stock_wheels import GTA_DIRS

    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("names", nargs="*", help="props to build (default: all)")
    ap.add_argument("--gta", type=Path, help="GTA:SA folder (default: registry, then GTA_SA and local install paths)")
    ap.add_argument("--blender", help="blender.exe (default: BLENDER or the newest install)")
    args = ap.parse_args(argv)
    gta = args.gta or detect_gta()
    if not gta:
        gta = next((Path(p) for p in GTA_DIRS if p and (Path(p) / "models" / "gta3.img").is_file()), None)
    img = gta / "models" / "gta3.img" if gta else None
    if not img or not img.is_file():
        print("make_props: no GTA:SA models/gta3.img (pass --gta)", file=sys.stderr)
        return 2
    blender = find_blender(args.blender)
    if not blender:
        print("make_props: no Blender found (pass --blender)", file=sys.stderr)
        return 2
    names = args.names or [p["name"] for p in PROPS_TABLE]
    # a source TXD from gta3.img, else gta_int.img (interior props: the motel's door numbers)
    archives = [(p, read_img_index(p)) for p in (img, gta / "models" / "gta_int.img") if p.is_file()]

    def source_txd(source):
        return next(read_img_entry(p, index[source]) for p, index in archives if source in index)

    for prop in PROPS_TABLE:
        if prop["name"] in names:
            parts = {}
            for source, texture in prop_sources(prop):
                parts.setdefault(source, set()).add(texture.lower())
            txds = [trim_txd(source_txd(source), keep) for source, keep in parts.items()]
            (FILES / f"{prop['name']}.txd").write_bytes(txds[0] if len(txds) == 1 else merge_txd(txds))
    PROPS.write_text(render_props(), encoding="ascii", newline="\n")
    write_meta(PROP_MODELS)
    cmd = [str(blender), "-b", "--python", __file__, "--", str(FILES)] + names
    res = subprocess.run(cmd, capture_output=True, text=True)
    out = res.stdout + res.stderr
    print("\n".join(line for line in out.splitlines() if "make_props" in line or "Error" in line))
    if res.returncode or not all((FILES / f"{n}.dff").is_file() for n in names):
        return 1
    return 1 if holes([FILES / f"{n}.dff" for n in names], "make_props") else 0


if __name__ == "__main__":
    if "bpy" in sys.modules or "--" in sys.argv:
        rest = sys.argv[sys.argv.index("--") + 1 :]
        build_in_blender(Path(rest[0]), set(rest[1:]))
    else:
        sys.exit(main())
