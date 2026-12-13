<script lang="ts">
  import { onMount } from "svelte";
  import { inGame, listen, send, start } from "./bridge/host";
  import type { InventoryView } from "./bridge/protocol";
  import Inventory from "./inventory/Inventory.svelte";
  import { Scene } from "./inventory/scene";

  let inventory = $state.raw<InventoryView | null>(null);
  // The browser lives for the whole session. Reuse its WebGL context across inventory mounts.
  let canvas: HTMLCanvasElement;
  let scene = $state.raw<Scene>();
  let unit = $state(1);
  let screen: Inventory | undefined = $state();
  // Closed by the player here (Escape, a click on the empty bench): the game fades the drawn page out and says "close"
  // only when it is no longer drawn, so until then the page keeps its last picture still (docs/web-ui.md, "Opening and
  // closing"). LEAVE_LIMIT_MS: a game that never answers.
  const LEAVE_LIMIT_MS = 1000;
  let leaving = false;
  let leaveTimer = 0;

  // Lua's JSON writer cannot tell an empty list from an empty table and leaves out what is nil, so nothing the game
  // sends is taken on trust: every list is made a list and every number a number before the screen sees it.
  const list = <T,>(v: unknown): T[] => (Array.isArray(v) ? (v as T[]) : []);
  // The hand and the worn places still carry the old tiles' capital captions ("HAND", "MÃO"): the style has no
  // all-caps labels (docs/ui-style.md), so a title written wholly in capitals is put in sentence case.
  const SCROLL_KEYS = new Set([" ", "ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight", "PageUp", "PageDown", "Home", "End"]);
  const calm = (s: unknown): string => {
    const x = String(s ?? "");
    return x.length > 1 && x === x.toLocaleUpperCase() && x !== x.toLocaleLowerCase() ? x[0] + x.slice(1).toLocaleLowerCase() : x;
  };
  function tidy(v: InventoryView): InventoryView {
    return {
      revision: v?.revision,
      boxes: list<InventoryView["boxes"][number]>(v?.boxes).map((b) => ({
        ...b,
        title: b.kind === "hand" || String(b.id).startsWith("gear:") ? calm(b.title) : String(b.title ?? ""),
        room: typeof b.room === "number" ? b.room : null,
        items: list<InventoryView["boxes"][number]["items"][number]>(b.items).map((i) => ({ ...i, key: String(i.key), size: Number(i.size) || 1, actions: list(i.actions) })),
      })),
      health: {
        parts: list<InventoryView["health"]["parts"][number]>(v?.health?.parts).map((p) => ({ ...p, wounds: Number(p.wounds) || 0 })),
        bleed: { on: !!v?.health?.bleed?.on, label: String(v?.health?.bleed?.label ?? ""), text: String(v?.health?.bleed?.text ?? "") },
        meters: list<InventoryView["health"]["meters"][number]>(v?.health?.meters).map((m) => ({ ...m, text: String(m.text ?? ""), value: Math.max(0, Math.min(100, Number(m.value) || 0)) })),
        tags: list(v?.health?.tags),
      },
      texts: v?.texts && !Array.isArray(v.texts) ? v.texts : {},
    };
  }

  // Everything is sized in rem and the root font follows the screen, so a 4K screen shows the same layout as 1080p,
  // only sharper. The interface is designed for 1920 x 1080 (16 px root) and never asks for more than 1700 px of width.
  function fit() {
    unit = Math.max(0.55, Math.min(3, Math.min(window.innerHeight / 1080, window.innerWidth / 1700)));
    document.documentElement.style.fontSize = `${16 * unit}px`;
  }
  fit();

  onMount(() => {
    window.addEventListener("resize", fit);
    const stop = listen((m) => {
      if ((m.t === "open" || m.t === "update") && m.screen === "inventory") {
        if (!inventory && !scene) {
          try {
            scene = new Scene(canvas);
            if (import.meta.env.DEV) (window as unknown as { scene?: Scene }).scene = scene;
          } catch (e) {
            send({ t: "error", text: "no 3D: " + String(e) }); // labels and actions still work
          }
        }
        inventory = tidy(m.data); // opened again while it fades out: it stays as it is, no second arrival
        if (m.t === "open") stay();
      } else if (m.t === "close") gone();
      else if (m.t === "event" && m.name === "refuse") screen?.refused(m.data.key, m.data.text);
      else if (m.t === "event" && m.name === "busy") screen?.busy(String(m.data?.key ?? ""));
      else if (m.t === "key" && m.key === "escape") close();
    });
    start();
    return () => {
      window.removeEventListener("resize", fit);
      scene?.dispose();
      stop();
    };
  });

  function stay() {
    leaving = false;
    clearTimeout(leaveTimer);
  }
  function gone() {
    stay();
    inventory = null;
  }
  function close() {
    if (!inventory || leaving || screen?.dismiss()) return;
    leaving = true;
    send({ t: "closed", screen: "inventory" });
    leaveTimer = window.setTimeout(gone, LEAVE_LIMIT_MS);
  }
</script>

<svelte:window
  onkeydown={(e) => {
    // in game the player walks with the screen open: movement keys must never scroll a panel
    if (inGame && SCROLL_KEYS.has(e.key)) e.preventDefault();
    if (!inGame && e.key === "Escape") close();
  }}
/>

<canvas bind:this={canvas} hidden={!inventory}></canvas>
{#if inventory}
  <Inventory bind:this={screen} view={inventory} {scene} {unit} onclose={close} />
{/if}

<style>
  :global(html, body) { margin: 0; height: 100%; overflow: hidden; background: transparent; }
  canvas { position: fixed; inset: 0; width: 100vw; height: 100vh; pointer-events: none; z-index: 2; }
</style>
