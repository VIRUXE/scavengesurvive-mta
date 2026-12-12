<script lang="ts">
  // A paper tag (docs/ui-style.md "key hints as paper tags"): a manila tag with its corners cut and an eyelet at the
  // tied end, the key printed in a little box in plain type and what it does written by hand.
  let { key, text, class: cls = "", style = "" }: { key: string; text: string; class?: string; style?: string } = $props();
</script>

<span class="tag {cls}" {style}>
  <span class="paper"><i></i><kbd>{key}</kbd><span class="act">{text}</span></span>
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
  kbd { font: 700 0.72rem/1 var(--plain); padding: 0.14rem 0.3rem 0.12rem; min-width: 1.25rem; text-align: center; border: 1px solid var(--ink-soft); border-radius: var(--corner); white-space: nowrap; }
  .act { font: 600 0.8rem/1.2 var(--hand); max-width: 18rem; }
</style>
