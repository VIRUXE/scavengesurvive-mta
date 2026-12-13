// The vehicle's radio set as a face right of the cluster (L.radio): seven families, each a small unit in a case of its
// own (classic, standard, sports, cb, marine, air, dispatch; a dispatch set shows its own face whatever the design).
// The case, knobs and print are the object; the display, the signal bars and the lamps light only while the set is on
// and the panel has power. Where the face lies, in page pixels, is kept for the page's layout report (the click on it
// opens the set's panel in Lua).
import { P } from "../palette";
import type { Rgb } from "../types";
import { rng } from "./assets";
import type { Frame } from "./frame";
import type { Inner, Layout } from "./layout";
import { css, mix, shade } from "./paint";

type Radio = Frame["radio"];
type Face = (x: number, y: number, w: number, h: number, r: Radio, lit: boolean, glow: number, f: Frame) => void;
const TAU = Math.PI * 2;

export const RADIO_FAMILIES = ["classic", "standard", "sports", "cb", "marine", "air", "dispatch"] as const;
export type RadioFamily = (typeof RADIO_FAMILIES)[number];

declare const __GAME__: boolean;
// the desktop preview only (dash.html?face=cb): every design shows that face, so all seven can be looked at before the
// designs that own them are ported
const FACE_PREVIEW = __GAME__ ? null : (new URLSearchParams(location.search).get("face") as RadioFamily | null);

