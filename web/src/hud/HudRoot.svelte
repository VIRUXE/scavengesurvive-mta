<script lang="ts">
  // The HUD page as the game runs it (hud/web/index.html, in a browser 26rem wide and as tall as the screen, at its
  // right edge): it shows what hud/client/main.lua tells it and says only where its parts lie (for the tutorial's
  // pointers). Lua fades the drawn layer in and out (dead, hidden, staff spectating); the page never does.
  //
  // Every repaint of a passive page uploads its whole texture, so a view equal to the one showing changes nothing at
  // all, and the timed slips (a new area, a skill gained) end completely when their time is up.
  import { onMount, tick } from "svelte";
  import { listen, send, start } from "../bridge/host";
  import type { Rect } from "../bridge/protocol";
  import Hud from "./Hud.svelte";
  import type { HeldView, HudView, KeyView, MeterView, SkillView, StampView } from "./types";

  const AREA_MS = 4000; // a new zone's name stays this long
  const SKILL_MS = 5000; // a "+skill" slip stays this long

  let view = $state.raw<HudView | null>(null); // replaced whole, never changed in place (and compared by identity below)
  let shown = ""; // the JSON of the view showing
  let area = $state<{ name: string; n: number } | null>(null);
  let skill = $state<{ name: string; n: number } | null>(null);
  let areaTimer = 0;
  let skillTimer = 0;
  let seq = 0;
  let laid = ""; // the last layout sent
  // one bad view must not take the strip down: the last view drawn without an error stays showing, and the first error
  // goes to the game log
  let good: HudView | null = null;
  let errors = 0;
  let told = false;
  let retry: (() => void) | null = null; // the boundary's reset, while it shows nothing

  // Lua's JSON writer cannot tell an empty list from an empty table and leaves out what is nil, and numbers may come as
  // strings: nothing is taken on trust (web/src/hud/types.ts says what may arrive how).
  const list = <T,>(v: unknown): T[] => (Array.isArray(v) ? (v as T[]).filter((x) => x !== null && typeof x === "object") : []);
  const str = (v: unknown) => (v === undefined || v === null || v === false ? "" : String(v));
  const num = (v: unknown, lo: number, hi: number) => Math.max(lo, Math.min(hi, Number(v) || 0));
  const TONES = new Set(["ok", "warn", "bad"]);
  const tone = (v: unknown) => (TONES.has(v as string) ? (v as MeterView["tone"]) : "ok");

  function held(v: unknown): HeldView | null {
    const h = v as HeldView | null | undefined;
    if (!h || typeof h !== "object" || !h.uname) return null;
    const out: HeldView = { uname: str(h.uname), name: str(h.name) };
    if (h.ammo && typeof h.ammo === "object") out.ammo = { clip: Math.max(0, Math.round(Number(h.ammo.clip) || 0)), reserve: Math.max(0, Math.round(Number(h.ammo.reserve) || 0)) };
    return out;
  }

  function tidy(v: HudView): HudView {
    const voice = (v?.voice ?? {}) as Partial<HudView["voice"]>;
    const tx = voice.transmitting;
    return {
      unit: num(v?.unit || 1, 0.5, 4),
      held: held(v?.held),
      meters: list<MeterView>(v?.meters).map((m) => ({ id: m.id, label: str(m.label), value: num(m.value, 0, 100), tone: tone(m.tone) })),
      stamps: list<StampView>(v?.stamps).map((s) => ({ label: str(s.label), tone: tone(s.tone) })),
      clock: str(v?.clock),
      combat: !!v?.combat,
      keys: list<KeyView>(v?.keys).map((k) => ({ key: str(k.key), text: str(k.text) })),
      voice: {
        talking: (Array.isArray(voice.talking) ? voice.talking : []).map(str).filter(Boolean),
        transmitting: tx && typeof tx === "object" && tx.label ? (tx.tone === "bad" ? { label: str(tx.label), tone: "bad" } : { label: str(tx.label) }) : null,
      },
      skills: list<SkillView>(v?.skills).map((s) => ({ name: str(s.name), value: num(s.value, 0, 1) })),
      vehicle: v?.vehicle && typeof v.vehicle === "object" && v.vehicle.name ? { name: str(v.vehicle.name) } : null,
      url: str(v?.url),
      texts: v?.texts && typeof v.texts === "object" && !Array.isArray(v.texts) ? v.texts : {},
    };
  }

  function fault(e: unknown) {
    errors++;
    if (told) return;
    told = true;
    send({ t: "error", text: `hud view: ${e instanceof Error ? (e.stack ?? e.message) : String(e)}`.slice(0, 300) });
  }

  function show(v: HudView) {
    let next: HudView;
    try {
      next = tidy(v);
    } catch (e) {
      return fault(e);
    }
    const json = JSON.stringify(next);
    if (json === shown) return; // nothing changed: nothing is touched, nothing is painted
    shown = json;
    if (!view || view.unit !== next.unit) document.documentElement.style.fontSize = `${16 * next.unit}px`;
    view = next;
    const r = retry; // the strip showed nothing after an error: this view gets a fresh try
    retry = null;
    r?.();
    const before = errors;
    tick().then(() => {
      if (errors === before && view === next) good = next;
    });
  }

  // an error while drawing a view: back to the last good one (or nothing, if that one is the one that failed)
  function failed(e: unknown, reset: () => void) {
    fault(e);
    const back = good && good !== view ? good : null;
    queueMicrotask(() => {
      view = back;
      shown = back ? JSON.stringify(back) : "";
      if (back) reset();
      else retry = reset;
    });
  }

  function layout(rects: { held?: Rect; meters?: Rect; keys?: Rect }) {
    const json = JSON.stringify(rects);
    if (json === laid) return;
    laid = json;
    send({ t: "action", screen: "hud", action: "layout", args: rects });
  }

  onMount(() => {
    const stop = listen((m) => {
      if (m.t === "key" || m.screen !== "hud") return;
      if (m.t === "open" || m.t === "update") show(m.data);
      else if (m.t === "event" && m.name === "area") {
        const name = str(m.data?.name);
        clearTimeout(areaTimer);
        area = name ? { name, n: ++seq } : null;
        if (name) areaTimer = window.setTimeout(() => (area = null), AREA_MS);
      } else if (m.t === "event" && m.name === "skill") {
        const name = str(m.data?.name);
        clearTimeout(skillTimer);
        skill = name ? { name, n: ++seq } : null;
        if (name) skillTimer = window.setTimeout(() => (skill = null), SKILL_MS);
      }
    });
    start();
    return () => {
      stop();
      clearTimeout(areaTimer);
      clearTimeout(skillTimer);
    };
  });
</script>

<svelte:boundary onerror={failed}>
  {#if view}
    <Hud {view} {area} {skill} onlayout={layout} />
  {/if}
</svelte:boundary>

<style>
  :global(html, body) { margin: 0; height: 100%; overflow: hidden; background: transparent; }
</style>
