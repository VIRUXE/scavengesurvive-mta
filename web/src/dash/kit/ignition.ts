// The ignition switch (L.ignition): a chrome barrel on a round boss of the housing, the three key positions as
// engraved dots (the one the key is in lit), and what turns it: the brass key, an empty keyway, a forced and gouged
// slot with the tool in it, or the loose wires of a hotwired column swinging under it, sparking where they touch.
// The dx numbers (IGN_R, IGN_TICK_R, the wires' table, the spark's maths) are kept as they are.
import { P } from "../palette";
import type { Rgb } from "../types";
import { blank, photo, sprite } from "./assets";
import type { Frame, Ign } from "./frame";
import type { Inner, Layout } from "./layout";
import { logic } from "./logic";
import { css, mix, shade } from "./paint";

export const IGN_R = 8.5;
export const IGN_TICK_R = 14.5;
const TAU = Math.PI * 2;
const rad = (deg: number) => (deg * Math.PI) / 180;

// the four wires, left to right: where each leaves the column (x from the barrel's centre), how far its end hangs to
// the side and below, which of the two swings it follows, and (the middle two) which way it turns to meet the other
const WIRES = [
  { x: -4.6, dx: -2.4, len: 10, sway: 0, join: 0 },
  { x: -1.6, dx: -1.3, len: 11.3, sway: 1, join: -1 },
  { x: 1.6, dx: 1.3, len: 10.8, sway: 0, join: 1 },
  { x: 4.6, dx: 2.4, len: 9.2, sway: 1, join: 0 },
];
const MEET_Y = 16.4; // under the barrel's centre: where the two ends touch
const BARE = 2; // length of a stripped end
const TICK_RGB: Record<"off" | "acc" | "start", Rgb> = { off: P.TICK_OFF, acc: P.AMBER, start: P.RED };

/** A pseudo-random share 0..1 for spark `i` of the act seeded `seed`: the same every frame. */
function scatter(i: number, seed: number) {
  const v = Math.sin(i * 12.9898 + seed * 78.233) * 43758.5453;
  return v - Math.floor(v);
}

