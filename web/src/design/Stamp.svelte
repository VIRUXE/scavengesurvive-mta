<script lang="ts">
  // A rubber stamp (docs/ui-style.md "a condition in effect"): a bordered word pressed on a little askew. Amber for
  // ok and warn, red for bad; ink for a plain fact that is neither (the HUD's "talking" stamp).
  import type { Tone } from "../bridge/protocol";

  let { label, tone, class: cls = "", style = "" }: { label: string; tone: Tone | "ink"; class?: string; style?: string } = $props();
</script>

<em class="stamp {tone} {cls}" {style}>{label}</em>

<style>
  .stamp { justify-self: start; font: 700 0.78rem/1 var(--plain); font-style: normal; letter-spacing: 0.04em; padding: 0.3rem 0.55rem; border: 0.14rem solid currentColor; border-radius: 0.2rem; transform: rotate(-2.5deg); background: rgba(233, 223, 195, 0.92); color: var(--warn-ink); }
  .stamp.bad { color: var(--bad); }
  .stamp.ink { color: var(--ink); }
</style>
