<script lang="ts">
  // The stand-in game around the dashboard page: a screen of the chosen size with a plain dusk road behind, the page's
  // browser sized and placed as Lua's rect places it, and the view Lua would send every 33 ms (only when it changed),
  // built by mockdash.ts from the controls. Every control can also be set from the URL, so a headless screenshot is
  // deterministic (see preview.ts), and from a script through window.mockDash.
  import { onMount } from "svelte";
  import { DESIGN_NAMES, LAMP_KEYS, type DashLayout, type DesignName, type LampKey } from "./types";
  import { createMock, defaults, luaish, placeFor, type CrankCode, type Look, type MockState } from "./mockdash";

  const q = new URLSearchParams(location.search);
  const s = $state<MockState>(defaults());
  const numOf = (k: string) => (q.has(k) ? Number(q.get(k)) : undefined);
  const flag = (k: string) => (q.has(k) ? q.get(k) !== "0" && q.get(k) !== "false" : undefined);

  function fromUrl() {
    if (q.has("design")) s.design = q.get("design") as DesignName;
    const screen = q.get("screen")?.split("x").map(Number);
    if (screen && screen[0] > 0 && screen[1] > 0) [s.screenW, s.screenH] = screen;
    const nums: [string, keyof MockState][] = [
      ["speed", "speed"], ["rpm", "rpm"], ["fuel", "fuel"], ["volts", "volts"], ["glow", "glow"], ["pitch", "pitch"], ["roll", "roll"],
      ["heading", "heading"], ["alt", "altitude"], ["climb", "climb"], ["rotor", "rotor"], ["gear", "gear"], ["heat", "heat"],
      ["freq", "freq"], ["quality", "quality"], ["spark", "spark"], ["join", "join"], ["sway", "sway"], ["top", "topKmh"], ["vehicle", "vehicle"],
    ];
    for (const [k, field] of nums) if (numOf(k) !== undefined) (s as Record<string, unknown>)[field] = numOf(k);
    const flags: [string, keyof MockState][] = [
      ["powered", "powered"], ["engine", "engine"], ["lights", "lights"], ["locked", "locked"], ["handbrake", "handbrake"], ["bulb", "bulb"],
      ["armed", "armed"], ["radioOn", "radioOn"], ["tx", "tx"], ["throttle", "throttle"], ["brake", "brake"], ["gearDown", "gearDown"],
    ];
    for (const [k, field] of flags) if (flag(k) !== undefined) (s as Record<string, unknown>)[field] = flag(k);
    if (q.has("radio")) s.radioKind = q.get("radio") === "none" ? "" : q.get("radio")!;
    if (q.has("ign")) s.ign = q.get("ign") as Look;
    if (q.has("key")) s.keyPos = q.get("key") as MockState["keyPos"];
    if (q.has("tool")) s.tool = q.get("tool") as MockState["tool"];
    for (const k of (q.get("lamps") ?? "").split(",").filter(Boolean)) s.lamps[k as LampKey] = true;
    if (s.engine) s.powered = true;
  }
  fromUrl();

  const mock = createMock(s);
  let frame: HTMLIFrameElement;
  let ready = false;
  let sent = "";
  let raw = $state(true);
  let panel = $state(!q.has("bare"));
  let layout = $state<DashLayout | null>(null);
  let frames = $state(0);
  let fit = $state(1);
  const place = $derived(placeFor(s.screenW, s.screenH));

  function deliver(t: "open" | "update") {
    const w = frame?.contentWindow as (Window & { webui?: { receive: (j: string) => void } }) | null;
    if (!ready || !w?.webui) return;
    const v = mock.tick(performance.now());
    const data = raw ? luaish(v) : v;
    const json = JSON.stringify(data);
    if (t === "update" && json === sent) return; // Lua sends only a view that differs
    sent = json;
    w.webui.receive(JSON.stringify([{ t, screen: "dash", data }]));
  }

  window.__fromPage = (json: string) => {
    const m = JSON.parse(json);
    if (m.t === "ready") {
      ready = true;
      deliver("open");
      if (q.has("crank")) mock.perform("crank", q.get("crank")!, performance.now());
      if (q.has("stall")) mock.perform("stall", q.get("stall")!, performance.now());
    } else if (m.t === "action" && m.action === "layout") layout = m.args;
    else if (m.t === "error") console.error("page:", m.text);
  };

  function resize() {
    fit = Math.min(1, window.innerWidth / s.screenW, window.innerHeight / s.screenH);
  }

  const crank = (code: CrankCode) => mock.perform("crank", code, performance.now());
  const stall = (code = "STALL") => mock.perform("stall", code, performance.now());

  onMount(() => {
    resize();
    window.addEventListener("resize", resize);
    const tick = setInterval(() => deliver("update"), 33);
    const look = setInterval(() => {
      frames = (frame?.contentWindow as (Window & { dash?: { frames: number } }) | null)?.dash?.frames ?? 0;
    }, 250);
    (window as unknown as { mockDash: object }).mockDash = {
      set: (o: Partial<MockState>) => {
        Object.assign(s, o);
        if (o.screenW || o.screenH) resize();
      },
      state: () => ({ ...s }),
      crank,
      stall,
      layout: () => layout,
      frames: () => (frame?.contentWindow as (Window & { dash?: { frames: number } }) | null)?.dash?.frames ?? 0,
    };
    return () => {
      window.removeEventListener("resize", resize);
      clearInterval(tick);
      clearInterval(look);
    };
  });

  $effect(() => {
    void s.screenW;
    void s.screenH;
    resize();
  });

  const LOOKS: Look[] = ["key", "empty", "wires", "forced"];
  const KINDS = ["", "classic", "car", "sports", "cb", "marine", "air", "dispatch"];
  const CRANKS: CrankCode[] = ["OK", "BATTERY_FLAT", "DAMAGED", "NO_FUEL", "STARTER_BAD", "SPARK", "ACC"];
  const SCREENS: [number, number][] = [[1366, 768], [1920, 1080], [2560, 1440], [3440, 1440], [3840, 2160], [1024, 768]];
