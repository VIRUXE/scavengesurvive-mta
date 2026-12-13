// The dashboard's pictures: photographic material tiles and sprites from web/src/assets/dash/<name>.webp (built into the
// one script), each with a procedural stand-in drawn here so the page works before the art is in and never breaks
// without it. Everything is made once and cached; a picture that finishes loading calls the onArt listeners so the
// cached layers are drawn again with it.
//
// Materials (384 px tiles that wrap): vinyl, carbon, walnut, aluminium, olive, yellow, gelcoat, avionics, plastic.
// Sprites (squares cropped tight to the subject, the circle touching the edges): bezel_chrome and bezel_black (a ring
// between RING_BAND's shares of the half size, transparent inside and out), face_black and face_ivory (a round dial
// face), glass (reflections and dust on pure black, no alpha: drawn as light), hub (a black cap in a chrome ring),
// screw, barrel (the lock's chrome face with its keyway upright at rest, turned with the key). The keyed photographs
// may carry a green fringe at their alpha edge: it is taken out when they load (despill).
import { P } from "../palette";
import type { Rgb } from "../types";
import { css, mix, shade } from "./paint";

export type MaterialName = "vinyl" | "carbon" | "walnut" | "aluminium" | "olive" | "yellow" | "gelcoat" | "avionics" | "plastic";
export type SpriteName = "bezel_chrome" | "bezel_black" | "face_black" | "face_ivory" | "glass" | "hub" | "screw" | "barrel";
export type RingName = "bezel_chrome" | "bezel_black";

/** Where each ring sprite's band lies, inner and outer edge as shares of the sprite's half size. */
export const RING_BAND: Record<RingName, [number, number]> = { bezel_chrome: [0.848, 1], bezel_black: [0.84, 0.992] };
const RING_INNER: Record<RingName, number> = { bezel_chrome: RING_BAND.bezel_chrome[0], bezel_black: RING_BAND.bezel_black[0] };

const urls = import.meta.glob("../../assets/dash/*.webp", { eager: true, query: "?url", import: "default" }) as Record<string, string>;
const photos = new Map<string, CanvasImageSource & { width: number; height: number }>();
const listeners = new Set<() => void>();

for (const [path, url] of Object.entries(urls)) {
  const name = path.split("/").pop()!.replace(/\.webp$/, "");
  const img = new Image();
  img.onload = () => {
    photos.set(name, despill(img));
    tiles.delete(name);
    sprites.delete(name);
    rings.clear();
    for (const fn of listeners) fn();
  };
  img.src = url;
}

/** Calls fn whenever a picture has finished loading (the cached layers must be drawn again). */
export function onArt(fn: () => void) {
  listeners.add(fn);
  return () => listeners.delete(fn);
}

/** The photograph of `name` once loaded, else null. */
export function photo(name: string) {
  return photos.get(name) ?? null;
}

/** A keyed photograph without the green its edge kept from the screen it was cut from: where green stands above both
 * red and blue it is brought down to them, and a half-transparent pixel that was mostly green loses its alpha too.
 * Pictures with no alpha (the tiles, the glass) are taken as they are. */
function despill(img: HTMLImageElement) {
  const w = img.naturalWidth;
  const h = img.naturalHeight;
  const c = document.createElement("canvas");
  c.width = w;
  c.height = h;
  const g = c.getContext("2d", { willReadFrequently: true })!;
  g.drawImage(img, 0, 0);
  const data = g.getImageData(0, 0, w, h);
  const d = data.data;
  let alpha = false;
  for (let i = 3; i < d.length; i += 4)
    if (d[i] < 255) {
      alpha = true;
      break;
    }
  if (!alpha) return c;
  for (let i = 0; i < d.length; i += 4) {
    const top = Math.max(d[i], d[i + 2]);
    const over = d[i + 1] - top;
    if (over <= 0) continue;
    d[i + 1] = top;
    if (d[i + 3] < 255) d[i + 3] = Math.max(0, d[i + 3] - over * 2);
  }
  g.putImageData(data, 0, 0);
  return c;
}

// ---------------------------------------------------------------------------------------------------------------
// procedural stand-ins

function canvas(w: number, h = w): HTMLCanvasElement {
  const c = document.createElement("canvas");
  c.width = Math.max(1, Math.ceil(w));
  c.height = Math.max(1, Math.ceil(h));
  return c;
}

function ctx2d(c: HTMLCanvasElement) {
  return c.getContext("2d")!;
}

