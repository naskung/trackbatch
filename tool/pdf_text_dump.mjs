import { readFile, writeFile } from "node:fs/promises";
import { extractText } from "../web/pdf_bridge.js";

const [input, output] = process.argv.slice(2);
if (!input || !output) {
  console.error("usage: node tool/pdf_text_dump.mjs <input.pdf> <output.json>");
  process.exit(2);
}
const json = await extractText(new Uint8Array(await readFile(input)));
await writeFile(output, json);
const parsed = JSON.parse(json);
console.log(parsed.error ? `error: ${parsed.error}` : `pages: ${parsed.pageCount}`);
