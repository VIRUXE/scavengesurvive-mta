<script lang="ts">
  // The stand-in game around the notes band: a world behind, the band's browser at the bottom centre (40rem x 24rem, as
  // ui/client/webnotes.lua makes it), and the events Lua sends. The view is sent again every 200 ms unchanged, to check
  // the page then changes and paints nothing.
  import { onMount } from "svelte";
  import { unitFor } from "../preview/frame";
  import { text, type Lang } from "./mocknotes";

  const q = new URLSearchParams(location.search);
  let lang = $state<Lang>((q.get("lang") as Lang) ?? "en");
  let lift = $state(Number(q.get("lift")) || 0);
  let resend = $state(!q.has("still"));
  let panel = $state(!q.has("bare"));
  let unit = $state(1);
  let frame: HTMLIFrameElement;
  let ready = false;
  let stats = $state("");

  function fit() {
    unit = unitFor(window.innerWidth, window.innerHeight);
  }
  fit();

  function deliver(msgs: unknown[]) {
    const w = frame?.contentWindow as (Window & { webui?: { receive: (j: string) => void } }) | null;
    if (ready && w?.webui) w.webui.receive(JSON.stringify(msgs));
  }
  // as Lua's JSON writer may send it: unit as a string, texts as an empty list
  const update = (t: "open" | "update" = "update") => deliver([{ t, screen: "notes", data: { unit: String(unit), texts: [], ...(lift ? { lift } : {}) } }]);
  const ev = (name: string, data: object) => deliver([{ t: "event", screen: "notes", name, data }]);
  const say = (key: string, ms = 3000, bad = false) => ev("text", { text: text(lang, key), ms: String(ms), ...(bad ? { tone: "bad" } : {}) });
  const tip = (ms = 0) => ev("tip", { text: text(lang, "tip"), footer: text(lang, "footer"), ms });
  const progress = (ms = 4000, label = true) => ev("progress", label ? { label: text(lang, "progress"), ms } : { ms });
  /** Everything at once, the tallest the band gets. */
  function all() {
    tip();
    say("padlock", 0);
    progress(6000);
  }

  window.__fromPage = (json: string) => {
    const m = JSON.parse(json);
    if (m.t === "ready") {
      ready = true;
      update("open");
      if (q.has("all")) all();
    } else if (m.t === "error") console.error("page:", m.text);
  };

  $effect(() => {
    unit;
    lift;
    update();
  });

  onMount(() => {
    window.addEventListener("resize", fit);
    const tick = setInterval(() => resend && update(), 200);
    const look = setInterval(() => {
      const s = (frame.contentWindow as Window | null)?.__stats?.();
      if (s) stats = `${s.mutations} changes to the page, ${s.animations} running`;
    }, 500);
    (window as unknown as { mockNotes: object }).mockNotes = {
      lang: (l: Lang) => (lang = l),
      lift: (n: number) => (lift = n),
      say,
      tip,
      progress,
      all,
      hide: () => (ev("textHidden", []), ev("tipHidden", [])),
      cancel: () => ev("progressCancelled", []),
      panel: (on: boolean) => (panel = on),
      resend: (on: boolean) => (resend = on),
      stats: () => (frame.contentWindow as Window | null)?.__stats?.(),
    };
    return () => {
      window.removeEventListener("resize", fit);
      clearInterval(tick);
      clearInterval(look);
    };
  });
</script>

<div class="world"></div>
<iframe bind:this={frame} class:edge={panel} src="notes.html?page" title="Notes" style="width: {Math.round(40 * 16 * unit)}px; height: {Math.round(24 * 16 * unit)}px"></iframe>

{#if panel}
  <aside>
    <strong>Notes band (preview only)</strong>
    <div>{#each ["en", "pt", "ru"] as const as l (l)}<button class:on={lang === l} onclick={() => (lang = l)}>{l}</button>{/each}</div>
    <div>
      <button onclick={() => say("equipped", 2000)}>action text</button>
      <button onclick={() => say("refused", 3000, true)}>refusal</button>
      <button onclick={() => say("lugnuts", 0)}>two lines, stays</button>
      <button onclick={() => say("padlock", 0)}>three lines, stays</button>
      <button onclick={() => ev("textHidden", [])}>hide text</button>
    </div>
    <div>
      <button onclick={() => tip(0)}>tip</button>
      <button onclick={() => ev("tipHidden", [])}>hide tip</button>
      <button onclick={() => progress(4000)}>progress 4 s</button>
      <button onclick={() => progress(2500, false)}>no label</button>
      <button onclick={() => ev("progressCancelled", [])}>cancel</button>
      <button onclick={all}>all</button>
    </div>
    <div>
      {#each [0, 3, 6] as l (l)}<button class:on={lift === l} onclick={() => (lift = l)}>lift {l}</button>{/each}
      <button class:on={resend} onclick={() => (resend = !resend)}>resend every 200 ms</button>
    </div>
    <p>unit {unit.toFixed(3)}, band {Math.round(40 * 16 * unit)} x {Math.round(24 * 16 * unit)} px</p>
    <p>{stats}</p>
  </aside>
{/if}

<style>
  :global(html, body) { margin: 0; height: 100%; overflow: hidden; background: #000; }
  .world { position: fixed; inset: 0; background: #20241c url(/proto/backdrop.webp) center/cover; }
  iframe { position: fixed; bottom: 0; left: 50%; transform: translateX(-50%); border: 0; background: transparent; }
  iframe.edge { outline: 1px dashed rgba(0, 255, 255, 0.25); }
  aside { position: fixed; left: 12px; top: 12px; width: 360px; background: #111c; color: #ddd; font: 12px/1.4 system-ui; padding: 10px 12px; border-radius: 6px; }
  aside div { display: flex; gap: 4px; margin-top: 6px; flex-wrap: wrap; }
  aside button { border: 1px solid #555; background: #222; color: #ccc; padding: 3px 8px; border-radius: 4px; cursor: pointer; }
  aside button.on { background: #ddd; color: #111; }
  aside p { margin: 6px 0 0; color: #aaa; }
</style>
