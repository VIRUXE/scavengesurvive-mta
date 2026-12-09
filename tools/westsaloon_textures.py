"""Weather the Las Brujas saloon using the dictionary extracted by prep_westsaloon.

    python -m tools.westsaloon_textures

Pass --gta DIR to select another GTA:SA installation. The base layout comes
from build/vanilla and all material donors come from the game's IMG archives.
Both are decoded by gta-scout. Set GTA_SCOUT to use another checkout.
"""
from __future__ import annotations

import argparse
import hashlib
import struct
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

from tools.extract_samp_models import merge_txd, read_img_entry, read_img_index, trim_txd, txd_natives
from tools.make_vending import write_txd
from tools.wheel_hd import native_dxt1

TOOLS = Path(__file__).resolve().parent
BUILD = TOOLS / "trailer_shells" / "build"
MODEL = "des_westsaloon_01"
SOURCE = BUILD / "vanilla" / f"{MODEL}.txd"
OUTPUT = TOOLS.parent / "resources/[scavengesurvive]/house_shell/files" / SOURCE.name
PREVIEWS = BUILD / "renders" / MODEL / "textures"
ORIGINALS = BUILD / "westsaloon_vanilla_png"
DONORS = {
    "gta3.img": {
        "sw_farm1": {"sw_barndoor1", "sw_barnwood1"},
        "cxref_desert": {"sw_barnfence01"},
        "cw_junkbuildcs_t": {"was_scrpyd_rustmetal"},
        "des_nstuff": {"des_adobewall2"},
        "silicon2_sfse": {"ws_badplaster"},
    },
    "gta_int.img": {"sweetsmain": {"ab_flakeywall"}},
}
JOINERY = ("des_ntwnwin3", "des_ntwndoor2", "des_ntwnwin6", "des_adobedoor1", "des_adobedoor3")
TILES = ("des_adobewall3", "des_woodslats2", "des_ghotwood1", "ab_wood1", "des_shingles",
         "des_oldtinroof", "des_greyslats", "des_cornices", "ws_oldpainted", "cratetop128")
ORDER = JOINERY + TILES
LANCZOS = Image.Resampling.LANCZOS


def decode(dictionary, folder):
    subprocess.run(["node", str(TOOLS / "trailer_shells/txd_png.mjs"), str(dictionary), str(folder)], check=True)


def game_sources(gta):
    parts = []
    folder = BUILD / "westsaloon_scout" / "donors"
    folder.mkdir(parents=True, exist_ok=True)
    for archive, dictionaries in DONORS.items():
        path = gta / "models" / archive
        index = read_img_index(path)
        for dictionary, wanted in dictionaries.items():
            source = read_img_entry(path, index[dictionary + ".txd"])
            part = trim_txd(source, wanted)
            found = {n[32:64].split(b"\0")[0].decode("ascii").lower() for n in txd_natives(part)[2]}
            if found != wanted:
                raise ValueError(f"{path}/{dictionary}: missing {wanted-found}")
            parts.append(part)
    selected = folder / "selected.txd"
    merged = merge_txd(parts)
    selected.write_bytes(merged)
    decode(selected, folder)
    result = {}
    for native in txd_natives(merged)[2]:
        name = native[32:64].split(b"\0")[0].decode("ascii").lower()
        with Image.open(folder / f"{name}.png") as im:
            result[name] = im.convert("RGB")
    # Isolate wood faces. The door latch and the fence's dark endposts would
    # otherwise stamp their silhouettes into every plank and every muntin.
    result["sw_barndoor1"] = result["sw_barndoor1"].crop((142, 33, 234, 242))
    result["sw_barnfence01"] = result["sw_barnfence01"].crop((18, 7, 239, 124))
    return result


