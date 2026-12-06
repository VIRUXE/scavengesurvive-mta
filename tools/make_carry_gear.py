"""Small Bag and handheld walkie-talkie for prop_models.

    python -m tools.make_carry_gear
    python -m tools.make_carry_gear --preview DIR

The Small Bag replaces the look of GTA model 363 (satchel), and the walkie replaces model 2966
(mobile1993b). Both keep that model's origin and axis, and the bag's body keeps 363's body box
(the whip above it is not part of the size). Ids are 20334 and 20335.

Both textures are painted here; nothing is copied out of a game TXD. The walkie's 512 atlas holds a front, back,
side, top and bottom view of the radio at fixed scales, and each face takes its UVs by projecting onto the view its
normal points at (cylinder sides unwrap into strips), so a redrawn atlas has to keep that layout: every run writes
walkie_talkie_uv_guide.png (regions and UV edges over the atlas) next to the painted walkie_talkie.png in the work
folder.
"""
from __future__ import annotations

import math
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FILES = ROOT / "resources" / "[scavengesurvive]" / "prop_models" / "files"

# satchel.dff body, antenna tip (z 0.231) excluded. Measured with DragonFF.
BAG_LO = (0.07617, -0.08868, -0.32551)
BAG_HI = (0.29859, 0.08868, -0.03442)
# mobile1993b.dff, whip included. The brick itself ends near y = 0.21.
PHONE_LO = (-0.02328, -0.01465, -0.02972)
PHONE_HI = (0.06062, 0.34374, 0.00940)

WORK = Path(tempfile.gettempdir()) / "make_carry_gear"

BAG_TEX = 512
RADIO_TEX = 512


def props_rows() -> list[dict]:
    return [
        {"id": 20334, "name": "small_bag", "dist": 50},
        {"id": 20335, "name": "walkie_talkie", "dist": 40},
    ]


def _noise(i: int, j: int) -> float:
    x = (i * 374761393 + j * 668265263) & 0xFFFFFFFF
    x = (x ^ (x >> 13)) * 1274126177 & 0xFFFFFFFF
    return ((x ^ (x >> 16)) & 255) / 255.0


def _lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def _clamp(v: float) -> int:
    return max(0, min(255, int(v)))


