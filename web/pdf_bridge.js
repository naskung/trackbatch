import { getDocument, GlobalWorkerOptions } from "./pdfjs/pdf.min.mjs";

GlobalWorkerOptions.workerSrc = new URL("./pdfjs/pdf.worker.min.mjs", import.meta.url).href;

const cMapUrl = new URL("./pdfjs/cmaps/", import.meta.url).href;

function failure(error) {
  const name = error && error.name ? error.name : "";
  return JSON.stringify({ error: name === "PasswordException" ? "password" : "invalid" });
}

export async function extractText(data) {
  let doc;
  try {
    doc = await getDocument({
      data: data.slice(),
      cMapUrl,
      cMapPacked: true,
      isEvalSupported: false,
      disableFontFace: true,
      useSystemFonts: false,
      stopAtErrors: false,
    }).promise;
  } catch (error) {
    return failure(error);
  }
  const pageCount = doc.numPages;
  const pages = [];
  for (let number = 1; number <= pageCount; number++) {
    try {
      const page = await doc.getPage(number);
      const content = await page.getTextContent();
      const items = [];
      for (const item of content.items) {
        if (typeof item.str !== "string" || item.str.trim() === "") {
          continue;
        }
        const [, , c, d, x, y] = item.transform;
        items.push([item.str, x, y, item.width || 0, item.height || Math.hypot(c, d)]);
      }
      pages.push({ number, items });
      page.cleanup();
    } catch (error) {
      pages.push({ number, failed: true, items: [] });
    }
  }
  await doc.destroy();
  return JSON.stringify({ pageCount, pages });
}
