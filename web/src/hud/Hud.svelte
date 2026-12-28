<script lang="ts">
  // The HUD strip down the right edge of the screen (docs/ui-style.md): everything the player keeps an eye on, as
  // things laid toward the edge. From the top: the clock on a tag, a new area's name, the held item on its scrap of tarp,
  // the meter slips, the stamps, the key tags, who is talking; at the foot the skills, a skill just gained, the vehicle
  // driven and the website mark. Slips arrive and leave with the room opening and closing around them, and a
  // level fills over a moment; nothing moves while nothing changes (docs/ui-style.md "Motion").
  import { onMount, tick } from "svelte";
  import siteMark from "../assets/site_mark.webp";
  import type { Rect } from "../bridge/protocol";
  import MeterSlip from "../design/MeterSlip.svelte";
  import PaperTag from "../design/PaperTag.svelte";
  import Stamp from "../design/Stamp.svelte";
  import TitleSlip from "../design/TitleSlip.svelte";
  import { arrive, glide, leave, press, settle } from "../design/motion";
  import { HeldRender } from "../design/held";
  import type { HudView } from "./types";

  let {
    view,
    area,
    skill,
    onlayout,
  }: {
    view: HudView;
    area: { name: string; n: number } | null;
    skill: { name: string; n: number } | null;
    onlayout: (rects: { held?: Rect; meters?: Rect; keys?: Rect }) => void;
  } = $props();

  // a slip's resting angle by its place in a stack: slightly crooked, never the same twice in a row, never past 3 degrees
  const TILT = [-0.8, 0.5, -0.4, 0.7, -0.6, 0.35, -0.7, 0.45];
  const tilt = (i: number) => `transform: rotate(${TILT[i % TILT.length]}deg)`;
  const SCRAP = [9.5, 5.2]; // the tarp scrap, rem
  const MEASURE_MS = 100; // slips move for a quarter of a second: the layout is reported this often at most, and when they stop

  let canvas: HTMLCanvasElement;
  let scrap = $state<HTMLElement>();
  let heldEl = $state<HTMLElement>();
  let metersEl = $state<HTMLElement>();
  let keysEl = $state<HTMLElement>();
  let topEl: HTMLElement;
  let skillsEl: HTMLElement;
  let render: HeldRender | null = null;
  let ready = $state(false); // the renderer is made
  let drawn = $state(""); // the item type whose model is drawn on the scrap ("" none: the name slip alone)
  let room = $state(10); // how many skill slips fit at the foot

  const uname = $derived(view.held?.uname ?? "");
  // Every list from Lua is keyed by what it shows, so a slip that stays keeps its place and only a new one is laid down;
  // Lua does not promise the entries are different (two players of the same name talking, a line twice), so the key
  // also counts how many equal entries came before: unique by construction, as Svelte requires.
  function keyed<T>(list: T[], key: (x: T) => string): { k: string; v: T }[] {
    const seen = new Map<string, number>();
    return list.map((v) => {
      const base = key(v);
      const n = seen.get(base) ?? 0;
      seen.set(base, n + 1);
      return { k: `${base}\u0000${n}`, v };
    });
  }
  const meters = $derived(keyed(view.meters, (m) => m.id));
  const stamps = $derived(keyed(view.stamps, (s) => s.label + "\u0000" + s.tone));
  const keys = $derived(keyed(view.keys, (k) => k.key + "\u0000" + k.text));
  const talking = $derived(keyed(view.voice.talking, (n) => n));
  const skills = $derived(keyed(view.skills.slice(0, room), (s) => s.name));

  // the held item's model: one frame drawn when the item changes, none otherwise
  $effect(() => {
    const want = uname;
    if (!want || !ready || !render || want === drawn) return; // empty hands keep the last frame for the same item again
    render.show(want).then((ok) => {
      if (uname !== want) return;
      drawn = ok ? want : "";
      if (ok) scrap?.animate(...layDown());
    });
  });
  $effect(() => {
    const px = 16 * view.unit;
    render?.resize(Math.round(SCRAP[0] * px), Math.round(SCRAP[1] * px));
  });
  const layDown = (): [Keyframe[], KeyframeAnimationOptions] => {
    const css = getComputedStyle(document.documentElement);
    const reduced = window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;
    return [
      [{ transform: "rotate(1.6deg) scale(1.04)", opacity: 0.55, boxShadow: css.getPropertyValue("--shadow-held") }, { transform: "rotate(1.1deg) scale(1)", opacity: 1 }],
      { duration: reduced ? 0 : parseFloat(css.getPropertyValue("--motion-hud-in")) || 260, easing: css.getPropertyValue("--ease-hud").trim() || "ease-out" },
    ];
  };

  // where the held item, the meters and the key tags lie, for the tutorial's pointers: measured once a frame at most,
  // after anything that can move them (a block changing size, the view changing), and sent only when it changed
  let measured = 0; // when the last report was taken
  let measuring = 0; // the timer of the next one, while things keep moving
  const rect = (el: HTMLElement | undefined): Rect | undefined => {
    if (!el || !el.isConnected || !el.offsetParent) return undefined;
    const r = el.getBoundingClientRect();
    return r.width && r.height ? [Math.round(r.left), Math.round(r.top), Math.round(r.width), Math.round(r.height)] : undefined;
  };
  function measure() {
    if (measuring) return;
    const wait = Math.max(0, MEASURE_MS - (performance.now() - measured));
    measuring = window.setTimeout(() => {
      measuring = 0;
      measured = performance.now();
      const out: { held?: Rect; meters?: Rect; keys?: Rect } = {};
      const h = view.held ? rect(heldEl) : undefined, m = rect(metersEl), k = rect(keysEl);
      if (h) out.held = h;
      if (m) out.meters = m;
      if (k) out.keys = k;
      onlayout(out);
    }, wait);
  }

  // as many skill slips as fit between the top and the foot; the rest (the least learned) are left out
  function fitSkills() {
    const first = skillsEl.firstElementChild as HTMLElement | null;
    const pitch = (first ? first.offsetHeight : 1.2 * 16 * view.unit) + 0.25 * 16 * view.unit;
    room = Math.max(0, Math.floor((skillsEl.clientHeight + 0.25 * 16 * view.unit) / pitch));
  }

  // the foot changes size while a slip arrives or leaves: the skills are fitted once it has been still for a moment
  let fitting = 0;
  const fitLater = () => {
    clearTimeout(fitting);
    fitting = window.setTimeout(fitSkills, 90);
  };

  let sized: ResizeObserver | undefined;
  onMount(() => {
    try {
      render = new HeldRender(canvas);
      const px = 16 * view.unit;
      render.resize(Math.round(SCRAP[0] * px), Math.round(SCRAP[1] * px));
      if (import.meta.env.DEV) (window as unknown as { held?: HeldRender }).held = render; // the preview's checks read it
    } catch {
      render = null; // no WebGL: the name slip alone
    }
    ready = !!render;
    sized = new ResizeObserver((entries) => {
      if (entries.some((e) => e.target === skillsEl)) fitLater();
      measure();
    });
    sized.observe(topEl);
    sized.observe(skillsEl);
    fitSkills();
    measure();
    return () => {
      sized?.disconnect();
      clearTimeout(measuring);
      clearTimeout(fitting);
      render?.dispose();
    };
  });
  // the blocks come and go with the view: watch the ones showing and measure again after each change
  $effect(() => {
    for (const el of [heldEl, metersEl, keysEl]) if (el) sized?.observe(el);
    view;
    tick().then(() => {
      fitLater();
      measure();
    });
  });
