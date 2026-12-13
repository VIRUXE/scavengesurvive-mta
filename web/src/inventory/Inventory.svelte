<script lang="ts">
  import chart from "../assets/body_card.webp";
  // every surface picture in assets/ and assets/ground/, by file name
  const PICS: Record<string, string> = {};
  for (const [path, url] of Object.entries(import.meta.glob("../assets/**/*.webp", { eager: true, query: "?url", import: "default" }))) {
    PICS[path.replace("../assets/", "").replace(".webp", "").replace("ground/", "ground:")] = url as string;
  }
  // surface name -> picture and the tint laid over it; a box without a surface gets its kind's usual one
  const CLOTH: Record<string, [string, string]> = {
    ripstop: ["lining", "rgba(60, 22, 6, 0.3)"], cordura: ["cordura", "rgba(0, 0, 0, 0.18)"], leather: ["leather", "rgba(30, 14, 4, 0.2)"],
    satin: ["satin", "rgba(60, 0, 10, 0.15)"], canvas: ["tarp", "rgba(20, 26, 14, 0.38)"], denim: ["denim", "rgba(22, 34, 58, 0.42)"],
    carpet: ["carpet", "rgba(0, 0, 0, 0.12)"], bed: ["bed", "rgba(0, 0, 0, 0.2)"], plywood: ["plywood", "rgba(30, 18, 6, 0.22)"],
    glovebox: ["glovebox", "rgba(0, 0, 0, 0.15)"], wood: ["wood", "rgba(24, 14, 6, 0.25)"], cardboard: ["cardboard", "rgba(40, 24, 8, 0.18)"], steel: ["steel", "rgba(0, 0, 0, 0.22)"],
  };
  const USUAL: Record<string, string> = { ground: "ground:default", hand: "canvas", pockets: "denim", bag: "ripstop", side: "carpet" };
  function cloth(surface: string | undefined, kind: string) {
    for (const name of [surface, USUAL[kind]]) {
      if (!name) continue;
      const [pic, tint] = CLOTH[name] ?? [name, "rgba(40, 28, 12, 0.3)"]; // the ground kinds are their own pictures
      const url = PICS[pic] ?? (name.startsWith("ground:") ? (PICS["ground:default"] ?? PICS.sand) : undefined);
      if (url) return `background: linear-gradient(${tint}, ${tint}), url("${url}") 0 0 / 15rem 15rem`;
    }
    return "background: #4a4846";
  }
  // where each body part sits on the chart, in percent of the card (the figure faces us: its right arm is on our left)
  const SPOT: Record<string, [number, number]> = { head: [50, 14], torso: [50, 32], groin: [50, 50], armR: [33.5, 39], armL: [66.5, 39], legR: [41, 70], legL: [59, 70] };
  import { onMount, tick, untrack } from "svelte";
  import { send } from "../bridge/host";
  import type { BoxView, InventoryView, ItemView } from "../bridge/protocol";
  import type { Scene, Placed } from "./scene";
  import { Arrival } from "./arrival";
  import MeterSlip from "../design/MeterSlip.svelte";
  import Stamp from "../design/Stamp.svelte";
  import TitleSlip from "../design/TitleSlip.svelte";
  import KeyText from "../design/KeyText.svelte";

  let { view, scene, unit, onclose }: { view: InventoryView; scene?: Scene; unit: number; onclose: () => void } = $props();

  let bench: HTMLElement;
  let closed = false;
  let arrival: Arrival | null = null; // the surfaces are being laid down (opening)
  let arrivalFrame = 0; // the motion's own frame loop, only without a 3D scene
  let resized: ResizeObserver | undefined;
  let dragging = $state<{ key: string; from: string; over: string | null; why: string | null } | null>(null);
  let refusal = $state<{ key: string; text: string } | null>(null);
  let menu = $state<{ item: ItemView; x: number; y: number } | null>(null);
  let card = $state<{ item: ItemView; x: number; y: number } | null>(null);
  let waiting: { uid: string; timer: number } | null = null;
  let refusalTimer = 0;
  // an action that waits on the game longer than BUSY_MS is written on its item ("Open..."): one repaint, nothing that
  // runs, and never seen when the answer is quick
  const BUSY_MS = 250;
  let asked: { key: string; label: string } | null = null; // the last action chosen here
  let doing = $state<{ key: string; text: string } | null>(null);
  let busyTimer = 0;

  const gear = $derived(view.boxes.filter((b) => b.kind === "gear"));
  const left = $derived(view.boxes.filter((b) => b.kind === "ground"));
  const hand = $derived(view.boxes.find((b) => b.kind === "hand"));
  const right = $derived(view.boxes.filter((b) => b.kind === "pockets" || b.kind === "bag" || b.kind === "side"));

  const t = (key: string, parts: Record<string, string | number> = {}) =>
    (view.texts[key] ?? key).replace(/\{(\w+)\}/g, (_, k) => String(parts[k] ?? ""));
  const used = (b: BoxView) => b.items.reduce((n, i) => n + i.size, 0);
  const boxOf = (id: string) => view.boxes.find((b) => b.id === id);
  /** The scene knows an item by what it is, not where it is, so it can fly from one box to the next. */
  const uid = (i: ItemView) => `${i.key.slice(i.key.lastIndexOf(":") + 1)}|${i.uname}`;
  const span = (size: number) => (58 + Math.min(size, 6) * 30) / 16;

  /** What the page can tell on its own; the game has the last word. */
  function objection(item: ItemView, to: BoxView): string | null {
    if (to.takeOnly) return t("items.box.noDrop");
    if (to.room !== null) {
      const free = to.room - used(to);
      if (item.size > free) return free <= 0 ? t("items.box.full", { title: to.title }) : t("items.box.needsSpace", { size: item.size, free });
    }
    return null;
  }

  function refuse(key: string, text: string) {
    clearTimeout(refusalTimer);
    refusal = { key, text };
    refusalTimer = window.setTimeout(() => (refusal = null), 2600);
  }

  function settle() {
    if (!waiting) return;
    clearTimeout(waiting.timer);
    scene?.drop(waiting.uid);
    waiting = null;
  }

  /** The game refused a request (called by the root). */
  export function refused(key: string, text: string) {
    settle();
    busy("");
    refuse(key, text);
  }

  /** The request of this item waits for the game ("" when none does; called by the root). */
  export function busy(key: string) {
    clearTimeout(busyTimer);
    if (!key || key !== asked?.key) {
      doing = null;
      return;
    }
    const text = `${asked.label}...`;
    busyTimer = window.setTimeout(() => (doing = { key, text }), BUSY_MS);
  }

  /** Escape closes the open menu first; true when it did. */
  export function dismiss() {
    if (!menu) return false;
    menu = null;
    return true;
  }

  async function measure(snap = false) {
    await tick();
    if (closed || !scene) return;
    scene.resize(unit);
    // while the surfaces are being laid down they wear a transform: it is taken off for the measuring and put back in
    // the same task, so nothing is painted without it and the things are measured where they rest
    if (arrival) arrival.atRest(() => place(snap));
    else place(snap);
  }

  function place(snap: boolean) {
    if (!scene) return;
    const list: Placed[] = [];
    const label = 1.9 * 16 * unit;
    for (const el of document.querySelectorAll<HTMLElement>("[data-uid]")) {
      const r = el.getBoundingClientRect();
      const scroll = el.closest<HTMLElement>(".scroll");
      const pane = scroll && scroll.scrollHeight > scroll.clientHeight ? scroll.getBoundingClientRect() : null;
      const y = r.top + (r.height - label) / 2;
      list.push({
        id: el.dataset.uid!,
        uname: el.dataset.uname!,
        x: r.left + r.width / 2,
        y,
        width: r.width * 0.86,
        height: (r.height - label) * 0.86,
        pane,
      });
    }
    scene.place(list, snap);
  }

  /** The opening: lays every surface down and its things onto it, once per open (this component is made per open). */
  function arrive() {
    if (closed || window.matchMedia?.("(prefers-reduced-motion: reduce)").matches) return;
    const a = new Arrival(bench, unit);
    if (!a.begin()) return;
    arrival = a;
    const done = () => (arrival = null);
    if (scene) scene.play(a, done);
    else {
      const loop = (now: number) => (a.step(now) ? (arrivalFrame = requestAnimationFrame(loop)) : ((arrivalFrame = 0), done()));
      arrivalFrame = requestAnimationFrame(loop);
    }
  }

  // A plain click on the bench itself, on none of its surfaces, slips, things or notes, puts everything away (as
  // Escape does). Only a press and a release on the empty bench count: a dragged thing let go there is dropped (its
  // pointer is captured by the thing), a click that shuts an open menu lands on the menu's veil, a right click does nothing.
  const SOLID = ".box, .worn, .item, menu, .card, .veil";
  let bare: { x: number; y: number } | null = null;
  function benchDown(e: PointerEvent) {
    bare = e.button === 0 && !menu && !(e.target as Element).closest(SOLID) ? { x: e.clientX, y: e.clientY } : null;
  }
  function benchUp(e: PointerEvent) {
    const from = bare;
    bare = null;
    if (!from || e.button !== 0 || dragging || (e.target as Element).closest(SOLID)) return;
    if (Math.abs(e.clientX - from.x) + Math.abs(e.clientY - from.y) > 6 * unit) return;
    onclose();
  }

  onMount(() => {
    measure(true).then(arrive);
    // the surfaces settle their size after the first measure (fonts and pictures arriving, a box added or grown):
    // things are placed again whenever one does, and only then, so this costs nothing while idle
    resized = new ResizeObserver(() => measure(true));
    resized.observe(bench);
    return () => {
      closed = true;
      clearTimeout(refusalTimer);
      clearTimeout(busyTimer);
      if (waiting) clearTimeout(waiting.timer);
      resized?.disconnect();
      cancelAnimationFrame(arrivalFrame);
      arrival?.clear();
      scene?.reset();
    };
  });

  $effect(() => {
    const { boxes, revision } = view;
    // Walking out of reach can remove an item while the pointer is still over it.
    untrack(() => {
      const present = (key: string) => boxes.some((box) => box.items.some((item) => item.key === key));
      if (menu && !present(menu.item.key)) menu = null;
      if (card && !present(card.item.key)) card = null;
      if (dragging && !present(dragging.key)) dragging = null;
    });
    settle();
    measure().then(() => {
      if (closed) return;
      bench.querySelectorAll("[data-lay], .scroll").forEach((el) => resized?.observe(el));
      // Allow a paint after layout and the scene's first frame before Lua shows the texture.
      if (revision !== undefined) {
        requestAnimationFrame(() => requestAnimationFrame(() => {
          if (!closed) send({ t: "action", screen: "inventory", action: "painted", args: { revision } });
        }));
      }
    });
  });

  /** The box under the point; off every surface (the bare bench) is the ground: a thing let go there is dropped. */
  function boxAt(x: number, y: number) {
    const under = document.elementsFromPoint(x, y);
    const el = under.find((e) => (e as HTMLElement).dataset?.box) as HTMLElement | undefined;
    if (el) return el.dataset.box ?? null;
    return under.some((e) => e.closest(SOLID)) ? null : (boxOf("ground")?.id ?? null);
  }

  let moved = 0;
  function press(e: PointerEvent, item: ItemView, from: string) {
    card = null;
    if (e.button === 2) {
      menu = { item, x: e.clientX, y: e.clientY };
      return;
    }
    menu = null;
    if (e.button !== 0 || waiting) return;
    (e.currentTarget as HTMLElement).setPointerCapture(e.pointerId);
    dragging = { key: item.key, from, over: null, why: null };
    moved = 0;
  }
  function drag(e: PointerEvent, item: ItemView) {
    if (!dragging || dragging.key !== item.key) {
      if (!dragging && !menu) card = { item, x: e.clientX, y: e.clientY };
      return;
    }
    moved += Math.abs(e.movementX) + Math.abs(e.movementY);
    if (moved < 6 * unit) return;
    scene?.carry(uid(item), e.clientX, e.clientY, e.movementX, e.movementY);
    const over = boxAt(e.clientX, e.clientY);
    const to = over && over !== dragging.from ? boxOf(over) : undefined;
    dragging.over = to ? over : null;
    dragging.why = to ? objection(item, to) : null;
  }
  function release(e: PointerEvent, item: ItemView) {
    if (!dragging || dragging.key !== item.key) return;
    const { over, why } = dragging;
    const carried = moved >= 6 * unit;
    dragging = null;
    if (!carried) return;
    if (over && !why) {
      // it hovers where it was let go until the game answers (a new state, a refusal) or stays silent too long
      scene?.drop(uid(item), true);
      waiting = { uid: uid(item), timer: window.setTimeout(settle, 2500) };
      asked = null; // the thing hovering is its own sign of waiting
      send({ t: "action", screen: "inventory", action: "move", args: { key: item.key, to: over } });
    } else {
      scene?.drop(uid(item));
      if (why) refuse(item.key, why);
    }
  }
  function act(item: ItemView, id: string) {
    menu = null;
    asked = { key: item.key, label: item.actions.find((a) => a.id === id)?.label ?? "" };
    send({ t: "action", screen: "inventory", action: "act", args: { key: item.key, id } });
  }
