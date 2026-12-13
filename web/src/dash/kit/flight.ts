// The flight instruments of the aircraft panels (L.horizon, L.tape, L.gyro, L.airspeed, L.altimeter, L.climb), the
// annunciator captions (L.caption) and the boxes they sit in (L.gaugeWindow, L.captionBlock): steam gauges behind
// glass, drawn as the real things are built.
//
//   - The attitude indicator is a ball and a bank ring painted sky over ground, turning and sliding behind a fixed
//     aircraft symbol on its stalk; the bank index is fixed to the case.
//   - The heading tape is a printed card sliding under a lubber line, the directional gyro a printed card turning.
//   - Pointers are white painted metal, lit by the panel's lamps, with their shadow on the face.
//   - Captions are legend windows: dark tinted glass when off, glowing in their colour with a bloom when on.
//
// Every moving part is a sprite rendered once (Stage.part) at device size and only slid, turned or faded per frame:
// the ball as one tall strip, the ring and the gyro card as one disc each, the tape as one long strip, a pointer as a
// body and a shadow. Fixed parts over the moving ones (the aircraft symbols, the shading that makes the ball a sphere,
// the drum shading of the tape) are drawn in the over pass, under the glass.
import { P } from "../palette";
import type { Rgb } from "../types";
import { blank, rng } from "./assets";
import type { Frame } from "./frame";
import type { Inner, Layout } from "./layout";
import { FAMILY, facetLight, needleShadow } from "./layout";
import { css, ink, mix, shade } from "./paint";

const TAU = Math.PI * 2;
const rad = (deg: number) => (deg * Math.PI) / 180;
const clamp = (v: number, lo: number, hi: number) => Math.max(lo, Math.min(hi, v));

type Sprite = { c: HTMLCanvasElement; ox: number; oy: number };

// the share of the attitude indicator's face the ball takes; the bank ring turns round it out to the face's edge
const BALL = 0.76;
// the compass card's labels every 30 degrees, as a directional gyro prints them
const CARD_LABEL: Record<number, string> = { 0: "N", 90: "E", 180: "S", 270: "W" };
const cardLabel = (d: number) => CARD_LABEL[d] ?? String(d / 10);

/** The attitude ball's paint: "civil" blue sky over brown ground, white marks; "military" grey sky over black ground,
 * black marks on the grey and white on the black (as a fighter's attitude indicator has it). */
export type BallLook = "civil" | "military";
const BALL_PAINT: Record<BallLook, { sky: Rgb; skyHigh: Rgb; ground: Rgb; groundLow: Rgb; skyMark: Rgb; groundMark: Rgb }> = {
  civil: { sky: P.AI_SKY, skyHigh: P.AI_SKY_HIGH, ground: P.AI_GROUND, groundLow: P.AI_GROUND_LOW, skyMark: P.AI_PAINT, groundMark: P.AI_PAINT },
  military: { sky: P.AI_GREY, skyHigh: P.AI_GREY_HIGH, ground: P.AI_BLACK, groundLow: P.AI_BLACK_LOW, skyMark: P.AI_MARK_DARK, groundMark: P.AI_PAINT },
};

export type FlightParts = Pick<
  Layout,
  "bezel" | "scale" | "arc" | "text" | "lcd" | "hub" | "stroke" | "live" | "over" | "well" | "insetShadow" | "roundRect" | "rect" | "style"
>;