/** A seeded random source, so every stand-in looks the same on every load. */
export function rng(seed: number) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** Value noise that wraps on a square of `size` pixels, `cells` lattice cells across: a function of (x, y) -> 0..1. */
function wrapNoise(size: number, cells: number, seed: number) {
  const r = rng(seed);
  const lat = new Float32Array(cells * cells);
  for (let i = 0; i < lat.length; i++) lat[i] = r();
  const at = (i: number, j: number) => lat[(((j % cells) + cells) % cells) * cells + (((i % cells) + cells) % cells)];
  const s = (t: number) => t * t * (3 - 2 * t);
  return (x: number, y: number) => {
    const fx = (x / size) * cells;
    const fy = (y / size) * cells;
    const i = Math.floor(fx);
    const j = Math.floor(fy);
    const u = s(fx - i);
    const v = s(fy - j);
    const a = at(i, j) + (at(i + 1, j) - at(i, j)) * u;
    const b = at(i, j + 1) + (at(i + 1, j + 1) - at(i, j + 1)) * u;
    return a + (b - a) * v;
  };
}

/** Octaves of wrapping noise, 0..1. */
function fbm(size: number, base: number, octaves: number, seed: number) {
  const layers = Array.from({ length: octaves }, (_, k) => wrapNoise(size, base << k, seed + k * 101));
  return (x: number, y: number) => {
    let sum = 0;
    let amp = 0.5;
    let norm = 0;
    for (const n of layers) {
      sum += n(x, y) * amp;
      norm += amp;
      amp *= 0.5;
    }
    return sum / norm;
  };
}

/** Fills a tile pixel by pixel from colour(x, y) -> [r, g, b]. */
function pixels(size: number, colour: (x: number, y: number) => Rgb) {
  const c = canvas(size);
  const g = ctx2d(c);
  const img = g.createImageData(size, size);
  const d = img.data;
  for (let y = 0; y < size; y++)
    for (let x = 0; x < size; x++) {
      const [r, gg, b] = colour(x, y);
      const o = (y * size + x) * 4;
      d[o] = r;
      d[o + 1] = gg;
      d[o + 2] = b;
      d[o + 3] = 255;
    }
  g.putImageData(img, 0, 0);
  return c;
}

/** Draws fn at the tile and at its wrapped neighbours, so a mark crossing an edge comes back on the other side. */
function wrapped(size: number, fn: (dx: number, dy: number) => void) {
  for (const dx of [-size, 0, size]) for (const dy of [-size, 0, size]) fn(dx, dy);
}

/** Chips knocked out of paint: small ragged flakes of `under` with a light lower edge. */
function chips(c: HTMLCanvasElement, count: number, under: Rgb, seed: number, big = 1) {
  const g = ctx2d(c);
  const size = c.width;
  const r = rng(seed);
  for (let i = 0; i < count; i++) {
    const x = r() * size;
    const y = r() * size;
    const rad = (1.5 + r() * r() * 9) * big;
    const pts = 7 + Math.floor(r() * 5);
    const shape: [number, number][] = [];
    for (let k = 0; k < pts; k++) {
      const a = (k / pts) * Math.PI * 2;
      const rr = rad * (0.45 + r() * 0.7);
      shape.push([Math.cos(a) * rr, Math.sin(a) * rr * (0.6 + r() * 0.5)]);
    }
    wrapped(size, (dx, dy) => {
      g.beginPath();
      shape.forEach(([px, py], k) => (k ? g.lineTo(x + dx + px, y + dy + py) : g.moveTo(x + dx + px, y + dy + py)));
      g.closePath();
      g.fillStyle = css(under, 0.92);
      g.fill();
      g.strokeStyle = "rgba(255,255,255,0.10)";
      g.lineWidth = 0.8;
      g.stroke();
    });
  }
}

/** Fine scratches: thin light lines in random directions. */
function scratches(c: HTMLCanvasElement, count: number, seed: number, alpha = 0.08, horizontal = false) {
  const g = ctx2d(c);
  const size = c.width;
  const r = rng(seed);
  g.lineCap = "round";
  for (let i = 0; i < count; i++) {
    const x = r() * size;
    const y = r() * size;
    const a = horizontal ? (r() - 0.5) * 0.15 : r() * Math.PI;
    const len = 6 + r() * 40;
    wrapped(size, (dx, dy) => {
      g.beginPath();
      g.moveTo(x + dx, y + dy);
      g.quadraticCurveTo(x + dx + Math.cos(a) * len * 0.5 + (r() - 0.5) * 4, y + dy + Math.sin(a) * len * 0.5, x + dx + Math.cos(a) * len, y + dy + Math.sin(a) * len);
      g.strokeStyle = `rgba(255,255,255,${alpha * (0.4 + r())})`;
      g.lineWidth = 0.5 + r() * 0.6;
      g.stroke();
    });
  }
}

