import { getDocument, GlobalWorkerOptions } from "./pdfjs/pdf.min.mjs";

GlobalWorkerOptions.workerSrc = new URL("./pdfjs/pdf.worker.min.mjs", import.meta.url).href;

const cMapUrl = new URL("./pdfjs/cmaps/", import.meta.url).href;
const renderSide = 2400;
const renderMaxScale = 4;

function failure(error) {
  const name = error && error.name ? error.name : "";
  return JSON.stringify({ error: name === "PasswordException" ? "password" : "invalid" });
}

function open(data) {
  return getDocument({
    data: data.slice(),
    cMapUrl,
    cMapPacked: true,
    isEvalSupported: false,
    disableFontFace: true,
    useSystemFonts: false,
    stopAtErrors: false,
  }).promise;
}

export async function extractText(data) {
  let doc;
  try {
    doc = await open(data);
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

export async function renderPage(data, number) {
  let doc;
  let canvas;
  try {
    doc = await open(data);
    const page = await doc.getPage(number);
    const base = page.getViewport({ scale: 1 });
    const scale = Math.min(renderMaxScale, renderSide / Math.max(base.width, base.height));
    const viewport = page.getViewport({ scale });
    canvas = document.createElement("canvas");
    canvas.width = Math.max(1, Math.floor(viewport.width));
    canvas.height = Math.max(1, Math.floor(viewport.height));
    const context = canvas.getContext("2d");
    context.fillStyle = "#ffffff";
    context.fillRect(0, 0, canvas.width, canvas.height);
    await page.render({ canvasContext: context, viewport }).promise;
    const blob = await new Promise((resolve) => canvas.toBlob(resolve, "image/png"));
    page.cleanup();
    return blob ? new Uint8Array(await blob.arrayBuffer()) : new Uint8Array(0);
  } catch (error) {
    return new Uint8Array(0);
  } finally {
    if (canvas) {
      canvas.width = 0;
      canvas.height = 0;
    }
    if (doc) {
      await doc.destroy();
    }
  }
}