export function flightPart(L: FlightParts, I: Inner) {
  const { st, S, dev, identity, begin, drawsObject, MIN_W } = I;
  const g = () => st.ctx;

  /** Sets a sprite's font for print `ly` high (the dx letter sizes), font 1 numerals, 2 spaced capitals; returns em. */
  function font(x: CanvasRenderingContext2D, ly: number, kind: number) {
    const em = (kind === 1 ? 8.6 : 7.2) * ly;
    x.font = `${kind === 1 ? 600 : 500} ${em.toFixed(3)}px ${FAMILY}`;
    (x as CanvasRenderingContext2D & { letterSpacing: string }).letterSpacing = kind === 1 ? "0px" : `${(em * 0.07).toFixed(3)}px`;
    x.textAlign = "center";
    x.textBaseline = "alphabetic";
    return em;
  }

  /** Print centred on (x, y) in a sprite drawn in design units. */
  function print(x: CanvasRenderingContext2D, s: string, px: number, py: number, ly: number, kind: number) {
    const em = font(x, ly, kind);
    x.fillText(s, px + (kind === 1 ? 0 : em * 0.035), py + em * 0.35);
  }

  /** Draws a sprite at design point (x, y) turned `deg` clockwise about its origin, at `alpha`. */
  function put(sp: Sprite, x: number, y: number, deg = 0, alpha = 1) {
    if (alpha <= 0) return;
    const ctx = g();
    const [dx, dy] = dev(x, y);
    identity();
    ctx.globalAlpha = alpha;
    if (deg) {
      ctx.translate(dx, dy);
      ctx.rotate(rad(deg));
      ctx.drawImage(sp.c, -sp.ox, -sp.oy);
    } else ctx.drawImage(sp.c, Math.round(dx - sp.ox), Math.round(dy - sp.oy));
    ctx.globalAlpha = 1;
  }

  /** A square sprite `span` design units across, drawn in design units about its middle. */
  function square(key: string, span: number, paint: (x: CanvasRenderingContext2D) => void): Sprite {
    const n = Math.ceil(span * S);
    const c = st.part(key, () => {
      const c = blank(n, n);
      const x = c.getContext("2d")!;
      x.setTransform(S, 0, 0, S, n / 2, n / 2);
      paint(x);
      return c;
    });
    return { c, ox: n / 2, oy: n / 2 };
  }

  // ------------------------------------------------------------------------------------------------- pointers

  /** The outline of an instrument pointer: a slim arrow out to `reach`, a narrow shank, a round counterweight behind. */
  function pointerPath(x: CanvasRenderingContext2D, reach: number, tail: number, width: number) {
    const hw = width / 2;
    const shoulder = -reach + Math.min(reach * 0.3, width * 2.6);
    x.beginPath();
    x.moveTo(0, -reach);
    x.lineTo(hw, shoulder);
    x.lineTo(hw * 0.5, 0);
    x.lineTo(hw * 0.5, tail);
    x.lineTo(-hw * 0.5, tail);
    x.lineTo(-hw * 0.5, 0);
    x.lineTo(-hw, shoulder);
    x.closePath();
    if (tail > 1) {
      x.moveTo(hw * 1.15, tail);
      x.arc(0, tail, hw * 1.15, 0, TAU);
    }
  }

  function pointerSprite(reach: number, tail: number, width: number, kind: "dim" | "lit" | "shadow" | "hi" | "lo"): Sprite {
    const pad = kind === "shadow" ? 1.6 : 0.3;
    const wide = Math.max(width, width * 1.15 * 2) / 2 + pad;
    const cw = Math.ceil(wide * 2 * S);
    const ch = Math.ceil((reach + tail + width * 1.2 + pad * 2) * S);
    const ox = cw / 2;
    const oy = (pad + reach) * S;
    const c = st.part(`pointer:${kind}:${reach}:${tail}:${width}`, () => {
      const c = blank(cw, ch);
      const x = c.getContext("2d")!;
      x.setTransform(S, 0, 0, S, ox, oy);
      if (kind === "shadow") {
        // a soft penumbra round a darker core, as the kit's needles cast theirs
        x.filter = `blur(${(0.55 * S).toFixed(2)}px)`;
        pointerPath(x, reach, tail, width);
        x.fillStyle = "rgba(0,0,0,0.7)";
        x.fill();
        x.filter = `blur(${(0.2 * S).toFixed(2)}px)`;
        x.fillStyle = "rgba(0,0,0,0.85)";
        x.fill();
        return c;
      }
      if (kind === "hi" || kind === "lo") {
        // the left half of the crease: lit with a bright edge (hi), or in shade (lo); the right half is it mirrored
        x.beginPath();
        x.rect(-wide, -reach - 1, wide, reach + tail + width * 2 + 2);
        x.clip();
        pointerPath(x, reach, tail, width);
        x.fillStyle = kind === "hi" ? "rgba(255,255,255,0.32)" : "rgba(0,0,0,0.36)";
        x.fill();
        if (kind === "hi") {
          x.clip();
          x.lineWidth = Math.max(0.9 / S, width * 0.16);
          x.strokeStyle = "rgba(255,255,255,0.75)";
          x.stroke();
        }
        return c;
      }
      // white paint, the crease's facets shaded in screen space when drawn (see pointer)
      const rgb = kind === "lit" ? P.POINTER : P.POINTER_DIM;
      pointerPath(x, reach, tail, width);
      x.fillStyle = css(shade(rgb, 0.86));
      x.fill();
      x.lineWidth = Math.max(0.6 / S, 0.1);
      x.strokeStyle = "rgba(0,0,0,0.55)";
      x.stroke();
      return c;
    });
    return { c, ox, oy };
  }

  /** Draws a pointer sprite mirrored left to right (the right facet from the left one's sprite). */
  function putMirrored(sp: Sprite, x: number, y: number, deg: number, alpha: number) {
    if (alpha <= 0.01) return;
    const ctx = g();
    const [dx, dy] = dev(x, y);
    identity();
    ctx.globalAlpha = alpha;
    ctx.translate(dx, dy);
    ctx.rotate(rad(deg));
    ctx.scale(-1, 1);
    ctx.drawImage(sp.c, -sp.ox, -sp.oy);
    ctx.globalAlpha = 1;
  }

  /** A white instrument pointer at `deg` clockwise from straight up, lit by the panel's lamps (the glow now): its
   * shadow cast down and right, the facet of its crease towards the lamp at the top left bright, the other in shade. */
  function pointer(cx: number, cy: number, deg: number, reach: number, tail: number, width: number, _powered = true) {
    if (st.pass !== "live") return;
    const [sx, sy] = needleShadow(width);
    deg = deg || 1e-6; // always turned, so the mirrored facet lands on the same pixels as the rest
    put(pointerSprite(reach, tail, width, "shadow"), cx + sx, cy + sy, deg, 0.9);
    put(pointerSprite(reach, tail, width, "dim"), cx, cy, deg);
    put(pointerSprite(reach, tail, width, "lit"), cx, cy, deg, clamp(st.glow, 0, 1));
    const d = facetLight(deg);
    const hi = pointerSprite(reach, tail, width, "hi");
    const lo = pointerSprite(reach, tail, width, "lo");
    if (d > 0) {
      put(hi, cx, cy, deg, d);
      putMirrored(lo, cx, cy, deg, d);
    } else {
      putMirrored(hi, cx, cy, deg, -d);
      put(lo, cx, cy, deg, -d);
    }
  }

  /** pointer at frac along a sweep of +-sweep degrees (as needleAt). */
  function pointerAt(cx: number, cy: number, sweep: number, frac: number, reach: number, tail: number, width: number, powered = true) {
    pointer(cx, cy, -sweep + 2 * sweep * clamp(frac, -0.02, 1.02), reach, tail, width, powered);
  }

  // ------------------------------------------------------------------------------------------------- the attitude indicator

  /** The ball: a tall strip of sky over ground with the horizon across its middle and the pitch ladder, `ri` wide
   * either side, tall enough to slide a full face either way. hy: the horizon's row. */
  function ballStrip(r: number, ri: number, look: BallLook) {
    const paint = BALL_PAINT[look];
    const tall = ri + r + 1;
    const w = Math.ceil((ri + 0.6) * 2 * S);
    const h = Math.ceil(tall * 2 * S);
    const step = r / 3; // ten degrees of pitch
    const c = st.part(`ball:${look}:${r}`, () => {
      const c = blank(w, h);
      const x = c.getContext("2d")!;
      x.setTransform(S, 0, 0, S, w / 2, h / 2);
      const half = w / 2 / S;
      const sky = x.createLinearGradient(0, -tall, 0, 0);
      sky.addColorStop(0, css(paint.skyHigh));
      sky.addColorStop(0.55, css(mix(paint.skyHigh, paint.sky, 0.7)));
      sky.addColorStop(1, css(paint.sky));
      x.fillStyle = sky;
      x.fillRect(-half, -tall, half * 2, tall);
      const ground = x.createLinearGradient(0, 0, 0, tall);
      ground.addColorStop(0, css(paint.ground));
      ground.addColorStop(1, css(paint.groundLow));
      x.fillStyle = ground;
      x.fillRect(-half, 0, half * 2, tall);
      // the paint's wear: faint mottling and specks
      const rnd = rng(Math.round(r * 97));
      for (let i = 0; i < 70; i++) {
        const px = (rnd() * 2 - 1) * half;
        const py = (rnd() * 2 - 1) * tall;
        x.fillStyle = rnd() < 0.5 ? "rgba(0,0,0,0.10)" : "rgba(255,250,240,0.06)";
        x.beginPath();
        x.arc(px, py, 0.15 + rnd() * rnd() * 1.6, 0, TAU);
        x.fill();
      }
      // the horizon: a soft white line
      x.save();
      x.filter = `blur(${(0.35 * S).toFixed(2)}px)`;
      x.fillStyle = css(P.AI_PAINT, 0.45);
      x.fillRect(-half, -0.45, half * 2, 0.9);
      x.restore();
      x.fillStyle = css(P.AI_PAINT);
      x.fillRect(-half, -0.22, half * 2, 0.44);
      // the pitch ladder: a line every ten degrees numbered at both ends, a short one between, out to thirty
      for (const deg of [-30, -25, -20, -15, -10, -5, 5, 10, 15, 20, 25, 30]) {
        const y = -(deg / 10) * step;
        x.fillStyle = css(deg > 0 ? paint.skyMark : paint.groundMark, 0.92);
        const major = deg % 10 === 0;
        const lw = major ? ri * (0.2 + Math.abs(deg) * 0.006) : ri * 0.12;
        x.fillRect(-lw, y - 0.16, lw * 2, 0.32);
        if (major) {
          print(x, String(Math.abs(deg)), -lw - 1.6, y, 0.25, 1);
          print(x, String(Math.abs(deg)), lw + 1.6, y, 0.25, 1);
        }
      }
      return c;
    });
    return { c, hy: h / 2 };
  }

  /** The bank ring: sky over ground round the ball, its marks at 10, 20, 30, 45, 60 and 90 degrees either side. */
  function bankRing(r: number, ri: number, look: BallLook) {
    const paint = BALL_PAINT[look];
    return square(`bankring:${look}:${r}`, (r + 0.4) * 2, (x) => {
      x.beginPath();
      x.arc(0, 0, r + 0.2, 0, TAU);
      x.arc(0, 0, ri - 0.4, 0, TAU, true);
      x.save();
      x.clip("evenodd");
      x.fillStyle = css(shade(paint.sky, 0.82));
      x.fillRect(-r - 1, -r - 1, r * 2 + 2, r + 1);
      x.fillStyle = css(shade(paint.ground, 0.82));
      x.fillRect(-r - 1, 0, r * 2 + 2, r + 1);
      x.restore();
      x.strokeStyle = x.fillStyle = css(paint.skyMark);
      x.lineCap = "butt";
      const mark = (deg: number, r1: number, w: number) => {
        const a = rad(deg);
        x.lineWidth = w;
        x.beginPath();
        x.moveTo(Math.sin(a) * (r - 0.1), -Math.cos(a) * (r - 0.1));
        x.lineTo(Math.sin(a) * r1, -Math.cos(a) * r1);
        x.stroke();
      };
      const band = r - ri;
      for (const s of [-1, 1]) {
        for (const d of [10, 20]) mark(s * d, r - band * 0.45, 0.32);
        mark(s * 30, ri, 0.45);
        mark(s * 60, ri, 0.45);
        mark(s * 90, ri + band * 0.3, 0.45);
        // the 45 degree marks: small triangles pointing in
        const a = rad(s * 45);
        const [ux, uy] = [Math.sin(a), -Math.cos(a)];
        const [px, py] = [-uy, ux];
        x.beginPath();
        x.moveTo(ux * (r - 0.15) + px * 0.55, uy * (r - 0.15) + py * 0.55);
        x.lineTo(ux * (r - 0.15) - px * 0.55, uy * (r - 0.15) - py * 0.55);
        x.lineTo(ux * (r - band * 0.6), uy * (r - band * 0.6));
        x.closePath();
        x.fill();
      }
      // the zero: a white triangle pointing up at the fixed index
      x.beginPath();
      x.moveTo(-0.9, -ri - 0.2);
      x.lineTo(0.9, -ri - 0.2);
      x.lineTo(0, -r + band * 0.25);
      x.closePath();
      x.fill();
    });
  }

  /** What makes the ball a sphere behind glass: the lamp on its upper left, its edge falling away into shadow, the gap
   * between ball and ring, and the bezel's shadow on both (fixed to the case; over pass). */
  function ballShade(r: number, ri: number) {
    return square(`ballshade:${r}`, (r + 0.4) * 2, (x) => {
      x.save();
      x.beginPath();
      x.arc(0, 0, ri, 0, TAU);
      x.clip();
      const sphere = x.createRadialGradient(-ri * 0.28, -ri * 0.34, 0, 0, 0, ri);
      sphere.addColorStop(0, "rgba(255,250,240,0.16)");
      sphere.addColorStop(0.35, "rgba(255,250,240,0.03)");
      sphere.addColorStop(0.72, "rgba(0,0,0,0.12)");
      sphere.addColorStop(1, "rgba(0,0,0,0.62)");
      x.fillStyle = sphere;
      x.fillRect(-ri, -ri, ri * 2, ri * 2);
      x.restore();
      // the gap between the ball and the ring
      x.lineWidth = 0.4;
      x.strokeStyle = "rgba(0,0,0,0.75)";
      x.beginPath();
      x.arc(0, 0, ri, 0, TAU);
      x.stroke();
      // the ring is a flat band in a deep case: darker towards the bezel
      x.save();
      x.beginPath();
      x.arc(0, 0, r + 0.3, 0, TAU);
      x.arc(0, 0, ri + 0.2, 0, TAU, true);
      x.clip("evenodd");
      const band = x.createRadialGradient(0, 0, ri, 0, 0, r + 0.3);
      band.addColorStop(0, "rgba(0,0,0,0.05)");
      band.addColorStop(1, "rgba(0,0,0,0.4)");
      x.fillStyle = band;
      x.fillRect(-r - 1, -r - 1, r * 2 + 2, r * 2 + 2);
      x.restore();
      // the bezel's shadow, deepest top left
      x.beginPath();
      x.arc(0, 0, r + 0.3, 0, TAU);
      x.clip();
      const sh = x.createRadialGradient(r * 0.06, r * 0.1, Math.max(0, r - 4.6), r * 0.06, r * 0.1, r + 1);
      sh.addColorStop(0, "rgba(0,0,0,0)");
      sh.addColorStop(0.65, "rgba(0,0,0,0.3)");
      sh.addColorStop(1, "rgba(0,0,0,0.9)");
      x.fillStyle = sh;
      x.fillRect(-r - 1, -r - 1, r * 2 + 2, r * 2 + 2);
    });
  }

  /** The fixed parts in front of the ball: the aircraft symbol on its stalk, its shadow on the ball, and the bank
   * index at the top of the case (over pass). */
  function ballSymbol(r: number, ri: number) {
    return square(`ballsymbol:${r}`, (r + 1) * 2, (x) => {
      const wing = () => {
        x.beginPath();
        // the wings: a bar either side stepping down to the centre, the dot in the middle
        for (const s of [-1, 1]) {
          x.moveTo(s * ri * 0.86, -0.42);
          x.lineTo(s * ri * 0.3, -0.42);
          x.lineTo(s * ri * 0.16, ri * 0.12);
          x.lineTo(s * ri * 0.16 - s * 0.5, ri * 0.12 + 0.55);
          x.lineTo(s * ri * 0.3 - s * 0.25, 0.42);
          x.lineTo(s * ri * 0.86, 0.42);
          x.closePath();
        }
        x.moveTo(0.95, 0);
        x.arc(0, 0, 0.95, 0, TAU);
      };
      // the stalk: a slim post from the case up to the symbol, flaring a little at its foot
      const foot = Math.max(0.55, ri * 0.065);
      const stalk = () => {
        x.beginPath();
        x.moveTo(-0.26, 0);
        x.lineTo(0.26, 0);
        x.lineTo(foot * 0.8, ri * 0.8);
        x.quadraticCurveTo(foot, ri * 0.92, foot * 1.9, ri + 0.4);
        x.lineTo(-foot * 1.9, ri + 0.4);
        x.quadraticCurveTo(-foot, ri * 0.92, -foot * 0.8, ri * 0.8);
        x.closePath();
      };
      // the shadows on the ball
      x.save();
      x.filter = `blur(${(0.5 * S).toFixed(2)}px)`;
      x.translate(0.35, 0.7);
      x.fillStyle = "rgba(0,0,0,0.55)";
      stalk();
      x.fill();
      wing();
      x.fill();
      x.restore();
      // the stalk: black painted metal, its left edge catching the lamp
      x.save();
      x.beginPath();
      x.arc(0, 0, ri, 0, TAU);
      x.clip();
      const sg = x.createLinearGradient(-foot, 0, foot, 0);
      sg.addColorStop(0, css(mix(P.KNURL_LIGHT, P.LIGHT, 0.25)));
      sg.addColorStop(0.4, css(mix(P.KNURL, P.KNURL_LIGHT, 0.45)));
      sg.addColorStop(1, css(P.KNURL));
      x.fillStyle = sg;
      stalk();
      x.fill();
      x.restore();
      // the symbol: orange paint, a lighter top edge
      const og = x.createLinearGradient(0, -1, 0, ri * 0.2);
      og.addColorStop(0, css(mix(P.AI_SYMBOL, [255, 255, 255], 0.3)));
      og.addColorStop(0.35, css(P.AI_SYMBOL));
      og.addColorStop(1, css(shade(P.AI_SYMBOL, 0.6)));
      x.fillStyle = og;
      wing();
      x.fill();
      x.lineWidth = 0.12;
      x.strokeStyle = "rgba(0,0,0,0.6)";
      x.stroke();
      // the bank index: an orange triangle fixed to the case at the top, pointing down at the ring
      x.beginPath();
      x.moveTo(-1.1, -r - 0.1);
      x.lineTo(1.1, -r - 0.1);
      x.lineTo(0, -r + (r - ri) * 0.62);
      x.closePath();
      x.fillStyle = css(P.AI_SYMBOL);
      x.fill();
      x.stroke();
    });
  }

  /** An artificial horizon of radius r: the ball and the bank ring sky over ground, tilting against the bank (`roll`
   * degrees, right positive) and sinking as the nose rises (`pitch` degrees, pinned at 30), behind the fixed aircraft
   * symbol. Lit by the panel's lamps (glow); unlit it is still there, dimmer. look: the ball's paint (BallLook). */
  function horizon(cx: number, cy: number, r: number, pitch: number, roll: number, glow: number, look: BallLook = "civil") {
    const ri = r * BALL;
    // the fixed parts under the glass first: in the over pass bezel() lays its glass over them
    L.over(() => {
      put(ballShade(r, ri), cx, cy);
      put(ballSymbol(r, ri), cx, cy);
    });
    L.bezel(cx, cy, r);
    L.live(() => {
      const ctx = g();
      const [dx, dy] = dev(cx, cy);
      identity();
      ctx.save();
      ctx.beginPath();
      ctx.arc(dx, dy, (r + 0.05) * S, 0, TAU);
      ctx.clip();
      ctx.translate(dx, dy);
      ctx.rotate(rad(-roll));
      const ring = bankRing(r, ri, look);
      ctx.drawImage(ring.c, -ring.ox, -ring.oy);
      ctx.beginPath();
      ctx.arc(0, 0, ri * S, 0, TAU);
      ctx.clip();
      const ball = ballStrip(r, ri, look);
      const d = clamp((pitch / 30) * r, -r, r);
      ctx.drawImage(ball.c, -ball.c.width / 2, d * S - ball.hy);
      ctx.restore();
      // the panel's lamps on the paint
      const dark = 1 - (0.45 + 0.55 * clamp(glow, 0, 1));
      if (dark > 0.01) {
        ctx.fillStyle = `rgba(0,0,0,${dark.toFixed(3)})`;
        ctx.beginPath();
        ctx.arc(dx, dy, (r + 0.05) * S, 0, TAU);
        ctx.fill();
      }
    });
  }

  // ------------------------------------------------------------------------------------------------- the heading tape

  const TAPE_FROM = -60; // the strip's first degree; it runs on to 420 so any heading +-45 is on it

  /** The tape's printed card from TAPE_FROM to 420 degrees, w units per 90 degrees, h tall; lit: the print backlit with
   * its bloom, else the dull print. */
  function tapeStrip(w: number, h: number, lit: boolean) {
    const per = w / 90; // design units per degree
    const cw = Math.ceil(480 * per * S);
    const ch = Math.ceil(h * S);
    return st.part(`tape:${w}:${h}:${lit ? 1 : 0}`, () => {
      const c = blank(cw, ch);
      const x = c.getContext("2d")!;
      x.setTransform(S, 0, 0, S, 0, 0);
      const bg = x.createLinearGradient(0, 0, 0, h);
      bg.addColorStop(0, css(P.FACE));
      bg.addColorStop(0.5, css(mix(P.FACE, P.KNURL, 0.5)));
      bg.addColorStop(1, css(P.FACE));
      x.fillStyle = bg;
      x.fillRect(0, 0, cw / S, h);
      const marks = (colour: string) => {
        x.fillStyle = colour;
        for (let d = TAPE_FROM; d <= 420; d += 5) {
          const px = (d - TAPE_FROM) * per;
          const deg = ((d % 360) + 360) % 360;
          if (deg % 30 === 0) {
            x.fillRect(px - 0.3, 0, 0.6, h * 0.3);
            const label = CARD_LABEL[deg] ?? String(deg / 10);
            print(x, label, px, h * 0.66, 0.42, CARD_LABEL[deg] ? 2 : 1);
          } else if (deg % 10 === 0) x.fillRect(px - 0.2, 0, 0.4, h * 0.22);
          else x.fillRect(px - 0.15, 0, 0.3, h * 0.13);
        }
      };
      if (lit) {
        x.save();
        x.globalCompositeOperation = "lighter";
        x.filter = `blur(${(0.6 * S).toFixed(2)}px)`;
        marks(css(P.LIT_INK, 0.45));
        x.restore();
        marks(css(P.LIT_INK));
      } else marks(css(P.UNLIT_INK));
      return c;
    });
  }

  /** A heading tape w wide centred on (cx, y): 90 degrees of a printed compass card sliding behind a slot in the panel,
   * under a fixed lubber line (red while the panel has power). */
  function tape(cx: number, y: number, w: number, h: number, heading: number, glow: number, powered: boolean) {
    const x0 = cx - w / 2;
    const slot = L.roundRect(x0, y, w, h, 0.8);
    if (drawsObject()) {
      // the slot's surround: a black frame standing proud of the panel
      L.well(L.roundRect(x0 - 1, y - 1, w + 2, h + 2, 1.4), P.WELL, 0.6);
    }
    L.live(() => {
      const ctx = g();
      const per = w / 90;
      const sx = (heading - 45 - TAPE_FROM) * per * S;
      const [dx, dy] = dev(x0, y);
      identity();
      const unlit = tapeStrip(w, h, false);
      ctx.drawImage(unlit, sx, 0, w * S, unlit.height, dx, dy, w * S, h * S);
      if (glow > 0) {
        ctx.globalAlpha = clamp(glow, 0, 1);
        ctx.drawImage(tapeStrip(w, h, true), sx, 0, w * S, unlit.height, dx, dy, w * S, h * S);
        ctx.globalAlpha = 1;
      }
      // the lubber line
      const lubber = powered ? P.NEEDLE_LIT : P.NEEDLE_DARK;
      if (powered && glow > 0) L.stroke(cx, y, cx, y + h, css(lubber, 0.3 * glow), 1.8);
      L.stroke(cx, y - 0.6, cx, y + h + 0.6, css(lubber), 0.8);
    });
    L.over(() => {
      const ctx = g();
      begin();
      ctx.save();
      ctx.beginPath();
      slot.trace(ctx);
      ctx.clip();
      // the card is a drum: it turns away into the dark at both ends
      const drum = ctx.createLinearGradient(x0, 0, x0 + w, 0);
      drum.addColorStop(0, "rgba(0,0,0,0.95)");
      drum.addColorStop(0.16, "rgba(0,0,0,0.35)");
      drum.addColorStop(0.32, "rgba(0,0,0,0)");
      drum.addColorStop(0.68, "rgba(0,0,0,0)");
      drum.addColorStop(0.84, "rgba(0,0,0,0.35)");
      drum.addColorStop(1, "rgba(0,0,0,0.95)");
      ctx.fillStyle = drum;
      ctx.fillRect(x0, y, w, h);
      // the glass over the slot
      const gl = ctx.createLinearGradient(0, y, 0, y + h);
      gl.addColorStop(0, "rgba(255,255,255,0.13)");
      gl.addColorStop(0.3, "rgba(255,255,255,0.03)");
      gl.addColorStop(1, "rgba(255,255,255,0)");
      ctx.fillStyle = gl;
      ctx.fillRect(x0, y, w, h);
      ctx.restore();
      L.insetShadow(slot, 0.7);
    });
  }

  // ------------------------------------------------------------------------------------------------- the directional gyro

  /** The gyro's compass card of radius rc: a tick every 5 degrees, longer every 10, a label every 30 read from the
   * centre (N 3 6 E 12 ...). lit: the print backlit with its bloom. */
  function gyroCard(rc: number, lit: boolean) {
    return square(`gyrocard:${rc}:${lit ? 1 : 0}`, (rc + 0.6) * 2, (x) => {
      x.fillStyle = css(P.FACE);
      x.beginPath();
      x.arc(0, 0, rc, 0, TAU);
      x.fill();
      x.lineWidth = 0.18;
      x.strokeStyle = "rgba(255,255,255,0.08)";
      x.beginPath();
      x.arc(0, 0, rc - 0.1, 0, TAU);
      x.stroke();
      const marks = (colour: string) => {
        x.fillStyle = colour;
        for (let d = 0; d < 360; d += 5) {
          x.save();
          x.rotate(rad(d));
          const long = d % 30 === 0 ? 2.4 : d % 10 === 0 ? 1.8 : 1.1;
          const wide = d % 10 === 0 ? 0.38 : 0.26;
          x.fillRect(-wide / 2, -rc + 0.2, wide, long);
          if (d % 30 === 0) {
            const label = cardLabel(d);
            print(x, label, 0, -rc + 4.5, CARD_LABEL[d] ? 0.42 : 0.35, CARD_LABEL[d] ? 2 : 1);
          }
          x.restore();
        }
      };
      if (lit) {
        x.save();
        x.globalCompositeOperation = "lighter";
        x.filter = `blur(${(0.6 * S).toFixed(2)}px)`;
        marks(css(P.LIT_INK, 0.45));
        x.restore();
        marks(css(P.LIT_INK));
      } else marks(css(P.UNLIT_INK));
    });
  }

  /** The gyro's fixed parts over the card: the bezel's shadow on it, the aircraft from above in orange paint. */
  function gyroFront(r: number, rc: number) {
    return square(`gyrofront:${r}`, (r + 1) * 2, (x) => {
      x.save();
      x.beginPath();
      x.arc(0, 0, r + 0.3, 0, TAU);
      x.clip();
      const sh = x.createRadialGradient(r * 0.06, r * 0.1, Math.max(0, rc - 3.6), r * 0.06, r * 0.1, r + 1);
      sh.addColorStop(0, "rgba(0,0,0,0)");
      sh.addColorStop(0.7, "rgba(0,0,0,0.3)");
      sh.addColorStop(1, "rgba(0,0,0,0.88)");
      x.fillStyle = sh;
      x.fillRect(-r - 1, -r - 1, r * 2 + 2, r * 2 + 2);
      x.restore();
      const plane = () => {
        x.beginPath();
        x.moveTo(0, -4.2);
        x.quadraticCurveTo(0.55, -3.6, 0.5, -1.6);
        x.lineTo(4, -0.4);
        x.lineTo(4, 0.5);
        x.lineTo(0.45, 0.3);
        x.lineTo(0.3, 2.6);
        x.lineTo(1.7, 3.3);
        x.lineTo(1.7, 3.9);
        x.lineTo(-1.7, 3.9);
        x.lineTo(-1.7, 3.3);
        x.lineTo(-0.3, 2.6);
        x.lineTo(-0.45, 0.3);
        x.lineTo(-4, 0.5);
        x.lineTo(-4, -0.4);
        x.lineTo(-0.5, -1.6);
        x.quadraticCurveTo(-0.55, -3.6, 0, -4.2);
        x.closePath();
      };
      x.save();
      x.filter = `blur(${(0.45 * S).toFixed(2)}px)`;
      x.translate(0.3, 0.6);
      x.fillStyle = "rgba(0,0,0,0.6)";
      plane();
      x.fill();
      x.restore();
      const og = x.createLinearGradient(-4, -4, 4, 4);
      og.addColorStop(0, css(mix(P.AI_SYMBOL, [255, 255, 255], 0.3)));
      og.addColorStop(0.5, css(P.AI_SYMBOL));
      og.addColorStop(1, css(shade(P.AI_SYMBOL, 0.62)));
      x.fillStyle = og;
      plane();
      x.fill();
      x.lineWidth = 0.12;
      x.strokeStyle = "rgba(0,0,0,0.6)";
      x.stroke();
    });
  }

  /** A directional gyro: the compass card turning under a fixed aircraft, the fixed 45 degree marks round it and the
   * lubber line at the top (red while the panel has power). */
  function gyro(cx: number, cy: number, r: number, heading: number, f: Frame) {
    const rc = r - 1.9;
    L.over(() => put(gyroFront(r, rc), cx, cy));
    L.bezel(cx, cy, r);
    // the index marks on the case, every 45 degrees
    const col = ink(f.glow);
    for (let d = 45; d < 360; d += 45) {
      const a = rad(d);
      const [ux, uy] = [Math.sin(a), -Math.cos(a)];
      L.stroke(cx + ux * (r - 0.15), cy + uy * (r - 0.15), cx + ux * (rc + 0.25), cy + uy * (rc + 0.25), col, 0.5);
    }
    L.live(() => {
      put(gyroCard(rc, false), cx, cy, -heading);
      if (f.glow > 0) put(gyroCard(rc, true), cx, cy, -heading, clamp(f.glow, 0, 1));
      const lubber = f.powered ? P.NEEDLE_LIT : P.NEEDLE_DARK;
      const ctx = g();
      begin();
      ctx.beginPath();
      ctx.moveTo(cx - 0.9, cy - r + 0.1);
      ctx.lineTo(cx + 0.9, cy - r + 0.1);
      ctx.lineTo(cx + 0.22, cy - rc + 2.6);
      ctx.lineTo(cx - 0.22, cy - rc + 2.6);
      ctx.closePath();
      ctx.fillStyle = css(lubber);
      ctx.fill();
    });
  }

  // ------------------------------------------------------------------------------------------------- dials

  /** An airspeed indicator: 0..top knots, numbered every `major`, coloured range arcs ({ from, to, rgb } shares). */
  function airspeed(cx: number, cy: number, r: number, knots: number, top: number, major: number, arcs: readonly [number, number, Rgb][], f: Frame) {
    const sweep = 150;
    L.bezel(cx, cy, r);
    for (const band of arcs) L.arc(cx, cy, sweep, band[0], band[1], r - 1.4, ink(f.glow, band[2]), 1.4);
    const col = ink(f.glow);
    L.scale(cx, cy, r, sweep, top, major, 2, col, 0.36);
    L.text("KT", cx, cy + 5.5, col, 0.36, 2);
    pointerAt(cx, cy, sweep, clamp(knots / top, 0, 1), r - 1.6, 2.6, 1.1, f.powered);
    L.hub(cx, cy, 1.8);
  }

  /** An altimeter: a long pointer once round per 1000 ft, a short broad one per 10000 ft, the height in digits. */
  function altimeter(cx: number, cy: number, r: number, feet: number, f: Frame) {
    feet = Math.max(0, feet);
    L.bezel(cx, cy, r);
    const col = ink(f.glow);
    for (let i = 0; i <= 49; i++) {
      const a = rad(i * 7.2);
      const [ux, uy] = [Math.sin(a), -Math.cos(a)];
      const r2 = r - (i % 5 === 0 ? 3 : 1.8);
      L.stroke(cx + ux * (r - 0.8), cy + uy * (r - 0.8), cx + ux * r2, cy + uy * r2, col, i % 5 === 0 ? 0.7 : 0.4);
      if (i % 5 === 0) L.text(String(i / 5), cx + ux * (r - 5.4), cy + uy * (r - 5.4), col, 0.36);
    }
    L.text("ALT", cx, cy - 4.2, col, 0.32, 2);
    L.lcd(cx - 5.2, cy + 2, 10.4, 3.8, 5, f.powered ? String(Math.floor(feet / 10 + 0.5) * 10) : null, P.LCD_INK, f);
    pointer(cx, cy, ((feet % 10000) / 10000) * 360, r * 0.52, 1.5, 1.8, f.powered);
    pointer(cx, cy, ((feet % 1000) / 1000) * 360, r - 1.8, 2.8, 0.85, f.powered);
    L.hub(cx, cy, 1.6);
  }

  /** A vertical speed indicator: level at nine o'clock, the pointer rising for a climb, +-2000 ft/min. */
  function climb(cx: number, cy: number, r: number, fpm: number, f: Frame) {
    L.bezel(cx, cy, r);
    const col = ink(f.glow);
    for (let i = -4; i <= 4; i++) {
      const a = rad(-90 + i * 40);
      const [ux, uy] = [Math.sin(a), -Math.cos(a)];
      const r2 = r - (i % 2 === 0 ? 3 : 1.8);
      L.stroke(cx + ux * (r - 0.8), cy + uy * (r - 0.8), cx + ux * r2, cy + uy * r2, col, i % 2 === 0 ? 0.7 : 0.4);
      if (i % 2 === 0) L.text(String(Math.abs(i) / 2), cx + ux * (r - 5.4), cy + uy * (r - 5.4), col, 0.36);
    }
    L.text("UP", cx + 3, cy - 4.4, col, 0.3, 2);
    L.text("DN", cx + 3, cy + 4.4, col, 0.3, 2);
    const share = clamp(fpm / 2000, -1, 1);
    pointer(cx, cy, -90 + share * 160, r - 1.8, 2.8, 0.95, f.powered);
    L.hub(cx, cy, 1.6);
  }

  // ------------------------------------------------------------------------------------------------- captions

  /** A lit legend window w x h with its bloom baked round it (device pixels; pad design units of bloom each side). */
  function captionSprite(w: number, h: number, label: string, rgb: Rgb): Sprite {
    const pad = 3;
    const cw = Math.ceil((w + pad * 2) * S);
    const ch = Math.ceil((h + pad * 2) * S);
    const c = st.part(`caption:${w}:${h}:${label}:${rgb.join(",")}`, () => {
      const c = blank(cw, ch);
      const x = c.getContext("2d")!;
      x.setTransform(S, 0, 0, S, pad * S, pad * S);
      const hot = mix(rgb, [255, 255, 255], 0.62);
      // the light leaking out over the frame
      x.save();
      x.filter = `blur(${(1.4 * S).toFixed(2)}px)`;
      x.fillStyle = css(rgb, 0.32);
      x.fillRect(0, 0, w, h);
      x.restore();
      // the window: the lens lit in its colour, brightest behind the legend
      x.save();
      x.beginPath();
      x.rect(0.45, 0.45, w - 0.9, h - 0.9);
      x.clip();
      const wash = x.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w * 0.62);
      wash.addColorStop(0, css(shade(rgb, 0.4)));
      wash.addColorStop(1, css(shade(rgb, 0.17)));
      x.fillStyle = wash;
      x.fillRect(0, 0, w, h);
      x.globalCompositeOperation = "lighter";
      x.filter = `blur(${(0.9 * S).toFixed(2)}px)`;
      x.fillStyle = css(rgb, 0.8);
      print(x, label, w / 2, h / 2, 0.36, 2);
      x.filter = "none";
      x.globalCompositeOperation = "source-over";
      x.fillStyle = css(hot);
      print(x, label, w / 2, h / 2, 0.36, 2);
      // the lens's own sheen along its top
      const gloss = x.createLinearGradient(0, 0, 0, h);
      gloss.addColorStop(0, "rgba(255,255,255,0.22)");
      gloss.addColorStop(0.35, "rgba(255,255,255,0.04)");
      gloss.addColorStop(1, "rgba(255,255,255,0)");
      x.fillStyle = gloss;
      x.fillRect(0, 0, w, h * 0.5);
      x.restore();
      return c;
    });
    return { c, ox: pad * S, oy: pad * S };
  }

  /** An annunciator caption: a legend window in a black frame. Off, dark glass tinted in its colour with the legend
   * barely there; on, the lens glows in its colour round a bright legend, its light spilling over the frame. */
  function caption(x: number, y: number, w: number, h: number, label: string, on: boolean, rgb: Rgb, glow: number) {
    if (drawsObject()) {
      const ctx = g();
      begin();
      // the frame: black anodised, its top edge catching the lamp
      ctx.fillStyle = css(P.CAPTION_FRAME);
      ctx.fillRect(x, y, w, h);
      ctx.fillStyle = "rgba(255,250,240,0.16)";
      ctx.fillRect(x, y, w, Math.max(MIN_W, 0.18));
      ctx.fillStyle = "rgba(0,0,0,0.6)";
      ctx.fillRect(x, y + h - 0.18, w, 0.18);
      // the lens: dark tinted glass
      ctx.fillStyle = css(mix(P.LENS, rgb, 0.07));
      ctx.fillRect(x + 0.45, y + 0.45, w - 0.9, h - 0.9);
      L.text(label, x + w / 2, y + h / 2, css(mix(P.LENS, rgb, 0.22)), 0.36, 2);
      L.insetShadow(L.roundRect(x + 0.45, y + 0.45, w - 0.9, h - 0.9, 0.2), 0.45);
      begin();
      const gloss = ctx.createLinearGradient(0, y, 0, y + h);
      gloss.addColorStop(0, "rgba(255,255,255,0.10)");
      gloss.addColorStop(0.4, "rgba(255,255,255,0.015)");
      gloss.addColorStop(1, "rgba(255,255,255,0)");
      ctx.fillStyle = gloss;
      ctx.fillRect(x + 0.45, y + 0.45, w - 0.9, (h - 0.9) * 0.5);
    }
    L.live(() => {
      if (!on) return;
      put(captionSprite(w, h, label, rgb), x, y, 0, Math.max(0.55, clamp(glow, 0, 1)));
    });
  }

  // ------------------------------------------------------------------------------------------------- boxes

  /** A rectangular instrument let into the panel: a black frame, a black face, glass over it (for small gauges that
   * share one case, as an engine cluster has them). */
  function gaugeWindow(x: number, y: number, w: number, h: number, r = 1.6) {
    const faceShape = L.roundRect(x, y, w, h, r);
    if (drawsObject()) {
      L.well(L.roundRect(x - 1.4, y - 1.4, w + 2.8, h + 2.8, r + 1.2), P.WELL, 0.5);
      const ctx = g();
      begin();
      // the frame: black anodised, lit along its top left
      const fr = ctx.createLinearGradient(x, y, x + w * 0.4, y + h);
      fr.addColorStop(0, css(P.KNURL_LIGHT));
      fr.addColorStop(0.25, css(P.KNURL));
      fr.addColorStop(1, css(P.WELL));
      ctx.beginPath();
      ctx.roundRect(x - 0.9, y - 0.9, w + 1.8, h + 1.8, r + 0.8);
      ctx.fillStyle = fr;
      ctx.fill();
      ctx.beginPath();
      faceShape.trace(ctx);
      const face = ctx.createRadialGradient(x + w * 0.4, y + h * 0.35, 0, x + w / 2, y + h / 2, Math.max(w, h) * 0.7);
      face.addColorStop(0, css(mix(P.FACE, P.KNURL, 0.45)));
      face.addColorStop(1, css(P.FACE));
      ctx.fillStyle = face;
      ctx.fill();
      L.insetShadow(faceShape, 1.1);
    }
    L.over(() => {
      const ctx = g();
      begin();
      ctx.save();
      ctx.beginPath();
      faceShape.trace(ctx);
      ctx.clip();
      const gl = ctx.createLinearGradient(x, y, x + w * 0.55, y + h);
      gl.addColorStop(0, "rgba(255,255,255,0.13)");
      gl.addColorStop(0.42, "rgba(255,255,255,0.03)");
      gl.addColorStop(0.43, "rgba(255,255,255,0)");
      gl.addColorStop(1, "rgba(255,255,255,0.025)");
      ctx.fillStyle = gl;
      ctx.fillRect(x, y, w, h);
      ctx.restore();
    });
  }

  /** The black plate an annunciator block is set into, recessed in the panel. */
  function captionBlock(x: number, y: number, w: number, h: number) {
    if (!drawsObject()) return;
    L.well(L.roundRect(x, y, w, h, 0.9), P.CAPTION_FRAME, 0.6);
  }

  return { horizon, tape, gyro, airspeed, altimeter, climb, caption, pointer, pointerAt, gaugeWindow, captionBlock };
}