/** A painted or plastic surface: its colour, mottled at low frequency, grained at high, scuffed. */
function paintTile(base: Rgb, opt: { mottle: number; grain: number; seed: number; coarse?: number }) {
  const size = 256;
  const low = fbm(size, 3, 3, opt.seed);
  const high = wrapNoise(size, opt.coarse ?? 128, opt.seed + 7);
  const r = rng(opt.seed + 3);
  return pixels(size, (x, y) => {
    const k = 1 + (low(x, y) - 0.5) * opt.mottle + (high(x, y) - 0.5) * opt.grain + (r() - 0.5) * opt.grain * 0.6;
    return shade(base, k);
  });
}

const MAKERS: Record<MaterialName, () => HTMLCanvasElement> = {
  // grained black vinyl: a pebbled leather grain, lighter on the crowns of the pebbles, a little sheen in patches
  vinyl() {
    const size = 256;
    const pebble = wrapNoise(size, 48, 11);
    const pebble2 = wrapNoise(size, 96, 12);
    const sheen = fbm(size, 2, 3, 13);
    return pixels(size, (x, y) => {
      const p = pebble(x, y) * 0.6 + pebble2(x, y) * 0.4;
      const crown = Math.pow(p, 2.2);
      const k = 0.78 + crown * 0.55 + (sheen(x, y) - 0.5) * 0.35;
      return shade(P.VINYL, k);
    });
  },
  // a 2x2 twill of carbon tows under clear coat: each tow a band of fibres, lit across by the lamp, the horizontal
  // tows catching more light than the vertical ones
  carbon() {
    const size = 256;
    const tow = 16;
    const n = size / tow;
    const c = canvas(size);
    const g = ctx2d(c);
    const r = rng(21);
    for (let j = 0; j < n; j++)
      for (let i = 0; i < n; i++) {
        const horizontal = (i + j) % 4 < 2;
        const x = i * tow;
        const y = j * tow;
        const grad = horizontal ? g.createLinearGradient(x, y, x, y + tow) : g.createLinearGradient(x, y, x + tow, y);
        const lift = horizontal ? 1 : 0.62;
        const lo = mix(P.CARBON_DARK, P.CARBON_LIGHT, 0.05 * lift);
        const hi = mix(P.CARBON_DARK, P.CARBON_LIGHT, (0.55 + r() * 0.12) * lift);
        grad.addColorStop(0, css(lo));
        grad.addColorStop(0.45, css(hi));
        grad.addColorStop(0.55, css(hi));
        grad.addColorStop(1, css(lo));
        g.fillStyle = grad;
        g.fillRect(x, y, tow, tow);
        // the fibres along the tow
        g.strokeStyle = `rgba(0,0,0,0.22)`;
        g.lineWidth = 0.6;
        for (let k = 1; k < 6; k++) {
          const o = (k / 6) * tow + (r() - 0.5);
          g.beginPath();
          if (horizontal) {
            g.moveTo(x, y + o);
            g.lineTo(x + tow, y + o);
          } else {
            g.moveTo(x + o, y);
            g.lineTo(x + o, y + tow);
          }
          g.stroke();
        }
        // the gap between tows
        g.fillStyle = "rgba(0,0,0,0.55)";
        if (horizontal) g.fillRect(x, y + tow - 0.8, tow, 0.8);
        else g.fillRect(x + tow - 0.8, y, 0.8, tow);
      }
    // the clear coat: faint cloudiness and a few scuffs
    const cloud = fbm(size, 2, 3, 23);
    const img = g.getImageData(0, 0, size, size);
    for (let y = 0; y < size; y++)
      for (let x = 0; x < size; x++) {
        const o = (y * size + x) * 4;
        const k = 0.9 + (cloud(x, y) - 0.5) * 0.3;
        img.data[o] *= k;
        img.data[o + 1] *= k;
        img.data[o + 2] *= k;
      }
    g.putImageData(img, 0, 0);
    scratches(c, 14, 24, 0.06);
    return c;
  },
  // burr walnut under old lacquer: swirling figure from warped noise, dark knots, a craze of fine cracks
  walnut() {
    const size = 256;
    const warp = fbm(size, 2, 3, 31);
    const warp2 = fbm(size, 2, 3, 32);
    const figure = fbm(size, 4, 4, 33);
    const c = pixels(size, (x, y) => {
      const wx = x + (warp(x, y) - 0.5) * 90;
      const wy = y + (warp2(x, y) - 0.5) * 90;
      const f = figure(((wx % size) + size) % size, ((wy % size) + size) % size);
      const band = 0.5 + 0.5 * Math.sin(f * 38);
      return mix(P.WALNUT_DARK, P.WALNUT, 0.25 + band * 0.75 * (0.7 + f * 0.5));
    });
    const g = ctx2d(c);
    const r = rng(34);
    g.strokeStyle = "rgba(20,8,2,0.55)";
    g.lineWidth = 0.6;
    for (let i = 0; i < 26; i++) {
      let x = r() * size;
      let y = r() * size;
      g.beginPath();
      g.moveTo(x, y);
      for (let k = 0; k < 4; k++) {
        x += (r() - 0.5) * 22;
        y += (r() - 0.5) * 22;
        g.lineTo(x, y);
      }
      g.stroke();
    }
    return c;
  },
  // brushed and scratched aluminium: the brushing along x, a few deeper scratches
  aluminium() {
    const size = 256;
    const rows = new Float32Array(size);
    const r = rng(41);
    for (let y = 0; y < size; y++) rows[y] = r();
    const along = wrapNoise(size, 6, 42);
    const smooth = (y: number) => (rows[y] * 0.5 + rows[(y + 1) % size] * 0.3 + rows[(y + size - 1) % size] * 0.2);
    const c = pixels(size, (x, y) => shade(P.ALUMINIUM, 0.82 + smooth(y) * 0.22 + (along(x, y) - 0.5) * 0.12));
    scratches(c, 30, 43, 0.12);
    return c;
  },
  olive() {
    const c = paintTile(P.OLIVE, { mottle: 0.28, grain: 0.12, seed: 51 });
    chips(c, 22, [44, 42, 36], 52);
    chips(c, 10, P.RUST, 53, 0.6);
    scratches(c, 10, 54, 0.07);
    return c;
  },
  yellow() {
    const c = paintTile(P.YELLOW, { mottle: 0.3, grain: 0.12, seed: 61 });
    chips(c, 26, [52, 48, 40], 62);
    chips(c, 12, P.RUST, 63, 0.7);
    scratches(c, 12, 64, 0.09);
    return c;
  },
  gelcoat() {
    const c = paintTile(P.GELCOAT, { mottle: 0.16, grain: 0.06, seed: 71 });
    const g = ctx2d(c);
    const r = rng(72);
    for (let i = 0; i < 6; i++) {
      const x = r() * 256;
      const y = r() * 256;
      wrapped(256, (dx, dy) => {
        const grad = g.createRadialGradient(x + dx, y + dy, 0, x + dx, y + dy, 20 + r() * 30);
        grad.addColorStop(0, "rgba(120,100,60,0.14)");
        grad.addColorStop(1, "rgba(120,100,60,0)");
        g.fillStyle = grad;
        g.fillRect(x + dx - 60, y + dy - 60, 120, 120);
      });
    }
    return c;
  },
  avionics() {
    const c = paintTile(P.AVIONICS, { mottle: 0.12, grain: 0.14, seed: 81, coarse: 160 });
    scratches(c, 18, 82, 0.06);
    chips(c, 6, [30, 32, 34], 83, 0.5);
    return c;
  },
  plastic() {
    return paintTile(P.PLASTIC, { mottle: 0.2, grain: 0.5, seed: 91, coarse: 96 });
  },
};

