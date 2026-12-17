"""Minimal reader for Roblox binary model files (.rbxm): enough to pull out ParticleEmitter / PointLight
settings. usage: python rbxm_read.py file.rbxm out.json"""
import struct, sys, json, re

def lz4_block(src, size):
    dst = bytearray()
    i = 0
    n = len(src)
    while i < n:
        tok = src[i]; i += 1
        lit = tok >> 4
        if lit == 15:
            while True:
                b = src[i]; i += 1; lit += b
                if b != 255: break
        dst += src[i:i + lit]; i += lit
        if i >= n: break
        off = src[i] | (src[i + 1] << 8); i += 2
        ml = tok & 15
        if ml == 15:
            while True:
                b = src[i]; i += 1; ml += b
                if b != 255: break
        ml += 4
        start = len(dst) - off
        for k in range(ml):
            dst.append(dst[start + k])
    return bytes(dst)

def chunks(data):
    p = 32
    while p < len(data):
        name = data[p:p + 4].rstrip(b"\x00").decode()
        cl, ul, _ = struct.unpack("<III", data[p + 4:p + 16])
        body = data[p + 16:p + 16 + (cl or ul)]
        p += 16 + (cl or ul)
        if cl:
            if body[:4] == b"\x28\xb5\x2f\xfd":
                import zstandard
                body = zstandard.ZstdDecompressor().decompress(body, max_output_size=ul)
            else:
                body = lz4_block(body, ul)
        yield name, body
        if name == "END": break

def deinterleave(b, count, width):
    return [bytes(b[j * count + i] for j in range(width)) for i in range(count)]

def rfloat(raw):
    u = struct.unpack(">I", raw)[0]
    u = (u >> 1) | ((u & 1) << 31)
    return struct.unpack(">f", struct.pack(">I", u))[0]

def rint(raw):
    u = struct.unpack(">I", raw)[0]
    return (u >> 1) ^ -(u & 1)

class R:
    def __init__(s, b): s.b, s.p = b, 0
    def u32(s): v = struct.unpack("<I", s.b[s.p:s.p + 4])[0]; s.p += 4; return v
    def f32(s): v = struct.unpack("<f", s.b[s.p:s.p + 4])[0]; s.p += 4; return v
    def raw(s, n): v = s.b[s.p:s.p + n]; s.p += n; return v
    def string(s): n = s.u32(); return s.raw(n).decode("utf-8", "replace")

def main(path, out):
    data = open(path, "rb").read()
    classes = {}   # idx -> (name, [ref ids])
    props = {}     # ref -> {prop: value}
    parent = {}
    for name, body in chunks(data):
        r = R(body)
        if name == "INST":
            idx = r.u32(); cname = r.string(); service = r.raw(1)[0]; count = r.u32()
            ids = deinterleave(r.raw(count * 4), count, 4)
            acc, refs = 0, []
            for x in ids:
                acc += rint(x); refs.append(acc)
            classes[idx] = (cname, refs)
            for ref in refs: props.setdefault(ref, {})["_class"] = cname
        elif name == "PROP":
            idx = r.u32(); pname = r.string(); t = r.raw(1)[0]
            cname, refs = classes[idx]
            n = len(refs)
            vals = None
            try:
                if t == 0x01: vals = [r.string() for _ in refs]
                elif t == 0x02: vals = [bool(x) for x in r.raw(n)]
                elif t == 0x03: vals = [rint(x) for x in deinterleave(r.raw(n * 4), n, 4)]
                elif t == 0x04: vals = [rfloat(x) for x in deinterleave(r.raw(n * 4), n, 4)]
                elif t == 0x0C:
                    cs = [[rfloat(x) for x in deinterleave(r.raw(n * 4), n, 4)] for _ in range(3)]
                    vals = [[cs[0][i], cs[1][i], cs[2][i]] for i in range(n)]
                elif t == 0x0D:
                    cs = [[rfloat(x) for x in deinterleave(r.raw(n * 4), n, 4)] for _ in range(2)]
                    vals = [[cs[0][i], cs[1][i]] for i in range(n)]
                elif t == 0x0E:
                    cs = [[rfloat(x) for x in deinterleave(r.raw(n * 4), n, 4)] for _ in range(3)]
                    vals = [[cs[0][i], cs[1][i], cs[2][i]] for i in range(n)]
                elif t == 0x12: vals = [struct.unpack(">I", x)[0] for x in deinterleave(r.raw(n * 4), n, 4)]
                elif t == 0x15:
                    vals = []
                    for _ in refs:
                        k = r.u32(); vals.append([[r.f32(), r.f32(), r.f32()] for _ in range(k)])
                elif t == 0x16:
                    vals = []
                    for _ in refs:
                        k = r.u32(); vals.append([[r.f32(), r.f32(), r.f32(), r.f32(), r.f32()] for _ in range(k)])
                elif t == 0x17: vals = [[r.f32(), r.f32()] for _ in refs]
                elif t == 0x1A:
                    cs = [list(r.raw(n)) for _ in range(3)]
                    vals = [[cs[0][i], cs[1][i], cs[2][i]] for i in range(n)]
                else:
                    ids = re.findall(rb"rbxassetid://\d+", body)
                    if ids and len(ids) == n:
                        vals = [x.decode() for x in ids]
                    elif ids:
                        vals = {"_unmatched_ids": [x.decode() for x in ids]}
            except Exception as e:
                vals = {"_error": str(e)}
            if isinstance(vals, list):
                for ref, v in zip(refs, vals): props[ref][pname] = v
            elif vals is not None:
                props.setdefault(("class", cname), {})[pname] = vals
        elif name == "PRNT":
            r.raw(1); n = r.u32()
            ch = deinterleave(r.raw(n * 4), n, 4); pa = deinterleave(r.raw(n * 4), n, 4)
            a = b = 0
            for x, y in zip(ch, pa):
                a += rint(x); b += rint(y); parent[a] = b
    def path_of(ref):
        names = []
        while ref in props and ref != -1:
            names.append(props[ref].get("Name", "?"))
            ref = parent.get(ref, -1)
        return "/".join(reversed(names))
    outd = []
    for ref, pr in props.items():
        if isinstance(ref, tuple):
            outd.append({"_classwide": ref[1], **{k: v for k, v in pr.items()}})
            continue
        if pr.get("_class") in ("ParticleEmitter", "PointLight", "Beam", "Trail", "Attachment"):
            d = dict(pr); d["_path"] = path_of(ref)
            outd.append(d)
    json.dump(outd, open(out, "w"), indent=1, default=str)
    print("emitters", sum(1 for d in outd if d.get("_class") == "ParticleEmitter"), "lights", sum(1 for d in outd if d.get("_class") == "PointLight"))

main(sys.argv[1], sys.argv[2])
