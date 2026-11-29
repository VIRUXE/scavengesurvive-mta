"""Build the towable vehicle body textures from the local GTA:SA installation.

    python -m tools.truck_trailer_textures [--gta DIR]
"""
from __future__ import annotations

import argparse
import io
import random
import struct
import zlib
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

from tools.extract_samp_models import read_img_entry, read_img_index
from tools.vehicle_wheel_hd import GTA, RESOURCE, dds_bytes, definitions, dragon, wheel_atomics

OUTPUT = RESOURCE / "files/trailer_hd"
MANIFEST = RESOURCE / "shared/data/trailer_hd.lua"
SHARED_BODY = {"vehiclegeneric256"}
# Keep the normal lighting, HD grime and wheel materials already in use.
KEEP = {"vehiclelights128", "vehiclelights_on128", "vehicletyres128", "vehiclegrunge256"}
GRAPHICS = {"artict1logos", "petroltr92decal256"}


def material_names(dff, data):
    model = dff.dff()
    model.load_memory(data)
    names, wheels = set(), set()
    for clump in model.clumps:
        wheel_indices = {i for i, _, _ in wheel_atomics(clump)}
        for i, atomic in enumerate(clump.atomic_list):
            geometry = clump.geometry_list[atomic.geometry]
            textures = (tex.name.lower() for slot in {tri.material for tri in geometry.triangles}
                        for tex in geometry.materials[slot].textures)
            (wheels if i in wheel_indices else names).update(textures)
    # Some trailers share small hardware patches from the generic atlas with the wheels.
    return names - (wheels - SHARED_BODY) - KEEP


def rs_haul_panel():
    # Work at the painted panel's proportions. The DFF stretches its atlas cell horizontally.
    w, h = 2560, 680
    paper, navy, blue, amber = "#e8e6dc", "#192f46", "#295879", "#de9b43"
    panel = Image.new("RGB", (w, h), paper)
    draw = ImageDraw.Draw(panel)
    draw.polygon([(0, 0), (945, 0), (700, h), (0, h)], fill=navy)
    draw.polygon([(967, 0), (1000, 0), (755, h), (722, h)], fill=amber)
    draw.polygon([(1014, 0), (1024, 0), (779, h), (769, h)], fill=blue)

    def lettering(label, face, box, color, slant=0):
        font = ImageFont.truetype(face, 360)
        left, top, right, bottom = font.getbbox(label)
        mask = Image.new("L", (right - left, bottom - top))
        ImageDraw.Draw(mask).text((-left, -top), label, font=font, fill=255)
        if slant:
            lean = int(mask.height * slant)
            mask = mask.transform((mask.width + lean, mask.height), Image.Transform.AFFINE,
                                  (1, slant, -lean, 0, 1, 0), Image.Resampling.BICUBIC)
        x, y, width, height = box
        panel.paste(color, (x, y), mask.resize((width, height), Image.Resampling.LANCZOS))

    lettering("RS", "ariblk.ttf", (114, 120, 625, 360), paper, 0.21)
    for off, length in [(0, 430), (24, 320), (48, 207)]:
        draw.polygon([(140, 510+off), (140+length, 510+off),
                      (134+length, 522+off), (134, 522+off)], fill=amber)
    lettering("HAUL", "ariblk.ttf", (1050, 96, 1350, 315), navy, 0.17)
    draw.rectangle((1036, 458, 2388, 470), fill=blue)
    lettering("We’ll dump your load.", "arialbd.ttf", (1036, 503, 1150, 87), navy)

    # Panel joints and rivets cross the paint, so the sign reads as part of the trailer.
    shadow, light = Image.new("L", (w, h)), Image.new("L", (w, h))
    dark_lines, highlights = ImageDraw.Draw(shadow), ImageDraw.Draw(light)
    for x in range(38, w, 310):
        dark_lines.line((x, 0, x, h), fill=28, width=3)
        highlights.line((x+3, 0, x+3, h), fill=48, width=2)
        for y in range(19, h, 76):
            dark_lines.ellipse((x+6, y, x+14, y+8), fill=102)
            highlights.ellipse((x+7, y, x+12, y+4), fill=135)
    panel.paste("#14202b", (0, 0), shadow)
    panel.paste("#f6f2df", (0, 0), light)
    return panel