def ramp(a, low, high):
    t = np.clip((a - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, weight):
    return a + (b - a) * np.asarray(weight)[..., None]


def rgb(values):
    return Image.fromarray(np.clip(values, 0, 255).round().astype("uint8"))


def field(rng, size, cells):
    """Bicubic value noise. The two guard cells on each side wrap the lattice."""
    w, h = size
    nx, ny = cells
    grid = rng.standard_normal((ny, nx)).astype("float32")
    padded = Image.fromarray(np.pad(grid, 2, mode="wrap"))
    return np.asarray(padded.resize((w, h), Image.Resampling.BICUBIC, box=(2, 2, nx + 2, ny + 2)))


def periodic_base(image, horizontal_only):
    """Ease only the stock texture's edge mismatch, retaining its UV phase."""
    a = np.asarray(image, dtype="float32").copy()
    for axis in ([1] if horizontal_only else [0, 1]):
        lines = a.swapaxes(0, axis)
        span = max(3, len(lines) // 24)
        weight = (1 - ramp(np.arange(span), 0, span))[:, None, None]
        correction = (lines[-1] - lines[0]) * 0.5
        lines[:span] += weight * correction
        lines[-span:] -= weight[::-1] * correction
    return a


def sample(donor, size, rng, turn=False, flatten=0):
    """Wrap the donor at near-native texel scale, with a different UV phase per use."""
    if turn:
        donor = donor.transpose(Image.Transpose.ROTATE_90)
    w, h = size
    nx = max(1, round(w / (donor.width * 2.4)))
    ny = max(1, round(h / (donor.height * 2.4)))
    pixels = periodic_base(donor, horizontal_only=False)
    if flatten:
        # Remove broad shading baked into the donor before it can make a
        # checkerboard on the wall. Keep its grain, pits and paint fractures.
        radius = min(donor.size) / 14
        pad = int(3*radius) + 1
        wrapped = rgb(np.pad(pixels, ((pad, pad), (pad, pad), (0, 0)), mode="wrap"))
        slow = np.asarray(wrapped.filter(ImageFilter.GaussianBlur(radius)), dtype="float32")[pad:-pad, pad:-pad]
        pixels -= flatten * (slow-slow.mean(axis=(0, 1)))
    tile = rgb(pixels).resize((round(w/nx), round(h/ny)), LANCZOS)
    mosaic = np.tile(np.asarray(tile, dtype="float32"), (ny, nx, 1))
    pixels = np.asarray(rgb(mosaic).resize(size, LANCZOS), dtype="float32")
    return np.roll(pixels, (rng.integers(h), rng.integers(w)), axis=(0, 1))


def timber(sources, size, rng, vertical, frame=False):
    w, h = size
    if frame:
        donor = sources["sw_barndoor1"]
        turn = not vertical
    else:
        donor = sources["sw_barnfence01"]
        turn = vertical
    grain = sample(donor, size, rng, turn, flatten=0.93).mean(axis=2)
    whitewash = sample(sources["sw_barnwood1"], size, rng, turn=not vertical).mean(axis=2)
    # Cracks break through the old whitewash. Keep the surviving paint as
    # scattered islands, with their boundaries taken from the donor.
    islands = field(rng, size, (max(5, w//32), max(5, h//42)))
    chips = ramp(whitewash + islands*15, 206, 221)
    splits = 1-ramp(whitewash, 147, 192)
    cells = (w // 3, max(6, h // 45)) if vertical else (max(6, w // 45), h // 3)
    fibres = field(rng, size, cells)
    checks = (1-ramp(fibres, -1.8, -0.85)) * ramp(islands, -0.45, 0.9)
    relief = np.clip(grain - np.median(grain), -43, 38) * 0.75 + 5*fibres - 12*splits - 18*checks
    return relief, chips


def nail_heads(base, size, rng):
    # Locate the existing vertical board joints. Set two small irregular rows
    # of iron heads into board faces, avoiding a new regular dot pattern.
    w, h = size
    profile = base.mean(axis=(0, 2))
    delta = (np.roll(profile, 8) + np.roll(profile, -8)) / 2 - profile
    joints = []
    for x in np.argsort(delta)[::-1]:
        if delta[x] < 5 or len(joints) == 10:
            break
        if all(min(abs(x - j), w - abs(x - j)) > w * 0.044 for j in joints):
            joints.append(x)
    mask = Image.new("L", size, 128)
    draw = ImageDraw.Draw(mask)
    for joint in joints:
        for course in (0.28, 0.76):
            x = int((joint + rng.uniform(0.012, 0.029) * w) % w)
            y = int((course + rng.uniform(-0.035, 0.035)) * h)
            draw.ellipse((x-2, y-2, x+2, y+3), fill=104)
            draw.ellipse((x-1, y-1, x+1, y+1), fill=91)
            draw.point((x, y+2), fill=137)
    return np.asarray(mask, dtype="float32") - 128


def floorboards(base, size, fence, rng):
    # Horizontal faces in the trimmed desert fence, avoiding the plank joints.
    w, h = size
    faces = ((2, 27), (38, 58), (61, 76), (83, 107))
    joints = (23, 47, 64, 77, 100, 124, 128+23)
    detail = np.empty((h, w), dtype="float32")
    for start, end in zip(joints, joints[1:]):
        lo, hi = (int(j*h/128) for j in (start, end))
        top, bottom = faces[rng.integers(len(faces))]
        board = fence.crop((0, top, fence.width, bottom))
        board = rgb(periodic_base(board, horizontal_only=True)).resize((w, hi-lo), LANCZOS).convert("L")
        fibres = np.asarray(board, dtype="float32")
        slow = np.asarray(board.filter(ImageFilter.GaussianBlur(9)), dtype="float32")
        fibres = fibres - 0.85 * slow - 0.15 * np.median(fibres)
        fibres = np.roll(fibres, rng.integers(w), axis=1)
        fibres[0] -= 18
        fibres[1] -= 8
        detail[np.arange(lo, hi) % h] = fibres
    soft = np.asarray(rgb(base).filter(ImageFilter.GaussianBlur(2.8)), dtype="float32")
    return soft + (base-soft)*0.34 + np.clip(detail, -45, 43)[..., None]*0.94


def boards(name, base, size, sources, rng):
    vertical = name in ("des_woodslats2", "des_shingles")
    grain, flake = timber(sources, size, rng, vertical)
    weather = field(rng, size, (13, 9))
    if name == "des_greyslats":
        # The 16 clapboards were painted separately. Stop long paint chips
        # at the laps so their outlines do not continue across several boards.
        for course in np.array_split(flake, 16):
            course[:] = np.roll(course, rng.integers(size[0]), axis=1)
    # grain intensity, exposed fibres, colour of the worn surface
    treatments = {
        "des_woodslats2": (1.05, 0.20, (123, 109, 91)),
        "des_ghotwood1": (0.95, 0.32, (128, 113, 88)),
        "ab_wood1": (1.15, 0.22, (118, 97, 76)),
        "des_shingles": (1.05, 0.18, (135, 119, 95)),
        "des_greyslats": (0.85, 0.52, (131, 110, 84)),
        "des_cornices": (0.50, 0.46, (147, 127, 101)),
        "cratetop128": (1.05, 0.58, (129, 109, 83)),
    }
    strength, wear, colour = treatments[name]
    if name == "ab_wood1":
        base = floorboards(base, size, sources["sw_barnfence01"], rng)
    wood = np.asarray(colour) + grain[..., None] * 1.8
    # Keep fine grain out of the deep joints and carved recesses.
    light = ramp(base.mean(axis=2), 24, 108)
    base = mix(base, wood, wear * flake * (0.22 + 0.78 * light))
    relief = grain * strength * (0.40 + 0.60 * light) + 3.5 * weather
    if name == "des_woodslats2":
        relief += nail_heads(base, size, rng)
    return base + relief[..., None]


def masonry_or_tin(name, base, size, sources, rng):
    donor = {"des_adobewall3": "ws_badplaster", "des_oldtinroof": "was_scrpyd_rustmetal",
             "ws_oldpainted": "ab_flakeywall"}[name]
    surface = sample(sources[donor], size, rng, flatten=0.88)
    luminance = surface.mean(axis=2)
    pits = np.clip(luminance - np.median(luminance), -42, 35) * 0.65
    runoff = field(rng, size, (59, 7))
    erosion = field(rng, size, (14, 17))
    if name == "des_oldtinroof":
        # Oxide collects in the old corrugations. Leave the torn overlaps dark.
        oxide = ramp(surface[..., 0] - surface[..., 2] + erosion*15, 38, 116)
        iron = np.array((112, 77, 59)) + pits[..., None]
        base = mix(base, iron, oxide * 0.49 * ramp(base.mean(axis=2), 22, 110))
        # Dust caught under the staggered lips takes the blue-black edge off
        # the otherwise conspicuous repeating shadows in the original atlas.
        shadow = 1-ramp(base.mean(axis=2), 28, 78)
        dust = np.array((93, 81, 73)) + (pits*0.67 + runoff*2)[..., None]
        base = mix(base, dust, shadow * (0.44 + 0.16 * np.tanh(erosion)))
        return base + (pits * 0.90 + runoff * 4)[..., None]
    if name == "ws_oldpainted":
        chips = ramp(surface[..., 0] - surface[..., 1] + erosion*7, 4, 32)
        base = mix(base, np.array((126, 116, 101)) + pits[..., None], chips * 0.46)
        return base + (pits * 1.1 + runoff * 2.5)[..., None]
    # Broken, sinuous hairlines follow contours in the eroded adobe skin.
    earth = sample(sources["des_adobewall2"], size, rng).mean(axis=2)
    pits += (earth - np.median(earth)) * 0.40
    fracture = abs(erosion + field(rng, size, (57, 62)) * 0.12)
    cracks = (1 - ramp(fracture, 0.015, 0.073)) * ramp(runoff + pits * 0.08, 0, 1.2)
    return base + (pits * 1.45 + 3.5 * runoff - 24 * cracks)[..., None]


def rectangle(u, v, bounds, feather):
    """Soft inside mask, with bounds in top-origin image coordinates."""
    left, top, right, bottom = bounds
    edge = np.minimum(np.minimum(u - left, right - u), np.minimum(v - top, bottom - v))
    return ramp(edge, -feather, feather)


# UVs on the right leaf, from jamb to meeting edge. Keeping these fractional
# cut lines avoids painting over the narrow mullions between adjacent holes.
DOOR_ROWS = ((0.240, 0.363), (0.370, 0.497), (0.504, 0.631), (0.638, 0.766))
TRANSOM = ((0.826, 0.934),)
DOOR_LIGHTS = (((0.270, 0.566), DOOR_ROWS), ((0.590, 0.891), DOOR_ROWS),
               ((0.223, 0.598), TRANSOM), ((0.625, 0.960), TRANSOM))
SASH_GLASS = (0.148, 1-0.953, 0.922, 1-0.043)


def door_glass(u, v):
    mask = np.zeros((v.shape[0], u.shape[1]), dtype="float32")
    for (a, b), rows in DOOR_LIGHTS:
        for low, high in rows:
            bounds = (1-b*0.5, 1-high, 1-a*0.5, 1-low)
            mask = np.maximum(mask, rectangle(u, v, bounds, 0.0007))
    return mask


def joinery(name, base, size, sources, rng):
    w, h = size
    u = (np.arange(w, dtype="float32")[None, :] + 0.5) / w
    v = (np.arange(h, dtype="float32")[:, None] + 0.5) / h
    light = base.mean(axis=2)
    sash = name == "des_ntwnwin3"
    door = name == "des_ntwndoor2"
    bounds = {
        "des_ntwnwin3": SASH_GLASS,
        "des_ntwnwin6": (0.19, 0.08, 0.86, 0.90),
        "des_ntwndoor2": (0.55, 0.234, 0.865, 0.76),
        "des_adobedoor1": (0.15, 0.08, 0.81, 0.60),
        "des_adobedoor3": (0.54, 0.04, 0.97, 0.95),
    }[name]
    left, top, right, bottom = bounds
    interior = rectangle(u, v, bounds, 0.0015)
    vertical, vchip = timber(sources, size, rng, True, frame=True)
    across, hchip = timber(sources, size, rng, False, frame=True)
    grain_along_rail = np.maximum(1-ramp(v, top, top+0.008), ramp(v, bottom-0.008, bottom))
    if door:
        interior = door_glass(u, v)
        for _, high in DOOR_ROWS[:-1]:
            grain_along_rail = np.maximum(grain_along_rail, 1-ramp(abs(v-(1-high-0.003)), 0.003, 0.008))
    rail = grain_along_rail * ramp(u, left-0.06, left) * (1-ramp(u, right, right+0.06))
    grain = vertical * (1-rail) + across * rail
    chips = vchip * (1-rail) + hchip * rail
    frame = 1-interior
    if sash:
        frame = np.maximum(frame, ramp(light, 108, 160))
    elif name == "des_adobedoor3":
        frame.fill(1)
    dirt = field(rng, size, (17, 13))
    streak = field(rng, size, (w // 7, 9))
    dx = np.minimum(abs(u-left), abs(u-right))
    dy = np.minimum(abs(v-top), abs(v-bottom))
    corner = np.exp(-dx*22 - dy*32)
    grime = np.clip(np.exp(-np.minimum(dx, dy)*85)*0.38 + corner*0.90, 0, 1)
    if sash:
        # Use the stock brightness only for the relief of the moulding. Most
        # of the casing is bare silver-grey wood, including the entire UV cut.
        shade = np.clip((light-181)*0.30, -51, 15)
        joint = 29*grime + 12*ramp(v, 0.918, 0.978)
        wood = (86, 83, 78) + (grain*0.94 + shade + dirt*4 - joint)[..., None]
        paint = (142, 137, 125) + (grain*0.3 + shade - joint)[..., None]
        flakes = chips * ramp(dirt + streak*0.30, -0.35, 0.85)
        finish = mix(wood, paint, flakes)
    elif door:
        # Keep the rebates and the sunk lower panels shaded in the places
        # painted by the vanilla artist, including the central meeting line.
        shade = np.clip((light-60)*1.12, -38, 22)
        wood = (76, 70, 62) + (shade + grain*0.74 + dirt*2 - grime*16)[..., None]
        paint = (110, 105, 94) + (shade + grain*0.24)[..., None]
        finish = mix(wood, paint, chips*ramp(dirt, -0.5, 1.0)*0.73)
    else:
        wood = (111, 102, 87) + grain[..., None]
        finish = mix(base, wood, chips*0.42)
        finish += (grain*0.67 + dirt*3.8 - grime*23 + streak*2)[..., None]
    result = mix(base, finish, frame)
    if sash:
        # The 3D bars stretch this left stile swatch. Let the quiet fibres run
        # continuously into the rest of the stile, with wear at both joints.
        ends = ramp(np.maximum(0.395-v, v-0.705), 0, 0.19)
        swatch = (1-ramp(u, 0.104, 0.14)) * (1-ends) * ramp(u, 0, 0.016)
        bare = (83, 80, 75) + np.clip(vertical*0.27 + streak*0.85, -9, 8)[..., None]
        result = mix(result, bare, swatch)
    if door:
        # One continuous dark rail right across each leaf. Its ends disappear
        # into the stiles, while the whole UV strip falls on the plain face.
        swatch = rectangle(u, v, (0.553, 0.768, 0.900, 0.829), 0.009)
        bare = (63, 58, 51) + np.clip(across*0.22, -6, 6)[..., None]
        result = mix(result, bare, swatch)
        # The right half is the UV island sampled by the actual leaf.
        result[:, :w//2] = result[:, w//2:][:, ::-1]
    return result


def weather(name, original, sources):
    size = tuple(s * 4 for s in original.size)
    rng = np.random.default_rng(int.from_bytes(hashlib.sha256(name.encode()).digest()[:4], "little"))
    enlarged = original.convert("RGB").resize(size, LANCZOS)
    enlarged = enlarged.filter(ImageFilter.UnsharpMask(radius=1.8, percent=65, threshold=3))
    if name in JOINERY:
        return rgb(joinery(name, np.asarray(enlarged, dtype="float32"), size, sources, rng))
    base = periodic_base(enlarged, horizontal_only=name == "des_cornices")
    # Large stains read as a grid at street distances. Attenuate only their
    # low frequencies, with a wrapped blur to avoid a line at the tile edge.
    attenuation = {"ab_wood1": 0.78, "des_ghotwood1": 0.36, "des_woodslats2": 0.34,
                   "des_adobewall3": 0.48, "cratetop128": 0.43, "ws_oldpainted": 0.40}
    if name in attenuation:
        radius = size[0] // 23
        pad = radius * 3
        wrapped = rgb(np.pad(base, ((pad, pad), (pad, pad), (0, 0)), mode="wrap"))
        blurred = np.asarray(wrapped.filter(ImageFilter.GaussianBlur(radius)), dtype="float32")
        broad = blurred[pad:-pad, pad:-pad]
        base -= (broad - broad.mean(axis=(0, 1))) * attenuation[name]
    if name in ("des_adobewall3", "ws_oldpainted", "des_oldtinroof"):
        return rgb(masonry_or_tin(name, base, size, sources, rng))
    return rgb(boards(name, base, size, sources, rng))


def glazing_preview(pairs, font):
    # A flat UV proof isolates the wood the player sees after the holes are
    # cut. Display the lining strips alongside it at a stretched aspect.
    sheet = Image.new("RGB", (2*292, 628), "#262521")
    draw = ImageDraw.Draw(sheet)
    for i, (name, bounds) in enumerate((("des_ntwnwin3", (0.02, 0.40, 0.10, 0.70)),
                                         ("des_ntwndoor2", (0.65, 0.78, 0.85, 0.81)))):
        im = pairs[name][1]
        w, h = im.size
        u = (np.arange(w)[None, :] + 0.5)/w
        v = (np.arange(h)[:, None] + 0.5)/h
        if i == 0:
            holes = rectangle(u, v, SASH_GLASS, 0.0005)
        else:
            holes = door_glass(np.maximum(u, 1-u), v)
        face = rgb(mix(np.asarray(im, dtype="float32"), np.array((35, 34, 31)), holes))
        patch = im.crop(tuple(round(value*scale) for value, scale in zip(bounds, (w, h, w, h))))
        if i == 0:
            # Front elevation of one 1.22 x 2.16 m ground-floor sash. Each
            # face uses the whole swatch, as in the shell's frame_skin.
            l, t, r, b = (round(value*scale) for value, scale in zip(SASH_GLASS, (w, h, w, h)))
            for f, thickness in ((0, 0.045), (0.25, 0.025), (0.5, 0.05), (0.75, 0.025), (1, 0.045)):
                height = round(thickness*h/2.16)
                y = int(np.clip(round(t+f*(b-t)-height/2), t, b-height))
                face.paste(patch.resize((r-l, height), LANCZOS), (l, y))
            for f, thickness in ((0, 0.045), (1/3, 0.03), (2/3, 0.03), (1, 0.045)):
                width = round(thickness*w/1.22)
                x0 = int(np.clip(round(l+f*(r-l)-width/2), l, r-width))
                face.paste(patch.resize((width, b-t), LANCZOS), (x0, t))
        x = 292*i + 18
        draw.text((x, 10), name, font=font)
        sheet.paste(face.resize((252, 504), LANCZOS), (x, 38))
        draw.text((x, 551), ("3D window bar" if i == 0 else "Door pane lining"), font=font)
        sheet.paste(patch.resize((252, 29), LANCZOS), (x, 580))
    sheet.save(PREVIEWS / "glazing_woodwork.png")


def previews(pairs):
    font = ImageFont.load_default(size=17)
    glazing_preview(pairs, font)
    sheet = Image.new("RGB", (1232, 5*326), "#262521")
    overview = Image.new("RGB", (5*296, 2*325), "#262521")
    draw = ImageDraw.Draw(sheet)
    for i, name in enumerate(ORDER):
        before, after = pairs[name]
        x, y = (i % 3)*410, (i // 3)*326
        draw.text((x+9, y+5), name, fill="#eee9da", font=font)
        for j, (label, im) in enumerate((("Vanilla", before), ("Weathered", after))):
            thumb = ImageOps.contain(im, (194, 254), method=LANCZOS)
            left = x+6 + j*202
            sheet.paste(thumb, (left+(194-thumb.width)//2, y+32+(254-thumb.height)//2))
            draw.text((left+4, y+294), f"{label}  {im.width} x {im.height}", fill="#c5bfad", font=font)
        if name in TILES:
            tile = after.resize((384, 384), LANCZOS)
            tiled = Image.new("RGB", (3*tile.width, 3*tile.height))
            for row in range(3):
                for col in range(3):
                    tiled.paste(tile, (col*tile.width, row*tile.height))
            tiled.save(PREVIEWS / f"{name}_3x3.png")
            k = TILES.index(name)
            px, py = (k % 5)*296, (k // 5)*325
            overview.paste(tiled.resize((292, 292), LANCZOS), (px, py))
            ImageDraw.Draw(overview).text((px+5, py+297), name, fill="#eee9da", font=font)
    sheet.save(PREVIEWS / "before_after.png")
    overview.save(PREVIEWS / "tiled_overview.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--gta", type=Path, default=Path("D:/Games/gtasa"))
    args = parser.parse_args()
    natives = txd_natives(SOURCE.read_bytes())[2]
    names = [n[32:64].split(b"\0", 1)[0].decode("ascii") for n in natives]
    if set(ORDER) - set(names):
        raise ValueError(f"Missing vanilla textures: {set(ORDER) - set(names)}")
    decode(SOURCE, ORIGINALS)
    sources = game_sources(args.gta)
    dest = BUILD / "tex"
    dest.mkdir(parents=True, exist_ok=True)
    PREVIEWS.mkdir(parents=True, exist_ok=True)
    pairs = {}
    for i, name in enumerate(names):
        with Image.open(ORIGINALS / f"{name}.png") as original:
            if name in ORDER:
                if original.getchannel("A").getextrema() != (255, 255):
                    raise ValueError(f"Expected opaque vanilla {name}")
                image = weather(name, original, sources)
                native = native_dxt1(name, image)
                natives[i] = native
                # Publish the actual BC1 top mip, including compression, to
                # Blender and the review sheets. Both see the in-game pixels.
                length = struct.unpack_from("<I", native, 112)[0]
                image = Image.frombytes("RGBA", image.size, native[116:116+length], "bcn", 1).convert("RGB")
                pairs[name] = original.convert("RGB"), image
            else:
                image = original.copy()
            image.save(dest / f"{name}.png")
    write_txd(OUTPUT, natives)
    previews(pairs)
    print(f"{OUTPUT.name}: {len(natives)} textures, {OUTPUT.stat().st_size:,} bytes")


if __name__ == "__main__":
    main()
