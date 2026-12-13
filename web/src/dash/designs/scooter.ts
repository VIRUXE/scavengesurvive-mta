// The scooter's dashboard (hud/client/dashboards/scooter.lua): one round pod of moulded black plastic with an ivory
// face behind a mint anodised bezel. The speedometer fills it; the fuel level is an arc of LCD segments in a curved
// window round the bottom of the dial, with the low-fuel lamp on the face above it, and a lamp in a round ear either
// side of the pod for check engine and the headlight. No tachometer, no radio. The print is dark ink on the face; the
// lamp behind the face warms the ivory when the panel is lit.
import type { DesignFactory, Frame } from "../kit";
import type { Rgb } from "../types";

const scooter: DesignFactory = (kit) => {
  const { logic, P, printed } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 274;
  const Y = 422;
  const W = 92;
  const H = 54;
  const L = kit.layout(K, BOTTOM, Y + H, 0, { ring: P.SCOOTER_MINT, face: "ivory", material: "plastic" });
  const CX = X + W / 2;
  const CY = Y + 27;
  const R = 22;
  const SWEEP = 120;
  const SIDE_DX = 37;
  const SIDE_Y = Y + 36;
  const SIDE_R = 8;
  const FUEL_SEGMENTS = 6;
  const FUEL_FROM = 228; // clockwise from straight up: empty on the left
  const FUEL_TO = 132;
  const PRINT = printed(P.DIAL_PRINT);
  const PRINT_RED = printed(P.DIAL_RED);
  const FUEL_LENS = 4.8; // the low-fuel lamp's round lens on the face
  const UNLIT_SHADE = 0.32; // how far the ivory face falls into shadow with its lamp off
  // the pod's moulding stands this far out from the dial's edge (dx 4.4: the kit's bezel and its well are wider than
  // the dx ring, so the moulding grows to keep a rim of plastic round them)
  const POD = 5.4;

  // the pod's housing and the two lamp ears on their bar
  function drawPod() {
    L.housing(L.roundRect(CX - SIDE_DX, SIDE_Y - 3, SIDE_DX * 2, 6, 3), { material: "plastic", rim: 0.8, shadow: 0.8 });
    for (const dx of [-SIDE_DX, SIDE_DX]) L.housing(L.circle(CX + dx, SIDE_Y, SIDE_R + 1), { material: "plastic", rim: 1, tile: 40 });
    L.housing(L.circle(CX, CY, R + POD), { material: "plastic", rim: 1.5, tile: 50 });
  }

  // the ivory face and its print; the lamp behind it lights it round the LCD window and the lamp's lens set in it
  function drawSpeedo(f: Frame) {
    const top = f.speedTop;
    L.bezel(CX, CY, R, undefined, undefined, false);
    L.scale(CX, CY, R, SWEEP, top, logic.speedStep(top), 2, PRINT, 0.5);
    L.text("km/h", CX, CY - 7, PRINT, 0.42, 2);
    const holes = [L.band(CX, CY, R - 3.4, FUEL_FROM, FUEL_TO, 2.6, 0.5), L.circle(CX, CY + 8.6, FUEL_LENS + 0.5)];
    L.faceLight(L.circle(CX, CY, R - 0.15), f, holes, UNLIT_SHADE);
  }

  // the fuel level: segments lighting from the left, the last one blinking on a low tank
  function drawFuel(f: Frame) {
    L.lcdArc(CX, CY, R - 3.4, FUEL_FROM, FUEL_TO, FUEL_SEGMENTS, (i): Rgb | null => {
      const share = f.shown.fuel;
      const lit = Math.ceil(share * FUEL_SEGMENTS - 0.001);
      const low = share <= logic.FUEL_LOW;
      const on = f.powered && i <= lit && !(low && i === lit && !f.slow);
      return on ? (low ? logic.RED : P.LCD_INK) : null;
    }, 2.6, f);
    // E and F inside the band's ends, clear of the scale's end ticks and of the band itself
    const [ex, ey] = L.at(CX, CY, FUEL_FROM - 3, R - 7.6);
    L.text("E", ex, ey, PRINT_RED, 0.4, 2);
    const [fx, fy] = L.at(CX, CY, FUEL_TO + 3, R - 7.6);
    L.text("F", fx, fy, PRINT, 0.4, 2);
  }

  function draw(f: Frame) {
    drawPod();
    drawSpeedo(f);
    drawFuel(f);
    L.telltales(f, ["fuel"], [CX], CY + 8.6, "each", FUEL_LENS);
    L.telltales(f, ["chk", "lgt"], [CX - SIDE_DX, CX + SIDE_DX], SIDE_Y, "each", 5.6);
    L.needleAt(CX, CY, SWEEP, Math.min(f.shown.speed, f.speedTop) / f.speedTop, R - 2, 3.5, 1.1, f.powered);
    L.hub(CX, CY, 2.4);
    L.ignition(f, X - 20, Y + H - 17.5);
  }

  // the pod stands a little above the dx top edge
  return { top: Math.min(BOTTOM - H * K, BOTTOM - (Y + H - (CY - R - POD - 1)) * K), draw };
};

export default scooter;
