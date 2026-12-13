<script lang="ts">
  // A paper tag (docs/ui-style.md "key hints as paper tags"): a manila tag with its corners cut and an eyelet at the
  // tied end, the key lying on it as a keycap (Key.svelte) and what it does written by hand.
  import Key from "./Key.svelte";
  let { key, text, class: cls = "", style = "" }: { key: string; text: string; class?: string; style?: string } = $props();
</script>

<span class="tag {cls}" {style}>
  <span class="paper"><i></i><Key name={key} /><span class="act">{text}</span></span>
</span>

<style>
  /* the cut corners clip a box shadow away, so the shadow is the outline's own, drawn round the cut shape */
  .tag { display: inline-flex; filter: var(--drop-paper); }
  .paper {
    position: relative; display: flex; align-items: center; gap: 0.42rem; background: var(--paper); color: var(--ink);
    padding: 0.26rem 0.62rem 0.24rem 1.12rem;
    clip-path: polygon(0.5rem 0, 100% 0, 100% 100%, 0.5rem 100%, 0 calc(100% - 0.5rem), 0 0.5rem);
  }
  /* the eyelet the string goes through */
  i { position: absolute; left: 0.34rem; top: 50%; width: 0.4rem; height: 0.4rem; margin-top: -0.2rem; border-radius: 50%; box-shadow: inset 0 0 0 0.09rem var(--ink-soft); }
  .paper :global(.cap), .paper :global(.mouse) { font-size: 0.74rem; margin-top: -0.1rem; margin-bottom: -0.1rem; }
  .act { font: 600 0.8rem/1.2 var(--hand); max-width: 18rem; }
</style>
