// The quad bike's dashboard (hud/client/dashboards/quad.lua): one rugged pod, all LCD. An orange plastic shell in a
// thick black rubber edge, screwed together, its black floor holding one fan-shaped LCD: the revs as an arc of
// segments across the top (the last ones red), the speed in big digits in the middle, the fuel as a row of bars under
// it; and four tell-tales along the bottom behind their lens: check engine, fuel, headlight and the handbrake a quad
// has. No radio.
import type { DesignFactory, Frame, Shape } from "../kit";
import type { LampKey, Rgb } from "../types";

const quad: DesignFactory = (kit) => {
  const { logic, P, css, mix, rgba, shade } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 268;
  const Y = 420;
  const W = 104;
  const H = 54;
  const L = kit.layout(K, BOTTOM, Y + H, 0, { ring: "black", face: "black", material: "plastic" });
  const MID = X + W / 2;
  const ARC_CY = Y + 33;
  const ARC_R = 28;
  const ARC_HALF = 56;
  const ARC_SEGMENTS = 14;
  const ARC_RED = 12; // segments from this one are red
  const LCD_X = MID - 17;
  const LCD_Y = Y + 15;
  const LCD_W = 34;
  const LCD_H = 13;
  const BAR_X = MID - 17;
  const BAR_Y = Y + 33;
  const BAR_W = 34;
  const BAR_H = 3.4;
  const BARS = 8;
  const TELL_Y = Y + 45.5;
  const TELL_X = [MID - 21, MID - 7, MID + 7, MID + 21];
  const TELLTALES: LampKey[] = ["chk", "fuel", "lgt", "hbk"];
  // the LCD's glass: a fan whose top follows the rev arc, its sides straight down to just over the tell-tales
  const FAN_R = 30;
  const FAN_HALF = 62;
  const FAN_BOTTOM = Y + 37.6;
  const GHOST = css(mix(shade(P.LCD_BACK, 0.6), P.LCD_INK, 0.035)); // an LCD legend with no power: barely there

  function fan(grow: number): Shape {
    const rad = (d: number) => ((d - 90) * Math.PI) / 180;
    const r = FAN_R + grow;
    const side = Math.sin((FAN_HALF * Math.PI) / 180) * FAN_R + grow;
    const bottom = FAN_BOTTOM + grow;
    return {
      x: MID - side, y: ARC_CY - r, w: side * 2, h: bottom - (ARC_CY - r),
      trace(c) {
        c.arc(MID, ARC_CY, r, rad(-FAN_HALF), rad(FAN_HALF));
        c.arcTo(MID + side, bottom, MID, bottom, 1.6 + grow);
        c.arcTo(MID - side, bottom, MID - side, ARC_CY, 1.6 + grow);
        c.closePath();
      },
    };
  }

  // the pod: the rubber edge, the orange shell inside it, the black floor sunk in the shell, four screws through it
  function drawPod() {
    L.housing(L.stadium(X - 1.6, Y - 1.6, W + 3.2, H + 3.2), { material: "plastic", tint: 0.3, rim: 1.5, tile: 34 });
    L.housing(L.stadium(X, Y, W, H), { colour: P.QUAD_SHELL, rim: 0.7, lipWidth: 0.4, shadow: 0.6 });
    // years outdoors: the orange sun-bleached, scuffed white along its edges (it is plastic: no primer under it)
    L.worn(L.stadium(X, Y, W, H), { seed: 11, primer: mix(P.QUAD_SHELL, P.FADED, 0.62), metal: null, scuffs: 30, fade: 1.5 });
    L.well(L.stadium(X + 2.2, Y + 2.2, W - 4.4, H - 4.4), "plastic", 1.1);
    const r = H / 2;
    for (const side of [-1, 1]) {
      const cx = MID + side * (W / 2 - r);
      for (const deg of [50, 130]) L.screw(...L.at(cx, Y + r, side * deg, r - 1.1), 0.8, deg * 0.07);
    }
  }

  // the LCD glass over the floor, as the kit's windows are: a dark frame, the back, the edge's shadow inside it
  function drawGlass() {
    if (L.pass() !== "base") return;
    const g = L.ctx();
    g.beginPath();
    fan(0.5).trace(g);
    g.fillStyle = css(P.CHROME_DARK);
    g.fill();
    g.beginPath();
    fan(0).trace(g);
    g.fillStyle = css(shade(P.LCD_BACK, 0.6));
    g.fill();
    L.insetShadow(fan(0), 0.7);
  }

  // a gloss across the upper glass, over the digits
  function drawGloss() {
    L.over(() => {
      const g = L.ctx();
      const shape = fan(-0.3);
      g.save();
      g.beginPath();
      shape.trace(g);
      g.clip();
      const gl = g.createLinearGradient(shape.x, shape.y, shape.x + shape.w * 0.4, shape.y + shape.h);
      gl.addColorStop(0, css(P.LIGHT, 0.12));
      gl.addColorStop(0.45, css(P.LIGHT, 0.03));
      gl.addColorStop(0.46, css(P.LIGHT, 0));
      g.fillStyle = gl;
      g.fillRect(shape.x, shape.y, shape.w, shape.h);
      g.restore();
    });
  }

  function drawRevs(f: Frame) {
    L.lcdArc(MID, ARC_CY, ARC_R, -ARC_HALF, ARC_HALF, ARC_SEGMENTS, (i): Rgb | null => {
      const lit = f.powered ? Math.ceil(f.rpmShare * ARC_SEGMENTS - 0.001) : 0;
      if (i > lit) return null;
      return i >= ARC_RED ? logic.RED : P.LCD_INK;
    }, 2.6, f, null);
  }

  // an LCD legend: its ghost on the glass, lit with the panel
  function legend(s: string, x: number, y: number, rgb: Rgb, ly: number, f: Frame) {
    L.text(s, x, y, GHOST, ly, 2);
    L.live(() => {
      if (f.powered && f.glow > 0) L.text(s, x, y, rgba(rgb, 255 * f.glow), ly, 2);
    });
  }

  function drawSpeed(f: Frame) {
    L.lcdDigits(LCD_X + 1, LCD_Y, 25, LCD_H, 3, f.powered ? String(Math.floor(f.kmh + 0.5)) : null, P.LCD_INK, f);
    legend("km/h", MID + 11.5, LCD_Y + LCD_H - 2.6, P.LCD_INK, 0.3, f);
  }

  // the fuel level: LCD bars filling left to right, the last one blinking on a low tank
  function drawFuel(f: Frame) {
    L.lcdBars(BAR_X, BAR_Y, BAR_W, BAR_H, BARS, (i): Rgb | null => {
      const share = f.shown.fuel;
      const lit = Math.ceil(share * BARS - 0.001);
      const low = share <= logic.FUEL_LOW;
      const on = f.powered && i <= lit && !(low && i === lit && !f.slow);
      return on ? (low ? logic.RED : P.LCD_INK) : null;
    }, f);
    legend("E", BAR_X - 3, BAR_Y + BAR_H / 2, logic.RED, 0.38, f);
    legend("F", BAR_X + BAR_W + 3, BAR_Y + BAR_H / 2, P.LCD_INK, 0.38, f);
  }

  function draw(f: Frame) {
    drawPod();
    drawGlass();
    L.lcdWash(fan(0), P.LCD_INK, f); // the glass faintly lit from behind with the panel on
    drawRevs(f);
    drawSpeed(f);
    drawFuel(f);
    drawGloss();
    L.telltales(f, TELLTALES, TELL_X, TELL_Y);
    L.ignition(f, X - 20, Y + H - 17.5);
  }

  return { top: BOTTOM - H * K, draw };
};

export default quad;
