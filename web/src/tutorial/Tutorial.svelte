<script lang="ts">
  import { onMount } from "svelte";
  import { HeldRender } from "../design/held";
  import { settle } from "../design/motion";
  import Key from "../design/Key.svelte";
  import KeyText from "../design/KeyText.svelte";
  import PaperTag from "../design/PaperTag.svelte";
  import TitleSlip from "../design/TitleSlip.svelte";
  import type { TutorialView } from "./types";

  let { view }: { view: TutorialView } = $props();
  let canvas: HTMLCanvasElement;
  let renderer = $state.raw<HeldRender>();
  let shown = $state("");
  const tool = $derived(view.tool ?? "");
  const done = $derived(view.stage === 7);
  onMount(() => {
    try { renderer = new HeldRender(canvas); } catch { /* The name still identifies the tool. */ }
    return () => renderer?.dispose();
  });
  $effect(() => {
    const px = 16 * view.unit;
    renderer?.resize(Math.round(8 * px), Math.round(5 * px));
  });
  $effect(() => {
    const requested = tool;
    if (!renderer || !requested) return;
    let current = true;
    renderer.show(requested).then((ok) => {
      if (current) shown = ok ? requested : "";
    });
    return () => { current = false; };
  });
</script>

<main>
  <header>
    <TitleSlip>{view.title}</TitleSlip>
    {#if !view.tip}<span class="count">{Math.min(view.stage, 6)} / 6</span>{/if}
  </header>
  <article aria-live="polite">
    {#key view.tip ? "tip" + view.tipIndex : view.hint + tool}
      <div class="instruction" in:settle>
        {#if view.tip}
          <!-- the intro: one tip at a time, the player steps through them -->
          <div class="press">
            <span><Key name={view.tipKey ?? "F2"} /></span>
            {view.tipNext}
          </div>
          <div class="copy">
            <h1>{view.tipsLabel} {view.tipIndex}/{view.tipCount}</h1>
            <p><KeyText text={view.tip} /></p>
          </div>
        {:else}
        {#if view.key}
          <div class="press">
            <span><Key name={view.key} /></span>
            {view.verb}
          </div>
        {/if}
        <div class="copy">
          <h1><KeyText text={view.action} /></h1>
          <p><KeyText text={view.detail} /></p>
        </div>
        {/if}
      </div>
    {/key}
  </article>
  <div class="lower" class:off={!!view.tip}>
      <ol>
        {#each view.steps as label, i}
          <li class:past={i < view.stage - 1} class:now={i === view.stage - 1}>
            <i></i>
            <span>{label}</span>
            {#if view.progress != null && i === view.stage - 1}
              <b>{view.progress}{view.stage === 3 ? "/2" : "%"}</b>
            {/if}
          </li>
        {/each}
      </ol>
    <figure hidden={!tool}>
      <canvas bind:this={canvas} class:visible={shown === tool}></canvas>
      <figcaption>{view.toolName}</figcaption>
    </figure>
  </div>
  <footer>
    {#if !view.tip}<PaperTag key={view.tipKey ?? "F2"} text={view.tipsLabel} />{/if}
    {#if done}<TitleSlip tag="p">{view.good}</TitleSlip>{/if}
  </footer>
</main>

<style>
  main {
    position: absolute; left: 1.45rem; bottom: 1.55rem; width: 26rem;
    background: linear-gradient(var(--tint-tarp), var(--tint-tarp)), url(../assets/tarp.webp) center/14rem;
    box-shadow: var(--shadow-scrap); padding: 1.6rem 0.8rem 1.45rem;
    border-radius: var(--corner); transform: rotate(-0.55deg);
  }
  main::before {
    content: ""; position: absolute; inset: 0.32rem; border: 0.075rem dashed var(--paper);
    opacity: 0.45; pointer-events: none;
  }
  header, footer { position: absolute; left: 1rem; right: 1rem; display: flex; align-items: center; justify-content: space-between; }
  header { top: -0.92rem; z-index: 1; }
  header :global(h2) { font-size: 1.25rem; transform: rotate(-1.6deg); }
  .count { font: 700 1rem/1.2 var(--plain); background: var(--paper); padding: 0.32rem 0.72rem; transform: rotate(2deg); box-shadow: var(--shadow-paper); }
  article, ol { margin: 0; background: var(--paper); box-shadow: var(--shadow-paper); }
  article { transform: rotate(0.7deg); padding: 0.85rem 1rem; }
  .instruction { display: flex; align-items: center; gap: 0.85rem; min-height: 5.1rem; }
  .copy { flex: 1; min-width: 0; overflow-wrap: anywhere; }
  .press { text-align: center; font: 700 0.96rem/1.25 var(--plain); min-width: 4.35rem; }
  .press span { display: block; font-size: 2rem; line-height: 1.9; margin-bottom: 0.32rem; }
  .press :global(.long), .press :global(.mouse) { font-size: 1.35rem; }
  h1 { margin: 0 0 0.3rem; font: 700 1.25rem/1.3 var(--hand); }
  p { margin: 0; font: 500 1.06rem/1.37 var(--plain); }
  .lower { display: flex; align-items: center; gap: 0.6rem; margin-top: 0.6rem; }
  ol { flex: 1; list-style: none; padding: 0.4rem 0.7rem; transform: rotate(-0.7deg); }
  li { display: flex; align-items: center; gap: 0.55rem; min-height: 1.65rem; color: var(--ink-soft); font: 600 0.87rem/1.3 var(--hand); border-bottom: 1px solid var(--rule); }
  li:last-child { border: 0; }
  li i { position: relative; width: 0.87rem; flex: none; height: 0.87rem; border: 0.1rem solid var(--print-line); }
  .past span { text-decoration: line-through; }
  .past i::after { content: ""; position: absolute; width: 0.36rem; height: 0.85rem; left: 0.22rem; bottom: 0.09rem; border: solid var(--ink); border-width: 0 0.16rem 0.16rem 0; transform: rotate(39deg); }
  .now { color: var(--ink); font-weight: 700; }
  .now i { background: var(--ink); border-radius: 50%; outline: 0.09rem solid var(--ink); outline-offset: 0.1rem; transform: scale(0.75); }
  b { margin-left: auto; font: 700 0.88rem/1 var(--plain); }
  figure { margin: 0; width: 8rem; text-align: center; }
  canvas { display: none; width: 8rem; height: 5rem; }
  .visible { display: block; }
  figcaption { display: inline-block; background: var(--paper); font: 600 0.9rem/1.3 var(--hand); padding: 0.22rem 0.5rem; box-shadow: var(--shadow-paper); transform: rotate(2deg); }
  footer { bottom: -0.96rem; transform: rotate(1.25deg); }
  .off { display: none; }
</style>
