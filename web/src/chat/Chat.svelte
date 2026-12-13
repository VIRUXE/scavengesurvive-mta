<script lang="ts">
  // The chat: every line is its own slip of paper lying on the world, and the paper says how the line reached you
  // (bright fresh paper: said beside you; plain paper: to everyone; the radio's dark label tape; a stamped slip:
  // staff, Discord; a strip off a printed roll: the game itself). Idle it shows the last few lines and draws nothing
  // until one arrives; open (the chat key) it shows the scrollback and the slip you write on.
  // A command is written as one box per parameter: the box being filled says what it is for and offers the players or
  // the words it takes.
  import { tick } from "svelte";
  import type { Channel, Command, Line, Param } from "./types";

  let {
    lines,
    open,
    channel,
    channels,
    commands,
    players,
    members,
    onlookup,
    plainText = false,
    t = (s: string) => s,
    onsend,
    onchannel,
    onclose,
  }: {
    lines: Line[];
    open: boolean;
    channel: Channel;
    channels: { id: Channel; label: string; hint: string }[];
    commands: Command[];
    players: string[];
    members?: { query: string; names: string[] };
    onlookup?: (query: string) => void;
    plainText?: boolean;
    t?: (key: string) => string; // a text of the page by its key (CHAT_TEXTS)
    onsend: (text: string) => void;
    onchannel: (c: Channel) => void;
    onclose: () => void;
  } = $props();

  const IDLE_LINES = 7;
  const MAX_CHOICES = 6;
  let draft = $state(""); // what is typed while no command is laid out
  let cmd = $state<Command | null>(null); // the command laid out as boxes
  let vals = $state<string[]>([]); // what each of its boxes holds
  let at = $state(0); // the box being filled
  let missing = $state(-1); // a box that must be filled before the command goes
  let pick = $state(0);
  let sent: string[] = [];
  let recall = -1;
  let input: HTMLInputElement | undefined = $state();
  let boxes: HTMLInputElement[] = $state([]);
  let scroller: HTMLElement | undefined = $state();
  let stuck = true; // the scrollback follows the newest line unless the player scrolled up

  const shown = $derived(open ? lines : lines.slice(-IDLE_LINES));
  // slips are a little crooked, each its own way, and never move (docs/ui-style.md rule 6)
  const tilt = (id: number) => (((id * 7919) % 17) / 16 - 0.5) * 1.5;
  const params = (c: Command | null | undefined): Param[] => c?.params ?? [];

  // a command name being typed: the commands that still match
  const naming = $derived(!cmd && draft.startsWith("/") && !draft.includes(" ") ? draft.slice(1).toLowerCase() : null);
  const matches = $derived(naming === null ? [] : commands.filter((c) => c.name.startsWith(naming)).slice(0, MAX_CHOICES));
  // a box being filled: what it offers, narrowed by what is typed in it
  const param = $derived(cmd ? params(cmd)[at] : undefined);
  // a box's fixed words are paper buttons, all of them in view (the one it holds marked); the players online follow
  // as rows, narrowed by what is typed
  const typed = $derived((vals[at] ?? "").toLowerCase());
  const chips = $derived.by(() => {
    const all = param?.choices ?? [];
    return all.some((c) => c.toLowerCase() === typed) ? all : all.filter((c) => c.toLowerCase().startsWith(typed));
  });
  const people = $derived(
    param?.kind === "player"
      ? players.filter((c) => c.toLowerCase().startsWith(typed) && c.toLowerCase() !== typed).slice(0, MAX_CHOICES)
      : [],
  );
  const offers = $derived([...chips, ...people]);
  let caret = $state(0);
  const mention = $derived(cmd || draft.startsWith("/") ? undefined : draft.slice(0, caret).match(/(?:^|\s)@([^\s@]*)$/)?.[1]);
  const query = $derived(open && channel === "global" ? mention?.match(/^(?:discord:)?([a-z0-9_.]{0,32})$/i)?.[1].toLowerCase() : undefined);
  $effect(() => {
    const prefix = query;
    if (prefix === undefined || !onlookup) return;
    const timer = setTimeout(() => onlookup?.(prefix), 300);
    return () => clearTimeout(timer);
  });
  const names = $derived.by(() => {
    if (mention === undefined) return [];
    const prefix = mention.toLowerCase();
    const online = players.filter((name) => name.toLowerCase().startsWith(prefix));
    const discord = query !== undefined && members?.query === query ? members.names : [];
    // Reserve half the menu for each source, lending unused rows to the other.
    const slots = Math.max(MAX_CHOICES / 2, MAX_CHOICES - discord.length);
    const local = online.slice(0, slots);
    return [...local, ...discord.slice(0, MAX_CHOICES - local.length).map((name) => "discord:" + name)];
  });
  function complete(name: string) {
    const before = draft.slice(0, caret - mention!.length) + name;
    const after = draft.slice(caret).replace(/^\S*/, "");
    const next = before + (after || " ");
    if (next.length > 240) return;
    draft = next;
    caret = before.length + 1;
    tick().then(() => input?.setSelectionRange(caret, caret));
  }
  const count = $derived(cmd ? offers.length : names.length || matches.length);
  $effect(() => {
    count;
    mention;
    const held = chips.findIndex((c) => c.toLowerCase() === typed);
    pick = Math.max(0, held);
  });

  $effect(() => {
    if (!open) {
      draft = "";
      cmd = null;
      missing = -1;
    }
  });
  // the keyboard goes to the box being filled, or to the slip
  $effect(() => {
    const n = at;
    const laid = !!cmd && params(cmd).length > 0;
    if (open) tick().then(() => (laid ? boxes[n] : input)?.focus());
  });
  $effect(() => {
    shown;
    tick().then(() => {
      if (scroller && (stuck || !open)) scroller.scrollTop = scroller.scrollHeight;
    });
  });

  function lay(c: Command) {
    if (!params(c).length) return void (draft = "/" + c.name);
    cmd = c;
    vals = params(c).map(() => "");
    at = 0;
    missing = -1;
    draft = "";
  }
  function unlay() {
    draft = "/" + cmd!.name;
    cmd = null;
  }
  function submit(text: string, recallable = true) {
    if (text) {
      if (recallable) sent.push(text);
      onsend(text);
    }
    recall = -1;
    stuck = true;
    onclose();
  }
  const cycle = (step: number) => (pick = (pick + step + count) % count);
  function scroll(e: KeyboardEvent) {
    if (e.key !== "PageUp" && e.key !== "PageDown") return false;
    e.preventDefault();
    scroller?.scrollBy(0, (e.key === "PageUp" ? -0.8 : 0.8) * scroller.clientHeight);
    return true;
  }

  // the slip: plain talk, or a command's name
  function key(e: KeyboardEvent) {
    e.stopPropagation();
    if (scroll(e)) return;
    const exact = naming !== null ? commands.find((c) => c.name === naming) : undefined;
    if (e.key === "Enter") {
      const chosen = exact ?? matches[pick];
      if (naming !== null && chosen) return params(chosen).some((p) => !p.optional) ? lay(chosen) : submit("/" + chosen.name);
      submit(draft.trim(), !draft.trim().startsWith("/"));
    } else if (e.key === "Escape") onclose();
    else if (e.key === " " && exact && params(exact).length) {
      e.preventDefault();
      lay(exact);
    } else if (e.key === "Tab") {
      e.preventDefault();
      if (names.length) complete(names[pick]);
      else if (mention !== undefined) return;
      else if (matches.length) lay(matches[pick]);
      else onchannel(channels[(channels.findIndex((c) => c.id === channel) + (e.shiftKey ? channels.length - 1 : 1)) % channels.length].id);
    } else if (e.key === "ArrowUp" || e.key === "ArrowDown") {
      e.preventDefault();
      const step = e.key === "ArrowUp" ? -1 : 1;
      if (names.length || matches.length) cycle(step);
      else if (sent.length) {
        recall = recall < 0 ? (step < 0 ? sent.length - 1 : -1) : recall + step;
        if (recall >= sent.length) recall = -1;
        draft = recall < 0 ? "" : sent[Math.max(0, recall)];
      }
    }
  }

  // a box of the command laid out
  function boxKey(e: KeyboardEvent, n: number) {
    e.stopPropagation();
    if (scroll(e) || !cmd) return;
    const list = params(cmd);
    const last = n === list.length - 1;
    const fresh = offers.length > 0 && offers[pick]?.toLowerCase() !== (vals[n] ?? "").toLowerCase();
    const take = () => {
      vals[n] = offers[pick];
      if (!last) at = n + 1;
    };
    if (e.key === "Escape") onclose();
    else if (e.key === "Backspace" && !vals[n]) {
      e.preventDefault();
      if (n > 0) at = n - 1;
      else unlay();
    } else if (e.key === " " && !list[n].rest && !last) {
      e.preventDefault();
      if (vals[n]) at = n + 1;
    } else if (e.key === "Tab") {
      e.preventDefault();
      if (fresh && !e.shiftKey) take();
      else at = Math.max(0, Math.min(list.length - 1, n + (e.shiftKey ? -1 : 1)));
    } else if ((e.key === "ArrowUp" || e.key === "ArrowDown") && offers.length) {
      e.preventDefault();
      cycle(e.key === "ArrowUp" ? -1 : 1);
    } else if ((e.key === "ArrowLeft" || e.key === "ArrowRight") && chips.length && pick < chips.length && (!vals[n] || chips.includes(vals[n]))) {
      // the buttons lie in a row: the side arrows walk along them while the box holds nothing typed by hand
      e.preventDefault();
      pick = (pick + (e.key === "ArrowLeft" ? -1 : 1) + chips.length) % chips.length;
    } else if (e.key === "Enter") {
      // an empty box that must hold one of its words takes the marked one; an optional one may go empty
      if (fresh && (vals[n] || (chips.length && !list[n].optional))) return take();
      const gap = list.findIndex((p, i) => !p.optional && !vals[i].trim());
      if (gap >= 0) {
        missing = gap;
        at = gap;
        return;
      }
      const secret = list.some((p) => p.secret);
      submit(["/" + cmd.name, ...vals.map((v) => v.trim()).filter(Boolean)].join(" "), !secret);
    }
  }
  function choose(o: string) {
    vals[at] = o;
    if (at < params(cmd).length - 1) at++;
  }

  const scrolled = () => scroller && (stuck = scroller.scrollHeight - scroller.scrollTop - scroller.clientHeight < 8);
  const here = $derived(channels.find((c) => c.id === channel) ?? channels[0]);
