// The boat's dashboard (hud/client/dashboards/boat.lua): a helm console moulded in white gelcoat, weathered by salt and
// sun. Two marine gauges set straight into the fibreglass behind chrome bezels, ivory faces with dark print: the log
// reading knots on the left, the tachometer on the right. Between them a black acrylic plate screwed to the console
// carries the compass strip over the fuel gauge; under it the three tell-tales (check engine, fuel, navigation lights)
// sit behind their lens in the gelcoat. The ignition and the marine VHF are set into the console too. The faces lie
// grey in the shade with the panel dark and the lamp behind them warms them when it is lit.
import type { DesignFactory, Frame } from "../kit";
import type { LampKey } from "../types";

const boat: DesignFactory = (kit) => {
  const { logic, P, printed } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 214;
  const Y = 430;
  const W = 212;
  const H = 48;
  // the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
  const FIT = kit.radioFit(X - 20, X + W + 1, K);
  const L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, { ring: "chrome", face: "ivory", material: "gelcoat" });
  const DIAL_R = 21;
  const DIAL_CY = Y + 24.5;
  const LOG_CX = X + 27;
  const TACHO_CX = X + W - 27;
  const FUEL_CY = Y + 26;
  const FUEL_R = 11;
  const TELL_Y = Y + 40.5;
  const TELL_X = [303.5, 320, 336.5];
  const TELLTALES: LampKey[] = ["chk", "fuel", "lgt"];
  const PRINT = printed(P.DIAL_PRINT);
  const PRINT_RED = printed(P.DIAL_RED);
  // the acrylic plate behind the compass strip and the fuel gauge
  const PLATE_X = 274;
  const PLATE_Y = Y + 1;
  const PLATE_W = 92;
  const PLATE_H = 31.6;

  // the console: one moulding of gelcoat, its corners rounded as fibreglass is laid, and the plate screwed to it
  function drawConsole() {
    L.housing(L.roundRect(X - 1, Y - 1, W + 2, H + 2, 5), { material: "gelcoat", tint: 0.2, rim: 1.6, tile: 80 });
    L.housing(L.roundRect(PLATE_X, PLATE_Y, PLATE_W, PLATE_H, 1.8), { material: "plastic", tint: 0.35, rim: 0.7, lipWidth: 0.5, shadow: 0.55 });
    for (const sx of [PLATE_X + 2.4, PLATE_X + PLATE_W - 2.4]) for (const sy of [PLATE_Y + 2.4, PLATE_Y + PLATE_H - 2.4]) L.screw(sx, sy, 0.95, sx * 0.3 + sy);
  }

  // a marine gauge: the chrome bezel round the ivory face, lit by the lamp behind it (faceLight)
  function gauge(cx: number, f: Frame) {
    L.bezel(cx, DIAL_CY, DIAL_R, undefined, undefined, false);
    L.faceLight(L.circle(cx, DIAL_CY, DIAL_R - 0.15), f, [], 0.3);
  }

  function drawLog(f: Frame) {
    const cx = LOG_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    const [top, step] = logic.knotScale(f.topKmh);
    gauge(cx, f);
    L.scale(cx, cy, r, 120, top, step, 2, PRINT, 0.5);
    L.text("KNOTS", cx, cy + 8, PRINT, 0.4, 2);
    L.needleAt(cx, cy, 120, Math.min(1, logic.knots(f.shown.speed) / top), r - 2, 3.5, 1.1, f.powered);
    L.hub(cx, cy, 2.4);
  }

  function drawTacho(f: Frame) {
    const cx = TACHO_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    gauge(cx, f);
    L.arc(cx, cy, 120, logic.REDLINE, 1, r - 1.6, PRINT_RED, 1.8);
    const thousands = logic.MAX_RPM / 1000;
    for (let i = 0; i <= thousands * 2; i++) {
      const frac = i / (thousands * 2);
      const tc = frac >= logic.REDLINE ? PRINT_RED : PRINT;
      if (i % 2 === 0) {
        L.tick(cx, cy, 120, frac, r - 0.8, r - 4, tc, 0.8);
        const [lx, ly] = L.polar(cx, cy, 120, frac, r - 7.6);
        L.text(String(i / 2), lx, ly, tc, 0.6);
      } else L.tick(cx, cy, 120, frac, r - 0.8, r - 2.6, tc, 0.5);
    }
    L.text("x1000", cx, cy - 6, PRINT, 0.4, 2);
    L.text("RPM", cx, cy + 8.5, PRINT, 0.44, 2);
    L.needleAt(cx, cy, 120, f.rpmShare, r - 2, 3.5, 1.1, f.powered);
    L.hub(cx, cy, 2.4);
  }

  function draw(f: Frame) {
    drawConsole();
    drawLog(f);
    drawTacho(f);
    L.tape(320, Y + 3.5, 78, 8.5, f.s.heading, f.glow, f.powered);
    L.small(320, FUEL_CY, FUEL_R, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f);
    L.telltales(f, TELLTALES, TELL_X, TELL_Y);
    L.ignition(f, X - 20, Y + H - 17.5);
    L.radio("marine", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f);
  }

  return { top: BOTTOM - H * FIT.K, draw };
};

export default boat;
