// The armoured vehicle's dashboard (hud/client/dashboards/tank.lua): a slab of olive-drab armour plate riveted along
// its top and bottom edges, the paint worn through to the steel at its edges. The hull's heading on a tape across the
// top, as the driver sees little else through the slit; the speedometer on the left and the tachometer on the right
// behind black bezels, their print a pale service green; the fuel gauge between them over a row of warning captions:
// ENG, FUEL, LTS, BATT and BRK. An armed one (the Rhino: f.s.heat) has the gun's temperature gauge beside the fuel
// gauge and a sixth caption, OVHT, flashing red while the gun overheats.
import type { DesignFactory, Frame } from "../kit";
import type { LampKey } from "../types";

const tank: DesignFactory = (kit) => {
  const { logic, P, ink, css, mix } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 210;
  const Y = 420;
  const W = 220;
  const H = 54;
  // the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
  const FIT = kit.radioFit(X - 20, X + W + 1.4, K);
  const L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, { ring: "black", face: "black", material: "olive" });
  const DIAL_R = 17;
  const DIAL_CY = Y + 33;
  const SWEEP = 120;
  const SPEEDO_CX = X + 27;
  const TACHO_CX = X + W - 27;
  const FUEL_CY = Y + 28;
  const FUEL_R = 11;
  const PAIR = 16; // with the gun's gauge: how far the two small gauges sit either side of the middle
  const CAPTION_X = 275.5;
  const CAPTION_Y = Y + 40.5;
  const CAPTION_W = 17;
  const CAPTION_H = 7.5;
  const CAPTION_PITCH = 18;
  const CAPTIONS: [string, LampKey][] = [["ENG", "chk"], ["FUEL", "fuel"], ["LTS", "lgt"], ["BATT", "bat"], ["BRK", "hbk"]];
  const RIVETS = 12;

  // a seeded random source, so the wear on the plate is the same every time
  function seeded(seed: number) {
    let a = seed >>> 0;
    return () => {
      a = (Math.imul(a, 1664525) + 1013904223) >>> 0;
      return a / 4294967296;
    };
  }

  // a domed rivet head: its shadow on the plate, the dome in the plate's paint, worn bright on its crown
  function rivet(x: number, y: number, r: number) {
    if (L.pass() !== "base") return;
    const g = L.ctx();
    const sh = g.createRadialGradient(x + r * 0.3, y + r * 0.5, 0, x + r * 0.3, y + r * 0.5, r * 1.7);
    sh.addColorStop(0, css(P.SHADOW, 0.75));
    sh.addColorStop(1, css(P.SHADOW, 0));
    g.fillStyle = sh;
    g.fillRect(x - r * 2, y - r * 2, r * 4.5, r * 4.5);
    const dome = g.createRadialGradient(x - r * 0.4, y - r * 0.45, 0, x, y, r);
    dome.addColorStop(0, css(mix(P.OLIVE_RIVET, P.STEEL, 0.55)));
    dome.addColorStop(0.35, css(P.OLIVE_RIVET));
    dome.addColorStop(1, css(P.OLIVE_SHADE));
    g.fillStyle = dome;
    g.beginPath();
    g.arc(x, y, r, 0, Math.PI * 2);
    g.fill();
  }

  // the plate: olive armour in a darker frame, two rows of rivets, the paint rubbed through along its edges
  function drawPlate() {
    const plate = L.roundRect(X - 1.4, Y - 1.4, W + 2.8, H + 2.8, 1.2);
    L.housing(plate, { material: "olive", rim: 1.4, tile: 64 });
    if (L.pass() === "base") {
      const g = L.ctx();
      g.save();
      g.beginPath();
      plate.trace(g);
      g.clip();
      // the paint worn to the steel where the edges have been knocked and handled: short scuffs along each edge
      const rnd = seeded(11);
      g.lineCap = "round";
      for (let i = 0; i < 40; i++) {
        const top = rnd() < 0.5;
        const x = X - 1.4 + rnd() * (W + 2.8);
        const y = top ? Y - 1.2 + rnd() * 1.2 : Y + H + 1.2 - rnd() * 1.6;
        g.lineWidth = 0.25 + rnd() * 0.45;
        g.strokeStyle = css(mix(P.STEEL_EDGE, P.STEEL, rnd() * 0.5), 0.55 + rnd() * 0.35);
        g.beginPath();
        g.moveTo(x, y);
        g.lineTo(x + 0.8 + rnd() * 3.5, y + (rnd() - 0.5) * 0.6);
        g.stroke();
      }
      for (let i = 0; i < 10; i++) {
        const left = rnd() < 0.5;
        const x = left ? X - 1.2 + rnd() * 1.2 : X + W + 1.2 - rnd() * 1.2;
        const y = Y + rnd() * H;
        g.lineWidth = 0.25 + rnd() * 0.35;
        g.strokeStyle = css(mix(P.STEEL_EDGE, P.STEEL, rnd() * 0.5), 0.6);
        g.beginPath();
        g.moveTo(x, y);
        g.lineTo(x + (rnd() - 0.5) * 0.5, y + 0.8 + rnd() * 2.5);
        g.stroke();
      }
      // grime settled along its foot
      const grime = g.createLinearGradient(0, Y + H * 0.55, 0, Y + H + 1.4);
      grime.addColorStop(0, css(P.GRIME, 0));
      grime.addColorStop(1, css(P.GRIME, 0.4));
      g.fillStyle = grime;
      g.fillRect(X - 1.4, Y - 1.4, W + 2.8, H + 2.8);
      g.restore();
    }
    for (let i = 0; i <= RIVETS; i++) {
      const x = X + 4 + ((W - 8) * i) / RIVETS;
      for (const y of [Y + 2.6, Y + H - 2.6]) rivet(x, y, 1.15);
    }
    // the window the small gauges sit in, cut into the plate under the heading tape
    L.well(L.roundRect(285, Y + 15.5, 70, 22.5, 2), P.FACE, 0.8);
  }

  function drawSpeedo(f: Frame) {
    const cx = SPEEDO_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    const top = f.speedTop;
    const col = ink(f.glow, P.SERVICE);
    L.bezel(cx, cy, r);
    L.scale(cx, cy, r, SWEEP, top, logic.speedStep(top), 2, col, 0.44);
    L.text("KM/H", cx, cy - 5, col, 0.36, 2);
    L.lcd(cx - 5.5, cy + 4.6, 11, 5, 3, f.powered ? String(Math.floor(f.kmh + 0.5)) : null, P.LCD_INK, f);
    L.needleAt(cx, cy, SWEEP, Math.min(f.shown.speed, top) / top, r - 2, 3, 1, f.powered);
    L.hub(cx, cy, 2);
  }

  function drawTacho(f: Frame) {
    const cx = TACHO_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    const col = ink(f.glow, P.SERVICE);
    L.bezel(cx, cy, r);
    L.text("RPM", cx, cy + 7, col, 0.38, 2);
    L.revs(cx, cy, r, SWEEP, logic.MAX_RPM / 1000, 1, f, col, ink(f.glow, logic.RED), 0.46);
  }

  function draw(f: Frame) {
    drawPlate();
    L.tape(320, Y + 5.5, 104, 8.5, f.s.heading, f.glow, f.powered);
    drawSpeedo(f);
    drawTacho(f);
    const armed = f.s.heat !== null;
    const captionX = armed ? CAPTION_X - CAPTION_PITCH / 2 : CAPTION_X;
    L.small(armed ? 320 - PAIR : 320, FUEL_CY, FUEL_R, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f);
    CAPTIONS.forEach(([label, key], i) => {
      const [on, rgb] = L.lampShows(f, key);
      L.caption(captionX + i * CAPTION_PITCH, CAPTION_Y, CAPTION_W, CAPTION_H, label, on, rgb, f.glow);
    });
    if (armed) {
      L.heat(320 + PAIR, FUEL_CY, FUEL_R, 55, f.shown.heat, "GUN", f);
      const x = captionX + CAPTIONS.length * CAPTION_PITCH;
      L.caption(x, CAPTION_Y, CAPTION_W, CAPTION_H, "OVHT", L.heatLamp(f), P.RED, f.glow);
    }
    L.ignition(f, X - 20, Y + H - 17.5);
    L.radio("air", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f);
  }

  return { top: BOTTOM - H * FIT.K, draw };
};

export default tank;