const tiles = new Map<string, CanvasImageSource>();

/** The tile of a material: its photograph once loaded, else the stand-in. */
export function materialTile(name: MaterialName): { image: CanvasImageSource; size: number } {
  const p = photo(name);
  if (p) return { image: p, size: p.width || 384 };
  let t = tiles.get(name);
  if (!t) {
    t = MAKERS[name]();
    tiles.set(name, t);
  }
  return { image: t, size: (t as HTMLCanvasElement).width };
}

// ---------------------------------------------------------------------------------------------------------------
// sprites

const S = 512;
const H = S / 2;

/** Polished metal in a ring or disc: a conic sweep of the sky and the room caught in it. */
function chromeSweep(g: CanvasRenderingContext2D, cx: number, cy: number, rot: number, dark = 1) {
  const grad = g.createConicGradient(rot, cx, cy);
  const d = (rgb: Rgb) => css(shade(rgb, dark));
  const stops: [number, Rgb][] = [
    [0, [52, 54, 60]],
    [0.07, [228, 232, 238]],
    [0.13, [132, 138, 148]],
    [0.24, [28, 30, 36]],
    [0.36, [176, 182, 192]],
    [0.43, [250, 252, 255]],
    [0.5, [118, 124, 134]],
    [0.62, [22, 24, 30]],
    [0.74, [98, 104, 116]],
    [0.84, [214, 220, 228]],
    [0.92, [150, 156, 166]],
    [1, [52, 54, 60]],
  ];
  for (const [o, c] of stops) grad.addColorStop(o, d(c));
  return grad;
}

