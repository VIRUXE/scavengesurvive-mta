<script lang="ts">
  // The notes band at the bottom centre of the screen (docs/ui-style.md): what the game says about what the player is
  // doing, on paper, stacked up from the band's bottom edge. At the bottom the progress strip of a hold action (ten
  // printed boxes shaded in with pencil as it runs), above it the action text (red when it is a refusal), above that the
  // help tip. A note is laid down when it comes and picked up when it goes; nothing moves in between, except the
  // shading while a hold runs.
  import KeyText from "../design/KeyText.svelte";
  import { arrive, leave } from "../design/motion";

  let {
    lift,
    text,
    tip,
    progress,
  }: {
    lift: number; // rem the stack is raised by (a tall dashboard)
    text: { text: string; bad: boolean; n: number } | null;
    tip: { text: string; footer: string; n: number } | null;
    progress: { label: string; ms: number; n: number } | null;
  } = $props();

  // the shading runs once from empty to full over the hold's time, as one CSS transition
  function run(node: HTMLElement, ms: number) {
    void node.offsetWidth; // the empty strip is laid out first, so the transition starts from it
    node.style.transition = `clip-path ${ms}ms linear`;
    node.style.clipPath = "inset(0 0 0 0)";
  }
</script>

<div class="band" style="padding-bottom: {0.5 + lift}rem">
  {#each tip ? [tip] : [] as t (t.n)}
    <div class="row" in:arrive out:leave>
      <div class="tip">
        <p><KeyText text={t.text} /></p>
        {#if t.footer}<small>{t.footer}</small>{/if}
      </div>
    </div>
  {/each}
  {#each text ? [text] : [] as t (t.n)}
    <div class="row" in:arrive out:leave><p class="note" class:bad={t.bad}><KeyText text={t.text} /></p></div>
  {/each}
  {#each progress ? [progress] : [] as p (p.n)}
    <div class="row" in:arrive out:leave>
      <div class="progress">
        {#if p.label}<span><KeyText text={p.label} /></span>{/if}
        <span class="strip">
          <b use:run={p.ms}></b>
          {#each Array(10) as _, i (i)}<i></i>{/each}
        </span>
      </div>
    </div>
  {/each}
</div>

<style>
  .band {
    position: fixed; inset: 0; display: flex; flex-direction: column; align-items: center; justify-content: flex-end; gap: 0.5rem;
    padding: 0.5rem 0.75rem; overflow: hidden; user-select: none; -webkit-user-select: none; pointer-events: none;
  }

  .row { display: flex; justify-content: center; }

  /* the help tip: a larger note, the way to turn tips off in small print under it */
  .tip { max-width: 34rem; background: var(--paper); color: var(--ink); padding: 0.55rem 0.85rem 0.5rem; box-shadow: var(--shadow-paper); transform: rotate(-0.7deg); text-align: center; }
  .tip p { margin: 0; font: 600 0.9rem/1.35 var(--hand); white-space: pre-line; }
  .tip small { display: block; margin-top: 0.3rem; font: 0.72rem/1.2 var(--plain); color: var(--ink-soft); }

  /* the action text: one note at a time; a refusal is a red label */
  .note { margin: 0; max-width: 36rem; background: var(--paper); color: var(--ink); padding: 0.38rem 0.8rem 0.32rem; box-shadow: var(--shadow-paper); font: 600 1rem/1.3 var(--hand); text-align: center; white-space: pre-line; transform: rotate(0.6deg); }
  .note.bad { background: var(--refuse); color: var(--on-refuse); }

  /* the progress of a hold action: ten printed boxes, shaded in with pencil from the left as it runs */
  .progress { display: flex; flex-direction: column; align-items: center; gap: 0.3rem; background: var(--paper); color: var(--ink); padding: 0.4rem 0.65rem 0.45rem; box-shadow: var(--shadow-paper); transform: rotate(-0.5deg); }
  .progress > span:first-child:not(.strip) { font: 600 0.85rem/1.15 var(--hand); max-width: 30rem; text-align: center; }
  .strip { position: relative; display: flex; width: 15rem; height: 0.85rem; }
  /* the boxes lie over the shading, the paper between them hiding it, so it reads as boxes filled one after another */
  .strip i { position: relative; flex: 1; box-shadow: inset 0 0 0 1px var(--print-line); }
  .strip i + i { border-left: 2px solid var(--paper); }
  .strip b { position: absolute; inset: 0; background: repeating-linear-gradient(115deg, var(--ink) 0 2px, var(--ink-soft) 2px 3px); clip-path: inset(0 100% 0 0); }
</style>
