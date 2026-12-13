// The drawing parts of a layout (kit.layout returns them as L): the dx kit's L.* parts with the same names, numbers
// and units, drawn as a physical object. See ./index.ts for the API and the rules of the passes.
import { P } from "../palette";
import type { LampKey, Rgb } from "../types";
import { blank, materialTile, photo, ring as ringSprite, rng, sprite, type MaterialName, type RingName } from "./assets";
import type { Frame } from "./frame";
import { flightPart } from "./flight";
import { ignitionPart } from "./ignition";
import { logic } from "./logic";
import { css, ink, inkNow, inkUnlit, isInk, mix, rgba, shade, type Ink, type Paint } from "./paint";
import { radioPart } from "./radio";
import type { Stage } from "./stage";

export const FAMILY = '"Bahnschrift", "DIN Alternate", "Franklin Gothic Medium", "Arial Narrow", Arial, sans-serif';
const TAU = Math.PI * 2;
const rad = (deg: number) => (deg * Math.PI) / 180;

/** How squarely the left facet of a pointer turned `deg` clockwise from straight up faces the lamp at the top left:
 * -1..1, the right facet's being the opposite. Shading by it in screen space keeps the light where the lamp is. */
export function facetLight(deg: number) {
  const a = rad(deg);
  return 0.6 * Math.cos(a) + 0.8 * Math.sin(a);
}

/** Where a pointer `width` wide casts its shadow on the face under it, from the lamp at the top left (design units
 * right and down): the wider the needle, the higher it stands off the face. */
export function needleShadow(width: number): [number, number] {
  const off = 1.0 + 0.55 * width;
  return [off * 0.85, off];
}

/** A closed outline in design units, with its bounds (for lighting it). */
export type Shape = { trace: (g: CanvasRenderingContext2D) => void; x: number; y: number; w: number; h: number };

/** Starts a new path with the shape's outline. */
export function pathOf(g: CanvasRenderingContext2D, shape: Shape) {
  g.beginPath();
  shape.trace(g);
}

/** The look a layout gives the parts that do not say: the bezel ring, the dial face, and the material of the parts the
 * kit builds a housing for (the ignition's boss, the radio's case). */
export type Style = { ring?: RingLook; face?: FaceLook; material?: MaterialName };
/** A bezel ring: polished chrome, black knurled steel, or chrome anodised in a colour. */
export type RingLook = "chrome" | "black" | Rgb;
/** A dial face: matte black, aged ivory, or a plain painted colour. */
export type FaceLook = "black" | "ivory" | Rgb;

export type HousingOptions = {
  material?: MaterialName; // the surface, a repeating tile (default vinyl)
  colour?: Rgb; // a flat colour instead of a material
  tint?: number; // darken the material 0..1
  tile?: number; // design units one tile covers (default 60)
  rim?: number; // width of the bevelled edge, design units (default 1.2)
  lip?: Rgb; // the bright lip along the top edge (default the lamp's light)
  lipWidth?: number; // design units (default 0.7)
  shadow?: number; // strength of the drop shadow on the world 0..1 (default 1)
};

export type Layout = ReturnType<typeof makeLayout>;

// ring widths in design units (outside the face radius), the well around them
const RING_W: Record<RingName, number> = { bezel_chrome: 1.9, bezel_black: 2.2 };
const WELL_W = 1.3;

// An LCD's dead segments: how far towards their lit colour they show on dead glass (barely), and on glass with power;
// how dark the dead glass is against the colour it lights up to.
export const LCD_GHOST = 0.025;
const LCD_GHOST_ON = 0.1;
const LCD_DEAD = 0.6;

// The material photographs are mid-toned; how far each is darkened to read as what it is (black vinyl, carbon, black
// plastic), before any tint a design adds. The stand-ins are drawn at their tone already.
const PHOTO_DARKEN: Record<MaterialName, number> = {
  vinyl: 0.55,
  carbon: 0.45,
  plastic: 0.5,
  walnut: 0.15,
  aluminium: 0.1,
  olive: 0.15,
  yellow: 0.1,
  gelcoat: 0.08,
  avionics: 0.2,
};

// the glass sprite turned into white light with alpha (drawn source-over, which is "screen" for white)
let glassLight: { from: CanvasImageSource; c: HTMLCanvasElement } | null = null;
function glassSprite(): HTMLCanvasElement {
  const src = sprite("glass");
  if (glassLight?.from === src) return glassLight.c;
  const w = (src as HTMLImageElement).naturalWidth || (src as HTMLCanvasElement).width;
  const h = (src as HTMLImageElement).naturalHeight || (src as HTMLCanvasElement).height;
  const c = blank(w, h);
  const g = c.getContext("2d")!;
  g.drawImage(src, 0, 0, w, h);
  const img = g.getImageData(0, 0, w, h);
  const d = img.data;
  for (let i = 0; i < d.length; i += 4) {
    const a = Math.max(d[i], d[i + 1], d[i + 2]);
    if (a === 0) {
      d[i + 3] = 0;
      continue;
    }
    d[i] = (d[i] / a) * 255;
    d[i + 1] = (d[i + 1] / a) * 255;
    d[i + 2] = (d[i + 2] / a) * 255;
    d[i + 3] = a * (d[i + 3] / 255);
  }
  g.putImageData(img, 0, 0);
  glassLight = { from: src, c };
  return c;
}

