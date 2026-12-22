"""fonts/ext の漢字のうち、日本の漢字を fonts/ext/ja.json に書き出す。

日本の漢字 = Unicode の漢字データベース（Unihan）で日本の典拠（kIRG_JSource）がある字。
使い方: python build_ja.py <@mandel59/mojidata の moji.db> <fonts/ext のフォルダ>
"""
import glob
import json
import os
import sqlite3
import struct
import sys


def main():
    db_path, folder = sys.argv[1:3]
    rows = sqlite3.connect(db_path).execute("select UCS from unihan_kIRG_JSource")
    japanese = {ord(r[0]) for r in rows}
    found, counts = [], {}
    for path in sorted(glob.glob(os.path.join(folder, "*.kjx"))):
        with open(path, "rb") as f:
            blob = f.read()
        n = struct.unpack(">H", blob[4:6])[0]
        cps = [struct.unpack(">I", blob[8 + i * 8:12 + i * 8])[0] for i in range(n)]
        ja = [cp for cp in cps if cp in japanese]
        counts[os.path.basename(path)[:-4]] = [len(ja), n - len(ja)]
        found += ja
    runs, end = [], 0
    for cp in sorted(found):
        if runs and cp == end:
            runs[-1][1] += 1
        else:
            runs.append([cp - end, 1])
        end = cp + 1
    with open(os.path.join(folder, "ja.json"), "w") as f:
        json.dump({"counts": counts, "runs": [v for run in runs for v in run]}, f, separators=(",", ":"))
    print(len(found), len(runs))


main()
