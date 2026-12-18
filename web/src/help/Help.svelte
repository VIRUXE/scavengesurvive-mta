<script lang="ts">
  import { onMount, tick } from "svelte";
  import { inGame, listen, send, start } from "../bridge/host";
  import KeyText from "../design/KeyText.svelte";
  import Key from "../design/Key.svelte";
  import TitleSlip from "../design/TitleSlip.svelte";
  import { lay } from "../design/motion";
  import { contents, excerpt, fold, related, search, unpack } from "./book";
  import { article, findText } from "./article";
  import { sketch } from "./gear";
  import Map from "./Map.svelte";
  import type { Book, HelpView, Language } from "./types";
  import "./help.css";

  let view = $state.raw<HelpView>();
  let open = $state(false);
  let language = $state<Language>("en");
  let book = $state.raw<Book>({});
  let current = $state("start");
  let query = $state("");
  let selected = $state(0);
  let trail = $state<{ id: string; top: number }[]>([]);
  let input = $state<HTMLInputElement>()!;
  let index = $state<HTMLElement>()!;
  let paper = $state<HTMLElement>()!;
  let layer = $state("overview");
  let contentsOpen = $state(false);
  let lastTop = 0;

  const labels = $derived(view?.labels);
  const topics = $derived(view?.topics ?? []);
  const topic = $derived(topics.find(t => t.id === current));
  const page = $derived(book[current]);
  const contentsTitle = $derived(book.Home?.sections.find(s => s.id === "contents")?.title);
  const mapTitle = $derived(book["World-and-Zones"]?.sections.find(s => s.id === "the-map")?.title);
  const wiki = $derived(!topic);
  const entries = $derived(contents(topics, book));
  const list = $derived(entries.filter(e => e.wiki === wiki));
  const position = $derived(list.findIndex(e => e.id === current));
  const term = $derived(fold(query));
  const matches = $derived(term ? search(entries, term) : list);
  const links = $derived(related[current] ?? []);
  const more = $derived(book[links[0]?.split("#")[0]]);
  const gear = $derived(links.slice(1).filter(id => book[id]?.model));

  function fit() {
    document.documentElement.style.fontSize = Math.min(innerHeight / 67.5, innerWidth / 106) + "px";
  }

  async function changeLanguage(next: Language) {
    contentsOpen = false;
    selected = 0;
    language = next;
    const data = await unpack(next);
    if (language === next) book = data;
  }

  function show(data: HelpView) {
    const reopening = !open && view;
    contentsOpen = false;
    if (view?.code !== data.code) void changeLanguage(data.code.startsWith("pt") ? "pt" : "en");
    view = data;
    open = true;
    if (reopening) void tick().then(() => {
      if (!open) return;
      paper.scrollTop = lastTop;
      index.querySelector("[aria-current=page]")?.scrollIntoView({ block: "nearest" });
    });
  }

  function hide() {
    lastTop = paper?.scrollTop ?? 0;
    open = false;
  }

  function close() {
    if (inGame) send({ t: "closed", screen: "help" });
    else hide();
  }

  onMount(() => {
    fit();
    const stop = listen(m => {
      if (m.t === "key") {
        if (open && m.key === "escape") close();
      } else if (m.screen === "help") {
        if (m.t === "close") hide();
        else if (m.t === "open" || m.t === "update") show(m.data);
      }
    });
    if (inGame) void start();
    else if (import.meta.env.DEV) {
      fetch("/help-preview" + location.search).then(r => r.json()).then(show);
    }
    return () => { stop(); };
  });

  // Follow a link and remember the exact reading position, including within long tables.
  async function go(target: string, restore?: number, fromSearch = false) {
    const [slug, hash] = target.split("#");
    const id = slug || current;
    if (!entries.some(e => e.id === id)) return;
    if (restore == null && (id !== current || hash)) {
      trail = [...trail.slice(-49), { id: current, top: paper.scrollTop }];
    }
    contentsOpen = false;
    current = id;
    if (hash?.startsWith("map-")) layer = hash.slice(4);
    input.blur();
    await tick();
    paper.querySelector(".found")?.classList.remove("found");
    paper.scrollTop = restore ?? 0;
    if (hash) paper.querySelector("#" + CSS.escape(hash.startsWith("map-") ? "map" : hash))?.scrollIntoView({ block: "start" });
    else if (fromSearch && term && !fold(page?.title ?? topic?.title ?? "").includes(term)) findText(paper, term);
    index.querySelector("[aria-current=page]")?.scrollIntoView({ block: "nearest" });
  }

  function back() {
    const prev = trail.pop();
    if (prev) void go(prev.id, prev.top);
    else if (position > 0) void go(list[position - 1].id, 0);
  }

  function next() {
    if (list[position + 1]) void go(list[position + 1].id);
  }

  function reset(target?: string) {
    contentsOpen = false;
    query = "";
    selected = 0;
    if (target) void go(target);
    else input.focus();
    index.scrollTop = 0;
  }

  function keydown(event: KeyboardEvent) {
    if (!inGame && event.key === "F1") {
      event.preventDefault();
      if (open) hide();
      else if (view) show(view);
      return;
    }
    if (!open || !view) return;
    if (!inGame && event.key === "Escape") return close();
    if (event.target === input) {
      if (event.key === "Enter" && matches[selected]) void go(matches[selected].id, undefined, true);
      if (event.key === "ArrowDown" || event.key === "ArrowUp") {
        event.preventDefault();
        selected = Math.max(0, Math.min(matches.length - 1, selected + (event.key === "ArrowDown" ? 1 : -1)));
        index.children[selected]?.scrollIntoView({ block: "nearest" });
      }
      return;
    }
    if (event.key === "/" || (event.ctrlKey && event.key === "f")) {
      event.preventDefault();
      input.focus();
      input.select();
    } else if (event.key === "ArrowLeft") back();
    else if (event.key === "ArrowRight") next();
    else if (event.key === "PageDown" || event.key === "PageUp") {
      event.preventDefault();
      paper.scrollTop += paper.clientHeight * (event.key === "PageUp" ? -0.85 : 0.85);
    }
  }