export function makeLayout(st: Stage, K: number, bottom: number, base: number, shift = 0, style: Style = {}) {
  const env = st.env;
  const D = env.px * env.dpr; // device pixels per canvas unit
  const S = K * D; // device pixels per design unit
  const TX = (320 * (1 - K) + shift * K - env.x0) * D;
  const TY = (bottom - base * K - env.y0) * D;
  const MIN_W = 1 / S; // the thinnest line: one device pixel
  const g = () => st.ctx;
  const begin = () => st.ctx.setTransform(S, 0, 0, S, TX, TY);
  const identity = () => st.ctx.setTransform(1, 0, 0, 1, 0, 0);
  const dev = (x: number, y: number): [number, number] => [TX + x * S, TY + y * S];

  /** The CSS colour a paint draws with in the pass running now, or null when it has nothing to draw there. */
  function colourOf(p: Paint): string | null {
    const m = st.mode();
    if (m === "skip") return null;
    if (isInk(p)) {
      if (m === "base") return css(inkUnlit(p));
      if (m === "lit") return css(p.ink);
      return inkNow(p, st.glow);
    }
    return m === "lit" ? null : p;
  }
  const drawsObject = () => st.mode() === "base";

  // ------------------------------------------------------------------------------------------------- primitives

  /** Text centred on (x, y), letter height ly (the dx sizes); font 1 numerals, 2 legends (spaced capitals). */
  function text(s: string, x: number, y: number, colour: Paint, ly: number, font = 1) {
    const c = colourOf(colour);
    if (!c || !s) return;
    const ctx = g();
    const em = (font === 1 ? 8.6 : 7.2) * ly * S;
    identity();
    ctx.font = `${font === 1 ? 600 : 500} ${em.toFixed(2)}px ${FAMILY}`;
    (ctx as CanvasRenderingContext2D & { letterSpacing: string }).letterSpacing = font === 1 ? "0px" : `${(em * 0.07).toFixed(2)}px`;
    ctx.textAlign = "center";
    ctx.textBaseline = "alphabetic";
    ctx.fillStyle = c;
    const [dx, dy] = dev(x, y);
    ctx.fillText(s, dx + (font === 1 ? 0 : em * 0.035), dy + em * 0.35);
  }

  function rect(x: number, y: number, w: number, h: number, colour: Paint) {
    const c = colourOf(colour);
    if (!c) return;
    begin();
    g().fillStyle = c;
    g().fillRect(x, y, w, h);
  }

  function stroke(x1: number, y1: number, x2: number, y2: number, colour: Paint, width: number, cap: CanvasLineCap = "butt") {
    const c = colourOf(colour);
    if (!c) return;
    const ctx = g();
    begin();
    ctx.lineCap = cap;
    ctx.lineWidth = Math.max(MIN_W, width);
    ctx.strokeStyle = c;
    ctx.beginPath();
    ctx.moveTo(x1, y1);
    ctx.lineTo(x2, y2);
    ctx.stroke();
  }

  function disc(x: number, y: number, r: number, colour: Paint) {
    const c = colourOf(colour);
    if (!c || r <= 0) return;
    begin();
    g().fillStyle = c;
    g().beginPath();
    g().arc(x, y, r, 0, TAU);
    g().fill();
  }

  function frame(x: number, y: number, w: number, h: number, col: Paint, t: number) {
    rect(x, y, w, t, col);
    rect(x, y + h - t, w, t, col);
    rect(x, y, t, h, col);
    rect(x + w - t, y, t, h, col);
  }

  /** The point `r` out from (cx, cy) at `deg` degrees clockwise from straight up. */
  function at(cx: number, cy: number, deg: number, r: number): [number, number] {
    const a = rad(deg);
    return [cx + Math.sin(a) * r, cy - Math.cos(a) * r];
  }

  /** A dial's geometry: the point at `frac` (0..1 along a sweep of +-`sweep` degrees from straight up). */
  function polar(cx: number, cy: number, sweep: number, frac: number, r: number): [number, number] {
    return at(cx, cy, -sweep + 2 * sweep * frac, r);
  }

  function tick(cx: number, cy: number, sweep: number, frac: number, r1: number, r2: number, colour: Paint, width: number) {
    const [ax, ay] = polar(cx, cy, sweep, frac, r1);
    const [bx, by] = polar(cx, cy, sweep, frac, r2);
    stroke(ax, ay, bx, by, colour, width);
  }

  /** An arc band from f1 to f2 at radius r. */
  function arc(cx: number, cy: number, sweep: number, f1: number, f2: number, r: number, colour: Paint, width: number) {
    // a coloured band is translucent paint on the face with the lamp behind it, not a lamp itself: lit, it shows a
    // little paler and deeper than the pure colour a tell-tale burns with
    if (isInk(colour) && !colour.stay) colour = { ...colour, ink: mix(shade(colour.ink, 0.86), P.LIT_INK, 0.16) };
    const c = colourOf(colour);
    if (!c) return;
    const ctx = g();
    begin();
    ctx.lineCap = "butt";
    ctx.lineWidth = Math.max(MIN_W, width);
    ctx.strokeStyle = c;
    ctx.beginPath();
    ctx.arc(cx, cy, r, rad(-sweep + 2 * sweep * f1 - 90), rad(-sweep + 2 * sweep * f2 - 90));
    ctx.stroke();
  }

  /** A tapered hand from `tail` behind the pivot out to `reach`, pointing `deg` clockwise from straight up. */
  function hand(cx: number, cy: number, deg: number, reach: number, tail: number, width: number, colour: Paint) {
    const c = colourOf(colour);
    if (!c) return;
    const ctx = g();
    const shape = () => {
      ctx.beginPath();
      ctx.moveTo(-width * 0.18, -reach);
      ctx.lineTo(width * 0.18, -reach);
      ctx.lineTo(width * 0.55, 0);
      ctx.lineTo(width * 0.45, tail);
      ctx.lineTo(-width * 0.45, tail);
      ctx.lineTo(-width * 0.55, 0);
      ctx.closePath();
    };
    const live = st.mode() === "live";
    if (live) {
      const [sx, sy] = needleShadow(width);
      begin();
      ctx.translate(cx + sx, cy + sy);
      ctx.rotate(rad(deg));
      shape();
      ctx.fillStyle = "rgba(0,0,0,0.5)";
      ctx.fill();
    }
    begin();
    ctx.translate(cx, cy);
    ctx.rotate(rad(deg));
    shape();
    ctx.fillStyle = c;
    ctx.fill();
  }

  // ------------------------------------------------------------------------------------------------- needles

  // A needle is a pressed blade: two facets either side of a ridge down its middle, tapering from the pivot to a
  // rounded tip, with a counterweight on its tail where the tail is long enough to carry one. Its sprites are drawn
  // pointing straight up and turned per frame; the facets' light is worked out in screen space (facetLight), so the
  // facet turned towards the lamp at the top left is the bright one whichever way the needle points.
  type NeedleSprite = { c: HTMLCanvasElement; ox: number; oy: number };
  type NeedleKind = "body" | "hi" | "lo" | "bloom" | "shadow";

  /** The blade's outline in design units, pivot at the origin, pointing up; the counterweight's disc separately. */
  function bladeOf(reach: number, tail: number, width: number) {
    const hw = width * 0.64;
    const tip = Math.max(width * 0.15, 0.7 / S);
    const counter = tail >= width * 3;
    const cwR = width * 0.86;
    const shankEnd = counter ? tail - cwR : tail;
    const shank = hw * (counter ? 0.55 : 0.66);
    // the flanks bow out a little, so the blade keeps its body most of the way to the tip
    const bow = (s: number) => [s * (hw * 0.62 + tip * 0.38), -reach * 0.52] as const;
    return {
      counter,
      cw: { y: tail - cwR, r: cwR },
      trace(x: CanvasRenderingContext2D) {
        x.moveTo(tip, -reach + tip);
        x.arc(0, -reach + tip, tip, 0, Math.PI, true);
        x.quadraticCurveTo(...bow(-1), -hw, 0);
        x.lineTo(-shank, shankEnd);
        if (counter) x.lineTo(shank, shankEnd);
        else x.arc(0, shankEnd, shank, Math.PI, 0, true);
        x.lineTo(hw, 0);
        x.quadraticCurveTo(...bow(1), tip, -reach + tip);
        x.closePath();
      },
      /** The left edge alone, tip to tail, round the counterweight's left side: where a facet's bright edge runs. */
      edge(x: CanvasRenderingContext2D) {
        x.moveTo(0, -reach);
        x.lineTo(-tip, -reach + tip);
        x.quadraticCurveTo(...bow(-1), -hw, 0);
        x.lineTo(-shank, shankEnd);
        if (counter) {
          x.moveTo(0, tail - cwR * 2);
          x.arc(0, tail - cwR, cwR, -Math.PI / 2, Math.PI / 2, true);
        }
      },
    };
  }

  function needleSprite(reach: number, tail: number, width: number, rgb: Rgb, lit: boolean, kind: NeedleKind): NeedleSprite {
    const key = `needle:${kind}:${reach}:${tail}:${width}:${kind === "body" || kind === "bloom" ? rgb.join(",") : ""}:${lit ? 1 : 0}`;
    const pad = kind === "bloom" ? 3.2 : kind === "shadow" ? 1.6 : 0.4;
    const span = width * 0.9 + pad;
    const cw = Math.ceil(span * 2 * S);
    const ch = Math.ceil((reach + Math.max(tail, width) + width + pad * 2) * S);
    const ox = cw / 2;
    const oy = (pad + reach) * S;
    const c = st.part(key, () => {
      const c = blank(cw, ch);
      const x = c.getContext("2d")!;
      x.setTransform(S, 0, 0, S, ox, oy);
      const blade = bladeOf(reach, tail, width);
      const whole = () => {
        x.beginPath();
        blade.trace(x);
        x.fill();
        if (blade.counter) {
          x.beginPath();
          x.arc(0, blade.cw.y, blade.cw.r, 0, TAU);
          x.fill();
        }
      };
      if (kind === "shadow") {
        // a soft penumbra round a darker core: the lamp is a broad one, the needle stands just off the face
        x.filter = `blur(${(0.6 * S).toFixed(2)}px)`;
        x.fillStyle = "rgba(0,0,0,0.75)";
        x.strokeStyle = "rgba(0,0,0,0.75)";
        x.lineWidth = width * 0.3;
        whole();
        x.beginPath();
        blade.trace(x);
        x.stroke();
        x.filter = `blur(${(0.2 * S).toFixed(2)}px)`;
        x.fillStyle = "rgba(0,0,0,0.9)";
        whole();
      } else if (kind === "bloom") {
        x.filter = `blur(${(0.9 * S).toFixed(2)}px)`;
        x.fillStyle = css(rgb, 0.7);
        whole();
        x.filter = `blur(${(2.4 * S).toFixed(2)}px)`;
        x.fillStyle = css(rgb, 0.38);
        whole();
      } else if (kind === "body") {
        // the paint (lit: the plastic glowing, a hot line down the ridge), its dark edge
        x.fillStyle = css(lit ? rgb : shade(rgb, 0.92));
        whole();
        if (lit) {
          x.save();
          x.beginPath();
          blade.trace(x);
          x.clip();
          x.strokeStyle = css(mix(rgb, P.NEEDLE_CORE, 0.8), 0.9);
          x.lineWidth = Math.max(width * 0.22, 0.8 / S);
          x.beginPath();
          x.moveTo(0, -reach + width * 0.6);
          x.lineTo(0, -width * 0.2);
          x.stroke();
          x.restore();
        }
        x.lineWidth = Math.max(0.7 / S, width * 0.09);
        x.strokeStyle = lit ? css(shade(rgb, 0.45), 0.85) : "rgba(0,0,0,0.7)";
        x.beginPath();
        blade.trace(x);
        x.stroke();
        if (blade.counter) {
          x.beginPath();
          x.arc(0, blade.cw.y, blade.cw.r, 0, TAU);
          x.stroke();
        }
      } else {
        // one facet: the left half of the blade (and of the counterweight), lit (hi) with a bright edge, or shaded (lo)
        x.save();
        x.beginPath();
        x.rect(-span, -reach - 1, span, reach + tail + width + 2);
        x.clip();
        x.fillStyle = kind === "hi" ? css(P.LIGHT, 0.42) : "rgba(0,0,0,0.5)";
        whole();
        if (kind === "hi") {
          x.beginPath();
          blade.trace(x);
          x.clip();
          x.strokeStyle = css(P.LIGHT, 0.95);
          x.lineWidth = Math.max(width * 0.2, 0.9 / S);
          x.beginPath();
          blade.edge(x);
          x.stroke();
        }
        x.restore();
      }
      return c;
    });
    return { c, ox, oy };
  }

  function drawRotated(sp: NeedleSprite, x: number, y: number, deg: number, alpha = 1, op: GlobalCompositeOperation = "source-over", mirror = false) {
    if (alpha <= 0.01) return;
    const ctx = g();
    const [dx, dy] = dev(x, y);
    identity();
    ctx.translate(dx, dy);
    ctx.rotate(rad(deg));
    if (mirror) ctx.scale(-1, 1);
    ctx.globalAlpha = alpha;
    ctx.globalCompositeOperation = op;
    ctx.drawImage(sp.c, -sp.ox, -sp.oy);
    ctx.globalAlpha = 1;
    ctx.globalCompositeOperation = "source-over";
  }

  /** A needle pointing `deg` clockwise from straight up: its shadow cast down and right onto the face by the lamp at
   * the top left, the painted blade with its two facets lit for the angle it points at, and its bloom when lit. */
  function needle(cx: number, cy: number, deg: number, reach: number, tail: number, width: number, powered: boolean, rgb?: Rgb) {
    if (st.pass !== "live") return;
    const lit = powered && st.glow > 0;
    const colour = powered ? (rgb ?? P.NEEDLE_LIT) : rgb && rgb !== P.NEEDLE_LIT ? mix(shade(rgb, 0.4), P.NEEDLE_DARK, 0.5) : P.NEEDLE_DARK;
    const [sx, sy] = needleShadow(width);
    drawRotated(needleSprite(reach, tail, width, colour, lit, "shadow"), cx + sx, cy + sy, deg, 0.9);
    if (lit) drawRotated(needleSprite(reach, tail, width, colour, lit, "bloom"), cx, cy, deg, Math.min(1, st.glow), "lighter");
    drawRotated(needleSprite(reach, tail, width, colour, lit, "body"), cx, cy, deg);
    // the facet towards the lamp catches it, the other falls into shade (lit plastic shows it less)
    const d = facetLight(deg);
    const k = lit ? 0.6 : 1;
    const left = d > 0;
    drawRotated(needleSprite(reach, tail, width, colour, lit, "hi"), cx, cy, deg, Math.abs(d) * k, "source-over", !left);
    drawRotated(needleSprite(reach, tail, width, colour, lit, "lo"), cx, cy, deg, Math.abs(d) * k * 0.9, "source-over", left);
  }

  /** The dx needleAt: frac along a sweep of +-sweep degrees. powered false: the dark needle whatever rgb says. */
  function needleAt(cx: number, cy: number, sweep: number, frac: number, reach: number, tail: number, width: number, powered: boolean, rgb?: Rgb) {
    needle(cx, cy, -sweep + 2 * sweep * Math.max(-0.02, Math.min(1.02, frac)), reach, tail, width, powered, rgb);
  }

  /** A needle's hub cap (over the needles): its shadow, the domed cap. */
  function hub(cx: number, cy: number, r: number) {
    over(() => {
      const ctx = g();
      begin();
      const sh = ctx.createRadialGradient(cx + r * 0.25, cy + r * 0.4, 0, cx + r * 0.25, cy + r * 0.4, r * 1.6);
      sh.addColorStop(0, "rgba(0,0,0,0.7)");
      sh.addColorStop(0.6, "rgba(0,0,0,0.35)");
      sh.addColorStop(1, "rgba(0,0,0,0)");
      ctx.fillStyle = sh;
      ctx.fillRect(cx - r * 2, cy - r * 2, r * 4, r * 4);
      ctx.drawImage(sprite("hub"), cx - r, cy - r, r * 2, r * 2);
    });
  }

  // ------------------------------------------------------------------------------------------------- dials

  function ringName(look: RingLook): RingName {
    return look === "black" ? "bezel_black" : "bezel_chrome";
  }

  /** A ring drawn centred at (cx, cy) from radius r1 to r2 (design units), tinted for an anodised ring. */
  function drawRing(cx: number, cy: number, r1: number, r2: number, look: RingLook) {
    const name = ringName(look);
    const a = r1 * S;
    const b = r2 * S;
    let c = ringSprite(name, a, b);
    if (Array.isArray(look)) {
      const base = c;
      c = st.part(`ring:${name}:${a.toFixed(1)}:${b.toFixed(1)}:${look.join(",")}`, () => {
        const t = blank(base.width, base.height);
        const x = t.getContext("2d")!;
        x.drawImage(base, 0, 0);
        x.globalCompositeOperation = "multiply";
        x.fillStyle = css(mix(look, [255, 255, 255], 0.12));
        x.fillRect(0, 0, t.width, t.height);
        x.globalCompositeOperation = "destination-in";
        x.drawImage(base, 0, 0);
        return t;
      });
    }
    const [dx, dy] = dev(cx, cy);
    identity();
    g().drawImage(c, dx - c.width / 2, dy - c.height / 2);
  }

  /** A recess in the housing for a round part: the dark wall, lit on its lower right lip by the lamp. */
  function wellDisc(cx: number, cy: number, r: number) {
    if (!drawsObject()) return;
    const ctx = g();
    begin();
    ctx.fillStyle = css(P.WELL);
    ctx.beginPath();
    ctx.arc(cx, cy, r, 0, TAU);
    ctx.fill();
    const lip = ctx.createLinearGradient(cx - r, cy - r, cx + r, cy + r);
    lip.addColorStop(0, "rgba(0,0,0,0.9)");
    lip.addColorStop(0.55, "rgba(255,255,255,0.03)");
    lip.addColorStop(1, "rgba(255,250,240,0.26)");
    ctx.strokeStyle = lip;
    ctx.lineWidth = Math.max(MIN_W, 0.45);
    ctx.beginPath();
    ctx.arc(cx, cy, r - 0.22, 0, TAU);
    ctx.stroke();
  }

  /** A round dial face of radius r with the bezel's shadow falling on its upper left. */
  function face(cx: number, cy: number, r: number, look: FaceLook) {
    const ctx = g();
    begin();
    ctx.save();
    ctx.beginPath();
    ctx.arc(cx, cy, r, 0, TAU);
    ctx.clip();
    if (look === "black" || look === "ivory") ctx.drawImage(sprite(look === "black" ? "face_black" : "face_ivory"), cx - r, cy - r, r * 2, r * 2);
    else {
      ctx.fillStyle = css(look);
      ctx.fillRect(cx - r, cy - r, r * 2, r * 2);
    }
    const sh = ctx.createRadialGradient(cx + r * 0.05, cy + r * 0.08, Math.max(0, r - 4.2), cx + r * 0.05, cy + r * 0.08, r + 0.8);
    sh.addColorStop(0, "rgba(0,0,0,0)");
    sh.addColorStop(0.7, "rgba(0,0,0,0.28)");
    sh.addColorStop(1, "rgba(0,0,0,0.85)");
    ctx.fillStyle = sh;
    ctx.fillRect(cx - r - 1, cy - r - 1, r * 2 + 2, r * 2 + 2);
    ctx.restore();
  }

  /** The shadow the bezel's inner lip casts on the face just inside it, deepest at the top left (under the lamp). */
  function lipShadow(cx: number, cy: number, r: number) {
    const ctx = g();
    begin();
    ctx.save();
    ctx.beginPath();
    ctx.arc(cx, cy, r + 0.3, 0, TAU);
    ctx.clip();
    ctx.filter = `blur(${(0.5 * S).toFixed(2)}px)`;
    ctx.beginPath();
    ctx.arc(cx, cy, r + 4, 0, TAU);
    ctx.arc(cx + 0.5, cy + 0.75, r - 0.1, 0, TAU, true);
    ctx.fillStyle = "rgba(0,0,0,0.62)";
    ctx.fill();
    ctx.restore();
  }

  /** The glass over a dial (over the needles): reflections, scratches and dust as light, and the lamp's soft specular
   * arc along the glass's upper left, where its curve catches it. */
  function glass(cx: number, cy: number, r: number, strength = 1) {
    over(() => {
      const ctx = g();
      begin();
      ctx.save();
      ctx.beginPath();
      ctx.arc(cx, cy, r, 0, TAU);
      ctx.clip();
      ctx.globalAlpha = 0.85 * strength;
      ctx.drawImage(glassSprite(), cx - r, cy - r, r * 2, r * 2);
      ctx.globalAlpha = strength;
      // a crescent between the rim and a circle shifted down and right: thickest under the lamp, fading round
      const off = r * 0.055;
      ctx.filter = `blur(${(0.35 * S).toFixed(2)}px)`;
      const arc = ctx.createLinearGradient(cx - r * 0.6, cy - r * 0.8, cx + r * 0.1, cy + r * 0.15);
      arc.addColorStop(0, css(P.LIGHT, 0.26));
      arc.addColorStop(0.45, css(P.LIGHT, 0.1));
      arc.addColorStop(1, css(P.LIGHT, 0));
      ctx.fillStyle = arc;
      ctx.beginPath();
      ctx.arc(cx, cy, r * 0.93, 0, TAU);
      ctx.arc(cx + off * 0.6, cy + off * 0.8, r * 0.93, 0, TAU, true);
      ctx.fill();
      ctx.restore();
      ctx.globalAlpha = 1;
    });
  }

  /** A dial's well, bezel ring, face and glass. face, ring: the layout's style unless given (dx: face and ring
   * colours; a ring colour here anodises the chrome in it). backlight false: no wash of light through the face, for a
   * design that lights the face itself (round windows set in it that the bloom of a lit face would fog). */
  function bezel(cx: number, cy: number, r: number, faceLook?: FaceLook, ringLook?: RingLook, backlight = true) {
    const ringL = ringLook ?? style.ring ?? "chrome";
    const faceL = faceLook ?? style.face ?? "black";
    const rw = RING_W[ringName(ringL)];
    const m = st.mode();
    if (m === "base") {
      wellDisc(cx, cy, r + rw + WELL_W);
      // the ring's shadow on the well, then the face, then the ring
      const ctx = g();
      begin();
      const sh = ctx.createRadialGradient(cx + 0.5, cy + 0.9, r + rw - 0.6, cx + 0.5, cy + 0.9, r + rw + 1.4);
      sh.addColorStop(0, "rgba(0,0,0,0.8)");
      sh.addColorStop(1, "rgba(0,0,0,0)");
      ctx.fillStyle = sh;
      ctx.beginPath();
      ctx.arc(cx + 0.5, cy + 0.9, r + rw + 1.4, 0, TAU);
      ctx.fill();
      face(cx, cy, r + 0.3, faceL);
      lipShadow(cx, cy, r);
      drawRing(cx, cy, r - 0.15, r + rw, ringL);
    } else if (m === "lit" && backlight) {
      // the backlight through the face: barely on a black face, a warm wash on an ivory one
      const ctx = g();
      begin();
      const warm = faceL === "ivory" ? 0.22 : 0.035;
      const grad = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
      grad.addColorStop(0, `rgba(255,214,160,${warm})`);
      grad.addColorStop(1, `rgba(255,190,130,${warm * 0.4})`);
      ctx.fillStyle = grad;
      ctx.beginPath();
      ctx.arc(cx, cy, r, 0, TAU);
      ctx.fill();
    }
    glass(cx, cy, r + 0.2);
  }

  /** A dial's markings: 0..top over +-sweep degrees, a numbered tick every `major` (printed divided by `div`), `minors`
   * divisions between them; `size` scales the ticks for a dial of another radius than 21. */
  function scale(cx: number, cy: number, r: number, sweep: number, top: number, major: number, minors: number, col: Paint, ly: number, div = 1) {
    const size = r / 21;
    const steps = Math.round((top / major) * minors);
    for (let i = 0; i <= steps; i++) {
      const frac = i / steps;
      if (i % minors === 0) {
        tick(cx, cy, sweep, frac, r - 0.8, r - 4 * size, col, 0.8);
        const [lx, lyy] = polar(cx, cy, sweep, frac, r - 7.6 * size);
        text(String(Math.floor((frac * top) / div + 0.5)), lx, lyy, col, ly);
      } else tick(cx, cy, sweep, frac, r - 0.8, r - 2.4 * size, col, 0.5);
    }
  }

  // ------------------------------------------------------------------------------------------------- tell-tales

  const ICONS: Record<LampKey, (x: CanvasRenderingContext2D) => void> = {
    // a car battery: the case, two terminal posts, a minus and a plus
    bat(x) {
      x.lineWidth = 0.9;
      x.beginPath();
      x.roundRect(-5.05, -1.75, 10.1, 5.7, 0.7);
      x.stroke();
      x.fillRect(-3.9, -3.5, 2.2, 1.5);
      x.fillRect(1.7, -3.5, 2.2, 1.5);
      x.fillRect(-3.5, 0.8, 2.4, 0.8);
      x.fillRect(1.1, 0.8, 2.4, 0.8);
      x.fillRect(1.9, 0, 0.8, 2.4);
    },
    // the check-engine symbol: an engine from the side
    chk(x) {
      x.lineWidth = 0.8;
      x.lineJoin = "round";
      const fr = (a: number, b: number, w: number, h: number) => x.strokeRect(a + 0.4, b + 0.4, w - 0.8, h - 0.8);
      x.fillRect(-2.6, -4.8, 3.6, 0.8);
      x.fillRect(-0.9, -4.0, 0.8, 1.2);
      fr(-3.2, -2.9, 5.6, 2.3);
      fr(-4.2, -1.0, 8.4, 4.6);
      x.fillRect(-1.5, 0.2, 0.8, 2.4);
      x.fillRect(1.2, 0.2, 0.8, 2.4);
      fr(-6.4, 0.2, 2.2, 2.8);
      x.fillRect(-7.4, 1.2, 1.0, 0.8);
      fr(4.2, 0.6, 2.0, 3.0);
      fr(-3.0, 3.6, 6.0, 1.3);
    },
    // a headlamp: the rounded lens on the right, three beams streaming left
    lgt(x) {
      x.beginPath();
      x.ellipse(-0.6, 0, 3.6, 4.2, 0, -Math.PI / 2, Math.PI / 2);
      x.closePath();
      x.fill();
      x.fillRect(-1.3, -4.2, 0.8, 8.4);
      x.lineWidth = 0.8;
      x.lineCap = "round";
      for (let k = -1; k <= 1; k++) {
        x.beginPath();
        x.moveTo(-2.4, k * 2.6);
        x.lineTo(-6.4, k * 2.6 + 0.9);
        x.stroke();
      }
    },
    // a car door from the side: roofline, pillars, window, sill and a handle
    dor(x) {
      x.lineWidth = 0.8;
      x.lineJoin = "round";
      x.lineCap = "round";
      x.beginPath();
      x.moveTo(-4.2 + 0.4, -4.5 + 3.4);
      x.lineTo(-4.2 + 2.6, -4.5 + 0.4);
      x.lineTo(-4.2 + 8.0, -4.5 + 0.4);
      x.lineTo(-4.2 + 8.0, -4.5 + 8.6);
      x.lineTo(-4.2 + 0.4, -4.5 + 8.6);
      x.closePath();
      x.stroke();
      x.beginPath();
      x.moveTo(-4.2 + 0.4, -4.5 + 4.0);
      x.lineTo(-4.2 + 8.0, -4.5 + 4.0);
      x.stroke();
      x.fillRect(-4.2 + 2.0, -4.5 + 5.8, 2.8, 0.8);
    },
    // a fuel pump: the column with its window, the base, the hose to the nozzle hung up top
    fuel(x) {
      x.lineWidth = 0.8;
      x.lineJoin = "round";
      x.strokeRect(-3.6 + 0.4, -4.4 + 0.4, 5.2 - 0.8, 8.6 - 0.8);
      x.fillRect(-2.8, -3.6, 3.6, 2.4);
      x.fillRect(-4.6, 4.2, 7.2, 0.8);
      x.beginPath();
      x.moveTo(1.6, -1.2);
      x.lineTo(3.2, -1.2);
      x.lineTo(3.2, 2.6);
      x.moveTo(3.2, -1.2);
      x.lineTo(3.2, -4.0);
      x.lineTo(1.8, -4.0);
      x.stroke();
    },
    // the parking brake: a ring with an exclamation mark, a bracket of an arc either side
    hbk(x) {
      x.lineWidth = 0.8;
      x.beginPath();
      x.arc(0, 0, 3.2, 0, TAU);
      x.stroke();
      x.beginPath();
      x.arc(0, 0, 5.6, rad(130), rad(230));
      x.stroke();
      x.beginPath();
      x.arc(0, 0, 5.6, rad(-50), rad(50));
      x.stroke();
      x.fillRect(-0.4, -1.8, 0.8, 2.2);
      x.fillRect(-0.4, 0.9, 0.8, 0.8);
    },
  };

  /** A lit symbol with its bloom baked in, in device pixels, its centre at the middle. */
  function iconSprite(key: LampKey, rgb: Rgb, size = 1) {
    return st.part(`icon:${key}:${rgb.join(",")}:${size}`, () => {
      const span = 22 * S;
      const c = blank(span, span);
      const x = c.getContext("2d")!;
      const draw = (colour: string, blur: number) => {
        x.save();
        x.setTransform(S * size, 0, 0, S * size, span / 2, span / 2);
        if (blur) x.filter = `blur(${(blur * S).toFixed(2)}px)`;
        x.fillStyle = colour;
        x.strokeStyle = colour;
        ICONS[key](x);
        x.restore();
      };
      draw(css(rgb, 0.55), 2.6);
      draw(css(rgb, 0.9), 0.8);
      draw(css(mix(rgb, [255, 255, 255], 0.35)), 0);
      return c;
    });
  }

  /** Whether lamp `key` shows lit and in which colour (Lua decided it, flashing and the bulb check included). */
  function lampShows(f: Frame, key: LampKey): [boolean, Rgb] {
    const l = f.lamps[key];
    return [l.on && f.powered && f.glow > 0, l.rgb];
  }

  /** The smoked lens a row of tell-tales sits behind (part of the object). */
  function lens(x: number, y: number, w: number, h: number, r = 1.4) {
    if (!drawsObject()) return;
    const ctx = g();
    begin();
    ctx.save();
    ctx.beginPath();
    ctx.roundRect(x, y, w, h, r);
    ctx.fillStyle = css(P.LENS);
    ctx.fill();
    ctx.clip();
    // depth: the housing's shadow inside the lens, top left
    ctx.shadowColor = "rgba(0,0,0,0.95)";
    ctx.shadowBlur = 1.6 * S;
    ctx.shadowOffsetX = 0.4 * S;
    ctx.shadowOffsetY = 0.7 * S;
    ctx.beginPath();
    ctx.rect(x - 10, y - 10, w + 20, h + 20);
    ctx.roundRect(x, y, w, h, r);
    ctx.fillStyle = "#000";
    ctx.fill("evenodd");
    ctx.restore();
    // a gloss line across the smoked plastic
    begin();
    const gloss = ctx.createLinearGradient(0, y, 0, y + h);
    gloss.addColorStop(0, "rgba(255,255,255,0.10)");
    gloss.addColorStop(0.18, "rgba(255,255,255,0.02)");
    gloss.addColorStop(1, "rgba(255,255,255,0)");
    ctx.fillStyle = gloss;
    ctx.beginPath();
    ctx.roundRect(x + 0.3, y + 0.3, w - 0.6, h * 0.45, r);
    ctx.fill();
    ctx.strokeStyle = "rgba(255,255,255,0.09)";
    ctx.lineWidth = Math.max(MIN_W, 0.25);
    ctx.beginPath();
    ctx.roundRect(x, y, w, h, r);
    ctx.stroke();
  }

  /** One tell-tale symbol at (x, y): the dim printed mask on the object, the lit symbol with its bloom when on. */
  function telltale(f: Frame, key: LampKey, x: number, y: number, size = 1) {
    if (drawsObject()) {
      const ctx = g();
      begin();
      ctx.translate(x, y);
      ctx.scale(size, size);
      ctx.fillStyle = ctx.strokeStyle = css(mix(P.LENS, P.UNLIT_LAMP, 0.85));
      ICONS[key](ctx);
    }
    live(() => {
      const [on, rgb] = lampShows(f, key);
      if (!on) return;
      const sp = iconSprite(key, rgb, size);
      const [dx, dy] = dev(x, y);
      identity();
      g().globalAlpha = Math.max(0.5, f.glow);
      g().drawImage(sp, dx - sp.width / 2, dy - sp.height / 2);
      g().globalAlpha = 1;
    });
  }

  /** A row of tell-tale symbols: lamp `keys` at the x positions `xs`, behind one smoked lens ("strip"), each behind a
   * round lens of its own ("each", radius `r`), or straight on the panel ("none"). */
  function telltales(f: Frame, keys: readonly LampKey[], xs: readonly number[], y: number, lenses: "strip" | "each" | "none" = "strip", r = 5.8) {
    if (!keys.length) return;
    if (lenses === "strip") lens(xs[0] - 7.6, y - 6.6, xs[xs.length - 1] - xs[0] + 15.2, 13.2);
    else if (lenses === "each") for (const x of xs) {
      wellDisc(x, y, r + 0.5);
      lens(x - r, y - r, r * 2, r * 2, r);
    }
    const size = lenses === "each" ? Math.min(1, r / 7.6) : 1;
    keys.forEach((key, i) => telltale(f, key, xs[i], y, size));
  }

  // ------------------------------------------------------------------------------------------------- housings

  function stadium(x: number, y: number, w: number, h: number): Shape {
    const r = h / 2;
    return {
      x, y, w, h,
      trace(c) {
        c.moveTo(x + r, y);
        c.lineTo(x + w - r, y);
        c.arc(x + w - r, y + r, r, -Math.PI / 2, Math.PI / 2);
        c.lineTo(x + r, y + h);
        c.arc(x + r, y + r, r, Math.PI / 2, (3 * Math.PI) / 2);
        c.closePath();
      },
    };
  }

  function roundRect(x: number, y: number, w: number, h: number, r: number | number[]): Shape {
    return { x, y, w, h, trace: (c) => c.roundRect(x, y, w, h, r) };
  }

  function circle(cx: number, cy: number, r: number): Shape {
    return { x: cx - r, y: cy - r, w: r * 2, h: r * 2, trace: (c) => (c.moveTo(cx + r, cy), c.arc(cx, cy, r, 0, TAU)) };
  }

  /** Fills the path now set with a material tile (one tile about `tile` design units), darkened by `tint` (over the
   * darkening the photograph of that material needs to sit at its own tone: PHOTO_DARKEN). */
  function materialFill(name: MaterialName, tint = 0, tile = 60) {
    const ctx = g();
    const t = materialTile(name);
    if (photo(name)) tint = 1 - (1 - PHOTO_DARKEN[name]) * (1 - tint);
    const pat = ctx.createPattern(t.image, "repeat");
    if (pat) {
      pat.setTransform(new DOMMatrix().scale(tile / t.size));
      ctx.fillStyle = pat;
      ctx.fill();
    }
    if (tint > 0) {
      ctx.fillStyle = `rgba(0,0,0,${tint})`;
      ctx.fill();
    }
  }

  /** A housing part: a shape of the object filled with its material, its drop shadow on the world, lit from the top
   * left, a bevelled rim and a bright lip along its top edge. */
  function housing(shape: Shape, o: HousingOptions = {}) {
    if (!drawsObject()) return;
    const ctx = g();
    const rim = o.rim ?? 1.2;
    const shadow = o.shadow ?? 1;
    begin();
    // the shadow on the world: a wide soft one and a tight contact one
    ctx.save();
    pathOf(ctx, shape);
    ctx.fillStyle = "#000";
    ctx.shadowColor = `rgba(0,0,0,${0.62 * shadow})`;
    ctx.shadowBlur = 6 * S;
    ctx.shadowOffsetX = 1.4 * S;
    ctx.shadowOffsetY = 3 * S;
    ctx.fill();
    ctx.shadowColor = `rgba(0,0,0,${0.7 * shadow})`;
    ctx.shadowBlur = 1.2 * S;
    ctx.shadowOffsetX = 0.3 * S;
    ctx.shadowOffsetY = 0.6 * S;
    ctx.fill();
    ctx.restore();
    begin();
    pathOf(ctx, shape);
    if (o.colour) {
      ctx.fillStyle = css(o.colour);
      ctx.fill();
      if (o.material) {
        ctx.globalAlpha = 0.5;
        materialFill(o.material, 0, o.tile);
        ctx.globalAlpha = 1;
      }
    } else materialFill(o.material ?? "vinyl", o.tint ?? 0, o.tile);
    ctx.save();
    pathOf(ctx, shape);
    ctx.clip();
    // the lamp: brighter at the top left, falling off down and to the right
    const v = ctx.createLinearGradient(0, shape.y, 0, shape.y + shape.h);
    v.addColorStop(0, "rgba(255,248,236,0.07)");
    v.addColorStop(0.45, "rgba(0,0,0,0)");
    v.addColorStop(1, "rgba(0,0,0,0.4)");
    ctx.fillStyle = v;
    ctx.fillRect(shape.x - 1, shape.y - 1, shape.w + 2, shape.h + 2);
    const hz = ctx.createLinearGradient(shape.x, 0, shape.x + shape.w, 0);
    hz.addColorStop(0, "rgba(255,248,236,0.035)");
    hz.addColorStop(1, "rgba(0,0,0,0.14)");
    ctx.fillStyle = hz;
    ctx.fillRect(shape.x - 1, shape.y - 1, shape.w + 2, shape.h + 2);
    // the bevelled rim: lit along the top, in shadow along the bottom
    const b = ctx.createLinearGradient(0, shape.y, 0, shape.y + shape.h);
    b.addColorStop(0, "rgba(255,250,240,0.34)");
    b.addColorStop(0.3, "rgba(255,250,240,0.06)");
    b.addColorStop(0.62, "rgba(0,0,0,0.12)");
    b.addColorStop(1, "rgba(0,0,0,0.7)");
    pathOf(ctx, shape);
    ctx.lineWidth = rim * 2;
    ctx.strokeStyle = b;
    ctx.stroke();
    // the inner foot of the bevel
    ctx.lineWidth = Math.max(MIN_W, 0.3);
    ctx.strokeStyle = "rgba(0,0,0,0.35)";
    ctx.save();
    ctx.translate(shape.x + shape.w / 2, shape.y + shape.h / 2);
    const k = 1 - (rim * 2) / Math.min(shape.w, shape.h);
    ctx.scale(1 - (rim * 2) / shape.w, k);
    ctx.translate(-(shape.x + shape.w / 2), -(shape.y + shape.h / 2));
    pathOf(ctx, shape);
    ctx.restore();
    ctx.stroke();
    // the lip along the top edge
    ctx.beginPath();
    ctx.rect(shape.x - 1, shape.y - 1, shape.w + 2, Math.min(shape.h * 0.5, 5) + 1);
    ctx.clip();
    const lipW = o.lipWidth ?? 0.7;
    const lip = ctx.createLinearGradient(0, shape.y, 0, shape.y + 5);
    lip.addColorStop(0, css(o.lip ?? P.LIGHT, o.lip ? 1 : 0.6));
    lip.addColorStop(1, css(o.lip ?? P.LIGHT, 0));
    pathOf(ctx, shape);
    ctx.lineWidth = lipW * 2;
    ctx.strokeStyle = lip;
    ctx.stroke();
    ctx.restore();
    // the outer edge
    begin();
    pathOf(ctx, shape);
    ctx.lineWidth = Math.max(MIN_W, 0.4);
    ctx.strokeStyle = "rgba(0,0,0,0.85)";
    ctx.stroke();
  }

  /** A recessed area in a housing (a window the gauges sit in): the dark floor, the housing's shadow inside its upper
   * left edge, the lamp on its lower right lip. `floor`: a colour, a material, or the default near black. */
  function well(shape: Shape, floor?: Rgb | MaterialName, depth = 1) {
    if (!drawsObject()) return;
    const ctx = g();
    begin();
    pathOf(ctx, shape);
    if (typeof floor === "string") materialFill(floor, 0.55, 40);
    else {
      ctx.fillStyle = css(floor ?? P.WELL);
      ctx.fill();
    }
    insetShadow(shape, depth);
    begin();
    ctx.save();
    pathOf(ctx, shape);
    ctx.clip();
    const lip = ctx.createLinearGradient(shape.x, shape.y, shape.x + shape.w * 0.3, shape.y + shape.h);
    lip.addColorStop(0, "rgba(255,255,255,0)");
    lip.addColorStop(0.7, "rgba(255,255,255,0)");
    lip.addColorStop(1, "rgba(255,250,240,0.22)");
    pathOf(ctx, shape);
    ctx.lineWidth = 0.7;
    ctx.strokeStyle = lip;
    ctx.stroke();
    ctx.restore();
  }

  /** The shadow a recess's edge casts inside it, upper left: a frame round the shape filled with a shadow, clipped. */
  function insetShadow(shape: Shape, depth = 1) {
    const ctx = g();
    begin();
    ctx.save();
    pathOf(ctx, shape);
    ctx.clip();
    ctx.beginPath();
    ctx.rect(shape.x - 30, shape.y - 30, shape.w + 60, shape.h + 60);
    shape.trace(ctx);
    ctx.shadowColor = "rgba(0,0,0,0.95)";
    ctx.shadowBlur = 2.4 * S * depth;
    ctx.shadowOffsetX = 0.6 * S * depth;
    ctx.shadowOffsetY = 1.1 * S * depth;
    ctx.fillStyle = "#000";
    ctx.fill("evenodd");
    ctx.restore();
  }

  /** Years on a painted part (part of the object, over a housing of that paint): the sun has faded and greyed it,
   * most along its top; the paint is scuffed through to the primer (now and then to bare metal) along its edges, the
   * broken edge of each scuff catching the lamp; grime has settled along its foot and round its rim. Seeded, so it
   * wears the same way every time the layers are drawn. */
  function worn(shape: Shape, o: { seed: number; scuffs?: number; fade?: number; grime?: number; primer?: Rgb; metal?: Rgb | null }) {
    if (!drawsObject()) return;
    const ctx = g();
    const rnd = rng(o.seed);
    const primer = o.primer ?? P.PRIMER;
    const metal = o.metal === undefined ? P.STEEL_EDGE : o.metal; // null: nothing under the primer (plastic)
    const fade = o.fade ?? 1;
    const grime = o.grime ?? 1;
    begin();
    ctx.save();
    pathOf(ctx, shape);
    ctx.clip();
    const { x, y, w, h } = shape;
    // the sun: a grey veil over all of it, heavier at the top
    ctx.fillStyle = css(P.FADED, 0.1 * fade);
    ctx.fillRect(x - 1, y - 1, w + 2, h + 2);
    const sun = ctx.createLinearGradient(0, y, 0, y + h * 0.7);
    sun.addColorStop(0, css(P.FADED, 0.22 * fade));
    sun.addColorStop(1, css(P.FADED, 0));
    ctx.fillStyle = sun;
    ctx.fillRect(x - 1, y - 1, w + 2, h + 2);
    // blotches where the paint has weathered unevenly
    ctx.filter = `blur(${(1.2 * S).toFixed(2)}px)`;
    for (let i = 0; i < 10; i++) {
      ctx.fillStyle = rnd() < 0.5 ? css(P.FADED, 0.07 * fade) : css(P.GRIME, 0.08 * grime);
      ctx.beginPath();
      ctx.ellipse(x + rnd() * w, y + rnd() * h, 2 + rnd() * 5, 1 + rnd() * 2.5, rnd() * 3, 0, TAU);
      ctx.fill();
    }
    ctx.filter = "none";
    // the scuffs: flakes along the edges, found by walking in from a point on the bounding box until inside the shape
    const outline = new Path2D();
    shape.trace(outline as unknown as CanvasRenderingContext2D);
    const inside = (px: number, py: number) => {
      const [dx, dy] = dev(px, py);
      return ctx.isPointInPath(outline, dx, dy);
    };
    const cx = x + w / 2;
    const cy = y + h / 2;
    const n = o.scuffs ?? Math.round((w + h) * 0.35);
    for (let i = 0; i < n; i++) {
      const side = rnd();
      const t = rnd();
      // the bottom edge and the corners take the most knocks
      let px = side < 0.45 ? x + t * w : side < 0.6 ? x + t * w : side < 0.8 ? x : x + w;
      let py = side < 0.45 ? y + h : side < 0.6 ? y : y + t * h;
      for (let k = 0; k < 40 && !inside(px, py); k++) {
        px += (cx - px) * 0.04;
        py += (cy - py) * 0.04;
      }
      const deep = rnd() * 1.4;
      px += ((cx - px) / Math.max(1, Math.hypot(cx - px, cy - py))) * deep;
      py += ((cy - py) / Math.max(1, Math.hypot(cx - px, cy - py))) * deep;
      const size = 0.3 + rnd() * rnd() * 1.3;
      const sides = 6 + Math.floor(rnd() * 4);
      const flake = () => {
        ctx.beginPath();
        for (let k = 0; k < sides; k++) {
          const a = (k / sides) * TAU;
          const rr = size * (0.45 + rnd() * 0.7);
          const fx = px + Math.cos(a) * rr * 1.4;
          const fy = py + Math.sin(a) * rr * 0.75;
          if (k === 0) ctx.moveTo(fx, fy);
          else ctx.lineTo(fx, fy);
        }
        ctx.closePath();
      };
      flake();
      ctx.fillStyle = css(primer);
      ctx.fill();
      ctx.lineWidth = 0.16;
      ctx.strokeStyle = css(P.LIGHT, 0.3);
      ctx.stroke();
      if (metal && size > 0.8 && rnd() < 0.5) {
        // worn through the primer too, to the metal
        const s0 = size;
        const p0 = [px, py];
        px += 0.1;
        py += 0.08;
        ctx.fillStyle = css(metal);
        ctx.beginPath();
        ctx.ellipse(px, py, s0 * 0.5, s0 * 0.28, rnd() * 3, 0, TAU);
        ctx.fill();
        [px, py] = p0;
      }
    }
    // grime: along the foot, and a dark rim all round where cloths never reach
    const foot = ctx.createLinearGradient(0, y + h * 0.55, 0, y + h);
    foot.addColorStop(0, css(P.GRIME, 0));
    foot.addColorStop(1, css(P.GRIME, 0.42 * grime));
    ctx.fillStyle = foot;
    ctx.fillRect(x - 1, y - 1, w + 2, h + 2);
    ctx.filter = `blur(${(0.9 * S).toFixed(2)}px)`;
    pathOf(ctx, shape);
    ctx.lineWidth = 1.2;
    ctx.strokeStyle = css(P.GRIME, 0.45 * grime);
    ctx.stroke();
    ctx.restore();
  }

  /** A weathered screw head of radius r (part of the object), with its shadow. */
  function screw(x: number, y: number, r = 1.1, turn = 0) {
    if (!drawsObject()) return;
    const ctx = g();
    begin();
    const sh = ctx.createRadialGradient(x + 0.25, y + 0.45, 0, x + 0.25, y + 0.45, r * 1.5);
    sh.addColorStop(0, "rgba(0,0,0,0.7)");
    sh.addColorStop(1, "rgba(0,0,0,0)");
    ctx.fillStyle = sh;
    ctx.fillRect(x - r * 2, y - r * 2, r * 4, r * 4);
    ctx.save();
    ctx.translate(x, y);
    ctx.rotate(turn);
    ctx.drawImage(sprite("screw"), -r, -r, r * 2, r * 2);
    ctx.restore();
  }

  /** A quarter-turn fastener of radius r (part of the object), as military panels are held by: a domed steel head
   * standing in a pressed ring, one broad slot across it turned `turn` radians, its shadow on the panel. */
  function dzus(x: number, y: number, r = 1.4, turn = 0) {
    if (!drawsObject()) return;
    const ctx = g();
    begin();
    const sh = ctx.createRadialGradient(x + 0.3, y + 0.45, 0, x + 0.3, y + 0.45, r * 1.5);
    sh.addColorStop(0, "rgba(0,0,0,0.65)");
    sh.addColorStop(1, "rgba(0,0,0,0)");
    ctx.fillStyle = sh;
    ctx.fillRect(x - r * 2, y - r * 2, r * 4, r * 4);
    // the pressed ring (a shallow cup in the panel): dark towards the lamp, bright away from it
    const cup = ctx.createLinearGradient(x - r, y - r, x + r, y + r);
    cup.addColorStop(0, "rgba(0,0,0,0.55)");
    cup.addColorStop(1, css(P.LIGHT, 0.18));
    ctx.fillStyle = cup;
    ctx.beginPath();
    ctx.arc(x, y, r, 0, TAU);
    ctx.fill();
    // the head: a low dome of cadmium-dulled steel, lit at its top left
    const hr = r * 0.74;
    const dome = ctx.createRadialGradient(x - hr * 0.35, y - hr * 0.4, 0, x, y, hr);
    dome.addColorStop(0, css(mix(P.STEEL, P.LIGHT, 0.35)));
    dome.addColorStop(0.55, css(P.STEEL));
    dome.addColorStop(1, css(shade(P.STEEL, 0.45)));
    ctx.fillStyle = dome;
    ctx.beginPath();
    ctx.arc(x, y, hr, 0, TAU);
    ctx.fill();
    ctx.lineWidth = 0.12;
    ctx.strokeStyle = "rgba(0,0,0,0.6)";
    ctx.stroke();
    // the slot: wide and short, its far wall lit, its near wall in shadow
    ctx.save();
    ctx.translate(x, y);
    ctx.rotate(turn);
    ctx.fillStyle = "rgba(10,10,10,0.85)";
    ctx.fillRect(-hr * 0.82, -hr * 0.19, hr * 1.64, hr * 0.38);
    ctx.restore();
    const [lx, ly] = [Math.sin(turn) * hr * 0.19, -Math.cos(turn) * hr * 0.19];
    ctx.lineWidth = 0.1;
    ctx.strokeStyle = css(P.LIGHT, 0.35);
    ctx.beginPath();
    ctx.moveTo(x - lx - Math.cos(turn) * hr * 0.8, y - ly - Math.sin(turn) * hr * 0.8);
    ctx.lineTo(x - lx + Math.cos(turn) * hr * 0.8, y - ly + Math.sin(turn) * hr * 0.8);
    ctx.stroke();
  }

  /** Stencilled paint (part of the object): letters sprayed through a stencil, the bridges that held the stencil's
   * islands left as gaps across the round letters, the edges a little soft with overspray. */
  function stencil(s: string, x: number, y: number, colour: Paint, ly: number) {
    const c = colourOf(colour);
    if (!c || !s || !drawsObject()) return;
    const em = 7.2 * ly * S;
    const font = `700 ${em.toFixed(2)}px ${FAMILY}`;
    const sp = st.part(`stencil:${s}:${ly}:${c}`, () => {
      const probe = blank(4, 4).getContext("2d")!;
      probe.font = font;
      const tw = probe.measureText(s).width + em * 0.12 * s.length;
      const cw = Math.ceil(tw + em);
      const ch = Math.ceil(em * 1.8);
      const out = blank(cw, ch);
      const x2 = out.getContext("2d")!;
      x2.font = font;
      x2.textBaseline = "alphabetic";
      x2.filter = `blur(${(0.06 * S).toFixed(2)}px)`;
      x2.fillStyle = c;
      let px = em * 0.5;
      const base = ch * 0.5 + em * 0.35;
      const bridges: [number, number][] = [];
      for (const ch1 of s) {
        const w1 = x2.measureText(ch1).width;
        x2.fillText(ch1, px, base);
        // the round letters keep a bridge across their middle, top to bottom
        if ("OQDB0PR689AUC".includes(ch1)) bridges.push([px + w1 * 0.5, w1]);
        px += w1 + em * 0.12;
      }
      x2.filter = "none";
      x2.globalCompositeOperation = "destination-out";
      for (const [bx] of bridges) x2.fillRect(bx - em * 0.045, base - em * 0.8, em * 0.09, em * 0.85);
      return out;
    });
    const ctx = g();
    const [dx, dy] = dev(x, y);
    identity();
    ctx.drawImage(sp, dx - sp.width / 2, dy - sp.height / 2);
  }

  /** A flat instrument panel: a plate of a material or colour, bevelled, a screw in each corner. */
  function panel(x: number, y: number, w: number, h: number, plate?: Rgb | MaterialName, rim?: Rgb) {
    const shape = roundRect(x - 1, y - 1, w + 2, h + 2, 1.2);
    housing(shape, typeof plate === "string" ? { material: plate } : plate ? { colour: plate } : { material: "plastic" });
    if (rim && drawsObject()) {
      begin();
      pathOf(g(), shape);
      g().lineWidth = 0.5;
      g().strokeStyle = css(rim, 0.7);
      g().stroke();
    }
    const r = rng(Math.round(x * 13 + y * 7));
    for (const sx of [x + 3, x + w - 3]) for (const sy of [y + 3, y + h - 3]) screw(sx, sy, 1.1, r() * 3);
  }

  // ------------------------------------------------------------------------------------------------- lamps and digits

  /** A round pilot lamp: a dark lens on the object, lit with its bloom. */
  function lamp(x: number, y: number, r: number, on: boolean, rgb: Rgb, glow: number) {
    if (drawsObject()) {
      const ctx = g();
      begin();
      ctx.fillStyle = css(P.CHROME_DARK);
      ctx.beginPath();
      ctx.arc(x, y, r + 0.25, 0, TAU);
      ctx.fill();
      const dome = ctx.createRadialGradient(x - r * 0.35, y - r * 0.35, 0, x, y, r);
      dome.addColorStop(0, css(mix(shade(rgb, 0.3), [255, 255, 255], 0.15)));
      dome.addColorStop(1, css(shade(rgb, 0.12)));
      ctx.fillStyle = dome;
      ctx.beginPath();
      ctx.arc(x, y, r, 0, TAU);
      ctx.fill();
    }
    live(() => {
      if (!on) return;
      const sp = st.part(`lamp:${r}:${rgb.join(",")}`, () => {
        const span = (r * 2 + 7) * S;
        const c = blank(span, span);
        const x2 = c.getContext("2d")!;
        const m = span / 2;
        const halo = x2.createRadialGradient(m, m, 0, m, m, m);
        halo.addColorStop(0, css(rgb, 0.55));
        halo.addColorStop(0.3, css(rgb, 0.25));
        halo.addColorStop(1, css(rgb, 0));
        x2.fillStyle = halo;
        x2.fillRect(0, 0, span, span);
        const dome = x2.createRadialGradient(m - r * 0.3 * S, m - r * 0.3 * S, 0, m, m, r * S);
        dome.addColorStop(0, css(mix(rgb, [255, 255, 255], 0.7)));
        dome.addColorStop(0.6, css(rgb));
        dome.addColorStop(1, css(shade(rgb, 0.7)));
        x2.fillStyle = dome;
        x2.beginPath();
        x2.arc(m, m, r * S, 0, TAU);
        x2.fill();
        return c;
      });
      const [dx, dy] = dev(x, y);
      identity();
      g().globalAlpha = Math.max(0.5, glow);
      g().drawImage(sp, dx - sp.width / 2, dy - sp.height / 2);
      g().globalAlpha = 1;
    });
  }

  // seven segments: a top, b top right, c bottom right, d bottom, e bottom left, f top left, g middle
  const GLYPHS: Record<string, string> = {
    "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg",
    "9": "abcdfg", "-": "g", r: "eg", R: "eg", E: "adefg", F: "aefg", H: "bcefg", L: "def", P: "abefg", n: "ceg", N: "ceg",
    o: "cdeg", A: "abcefg", C: "adef", d: "bcdeg", b: "cdefg", U: "bcdef", " ": "",
  };

  /** The segments of one cell (w x h, design units, top left at x, y), slanted like a real LCD. */
  function segPath(c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, segs: string, dp: boolean) {
    const t = Math.min(w, h) * 0.17;
    const sl = h * 0.08; // slant: the top is this far right of the bottom
    const sx = (px: number, py: number): [number, number] => [x + px + sl * (1 - (py - y) / h) - sl / 2, py];
    const half = y + h / 2;
    const gap = t * 0.18;
    const hseg = (yy: number) => {
      const p = [
        sx(gap + t * 0.5, yy), sx(w - gap - t * 0.5, yy),
        sx(w - gap - t, yy + t * 0.5), sx(gap + t, yy + t * 0.5),
      ];
      const q = [sx(w - gap - t, yy - t * 0.5), sx(gap + t, yy - t * 0.5)];
      c.moveTo(...p[0]);
      c.lineTo(...q[1]);
      c.lineTo(...q[0]);
      c.lineTo(...p[1]);
      c.lineTo(...p[2]);
      c.lineTo(...p[3]);
      c.closePath();
    };
    const vseg = (xx: number, y1: number, y2: number) => {
      c.moveTo(...sx(xx, y1 + gap));
      c.lineTo(...sx(xx + t * 0.5, y1 + gap + t * 0.5));
      c.lineTo(...sx(xx + t * 0.5, y2 - gap - t * 0.5));
      c.lineTo(...sx(xx, y2 - gap));
      c.lineTo(...sx(xx - t * 0.5, y2 - gap - t * 0.5));
      c.lineTo(...sx(xx - t * 0.5, y1 + gap + t * 0.5));
      c.closePath();
    };
    const top = y + t * 0.5;
    const bot = y + h - t * 0.5;
    if (segs.includes("a")) hseg(top);
    if (segs.includes("g")) hseg(half);
    if (segs.includes("d")) hseg(bot);
    if (segs.includes("f")) vseg(t * 0.5, top, half);
    if (segs.includes("b")) vseg(w - t * 0.5, top, half);
    if (segs.includes("e")) vseg(t * 0.5, half, bot);
    if (segs.includes("c")) vseg(w - t * 0.5, half, bot);
    if (dp) {
      const [px, py] = sx(w + t * 0.35, bot);
      c.moveTo(px + t * 0.45, py);
      c.arc(px, py, t * 0.45, 0, TAU);
    }
  }

  /** The cells of an LCD window: their boxes, right to left filled by text. */
  function lcdCells(x: number, y: number, w: number, h: number, cells: number) {
    const padY = h * 0.16;
    const dh = h - padY * 2;
    const cw = Math.min((w - h * 0.25) / cells, dh * 0.62);
    const dw = cw * 0.74;
    const total = cw * cells;
    const x1 = x + (w - total) / 2;
    return Array.from({ length: cells }, (_, i) => ({ x: x1 + i * cw + (cw - dw) / 2, y: y + padY, w: dw, h: dh }));
  }

  /** Splits text into cells: a "." lights the point of the cell before it. Right aligned in `cells`. */
  function cellsOf(s: string, cells: number) {
    const out: { ch: string; dp: boolean }[] = [];
    for (const ch of s) {
      if (ch === "." && out.length) out[out.length - 1].dp = true;
      else out.push({ ch, dp: false });
    }
    while (out.length < cells) out.unshift({ ch: " ", dp: false });
    return out.slice(-cells);
  }

  /** The lit face of an LCD of `cells` digits showing `value`, rendered once per value: with `wash`, the glass
   * itself faintly backlit; the unlit segments a touch clearer than on the dead glass (an LCD with power shows its
   * ghosts a little); the lit segments with their glow. Drawn at the backlight's alpha over the dead window. */
  function lcdSprite(x: number, y: number, w: number, h: number, cells: number, value: string, rgb: Rgb, back: Rgb, wash: boolean) {
    const boxes = lcdCells(x, y, w, h, cells);
    return st.part(`lcd:${x}:${y}:${w}:${h}:${cells}:${value}:${rgb.join(",")}:${back.join(",")}:${wash ? 1 : 0}`, () => {
      const pad = 2 * S;
      const c = blank(w * S + pad * 2, h * S + pad * 2);
      const x2 = c.getContext("2d")!;
      const cs = cellsOf(value, cells);
      x2.setTransform(S, 0, 0, S, pad - x * S, pad - y * S);
      if (wash) {
        const light = x2.createRadialGradient(x + w / 2, y + h / 2, 0, x + w / 2, y + h / 2, Math.max(w, h) * 0.7);
        light.addColorStop(0, css(mix(back, rgb, 0.05), 0.9));
        light.addColorStop(1, css(mix(back, rgb, 0.02), 0.9));
        x2.fillStyle = light;
        x2.fillRect(x + 0.15, y + 0.15, w - 0.3, h - 0.3);
      }
      x2.fillStyle = css(mix(back, rgb, LCD_GHOST_ON));
      x2.beginPath();
      for (const b of boxes) segPath(x2, b.x, b.y, b.w, b.h, "abcdefg", true);
      x2.fill();
      const draw = (colour: string, blur: number) => {
        x2.save();
        if (blur) x2.filter = `blur(${(blur * S).toFixed(2)}px)`;
        x2.fillStyle = colour;
        x2.beginPath();
        cs.forEach((cell, i) => segPath(x2, boxes[i].x, boxes[i].y, boxes[i].w, boxes[i].h, GLYPHS[cell.ch] ?? "", cell.dp));
        x2.fill();
        x2.restore();
      };
      draw(css(rgb, 0.7), 0.9);
      draw(css(mix(rgb, [255, 255, 255], 0.2)), 0);
      return c;
    });
  }

  /** The dead segments of an LCD on the object: barely there in the dark glass. */
  function lcdGhosts(x: number, y: number, w: number, h: number, cells: number, rgb: Rgb, back: Rgb) {
    const ctx = g();
    begin();
    ctx.fillStyle = css(mix(shade(back, LCD_DEAD), rgb, LCD_GHOST));
    ctx.beginPath();
    for (const b of lcdCells(x, y, w, h, cells)) segPath(ctx, b.x, b.y, b.w, b.h, "abcdefg", true);
    ctx.fill();
  }

  /** An LCD window of `cells` seven-segment digits: on the object its dark glass and the faintest ghost segments; lit,
   * `text` in rgb with a little glow on glass faintly lit from behind (text null: nothing lit, as an LCD with no
   * power). back: the window's colour. */
  function lcd(x: number, y: number, w: number, h: number, cells: number, value: string | null, rgb: Rgb, f: Frame, back: Rgb = P.LCD_BACK) {
    if (drawsObject()) {
      const ctx = g();
      begin();
      ctx.fillStyle = css(P.CHROME_DARK);
      ctx.beginPath();
      ctx.roundRect(x - 0.5, y - 0.5, w + 1, h + 1, 0.6);
      ctx.fill();
      lens(x, y, w, h, 0.4);
      begin();
      ctx.fillStyle = css(shade(back, LCD_DEAD), 0.9);
      ctx.fillRect(x + 0.15, y + 0.15, w - 0.3, h - 0.3);
      lcdGhosts(x, y, w, h, cells, rgb, back);
      insetShadow(roundRect(x, y, w, h, 0.4), 0.6);
    }
    live(() => {
      if (value === null || value === undefined || f.glow <= 0) return;
      const sp = lcdSprite(x, y, w, h, cells, value, rgb, back, true);
      const [dx, dy] = dev(x, y);
      identity();
      g().globalAlpha = f.glow;
      g().drawImage(sp, dx - 2 * S, dy - 2 * S);
      g().globalAlpha = 1;
    });
  }

  /** The glass of an LCD window with nothing in it yet (part of the object): its dark frame, the smoked glass over
   * the back, the inner shadow. For a display a design fills with lcdDigits, lcdBars and lcdArc. Given the frame f,
   * the glass is faintly lit from behind while the panel has power, as lcd's is. */
  function lcdWindow(x: number, y: number, w: number, h: number, back: Rgb = P.LCD_BACK, r = 0.4, f?: Frame) {
    if (f) lcdWash(roundRect(x + 0.15, y + 0.15, w - 0.3, h - 0.3, r), P.LCD_INK, f);
    if (!drawsObject()) return;
    const ctx = g();
    begin();
    ctx.fillStyle = css(P.CHROME_DARK);
    ctx.beginPath();
    ctx.roundRect(x - 0.5, y - 0.5, w + 1, h + 1, r + 0.2);
    ctx.fill();
    lens(x, y, w, h, r);
    begin();
    ctx.fillStyle = css(shade(back, LCD_DEAD), 0.9);
    ctx.beginPath();
    ctx.roundRect(x + 0.15, y + 0.15, w - 0.3, h - 0.3, r);
    ctx.fill();
    insetShadow(roundRect(x, y, w, h, r), 0.6);
  }

  /** An LCD's glass faintly lit from behind while the panel has power (live): for a window a design draws itself. */
  function lcdWash(shape: Shape, rgb: Rgb, f: Frame) {
    live(() => {
      if (!f.powered || f.glow <= 0) return;
      const ctx = g();
      begin();
      pathOf(ctx, shape);
      ctx.globalCompositeOperation = "lighter";
      ctx.fillStyle = css(rgb, 0.045 * f.glow);
      ctx.fill();
      ctx.globalCompositeOperation = "source-over";
    });
  }

  /** Seven-segment digits as lcd draws them, straight on an LCD window already there (lcdWindow): the ghosts on the
   * object, `value` lit in rgb (null: nothing lit). */
  function lcdDigits(x: number, y: number, w: number, h: number, cells: number, value: string | null, rgb: Rgb, f: Frame, back: Rgb = P.LCD_BACK) {
    if (drawsObject()) lcdGhosts(x, y, w, h, cells, rgb, back);
    // the lit digits as lcd lights them, without its window
    live(() => {
      if (value === null || value === undefined || f.glow <= 0) return;
      const sp = lcdSprite(x, y, w, h, cells, value, rgb, back, false);
      const [dx, dy] = dev(x, y);
      identity();
      g().globalAlpha = f.glow;
      g().drawImage(sp, dx - 2 * S, dy - 2 * S);
      g().globalAlpha = 1;
    });
  }

  /** A lit LCD element (a bar, a segment) in the live pass: a soft halo of it (drawn by halo), then the element. */
  function lcdGlow(rgb: Rgb, glow: number, halo: () => void, core: () => void) {
    const ctx = g();
    ctx.globalAlpha = 0.3 * glow;
    ctx.fillStyle = ctx.strokeStyle = css(rgb);
    halo();
    ctx.globalAlpha = glow;
    ctx.fillStyle = ctx.strokeStyle = css(mix(rgb, [255, 255, 255], 0.2));
    core();
    ctx.globalAlpha = 1;
  }

  /** A row of `n` LCD bars across (x, y, w, h), a level read left to right: bar i (1 based) lit in litOf(i), dark
   * when it answers null, the ghosts of all of them on the object. Drawn on an LCD window already there (lcdWindow,
   * whose colour is back). */
  function lcdBars(x: number, y: number, w: number, h: number, n: number, litOf: (i: number) => Rgb | null, f: Frame, back: Rgb = P.LCD_BACK) {
    const pitch = w / n;
    const gap = Math.min(0.4, pitch * 0.12);
    if (drawsObject()) for (let i = 1; i <= n; i++) rect(x + (i - 1) * pitch + gap, y, pitch - gap * 2, h, css(mix(shade(back, LCD_DEAD), P.LCD_INK, LCD_GHOST)));
    live(() => {
      if (f.glow <= 0) return;
      const ctx = g();
      begin();
      for (let i = 1; i <= n; i++) {
        const rgb = litOf(i);
        if (!rgb) continue;
        const bx = x + (i - 1) * pitch + gap;
        lcdGlow(rgb, f.glow, () => ctx.fillRect(bx - 0.35, y - 0.35, pitch - gap * 2 + 0.7, h + 0.7), () => ctx.fillRect(bx, y, pitch - gap * 2, h));
      }
    });
  }

  /** The curved window lcdArc draws round segments at radius r, `width` wide, from `from` to `to` degrees clockwise
   * from straight up, grown by `grow` all round: as a shape, for a design that lights a face round it. */
  function band(cx: number, cy: number, r: number, from: number, to: number, width: number, grow = 0): Shape {
    const pad = 0.9;
    const ro = r + width / 2 + pad + grow;
    const ri = Math.max(0.1, r - width / 2 - pad - grow);
    const ccw = to < from;
    const da = (((pad + grow) / r) * 180) / Math.PI;
    const a1 = rad((ccw ? from + da : from - da) - 90);
    const a2 = rad((ccw ? to - da : to + da) - 90);
    return {
      x: cx - ro, y: cy - ro, w: ro * 2, h: ro * 2,
      trace(c) {
        c.arc(cx, cy, ro, a1, a2, ccw);
        c.arc(cx, cy, ri, a2, a1, !ccw);
        c.closePath();
      },
    };
  }

  /** An arc of `n` LCD segments at radius r (as segments: from `from` to `to` degrees clockwise from straight up,
   * `width` wide), segment i lit in litOf(i), dark when it answers null. back: the colour of a curved window the kit
   * draws behind them, or null when they sit on an LCD window the design drew. */
  function lcdArc(cx: number, cy: number, r: number, from: number, to: number, n: number, litOf: (i: number) => Rgb | null, width: number, f: Frame, back: Rgb | null = P.LCD_BACK) {
    if (drawsObject()) {
      if (back) {
        const sector = (grow: number) => band(cx, cy, r, from, to, width, grow);
        const ctx = g();
        begin();
        pathOf(ctx, sector(0.5));
        ctx.fillStyle = css(P.CHROME_DARK);
        ctx.fill();
        begin();
        pathOf(ctx, sector(0));
        ctx.fillStyle = css(shade(back, LCD_DEAD));
        ctx.fill();
        insetShadow(sector(0), 0.5);
      }
      const ghost = css(mix(shade(back ?? P.LCD_BACK, LCD_DEAD), P.LCD_INK, LCD_GHOST));
      segments(cx, cy, r, from, to, n, () => ghost, width);
    }
    if (back) lcdWash(band(cx, cy, r, from, to, width), P.LCD_INK, f);
    live(() => {
      if (f.glow <= 0) return;
      const ctx = g();
      const step = (to - from) / n;
      begin();
      ctx.lineCap = "butt";
      for (let i = 1; i <= n; i++) {
        const rgb = litOf(i);
        if (!rgb) continue;
        const [ax, ay] = at(cx, cy, from + (i - 1) * step + step * 0.14, r);
        const [bx, by] = at(cx, cy, from + i * step - step * 0.14, r);
        const line = (wd: number) => {
          ctx.lineWidth = wd;
          ctx.beginPath();
          ctx.moveTo(ax, ay);
          ctx.lineTo(bx, by);
          ctx.stroke();
        };
        lcdGlow(rgb, f.glow, () => line(width + 0.7), () => line(width));
      }
    });
  }

  /** The light on a pale face, every frame (call it after the face's print, before its needle): with the panel dark
   * the face lies in shadow (`unlit` 0..1), lit the lamp behind it warms it from the middle out. Drawn in the live
   * pass, so no bloom fogs the windows and lenses set in the face (`holes`, left as they are). Pair it with
   * bezel(..., false). */
  function faceLight(face: Shape, f: Frame, holes: readonly Shape[] = [], unlit = 0.32) {
    live(() => {
      const ctx = g();
      const cx = face.x + face.w / 2;
      const cy = face.y + face.h / 2;
      const r = Math.max(face.w, face.h) / 2;
      begin();
      ctx.beginPath();
      face.trace(ctx);
      for (const h of holes) h.trace(ctx);
      if (f.glow < 1 && unlit > 0) {
        ctx.fillStyle = css(P.SHADOW, unlit * (1 - f.glow));
        ctx.fill("evenodd");
      }
      if (f.glow > 0) {
        const grad = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
        grad.addColorStop(0, css(P.BACKLIGHT, 0.26 * f.glow));
        grad.addColorStop(0.7, css(P.BACKLIGHT, 0.18 * f.glow));
        grad.addColorStop(1, css(shade(P.BACKLIGHT, 0.85), 0.08 * f.glow));
        ctx.fillStyle = grad;
        ctx.fill("evenodd");
      }
    });
  }

  /** A chrome (or black, or anodised) ring from radius r1 to r2 on the object, as a bezel's ring is drawn: for the
   * rim of a pod or a cup round a dial. */
  function ring(cx: number, cy: number, r1: number, r2: number, look: RingLook = "chrome") {
    if (drawsObject()) drawRing(cx, cy, r1, r2, look);
  }

  // ------------------------------------------------------------------------------------------------- passes

  /** Draws fn only in the live pass (every frame): anything that moves or switches. Inside it a plain colour draws as
   * given and an Ink at the backlight now. */
  function live(fn: () => void) {
    if (st.pass !== "live" || st.inLive) {
      if (st.inLive) fn();
      return;
    }
    st.inLive = true;
    try {
      fn();
    } finally {
      st.inLive = false;
      st.ctx.globalAlpha = 1;
      st.ctx.globalCompositeOperation = "source-over";
    }
  }

  /** Draws fn only in the over pass (cached, laid over the needles): hub caps, glass, anything a needle passes under. */
  function over(fn: () => void) {
    if (st.pass !== "over") return;
    if (st.inOver) return fn();
    st.inOver = true;
    try {
      fn();
    } finally {
      st.inOver = false;
      st.ctx.globalAlpha = 1;
    }
  }

  /** The page pixel (CSS) of a design point. */
  function toPage(x: number, y: number): [number, number] {
    const [dx, dy] = dev(x, y);
    return [dx / env.dpr, dy / env.dpr];
  }

  const L = {
    K, S, style, pass: () => st.pass,
    text, rect, stroke, disc, frame, at, polar, tick, arc, hand, needle, needleAt, hub, bezel, scale, face, glass, wellDisc,
    lampShows, telltales, telltale, lens,
    stadium, roundRect, circle, housing, well, insetShadow, worn, screw, dzus, stencil, panel, materialFill,
    lamp, lcd, lcdWindow, lcdDigits, lcdBars, lcdArc, lcdWash, band, ring, faceLight,
    live, over, toPage,
    /** Asks for another frame after this one (call it in the live pass while a design's own eased needle moves): the
     * page draws only while something moves, and it cannot see a design's own easing. */
    again() {
      if (st.pass === "live") st.again = true;
    },
    /** For parts that draw by hand: the context with the layout's transform set (design units). */
    ctx() {
      begin();
      return st.ctx;
    },
    /** The device pixel of a design point, and the device pixels per design unit. */
    dev,
    ink,
    // filled in below
    small: null as unknown as (cx: number, cy: number, r: number, sweep: number, frac: number, lowLabel: string, highLabel: string, name: string, redTo: number, f: Frame) => void,
    caption: null as unknown as (x: number, y: number, w: number, h: number, label: string, on: boolean, rgb: Rgb, glow: number) => void,
  };

  // ------------------------------------------------------------------------------------------------- gauges

  /** A small gauge: a scale of +-sweep degrees, its low end red up to `redTo`, labels at both ends and a name under
   * the pivot. */
  function small(cx: number, cy: number, r: number, sweep: number, frac: number, lowLabel: string, highLabel: string, name: string, redTo: number, f: Frame) {
    const col = ink(f.glow);
    const red = ink(f.glow, logic.RED);
    arc(cx, cy, sweep, 0, redTo, r, red, 0.6);
    arc(cx, cy, sweep, redTo, 1, r, col, 0.6);
    for (let i = 0; i <= 4; i++) {
      const fr = i / 4;
      tick(cx, cy, sweep, fr, r, r - (i % 2 === 0 ? 3 : 1.8), fr < redTo ? red : col, 0.6);
    }
    const [lx, ly] = polar(cx, cy, sweep, 0, r);
    text(lowLabel, lx - 0.6, ly + 4, red, 0.44, 2);
    const [hx, hy] = polar(cx, cy, sweep, 1, r);
    text(highLabel, hx + 0.6, hy + 4, col, 0.44, 2);
    text(name, cx, cy + 4.6, col, 0.36, 2);
    needleAt(cx, cy, sweep, frac, r - 1.5, 2, 0.8, f.powered);
    hub(cx, cy, 1.5);
  }
  L.small = small;

  /** A weapon temperature gauge: cold at the left end, red from the overheat warning up. */
  function heat(cx: number, cy: number, r: number, sweep: number, frac: number, name: string, f: Frame) {
    const col = ink(f.glow);
    const red = ink(f.glow, logic.RED);
    const warn = logic.HEAT_WARN;
    arc(cx, cy, sweep, 0, warn, r, col, 0.6);
    arc(cx, cy, sweep, warn, 1, r - 0.5, red, 1.6);
    for (let i = 0; i <= 5; i++) {
      const fr = i / 5;
      tick(cx, cy, sweep, fr, r, r - (i % 5 === 0 ? 3 : 1.8), fr >= warn ? red : col, 0.6);
    }
    const [lx, ly] = polar(cx, cy, sweep, 0, r);
    text("C", lx - 0.6, ly + 4, col, 0.44, 2);
    const [hx, hy] = polar(cx, cy, sweep, 1, r);
    text("H", hx + 0.6, hy + 4, red, 0.44, 2);
    text(name, cx, cy + 4.6, col, 0.36, 2);
    needleAt(cx, cy, sweep, frac, r - 1.5, 2, 0.8, f.powered);
    hub(cx, cy, 1.5);
  }

  /** Whether the overheat caption shows lit (Lua decided it). */
  function heatLamp(f: Frame) {
    return f.heatLamp;
  }

  /** A rev counter's markings and needle on a dial already drawn: 0..top, a number every `major`, a tick halfway,
   * the red band from the redline. */
  function revs(cx: number, cy: number, r: number, sweep: number, top: number, major: number, f: Frame, col: Paint, red: Paint, ly: number) {
    const size = r / 21;
    arc(cx, cy, sweep, logic.REDLINE, 1, r - 1.6 * size, red, 1.8 * size);
    const steps = Math.round((top / major) * 2);
    for (let i = 0; i <= steps; i++) {
      const frac = i / steps;
      const tc = frac >= logic.REDLINE ? red : col;
      if (i % 2 === 0) {
        tick(cx, cy, sweep, frac, r - 0.8, r - 4 * size, tc, 0.8);
        const [lx, lyy] = polar(cx, cy, sweep, frac, r - 7.6 * size);
        text(String((i / 2) * major), lx, lyy, tc, ly);
      } else tick(cx, cy, sweep, frac, r - 0.8, r - 2.6 * size, tc, 0.5);
    }
    needleAt(cx, cy, sweep, f.rpmShare, r - 2, 3.5 * size, 1.1 * size, f.powered);
    hub(cx, cy, 2.4 * size);
  }

  /** An arc of `n` separate segments at radius r, from `from` to `to` degrees clockwise from straight up, segment i
   * (1-based) drawn in colourOf(i): an LCD bar graph bent round a dial. */
  function segments(cx: number, cy: number, r: number, from: number, to: number, n: number, colourOf: (i: number) => Paint, width: number) {
    const step = (to - from) / n;
    for (let i = 1; i <= n; i++) {
      const [ax, ay] = at(cx, cy, from + (i - 1) * step + step * 0.14, r);
      const [bx, by] = at(cx, cy, from + i * step - step * 0.14, r);
      stroke(ax, ay, bx, by, colourOf(i), width);
    }
  }

  const parts = { st, S, begin, identity, dev, colourOf, drawsObject, MIN_W };
  // the flight instruments and the annunciator captions (./flight.ts); the radio's TX caption is one of them
  const flight = flightPart(L, parts);
  L.caption = flight.caption;
  const ign = ignitionPart(L, parts);
  const radio = radioPart(L, parts);

  return Object.assign(L, {
    heat, heatLamp, revs, segments,
    horizon: flight.horizon, tape: flight.tape, airspeed: flight.airspeed, altimeter: flight.altimeter,
    climb: flight.climb, gyro: flight.gyro, pointer: flight.pointer, pointerAt: flight.pointerAt,
    gaugeWindow: flight.gaugeWindow, captionBlock: flight.captionBlock,
    ignition: ign.ignition,
    radio: radio.radio,
    /** Has this layout drawn a photograph for `name` yet (else its stand-in)? For checks only. */
    hasPhoto: (name: string) => photo(name) !== null,
  });
}

export type Inner = {
  st: Stage;
  S: number;
  begin: () => void;
  identity: () => void;
  dev: (x: number, y: number) => [number, number];
  colourOf: (p: Paint) => string | null;
  drawsObject: () => boolean;
  MIN_W: number;
};

export type { Ink, Paint };
