# Host fieldwork

Run from a new working folder. Set K to the absolute path of this skill directory. Choose coordinates and radius for the site.

```bash
G='/gta/sa/gamefiles/GTA San Andreas'
T=/gta/sa/gta-scout
A=/gta/sa/ariane-agent/bundle/ariane-agent-linux-x64
python3 "$K/scripts/survey.py" site "$X" "$Y" "$Z" --radius 55 --gta "$G"
```

Use a new output path each time. Override `--geom` or `--port` when working from another installation.

- `placements.json` includes distant origins within the search margin. Matrices are column-major. In Blender use `Matrix(row["matrix"]).transposed()`, then subtract the origin.
- `vanilla.obj` and `port.obj` share the requested local origin. Compare them with the same transform. The second applies the checkout’s static `port.map` when available. Check its freshness and read the exporter’s missing-collision count. Custom models and objects added at runtime may be absent. Inspect nearby resources and query live collision separately.
- `port.json` contains nearby map rows, including broad removals. Match the removed model IDs to nearby placements before treating a removal as relevant.

For a current claim check use read-only aggregate counts in the authorized server database. Filter items by a padded XY box, floor range, holder_char_id IS NULL and loot_spawn_id IS NULL. Include nearby Plot Poles and existing active defences. Do not print item data blobs.

Check both vehicle_spawns and vehicles on the server, plus loot_spawns. A boat spawn may be outside the building search box. Extend the survey past the dock ends and check the whole approach.

## Ariane

Use the bundle README and arianectl --help. Use a private socket, independent scratch game directory, copies of data and any files being edited, and a scratch scene for placements. Leave the installed game unchanged. Preserve relative paths and case. On Linux the following works in the scratch game directory with the executable and fonts copied there.

```bash
export ARIANE_ENGINE_SOCKET="$PWD/site.sock"
export PATH="$A/.venv-agent/bin:$PATH"
xvfb-run -a -s '-screen 0 1920x1080x24' ./ariane --agent-socket "$ARIANE_ENGINE_SOCKET" >editor.log 2>&1 &
arianectl ping
arianectl camera "$EX" "$EY" "$EZ" "$X" "$Y" "$Z" 65
arianectl capture "$PWD/approach.png"
```

Wait for ping and streaming. Inspect captures. Roll back scratch sessions and close only the editor that you launched. To view exports, stage an IDE and IPL with unique free model IDs and an IMG containing only new DFF and TXD files in the scratch map. A vanilla editor does not model live defences, scripts or server collision.

## Scout and Blender

Read GTA Scout's AGENTS.md and CLI guides. Start with the demo and fresh local catalogue. Verify the interpreter matches the virtualenv. If the host Python changed, the pure Python commands can run with PYTHONPATH pointing to $T/scripts. For semantic search use the matching Python ABI and site-packages. Check coverage before trusting results. Preview and apply the pack to a scratch catalogue. Inspect candidates in multiple views.

```bash
node "$T/scripts/prepare-asset-catalog-views.mjs" "$G" refs --catalog-root scout "$MODEL"
blender -b -t 2 -P "$T/scripts/render-asset-catalog-views.py" -- --input refs/input.json --output refs/render --size 320 --samples 6
```

The same renderer's build(asset) imports static context in headless Blender. Resolve the DragonFF path from the Scout checkout. Keep context separate. A CLI success alone says nothing about fit, missing textures or collisions.
