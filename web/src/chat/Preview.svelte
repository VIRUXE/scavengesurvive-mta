<script lang="ts">
  // The stand-in game around the chat: a world behind, a conversation that keeps arriving, the chat key,
  // and what Lua would do to the drawn layer (fading it out after a quiet while costs the page no repaint).
  import { onMount } from "svelte";
  import Chat from "./Chat.svelte";
  import { COMMANDS, PLAYERS, SCRIPT, text } from "./mockchat";
  import type { Channel, Line } from "./types";

  const QUIET_MS = 14000; // with no new line for this long the idle chat is put away
  const q = new URLSearchParams(location.search);

  let light = $state<"day" | "night" | "glare">("day");
  let plainText = $state(false);
  let staff = $state(q.has("staff"));
  let playing = $state(true);
  let open = $state(false);
  let channel = $state<Channel>("global");
  let lines = $state<Line[]>([]);
  let away = $state(false);
  let seq = 0;
  let at = 0;
  let quiet = 0;

  const channels = $derived([
    { id: "local" as Channel, label: "Near", hint: "Say it to the players near you" },
    { id: "global" as Channel, label: "All", hint: "Say it to everyone" },
    { id: "radio" as Channel, label: "107.50", hint: "Say it on your radio" },
    ...(staff ? [{ id: "staff" as Channel, label: "Staff", hint: "Say it to the staff" }] : []),
  ]);
  const commands = $derived(COMMANDS.filter((c) => staff || !c.staff));

  function fit() {
    // chat is read all the time: its type never goes below about 13 px, however small the screen
    const unit = Math.max(0.82, Math.min(3, Math.min(window.innerHeight / 1080, window.innerWidth / 1700)));
    document.documentElement.style.fontSize = `${16 * unit}px`;
  }
  fit();

  const now = () => new Date().toTimeString().slice(0, 5);
  // the mock writes a line's distance or frequency in `where`; the game sends the channel's word and the distance apart
  const WORD: Record<string, string> = { local: "Near", me: "Near", global: "All", staff: "Staff", discord: "Discord", motd: "Message of the day" };
  function add(l: Omit<Line, "id" | "time">) {
    const near = l.kind === "local" || l.kind === "me";
    const line: Line = { ...l, where: l.kind === "radio" ? l.where : WORD[l.kind], far: near ? l.where : undefined, id: ++seq, time: now() };
    lines = [...lines.slice(-119), line];
    away = false;
    clearTimeout(quiet);
    quiet = window.setTimeout(() => (away = true), QUIET_MS);
    return line.id;
  }

  function play() {
    if (!playing) return;
    const { wait, trAfter, ...l } = SCRIPT[at % SCRIPT.length];
    at++;
    setTimeout(() => {
      if (!playing) return;
      // a translation comes a moment after its line, as the translator answers
      const id = add(trAfter ? { ...l, tr: undefined } : l);
      if (trAfter && l.tr) setTimeout(() => (lines = lines.map((x) => (x.id === id ? { ...x, tr: l.tr } : x))), 900);
      play();
    }, wait);
  }

  let said = 0;
  function send(text: string) {
    let to = channel;
    const m = text.match(/^\/(\w+)\s*(.*)$/);
    if (m) {
      const [, cmd, rest] = m;
      const mode = ({ l: "local", local: "local", g: "global", global: "global", r: "radio" } as Record<string, Channel>)[cmd];
      if (mode && !rest) return void (channel = mode);
      if (cmd === "me") return void add({ kind: "me", name: "You", where: "0 m", text: rest });
      if (!mode) return void add({ kind: "notice", text: commands.some((c) => c.name === cmd) ? `(preview) /${cmd} would run here` : `There is no /${cmd} command. /help lists them.`, tone: commands.some((c) => c.name === cmd) ? undefined : "bad" });
      to = mode;
      text = rest;
    }
    const where = to === "radio" ? "107.50" : to === "local" ? "0 m" : undefined;
    add({ kind: to, name: "You", where, text, note: to === "local" && said++ === 0 ? "No one nearby saw this. The All tab talks to everyone." : undefined });
  }

  onMount(() => {
    window.addEventListener("resize", fit);
    play();
    return () => window.removeEventListener("resize", fit);
  });

  function key(e: KeyboardEvent) {
    if (open) return;
    if (e.key === "t" || e.key === "T" || e.key === "Enter") {
      e.preventDefault();
      open = true;
      away = false;
    } else if (e.key === "/") open = true;
  }
</script>

<svelte:window onkeydown={key} />

<div class="world {light}"></div>
<div class="layer" class:away={away && !open}>
  <Chat players={PLAYERS} {lines} {open} {channel} {channels} {commands} {plainText} t={text} onsend={send} onchannel={(c) => (channel = c)} onclose={() => (open = false)} />
</div>

<aside>
  <strong>Chat (preview only)</strong>
  <div>
    {#each ["day", "night", "glare"] as const as l}<button class:on={light === l} onclick={() => (light = l)}>{l}</button>{/each}
  </div>
  <div>
    <button class:on={plainText} onclick={() => (plainText = !plainText)}>plain message text</button>
    <button class:on={staff} onclick={() => (staff = !staff)}>staff</button>
    <button class:on={playing} onclick={() => ((playing = !playing), playing && play())}>conversation</button>
  </div>
  <p>T or Enter writes, / starts a command (Tab or Space lays it out, Tab or Space moves to the next box, Backspace goes back), Tab changes channel, Up recalls, PgUp scrolls, Esc puts it away. Idle, it leaves after {QUIET_MS / 1000} s without a line.</p>
</aside>

<style>
  :global(html, body) { margin: 0; height: 100%; overflow: hidden; background: #000; }
  .world { position: fixed; inset: 0; background: #20241c url(/proto/backdrop.webp) center/cover; }
  .world.night { filter: brightness(0.35) saturate(0.7); }
  .world.glare { filter: brightness(1.7) contrast(0.8) saturate(0.6); }
  .layer { transition: opacity 600ms ease-in; }
  .layer.away { opacity: 0; }
  aside { position: fixed; right: 12px; bottom: 12px; width: 330px; background: #111c; color: #ddd; font: 12px/1.4 system-ui; padding: 10px 12px; border-radius: 6px; }
  aside div { display: flex; gap: 4px; margin-top: 6px; flex-wrap: wrap; }
  aside button { border: 1px solid #555; background: #222; color: #ccc; padding: 3px 8px; border-radius: 4px; cursor: pointer; }
  aside button.on { background: #ddd; color: #111; }
  aside p { margin: 8px 0 0; color: #aaa; }
</style>
