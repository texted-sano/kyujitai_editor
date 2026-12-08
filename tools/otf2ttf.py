# -*- coding: utf-8 -*-
# =====================================================================
# OTF(CFF) -> TTF(glyf) 変換スクリプト（FontForge の Python で実行）
#   使い方: ffpython otf2ttf.py <入力フォント> <出力TTF>
#   旧字体エディタで編集できる「ベースTTF」を作るための前処理。
#   ・CID-keyed（Noto Sans JP 等）は単一化（cidFlatten）
#   ・EM を 2048 に変更（2次曲線化の精度確保。TrueType配布の標準値）
#   ・TrueType（2次曲線）で書き出し
#   フォント名・コードページ(932)・Regular設定は旧字体エディタの
#   「書き出し前の設定確認」で行うため、ここでは触らない。
# 終了コード: 0=変換した / 2=変換不要(既にglyf) / 1=失敗
# =====================================================================
import sys
import fontforge

TARGET_EM = 2048          # 書き出すEM（TrueTypeの標準値）
MAX_GLYPHS = 65535        # 1つのTTFに入るグリフ数の上限

def main():
    src, dst = sys.argv[1], sys.argv[2]
    font = fontforge.open(src)
    # 既にTrueType輪郭（2次曲線）なら変換不要
    if font.layers["Fore"].is_quadratic and not font.cidfontname:
        print("SKIP: already TrueType outlines")
        return 2
    if font.cidfontname:
        font.cidFlatten()  # CIDの下位フォントを1つに単一化
    count = sum(1 for _ in font.glyphs())
    if count > MAX_GLYPHS:
        print("FAIL: too many glyphs (%d > %d)" % (count, MAX_GLYPHS))
        return 1
    if font.em != TARGET_EM:
        font.em = TARGET_EM  # 全アウトラインも同時に拡大縮小される
    font.generate(dst, flags=("opentype", "round"))
    print("OK: %d glyphs" % count)
    return 0

if __name__ == "__main__":
    try:
        sys.exit(main())
    except SystemExit:
        raise
    except Exception as e:
        print("FAIL: %s" % e)
        sys.exit(1)
