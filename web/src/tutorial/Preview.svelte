<script lang="ts">
  // Desktop only. The Lua guide is the source of the actual copy, key bindings and tool names.
  import { onMount } from "svelte";
  import { unitFor } from "../preview/frame";
  import type { TutorialView } from "./types";

  type Example = TutorialView & { tips: string[] };
  const q = new URLSearchParams(location.search);
  let language = $state(q.get("lang") ?? "en");
  let examples = $state<Example[]>([]);
  let index = $state(Number(q.get("i") ?? 3));
  let tip = $state(0);
  let width = $state(window.innerWidth);
  let height = $state(window.innerHeight);
  let ready = $state(false);
  let error = $state("");
  let frame: HTMLIFrameElement;
  const current = $derived(examples[index]);
  const unit = $derived(unitFor(width, height));
  const px = $derived(16 * unit);
  const go = (i: number) => {
    index = (i + examples.length) % examples.length;
    tip = 0;
  };
  function tips() {
    tip = (tip + 1) % (current.tips.length + 1);
  }

  window.__fromPage = (json: string) => {
    const m = JSON.parse(json);
    if (m.t === "ready") ready = true;
    if (m.t === "error") error = m.text;
  };
  $effect(() => {
    const abort = new AbortController();
    fetch("/tutorial-preview?lang=" + encodeURIComponent(language), { signal: abort.signal })
      .then((r) => r.json())
      .then((rows: Example[]) => {
        examples = rows;
        if (!rows[index]) index = 0;
        error = "";
      }).catch((e) => { if (!abort.signal.aborted) error = String(e); });
    return () => abort.abort();
  });
  $effect(() => {
    if (!ready || !current) return;
    const { tips, ...row } = current;
    const data = { ...row, unit, tipKey: "F2", tip: tips[tip - 1], tipIndex: tip, tipCount: tips.length };
    frame.contentWindow?.webui.receive(JSON.stringify([{ t: "open", screen: "tutorial", data }]));
  });
  onMount(() => {
    function key(e: KeyboardEvent) {
      if (!current || e.repeat) return;
      if (e.key === "F2") tips();
      else if (e.key === "ArrowLeft") go(index - 1);
      else if (e.key === "ArrowRight" || e.key.toUpperCase() === current.key) go(index + 1);
      else return;
      e.preventDefault();
    }
    window.addEventListener("keydown", key);
    return () => window.removeEventListener("keydown", key);
  });
</script>

<svelte:window bind:innerWidth={width} bind:innerHeight={height} />
<div class="world"></div>
<iframe bind:this={frame} title="Tutorial" src="tutorial.html?page"
  style:width={Math.floor(29 * px) + "px"} style:height={Math.floor(31 * px) + "px"}
  style:top={Math.floor(0.8 * height - Math.floor(31 * px)) + "px"} style:left={Math.max(0, (width - 2.2 * height) / 2) + "px"}></iframe>
{#if !q.has("bare") && current}
  <aside>
    <strong>Preview</strong>
    {#each ["en", "ptbr", "pt", "ru"] as code}
      <button class:on={language === code} onclick={() => language = code}>{code === "ptbr" ? "PT-BR" : code.toUpperCase()}</button>
    {/each}
    <span></span>
    <button onclick={() => go(index - 1)} aria-label="Previous">←</button>
    <button onclick={() => go(index + 1)} aria-label="Next">→</button>
    <button onclick={tips}>F2 · {current.tipsLabel}</button>
    <small>{index + 1} / {examples.length}</small>
    <div>{#each current.steps as step, i}
      <button class:on={current.stage === i + 1} onclick={() => go(examples.findIndex((v) => v.stage === i + 1))}>{i + 1}. {step}</button>
    {/each}</div>
  </aside>
{/if}
{#if error}<aside>{error}</aside>{/if}

<style>
  .world { position: fixed; inset: 0; background: var(--ink) url(/proto/backdrop.webp) center/cover; }
  iframe { position: fixed; border: 0; background: transparent; pointer-events: none; }
  aside { position: fixed; left: 50%; bottom: 1rem; transform: translateX(-50%); padding: 0.6rem; display: flex; flex-wrap: wrap;
    align-items: center; gap: 0.35rem; max-width: 94vw; width: max-content; font: 600 0.85rem/1.3 var(--plain);
    background: var(--paper); box-shadow: var(--shadow-card); }
  span { flex: 1; }
  small, strong { padding: 0 0.5rem; }
  aside div { display: flex; gap: 0.25rem; flex-wrap: wrap; width: 100%; }
  button { padding: 0.32rem 0.58rem; border: 1px solid var(--rule); background: var(--paper-lit); cursor: pointer; flex-grow: 1; }
  button:hover, .on { background: var(--ink); color: var(--paper-lit); }
</style>