def repaint(name, native):
    source = Image.frombytes("RGBA", (native.width, native.height), bytes(native.to_rgba()))
    size = (source.width * 4, source.height * 4)
    alpha = source.getchannel("A").resize(size, Image.Resampling.BILINEAR)
    body = source.convert("RGB").resize(size, Image.Resampling.BICUBIC)
    body = body.filter(ImageFilter.UnsharpMask(radius=2.1, percent=105, threshold=3))
    if name not in GRAPHICS:
        # Add grain at two scales for sheet metal, aggregate and interior fabrics.
        # Apply it with the same offset to each channel to retain the source colours.
        rng = random.Random(zlib.crc32(name.encode()))
        grain = Image.frombytes("L", size, rng.randbytes(size[0] * size[1]))
        surface = Image.frombytes("L", source.size, rng.randbytes(source.width * source.height))
        surface = surface.resize(size, Image.Resampling.BICUBIC)
        strength = 18 if name.startswith(("artict2stones", "bagboxbcases")) else 10
        grain = Image.blend(grain, surface, 0.55).point(
            [128 + round((value - 128) * strength / 128) for value in range(256)]
        )
        body = Image.merge("RGB", tuple(ImageChops.add(channel, grain, offset=-128) for channel in body.split()))
    if name.startswith("artict") and name.endswith("_128x64"):
        # All three atlases reserve their top quarter for the same warning plate.
        plate_height = size[1] // 4
        plate = Image.new("RGB", (size[0], plate_height), (203, 150, 40))
        draw = ImageDraw.Draw(plate)
        draw.rectangle((2, 2, size[0] - 3, plate_height - 3), outline=(80, 58, 22), width=2)
        font = ImageFont.truetype("arialbd.ttf", 50)
        label = "LONG VEHICLE"
        bounds = font.getbbox(label)
        letters = Image.new("L", (bounds[2], bounds[3] - bounds[1]))
        ImageDraw.Draw(letters).text((0, -bounds[1]), label, font=font, fill=255)
        letters = letters.resize((size[0] - 22, plate_height - 20), Image.Resampling.LANCZOS)
        plate.paste((30, 26, 18), (11, 10), letters)
        body.paste(plate)
    if name == "artict1logos":
        # extra5 uses U=.5045..996 and V=.6874..9945 for the two long sides.
        # Paint through the small surrounding gutter to protect the mip chain.
        body = body.resize((2048, 2048), Image.Resampling.LANCZOS)
        body.paste(rs_haul_panel().resize((1024, 648), Image.Resampling.LANCZOS), (1024, 1400))
        alpha = alpha.resize(body.size, Image.Resampling.BILINEAR)
    body.putalpha(alpha)
    return body


def load_dictionary(txd, data):
    obj = txd.txd()
    obj.load_memory(data)
    return {native.name.lower(): native for native in obj.native_textures}


def build(gta):
    dff, txd = dragon()
    archive = gta / "models/gta3.img"
    index = read_img_index(archive)

    def read(name):
        return read_img_entry(archive, index[name])

    shared = load_dictionary(txd, (gta / "models/generic/vehicle.txd").read_bytes())
    models, assets = {}, {}
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for model, (name, owner, kind) in sorted(definitions(gta).items()):
        # The farm trailer slot is occupied by the separately textured Airstream.
        if kind != "trailer" or model == 610:
            continue
        own = load_dictionary(txd, read(f"{owner}.txd"))
        mesh = read(f"{name}.dff")
        models[model] = {}
        for texture in sorted(material_names(dff, mesh)):
            native = own.get(texture)
            if native is None and texture in SHARED_BODY:
                native = shared[texture]
                asset = texture
            elif native is not None:
                asset = f"{model}_{texture}"
            else:
                raise ValueError(f"{model} {name}: unresolved body texture {texture}")
            models[model][texture] = asset
            if asset in assets:
                continue
            result = repaint(texture, native)
            transparent = result.getchannel("A").getextrema() != (255, 255)
            fmt = "DXT5" if transparent else "DXT1"
            data = dds_bytes(result, fmt)
            assert struct.unpack_from("<I", data, 28)[0] == max(result.size).bit_length()
            with Image.open(io.BytesIO(data)) as decoded:
                decoded.load()
                assert decoded.size == result.size
            (OUTPUT / f"{asset}.dds").write_bytes(data)
            assets[asset] = fmt.lower()
        if not models[model]:
            raise ValueError(f"{model} {name}: no body textures found")

    lines = ["-- Generated by tools.truck_trailer_textures.", "return {", "    assets = {"]
    for asset, fmt in sorted(assets.items()):
        lines.append(f'        ["{asset}"] = {{ file = "files/trailer_hd/{asset}.dds", format = "{fmt}" }},')
    lines.extend(["    },", "    models = {"])
    for model, textures in models.items():
        lines.append(f"        [{model}] = {{")
        for texture, asset in textures.items():
            lines.append(f'            ["{texture}"] = "{asset}",')
        lines.append("        },")
    lines.extend(["    },", "}", ""])
    MANIFEST.write_text("\n".join(lines), encoding="utf-8")
    print(f"Built {len(assets)} mipmapped body textures for {len(models)} towable models")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--gta", type=Path, default=GTA)
    build(parser.parse_args().gta)
