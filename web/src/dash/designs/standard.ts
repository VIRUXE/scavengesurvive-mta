// The car's and the truck's dashboard (hud/client/dashboards/standard.lua): an analog cluster in a binnacle of grained
// black vinyl. A speedometer (with an LCD under the pivot) on the left, a tachometer on the right, both behind chrome
// bezels on black faces; a fuel gauge and a voltmeter in a recessed window between them over the row of tell-tales;
// the ignition barrel on its boss outside the hood's left end, the cassette deck right of it. It spans y 404..474.
import type { DesignFactory, Frame } from "../kit";
import type { LampKey } from "../types";

const standard: DesignFactory = (kit) => {
  const { logic, P, ink } = kit;

  // design units: the cluster is laid out at 212 x 48 and drawn K times that, a little clear of the screen's edge
  const K = 1.45;
  const BOTTOM = 474;
  const X = 214;
  const Y = 430;
  const W = 212;
  const H = 48;
  // the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
  const FIT = kit.radioFit(X - 20, X + W + 1, K);
  const L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, { ring: "chrome", face: "black", material: "vinyl" });
  const DIAL_R = 21;
  const DIAL_CY = Y + 25;
  const SPEEDO_CX = X + 38;
  const TACHO_CX = X + W - 38;
  const DIAL_SWEEP = 120; // degrees either side of straight up
  const SMALL_R = 12;
  const SMALL_CY = Y + 27;
  const SMALL_SWEEP = 55;
  const FUEL_CX = 302;
  const VOLT_CX = 338;
  const TELL_Y = Y + 40;
  const TELL_X = [283, 297, 311, 325, 339, 353];
  const TELLTALES: LampKey[] = ["bat", "chk", "fuel", "lgt", "dor", "hbk"]; // the tell-tale row, left to right

  // the binnacle: a stadium-shaped hood of grained vinyl, the dials set into it and a recessed window between them
  function drawHood() {
    L.housing(L.stadium(X - 1, Y - 1, W + 2, H + 2), { material: "vinyl", rim: 1.5 });
    L.well(L.roundRect(277.5, Y + 6.5, 85, H - 7.6, [7, 7, 2, 2]), P.FACE);
  }

  // the speedometer: 0 .. speedTop km/h over 240 degrees, numbered every major step, with an LCD under the pivot
  function drawSpeedo(f: Frame) {
    const cx = SPEEDO_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    const top = f.speedTop;
    L.bezel(cx, cy, r);
    const major = logic.speedStep(top);
    const col = ink(f.glow);
    const steps = top / (major / 4);
    for (let i = 0; i <= steps; i++) {
      const frac = i / steps;
      if (i % 4 === 0) {
        L.tick(cx, cy, DIAL_SWEEP, frac, r - 0.8, r - 4, col, 0.8);
        const [lx, ly] = L.polar(cx, cy, DIAL_SWEEP, frac, r - 7.6);
        L.text(String(Math.floor(frac * top + 0.5)), lx, ly, col, 0.5);
      } else if (i % 2 === 0) L.tick(cx, cy, DIAL_SWEEP, frac, r - 0.8, r - 2.8, col, 0.5);
      else L.tick(cx, cy, DIAL_SWEEP, frac, r - 0.8, r - 2, col, 0.4);
    }
    L.text("km/h", cx, cy - 6, col, 0.42, 2);
    // the LCD: the speed in digits, dark with the panel off
    L.lcd(cx - 6.5, cy + 6, 13, 5.6, 3, f.powered ? String(Math.floor(f.kmh + 0.5)) : null, P.LCD_INK, f);
    L.needleAt(cx, cy, DIAL_SWEEP, Math.min(f.shown.speed, top) / top, r - 2, 3.5, 1.1, f.powered);
    L.hub(cx, cy, 2.4);
  }

  // the tachometer: 0 .. MAX_RPM, a number every thousand, the red zone from the redline
  function drawTacho(f: Frame) {
    const cx = TACHO_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    L.bezel(cx, cy, r);
    const col = ink(f.glow);
    const red = ink(f.glow, logic.RED);
    L.arc(cx, cy, DIAL_SWEEP, logic.REDLINE, 1, r - 1.6, red, 1.8);
    const thousands = logic.MAX_RPM / 1000;
    for (let i = 0; i <= thousands * 4; i++) {
      const frac = i / (thousands * 4);
      const tc = frac >= logic.REDLINE ? red : col;
      if (i % 4 === 0) {
        L.tick(cx, cy, DIAL_SWEEP, frac, r - 0.8, r - 4, tc, 0.8);
        const [lx, ly] = L.polar(cx, cy, DIAL_SWEEP, frac, r - 7.6);
        L.text(String(i / 4), lx, ly, tc, 0.6);
      } else if (i % 2 === 0) L.tick(cx, cy, DIAL_SWEEP, frac, r - 0.8, r - 2.8, tc, 0.5);
    }
    L.text("x1000", cx, cy - 6, col, 0.42, 2);
    L.text("RPM", cx, cy + 8.5, col, 0.46, 2);
    L.needleAt(cx, cy, DIAL_SWEEP, f.rpmShare, r - 2, 3.5, 1.1, f.powered);
    L.hub(cx, cy, 2.4);
  }

  function draw(f: Frame) {
    drawHood();
    drawSpeedo(f);
    drawTacho(f);
    L.small(FUEL_CX, SMALL_CY, SMALL_R, SMALL_SWEEP, f.shown.fuel, "E", "F", "FUEL", 0.125, f);
    const low = logic.voltShare(logic.VOLTS_LOW);
    L.small(VOLT_CX, SMALL_CY, SMALL_R, SMALL_SWEEP, f.shown.volts, "8", "16", "VOLT", low, f);
    L.telltales(f, TELLTALES, TELL_X, TELL_Y);
    L.ignition(f, X - 20, Y + H - 17.5);
    L.radio("standard", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f);
  }

  return { top: BOTTOM - H * FIT.K, draw };
};

export default standard;
