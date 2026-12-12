---
name: ui-style
description: The visual style of every Scavenge & Survive screen ("the flat lay": real 3D items on material surfaces, handwritten paper labels). Use before designing, building, restyling or reviewing any interface screen, HUD element, dialog, menu, icon, picture or texture for this gamemode, and before generating an image for one.
---

# Scavenge & Survive interface style

The style is settled and must stay consistent across screens. Do not propose a new look.

1. Read `docs/ui-style.md` in full (the idea, the rules, the tokens, the parts already built, the picture briefs,
   the checklist). It is the source of truth; `docs/web-ui.md` says how pages are built and shipped.
2. Look at the reference screen before designing: `web/src/inventory/Inventory.svelte`, running (`npm run dev` in
   `web/`, then a screenshot). Match it; do not work from memory of the description.
3. Use only the tokens in `web/src/design/tokens.css` for colour, type and shadow. If one is missing, add it there
   and to the table in `docs/ui-style.md` in the same change.
4. Reuse the parts listed under "Parts already built". When a second screen needs one, move it out of
   `Inventory.svelte` into `web/src/design/` instead of copying it.
5. For every new element answer "what physical thing would this be on a scavenger's bench?". No answer means the
   element is wrong or not needed.
6. Pictures and textures: use the briefs in `docs/ui-style.md` with ChatGPT in Chrome, check the message box is
   empty before typing, keep originals in `textures/ui/`, post every generated picture to Discord `#tmp`.
7. Before calling it done, run the checklist at the end of `docs/ui-style.md`, with screenshots at 1366x768,
   1920x1080 and 3840x2160.
8. When a new case is settled (a new part, token, surface or screen direction), record it in `docs/ui-style.md` in
   the same change, so the next screen can follow it.

The `frontend-design` skill's advice to invent a distinctive direction per project does not apply here: the
direction exists. Its advice on writing, restraint and self-critique still does.
