"""Map used DFF slots and wrapped UV triangles onto the native texture pixels after prep."""
import hashlib
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from tools.marquis_cabin.hd import ART, TXD
from tools.vehicle_wheel_hd import dragon

BUILD = Path(__file__).resolve().parent / "build"


def native_png(name):
    """The game's own pixels of a texture, or the painted ones of a texture the cabin adds (paint.py)."""
    path = BUILD / "tex" / (name + ".png")
    return path if path.exists() else ART / (name + ".png")


def inventory():
    dff, _ = dragon()
    records, masks, hashes, effects = [], {}, {}, set()
    for model in ("marquis", "marquis_door"):
        data = TXD.with_name(model + ".dff").read_bytes()
        hashes[model] = hashlib.sha256(data).hexdigest()
        obj = dff.dff()
        obj.load_memory(data)
        for clump in obj.clumps:
            for atomic in clump.atomic_list:
                frame = clump.frame_list[atomic.frame].name
                geo = clump.geometry_list[atomic.geometry]
                for slot in sorted({tri.material for tri in geo.triangles}):
                    material = geo.materials[slot]
                    for fx in material.plugins.get("env_map", []):
                        if fx.env_map:
                            effects.add(fx.env_map.name)
                    for fx in material.plugins.get("spec", []):
                        effects.add(fx.texture.split(b"\0")[0].decode("ascii"))
                    tris = [t for t in geo.triangles if t.material == slot]
                    polygons = [[geo.uv_layers[0][i] for i in (t.a, t.b, t.c)] for t in tris]
                    uvs = [p for tri in polygons for p in tri]
                    bounds = [round(v, 5) for v in (min(p.u for p in uvs), min(p.v for p in uvs),
                                                      max(p.u for p in uvs), max(p.v for p in uvs))]
                    name = material.textures[0].name.lower() if material.textures else None
                    records.append([model, frame, slot, len(tris), name, list(material.color), bounds])
                    if not name:
                        continue
                    if name not in masks:
                        with Image.open(native_png(name)) as source:
                            masks[name] = Image.new("L", source.size)
                    mask = masks[name]
                    draw = ImageDraw.Draw(mask)
                    for tri in polygons:
                        for u in range(math.floor(min(p.u for p in tri)), math.floor(max(p.u for p in tri)) + 1):
                            for v in range(math.floor(min(p.v for p in tri)), math.floor(max(p.v for p in tri)) + 1):
                                xy = [((p.u-u)*mask.width, (p.v-v)*mask.height) for p in tri]
                                draw.polygon(xy, fill=255)
    report = {
        "dff_sha256": hashes, "effect_textures": sorted(effects - {""}),
        "columns": ["model", "frame", "slot", "triangles", "diffuse", "material_rgba", "uv_min_u_min_v_max_u_max_v"],
        "materials": records,
    }
    (ART / "inventory.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    # Bright areas are sampled by at least one triangle, including wrapped repeats and both door models.
    sheet = Image.new("RGB", (3*276, math.ceil(len(masks)/3)*292), "#20252b")
    draw = ImageDraw.Draw(sheet)
    for i, (name, mask) in enumerate(sorted(masks.items())):
        with Image.open(native_png(name)) as source:
            rgba = source.convert("RGBA")
            im = Image.new("RGB", rgba.size, "#a1a4a7")
            im.paste(rgba, mask=rgba.getchannel("A"))
        tile = Image.composite(im, Image.blend(im, Image.new("RGB", im.size), .83), mask)
        tile = tile.resize((im.width * 256 // max(im.size), im.height * 256 // max(im.size)),
                           Image.Resampling.NEAREST)
        x, y = i % 3 * 276 + 10, i // 3 * 292 + 8
        sheet.paste(tile, (x, y))
        draw.text((x, y+258), name, font=ImageFont.load_default(size=16), fill="white")
    sheet.save(ART / "uv-coverage.png")


if __name__ == "__main__":
    inventory()