</script>

<!-- The viewport can change width without changing the rem scale or the capped bench width. -->
<svelte:window onresize={() => measure(true)} />

{#snippet slot(item: ItemView, box: BoxView)}
  <!-- the game is played with a mouse: items are dragged, not tabbed to -->
  <!-- svelte-ignore a11y_no_noninteractive_element_interactions -->
  <li
    class="item"
    class:lifted={dragging?.key === item.key}
    data-uid={uid(item)}
    data-uname={item.uname}
    style="width: {box.kind === 'gear' ? 5.5 : span(item.size)}rem"
    onpointerdown={(e) => press(e, item, box.id)}
    onpointermove={(e) => drag(e, item)}
    onpointerup={(e) => release(e, item)}
    onpointerleave={() => (card = null)}
    onmousedown={(e) => e.button === 0 && e.detail === 2 && item.actions[0] && act(item, item.actions[0].id)}
    oncontextmenu={(e) => e.preventDefault()}
  >
    {#if refusal?.key === item.key}
      <em>{refusal.text}</em>
    {:else if doing?.key === item.key}
      <span class="doing">{doing.text}</span>
    {:else}
      <span>{item.name}{#if item.detail}<small>{item.detail}</small>{/if}</span>
    {/if}
  </li>
{/snippet}

{#snippet crate(box: BoxView)}
  <section class="box {box.kind}" data-lay style={cloth(box.surface, box.kind)} class:over={dragging?.over === box.id} class:no={dragging?.over === box.id && dragging.why} data-box={box.id}>
    <header>
      <TitleSlip>{box.title}</TitleSlip>
      {#if box.room !== null}
        <div class="tape">
          {#each box.items as i (i.key)}<i style="flex: {i.size}"></i>{/each}
          {#if box.room - used(box) > 0}<b style="flex: {box.room - used(box)}"></b>{/if}
        </div>
        <span>{t("items.box.freeOfRoom", { free: Math.max(0, box.room - used(box)), room: box.room })}</span>
      {/if}
    </header>
    <ul class="scroll" onscroll={() => measure(true)}>
      {#each box.items as item (item.key)}
        {@render slot(item, box)}
      {:else}
        <li class="empty">{box.empty ?? t("items.box.empty")}</li>
      {/each}
    </ul>
  </section>
{/snippet}

<main bind:this={bench} onpointerdown={benchDown} onpointerup={benchUp}>
  <div class="col you">
    <section class="worn" data-lay style={cloth("canvas", "hand")}>
      <ul class="gear">
        {#each gear as g (g.id)}
          <li class="peg" class:over={dragging?.over === g.id} data-box={g.id}>
            <ul>
              {#each g.items as item (item.key)}{@render slot(item, g)}{/each}
            </ul>
            <TitleSlip tag="h3">{g.title}</TitleSlip>
          </li>
        {/each}
      </ul>
      <figure class="chart" style="background-image: url({chart})">
        {#each view.health.parts as p (p.id)}
          {#if p.wounds > 0 && SPOT[p.id]}
            <b class="wound" style="left: {SPOT[p.id][0]}%; top: {SPOT[p.id][1]}%"><i>{p.label}: </i>{p.wounds}</b>
          {/if}
        {/each}
        {#if view.health.bleed.on}<strong class="bleed">{view.health.bleed.label} {view.health.bleed.text}</strong>{/if}
      </figure>
      <div class="needs">
        {#each view.health.meters as m (m.id)}
          <MeterSlip label={m.label} value={m.value} tone={m.tone} text={m.text} wide={m.id === "ko"} />
        {/each}
        {#each view.health.tags as tag}<Stamp label={tag.label} tone={tag.tone} />{/each}
      </div>
    </section>
    {#each left as b (b.id)}{@render crate(b)}{/each}
  </div>

  <div class="col mid">
    {#if hand}{@render crate(hand)}{/if}
    <p class="hint">{t("items.box.dragHint")}</p>
  </div>

  <div class="col carried">
    {#each right as b (b.id)}{@render crate(b)}{/each}
  </div>
</main>

{#if card && !dragging}
  <aside class="card" style="left: {card.x}px; top: {card.y}px">
    <strong>{card.item.name}</strong>
    {#if card.item.detail}<span><KeyText text={card.item.detail} /></span>{/if}
    {#if card.item.tip}<p><KeyText text={card.item.tip} /></p>{/if}
  </aside>
{/if}

{#if menu}
  <div class="veil" onpointerdown={() => (menu = null)} role="presentation"></div>
  <menu style="left: {menu.x}px; top: {menu.y}px">
    <li class="title">{menu.item.name}</li>
    {#each menu.item.actions as a, n}
      <li><button class:first={n === 0} onclick={() => act(menu!.item, a.id)}>{a.label}</button></li>
    {/each}
  </menu>
{/if}

<style>
  /* never wider than 2.2 screens-high: on an ultrawide the three columns stay together in the middle */
  main {
    position: fixed; top: 0; bottom: 0; left: 50%; width: min(100vw, 220vh); transform: translateX(-50%);
    padding: 1.75rem; display: grid; gap: 1.4rem; grid-template-columns: 30rem 1fr 36rem;
    user-select: none; -webkit-user-select: none;
  }
  .col { display: flex; flex-direction: column; gap: 1.1rem; min-height: 0; }
  .mid { justify-content: flex-end; align-items: center; }
  .mid :global(.box) { width: min(100%, 24rem); }
  .hint { margin: 0; color: var(--chalk); font-size: 0.82rem; text-align: center; text-shadow: 0 1px 3px #000; }

  .box { position: relative; display: flex; flex-direction: column; min-height: 0; padding: 0.95rem 1rem 1.05rem; border-radius: 0.25rem; box-shadow: var(--shadow-surface); }
  .box.over, .peg.over { box-shadow: 0 0.9rem 2.1rem rgba(0, 0, 0, 0.45), inset 0 0 0 0.25rem var(--chalk); }
  .box.over.no { box-shadow: 0 0.9rem 2.1rem rgba(0, 0, 0, 0.45), inset 0 0 0 0.25rem var(--refuse); }
  .box.ground, .box.side { flex: 1; }
  /* while a surface is being laid down (inventory/arrival.ts sets --held from 1 to 0) its shadow is the wide one of a
     thing held above the bench; at rest --held is unset and this draws nothing */
  .box::after, .worn::after { content: ""; position: absolute; inset: 0; border-radius: inherit; box-shadow: var(--shadow-held); opacity: var(--held, 0); pointer-events: none; }

  /* each place has its own cloth */
  .pockets { outline: 0.125rem dashed rgba(226, 170, 84, 0.8); outline-offset: -0.55rem; }

  header { display: flex; align-items: center; gap: 0.75rem; margin-bottom: 0.5rem; position: relative; z-index: 3; }
  header span { color: var(--chalk); font-size: 0.8rem; white-space: nowrap; text-shadow: 0 1px 2px rgba(0, 0, 0, 0.6); }
  /* a tailor's tape: one stretch per thing, as long as the room it takes */
  .tape { flex: 1; height: 0.85rem; display: flex; gap: 2px; background: rgba(0, 0, 0, 0.3); padding: 2px; border-radius: 2px; min-width: 3rem; }
  .tape i { background: var(--tape); border-radius: 1px; }
  .tape b { background: repeating-linear-gradient(90deg, rgba(255, 255, 255, 0.22) 0 1px, transparent 1px 0.5rem); }

  ul { list-style: none; margin: 0; padding: 0; }
  .scroll { display: flex; flex-wrap: wrap; gap: 0.35rem 0.6rem; align-content: flex-start; min-height: 6.6rem; overflow-y: auto; scrollbar-width: thin; scrollbar-color: rgba(243, 236, 214, 0.5) transparent; }
  .item { height: 6.6rem; display: flex; align-items: flex-end; justify-content: center; cursor: grab; touch-action: none; border-radius: 0.2rem; }
  .item:hover { background: rgba(255, 255, 255, 0.08); }
  .item.lifted { cursor: grabbing; }
  .item span, .item em { position: relative; z-index: 3; max-width: 100%; font: 600 0.72rem/1.15 var(--hand); font-style: normal; color: var(--ink); background: rgba(233, 223, 195, 0.94); padding: 0.2rem 0.45rem 0.12rem; box-shadow: 0 1px 1px rgba(0, 0, 0, 0.35); text-align: center; pointer-events: none; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .item small { display: block; font: 400 0.66rem/1.1 var(--plain); color: var(--ink-soft); overflow: hidden; text-overflow: ellipsis; }
  .item em { background: var(--refuse); color: var(--on-refuse); white-space: normal; }
  .item .doing { color: var(--ink-soft); }
  .empty { color: rgba(243, 236, 214, 0.8); font-size: 0.82rem; align-self: center; padding: 0.4rem 0.2rem; }

  /* what you wear: one peg per place on the body */
  .worn { position: relative; padding: 0.9rem 1rem; border-radius: 0.25rem; box-shadow: var(--shadow-surface); }
  .gear { display: flex; flex-wrap: wrap; gap: 0.5rem; }
  .peg { position: relative; width: 5.5rem; height: 6.9rem; border-radius: 0.2rem; background: rgba(0, 0, 0, 0.16); box-shadow: inset 0 0 0 1px rgba(243, 236, 214, 0.28); }
  .peg > ul { height: 100%; }
  .peg .item { height: 100%; align-items: flex-start; }
  .peg .item span, .peg .item em { margin-top: 0.3rem; font-size: 0.62rem; }
  .peg .item span { display: none; } /* the peg's own label names the place; the item's name is on its card */
  .peg :global(h3) { position: absolute; left: 50%; bottom: 0.3rem; transform: translateX(-50%) rotate(-1deg); font-size: 0.68rem; padding: 0.22rem 0.5rem 0.18rem; z-index: 3; pointer-events: none; }

  /* the casualty card: wounds are circled in red pencil on the body they are on, bleeding is written across the feet */
  .worn { display: grid; grid-template-columns: 14.4rem 1fr; gap: 0.9rem 1rem; align-items: start; }
  .chart { grid-row: 1; grid-column: 1; position: relative; margin: 0; width: 14.4rem; aspect-ratio: 530 / 760; background: center / 100% 100% no-repeat; transform: rotate(-1.2deg); filter: drop-shadow(0 0.25rem 0.4rem rgba(0, 0, 0, 0.5)); }
  .wound { position: absolute; width: 2.5rem; height: 2.3rem; margin: -1.15rem 0 0 -1.25rem; display: grid; place-items: center; font: 700 1.15rem/1 var(--hand); color: var(--pencil); border: 0.17rem solid var(--pencil); border-radius: 48% 52% 46% 54% / 55% 45% 55% 45%; transform: rotate(-9deg); background: rgba(179, 38, 30, 0.12); }
  .wound i { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); }
  .bleed { position: absolute; left: 50%; bottom: 7%; transform: translateX(-50%) rotate(-4deg); white-space: nowrap; font: 700 1.05rem/1 var(--hand); color: var(--pencil); padding: 0.25rem 0.55rem 0.15rem; border: 0.17rem solid var(--pencil); border-radius: 0.2rem; background: rgba(233, 223, 195, 0.85); }
  .gear { grid-row: 1; grid-column: 2; }
  .needs { grid-column: 1 / -1; display: grid; grid-template-columns: 1fr 1fr; gap: 0.45rem 0.7rem; align-items: center; }
  .card { position: fixed; z-index: 5; transform: translate(1rem, 1.2rem); max-width: 17rem; background: var(--paper); color: var(--ink); padding: 0.6rem 0.75rem; border-radius: 0.2rem; box-shadow: 0 0.4rem 1.2rem rgba(0, 0, 0, 0.5); pointer-events: none; font-size: 0.8rem; line-height: 1.35; }
  .card strong { display: block; font-size: 0.92rem; }
  .card span { color: var(--ink-soft); }
  .card p { margin: 0.35rem 0 0; }

  .veil { position: fixed; inset: 0; z-index: 5; }
  menu { position: fixed; z-index: 6; margin: 0; padding: 0.3rem; list-style: none; min-width: 11rem; background: var(--paper); border-radius: 0.2rem; box-shadow: 0 0.5rem 1.5rem rgba(0, 0, 0, 0.55); }
  menu .title { font: 600 0.78rem/1 var(--hand); color: var(--ink-soft); padding: 0.4rem 0.6rem 0.45rem; }
  menu button { width: 100%; text-align: left; border: 0; background: none; padding: 0.5rem 0.6rem; font-size: 0.88rem; border-radius: 0.15rem; cursor: pointer; }
  menu button.first { font-weight: 600; }
  menu button:hover { background: var(--ink); color: var(--chalk); }
</style>
