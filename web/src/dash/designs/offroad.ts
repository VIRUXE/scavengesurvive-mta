// The 4x4's dashboard (hud/client/dashboards/offroad.lua): a squared-off cluster moulded in hard black plastic with a
// sand-coloured lip, bolted in at its corners, every dial behind a black knurled bezel. The speedometer on the left and
// the tachometer on the right, and between them two inclinometers: the vehicle seen from behind leaning with its roll,
// and seen from the side tipping with its pitch, each a painted card swinging on its pendulum against a scale of +-45
// degrees, the angle in digits under it. Fuel and volts are LCD bars under them, over the row of tell-tales.
import type { DesignFactory, Frame } from "../kit";
import type { LampKey } from "../types";

type Pt = readonly [number, number];

const offroad: DesignFactory = (kit) => {
  const { logic, P, ink, css, mix, shade } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 206;
  const Y = 418;
  const W = 228;
  const H = 56;
  // the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
  const FIT = kit.radioFit(X - 20, X + W + 1, K);
  const L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, { ring: "black", face: "black", material: "plastic" });
  const DIAL_R = 21;
  const DIAL_CY = Y + 30;
  const SWEEP = 120;
  const SPEEDO_CX = X + 26;
  const TACHO_CX = X + W - 26;
  const INC_R = 12;
  const INC_CY = Y + 17.5;
  const ROLL_CX = 301;
  const PITCH_CX = 339;
  const INC_LIMIT = 45;
  const BAR_Y = Y + 33.5;
  const BAR_W = 30;
  const BAR_H = 3.6;
  const BAR_SEGS = 15;
  const FUEL_X = 286;
  const VOLT_X = 324;
  const TELL_Y = Y + 48.5;
  const TELL_X = [285, 299, 313, 327, 341, 355];
  const TELLTALES: LampKey[] = ["bat", "chk", "fuel", "lgt", "dor", "hbk"];
  // outlines about the instrument's centre, x to the right and y down
  const REAR: Pt[] = [[-5, 2], [-5, -1], [-3, -4], [3, -4], [5, -1], [5, 2], [-5, 2]];
  const REAR_WHEELS: Pt[] = [[-4.4, 3.2], [4.4, 3.2]];
  const REAR_GLASS: Pt[] = [[-3.6, -1], [-2.4, -3.1], [2.4, -3.1], [3.6, -1]];
  const SIDE: Pt[] = [[-6.5, 2], [-6.5, -3.6], [0.5, -3.6], [2.6, -1], [6.5, -1], [6.5, 2], [-6.5, 2]];
  const SIDE_WHEELS: Pt[] = [[-4, 2.6], [4, 2.6]];
  const SIDE_GLASS: Pt[] = [[-1.2, -2.8], [0.2, -2.8], [1.7, -1], [-1.2, -1]];

  // the cluster: one moulding of hard black plastic, the sand lip along its top, a hex bolt in each corner
  function drawHousing() {
    L.housing(L.roundRect(X - 1, Y - 1, W + 2, H + 2, [3, 3, 6, 6]), { material: "plastic", rim: 1.3 });
    // the lip: a sand-painted rubbing strip clipped over the moulding's top edge
    L.housing(L.roundRect(X + 4, Y - 1.4, W - 8, 2.4, 1.2), { colour: P.SAND, rim: 0.5, shadow: 0.7, lipWidth: 0.4 });
    for (const bx of [X + 3, X + W - 3]) for (const by of [Y + 3.2, Y + H - 3.2]) L.screw(bx, by, 1.25, bx * 0.13 + by);
  }

  function drawSpeedo(f: Frame) {
    const cx = SPEEDO_CX;
    const cy = DIAL_CY;
    const r = DIAL_R;
    const top = f.speedTop;
    const col = ink(f.glow);
    L.bezel(cx, cy, r);
    L.scale(cx, cy, r, SWEEP, top, logic.speedStep(top), 2, col, 0.5);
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
    L.text("x1000", cx, cy - 6, col, 0.42, 2);
    L.text("RPM", cx, cy + 8.5, col, 0.46, 2);
    L.revs(cx, cy, r, SWEEP, logic.MAX_RPM / 1000, 1, f, col, ink(f.glow, logic.RED), 0.6);
  }

  // an inclinometer: a card painted with the vehicle, `outline` and its wheels, swinging `angle` degrees clockwise on
  // its pendulum under a scale of +-45 degrees, a pointer at the rim, the angle in digits. It is a pendulum, so it
  // reads with the key out (the card is painted, lit by the lamp as much as by the backlight); only the digits need
  // the panel's power.
  function drawTilt(f: Frame, cx: number, angle: number, outline: Pt[], wheels: Pt[], glass: Pt[]) {
    const cy = INC_CY;
    const r = INC_R;
    const col = ink(f.glow);
    L.bezel(cx, cy, r);
    for (let d = -INC_LIMIT; d <= INC_LIMIT; d += 15) {
      const [ax, ay] = L.at(cx, cy, d, r - 0.8);
      const [bx, by] = L.at(cx, cy, d, r - (d % 45 === 0 ? 3 : 2));
      L.stroke(ax, ay, bx, by, d === 0 ? ink(f.glow, P.GREEN) : col, 0.6);
    }
    // the ground line the card swings over, printed on the face
    L.stroke(cx - r + 3.2, cy + 4.6, cx + r - 3.2, cy + 4.6, ink(f.glow, P.UNLIT_INK), 0.3);
    const digits = String(Math.min(99, Math.floor(Math.abs(angle) + 0.5)));
    L.lcd(cx - 3.4, cy + 6.1, 6.8, 3.6, 2, f.powered ? digits : null, P.LCD_INK, f);
    L.live(() => {
      const shown = Math.max(-INC_LIMIT, Math.min(INC_LIMIT, angle));
      const a = (shown * Math.PI) / 180;
      const cosA = Math.cos(a);
      const sinA = Math.sin(a);
      const oy = cy - 0.5;
      const g = L.ctx();
      const trace = (pts: Pt[], dx = 0, dy = 0) => {
        g.beginPath();
        pts.forEach((p, i) => {
          const x = cx + p[0] * cosA - p[1] * sinA + dx;
          const y = oy + p[0] * sinA + p[1] * cosA + dy;
          if (i === 0) g.moveTo(x, y);
          else g.lineTo(x, y);
        });
        g.closePath();
      };
      const wheel = (p: Pt, rr: number, dx = 0, dy = 0) => {
        g.moveTo(cx + p[0] * cosA - p[1] * sinA + dx + rr, oy + p[0] * sinA + p[1] * cosA + dy);
        g.arc(cx + p[0] * cosA - p[1] * sinA + dx, oy + p[0] * sinA + p[1] * cosA + dy, rr, 0, Math.PI * 2);
      };
      // the card's shadow on the face, then the card: sand paint, its glass dark, the tyres black
      const lit = Math.max(0.45, f.glow);
      g.fillStyle = css(P.SHADOW, 0.5);
      trace(outline, 0.3, 0.55);
      g.fill();
      g.beginPath();
      for (const w of wheels) wheel(w, 1.6, 0.3, 0.55);
      g.fill();
      g.fillStyle = css(mix(shade(P.SAND, 0.42), P.SAND, lit));
      trace(outline);
      g.fill();
      g.lineWidth = 0.25;
      g.strokeStyle = css(shade(P.SAND, 0.35));
      g.stroke();
      g.fillStyle = css(P.FACE, 0.85);
      trace(glass);
      g.fill();
      g.beginPath();
      for (const w of wheels) wheel(w, 1.6);
      g.fillStyle = css(P.KNURL);
      g.fill();
      g.lineWidth = 0.35;
      g.strokeStyle = css(mix(shade(P.SAND, 0.42), P.SAND, lit));
      g.stroke();
      L.hand(cx, cy, shown, r - 1, -(r - 3.6), 1, css(f.powered ? P.NEEDLE_LIT : P.NEEDLE_DARK));
    });
  }

  // a bar gauge: an LCD bar graph filling a window left to right, red while the level is under `redTo`
  function drawBar(f: Frame, x: number, share: number, redTo: number, lowLabel: string, highLabel: string, name: string) {
    const col = ink(f.glow);
    const pitch = BAR_W / BAR_SEGS;
    const seg = (i: number, colour: string) => L.rect(x + i * pitch + 0.2, BAR_Y + 0.5, pitch - 0.45, BAR_H - 1, colour);
    L.rect(x - 0.6, BAR_Y - 0.6, BAR_W + 1.2, BAR_H + 1.2, css(P.CHROME_DARK));
    L.lens(x, BAR_Y, BAR_W, BAR_H, 0.3);
    // the ghosts of the segments in the glass
    for (let i = 0; i < BAR_SEGS; i++) seg(i, css(mix(shade(P.LCD_BACK, 0.6), P.LCD_INK, 0.035)));
    L.live(() => {
      if (!f.powered || share <= 0 || f.glow <= 0) return;
      const rgb = share <= redTo ? logic.RED : P.LCD_INK;
      const lit = Math.min(BAR_SEGS, Math.ceil(share * BAR_SEGS - 0.01));
      L.rect(x, BAR_Y, pitch * lit, BAR_H, css(rgb, 0.12 * f.glow));
      for (let i = 0; i < lit; i++) seg(i, css(mix(rgb, [255, 255, 255], 0.15), f.glow));
    });
    L.text(lowLabel, x + 1.6, BAR_Y + BAR_H + 3.6, ink(f.glow, logic.RED), 0.32, 2);
    L.text(name, x + BAR_W / 2, BAR_Y + BAR_H + 3.6, col, 0.3, 2);
    L.text(highLabel, x + BAR_W - 1.6, BAR_Y + BAR_H + 3.6, col, 0.32, 2);
  }

  function draw(f: Frame) {
    const s = f.s;
    drawHousing();
    drawSpeedo(f);
    drawTacho(f);
    drawTilt(f, ROLL_CX, s.roll, REAR, REAR_WHEELS, REAR_GLASS);
    drawTilt(f, PITCH_CX, -s.pitch, SIDE, SIDE_WHEELS, SIDE_GLASS); // the bonnet is on the right: it rises anticlockwise
    drawBar(f, FUEL_X, f.shown.fuel, logic.FUEL_LOW, "E", "F", "FUEL");
    drawBar(f, VOLT_X, f.shown.volts, logic.voltShare(logic.VOLTS_LOW), "8", "16", "VOLT");
    L.telltales(f, TELLTALES, TELL_X, TELL_Y);
    L.ignition(f, X - 20, Y + H - 17.5);
    L.radio("cb", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f);
  }

  return { top: BOTTOM - H * FIT.K, draw };
};

export default offroad;
