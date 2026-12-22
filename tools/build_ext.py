"""Noto Sans JP にない漢字の字形データ（fonts/ext/*.kjx）を作る。

使い方: python build_ext.py NotoSansJP-Regular.ttf NotoSansCJKjp-VF.ttf <Plangothic の woff2 フォルダ> <出力先>
必要なもの: pip install fonttools brotli
"""
import glob
import json
import os
import struct
import sys

from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._g_l_y_f import Glyph, GlyphCoordinates
from fontTools.ttLib.tables.ttProgram import Program

CHUNK_BITS = 12
RANGES = [(0x3400, 0x4DBF), (0x4E00, 0x9FFF), (0xF900, 0xFAD9), (0x20000, 0x3FFFF)]


def is_kanji(cp):
    return any(a <= cp <= b for a, b in RANGES)


def encode(coords, ends, flags):
    g = Glyph()
    g.numberOfContours = len(ends)
    g.coordinates = GlyphCoordinates([(round(x), round(y)) for x, y in coords])
    g.endPtsOfContours = list(ends)
    g.flags = bytearray(f & 1 for f in flags)
    g.recalcBounds(None)
    g.program = Program()
    g.program.fromBytecode(b"")
    return g.compile(None, recalcBBoxes=False)


def noto_masters(path, wanted):
    font = TTFont(path)
    cmap, glyf, gvar = font.getBestCmap(), font["glyf"], font["gvar"].variations
    for cp in sorted(c for c in cmap if is_kanji(c) and wanted(c)):
        g = glyf[cmap[cp]]
        assert g.numberOfContours > 0, hex(cp)
        base = list(g.coordinates)
        deltas = gvar.get(cmap[cp]) or []
        black = base
        if deltas:
            assert len(deltas) == 1 and deltas[0].axes == {"wght": (0.0, 1.0, 1.0)}
            var = deltas[0]
            var.calcInferredDeltas(base + [(0, 0)] * 4, list(g.endPtsOfContours))
            black = [(x + d[0], y + d[1]) for (x, y), d in zip(base, var.coordinates)]
        yield cp, [encode(c, g.endPtsOfContours, g.flags) for c in (base, black)]


def plangothic(folder, wanted):
    seen = {}
    for path in sorted(glob.glob(os.path.join(folder, "*.woff2"))):
        font = TTFont(path)
        glyphs, cmap, glyf = font.getGlyphSet(), font.getBestCmap(), font["glyf"]
        for cp, name in cmap.items():
            if not (is_kanji(cp) and wanted(cp)) or cp in seen:
                continue
            g = glyf[name]
            if g.isComposite():
                pen = TTGlyphPen(None)
                rec = DecomposingRecordingPen(glyphs)
                glyphs[name].draw(rec)
                rec.replay(pen)
                g = pen.glyph()
            if g.numberOfContours > 0:
                seen[cp] = [encode(g.coordinates, g.endPtsOfContours, g.flags)]
    return sorted(seen.items())


def write_chunks(items, prefix, out):
    chunks = {}
    for cp, masters in items:
        chunks.setdefault(cp >> CHUNK_BITS, []).append((cp, masters))
    counts = {}
    for key, rows in sorted(chunks.items()):
        index, data = b"", b""
        parts = []
        pos = 0
        for cp, masters in rows:
            index += struct.pack(">II", cp, pos)
            blob = b"".join(struct.pack(">H", len(m)) + m for m in masters)
            parts.append(blob)
            pos += len(blob)
        data = b"".join(parts)
        name = f"{prefix}-{key:02x}.kjx"
        with open(os.path.join(out, name), "wb") as f:
            f.write(b"KJX1" + struct.pack(">HH", len(rows), len(rows[0][1])) + index + data)
        counts[f"{key:02x}"] = len(rows)
    return counts


def main():
    base_path, vf_path, plan_dir, out = sys.argv[1:5]
    have = set(TTFont(base_path).getBestCmap())
    noto = list(noto_masters(vf_path, lambda c: c not in have))
    covered = have | {cp for cp, _ in noto}
    plan = plangothic(plan_dir, lambda c: c not in covered)
    index = {"noto": write_chunks(noto, "noto", out), "plan": write_chunks(plan, "plan", out)}
    with open(os.path.join(out, "index.json"), "w") as f:
        json.dump(index, f)
    print(len(noto), len(plan))


main()