def _paint_bag(path: Path) -> None:
    """Khaki canvas, a worn flap, brown leather and a dull brass buckle. 512 square."""
    from PIL import Image

    size = BAG_TEX
    img = Image.new("RGB", (size, size), (92, 78, 58))
    px = img.load()

    def blot(x: int, y: int) -> float:
        x0, y0 = x // 18, y // 18
        fx, fy = (x % 18) / 18, (y % 18) / 18
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        n00, n10 = _noise(x0, y0), _noise(x0 + 1, y0)
        n01, n11 = _noise(x0, y0 + 1), _noise(x0 + 1, y0 + 1)
        return _lerp(_lerp(n00, n10, fx), _lerp(n01, n11, fx), fy)

    def canvas(x: int, y: int, base, dirt: float, fade: float) -> tuple[int, int, int]:
        # Mottled cloth. A directional weave turned into stripes once it was mapped
        # around the curved sides, so the grain stays irregular.
        grime = blot(x, y)
        grain = 0.93 + 0.07 * grime
        speck = 0.975 + 0.025 * _noise(x * 3 + y, y * 5)
        stain = max(0.0, grime - 0.74) * 0.40
        light = grain * speck * (1.0 - 0.22 * dirt - 0.14 * stain) * (1.0 - 0.05 * fade)
        return tuple(_clamp(c * light) for c in base)

    # Side strip sits at the top of the sheet: u 0.02-0.96, v 0.58-0.96 (v up).
    # Low v is the hem, high v is the top binding.
    for y in range(size):
        v = 1.0 - (y + 0.5) / size
        for x in range(size):
            u = (x + 0.5) / size
            if 0.02 <= u <= 0.96 and 0.58 <= v <= 0.96:
                local = (v - 0.58) / 0.38
                dirt = (1.0 - local) ** 1.6
                fade = 0.15 * (1.0 - abs(local - 0.45) * 1.4)
                col = canvas(x, y, (168, 148, 112), dirt, max(0.0, fade))
                # hem and top binding
                if local < 0.035 or local > 0.955:
                    col = tuple(_clamp(c * 0.72) for c in col)
                # stitch dashes just inside the binding
                if 0.045 < local < 0.058 or 0.925 < local < 0.94:
                    if (x // 5) % 2 == 0:
                        col = (96, 74, 48)
                px[x, y] = col
            elif 0.02 <= u <= 0.36 and 0.20 <= v <= 0.54:
                # flap, with a stitched border and a paler worn middle
                lu = (u - 0.02) / 0.34
                lv = (v - 0.20) / 0.34
                edge = min(lu, 1 - lu, lv, 1 - lv)
                worn = max(0.0, 1.0 - ((lu - 0.5) ** 2 + (lv - 0.55) ** 2) * 6)
                dirt = 0.18 + 0.25 * (1 - lv)
                col = canvas(x, y, (176, 158, 122), dirt, 0.0)
                col = tuple(_clamp(c + 18 * worn) for c in col)
                if edge < 0.06:
                    col = tuple(_clamp(c * 0.78) for c in col)
                if 0.055 < edge < 0.075 and (x // 4) % 2 == 0:
                    col = (96, 74, 48)
                # a sewn patch, lower left of the flap
                if 0.10 < lu < 0.34 and 0.12 < lv < 0.38:
                    col = tuple(_clamp(c * 0.82) for c in col)
                    if abs(lu - 0.10) < 0.015 or abs(lu - 0.34) < 0.015 or abs(lv - 0.12) < 0.02 or abs(lv - 0.38) < 0.02:
                        if (x // 4) % 2 == 0:
                            col = (90, 68, 44)
                px[x, y] = col
            elif 0.40 <= u <= 0.70 and 0.22 <= v <= 0.52:
                # flap underside, shadowed canvas
                col = canvas(x, y, (128, 112, 86), 0.35, 0.0)
                px[x, y] = tuple(_clamp(c * 0.75) for c in col)
            elif 0.02 <= u <= 0.55 and 0.02 <= v <= 0.16:
                # leather: grain, a pale worn stripe down the middle
                lu = (u - 0.02) / 0.53
                grain = 0.86 + 0.14 * _noise(x // 2, y)
                if y % 3 == 0:
                    grain *= 0.92
                wear = 1.0 - 0.18 * abs(lu - 0.5) * 2
                base = (92 * wear, 58 * wear, 36 * wear)
                px[x, y] = tuple(_clamp(c * grain) for c in base)
            elif 0.60 <= u <= 0.92 and 0.02 <= v <= 0.18:
                # aged brass, a soft horizontal highlight
                lu = (u - 0.60) / 0.32
                lv = (v - 0.02) / 0.16
                shine = math.exp(-((lv - 0.62) ** 2) / 0.02) * 0.35
                scuff = 0.9 + 0.1 * _noise(x, y // 2)
                base = (132 + 40 * shine, 112 + 28 * shine, 68 + 10 * shine)
                if lu < 0.08 or lu > 0.92 or lv < 0.1 or lv > 0.9:
                    base = tuple(c * 0.75 for c in base)
                px[x, y] = tuple(_clamp(c * scuff) for c in base)
            elif 0.74 <= u <= 0.98 and 0.22 <= v <= 0.54:
                # top and bottom caps, canvas seen from above, a bit paler
                col = canvas(x, y, (160, 142, 108), 0.2, 0.05)
                px[x, y] = col
    img.save(path)


# --------------------------------------------------------------------------------------------- walkie-talkie
#
# Axes are the phone's: X across the face, Y along the radio (antenna up +Y), Z through it (+Z is the front with the
# speaker and keypad, -Z the back with the battery and belt clip). Seen from the front, the push-to-talk is on the
# left (-X) and the antenna stands at the top left, the two knobs and the orange emergency key to its right.
# Every part below is a world-space box or circle shared by the mesh builder and the painter, so a slot drawn on the
# atlas lands on the face that carries it.

R_X0, R_Y0, R_Z0 = PHONE_LO
R_X1, R_Z1 = PHONE_HI[0], PHONE_HI[2]
R_Y1 = 0.206  # top of the body, where the phone's whip used to start
# housing (the front shell): sides 3.5 mm inside the phone box (the PTT and the jack cover reach it), the front
# 1.5 mm under it (the grille and the keypad reach it), the back 12 mm above it (the battery and the clip fill that)
H_X0, H_X1 = R_X0 + 0.0035, R_X1 - 0.0035
H_ZB, H_ZF = R_Z0 + 0.012, R_Z1 - 0.0015
H_TAPER, H_TAPER_TOP = 0.0025, 0.150  # each side narrows by this much from y = 0.150 down to the bottom
H_CF = (0.005, 0.0035)  # front edge chamfer (x, z): wider than deep, so it maps with the front
H_CB = (0.0025, 0.002)
# battery pack: the step at the lower back
B_Y1 = 0.128
B_Z0 = R_Z0 + 0.0035
B_INSET = 0.002
# belt clip on the battery and the block it hinges on
CLIP = (0.0042, 0.030, 0.0332, 0.118)  # x0, y0, x1, y1
HINGE = (0.0062, 0.104, 0.0312, 0.124)
# front: speaker grille, the keypad bezel with the LCD, the keys
GRILLE = (H_X0 + 0.0055, 0.121, H_X1 - 0.0055, 0.191)
BEZEL = (H_X0 + 0.0045, 0.012, H_X1 - 0.0045, 0.115)
LCD = (H_X0 + 0.0095, 0.089, H_X1 - 0.0095, 0.111)
KEYS = (H_X0 + 0.0075, 0.016, H_X1 - 0.0075, 0.086)
# sides: push-to-talk and a monitor key on the left, the accessory jack cover on the right (y0, z0, y1, z1)
PTT = (0.088, -0.0134, 0.146, 0.0036)
MONITOR = (0.068, -0.0100, 0.080, 0.0000)
JACK = (0.138, -0.0110, 0.180, 0.0020)
# top: antenna, channel knob, volume knob (x, z, radius, height), the emergency key (x0, z0, x1, z1)
T_Z = (H_ZB + H_ZF) * 0.5
ANT = (R_X0 + 0.0145, T_Z)
KNOB_CH = (0.0165, T_Z, 0.0068, 0.014)
KNOB_VOL = (0.0350, T_Z, 0.0058, 0.010)
EMERG = (0.0455, T_Z - 0.0045, 0.0535, T_Z + 0.0045)
LED = (0.0262, H_ZF - 0.0032)
# rubber-duck antenna profile: (height above the top, radius)
ANT_PROFILE = (
    (-0.001, 0.0095), (0.008, 0.0095), (0.0098, 0.0078), (0.013, 0.0076),
    (0.034, 0.0072), (0.070, 0.0064), (0.088, 0.0057), (0.094, 0.0040),
)
ANT_TIP = 0.0968

# Atlas regions in pixels of the 512 sheet: each view of the radio is drawn at a fixed scale (pixels per metre) and
# every face takes its UVs by projecting onto the view its normal points at. Cylinder sides unwrap into their strips.
RADIO_PICS = {
    "front": (4, 4, 2140.0),
    "back": (188, 4, 1600.0),
    "left": (327, 4, 1950.0),
    "right": (409, 4, 1950.0),
    "top": (327, 440, 1750.0),
    "bottom": (188, 362, 1500.0),
}
RADIO_STRIPS = {  # x0, y0, x1, y1 in pixels
    "duck": (188, 426, 240, 508),
    "collar": (244, 426, 270, 508),
    "knob": (274, 426, 322, 508),
}


def taper(y: float) -> float:
    """How far each side of the housing is pulled in at height y."""
    return H_TAPER * max(0.0, min(1.0, (H_TAPER_TOP - y) / (H_TAPER_TOP - R_Y0)))


def radio_px(pic: str, p) -> tuple[float, float]:
    """Pixel (from the sheet's top left) where world point p lands in a view."""
    x, y, z = p
    ox, oy, s = RADIO_PICS[pic]
    if pic == "front":
        return ox + (x - R_X0) * s, oy + (R_Y1 - y) * s
    if pic == "back":
        return ox + (R_X1 - x) * s, oy + (R_Y1 - y) * s
    if pic == "left":
        return ox + (z - R_Z0) * s, oy + (R_Y1 - y) * s
    if pic == "right":
        return ox + (R_Z1 - z) * s, oy + (R_Y1 - y) * s
    if pic == "top":
        return ox + (x - R_X0) * s, oy + (z - R_Z0) * s
    return ox + (x - R_X0) * s, oy + (R_Z1 - z) * s


def radio_extent(pic: str) -> tuple[int, int, int, int]:
    """Pixel box (x0, y0, x1, y1) a view covers."""
    ox, oy, s = RADIO_PICS[pic]
    w = {"front": R_X1 - R_X0, "back": R_X1 - R_X0, "left": R_Z1 - R_Z0, "right": R_Z1 - R_Z0}.get(pic, R_X1 - R_X0)
    h = R_Y1 - R_Y0 if pic in ("front", "back", "left", "right") else R_Z1 - R_Z0
    return ox, oy, int(math.ceil(ox + w * s)), int(math.ceil(oy + h * s))


def _paint_radio(path: Path) -> None:
    """Charcoal shell, a lighter slotted grille, a green LCD and a keypad, grey knobs, an orange emergency key, a
    ribbed push-to-talk, the battery and its clip, a rubber antenna. Shading and wear are baked in. 512 square."""
    import numpy as np
    from PIL import Image

    n = RADIO_TEX
    img = np.zeros((n, n, 3), dtype=np.float64)
    img[:] = (22, 23, 24)
    rng = np.random.default_rng(20335)
    fine = rng.random((n, n))
    coarse = np.asarray(Image.fromarray((rng.random((n // 12, n // 12)) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC), dtype=np.float64) / 255.0
    streak = np.asarray(Image.fromarray((rng.random((n // 2, n // 24)) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC), dtype=np.float64) / 255.0

    class View:
        """One region of the sheet with the world coordinates (a, b) of every pixel."""

        def __init__(self, pic):
            x0, y0, x1, y1 = radio_extent(pic)
            self.ys, self.xs = slice(y0 - 2, y1 + 2), slice(x0 - 2, x1 + 2)
            self.px = img[self.ys, self.xs]
            self.fine, self.coarse, self.streak = fine[self.ys, self.xs], coarse[self.ys, self.xs], streak[self.ys, self.xs]
            ox, oy, s = RADIO_PICS[pic]
            self.s = s
            jj, ii = np.meshgrid(np.arange(self.xs.start, self.xs.stop) + 0.5, np.arange(self.ys.start, self.ys.stop) + 0.5)
            u, v = (jj - ox) / s, (ii - oy) / s
            if pic in ("front", "back", "left", "right"):
                self.b = R_Y1 - v
                self.a = {"front": R_X0 + u, "back": R_X1 - u, "left": R_Z0 + u, "right": R_Z1 - u}[pic]
            elif pic == "top":
                self.a, self.b = R_X0 + u, R_Z0 + v
            else:
                self.a, self.b = R_X0 + u, R_Z1 - v

        def box(self, a0, b0, a1, b1, r=0.0):
            """Signed distance in pixels to a rounded box given in world coordinates."""
            ca, cb = (a0 + a1) * 0.5, (b0 + b1) * 0.5
            ha, hb = abs(a1 - a0) * 0.5, abs(b1 - b0) * 0.5
            qa = np.abs(self.a - ca) - ha + r
            qb = np.abs(self.b - cb) - hb + r
            out = np.hypot(np.maximum(qa, 0), np.maximum(qb, 0)) + np.minimum(np.maximum(qa, qb), 0) - r
            return out * self.s

        def circle(self, a, b, r):
            return (np.hypot(self.a - a, self.b - b) - r) * self.s

        def fill(self, sdf, col, alpha=1.0):
            k = (np.clip(0.5 - sdf, 0, 1) * alpha)[..., None]
            self.px[:] = self.px * (1 - k) + np.asarray(col, dtype=np.float64) * k

        def scale(self, factor, where=None):
            f = np.asarray(factor, dtype=np.float64)
            if where is not None:
                f = np.where(where, f, 1.0)
            self.px *= f[..., None] if f.ndim else f

        def shadow(self, sdf, width=3.0, strength=0.45):
            """Ambient darkening around a raised part, outside its outline."""
            out = np.maximum(sdf, 0)
            self.scale(1 - strength * np.exp(-out / width) * (sdf > -0.5))

        def bevel(self, sdf, k=1, hi=1.3, lo=0.62, sunk=False):
            """Light on the upper edge, shade on the lower (swapped for a recess)."""
            inside = sdf <= 0
            top = inside & (np.roll(sdf, k, axis=0) > 0)
            bot = inside & (np.roll(sdf, -k, axis=0) > 0)
            side = inside & ((np.roll(sdf, k, axis=1) > 0) | (np.roll(sdf, -k, axis=1) > 0))
            if sunk:
                hi, lo = lo, hi
            self.scale(np.where(side, (hi + 1) * 0.5 if not sunk else 0.85, 1.0))
            self.scale(np.where(top, hi, 1.0))
            self.scale(np.where(bot, lo, 1.0))

        def grime(self, amount=1.0):
            self.scale((1 - 0.10 * amount + 0.10 * amount * self.coarse) * (0.965 + 0.035 * self.fine) * (1 - 0.04 * amount * self.streak))

        def scuff(self, sdf_edge, width=2.5, chance=0.80, lift=1.7):
            """Paint worn to pale plastic along an outer edge."""
            near = (sdf_edge > -width) & (sdf_edge <= 0) & (self.fine * (0.6 + 0.4 * self.coarse) > chance * 0.78)
            self.scale(lift, near)

        def screw(self, a, b, r=0.0016):
            c = self.circle(a, b, r)
            self.shadow(c, 1.5, 0.5)
            self.fill(c, (118, 118, 114))
            self.bevel(c, 1, 1.35, 0.6)
            slot = self.box(a - r * 0.75, b - r * 0.18, a + r * 0.75, b + r * 0.18)
            self.fill(np.maximum(slot, c), (40, 40, 40))

    shell = (54, 56, 60)
    shell_dark = (44, 46, 50)
    key_grey = (74, 76, 80)
    light_grey = (96, 99, 103)
    orange = (226, 112, 26)

    def seg_digit(v, a, b, w, h, ch, col):
        """Seven-segment glyph with its top-left corner at (a, b) in world coords (b grows up)."""
        segs = {
            "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc",
            "7": "abc", "8": "abcdefg", "9": "abcfgd", "C": "afed", "H": "fbgec",
        }.get(ch, "g")
        t = min(w, h) * 0.22
        boxes = {
            "a": (a, b - t, a + w, b), "g": (a, b - h * 0.5 - t * 0.5, a + w, b - h * 0.5 + t * 0.5),
            "d": (a, b - h, a + w, b - h + t), "f": (a, b - h * 0.5, a + t, b), "b": (a + w - t, b - h * 0.5, a + w, b),
            "e": (a, b - h, a + t, b - h * 0.5), "c": (a + w - t, b - h, a + w, b - h * 0.5),
        }
        for s in segs:
            v.fill(v.box(*boxes[s]), col)

    # ---- front
    v = View("front")
    edge_l = v.a - (H_X0 + np.vectorize(taper)(v.b))
    edge_r = (H_X1 - np.vectorize(taper)(v.b)) - v.a
    edge_d = np.minimum(np.minimum(edge_l, edge_r), np.minimum(v.b - R_Y0, R_Y1 - v.b)) * v.s
    v.px[:] = shell
    v.scale(0.88 + 0.12 * np.clip((v.b - R_Y0) / (R_Y1 - R_Y0), 0, 1))  # baked light, brighter toward the top
    v.grime(0.6)
    cham = edge_d < H_CF[0] * v.s
    v.scale(1.12, cham)
    v.scale(1.35, (edge_d > H_CF[0] * v.s - 1.2) & (edge_d < H_CF[0] * v.s + 0.2))  # the crease catches light
    v.scale(0.7, edge_d < 1.2)
    v.scuff(-edge_d, 3.0, 0.78, 1.8)
    # parting line across the top shoulder and a moulded badge
    v.fill(v.box(H_X0, 0.1935, H_X1, 0.1945), (24, 25, 26), 0.8)
    badge = v.box(0.0105, 0.1965, 0.0265, 0.2015, 0.0012)
    v.fill(badge, (150, 152, 150))
    v.bevel(badge, 1, 1.2, 0.7)
    for i, a in enumerate((0.0125, 0.0165, 0.0205, 0.0245)):
        v.fill(v.box(a - 0.0011, 0.1975, a + 0.0011, 0.2005), (46, 48, 50), 0.9 if i % 2 == 0 else 0.6)
    v.screw(H_X0 + 0.0062, 0.1990)
    v.screw(H_X1 - 0.0062, 0.1990)
    # microphone holes under the keypad
    for i in range(5):
        a = 0.0187 + (i - 2) * 0.0035
        h = v.circle(a, 0.0050, 0.0008)
        v.fill(h, (10, 10, 11))
    # speaker grille
    g = v.box(*GRILLE, r=0.004)
    v.shadow(g, 3.0, 0.5)
    v.fill(g, light_grey)
    v.grime(0.3)
    v.bevel(g, 2, 1.25, 0.62)
    gx0, gy0, gx1, gy1 = GRILLE
    count = 10
    for i in range(count):
        yc = gy0 + 0.0075 + i * (gy1 - gy0 - 0.015) / (count - 1)
        slot = v.box(gx0 + 0.006, yc - 0.0013, gx1 - 0.006, yc + 0.0013, 0.0013)
        v.fill(slot, (14, 14, 15))
        v.bevel(slot, 1, 1.5, 0.45, sunk=True)
    v.scuff(g, 2.0, 0.8, 1.3)
    # keypad bezel, LCD
    bz = v.box(*BEZEL, r=0.004)
    v.shadow(bz, 3.0, 0.5)
    v.fill(bz, shell_dark)
    v.grime(0.4)
    v.bevel(bz, 2, 1.3, 0.6)
    frame = v.box(*LCD, r=0.002)
    v.fill(frame, (9, 9, 10))
    v.bevel(frame, 1, 0.6, 1.4, sunk=False)
    lx0, ly0, lx1, ly1 = LCD
    glass = v.box(lx0 + 0.0016, ly0 + 0.0016, lx1 - 0.0016, ly1 - 0.0016, 0.001)
    t = np.clip((v.b - ly0) / (ly1 - ly0), 0, 1)
    green = np.stack([96 + 40 * t, 122 + 42 * t, 70 + 26 * t], axis=-1)
    k = np.clip(0.5 - glass, 0, 1)[..., None]
    v.px[:] = v.px * (1 - k) + green * k
    ink = (34, 48, 30)
    dw, dh = 0.0034, 0.0078
    for i, ch in enumerate("CH01"):
        seg_digit(v, lx0 + 0.006 + i * 0.0050 + (0.002 if i > 1 else 0), ly1 - 0.0050, dw, dh, ch, ink)
    for i in range(4):  # signal bars
        v.fill(v.box(lx0 + 0.0035 + i * 0.0014, ly1 - 0.0045, lx0 + 0.0045 + i * 0.0014, ly1 - 0.0045 + 0.0007 * (i + 1)), ink)
    v.fill(v.box(lx1 - 0.0085, ly1 - 0.0045, lx1 - 0.0035, ly1 - 0.0028), ink)  # battery
    v.fill(v.box(lx1 - 0.0080, ly1 - 0.0041, lx1 - 0.0050, ly1 - 0.0032), (110, 140, 84))
    v.fill(v.box(lx0 + 0.0040, ly0 + 0.0030, lx1 - 0.0040, ly0 + 0.0040), ink, 0.5)
    glare = (v.a - lx0) * 0.6 + (v.b - ly0) - 0.010
    v.scale(1 + 0.18 * ((glare > 0) & (glare < 0.004)) * (glass < 0))
    # keys: a function row and a 4 x 3 numeric pad
    kx0, ky0, kx1, ky1 = KEYS
    cw = (kx1 - kx0) / 3

    def key(a0, b0, a1, b1, col=key_grey):
        s = v.box(a0, b0, a1, b1, 0.0018)
        v.shadow(s, 2.0, 0.55)
        v.fill(s, col)
        worn = np.exp(-(((v.a - (a0 + a1) / 2) / (a1 - a0)) ** 2 + ((v.b - (b0 + b1) / 2) / (b1 - b0)) ** 2) * 3)
        v.scale(1 + 0.12 * worn * (s < 0))
        v.bevel(s, 1, 1.45, 0.55)
        return s

    frow = (ky1 - 0.0095, ky1)
    for c in range(3):
        a0, a1 = kx0 + c * cw + 0.0012, kx0 + (c + 1) * cw - 0.0012
        key(a0, frow[0], a1, frow[1])
        ca, cb = (a0 + a1) / 2, (frow[0] + frow[1]) / 2
        mark = (205, 205, 196)
        if c == 0:
            for i in range(3):
                v.fill(v.box(ca - 0.0022, cb - 0.0016 + i * 0.0016, ca + 0.0022, cb - 0.0011 + i * 0.0016), mark)
        elif c == 1:
            for sgn in (1, -1):
                tri = np.maximum(np.abs(v.a - ca) * 1.6 - (0.0022 - sgn * (v.b - (cb + sgn * 0.0019))), np.abs(v.b - (cb + sgn * 0.0019)) - 0.0011)
                v.fill(tri * v.s, mark)
        else:
            v.fill(v.box(ca - 0.0024, cb - 0.0003, ca + 0.0024, cb + 0.0003), (230, 120, 40))
    rows = "123", "456", "789", "*0#"
    rh = (frow[0] - 0.0015 - ky0) / 4
    for r, row in enumerate(rows):
        b1 = frow[0] - 0.0015 - r * rh
        b0 = b1 - rh + 0.0014
        for c, ch in enumerate(row):
            a0, a1 = kx0 + c * cw + 0.0012, kx0 + (c + 1) * cw - 0.0012
            key(a0, b0, a1, b1)
            ca, cb = (a0 + a1) / 2, (b0 + b1) / 2
            legend = (212, 212, 204)
            if ch.isdigit():
                seg_digit(v, ca - 0.0040, cb + 0.0024, 0.0022, 0.0048, ch, legend)
            elif ch == "*":
                for ang in (0.0, math.pi / 3, -math.pi / 3):
                    ra, rb = math.cos(ang), math.sin(ang)
                    along = (v.a - (ca - 0.0029)) * rb - (v.b - cb) * ra
                    across = (v.a - (ca - 0.0029)) * ra + (v.b - cb) * rb
                    v.fill(np.maximum(np.abs(along) - 0.0021, np.abs(across) - 0.00028) * v.s, legend)
            else:
                for d in (-0.0008, 0.0008):
                    v.fill(v.box(ca - 0.0040, cb + d - 0.00028, ca - 0.0016, cb + d + 0.00028), legend)
                    v.fill(v.box(ca - 0.0028 + d - 0.00028, cb - 0.0021, ca - 0.0028 + d + 0.00028, cb + 0.0021), legend)
            for i in range(3):  # letter legend as dots
                v.fill(v.circle(ca + 0.0008 + i * 0.0011, cb - 0.0014, 0.00042), (170, 170, 160), 0.85)
    v.scuff(bz, 2.0, 0.85, 1.3)

    # ---- back
    v = View("back")
    tp = np.vectorize(taper)(v.b)
    v.px[:] = shell_dark
    v.scale(0.86 + 0.14 * np.clip((v.b - R_Y0) / (R_Y1 - R_Y0), 0, 1))
    v.grime()
    edge = np.minimum(np.minimum(v.a - (H_X0 + tp), (H_X1 - tp) - v.a), R_Y1 - v.b) * v.s
    v.scale(1.1, edge < H_CB[0] * v.s)
    v.scale(0.7, edge < 1.0)
    v.scuff(-edge, 2.5, 0.8, 1.7)
    # label sticker on the upper back, worn
    lab = v.box(0.0010, 0.140, 0.0365, 0.186, 0.0015)
    v.fill(lab, (168, 164, 150))
    v.scale(0.85 + 0.15 * v.coarse, lab < 0)
    for i in range(5):
        v.fill(v.box(0.0045, 0.176 - i * 0.0042, 0.0045 + (0.026 if i % 2 == 0 else 0.018), 0.1772 - i * 0.0042), (60, 58, 52))
    for i in range(18):
        w = 0.0004 if (i * 7) % 3 else 0.0008
        a = 0.0045 + i * 0.0014
        v.fill(v.box(a, 0.1440, a + w, 0.1525), (30, 30, 28))
    v.scale(0.75 + 0.5 * (v.fine > 0.15), (lab < 0) & (v.coarse > 0.72))  # scratched off in places
    v.screw(H_X0 + 0.0055, 0.1985, 0.0014)
    v.screw(H_X1 - 0.0055, 0.1985, 0.0014)
    # battery pack
    bat = np.maximum(np.abs(v.a - (H_X0 + H_X1) / 2) - ((H_X1 - H_X0) / 2 - tp - B_INSET), v.b - B_Y1) * v.s
    v.shadow(bat, 4.0, 0.55)
    v.fill(bat, (36, 38, 41))
    v.grime()
    v.bevel(bat, 2, 1.45, 0.7)
    v.scuff(bat, 2.5, 0.8, 1.6)
    for i in range(14):  # grip ribs, mostly under the clip
        b = 0.006 + i * 0.0075
        v.fill(np.maximum(bat + 3, v.box(R_X0, b, R_X1, b + 0.0012)), (26, 27, 29), 0.8)
    v.fill(v.box(0.0075, 0.0040, 0.0300, 0.0110, 0.0012), (150, 150, 145), 0.7)  # Li-ion print at the bottom
    # belt clip and its hinge block
    cl = v.box(*CLIP, r=0.003)
    v.shadow(cl, 4.0, 0.6)
    v.fill(cl, (66, 68, 72))
    v.grime(0.5)
    v.bevel(cl, 2, 1.4, 0.6)
    cx0, cy0, cx1, cy1 = CLIP
    for i in range(4):
        a = cx0 + 0.008 + i * (cx1 - cx0 - 0.016) / 3
        rib = v.box(a - 0.0008, cy0 + 0.010, a + 0.0008, cy1 - 0.026, 0.0008)
        v.fill(rib, (44, 46, 49))
        v.bevel(rib, 1, 1.4, 0.6, sunk=True)
    v.scuff(cl, 2.5, 0.75, 1.5)
    hg = v.box(*HINGE, r=0.002)
    v.shadow(hg, 3.0, 0.5)
    v.fill(hg, (52, 54, 57))
    v.bevel(hg, 2, 1.4, 0.6)
    v.screw(HINGE[0] + 0.004, (HINGE[1] + HINGE[3]) / 2, 0.0015)
    v.screw(HINGE[2] - 0.004, (HINGE[1] + HINGE[3]) / 2, 0.0015)

    # ---- sides
    for pic in ("left", "right"):
        v = View(pic)
        v.px[:] = shell
        v.scale(0.86 + 0.14 * np.clip((v.b - R_Y0) / (R_Y1 - R_Y0), 0, 1))
        v.grime()
        housing = v.box(H_ZB, R_Y0, H_ZF, R_Y1)
        v.scale(1.12, (v.a > H_ZF - H_CF[1]))
        v.scale(1.3, np.abs(v.a - (H_ZF - H_CF[1])) * v.s < 0.8)
        v.scuff(housing, 2.0, 0.8, 1.6)
        v.fill(v.box(-0.0050, R_Y0, -0.0042, R_Y1), (24, 25, 26), 0.85)  # parting line
        bat = v.box(B_Z0, R_Y0 - 0.01, H_ZB + 0.001, B_Y1)
        v.fill(bat, (36, 38, 41))
        v.grime()
        v.bevel(bat, 2, 1.4, 0.65)
        v.fill(v.box(B_Z0 + 0.002, 0.050, H_ZB - 0.0005, 0.062, 0.001), (24, 25, 27))  # battery latch notch
        v.fill(v.box(H_ZB - 0.0012, R_Y0, H_ZB + 0.0, B_Y1), (20, 20, 22), 0.9)  # seam to the housing
        if pic == "left":
            p = v.box(PTT[1], PTT[0], PTT[3], PTT[2], 0.003)
            v.shadow(p, 3.0, 0.55)
            v.fill(p, (60, 62, 66))
            v.bevel(p, 2, 1.4, 0.55)
            for i in range(7):
                b = PTT[0] + 0.007 + i * (PTT[2] - PTT[0] - 0.014) / 6
                rib = v.box(PTT[1] + 0.0025, b - 0.0009, PTT[3] - 0.0025, b + 0.0009, 0.0009)
                v.fill(rib, (34, 35, 37))
                v.bevel(rib, 1, 1.5, 0.6)
            v.fill(v.box(PTT[1] + 0.0025, PTT[2] - 0.0045, PTT[3] - 0.0025, PTT[2] - 0.0030), orange)  # PTT accent
            v.scuff(p, 2.0, 0.75, 1.5)
            m = v.box(MONITOR[1], MONITOR[0], MONITOR[3], MONITOR[2], 0.002)
            v.shadow(m, 2.0, 0.5)
            v.fill(m, key_grey)
            v.bevel(m, 1, 1.4, 0.6)
        else:
            j = v.box(JACK[1], JACK[0], JACK[3], JACK[2], 0.0025)
            v.shadow(j, 3.0, 0.55)
            v.fill(j, (32, 33, 34))
            v.bevel(j, 2, 1.35, 0.6)
            v.screw((JACK[1] + JACK[3]) / 2, JACK[2] - 0.0060, 0.0013)
            v.fill(v.box(JACK[1] + 0.003, JACK[0] + 0.004, JACK[3] - 0.003, JACK[0] + 0.0055), (20, 20, 21))

    # ---- top
    v = View("top")
    tp = taper(R_Y1)
    v.px[:] = shell
    v.grime()
    edge = np.minimum(np.minimum(v.a - H_X0, H_X1 - v.a), np.minimum(v.b - H_ZB, H_ZF - v.b)) * v.s
    v.scale(1.15, edge < 0.0028 * v.s)
    v.scale(0.75, edge < 1.0)
    v.scuff(-edge, 2.5, 0.75, 1.7)
    ac = v.circle(ANT[0], ANT[1], ANT_PROFILE[0][1])
    v.shadow(ac, 3.0, 0.6)
    v.fill(ac, (40, 41, 44))
    v.bevel(ac, 1, 1.4, 0.6)
    v.fill(v.circle(ANT[0], ANT[1], ANT_PROFILE[3][1]), (30, 31, 32))
    v.fill(v.circle(ANT[0], ANT[1], 0.0022), (44, 45, 46))
    for (kx, kz, kr, _kh), col in ((KNOB_CH, light_grey), (KNOB_VOL, light_grey)):
        for i in range(12):  # scale ticks on the housing
            ang = math.pi * (0.75 + 1.5 * i / 11)
            ta, tb = kx + math.cos(ang) * (kr + 0.0016), kz - math.sin(ang) * (kr + 0.0016)
            v.fill(v.circle(ta, tb, 0.00035), (170, 170, 162), 0.8)
        c = v.circle(kx, kz, kr)
        v.shadow(c, 3.0, 0.6)
        v.fill(c, col)
        v.bevel(c, 1, 1.35, 0.6)
        v.fill(v.circle(kx, kz, kr * 0.62), (col[0] * 1.08, col[1] * 1.08, col[2] * 1.08))
        v.fill(v.box(kx - 0.0005, kz - kr * 0.95, kx + 0.0005, kz - kr * 0.25), (236, 236, 228))
        ang = np.arctan2(v.b - kz, v.a - kx)
        v.scale(np.where((c < 0) & (c > -0.0012 * v.s), 0.75 + 0.35 * (np.sin(ang * 14) > 0), 1.0))
    e = v.box(*EMERG, r=0.0015)
    v.shadow(e, 3.0, 0.6)
    v.fill(e, orange)
    v.grime(0.5)
    v.bevel(e, 1, 1.25, 0.65)
    led = v.circle(LED[0], LED[1], 0.0012)
    v.fill(led, (40, 8, 6))
    v.fill(v.circle(LED[0], LED[1], 0.0008), (190, 30, 20))
    v.fill(v.circle(LED[0] - 0.0003, LED[1] - 0.0003, 0.0003), (255, 190, 170))

    # ---- bottom
    v = View("bottom")
    v.px[:] = (34, 36, 39)
    v.grime()
    edge = np.minimum(np.minimum(v.a - (H_X0 + H_TAPER), (H_X1 - H_TAPER) - v.a), np.minimum(v.b - B_Z0, H_ZF - v.b)) * v.s
    v.scale(0.72, edge < 1.2)
    v.scuff(-edge, 3.0, 0.7, 1.8)
    v.fill(v.box(H_X0, H_ZB - 0.0006, H_X1, H_ZB + 0.0006), (20, 20, 22))
    latch = v.box(0.0100, B_Z0 + 0.002, 0.0275, H_ZB - 0.002, 0.001)
    v.fill(latch, (58, 60, 64))
    v.bevel(latch, 1, 1.4, 0.6)

    # ---- antenna rubber, its collar, knob knurl
    x0, y0, x1, y1 = RADIO_STRIPS["duck"]
    sub = img[y0:y1, x0:x1]
    hh = np.linspace(1, 0, y1 - y0)[:, None]  # 0 at the base of the strip
    sub[:] = (30, 31, 33)
    sub *= (0.92 + 0.08 * fine[y0:y1, x0:x1])[..., None]
    ribs = (np.sin(hh * 2 * math.pi * 16) > 0.75) & (hh > 0.08) & (hh < 0.82)
    sub *= np.where(ribs, 0.62, 1.0)[..., None]
    sub *= np.where(hh > 0.86, 0.8, 1.0)[..., None]
    sub *= (1 + 0.25 * np.exp(-((np.arange(x1 - x0) / (x1 - x0) - 0.3) ** 2) / 0.01))[None, :, None]
    x0, y0, x1, y1 = RADIO_STRIPS["collar"]
    sub = img[y0:y1, x0:x1]
    sub[:] = (58, 60, 63)
    sub *= np.where((np.arange(x1 - x0) // 2) % 2 == 0, 0.7, 1.08)[None, :, None]
    hh = np.linspace(1, 0, y1 - y0)[:, None]
    sub *= np.where(hh < 0.08, 0.65, 1.0)[..., None]
    x0, y0, x1, y1 = RADIO_STRIPS["knob"]
    sub = img[y0:y1, x0:x1]
    sub[:] = light_grey
    sub *= np.where((np.arange(x1 - x0) // 2) % 2 == 0, 0.62, 1.1)[None, :, None]
    hh = np.linspace(1, 0, y1 - y0)[:, None]
    sub *= np.where(hh > 0.85, 1.25, np.where(hh < 0.1, 0.6, 1.0))[..., None]
    sub *= (0.92 + 0.08 * fine[y0:y1, x0:x1])[..., None]

    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(path)


def _radio_uv_guide(png: Path, uv_json: Path, out: Path) -> None:
    """The atlas at half strength, each region named and outlined, the mesh's UV edges on top."""
    import json

    from PIL import Image, ImageDraw

    n = RADIO_TEX
    with Image.open(png) as base:
        img = Image.blend(base.convert("RGB"), Image.new("RGB", base.size, (0, 0, 0)), 0.45).resize((n * 2, n * 2), Image.NEAREST)
    d = ImageDraw.Draw(img)
    boxes = {pic: radio_extent(pic) for pic in RADIO_PICS}
    boxes.update(RADIO_STRIPS)
    for name, (x0, y0, x1, y1) in boxes.items():
        d.rectangle((x0 * 2, y0 * 2, x1 * 2, y1 * 2), outline=(0, 200, 255), width=2)
        d.text((x0 * 2 + 4, y0 * 2 + 3), name, fill=(0, 230, 255))
    if uv_json.is_file():
        for poly in json.loads(uv_json.read_text()):
            pts = [(u * n * 2, (1 - v) * n * 2) for u, v in poly]
            d.line(pts + pts[:1], fill=(255, 220, 0), width=1)
    img.save(out)


def _write_txd(path: Path, name: str, png: Path) -> None:
    from PIL import Image

    from tools.make_vending import write_txd
    from tools.wheel_hd import native_dxt1

    with Image.open(png) as image:
        write_txd(path, [native_dxt1(name, image)])


# --------------------------------------------------------------------------------------------- Blender


def _build_in_blender(files: str, bag_png: str, radio_png: str, preview: str, refs: str) -> None:
    import bmesh
    import bpy
    from mathutils import Vector

    files_p, preview_p, refs_p = Path(files), Path(preview), Path(refs)

    def fresh():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.preferences.addon_enable(module="DragonFF")

    def layers(bm):
        return (
            bm.loops.layers.uv.new("UVMap"),
            bm.loops.layers.color.new("Day"),
            bm.loops.layers.color.new("Night"),
        )

    def paint(face, uv, day, night, uvs, light):
        for loop, st, lit in zip(face.loops, uvs, light):
            loop[uv].uv = st
            loop[day] = (lit, lit * 0.98, lit * 0.94, 1.0)
            loop[night] = (lit * 0.30, lit * 0.29, lit * 0.32, 1.0)

    def recalc(bm, faces):
        bmesh.ops.recalc_face_normals(bm, faces=faces)

    def finish(name, bm, png, tex_name, cols):
        mesh = bpy.data.meshes.new(name)
        bm.normal_update()
        bm.to_mesh(mesh)
        bm.free()
        try:
            mesh.set_sharp_from_angle(angle=math.radians(48))
        except (AttributeError, TypeError):
            pass
        image = bpy.data.images.load(png)
        image.name = tex_name + ".png"
        material = bpy.data.materials.new(tex_name)
        material.use_nodes = True
        bsdf = next(n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        node = material.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = image
        material.node_tree.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
        mesh.materials.append(material)
        obj = bpy.data.objects.new(name, mesh)
        obj.dff.type = "OBJ"
        obj.dff.day_cols = True
        obj.dff.night_cols = True
        bpy.context.scene.collection.objects.link(obj)
        for i, (centre, half) in enumerate(cols):
            empty = bpy.data.objects.new(name + "_col" if i == 0 else name + "_col%d" % i, None)
            empty.empty_display_type = "CUBE"
            empty.location = centre
            empty.scale = half
            empty.dff.type = "COL"
            bpy.context.scene.collection.objects.link(empty)
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.export_dff.scene(
            filepath=str(files_p / f"{name}.dff"),
            export_coll=False,
            only_selected=True,
            export_version="0x36003",
        )
        bpy.ops.export_col.scene(
            filepath=str(files_p / f"{name}.col"),
            export_version="3",
            only_selected=False,
        )
        tris = sum(len(p.vertices) - 2 for p in mesh.polygons)
        vs = [v.co for v in mesh.vertices]
        lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
        hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
        print(f"make_carry_gear: {name} {tris} triangles bounds {tuple(round(c, 5) for c in lo)} .. {tuple(round(c, 5) for c in hi)}")
        return obj

    def rounded_loop(x0, x1, y0, y1, radius, segs, inset):
        x0, x1 = x0 + inset, x1 - inset
        y0, y1 = y0 + inset, y1 - inset
        radius = min(radius, (x1 - x0) * 0.5 - 1e-4, (y1 - y0) * 0.5 - 1e-4)
        corners = (
            (x0 + radius, y0 + radius, math.pi, 1.5 * math.pi),
            (x1 - radius, y0 + radius, 1.5 * math.pi, 2.0 * math.pi),
            (x1 - radius, y1 - radius, 0.0, 0.5 * math.pi),
            (x0 + radius, y1 - radius, 0.5 * math.pi, math.pi),
        )
        pts = []
        for cx, cy, a0, a1 in corners:
            for s in range(segs):
                a = a0 + (a1 - a0) * s / segs
                pts.append((cx + math.cos(a) * radius, cy + math.sin(a) * radius))
        return pts

    def add_box(bm, uv, day, night, lo, hi, rect, light, px, tex):
        x0, y0, z0 = lo
        x1, y1, z1 = hi
        verts = [bm.verts.new(p) for p in (
            (x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
            (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1),
        )]
        quads = ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (3, 7, 6, 2), (0, 4, 7, 3), (1, 2, 6, 5))
        made = []
        ou, ov, du, dv = rect
        for quad in quads:
            corner = [verts[i] for i in quad]
            p0, p1, p2, p3 = (c.co for c in corner)
            lu = (p1 - p0).length
            lv = (p3 - p0).length
            uw, vh = lu * px / tex, lv * px / tex
            scale = min(du / uw, dv / vh) if uw > du or vh > dv else 1.0
            wu, hv = uw * scale, vh * scale
            u0 = ou + (du - wu) * 0.5
            v0 = ov + (dv - hv) * 0.5
            face = bm.faces.new(corner)
            paint(face, uv, day, night, ((u0, v0), (u0 + wu, v0), (u0 + wu, v0 + hv), (u0, v0 + hv)), (light, light, light, light))
            made.append(face)
        recalc(bm, made)

    def cylinder(bm, uv, day, night, origin, axis, radius, length, segs, rect, light, px, tex):
        """Closed cylinder. `origin` is the base centre, `axis` is a unit direction."""
        axis = axis.normalized()
        helper = Vector((0, 0, 1)) if abs(axis.z) < 0.92 else Vector((1, 0, 0))
        side = axis.cross(helper).normalized()
        up = side.cross(axis).normalized()
        rings = []
        for end in (0.0, length):
            ring = []
            centre = origin + axis * end
            for i in range(segs):
                a = 2 * math.pi * i / segs
                ring.append(bm.verts.new(centre + (side * math.cos(a) + up * math.sin(a)) * radius))
            rings.append(ring)
        made = []
        ou, ov, du, dv = rect
        for i in range(segs):
            j = (i + 1) % segs
            face = bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
            u0 = ou + du * (i / segs)
            u1 = ou + du * ((i + 1) / segs)
            paint(face, uv, day, night, ((u0, ov), (u1, ov), (u1, ov + dv * 0.7), (u0, ov + dv * 0.7)), (light,) * 4)
            made.append(face)
        for ring, winding in ((rings[0], True), (rings[1], False)):
            centre = bm.verts.new(sum((v.co for v in ring), Vector()) / len(ring))
            for i in range(segs):
                a, b = ring[i], ring[(i + 1) % segs]
                order = (centre, b, a) if winding else (centre, a, b)
                face = bm.faces.new(order)
                # one pie slice each, so a tick on the knob sheet stays a single mark
                a0 = 2 * math.pi * i / segs
                a1 = 2 * math.pi * (i + 1) / segs
                mid = (ou + du * 0.5, ov + dv * 0.5)
                def polar(angle, mid=mid):
                    return (mid[0] + math.cos(angle) * du * 0.42, mid[1] + math.sin(angle) * dv * 0.42)
                paint(face, uv, day, night, (mid, polar(a0), polar(a1)), (light,) * 3)
                made.append(face)
        recalc(bm, made)

    def build_bag():
        fresh()
        bm = bmesh.new()
        uv, day, night = layers(bm)
        x0, y_front, z0 = BAG_LO
        x1, y_back, z1 = BAG_HI
        # The body sits 9 mm behind the front plane. The flap's outer skin lands on that plane,
        # so the finished bag still fills the satchel's body box.
        body_front = y_front + 0.009
        segs = 3
        specs = (
            (z0 + 0.012, 0.018),
            (z0 + 0.030, 0.006),
            (z0 + 0.09, 0.0),
            ((z0 + z1) * 0.5, 0.0),
            (z1 - 0.07, 0.0),
            (z1 - 0.016, 0.008),
            (z1, 0.014),
        )
        loops = []
        for z, inset in specs:
            pts = rounded_loop(x0, x1, body_front, y_back, 0.016, segs, inset)
            loops.append([bm.verts.new((x, y, z)) for x, y in pts])
        n = len(loops[0])
        # Perimeter of the full (uninset) loop, for a stable unwrap.
        full = rounded_loop(x0, x1, body_front, y_back, 0.016, segs, 0.0)
        per = [0.0]
        for i in range(n):
            ax, ay = full[i]
            bx, by = full[(i + 1) % n]
            per.append(per[-1] + math.hypot(bx - ax, by - ay))
        total = per[-1]
        made = []
        u0, v0, du, dv = 0.02, 0.58, 0.94, 0.38
        for a, b in zip(loops, loops[1:]):
            for i in range(n):
                j = (i + 1) % n
                face = bm.faces.new((a[i], a[j], b[j], b[i]))
                ua = u0 + du * per[i] / total
                ub = u0 + du * per[j] / total
                if j == 0:  # the seam back to the start of the strip
                    ub = u0 + du
                za = (a[i].co.z - z0) / (z1 - z0)
                zb = (b[i].co.z - z0) / (z1 - z0)
                # the front of the bag (first quarter of the loop) tucks under the flap
                under = 0.62 if per[i] / total < 0.22 and za > 0.42 else 1.0
                lit = 0.78 * under
                paint(
                    face, uv, day, night,
                    ((ua, v0 + dv * za), (ub, v0 + dv * za), (ub, v0 + dv * zb), (ua, v0 + dv * zb)),
                    (lit, lit, lit, lit),
                )
                made.append(face)
        # bottom, sagging to the measured floor, and a flat top
        for ring, z_cap, light, flip in ((loops[0], z0, 0.58, True), (loops[-1], z1, 0.92, False)):
            centre = bm.verts.new((
                sum(v.co.x for v in ring) / n,
                sum(v.co.y for v in ring) / n,
                z_cap,
            ))
            for i in range(n):
                a, b = ring[i], ring[(i + 1) % n]
                order = (centre, b, a) if flip else (centre, a, b)
                face = bm.faces.new(order)
                paint(face, uv, day, night, ((0.86, 0.38), (0.74, 0.24), (0.96, 0.24)), (light, light, light))
                made.append(face)
        recalc(bm, made)

        # Flap: a curved sheet with thickness, wider at the hinge, lip on the front plane.
        cx = (x0 + x1) * 0.5
        half = (x1 - x0) * 0.5 - 0.018
        profile = (
            (body_front - 0.001, z1 - 0.006, half, 0.86),
            (body_front - 0.008, z1 - 0.045, half * 0.99, 0.90),
            (y_front + 0.004, z1 - 0.095, half * 0.97, 0.90),
            (y_front, z1 - 0.140, half * 0.94, 0.88),
            (y_front + 0.004, z1 - 0.172, half * 0.90, 0.82),
        )
        across = 6
        sheets = []
        for sign, y_push in ((1.0, 0.0), (-1.0, 0.0055)):
            rows = []
            for y, z, hw, _lit in profile:
                row = []
                for k in range(across + 1):
                    t = k / across
                    row.append(bm.verts.new((cx + (t * 2 - 1) * hw, y + y_push, z)))
                rows.append(row)
            sheets.append(rows)
        outer, inner = sheets
        flap_faces = []
        # Outer skin faces the front (-Y). The unflipped grid points +Y, so the outer sheet is flipped.
        for rows, rect, order_flip in (
            (outer, (0.02, 0.20, 0.34, 0.34), True),
            (inner, (0.40, 0.22, 0.30, 0.30), False),
        ):
            ou, ov, du, dv = rect
            for r in range(len(rows) - 1):
                for k in range(across):
                    quad = (rows[r][k], rows[r][k + 1], rows[r + 1][k + 1], rows[r + 1][k])
                    if order_flip:
                        quad = quad[::-1]
                    face = bm.faces.new(quad)
                    u_a, u_b = ou + du * k / across, ou + du * (k + 1) / across
                    v_a, v_b = ov + dv * (1 - r / (len(rows) - 1)), ov + dv * (1 - (r + 1) / (len(rows) - 1))
                    paint(face, uv, day, night, ((u_a, v_a), (u_b, v_a), (u_b, v_b), (u_a, v_b)), (0.9, 0.9, 0.86, 0.86))
                    flap_faces.append(face)
        # thickness around the lip and the sides. The hinge stays open against the body.
        ou, ov = 0.02, 0.04
        for k in range(across):
            face = bm.faces.new((outer[-1][k], inner[-1][k], inner[-1][k + 1], outer[-1][k + 1]))
            paint(face, uv, day, night, ((ou, ov), (ou + 0.04, ov), (ou + 0.04, ov + 0.03), (ou, ov + 0.03)), (0.7,) * 4)
            flap_faces.append(face)
        for side in (0, across):
            for r in range(len(profile) - 1):
                order = (outer[r][side], outer[r + 1][side], inner[r + 1][side], inner[r][side])
                if side == 0:
                    order = order[::-1]
                face = bm.faces.new(order)
                paint(face, uv, day, night, ((ou, ov), (ou, ov + 0.05), (ou + 0.02, ov + 0.05), (ou + 0.02, ov)), (0.66,) * 4)
                flap_faces.append(face)

        # Buckle frame on the flap, and the short strap it closes.
        buckle_z = z1 - 0.132
        buckle_y = y_front - 0.001
        leather = (0.02, 0.02, 0.53, 0.14)
        brass = (0.60, 0.02, 0.32, 0.16)
        add_box(bm, uv, day, night, (cx - 0.007, body_front - 0.001, buckle_z - 0.058), (cx + 0.007, body_front + 0.004, buckle_z - 0.006), leather, 0.74, 640, BAG_TEX)
        for lo, hi in (
            ((cx - 0.016, buckle_y - 0.003, buckle_z + 0.009), (cx + 0.016, buckle_y + 0.003, buckle_z + 0.015)),
            ((cx - 0.016, buckle_y - 0.003, buckle_z - 0.015), (cx + 0.016, buckle_y + 0.003, buckle_z - 0.009)),
            ((cx - 0.016, buckle_y - 0.003, buckle_z - 0.009), (cx - 0.010, buckle_y + 0.003, buckle_z + 0.009)),
            ((cx + 0.010, buckle_y - 0.003, buckle_z - 0.009), (cx + 0.016, buckle_y + 0.003, buckle_z + 0.009)),
            ((cx - 0.002, buckle_y - 0.001, buckle_z - 0.012), (cx + 0.002, buckle_y + 0.002, buckle_z + 0.012)),
        ):
            add_box(bm, uv, day, night, lo, hi, brass, 0.98, 640, BAG_TEX)

        # Shoulder strap: a ribbon over the top, anchors just behind the side seams.
        def strap_points():
            pts = []
            steps = 8
            for s in range(steps + 1):
                t = s / steps
                # anchors on the upper sides, arch toward the back so it reads as a shoulder strap
                x = x0 + 0.02 + (x1 - x0 - 0.04) * t
                y = (body_front + y_back) * 0.5 + 0.012 + math.sin(math.pi * t) * 0.018
                z = z1 - 0.012 + math.sin(math.pi * t) * 0.046
                pts.append(Vector((x, y, z)))
            return pts

        points = strap_points()
        frames = []
        width, thick = 0.016, 0.0045
        for i, p in enumerate(points):
            tangent = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)])
            if tangent.length < 1e-6:
                tangent = Vector((1, 0, 0))
            tangent.normalize()
            side = tangent.cross(Vector((0, 0, 1)))
            if side.length < 1e-4:
                side = Vector((0, 1, 0))
            side.normalize()
            up = side.cross(tangent).normalized()
            hw, ht = width * 0.5, thick * 0.5
            frames.append([
                bm.verts.new(p + side * hw + up * ht),
                bm.verts.new(p - side * hw + up * ht),
                bm.verts.new(p - side * hw - up * ht),
                bm.verts.new(p + side * hw - up * ht),
            ])
        strap_faces = []
        ou, ov, du, dv = leather
        for i in range(len(frames) - 1):
            for k in range(4):
                nxt = (k + 1) % 4
                face = bm.faces.new((frames[i][k], frames[i][nxt], frames[i + 1][nxt], frames[i + 1][k]))
                u_a = ou + du * i / (len(frames) - 1)
                u_b = ou + du * (i + 1) / (len(frames) - 1)
                paint(face, uv, day, night, ((u_a, ov), (u_a, ov + dv * 0.35), (u_b, ov + dv * 0.35), (u_b, ov)), (0.72,) * 4)
                strap_faces.append(face)
        for frame, flip in ((frames[0], True), (frames[-1], False)):
            order = (0, 3, 2, 1) if flip else (0, 1, 2, 3)
            face = bm.faces.new(tuple(frame[k] for k in order))
            paint(face, uv, day, night, ((ou, ov), (ou + 0.04, ov), (ou + 0.04, ov + 0.03), (ou, ov + 0.03)), (0.6,) * 4)
            strap_faces.append(face)
        recalc(bm, strap_faces)
        # leather keepers where the strap meets the bag
        for x in (x0 + 0.012, x1 - 0.028):
            add_box(
                bm, uv, day, night,
                (x, (body_front + y_back) * 0.5 - 0.004, z1 - 0.022),
                (x + 0.016, (body_front + y_back) * 0.5 + 0.012, z1 - 0.004),
                leather, 0.7, 640, BAG_TEX,
            )

        centre = Vector(((x0 + x1) * 0.5, (y_front + y_back) * 0.5, (z0 + z1) * 0.5))
        half = Vector(((x1 - x0) * 0.5, (y_back - y_front) * 0.5, (z1 - z0) * 0.5))
        return finish("small_bag", bm, bag_png, "small_bag", [(centre, half)])

    def build_radio():
        """A rugged handheld: tapered shell, battery step and belt clip at the back, grille and keypad on the
        front, PTT on the left, jack cover on the right, a rubber-duck antenna and two knobs on top."""
        import json

        fresh()
        bm = bmesh.new()
        uv, day, night = layers(bm)
        polys = []

        def dominant(nrm):
            ax = max(range(3), key=lambda i: abs(nrm[i]))
            return (("left", "right"), ("bottom", "top"), ("back", "front"))[ax][1 if nrm[ax] > 0 else 0]

        def to_uv(px):
            return (px[0] / RADIO_TEX, 1.0 - px[1] / RADIO_TEX)

        def assign(face, uvs):
            face.normal_update()
            nrm = face.normal
            light = max(0.55, min(0.94, 0.74 + 0.14 * nrm.z + 0.10 * nrm.y))
            paint(face, uv, day, night, uvs, (light,) * len(uvs))
            polys.append([(round(a, 5), round(b, 5)) for a, b in uvs])

        def project(face, pic=None):
            face.normal_update()
            pic = pic or dominant(face.normal)
            assign(face, [to_uv(radio_px(pic, loop.vert.co)) for loop in face.loops])

        def strip(face, name, centre, h0, h1):
            """Side of a cylinder around +Y through centre (x, z): u goes round, v goes up."""
            x0, y0, x1, y1 = RADIO_STRIPS[name]
            fr = []
            for loop in face.loops:
                co = loop.vert.co
                dx, dz = co.x - centre[0], co.z - centre[1]
                fr.append(None if math.hypot(dx, dz) < 1e-6 else (math.atan2(dz, dx) / (2 * math.pi)) % 1.0)
            known = [f for f in fr if f is not None]
            if max(known) - min(known) > 0.5:
                fr = [None if f is None else (f + 1.0 if f < 0.5 else f) for f in fr]
                known = [f for f in fr if f is not None]
            mean = sum(known) / len(known)
            uvs = []
            for f, loop in zip(fr, face.loops):
                t = min(1.0, max(0.0, (loop.vert.co.y - h0) / (h1 - h0)))
                uvs.append(to_uv((x0 + (x1 - x0) * (mean if f is None else f), y1 - (y1 - y0) * t)))
            assign(face, uvs)

        def loft(rings, apex=None):
            """Bands between rings, the first ring capped, the last capped or fanned to an apex."""
            vs = [[bm.verts.new(p) for p in ring] for ring in rings]
            bands = []
            for a, b in zip(vs, vs[1:]):
                m = len(a)
                bands.append([bm.faces.new((a[i], a[(i + 1) % m], b[(i + 1) % m], b[i])) for i in range(m)])
            cap0 = bm.faces.new(vs[0])
            cap1, fan = None, []
            if apex is None:
                cap1 = bm.faces.new(vs[-1][::-1])
            else:
                tip = bm.verts.new(apex)
                m = len(vs[-1])
                fan = [bm.faces.new((vs[-1][i], vs[-1][(i + 1) % m], tip)) for i in range(m)]
            faces = [f for row in bands for f in row] + [cap0] + ([cap1] if cap1 else []) + fan
            bmesh.ops.recalc_face_normals(bm, faces=faces)
            return bands, cap0, cap1, fan

        def housing_ring(y, inset):
            t = taper(y) + inset
            xl, xr = H_X0 + t, H_X1 - t
            zb, zf = H_ZB + inset, H_ZF - inset
            cfx, cfz = max(H_CF[0] - inset, 0.0012), max(H_CF[1] - inset, 0.0008)
            cbx, cbz = max(H_CB[0] - inset, 0.0008), max(H_CB[1] - inset, 0.0006)
            return [Vector(p) for p in (
                (xl, y, zb + cbz), (xl + cbx, y, zb), (xr - cbx, y, zb), (xr, y, zb + cbz),
                (xr, y, zf - cfz), (xr - cfx, y, zf), (xl + cfx, y, zf), (xl, y, zf - cfz),
            )]

        def battery_ring(y, inset):
            t = taper(y) + B_INSET + inset
            xl, xr = H_X0 + t, H_X1 - t
            z0, z1 = B_Z0 + inset, H_ZB + 0.001
            cx, cz = max(0.003 - inset, 0.001), max(0.002 - inset, 0.0007)
            return [Vector(p) for p in ((xl, y, z1), (xl, y, z0 + cz), (xl + cx, y, z0), (xr - cx, y, z0), (xr, y, z0 + cz), (xr, y, z1))]

        def outline(a0, b0, a1, b1, c):
            return [(a0 + c, b0), (a1 - c, b0), (a1, b0 + c), (a1, b1 - c), (a1 - c, b1), (a0 + c, b1), (a0, b1 - c), (a0, b0 + c)]

        def plate(axis, rect, h0, h1, c, bevel, pic, full):
            """Chamfered block standing on a face. axis x: (a, b) = (y, z); y: (x, z); z: (x, y). Its height runs
            from h0 (buried) to h1; a thin one (full=False) is all chamfer."""
            a0, b0, a1, b1 = rect

            def at(a, b, h):
                return Vector((h, a, b)) if axis == "x" else Vector((a, h, b)) if axis == "y" else Vector((a, b, h))

            sgn = 1.0 if h1 > h0 else -1.0
            rings = [[at(a, b, h0) for a, b in outline(a0, b0, a1, b1, c)]]
            if full:
                rings.append([at(a, b, h1 - sgn * bevel) for a, b in outline(a0, b0, a1, b1, c)])
            rings.append([at(a, b, h1) for a, b in outline(a0 + bevel, b0 + bevel, a1 - bevel, b1 - bevel, max(c - bevel * 0.5, 0.0004))])
            bands, cap0, cap1, _fan = loft(rings)
            for row in bands[:-1]:
                for f in row:
                    project(f)
            for f in bands[-1]:
                project(f, pic)
            project(cap1, pic)
            project(cap0)

        def circle(cx, cz, r, y, segs, phase):
            return [Vector((cx + math.cos(phase + 2 * math.pi * i / segs) * r, y, cz + math.sin(phase + 2 * math.pi * i / segs) * r)) for i in range(segs)]

        # shell: bevelled bottom, the taper, straight top, bevelled top
        bands, cap0, cap1, _ = loft([housing_ring(y, i) for y, i in (
            (R_Y0, 0.003), (R_Y0 + 0.002, 0.0), (H_TAPER_TOP, 0.0), (R_Y1 - 0.002, 0.0), (R_Y1, 0.0028),
        )])
        for f in [f for row in bands for f in row] + [cap0, cap1]:
            project(f)
        # battery pack, proud of the lower back
        bands, cap0, cap1, _ = loft([battery_ring(y, i) for y, i in (
            (R_Y0 + 0.0008, 0.002), (R_Y0 + 0.0022, 0.0), (B_Y1 - 0.0012, 0.0), (B_Y1, 0.0016),
        )])
        for f in [f for row in bands for f in row] + [cap0, cap1]:
            project(f)
        # raised parts
        plate("z", CLIP, B_Z0 + 0.0004, R_Z0 + 0.0008, 0.003, 0.0008, "back", True)
        plate("z", HINGE, B_Z0 + 0.0004, R_Z0, 0.002, 0.0008, "back", True)
        plate("z", GRILLE, H_ZF - 0.0005, R_Z1, 0.004, 0.0012, "front", False)
        plate("z", BEZEL, H_ZF - 0.0005, R_Z1 - 0.0003, 0.004, 0.0010, "front", False)
        plate("x", PTT, H_X0 + 0.0015, R_X0, 0.003, 0.0010, "left", True)
        plate("x", MONITOR, H_X0 + 0.0022, R_X0 + 0.0012, 0.002, 0.0008, "left", False)
        plate("x", JACK, H_X1 - 0.0015, R_X1, 0.0025, 0.0010, "right", False)
        plate("y", (EMERG[0], EMERG[1], EMERG[2], EMERG[3]), R_Y1 - 0.001, R_Y1 + 0.0035, 0.0015, 0.0008, "top", True)
        # knobs: knurled side, chamfered cap
        for (kx, kz, kr, kh), segs in ((KNOB_CH, 10), (KNOB_VOL, 8)):
            y0, y1 = R_Y1 - 0.001, R_Y1 + kh - 0.0012
            bands, cap0, cap1, _ = loft([circle(kx, kz, kr, y0, segs, 0.0), circle(kx, kz, kr, y1, segs, 0.0), circle(kx, kz, kr - 0.0012, R_Y1 + kh, segs, 0.0)])
            for f in bands[0]:
                strip(f, "knob", (kx, kz), y0, y1)
            for f in bands[1] + [cap1]:
                project(f, "top")
            project(cap0)
        # rubber-duck antenna on its collar
        segs = 8
        rings = [circle(ANT[0], ANT[1], r, R_Y1 + h, segs, math.pi / segs) for h, r in ANT_PROFILE]
        bands, cap0, _cap1, fan = loft(rings, apex=Vector((ANT[0], R_Y1 + ANT_TIP, ANT[1])))
        for f in bands[0]:
            strip(f, "collar", ANT, R_Y1 + ANT_PROFILE[0][0], R_Y1 + ANT_PROFILE[1][0])
        for f in bands[1]:
            project(f, "top")
        for row in bands[2:]:
            for f in row:
                strip(f, "duck", ANT, R_Y1 + ANT_PROFILE[2][0], R_Y1 + ANT_TIP)
        for f in fan:
            strip(f, "duck", ANT, R_Y1 + ANT_PROFILE[2][0], R_Y1 + ANT_TIP)
        project(cap0)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        Path(radio_png).with_name("walkie_talkie_uv.json").write_text(json.dumps(polys))

        lo = Vector((R_X0, R_Y0, R_Z0))
        hi = Vector((R_X1, R_Y1 + 0.070, R_Z1))
        centre = (lo + hi) * 0.5
        half = (hi - lo) * 0.5
        return finish("walkie_talkie", bm, radio_png, "walkie_talkie", [(centre, half)])

    bag = build_bag()
    if preview:
        render_pair(bag, "satchel", "satchel.txd", "bag", 0.42, preview_p, refs_p)
    radio = build_radio()
    if preview:
        render_pair(radio, "mobile1993b", "mobile93b.txd", "walkie", 0.18, preview_p, refs_p)


def render_pair(new_obj, ref_dff, ref_txd, tag, shift_x, preview: Path, refs: Path) -> None:
    """Reference on the left, the new model on the right, same scale, four views."""
    import bpy
    from mathutils import Vector

    from DragonFF.ops import dff_importer, txd_importer

    images = txd_importer.import_txd({"file_name": str(refs / ref_txd), "skip_mipmaps": True, "pack": True}).images
    images = {k.lower(): v for k, v in images.items()}
    before = set(bpy.data.objects)
    dff_importer.import_dff({
        "file_name": str(refs / f"{ref_dff}.dff"),
        "txd_images": images,
        "image_ext": None,
        "connect_bones": False,
        "use_mat_split": True,
        "remove_doubles": False,
        "create_backfaces": False,
        "group_materials": False,
        "import_normals": False,
        "materials_naming": "DEFAULT",
        "hide_damage_parts": False,
    })
    imported = [o for o in bpy.data.objects if o not in before]
    for obj in imported:
        if obj.type != "MESH":
            continue
        for slot in obj.material_slots:
            mat = slot.material
            if not mat or not mat.node_tree:
                continue
            for node in mat.node_tree.nodes:
                if node.type == "TEX_IMAGE" and not node.image and node.label and node.label.lower() in images:
                    node.image = images[node.label.lower()][0]
    new_obj.location.x += shift_x
    scn = bpy.context.scene
    try:
        scn.render.engine = "BLENDER_EEVEE"
    except TypeError:
        scn.render.engine = "BLENDER_EEVEE_NEXT"
    scn.render.resolution_x = 1200
    scn.render.resolution_y = 900
    scn.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("preview_" + tag)
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.56, 0.54, 1)
    scn.world = world
    meshes = [o for o in (imported + [new_obj]) if o.type == "MESH"]
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centre = (lo + hi) * 0.5
    span = max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z) * 1.28
    for name, loc, energy in (("key", (2.4, -2.6, 2.4), 160), ("fill", (-2.6, -1.4, 1.2), 60), ("rim", (0.4, 3.0, 1.6), 80)):
        light = bpy.data.lights.new(tag + name, "AREA")
        light.energy = energy
        light.size = 1.6
        obj = bpy.data.objects.new(tag + name, light)
        obj.location = loc
        scn.collection.objects.link(obj)
        obj.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    cam = bpy.data.objects.new(tag + "_cam", bpy.data.cameras.new(tag + "_cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = span
    cam.data.clip_start = 0.01
    cam.data.clip_end = 40
    scn.collection.objects.link(cam)
    scn.camera = cam
    views = {
        "front": Vector((0.0, -1.0, 0.12)),
        "back": Vector((0.0, 1.0, 0.12)),
        "side": Vector((1.0, 0.05, 0.10)),
        "threequarter": Vector((0.82, -0.62, 0.42)),
    }
    for view, direction in views.items():
        d = direction.normalized()
        cam.location = centre + d * 4.0
        cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
        scn.render.filepath = str(preview / f"{tag}_{view}.png")
        bpy.ops.render.render(write_still=True)
        print(f"make_carry_gear: rendered {tag}_{view}.png")
    # leave the scene clean enough that the next build starts from fresh() anyway
    for obj in imported:
        bpy.data.objects.remove(obj, do_unlink=True)


def main(argv: list[str] | None = None) -> int:
    import argparse

    from tools.extract_ped_models import find_blender

    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--preview", type=Path, help="write four comparison renders of each model into this directory")
    ap.add_argument("--refs", type=Path, default=WORK, help="folder with the extracted vanilla dff and txd")
    ap.add_argument("--blender", help="blender.exe")
    args = ap.parse_args(argv)
    work = WORK
    work.mkdir(parents=True, exist_ok=True)
    bag_png, radio_png = work / "small_bag.png", work / "walkie_talkie.png"
    _paint_bag(bag_png)
    _paint_radio(radio_png)
    _write_txd(FILES / "small_bag.txd", "small_bag", bag_png)
    _write_txd(FILES / "walkie_talkie.txd", "walkie_talkie", radio_png)
    blender = find_blender(args.blender) or Path(r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")
    preview = args.preview or work
    preview.mkdir(parents=True, exist_ok=True)
    cmd = [
        str(blender), "-b", "--python", str(Path(__file__).resolve()), "--",
        str(FILES), str(bag_png), str(radio_png), str(preview), str(args.refs),
    ]
    res = subprocess.run(cmd, capture_output=True, text=True)
    lines = [ln for ln in (res.stdout + res.stderr).splitlines() if "make_carry_gear" in ln or "Error" in ln or "Traceback" in ln or "Error:" in ln]
    print("\n".join(lines))
    if res.returncode != 0:
        tail = (res.stdout + res.stderr)[-4000:]
        print(tail)
        return res.returncode
    guide = work / "walkie_talkie_uv_guide.png"
    _radio_uv_guide(radio_png, work / "walkie_talkie_uv.json", guide)
    print(f"make_carry_gear: UV layout guide {guide}")
    return 0


if __name__ == "__main__":
    if "--" in sys.argv:
        rest = sys.argv[sys.argv.index("--") + 1 :]
        _build_in_blender(*rest)
    else:
        sys.exit(main())
