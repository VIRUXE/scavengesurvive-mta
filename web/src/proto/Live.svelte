<script lang="ts">
  import { onMount } from "svelte";
  import { Stage, type Item, type Look } from "./stage";

  let { items }: { items: Item[] } = $props();

  const looks: { id: Look; name: string }[] = [
    { id: "ink", name: "Cover art" },
    { id: "flat", name: "Flat-lay" },
    { id: "sign", name: "Sign" },
  ];
  let look = $state<Look>("ink");
  let picked = $state(0);
  let frames = $state(0);
  let lastSecond = $state(0);
  let stills = $state<Record<string, string>>({});
  let stillsMs = $state(0);
  let carrying = $state<Item | null>(null);
  let carryAt = $state({ x: 0, y: 0 });

  let mainCanvas: HTMLCanvasElement;
  let carryCanvas: HTMLCanvasElement;
  let main: Stage;
  let carry: Stage;
  let camera: Stage; // off screen, makes the icons
  let stamps: number[] = [];

  onMount(() => {
    main = new Stage(mainCanvas);
    main.onFrame = (n) => {
      frames = n;
      stamps.push(performance.now());
    };
    main.resize(560);
    carry = new Stage(carryCanvas);
    carry.resize(220);
    camera = new Stage(document.createElement("canvas"));
    camera.resize(128, 1);
    const tick = setInterval(() => {
      const now = performance.now();
      stamps = stamps.filter((t) => now - t < 1000);
      lastSecond = stamps.length;
    }, 250);
    return () => {
      clearInterval(tick);
      main.dispose();
      carry.dispose();
      camera.dispose();
    };
  });

  $effect(() => {
    const it = items[picked];
    const l = look;
    main?.show(it, l);
  });

  $effect(() => {
    const l = look;
    if (!camera) return;
    let stale = false;
    (async () => {
      const started = performance.now();
      const made: Record<string, string> = {};
      for (const it of items) {
        made[it.uname] = await camera.still(it, l);
        if (stale) return;
      }
      stills = made;
      stillsMs = Math.round(performance.now() - started);
    })();
    return () => (stale = true);
  });

  // turning the big model
  let turning = false;
  function turnStart(e: PointerEvent) {
    turning = true;
    mainCanvas.setPointerCapture(e.pointerId);
  }
  function turnMove(e: PointerEvent) {
    if (turning) main.turn(e.movementX * 0.011, e.movementY * 0.011);
  }

  // carrying an icon: it becomes the live model and leans into the movement
  let lean = { x: 0, y: 0 };
  let settle = 0;
  function carryStart(e: PointerEvent, it: Item) {
    carrying = it;
    carryAt = { x: e.clientX, y: e.clientY };
    lean = { x: 0, y: 0 };
    carry.show(it, look).then(() => carry.tilt(look === "ink" ? -0.5 : 0, look === "ink" ? 0.62 : 0));
    window.addEventListener("pointermove", carryMove);
    window.addEventListener("pointerup", carryEnd, { once: true });
  }
  function carryMove(e: PointerEvent) {
    carryAt = { x: e.clientX, y: e.clientY };
    lean.x = Math.max(-0.7, Math.min(0.7, lean.x + e.movementY * 0.012));
    lean.y = Math.max(-0.7, Math.min(0.7, lean.y + e.movementX * 0.012));
    if (!settle) settle = requestAnimationFrame(relax);
  }
  function relax() {
    settle = 0;
    lean.x *= 0.86;
    lean.y *= 0.86;
    const base = look === "ink" ? { x: -0.5, y: 0.62 } : { x: 0, y: 0 };
    carry.tilt(base.x + lean.x, base.y + lean.y);
    if (carrying && Math.abs(lean.x) + Math.abs(lean.y) > 0.004) settle = requestAnimationFrame(relax);
  }
  function carryEnd() {
    window.removeEventListener("pointermove", carryMove);
    carrying = null;
  }
</script>

