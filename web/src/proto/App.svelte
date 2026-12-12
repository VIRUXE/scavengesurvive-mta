<script lang="ts">
  import "./proto.css";
  import Boards from "./Boards.svelte";
  import Live from "./Live.svelte";
  import type { Item } from "./stage";

  let items = $state<Item[]>([]);
  fetch("proto/manifest.json")
    .then((r) => r.json())
    .then((m) => (items = m.items));
</script>

<main>
  <header>
    <h1>Item art, two ways</h1>
    <p>
      The same {items.length} game models, first as pictures rendered ahead of time in Blender, then drawn live by Three.js.
      Each is shown in the three looks on the table: cover art, workbench flat-lay and roadside signs.
    </p>
  </header>
  {#if items.length}
    <Boards {items} />
    <Live {items} />
  {/if}
</main>

<style>
  main { max-width: 1500px; margin: 0 auto; padding: 40px 32px 96px; }
  header { max-width: 62ch; margin-bottom: 40px; }
  h1 { font: 400 64px/0.95 "Bebas Neue", Impact, sans-serif; letter-spacing: 0.01em; margin: 0 0 14px; }
  p { font-size: 17px; line-height: 1.5; color: var(--ink-soft); margin: 0; }
  @media (max-width: 900px) { main { padding: 22px 14px 60px; } h1 { font-size: 44px; } }
</style>
