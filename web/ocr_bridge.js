import Tesseract from "./ocr/tesseract.esm.min.js";

const assets = new URL("./ocr/", import.meta.url);
const maxSide = 3000;
const minSide = 1600;
const previewSide = 1600;
const skewSide = 600;
const skewWindow = 15;
const skewLimit = 15;
const idleMs = 120000;
const simdProbe = new Uint8Array([0, 97, 115, 109, 1, 0, 0, 0, 1, 5, 1, 96, 0, 1, 123, 3, 2, 1, 0, 10, 10, 1, 8, 0, 65, 0, 253, 15, 253, 98, 11]);

let pending = null;
let idleTimer = 0;
let active = 0;

function supportsSimd() {
  try {
    return WebAssembly.validate(simdProbe);
  } catch (error) {
    return false;
  }
}

function engine() {
  if (!pending) {
    const core = supportsSimd() ? "tesseract-core-simd-lstm.js" : "tesseract-core-lstm.js";
    pending = Tesseract.createWorker(["eng"], 1, {
      workerPath: new URL("worker.min.js", assets).href,
      corePath: new URL(core, assets).href,
      langPath: assets.href.replace(/\/$/, ""),
      workerBlobURL: false,
      cacheMethod: "none",
      gzip: true,
    }).then(async (worker) => {
      await worker.setParameters({
        tessedit_pageseg_mode: "6",
        preserve_interword_spaces: "1",
        thresholding_method: "2",
      });
      return worker;
    });
    pending.catch(() => {
      pending = null;
    });
  }
  return pending;
}

function scheduleRelease() {
  clearTimeout(idleTimer);
  idleTimer = setTimeout(async () => {
    if (active > 0 || !pending) {
      return;
    }
    const current = pending;
    pending = null;
    try {
      await (await current).terminate();
    } catch (error) {}
  }, idleMs);
}

function imageType(bytes) {
  if (bytes.length > 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    return "image/jpeg";
  }
  if (bytes.length > 8 && bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e && bytes[3] === 0x47) {
    return "image/png";
  }
  if (bytes.length > 12 && bytes[0] === 0x52 && bytes[1] === 0x49 && bytes[2] === 0x46 && bytes[3] === 0x46 && bytes[8] === 0x57 && bytes[9] === 0x45 && bytes[10] === 0x42 && bytes[11] === 0x50) {
    return "image/webp";
  }
  return "";
}

function loadElement(blob) {
  return new Promise((resolve, reject) => {
    const url = URL.createObjectURL(blob);
    const image = new Image();
    image.onload = () => {
      URL.revokeObjectURL(url);
      resolve(image);
    };
    image.onerror = () => {
      URL.revokeObjectURL(url);
      reject(new Error("decode"));
    };
    image.src = url;
  });
}

async function decode(bytes) {
  const type = imageType(bytes);
  if (!type) {
    return null;
  }
  const blob = new Blob([bytes], { type });
  try {
    const bitmap = await createImageBitmap(blob, { imageOrientation: "from-image" });
    return { source: bitmap, width: bitmap.width, height: bitmap.height, close: () => bitmap.close() };
  } catch (error) {}
  try {
    const image = await loadElement(blob);
    return { source: image, width: image.naturalWidth, height: image.naturalHeight, close: () => {} };
  } catch (error) {
    return null;
  }
}

function canvasOf(width, height) {
  const canvas = document.createElement("canvas");
  canvas.width = Math.max(1, Math.round(width));
  canvas.height = Math.max(1, Math.round(height));
  return canvas;
}

function dispose(canvas) {
  canvas.width = 0;
  canvas.height = 0;
}

