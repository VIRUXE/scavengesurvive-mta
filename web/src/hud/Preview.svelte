<script lang="ts">
  // The stand-in game around the HUD strip: a world behind, the strip's browser at the right edge (26rem wide, as tall
  // as the screen, as hud/client/main.lua makes it), and what Lua would send: the view every 200 ms (here sent even when
  // it did not change, to check the page then changes and paints nothing), a new area, a skill gained.
  import { onMount } from "svelte";
  import type { Rect } from "../bridge/protocol";
  import { unitFor } from "../preview/frame";
  import { SCENES, luaish, text, view, type Lang, type Scene } from "./mockhud";

  const q = new URLSearchParams(location.search);
  let scene = $state<Scene>((q.get("scene") as Scene) ?? "foot");
  let lang = $state<Lang>((q.get("lang") as Lang) ?? "en");
  let resend = $state(!q.has("still"));
  let raw = $state(true); // send the view as Lua's JSON writer may write it
  let boxes = $state(q.has("boxes"));
  let panel = $state(!q.has("bare"));
  let unit = $state(1);
  let frame: HTMLIFrameElement;
  let ready = false;
  let layout = $state<{ held?: Rect; meters?: Rect; keys?: Rect }>({});
  let stats = $state("");

  function fit() {
    unit = unitFor(window.innerWidth, window.innerHeight);
  }
  fit();

  function deliver(msgs: unknown[]) {
    const w = frame?.contentWindow as (Window & { webui?: { receive: (j: string) => void } }) | null;
    if (ready && w?.webui) w.webui.receive(JSON.stringify(msgs));
  }
  const current = () => (raw ? luaish(view(scene, lang, unit)) : view(scene, lang, unit));
  function update(t: "open" | "update" = "update") {
    deliver([{ t, screen: "hud", data: current() }]);
  }
  function area() {
    deliver([{ t: "event", screen: "hud", name: "area", data: { name: text(lang, "area") } }]);
  }
  function skill() {
    deliver([{ t: "event", screen: "hud", name: "skill", data: { name: text(lang, "skill") } }]);
  }

  // what the page sends (in the game: webuiMessageSent)
  window.__fromPage = (json: string) => {
    const m = JSON.parse(json);
    if (m.t === "ready") {
      ready = true;
      update("open");
    } else if (m.t === "action" && m.action === "layout") layout = m.args;
    else if (m.t === "error") console.error("page:", m.text);
  };

  $effect(() => {
    scene;
    lang;
    raw;
    unit;
    update();
  });

  onMount(() => {
    window.addEventListener("resize", fit);
    const tick = setInterval(() => resend && update(), 200);
    const look = setInterval(() => {
      const s = (frame.contentWindow as Window | null)?.__stats?.();
      if (s) stats = `${s.mutations} changes to the page, ${s.animations} running, ${s.frames} 3D frames`;
    }, 500);
    (window as unknown as { mockHud: object }).mockHud = {
      scene: (s: Scene) => (scene = s),
      lang: (l: Lang) => (lang = l),
      area,
      skill,
      resend: (on: boolean) => (resend = on),
      panel: (on: boolean) => (panel = on),
      boxes: (on: boolean) => (boxes = on),
      stats: () => (frame.contentWindow as Window | null)?.__stats?.(),
      layout: () => layout,
    };
    return () => {
      window.removeEventListener("resize", fit);
      clearInterval(tick);
      clearInterval(look);
    };
  });
</script>

<div class="world"></div>
<iframe bind:this={frame} src="hud.html?page" title="HUD" style="width: {Math.round(26 * 16 * unit)}px"></iframe>

{#if boxes}
  {#each Object.entries(layout) as [name, r] (name)}
    {#if r}
      <i class="box" style="right: {Math.round(26 * 16 * unit) - r[0] - r[2]}px; top: {r[1]}px; width: {r[2]}px; height: {r[3]}px"><span>{name}</span></i>
    {/if}
  {/each}
{/if}

{#if panel}
  <aside>
    <strong>HUD strip (preview only)</strong>
    <div>{#each SCENES as s (s)}<button class:on={scene === s} onclick={() => (scene = s)}>{s}</button>{/each}</div>
    <div>{#each ["en", "pt", "ru"] as const as l (l)}<button class:on={lang === l} onclick={() => (lang = l)}>{l}</button>{/each}</div>
    <div>
      <button onclick={area}>new area</button>
      <button onclick={skill}>skill gained</button>
      <button class:on={resend} onclick={() => (resend = !resend)}>resend every 200 ms</button>
      <button class:on={raw} onclick={() => (raw = !raw)}>Lua JSON</button>
      <button class:on={boxes} onclick={() => (boxes = !boxes)}>layout boxes</button>
    </div>
    <p>unit {unit.toFixed(3)}, strip {Math.round(26 * 16 * unit)} x {window.innerHeight} px</p>
    <p>{stats}</p>
  </aside>
{/if}

<style>
  :global(html, body) { margin: 0; height: 100%; overflow: hidden; background: #000; }
  .world { position: fixed; inset: 0; background: #20241c url(/proto/backdrop.webp) center/cover; }
  iframe { position: fixed; top: 0; right: 0; height: 100vh; border: 0; background: transparent; color-scheme: normal; }
  .box { position: fixed; outline: 1px dashed #0ff; pointer-events: none; }
  .box span { position: absolute; left: -4.5em; top: 0; font: 11px system-ui; color: #0ff; }
  aside { position: fixed; left: 12px; bottom: 12px; width: 360px; background: #111c; color: #ddd; font: 12px/1.4 system-ui; padding: 10px 12px; border-radius: 6px; }
  aside div { display: flex; gap: 4px; margin-top: 6px; flex-wrap: wrap; }
  aside button { border: 1px solid #555; background: #222; color: #ccc; padding: 3px 8px; border-radius: 4px; cursor: pointer; }
  aside button.on { background: #ddd; color: #111; }
  aside p { margin: 6px 0 0; color: #aaa; }
</style>
