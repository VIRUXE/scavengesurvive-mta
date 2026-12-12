<script lang="ts">
  // A meter slip (docs/ui-style.md "a level"): a strip of the same cream paper with a handwritten label, ten printed
  // boxes shaded in with pencil as far as it is filled, and an optional figure in plain type. The shading's colour is
  // the tone it is given (ok green, warn amber, bad red; ink for a level that is neither fine nor wrong, such as a
  // skill); the slip never decides a tone itself.
  import type { Tone } from "../bridge/protocol";

  let {
    label,
    value,
    tone,
    text = "",
    wide = false,
    fine = false,
    small = false,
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
    class?: string;
    style?: string;
  } = $props();

  // how much of each of the ten boxes is shaded, 0..1
  const cells = $derived.by(() => {
    const v = Math.max(0, Math.min(100, Number(value) || 0)) / 10;
    const whole = fine ? Math.floor(v) : Math.round(v);
    return Array.from({ length: 10 }, (_, i) => (i < whole ? 1 : fine && i === whole ? v - whole : 0));
  });
</script>

<p class="meter {tone} {cls}" class:wide class:small {style}>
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
  .cells i.on, .cells i.part::before { background: repeating-linear-gradient(115deg, var(--ok) 0 2px, var(--ok-lit) 2px 3px); }
  .warn .cells i.on, .warn .cells i.part::before { background: repeating-linear-gradient(115deg, var(--warn) 0 2px, var(--warn-lit) 2px 3px); }
  .bad .cells i.on, .bad .cells i.part::before { background: repeating-linear-gradient(115deg, var(--bad) 0 2px, var(--bad-lit) 2px 3px); }
  .ink .cells i.on, .ink .cells i.part::before { background: repeating-linear-gradient(115deg, var(--ink) 0 2px, var(--ink-soft) 2px 3px); }
  .bad b, .bad > span:first-child { color: var(--bad); }
  /* the box being filled: shaded as far as the value reaches into it */
  .cells i.part { position: relative; }
  .cells i.part::before { content: ""; position: absolute; top: 0; bottom: 0; left: 0; width: calc(var(--part) * 100%); }

  .small { gap: 0.4rem; padding: 0.24rem 0.45rem; font-size: 0.68rem; }
  .small .cells { flex: 0 0 4.6rem; min-width: 0; height: 0.5rem; gap: 1px; }
</style>
