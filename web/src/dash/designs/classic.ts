// The classic car's dashboard (hud/client/dashboards/classic.lua): a burr walnut binnacle edged in a chrome bead with a
// chrome waistline across its foot, ivory faces with dark print behind chrome bezels. The speedometer is a strip: the
// scale printed along a long window, a red pointer sliding across it. No tachometer, as these cars never had one. A
// round fuel gauge at the left end and a voltmeter at the right, the tell-tales in a row under the strip. The lamp
// behind the faces warms the ivory when the panel is lit; the print stays dark, as it is ink on the face.
import type { DesignFactory, Frame, Paint, Shape } from "../kit";
import type { LampKey } from "../types";

const classic: DesignFactory = (kit) => {
  const { logic, P, ink, printed, css, rgba, mix, shade } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 210;
  const Y = 428;
  const W = 220;
  const H = 48;
  // the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
  const FIT = kit.radioFit(X - 20, X + W + 1.6, K);
  const L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, { ring: "chrome", face: "ivory", material: "walnut" });
  const STRIP_X = 262;
  const STRIP_Y = Y + 6;
  const STRIP_W = 116;
  const STRIP_H = 15;
  const STRIP_PAD = 7;
  const GAUGE_R = 17;
  const GAUGE_CY = Y + 24;
  const FUEL_CX = X + 26;
  const VOLT_CX = X + W - 26;
  const TELL_Y = Y + 38.5;
  const TELL_X = [285, 299, 313, 327, 341, 355];
  const TELLTALES: LampKey[] = ["bat", "chk", "fuel", "lgt", "dor", "hbk"];
  const PRINT = printed(P.CLASSIC_PRINT);
  const PRINT_RED = printed(P.CLASSIC_RED);
  const UNLIT_SHADE = 0.3; // how far an ivory face falls into shadow with its lamp off

  // polished chrome seen under the one lamp: bright along the top, the dark of the room in the middle, a glint low down
  function chrome(g: CanvasRenderingContext2D, y: number, h: number) {
    const grad = g.createLinearGradient(0, y, 0, y + h);
    grad.addColorStop(0, css(P.CHROME_LIGHT));
    grad.addColorStop(0.3, css(P.CHROME));
    grad.addColorStop(0.55, css(P.CHROME_DARK));
    grad.addColorStop(0.8, css(P.STEEL_BLUE));
    grad.addColorStop(1, css(P.CHROME_LIGHT));
    return grad;
  }

  // a chrome bead `w` wide along a shape's edge: the metal, a dark line where it meets what it frames
  function bead(shape: Shape, w: number) {
    if (L.pass() !== "base") return;
    const g = L.ctx();
    g.beginPath();
    shape.trace(g);
    g.lineJoin = "round";
    g.lineWidth = w;
    g.strokeStyle = chrome(g, shape.y - w, shape.h + w * 2);
    g.stroke();
    g.beginPath();
    shape.trace(g);
    g.lineWidth = Math.max(0.15, w * 0.18);
    g.strokeStyle = css(P.SHADOW, 0.55);
    g.stroke();
  }

  // a chrome strip laid across the wood: the bar with its shadow under it
  function chromeBar(x: number, y: number, w: number, h: number) {
    if (L.pass() !== "base") return;
    const g = L.ctx();
    g.fillStyle = css(P.SHADOW, 0.5);
    g.fillRect(x, y + h * 0.6, w, h * 0.9);
    g.fillStyle = chrome(g, y, h);
    g.fillRect(x, y, w, h);
  }

  // the binnacle: burr walnut in a chrome bead, a chrome waistline across its foot
  function drawBody() {
    const body = L.roundRect(X - 1.6, Y - 1.6, W + 3.2, H + 3.2, 2.2);
    L.housing(body, { material: "walnut", rim: 1.1, tile: 70 });
    if (L.pass() === "base") {
      // the lacquer: the lamp's broad reflection across the upper left of the wood
      const g = L.ctx();
      const sheen = g.createLinearGradient(X, Y - 10, X + W * 0.45, Y + H);
      sheen.addColorStop(0, css(P.LIGHT, 0.1));
      sheen.addColorStop(0.35, css(P.LIGHT, 0.04));
      sheen.addColorStop(0.6, css(P.LIGHT, 0));
      g.fillStyle = sheen;
      g.beginPath();
      body.trace(g);
      g.fill();
    }
    bead(L.roundRect(X - 1.05, Y - 1.05, W + 2.1, H + 2.1, 1.7), 1.1);
    chromeBar(X + 1.2, Y + H - 4.4, W - 2.4, 0.8);
    // the tell-tales' lens set in the wood in a chrome bead of its own
    const n = TELL_X.length - 1;
    bead(L.roundRect(TELL_X[0] - 8.1, TELL_Y - 7.1, TELL_X[n] - TELL_X[0] + 16.2, 14.2, 1.9), 0.7);
  }

  // the light on an ivory face (call after the face is drawn, before its print): unlit it lies dim in the shadow of
  // the cowl, lit the lamp behind it warms it from the middle out
  function ivoryLight(face: Shape, cx: number, cy: number, reach: number) {
    const pass = L.pass();
    if (pass !== "base" && pass !== "lit") return;
    const g = L.ctx();
    g.beginPath();
    face.trace(g);
    if (pass === "base") g.fillStyle = css(P.SHADOW, UNLIT_SHADE);
    else {
      const grad = g.createRadialGradient(cx, cy, 0, cx, cy, reach);
      grad.addColorStop(0, css(P.BACKLIGHT, 0.42));
      grad.addColorStop(0.7, css(P.BACKLIGHT, 0.3));
      grad.addColorStop(1, css(shade(P.BACKLIGHT, 0.85), 0.16));
      g.fillStyle = grad;
    }
    g.fill();
  }

  // an ivory face in a rectangular window (the strip), the frame's shadow inside its upper edge
  function stripFace(x: number, y: number, w: number, h: number) {
    const window = L.roundRect(x, y, w, h, 0.8);
    if (L.pass() === "base") {
      const g = L.ctx();
      g.save();
      g.beginPath();
      window.trace(g);
      g.clip();
      L.face(x + w / 2, y + h / 2, w / 2 + 2, "ivory");
      g.restore();
    }
    ivoryLight(window, x + w / 2, y + h / 2, w / 2);
    if (L.pass() === "base") L.insetShadow(window, 0.9);
  }

  // the chrome surround of the strip: a polished frame standing round the window
  function stripFrame(x: number, y: number, w: number, h: number, t: number) {
    if (L.pass() !== "base") return;
    const g = L.ctx();
    g.fillStyle = css(P.SHADOW, 0.6);
    g.beginPath();
    g.roundRect(x + 0.4, y + 0.8, w, h, 1.4);
    g.fill();
    g.fillStyle = chrome(g, y, h);
    g.beginPath();
    g.roundRect(x, y, w, h, 1.4);
    g.roundRect(x + t, y + t, w - t * 2, h - t * 2, 0.8);
    g.fill("evenodd");
    g.strokeStyle = css(P.SHADOW, 0.7);
    g.lineWidth = 0.2;
    g.beginPath();
    g.roundRect(x, y, w, h, 1.4);
    g.stroke();
  }

  // the strip speedometer: 0 .. speedTop km/h left to right, the pointer a red bar across the window
  function drawStrip(f: Frame) {
    const top = f.speedTop;
    stripFrame(STRIP_X - 1.4, STRIP_Y - 1.4, STRIP_W + 2.8, STRIP_H + 2.8, 1.4);
    stripFace(STRIP_X, STRIP_Y, STRIP_W, STRIP_H);
    const x0 = STRIP_X + STRIP_PAD;
    const span = STRIP_W - 2 * STRIP_PAD;
    const steps = top / (logic.speedStep(top) / 2);
    for (let i = 0; i <= steps; i++) {
      const x = x0 + (span * i) / steps;
      if (i % 2 === 0) {
        L.stroke(x, STRIP_Y + STRIP_H - 5.5, x, STRIP_Y + STRIP_H, PRINT, 0.7);
        L.text(String(Math.floor((i / steps) * top + 0.5)), x, STRIP_Y + 4.8, PRINT, 0.5);
      } else L.stroke(x, STRIP_Y + STRIP_H - 3, x, STRIP_Y + STRIP_H, PRINT, 0.4);
    }
    // a thin rule the ticks stand on
    L.stroke(x0, STRIP_Y + STRIP_H - 0.6, x0 + span, STRIP_Y + STRIP_H - 0.6, PRINT, 0.3);
    L.live(() => {
      const x = x0 + (span * Math.min(f.shown.speed, top)) / top;
      const rgb = f.powered ? P.NEEDLE_LIT : P.NEEDLE_DARK;
      L.rect(x - 0.25, STRIP_Y, 1.2, STRIP_H, css(P.SHADOW, 0.35));
      if (f.powered && f.glow > 0) L.rect(x - 1.5, STRIP_Y, 3, STRIP_H, css(rgb, 0.16 * f.glow));
      L.rect(x - 0.6, STRIP_Y, 1.2, STRIP_H, rgba(rgb, 255));
      L.rect(x - 0.6, STRIP_Y, 0.4, STRIP_H, css(mix(rgb, P.NEEDLE_CORE, f.powered ? 0.6 : 0.2)));
    });
    // the glass over the window
    L.over(() => {
      const g = L.ctx();
      const gl = g.createLinearGradient(STRIP_X, STRIP_Y, STRIP_X + STRIP_W * 0.35, STRIP_Y + STRIP_H);
      gl.addColorStop(0, css(P.LIGHT, 0.16));
      gl.addColorStop(0.45, css(P.LIGHT, 0.03));
      gl.addColorStop(1, css(P.LIGHT, 0));
      g.fillStyle = gl;
      g.fillRect(STRIP_X, STRIP_Y, STRIP_W, STRIP_H * 0.5);
    });
    L.text("KM/H", 320, STRIP_Y + STRIP_H + 5, ink(f.glow, P.IVORY_LIT), 0.34, 2);
  }

  // a round gauge with a printed face: the scale over a pivot low on the dial, its low end red up to `redTo`
  function drawGauge(f: Frame, cx: number, frac: number, lowLabel: string, highLabel: string, name: string, redTo: number) {
    const py = GAUGE_CY + 5;
    const r = 13;
    const sweep = 55;
    const print: Paint = PRINT;
    L.bezel(cx, GAUGE_CY, GAUGE_R, "ivory");
    ivoryLight(L.circle(cx, GAUGE_CY, GAUGE_R - 0.15), cx, py - 2, GAUGE_R);
    L.arc(cx, py, sweep, 0, redTo, r, PRINT_RED, 0.7);
    L.arc(cx, py, sweep, redTo, 1, r, print, 0.7);
    for (let i = 0; i <= 4; i++) {
      const fr = i / 4;
      L.tick(cx, py, sweep, fr, r, r - (i % 2 === 0 ? 3 : 1.8), fr < redTo ? PRINT_RED : print, 0.7);
    }
    const [lx, ly] = L.polar(cx, py, sweep, 0, r);
    L.text(lowLabel, lx - 0.6, ly + 4, PRINT_RED, 0.44, 2);
    const [hx, hy] = L.polar(cx, py, sweep, 1, r);
    L.text(highLabel, hx + 0.6, hy + 4, print, 0.44, 2);
    L.text(name, cx, py + 5, print, 0.36, 2);
    L.needleAt(cx, py, sweep, frac, r - 1.5, 2, 0.9, f.powered);
    L.hub(cx, py, 1.6);
  }

  function draw(f: Frame) {
    drawBody();
    drawStrip(f);
    drawGauge(f, FUEL_CX, f.shown.fuel, "E", "F", "FUEL", 0.125);
    drawGauge(f, VOLT_CX, f.shown.volts, "8", "16", "VOLT", logic.voltShare(logic.VOLTS_LOW));
    L.telltales(f, TELLTALES, TELL_X, TELL_Y);
    L.ignition(f, X - 20, Y + H - 17.5);
    L.radio("classic", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f);
  }

  return { top: BOTTOM - H * FIT.K, draw };
};

export default classic;
