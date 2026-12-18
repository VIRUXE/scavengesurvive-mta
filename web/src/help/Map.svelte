<script lang="ts">
  import type { Layer } from "./types";
  let { layers, active = $bindable() }: { layers: Layer[]; active: string } = $props();
  const layer = $derived(layers.find(l => l.id === active) ?? layers[0]);
  let frame: HTMLDivElement;
  let scale = $state(1);
  let x = $state(0);
  let y = $state(0);
  let drag: { x: number; y: number } | undefined;

  // Offsets are fractions of the frame so the same place stays in view on resize and layer changes.
  function clamp(value: number) {
    return Math.max(1 - scale, Math.min(0, value));
  }
  function zoom(factor: number, e?: MouseEvent) {
    const box = frame.getBoundingClientRect();
    const u = e ? (e.clientX - box.left) / box.width : .5;
    const v = e ? (e.clientY - box.top) / box.height : .5;
    const previous = scale;
    scale = Math.max(1, Math.min(6, factor * scale));
    x = clamp(u - (u - x) * scale / previous);
    y = clamp(v - (v - y) * scale / previous);
  }
  function start(e: PointerEvent) {
    frame.setPointerCapture(e.pointerId);
    drag = { x: e.clientX - x * frame.clientWidth, y: e.clientY - y * frame.clientHeight };
  }
  function move(e: PointerEvent) {
    if (!drag) return;
    x = clamp((e.clientX - drag.x) / frame.clientWidth);
    y = clamp((e.clientY - drag.y) / frame.clientHeight);
  }
</script>

<figure id="map">
  <!-- svelte-ignore a11y_no_static_element_interactions (the photograph is pannable, buttons also control zoom) -->
  <div class="frame" bind:this={frame}
    onwheel={e => { e.preventDefault(); zoom(e.deltaY > 0 ? 1/1.2 : 1.2, e); }}
    ondblclick={e => zoom(1.5, e)} onpointerdown={start} onpointermove={move} onlostpointercapture={() => drag = undefined}>
    <img src={"maps/" + layer.id + ".png"} alt={layer.title} draggable="false"
      style:transform={"translate(" + x * 100 + "%," + y * 100 + "%) scale(" + scale + ")"} />
  </div>
  <figcaption>
    <div class="zoom">
      <button disabled={scale === 1} onclick={() => zoom(1/1.4)}>−</button>
      <button onclick={() => zoom(0)}>{Math.round(scale * 100)}%</button>
      <button disabled={scale === 6} onclick={() => zoom(1.4)}>+</button>
    </div>
    {#each layers as l}
      <button aria-pressed={layer === l} onclick={() => active = l.id}>{l.title}</button>
    {/each}
    <p>{layer.caption}</p>
  </figcaption>
</figure>

<style>
  figure { display: flex; gap: 1.35rem; margin: 1rem .4rem; }
  .frame { width: 35rem; height: 35rem; flex: none; overflow: hidden; cursor: grab; box-shadow: var(--shadow-card); touch-action: none; }
  .frame:active { cursor: grabbing; }
  img { width: 100%; transform-origin: top left; }
  figcaption { font-size: 1.1rem; }
  button { background: var(--paper); margin: .2rem; box-shadow: var(--shadow-paper); }
  button[aria-pressed=true] { color: var(--chalk); background: var(--ink); }
  .zoom { display: flex; margin-bottom: .7rem; }
  .zoom button { flex: 1; font-weight: 700; }
</style>
