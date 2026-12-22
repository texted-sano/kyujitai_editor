// 使い方: node tools/kyuji.mjs job.json 出力フォルダ
// 必要なもの: Node.js と Playwright（npm install playwright && npx playwright install chromium）
import http from "node:http";
import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const [jobPath, outDir] = process.argv.slice(2);
if (!jobPath || !outDir) {
  console.error("使い方: node tools/kyuji.mjs job.json 出力フォルダ");
  process.exit(2);
}
const { chromium } = createRequire(import.meta.url)("playwright");
const job = JSON.parse(await fs.readFile(jobPath, "utf8"));

const types = { ".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8", ".json": "application/json" };
const server = http.createServer(async (req, res) => {
  const file = path.resolve(root, "." + decodeURIComponent(new URL(req.url, "http://localhost").pathname));
  if (!file.startsWith(root + path.sep)) return res.writeHead(404).end();
  try {
    const body = await fs.readFile(file);
    res.writeHead(200, { "Content-Type": types[path.extname(file)] || "application/octet-stream" }).end(body);
  } catch {
    res.writeHead(404).end();
  }
});
await new Promise((done) => server.listen(0, "127.0.0.1", done));

const browser = await chromium.launch();
let code = 1;
try {
  const page = await browser.newPage();
  await page.goto(`http://127.0.0.1:${server.address().port}/index.html`);
  await page.waitForFunction(() => window.kyujitai);
  if (job.export) job.export.data = true;
  const result = await page.evaluate((j) => window.kyujitai.run(j), job);
  await fs.mkdir(outDir, { recursive: true });
  for (const f of result.files || []) {
    await fs.writeFile(path.join(outDir, path.basename(f.name)), Buffer.from(f.base64, "base64"));
    delete f.base64;
  }
  delete result.steps;
  await fs.writeFile(path.join(outDir, "result.json"), JSON.stringify(result, null, 2));
  console.log(JSON.stringify(result, null, 2));
  code = result.ok && (result.exported || !job.export) ? 0 : 1;
} finally {
  await browser.close();
  server.close();
}
process.exit(code);
