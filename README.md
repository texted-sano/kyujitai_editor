# 旧字体エディタ（kyujitai_editor）

TrueType フォント（.ttf / .ttc）の漢字を旧字体・異体字に作り替えて、Word / PowerPoint でそのまま使える配布用 TTF として書き出すブラウザツールです。HTML 1ファイルで動き、フォントは外部に送信されません。

- 公開版：https://texted-sano.github.io/kyujitai_editor/
- デザインは「突合せ校正ツール」と共通です（OS のダークモードにも対応）

## 使い方（概要）

1. **ベースフォントを選ぶ**：左上の「収録フォントから選ぶ」から選ぶか、.ttf / .ttc をドラッグ＆ドロップします。.ttc は開くと書体（例：游ゴシック／游ゴシック UI）を選べます。
2. **対象の文字を開く**：旧字体にしたい漢字を入力して「開く」。旧字体がフォントに入っていれば「置換」で完了、なければ部品を借りて組み立てます。
3. **書き出す**：「データを書き出す」→ 設定を確認 →「この設定で書き出す」。

詳しい操作は、ツール右上の「？ 使い方」を見てください。

## ローカルで使う（Windows）

| ファイル | 役割 |
|---|---|
| `起動.bat` | ダブルクリックでツールを開きます。`fonts` フォルダを調べて一覧を作り、このPCの中だけで動く小さなサーバー経由でブラウザに表示します（黒い画面は使い終わったら閉じます）。 |
| `Windowsフォントを集める.bat` | Windows に入っている日本語フォント（MS ゴシック／MS 明朝／游ゴシック／游明朝／メイリオ／BIZ UD／UDデジタル教科書体／Century）を `fonts\windows` にコピーします。最初に1回実行してください。 |
| `OTFをTTFに変換.bat` | .otf（中身が CFF の .ttf も含む）の入ったフォルダをドロップすると、FontForge で一括変換して `fonts\converted` に保存します。FontForge のインストールが必要です。 |

`index.html` を直接開いた場合は、ブラウザの制限で `fonts` フォルダを自動では読めません。そのときは「fonts フォルダを選ぶ」でフォルダを指定してください。

## 同梱フォント（`fonts/ofl`）

再配布が認められている（SIL Open Font License 1.1）フォントだけを同梱しています。ライセンス全文は同じフォルダの `OFL-*.txt` にあります。

- Noto Sans JP：Thin〜Black の 9 種
- Noto Serif JP：ExtraLight〜Black の 8 種
- BIZ UDゴシック／BIZ UD明朝：Regular・Bold

Noto は Google Fonts の可変フォントから各ウェイトを書き出し、EM を 2048 に揃えています（Word / PowerPoint で実績のある設定と同じ数値になります）。

Microsoft のフォント（MS ゴシック・游ゴシックなど）は再配布できないため GitHub には置いていません。ローカルで `Windowsフォントを集める.bat` を使ってください。これらを編集したフォントを配布する場合も、元フォントのライセンスを確認してください。

## 書き出しの初期設定（Word / PowerPoint 向け）

書き出し画面は、初回は次の推奨設定で始まります。

- **フォント名**：元フォントと衝突しない独自名（例：`Noto Sans JP Kyujitai`）。スタイルは Regular、ファイル名も同じ名前になります（例：`NotoSansJPKyujitai-Regular.ttf`）
- **コードページ**：932（日本語）のみ。950（繁体字）などが付いていると PowerPoint で「選べるが適用されない」不具合が出ます
- **Regular の登録**：fsSelection の REGULAR を ON
- **行の高さ**：元フォントの値のまま（編集した字がはみ出す場合だけ Win 値を広げます）
- **埋め込みビットマップ**：MS ゴシック等に入っている小さい文字サイズ用の画像は削除（残すと小さいサイズで編集前の字形が出ます）

## FontForge は必要？

- **TrueType（glyf）の .ttf / .ttc から始める場合は不要です。** フォント名・Regular・932 の設定は書き出し画面で行えます。
- **.otf（CFF）の場合だけ**、`OTFをTTFに変換.bat`（FontForge を使用）で TTF にしてから使います。拡張子が .ttf でも中身が CFF のもの（例：`NotoSansjp-fontsSet（有志が変換したもの）` の TrueType 版）は同じく変換が必要です。ツールで開くとエラーで知らせます。
- 漢字だけのフォントや、6.5 万字を超える Noto Sans CJK JP は使えません。ラテン・かなも入った完全版を使ってください。

## 操作（Photoshop / Illustrator と共通）

| 操作 | 動作 |
|---|---|
| Space を押しながらドラッグ | 手のひら（画面移動） |
| Space + Ctrl + クリック ／ Space + Alt + クリック | 拡大 ／ 縮小 |
| ホイール ／ Shift + ホイール | 上下 ／ 左右スクロール |
| Ctrl + ホイール、ピンチ | 拡大縮小 |
| 中ボタンドラッグ | 画面移動 |
| Ctrl + ＋ ／ Ctrl + − ／ Ctrl + 0 | 拡大 ／ 縮小 ／ 全体表示 |
| V / T / R / A / S / K / P / H | 選択 / 変形 / 回転 / 角点 / 曲線点 / はさみ / フリーハンド / 手のひら |
| Ctrl + Z ／ Ctrl + Shift + Z | 元に戻す ／ やり直し |

## フォルダ構成

```
index.html                 ツール本体
起動.bat                    ローカル起動
Windowsフォントを集める.bat   Windows 標準フォントを fonts\windows にコピー
OTFをTTFに変換.bat           OTF → TTF 一括変換（FontForge）
fonts/
  manifest.js              フォント一覧（起動.bat が自動で作り直す）
  ofl/                     同梱フォント（OFL）
  windows/                 Windows 標準フォント（ローカルのみ・GitHub には上げない）
  converted/               OTF から変換したフォント（ローカルのみ）
tools/                     上記バッチから呼び出すスクリプト
```
