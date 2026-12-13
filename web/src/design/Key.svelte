<script lang="ts">
  // A keycap (docs/ui-style.md "Keycap"): a key off an old typewriter lying on the paper, its name printed on the cream
  // face in plain type. One character sits on a round key, a word ("Ctrl", "Space", "Num +") on the oblong one, whose
  // middle stretches to the word; a mouse button is an old mouse with that button shaded in pencil. Sized in em, so it
  // follows the text it stands in.
  import { keyFace } from "./keys";
  import round from "../assets/key_round.webp";
  import long from "../assets/key_long.webp";
  import mouse from "../assets/mouse.webp";

  let { name }: { name: string } = $props();
  const face = $derived(keyFace(name));
</script>

{#if "mouse" in face}
  <span class="mouse {face.mouse}" style="background-image: url({mouse})" title={name}>
    <i></i>{#if face.mouse === "wheel-up"}<b>{"↑"}</b>{:else if face.mouse === "wheel-down"}<b>{"↓"}</b>{/if}
  </span>
{:else if face.text.length <= 1}
  <kbd class="cap round" style="background-image: url({round})">{face.text}</kbd>
{:else}
  <kbd class="cap long" class:wide={face.wide} style="border-image-source: url({long})">{face.text}</kbd>
{/if}

<style>
  /* the face is cream whatever lies under the key, so its name is always ink */
  .cap {
    display: inline-flex; align-items: center; justify-content: center; box-sizing: border-box; height: 1.85em;
    vertical-align: middle; margin: -0.3em 0.08em -0.25em; color: var(--ink); font: 700 0.92em/1 var(--plain);
    white-space: nowrap; filter: var(--drop-paper); padding-bottom: 0.08em;
  }
  .round { width: 1.76em; background: center / contain no-repeat; }
  /* the oblong key: its two round ends keep their shape, the middle stretches under the word */
  .long { border-style: solid; border-width: 0 0.92em; border-image-slice: 0 48 fill; border-image-repeat: stretch; padding: 0 0.05em 0.08em; min-width: 3.2em; }
  .long.wide { min-width: 6em; }

  /* the mouse lies on its side of the line, its pressed button (or wheel) shaded in pencil */
  .mouse { position: relative; display: inline-block; width: 1.55em; height: 2.6em; vertical-align: middle; margin: -0.7em 0.12em -0.6em; background: center / contain no-repeat; filter: var(--drop-paper); }
  .mouse i { position: absolute; border-radius: 0.2em 0.2em 0.1em 0.1em; background: repeating-linear-gradient(115deg, var(--ink) 0 1.5px, transparent 1.5px 3px); opacity: 0.85; }
  .left i { left: 15%; top: 4%; width: 31%; height: 23%; border-top-left-radius: 0.5em; }
  .right i { left: 54%; top: 4%; width: 31%; height: 23%; border-top-right-radius: 0.5em; }
  .middle i, .wheel-up i, .wheel-down i { left: 42%; top: 8%; width: 16%; height: 14%; border-radius: 0.3em; }
  .mouse b { position: absolute; left: 100%; top: 0; font: 700 0.8em/1 var(--plain); color: currentColor; }
</style>