function annulus(g: CanvasRenderingContext2D, cx: number, cy: number, r1: number, r2: number) {
  g.beginPath();
  g.arc(cx, cy, r2, 0, Math.PI * 2);
  g.arc(cx, cy, r1, 0, Math.PI * 2, true);
}

/** A ring's cross-section: dark at both edges, a bright crest just inside the middle. */
function ringProfile(g: CanvasRenderingContext2D, cx: number, cy: number, r1: number, r2: number, crest = 0.22) {
  const grad = g.createRadialGradient(cx, cy, r1, cx, cy, r2);
  grad.addColorStop(0, "rgba(0,0,0,0.75)");
  grad.addColorStop(0.18, "rgba(0,0,0,0.15)");
  grad.addColorStop(0.42, `rgba(255,255,255,${crest})`);
  grad.addColorStop(0.62, "rgba(0,0,0,0)");
  grad.addColorStop(0.86, "rgba(0,0,0,0.35)");
  grad.addColorStop(1, "rgba(0,0,0,0.85)");
  annulus(g, cx, cy, r1, r2);
  g.fillStyle = grad;
  g.fill();
}

/** The lamp's highlight on a curved metal edge, top left. */
function specular(g: CanvasRenderingContext2D, cx: number, cy: number, r: number, size: number, alpha: number) {
  const a = (-135 * Math.PI) / 180;
  const x = cx + Math.cos(a) * r;
  const y = cy + Math.sin(a) * r;
  const grad = g.createRadialGradient(x, y, 0, x, y, size);
  grad.addColorStop(0, `rgba(255,255,255,${alpha})`);
  grad.addColorStop(1, "rgba(255,255,255,0)");
  g.fillStyle = grad;
  g.fillRect(x - size, y - size, size * 2, size * 2);
}

/** A procedural ring drawn straight at the size it is used, radii in pixels of a canvas 2 * r2 + pad wide. */
function drawRing(name: RingName, r1: number, r2: number): HTMLCanvasElement {
  const pad = 2;
  const c = canvas(2 * r2 + pad * 2);
  const g = ctx2d(c);
  const cx = c.width / 2;
  const cy = c.height / 2;
  g.save();
  annulus(g, cx, cy, r1, r2);
  g.clip();
  if (name === "bezel_chrome") {
    g.fillStyle = chromeSweep(g, cx, cy, -2.2);
    g.fillRect(0, 0, c.width, c.height);
    ringProfile(g, cx, cy, r1, r2, 0.25);
    specular(g, cx, cy, (r1 + r2) / 2, (r2 - r1) * 2.2, 0.85);
    // a few hairline scratches round the ring
    const r = rng(7);
    g.lineWidth = Math.max(0.4, (r2 - r1) * 0.04);
    for (let i = 0; i < 9; i++) {
      const a = r() * Math.PI * 2;
      const rr = r1 + (r2 - r1) * (0.25 + r() * 0.5);
      g.beginPath();
      g.arc(cx, cy, rr, a, a + 0.1 + r() * 0.3);
      g.strokeStyle = `rgba(255,255,255,${0.15 + r() * 0.2})`;
      g.stroke();
    }
  } else {
    g.fillStyle = css(P.KNURL);
    g.fillRect(0, 0, c.width, c.height);
    // the knurling: fine ridges across the ring, each lit on its upper-left face
    const ridges = Math.max(60, Math.round(r2 * 1.6));
    for (let i = 0; i < ridges; i++) {
      const a = (i / ridges) * Math.PI * 2;
      const light = 0.5 + 0.5 * Math.cos(a + Math.PI * 0.75); // brightest facing the lamp
      g.beginPath();
      g.moveTo(cx + Math.cos(a) * r1, cy + Math.sin(a) * r1);
      g.lineTo(cx + Math.cos(a) * r2, cy + Math.sin(a) * r2);
      g.strokeStyle = css(mix(P.KNURL, P.KNURL_LIGHT, 0.25 + light * 0.75), 0.9);
      g.lineWidth = Math.max(0.5, ((Math.PI * 2 * r2) / ridges) * 0.45);
      g.stroke();
    }
    ringProfile(g, cx, cy, r1, r2, 0.1);
    specular(g, cx, cy, (r1 + r2) / 2, (r2 - r1) * 1.8, 0.35);
  }
  g.restore();
  // crisp edges
  g.lineWidth = Math.max(0.6, (r2 - r1) * 0.06);
  g.strokeStyle = "rgba(0,0,0,0.8)";
  g.beginPath();
  g.arc(cx, cy, r1, 0, Math.PI * 2);
  g.stroke();
  g.beginPath();
  g.arc(cx, cy, r2 - g.lineWidth / 2, 0, Math.PI * 2);
  g.stroke();
  return c;
}

