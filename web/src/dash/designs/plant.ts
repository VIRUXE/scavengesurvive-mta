// The plant machine's dashboard (hud/client/dashboards/plant.lua: a tractor, a forklift, a mower, a kart): a small
// steel plate painted machine yellow, chipped down to the metal along its edges and round its four heavy bolts, under
// a strip of hazard tape. One rugged dial, the tachometer, with the speed in digits on its face; the fuel level in a
// sight tube beside it, its scale stencilled on the paint; four tell-tales (check engine, fuel, lights, handbrake). No
// voltmeter and no door lamp: most of these have neither a battery bay nor a door.
import type { DesignFactory, Frame, Shape } from "../kit";
import type { LampKey } from "../types";

const plant: DesignFactory = (kit) => {
  const { logic, P, ink, printed, css, mix, shade } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 260;
  const Y = 426;
  const W = 120;
  const H = 48;
  // the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
  const FIT = kit.radioFit(X - 20, X + W + 1, K);
  const L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, { ring: "black", face: "black", material: "yellow" });
  const DIAL_CX = X + 30;
  const DIAL_CY = Y + 27;
  const DIAL_R = 18.5;
  const SWEEP = 120;
  const TUBE_X = X + 62;
  const TUBE_Y = Y + 12;
  const TUBE_W = 8;
  const TUBE_H = 28;
  const LAMP_X = [X + 89, X + 106];
  const LAMP_Y = [Y + 18, Y + 36];
  const LAMPS: LampKey[][] = [["chk", "fuel"], ["lgt", "hbk"]];
  const TACHO_TOP = 40; // hundreds of revs
  const STENCIL = printed(P.STENCIL);
  const STENCIL_RED = printed(P.STENCIL_RED);

  // a seeded random source, so the chips in the paint are the same every time
  function seeded(seed: number) {
    let a = seed >>> 0;
    return () => {
      a = (Math.imul(a, 1664525) + 1013904223) >>> 0;
      return a / 4294967296;
    };
  }

  // a chip in the paint at (x, y): an irregular flake of bare steel, its broken paint edge catching the lamp
  function chip(g: CanvasRenderingContext2D, x: number, y: number, size: number, rnd: () => number) {
    const n = 6 + Math.floor(rnd() * 4);
    g.beginPath();
    for (let i = 0; i < n; i++) {
      const a = (i / n) * Math.PI * 2;
      const r = size * (0.45 + rnd() * 0.75);
      const px = x + Math.cos(a) * r * 1.3;
      const py = y + Math.sin(a) * r * 0.8;
      if (i === 0) g.moveTo(px, py);
      else g.lineTo(px, py);
    }
    g.closePath();
    g.fillStyle = css(mix(P.STEEL_EDGE, P.RUST, rnd() * 0.6));
    g.fill();
    g.lineWidth = 0.18;
    g.strokeStyle = css(P.LIGHT, 0.35);
    g.stroke();
  }

  // the plate: steel in machine-yellow paint, the paint chipped along the edges where boots and tools have hit it
  function drawPlate() {
    const plate = L.roundRect(X - 1, Y - 1, W + 2, H + 2, 1.6);
    L.housing(plate, { material: "yellow", rim: 1.2, tile: 50 });
    if (L.pass() === "base") {
      const g = L.ctx();
      g.save();
      g.beginPath();
      plate.trace(g);
      g.clip();
      const rnd = seeded(7);
      for (let i = 0; i < 34; i++) {
        // mostly along the edges, the bottom one worst
        const side = rnd();
        const t = rnd();
        let x: number;
        let y: number;
        if (side < 0.2) [x, y] = [X - 1 + t * (W + 2), Y - 0.6 + rnd() * 1.4];
        else if (side < 0.6) [x, y] = [X - 1 + t * (W + 2), Y + H + 0.6 - rnd() * 2.2];
        else if (side < 0.8) [x, y] = [X - 0.6 + rnd() * 1.6, Y - 1 + t * (H + 2)];
        else [x, y] = [X + W + 0.6 - rnd() * 1.6, Y - 1 + t * (H + 2)];
        chip(g, x, y, 0.35 + rnd() * 0.75, rnd);
      }
      // grime in the corners and along the foot
      const grime = g.createLinearGradient(0, Y + H * 0.5, 0, Y + H + 1);
      grime.addColorStop(0, css(P.GRIME, 0));
      grime.addColorStop(1, css(P.GRIME, 0.45));
      g.fillStyle = grime;
      g.fillRect(X - 1, Y - 1, W + 2, H + 2);
      g.restore();
    }
    // four heavy bolts, the paint chipped round each where the spanner went
    const rnd = seeded(31);
    for (const bx of [X + 3.4, X + W - 3.4]) {
      for (const by of [Y + 3.4, Y + H - 3.4]) {
        if (L.pass() === "base") {
          const g = L.ctx();
          for (let i = 0; i < 3; i++) chip(g, bx + (rnd() - 0.5) * 2.4, by + (rnd() - 0.5) * 2.4, 0.6 + rnd() * 0.5, rnd);
        }
        L.screw(bx, by, 1.6, rnd() * 3);
      }
    }
  }

  // the hazard tape along the plate's top edge, between the bolts: diagonal stripes, its ends lifting and worn
  function drawTape() {
    if (L.pass() !== "base") return;
    const x = X + 7;
    const w = W - 14;
    const n = 14;
    const y = Y + 1.6;
    const h = 3;
    const g = L.ctx();
    g.fillStyle = css(P.SHADOW, 0.35);
    g.fillRect(x + 0.2, y + 0.35, w, h);
    g.save();
    g.beginPath();
    g.rect(x, y, w, h);
    g.clip();
    g.fillStyle = css(P.TAPE_YELLOW);
    g.fillRect(x, y, w, h);
    g.fillStyle = css(P.TAPE_BLACK);
    const pitch = w / n;
    for (let i = -1; i < n + 1; i += 2) {
      const sx = x + i * pitch;
      g.beginPath();
      g.moveTo(sx, y + h);
      g.lineTo(sx + h, y);
      g.lineTo(sx + h + pitch, y);
      g.lineTo(sx + pitch, y + h);
      g.closePath();
      g.fill();
    }
    // the tape's sheen and its scuffs
    const sheen = g.createLinearGradient(0, y, 0, y + h);
    sheen.addColorStop(0, css(P.LIGHT, 0.22));
    sheen.addColorStop(0.4, css(P.LIGHT, 0));
    sheen.addColorStop(1, css(P.SHADOW, 0.2));
    g.fillStyle = sheen;
    g.fillRect(x, y, w, h);
    const rnd = seeded(5);
    for (let i = 0; i < 9; i++) {
      g.fillStyle = css(mix(P.TAPE_YELLOW, P.GRIME, 0.6), 0.5);
      g.fillRect(x + rnd() * w, y + rnd() * h, 0.6 + rnd() * 2.2, 0.25 + rnd() * 0.3);
    }
    g.restore();
  }

  function drawTacho(f: Frame) {
    const cx = DIAL_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    const col = ink(f.glow);
    L.bezel(cx, cy, r);
    L.text("RPM x100", cx, cy - 5.6, col, 0.36, 2);
    L.lcd(cx - 6, cy + 5.2, 12, 5.4, 3, f.powered ? String(Math.floor(f.kmh + 0.5)) : null, P.LCD_INK, f);
    L.text("km/h", cx, cy + 13.4, col, 0.32, 2);
    L.revs(cx, cy, r, SWEEP, TACHO_TOP, 10, f, col, ink(f.glow, logic.RED), 0.46);
  }

  // the fuel sight tube: a glass tube in two clamps, the fuel standing in it lit from behind, red when it runs low; the
  // quarter marks and the F and E stencilled on the paint beside it
  function drawFuel(f: Frame) {
    const share = f.shown.fuel;
    const tube: Shape = L.roundRect(TUBE_X, TUBE_Y, TUBE_W, TUBE_H, TUBE_W / 2);
    if (L.pass() === "base") {
      const g = L.ctx();
      g.fillStyle = css(P.CHROME_DARK);
      g.beginPath();
      g.roundRect(TUBE_X - 1, TUBE_Y - 1, TUBE_W + 2, TUBE_H + 2, TUBE_W / 2 + 1);
      g.fill();
      g.fillStyle = css(P.LCD_BACK);
      g.beginPath();
      tube.trace(g);
      g.fill();
      L.insetShadow(tube, 0.6);
    }
    L.live(() => {
      if (!f.powered || share <= 0 || f.glow <= 0) return;
      const rgb = share <= logic.FUEL_LOW ? logic.RED : P.AMBER;
      const h = (TUBE_H - 2) * Math.min(1, share);
      const top = TUBE_Y + TUBE_H - 1 - h;
      const g = L.ctx();
      g.save();
      g.beginPath();
      tube.trace(g);
      g.clip();
      // the column of fuel, rounder at its edges, the meniscus a brighter line on top
      const body = g.createLinearGradient(TUBE_X, 0, TUBE_X + TUBE_W, 0);
      body.addColorStop(0, css(shade(rgb, 0.45), f.glow));
      body.addColorStop(0.4, css(mix(rgb, [255, 255, 255], 0.15), f.glow));
      body.addColorStop(1, css(shade(rgb, 0.35), f.glow));
      g.fillStyle = body;
      g.fillRect(TUBE_X + 1, top, TUBE_W - 2, h + 1);
      g.fillStyle = css(mix(rgb, [255, 255, 255], 0.5), f.glow);
      g.fillRect(TUBE_X + 1, top, TUBE_W - 2, 0.5);
      g.restore();
    });
    L.over(() => {
      // the glass: a highlight down its left side, and the clamps over it
      const g = L.ctx();
      const gl = g.createLinearGradient(TUBE_X, 0, TUBE_X + TUBE_W, 0);
      gl.addColorStop(0, css(P.LIGHT, 0));
      gl.addColorStop(0.22, css(P.LIGHT, 0.32));
      gl.addColorStop(0.4, css(P.LIGHT, 0.04));
      gl.addColorStop(1, css(P.LIGHT, 0));
      g.fillStyle = gl;
      g.beginPath();
      tube.trace(g);
      g.fill();
      for (const cy of [TUBE_Y + 2.2, TUBE_Y + TUBE_H - 2.2]) {
        g.fillStyle = css(P.SHADOW, 0.5);
        g.fillRect(TUBE_X - 1.4, cy - 0.7, TUBE_W + 2.8, 2);
        const band = g.createLinearGradient(0, cy - 1, 0, cy + 1);
        band.addColorStop(0, css(P.CHROME_LIGHT));
        band.addColorStop(0.5, css(P.CHROME));
        band.addColorStop(1, css(P.CHROME_DARK));
        g.fillStyle = band;
        g.fillRect(TUBE_X - 1.6, cy - 1, TUBE_W + 3.2, 2);
      }
    });
    for (let i = 0; i <= 4; i++) {
      const y = TUBE_Y + (TUBE_H * i) / 4;
      L.stroke(TUBE_X + TUBE_W + 1, y, TUBE_X + TUBE_W + (i % 2 === 0 ? 4 : 2.6), y, STENCIL, 0.5);
    }
    L.text("F", TUBE_X + TUBE_W + 7, TUBE_Y + 1, STENCIL, 0.42, 2);
    L.text("E", TUBE_X + TUBE_W + 7, TUBE_Y + TUBE_H - 1, STENCIL_RED, 0.42, 2);
    L.text("FUEL", TUBE_X + TUBE_W / 2, TUBE_Y - 3.6, STENCIL, 0.32, 2);
  }

  function draw(f: Frame) {
    drawPlate();
    drawTape();
    drawTacho(f);
    drawFuel(f);
    LAMPS.forEach((keys, row) => L.telltales(f, keys, LAMP_X, LAMP_Y[row]));
    L.ignition(f, X - 20, Y + H - 17.5);
    L.radio("cb", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f);
  }

  return { top: BOTTOM - H * FIT.K, draw };
};

export default plant;
