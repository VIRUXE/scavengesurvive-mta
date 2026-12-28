# Interface style: the flat lay

The one visual language of every screen of Scavenge & Survive. Read this before designing or changing any screen,
picture or texture, and keep to it; when a new case is settled, add it here. How the pages are built is in
[web-ui.md](web-ui.md). The tokens are code: `web/src/design/tokens.css`. The reference screen is the inventory
(`web/src/inventory/Inventory.svelte`, preview with `npm run dev` in `web/`).

## The idea

**A scavenger has laid their things out and written on them.** The screen is a real place seen from straight above:
real objects lie on real surfaces under one lamp, and everything the interface has to say is written on paper, tape
or the object itself, by hand. The player is looking at stuff, not at software.

It must never look like Rust or DayZ (dark panels, a grid of square slots, military stencil type), nor like the usual
FiveM glass (blurred translucent cards, rounded pills, neon accents).

Ask of any new element: **what physical thing would this be on a scavenger's bench?** If there is no answer, the
element is wrong or not needed.

| It is... | So it is drawn as... |
| :--- | :--- |
| a thing the player owns or can take | its real 3D model lying on a surface, casting a shadow |
| a place things are kept | a piece of the material that place is made of (denim, a bag's lining, a pickup bed) |
| a name or a title | a paper slip with handwriting, a little crooked |
| an amount of room | a tailor's tape, one stretch per thing |
| a level (hunger, charge, fuel) | a printed strip of ten boxes shaded in with pencil |
| the body | a paper casualty card with a body outline |
| something wrong on the body or with an action | red pencil: a circle, a written word, a red label on the thing |
| a condition in effect (infected, drugged) | a rubber stamp |
| a list of choices | a paper note with the choices written on it |
| details about a thing | a card held above the bench |
| the game world | itself, visible and dimmed, never replaced by a backdrop |
| the vehicle being driven | its real, worn instrument cluster, photographed straight on, bolted to the bottom of the screen |

## Rules

1. **Things are models, not icons.** An item is always its game model (GLB, `tools/ui_models.py`), seen from above,
   lit by the one lamp. No drawn icons for items, no emoji, no icon font.
2. **Surfaces carry meaning.** A surface tells where its things are. Never decorate with a surface that means
   nothing, and never show two different places on the same material side by side without a title.
3. **All text sits on paper, except chalk.** Dark ink on cream paper. Text straight on a surface or on the world is
   "chalk" (`--chalk`) with a text shadow, and only for short secondary notes (a count, a hint).
4. **Handwriting for words, plain type for figures.** What a person would write on a label is `--hand`; numbers,
   percentages, key names and small print are `--plain`. Sentence case everywhere; no all-caps labels, no letter-spaced
   headings.
5. **Colour is information.** Paper, ink and materials are the whole palette. Red is only for harm, refusal and
   danger; amber only for "getting low" and the tape; green only for "fine" on a meter. Nothing is coloured to look
   nice.
6. **Slightly imperfect.** Slips are rotated one or two degrees, pencil circles are not round, stamps sit askew.
   Never more than about 3 degrees, never animated (a surface's turn while it is laid down is part of the arrival,
   and it ends at the surface's resting angle).
7. **One lamp.** Shadows fall down and slightly right, soft. Paper lying on a surface has a tight shadow, anything
   held above it a wide one (`--shadow-paper`, `--shadow-card`). No glows, no gradients as decoration, no blur
   panels.
8. **Still unless touched.** Nothing moves while idle (every repaint costs a full texture upload in MTA). Movement
   answers the hand: a thing lifts when grabbed, leans into the drag, settles when dropped. Transitions are short
   (about 150 ms). The one other motion is a screen arriving and leaving (see "Motion" below).
9. **Say it where it happens.** A refusal is written on the thing that was refused, a wound is marked on the body
   part, room is shown on the container. No separate message area if the place itself can say it.
10. **Words are plain.** Name things as a player would ("Pockets", "In your hand", "On the ground"), say what an
    action does ("Put it away", "Take off"), give the reason and the numbers in a refusal ("Needs 5, only 1 free").
    Every text is English in Lua and goes through `lang`.
11. **Fits every screen.** Sizes in `rem`, the root size follows the screen height; check 1366x768, 1920x1080,
    2560x1440, 3440x1440 and 3840x2160. On an ultrawide the layout stays together in the middle.

**The driver's dashboard** is an exception because it is the vehicle's own
instrument cluster, so its colours are the object's (`web/src/dash/palette.ts`, not the tokens), its lamps and backlight
are real light (the only place in the interface where light glows, against rule 7), and the legends printed on its dials
are plain capitals as on a real dial, on the object and not on paper (against rules 3 and 4), and are not translated
(against rule 10). Everything else about it keeps the rules: photographed, worn, no gradients as decoration, and still
unless something changes.

## Tokens (`web/src/design/tokens.css`)

Never write a colour, font or shadow literal in a screen; use a token, and add a token here first if one is missing.
The one exception is the driver's dashboard, whose colours are the object's own (`web/src/dash/palette.ts`).

| Token | Value | Use |
| :--- | :--- | :--- |
| `--paper` | `#e9dfc3` | every slip, card, menu, button |
| `--paper-lit` | `#fff6dc` | paper under the pointer |
| `--ink` | `#2b2a22` | text on paper |
| `--ink-soft` | `#5a5343` | second line, small print |
| `--rule` | `rgba(43, 42, 34, 0.22)` | faint ruled lines in the field guide |
| `--print-line` | `rgba(43, 42, 34, 0.55)` | the printed outline of a meter's ten boxes |
| `--chalk` | `#f3ecd6` | text on a surface or the world |
| `--pencil` | `#b3261e` | wound circles, written warnings |
| `--refuse` / `--on-refuse` | `#c8402c` / `#fff4e4` | a filled red label on a refused thing |
| `--ok`, `--ok-lit` | `#3f6b3a`, `#57874f` | meter shading: fine |
| `--warn`, `--warn-lit`, `--warn-ink` | `#b9790a`, `#dba026`, `#9a6406` | getting low; amber text on paper |
| `--bad`, `--bad-lit` | `#a3221b`, `#cf4a3c` | act now |
| `--tape` | `#f0c64a` | the room tape |
| `--hand` | Segoe Print, Bradley Hand | words on labels |
| `--plain` | Segoe UI | figures, small print |
| `--shadow-paper`, `--shadow-card`, `--shadow-surface`, `--shadow-text` | | see rule 7 |
| `--drop-paper` | `drop-shadow(0 1px 2px rgba(0, 0, 0, 0.4))` | `--shadow-paper` as a filter, for paper cut to a shape (a tag) |
| `--shadow-scrap` | `0 0.3rem 0.8rem rgba(0, 0, 0, 0.45), inset 0 0 1.1rem rgba(0, 0, 0, 0.3)` | a small scrap of cloth on the world (the HUD's held item) |
| `--tint-tarp` | `rgba(20, 26, 14, 0.38)` | laid over the tarp picture so labels and models stand out (the inventory's canvas) |
| `--corner` | `0.2rem` | every corner |
| `--shadow-held` | | the wide shadow of a surface held above the bench, only while it is laid down |
| `--motion-lay` | `120ms` | one surface or thing coming to rest |
| `--motion-lay-step` | `12ms` | between one surface and the next, in reading order (at most 5 steps) |
| `--motion-lay-thing` | `4ms` | between one thing and the next on a surface (at most 4 steps) |
| `--ease-lay` | `cubic-bezier(0.2, 0.8, 0.3, 1)` | fast at first, coming to rest softly; never a bounce |
| `--motion-hud-in`, `-out`, `-move`, `-fill` | `260ms`, `200ms`, `240ms`, `300ms` | the passive pages: a slip arriving, leaving, the others making room, a meter filling |
| `--motion-hud-show`, `--motion-hud-hide` | `180ms`, `220ms` | the HUD and notes layer fading; Lua's constants must equal them |
| `--motion-show`, `--motion-hide` | `90ms`, `110ms` | the whole layer fading in and out; drawn by Lua, whose constants must equal them |

Both fonts ship with Windows, the only system MTA runs on, so no font file is served.

Type sizes in use: titles 1.05rem/600 hand; item labels 0.72rem/600 hand with a 0.66rem plain second line; meters
0.8rem hand with 0.78rem plain figures; chalk notes 0.8rem plain; buttons 0.85rem/600 plain.

## Parts already built

Reuse these before inventing. The ones a second screen needed live in `web/src/design/` (`MeterSlip.svelte`,
`Stamp.svelte`, `TitleSlip.svelte`, `PaperTag.svelte`, `Key.svelte`, `KeyText.svelte`, `motion.ts`); the rest are still in `Inventory.svelte` until
another screen needs them.

- **Surface** (`.box`): a rectangle of material with `--shadow-surface`, a title slip top left, things on it.
- **Title slip** (`h2`, `h3`): paper, hand, rotated -1.4 degrees.
- **Item label**: a small paper slip under the model, name in hand, state in plain below ("4 shells", "half full").
  While an action chosen on it waits for the game longer than 250 ms, the slip reads that action in soft ink
  ("Open...") until the answer comes: one repaint, nothing that runs, never seen on a quick answer.
- **Tape** (`.tape`): room taken, with a chalk count beside it ("5 free of 11").
- **Casualty card** (`.chart`): the body picture with pencil circles (`.wound`) and a written line (`.bleed`).
- **Meter slip** (`MeterSlip.svelte`): label, ten boxes, figure; shaded `ok`, `warn` or `bad`.
- **HUD meter slip**: the same slip without the casualty card's figure, small, stacked down the HUD strip (health, armour,
  food, water, breath, protection, poison). The tone is Lua's decision and the slip only shades by it; nothing blinks, so
  a low or critical need is the `warn` or `bad` tone and nothing else.
- **Stamp** (`Stamp.svelte`): bordered word, askew, amber or red.
- **Keycap** (`Key.svelte`, names in `keys.ts`): every key a web page shows is a key taken off an old typewriter lying on
  the paper, its name printed on the cream face in `--plain` (always `--ink`, so it reads on a red label too). One
  character (`F`, `2`, an arrow) sits on the round key, a word on the oblong one whose middle stretches (`Ctrl`, `Alt`,
  `Shift`, `Space`, `Tab`, `Esc`, `Num +`); a mouse button is an old mouse with that button or the wheel shaded in
  pencil. MTA's names (`LCTRL`, `NUM_ADD`, `MOUSE1`, `ARROW_U`) are turned into these by `keyFace`; a name it does not
  know is printed as it came. Texts go through `KeyText.svelte`, which draws every `[F]` whose name is a key as a cap and
  leaves other brackets (`[Local]`, `[EBS]`) as words: the notes band and the inventory's detail card use it, and any new
  place showing a translated text with keys must too. Sized in `em`, so it follows the text. Pictures:
  `web/src/assets/key_round.webp`, `key_long.webp`, `mouse.webp`, cut from `textures/ui/keycaps_sheet.png` by
  `python -m tools.ui_keycaps`.
- **Paper tag** (`PaperTag.svelte`): a small cut paper label with a shadow made by `--drop-paper`: the HUD's key hints
  (a keycap, action in hand). The HUD's clock is the same paper in plain figures, ringed in red pencil while
  the player is in combat.
- **Tarp scrap** (`.scrap` in `web/src/hud/Hud.svelte`): a small piece of the inventory's canvas cloth on the world, under
  `--shadow-scrap` and `--tint-tarp`, with the held item's model lying on it, one frame drawn when the item changes, and
  its name label and ammo ("12 / 48", plain type) under it. The area name and a skill gained (a "+Name" slip, 5 s) are
  slips laid down on the strip for a few seconds, then taken up.
- **The note** (`web/src/notes/Notes.svelte`): a paper slip at the bottom centre for the action text (one line, or two
  when the text breaks; red pencil ink for a refusal), a larger one for the help tip with its footer in `--ink-soft`.
- **Progress strip**: a printed strip of boxes that pencil shading fills for the known duration, as one CSS transition,
  with an optional handwritten label; it goes when full or when the action is cancelled.
- **Note menu** (`menu`): paper list of actions; the first action is bold; the row under the pointer turns to ink.
- **Field guide** (`web/src/help/`): stitched leather ring binder. The left leaf is a ruled index with a search slip.
  The right leaf holds numbered instructions, a reference table or a wiki article in plain print with handwritten headings.
  A strip of tarp taped to the page carries real models and clickable name slips. The map is a foldout from the same
  atlas as the website. The selected row is ink, the warning is red pencil. The binder arrives once and rests.
- **Detail card** (`.card`): paper held above the bench, follows the pointer.
- **Paper button**: paper, plain type, key name in soft ink (none on the inventory now: Escape, the inventory key or a
  click on the empty bench puts it away).
- **Target ring**: a place that can take the dragged thing gets a chalk inset ring, a place that cannot a red one.
- **The driver's dashboard** (`web/src/dash/`, the canvas kit in `kit/`, one design per class of vehicle in `designs/`):
  the vehicle's own instrument cluster, worn, photographed straight on and bolted to the bottom of the screen. The
  housings are photographed materials (vinyl, carbon, walnut, aluminium, olive steel, machinery yellow, gelcoat,
  avionics grey, plastic), the bezels photographed chrome or black, with photographed dial faces, glass, hub caps, screws
  and the ignition barrel (`web/src/assets/dash/`, originals in `textures/ui/dash/`). The print is drawn live in two
  states, dull grey when the backlight is off and warm white at the backlight's strength when it is on; needles,
  tell-tales and 7-segment LCDs are drawn live over it. The colours are the object's own and live in
  `web/src/dash/palette.ts`, the one exception to "tokens only". Its lamps and backlight are real light, the one place
  light glows. Instrument legends are print on the object, in plain capitals as real dials have them, and are not
  translated. How it is built is in [web-ui.md](web-ui.md#dashboard).

## Motion

A screen is a set of things being put on the bench or taken off it, never a window sliding or popping. There is one
moment of motion on open, a shorter one on close, and nothing in between but what answers the hand.

- **Arriving: laid out.** The whole layer fades in (`--motion-show`, drawn by Lua at no repaint cost). Meanwhile each
  surface is laid down, one after the other in reading order (`--motion-lay-step`): it starts held a little above the
  bench (3 % larger seen from above, turned about half a degree, under the wide `--shadow-held`) and comes to rest
  flat at its own angle with its tight shadow (`--motion-lay`, `--ease-lay`). Each thing on it comes down with its
  surface and settles onto the cloth a moment after it (`--motion-lay-thing`), its own shadow tightening under the
  lamp. Slips, tape and labels are written on the surface and move with it. Everything is still after at most about
  200 ms.
- **Leaving: picked up.** The whole layer fades out quickly (`--motion-hide`) while it lifts toward the eye (grows
  1.5 %), as if the cloth and everything on it were picked up at once. It is drawn by Lua from the last picture; the
  page itself does not move or repaint, and the player has the controls back at the first frame.
- **Only once.** A real open arrives; new data from the game, a reopen while the layer is still fading out, a resize
  or a scroll never replay it. A knock-out or death removes the screen at once, with no motion.
- **Things never float.** A thing drawn in 3D over a moving surface takes its position from the same motion, in the same
  frame. A new motion for a screen must do the same or not move the surfaces.
- **Passive pages (the HUD strip, the notes band).** Slower and smoother than the inventory, because their slips come
  and go while the player plays: a slip arrives (`--motion-hud-in`, `--ease-hud`) with the room it needs opening under it
  and leaves (`--motion-hud-out`) with the room closing, so its neighbours glide (`--motion-hud-move`) instead of
  jumping; a stamp is pressed down; a meter shades in box by box from empty and between levels
  (`--motion-hud-fill`) and a change of tone crosses over; the combat ring is drawn in; the held item's block closes
  when the hands are empty. The layer fades 180 ms in, 220 ms out (`--motion-hud-show`, `--motion-hud-hide`, equal to
  the constants in `hud/client/main.lua`). Every one of them still ends completely: nothing runs while idle.
- **Less motion.** With `prefers-reduced-motion` the layer only fades: nothing is laid down or lifted.
- **Cost.** Every page frame is a full texture upload, so motion is short, ends completely (no running transition,
  no animation loop left), and whatever can be done to the whole layer is done in Lua instead.

## Pictures and textures

Photographic, top-down, flat-lit, worn. Made with ChatGPT's image generation, originals kept in `textures/ui/`.

**Surface tile** (a material things lie on). Brief, changing only the middle:

> Generate an image: a seamless tileable square texture, straight top-down photograph of *[the material, in a place:
> "the inside lining of an old hiking backpack: burnt-orange ripstop nylon"]* filling the whole frame edge to edge,
> *[weave or grain, wear: "fine square ripstop grid weave, slightly scuffed and dusty, a few soft creases"]*, flat
> even lighting with no shadows or vignette, uniform tone across the frame so it repeats without visible seams. No
> *[fittings: zips, stitching]*, no objects, no text.

Then: centre crop, 384 px, edges blended to wrap, WebP quality 70 into `web/src/assets/<name>.webp`, and a dark tint
over it in `CLOTH` (10 to 40 percent) so labels and models stand out. Materials are old, used and dusty, never new.

**Paper object** (a card, a form, a tag):

> Generate an image: a top-down studio photograph of *[the object: "a worn paper field casualty card"]* lying flat,
> portrait orientation, filling the frame. *[What is printed on it, in dark faded ink.]* No text, no letters, no
> numbers, no labels. Cream paper with light stains, soft creases and slightly frayed edges. Plain flat mid-green
> background around it. Even soft light, no strong shadows.

**Small objects** (the keycaps): several on one sheet, so they share the light:

> Generate an image: a straight top-down studio photograph of *[n]* objects lying flat, well apart from each other in a
> row with wide empty space between them, on a plain flat uniform mid-green background (#2fa84f), even soft light from
> above and slightly left, only a very small tight shadow under each. *[Each object, left to right, "seen exactly from
> above", with its wear, any face that will carry text "completely blank".]* No text, no letters, no numbers, no
> symbols, no logos anywhere. Square image.

The green is keyed out to transparency. Keep words as live text on top so they can be translated.

**The HUD website mark** is the exception. The game title and web address are never translated, so both are in
the picture. Beside the round SS emblem, the loading screen's white Bank Gothic title sits above the larger address.
Only `-reborn` uses ember (`rgb(255, 122, 0)`). A black shadow keeps the mark legible without a panel.
Rebuild `web/src/assets/site_mark.webp` with `python -m tools.ui_site_mark` using MTA's installed font.

**A keyed part** (a dashboard's bezel, dial face, hub cap, screw, ignition barrel):

> Generate an image: a single *[the object: "chrome instrument bezel ring, worn, with a few scratches"]* seen perfectly
> straight on, centred and filling the frame, completely flat to the camera with no perspective. *[Its wear and what
> it is made of.]* Even soft light from above and slightly left, no cast shadow. Flat pure green background (#00ff00).
> No text, no letters, no numbers, no markings, no logos.

The green is keyed out to transparency. A dial face is blank: its print is drawn live.

**A glass overlay** (the lens over a dial or a cluster):

> Generate an image: the reflections, dust and fine scratches on a piece of instrument glass seen straight on, as
> pale marks on pure black (#000000), filling the frame. A soft diagonal reflection, a few hairline scratches, specks
> of dust and fingerprints. No object behind it, no text.

It is laid over the cluster with the screen blend, so the black does nothing and only the marks show.

**The ground** is not generated: it is the game's own texture for the surface the player stands on
(`tools/ui_ground_textures.py`).

Before typing a brief into ChatGPT, check its message box is empty. Every generated picture is posted to Discord
`#tmp`.

## Screens still to design, and how the idea carries

These are directions, not decisions; settle each when it is built and record it above. (The HUD and its notes are
built: see "Parts already built".)

- **Crafting and /recipes**: a workbench top; ingredients as models laid in a row with a pencil plus between them,
  the result on a marked square; a recipe as a handwritten card.
- **Dialogs and prompts**: a paper note held above the bench with handwritten question and paper buttons.
- **Login and first run**: a clipboard or a sign-in sheet on a desk; fields are ruled lines.
- **Lists (players, staff tools)**: a ruled ledger page.
- **Keypad, lock picking, wiring**: the real object, top-down, large.
- **Death and knock-out**: the casualty card, alone, filled in.

## Check before calling a design done

- Could a screenshot of it be mistaken for Rust, DayZ or a FiveM glass menu? Then it is wrong.
- Is every element a physical thing with a reason to be there?
- Any colour, font or shadow literal outside the tokens?
- Any red that is not harm or refusal? Any all-caps label? Any icon standing in for an item?
- Does anything move while idle? Does the arrival end within about 200 ms and keep every thing on its surface?
- Does it fit 1366x768 and 3840x2160 without scrolling or clipping, and stay centred on ultrawide?
- Are all words live, translated text, and do they read well in Portuguese and Russian (longer words)?

## Chat

Stack paper scraps in the upper left. Use brighter paper for nearby speech, dark label tape for radio frequencies and a stamp for staff. Give each command parameter its own labelled box and show suggestions beneath the active box.