</script>

<div class="strip">
  <div class="top" bind:this={topEl}>
    {#if view.clock}<div class="row" in:arrive out:leave><span class="clock" class:combat={view.combat}>{view.clock}</span></div>{/if}

    {#each area ? [area] : [] as a (a.n)}
      <div class="row" in:arrive out:leave><TitleSlip tag="p" style={tilt(1)}>{a.name}</TitleSlip></div>
    {/each}

    <!-- the held item's block closes (its height eases to nothing) when the hands are empty, instead of vanishing -->
    <div class="held" class:gone={!view.held} bind:this={heldEl}>
      <div class="held-in">
        <div class="scrap" class:gone={!drawn} bind:this={scrap} style="width: {SCRAP[0]}rem; height: {SCRAP[1]}rem">
          <canvas bind:this={canvas}></canvas>
        </div>
        {#if view.held}
          {#key view.held.uname}
            <div class="tag" class:bare={!drawn} in:settle>
              <p class="label">
                <span>{view.held.name}</span>{#if view.held.ammo}{#key `${view.held.ammo.clip}/${view.held.ammo.reserve}`}<b class="tick">{view.held.ammo.clip} / {view.held.ammo.reserve}</b>{/key}{/if}
              </p>
            </div>
          {/key}
        {/if}
      </div>
    </div>

    <!-- each block stays in the page and is not drawn while empty (:empty), so a slip that arrives is laid down -->
    <div class="meters" class:none={!meters.length} bind:this={metersEl}>
      {#each meters as { k, v: m }, i (k)}
        <div class="row" in:arrive out:leave animate:glide><MeterSlip label={m.label} value={m.value} tone={m.tone} fine smooth style={tilt(i)} /></div>
      {/each}
    </div>

    <div class="stamps" class:none={!stamps.length}>
      {#each stamps as { k, v: s }, i (k)}
        <div class="row" in:press out:leave animate:glide><Stamp label={s.label} tone={s.tone} style={i % 2 ? "transform: rotate(1.8deg)" : ""} /></div>
      {/each}
    </div>

    <div class="keys" class:none={!keys.length} bind:this={keysEl}>
      {#each keys as { k: id, v: k }, i (id)}
        <div class="row" in:arrive out:leave animate:glide><PaperTag key={k.key} text={k.text} style={tilt(i + 3)} /></div>
      {/each}
    </div>

    <div class="voice" class:none={!talking.length && !view.voice.transmitting}>
      {#each talking as { k, v: name }, i (k)}
        <div class="row" in:arrive out:leave animate:glide><p class="name" style={tilt(i + 1)}>{name}</p></div>
      {/each}
      {#each view.voice.transmitting ? [view.voice.transmitting] : [] as tx (tx.label + (tx.tone ?? ""))}
        <div class="row" in:press out:leave><Stamp label={tx.label} tone={tx.tone === "bad" ? "bad" : "ink"} /></div>
      {/each}
    </div>
  </div>

  <div class="foot">
    <div class="skills" bind:this={skillsEl}>
      {#each skills as { k, v: s }, i (k)}
        <div class="srow" in:arrive out:leave animate:glide><MeterSlip small smooth label={s.name} value={s.value * 100} tone="ink" fine style={tilt(i + 2)} /></div>
      {/each}
    </div>
    {#each skill ? [skill] : [] as g (g.n)}
      <div class="row" in:arrive out:leave><p class="name gained" style={tilt(2)}>+{g.name}</p></div>
    {/each}
    {#each view.vehicle ? [view.vehicle] : [] as v (v.name)}
      <div class="row" in:arrive out:leave><TitleSlip tag="p">{v.name}</TitleSlip></div>
    {/each}
    {#if view.url}<img class="site-mark" src={siteMark} alt={view.url} />{/if}
  </div>
</div>

<style>
  /* the whole strip: 26rem wide and as tall as the screen, everything laid against its right edge */
  .strip {
    position: fixed; inset: 0; display: flex; flex-direction: column; align-items: flex-end; gap: 0.6rem;
    padding: 0.9rem 1.1rem 0.8rem 0.6rem; user-select: none; -webkit-user-select: none; pointer-events: none;
  }
  .top { --block-gap: 0.55rem; flex: 0 1 auto; min-height: 0; overflow: hidden; display: flex; flex-direction: column; align-items: flex-end; gap: var(--block-gap); padding: 0.2rem 0.15rem 0.4rem 0.6rem; }
  .foot { flex: 1 0 auto; display: flex; flex-direction: column; align-items: flex-end; justify-content: flex-end; gap: 0.4rem; }
  .row { display: flex; justify-content: flex-end; }

  /* the clock: the time in plain figures on a paper tag; in a fight it is ringed in red pencil, drawn in and out */
  .clock { font: 600 1rem/1 var(--plain); color: var(--ink); background: var(--paper); padding: 0.3rem 0.55rem 0.26rem; box-shadow: var(--shadow-paper); transform: rotate(0.8deg); font-variant-numeric: tabular-nums; position: relative; }
  .clock { transition: color var(--motion-hud-in) var(--ease-hud); }
  .clock.combat { color: var(--pencil); }
  .clock::after { content: ""; position: absolute; inset: -0.22rem -0.3rem; border: 0.14rem solid var(--pencil); border-radius: 48% 52% 46% 54% / 55% 45% 55% 45%; opacity: 0; transform: rotate(-6deg) scale(1.18); transition: opacity var(--motion-hud-in) var(--ease-hud), transform var(--motion-hud-in) var(--ease-hud); }
  .clock.combat::after { opacity: 1; transform: rotate(-3deg); }

  /* the held item: its model on a scrap of tarp, a label pinned at the scrap's lower edge */
  .held { display: grid; grid-template-rows: 1fr; transition: grid-template-rows var(--motion-hud-move) var(--ease-hud), margin-bottom var(--motion-hud-move) var(--ease-hud), opacity var(--motion-hud-move) var(--ease-hud); }
  .held.gone { grid-template-rows: 0fr; margin-bottom: calc(-1 * var(--block-gap)); opacity: 0; }
  .held-in { min-height: 0; display: flex; flex-direction: column; align-items: flex-end; overflow: clip; overflow-clip-margin: 1.4rem; }
  .scrap { position: relative; border-radius: var(--corner); background: linear-gradient(var(--tint-tarp), var(--tint-tarp)), url("../assets/tarp.webp") 0 0 / 15rem 15rem; box-shadow: var(--shadow-scrap); transform: rotate(1.1deg); }
  .scrap.gone { display: none; }
  .tag { display: flex; justify-content: flex-end; }
  .scrap canvas { position: absolute; inset: 0; width: 100%; height: 100%; }
  .label { margin: -0.7rem 0.5rem 0 0; position: relative; display: flex; align-items: baseline; gap: 0.5rem; max-width: 22rem; background: var(--paper); color: var(--ink); padding: 0.26rem 0.55rem 0.2rem; box-shadow: var(--shadow-paper); transform: rotate(-1deg); }
  .tag.bare .label { margin: 0; }
  .tick { animation: tick var(--motion-hud-move) var(--ease-hud); }
  @keyframes tick { from { opacity: 0.35; transform: translateY(-0.18rem); } to { opacity: 1; transform: none; } }
  .label span { font: 600 0.85rem/1.15 var(--hand); overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .label b { font: 600 0.85rem/1 var(--plain); white-space: nowrap; font-variant-numeric: tabular-nums; }

  /* the meters, one under the other, all as wide as the widest */
  .meters { display: flex; flex-direction: column; align-items: stretch; gap: 0.3rem; }
  .meters :global(.meter) { flex: 1; padding: 0.3rem 0.55rem; }
  .meters :global(.meter > span:first-child) { flex: 1; }
  .meters :global(.cells) { flex: 0 0 7.2rem; height: 0.72rem; }

  .stamps, .keys, .voice { display: flex; flex-direction: column; align-items: flex-end; gap: 0.35rem; }
  .stamps { gap: 0.5rem; padding: 0.15rem 0.1rem; }
  /* a block with nothing in it takes no room, the gap above it included; it closes and opens with its slips */
  .meters, .stamps, .keys, .voice { transition: margin-bottom var(--motion-hud-move) var(--ease-hud), padding var(--motion-hud-move) var(--ease-hud); }
  .meters.none, .stamps.none, .keys.none, .voice.none { margin-bottom: calc(-1 * var(--block-gap)); }
  .stamps.none { padding-top: 0; padding-bottom: 0; }

  /* Leave room for the foot when a long list of key tags fills a short screen. */
  @media (max-height: 850px) {
    .top:has(.keys > :nth-child(9)) { --block-gap: 0.24rem; }
    .top:has(.keys > :nth-child(9)) > :is(.meters, .stamps, .keys, .voice) { gap: 0.15rem; }
  }

  /* who is talking: their names on small slips; the player's own talking is a stamp */
  .name { margin: 0; font: 600 0.75rem/1.15 var(--hand); color: var(--ink); background: var(--paper); padding: 0.2rem 0.5rem 0.14rem; box-shadow: var(--shadow-paper); max-width: 20rem; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .gained { font-size: 0.85rem; }

  /* the skills: small slips with ten boxes shaded in pencil, as many as fit */
  .skills { flex: 1 1 0; min-height: 0; overflow: hidden; display: flex; flex-direction: column; align-items: stretch; justify-content: flex-end; gap: 0.25rem; padding: 0 0.1rem; }
  .skills :global(.meter > span:first-child) { flex: 1; overflow: hidden; text-overflow: ellipsis; max-width: 14rem; }

  .site-mark { flex: none; width: 17rem; aspect-ratio: 816 / 138; }
</style>
