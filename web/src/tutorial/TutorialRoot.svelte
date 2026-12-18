<script lang="ts">
  import { onMount } from "svelte";
  import { listen, start } from "../bridge/host";
  import Tutorial from "./Tutorial.svelte";
  import type { TutorialView } from "./types";

  let view = $state<TutorialView | null>(null);
  const str = (v: unknown) => typeof v === "string" ? v : "";
  const num = (v: unknown, limit: number) => Math.min(limit, Math.max(0, Math.round(Number(v) || 0)));
  function tidy(v: TutorialView): TutorialView {
    return {
      unit: Math.min(3, Math.max(0.5, Number(v?.unit) || 1)),
      stage: num(v?.stage, 7), hint: str(v?.hint), title: str(v?.title),
      steps: Array.isArray(v?.steps) ? v.steps.slice(0, 6).map(str) : [],
      key: str(v?.key), verb: str(v?.verb), action: str(v?.action), detail: str(v?.detail),
      tool: str(v?.tool), toolName: str(v?.toolName), good: str(v?.good),
      progress: v?.progress == null ? undefined : num(v.progress, Number(v.stage) === 3 ? 2 : 100),
      tipsLabel: str(v?.tipsLabel), tip: str(v?.tip), tipIndex: num(v?.tipIndex, 6), tipCount: num(v?.tipCount, 6),
      tipKey: str(v?.tipKey) || "F2", tipNext: str(v?.tipNext),
    };
  }

  onMount(() => {
    const stop = listen((m) => {
      if (m.t === "key" || m.screen !== "tutorial") return;
      if (m.t === "close") view = null;
      else if (m.t === "open" || m.t === "update") {
        const next = tidy(m.data);
        if (view?.unit !== next.unit) document.documentElement.style.fontSize = `${16 * next.unit}px`;
        if (JSON.stringify(view) !== JSON.stringify(next)) view = next;
      }
    });
    start();
    return stop;
  });
</script>

{#if view}<Tutorial {view} />{/if}

<style>
  :global(html, body) { height: 100%; overflow: hidden; background: transparent; }
</style>
