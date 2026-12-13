// The heavy truck's and the bus's dashboard (hud/client/dashboards/truck.lua): a wide flat plate of brushed aluminium
// screwed to the cab. A big speedometer on the left, a diesel's slow tachometer on the right reading to 3000 with a
// green economy band, both on black faces behind chrome bezels; a fuel gauge and a voltmeter between them on a black
// screen-printed window, and under those the warnings in a row of square windows, as a lorry has them. The CB set
// sits right of the plate. A maker's plate is riveted under the speedometer's side of the window, two strips of
// embossing tape stuck on by a driver under the other, and the aluminium is rubbed bright where hands go.
import type { DesignFactory, Frame } from "../kit";
import type { LampKey } from "../types";

const truck: DesignFactory = (kit) => {
  const { logic, P, ink, css } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 206;
  const Y = 424;
  const W = 228;
  const H = 50;
  // the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
  const FIT = kit.radioFit(X - 20, X + W + 1, K);
  const L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, { ring: "chrome", face: "black", material: "aluminium" });
  const DIAL_R = 21;
  const DIAL_CY = Y + 25.5;
  const SWEEP = 120;
  const SPEEDO_CX = X + 29;
  const TACHO_CX = X + W - 29;
  const FUEL_CX = 297;
  const VOLT_CX = 343;
  const SMALL_CY = Y + 20;
  const SMALL_R = 13;
  const LAMP_Y = Y + 40.5;
  const LAMP_W = 13.2;
  const LAMP_H = 11.4;
  const LAMP_X = [285, 299, 313, 327, 341, 355];
  const LAMPS: LampKey[] = ["bat", "chk", "fuel", "lgt", "dor", "hbk"];
  const TACHO_TOP = 30; // hundreds of revs
  const ECONOMY_FROM = 0.35;
  const ECONOMY_TO = 0.6;

  // the plate: brushed aluminium screwed to the cab at its corners and along its edges, dulled by years of hands
  function drawPlate() {
    const plate = L.roundRect(X - 1, Y - 1, W + 2, H + 2, 1.2);
    L.housing(plate, { material: "aluminium", tint: 0.16, rim: 1 });
    if (L.pass() === "base") {
      // the dark edge where the plate meets the cab, and the grime that has settled along its foot
      const g = L.ctx();
      g.beginPath();
      plate.trace(g);
      g.lineWidth = 0.5;
      g.strokeStyle = css(P.TRUCK_RIM, 0.8);
      g.stroke();
      const grime = g.createLinearGradient(0, Y + H * 0.55, 0, Y + H + 1);
      grime.addColorStop(0, css(P.GRIME, 0));
      grime.addColorStop(1, css(P.GRIME, 0.38));
      g.fillStyle = grime;
      g.beginPath();
      plate.trace(g);
      g.fill();
    }
    // screws at the corners, and along the top and bottom edges where the plate has room between the instruments
    for (const sx of [X + 3, X + W - 3]) for (const sy of [Y + 3, Y + H - 3]) L.screw(sx, sy, 1.1, sx * 0.21 + sy);
    for (const sx of [320 - 52, 320 + 52]) L.screw(sx, Y + 3, 1.1, sx * 0.37);
    L.screw(320, Y + H - 2.6, 1.1, 2.1);
    // the window the small gauges are printed in: black screen print, a thin bright edge where the metal shows
    L.well(L.roundRect(271, Y + 4.5, 98, 27.5, 2.2), P.FACE, 0.7);
    polish(plate);
    dataPlate(262.2, Y + 33.6, 14.6, 12.4);
    dymo("MAX 80", 371.6, Y + 37.4, -1.6, P.DYMO_RED);
    dymo("AIR 8", 371.2, Y + 42.6, 1.1, P.DYMO_BLACK);
  }

  // forty years of hands: the brushed grain rubbed bright along the plate's edges and corners, most of all at its
  // left end next to the key and along the foot where wrists rest (seeded streaks along the grain)
  function polish(plate: ReturnType<typeof L.roundRect>) {
    if (L.pass() !== "base") return;
    const g = L.ctx();
    const rnd = kit.rng(77);
    g.save();
    g.beginPath();
    plate.trace(g);
    g.clip();
    const zones: [number, number, number, number, number][] = [
      // x, y, half width, half height, strength
      [X + 2, Y + H - 14, 9, 11, 1],
      [X + 36, Y + H - 1.5, 30, 2.2, 0.6],
      [X + W - 36, Y + H - 1.5, 26, 2, 0.45],
      [X + W / 2, Y + 1.2, 60, 1.6, 0.35],
      [X + W - 1.5, Y + H / 2, 2, 20, 0.4],
    ];
    for (const [zx, zy, hw, hh, k] of zones) {
      const sheen = g.createRadialGradient(zx, zy, 0, zx, zy, Math.max(hw, hh));
      sheen.addColorStop(0, css(P.LIGHT, 0.16 * k));
      sheen.addColorStop(1, css(P.LIGHT, 0));
      g.save();
      g.translate(zx, zy);
      g.scale(hw / Math.max(hw, hh), hh / Math.max(hw, hh));
      g.translate(-zx, -zy);
      g.fillStyle = sheen;
      g.fillRect(zx - Math.max(hw, hh), zy - Math.max(hw, hh), Math.max(hw, hh) * 2, Math.max(hw, hh) * 2);
      g.restore();
      g.lineWidth = 0.14;
      for (let i = 0; i < 26 * k; i++) {
        const sx = zx + (rnd() * 2 - 1) * hw;
        const sy = zy + (rnd() * 2 - 1) * hh;
        const len = 1.5 + rnd() * 5;
        g.strokeStyle = css(P.LIGHT, (0.12 + rnd() * 0.16) * k);
        g.beginPath();
        g.moveTo(sx - len / 2, sy);
        g.lineTo(sx + len / 2, sy + (rnd() - 0.5) * 0.15);
        g.stroke();
      }
    }
    // the key's fob has swung against the plate's end for years: a fan of fine arcs scratched into it
    g.lineWidth = 0.1;
    for (let i = 0; i < 14; i++) {
      const r = 15 + rnd() * 9;
      const a0 = -0.5 + rnd() * 0.5;
      g.strokeStyle = css(P.LIGHT, 0.1 + rnd() * 0.14);
      g.beginPath();
      g.arc(X - 20, Y + H - 17.5, r, a0, a0 + 0.12 + rnd() * 0.3);
      g.stroke();
    }
    g.restore();
  }

  // the maker's plate riveted to the aluminium: a thin steel plate, its lines stamped into it (each letter a dent, dark
  // in its top edge and bright in its bottom one), the corners round, two rivets
  function dataPlate(x: number, y: number, w: number, h: number) {
    L.housing(L.roundRect(x, y, w, h, 0.7), { colour: P.DATA_PLATE, rim: 0.5, lipWidth: 0.25, shadow: 0.5 });
    if (L.pass() !== "base") return;
    const g = L.ctx();
    g.save();
    const tarnish = g.createLinearGradient(x, y, x + w, y + h);
    tarnish.addColorStop(0, css(P.LIGHT, 0.08));
    tarnish.addColorStop(0.5, css(P.GRIME, 0.08));
    tarnish.addColorStop(1, css(P.GRIME, 0.28));
    g.fillStyle = tarnish;
    g.beginPath();
    g.roundRect(x, y, w, h, 0.7);
    g.fill();
    g.restore();
    const cx = x + w / 2;
    L.text("TYPE S-1600", cx, y + 2.3, css(P.DATA_INK), 0.22, 1);
    g.save();
    g.lineWidth = 0.12;
    g.strokeStyle = css(P.DATA_INK, 0.5);
    g.beginPath();
    g.moveTo(x + 1, y + 3.7);
    g.lineTo(x + w - 1, y + 3.7);
    g.stroke();
    g.restore();
    const stamp = (s: string, sy: number) => {
      L.text(s, cx + 0.1, sy + 0.16, css(P.LIGHT, 0.45), 0.22, 1);
      L.text(s, cx, sy, css(P.DATA_INK), 0.22, 1);
    };
    stamp("GVW 16000", y + 5.4);
    stamp("NO 48213", y + 7.6);
    stamp("1991", y + 9.8);
    for (const rx of [x + 1.3, x + w - 1.3]) L.disc(rx, y + h - 1.3, 0.55, css(kit.shade(P.DATA_PLATE, 0.7)));
    for (const rx of [x + 1.3, x + w - 1.3]) L.disc(rx - 0.15, y + h - 1.45, 0.25, css(P.LIGHT, 0.4));
  }

  // a strip of embossing tape a driver pressed on years ago, a little crooked: the letters raised and whitened by the
  // embossing, the tape's ends cut square, its film lifting at one corner
  function dymo(s: string, cx: number, cy: number, tilt: number, tape: [number, number, number]) {
    if (L.pass() !== "base") return;
    const g = L.ctx();
    const w = s.length * 1.55 + 2.2;
    const h = 2.9;
    g.save();
    g.translate(cx, cy);
    g.rotate((tilt * Math.PI) / 180);
    g.translate(-cx, -cy);
    g.fillStyle = "rgba(0,0,0,0.45)";
    g.fillRect(cx - w / 2 + 0.2, cy - h / 2 + 0.3, w, h);
    const film = g.createLinearGradient(0, cy - h / 2, 0, cy + h / 2);
    film.addColorStop(0, css(kit.mix(tape, P.LIGHT, 0.2)));
    film.addColorStop(0.4, css(tape));
    film.addColorStop(1, css(kit.shade(tape, 0.7)));
    g.fillStyle = film;
    g.fillRect(cx - w / 2, cy - h / 2, w, h);
    g.fillStyle = css(P.LIGHT, 0.3);
    g.fillRect(cx + w / 2 - 1, cy - h / 2, 1, 0.18);
    g.restore();
    // the letters (text draws in screen space, so the tilt is in its baseline only by the tape's own centre)
    L.text(s, cx + 0.06, cy + 0.12, "rgba(0,0,0,0.35)", 0.3, 1);
    L.text(s, cx, cy, css(P.DYMO_INK, 0.92), 0.3, 1);
  }

  function drawSpeedo(f: Frame) {
    const cx = SPEEDO_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    const top = f.speedTop;
    const col = ink(f.glow);
    L.bezel(cx, cy, r);
    L.scale(cx, cy, r, SWEEP, top, logic.speedStep(top), 4, col, 0.5);
    L.text("km/h", cx, cy - 6, col, 0.42, 2);
    L.lcd(cx - 6.5, cy + 6, 13, 5.6, 3, f.powered ? String(Math.floor(f.kmh + 0.5)) : null, P.LCD_INK, f);
    L.needleAt(cx, cy, SWEEP, Math.min(f.shown.speed, top) / top, r - 2, 3.5, 1.1, f.powered);
    L.hub(cx, cy, 2.4);
  }

  function drawTacho(f: Frame) {
    const cx = TACHO_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    const col = ink(f.glow);
    L.bezel(cx, cy, r);
    L.arc(cx, cy, SWEEP, ECONOMY_FROM, ECONOMY_TO, r - 1.6, ink(f.glow, P.GREEN), 1.8);
    L.text("x100", cx, cy - 6, col, 0.42, 2);
    L.text("RPM", cx, cy + 8.5, col, 0.46, 2);
    L.revs(cx, cy, r, SWEEP, TACHO_TOP, 5, f, col, ink(f.glow, logic.RED), 0.5);
  }

  // the warning lamps: each symbol behind its own square window, framed in dark metal
  function drawLamps(f: Frame) {
    for (const x of LAMP_X) {
      L.rect(x - LAMP_W / 2, LAMP_Y - LAMP_H / 2, LAMP_W, LAMP_H, css(P.CHROME_DARK));
      L.lens(x - LAMP_W / 2 + 0.5, LAMP_Y - LAMP_H / 2 + 0.5, LAMP_W - 1, LAMP_H - 1, 0.5);
    }
    L.telltales(f, LAMPS, LAMP_X, LAMP_Y, "none");
  }

  function draw(f: Frame) {
    drawPlate();
    drawSpeedo(f);
    drawTacho(f);
    L.small(FUEL_CX, SMALL_CY, SMALL_R, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f);
    L.small(VOLT_CX, SMALL_CY, SMALL_R, 55, f.shown.volts, "8", "16", "VOLT", logic.voltShare(logic.VOLTS_LOW), f);
    drawLamps(f);
    L.ignition(f, X - 20, Y + H - 17.5);
    L.radio("cb", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f);
  }

  return { top: BOTTOM - H * FIT.K, draw };
};

export default truck;
