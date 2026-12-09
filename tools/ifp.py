"""Minimal reader/writer for GTA San Andreas animation files (IFP, "ANP3" format). Pure Python, no dependencies.

File:   "ANP3", uint32 size of the rest, char[24] file name, uint32 animation count, then the animations.
Anim:   char[24] name, uint32 object count, uint32 frame data size, uint32 (always 1), then the objects.
Object: char[24] bone name, uint32 frame type (4 = root with translation, 3 = rotation only), uint32 frame count,
        uint32 bone id (the DFF's HAnim id; 0xFFFFFFFF when matched by name), then the frames.
Frame:  int16 quaternion x, y, z, w (/4096), int16 time in 1/60 s, and for type 4 int16 translation x, y, z (/1024).

Rotations are the bone's local rotation relative to its parent, the same as the rest matrix in the ped's DFF
(standard x, y, z, w quaternion). The root's translation is in ped space (Z up): about +0.02 standing, about -0.9
lying on the floor. Checked against ped.ifp and anim.img/beach.ifp: they read back byte for byte, apart from the
junk the game files keep in the padding after names.

    data = read(open("ped.ifp", "rb").read())
    # {"name": "ped", "anims": [{"name": ..., "objects": [{"name", "type", "bone", "frames": [(q, t, p)]}]}]}
    open("mine.ifp", "wb").write(write("mine", [{"name": "pose", "objects": [...]}]))

In MTA:SA: engineLoadIFP("mine.ifp", "myblock") on every client, then setPedAnimation(ped, "myblock", "pose").
"""
import struct

QSCALE = 4096.0
TSCALE = 1024.0


def _name(b):
    return b.split(b"\0", 1)[0].decode("latin-1")


def read(data):
    assert data[:4] == b"ANP3", data[:4]
    _size, = struct.unpack_from("<I", data, 4)
    fname = _name(data[8:32])
    n, = struct.unpack_from("<I", data, 32)
    off = 36
    anims = []
    for _ in range(n):
        aname = _name(data[off:off + 24])
        nobj, fsize, unk = struct.unpack_from("<III", data, off + 24)
        off += 36
        objs = []
        for _ in range(nobj):
            oname = _name(data[off:off + 24])
            ftype, nfr, bone = struct.unpack_from("<III", data, off + 24)
            off += 36
            frames = []
            for _ in range(nfr):
                if ftype == 4:
                    qx, qy, qz, qw, t, px, py, pz = struct.unpack_from("<8h", data, off)
                    off += 16
                    frames.append(((qx / QSCALE, qy / QSCALE, qz / QSCALE, qw / QSCALE), t, (px / TSCALE, py / TSCALE, pz / TSCALE)))
                elif ftype == 3:
                    qx, qy, qz, qw, t = struct.unpack_from("<5h", data, off)
                    off += 10
                    frames.append(((qx / QSCALE, qy / QSCALE, qz / QSCALE, qw / QSCALE), t, None))
                else:
                    raise ValueError(f"frame type {ftype}")
            objs.append({"name": oname, "type": ftype, "bone": bone, "frames": frames})
        anims.append({"name": aname, "unk": unk, "fsize": fsize, "objects": objs})
    return {"name": fname, "anims": anims}


def _pad(s):
    b = s.encode("latin-1")[:23]
    return b + b"\0" * (24 - len(b))


def _clamp16(v):
    return max(-32768, min(32767, int(round(v))))


def write(fname, anims):
    body = b""
    for a in anims:
        objdata = b""
        fsize = 0
        for o in a["objects"]:
            ftype = 4 if any(f[2] is not None for f in o["frames"]) else 3
            objdata += _pad(o["name"]) + struct.pack("<III", ftype, len(o["frames"]), o["bone"])
            for q, t, p in o["frames"]:
                qs = [_clamp16(c * QSCALE) for c in q]
                if ftype == 4:
                    p = p or (0.0, 0.0, 0.0)
                    fr = struct.pack("<8h", *qs, int(t), *[_clamp16(c * TSCALE) for c in p])
                else:
                    fr = struct.pack("<5h", *qs, int(t))
                objdata += fr
                fsize += len(fr)
        body += _pad(a["name"]) + struct.pack("<III", len(a["objects"]), fsize, 1) + objdata
    rest = _pad(fname) + struct.pack("<I", len(anims)) + body
    return b"ANP3" + struct.pack("<I", len(rest)) + rest