</script>

<section class="chat" class:open class:plain={plainText}>
  <ol bind:this={scroller} onscroll={scrolled}>
    {#each shown as l (l.id)}
      <li class="line {l.kind} {l.tone ?? ''}" class:weak={l.weak} style="--tilt: {tilt(l.id)}deg">
        {#if l.where}<span class="where">{l.where}{#if l.far}<small>{l.far}</small>{/if}</span>{/if}
        <p>
          {#if l.name}<b>{l.name}</b>{#if l.kind !== "me"}:{/if}{" "}{/if}<span dir="auto">{#if l.parts}{#each l.parts as part}<span class={part.tone} class:strong={part.strong}>{part.text}</span>{/each}{:else}{l.text}{/if}</span>
          {#if l.tr}<span class="tr" dir="auto">{l.tr.text} <small>{l.tr.from}</small></span>{/if}
          {#if l.note}<em>{l.note}</em>{/if}
        </p>
        {#if open && l.time}<time>{l.time}</time>{/if}
      </li>
    {/each}
  </ol>

  {#if open}
    <div class="entry" class:laid={cmd}>
      {#if cmd}
        <b class="name">/{cmd.name}</b>
        {#each params(cmd) as p, n (n)}
          <label class:on={n === at} class:rest={p.rest} class:missing={n === missing && !vals[n]}>
            <span>{p.name}</span>
            <input
              bind:this={boxes[n]}
              bind:value={vals[n]}
              onkeydown={(e) => boxKey(e, n)}
              onfocus={() => (at = n)}
              style={p.rest ? "" : `width: ${Math.max(2, (vals[n] ?? "").length + 1)}ch`}
              type={p.secret ? "password" : "text"}
              maxlength="200"
              spellcheck="false"
              autocomplete="off"
            />
          </label>
        {/each}
      {:else}
        <span class="where">{here?.label}</span>
        <input bind:this={input} bind:value={draft}
          oninput={(e) => (caret = e.currentTarget.selectionStart ?? 0)}
          onkeyup={(e) => (caret = e.currentTarget.selectionStart ?? 0)}
          onclick={(e) => (caret = e.currentTarget.selectionStart ?? 0)} onkeydown={key} maxlength="240" placeholder={here?.hint} spellcheck="false" autocomplete="off" />
      {/if}
    </div>

    <nav>
      {#each channels as c (c.id)}
        <button class:on={c.id === channel} onpointerdown={(e) => (e.preventDefault(), onchannel(c.id))}>{c.label}</button>
      {/each}
      <span>{t("chat.page.tab")}</span>
    </nav>

    {#if cmd && param}
      <menu>
        <li class="title" class:missing={at === missing && !vals[at]}>
          <b>{param.name}</b><span>{param.about}</span>{#if param.optional}<small>{t("chat.page.optional")}</small>{/if}
        </li>
        {#if chips.length}
          <li class="chips">
            {#each chips as o, n (o)}
              <button
                class:on={n === pick}
                class:held={o.toLowerCase() === typed}
                onpointerdown={(e) => (e.preventDefault(), choose(o))}>{o}</button>
            {/each}
          </li>
        {/if}
        {#each people as o, n (o)}
          <!-- svelte-ignore a11y_no_noninteractive_element_interactions -->
          <li class="row" class:on={chips.length + n === pick} onpointerdown={(e) => (e.preventDefault(), choose(o))}>{o}</li>
        {/each}
      </menu>
    {:else if names.length}
      <menu>
        {#each names as name, n}
          <!-- svelte-ignore a11y_no_noninteractive_element_interactions -->
          <li class="row" class:on={n === pick} onpointerdown={(e) => (e.preventDefault(), complete(name))}>
            <b>@{name.replace(/^discord:/, "")}</b>
            <span>{name.startsWith("discord:") ? "Discord" : "MTA"}</span>
          </li>
        {/each}
      </menu>
    {:else if matches.length}
      <menu>
        {#each matches as c, n (c.name)}
          <!-- svelte-ignore a11y_no_noninteractive_element_interactions -->
          <li class="row" class:on={n === pick} onpointerdown={(e) => (e.preventDefault(), lay(c))}>
            <b>/{c.name}</b>
            {#each params(c) as p}<code class:optional={p.optional}>{p.name}</code>{/each}
            <span>{c.about}</span>
          </li>
        {/each}
      </menu>
    {/if}
  {/if}
</section>

<style>
  .chat { position: fixed; left: 1.3rem; top: 1.1rem; width: 33rem; color: var(--ink); font: 600 0.95rem/1.35 var(--hand); }
  ol, menu { list-style: none; margin: 0; padding: 0; }
  ol { display: flex; flex-direction: column; align-items: flex-start; gap: 0.3rem; padding: 0.2rem 0.3rem 0.35rem 0.1rem; overflow: hidden; }
  .open ol { max-height: 26rem; overflow-y: auto; scrollbar-width: thin; scrollbar-color: var(--chalk) transparent; }
  p { margin: 0; min-width: 0; overflow-wrap: anywhere; }

  .line { display: flex; align-items: baseline; gap: 0.55rem; max-width: 100%; background: var(--paper); border-radius: var(--corner); box-shadow: var(--shadow-paper); padding: 0.26rem 0.65rem 0.2rem; transform: rotate(var(--tilt)); }
  .plain .line p > span, .plain .entry input { font: 500 0.9rem/1.35 var(--plain); }
  .where { flex: none; align-self: center; font: 600 0.7rem/1 var(--plain); color: var(--ink-soft); white-space: nowrap; }
  .where small { font: 400 0.66rem/1 var(--plain); margin-left: 0.3rem; }
  .tr { display: block; font: 500 0.84rem/1.3 var(--plain); color: var(--ink-soft); }
  .tr small { font-size: 0.68rem; margin-left: 0.25rem; }
  em { display: block; font-style: normal; color: var(--pencil); font-size: 0.84rem; }
  time { flex: none; align-self: center; margin-left: auto; padding-left: 0.5rem; font: 400 0.66rem/1 var(--plain); color: var(--ink-soft); }
  .line.local, .line.me { background: var(--paper-lit); } /* said beside you: the fresh, bright scrap */
  .line.radio { background: var(--ink); color: var(--chalk); font-family: var(--plain); } /* the radio's label tape */
  .line.radio .where, .line.radio .tr, .line.radio time { color: var(--chalk); }
  .line.weak p > span { letter-spacing: 0.06em; }
  .line.notice { border-left: 0.22rem dotted var(--ink-soft); padding-left: 0.5rem; } /* torn off a printed roll */
  .line.notice p { font: 500 0.86rem/1.35 var(--plain); }
  .line.notice.warn p { color: var(--warn-ink); }
  .line.notice.bad p, .line .bad { color: var(--pencil); }
  .line .warn { color: var(--warn-ink); }
  .line .strong { font-weight: 700; }
  /* the message of the day: a card held above the slips, the server's stamp on it, written in a bigger hand */
  .line.motd { position: relative; flex-direction: column; align-items: stretch; gap: 0.35rem; max-width: 31rem; background: var(--paper-lit); box-shadow: var(--shadow-card); padding: 0.5rem 0.8rem 0.55rem; margin: 0.15rem 0 0.2rem; }
  .line.motd .where { align-self: flex-start; color: var(--ink); }
  .line.motd p { font: 600 1.05rem/1.4 var(--hand); }
  .line.motd time { position: absolute; top: 0.55rem; right: 0.7rem; }
  .line.staff .where, .line.discord .where, .line.motd .where { border: 0.1rem solid currentColor; border-radius: var(--corner); padding: 0.16rem 0.3rem; transform: rotate(-2.5deg); } /* a rubber stamp */

  /* the slip you write on, held above the others */
  .entry { display: flex; flex-wrap: wrap; align-items: baseline; gap: 0.3rem 0.55rem; background: var(--paper-lit); border-radius: var(--corner); box-shadow: var(--shadow-card); padding: 0.5rem 0.7rem 0.42rem; margin: 0.35rem 0 0 0.1rem; border-bottom: 0.1rem solid var(--ink-soft); }
  input { flex: 1; min-width: 0; border: 0; outline: 0; background: none; color: var(--ink); font: 600 0.95rem/1.35 var(--hand); caret-color: var(--ink); padding: 0; }
  input::placeholder { color: var(--ink-soft); opacity: 0.75; }
  /* a command laid out: its name, then a box per parameter, each with its name printed on it */
  .entry.laid { align-items: center; gap: 0.35rem 0.4rem; }
  .name { font: 600 0.92rem/1.35 var(--plain); }
  label { display: flex; align-items: baseline; gap: 0.35rem; box-shadow: inset 0 0 0 1px var(--ink-soft); border-radius: var(--corner); padding: 0.12rem 0.4rem 0.06rem; cursor: text; }
  label span { flex: none; font: 600 0.7rem/1 var(--plain); color: var(--ink-soft); }
  label input { flex: none; }
  label.rest { flex: 1; min-width: 9rem; }
  label.rest input { flex: 1; }
  label.on { box-shadow: inset 0 0 0 0.12rem var(--ink); }
  label.on span { color: var(--ink); }
  label.missing { box-shadow: inset 0 0 0 0.12rem var(--pencil); }
  label.missing span { color: var(--pencil); }

  /* the channel you write to: index tabs under the slip */
  nav { display: flex; align-items: flex-start; gap: 0.3rem; margin: 0 0 0 0.9rem; }
  nav button { border: 0; cursor: pointer; background: var(--paper); color: var(--ink-soft); font: 600 0.74rem/1 var(--plain); padding: 0.32rem 0.7rem 0.4rem; border-radius: 0 0 var(--corner) var(--corner); box-shadow: var(--shadow-paper); }
  nav button.on { background: var(--paper-lit); color: var(--ink); padding-top: 0.5rem; }
  nav span { align-self: center; font: 400 0.7rem/1 var(--plain); color: var(--chalk); text-shadow: var(--shadow-text); margin-left: 0.35rem; }

  /* what a command is, or what the box being filled takes: a paper note held above the slips */
  menu { position: absolute; left: 4rem; top: calc(100% + 0.5rem); min-width: 22rem; max-width: 36rem; background: var(--paper); border-radius: var(--corner); box-shadow: var(--shadow-card); padding: 0.3rem; transform: rotate(0.4deg); font: 400 0.82rem/1.3 var(--plain); }
  menu li { display: flex; align-items: baseline; gap: 0.5rem; padding: 0.3rem 0.55rem; border-radius: var(--corner); }
  menu b { font-weight: 600; font-size: 0.86rem; }
  menu .row { cursor: pointer; }
  menu .row { flex-wrap: wrap; row-gap: 0.2rem; }
  menu .row span { flex: 1 1 13rem; margin-left: auto; padding-left: 0.8rem; color: var(--ink-soft); text-align: right; }
  /* a box's fixed words: paper buttons in a row; the marked one is ink, the one the box holds is pressed in */
  menu .chips { flex-wrap: wrap; gap: 0.3rem; padding: 0.25rem 0.45rem 0.4rem; }
  menu .chips button { border: 0; cursor: pointer; background: var(--paper-lit); color: var(--ink); font: 600 0.8rem/1 var(--plain); padding: 0.32rem 0.6rem 0.36rem; border-radius: var(--corner); box-shadow: var(--shadow-paper); }
  menu .chips button.held { box-shadow: inset 0 0 0 0.12rem var(--ink); }
  menu .chips button.on { background: var(--ink); color: var(--chalk); box-shadow: none; }
  menu code { font: 400 0.72rem/1 var(--plain); color: var(--ink-soft); box-shadow: inset 0 0 0 1px var(--ink-soft); border-radius: var(--corner); padding: 0.14rem 0.3rem; }
  menu code.optional { box-shadow: none; padding-left: 0; padding-right: 0; }
  menu .title span { color: var(--ink-soft); }
  menu .title small { margin-left: auto; padding-left: 0.8rem; color: var(--ink-soft); font-size: 0.7rem; }
  menu .title.missing b, menu .title.missing span { color: var(--pencil); }
  menu li.on { background: var(--ink); color: var(--chalk); }
  menu li.on code, menu li.on span { color: var(--chalk); box-shadow: none; }
</style>