</script>

<svelte:window onresize={fit} onkeydown={keydown} onpointerdown={e => {
  if (!(e.target as Element).closest(".contents")) contentsOpen = false;
}} />

{#if open && labels && view}
  <main in:lay lang={view.code} aria-label={labels.guide}>
    <aside class="leaf">
      <h1 title={labels.hint}>
        <svg viewBox="-32 -32 64 64" aria-hidden="true">
          <g fill="none" stroke="currentColor" stroke-width="1.5">
            <circle r="23"/><circle r="19" stroke-dasharray="1 4"/>
            <path d="M-30 0H30M0 -30V30M-16 -16L16 16M-16 16L16 -16"/>
            <path d="M0 -28L6 0L0 28L-6 0Z" fill="var(--paper)" transform="rotate(27)" />
            <path d="M0 -28L6 0L-6 0Z" fill="currentColor" transform="rotate(27)"/>
          </g>
        </svg>
        {labels.guide}
      </h1>
      <div class="search">
        <svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2"><circle cx="10" cy="10" r="7"/><path d="m15 15 7 7"/></svg>
        <input bind:this={input} bind:value={query} oninput={() => { selected = 0; index.scrollTop = 0; }}
          aria-label={labels.search} placeholder={labels.search} maxlength="80" spellcheck="false" />
        {#if query}<button aria-label={labels.close} onclick={() => reset()}>×</button>{:else}<Key name="/" />{/if}
      </div>
      <div class="tabs">
        <button class:chosen={!term && !wiki} onclick={() => reset("start")}>{labels.title} <small>{topics.length}</small></button>
        <button class:chosen={!term && wiki} disabled={!book.Home} onclick={() => reset("Home")}>{labels.wiki} <small>{entries.length - topics.length}</small></button>
        {#if mapTitle}<button onclick={() => reset("World-and-Zones#map-overview")}>{mapTitle}</button>{/if}
      </div>
      <nav bind:this={index} aria-label={labels.search}>
        {#each matches as entry, i (entry.id)}
          <button aria-current={current === entry.id ? "page" : undefined} class:cursor={!!term && selected === i}
            onclick={() => go(entry.id, undefined, !!term)}>
            <small>{term ? entry.wiki ? labels.wiki : labels.title : String(i+1).padStart(2, "0")}</small>
            <span>{entry.title}{#if term}<em>{excerpt(entry, term)}</em>{/if}</span>
          </button>
        {:else}
          <p>{labels.none}</p>
        {/each}
      </nav>
    </aside>
    <div class="spine" aria-hidden="true">
      {#each [1,2,3,4,5,6,7,8] as ring}<i></i>{/each}
    </div>
    <section class="leaf">
      <header>
        <h2>{topic?.title ?? page?.title}</h2>
        <button class="close" onclick={close}><Key name="ESC" /> {labels.close}</button>
      </header>
      {#if wiki}
        <div class="caption">
          <button onclick={() => reset("Home")}>{labels.wiki}</button>
          <button class:chosen={language === "en"} onclick={() => changeLanguage("en")}>English</button>
          <button class:chosen={language === "pt"} onclick={() => changeLanguage("pt")}>Português</button>
          {#if page?.sections.length}
            <div class="contents">
              <button aria-expanded={contentsOpen} onclick={() => contentsOpen = !contentsOpen}>{contentsTitle} ▾</button>
              {#if contentsOpen}
                <div class="chapters">
                  {#each page.sections as section}
                    <button onclick={() => go("#" + section.id)}>{section.title}</button>
                  {/each}
                </div>
              {/if}
            </div>
          {/if}
          <button class="defaults" onclick={() => reset("keys")}>{labels.defaults} · {topics.find(t => t.id === "keys")?.title} ↗</button>
        </div>
      {/if}
      <div class="spread">
        <!-- svelte-ignore a11y_no_noninteractive_tabindex (keyboard scrolling in Chromium 109) -->
        <div class="reading" bind:this={paper} role="region" aria-label={topic?.title ?? page?.title} tabindex="0">
          {#key current}
            {#if topic}
              {#if topic.steps}
                <ol>
                  {#each topic.steps as line,i}
                    <li><span>{i+1}</span><div><KeyText text={line} /></div></li>
                  {/each}
                </ol>
              {:else if topic.rows && topic.columns}
                <table>
                  <thead><tr><th>{topic.columns[0]}</th><th>{topic.columns[1]}</th></tr></thead>
                  <tbody>
                    {#each topic.rows as row}
                      <tr><td>{#if current === "keys"}<KeyText text={row[0]}/>{:else}{row[0]}{/if}</td><td><KeyText text={row[1]}/></td></tr>
                    {/each}
                  </tbody>
                </table>
              {/if}
              {#if topic.tip || topic.warn}
                <p class="note" class:warning={topic.warn}>
                  <strong>{(topic.warn ? labels.warnLabel : labels.tipLabel).toLowerCase()}</strong>
                  <KeyText text={topic.warn ?? topic.tip ?? ""} />
                </p>
              {/if}
            {:else if page}
              {#key page}
                {#if page.model}
                  <div class="sample cloth"><canvas hidden use:sketch={page.model}></canvas></div>
                {/if}
                <article lang={language} use:article={{html: page.html, go}}></article>
                {#if page.layers}
                  <Map layers={page.layers} bind:active={layer} />
                {/if}
              {/key}
            {/if}
          {/key}
        </div>
        {#if gear.length}
          <div class="kit cloth">
            {#each gear as id (id)}
              <button onclick={() => go(id)}>
                <canvas hidden use:sketch={book[id].model!}></canvas>
                <TitleSlip tag="p">{book[id].title}</TitleSlip>
              </button>
            {/each}
          </div>
        {/if}
      </div>
      <footer>
        {#if more}
          <button class="more" onclick={() => go(links[0])}>{labels.wiki} · <u>{more.title}</u> ↗</button>
        {:else}
          <button class="more" onclick={() => reset("start")}>↖ {labels.guide}</button>
        {/if}
        <button onclick={back} disabled={!trail.length && position <= 0}><Key name="arrow_l" /> {labels.back.replace(/^<\s*/, "")}</button>
        <small>{position + 1} / {list.length}</small>
        <button onclick={next} disabled={position === list.length - 1}>{labels.next.replace(/\s*>$/, "")} <Key name="arrow_r" /></button>
      </footer>
    </section>
  </main>
{/if}
