<script lang="ts">
  // The notes band as the game runs it (ui/web/index.html, in a browser 40rem x 24rem at the bottom centre of the
  // screen): the action text, the help tip and the progress strip, each shown when its event arrives and timed here
  // from its ms (0: until the matching "...Hidden" or the next one of its kind). Lua re-sends whatever is still showing
  // right after "open", so an event is simply shown whenever it comes. The page sends nothing but "ready".
  import { onMount } from "svelte";
  import { listen, start } from "../bridge/host";
  import Notes from "./Notes.svelte";
  import type { NotesView } from "./types";

  let view = $state<NotesView | null>(null);
  let text = $state<{ text: string; bad: boolean; n: number } | null>(null);
  let tip = $state<{ text: string; footer: string; n: number } | null>(null);
  let progress = $state<{ label: string; ms: number; n: number } | null>(null);
  const timers = { text: 0, tip: 0, progress: 0 };
  let seq = 0;

  // Lua's JSON writer cannot tell an empty list from an empty table and leaves out what is nil, and numbers may come as
  // strings: nothing is taken on trust (web/src/notes/types.ts says what may arrive how).
  const str = (v: unknown) => (v === undefined || v === null || v === false ? "" : String(v));
  const ms = (v: unknown, least: number) => Math.max(least, Math.round(Number(v) || 0));
  function tidy(v: NotesView): NotesView {
    return {
      unit: Math.max(0.5, Math.min(4, Number(v?.unit) || 1)),
      texts: v?.texts && typeof v.texts === "object" && !Array.isArray(v.texts) ? v.texts : {},
      lift: Math.max(0, Math.min(40, Number(v?.lift) || 0)),
    };
  }

  /** Shows one kind for `time` ms (0: until it is taken away), replacing the one showing. */
  function timed(kind: keyof typeof timers, time: number, clear: () => void) {
    clearTimeout(timers[kind]);
    if (time > 0) timers[kind] = window.setTimeout(clear, time);
  }

  onMount(() => {
    const stop = listen((m) => {
      if (m.t === "key" || m.screen !== "notes") return;
      if (m.t === "open" || m.t === "update") {
        const next = tidy(m.data);
        if (!view || view.unit !== next.unit) document.documentElement.style.fontSize = `${16 * next.unit}px`;
        if (!view || view.unit !== next.unit || view.lift !== next.lift || JSON.stringify(view.texts) !== JSON.stringify(next.texts)) view = next;
      } else if (m.t !== "event") return;
      else if (m.name === "text") {
        const t = str(m.data?.text);
        text = t ? { text: t, bad: m.data?.tone === "bad", n: ++seq } : null;
        timed("text", t ? ms(m.data?.ms, 0) : 0, () => (text = null));
      } else if (m.name === "textHidden") {
        timed("text", 0, () => {});
        text = null;
      } else if (m.name === "tip") {
        const t = str(m.data?.text);
        tip = t ? { text: t, footer: str(m.data?.footer), n: ++seq } : null;
        timed("tip", t ? ms(m.data?.ms, 0) : 0, () => (tip = null));
      } else if (m.name === "tipHidden") {
        timed("tip", 0, () => {});
        tip = null;
      } else if (m.name === "progress") {
        const time = ms(m.data?.ms, 1);
        progress = { label: str(m.data?.label), ms: time, n: ++seq };
        timed("progress", time, () => (progress = null)); // full: the strip goes
      } else if (m.name === "progressCancelled") {
        timed("progress", 0, () => {});
        progress = null;
      }
    });
    start();
    return () => {
      stop();
      Object.values(timers).forEach(clearTimeout);
    };
  });
</script>

{#if view}
  <Notes lift={view.lift} {text} {tip} {progress} />
{/if}

<style>
  :global(html, body) { margin: 0; height: 100%; overflow: hidden; background: transparent; }
</style>