</script>

<div class="screen" style="width: {s.screenW}px; height: {s.screenH}px; transform: scale({fit})">
  <div class="world" class:photo={q.get("world") === "backdrop"}>
    <i class="road"></i><i class="line"></i>
  </div>
  <iframe
    bind:this={frame}
    src={q.has("face") ? `dash.html?page&face=${q.get("face")}` : "dash.html?page"}
    title="dashboard"
    style="left: {place.left}px; top: {place.top}px; width: {place.width}px; height: {place.height}px"
  ></iframe>
  {#if layout?.radio && panel}
    <i class="box" style="left: {place.left + layout.radio.x}px; top: {place.top + layout.radio.y}px; width: {layout.radio.w}px; height: {layout.radio.h}px"></i>
  {/if}
</div>

{#if panel}
  <aside>
    <strong>Dashboard (preview only)</strong>
    <div>
      <select bind:value={s.design}>{#each DESIGN_NAMES as d (d)}<option value={d}>{d}</option>{/each}</select>
      <select onchange={(e) => ([s.screenW, s.screenH] = (e.currentTarget as HTMLSelectElement).value.split("x").map(Number))}>
        {#each SCREENS as [w, h] (w + "x" + h)}<option value="{w}x{h}" selected={s.screenW === w && s.screenH === h}>{w}x{h}</option>{/each}
      </select>
    </div>
    <div class="toggles">
      <button class:on={s.powered} onclick={() => (s.powered = !s.powered)}>powered (ACC)</button>
      <button class:on={s.engine} onclick={() => (s.engine = !s.engine)}>engine</button>
      <button class:on={s.lights} onclick={() => (s.lights = !s.lights)}>lights</button>
      <button class:on={s.locked} onclick={() => (s.locked = !s.locked)}>locked</button>
      <button class:on={s.handbrake} onclick={() => (s.handbrake = !s.handbrake)}>handbrake</button>
      <button class:on={s.bulb} onclick={() => (s.bulb = !s.bulb)}>bulb check</button>
      <button class:on={s.armed} onclick={() => (s.armed = !s.armed)}>armed</button>
      <button class:on={raw} onclick={() => (raw = !raw)}>Lua JSON</button>
    </div>
    <div class="toggles">
      {#each LAMP_KEYS as k (k)}<button class:on={s.lamps[k]} onclick={() => (s.lamps[k] = !s.lamps[k])}>{k}</button>{/each}
    </div>
    <label>speed <input type="range" min="0" max="320" step="1" bind:value={s.speed} /> {s.speed}</label>
    <label>rpm <input type="range" min="0" max="1" step="0.01" bind:value={s.rpm} /> {s.rpm}</label>
    <label>fuel <input type="range" min="0" max="1" step="0.01" bind:value={s.fuel} /> {s.fuel}</label>
    <label>volts <input type="range" min="0" max="1" step="0.01" value={s.volts ?? 0.55} oninput={(e) => (s.volts = Number((e.currentTarget as HTMLInputElement).value))} /> {s.volts ?? "auto"}</label>
    <label>glow <input type="range" min="0" max="1" step="0.01" value={s.glow ?? 1} oninput={(e) => (s.glow = Number((e.currentTarget as HTMLInputElement).value))} /> {s.glow ?? "auto"} <button onclick={() => (s.glow = null)}>auto</button></label>
    <label>heat <input type="range" min="0" max="1" step="0.01" bind:value={s.heat} /> {s.heat}</label>
    <label>pitch <input type="range" min="-60" max="60" step="0.5" bind:value={s.pitch} /> {s.pitch}</label>
    <label>roll <input type="range" min="-180" max="180" step="1" bind:value={s.roll} /> {s.roll}</label>
    <label>heading <input type="range" min="0" max="359" step="1" bind:value={s.heading} /> {s.heading}</label>
    <label>altitude <input type="range" min="0" max="12000" step="10" bind:value={s.altitude} /> {s.altitude}</label>
    <label>sway <input type="range" min="-12" max="12" step="0.5" bind:value={s.sway} /> {s.sway}</label>
    <div class="toggles">
      ignition {#each LOOKS as l (l)}<button class:on={s.ign === l} onclick={() => (s.ign = l)}>{l}</button>{/each}
    </div>
    <div class="toggles">
      radio {#each KINDS as k (k)}<button class:on={s.radioKind === k} onclick={() => (s.radioKind = k)}>{k || "none"}</button>{/each}
      <button class:on={s.radioOn} onclick={() => (s.radioOn = !s.radioOn)}>on</button>
      <button class:on={s.tx} onclick={() => (s.tx = !s.tx)}>tx</button>
    </div>
    <div class="toggles">
      crank {#each CRANKS as c (c)}<button onclick={() => crank(c)}>{c}</button>{/each}
      <button onclick={() => stall()}>stall</button>
    </div>
    <p>page {place.width} x {place.height} at {place.left}, {place.top}; px {place.px.toFixed(3)}, half {place.half.toFixed(1)}</p>
    <p>layout {JSON.stringify(layout)}; {frames} frames drawn</p>
  </aside>
{/if}

<style>
  :global(html, body) { margin: 0; height: 100%; overflow: hidden; background: #000; }
  .screen { position: fixed; left: 0; top: 0; transform-origin: 0 0; overflow: hidden; }
  /* a plain dusk road: the sky low and warm, the road going away to the horizon */
  .world { position: absolute; inset: 0; background: linear-gradient(#1b2236 0%, #3a3550 30%, #a4605a 47%, #d08a5c 50%, #2a2724 50.2%, #1d1b19 100%); }
  .world.photo { background: #20241c url(/proto/backdrop.webp) center/cover; }
  .world.photo i { display: none; }
  .road { position: absolute; left: 0; right: 0; top: 50.2%; bottom: 0; background: #34322f; clip-path: polygon(48% 0, 52% 0, 100% 100%, 0 100%); }
  .line { position: absolute; left: 0; right: 0; top: 50.2%; bottom: 0; background: repeating-linear-gradient(#c9b98a 0 6%, transparent 6% 12%); clip-path: polygon(49.9% 0, 50.1% 0, 50.8% 100%, 49.2% 100%); opacity: 0.7; }
  iframe { position: absolute; border: 0; background: transparent; color-scheme: normal; }
  .box { position: absolute; outline: 1px dashed #0ff; pointer-events: none; }
  aside { position: fixed; left: 12px; top: 12px; width: 380px; max-height: calc(100vh - 24px); overflow: auto; background: #111d; color: #ddd; font: 12px/1.4 system-ui; padding: 10px 12px; border-radius: 6px; }
  aside div { display: flex; gap: 4px; margin-top: 6px; flex-wrap: wrap; align-items: center; }
  aside label { display: flex; gap: 6px; align-items: center; margin-top: 4px; }
  aside label input { flex: 1; }
  aside button, aside select { border: 1px solid #555; background: #222; color: #ccc; padding: 2px 7px; border-radius: 4px; cursor: pointer; }
  aside button.on { background: #ddd; color: #111; }
  aside p { margin: 6px 0 0; color: #aaa; }
</style>