export function radioPart(
  L: Pick<
    Layout,
    "housing" | "roundRect" | "rect" | "stroke" | "disc" | "text" | "lcd" | "lcdWindow" | "lcdDigits" | "lamp" | "live" | "lens" | "well" | "caption" | "toPage" | "style" | "screw" | "insetShadow" | "needleAt" | "arc"
  >,
  I: Inner,
) {
  const { st } = I;
  const g = () => st.ctx;
  const material = () => L.style.material ?? "plastic";

  /** The print of the set lit by its own lamp (on or off with the set, not with the panel). */
  const print = (litGlow: number, rgb: Rgb = P.LIT_INK) => css(mix(P.UNLIT_INK, rgb, litGlow));

  /** The frequency as the face prints it: two decimals where there is room, one where not. */
  function freqLabel(r: Radio, w: number) {
    const two = w >= 30;
    if (r.freq === null) return { s: two ? "---.--" : "--.-", cells: two ? 5 : 4 };
    const s = r.freq.toFixed(two ? 2 : 1);
    return { s, cells: Math.max(two ? 5 : 4, s.replace(".", "").length) };
  }

  /** A digit window with the frequency, lit with the set. */
  function readout(x: number, y: number, w: number, h: number, back: Rgb, rgb: Rgb, r: Radio, lit: boolean, f: Frame) {
    const { s, cells } = freqLabel(r, w);
    L.lcd(x, y, w, h, cells, lit ? s : null, rgb, f, back);
  }

  /** Four signal bars rising left to right in (x, y, w, h), as many lit as the quality earns; none when unknown, none
   * while the set is off or unpowered (lit false). Dead, they are dark segments behind a strip of smoked plastic let
   * into the case (onDisplay: already behind the glass of the set's display, no strip of their own). */
  function signalBars(x: number, y: number, w: number, h: number, quality: number | null, lit: boolean, glow: number, onDisplay = false, rgb: Rgb = P.SIGNAL) {
    const pitch = w / 4;
    const span = 3 * pitch + pitch * 0.62;
    if (!onDisplay) L.lens(x - 0.7, y - 0.7, span + 1.4, h + 1.4, 0.4);
    for (let i = 1; i <= 4; i++) {
      const bh = h * (0.25 + (0.75 * i) / 4);
      L.rect(x + (i - 1) * pitch, y + h - bh, pitch * 0.62, bh, css(mix(onDisplay ? P.LCD_BACK : P.LENS, rgb, 0.035)));
    }
    L.live(() => {
      if (!lit || glow <= 0) return;
      for (let i = 1; i <= 4; i++) {
        const on = quality !== null && quality >= (i - 0.5) / 4;
        if (!on) continue;
        const bh = h * (0.25 + (0.75 * i) / 4);
        L.rect(x + (i - 1) * pitch - 0.15, y + h - bh - 0.15, pitch * 0.62 + 0.3, bh + 0.3, css(rgb, 0.2 * glow));
        L.rect(x + (i - 1) * pitch, y + h - bh, pitch * 0.62, bh, css(mix(rgb, [255, 255, 255], 0.15), 0.9 * glow));
      }
    });
  }

  /** A knob: its shadow, a knurled skirt, a cap, a pointer line. */
  function knob(x: number, y: number, r: number, cap: Rgb = P.CHROME, turn = -40) {
    if (!I.drawsObject()) return;
    const ctx = g();
    I.begin();
    const sh = ctx.createRadialGradient(x + r * 0.2, y + r * 0.35, r * 0.5, x + r * 0.2, y + r * 0.35, r * 1.4);
    sh.addColorStop(0, "rgba(0,0,0,0.7)");
    sh.addColorStop(1, "rgba(0,0,0,0)");
    ctx.fillStyle = sh;
    ctx.fillRect(x - r * 2, y - r * 2, r * 4, r * 4);
    ctx.fillStyle = css(shade(cap, 0.3));
    ctx.beginPath();
    ctx.arc(x, y, r, 0, TAU);
    ctx.fill();
    const ridges = 28;
    ctx.lineWidth = Math.max(I.MIN_W, (TAU * r) / ridges / 2.4);
    for (let i = 0; i < ridges; i++) {
      const a = (i / ridges) * TAU;
      const light = 0.5 + 0.5 * Math.cos(a + Math.PI * 0.75);
      ctx.strokeStyle = css(shade(cap, 0.25 + light * 0.6));
      ctx.beginPath();
      ctx.moveTo(x + Math.cos(a) * r * 0.78, y + Math.sin(a) * r * 0.78);
      ctx.lineTo(x + Math.cos(a) * r, y + Math.sin(a) * r);
      ctx.stroke();
    }
    const top = ctx.createRadialGradient(x - r * 0.3, y - r * 0.35, 0, x, y, r * 0.75);
    top.addColorStop(0, css(mix(cap, [255, 255, 255], 0.5)));
    top.addColorStop(0.6, css(cap));
    top.addColorStop(1, css(shade(cap, 0.45)));
    ctx.fillStyle = top;
    ctx.beginPath();
    ctx.arc(x, y, r * 0.72, 0, TAU);
    ctx.fill();
    const a = ((turn - 90) * Math.PI) / 180;
    ctx.strokeStyle = "rgba(0,0,0,0.75)";
    ctx.lineWidth = Math.max(I.MIN_W, r * 0.12);
    ctx.lineCap = "round";
    ctx.beginPath();
    ctx.moveTo(x + Math.cos(a) * r * 0.2, y + Math.sin(a) * r * 0.2);
    ctx.lineTo(x + Math.cos(a) * r * 0.62, y + Math.sin(a) * r * 0.62);
    ctx.stroke();
  }

  /** A small push button with its shadow: a gap round it in the case, its bevel lit along the top and left by the
   * lamp and in shade along the bottom and right, the face polished a little where fingers press. */
  function button(x: number, y: number, w: number, h: number, rgb: Rgb = P.BUTTON) {
    if (!I.drawsObject()) return;
    const ctx = g();
    const r = Math.min(0.6, h * 0.25);
    I.begin();
    // the gap it sits in, then its shadow on the case
    ctx.fillStyle = "rgba(0,0,0,0.85)";
    ctx.beginPath();
    ctx.roundRect(x - 0.3, y - 0.3, w + 0.6, h + 0.6, r + 0.2);
    ctx.fill();
    ctx.fillStyle = "rgba(0,0,0,0.5)";
    ctx.beginPath();
    ctx.roundRect(x + 0.2, y + 0.4, w, h, r);
    ctx.fill();
    const grad = ctx.createLinearGradient(0, y, 0, y + h);
    grad.addColorStop(0, css(mix(rgb, [255, 255, 255], 0.14)));
    grad.addColorStop(0.5, css(rgb));
    grad.addColorStop(1, css(shade(rgb, 0.6)));
    ctx.fillStyle = grad;
    ctx.beginPath();
    ctx.roundRect(x, y, w, h, r);
    ctx.fill();
    // the bevel: a bright edge top and left, a dark one bottom and right, the flat top inset between them
    const b = Math.min(0.45, h * 0.18);
    ctx.save();
    ctx.beginPath();
    ctx.roundRect(x, y, w, h, r);
    ctx.clip();
    ctx.lineWidth = b * 2;
    ctx.strokeStyle = css(mix(rgb, P.LIGHT, 0.35), 0.8);
    ctx.beginPath();
    ctx.moveTo(x, y + h);
    ctx.lineTo(x, y);
    ctx.lineTo(x + w, y);
    ctx.stroke();
    ctx.strokeStyle = css(shade(rgb, 0.3), 0.9);
    ctx.beginPath();
    ctx.moveTo(x + w, y);
    ctx.lineTo(x + w, y + h);
    ctx.lineTo(x, y + h);
    ctx.stroke();
    const shine = ctx.createRadialGradient(x + w * 0.45, y + h * 0.45, 0, x + w * 0.45, y + h * 0.45, Math.max(w, h) * 0.5);
    shine.addColorStop(0, css(P.LIGHT, 0.07));
    shine.addColorStop(1, css(P.LIGHT, 0));
    ctx.fillStyle = shine;
    ctx.fillRect(x + b, y + b, w - b * 2, h - b * 2);
    ctx.restore();
  }

  /** A legend in white paint on a button, worn away in flecks where thumbs have pressed it for years (seeded, so it
   * wears the same every time). */
  function wornLegend(s: string, x: number, y: number, ly: number, seed: number, under: Rgb = P.BUTTON) {
    if (!I.drawsObject()) return;
    L.text(s, x, y, css(P.LIT_INK, 0.55), ly, 2);
    const rnd = rng(seed);
    const ctx = g();
    I.begin();
    const half = ly * 4.2 * Math.max(1, s.length * 0.7);
    ctx.fillStyle = css(under, 0.85);
    for (let i = 0; i < 4 + s.length * 2; i++) {
      const fx = x - half + rnd() * half * 2;
      const fy = y - ly * 3 + rnd() * ly * 6;
      ctx.fillRect(fx, fy, 0.25 + rnd() * 0.7, 0.2 + rnd() * 0.35);
    }
  }

  /** The set's case: a small unit of its own in the dash, bevelled, its shadow on the world. */
  function caseOf(x: number, y: number, w: number, h: number, colour?: Rgb, inset = 1.2) {
    L.housing(L.roundRect(x - inset, y - inset, w + inset * 2, h + inset * 2, 1.4), colour ? { colour, material: material(), rim: 0.9 } : { material: material(), rim: 0.9 });
  }

  const FACES: Record<RadioFamily, Face> = {
    // the classic's: chrome trim round an oxblood face, an ivory dial window with a needle sliding along the band, a
    // pilot lamp, two chrome knobs and the green tuning eye between them that opens with the signal
    classic(x, y, w, h, r, lit, glow) {
      caseOf(x, y, w, h, P.CLASSIC_BODY, 1.6);
      const wx = x + 2.2;
      const wy = y + 2.4;
      const ww = w - 4.4;
      const wh = h * 0.42;
      if (I.drawsObject()) {
        const ctx = g();
        I.begin();
        const trim = ctx.createLinearGradient(x, y - 1.4, x + w * 0.3, y + h + 1.4);
        trim.addColorStop(0, css(P.CHROME_LIGHT));
        trim.addColorStop(0.4, css(P.CHROME));
        trim.addColorStop(0.7, css(P.CHROME_DARK));
        trim.addColorStop(1, css(P.CHROME));
        ctx.strokeStyle = trim;
        ctx.lineWidth = 0.9;
        ctx.beginPath();
        ctx.roundRect(x - 0.6, y - 0.6, w + 1.2, h + 1.2, 1);
        ctx.stroke();
        L.rect(wx - 0.5, wy - 0.5, ww + 1, wh + 1, css(P.CHROME_DARK));
      }
      const band = ww - 3;
      L.live(() => {
        const ctx = g();
        I.begin();
        ctx.fillStyle = css(mix(P.IVORY_DARK, P.IVORY_LIT, lit ? glow : 0));
        ctx.fillRect(wx, wy, ww, wh);
        if (lit) {
          const warm = ctx.createRadialGradient(wx + ww / 2, wy + wh / 2, 0, wx + ww / 2, wy + wh / 2, ww * 0.6);
          warm.addColorStop(0, `rgba(255,200,120,${0.25 * glow})`);
          warm.addColorStop(1, "rgba(255,200,120,0)");
          ctx.fillStyle = warm;
          ctx.fillRect(wx, wy, ww, wh);
        }
        for (let i = 0; i <= 10; i++) {
          const tx = wx + 1.5 + (band * i) / 10;
          L.stroke(tx, wy + wh, tx, wy + wh - (i % 5 === 0 ? 2.6 : 1.4), css(P.RADIO_PRINT), 0.4);
        }
        if (w >= 30) {
          L.text("88", wx + 3, wy + 3, css(P.RADIO_PRINT), 0.3);
          L.text("98", wx + ww / 2, wy + 3, css(P.RADIO_PRINT), 0.3);
          L.text("108", wx + ww - 3.4, wy + 3, css(P.RADIO_PRINT), 0.3);
        }
        const share = r.freq !== null ? (r.freq - 87.5) / 20.5 : 0;
        const nx = wx + 1.5 + band * Math.max(0, Math.min(1, share));
        L.rect(nx - 0.45 + 0.3, wy + 0.4, 0.9, wh, "rgba(0,0,0,0.3)");
        L.rect(nx - 0.45, wy, 0.9, wh, css(lit ? P.NEEDLE_LIT : P.NEEDLE_DARK));
      });
      L.insetShadow(L.roundRect(wx, wy, ww, wh, 0.2), 0.7);
      L.lamp(x + w - 2.4, y + h * 0.42 + 4.6, 0.8, lit, P.AMBER, glow);
      const ky = y + h - 7.4;
      const kr = Math.min(4.4, w * 0.17);
      knob(x + kr + 1.4, ky, kr, P.CHROME, -60);
      knob(x + w - kr - 1.4, ky, kr, P.CHROME, 30);
      const er = Math.min(2.6, w * 0.1);
      L.disc(x + w / 2, ky, er, css(P.CHROME_DARK));
      L.disc(x + w / 2, ky, er - 0.6, css(shade(P.SIGNAL, 0.12)));
      L.live(() => {
        if (!lit) return;
        const q = r.quality ?? 0;
        const ctx = g();
        I.begin();
        const eye = ctx.createRadialGradient(x + w / 2, ky, 0, x + w / 2, ky, er - 0.6);
        eye.addColorStop(0, css(mix(P.SIGNAL, [255, 255, 255], 0.3), ((60 + 195 * q * glow) / 255)));
        eye.addColorStop(1, css(shade(P.SIGNAL, 0.5), ((60 + 195 * q * glow) / 255)));
        ctx.fillStyle = eye;
        ctx.beginPath();
        ctx.arc(x + w / 2, ky, er - 0.6, 0, TAU);
        ctx.fill();
        L.disc(x + w / 2, ky, (er - 0.6) * (1 - 0.8 * q), css(P.FACE)); // the eye closes as the signal firms up
      });
    },

    // the standard car's: a cassette deck (its slot behind a sprung dust flap, the eject key beside it), a small green
    // LCD under it with the frequency and the signal, a row of preset keys their numbers half worn off, the power LED
    standard(x, y, w, h, r, lit, glow, f) {
      caseOf(x, y, w, h, P.HOOD);
      const dy = y + 2.2;
      const dh = h * 0.34;
      const wide = w >= 30;
      const ejW = wide ? 5.4 : 0; // the eject key right of the slot, where there is room
      const sx = x + 2;
      const sw = w - 4 - (ejW ? ejW + 1.2 : 0);
      if (I.drawsObject()) {
        const ctx = g();
        // the slot's moulded surround, sunk into the face
        L.well(L.roundRect(sx, dy, sw, dh, 0.8), P.CASSETTE, 0.7);
        // the flap: a plate of black plastic hinged along its top, pushed in a little so a dark gap shows over it
        const fx = sx + 1.1;
        const fy = dy + 1.6;
        const fw = sw - 2.2;
        const fh = dh - 2.8;
        I.begin();
        ctx.fillStyle = "rgba(0,0,0,0.95)";
        ctx.fillRect(fx - 0.2, fy - 0.9, fw + 0.4, 1.1); // the mouth of the slot over the flap
        const flap = ctx.createLinearGradient(0, fy, 0, fy + fh);
        flap.addColorStop(0, css(mix(P.CASSETTE, P.LIGHT, 0.12)));
        flap.addColorStop(0.18, css(P.CASSETTE));
        flap.addColorStop(1, css(shade(P.CASSETTE, 0.55)));
        ctx.fillStyle = flap;
        ctx.beginPath();
        ctx.roundRect(fx, fy, fw, fh, 0.35);
        ctx.fill();
        // its top edge catching the lamp, fine moulded ribs across it, the finger notch in the middle of its lip
        ctx.fillStyle = css(P.LIGHT, 0.22);
        ctx.fillRect(fx + 0.3, fy, fw - 0.6, Math.max(I.MIN_W, 0.18));
        ctx.lineWidth = Math.max(I.MIN_W, 0.12);
        for (let k = 1; k <= 3; k++) {
          const ry = fy + (fh * k) / 4.2;
          ctx.strokeStyle = "rgba(0,0,0,0.45)";
          ctx.beginPath();
          ctx.moveTo(fx + 1.2, ry);
          ctx.lineTo(fx + fw - 1.2, ry);
          ctx.stroke();
          ctx.strokeStyle = css(P.LIGHT, 0.05);
          ctx.beginPath();
          ctx.moveTo(fx + 1.2, ry + 0.14);
          ctx.lineTo(fx + fw - 1.2, ry + 0.14);
          ctx.stroke();
        }
        ctx.fillStyle = "rgba(0,0,0,0.6)";
        ctx.beginPath();
        ctx.ellipse(fx + fw / 2, fy + fh - 0.1, Math.min(2.4, fw * 0.12), 0.7, 0, Math.PI, 0);
        ctx.fill();
        ctx.fillStyle = "rgba(0,0,0,0.35)";
        ctx.fillRect(fx, fy + fh - 0.25, fw, 0.25);
        if (wide) {
          // DOLBY B NR moulded into the surround, nearly gone; the tape direction arrows either side of the notch
          L.text("DOLBY B NR", fx + fw * 0.25, dy + dh - 0.55, css(P.LIT_INK, 0.16), 0.17, 2);
          L.text("\u25C4  \u25BA", fx + fw * 0.78, dy + dh - 0.55, css(P.LIT_INK, 0.16), 0.17, 2);
        }
      }
      if (ejW) {
        button(x + w - 2 - ejW, dy + 0.4, ejW, dh - 0.8);
        wornLegend("\u25B2", x + w - 2 - ejW / 2, dy + dh / 2, 0.36, 41);
      }
      const ly = y + h * 0.47;
      const lh = h * 0.28;
      const lw = wide ? w - 13 : w - 4;
      readout(x + 2, ly, lw, lh, P.LCD_BACK, P.LCD_INK, r, lit, f);
      const by = y + h - 4.2;
      if (wide) {
        signalBars(x + w - 9.2, ly + 1.2, 7, lh - 2.4, r.quality, lit, glow);
        const bw = (w - 10) / 4 - 1;
        for (let i = 0; i <= 3; i++) {
          const bx = x + 6 + (i * (w - 10)) / 4;
          button(bx, by - 1.1, bw, 2.4);
          wornLegend(String(i + 1), bx + bw / 2, by + 0.1, 0.24, 17 + i * 7);
        }
      } else signalBars(x + 6, by - 1.8, w - 9, 3.6, r.quality, lit, glow);
      L.lamp(x + 3, by, 0.75, lit, P.GREEN, glow);
    },

    // the sports car's: a digital head unit, one wide blue display with the band, the frequency (set in from the
    // display's edges) and the signal, a volume knob beside it where there is room, the power LED
    sports(x, y, w, h, r, lit, glow, f) {
      caseOf(x, y, w, h, P.FACE, 0.9);
      const knobbed = w >= 34;
      const dx = knobbed ? x + 11 : x + 2;
      const dw = x + w - 2 - dx;
      const top = y + 2.5;
      const dh = h - 8;
      if (I.drawsObject()) {
        // the gloss face of the unit
        const ctx = g();
        I.begin();
        const gloss = ctx.createLinearGradient(x, y, x + w * 0.4, y + h);
        gloss.addColorStop(0, "rgba(255,255,255,0.08)");
        gloss.addColorStop(0.3, "rgba(255,255,255,0.0)");
        ctx.fillStyle = gloss;
        ctx.fillRect(x, y, w, h);
      }
      L.lcdWindow(dx, top, dw, dh, P.LCD_BACK, 0.6);
      L.live(() => {
        if (lit) L.text("FM", dx + 3.2, top + 2.6, css(P.SPORTS_INK, 0.85 * glow), 0.3, 2);
      });
      signalBars(dx + dw - 7.4, top + 1.3, 5.8, 2.6, r.quality, lit, glow, true, P.SPORTS_INK);
      // the frequency, set well in from the display's edges under the band and the bars
      const ix = dx + 1.8;
      const iw = dw - 3.6;
      const iy = top + 5.4;
      const ih = Math.min(dh - 7.2, iw * 0.42);
      const { s, cells } = freqLabel(r, iw);
      L.lcdDigits(ix, iy + (dh - 7.2 - ih) / 2, iw, ih, cells, lit ? s : null, P.SPORTS_INK, f, P.LCD_BACK);
      if (knobbed) {
        knob(x + 5.5, y + h / 2 - 2, 4.2, P.CHROME_DARK, -20);
        L.live(() => {
          L.stroke(x + 5.5, y + h / 2 - 5, x + 5.5, y + h / 2 - 3.6, print(lit ? glow : 0, P.SPORTS_INK), 0.5);
        });
      }
      L.lamp(x + w / 2, y + h - 3, 0.75, lit, P.SPORTS_INK, glow);
    },

    // the CB set: a grey box, red LED digits, an S-meter whose needle reads the signal, RX and TX lamps
    cb(x, y, w, h, r, lit, glow, f) {
      caseOf(x, y, w, h, P.CB_BODY);
      readout(x + 2, y + 2.4, w - 4, h * 0.3, P.LED_BACK, P.LED_RED, r, lit, f);
      const mcx = x + w / 2;
      const mcy = y + h - 3;
      const mr = Math.min(9, w * 0.3);
      if (I.drawsObject()) L.rect(mcx - mr - 1.4, mcy - mr - 1.4, 2 * mr + 2.8, mr + 2.4, css(P.CHROME_DARK));
      L.live(() => {
        L.rect(mcx - mr - 1, mcy - mr - 1, 2 * mr + 2, mr + 1.6, css(mix(P.UNLIT_INK, P.LIT_INK, lit ? glow : 0)));
        L.arc(mcx, mcy, 60, 0, 1, mr - 1, css(P.FACE), 0.5);
        L.arc(mcx, mcy, 60, 0.7, 1, mr - 1, css(mix(P.UNLIT_INK, P.RED, lit ? glow : 0)), 0.8);
        L.text("S", mcx, mcy - 2.2, css(P.FACE), 0.3, 2);
      });
      L.needleAt(mcx, mcy, 60, lit ? (r.quality ?? 0) : 0, mr - 1.2, 0.01, 0.5, true, [20, 20, 20]);
      L.insetShadow(L.roundRect(mcx - mr - 1, mcy - mr - 1, 2 * mr + 2, mr + 1.6, 0.2), 0.6);
      L.lamp(x + 2.6, y + h - 3, 0.8, lit, P.GREEN, glow);
      L.lamp(x + w - 2.6, y + h - 3, 0.8, lit && r.transmitting, P.RED, glow);
    },

    // the marine VHF: an amber LCD with the frequency, the signal and VHF printed over it, the red channel 16 key
    marine(x, y, w, h, r, lit, glow, f) {
      caseOf(x, y, w, h, P.MARINE_BODY);
      L.live(() => L.text("VHF", x + w / 2, y + 3.4, print(lit ? glow : 0), 0.3, 2));
      const ly = y + 6;
      const lh = h * 0.42;
      const { s, cells } = freqLabel(r, w - 4);
      L.lcd(x + 2, ly, w - 4, lh * 0.7, cells, lit ? s : null, P.MARINE_INK, f, P.MARINE_BACK);
      signalBars(x + w - 9, ly + lh - 3.2, 6, 3, r.quality, lit, glow);
      const by = y + h - 4.4;
      button(x + 2.4, by - 1.6, 6, 3.4, P.MARINE_KEY);
      if (w >= 26) L.text("16", x + 5.4, by + 0.1, css(P.LIT_INK, 0.86), 0.3);
      L.lamp(x + w - 3, by, 0.8, lit && r.transmitting, P.RED, glow);
    },

    // the comms panel of an aircraft or a tank: COM over an amber digit window, the signal, a TX caption
    air(x, y, w, h, r, lit, glow, f) {
      caseOf(x, y, w, h, P.AIR_BODY);
      L.screw(x + 1.4, y + 1.4, 0.7);
      L.screw(x + w - 1.4, y + h - 1.4, 0.7);
      L.live(() => L.text("COM", x + 6, y + 3.6, print(lit ? glow : 0), 0.3, 2));
      signalBars(x + w - 9, y + 2, 6, 3.4, r.quality, lit, glow);
      readout(x + 2, y + 6.6, w - 4, h * 0.34, P.FACE, P.AMBER, r, lit, f);
      L.caption(x + 2.4, y + h - 9.4, w - 4.8, 6.4, "TX", lit && r.transmitting, P.RED, glow);
    },

    // the dispatch set: a light bar of red and blue over a green LCD, the signal and the TX lamp
    dispatch(x, y, w, h, r, lit, glow, f) {
      caseOf(x, y, w, h, P.DISPATCH_BODY);
      L.live(() => {
        const k = lit ? glow : 0;
        L.rect(x + 2, y + 2, w / 2 - 2, 2.2, css(mix(shade(P.DISPATCH_RED, 0.3), P.DISPATCH_RED, k)));
        L.rect(x + w / 2, y + 2, w / 2 - 2, 2.2, css(mix(shade(P.DISPATCH_BLUE, 0.3), P.DISPATCH_BLUE, k)));
        if (k > 0) {
          L.rect(x + 1.6, y + 1.6, w / 2 - 1.2, 3, css(P.DISPATCH_RED, 0.2 * k));
          L.rect(x + w / 2 - 0.4, y + 1.6, w / 2 - 1.2, 3, css(P.DISPATCH_BLUE, 0.2 * k));
        }
        L.text(w >= 34 ? "DISPATCH" : "PD", x + w / 2, y + 7, print(k), 0.28, 2);
      });
      readout(x + 2, y + 10, w - 4, h * 0.3, P.LCD_BACK, P.LCD_INK, r, lit, f);
      signalBars(x + 2.4, y + h - 6.4, 7, 4, r.quality, lit, glow);
      L.lamp(x + w - 3, y + h - 4, 0.9, lit && r.transmitting, P.RED, glow);
    },
  };

  /** The vehicle's radio as a face of `family` in the box (x, y, w, h). */
  function radio(family: RadioFamily, x: number, y: number, w: number, h: number, f: Frame) {
    const r = f.radio;
    const face = FACES[FACE_PREVIEW ?? (r.kind === "dispatch" ? "dispatch" : family)] ?? FACES.standard;
    const lit = (f.powered && r.on && f.glow > 0) || false;
    face(x, y, w, h, r, lit, lit ? f.glow : 0, f);
    const [px, py] = L.toPage(x, y);
    const [qx, qy] = L.toPage(x + w, y + h);
    st.radioBox = { x: Math.round(px), y: Math.round(py), w: Math.round(qx - px), h: Math.round(qy - py) };
  }

  return { radio };
}
