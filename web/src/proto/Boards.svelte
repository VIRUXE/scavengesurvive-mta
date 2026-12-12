<script lang="ts">
  import type { Item } from "./stage";

  let { items }: { items: Item[] } = $props();
  let px = $state(96);
  const sizes = [48, 64, 96, 128];
  const MEDICAL = new Set(["Medkit", "Bandage", "Pills"]);
  const DANGER = new Set(["AK47Rifle", "M9Pistol", "PumpShotgun", "Knife", "Chainsaw"]);
  const kind = (u: string) => (MEDICAL.has(u) ? "aid" : DANGER.has(u) ? "danger" : "plain");
  // a steady small turn per item, so the flat-lay does not sit on a grid
  const turn = (u: string) => (([...u].reduce((a, c) => a + c.charCodeAt(0), 0) % 13) - 6) * 1.6;
</script>

<section>
  <div class="head">
    <h2>Rendered ahead of time in Blender</h2>
    <p>One picture per item and look, packed into a few atlas images for the game. Costs nothing at run time.</p>
    <div class="sizes" role="group" aria-label="Icon size">
      {#each sizes as s}
        <button class:on={px === s} onclick={() => (px = s)}>{s} px</button>
      {/each}
    </div>
  </div>

  <article class="board ink" style="--px: {px}px">
    <h3>Cover art</h3>
    <ul>
      {#each items as it, i}
        <li class:alt={i % 2 === 1}>
          <img src="proto/ink/{it.uname}.webp" alt="" />
          <span>{it.name}</span>
        </li>
      {/each}
    </ul>
  </article>

  <article class="board flat" style="--px: {px}px">
    <h3>Workbench flat-lay</h3>
    <ul>
      {#each items as it}
        <li>
          <img src="proto/flat/{it.uname}.webp" alt="" style="transform: rotate({turn(it.uname)}deg) scale(1.18)" />
          <span style="transform: rotate({-turn(it.uname) / 3}deg)">{it.name}</span>
        </li>
      {/each}
    </ul>
  </article>

  <article class="board sign" style="--px: {px}px">
    <h3>Roadside signs</h3>
    <ul>
      {#each items as it}
        <li class={kind(it.uname)}>
          <i style="mask-image: url(proto/sign/{it.uname}.webp); -webkit-mask-image: url(proto/sign/{it.uname}.webp)"></i>
          <span>{it.name}</span>
        </li>
      {/each}
    </ul>
  </article>
</section>

<style>
  .head { display: grid; grid-template-columns: 1fr auto; gap: 4px 24px; align-items: end; margin-bottom: 18px; }
  h2 { font: 400 34px/1 "Bebas Neue", Impact, sans-serif; margin: 0; }
  .head p { grid-column: 1; margin: 0; color: var(--ink-soft); font-size: 15px; }
  .sizes { grid-column: 2; grid-row: 1 / span 2; display: flex; border: 2px solid var(--ink); border-radius: 6px; overflow: hidden; }
  .sizes button { border: 0; background: none; padding: 8px 14px; cursor: pointer; }
  .sizes button + button { border-left: 2px solid var(--ink); }
  .sizes button.on { background: var(--ink); color: var(--paper); }
  .sizes button:focus-visible { outline: 3px solid var(--ember); outline-offset: -3px; }

  .board { margin-bottom: 28px; padding: 22px 26px 26px; }
  .board h3 { margin: 0 0 16px; }
  ul { list-style: none; margin: 0; padding: 0; display: flex; flex-wrap: wrap; gap: 16px 14px; }
  li { width: calc(var(--px) + 24px); display: flex; flex-direction: column; align-items: center; gap: 8px; }
  img, i { width: var(--px); height: var(--px); display: block; }
  span { font-size: 12px; line-height: 1.15; text-align: center; }

  /* Cover art: the key art's dusk sky, panels with a hard black edge */
  .ink { background: linear-gradient(168deg, #f6a53a 0%, #ee6a2c 46%, #b23a5e 82%, #5b2f72 100%); border: 4px solid #0d0a10; box-shadow: 8px 8px 0 #0d0a10; }
  .ink h3 { font: 400 40px/0.9 "Bebas Neue", Impact, sans-serif; color: #fff7e6; text-shadow: 3px 3px 0 #0d0a10; }
  .ink li { gap: 0; }
  .ink img { background: #fff3dc; border: 3px solid #0d0a10; box-shadow: 4px 4px 0 #0d0a10; padding: 5%; transform: skewX(-4deg); }
  .ink li.alt img { background: #ffd98a; }
  .ink span { font: 400 16px/1 "Bebas Neue", Impact, sans-serif; letter-spacing: 0.03em; background: #0d0a10; color: #fff3dc; padding: 4px 7px 3px; margin-top: 6px; transform: skewX(-4deg); }

  /* Flat-lay: an olive tarp, tape labels */
  .flat {
    background-color: #5d6650;
    background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='240' height='240'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='.9 .35' numOctaves='3' seed='7'/%3E%3CfeColorMatrix values='0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .55 -.18'/%3E%3C/filter%3E%3Crect width='240' height='240' filter='url(%23n)'/%3E%3C/svg%3E");
    border-radius: 3px;
    box-shadow: inset 0 0 90px rgba(20, 24, 12, 0.5);
  }
  .flat h3 { font: 600 20px/1 "Segoe Print", "Bradley Hand", cursive; color: #2b2a22; background: #e9dfc3; display: inline-block; padding: 7px 16px 6px; transform: rotate(-1.2deg); box-shadow: 0 1px 2px rgba(0, 0, 0, 0.35); }
  .flat span { font: 600 12px/1.1 "Segoe Print", "Bradley Hand", cursive; color: #2b2a22; background: rgba(233, 223, 195, 0.92); padding: 3px 8px 2px; box-shadow: 0 1px 1px rgba(0, 0, 0, 0.3); }

  /* Signs: guide-sign green, the item's kind picks the plate */
  .sign { background: #15603e; border-radius: 18px; box-shadow: inset 0 0 0 5px #15603e, inset 0 0 0 9px #f4f5f0; padding: 30px 34px 34px; }
  .sign h3 { font: 600 30px/1 Bahnschrift, "DIN Alternate", sans-serif; color: #f4f5f0; }
  .sign i { background-color: #f4f5f0; mask-size: 78%; -webkit-mask-size: 78%; mask-repeat: no-repeat; -webkit-mask-repeat: no-repeat; mask-position: center; -webkit-mask-position: center; }
  .sign li { position: relative; }
  .sign li::before { content: ""; position: absolute; top: 0; left: 12px; width: var(--px); height: var(--px); border-radius: 12%; }
  .sign li i { position: relative; }
  .sign li.aid::before { background: #1456a6; box-shadow: inset 0 0 0 2px #1456a6, inset 0 0 0 4px #f4f5f0; }
  .sign li.danger::before { background: #f7c11a; box-shadow: inset 0 0 0 2px #f7c11a, inset 0 0 0 4px #14130f; transform: rotate(45deg) scale(0.74); border-radius: 9%; }
  .sign li.danger i { background-color: #14130f; mask-size: 54%; -webkit-mask-size: 54%; }
  .sign li.plain::before { box-shadow: inset 0 0 0 2px #f4f5f0; opacity: 0.55; }
  .sign span { font: 500 13px/1.1 Bahnschrift, "DIN Alternate", sans-serif; color: #f4f5f0; }

  @media (max-width: 900px) {
    .head { grid-template-columns: 1fr; }
    .sizes { grid-column: 1; grid-row: auto; justify-self: start; margin-top: 10px; }
    .board { padding: 16px 14px 18px; }
  }
</style>
