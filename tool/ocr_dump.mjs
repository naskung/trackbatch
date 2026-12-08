import { readFile, writeFile } from "node:fs/promises";
import http from "node:http";
import { createRequire } from "node:module";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const webDir = path.resolve(here, "../web");
const require = createRequire(path.resolve(here, "../e2e/package.json"));
const puppeteer = require("puppeteer-core");
const chrome = process.env.CHROME_PATH || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const types = {
  ".html": "text/html",
  ".js": "text/javascript",
  ".mjs": "text/javascript",
  ".wasm": "application/wasm",
  ".gz": "application/gzip",
  ".bcmap": "application/octet-stream",
};

const [input, output] = process.argv.slice(2);
if (!input || !output) {
  console.error("usage: node tool/ocr_dump.mjs <input.(jpg|png|webp|pdf)> <output.json>");
  process.exit(2);
}

const server = http.createServer(async (request, response) => {
  const url = new URL(request.url, "http://127.0.0.1");
  if (url.pathname === "/") {
    response.writeHead(200, { "content-type": "text/html" });
    response.end("<!DOCTYPE html><title>ocr</title>");
    return;
  }
  const file = path.join(webDir, path.normalize(decodeURIComponent(url.pathname)));
  try {
    if (!file.startsWith(webDir + path.sep)) {
      throw new Error("outside");
    }
    const body = await readFile(file);
    response.writeHead(200, { "content-type": types[path.extname(file)] || "application/octet-stream" });
    response.end(body);
  } catch (error) {
    response.writeHead(404);
    response.end();
  }
});
await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
const origin = `http://127.0.0.1:${server.address().port}`;

const browser = await puppeteer.launch({ executablePath: chrome, headless: true });
try {
  const page = await browser.newPage();
  await page.goto(`${origin}/`);
  const data = (await readFile(input)).toString("base64");
  const result = await page.evaluate(async (data, isPdf) => {
    const bytes = Uint8Array.from(atob(data), (c) => c.charCodeAt(0));
    const ocr = await import("/ocr_bridge.js");
    const read = async (image) => JSON.parse((await ocr.recognize(image)).result);
    if (!isPdf) {
      return read(bytes);
    }
    const pdf = await import("/pdf_bridge.js");
    const text = JSON.parse(await pdf.extractText(bytes));
    const pages = {};
    for (const item of text.pages || []) {
      if (!item.failed && item.items.length === 0) {
        pages[item.number] = await read(await pdf.renderPage(bytes, item.number));
      }
    }
    return { pages };
  }, data, input.toLowerCase().endsWith(".pdf"));
  await writeFile(output, JSON.stringify(result) + "\n");
  const pages = result.pages ? Object.values(result.pages) : [result];
  console.log(pages.map((item) => (item.error ? `error: ${item.error}` : `lines: ${item.lines.length}, angle: ${item.angle}`)).join("\n"));
} finally {
  await browser.close();
  server.close();
}
