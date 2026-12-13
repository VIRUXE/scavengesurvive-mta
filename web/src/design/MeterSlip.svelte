<script lang="ts">
  // A meter slip (docs/ui-style.md "a level"): a strip of the same cream paper with a handwritten label, ten printed
  // boxes shaded in with pencil as far as it is filled, and an optional figure in plain type. The shading's colour is
  // the tone it is given (ok green, warn amber, bad red; ink for a level that is neither fine nor wrong, such as a
  // skill); the slip never decides a tone itself.
  import { Tween } from "svelte/motion";
  import type { Tone } from "../bridge/protocol";
  import { easeHud, fillMs } from "./motion";

  let {
    label,
    value,
    tone,
    text = "",
    wide = false,
    fine = false,
    small = false,
    smooth = false,
    class: cls = "",
    style = "",
  }: {
    label: string;
    value: number; // 0..100
    tone: Tone | "ink";
    text?: string; // the figure, in plain type ("38%"); none when empty
    wide?: boolean; // spans the whole row of a two-column grid (the inventory's "unconscious" line)
    fine?: boolean; // the box being filled is shaded in part, as far as the value reaches into it
    small?: boolean; // the HUD's skill slips
    smooth?: boolean; // the boxes are shaded in (and out) over a moment, from empty when the slip arrives; it ends when the level is reached
    class?: string;
    style?: string;
  } = $props();

  // the level shown: the value itself, or (smooth) a tween toward it that starts from empty
  const level = new Tween(0, { easing: easeHud });
  $effect(() => {
    const to = Math.max(0, Math.min(100, Number(value) || 0));
    if (smooth) level.set(to, { duration: fillMs() });
    else level.set(to, { duration: 0 });
  });
  const shown = $derived(smooth ? level.current : Math.max(0, Math.min(100, Number(value) || 0)));

  // how much of each of the ten boxes is shaded, 0..1
  const cells = $derived.by(() => {
    const v = shown / 10;
    const whole = fine ? Math.floor(v) : Math.round(v);
    return Array.from({ length: 10 }, (_, i) => (i < whole ? 1 : fine && i === whole ? v - whole : 0));
  });
</script>

<p class="meter {tone} {cls}" class:wide class:small class:smooth {style}>
  <span>{label}</span>
  <span class="cells">{#each cells as c, i (i)}<i class:on={c >= 1} class:part={c > 0 && c < 1} style={c > 0 && c < 1 ? `--part: ${c.toFixed(2)}` : undefined}></i>{/each}</span>
  {#if text}<b>{text}</b>{/if}
</p>

<style>
  .meter { margin: 0; display: flex; align-items: center; gap: 0.5rem; background: var(--paper); color: var(--ink); padding: 0.38rem 0.6rem; box-shadow: var(--shadow-paper); font: 600 0.8rem/1 var(--hand); white-space: nowrap; }
  .meter.wide { grid-column: 1 / -1; }
  .meter b { font: 600 0.78rem/1 var(--plain); min-width: 2.2rem; text-align: right; }
  .cells { flex: 1; display: flex; gap: 2px; height: 0.8rem; min-width: 4rem; }
  .cells i { flex: 1; box-shadow: inset 0 0 0 1px var(--print-line); }
  /* the stripe colours are registered properties (design/tokens.css), so a smooth slip crosses over between tones */
  .meter { --stripe: var(--ok); --stripe-lit: var(--ok-lit); }
  .meter.warn { --stripe: var(--warn); --stripe-lit: var(--warn-lit); }
  .meter.bad { --stripe: var(--bad); --stripe-lit: var(--bad-lit); }
  .meter.ink { --stripe: var(--ink); --stripe-lit: var(--ink-soft); }
  .cells i.on, .cells i.part::before { background: repeating-linear-gradient(115deg, var(--stripe) 0 2px, var(--stripe-lit) 2px 3px); }
  .smooth { transition: --stripe var(--motion-hud-fill) var(--ease-hud), --stripe-lit var(--motion-hud-fill) var(--ease-hud); }
  .smooth b, .smooth > span:first-child { transition: color var(--motion-hud-fill) var(--ease-hud); }
  .bad b, .bad > span:first-child { color: var(--bad); }
  /* the box being filled: shaded as far as the value reaches into it */
  .cells i.part { position: relative; }
  .cells i.part::before { content: ""; position: absolute; top: 0; bottom: 0; left: 0; width: calc(var(--part) * 100%); }

  .small { gap: 0.4rem; padding: 0.24rem 0.45rem; font-size: 0.68rem; }
  .small .cells { flex: 0 0 4.6rem; min-width: 0; height: 0.5rem; gap: 1px; }
</style>
