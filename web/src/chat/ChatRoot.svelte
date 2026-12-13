<script lang="ts">
  // The chat page as the game runs it (chat/web/index.html, in a browser only as large as the chat's corner of the
  // screen): it shows what chat/client/webchat.lua tells it and says what the player typed. It never fades or hides
  // anything itself: Lua fades the drawn layer when the chat has been quiet, which costs this page no repaint.
  import { onMount } from "svelte";
  import { listen, send, start } from "../bridge/host";
  import Chat from "./Chat.svelte";
  import type { Channel, ChatView, Line } from "./types";

  const KEEP = 120; // lines of scrollback
  let view = $state<ChatView | null>(null);
  let lines = $state<Line[]>([]);
  let open = $state(false);
  let members = $state<{ query: string; names: string[] }>();
  let players = $state<string[]>([]);

  // Lua's JSON writer cannot tell an empty list from an empty table and leaves out what is nil
  const list = <T,>(v: unknown): T[] => (Array.isArray(v) ? (v as T[]) : []);
  const now = () => new Date().toTimeString().slice(0, 5);
  const line = (l: Line): Line => ({ ...l, id: Number(l.id) || 0, text: String(l.text ?? ""), parts: l.parts ? list(l.parts) : undefined, time: l.time ?? now() });
  function tidy(v: ChatView): ChatView {
    return {
      unit: Math.max(0.5, Math.min(4, Number(v?.unit) || 1)),
      channel: v?.channel ?? "global",
      channels: list(v?.channels),
      commands: list<ChatView["commands"][number]>(v?.commands).map((c) => ({ ...c, params: list<NonNullable<typeof c.params>[number]>(c.params).map((p) => ({ ...p, choices: p.choices ? list<string>(p.choices) : undefined })) })),
      lines: list<Line>(v?.lines).map(line),
      texts: v?.texts && !Array.isArray(v.texts) ? v.texts : {},
    };
  }

  onMount(() => {
    const stop = listen((m) => {
      if (m.t === "key") return void (m.key === "escape" && close());
      if (m.screen !== "chat") return;
      if (m.t === "open" || m.t === "update") {
        view = tidy(m.data);
        document.documentElement.style.fontSize = `${16 * view.unit}px`;
        if (!lines.length) lines = view.lines; // a page that has just loaded
      } else if (m.t === "event" && m.name === "line") lines = [...lines.slice(1 - KEEP), line(m.data)];
      else if (m.t === "event" && m.name === "translated") lines = lines.map((l) => (l.id === m.data.id ? { ...l, tr: { text: String(m.data.text), from: String(m.data.from ?? "") } } : l));
      else if (m.t === "event" && m.name === "cleared") lines = [];
      else if (m.t === "event" && m.name === "members" && open)
        members = { query: m.data.query, names: list<string>(m.data.names) };
      else if (m.t === "event" && m.name === "input") {
        members = undefined;
        open = !!m.data.on;
        if (m.data.players) players = list(m.data.players);
      }
    });
    start();
    return stop;
  });

  function close() {
    if (!open) return;
    open = false;
    send({ t: "action", screen: "chat", action: "closed", args: {} });
  }
</script>

{#if view}
  <Chat
    {lines}
    {open}
    {players}
    {members}
    onlookup={(query) => send({ t: "action", screen: "chat", action: "members", args: { query } })}
    channel={view.channel}
    channels={view.channels}
    commands={view.commands}
    t={(key) => view?.texts[key] ?? key}
    onsend={(text) => send({ t: "action", screen: "chat", action: "send", args: { text } })}
    onchannel={(id: Channel) => send({ t: "action", screen: "chat", action: "channel", args: { id } })}
    onclose={close}
  />
{/if}

<style>
  :global(html, body) { margin: 0; height: 100%; overflow: hidden; background: transparent; }
</style>
