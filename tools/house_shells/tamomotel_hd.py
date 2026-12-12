"""Swaps the reviewed high-resolution repaints into the Redsands East motel shell's dictionary,
house_shell/files/tamomotel1.txd, in place: every texture with a PNG in tools/data/tamomotel_hd/hd/ (by name, case
ignored) becomes a DXT1 native with a full mip chain, every other texture stays as it is. Re-run it after
prep_tamomotel rewrites the TXD; an HD texture the TXD does not hold (yet) is only reported.

    python -m tools.house_shells.tamomotel_hd                                  # rewrite the TXD
    python -m tools.house_shells.tamomotel_hd --max 256                        # same, no texture above 256x256
    python -m tools.house_shells.tamomotel_hd accept NAME --image GEN.png      # register one generated repaint
    python -m tools.house_shells.tamomotel_hd photo NAME --image GEN.png       # register one photoreal remake
    python -m tools.house_shells.tamomotel_hd --set photo                      # rewrite the TXD from photo/

`accept` turns an image-generation result (the original enlarged into a 992px tile on a 1024 magenta frame, repainted;
tools/data/tamomotel_hd/provenance.json holds each prompt) into hd/NAME.png: crops the painted rectangle inside the
magenta frame, resamples it to the target size, pulls its low frequencies back onto the original's (so palette, values
and every feature's place stay the original's and only the detail is new), clears magenta that bled in from the frame,
re-joins the edges of the axes the original tiles along, and records the hashes and the measured drift.

`photo` registers a photographic remake (the same framed reference, but the look free to change) into photo/NAME.png
without the low-frequency pull-back that kept the repaints close to the blurry originals: the crop, the frame clean-up,
an optional colour-mean pull toward the original (--mean, a weight), drift measured over the whole image and per block
(a layout texture whose features moved more than --max-drift original pixels is refused), a seamless wrap on the axes
it tiles along (the wrap blended in from a copy rolled by --roll, by default half the size, so a grid whose period
divides that keeps its lines), and the original's alpha for textures that have one. The TXD takes the photo set with
--set photo: an image with alpha becomes DXT5, every other one DXT1.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from tools.extract_samp_models import txd_natives
from tools.make_vending import chunk
from tools.ped_hd import native_name
from tools.vehicle_wheel_hd import dds_bytes

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "tools" / "data" / "tamomotel_hd"
HD = DATA / "hd"
PHOTO = DATA / "photo"
ORIGINALS = DATA / "originals"
PROVENANCE = DATA / "provenance.json"
TXD = ROOT / "resources" / "[scavengesurvive]" / "house_shell" / "files" / "tamomotel1.txd"


def native(name: str, image: Image.Image) -> bytes:
    """D3D9 native with a mip chain down to 1x1, trilinear, wrap U/V (as tools/marquis_cabin/hd.py): DXT1 565, or
    DXT5 when the image has alpha below 255 anywhere."""
    alpha = image.mode == "RGBA" and image.getchannel("A").getextrema() != (255, 255)
    image = image.convert("RGBA" if alpha else "RGB")
    fmt = "DXT5" if alpha else "DXT1"
    dds = dds_bytes(image, fmt)
    levels = struct.unpack_from("<I", dds, 28)[0]
    width, height = image.size
    head = struct.pack("<II32s32sI4sHHBBBB", 9, 0x1106, name.encode("ascii"), b"", 0x8300 if alpha else 0x8200,
                       fmt.encode("ascii"), width, height, 16, levels, 4, 0x09 if alpha else 0x08)
    body, offset = bytearray(head), 128
    for _ in range(levels):
        size = ((width + 3) // 4) * ((height + 3) // 4) * (16 if alpha else 8)
        body += struct.pack("<I", size) + dds[offset:offset + size]
        offset += size
        width, height = max(1, width // 2), max(1, height // 2)
    if offset != len(dds) or levels != max(image.size).bit_length():
        raise ValueError(f"{name}: invalid DDS mip chain")
    return chunk(0x15, chunk(1, bytes(body)) + chunk(3, b""))


def apply(cap: int | None = None, folder: Path = HD) -> int:
    hd = {p.stem.lower(): p for p in folder.glob("*.png")}
    before = TXD.read_bytes()
    _version, device, natives = txd_natives(before)
    out, done = [], []
    for n in natives:
        name = native_name(n)
        src = hd.pop(name.lower(), None)
        if src is not None:
            with Image.open(src) as im:
                im = im.convert("RGBA") if "A" in im.getbands() else im.convert("RGB")
                if cap and max(im.size) > cap:
                    im = im.resize((cap * im.width // max(im.size), cap * im.height // max(im.size)),
                                                  Image.Resampling.LANCZOS)
                n = native(name, im)
            done.append(name)
        out.append(n)
    data = chunk(0x16, chunk(1, struct.pack("<HH", len(out), device)) + b"".join(out) + chunk(3, b""))
    TXD.write_bytes(data)
    print(f"{TXD.name}: {len(done)} of {len(out)} textures from {folder.name}/, {len(before):,} -> {len(data):,} bytes")
    if hd:
        print(f"not in the TXD (left for later): {', '.join(sorted(hd))}")
    return 0


# ------------------------------------------------------------------------------------------------------ accept


def _blur(a: np.ndarray, sigma: float, wrap: tuple[bool, bool]) -> np.ndarray:
    """Gaussian blur of an HxWxC array through the FFT; an axis that does not wrap is reflect-padded first."""
    pad = int(3 * sigma) + 1
    py, px = (0 if wrap[0] else pad), (0 if wrap[1] else pad)
    b = np.pad(a, ((py, py), (px, px), (0, 0)), mode="reflect")
    fy = np.fft.fftfreq(b.shape[0])[:, None]
    fx = np.fft.fftfreq(b.shape[1])[None, :]
    g = np.exp(-2 * (np.pi * sigma) ** 2 * (fy ** 2 + fx ** 2))[..., None]
    r = np.real(np.fft.ifft2(np.fft.fft2(b, axes=(0, 1)) * g, axes=(0, 1)))
    return r[py:py + a.shape[0], px:px + a.shape[1]]


def _drift(a: np.ndarray, b: np.ndarray) -> tuple[float, float]:
    """Shift (dy, dx) of b against a in pixels, by phase correlation of their luminance gradients."""
    def grad(x):
        lum = x.mean(axis=2)
        return np.hypot(np.diff(lum, axis=0)[:, :-1], np.diff(lum, axis=1)[:-1, :])
    ga, gb = grad(a), grad(b)
    cross = np.fft.fft2(ga) * np.conj(np.fft.fft2(gb))
    corr = np.real(np.fft.ifft2(cross / (np.abs(cross) + 1e-9)))
    dy, dx = np.unravel_index(np.argmax(corr), corr.shape)
    h, w = corr.shape
    return float(-(dy if dy <= h // 2 else dy - h)), float(-(dx if dx <= w // 2 else dx - w))


def _join(a: np.ndarray, ref: np.ndarray, axis: int) -> np.ndarray:
    """Makes the two edges of `axis` meet as the original's do: the (smoothed) step across the wrap that the repaint
    adds to the original's own is spread over an eighth of the size."""
    n = a.shape[axis]
    band = max(4, n // 8)
    k = max(2, n // 128)  # a few rows/columns each side, so pixel noise does not streak across the band

    def wrap_step(x):
        first = np.take(x, range(k), axis=axis).mean(axis=axis, keepdims=True)
        return np.take(x, range(n - k, n), axis=axis).mean(axis=axis, keepdims=True) - first

    step = _blur(wrap_step(a) - wrap_step(ref), n / 64, (True, True))  # smoothed along the edge
    t = np.arange(n, dtype=float)
    ramp = np.clip(1 - t / band, 0, 1) - np.clip(1 - (n - 1 - t) / band, 0, 1)  # +1 at the start, -1 at the end
    shape = [1, 1, 1]
    shape[axis] = n
    return a + 0.5 * step * ramp.reshape(shape)


def accept(name: str, image: Path, target: int, tile: str, sigma_px: float, codex: dict | None = None) -> None:
    prov = json.loads(PROVENANCE.read_text(encoding="utf-8"))
    entry = prov["textures"][name]
    original = ORIGINALS / f"{name}.png"
    with Image.open(original) as im:
        orig = im.convert("RGB")
    with Image.open(image) as im:
        gen = np.asarray(im.convert("RGB")).astype(float)
    magenta = (gen[..., 0] > 170) & (gen[..., 2] > 170) & (gen[..., 1] < 110)
    rows = np.where((~magenta).mean(axis=1) > 0.5)[0]
    cols = np.where((~magenta).mean(axis=0) > 0.5)[0]
    top, bottom, left, right = int(rows[0]), int(rows[-1]) + 1, int(cols[0]), int(cols[-1]) + 1
    # the outermost generated row/column on each side carries the frame's fringe: leave it out
    top, bottom, left, right = top + 1, bottom - 1, left + 1, right - 1
    crop = Image.fromarray(gen[top:bottom, left:right].astype(np.uint8)).resize((target, target), Image.Resampling.LANCZOS)
    a = np.asarray(crop).astype(float)
    ref = np.asarray(orig.resize((target, target), Image.Resampling.LANCZOS)).astype(float)
    wrap = ("y" in tile, "x" in tile)
    # magenta bled in from the frame: pixels far more magenta than the original there, refilled from the original
    tint = np.minimum(a[..., 0] - a[..., 1], a[..., 2] - a[..., 1]) - np.minimum(ref[..., 0] - ref[..., 1], ref[..., 2] - ref[..., 1])
    bled = tint > 40
    a[bled] = ref[bled]
    # and the generated pixels just inside the frame are off in tint and lightness: the outer two or so rows/columns
    # become the generated detail mirrored from just inside, plus the original's own difference between them (so a
    # line the original draws on its edge stays)
    e = max(2, target // 512)
    m = np.arange(2 * e - 1, e - 1, -1)  # e..2e-1 mirrored onto 0..e-1
    for flip in (False, True):
        if flip:
            a, ref = a[::-1, ::-1], ref[::-1, ::-1]
        a[:e] = a[m] + ref[:e] - ref[m]
        a[:, :e] = a[:, m] + ref[:, :e] - ref[:, m]
        if flip:
            a, ref = a[::-1, ::-1].copy(), ref[::-1, ::-1].copy()
    dy, dx = _drift(ref, a)
    scale = target / orig.width
    sigma = sigma_px * scale  # in target pixels, sigma_px in original pixels
    a = a + _blur(ref - a, sigma, wrap)
    for axis, on in ((0, wrap[0]), (1, wrap[1])):
        if on:
            a = _join(a, ref, axis)
    out = Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8))
    HD.mkdir(parents=True, exist_ok=True)
    out.save(HD / f"{name}.png", optimize=True)
    sha = lambda p: hashlib.sha256(Path(p).read_bytes()).hexdigest()
    entry.update({
        "generated_sha256": sha(image),
        "generated_size": [int(gen.shape[1]), int(gen.shape[0])],
        "painted_rect": [left, top, right, bottom],
        "hd_size": [target, target],
        "hd_sha256": sha(HD / f"{name}.png"),
        "tiles": tile or "none",
        "lowpass_sigma_original_px": sigma_px,
        "magenta_pixels_refilled": int(bled.sum()),
        "drift_original_px": [round(dy / scale, 2), round(dx / scale, 2)],
        **({"codex": codex} if codex else {}),
    })
    PROVENANCE.write_text(json.dumps(prov, indent=2) + "\n", encoding="utf-8")
    print(f"{name}: {target}px, drift {dy / scale:+.2f},{dx / scale:+.2f} original px, {int(bled.sum())} magenta px refilled")

# ------------------------------------------------------------------------------------------------------- photo


def _frame_crop(gen: np.ndarray) -> tuple[int, int, int, int]:
    """The rectangle inside the magenta frame, minus the frame's one-pixel fringe (the whole image when it has none)."""
    magenta = (gen[..., 0] > 170) & (gen[..., 2] > 170) & (gen[..., 1] < 110)
    rows = np.where((~magenta).mean(axis=1) > 0.5)[0]
    cols = np.where((~magenta).mean(axis=0) > 0.5)[0]
    return int(rows[0]) + 1, int(rows[-1]), int(cols[0]) + 1, int(cols[-1])


def _drift_near(a: np.ndarray, b: np.ndarray, reach: int) -> tuple[float, float]:
    """As _drift, but the peak is looked for only within `reach` pixels (a repeating pattern, such as blinds, has
    peaks a period away)."""
    def grad(x):
        lum = x.mean(axis=2)
        return np.hypot(np.diff(lum, axis=0)[:, :-1], np.diff(lum, axis=1)[:-1, :])
    ga, gb = grad(a), grad(b)
    ga, gb = ga - ga.mean(), gb - gb.mean()
    cross = np.fft.fft2(ga) * np.conj(np.fft.fft2(gb))
    corr = np.fft.fftshift(np.real(np.fft.ifft2(cross / (np.abs(cross) + 1e-9))))
    cy, cx = corr.shape[0] // 2, corr.shape[1] // 2
    win = corr[cy - reach:cy + reach + 1, cx - reach:cx + reach + 1]
    dy, dx = np.unravel_index(np.argmax(win), win.shape)
    return float(-(dy - reach)), float(-(dx - reach))


def _block_drift(ref: np.ndarray, a: np.ndarray, scale: float, n: int = 4) -> list[tuple[int, int, float, float, float]]:
    """Drift per block of an n x n grid, both blurred by one original pixel so only the features register, for the
    blocks whose original has edges enough (the busiest two thirds), looked for within 8 original pixels:
    (row, col, dy, dx, edge share)."""
    ref = _blur(ref, scale, (False, False))
    a = _blur(a, scale, (False, False))
    reach = int(8 * scale)
    h, w = ref.shape[0] // n, ref.shape[1] // n
    lum = ref.mean(axis=2)
    energy = np.hypot(*np.gradient(lum))
    blocks = [(r, c, float(energy[r * h:(r + 1) * h, c * w:(c + 1) * w].mean())) for r in range(n) for c in range(n)]
    floor = sorted(e for _, _, e in blocks)[len(blocks) // 3]
    total = sum(e for _, _, e in blocks)
    out = []
    for r, c, e in blocks:
        if e < floor or e <= 0:
            continue
        sl = (slice(r * h, (r + 1) * h), slice(c * w, (c + 1) * w))
        dy, dx = _drift_near(ref[sl], a[sl], reach)
        out.append((r, c, dy, dx, e / total))
    return out


def _seamless(a: np.ndarray, axis: int, band: int, roll: int) -> np.ndarray:
    """Makes `axis` wrap: within `band` of each edge the image fades into a copy rolled by `roll` along it, whose edge
    rows are the image's own continuous interior."""
    n = a.shape[axis]
    rolled = np.roll(a, roll, axis=axis)
    t = np.arange(n, dtype=float)
    d = np.minimum(t, n - 1 - t)  # distance to the nearer edge
    w = np.clip(d / band, 0, 1)
    w = w * w * (3 - 2 * w)  # smoothstep
    shape = [1, 1, 1]
    shape[axis] = n
    w = w.reshape(shape)
    return a * w + rolled * (1 - w)


def _seam_score(a: np.ndarray, axis: int) -> float:
    """Mean step across the wrap over the mean step between neighbouring interior rows/columns (1 = invisible)."""
    step = np.abs(np.diff(a, axis=axis)).mean()
    wrap = np.abs(np.take(a, [0], axis=axis) - np.take(a, [-1], axis=axis)).mean()
    return float(wrap / max(step, 1e-6))


def photo(name: str, image: Path, target: int, tile: str, mean: float, max_drift: float | None, roll: float,
          meta: dict, force: bool = False, dry: bool = False, seam: str = "roll") -> bool:
    prov = json.loads(PROVENANCE.read_text(encoding="utf-8"))
    section = prov.setdefault("photo", {"textures": {}})
    original = ORIGINALS / f"{name}.png"
    with Image.open(original) as im:
        orig_rgba = im.convert("RGBA")
    orig = orig_rgba.convert("RGB")
    with Image.open(image) as im:
        gen = np.asarray(im.convert("RGB")).astype(float)
    top, bottom, left, right = _frame_crop(gen)
    crop = Image.fromarray(gen[top:bottom, left:right].astype(np.uint8)).resize((target, target), Image.Resampling.LANCZOS)
    a = np.asarray(crop).astype(float)
    ref = np.asarray(orig.resize((target, target), Image.Resampling.LANCZOS)).astype(float)
    # magenta from the frame bleeding into the edge rows: those pixels take the mirrored inside
    tint = np.minimum(a[..., 0] - a[..., 1], a[..., 2] - a[..., 1]) - np.minimum(ref[..., 0] - ref[..., 1], ref[..., 2] - ref[..., 1])
    e = max(2, target // 256)
    m = np.arange(2 * e - 1, e - 1, -1)
    for flip in (False, True):
        if flip:
            a = a[::-1, ::-1]
        a[:e] = a[m]
        a[:, :e] = a[:, m]
        if flip:
            a = a[::-1, ::-1].copy()
    bled = int((tint > 60).sum())
    scale = target / orig.width
    dy, dx = _drift(ref, a)
    blocks = _block_drift(ref, a, scale)
    worst = max([abs(dy), abs(dx)] + [max(abs(b[2]), abs(b[3])) for b in blocks]) / scale
    if mean:
        a = a + mean * (ref.mean(axis=(0, 1)) - a.mean(axis=(0, 1)))
    wrap = ("y" in tile, "x" in tile)
    seams = {}
    for axis, on in ((0, wrap[0]), (1, wrap[1])):
        if on:
            before = _seam_score(a, axis)
            if seam == "roll":
                a = _seamless(a, axis, max(8, target // 10), int(round(roll * target)))
            elif seam == "join":
                a = _join(a, ref, axis)
            seams["yx"[axis]] = [round(before, 2), round(_seam_score(a, axis), 2)]
    print(f"{name}: {target}px, drift {dy / scale:+.2f},{dx / scale:+.2f}, worst block {worst:.2f} original px"
          f" ({len(blocks)} blocks), {bled} magenta px, seams {seams or 'none'}")
    for r, c, by, bx, share in blocks:
        if max(abs(by), abs(bx)) / scale > 0.5:
            print(f"  block r{r} c{c}: {by / scale:+.2f},{bx / scale:+.2f} original px ({share:.0%} of the edges)")
    refused = max_drift is not None and worst > max_drift and not force
    if refused:
        print(f"  refused: features moved more than {max_drift} original px (--force to keep it anyway)")
    rgb = Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8))
    alpha = orig_rgba.getchannel("A")
    if alpha.getextrema() != (255, 255):
        rgb = rgb.convert("RGBA")
        rgb.putalpha(alpha.resize((target, target), Image.Resampling.LANCZOS))
    if dry:
        out = Path(meta.get("preview") or (image.parent / f"{image.stem}_photo.png"))
        rgb.save(out)
        print(f"  preview {out}")
        return not refused
    if refused:
        return False
    PHOTO.mkdir(parents=True, exist_ok=True)
    rgb.save(PHOTO / f"{name}.png", optimize=True)
    sha = lambda p: hashlib.sha256(Path(p).read_bytes()).hexdigest()
    section["textures"][name] = {
        **{k: v for k, v in meta.items() if k != "preview" and v is not None},
        "original_sha256": sha(original),
        "generated_sha256": sha(image),
        "generated_size": [int(gen.shape[1]), int(gen.shape[0])],
        "painted_rect": [left, top, right, bottom],
        "photo_size": [target, target],
        "photo_sha256": sha(PHOTO / f"{name}.png"),
        "tiles": tile or "none",
        "mean_pull": mean,
        "lowpass": "none",
        "seam": seam if tile else None,
        "seam_roll": roll if tile and seam == "roll" else None,
        "seam_score_before_after": seams or None,
        "magenta_pixels": bled,
        "drift_original_px": [round(dy / scale, 2), round(dx / scale, 2)],
        "worst_block_drift_original_px": round(worst, 2),
        "alpha": "original's" if rgb.mode == "RGBA" else "none",
    }
    PROVENANCE.write_text(json.dumps(prov, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return True


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = ap.add_subparsers(dest="cmd")
    ac = sub.add_parser("accept", help="register one generated repaint as hd/NAME.png")
    ac.add_argument("name")
    ac.add_argument("--image", type=Path, required=True)
    ac.add_argument("--size", type=int, help="target width and height (default: the provenance entry's)")
    ac.add_argument("--sigma", type=float, default=2.0, help="low-pass radius in original pixels")
    ac.add_argument("--model", help="the Codex model that made it (recorded)")
    ac.add_argument("--effort", default="xhigh", help="its reasoning effort (recorded)")
    ac.add_argument("--log", type=Path, help="the run's JSON record of candidates, prompts, problems and pick (recorded)")
    ph = sub.add_parser("photo", help="register one photoreal remake as photo/NAME.png")
    ph.add_argument("name")
    ph.add_argument("--image", type=Path, required=True)
    ph.add_argument("--size", type=int, help="target width and height (default: the hd provenance entry's)")
    ph.add_argument("--tile", help="axes it tiles along: x, y, xy or none (default: the hd provenance entry's)")
    ph.add_argument("--mean", type=float, default=0.0, help="weight of the pull of each channel's mean to the original's")
    ph.add_argument("--max-drift", type=float, help="refuse when a feature moved more than this (original px)")
    ph.add_argument("--roll", type=float, default=0.5, help="shift of the copy the wrap fades into, a share of the size")
    ph.add_argument("--seam", choices=("roll", "join", "none"), default="roll",
                    help="how a tiling axis is made to wrap: fade into a rolled copy (materials), the repaints' "
                         "low-frequency join (layouts, whose edge content must not move), or nothing")
    ph.add_argument("--force", action="store_true", help="keep it even past --max-drift")
    ph.add_argument("--dry", action="store_true", help="only measure and write a preview next to the image")
    ph.add_argument("--model", help="the ChatGPT model that made it (recorded)")
    ph.add_argument("--effort", help="its thinking effort (recorded)")
    ph.add_argument("--prompt", help="the prompt, or @FILE (recorded)")
    ph.add_argument("--decision", help="why it was kept (recorded)")
    ph.add_argument("--rejected", help="earlier candidates and why they were turned down (recorded)")
    ap.add_argument("--set", choices=("hd", "photo"), default="hd", help="which set the TXD takes (default: hd)")
    ap.add_argument("--max", type=int, help="largest width/height written to the TXD (the HD PNGs are downsized)")
    args = ap.parse_args(argv)
    if args.cmd == "accept":
        entry = json.loads(PROVENANCE.read_text(encoding="utf-8"))["textures"][args.name]
        codex = None
        if args.model or args.log:
            codex = {"model": args.model, "effort": args.effort}
            if args.log:
                codex.update(json.loads(args.log.read_text(encoding="utf-8")))
        accept(args.name, args.image, args.size or entry["target"], entry.get("tile", ""), args.sigma, codex)
        return 0
    if args.cmd == "photo":
        entry = json.loads(PROVENANCE.read_text(encoding="utf-8"))["textures"].get(args.name, {})
        prompt = args.prompt
        if prompt and prompt.startswith("@"):
            prompt = Path(prompt[1:]).read_text(encoding="utf-8").strip()
        tile = entry.get("tile", "") if args.tile is None else ("" if args.tile == "none" else args.tile)
        meta = {"tool": f"ChatGPT {args.model}" if args.model else None, "effort": args.effort, "prompt": prompt,
                "decision": args.decision, "rejected": args.rejected}
        ok = photo(args.name, args.image, args.size or entry.get("target", 512), tile, args.mean, args.max_drift,
                   args.roll, meta, args.force, args.dry, args.seam)
        return 0 if ok else 1
    return apply(args.max, PHOTO if args.set == "photo" else HD)


if __name__ == "__main__":
    sys.exit(main())