function skewAngle(image) {
  const scale = skewSide / Math.max(image.width, image.height);
  const canvas = canvasOf(image.width * scale, image.height * scale);
  const w = canvas.width;
  const h = canvas.height;
  const context = canvas.getContext("2d", { willReadFrequently: true });
  context.drawImage(image.source, 0, 0, w, h);
  const pixels = context.getImageData(0, 0, w, h).data;
  dispose(canvas);

  const gray = new Float32Array(w * h);
  for (let i = 0; i < gray.length; i++) {
    gray[i] = 0.299 * pixels[i * 4] + 0.587 * pixels[i * 4 + 1] + 0.114 * pixels[i * 4 + 2];
  }

  const k = skewWindow;
  const pw = w + 2 * k;
  const ph = h + 2 * k;
  const stride = pw + 1;
  const sums = new Float64Array(stride * (ph + 1));
  for (let y = 0; y < ph; y++) {
    const sy = Math.min(h - 1, Math.max(0, y - k));
    let row = 0;
    for (let x = 0; x < pw; x++) {
      row += gray[sy * w + Math.min(w - 1, Math.max(0, x - k))];
      sums[(y + 1) * stride + x + 1] = sums[y * stride + x + 1] + row;
    }
  }

  const area = 4 * k * k;
  const xs = [];
  const ys = [];
  for (let y = 0; y < h; y++) {
    const top = (y + 1) * stride;
    const bottom = (y + 2 * k + 1) * stride;
    for (let x = 0; x < w; x++) {
      const left = x + 1;
      const right = x + 2 * k + 1;
      const total = sums[bottom + right] - sums[top + right] - sums[bottom + left] + sums[top + left];
      if (gray[y * w + x] < (total / area) * 0.85) {
        xs.push(x);
        ys.push(y);
      }
    }
  }
  if (xs.length === 0) {
    return 0;
  }

  const offset = w + 1;
  const bins = new Float64Array(h + 2 * w + 4);
  let best = 0;
  let bestScore = -1;
  for (let step = -skewLimit * 2; step <= skewLimit * 2; step++) {
    const degrees = step / 2;
    const radians = (degrees * Math.PI) / 180;
    const cos = Math.cos(radians);
    const sin = Math.sin(radians);
    bins.fill(0);
    for (let i = 0; i < xs.length; i++) {
      bins[Math.trunc(ys[i] * cos + xs[i] * sin) + offset]++;
    }
    let score = 0;
    for (let i = 0; i < bins.length; i++) {
      score += bins[i] * bins[i];
    }
    if (score > bestScore) {
      bestScore = score;
      best = degrees;
    }
  }
  return best;
}

function straighten(image, angle) {
  const long = Math.max(image.width, image.height);
  const scale = long > maxSide ? maxSide / long : long < minSide ? minSide / long : 1;
  const w = image.width * scale;
  const h = image.height * scale;
  const radians = (angle * Math.PI) / 180;
  const cos = Math.abs(Math.cos(radians));
  const sin = Math.abs(Math.sin(radians));
  const canvas = canvasOf(w * cos + h * sin, w * sin + h * cos);
  const context = canvas.getContext("2d");
  context.fillStyle = "#ffffff";
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.translate(canvas.width / 2, canvas.height / 2);
  context.rotate(radians);
  context.imageSmoothingEnabled = true;
  context.imageSmoothingQuality = "high";
  context.drawImage(image.source, -w / 2, -h / 2, w, h);
  return canvas;
}

async function preview(canvas) {
  const scale = Math.min(1, previewSide / Math.max(canvas.width, canvas.height));
  const small = canvasOf(canvas.width * scale, canvas.height * scale);
  const context = small.getContext("2d");
  context.imageSmoothingEnabled = true;
  context.imageSmoothingQuality = "high";
  context.drawImage(canvas, 0, 0, small.width, small.height);
  const blob = await new Promise((resolve) => small.toBlob(resolve, "image/jpeg", 0.85));
  dispose(small);
  if (!blob) {
    return new Uint8Array(0);
  }
  return new Uint8Array(await blob.arrayBuffer());
}

function box(bbox) {
  return [bbox.x0, bbox.y0, bbox.x1, bbox.y1];
}

function linesOf(blocks) {
  const lines = [];
  for (const block of blocks || []) {
    for (const paragraph of block.paragraphs || []) {
      for (const line of paragraph.lines || []) {
        const text = (line.text || "").replace(/\s+$/, "");
        if (!text.trim()) {
          continue;
        }
        const words = [];
        for (const word of line.words || []) {
          if ((word.text || "").trim()) {
            words.push([word.text, ...box(word.bbox), Math.round(word.confidence || 0)]);
          }
        }
        lines.push([text, ...box(line.bbox), Math.round(line.confidence || 0), words]);
      }
    }
  }
  return lines;
}

function failure(kind) {
  return { result: JSON.stringify({ error: kind }), image: new Uint8Array(0) };
}

export async function recognize(data) {
  const image = await decode(data);
  if (!image) {
    return failure("unreadable");
  }
  active++;
  clearTimeout(idleTimer);
  let canvas = null;
  try {
    let worker;
    try {
      worker = await engine();
    } catch (error) {
      return failure("unavailable");
    }
    const angle = skewAngle(image);
    canvas = straighten(image, angle);
    image.close();
    const { data: output } = await worker.recognize(canvas, {}, { text: false, blocks: true });
    const result = {
      width: canvas.width,
      height: canvas.height,
      angle,
      confidence: Math.round(output.confidence || 0),
      lines: linesOf(output.blocks),
    };
    return { result: JSON.stringify(result), image: await preview(canvas) };
  } catch (error) {
    return failure("unreadable");
  } finally {
    if (canvas) {
      dispose(canvas);
    }
    active--;
    scheduleRelease();
  }
}
