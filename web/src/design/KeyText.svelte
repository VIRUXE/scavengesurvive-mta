<script lang="ts">
  // A translated text with its keys as keycaps: every "[F]" whose name is a key (design/keys.ts) is drawn as a Key, the
  // rest stays the text it was. Takes the font, colour and line breaks of where it is put.
  import Key from "./Key.svelte";
  import { splitKeys } from "./keys";

  let { text }: { text: string } = $props();
  const parts = $derived(splitKeys(text));
</script>

{#each parts as p, i (i)}{#if "key" in p}<Key name={p.key} />{:else}{p.text}{/if}{/each}
