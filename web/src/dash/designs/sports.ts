// The sports car's dashboard (hud/client/dashboards/sports.lua): the tachometer is the instrument, big and in the
// middle, reading to 9000 behind a red anodised bezel that stands up out of the binnacle in a cowl of its own, with the
// gear in a window on its face and a shift light that flashes at the top of each gear. The speedometer sits smaller on
// its left, the fuel gauge and voltmeter on its right over the tell-tales in a recessed panel; a low carbon binnacle
// with a red lip, black knurled bezels, yellow needles, and the digital head unit beside it.
import type { DesignFactory, Frame } from "../kit";
import type { LampKey } from "../types";

const sports: DesignFactory = (kit) => {
  const { logic, P, ink } = kit;

  const K = 1.45;
  const BOTTOM = 474;
  const X = 214;
  const Y = 420;
  const W = 212;
  const H = 54;
  // the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
  const FIT = kit.radioFit(X - 20, X + W + 1, K);
  const L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift, { ring: "black", face: "black", material: "carbon" });
  const CY = Y + 27;
  const SPEEDO_CX = X + 30;
  const SPEEDO_R = 18;
  const TACHO_CX = 320;
  const TACHO_R = 25;
  const TACHO_SWEEP = 135;
  const TACHO_TOP = 9;
  const FUEL_CX = 368;
  const VOLT_CX = 398;
  const SMALL_CY = Y + 22;
  const SMALL_R = 11;
  const TELL_Y = Y + 43;
  const TELL_X = [351, 363, 375, 387, 399, 411];
  const TELLTALES: LampKey[] = ["bat", "chk", "fuel", "lgt", "dor", "hbk"];
  const COWL = TACHO_R + 4.4; // the tachometer's cowl stands this far out from its centre, above the binnacle's edge

  function drawHood() {
    L.housing(L.stadium(X - 1, Y - 1, W + 2, H + 2), { material: "carbon", rim: 1.3, lip: P.SPORTS_LIP, lipWidth: 0.55 });
    // the right panel, recessed, following the hood's round end
    L.well(L.roundRect(349.5, Y + 7.5, 63, H - 9.5, [3, 15, 15, 3]), P.FACE, 1.1);
    // the cowl round the tachometer, carbon too, standing up over the hood's top edge
    L.housing(L.circle(TACHO_CX, CY, COWL), { material: "carbon", rim: 1.6, lip: P.SPORTS_LIP, lipWidth: 0.5, shadow: 0.8 });
  }

  function drawSpeedo(f: Frame) {
    const cx = SPEEDO_CX;
    const cy = CY;
    const r = SPEEDO_R;
    const top = f.speedTop;
    const col = ink(f.glow);
    L.bezel(cx, cy, r);
    L.scale(cx, cy, r, 120, top, logic.speedStep(top), 2, col, 0.42);
    L.text("km/h", cx, cy - 5, col, 0.36, 2);
    L.lcd(cx - 5.5, cy + 5, 11, 5, 3, f.powered ? String(Math.floor(f.kmh + 0.5)) : null, P.LCD_INK, f);
    L.needleAt(cx, cy, 120, Math.min(f.shown.speed, top) / top, r - 2, 3, 1, f.powered, P.SPORTS_NEEDLE);
    L.hub(cx, cy, 2);
  }

  // the gear in the window: R in reverse, a dash with the engine off
  function gearText(f: Frame) {
    if (!f.s.engine) return "-";
    return (f.gear || 1) <= 0 ? "R" : String(f.gear);
  }

  function drawTacho(f: Frame) {
    const cx = TACHO_CX;
    const cy = CY;
    const r = TACHO_R;
    const col = ink(f.glow);
    const red = ink(f.glow, logic.RED);
    L.bezel(cx, cy, r, undefined, P.SPORTS_RING);
    L.arc(cx, cy, TACHO_SWEEP, logic.REDLINE, 1, r - 1.8, red, 2.2);
    for (let i = 0; i <= TACHO_TOP * 2; i++) {
      const frac = i / (TACHO_TOP * 2);
      const tc = frac >= logic.REDLINE ? red : col;
      if (i % 2 === 0) {
        L.tick(cx, cy, TACHO_SWEEP, frac, r - 0.8, r - 4.4, tc, 0.9);
        const [lx, ly] = L.polar(cx, cy, TACHO_SWEEP, frac, r - 8);
        L.text(String(i / 2), lx, ly, tc, 0.62);
      } else L.tick(cx, cy, TACHO_SWEEP, frac, r - 0.8, r - 2.8, tc, 0.5);
    }
    // the shift light: dark until the needle nears the red, then flashing
    const shift = f.powered && f.rpmShare >= logic.REDLINE - 0.03 && f.fast;
    L.lamp(cx, cy - 9.5, 2, shift, logic.RED, f.glow);
    L.lcd(cx - 4.5, cy + 6, 9, 8, 1, f.powered ? gearText(f) : null, P.LCD_INK, f);
    L.text("RPM x1000", cx, cy + 17.5, col, 0.36, 2);
    L.needleAt(cx, cy, TACHO_SWEEP, f.rpmShare, r - 2.5, 4, 1.2, f.powered, P.SPORTS_NEEDLE);
    L.hub(cx, cy, 2.8);
  }

  // the cowl's hood: its top stands proud of the dial, thick over the top of the bezel and thinning away down the
  // sides; its top edge catches the lamp, and under its lip it throws a soft shadow over the ring and the top of the
  // face (over everything, the needle and the lit print included, so it is drawn with the glass)
  const HOOD_DROP = 3.4; // how far the hood's lower edge sits below the cowl's outline at the top
  function drawCowlHood() {
    L.over(() => {
      const g = L.ctx();
      const cx = TACHO_CX;
      const inner = COWL - 0.4;
      const tau = Math.PI * 2;
      g.save();
      g.beginPath();
      g.arc(cx, CY, COWL, 0, tau);
      g.clip();
      // the shadow under the lip: the band just below the hood's edge, blurred (cached with the glass)
      g.save();
      g.filter = `blur(${(L.S * 0.9).toFixed(2)}px)`;
      g.beginPath();
      g.arc(cx, CY + HOOD_DROP + 0.2, inner, 0, tau);
      g.arc(cx, CY + HOOD_DROP + 4, inner, 0, tau, true);
      g.fillStyle = "rgba(0,0,0,0.72)";
      g.fill();
      g.restore();
      // the hood itself, carbon like the cowl
      const hood = () => {
        g.beginPath();
        g.arc(cx, CY, COWL, 0, tau);
        g.arc(cx, CY + HOOD_DROP, inner, 0, tau, true);
      };
      hood();
      L.materialFill("carbon", 0.1, 50);
      hood();
      const sheen = g.createLinearGradient(0, CY - COWL, 0, CY - COWL + HOOD_DROP + 0.8);
      sheen.addColorStop(0, kit.css(P.LIGHT, 0.16));
      sheen.addColorStop(1, "rgba(0,0,0,0.25)");
      g.fillStyle = sheen;
      g.fill();
      // its lower edge, the lip rolled under (dark), and the top edge in the lamp's light
      g.lineWidth = 0.35;
      g.strokeStyle = "rgba(0,0,0,0.7)";
      g.beginPath();
      g.arc(cx, CY + HOOD_DROP, inner, -Math.PI / 2 - 1.15, -Math.PI / 2 + 1.15);
      g.stroke();
      g.lineWidth = 0.3;
      g.strokeStyle = kit.css(kit.mix(P.SPORTS_LIP, P.LIGHT, 0.4), 0.55);
      g.beginPath();
      g.arc(cx, CY, COWL - 0.3, -Math.PI / 2 - 1.2, -Math.PI / 2 + 0.6);
      g.stroke();
      g.restore();
    });
  }

  function draw(f: Frame) {
    drawHood();
    drawSpeedo(f);
    drawTacho(f);
    drawCowlHood();
    L.small(FUEL_CX, SMALL_CY, SMALL_R, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f);
    L.small(VOLT_CX, SMALL_CY, SMALL_R, 55, f.shown.volts, "8", "16", "VOLT", logic.voltShare(logic.VOLTS_LOW), f);
    L.telltales(f, TELLTALES, TELL_X, TELL_Y, "each", 5.4);
    L.ignition(f, X - 20, Y + H - 17.5);
    L.radio("sports", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f);
  }

  // the cowl stands above the dx top edge
  return { top: Math.min(BOTTOM - H * FIT.K, BOTTOM - (Y + H - (CY - COWL - 1)) * FIT.K), draw };
};

export default sports;