const SPRITE_MAKERS: Record<SpriteName, () => HTMLCanvasElement> = {
  bezel_chrome: () => drawRing("bezel_chrome", H * RING_INNER.bezel_chrome, H),
  bezel_black: () => drawRing("bezel_black", H * RING_INNER.bezel_black, H),
  face_black() {
    const c = canvas(S);
    const g = ctx2d(c);
    const grain = wrapNoise(S, 160, 101);
    const cloud = fbm(S, 3, 3, 102);
    const img = g.createImageData(S, S);
    for (let y = 0; y < S; y++)
      for (let x = 0; x < S; x++) {
        const dx = x - H;
        const dy = y - H;
        const d = Math.sqrt(dx * dx + dy * dy) / H;
        if (d > 1) continue;
        const k = 15 + (cloud(x, y) - 0.5) * 8 + (grain(x, y) - 0.5) * 7 - d * d * 5;
        const o = (y * S + x) * 4;
        img.data[o] = k;
        img.data[o + 1] = k;
        img.data[o + 2] = k + 1.5;
        img.data[o + 3] = 255;
      }
    g.putImageData(img, 0, 0);
    return c;
  },
  face_ivory() {
    const c = canvas(S);
    const g = ctx2d(c);
    const grain = wrapNoise(S, 140, 111);
    const stain = fbm(S, 3, 4, 112);
    const img = g.createImageData(S, S);
    for (let y = 0; y < S; y++)
      for (let x = 0; x < S; x++) {
        const dx = x - H;
        const dy = y - H;
        const d = Math.sqrt(dx * dx + dy * dy) / H;
        if (d > 1) continue;
        const s = stain(x, y);
        const col = mix(P.IVORY_FACE, [150, 124, 78], Math.max(0, s - 0.55) * 1.8 + d * d * 0.25);
        const k = 1 + (grain(x, y) - 0.5) * 0.06;
        const o = (y * S + x) * 4;
        img.data[o] = col[0] * k;
        img.data[o + 1] = col[1] * k;
        img.data[o + 2] = col[2] * k;
        img.data[o + 3] = 255;
      }
    g.putImageData(img, 0, 0);
    return c;
  },
  // what a gauge glass shows on black: the window behind the driver as a soft crescent top left, a thin bright rim,
  // a faint second reflection low right, fine scratches and dust
  glass() {
    const c = canvas(S);
    const g = ctx2d(c);
    g.fillStyle = "#000";
    g.fillRect(0, 0, S, S);
    g.save();
    g.beginPath();
    g.arc(H, H, H, 0, Math.PI * 2);
    g.clip();
    // the crescent: a big disc minus an offset one
    g.save();
    g.beginPath();
    g.arc(H, H, H * 0.97, 0, Math.PI * 2);
    g.arc(H + H * 0.32, H + H * 0.36, H * 1.02, 0, Math.PI * 2, true);
    g.clip("evenodd");
    const cres = g.createLinearGradient(H * 0.2, H * 0.2, H, H);
    cres.addColorStop(0, "rgba(255,255,255,0.20)");
    cres.addColorStop(0.6, "rgba(255,255,255,0.07)");
    cres.addColorStop(1, "rgba(255,255,255,0)");
    g.fillStyle = cres;
    g.fillRect(0, 0, S, S);
    g.restore();
    // the rim catching the lamp
    g.lineWidth = H * 0.025;
    g.strokeStyle = "rgba(255,255,255,0.35)";
    g.beginPath();
    g.arc(H, H, H * 0.955, Math.PI * 1.02, Math.PI * 1.48);
    g.stroke();
    g.lineWidth = H * 0.012;
    g.strokeStyle = "rgba(255,255,255,0.12)";
    g.beginPath();
    g.arc(H, H, H * 0.94, Math.PI * 0.05, Math.PI * 0.42);
    g.stroke();
    // scratches and dust
    const r = rng(121);
    g.lineCap = "round";
    for (let i = 0; i < 26; i++) {
      const x = r() * S;
      const y = r() * S;
      const a = r() * Math.PI;
      const len = 10 + r() * 80;
      g.beginPath();
      g.moveTo(x, y);
      g.lineTo(x + Math.cos(a) * len, y + Math.sin(a) * len);
      g.strokeStyle = `rgba(255,255,255,${0.04 + r() * 0.07})`;
      g.lineWidth = 0.6 + r();
      g.stroke();
    }
    for (let i = 0; i < 180; i++) {
      const x = r() * S;
      const y = r() * S;
      g.fillStyle = `rgba(255,255,255,${0.05 + r() * 0.18})`;
      g.beginPath();
      g.arc(x, y, 0.5 + r() * r() * 2.4, 0, Math.PI * 2);
      g.fill();
    }
    g.restore();
    return c;
  },
  // the needle's hub cap: a domed black cap with a lit rim and the lamp's spot
  hub() {
    const c = canvas(S);
    const g = ctx2d(c);
    const dome = g.createRadialGradient(H * 0.7, H * 0.62, H * 0.05, H, H, H);
    dome.addColorStop(0, "#8a8c92");
    dome.addColorStop(0.25, "#3c3e44");
    dome.addColorStop(0.7, "#141518");
    dome.addColorStop(0.92, "#2a2b30");
    dome.addColorStop(1, "#050506");
    g.fillStyle = dome;
    g.beginPath();
    g.arc(H, H, H * 0.98, 0, Math.PI * 2);
    g.fill();
    g.lineWidth = H * 0.06;
    g.strokeStyle = "rgba(255,255,255,0.18)";
    g.beginPath();
    g.arc(H, H, H * 0.9, Math.PI * 1.05, Math.PI * 1.55);
    g.stroke();
    return c;
  },
  // a weathered screw: a domed head, a cross recess, rust in the recess
  screw() {
    const c = canvas(S);
    const g = ctx2d(c);
    const head = g.createRadialGradient(H * 0.72, H * 0.66, H * 0.05, H, H, H);
    head.addColorStop(0, "#d8d8d6");
    head.addColorStop(0.35, "#8c8a86");
    head.addColorStop(0.8, "#3e3c3a");
    head.addColorStop(1, "#1c1b1a");
    g.fillStyle = head;
    g.beginPath();
    g.arc(H, H, H * 0.96, 0, Math.PI * 2);
    g.fill();
    g.save();
    g.translate(H, H);
    g.rotate(0.35);
    g.fillStyle = "rgba(20,14,10,0.92)";
    g.fillRect(-H * 0.62, -H * 0.11, H * 1.24, H * 0.22);
    g.fillRect(-H * 0.11, -H * 0.62, H * 0.22, H * 1.24);
    g.fillStyle = "rgba(255,255,255,0.22)";
    g.fillRect(-H * 0.62, H * 0.11, H * 1.24, H * 0.04);
    g.fillRect(H * 0.11, -H * 0.62, H * 0.04, H * 1.24);
    g.restore();
    const rust = g.createRadialGradient(H * 1.2, H * 1.25, 0, H * 1.2, H * 1.25, H * 0.7);
    rust.addColorStop(0, "rgba(120,60,24,0.5)");
    rust.addColorStop(1, "rgba(120,60,24,0)");
    g.fillStyle = rust;
    g.beginPath();
    g.arc(H, H, H * 0.96, 0, Math.PI * 2);
    g.fill();
    return c;
  },
  // the ignition lock's face: a chrome collar, the cylinder set into it, the tumbler's ring line
  barrel() {
    const c = canvas(S);
    const g = ctx2d(c);
    g.fillStyle = chromeSweep(g, H, H, -2.4);
    g.beginPath();
    g.arc(H, H, H * 0.98, 0, Math.PI * 2);
    g.fill();
    ringProfile(g, H, H, H * 0.72, H * 0.98, 0.3);
    // the cylinder, set in
    const cyl = g.createRadialGradient(H * 0.8, H * 0.75, H * 0.05, H, H, H * 0.72);
    cyl.addColorStop(0, "#d6d9de");
    cyl.addColorStop(0.55, "#8d9198");
    cyl.addColorStop(1, "#3b3e44");
    g.fillStyle = cyl;
    g.beginPath();
    g.arc(H, H, H * 0.7, 0, Math.PI * 2);
    g.fill();
    g.lineWidth = H * 0.04;
    g.strokeStyle = "rgba(0,0,0,0.7)";
    g.beginPath();
    g.arc(H, H, H * 0.71, 0, Math.PI * 2);
    g.stroke();
    g.lineWidth = H * 0.015;
    g.strokeStyle = "rgba(0,0,0,0.35)";
    g.beginPath();
    g.arc(H, H, H * 0.5, 0, Math.PI * 2);
    g.stroke();
    specular(g, H, H, H * 0.85, H * 0.35, 0.8);
    return c;
  },
};

