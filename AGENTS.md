# 旧字体エディタ：AI向け操作手順書

歴史の教科書などで使う旧字体フォントを作るツールです。画面のボタンを押さず、`window.kyujitai` の命令で操作してください。

## 守ること

1. **推測で字を決めない。** `needsChoice` の字は、文脈から明らかな場合だけ選び、迷ったら人に聞く。
2. **収録字・補充字・組立字を区別して報告する。** 書き出し結果の `counts` と `report` をそのまま使う。
3. **日本以外の漢字を勝手に追加しない。** `allowForeign: true` は、人から指示があったときだけ使う。
4. **組立字と補充字は、画像で形を確認する。** `image()` で見て、最後に人にも確認してもらう。
5. 同じ字でも、文脈によって旧字体が変わる。1つのフォントで1つの字に割り当てられる字形は1つだけなので、同じ文書に「弁論」と「花弁」があるときなどは人に伝える。

## 方法1：コマンドで書き出す（おすすめ）

Node.js と Playwright が必要です（`npm install playwright && npx playwright install chromium`）。

```
node tools/kyuji.mjs job.json 出力フォルダ
```

job.json の例：

```json
{
  "font": "Noto Sans JP Regular",
  "chars": "旧国学校の海と弁論、台湾",
  "choices": { "弁": "辯", "台": "臺" },
  "export": { "name": "Meiji History Gothic", "nameJa": "明治歴史ゴシック", "weights": ["Bold"] }
}
```

- 文章をそのまま `chars` に入れてよい。漢字だけを取り出す。
- 出力フォルダに、フォント（.ttf）、字の区分表（.csv）、ライセンス文（OFL-○○.txt）、作業ファイル（.json）、`result.json` が入る。
- 判断が必要な字があると、書き出さずに `exported: false` と `waiting` を返す（終了コード 1）。`waiting` を見て job.json を直し、もう一度実行する。

### job.json の項目

| 項目 | 内容 |
|---|---|
| `font` | 開くフォント。名前かファイル名 |
| `chars` | 旧字体にする文章や漢字 |
| `choices` | 候補の指定。`{"字": "旧字体"}`。値は字・`U+XXXX`・`VS18` のような異体字番号。同じ字を書くと、元の字形のままにする |
| `compose` | 部品からの組み立て。`{"字": [部品, …]}`（下記） |
| `add` | フォントにない漢字をそのまま追加する |
| `allowForeign` | `add` で日本以外の漢字も追加する。指示があったときだけ `true` |
| `ignore` | `waiting` に出ても、変換せずに進めてよい字 |
| `export` | 書き出しの設定（下記） |

### export の項目

| 項目 | 初期値 | 内容 |
|---|---|---|
| `name` | 元の名前＋Kyujitai | 新しいフォント名（半角英数字） |
| `nameJa` | なし | 日本語のフォント名 |
| `weights` | `[]` | 一緒に書き出すほかの太さ。例 `["Bold"]`、全部なら `"all"` |
| `report` | `true` | 字の区分表（.csv） |
| `license` | `true` | 使ったフォントのライセンス文（OFL-○○.txt）。人に渡すフォントには必ず付ける |
| `json` | `true` | 作業ファイル（あとで続きを編集できる） |
| `tte` / `chars` | `false` | 外字ファイル / 漢字一覧 |
| `sample` | なし | 文を入れると、確認用の Word / PowerPoint / PDF も作る |

## 方法2：ブラウザで命令を実行する

Webサーバー経由で開きます（公開版、`起動.bat`、または `python3 -m http.server`）。`index.html` を直接開くと、フォントを読み込めません。

```js
await kyujitai.openFont("Noto Sans JP Regular");
const r = await kyujitai.convert("旧国学校の弁論", { "弁": "辯" });
await kyujitai.exportFont({ name: "Meiji History Gothic", weights: ["Bold"] });
```

- すべて `await` が必要。戻り値は `{ok: true, …}` か `{ok: false, error}`。必ず `ok` を確認する。
- 命令の一覧は `await kyujitai.help()`。
- 上の job.json と同じ内容を `await kyujitai.run({...})` にも渡せる。
- `exportFont` はブラウザのダウンロードで保存する。中身を直接受け取るなら `data: true`（base64）。

## 字の状態（`inspect` と `convert` の結果）

| 状態 | 意味 | すること |
|---|---|---|
| `ready` | 旧字体が1つに決まる | `convert` で自動変換される（結果は `converted`） |
| `needsChoice` | 候補が複数ある | `note` と文脈を見て `choices` で指定する |
| `needsBuild` | 旧字体の登録がなく、参考になる字（`hints`）がある | `hints` に旧字体そのものがあれば `choices`（例 頬→頰）、なければ `compose` |
| `variantOnly` | 異体字だけがある（例 啄） | 必要な場合だけ `choices` で VS番号を指定する |
| `noOldForm` | 登録された旧字体がない | そのままでよい |
| `notInFont` | フォントにないが、日本の漢字 | 必要なら `add` |
| `notJapanese` | フォントになく、日本の漢字でもない | 入力の誤りを疑い、人に確認する |
| `unavailable` | 字形のデータがない | 人に伝える |

## 部品から組み立てる

座標は 1em = 1000。原点は左下で、上が正。漢字はおよそ x が 40〜960、y が -80〜850 に収まる。

1. `await kyujitai.contours("單")` で、輪郭の番号と位置を調べる。
2. 部品を並べる。`contours` を省くと字全体を使う。`box` は `[左, 下, 右, 上]` で、その枠に合わせて伸縮する。伸縮せずに動かすだけなら `dx` と `dy`。

```js
await kyujitai.compose("箪", [
  { from: "竹", box: [40, 480, 960, 850] },
  { from: "單", box: [90, -80, 910, 470] }
]);
await kyujitai.image("箪");
```

3. `image()` の PNG で確認する（上段が元、下段が編集後）。伸縮すると線の太さも変わるので、縮めすぎない。

`compose` で作った字は、ほかの太さでも同じ配置で作り直される。輪郭の番号は太さによって違うことがあるので、ほかの太さは必ず書き出したフォントで確認する。

## 字の区分（`report`）

| 区分 | 意味 |
|---|---|
| 収録字 | 開いているフォントに入っている字形をそのまま使った字 |
| 補充字 | フォントにないため、Noto Sans CJK JP か遍黒体から補った字 |
| 組立字 | このツールで組み立てた字、手を加えた字 |
| 未対応 | 元の字形のまま |

`checks` に書かれた確認事項は、すべて人に伝える。`basis` は旧字体の根拠で、「常用漢字表（康熙字典体）」以外は人の確認を勧める。

## 人への報告の形

- 書き出したファイル名（ライセンス文は、.ttf と一緒に渡すものだと伝える）
- 収録字・補充字・組立字の字数と、補充字・組立字の一覧
- `needsReview` の字と、その理由
- `choices` で自分が選んだ字と、選んだ理由

Word / PowerPoint での表示は、実機での確認を人に頼む。

## コードを変更するとき

- 画面と処理は `index.html` 1ファイルにまとめる。文言と設定値は `USER_SETTINGS` に置く。
- 命令を変えたら、`USER_SETTINGS.api.help` とこの手順書も直す。