export function ignitionPart(L: Pick<Layout, "housing" | "circle" | "wellDisc" | "live" | "at" | "style">, I: Inner) {
  const { st, S } = I;
  const g = () => st.ctx;

  /** The shadow the barrel casts into its well (on the object, it does not turn). */
  function barrelShadow(cx: number, cy: number) {
    const ctx = g();
    I.begin();
    const sh = ctx.createRadialGradient(cx + 0.5, cy + 0.9, IGN_R - 1, cx + 0.5, cy + 0.9, IGN_R + 2.2);
    sh.addColorStop(0, "rgba(0,0,0,0.75)");
    sh.addColorStop(1, "rgba(0,0,0,0)");
    ctx.fillStyle = sh;
    ctx.beginPath();
    ctx.arc(cx + 0.5, cy + 0.9, IGN_R + 2.2, 0, TAU);
    ctx.fill();
  }

  // the photograph carries its own keyway; the stand-in has none and gets one drawn over it
  const photoBarrel = () => photo("barrel") !== null;

  /** The barrel's face turned to `deg` (0: keyway upright), scaled once into a sprite of its drawn size. */
  function barrel(cx: number, cy: number, deg: number) {
    const R = IGN_R + 0.6;
    const c = st.part(`barrel:${photoBarrel()}`, () => {
      const n = Math.ceil(R * 2 * S);
      const b = blank(n, n);
      const x = b.getContext("2d")!;
      x.imageSmoothingQuality = "high";
      x.drawImage(sprite("barrel"), 0, 0, n, n);
      return b;
    });
    const [dx, dy] = I.dev(cx, cy);
    const ctx = g();
    I.identity();
    ctx.translate(dx, dy);
    // the housing's chrome ring stays where it is, its shine where the lamp puts it; only the plug inside it, with the
    // keyway, turns
    ctx.drawImage(c, -c.width / 2, -c.height / 2);
    const plug = R * 0.7 * S;
    if (Math.abs(deg) >= 0.05) {
      ctx.save();
      ctx.beginPath();
      ctx.arc(0, 0, plug, 0, TAU);
      ctx.clip();
      ctx.rotate(rad(deg));
      ctx.drawImage(c, -c.width / 2, -c.height / 2);
      ctx.restore();
    }
    ctx.lineWidth = Math.max(1, 0.25 * S);
    ctx.strokeStyle = "rgba(0,0,0,0.45)";
    ctx.beginPath();
    ctx.arc(0, 0, plug, 0, TAU);
    ctx.stroke();
  }

  /** The keyway at `deg`: the photograph's own (the barrel turned), or the stand-in's barrel with one drawn on it. */
  function barrelWithKeyway(cx: number, cy: number, deg: number) {
    if (photoBarrel()) barrel(cx, cy, deg);
    else {
      barrel(cx, cy, 0);
      keyway(cx, cy, deg);
    }
  }

  /** A small lit dot with its bloom (a key position's lamp), device pixels, centred. */
  function dotSprite(rgb: Rgb, r: number) {
    return st.part(`igndot:${rgb.join(",")}:${r}`, () => {
      const span = (r * 2 + 6) * S;
      const c = blank(span, span);
      const x = c.getContext("2d")!;
      const m = span / 2;
      const halo = x.createRadialGradient(m, m, 0, m, m, m);
      halo.addColorStop(0, css(rgb, 0.6));
      halo.addColorStop(0.35, css(rgb, 0.22));
      halo.addColorStop(1, css(rgb, 0));
      x.fillStyle = halo;
      x.fillRect(0, 0, span, span);
      x.fillStyle = css(mix(rgb, [255, 255, 255], 0.45));
      x.beginPath();
      x.arc(m, m, r * S, 0, TAU);
      x.fill();
      return c;
    });
  }

  function blit(c: HTMLCanvasElement, x: number, y: number, alpha = 1, op: GlobalCompositeOperation = "source-over") {
    const [dx, dy] = I.dev(x, y);
    I.identity();
    g().globalAlpha = alpha;
    g().globalCompositeOperation = op;
    g().drawImage(c, dx - c.width / 2, dy - c.height / 2);
    g().globalAlpha = 1;
    g().globalCompositeOperation = "source-over";
  }

  /** The bare keyway of a barrel with no key in it, turned to `deg`: a cut slot, its upper lip in shadow, the lower
   * catching the lamp. */
  function keyway(cx: number, cy: number, deg: number) {
    const ctx = g();
    I.begin();
    ctx.save();
    ctx.translate(cx, cy);
    ctx.rotate(rad(deg));
    const h = IGN_R - 2.6;
    ctx.beginPath();
    ctx.moveTo(-0.55, -h);
    ctx.lineTo(0.55, -h);
    ctx.lineTo(0.8, -h * 0.4);
    ctx.lineTo(0.45, 0);
    ctx.lineTo(0.8, h * 0.45);
    ctx.lineTo(0.55, h);
    ctx.lineTo(-0.55, h);
    ctx.lineTo(-0.8, h * 0.3);
    ctx.lineTo(-0.45, -h * 0.1);
    ctx.lineTo(-0.8, -h * 0.55);
    ctx.closePath();
    ctx.fillStyle = css(P.SLOT);
    ctx.fill();
    ctx.lineWidth = Math.max(I.MIN_W, 0.25);
    ctx.strokeStyle = "rgba(255,255,255,0.3)";
    ctx.beginPath();
    ctx.moveTo(0.95, -h * 0.4);
    ctx.lineTo(0.6, 0);
    ctx.lineTo(0.95, h * 0.45);
    ctx.stroke();
    ctx.restore();
  }

  function line(x1: number, y1: number, x2: number, y2: number, colour: string, width: number, cap: CanvasLineCap = "round") {
    const ctx = g();
    I.begin();
    ctx.lineCap = cap;
    ctx.lineWidth = Math.max(I.MIN_W, width);
    ctx.strokeStyle = colour;
    ctx.beginPath();
    ctx.moveTo(x1, y1);
    ctx.lineTo(x2, y2);
    ctx.stroke();
  }

  function dot(x: number, y: number, r: number, colour: string) {
    I.begin();
    g().fillStyle = colour;
    g().beginPath();
    g().arc(x, y, r, 0, TAU);
    g().fill();
  }

  /** A forced barrel's keyway: levered wide and bent out of line, the middle reamed out, bright gouges where the blade
   * slipped across the face and chips out of the chrome. */
  function forcedKeyway(cx: number, cy: number, deg: number) {
    const [ax, ay] = L.at(cx, cy, deg, IGN_R - 2.3);
    const [bx, by] = L.at(cx, cy, deg + 196, IGN_R - 2.1);
    for (const gg of [
      [150, 5, 68, 5.2],
      [128, 4.2, 48, 5.6],
      [338, 5, 262, 5],
      [312, 4, 232, 5.6],
    ]) {
      const [gx, gy] = L.at(cx, cy, deg + gg[0], gg[1]);
      const [hx, hy] = L.at(cx, cy, deg + gg[2], gg[3]);
      line(gx + 0.12, gy + 0.18, hx + 0.12, hy + 0.18, "rgba(0,0,0,0.55)", 0.4);
      line(gx, gy, hx, hy, css(P.GOUGE), 0.4);
    }
    for (const chip of [24, 171, 213]) {
      const [px, py] = L.at(cx, cy, deg + chip, IGN_R - 0.6);
      dot(px, py, 0.95, css(P.CHROME_DARK));
      dot(px + 0.2, py + 0.3, 0.55, css(shade(P.RUST, 0.8)));
    }
    line(ax, ay, cx, cy, css(P.SLOT), 2.5, "round");
    line(cx, cy, bx, by, css(P.SLOT), 2.1, "round");
    dot(cx, cy, 1.9, css(P.SLOT));
    const [sx, sy] = L.at(cx, cy, deg + 90, 1.5);
    const [tx, ty] = L.at(sx, sy, deg, IGN_R - 3.4);
    line(sx, sy, tx, ty, css(P.GOUGE), 0.4);
  }

  /** The tool turning a barrel that has no key: a screwdriver in the forced slot, or a pick and its tension wrench. */
  function tool(kind: "screwdriver" | "pick", cx: number, cy: number, deg: number) {
    if (kind === "pick") {
      const [wx, wy] = L.at(cx, cy, deg, 10.5);
      line(cx + 0.4, cy + 0.7, wx + 0.4, wy + 0.7, "rgba(0,0,0,0.45)", 1.3);
      line(cx, cy, wx, wy, css(P.STEEL_EDGE), 1.3, "butt");
      line(cx, cy, wx, wy, css(P.STEEL), 0.7, "butt");
      const [ex, ey] = L.at(wx, wy, deg + 90, 2.6);
      line(wx, wy, ex, ey, css(P.STEEL), 0.7);
      const [hx, hy] = L.at(cx, cy, deg + 158, 5.5);
      const [kx, ky] = L.at(cx, cy, deg + 158, 11.5);
      line(hx + 0.4, hy + 0.7, kx + 0.4, ky + 0.7, "rgba(0,0,0,0.45)", 1.9);
      line(cx, cy, hx, hy, css(P.STEEL), 0.6);
      line(hx, hy, kx, ky, css(P.STEEL_EDGE), 1.9);
      line(hx, hy, kx, ky, css(shade(P.STEEL, 0.7)), 0.8);
      return;
    }
    const [tipX, tipY] = L.at(cx, cy, deg + 180, IGN_R - 3);
    const [neckX, neckY] = L.at(cx, cy, deg, 4.2);
    const [endX, endY] = L.at(cx, cy, deg, 10.6);
    // its shadow on the barrel and the panel
    line(tipX + 0.5, tipY + 0.9, neckX + 0.5, neckY + 0.9, "rgba(0,0,0,0.5)", 2);
    line(neckX + 0.8, neckY + 1.4, endX + 0.8, endY + 1.4, "rgba(0,0,0,0.5)", 5.4);
    // the steel shank
    line(tipX, tipY, neckX, neckY, css(P.STEEL_EDGE), 2, "butt");
    line(tipX, tipY, neckX, neckY, css(P.STEEL), 1.2, "butt");
    const [ox, oy] = L.at(0, 0, deg + 90, -0.3);
    line(tipX + ox, tipY + oy, neckX + ox, neckY + oy, "rgba(255,255,255,0.7)", 0.3, "butt");
    // the handle: red plastic, fluted, the lamp along one flank
    line(neckX, neckY, endX, endY, css(P.HANDLE_EDGE), 5.4);
    line(neckX, neckY, endX, endY, css(P.HANDLE), 4.2);
    for (const side of [-1.2, -0.4, 0.4, 1.2]) {
      const [fx, fy] = L.at(0, 0, deg + 90, side);
      line(neckX + fx, neckY + fy, endX + fx, endY + fy, side < 0 ? css(P.HANDLE_SHINE, side < -1 ? 0.8 : 0.4) : css(P.HANDLE_EDGE, 0.8), 0.45);
    }
    const [cx2, cy2] = L.at(endX, endY, deg, 0.4);
    dot(cx2, cy2, 1.6, css(shade(P.HANDLE, 0.8)));
  }

  /** The loose wires of a hotwired ignition, drawn before the barrel so that they come out from behind it: each hangs
   * in a curve from the column to a stripped copper end, swinging with ign.sway; the middle two swing together by
   * ign.join. Returns where their ends meet. */
  function looseWires(ign: Ign, cx: number, cy: number): [number, number] {
    const ctx = g();
    const top = cy + IGN_R - 3;
    const meetX = cx;
    const meetY = cy + MEET_Y;
    WIRES.forEach((w, i) => {
      let sway = (ign.sway[w.sway] ?? 0) * (0.75 + w.len / 40);
      if (ign.buzz) sway += 0.16 * Math.sin(ign.now / 19 + (i + 1) * 1.7);
      const rootX = cx + w.x;
      let endX = rootX + w.dx + sway;
      let endY = top + w.len - Math.abs(sway) * 0.14;
      if (w.join) {
        endX += (meetX - w.join * 1.5 - endX) * ign.join;
        endY += (meetY - 1.5 - endY) * ign.join;
      }
      const bendX = rootX;
      const bendY = top + w.len * 0.6;
      const rgb = ign.colours[i] ?? P.WIRE_EDGE;
      const curve = (ox: number, oy: number) => {
        ctx.beginPath();
        ctx.moveTo(rootX + ox, top + oy);
        ctx.quadraticCurveTo(bendX + ox, bendY + oy, endX + ox, endY + oy);
      };
      I.begin();
      ctx.lineCap = "round";
      curve(0.5, 0.9);
      ctx.lineWidth = 2;
      ctx.strokeStyle = "rgba(0,0,0,0.4)";
      ctx.stroke();
      curve(0, 0);
      ctx.lineWidth = 2;
      ctx.strokeStyle = css(P.WIRE_EDGE);
      ctx.stroke();
      curve(0, 0);
      ctx.lineWidth = 1.35;
      ctx.strokeStyle = css(rgb);
      ctx.stroke();
      curve(-0.28, -0.12);
      ctx.lineWidth = 0.35;
      ctx.strokeStyle = css(mix(rgb, [255, 255, 255], 0.55), 0.7);
      ctx.stroke();
      // the stripped end carries on the way the wire points (the joining two turn in to touch)
      let dirX = endX - bendX;
      let dirY = endY - bendY;
      if (w.join) {
        dirX += (meetX - endX - dirX) * Math.max(0, ign.join);
        dirY += (meetY - endY - dirY) * Math.max(0, ign.join);
      }
      const n = Math.max(0.001, Math.hypot(dirX, dirY));
      const ux = dirX / n;
      const uy = dirY / n;
      // the insulation's cut edge, then the copper strands fanning a little
      for (const fan of [-0.35, 0, 0.35]) {
        const fx = ux - uy * fan * 0.35;
        const fy = uy + ux * fan * 0.35;
        line(endX - uy * fan * 0.3, endY + ux * fan * 0.3, endX + fx * BARE, endY + fy * BARE, css(fan === 0 ? P.COPPER : P.COPPER_DARK), 0.32);
      }
      line(endX, endY, endX + ux * BARE * 0.8, endY + uy * BARE * 0.8, css(P.COPPER_TIP, 0.7), 0.14);
      dot(endX + ux * BARE, endY + uy * BARE, 0.32, css(P.COPPER_TIP));
    });
    return [meetX, meetY];
  }

  /** The light of a spark, rendered once: a wide soft blue wash thrown over the panel, a tighter halo, and the white
   * hot core with its own small bloom (device pixels, centred). Drawn added ("lighter") at the flash's strength. */
  function sparkBloom() {
    return st.part("sparkbloom", () => {
      const span = 2 * 30 * S;
      const c = blank(span, span);
      const x = c.getContext("2d")!;
      const m = span / 2;
      const wash = x.createRadialGradient(m, m, 0, m, m, 30 * S);
      wash.addColorStop(0, css(mix(P.SPARK_HALO, P.SPARK_CORE, 0.5), 0.8));
      wash.addColorStop(0.08, css(P.SPARK_HALO, 0.5));
      wash.addColorStop(0.3, css(P.SPARK_HALO, 0.14));
      wash.addColorStop(1, css(P.SPARK_HALO, 0));
      x.fillStyle = wash;
      x.fillRect(0, 0, span, span);
      x.filter = `blur(${(1.6 * S).toFixed(2)}px)`;
      x.fillStyle = css(mix(P.SPARK_HALO, P.SPARK_CORE, 0.6), 0.9);
      x.beginPath();
      x.arc(m, m, 2.6 * S, 0, TAU);
      x.fill();
      x.filter = `blur(${(0.5 * S).toFixed(2)}px)`;
      x.fillStyle = css(P.SPARK_CORE);
      x.beginPath();
      x.arc(m, m, 1.5 * S, 0, TAU);
      x.fill();
      return c;
    });
  }

  /** The spark where two wire ends touch: a flash of light on the panel round it, a white core in a blue halo, the
   * star of the arc, and bright flecks thrown off that fall as they fade. ign.spark is ms since the touch. */
  function sparks(ign: Ign, x: number, y: number) {
    const ctx = g();
    const flash = ign.flash || 0;
    const secs = (ign.spark ?? 0) / 1000;
    // the bloom, swelling a little with the flash; then the hot core over it, bright enough to read at any size
    const bloom = sparkBloom();
    const [dx0, dy0] = I.dev(x, y);
    const k = 0.75 + 0.45 * flash;
    I.identity();
    ctx.globalCompositeOperation = "lighter";
    ctx.globalAlpha = Math.min(1, flash * 1.15);
    ctx.drawImage(bloom, dx0 - (bloom.width * k) / 2, dy0 - (bloom.height * k) / 2, bloom.width * k, bloom.height * k);
    ctx.globalAlpha = 1;
    ctx.globalCompositeOperation = "source-over";
    dot(x, y, 1 + 1.5 * flash, css(P.SPARK_CORE, Math.min(1, flash * 1.3)));
    I.begin();
    ctx.globalCompositeOperation = "lighter";
    for (let ray = 0; ray <= 3; ray++) {
      const reach = (3.4 + 3.6 * scatter(ray + 20, ign.seed)) * flash;
      const [rx, ry] = L.at(x, y, ray * 90 + 45 * scatter(ray + 30, ign.seed), reach);
      line(x, y, rx, ry, css(P.SPARK_CORE, flash), 0.55);
    }
    for (let i = 1; i <= 7; i++) {
      const deg = -150 + 300 * scatter(i, ign.seed); // thrown up and to the sides, not into the column
      const speed = 26 + 44 * scatter(i + 9, ign.seed);
      const [dx, dy] = L.at(0, 0, deg, speed);
      const fx = x + dx * secs;
      const fy = y + dy * secs + 130 * secs * secs;
      const bx = fx - dx * 0.022;
      const by = fy - (dy + 260 * secs) * 0.022;
      const a = Math.min(1, flash * 1.6);
      line(bx, by, fx, fy, css(P.SPARK_FLY, a), 0.55);
      dot(fx, fy, 0.4, css(P.SPARK_CORE, a));
    }
    ctx.globalCompositeOperation = "source-over";
  }

  /** The key in the barrel: its brass bow across the barrel, overhanging it, turning with the key; the ring hole at
   * the end that points at the position, a split ring hanging from it. */
  function key(cx: number, cy: number, angle: number) {
    const len = IGN_R + 1.5; // tip side
    const back = IGN_R - 1; // tail side
    // the bow: a broad rounded head out at the tip side, a waist, and the shoulder that sits on the barrel (key space:
    // pointing up, the barrel's centre at the origin)
    const outline = (x: CanvasRenderingContext2D) => {
      x.moveTo(-1.5, back + 1.6);
      x.bezierCurveTo(-1.9, back - 1, -1.4, -0.6, -1.7, -len + 6.2); // the shoulder up to the waist
      x.bezierCurveTo(-2.2, -len + 4.6, -4.6, -len + 3.6, -4.4, -len + 0.2); // the head's swell
      x.bezierCurveTo(-4.2, -len - 3.6, 4.2, -len - 3.6, 4.4, -len + 0.2);
      x.bezierCurveTo(4.6, -len + 3.6, 2.2, -len + 4.6, 1.7, -len + 6.2);
      x.bezierCurveTo(1.4, -0.6, 1.9, back - 1, 1.5, back + 1.6);
      x.quadraticCurveTo(0, back + 2.4, -1.5, back + 1.6);
      x.closePath();
    };
    // its shadow turns with its shape; it is offset down and right in screen space when drawn
    const shadow = st.part("key:s", () => {
      const pad = 3 * S;
      const w = 10 * S + pad * 2;
      const h = (len + back + 7) * S + pad * 2;
      const c = blank(w, h);
      const x = c.getContext("2d")!;
      x.setTransform(S, 0, 0, S, w / 2, pad + (len + 3.5) * S);
      x.filter = `blur(${(0.7 * S).toFixed(2)}px)`;
      x.beginPath();
      outline(x);
      x.fillStyle = "rgba(0,0,0,0.7)";
      x.fill();
      return c;
    });
    // the bow itself, rendered for each whole degree it stands at: its shape turned, then lit in screen space, so the
    // bright bevel and the shine stay on the side towards the lamp at the top left however far the key is turned
    const deg = Math.round(angle);
    const half = Math.ceil((len + 4.5) * S);
    const body = st.part(`key:b:${deg}`, () => {
      const c = blank(half * 2, half * 2);
      const x = c.getContext("2d")!;
      const turned = (ox = 0, oy = 0) => {
        x.setTransform(S, 0, 0, S, half + ox * S, half + oy * S);
        x.rotate(rad(deg));
      };
      const screen = () => x.setTransform(S, 0, 0, S, half, half);
      const shape = (ox = 0, oy = 0) => {
        turned(ox, oy);
        x.beginPath();
        outline(x);
        screen();
      };
      // the brass, brightest towards the lamp
      shape();
      const brass = x.createLinearGradient(-5, -9, 5, 7);
      brass.addColorStop(0, css(P.KEY_SHINE));
      brass.addColorStop(0.3, css(P.KEY));
      brass.addColorStop(0.72, css(shade(P.KEY, 0.74)));
      brass.addColorStop(1, css(P.KEY_EDGE));
      x.fillStyle = brass;
      x.fill();
      x.save();
      x.clip();
      // tarnish towards the shoulder, where fingers do not polish it (it belongs to the key, so it turns with it)
      turned();
      const tarnish = x.createLinearGradient(0, -len - 3, 0, back + 3);
      tarnish.addColorStop(0, "rgba(60,40,10,0)");
      tarnish.addColorStop(0.6, "rgba(60,40,10,0.18)");
      tarnish.addColorStop(1, "rgba(30,20,5,0.35)");
      x.fillStyle = tarnish;
      x.fillRect(-6, -len - 4, 12, len + back + 8);
      screen();
      // the bevel round the edge: lit where the edge faces up and left, in shade where it faces down and right (the
      // shape less itself moved towards the shade, and the other way)
      const rim = (ox: number, oy: number, colour: string) => {
        x.beginPath();
        x.rect(-half, -half, half * 2, half * 2);
        turned(ox, oy);
        outline(x);
        screen();
        x.fillStyle = colour;
        x.fill("evenodd");
      };
      rim(0.4, 0.55, css(P.KEY_SHINE, 0.75));
      rim(-0.35, -0.5, css(P.KEY_DEEP, 0.55));
      // a soft shine on the head, on its side towards the lamp
      const [hx, hy] = L.at(0, 0, deg, len - 0.2);
      const shine = x.createRadialGradient(hx - 1.4, hy - 1.6, 0, hx - 1.4, hy - 1.6, 3.6);
      shine.addColorStop(0, css(P.KEY_SHINE, 0.55));
      shine.addColorStop(1, css(P.KEY_SHINE, 0));
      x.fillStyle = shine;
      x.fillRect(hx - 6, hy - 6, 12, 12);
      // the stamped rim round the head and the grip's raised ridges: each a groove's dark line with the lamp's bright
      // line beside it, the two set apart in screen space
      const relief = (draw: () => void, w: number) => {
        x.lineWidth = w;
        turned(0.1, 0.14);
        x.beginPath();
        draw();
        x.strokeStyle = css(P.KEY_DEEP, 0.55);
        x.stroke();
        turned(-0.09, -0.12);
        x.beginPath();
        draw();
        x.strokeStyle = css(P.KEY_SHINE, 0.5);
        x.stroke();
      };
      relief(() => x.ellipse(0, -len + 0.6, 3.1, 2.6, 0, 0, TAU), 0.22);
      for (const ry of [-len + 6.8, -len + 8, -len + 9.2]) {
        relief(() => {
          x.moveTo(-1.2, ry);
          x.lineTo(1.2, ry);
        }, 0.25);
      }
      x.restore();
      // the outline, then the ring hole punched through
      shape();
      x.lineWidth = 0.3;
      x.strokeStyle = css(P.KEY_EDGE);
      x.stroke();
      turned();
      x.globalCompositeOperation = "destination-out";
      x.beginPath();
      x.arc(0, -len - 1.1, 0.95, 0, TAU);
      x.fill();
      x.globalCompositeOperation = "source-over";
      screen();
      const [rx, ry] = L.at(0, 0, deg, len + 1.1);
      x.lineWidth = 0.3;
      x.strokeStyle = css(P.KEY_DEEP);
      x.beginPath();
      x.arc(rx, ry, 1, 0, TAU);
      x.stroke();
      x.strokeStyle = css(P.KEY_SHINE, 0.6);
      x.beginPath();
      x.arc(rx, ry, 1.05, Math.PI * 0.1, Math.PI * 0.75);
      x.stroke();
      return c;
    });
    const ctx = g();
    const [sx, sy] = I.dev(cx + 0.7, cy + 1.3);
    I.identity();
    ctx.translate(sx, sy);
    ctx.rotate(rad(angle));
    ctx.drawImage(shadow, -shadow.width / 2, -(3 * S + (len + 3.5) * S));
    const [bx, by] = I.dev(cx, cy);
    I.identity();
    // the sprite stands at the whole degree; the last fraction of a degree is turned here
    ctx.translate(bx, by);
    ctx.rotate(rad(angle - deg));
    ctx.drawImage(body, -half, -half);
    // the split ring through the hole, hanging under it whatever the key's angle
    const [hx, hy] = L.at(cx, cy, angle, len + 1.1);
    I.begin();
    ctx.lineWidth = 0.45;
    ctx.strokeStyle = "rgba(0,0,0,0.45)";
    ctx.beginPath();
    ctx.ellipse(hx + 0.6, hy + 3.1, 1.3, 2.6, 0.15, 0, TAU);
    ctx.stroke();
    ctx.strokeStyle = css(P.STEEL);
    ctx.beginPath();
    ctx.ellipse(hx, hy + 2.3, 1.3, 2.6, 0.15, 0, TAU);
    ctx.stroke();
    ctx.lineWidth = 0.18;
    ctx.strokeStyle = "rgba(255,255,255,0.8)";
    ctx.beginPath();
    ctx.ellipse(hx, hy + 2.3, 1.3, 2.6, 0.15, Math.PI * 0.9, Math.PI * 1.4);
    ctx.stroke();
  }

  /** The ignition cylinder at (cx, cy): the three positions as dots (the one the key is in lit, green for ACC with the
   * engine running), the key pointing at its angle; without its key (f.ign.look) why: an empty keyway, the loose
   * wires of a hotwired column under it, or a forced, gouged slot with the tool in it. */
  function ignition(f: Frame, cx: number, cy: number) {
    if (I.drawsObject()) {
      L.housing(L.circle(cx, cy, IGN_TICK_R + 3), { material: L.style.material ?? "vinyl", rim: 1.4, shadow: 0.9 });
      for (const name of logic.KEY_ORDER) {
        const [x, y] = L.at(cx, cy, logic.KEY_ANGLES[name], IGN_TICK_R);
        dot(x - 0.1, y - 0.15, 1.35, "rgba(0,0,0,0.85)");
        dot(x, y, 1.1, css(mix(P.UNLIT_LAMP, TICK_RGB[name], 0.12)));
        dot(x + 0.15, y + 0.25, 0.9, "rgba(255,255,255,0.05)");
      }
      L.wellDisc(cx, cy, IGN_R + 1.6);
      barrelShadow(cx, cy);
    }
    L.live(() => {
      const pos = f.keyPos;
      const angle = f.keyAngle;
      const ign = f.ign;
      const running = f.s.engine;
      const lit = running && pos === "acc" ? P.GREEN : TICK_RGB[pos];
      const [tx, ty] = L.at(cx, cy, logic.KEY_ANGLES[pos], IGN_TICK_R);
      blit(dotSprite(lit, 1.2), tx, ty);
      if (ign.look !== "key") {
        if (ign.look === "wires") {
          const [mx, my] = looseWires(ign, cx, cy);
          barrelWithKeyway(cx, cy, logic.KEY_ANGLES.off); // over the wires, which come out from behind it; nothing turns it
          if (ign.spark !== null) sparks(ign, mx, my);
          return;
        }
        // the slot turns with whatever turns it, and shakes when it is tried without a key
        const deg = angle + ign.jiggle;
        if (ign.look === "forced") {
          barrel(cx, cy, deg);
          forcedKeyway(cx, cy, deg);
        } else barrelWithKeyway(cx, cy, deg);
        if (ign.tool) tool(ign.tool, cx, cy, deg);
        return;
      }
      // key out (OFF, once it has turned back there): the bare cylinder, its keyway at the OFF angle
      if (pos === "off" && Math.abs(angle - logic.KEY_ANGLES.off) < 1) {
        barrelWithKeyway(cx, cy, logic.KEY_ANGLES.off);
        return;
      }
      barrel(cx, cy, angle);
      key(cx, cy, angle);
    });
  }

  return { ignition };
}
