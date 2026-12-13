<script lang="ts">
  // The dashboard page as the game runs it (hud/dash/index.html, a passive browser along the bottom of the screen): one
  // canvas filling the page, drawn by renderer.ts from what the hud resource's dashboard controller sends on screen
  // "dash". Lua shows and hides the layer; the page only draws, and draws nothing while nothing changes.
  //
  // An error must never take the dashboard down: the first one goes to the game log, a design that fails is replaced by
  // the standard one, and the next view simply draws again.
  import { onMount } from "svelte";
  import { listen, send, start } from "../bridge/host";
  import { createRenderer } from "./renderer";
  import { tidy } from "./tidy";

  let canvas: HTMLCanvasElement;
  let told = false;
  let shown = ""; // the JSON of the last view taken (tidied): an equal one changes nothing

  function fault(e: unknown) {
    if (told) return;
    told = true;
    send({ t: "error", text: `dash: ${e instanceof Error ? (e.stack ?? e.message) : String(e)}`.slice(0, 300) });
  }

  onMount(() => {
    const renderer = createRenderer(canvas, {
      layout: (args) => send({ t: "action", screen: "dash", action: "layout", args }),
      fault,
    });
    (window as unknown as { dash: object }).dash = {
      get frames() {
        return renderer.frames;
      },
    };
    const stop = listen((m) => {
      if (m.t === "key" || m.screen !== "dash") return;
      if (m.t !== "open" && m.t !== "update") return;
      try {
        const view = tidy(m.data);
        const json = JSON.stringify(view);
        if (json === shown) return;
        shown = json;
        renderer.view(view);
      } catch (e) {
        fault(e);
      }
    });
    const resized = () => renderer.resize();
    window.addEventListener("resize", resized);
    start();
    return () => {
      stop();
      window.removeEventListener("resize", resized);
    };
  });
</script>

<canvas bind:this={canvas}></canvas>

<style>
  :global(html, body) { margin: 0; height: 100%; overflow: hidden; background: transparent; }
  canvas { position: fixed; inset: 0; width: 100%; height: 100%; display: block; }
</style>
