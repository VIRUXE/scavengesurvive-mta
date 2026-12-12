<script lang="ts">
  // A title slip (docs/ui-style.md "a name or a title"): a paper slip with the name handwritten on it, a little crooked.
  // A screen places or resizes it through `class` (styled from the screen with :global).
  import type { Snippet } from "svelte";

  let { tag = "h2", class: cls = "", style = "", children }: { tag?: "h2" | "h3" | "p"; class?: string; style?: string; children: Snippet } = $props();
</script>

<svelte:element this={tag} class="title {cls}" {style}>{@render children()}</svelte:element>

<style>
  .title { margin: 0; font: 600 1.05rem/1 var(--hand); color: var(--ink); background: var(--paper); padding: 0.42rem 0.8rem 0.36rem; transform: rotate(-1.4deg); box-shadow: var(--shadow-paper); white-space: nowrap; }
</style>