<section>
  <div class="head">
    <h2>Drawn live by Three.js</h2>
    <p>
      The real models, shaded in the browser. Drag the big one to turn it. Press and drag an icon on the right: it
      becomes a live model that leans into your hand.
    </p>
    <div class="looks" role="group" aria-label="Look">
      {#each looks as l}
        <button class:on={look === l.id} onclick={() => (look = l.id)}>{l.name}</button>
      {/each}
    </div>
  </div>

  <div class="cols">
    <div class="viewer {look}">
      <canvas
        bind:this={mainCanvas}
        onpointerdown={turnStart}
        onpointermove={turnMove}
        onpointerup={() => (turning = false)}
        aria-label="{items[picked].name}, drag to turn"
      ></canvas>
      <strong>{items[picked].name}</strong>
      <dl>
        <div><dt>Frames drawn</dt><dd>{frames}</dd></div>
        <div><dt>In the last second</dt><dd>{lastSecond}</dd></div>
      </dl>
    </div>

    <div class="side">
      <p class="note">
        These {items.length} icons were photographed from the models by the browser in {stillsMs} ms, no Blender involved.
      </p>
      <ul class="stills {look}">
        {#each items as it, i}
          <li>
            <button
              class:on={picked === i}
              onclick={() => (picked = i)}
              onpointerdown={(e) => carryStart(e, it)}
              title={it.name}
            >
              {#if stills[it.uname]}<img src={stills[it.uname]} alt={it.name} draggable="false" />{/if}
            </button>
          </li>
        {/each}
      </ul>
    </div>
  </div>

  <canvas
    class="carry"
    class:shown={carrying}
    bind:this={carryCanvas}
    style="left: {carryAt.x}px; top: {carryAt.y}px"
  ></canvas>
</section>

<style>
  section { margin-top: 56px; }
  .head { display: grid; grid-template-columns: 1fr auto; gap: 4px 24px; align-items: end; margin-bottom: 18px; }
  h2 { font: 400 34px/1 "Bebas Neue", Impact, sans-serif; margin: 0; }
  .head p { grid-column: 1; margin: 0; color: var(--ink-soft); font-size: 15px; max-width: 70ch; }
  .looks { grid-column: 2; grid-row: 1 / span 2; display: flex; border: 2px solid var(--ink); border-radius: 6px; overflow: hidden; }
  .looks button { border: 0; background: none; padding: 8px 16px; cursor: pointer; }
  .looks button + button { border-left: 2px solid var(--ink); }
  .looks button.on { background: var(--ink); color: var(--paper); }
  button:focus-visible { outline: 3px solid var(--ember); outline-offset: -3px; }

  .cols { display: grid; grid-template-columns: 560px 1fr; gap: 28px; align-items: start; }
  .viewer { position: relative; width: 560px; height: 560px; }
  .viewer canvas { width: 560px; height: 560px; display: block; cursor: grab; touch-action: none; }
  .viewer canvas:active { cursor: grabbing; }
  .viewer strong { position: absolute; left: 18px; top: 16px; pointer-events: none; }
  .viewer dl { position: absolute; left: 18px; bottom: 14px; margin: 0; display: flex; gap: 22px; pointer-events: none; }
  .viewer dt { font-size: 12px; opacity: 0.8; }
  .viewer dd { margin: 0; font-size: 22px; font-variant-numeric: tabular-nums; }

  .viewer.ink { background: linear-gradient(168deg, #f6a53a 0%, #ee6a2c 52%, #b23a5e 100%); border: 4px solid #0d0a10; box-shadow: 8px 8px 0 #0d0a10; color: #0d0a10; }
  .viewer.ink strong { font: 400 34px/1 "Bebas Neue", Impact, sans-serif; color: #fff7e6; text-shadow: 3px 3px 0 #0d0a10; }
  .viewer.flat { background: #5d6650; box-shadow: inset 0 0 110px rgba(20, 24, 12, 0.55); color: #e9dfc3; }
  .viewer.flat strong { font: 600 16px/1 "Segoe Print", cursive; color: #2b2a22; background: #e9dfc3; padding: 6px 12px 5px; transform: rotate(-1.5deg); }
  .viewer.sign { background: #15603e; border-radius: 18px; box-shadow: inset 0 0 0 5px #15603e, inset 0 0 0 9px #f4f5f0; color: #f4f5f0; }
  .viewer.sign strong { font: 600 24px/1 Bahnschrift, sans-serif; left: 28px; top: 26px; }
  .viewer.sign dl { left: 28px; bottom: 24px; }

  .note { margin: 0 0 14px; color: var(--ink-soft); font-size: 15px; }
  .stills { list-style: none; margin: 0; padding: 14px; display: grid; grid-template-columns: repeat(auto-fill, 96px); gap: 10px; }
  .stills button { width: 96px; height: 96px; padding: 0; border: 2px solid transparent; background: none; cursor: grab; touch-action: none; }
  .stills img { width: 100%; height: 100%; display: block; pointer-events: none; }
  .stills.ink { background: #f3b257; }
  .stills.flat { background: #5d6650; }
  .stills.sign { background: #15603e; border-radius: 12px; }
  .stills button.on { border-color: var(--ink); background: rgba(255, 255, 255, 0.22); }
  .stills.flat button.on, .stills.sign button.on { border-color: #f4f5f0; }

  .carry { position: fixed; width: 220px; height: 220px; margin: -110px 0 0 -110px; pointer-events: none; display: none; z-index: 10; }
  .carry.shown { display: block; }

  @media (max-width: 900px) {
    .head { grid-template-columns: 1fr; }
    .looks { grid-column: 1; grid-row: auto; justify-self: start; margin-top: 10px; }
    .cols { grid-template-columns: 1fr; }
    .viewer, .viewer canvas { width: 100%; height: auto; aspect-ratio: 1; }
    .stills { grid-template-columns: repeat(auto-fill, 72px); }
    .stills button { width: 72px; height: 72px; }
  }
</style>
