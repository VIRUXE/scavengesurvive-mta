// Colours as the kit's parts take them. A Paint is either a plain CSS colour (part of the object: paint, metal,
// plastic; or anything drawn inside L.live) or an Ink: print lit from behind, which the kit draws dull grey on the
// unlit object, warm and blooming on the lit layer, and blended by the backlight inside L.live. A printed Ink (made by
// printed()) is dark print on a face the backlight shines through, as on an ivory dial: it draws the same in every
// pass, so the lit face glows round it and the print stays dark.
import { P } from "../palette";
import type { Rgb } from "../types";

export type Ink = { ink: Rgb; stay?: boolean };
export type Paint = string | Ink;

export const isInk = (p: Paint): p is Ink => typeof p === "object" && p !== null && "ink" in p;

const clamp = (v: number, lo: number, hi: number) => Math.max(lo, Math.min(hi, v));

/** rgb with alpha 0..255 (the dx tocolor scale, so ports keep their numbers) as CSS. */
export function rgba(rgb: Rgb, a = 255): string {
  return `rgba(${rgb[0] | 0},${rgb[1] | 0},${rgb[2] | 0},${clamp(a, 0, 255) / 255})`;
}

/** rgb with alpha 0..1 as CSS. */
export function css(rgb: Rgb, a = 1): string {
  return `rgba(${rgb[0] | 0},${rgb[1] | 0},${rgb[2] | 0},${clamp(a, 0, 1)})`;
}

/** The colour `from` blended up to `to` by t 0..1. */
export function mix(from: Rgb, to: Rgb, t: number): Rgb {
  const g = clamp(t, 0, 1);
  return [from[0] + (to[0] - from[0]) * g, from[1] + (to[1] - from[1]) * g, from[2] + (to[2] - from[2]) * g];
}

/** rgb scaled by k (darker under 1, brighter over 1). */
export function shade(rgb: Rgb, k: number): Rgb {
  return [clamp(rgb[0] * k, 0, 255), clamp(rgb[1] * k, 0, 255), clamp(rgb[2] * k, 0, 255)];
}

/** Lua's blend(glow, to, from) as CSS. */
export function blend(glow: number, to: Rgb, from: Rgb): string {
  return css(mix(from, to, glow));
}

/** Backlit print (Lua's ink(glow, rgb)): the glow argument is kept so ports read as the Lua, and ignored, since the
 * kit draws print on the unlit object and on the lit layer and lets the backlight fade between them. */
export function ink(glowOrRgb?: number | Rgb, rgb?: Rgb): Ink {
  if (Array.isArray(glowOrRgb)) return { ink: glowOrRgb };
  return { ink: rgb ?? P.LIT_INK };
}

/** Print that is not lit (dark print on an ivory face, a legend painted on a plate): the same colour unlit, lit and
 * inside L.live, drawn over the face's backlight so the light shows round it and never through it. */
export function printed(rgb: Rgb): Ink {
  return { ink: rgb, stay: true };
}

/** The colour an Ink shows now at backlight `glow`: what L.live draws it with. */
export function inkNow(i: Ink, glow: number): string {
  if (i.stay) return css(i.ink);
  return blend(glow, i.ink, P.UNLIT_INK);
}

/** The unlit print of an Ink: grey, with a trace of its colour (a red zone is a dull red-grey). */
export function inkUnlit(i: Ink): Rgb {
  if (i.stay) return i.ink;
  const lit = i.ink;
  const warm = lit[0] > lit[1] * 1.6 ? [18, -6, -6] : lit[1] > lit[0] * 1.4 ? [-4, 10, -2] : [0, 0, 0];
  return [P.UNLIT_INK[0] + warm[0], P.UNLIT_INK[1] + warm[1], P.UNLIT_INK[2] + warm[2]];
}

/** Lua's kit.ease: `current` towards `target` over about `ms`. */
export function ease(current: number, target: number, dt: number, ms: number) {
  return current + (target - current) * Math.min(1, dt / ms);
}