const sprites = new Map<string, CanvasImageSource>();

/** A sprite: its photograph once loaded, else the stand-in (512 px). */
export function sprite(name: SpriteName): CanvasImageSource {
  const p = photo(name);
  if (p) return p;
  let s = sprites.get(name);
  if (!s) {
    s = SPRITE_MAKERS[name]();
    sprites.set(name, s);
  }
  return s;
}

const rings = new Map<string, HTMLCanvasElement>();

/** A bezel ring at the size it is drawn: inner and outer radius in device pixels. The photograph's ring band is
 * remapped radially onto [r1, r2] so a thin bezel keeps the photo's look; the stand-in is drawn at that size. The
 * canvas returned is 2 * r2 + 4 pixels square, centred. */
export function ring(name: RingName, r1: number, r2: number): HTMLCanvasElement {
  const key = `${name}:${r1.toFixed(1)}:${r2.toFixed(1)}`;
  let c = rings.get(key);
  if (c) return c;
  const p = photo(name);
  c = p ? remapRing(p, RING_BAND[name], r1, r2) : drawRing(name, r1, r2);
  if (rings.size > 64) rings.clear();
  rings.set(key, c);
  return c;
}

function remapRing(img: CanvasImageSource & { width: number; height: number }, band: [number, number], r1: number, r2: number): HTMLCanvasElement {
  const [inner, outer] = band;
  const sw = img.width;
  const sh = img.height;
  const src = canvas(sw, sh);
  const sg = ctx2d(src);
  sg.drawImage(img, 0, 0);
  const sd = sg.getImageData(0, 0, sw, sh).data;
  const pad = 2;
  const out = canvas(2 * r2 + pad * 2);
  const og = ctx2d(out);
  const n = out.width;
  const od = og.createImageData(n, n);
  const cx = n / 2;
  const scx = sw / 2;
  const scy = sh / 2;
  const sr = Math.min(sw, sh) / 2;
  for (let y = 0; y < n; y++)
    for (let x = 0; x < n; x++) {
      const dx = x + 0.5 - cx;
      const dy = y + 0.5 - cx;
      const rho = Math.sqrt(dx * dx + dy * dy);
      if (rho < r1 - 1 || rho > r2 + 1) continue;
      const share = inner + Math.max(0, Math.min(1, (rho - r1) / (r2 - r1))) * (outer - inner) * 0.999;
      const k = (share * sr) / Math.max(rho, 0.001);
      const sx = scx + dx * k - 0.5;
      const sy = scy + dy * k - 0.5;
      const x0 = Math.floor(sx);
      const y0 = Math.floor(sy);
      const fx = sx - x0;
      const fy = sy - y0;
      const o = (y * n + x) * 4;
      for (let ch = 0; ch < 4; ch++) {
        const at = (xx: number, yy: number) => sd[(Math.max(0, Math.min(sh - 1, yy)) * sw + Math.max(0, Math.min(sw - 1, xx))) * 4 + ch];
        const a = at(x0, y0) + (at(x0 + 1, y0) - at(x0, y0)) * fx;
        const b = at(x0, y0 + 1) + (at(x0 + 1, y0 + 1) - at(x0, y0 + 1)) * fx;
        od.data[o + ch] = a + (b - a) * fy;
      }
      // soft edges where the band ends
      const edge = Math.min(1, rho - (r1 - 1), r2 + 1 - rho);
      od.data[o + 3] *= Math.max(0, Math.min(1, edge));
    }
  og.putImageData(od, 0, 0);
  return out;
}

/** A blank canvas of w x h device pixels (layers, cached parts). */
export function blank(w: number, h: number) {
  return canvas(w, h);
}
