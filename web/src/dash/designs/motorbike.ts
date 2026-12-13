// The motorbike's dashboard (hud/client/dashboards/motorbike.lua): two polished chrome pods on a short bracket of black
// plastic, as they sit over a headlamp. The speedometer (with its digital readout) in the big pod, the tachometer in
// the small one, black faces behind chrome bezels; between them on the bracket the fuel level in LCD bars over three
// tell-tales (check engine, fuel, headlight). A bike has no doors to lock and no battery level to read, and no radio.
import type { DesignFactory, Frame } from "../kit";
import type { LampKey, Rgb } from "../types";

const motorbike: DesignFactory = (kit) => {
  const { logic, P, ink } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 250;
  const Y = 428;
  const W = 140;
  const H = 46;
  const L = kit.layout(K, BOTTOM, Y + H, 0, { ring: "chrome", face: "black", material: "plastic" });
  const SPEEDO_CX = X + 25;
  const SPEEDO_CY = Y + 23;
  const SPEEDO_R = 20;
  const TACHO_CX = X + W - 21;
  const TACHO_CY = Y + 25;
  const TACHO_R = 16;
  const MID = 323;
  const BAR_X = MID - 19;
  const BAR_Y = Y + 9;
  const BAR_W = 38;
  const BAR_H = 7;
  const BARS = 8;
  const TELL_Y = Y + 35;
  const TELL_X = [MID - 16, MID, MID + 16];
  const TELLTALES: LampKey[] = ["chk", "fuel", "lgt"];
  // each pod is a chrome cup: its rolled rim stands this far out from the dial's edge, round the bezel's well
  const CUP = 4.8;
  const CUP_LIP = 2.5; // the width of the rim seen from the front

  // the bracket: a moulded plate of black plastic between the pods, the pods standing proud of it
  function drawBracket() {
    L.housing(L.roundRect(SPEEDO_CX, Y + 5, TACHO_CX - SPEEDO_CX, H - 9, 4), { material: "plastic", rim: 1, tile: 46 });
    // a screw each side of the tell-tales, holding the bracket to the fork
    L.screw(MID - 25.5, TELL_Y + 1, 0.9, 0.6);
    L.screw(MID + 25.5, TELL_Y + 1, 0.9, 2.1);
  }

  // a pod: the cup's shadow on the bracket and the world, then its polished rim
  function drawPod(cx: number, cy: number, r: number) {
    L.housing(L.circle(cx, cy, r + CUP), { colour: P.CHROME_DARK, rim: 0.5, lipWidth: 0.3, shadow: 1 });
    L.ring(cx, cy, r + CUP - CUP_LIP, r + CUP, "chrome");
  }

  function drawSpeedo(f: Frame) {
    const cx = SPEEDO_CX;
    const cy = SPEEDO_CY;
    const r = SPEEDO_R;
    const top = f.speedTop;
    const col = ink(f.glow);
    drawPod(cx, cy, r);
    L.bezel(cx, cy, r);
    L.scale(cx, cy, r, 120, top, logic.speedStep(top), 2, col, 0.48);
    L.text("km/h", cx, cy - 5.6, col, 0.4, 2);
    L.lcd(cx - 6, cy + 5.6, 12, 5.4, 3, f.powered ? String(Math.floor(f.kmh + 0.5)) : null, P.LCD_INK, f);
    L.needleAt(cx, cy, 120, Math.min(f.shown.speed, top) / top, r - 2, 3.2, 1, f.powered);
    L.hub(cx, cy, 2.2);
  }

  function drawTacho(f: Frame) {
    const cx = TACHO_CX;
    const cy = TACHO_CY;
    const r = TACHO_R;
    const col = ink(f.glow);
    const red = ink(f.glow, logic.RED);
    drawPod(cx, cy, r);
    L.bezel(cx, cy, r);
    L.arc(cx, cy, 120, logic.REDLINE, 1, r - 1.4, red, 1.5);
    const thousands = logic.MAX_RPM / 1000;
    for (let i = 0; i <= thousands * 2; i++) {
      const frac = i / (thousands * 2);
      const tc = frac >= logic.REDLINE ? red : col;
      if (i % 2 === 0) {
        L.tick(cx, cy, 120, frac, r - 0.8, r - 3.2, tc, 0.7);
        const [lx, ly] = L.polar(cx, cy, 120, frac, r - 5.8);
        L.text(String(i / 2), lx, ly, tc, 0.44);
      } else L.tick(cx, cy, 120, frac, r - 0.8, r - 2.2, tc, 0.4);
    }
    L.text("RPM", cx, cy + 7, col, 0.38, 2);
    L.needleAt(cx, cy, 120, f.rpmShare, r - 2, 2.8, 0.9, f.powered);
    L.hub(cx, cy, 1.9);
  }

  // the fuel level: LCD bars filling left to right, the last one blinking on a low tank
  function drawFuel(f: Frame) {
    const col = ink(f.glow);
    L.lcdWindow(BAR_X - 1, BAR_Y - 1, BAR_W + 2, BAR_H + 2, undefined, undefined, f);
    L.lcdBars(BAR_X, BAR_Y, BAR_W, BAR_H, BARS, (i): Rgb | null => {
      const share = f.shown.fuel;
      const lit = Math.ceil(share * BARS - 0.001);
      const low = share <= logic.FUEL_LOW;
      const on = f.powered && i <= lit && !(low && i === lit && !f.slow);
      return on ? (low ? logic.RED : P.LCD_INK) : null;
    }, f);
    L.text("E", BAR_X - 1, BAR_Y + BAR_H + 5, ink(f.glow, logic.RED), 0.4, 2);
    L.text("FUEL", MID, BAR_Y + BAR_H + 5, col, 0.34, 2);
    L.text("F", BAR_X + BAR_W + 1, BAR_Y + BAR_H + 5, col, 0.4, 2);
  }

  function draw(f: Frame) {
    drawBracket();
    drawFuel(f);
    L.telltales(f, TELLTALES, TELL_X, TELL_Y);
    drawTacho(f);
    drawSpeedo(f);
    L.ignition(f, X - 20, Y + H - 17.5);
  }

  // the speedometer's cup stands above the dx top edge
  return { top: Math.min(BOTTOM - H * K, BOTTOM - (Y + H - (SPEEDO_CY - SPEEDO_R - CUP - 1)) * K), draw };
};

export default motorbike;
