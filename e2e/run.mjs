import { execFileSync, spawn } from "node:child_process";
import { existsSync } from "node:fs";
import { mkdir, readFile, readdir, rm, writeFile } from "node:fs/promises";
import net from "node:net";
import path from "node:path";
import { fileURLToPath } from "node:url";
import puppeteer from "puppeteer-core";
import { googleName, startMockProviders, stripeWebhookSecret } from "./mock_providers.mjs";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "..");
const apiDir = path.resolve(process.env.TRACKBATCH_API_DIR || path.join(root, "../api-trackbatch"));
const webDir = path.join(root, "build/web");
const out = path.join(here, "output");
const fixtures = path.join(root, "test/fixtures");
const realBill = process.env.TRACKBATCH_REAL_BILL || "";
const siteVersion = "2026.01.02-0304";
const builtAppVersion = process.env.APP_VERSION || "";
const chrome =
  process.env.CHROME_PATH ||
  (process.platform === "win32"
    ? "C:/Program Files/Google/Chrome/Application/chrome.exe"
    : process.platform === "darwin"
      ? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
      : "/usr/bin/google-chrome");

const viewports = {
  mobile: { width: 390, height: 844, deviceScaleFactor: 2, isMobile: true, hasTouch: true },
  desktop: { width: 1280, height: 900, deviceScaleFactor: 1 },
};
const languages = { th: "th", en: "en", "zh-Hans": "zh" };
const results = [];

function arb(lang) {
  return readFile(path.join(root, `lib/l10n/app_${languages[lang]}.arb`), "utf8").then(JSON.parse);
}

function format(message, args = {}) {
  const plural = message.match(/^\{(\w+), plural, (.*)\}$/s);
  if (plural) {
    const value = args[plural[1]];
    const forms = {};
    for (const match of plural[2].matchAll(/(=\d+|other)\{((?:[^{}]|\{[^{}]*\})*)\}/g)) {
      forms[match[1]] = match[2];
    }
    message = forms[`=${value}`] ?? forms.other;
  }
  return message.replace(/\{(\w+)\}/g, (_, name) => String(args[name]));
}

async function freePort() {
  return new Promise((resolve) => {
    const server = net.createServer().listen(0, "127.0.0.1", () => {
      const { port } = server.address();
      server.close(() => resolve(port));
    });
  });
}

async function startServer(name, env = {}) {
  const port = await freePort();
  const base = `http://127.0.0.1:${port}`;
  const extra = typeof env === "function" ? env(base) : env;
  const dbPath = path.join(out, `${name}.db`);
  await rm(dbPath, { force: true });
  const binary = path.join(out, process.platform === "win32" ? "server.exe" : "server");
  const child = spawn(binary, [], {
    cwd: out,
    env: {
      PATH: process.env.PATH,
      HOME: process.env.HOME,
      SYSTEMROOT: process.env.SYSTEMROOT,
      ADDR: `127.0.0.1:${port}`,
      DATABASE_PATH: dbPath,
      FLUTTER_WEB_DIR: webDir,
      RATE_LIMIT_PER_MINUTE: "600",
      RATE_LIMIT_BURST: "100",
      ...extra,
    },
  });
  let log = "";
  child.stdout.on("data", (chunk) => (log += chunk));
  child.stderr.on("data", (chunk) => (log += chunk));
  for (let attempt = 0; attempt < 100; attempt++) {
    try {
      if ((await fetch(`${base}/healthz`)).ok) {
        break;
      }
    } catch {}
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  return { base, dbPath, log: () => log, stop: () => child.kill() };
}

async function scenario(name, run) {
  if (process.env.E2E_ONLY && !name.includes(process.env.E2E_ONLY)) {
    return;
  }
  const started = Date.now();
  try {
    await run();
    results.push({ name, ok: true, ms: Date.now() - started });
    console.log(`PASS ${name}`);
  } catch (error) {
    results.push({ name, ok: false, ms: Date.now() - started, error: error.message });
    console.log(`FAIL ${name}: ${error.message}`);
  }
}

function assert(condition, message) {
  if (!condition) {
    throw new Error(message);
  }
}

async function semanticsText(page) {
  return page.evaluate(() =>
    [...document.querySelectorAll("flt-semantics, [role], input, flt-semantics-host a")]
      .map((element) => `${element.getAttribute("aria-label") || ""}\n${element.getAttribute("placeholder") || ""}`)
      .join("\n") + "\n" + (document.querySelector("flt-semantics-host")?.innerText || ""),
  );
}

async function waitForText(page, text, timeout = 30000) {
  const deadline = Date.now() + timeout;
  while (Date.now() < deadline) {
    if ((await semanticsText(page)).includes(text)) {
      return;
    }
    await new Promise((resolve) => setTimeout(resolve, 200));
  }
  throw new Error(`timed out waiting for "${text}"`);
}

async function findNode(page, text, { exact = false, selector = "flt-semantics, [role], input, flt-semantics-host a" } = {}) {
  return page.evaluateHandle(
    (wanted, exactMatch, query) => {
      const candidates = [...document.querySelectorAll(query)];
      const labelOf = (element) =>
        (element.getAttribute("aria-label") || element.getAttribute("placeholder") || element.textContent || "").trim();
      const matches = candidates.filter((element) => {
        const label = labelOf(element);
        return exactMatch ? label === wanted : label.includes(wanted);
      });
      const area = (element) => {
        const rect = element.getBoundingClientRect();
        return rect.width * rect.height || Number.MAX_SAFE_INTEGER;
      };
      matches.sort((a, b) => area(a) - area(b));
      return matches[0] || null;
    },
    text,
    exact,
    selector,
  );
}

async function settledBox(element) {
  let box = await element.boundingBox();
  for (let attempt = 0; box && attempt < 25; attempt += 1) {
    await new Promise((resolve) => setTimeout(resolve, 60));
    const next = await element.boundingBox();
    if (next && Math.abs(next.y - box.y) < 0.5 && Math.abs(next.x - box.x) < 0.5 && Math.abs(next.height - box.height) < 0.5) {
      return next;
    }
    box = next;
  }
  return box;
}

async function click(page, text, options) {
  const deadline = Date.now() + 20000;
  let direction = 400;
  let lastPosition = -1;
  while (Date.now() < deadline) {
    const handle = await findNode(page, text, options);
    const element = handle.asElement();
    let delta = direction;
    if (element) {
      await element.evaluate((node) => node.scrollIntoView({ block: "center" }));
      const box = await settledBox(element);
      if (box && box.height > 0) {
        const middle = box.y + box.height / 2;
        if (middle >= 0 && middle <= page.viewport().height) {
          try {
            await element.click();
          } catch {
            await page.mouse.click(box.x + box.width / 2, middle);
          }
          return;
        }
        delta = middle < 0 ? -400 : 400;
      }
    }
    await scroll(page, delta);
    const position = await page.evaluate(() => document.querySelector("flt-semantics-host")?.innerText.length ?? 0);
    if (!element && position === lastPosition) {
      direction = -direction;
    }
    lastPosition = position;
  }
  const seen = await page.evaluate((wanted) => [...document.querySelectorAll("flt-semantics, [role], input, flt-semantics-host a")]
    .filter((element) => (element.getAttribute("aria-label") || element.getAttribute("placeholder") || element.textContent || "").includes(wanted))
    .map((element) => `${element.tagName} ${JSON.stringify(element.getBoundingClientRect())} ${(element.getAttribute("aria-label") || "").slice(0, 60)}`)
    .join(" || "), text);
  throw new Error(`could not click "${text}": ${seen}`);
}

async function scroll(page, deltaY) {
  const viewport = page.viewport();
  await page.mouse.move(viewport.width / 2, viewport.height / 2);
  await page.mouse.wheel({ deltaY });
  await new Promise((resolve) => setTimeout(resolve, 250));
}

async function typeInto(page, label, value) {
  const modifier = process.platform === "darwin" ? "Meta" : "Control";
  for (let attempt = 0; attempt < 5; attempt += 1) {
    const element = (await findNode(page, label, { selector: "input, textarea" })).asElement();
    if (!element) {
      await scroll(page, -400);
      continue;
    }
    await element.evaluate((node) => node.scrollIntoView({ block: "center" }));
    await new Promise((resolve) => setTimeout(resolve, 300));
    const box = await element.boundingBox();
    if (box) {
      await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
    }
    await new Promise((resolve) => setTimeout(resolve, 300));
    const focused = await page.evaluate(() => ["INPUT", "TEXTAREA"].includes(document.activeElement?.tagName));
    if (!focused) {
      await element.evaluate((node) => node.focus());
      await new Promise((resolve) => setTimeout(resolve, 300));
    }
    await page.keyboard.down(modifier);
    await page.keyboard.press("KeyA", { commands: ["selectAll"] });
    await page.keyboard.up(modifier);
    await page.keyboard.press("Backspace");
    await page.keyboard.type(value);
    await new Promise((resolve) => setTimeout(resolve, 500));
    const applied = await page.evaluate(
      (wanted) => [...document.querySelectorAll("input, textarea")].some((input) => input.value === wanted),
      value,
    );
    if (applied) {
      return;
    }
  }
  throw new Error(`could not type into "${label}"`);
}

async function openTrack(browser, base, { lang = "th", viewport = "desktop", path: route = "/track/", context, consent = "declined", cookies = {} } = {}) {
  const page = await (context ?? browser).newPage();
  await page.setViewport(viewports[viewport]);
  const host = new URL(base).hostname;
  await page.setCookie({ name: "tb_lang", value: lang, domain: host, path: "/" });
  if (consent) {
    await page.setCookie({ name: "tb_consent", value: consent, domain: host, path: "/" });
  }
  for (const [name, value] of Object.entries(cookies)) {
    await page.setCookie({ name, value, domain: host, path: "/" });
  }
  const requests = [];
  const errors = [];
  page.on("request", (request) =>
    requests.push({ url: request.url(), method: request.method(), body: request.postData(), main: request.frame() === page.mainFrame() }),
  );
  page.on("pageerror", (error) => errors.push(error.message));
  page.on("console", (message) => {
    if (message.type() === "error") {
      errors.push(message.text());
    }
  });
  await page.goto(`${base}${route}`, { waitUntil: "networkidle0" });
  await page.waitForSelector("flt-semantics", { timeout: 30000 });
  return { page, requests, errors };
}

async function upload(page, buttonLabel, files) {
  for (let attempt = 1; attempt <= 4; attempt++) {
    try {
      const [chooser] = await Promise.all([
        page.waitForFileChooser({ timeout: 4000 }),
        click(page, buttonLabel, { exact: true }),
      ]);
      await chooser.accept(files);
      return;
    } catch (error) {
      if (attempt === 4) {
        throw new Error(`upload with "${buttonLabel}": ${error.message}`);
      }
      await new Promise((resolve) => setTimeout(resolve, 1000));
    }
  }
}

async function findText(page, text, timeout = 30000) {
  const deadline = Date.now() + timeout;
  let direction = 600;
  let lastScroll = -1;
  while (Date.now() < deadline) {
    if ((await semanticsText(page)).includes(text)) {
      return;
    }
    await scroll(page, direction);
    const position = await page.evaluate(() => document.querySelector("flt-semantics-host")?.innerText.length ?? 0);
    if (position === lastScroll) {
      direction = -direction;
    }
    lastScroll = position;
  }
  throw new Error(`timed out finding "${text}"`);
}

async function scrollDownTo(page, text) {
  for (let attempt = 0; attempt < 40; attempt += 1) {
    if ((await semanticsText(page)).includes(text)) {
      return;
    }
    await scroll(page, 400);
  }
  throw new Error(`"${text}" is not further down`);
}

async function downloadTo(page, dir) {
  await rm(dir, { recursive: true, force: true });
  await mkdir(dir, { recursive: true });
  const session = await page.createCDPSession();
  await session.send("Browser.setDownloadBehavior", { behavior: "allow", downloadPath: dir });
}

async function waitForDownload(dir) {
  for (let attempt = 0; attempt < 100; attempt++) {
    const files = (await readdir(dir)).filter((file) => file.endsWith(".xlsx"));
    if (files.length) {
      return path.join(dir, files[0]);
    }
    await new Promise((resolve) => setTimeout(resolve, 200));
  }
  throw new Error("download did not finish");
}

function inspectWorkbook(file) {
  const script = [
    "import json, sys",
    "from openpyxl import load_workbook",
    "book = load_workbook(sys.argv[1])",
    "print(json.dumps({ws.title: [[c for c in row] for row in ws.iter_rows(values_only=True)] for ws in book.worksheets}, ensure_ascii=False, default=str))",
  ].join("\n");
  return JSON.parse(execFileSync("python3", ["-c", script, file], { encoding: "utf8" }));
}

function assertPrivacy(requests, numbers) {
  for (const request of requests) {
    if (request.main) {
      assert(!/doubleclick|googlesyndication|adsbygoogle|gpt\.js|\/static\/ads\.js/.test(request.url), `ad request in the /track/ document: ${request.url}`);
    }
    for (const number of numbers) {
      assert(!request.url.toUpperCase().includes(number), `tracking number in URL: ${request.url}`);
    }
    if (request.url.endsWith("/api/presence")) {
      assert(request.method === "POST" && !request.body, `presence heartbeat carries data: ${request.body}`);
    }
    if (request.url.endsWith("/api/tracking/check") && request.body) {
      const body = JSON.parse(request.body);
      assert(Object.keys(body).join() === "items", "check body has extra fields");
      for (const item of body.items) {
        assert(Object.keys(item).sort().join() === "carrier,trackingNumber", `check item has extra fields: ${Object.keys(item)}`);
      }
    }
  }
}

const appPaths = [/^\/track\//, /^\/api\/(meta|presence|tracking\/check)$/, /^\/chat\/messages$/, /^\/account\/picture$/, /^\/media\/sponsor\/\d+$/];

function assertAppRequests(requests, base) {
  const origin = new URL(base).origin;
  for (const request of requests) {
    if (!request.main) {
      continue;
    }
    const url = new URL(request.url);
    if (url.protocol === "data:" || url.protocol === "blob:") {
      continue;
    }
    if (url.origin === origin) {
      assert(appPaths.some((allowed) => allowed.test(url.pathname)), `the app called an unexpected path: ${url.pathname}`);
    } else {
      assert(url.origin === "https://fonts.gstatic.com", `the app called another site: ${url.origin}`);
    }
  }
}

function solidPng(file, width, height) {
  const script = [
    "import struct, sys, zlib",
    "w, h = int(sys.argv[2]), int(sys.argv[3])",
    "row = b'\\x00' + bytes([41, 82, 227]) * w",
    "def chunk(kind, data):",
    "    return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)",
    "png = b'\\x89PNG\\r\\n\\x1a\\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(row * h)) + chunk(b'IEND', b'')",
    "open(sys.argv[1], 'wb').write(png)",
  ].join("\n");
  execFileSync("python3", ["-c", script, file, String(width), String(height)]);
}

const syntheticNumbers = [
  "TH10001SYN0001",
  "TH10002SYN0002",
  "TH10004SYN0004",
  "EF000000001TH",
  "EF000000002TH",
  "EF000000003TH",
  "KEXSYN000000001",
  "KEXSYN000000002",
  "TH10010SYN0010",
  "TH10011SYN0011",
];
const kexKey = 101405;

await mkdir(out, { recursive: true });
assert(existsSync(path.join(webDir, "index.html")), "build/web is missing: run flutter build web first");
execFileSync("go", ["build", "-ldflags", `-X main.version=${siteVersion}`, "-o", path.join(out, process.platform === "win32" ? "server.exe" : "server"), "./cmd/server"], { cwd: apiDir, stdio: "inherit" });
const adminBinary = path.join(out, process.platform === "win32" ? "admin.exe" : "admin");
execFileSync("go", ["build", "-o", adminBinary, "./cmd/admin"], { cwd: apiDir, stdio: "inherit" });
const siteTh = JSON.parse(await readFile(path.join(apiDir, "internal/web/locales/th.json"), "utf8"));

const mock = await startMockProviders();
const mockBase = `http://127.0.0.1:${mock.port}`;
const providerEnv = {
  THAILANDPOST_API_TOKEN: "mock-token",
  THAILANDPOST_BASE_URL: `${mockBase}/post/api/v1`,
  SEVENTEENTRACK_API_KEY: "mock-key",
  SEVENTEENTRACK_BASE_URL: `${mockBase}/track/v2.4`,
  METERED_MONTHLY_LOOKUP_LIMIT: "100000",
  METERED_CLIENT_DAILY_LOOKUP_LIMIT: "1000",
};
const plain = await startServer("not-configured");
const live = await startServer("configured", providerEnv);
const limited = await startServer("quota", { ...providerEnv, CLIENT_DAILY_LOOKUP_LIMIT: "1" });
const metered = await startServer("metered", { ...providerEnv, METERED_CLIENT_DAILY_LOOKUP_LIMIT: "3" });
const throttled = await startServer("throttled", {
  ...providerEnv,
  MAX_ITEMS_PER_REQUEST: "2",
  RATE_LIMIT_PER_MINUTE: "20",
  RATE_LIMIT_BURST: "1",
});
const browser = await puppeteer.launch({ executablePath: chrome, headless: true, args: ["--no-first-run", "--no-default-browser-check"] });
const th = await arb("th");

try {
  for (const lang of Object.keys(languages)) {
    const text = await arb(lang);
    for (const viewport of Object.keys(viewports)) {
      await scenario(`${lang} ${viewport}: import, review and export without a tracking service`, async () => {
        const { page, requests, errors } = await openTrack(browser, plain.base, { lang, viewport });
        await waitForText(page, text.trackingNotConfiguredBanner);
        assert((await page.title()) === text.appTitle, `title ${await page.title()}`);
        assert((await page.evaluate(() => document.documentElement.lang)) === lang, "html lang not updated");
        await upload(page, text.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf"), path.join(fixtures, "orders_with_carrier.xlsx")]);
        await waitForText(page, format(text.skippedRows, { count: 2 }));
        await findText(page, "TH10001SYN0001");
        await findText(page, text.searchHint);
        const lastTab = await (await findNode(page, `${text.summaryNotChecked} 11`, { exact: true })).evaluate((node) => {
          const box = node.getBoundingClientRect();
          return { left: box.left, right: box.right, width: innerWidth };
        });
        assert(lastTab.left > 0 && lastTab.right <= lastTab.width, `every status should fit on the screen: ${JSON.stringify(lastTab)}`);
        await page.screenshot({ path: path.join(out, `${lang}-${viewport}.png`) });
        const dir = path.join(out, `download-${lang}-${viewport}`);
        await downloadTo(page, dir);
        await click(page, text.downloadExcelButton);
        const book = inspectWorkbook(await waitForDownload(dir));
        const names = Object.keys(book);
        assert(names.length === 2, `sheets ${names}`);
        assert(book[names[0]][0].includes(text.exportColumnStatus), "PDF sheet header missing status");
        assert(book[names[1]][1].slice(0, 6).join() === "ลำดับ,ชื่อผู้รับ,เลขพัสดุ,ขนส่ง,ยอด COD,หมายเหตุ", "Excel columns changed");
        assert(book[names[1]][2][6] === text.statusNotChecked, `status cell ${book[names[1]][2][6]}`);
        assertPrivacy(requests, syntheticNumbers);
        assertAppRequests(requests, plain.base);
        assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
        await page.close();
      });
    }
  }

  await scenario("check all uses only free carriers; private carriers are checked here on request, then the failed one again", async () => {
    const { page, requests, errors } = await openTrack(browser, live.base);
    await upload(page, th.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf"), path.join(fixtures, "orders_with_carrier.xlsx")]);
    await findText(page, "TH10001SYN0001");
    await click(page, format(th.checkAllButton, { count: 4 }));
    await waitForText(page, format(th.checkFinished, { done: 4, total: 4 }));
    assert(mock.calls.seventeenRefs.length === 0, "check all must not send private carriers to the paid service");
    await waitForText(page, format(th.meteredSectionTitle, { count: 6 }));
    await click(page, format(th.checkMeteredButton, { count: 6 }));
    await waitForText(page, format(th.checkFinished, { done: 6, total: 6 }));
    await waitForText(page, format(th.checkMeteredButton, { count: 1 }));
    const seventeenCalls = mock.calls.seventeen.flat();
    const postCalls = mock.calls.thailandpost.flat();
    assert(new Set(seventeenCalls).size === 6 && seventeenCalls.length === 6, `17track lookups ${seventeenCalls}`);
    assert(new Set(postCalls).size === 4 && postCalls.length === 4, `post lookups ${postCalls}`);
    const kexRefs = mock.calls.seventeenRefs.filter((ref) => ref.number.startsWith("KEX"));
    assert(new Set(kexRefs.map((ref) => ref.number)).size === 2 && kexRefs.every((ref) => ref.carrier === kexKey), `KEX refs ${JSON.stringify(kexRefs)}`);
    await click(page, format(th.checkMeteredButton, { count: 1 }));
    await waitForText(page, format(th.checkFinished, { done: 1, total: 1 }));
    assert(mock.calls.seventeen.at(-1).join() === "TH10004SYN0004", "the second in-site check should only send the failed item");
    await page.screenshot({ path: path.join(out, "checked-desktop.png") });

    await typeInto(page, th.searchHint, "EF000000002TH");
    await waitForText(page, th.statusNotFound);
    await typeInto(page, th.searchHint, "TH10002SYN0002");
    await waitForText(page, th.statusInTransit);
    const shared = (await semanticsText(page)).split("TH10002SYN0002").length - 1;
    assert(shared >= 2, "the shared number should appear for both bills");
    await typeInto(page, th.searchHint, "TH10001SYN0001");
    await page.evaluate(() => {
      window.__opened = [];
      window.open = (url) => {
        window.__opened.push(String(url));
        return null;
      };
    });
    await click(page, "TH10001SYN0001");
    await waitForText(page, th.detailTimeline);
    await waitForText(page, "พัสดุถูกเซ็นรับแล้ว");
    await new Promise((resolve) => setTimeout(resolve, 500));
    await page.screenshot({ path: path.join(out, "detail-desktop.png") });
    await click(page, th.openCarrierWebsite, { exact: true });
    const opened = await page.evaluate(() => window.__opened);
    assert(opened.at(-1) === "https://www.flashexpress.co.th/fle/tracking?se=TH10001SYN0001", `opened ${opened}`);
    assertPrivacy(requests, syntheticNumbers);
    assertAppRequests(requests, live.base);
    assert(!live.log().includes("TH10001SYN0001") && !live.log().includes("EF000000001TH"), "tracking numbers found in server log");
    assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
    await page.close();
  });

  await scenario("rows without a carrier are detected by the tracking service", async () => {
    const { page, requests, errors } = await openTrack(browser, live.base);
    await upload(page, th.pickFilesButton, [path.join(fixtures, "orders_no_carrier.xlsx")]);
    await findText(page, "TH10010SYN0010");
    await waitForText(page, th.carrierOther);
    const before = mock.calls.seventeenRefs.length;
    await click(page, format(th.checkAllButton, { count: 1 }));
    await waitForText(page, format(th.checkFinished, { done: 1, total: 1 }));
    assert(mock.calls.seventeenRefs.length === before, "check all must not send private carriers to the paid service");
    await click(page, format(th.checkMeteredButton, { count: 2 }));
    await waitForText(page, format(th.checkFinished, { done: 2, total: 2 }));
    await findText(page, th.errorCarrierNotDetected);
    const refs = mock.calls.seventeenRefs.slice(before);
    assert(refs.length > 0 && refs.every((ref) => ref.carrier === undefined), `auto-detect refs ${JSON.stringify(refs)}`);
    assert(!refs.some((ref) => ref.number === "EF000000005TH"), "Thailand Post numbers should not go to 17TRACK");
    await page.evaluate(() => {
      window.__opened = [];
      window.open = (url) => {
        window.__opened.push(String(url));
        return null;
      };
    });
    await findText(page, "TH10010SYN0010");
    await click(page, "TH10010SYN0010");
    await waitForText(page, th.detailTimeline);
    await waitForText(page, th.carrierFlash);
    await click(page, th.openCarrierWebsite, { exact: true });
    const opened = await page.evaluate(() => window.__opened);
    assert(opened.at(-1) === "https://www.flashexpress.co.th/fle/tracking?se=TH10010SYN0010", `opened ${opened}`);
    await page.screenshot({ path: path.join(out, "detected-desktop.png") });
    assertPrivacy(requests, syntheticNumbers);
    assertAppRequests(requests, live.base);
    assert(!live.log().includes("TH10010SYN0010") && !live.log().includes("TH10011SYN0011"), "tracking numbers found in server log");
    assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
    await page.close();
  });

  await scenario("numbers without data yet keep loading and update by themselves", async () => {
    const slowMock = await startMockProviders();
    const slow = await startServer("waiting", {
      ...providerEnv,
      SEVENTEENTRACK_BASE_URL: `http://127.0.0.1:${slowMock.port}/track/v2.4`,
    });
    try {
      slowMock.waiting.set("TH10001SYN0001", "Failure");
      slowMock.waiting.set("TH10002SYN0002", "Success");
      const { page, requests, errors } = await openTrack(browser, slow.base);
      await upload(page, th.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf")]);
      await findText(page, "TH10001SYN0001");
      const button = (await semanticsText(page)).match(new RegExp(format(th.checkMeteredButton, { count: 999 }).replace(/[()]/g, "\\$&").replace("999", "(\\d+)")));
      assert(button, "the bill should offer an in-site check");
      const count = Number(button[1]);
      await click(page, format(th.checkMeteredButton, { count }));
      await waitForText(page, format(th.waitingNotice, { count: 2 }));
      await waitForText(page, format(th.checkFinished, { done: count, total: count }));
      const quota = async () => (await (await fetch(`${slow.base}/api/meta`)).json()).quota.metered.usedToday;
      const used = await quota();
      await findText(page, "TH10001SYN0001");
      await waitForText(page, th.statusWaiting);
      await scroll(page, 500);
      assert(!(await semanticsText(page)).includes(th.statusNotFound), "a number without data yet must not be called not found");
      await page.screenshot({ path: path.join(out, "waiting-desktop.png") });

      const checks = () => requests.filter((request) => request.url.endsWith("/api/tracking/check")).length;
      const before = checks();
      slowMock.waiting.delete("TH10001SYN0001");
      await page.waitForResponse((response) => response.url().endsWith("/api/tracking/check"), { timeout: 45000 });
      await waitForText(page, format(th.waitingNotice, { count: 1 }));
      assert(checks() === before + 1, `one request per round, got ${checks() - before}`);
      await page.waitForResponse((response) => response.url().endsWith("/api/tracking/check"), { timeout: 45000 });
      assert(checks() === before + 2 && slowMock.calls.seventeen.at(-1).join() === "TH10002SYN0002", "the second round should only ask for the number still waiting");
      assert((await quota()) === used, "asking again must not use the paid quota");
      await page.setViewport({ ...viewports.desktop, width: viewports.mobile.width, height: viewports.mobile.height });
      await findText(page, "TH10002SYN0002");
      await waitForText(page, th.statusWaiting);
      await scroll(page, 500);
      await page.screenshot({ path: path.join(out, "waiting-mobile.png") });
      const batches = slow.log().split("\n").filter((line) => line.includes('msg="tracking batch"') && line.includes("provider=17track carrier=flash"));
      assert(
        batches.length === 2 && batches[0].includes("answers=carrier_empty:1,sync_failed:1 again=0") && batches[1].includes("results=1") && batches[1].includes("answers=carrier_empty:1 again=1"),
        `the log should tell why numbers wait and stay quiet when nothing changed: ${batches.join(" / ")}`,
      );
      assertPrivacy(requests, syntheticNumbers);
      assertAppRequests(requests, slow.base);
      assert(!slow.log().includes("TH10001SYN0001") && !slow.log().includes("TH10002SYN0002"), "tracking numbers found in server log");
      assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
      await page.close();
    } finally {
      slow.stop();
      await slowMock.close();
    }
  });

  await scenario("quota exceeded keeps checked items and explains the limit", async () => {
    const { page } = await openTrack(browser, limited.base, { viewport: "mobile" });
    await upload(page, th.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf")]);
    await findText(page, "TH10001SYN0001");
    await click(page, format(th.checkAllButton, { count: 2 }));
    await waitForText(page, th.blockingQuotaExceeded);
    await waitForText(page, format(th.retryFailedButton, { count: 1 }));
    await waitForText(page, th.meteredUsedUp);
    await page.screenshot({ path: path.join(out, "quota-mobile.png") });
    await page.close();
  });

  await scenario("private carriers: one row and a bulk check here within the daily quota, then carrier links", async () => {
    const { page, requests, errors } = await openTrack(browser, metered.base, { viewport: "mobile" });
    const numbers = ["TH01234ABCDE5F", "EF123456789TH", "5000000000123", "800000000456", "TH0000000789A", "7100000000654", "7200000000321", "7300000000987", "7400000000111", "5200000000222"];
    await upload(page, th.pickFilesButton, [path.join(fixtures, "guide_sample_bill.pdf")]);
    await findText(page, "TH01234ABCDE5F");
    await waitForText(page, format(th.meteredSectionTitle, { count: 9 }));
    await waitForText(page, format(th.meteredAvailableToday, { count: 3 }));
    await page.screenshot({ path: path.join(out, "metered-section-mobile.png") });
    const before = mock.calls.seventeenRefs.length;
    await click(page, format(th.checkAllButton, { count: 1 }));
    await waitForText(page, format(th.checkFinished, { done: 1, total: 1 }));
    assert(mock.calls.seventeenRefs.length === before, "check all must not send private carriers to the paid service");
    await page.evaluate(() => {
      window.__opened = [];
      window.open = (url) => {
        window.__opened.push(String(url));
        return null;
      };
    });

    await click(page, "5000000000123");
    await waitForText(page, format(th.checkInSiteHint, { count: 3 }));
    await click(page, th.checkInSiteButton, { exact: true });
    await waitForText(page, th.detailTimeline);
    const single = [...new Set(mock.calls.seventeenRefs.slice(before).map((ref) => ref.number))];
    assert(single.join() === "5000000000123", `one-row check sent ${single}`);
    await click(page, th.closeButton, { exact: true });

    await waitForText(page, format(th.meteredAvailableToday, { count: 2 }));
    await click(page, format(th.checkMeteredButton, { count: 2 }));
    await waitForText(page, format(th.checkFinished, { done: 2, total: 2 }));
    await waitForText(page, th.meteredUsedUp);
    await waitForText(page, format(th.meteredSectionTitle, { count: 7 }));
    const sent = new Set(mock.calls.seventeenRefs.slice(before).map((ref) => ref.number));
    assert(sent.size === 3, `in-site checks sent ${[...sent]}`);

    await click(page, "7300000000987");
    await waitForText(page, th.openCarrierWebsite);
    assert(!(await findNode(page, th.checkInSiteButton, { exact: true })).asElement(), "no in-site check once the quota is used up");
    await page.screenshot({ path: path.join(out, "metered-mobile.png") });
    await click(page, th.openCarrierWebsite, { exact: true });
    const opened = await page.evaluate(() => window.__opened);
    assert(opened.at(-1) === "https://www.best-inc.co.th/track?bills=7300000000987", `opened ${opened}`);

    const meta = await (await fetch(`${metered.base}/api/meta`)).json();
    assert(meta.quota.metered.clientUsedToday === 3 && meta.quota.metered.available === 0, `metered quota ${JSON.stringify(meta.quota.metered)}`);
    assert(meta.carriers.find((c) => c.code === "thailandpost").metered === false, "Thailand Post must stay free");
    assertPrivacy(requests, numbers);
    assertAppRequests(requests, metered.base);
    assert(!numbers.some((number) => metered.log().includes(number)), "tracking numbers found in server log");
    assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
    await page.close();
  });

  await scenario("rate-limited checks wait for Retry-After and finish every batch", async () => {
    const { page, requests } = await openTrack(browser, throttled.base);
    const statuses = [];
    page.on("response", (response) => {
      if (response.url().endsWith("/api/tracking/check")) {
        statuses.push(response.status());
      }
    });
    await upload(page, th.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf")]);
    await findText(page, "TH10001SYN0001");
    await click(page, format(th.checkAllButton, { count: 2 }));
    await waitForText(page, format(th.checkFinished, { done: 2, total: 2 }), 60000);
    await click(page, format(th.checkMeteredButton, { count: 4 }));
    await waitForText(page, format(th.checkFinished, { done: 4, total: 4 }), 60000);
    assert(statuses.includes(429), `expected the server to rate limit at least once, got ${statuses.join(",")}`);
    assert(statuses.filter((status) => status === 200).length === 3, `expected 3 successful batches, got ${statuses.join(",")}`);
    assert(!(await semanticsText(page)).includes(th.blockingRateLimited), "rate limit banner should not appear");
    assertPrivacy(requests, syntheticNumbers);
    assertAppRequests(requests, throttled.base);
    await page.close();
  });

  await scenario("photos and scanned pages are read in the browser; unreadable files are reported", async () => {
    const { page, requests, errors } = await openTrack(browser, plain.base, { viewport: "mobile" });
    const broken = path.join(out, "broken.jpg");
    await writeFile(broken, "not an image");
    await upload(page, th.takePhotoButton, [path.join(fixtures, "photo_bill.jpg")]);
    await waitForText(page, format(th.checkAllButton, { count: 3 }), 90000);
    await findText(page, "EF000000014TH");
    await findText(page, th.issuePhotoUncertain);
    await upload(page, th.addMoreFilesButton, [
      path.join(fixtures, "scanned_bill.pdf"),
      path.join(fixtures, "mixed_bill.pdf"),
      path.join(fixtures, "corrupted.xlsx"),
      broken,
    ]);
    await waitForText(page, format(th.checkAllButton, { count: 7 }), 90000);
    await findText(page, format(th.xlsxUnreadable, { fileName: "corrupted.xlsx" }));
    await findText(page, format(th.imageUnreadable, { fileName: "broken.jpg" }));
    await findText(page, "EF000000009TH");
    await findText(page, "TH10006SYN0006");
    await findText(page, "TH10005SYN0005");
    await upload(page, th.addMoreFilesButton, [path.join(fixtures, "jt_receipt.jpg")]);
    await waitForText(page, format(th.checkAllButton, { count: 9 }), 90000);
    await findText(page, "800000000017");
    await findText(page, "800000000024");
    await findText(page, "EF000000014TH");
    await click(page, "EF000000014TH");
    await waitForText(page, th.photoSnippetLabel);
    await page.screenshot({ path: path.join(out, "photo-detail-mobile.png") });
    const stored = await page.evaluate(async () => (indexedDB.databases ? (await indexedDB.databases()).map((db) => db.name) : []));
    assert(stored.length === 0, `IndexedDB used: ${stored.join(",")}`);
    const origin = new URL(plain.base).origin;
    for (const request of requests) {
      const url = new URL(request.url);
      assert(url.origin === origin || url.protocol === "data:" || url.protocol === "blob:" || url.hostname === "fonts.gstatic.com", `request outside the site: ${request.url}`);
      if (request.method !== "GET") {
        assert(url.pathname.startsWith("/api/"), `unexpected ${request.method} ${url.pathname}`);
      }
    }
    assert(requests.some((request) => request.url.endsWith("/track/ocr/eng.traineddata.gz")), "OCR data was not loaded from the site");
    assert(!errors.some((error) => /Content Security Policy|Refused to/.test(error)), `CSP errors: ${errors.join(" | ")}`);
    assertPrivacy(requests, ["EF000000014TH", "EF000000009TH", "TH10006SYN0006", "TH10005SYN0005", "800000000017", "800000000024"]);
    assertAppRequests(requests, plain.base);
    await page.close();
  });

  await scenario("direct /track/ links and refresh load the app", async () => {
    const { page } = await openTrack(browser, plain.base, { path: "/track/some/deep/link" });
    await waitForText(page, th.dropZoneTitle);
    await page.reload({ waitUntil: "networkidle0" });
    await page.waitForSelector("flt-semantics", { timeout: 30000 });
    await waitForText(page, th.dropZoneTitle);
    const redirect = await fetch(`${plain.base}/track`, { redirect: "manual" });
    assert(redirect.status === 301 && redirect.headers.get("location") === "/track/", "missing /track redirect");
    await page.close();
  });

  await scenario("language choice is shared between site pages and the app", async () => {
    const page = await browser.newPage();
    await page.setViewport(viewports.desktop);
    await page.goto(`${plain.base}/guide?lang=en`, { waitUntil: "networkidle0" });
    assert((await page.evaluate(() => document.documentElement.lang)) === "en", "guide should be English");
    await page.goto(`${plain.base}/track/`, { waitUntil: "networkidle0" });
    await page.waitForSelector("flt-semantics", { timeout: 30000 });
    const en = await arb("en");
    const zh = await arb("zh-Hans");
    await waitForText(page, en.trackingNotConfiguredBanner);
    await click(page, en.languageLabel);
    await click(page, "简体中文", { exact: true });
    await waitForText(page, zh.trackingNotConfiguredBanner);
    await page.goto(`${plain.base}/privacy`, { waitUntil: "networkidle0" });
    assert((await page.evaluate(() => document.documentElement.lang)) === "zh-Hans", "privacy page should follow the app language");
    await page.close();
  });

  await scenario("site menu opens pages in the same tab and asks before leaving loaded bills", async () => {
    const { page, errors } = await openTrack(browser, plain.base);
    const tabs = (await browser.pages()).length;
    await Promise.all([
      page.waitForNavigation({ waitUntil: "networkidle0" }),
      click(page, th.navNearby, { exact: true }),
    ]);
    assert(new URL(page.url()).pathname === "/nearby", `menu went to ${page.url()}`);
    await page.goto(`${plain.base}/track/`, { waitUntil: "networkidle0" });
    await page.waitForSelector("flt-semantics", { timeout: 30000 });
    await Promise.all([
      page.waitForNavigation({ waitUntil: "networkidle0" }),
      click(page, th.navGuide, { exact: true }),
    ]);
    assert(new URL(page.url()).pathname === "/guide", `menu went to ${page.url()}`);
    assert((await browser.pages()).length === tabs, "the guide should open in the same tab");

    await page.goto(`${plain.base}/track/`, { waitUntil: "networkidle0" });
    await page.waitForSelector("flt-semantics", { timeout: 30000 });
    await Promise.all([
      page.waitForNavigation({ waitUntil: "networkidle0" }),
      click(page, th.navArticles, { exact: true }),
    ]);
    assert(new URL(page.url()).pathname === "/articles", `menu went to ${page.url()}`);
    const cards = await page.$$eval(".article-card", (nodes) => nodes.map((node) => node.getAttribute("href")));
    assert(cards.length >= 3, `the list shows ${cards.length} articles`);
    for (const viewport of ["mobile", "desktop"]) {
      await page.setViewport(viewports[viewport]);
      for (const card of cards) {
        await page.goto(`${plain.base}/articles`, { waitUntil: "networkidle0" });
        await Promise.all([page.waitForNavigation({ waitUntil: "networkidle0" }), page.click(`.article-card[href="${card}"]`)]);
        const seen = await page.evaluate(() => ({
          path: location.pathname,
          overflow: document.documentElement.scrollWidth > window.innerWidth,
          broken: [...document.querySelectorAll(".article-toc a")].filter((link) => !document.querySelector(link.hash)).length,
          entries: document.querySelectorAll(".article-toc a").length,
        }));
        assert(seen.path === card && !seen.overflow && seen.entries >= 4 && seen.broken === 0, `${viewport} ${card}: ${JSON.stringify(seen)}`);
        await page.screenshot({ path: path.join(out, `article-${card.split("/").pop()}-${viewport}.png`), fullPage: true });
      }
    }

    await page.goto(`${plain.base}/track/`, { waitUntil: "networkidle0" });
    await page.waitForSelector("flt-semantics", { timeout: 30000 });
    await upload(page, th.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf")]);
    await waitForText(page, "synthetic_bill.pdf");
    await click(page, th.navHome, { exact: true });
    await waitForText(page, th.leavePageConfirmTitle);
    await click(page, th.cancelButton, { exact: true });
    await new Promise((resolve) => setTimeout(resolve, 500));
    assert(new URL(page.url()).pathname === "/track/", `cancel left the app for ${page.url()}`);
    await waitForText(page, "synthetic_bill.pdf");
    await click(page, th.navPrivacy, { exact: true });
    await waitForText(page, th.leavePageConfirmTitle);
    await Promise.all([
      page.waitForNavigation({ waitUntil: "networkidle0" }),
      click(page, th.leavePageButton, { exact: true }),
    ]);
    assert(new URL(page.url()).pathname === "/privacy", `confirm went to ${page.url()}`);
    assert((await browser.pages()).length === tabs, "leaving should not open a new tab");
    assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
    await page.close();
  });

  await scenario("home page: the bill story waits until it is seen, ends on the full card and keeps still for reduced motion", async () => {
    const story = (page) => page.$eval("[data-story]", (node) => {
      const opacity = (query) => [...node.querySelectorAll(query)].filter((item) => item.offsetParent).map((item) => Number(getComputedStyle(item).opacity));
      const moves = node.getAnimations({ subtree: true });
      return {
        waiting: node.classList.contains("story-wait"),
        paused: moves.filter((move) => move.playState === "paused").length,
        moving: moves.filter((move) => move.playState !== "finished").length,
        length: Math.max(0, ...moves.map((move) => move.effect.getComputedTiming().endTime)),
        rows: opacity(".mock-rows code").length,
        shown: opacity(".mock-rows code, .mock-status, .mock-stat b, .mock-head, .mock-toast"),
        hidden: opacity(".mock-sheet, .mock-wait, .mock-press"),
      };
    });
    const complete = (state, rows) => state.rows === rows && state.shown.length === rows * 2 + 5 && state.shown.every((value) => value === 1) && state.hidden.every((value) => value === 0);
    await Promise.all(Object.keys(languages).flatMap((lang) => Object.keys(viewports).flatMap((viewport) => ["play", "still"].map(async (mode) => {
      const context = await browser.createBrowserContext();
      const page = await context.newPage();
      const errors = [];
      page.on("pageerror", (error) => errors.push(error.message));
      page.on("console", (message) => message.type() === "error" && errors.push(message.text()));
      await page.setViewport({ ...viewports[viewport], height: viewport === "mobile" ? 700 : 900 });
      await page.emulateMediaFeatures([{ name: "prefers-reduced-motion", value: mode === "still" ? "reduce" : "no-preference" }]);
      const host = new URL(plain.base).hostname;
      await page.setCookie({ name: "tb_lang", value: lang, domain: host, path: "/" }, { name: "tb_consent", value: "declined", domain: host, path: "/" });
      await page.goto(`${plain.base}/`, { waitUntil: "networkidle0" });
      const where = `${lang} ${viewport} ${mode}`;
      const rows = viewport === "mobile" ? 3 : 5;
      const first = await story(page);
      if (mode === "still") {
        assert(first.moving === 0 && complete(first, rows), `${where}: the full card should show at once: ${JSON.stringify(first)}`);
      } else {
        assert(first.length > 0 && first.length <= 5000, `${where}: the story should end within five seconds: ${first.length}`);
        if (viewport === "mobile") {
          assert(first.waiting && first.paused > 0, `${where}: the story should wait below the fold: ${JSON.stringify(first)}`);
          await page.$eval("[data-story]", (node) => node.scrollIntoView({ block: "center" }));
        }
        await page.waitForFunction(() => {
          const node = document.querySelector("[data-story]");
          return !node.classList.contains("story-wait") && node.getAnimations({ subtree: true }).every((move) => move.playState === "finished");
        }, { timeout: 15000 });
        const last = await story(page);
        assert(complete(last, rows), `${where}: the story should end on the full card: ${JSON.stringify(last)}`);
      }
      const layout = await page.evaluate(async () => {
        for (const image of document.querySelectorAll("main img[src*='/static/carriers/']")) {
          image.loading = "eager";
          await image.decode();
        }
        return {
          overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
          cut: [...document.querySelectorAll(".step-shot")].filter((shot) => shot.scrollHeight > shot.clientHeight || shot.scrollWidth > shot.clientWidth).length,
          shots: document.querySelectorAll(".step-shot").length,
          tiles: document.querySelectorAll(".carrier-tile img").length,
        };
      });
      assert(layout.overflow <= 0 && layout.cut === 0 && layout.shots === 4 && layout.tiles === 9, `${where}: layout ${JSON.stringify(layout)}`);
      assert(errors.length === 0, `${where}: console errors ${errors.join(" | ")}`);
      await context.close();
    }))));
  });

  await scenario("cookie consent: decline keeps the language for the session only, accept remembers it", async () => {
    for (const viewport of ["mobile", "desktop"]) {
      const context = await browser.createBrowserContext();
      const page = await context.newPage();
      await page.setViewport(viewports[viewport]);
      const jar = async () => Object.fromEntries((await context.cookies()).map((c) => [c.name, c]));
      await page.goto(`${plain.base}/guide`, { waitUntil: "networkidle0" });
      assert(await page.$("[data-consent-bar]"), "the consent bar should show on the first visit");
      await page.evaluate(() => window.scrollTo(0, document.body.scrollHeight / 2));
      await new Promise((resolve) => setTimeout(resolve, 200));
      const bar = await page.$eval("[data-consent-bar]", (node) => {
        const rect = node.getBoundingClientRect();
        return { position: getComputedStyle(node).position, bottom: Math.round(rect.bottom), height: window.innerHeight };
      });
      assert(bar.position === "sticky" && Math.abs(bar.bottom - bar.height) <= 1, `${viewport} consent bar should stick to the bottom of the screen: ${JSON.stringify(bar)}`);
      await page.evaluate(() => localStorage.setItem("trackbatch.lang", "en"));
      await Promise.all([page.waitForNavigation(), page.click('[data-consent-bar] button[value="declined"]')]);
      assert(new URL(page.url()).pathname === "/guide", `decline went to ${page.url()}`);
      assert(!(await page.$("[data-consent-bar]")), "the consent bar should go away after declining");
      assert((await page.evaluate(() => localStorage.getItem("trackbatch.lang"))) === null, "declining should clear stored language");
      await page.click("[data-lang-menu] summary");
      await page.waitForSelector('[data-lang-option="en"]', { visible: true });
      await Promise.all([page.waitForNavigation(), page.click('[data-lang-option="en"]')]);
      let cookies = await jar();
      assert(cookies.tb_consent?.value === "declined", "consent cookie should say declined");
      assert(cookies.tb_lang?.value === "en" && cookies.tb_lang.session, "declined language cookie should be a session cookie");
      await page.goto(`${plain.base}/privacy#cookies`, { waitUntil: "networkidle0" });
      await Promise.all([page.waitForNavigation(), page.click('.consent-panel button[value="accepted"]')]);
      cookies = await jar();
      assert(cookies.tb_consent?.value === "accepted", "consent cookie should say accepted");
      assert(cookies.tb_lang?.value === "en" && !cookies.tb_lang.session, "accepted language cookie should persist");
      assert((await page.evaluate(() => localStorage.getItem("trackbatch.lang"))) === "en", "accepting should store the language");
      const overflow = await page.evaluate(() => document.documentElement.scrollWidth > window.innerWidth);
      assert(!overflow, `${viewport} privacy page overflows horizontally`);
      await page.goto(`${plain.base}/guide`, { waitUntil: "networkidle0" });
      assert(!(await page.evaluate(() => document.documentElement.scrollWidth > window.innerWidth)), `${viewport} guide overflows horizontally`);
      await page.screenshot({ path: path.join(out, `guide-${viewport}.png`), fullPage: true });
      await context.close();
    }
  });

  const nearbyLabels = JSON.parse(await readFile(path.join(apiDir, "internal/web/locales/th.json"), "utf8"));
  const tileImage = Buffer.from("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==", "base64");
  const openNearby = async (base, viewport, permissions, tilesWork = () => true) => {
    const context = await browser.createBrowserContext();
    await context.overridePermissions(base, permissions);
    const page = await context.newPage();
    await page.setViewport(viewports[viewport]);
    await page.setGeolocation({ latitude: 13.765123, longitude: 100.647389 });
    await page.setCookie({ name: "tb_consent", value: "declined", domain: "127.0.0.1", path: "/" });
    const maps = [];
    const tiles = [];
    const others = [];
    const errors = [];
    page.on("pageerror", (error) => errors.push(error.message));
    page.on("console", (message) => message.type() === "error" && errors.push(message.text()));
    await page.setRequestInterception(true);
    page.on("request", (request) => {
      const url = new URL(request.url());
      if (url.origin === "https://tile.openstreetmap.org") {
        tiles.push({ url, referer: request.headers().referer });
        if (tilesWork()) {
          request.respond({ status: 200, contentType: "image/png", body: tileImage });
        } else {
          request.abort();
        }
        return;
      }
      if (url.origin === "https://www.google.com") {
        maps.push({ url, referer: request.headers().referer });
        request.respond({ status: 200, contentType: "text/html; charset=utf-8", body: `<body style="margin:0;background:#dbeafe"><p>${url.searchParams.get("q").replace(/[<&]/g, "")}</p>` });
        return;
      }
      if (url.protocol !== "data:") {
        others.push(`${request.method()} ${request.url()} ${request.postData() || ""}`);
      }
      request.continue();
    });
    await page.goto(`${base}/nearby`, { waitUntil: "networkidle0" });
    const press = async (selector) => {
      await page.$eval(selector, (node) => node.scrollIntoView({ block: "center" }));
      await page.click(selector);
    };
    const shown = async (title, count) => {
      await page.waitForFunction(
        (wanted) => document.querySelector("[data-nearby-title]").textContent === wanted
          && document.querySelector(".nearby-frame.is-current")
          && !document.querySelector(".nearby-stage.is-loading")
          && !document.querySelector("[data-nearby-locate]").disabled,
        { timeout: 10000 },
        title,
      ).catch(async () => {
        throw new Error(`${viewport} waited for "${title}" but saw "${await page.$eval("[data-nearby-title]", (node) => node.textContent)}"`);
      });
      assert(maps.length === count, `${viewport} "${title}": expected ${count} map loads, got ${maps.length}`);
      const view = await page.evaluate(() => ({
        current: document.querySelectorAll(".nearby-frame.is-current").length,
        visible: [...document.querySelectorAll(".nearby-frame")].filter((node) => getComputedStyle(node).visibility === "visible").length,
        frames: document.querySelectorAll(".nearby-frame").length,
        top: Math.round(document.querySelector("[data-nearby-map]").getBoundingClientRect().top),
        header: Math.round(document.querySelector(".site-header").getBoundingClientRect().bottom),
        height: window.innerHeight,
        overflow: document.documentElement.scrollWidth - window.innerWidth,
        src: document.querySelector(".nearby-frame.is-current").src,
        link: document.querySelector("[data-nearby-open]").href,
      }));
      assert(view.current === 1 && view.visible === 1, `${viewport} one map should show: ${JSON.stringify(view)}`);
      assert(view.frames <= 6, `${viewport} too many maps kept: ${view.frames}`);
      assert(view.top >= view.header - 1 && view.top < view.height / 2, `${viewport} the map should come into view: ${JSON.stringify(view)}`);
      assert(view.overflow <= 0, `${viewport} the page overflows by ${view.overflow}px`);
      return { q: new URL(view.src).searchParams.get("q"), link: new URL(view.link).searchParams.get("query") };
    };
    return { context, page, maps, tiles, others, errors, press, shown };
  };

  await scenario("couriers near me: the Google map waits for the visitor, opened maps are reused, and the place goes only to Google", async () => {
    const mapsKey = "test-maps-embed-key-000";
    const near = await startServer("nearby", { GOOGLE_MAPS_EMBED_KEY: mapsKey });
    try {
      for (const viewport of ["mobile", "desktop"]) {
        const { context, page, maps, tiles, others, errors, press, shown } = await openNearby(near.base, viewport, ["geolocation"]);
        const nearArea = (area) => nearbyLabels["nearby.map.near"].replace("{area}", area);
        const me = nearArea("แขวงหัวหมาก เขตบางกะปิ กรุงเทพมหานคร");
        assert(maps.length === 0 && !(await page.$("iframe")), "the map should wait for the visitor");

        await press("[data-nearby-locate]");
        await shown(`${nearbyLabels["nearby.courier.all"]} · ${me}`, 1);
        const first = maps[0].url;
        assert(first.pathname === "/maps/embed/v1/search", `map address ${first.pathname}`);
        assert(first.searchParams.get("key") === mapsKey && first.searchParams.get("language") === "th", "the map should get the key and the language");
        assert(first.searchParams.get("q") === "จุดส่งพัสดุ near แขวงหัวหมาก เขตบางกะปิ กรุงเทพมหานคร", `the map should search by area name: ${first.searchParams.get("q")}`);
        assert(maps.every(({ url }) => [...url.searchParams.keys()].sort().join() === "key,language,q"), `the map should not get coordinates: ${first}`);
        assert(maps[0].referer === `${near.base}/`, `Google should see only the site address: ${maps[0].referer}`);

        await press('[data-nearby-courier="flash"]');
        await shown(`${nearbyLabels["carrier.flash"]} · ${me}`, 2);
        assert((await page.$eval('[data-nearby-courier="flash"]', (node) => node.getAttribute("aria-pressed"))) === "true", "the chosen courier should be marked");
        await press('[data-nearby-courier="all"]');
        await shown(`${nearbyLabels["nearby.courier.all"]} · ${me}`, 2);
        await press("[data-nearby-locate]");
        await shown(`${nearbyLabels["nearby.courier.all"]} · ${me}`, 2);
        await page.screenshot({ path: path.join(out, `nearby-${viewport}.png`), fullPage: true });

        await press('[data-nearby-courier="jt"]');
        await shown(`${nearbyLabels["carrier.jt"]} · ${me}`, 3);
        await page.type("[data-nearby-area]", "  บางแค   กรุงเทพ ");
        await page.keyboard.press("Enter");
        const typed = await shown(`${nearbyLabels["carrier.jt"]} · ${nearArea("บางแค กรุงเทพ")}`, 4);
        assert(typed.q === "J&T Express near บางแค กรุงเทพ" && typed.link === typed.q, `typed area search: ${JSON.stringify(typed)}`);
        await press("[data-nearby-locate]");
        await shown(`${nearbyLabels["carrier.jt"]} · ${me}`, 4);

        let loads = 4;
        for (const code of ["thailandpost", "kex", "spx", "lex"]) {
          await press(`[data-nearby-courier="${code}"]`);
          await shown(`${nearbyLabels[`nearby.courier.${code}`] || nearbyLabels[`carrier.${code}`]} · ${me}`, ++loads);
        }
        await press('[data-nearby-courier="flash"]');
        await shown(`${nearbyLabels["carrier.flash"]} · ${me}`, ++loads);

        const leaked = others.filter((entry) => /13\.7|100\.6|%E0%B8%9A%E0%B8%B2%E0%B8%87|บางแค/.test(entry));
        assert(leaked.length === 0, `the place reached our server: ${leaked.join(" | ")}`);
        assert(others.filter((entry) => entry.includes("/static/places/")).length === 1, "the list of places should load once");
        assert(maps.every(({ url }) => !/13\.7|100\.6/.test(decodeURIComponent(url.href))), "Google should not get the coordinates");

        for (const [latitude, longitude, area] of [
          [7.0086, 100.4747, "ตำบลหาดใหญ่ อำเภอหาดใหญ่ สงขลา"],
          [16.7131, 98.5747, "ตำบลแม่สอด อำเภอแม่สอด ตาก"],
        ]) {
          await page.setGeolocation({ latitude, longitude });
          await press("[data-nearby-locate]");
          await shown(`${nearbyLabels["carrier.flash"]} · ${nearArea(area)}`, ++loads);
        }
        await page.setGeolocation({ latitude: 1.3521, longitude: 103.8198 });
        await press("[data-nearby-locate]");
        await page.waitForSelector("[data-nearby-error]:not([hidden])", { timeout: 10000 });
        assert((await page.$eval("[data-nearby-error]", (node) => node.textContent)) === nearbyLabels["nearby.error.outside"], "a place outside Thailand should say what to do");
        assert(others.every((entry) => entry.split(" ")[1].startsWith(near.base)), `unexpected requests: ${others.join(" | ")}`);
        assert(tiles.length === 0 && !others.some((entry) => entry.includes("/leaflet/")), "the pin map should wait until the visitor wants to place a pin");
        const kept = await page.evaluate(() => JSON.stringify({ ...localStorage, ...sessionStorage }) + document.cookie + location.href);
        assert(!/13\.7|บางแค/.test(kept) && kept.endsWith("/nearby"), `the place was stored: ${kept}`);
        assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
        await context.close();
      }

      const denied = await openNearby(near.base, "mobile", []);
      await denied.press('[data-nearby-courier="flash"]');
      await denied.page.waitForSelector("[data-nearby-error]:not([hidden])", { timeout: 20000 });
      assert((await denied.page.$eval("[data-nearby-error]", (node) => node.textContent)) === nearbyLabels["nearby.error.denied"], "a refused location should say what to do");
      assert(denied.maps.length === 0, "a refused location should not load a map");
      await denied.page.type("[data-nearby-area]", "บางแค");
      await denied.page.keyboard.press("Enter");
      await denied.shown(`${nearbyLabels["carrier.flash"]} · ${nearbyLabels["nearby.map.near"].replace("{area}", "บางแค")}`, 1);
      assert(await denied.page.$eval("[data-nearby-error]", (node) => node.hidden), "the message should go away after a typed area");
      await denied.context.close();
    } finally {
      near.stop();
    }

    const links = await openNearby(plain.base, "mobile", []);
    const found = await links.page.$$eval("a[data-nearby-link]", (nodes) => nodes.map((node) => ({ href: node.href, target: node.target })));
    assert(found.length === 10 && found.every((link) => link.href.startsWith("https://www.google.com/maps/search/?api=1&query=") && link.target === "_blank"), `without a key every courier should open Google Maps: ${JSON.stringify(found)}`);
    assert(!(await links.page.$("[data-nearby]")) && links.maps.length === 0, "without a key the page should not try to load a map");
    await links.page.screenshot({ path: path.join(out, "nearby-links-mobile.png"), fullPage: true });
    assert(links.errors.length === 0, `console errors: ${links.errors.join(" | ")}`);
    await links.context.close();
  });

  await scenario("couriers near me: a pin the visitor places picks the area when the device is wrong", async () => {
    const near = await startServer("nearby-pin", { GOOGLE_MAPS_EMBED_KEY: "test-maps-embed-key-000" });
    try {
      for (const viewport of ["mobile", "desktop"]) {
        let working = true;
        const { context, page, maps, tiles, others, errors, press, shown } = await openNearby(near.base, viewport, ["geolocation"], () => working);
        const nearArea = (area) => nearbyLabels["nearby.map.near"].replace("{area}", area);
        const all = nearbyLabels["nearby.courier.all"];
        const read = (selector) => page.$eval(selector, (node) => (node.closest("[hidden]") ? null : node.textContent));
        const picking = async (area) => {
          await page.waitForFunction((wanted) => {
            const text = document.querySelector("[data-nearby-picked]");
            return !text.closest("[hidden]") && !document.querySelector("[data-nearby-picker-pin][hidden]") && text.textContent === wanted;
          }, { timeout: 10000 }, area).catch(async () => {
            throw new Error(`${viewport} the pin should be at "${area}" but is at "${await read("[data-nearby-picked]")}"`);
          });
          const view = await page.evaluate(() => {
            const map = document.querySelector("[data-nearby-picker-map]").getBoundingClientRect();
            const pin = document.querySelector("[data-nearby-picker-pin]").getBoundingClientRect();
            const credit = document.querySelector(".leaflet-control-attribution");
            const box = credit.getBoundingClientRect();
            const middle = document.elementFromPoint(map.x + map.width / 2, map.y + map.height / 2);
            return {
              tip: [Math.round(pin.x + pin.width / 2 - map.x - map.width / 2), Math.round(pin.bottom - map.y - map.height / 2)],
              onTop: document.querySelector("[data-nearby-picker-map]").contains(middle),
              credit: credit.textContent,
              link: credit.querySelector("a").href,
              creditInside: box.left >= map.left && box.bottom <= map.bottom + 1 && box.width > 60,
              overflow: document.documentElement.scrollWidth - window.innerWidth,
              links: document.querySelector("[data-nearby-links]").hidden,
            };
          });
          assert(Math.abs(view.tip[0]) <= 1 && Math.abs(view.tip[1]) <= 3, `${viewport} the tip of the pin should be the middle of the map: ${view.tip}`);
          assert(view.onTop, `${viewport} the pin map should cover the Google map`);
          assert(view.credit === "© OpenStreetMap contributors" && view.link === "https://www.openstreetmap.org/copyright" && view.creditInside, `${viewport} the map credit should be visible: ${JSON.stringify(view)}`);
          assert(view.overflow <= 0 && view.links, `${viewport} pin view: ${JSON.stringify(view)}`);
          assert((await read("[data-nearby-title]")) === nearbyLabels["nearby.pin.help"], `${viewport} the heading should say how to place the pin`);
        };

        await press("[data-nearby-pin]");
        await picking("ตำบลบางพระ อำเภอศรีราชา ชลบุรี");
        assert(tiles.length > 0 && maps.length === 0, `${viewport} placing a pin should load only the pin map`);
        assert(tiles.every(({ url }) => /^\/\d+\/\d+\/\d+\.png$/.test(url.pathname) && !url.search), `tile address ${tiles[0].url}`);
        assert(tiles.every(({ referer }) => referer === `${near.base}/`), `OpenStreetMap should see the site address: ${tiles[0].referer}`);
        await press("[data-nearby-pin-cancel]");
        assert((await read("[data-nearby-title]")) === nearbyLabels["nearby.map.waiting"] && (await read("[data-nearby-picked]")) === null, `${viewport} cancel should go back to the empty map`);

        await page.setGeolocation({ latitude: 13.7563, longitude: 100.5018, accuracy: 25000 });
        await press("[data-nearby-locate]");
        const wrong = nearArea("แขวงบวรนิเวศ เขตพระนคร กรุงเทพมหานคร");
        await shown(`${all} · ${wrong}`, 1);
        assert((await read("[data-nearby-rough]")) === nearbyLabels["nearby.pin.rough"].replace("{km}", "25"), `${viewport} a rough location should say so`);

        await press("[data-nearby-again]");
        await picking("แขวงบวรนิเวศ เขตพระนคร กรุงเทพมหานคร");
        await press('[data-nearby-courier="flash"]');
        assert(maps.length === 1 && (await read("[data-nearby-picked]")) !== null, `${viewport} choosing a courier should keep the pin map open`);
        await page.$eval("[data-nearby-picker-map]", (node) => node.scrollIntoView({ block: "center" }));
        await page.screenshot({ path: path.join(out, `nearby-pin-${viewport}.png`) });
        const box = await (await page.$("[data-nearby-picker-map]")).boundingBox();
        const middle = { x: box.x + box.width / 2, y: box.y + box.height / 2 };
        const pressed = await page.evaluate(() => document.querySelector("[data-nearby-picked]").textContent);
        await page.mouse.click(middle.x + 90, middle.y - 60);
        await page.waitForFunction((before) => document.querySelector("[data-nearby-picked]").textContent !== before, { timeout: 5000 }, pressed);
        await new Promise((resolve) => setTimeout(resolve, 400));
        const afterPress = await read("[data-nearby-picked]");
        await page.focus("[data-nearby-picker-map]");
        for (let i = 0; i < 12 && (await read("[data-nearby-picked]")) === afterPress; i++) {
          await page.keyboard.press("ArrowRight");
          await new Promise((resolve) => setTimeout(resolve, 350));
        }
        await new Promise((resolve) => setTimeout(resolve, 400));
        const chosen = await read("[data-nearby-picked]");
        assert(chosen && chosen !== afterPress, `${viewport} the arrow keys should move the pin: ${chosen}`);
        await press("[data-nearby-pin-confirm]");
        const result = await shown(`${nearbyLabels["carrier.flash"]} · ${nearArea(chosen)}`, 2);
        assert(result.q === `Flash Express near ${chosen}` && result.link === result.q, `${viewport} the pin should pick the area: ${JSON.stringify(result)}`);
        assert((await read("[data-nearby-rough]")) === null, `${viewport} a pin is exact, so the warning should go away`);

        await press("[data-nearby-again]");
        await picking(chosen);
        await press("[data-nearby-pin-cancel]");
        await shown(`${nearbyLabels["carrier.flash"]} · ${nearArea(chosen)}`, 2);

        await page.type("[data-nearby-area]", "อ.แม่สอด ตาก");
        await page.keyboard.press("Enter");
        await shown(`${nearbyLabels["carrier.flash"]} · ${nearArea("อ.แม่สอด ตาก")}`, 3);
        await press("[data-nearby-again]");
        await page.waitForFunction(() => / อำเภอแม่สอด ตาก$/.test(document.querySelector("[data-nearby-picked]").textContent), { timeout: 5000 });

        for (let i = 0; i < 9; i++) {
          await page.click(".leaflet-control-zoom-out");
          await new Promise((resolve) => setTimeout(resolve, 300));
        }
        await page.focus("[data-nearby-picker-map]");
        for (let i = 0; i < 8 && !(await page.$eval("[data-nearby-pin-confirm]", (node) => node.disabled)); i++) {
          await page.keyboard.press("ArrowLeft");
          await new Promise((resolve) => setTimeout(resolve, 350));
        }
        assert((await read("[data-nearby-picked]")) === nearbyLabels["nearby.pin.outside"], `${viewport} a pin outside Thailand should say so`);
        assert(await page.$eval("[data-nearby-pin-confirm]", (node) => node.disabled), `${viewport} a pin outside Thailand cannot be searched`);
        await press("[data-nearby-pin-cancel]");

        assert(others.filter((entry) => entry.includes("/leaflet/")).length === 2, "the pin map files should load once");
        assert(others.filter((entry) => entry.includes("/static/places/")).length === 1, "the list of places should load once");
        assert(others.every((entry) => entry.split(" ")[1].startsWith(near.base) && !/13\.7|100\.5/.test(entry)), `unexpected requests: ${others.join(" | ")}`);
        assert(maps.every(({ url }) => [...url.searchParams.keys()].sort().join() === "key,language,q" && !/13\.7|100\.5/.test(decodeURIComponent(url.href))), "Google should not get the coordinates of the pin");
        const kept = await page.evaluate(() => JSON.stringify({ ...localStorage, ...sessionStorage }) + document.cookie + location.href);
        assert(!/13\.7|แขวง|แม่สอด/.test(kept) && kept.endsWith("/nearby"), `the pin was stored: ${kept}`);
        assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
        await context.close();

        working = false;
        const broken = await openNearby(near.base, viewport, [], () => working);
        await broken.press("[data-nearby-pin]");
        await broken.page.waitForSelector("[data-nearby-error]:not([hidden])", { timeout: 10000 });
        assert((await broken.page.$eval("[data-nearby-error]", (node) => node.textContent)) === nearbyLabels["nearby.pin.failed"], "a pin map that does not load should say what to do");
        assert(await broken.page.$eval("[data-nearby-picker]", (node) => node.hidden), "a broken pin map should close");
        working = true;
        await broken.press("[data-nearby-pin]");
        await broken.page.waitForFunction(() => document.querySelector(".leaflet-tile-loaded") && !document.querySelector("[data-nearby-pin-confirm]").disabled, { timeout: 10000 });
        assert(await broken.page.$eval("[data-nearby-error]", (node) => node.hidden), "trying again should clear the message");
        await broken.context.close();
      }
    } finally {
      near.stop();
    }
  });

  await scenario("visitor counter: site pages and the app send empty heartbeats, the footer shows the counts and the dashboard tells new from returning", async () => {
    const counted = await startServer("visitors", { TRUST_PROXY_HEADERS: "true" });
    const staff = await browser.createBrowserContext();
    const visitor = await browser.createBrowserContext();
    try {
      const page = await visitor.newPage();
      await page.setViewport(viewports.mobile);
      await page.setCookie({ name: "tb_lang", value: "th", domain: "127.0.0.1", path: "/" });
      const requests = [];
      page.on("request", (request) => requests.push({ url: request.url(), method: request.method(), body: request.postData() }));
      await page.goto(`${counted.base}/`, { waitUntil: "networkidle0" });
      await page.waitForFunction(
        () => document.querySelector("[data-presence-online]")?.textContent.includes("ออนไลน์ตอนนี้ 1 คน"),
        { timeout: 10000 },
      );
      const footer = await page.$eval("[data-presence]", (node) => node.textContent.replace(/\s+/g, " ").trim());
      assert(footer.includes("ผู้เข้าชมทั้งหมด 1 คน"), `footer should count the visit: ${footer}`);
      assert(!(await page.evaluate(() => document.documentElement.scrollWidth > window.innerWidth)), "footer overflows on mobile");
      const appBeat = page.waitForRequest((request) => request.url().endsWith("/api/presence"), { timeout: 30000 });
      await page.goto(`${counted.base}/track/`, { waitUntil: "networkidle0" });
      await page.waitForSelector("flt-semantics", { timeout: 30000 });
      await appBeat;
      const beats = requests.filter((request) => request.url.endsWith("/api/presence"));
      assert(beats.length >= 2, `expected heartbeats from the site and the app, got ${beats.length}`);
      assertPrivacy(requests, []);
      const stats = await (await fetch(`${counted.base}/api/presence`, { method: "POST" })).json();
      assert(stats.online === 1 && stats.visitors === 1, `one visitor should be counted once: ${JSON.stringify(stats)}`);

      const seen = async () => (await page.cookies(`${counted.base}/`)).find((cookie) => cookie.name === "tb_seen");
      assert(!(await seen()), "no first-visit cookie may exist before the visitor accepts");
      await waitForText(page, th.consentAccept);
      await Promise.all([page.waitForResponse((response) => response.url().endsWith("/api/presence"), { timeout: 10000 }), click(page, th.consentAccept, { exact: true })]);
      const today = new Date(Date.now() + 7 * 3600 * 1000).toISOString().slice(0, 10);
      const first = await seen();
      assert(first?.value === today && first.httpOnly && !first.session, `accepting should keep only the first visit date: ${JSON.stringify(first)}`);

      const beat = (ip, cookie) => fetch(`${counted.base}/api/presence`, { method: "POST", headers: { "X-Forwarded-For": ip, ...(cookie && { Cookie: cookie }) } });
      const back = await beat("203.0.113.5", "tb_consent=accepted; tb_seen=2026-01-01");
      assert(!back.headers.get("set-cookie"), "a returning visitor keeps the first date");
      await beat("203.0.113.6", "tb_consent=declined");
      await beat("203.0.113.7");

      execFileSync(adminBinary, ["add-user", "-username", "e2e-visitors", "-role", "owner"], {
        cwd: out,
        input: "e2e visitors password\n",
        env: { PATH: process.env.PATH, HOME: process.env.HOME, SYSTEMROOT: process.env.SYSTEMROOT, DATABASE_PATH: counted.dbPath },
      });
      const admin = await staff.newPage();
      await admin.setViewport(viewports.desktop);
      await admin.goto(`${counted.base}/trackbatch-admin/`, { waitUntil: "networkidle0" });
      await admin.type("input[name=username]", "e2e-visitors");
      await admin.type("input[name=password]", "e2e visitors password");
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/login'] button[type=submit]")]);
      const people = (n) => format(siteTh["admin.dash.n_people"], { n: String(n) });
      for (const viewport of ["mobile", "desktop"]) {
        await admin.setViewport(viewports[viewport]);
        await admin.goto(`${counted.base}/trackbatch-admin/?days=7`, { waitUntil: "networkidle0" });
        const chart = await admin.evaluate(() => ({
          legend: [...document.querySelectorAll("[data-chart=newcomers] .legend-value")].map((node) => node.textContent),
          today: [...document.querySelectorAll("[data-chart=newcomers] [data-today] dd")].map((node) => node.textContent),
          marks: [...document.querySelectorAll("[data-chart=newcomers] .stack-day:last-of-type .stack-mark")].map((node) => node.classList[1]).join(),
          overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
        }));
        assert(chart.legend.join() === [people(1), people(1), people(2)].join() && chart.today.join() === [people(1), people(1)].join() && chart.marks === "s1,s2,rest,rest" && chart.overflow <= 0, `${viewport} new and returning chart: ${JSON.stringify(chart)}`);
        await (await admin.$("[data-chart=newcomers]")).screenshot({ path: path.join(out, `backoffice-newcomers-${viewport}.png`) });
      }
      await admin.hover("[data-chart=newcomers] .stack-day:last-of-type .stack-mark");
      const readout = await admin.$eval("[data-chart=newcomers] [data-chart-readout]", (node) => node.textContent);
      assert(readout.includes(format(siteTh["admin.dash.kind_value"], { name: siteTh["admin.dash.kind_returning"], value: people(1) })), `hovering a day should name each group: ${readout}`);

      await page.goto(`${counted.base}/privacy#cookies`, { waitUntil: "networkidle0" });
      await Promise.all([page.waitForNavigation(), page.click('.consent-panel button[value="declined"]')]);
      assert(!(await seen()), "declining should delete the first-visit cookie");
      await page.close();
    } finally {
      await staff.close();
      await visitor.close();
      counted.stop();
    }
  });

  await scenario("members: Google sign-in, PromptPay top-up, credits in /track/, back office grant and chat", async () => {
    const members = await startServer("members", (base) => ({
      ...providerEnv,
      METERED_MONTHLY_LOOKUP_LIMIT: "0",
      PUBLIC_BASE_URL: base,
      GOOGLE_CLIENT_ID: "e2e-client",
      GOOGLE_CLIENT_SECRET: "e2e-secret",
      GOOGLE_AUTH_URL: `${mockBase}/google/auth`,
      GOOGLE_TOKEN_URL: `${mockBase}/google/token`,
      GOOGLE_PICTURE_ORIGIN: mockBase,
      STRIPE_SECRET_KEY: "sk_test_e2e",
      STRIPE_WEBHOOK_SECRET: stripeWebhookSecret,
      STRIPE_BASE_URL: `${mockBase}/stripe`,
      STRIPE_CHECKOUT_ORIGIN: mockBase,
    }));
    const ownerPassword = "e2e owner password";
    const staff = await browser.createBrowserContext();
    const visitor = await browser.createBrowserContext();
    try {
      execFileSync(adminBinary, ["add-user", "-username", "e2e-owner", "-role", "owner"], {
        cwd: out,
        input: `${ownerPassword}\n`,
        env: { PATH: process.env.PATH, HOME: process.env.HOME, SYSTEMROOT: process.env.SYSTEMROOT, DATABASE_PATH: members.dbPath },
      });
      const admin = await staff.newPage();
      await admin.setViewport(viewports.desktop);
      await admin.goto(`${members.base}/trackbatch-admin/`, { waitUntil: "networkidle0" });
      assert(admin.url().endsWith("/trackbatch-admin/login"), `signed-out staff should land on login: ${admin.url()}`);
      await admin.type("input[name=username]", "e2e-owner");
      await admin.type("input[name=password]", ownerPassword);
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/login'] button[type=submit]")]);
      assert(admin.url().endsWith("/trackbatch-admin/"), `owner sign-in failed: ${admin.url()}`);
      assert(await admin.$("[data-server-tile]"), "owner dashboard should show the server tile");
      const realQuota = await admin.$eval("[data-provider-quota]", (node) => ({ left: Number(node.dataset.providerQuota), text: node.textContent.replace(/\s+/g, " ") }));
      assert(realQuota.left > 0 && realQuota.text.includes(format(siteTh["admin.dash.provider_quota_used"], { used: String(200 - realQuota.left), total: "200" })), `the dashboard should show the real 17TRACK balance: ${JSON.stringify(realQuota)}`);
      assert(await admin.$("[data-profit] [data-cost-missing] a[href$='/settings#costs']"), "the profit card should ask the owner for the cost per number");
      assert(await admin.$("[data-provider-quota] a[data-buy-quota][target=_blank][href^='https://admin.17track.net/']"), "the quota tile should link to the 17TRACK account");

      for (const viewport of [viewports.desktop, viewports.mobile]) {
        await admin.setViewport(viewport);
        await admin.goto(`${members.base}/trackbatch-admin/server`, { waitUntil: "networkidle0" });
        const server = await admin.evaluate(() => ({
          level: document.querySelector("[data-server-level]")?.dataset.serverLevel,
          gauges: [...document.querySelectorAll("[data-gauge]")].map((node) => node.dataset.gauge).join(),
          parts: document.querySelectorAll("[data-part]").length,
          backup: document.querySelector("[data-backup-state]")?.dataset.backupState,
          disk: document.querySelector("[data-gauge=disk] .meter-figure strong")?.textContent.trim(),
          overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
        }));
        assert(
          ["ok", "warn", "critical", "unknown"].includes(server.level) && server.gauges === "disk,memory,cpu" && server.parts === 4 &&
            server.backup === "unset" && /^\d+%$/.test(server.disk) && server.overflow <= 0,
          `server page at ${viewport.width}px: ${JSON.stringify(server)}`,
        );
      }
      await admin.setViewport(viewports.desktop);

      await admin.goto(`${members.base}/trackbatch-admin/settings`, { waitUntil: "networkidle0" });
      await admin.$eval("input[name=auto_top_up]", (box) => (box.checked = true));
      await admin.$eval("input[name=packages]", (input) => (input.value = "10:20"));
      await admin.$eval("input[name=credit_pool]", (input) => (input.value = "100"));
      await admin.$eval("input[name=promptpay_account]", (input) => (input.value = "000-0-00000-0"));
      await admin.$eval("input[name=number_cost]", (input) => (input.value = "0.80"));
      await admin.$eval("input[name=other_costs]", (input) => (input.value = "5"));
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/settings'] button[type=submit]")]);
      assert((await admin.$eval(".flash", (node) => node.textContent)).includes(siteTh["admin.ok.saved"]), "settings were not saved");

      const account = await visitor.newPage();
      await account.setViewport(viewports.mobile);
      await account.setCookie({ name: "tb_lang", value: "th", domain: "127.0.0.1", path: "/" });
      await account.goto(`${members.base}/`, { waitUntil: "networkidle0" });
      const headerButton = await account.$eval("[data-header-account]", (node) => {
        const box = node.getBoundingClientRect();
        return { text: node.textContent.trim(), left: box.left, right: box.right, top: box.top, width: window.innerWidth };
      });
      assert(
        headerButton.text === siteTh["nav.signin"] && headerButton.left >= 0 && headerButton.right <= headerButton.width && headerButton.top < 40,
        `the sign-in button should sit on the top row of the mobile header: ${JSON.stringify(headerButton)}`,
      );
      await Promise.all([account.waitForNavigation({ waitUntil: "networkidle0" }), account.click("[data-header-account]")]);
      assert(account.url().endsWith("/account"), `the header button should open the account page: ${account.url()}`);
      await Promise.all([account.waitForNavigation({ waitUntil: "networkidle0" }), account.click("[data-signin]")]);
      assert(mock.calls.googleTokens === 1, "Google token endpoint should be called once with a valid PKCE verifier");
      assert(mock.calls.googleScopes.join() === "openid profile" && mock.calls.googlePictures === 1, `the sign-in should ask for the name and picture only and fetch the picture once: ${mock.calls.googleScopes} ${mock.calls.googlePictures}`);
      const shownMember = await account.$eval("[data-header-account]", async (node) => {
        const image = node.querySelector("[data-member-picture]");
        await image.decode();
        return { name: node.querySelector("[data-member-name]").textContent.replace(/\s+/g, " ").trim(), src: image.getAttribute("src"), width: image.naturalWidth, menu: document.querySelector("[data-menu-name]").textContent };
      });
      assert(
        shownMember.name === `${siteTh["nav.account"]}: ${googleName}` && shownMember.menu === googleName && shownMember.src.startsWith("/account/picture?v=") && shownMember.width === 48,
        `the header should show the Google name and picture: ${JSON.stringify(shownMember)}`,
      );
      const memberPicture = shownMember.src;
      const memberCard = await account.$eval(".member-panel", async (node) => {
        const image = node.querySelector("[data-panel-picture]");
        await image.decode();
        const name = node.querySelector("[data-panel-name]");
        return { name: name.textContent, src: image.getAttribute("src"), above: name.getBoundingClientRect().bottom <= node.querySelector("[data-member-code]").getBoundingClientRect().top, wide: node.scrollWidth > node.clientWidth };
      });
      assert(memberCard.name === googleName && memberCard.src === memberPicture && memberCard.above && !memberCard.wide, `the account page should show the Google name and picture above the member code: ${JSON.stringify(memberCard)}`);
      const code = await account.$eval("[data-member-code]", (node) => node.textContent.trim());
      assert(/^[A-Z0-9]{4}-[A-Z0-9]{4}$/.test(code), `member code ${code}`);
      for (const viewport of [viewports.mobile, viewports.desktop]) {
        const front = await visitor.newPage();
        await front.setViewport(viewport);
        await front.goto(`${members.base}/`, { waitUntil: "networkidle0" });
        const signedUp = await front.evaluate(() => ({
          text: document.querySelector("[data-member-count]")?.textContent.trim(),
          overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
        }));
        assert(
          signedUp.text === format(siteTh["home.hero.members"], { n: "1" }) && signedUp.overflow <= 0,
          `the home page should show how many people signed up at ${viewport.width}px: ${JSON.stringify(signedUp)}`,
        );
        await front.screenshot({ path: path.join(out, `home-members-${viewport.width}.png`) });
        await front.close();
      }
      const countSettings = await staff.newPage();
      await countSettings.setViewport(viewports.desktop);
      const homeCount = async () =>
        (await (await fetch(`${members.base}/`)).text()).match(/data-member-count>[\s\S]*?<\/svg>\s*([^<]+?)\s*<\/p>/)?.[1] ?? "";
      for (const [show, minimum, adjust, state, count] of [
        [true, "5", "0", "waiting", ""],
        [true, "5", "4", "on", "5"],
        [false, "5", "4", "off", ""],
        [true, "1", "-1", "waiting", ""],
        [true, "1", "0", "on", "1"],
      ]) {
        await countSettings.goto(`${members.base}/trackbatch-admin/settings`, { waitUntil: "networkidle0" });
        await countSettings.$eval("input[name=show_members]", (box, on) => (box.checked = on), show);
        await countSettings.$eval("input[name=members_min]", (input, value) => (input.value = value), minimum);
        await countSettings.$eval("input[name=members_adjust]", (input, value) => (input.value = value), adjust);
        await Promise.all([countSettings.waitForNavigation({ waitUntil: "networkidle0" }), countSettings.click("form[action$='/settings'] button[type=submit]")]);
        const shown = { state: await countSettings.$eval("[data-members-state]", (node) => node.dataset.membersState), home: await homeCount() };
        const wanted = { state, home: count && format(siteTh["home.hero.members"], { n: count }) };
        assert(JSON.stringify(shown) === JSON.stringify(wanted), `member count with ${show}/${minimum}/${adjust}: ${JSON.stringify(shown)}, want ${JSON.stringify(wanted)}`);
        if (adjust === "4" && show) {
          for (const viewport of [viewports.mobile, viewports.desktop]) {
            await countSettings.setViewport(viewport);
            assert(!(await countSettings.evaluate(() => document.documentElement.scrollWidth > window.innerWidth)), `settings overflow at ${viewport.width}px`);
            await (await countSettings.$("#members-count")).screenshot({ path: path.join(out, `admin-members-count-${viewport.width}.png`) });
          }
        }
      }
      await countSettings.close();
      await visitor.overridePermissions(members.base, ["clipboard-read", "clipboard-write", "clipboard-sanitized-write"]);
      await account.bringToFront();
      await account.$eval(".member-panel [data-copy]", (node) => node.scrollIntoView({ block: "center" }));
      await account.click(".member-panel [data-copy]");
      await account.waitForFunction(() => document.querySelector(".member-panel [data-copy]")?.classList.contains("is-done"), { timeout: 5000 });
      const copied = await account.evaluate(() => navigator.clipboard.readText());
      assert(copied === code, `the copy button should copy the member code: ${copied}`);
      await account.screenshot({ path: path.join(out, "account-mobile.png"), fullPage: true });

      const sessionsBefore = mock.calls.stripeSessions.length;
      const openBuyDialog = async () => {
        await account.$eval("form[action='/account/buy'] button", (node) => node.scrollIntoView({ block: "center" }));
        await account.click("form[action='/account/buy'] button");
        await account.waitForSelector("[data-buy-dialog][open]", { visible: true, timeout: 5000 });
        await account.waitForFunction(() => document.querySelector("[data-buy-dialog]").getAnimations().every((a) => a.playState === "finished"), { timeout: 5000 });
      };
      await openBuyDialog();
      const confirmBox = await account.$eval("[data-buy-dialog]", (node) => {
        const box = node.getBoundingClientRect();
        return {
          credits: node.querySelector("[data-buy-credits]").textContent,
          price: node.querySelector("[data-buy-price]").textContent,
          per: node.querySelector("[data-buy-per]").textContent,
          expires: node.querySelector("[data-buy-expires]").textContent.trim(),
          left: box.left, right: box.right, bottom: box.bottom, width: window.innerWidth, height: window.innerHeight,
        };
      });
      assert(
        confirmBox.credits === siteTh["account.credits"].replace("{n}", "10") &&
          confirmBox.price === siteTh["price.baht"].replace("{n}", "20") &&
          confirmBox.per === siteTh["account.per_number"].replace("{n}", "2.00") &&
          /\d{4}$/.test(confirmBox.expires),
        `the confirmation should show the pack, price and expiry: ${JSON.stringify(confirmBox)}`,
      );
      assert(
        confirmBox.left >= 0 && confirmBox.right <= confirmBox.width && Math.abs(confirmBox.bottom - confirmBox.height) <= 1,
        `on mobile the confirmation should sit at the bottom edge inside the screen: ${JSON.stringify(confirmBox)}`,
      );
      await account.screenshot({ path: path.join(out, "buy-confirm-mobile.png") });
      await account.click("[data-buy-dialog] .buy-actions [data-buy-cancel]");
      await account.waitForSelector("[data-buy-dialog]:not([open])", { timeout: 5000 });
      assert(mock.calls.stripeSessions.length === sessionsBefore, "cancelling must not open a payment");
      await account.setViewport(viewports.desktop);
      await openBuyDialog();
      const desktopBox = await account.$eval("[data-buy-dialog]", (node) => {
        const box = node.getBoundingClientRect();
        return { left: box.left, right: box.right, top: box.top, bottom: box.bottom, width: window.innerWidth, height: window.innerHeight };
      });
      assert(
        Math.abs(desktopBox.left + desktopBox.right - desktopBox.width) <= 2 && desktopBox.right - desktopBox.left <= 440 && desktopBox.top > 0 && desktopBox.bottom < desktopBox.height,
        `on desktop the confirmation should sit in the middle of the screen: ${JSON.stringify(desktopBox)}`,
      );
      await account.screenshot({ path: path.join(out, "buy-confirm-desktop.png") });
      await account.keyboard.press("Escape");
      await account.waitForSelector("[data-buy-dialog]:not([open])", { timeout: 5000 });
      assert(mock.calls.stripeSessions.length === sessionsBefore, "closing with Escape must not open a payment");
      await account.setViewport(viewports.mobile);
      await openBuyDialog();
      await Promise.all([account.waitForNavigation({ waitUntil: "networkidle0" }), account.click("[data-buy-go]")]);
      assert(account.url().endsWith("/account?payment=done"), `after payment: ${account.url()}`);
      assert(mock.calls.stripeSessions.length === sessionsBefore + 1, `one confirmation opens one payment: ${mock.calls.stripeSessions.length - sessionsBefore}`);
      assert(mock.calls.stripeSessions.at(-1).method === "promptpay" && mock.calls.stripeSessions.at(-1).version === "2026-12-16.endive" && mock.calls.stripeSessions.at(-1).amount === 2000, `stripe session ${JSON.stringify(mock.calls.stripeSessions.at(-1))}`);
      assert(mock.calls.stripeWebhooks.at(-1) === 200, `webhook answered ${mock.calls.stripeWebhooks.at(-1)}`);
      const balance = await account.$eval("[data-balance]", (node) => node.textContent);
      assert(balance.includes("10"), `balance after paying: ${balance}`);

      const { page, requests, errors } = await openTrack(browser, members.base, { viewport: "mobile", context: visitor });
      await findText(page, `${th.navAccount}: ${googleName.split(" ")[0]}`);
      assert(requests.some((request) => request.main && request.url === `${members.base}${memberPicture}`), "the app should show the member picture from our own address");
      await upload(page, th.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf")]);
      await findText(page, "TH10001SYN0001");
      await waitForText(page, format(th.meteredCreditsLeft, { count: 10 }));
      await page.screenshot({ path: path.join(out, "credits-mobile.png") });
      mock.registered.clear();
      mock.rejectedOnce.clear();
      const before = mock.calls.seventeenRefs.length;
      await click(page, format(th.checkMeteredCreditsButton, { count: 4, credits: 4 }));
      await waitForText(page, format(th.checkFinished, { done: 4, total: 4 }));
      const sent = new Set(mock.calls.seventeenRefs.slice(before).map((ref) => ref.number));
      assert(sent.size === 4 && sent.has("TH10004SYN0004"), `credit checks sent ${[...sent]}`);
      assert(mock.rejectedOnce.has("TH10004SYN0004"), "the mock provider should reject TH10004SYN0004 in this check");
      let meta = await page.evaluate(() => fetch("/api/meta").then((response) => response.json()));
      assert(
        meta.account.signedIn && meta.account.credits === 7 && meta.quota.metered.source === "credits",
        `three numbers cost a credit each and the rejected one gives its credit back: ${JSON.stringify(meta.account)} ${JSON.stringify(meta.quota.metered)}`,
      );
      const anonymous = await (await fetch(`${members.base}/api/meta`)).json();
      assert(!anonymous.site.member && !JSON.stringify(anonymous).includes(googleName) && (await fetch(`${members.base}${memberPicture}`)).status === 404, "the name and picture belong to the signed-in browser only");
      assert(!anonymous.account.signedIn && anonymous.quota.metered.available === 0, `visitors without credits get no free checks: ${JSON.stringify(anonymous.quota.metered)}`);

      await admin.goto(`${members.base}/trackbatch-admin/credits?code=${code}`, { waitUntil: "networkidle0" });
      await admin.select("select[name=package]", "custom");
      await admin.type("form[action$='/credits/grant'] input[name=credits]", "5");
      await admin.type("form[action$='/credits/grant'] input[name=amount]", "10");
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/credits/grant'] button[type=submit]")]);
      assert((await admin.$eval(".flash", (node) => node.textContent)).includes(siteTh["admin.ok.granted"]), "manual top-up failed");
      meta = await page.evaluate(() => fetch("/api/meta").then((response) => response.json()));
      assert(meta.account.credits === 12, `after the manual top-up: ${meta.account.credits}`);

      await account.bringToFront();
      await account.goto(`${members.base}/account`, { waitUntil: "networkidle0" });
      const menuButton = await account.$eval("[data-header-account]", (node) => {
        const box = node.getBoundingClientRect();
        return { tag: node.tagName, text: node.textContent.replace(/\s+/g, " ").trim(), left: box.left, right: box.right, top: box.top, width: window.innerWidth };
      });
      assert(
        menuButton.tag === "SUMMARY" && menuButton.text.includes(siteTh["nav.account"]) && menuButton.text.includes("12") &&
          menuButton.left >= 0 && menuButton.right <= menuButton.width && menuButton.top < 40,
        `the header account menu on mobile: ${JSON.stringify(menuButton)}`,
      );
      await account.click("[data-header-account]");
      const menuPanel = await account.$eval(".account-menu-panel", (node) => {
        const box = node.getBoundingClientRect();
        return {
          text: node.textContent.replace(/\s+/g, " "),
          left: box.left,
          right: box.right,
          height: box.height,
          width: window.innerWidth,
          links: [...node.querySelectorAll("a")].map((link) => link.getAttribute("href")).join(),
        };
      });
      assert(
        menuPanel.height > 0 && menuPanel.left >= 0 && menuPanel.right <= menuPanel.width &&
          menuPanel.text.includes(googleName) && menuPanel.text.includes(format(siteTh["account.warn_low"], { n: "12" })) && menuPanel.links === "/account,/account#topup,/account#transfer",
        `the header account menu panel: ${JSON.stringify(menuPanel)}`,
      );
      await account.screenshot({ path: path.join(out, "account-menu-mobile.png") });
      await account.keyboard.press("Escape");
      assert(!(await account.$eval("[data-account-menu]", (node) => node.open)), "Escape should close the account menu");

      const mobileAccount = await account.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
      assert(mobileAccount <= 0, `the account page with a top-up history must fit a phone, overflow ${mobileAccount}px`);
      await account.click("[data-transfer-form] input[name=package][value='10']");
      await Promise.all([account.waitForNavigation({ waitUntil: "networkidle0" }), account.click("[data-transfer-form] button[type=submit]")]);
      assert(account.url().endsWith("/account?notice=transfer_sent#transfer"), `after reporting a transfer: ${account.url()}`);
      const reported = await account.evaluate(() => ({
        notice: document.querySelector("[data-transfer-notice]")?.textContent,
        rows: [...document.querySelectorAll("[data-transfer-row]")].map((row) => row.dataset.transferRow).join(),
        pending: document.querySelector("[data-menu-pending]")?.textContent.trim(),
        pendingStat: document.querySelector("[data-stat=pending]")?.textContent.trim(),
        overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
      }));
      assert(
        reported.notice?.includes(siteTh["account.notice.transfer_sent"]) && reported.rows === "pending" &&
          reported.pending === format(siteTh["account.menu_pending"], { n: "1" }) && reported.pendingStat === "1" && reported.overflow <= 0,
        `the transfer report: ${JSON.stringify(reported)}`,
      );
      await account.screenshot({ path: path.join(out, "account-transfer-mobile.png"), fullPage: true });

      await admin.goto(`${members.base}/trackbatch-admin/`, { waitUntil: "networkidle0" });
      const waiting = await admin.$eval("[data-transfer-tile] strong", (node) => node.textContent.trim());
      assert(waiting === "1", `the dashboard should count one waiting transfer: ${waiting}`);
      await admin.goto(`${members.base}/trackbatch-admin/credits`, { waitUntil: "networkidle0" });
      const transferRow = await admin.$eval("[data-transfer]", (node) => node.textContent.replace(/\s+/g, " "));
      assert(transferRow.includes(code) && transferRow.includes(format(siteTh["price.baht"], { n: "20" })), `the waiting transfer row: ${transferRow}`);
      await admin.screenshot({ path: path.join(out, "backoffice-transfers.png") });
      admin.once("dialog", (dialog) => dialog.accept());
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("[data-transfer] form[action$='/transfers/approve'] button")]);
      assert((await admin.$eval(".flash", (node) => node.textContent)).includes(siteTh["admin.ok.transfer_approved"]), "the transfer approval failed");

      await admin.goto(`${members.base}/trackbatch-admin/settings`, { waitUntil: "networkidle0" });
      await admin.$eval("input[name=credit_pool]", (input) => (input.value = "1"));
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/settings'] button[type=submit]")]);
      assert((await admin.$eval(".flash", (node) => node.textContent)).includes(siteTh["admin.ok.saved"]), "the smaller pool was not saved");
      await admin.goto(`${members.base}/trackbatch-admin/credits`, { waitUntil: "networkidle0" });
      const pool = await admin.$eval("[data-for-sale]", (node) => ({
        forSale: Number(node.dataset.forSale),
        figure: node.querySelector("strong").textContent.trim(),
        alert: node.querySelector("[data-pool-over]")?.textContent.trim(),
        flagged: node.classList.contains("needs-action"),
        overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
      }));
      assert(
        pool.forSale < 0 && pool.figure === String(pool.forSale) && pool.flagged && pool.overflow <= 0 &&
          pool.alert === format(siteTh["admin.dash.pool_over"], { n: String(-pool.forSale) }),
        `sales past the pool should show a negative figure and how much to buy: ${JSON.stringify(pool)}`,
      );
      await admin.screenshot({ path: path.join(out, "backoffice-pool-over.png") });

      await admin.goto(`${members.base}/trackbatch-admin/sales`, { waitUntil: "networkidle0" });
      const sales = await admin.evaluate(() => ({
        rows: document.querySelectorAll("[data-sale]").length,
        summary: document.querySelector("[data-sales-summary]")?.textContent.replace(/\s+/g, " "),
        newest: document.querySelector("[data-sale] a")?.getAttribute("href"),
        overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
      }));
      const salesSummary = format(siteTh["admin.sales.summary"], { n: "3", amount: format(siteTh["price.baht"], { n: "50" }) });
      assert(
        sales.rows === 3 && sales.summary.includes(salesSummary) && sales.newest && sales.overflow <= 0,
        `purchases should list the QR, transfer and staff top-ups: ${JSON.stringify(sales)}`,
      );
      await admin.screenshot({ path: path.join(out, "backoffice-sales.png") });
      await admin.goto(new URL(sales.newest, members.base).href, { waitUntil: "networkidle0" });
      const receipt = await admin.evaluate(() => ({
        number: document.querySelector("[data-receipt-no]")?.textContent.trim(),
        title: document.title,
        print: document.querySelector("[data-print]")?.hidden === false,
        member: document.querySelector(".receipt-party p")?.textContent.trim(),
        total: document.querySelector("[data-receipt-total]")?.textContent.trim(),
      }));
      assert(
        receipt.number === "RC-000003" && receipt.title.startsWith("RC-000003") && receipt.print && receipt.member.includes(code) && /^\d+\.\d\d$/.test(receipt.total),
        `the newest receipt: ${JSON.stringify(receipt)}`,
      );
      await admin.screenshot({ path: path.join(out, "backoffice-receipt.png"), fullPage: true });
      await admin.emulateMediaType("print");
      const printed = await admin.evaluate(() => ({
        sidebar: getComputedStyle(document.querySelector(".sidebar")).display,
        tools: getComputedStyle(document.querySelector(".receipt-tools")).display,
        dock: getComputedStyle(document.querySelector(".chat-dock")).display,
        receipt: getComputedStyle(document.querySelector(".receipt")).display,
      }));
      assert(
        printed.sidebar === "none" && printed.tools === "none" && printed.dock === "none" && printed.receipt !== "none",
        `printing should leave only the receipt: ${JSON.stringify(printed)}`,
      );
      await admin.pdf({ path: path.join(out, "receipt.pdf"), format: "A4" });
      await admin.emulateMediaType(null);

      await account.setViewport(viewports.desktop);
      await account.goto(`${members.base}/account`, { waitUntil: "networkidle0" });
      const approved = await account.evaluate(() => ({
        balance: document.querySelector("[data-balance]")?.textContent,
        checkable: document.querySelector("[data-checkable]")?.textContent,
        rows: [...document.querySelectorAll("[data-transfer-row]")].map((row) => row.dataset.transferRow).join(),
        days: document.querySelectorAll("[data-usage-day]").length,
        today: document.querySelector("[data-usage-day]:last-of-type")?.dataset.used,
        bars: document.querySelectorAll(".usage-bar").length,
        warnings: [...document.querySelectorAll(".balance-panel [data-warning]")].map((node) => node.dataset.warning).join(),
        lots: [...document.querySelectorAll("[data-lot]")].map((node) => node.dataset.lot).join(),
        used: document.querySelector("[data-stat=used]")?.textContent.trim(),
        pendingStat: document.querySelector("[data-stat=pending]")?.textContent.trim(),
        side: (() => {
          const main = document.querySelector(".acc-main").getBoundingClientRect();
          const side = document.querySelector(".acc-side").getBoundingClientRect();
          return side.left >= main.right;
        })(),
        overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
      }));
      assert(
        approved.balance.includes("22") && approved.checkable === format(siteTh["account.checkable"], { n: "22" }) && approved.rows === "approved" &&
          approved.days === 30 && approved.today === "3" && approved.bars === 1 && approved.warnings === "" && approved.overflow <= 0 &&
          approved.lots === "active,active,active" && approved.used === format(siteTh["account.credits"], { n: "3" }) && approved.pendingStat === "0" && approved.side,
        `the account page after approval: ${JSON.stringify(approved)}`,
      );
      await account.hover(".usage-bar");
      const readout = await account.$eval("[data-usage-readout]", (node) => node.textContent);
      assert(readout.endsWith(format(siteTh["account.chart_day"], { date: "", n: "3" }).slice(1)), `hovering a bar should name its day: ${readout}`);
      await (await account.$("#usage")).screenshot({ path: path.join(out, "account-usage-desktop.png") });
      await account.mouse.move(0, 0);
      await account.screenshot({ path: path.join(out, "account-desktop.png"), fullPage: true });

      const home = await visitor.newPage();
      await home.setViewport(viewports.desktop);
      await home.goto(`${members.base}/`, { waitUntil: "networkidle0" });
      const footer = await home.$eval("footer", (node) => node.textContent.replace(/\s+/g, " "));
      assert(footer.includes("090-9966818") && footer.includes("09.00–17.00"), `footer support line: ${footer}`);
      assert(footer.includes(format(siteTh["footer.version"], { version: siteVersion })), `footer version line: ${footer}`);
      assert(await home.$(".ad-zone-right .sponsor-empty"), "empty sponsor space should invite advertisers");
      await home.click("[data-chat-launcher]");
      await home.waitForSelector("[data-chat-panel]:not([hidden])");
      await home.type("[data-chat-form] textarea", "สอบถามการเติมเครดิตครับ");
      await home.keyboard.press("Enter");
      await home.waitForFunction(() => document.querySelector("[data-chat-log]")?.textContent.includes("สอบถามการเติมเครดิตครับ"), { timeout: 10000 });

      await admin.bringToFront();
      await admin.setViewport(viewports.desktop);
      await admin.goto(`${members.base}/trackbatch-admin/`, { waitUntil: "networkidle0" });
      const dashboard = await admin.evaluate(() => ({
        charts: [...document.querySelectorAll("[data-chart]")].map((node) => node.dataset.chart).join(),
        newcomers: document.querySelectorAll("[data-chart=newcomers] .stack-day").length,
        days: document.querySelectorAll("[data-chart=visitors] .bar-day").length,
        revenueBars: document.querySelectorAll("[data-chart=revenue] .bar-mark").length,
        sources: document.querySelector("[data-chart=sources] .legend")?.textContent.replace(/\s+/g, " "),
        poolAlert: document.querySelector("[data-chart=pool] [data-chart-alert]")?.textContent.trim(),
        profit: Number(document.querySelector("[data-profit]")?.dataset.profit),
        profitText: document.querySelector("[data-profit] .profit-figure")?.textContent.replace(/\s+/g, " ").trim(),
        costMissing: document.querySelectorAll("[data-cost-missing]").length,
        styles: document.querySelectorAll("[style]").length,
        overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
      }));
      assert(
        dashboard.charts === "visitors,split,newcomers,checks,pool,revenue,sources" && dashboard.days === 30 && dashboard.newcomers === 30 && dashboard.revenueBars === 1 &&
          dashboard.sources.includes(siteTh["account.source.transfer"]) && dashboard.sources.includes(format(siteTh["admin.dash.n_credits"], { n: "10" })) &&
          dashboard.poolAlert === pool.alert && dashboard.profit === 4500 && dashboard.costMissing === 0 &&
          dashboard.profitText === `${siteTh["admin.profit.gain"]} ${format(siteTh["price.baht"], { n: "45" })}` && dashboard.styles === 0 && dashboard.overflow <= 0,
        `the dashboard charts: ${JSON.stringify(dashboard)}`,
      );
      await admin.hover("[data-chart=revenue] .bar-mark");
      const revenueReadout = await admin.$eval("[data-chart=revenue] [data-chart-readout]", (node) => ({ text: node.textContent, live: node.classList.contains("is-live") }));
      assert(revenueReadout.live && revenueReadout.text.endsWith(" บาท"), `hovering a bar should show its day: ${JSON.stringify(revenueReadout)}`);
      await admin.mouse.move(0, 0);
      await admin.waitForFunction(() => document.querySelector("[data-chat-badge]")?.textContent === "1", { timeout: 20000 });
      await admin.screenshot({ path: path.join(out, "backoffice-dashboard.png"), fullPage: true });
      await admin.click("[data-chat-launcher]");
      await admin.waitForSelector(".chat-thread");
      const who = await admin.$eval(".chat-thread .thread-who", (node) => node.textContent);
      assert(who.includes(code), `the chat dock should name the member ${code}: ${who}`);
      await admin.click(".chat-thread");
      await admin.waitForFunction(() => document.querySelector("[data-chat-log]")?.textContent.includes("สอบถามการเติมเครดิตครับ"), { timeout: 10000 });
      await admin.type("#dock-reply", "โอนแล้วส่งสลิปพร้อมรหัสสมาชิกได้เลยครับ");
      await admin.keyboard.press("Enter");
      await admin.waitForFunction(() => document.querySelector("[data-chat-log]")?.textContent.includes("โอนแล้วส่งสลิปพร้อมรหัสสมาชิกได้เลยครับ"), { timeout: 10000 });
      await admin.waitForFunction(() => document.querySelector("[data-chat-badge]")?.hidden, { timeout: 20000 });
      await admin.screenshot({ path: path.join(out, "backoffice-chat-dock.png") });
      await home.bringToFront();
      await home.waitForFunction(() => document.querySelector("[data-chat-log]")?.textContent.includes("โอนแล้วส่งสลิปพร้อมรหัสสมาชิกได้เลยครับ"), { timeout: 15000 });
      await home.screenshot({ path: path.join(out, "chat-desktop.png") });
      await admin.bringToFront();
      await admin.setViewport(viewports.mobile);
      await admin.goto(`${members.base}/trackbatch-admin/?days=7`, { waitUntil: "networkidle0" });
      const mobileDashboard = await admin.evaluate(() => ({
        days: document.querySelectorAll("[data-chart=visitors] .bar-day").length,
        shell: getComputedStyle(document.querySelector(".shell")).backgroundImage,
        overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
      }));
      assert(mobileDashboard.days === 7 && mobileDashboard.shell === "none" && mobileDashboard.overflow <= 0, `the mobile dashboard: ${JSON.stringify(mobileDashboard)}`);
      await admin.screenshot({ path: path.join(out, "backoffice-dashboard-mobile.png"), fullPage: true });
      await admin.setViewport(viewports.desktop);
      await admin.goto(`${members.base}/trackbatch-admin/chat`, { waitUntil: "networkidle0" });
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click(".threads a")]);
      const head = await admin.$eval(".thread-head", (node) => node.textContent.replace(/\s+/g, " "));
      assert(head.includes(code), `the thread should show the member code ${code}: ${head}`);
      assert(!(await admin.$("[data-admin-chat]")), "the full chat page should not add the chat dock");
      await admin.screenshot({ path: path.join(out, "backoffice-thread.png") });

      const menuApp = await openTrack(browser, members.base, { viewport: "mobile", context: visitor });
      await click(menuApp.page, th.navAccount);
      await waitForText(menuApp.page, googleName);
      await waitForText(menuApp.page, format(th.accountMenuCredits, { credits: "22" }));
      await waitForText(menuApp.page, format(th.accountMenuCheckable, { credits: "22" }));
      await waitForText(menuApp.page, th.accountMenuTransfer);
      await new Promise((resolve) => setTimeout(resolve, 500));
      await menuApp.page.screenshot({ path: path.join(out, "track-account-menu-mobile.png") });
      assertAppRequests(menuApp.requests, members.base);
      await Promise.all([menuApp.page.waitForNavigation({ waitUntil: "networkidle0" }), click(menuApp.page, th.accountMenuSignOut)]);
      assert(menuApp.page.url().endsWith("/account?notice=signed_out"), `signing out from the app menu: ${menuApp.page.url()}`);
      assert(menuApp.errors.length === 0, `console errors in the app menu: ${menuApp.errors.join(" | ")}`);
      const signedOutPicture = await menuApp.page.evaluate((url) => fetch(url).then((response) => response.status), memberPicture);
      assert(signedOutPicture === 404 && !(await menuApp.page.$("[data-member-picture]")), `signing out should drop the name and picture: ${signedOutPicture}`);

      assertPrivacy(requests, syntheticNumbers);
      assertAppRequests(requests, members.base);
      const log = members.log();
      assert(!syntheticNumbers.some((number) => log.includes(number)), "tracking numbers found in server log");
      assert(!log.includes(ownerPassword) && !log.includes("สอบถามการเติมเครดิตครับ") && !log.includes(googleName), "passwords, names or chat text found in server log");
      assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
    } finally {
      await staff.close();
      await visitor.close();
      members.stop();
    }
  });

  await scenario("every carrier costs credits: Thailand Post waits for check here, a number costs a credit once and re-checks are free", async () => {
    const paid = await startServer("paid", (base) => ({
      ...providerEnv,
      METERED_MONTHLY_LOOKUP_LIMIT: "0",
      CHARGE_ALL_CARRIERS: "true",
      RECHECK_HASH_KEY: "e2e-recheck-key-0123456789abcdef0123",
      CACHE_TTL: "0s",
      CACHE_TTL_DELIVERED: "0s",
      CACHE_TTL_NOT_FOUND: "0s",
      PUBLIC_BASE_URL: base,
      GOOGLE_CLIENT_ID: "e2e-client",
      GOOGLE_CLIENT_SECRET: "e2e-secret",
      GOOGLE_AUTH_URL: `${mockBase}/google/auth`,
      GOOGLE_TOKEN_URL: `${mockBase}/google/token`,
      GOOGLE_PICTURE_ORIGIN: mockBase,
    }));
    const ownerPassword = "e2e paid owner password";
    const staff = await browser.createBrowserContext();
    const visitor = await browser.createBrowserContext();
    try {
      const anonymous = await (await fetch(`${paid.base}/api/meta`)).json();
      const offered = anonymous.carriers.filter((item) => item.trackingAvailable);
      assert(
        anonymous.site.paidOnly && anonymous.site.freeRecheckDays === 30 && offered.length > 1 && offered.every((item) => item.metered) &&
          offered.some((item) => item.code === "thailandpost") && anonymous.quota.metered.available === 0,
        `every carrier should cost credits: ${JSON.stringify({ paidOnly: anonymous.site.paidOnly, offered, metered: anonymous.quota.metered })}`,
      );

      execFileSync(adminBinary, ["add-user", "-username", "e2e-paid-owner", "-role", "owner"], {
        cwd: out,
        input: `${ownerPassword}\n`,
        env: { PATH: process.env.PATH, HOME: process.env.HOME, SYSTEMROOT: process.env.SYSTEMROOT, DATABASE_PATH: paid.dbPath },
      });
      const admin = await staff.newPage();
      await admin.setViewport(viewports.desktop);
      await admin.goto(`${paid.base}/trackbatch-admin/login`, { waitUntil: "networkidle0" });
      await admin.type("input[name=username]", "e2e-paid-owner");
      await admin.type("input[name=password]", ownerPassword);
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/login'] button[type=submit]")]);
      await admin.goto(`${paid.base}/trackbatch-admin/settings`, { waitUntil: "networkidle0" });
      await admin.$eval("input[name=credit_pool]", (input) => (input.value = "100"));
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/settings'] button[type=submit]")]);
      assert((await admin.$eval(".flash", (node) => node.textContent)).includes(siteTh["admin.ok.saved"]), "settings were not saved");

      const account = await visitor.newPage();
      await account.setViewport(viewports.mobile);
      await account.setCookie({ name: "tb_lang", value: "th", domain: "127.0.0.1", path: "/" });
      await account.goto(`${paid.base}/account`, { waitUntil: "networkidle0" });
      await Promise.all([account.waitForNavigation({ waitUntil: "networkidle0" }), account.click("[data-signin]")]);
      const code = await account.$eval("[data-member-code]", (node) => node.textContent.trim());
      const accountText = await account.evaluate(() => document.body.textContent.replace(/\s+/g, " "));
      for (const key of ["account.lead_paid", "account.how_use_paid", "account.how_charge_paid", "footer.free_paid"]) {
        assert(accountText.includes(format(siteTh[key], { days: 30 })), `the account page should say ${key}`);
      }
      assert(!accountText.includes(siteTh["account.lead_credits"]) && !accountText.includes(siteTh["footer.free"]), "the account page still promises free Thailand Post checks");

      const fresh = await openTrack(browser, paid.base, { viewport: "mobile", context: visitor });
      await upload(fresh.page, th.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf")]);
      await findText(fresh.page, "EF000000001TH");
      await findText(fresh.page, th.meteredCreditsOnlyPaid);
      await findText(fresh.page, th.meteredTopUpButton);
      const freshText = await semanticsText(fresh.page);
      assert(
        !freshText.includes(th.checkMeteredFreeButton) && !freshText.includes(format(th.meteredRecheckOnly, { days: 30 })),
        "a member with no credits who never checked a number must not be offered a free check",
      );
      const freshMeta = await fresh.page.evaluate(() => fetch("/api/meta").then((response) => response.json()));
      assert(freshMeta.account.signedIn && freshMeta.account.credits === 0 && freshMeta.account.freeRechecks === 0, `a new member: ${JSON.stringify(freshMeta.account)}`);
      await scroll(fresh.page, -560);
      await new Promise((resolve) => setTimeout(resolve, 300));
      await fresh.page.screenshot({ path: path.join(out, "no-credits-new-member-mobile.png") });
      assertAppRequests(fresh.requests, paid.base);
      assert(fresh.errors.length === 0, `console errors for a new member: ${fresh.errors.join(" | ")}`);

      await admin.goto(`${paid.base}/trackbatch-admin/credits?code=${code}`, { waitUntil: "networkidle0" });
      await admin.select("select[name=package]", "custom");
      await admin.type("form[action$='/credits/grant'] input[name=credits]", "10");
      await admin.type("form[action$='/credits/grant'] input[name=amount]", "20");
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/credits/grant'] button[type=submit]")]);
      assert((await admin.$eval(".flash", (node) => node.textContent)).includes(siteTh["admin.ok.granted"]), "granting credits failed");

      const { page, requests, errors } = await openTrack(browser, paid.base, { viewport: "mobile", context: visitor });
      const postBefore = mock.calls.thailandpost.length;
      await upload(page, th.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf")]);
      await findText(page, "EF000000001TH");
      await waitForText(page, format(th.meteredCreditsLeft, { count: 10 }));
      await findText(page, format(th.meteredSectionBodyPaid, { days: 30 }));
      const pending = (await semanticsText(page)).match(new RegExp(format(th.meteredSectionTitlePaid, { count: 999 }).replace("999", "(\\d+)")));
      assert(pending, "the credit section should count every number");
      const count = Number(pending[1]);
      assert(mock.calls.thailandpost.length === postBefore, "Thailand Post must wait for the visitor to press check here");
      assert(!(await semanticsText(page)).includes(format(th.checkAllButton, { count }).split(" (")[0]), "check all should not appear when every carrier costs credits");
      await scroll(page, -560);
      await new Promise((resolve) => setTimeout(resolve, 300));
      await page.screenshot({ path: path.join(out, "paid-mobile.png") });
      mock.rejectedOnce.clear();
      await click(page, format(th.checkMeteredCreditsButton, { count, credits: Math.min(count, 10) }));
      await waitForText(page, format(th.checkFinished, { done: count, total: count }));
      assert(mock.calls.thailandpost.length > postBefore, "Thailand Post should be checked with credits");
      assert(mock.rejectedOnce.has("TH10004SYN0004"), "the mock provider should reject TH10004SYN0004 in this check");
      const meta = await page.evaluate(() => fetch("/api/meta").then((response) => response.json()));
      const refunded = 10 - count + 1;
      assert(meta.account.credits === refunded, `every number costs one credit, re-registered ones too, and the rejected one gives it back: ${meta.account.credits} left after ${count}`);
      assert(meta.account.freeRechecks === count - 1, `the refunded number is not a free re-check: ${meta.account.freeRechecks} after ${count}`);
      await findText(page, th.footerFreePaid);

      const again = await openTrack(browser, paid.base, { viewport: "mobile", context: visitor });
      const postAgain = mock.calls.thailandpost.length;
      await upload(again.page, th.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf")]);
      await findText(again.page, "EF000000001TH");
      await click(
        again.page,
        format(th.checkMeteredCreditsButton, { count, credits: Math.min(count, refunded) }),
      );
      await waitForText(again.page, format(th.checkFinished, { done: count, total: count }));
      assert(mock.calls.thailandpost.length > postAgain, "a re-check should ask Thailand Post again, not reuse a cached result");
      const after = await again.page.evaluate(() => fetch("/api/meta").then((response) => response.json()));
      assert(after.account.credits === 10 - count, `re-checking paid numbers is free and the refunded one costs a credit: ${after.account.credits} left`);
      assert(after.account.freeRechecks === count, `every number is a free re-check now: ${after.account.freeRechecks}`);
      const spare = after.account.credits;
      const extraNumbers = [...Array.from({ length: spare }, (_, i) => `EF${String(100 + i).padStart(8, "0")}1TH`), "EF000000981TH", "EF000000991TH"];
      const spent = await again.page.evaluate(async (numbers) => {
        const response = await fetch("/api/tracking/check", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ items: numbers.map((trackingNumber) => ({ carrier: "thailandpost", trackingNumber })) }),
        });
        return (await response.json()).results.map((result) => (result.ok ? "ok" : result.errorCode));
      }, extraNumbers.slice(0, spare + 1));
      assert(
        spent.filter((code) => code === "ok").length === spare && spent.filter((code) => code === "credits_required").length === 1,
        `a member out of credits gets credits_required, not quota_exceeded: ${spent}`,
      );
      requests.push(...again.requests);
      errors.push(...again.errors);

      const empty = await openTrack(browser, paid.base, { viewport: "mobile", context: visitor });
      await upload(empty.page, th.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf")]);
      await findText(empty.page, "EF000000001TH");
      await findText(empty.page, format(th.meteredRecheckOnly, { days: 30 }));
      assert(!(await semanticsText(empty.page)).includes(format(th.checkMeteredCreditsButton, { count, credits: 0 }).split(" · ")[0]), "with no credits the button must not offer to check every number");
      await scroll(empty.page, -560);
      await new Promise((resolve) => setTimeout(resolve, 300));
      await empty.page.screenshot({ path: path.join(out, "no-credits-mobile.png") });
      const postEmpty = mock.calls.thailandpost.length;
      await click(empty.page, th.checkMeteredFreeButton, { exact: true });
      await waitForText(empty.page, format(th.checkFinished, { done: count, total: count }));
      assert(mock.calls.thailandpost.length > postEmpty, "numbers paid for earlier should be re-checked with no credits left");
      const emptyMeta = await empty.page.evaluate(() => fetch("/api/meta").then((response) => response.json()));
      assert(emptyMeta.account.credits === 0, `free re-checks must not need credits: ${emptyMeta.account.credits}`);
      requests.push(...empty.requests);
      errors.push(...empty.errors);

      const broke = await openTrack(browser, paid.base, { viewport: "mobile", context: visitor });
      await typeInto(broke.page, th.typedNumberTitle, extraNumbers.at(-1));
      await click(broke.page, th.typedNumberButton, { exact: true });
      await waitForText(broke.page, th.detailNotCheckedMetered);
      await click(broke.page, th.checkInSiteButton, { exact: true });
      await waitForText(broke.page, th.errorCreditsRequired);
      assert(!(await semanticsText(broke.page)).includes(th.errorQuotaExceeded), "running out of credits must not read as the daily quota");
      await broke.page.screenshot({ path: path.join(out, "credits-required-mobile.png") });
      requests.push(...broke.requests);
      errors.push(...broke.errors);

      const raw = code.replace(/-/g, "");
      await admin.goto(`${paid.base}/trackbatch-admin/members`, { waitUntil: "networkidle0" });
      const listed = await admin.$eval(`[data-member="${raw}"]`, (row) => ({
        received: row.querySelector("[data-col=received]").textContent.trim(),
        used: row.querySelector("[data-col=used]").textContent.trim(),
        balance: row.querySelector("[data-col=balance]").textContent.trim(),
        overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
      }));
      assert(
        listed.received === "10" && listed.used === "10" && listed.balance === "0" && listed.overflow <= 0,
        `the member list should show credits received, used and left: ${JSON.stringify(listed)}`,
      );
      await admin.screenshot({ path: path.join(out, "backoffice-members.png") });
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click(`[data-member="${raw}"] a`)]);
      const before = await admin.evaluate(() => ({
        balance: document.querySelector("[data-stat=balance] strong")?.textContent.trim(),
        log: document.querySelector("#log")?.textContent.replace(/\s+/g, " "),
        checks: document.querySelectorAll("[data-kind=check]").length,
        stuck: document.querySelectorAll("[data-stuck]").length,
      }));
      assert(
        before.balance === "0" && before.checks >= 3 && before.stuck === 0 &&
          before.log.includes(siteTh["admin.refund.provider_rejected"]) && before.log.includes(format(siteTh["admin.log.free"], { n: String(count) })),
        `the member log should show the refund and the free re-checks: ${JSON.stringify({ ...before, log: before.log.slice(0, 400) })}`,
      );
      await admin.type("#compensate input[name=credits]", "2");
      await admin.select("#compensate select[name=reason]", "system_error");
      await admin.type("#compensate input[name=note]", "e2e system error");
      admin.once("dialog", (dialog) => dialog.accept());
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("#compensate button[type=submit]")]);
      const returned = await admin.evaluate(() => ({
        flash: document.querySelector(".flash")?.textContent,
        balance: document.querySelector("[data-stat=balance] strong")?.textContent.trim(),
        latest: document.querySelector("[data-event]")?.textContent.replace(/\s+/g, " "),
      }));
      assert(
        returned.flash.includes(siteTh["admin.ok.compensated"]) && returned.balance === "2" &&
          returned.latest.includes(siteTh["account.source.compensation"]) && returned.latest.includes("e2e system error") && returned.latest.includes("e2e-paid-owner"),
        `returning credits should log who, why and how many: ${JSON.stringify(returned)}`,
      );
      await admin.screenshot({ path: path.join(out, "backoffice-member.png"), fullPage: true });
      const afterReturn = await account.evaluate(() => fetch("/api/meta").then((response) => response.json()));
      assert(afterReturn.account.credits === 2, `the member should see the returned credits: ${afterReturn.account.credits}`);
      await admin.setViewport(viewports.mobile);
      await admin.reload({ waitUntil: "networkidle0" });
      const memberOverflow = await admin.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
      assert(memberOverflow <= 0, `the member page should fit a phone: ${memberOverflow}`);
      await admin.screenshot({ path: path.join(out, "backoffice-member-mobile.png"), fullPage: true });
      await admin.setViewport(viewports.desktop);
      await admin.goto(`${paid.base}/trackbatch-admin/log?show=refunds`, { waitUntil: "networkidle0" });
      const refunds = await admin.evaluate(() => ({
        rows: [...document.querySelectorAll("[data-event]")].map((row) => row.dataset.kind),
        refunded: document.querySelectorAll("[data-refunded]").length,
        overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
      }));
      assert(
        refunds.rows.length >= 1 && refunds.rows.every((kind) => kind === "check") && refunds.refunded === refunds.rows.length && refunds.overflow <= 0,
        `the refunds filter should list only checks that gave credits back: ${JSON.stringify(refunds)}`,
      );
      await admin.goto(`${paid.base}/trackbatch-admin/log`, { waitUntil: "networkidle0" });
      await admin.screenshot({ path: path.join(out, "backoffice-log.png") });

      const readSystem = () =>
        admin.evaluate(() => ({
          text: document.body.textContent.replace(/\s+/g, " "),
          rows: [...document.querySelectorAll("tr[data-level]")].map((row) => `${row.dataset.level}:${row.dataset.area}`),
          bars: document.querySelectorAll("[data-chart=system] [data-point]").length,
          numbers: Number(document.querySelector("[data-total=numbers]")?.textContent.trim().replace(/,/g, "") || 0),
          requests: Number(document.querySelector("[data-total=requests]")?.textContent.trim().replace(/,/g, "") || 0),
          overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
          eventsVisible: [...document.querySelectorAll(".sys-text")].slice(0, 3).every((cell) => {
            const box = cell.getBoundingClientRect();
            return box.width > 0 && box.right <= window.innerWidth;
          }),
        }));
      const returnedText = format(siteTh["admin.sys.msg.credits_returned_by_admin"], { admin: "e2e-paid-owner", credits: "2" });
      await admin.goto(`${paid.base}/trackbatch-admin/system`, { waitUntil: "networkidle0" });
      let system = await readSystem();
      for (let attempt = 0; attempt < 15 && !(system.text.includes(returnedText) && system.numbers > 0); attempt += 1) {
        await new Promise((resolve) => setTimeout(resolve, 1000));
        await admin.reload({ waitUntil: "networkidle0" });
        system = await readSystem();
      }
      assert(
        system.text.includes(siteTh["admin.sys.msg.listening"]) && system.text.includes(returnedText) && system.rows.includes("info:tracking") &&
          system.bars > 0 && system.numbers > 0 && system.requests > 0 && system.overflow <= 0,
        `the system log should show the start, each round of checks and staff actions: ${JSON.stringify({ ...system, text: system.text.slice(0, 600) })}`,
      );
      assert(![...syntheticNumbers, ...extraNumbers].some((number) => system.text.includes(number)), "tracking numbers found in the system log page");
      await admin.screenshot({ path: path.join(out, "backoffice-system.png"), fullPage: true });
      await admin.goto(`${paid.base}/trackbatch-admin/system?show=problems&range=1h`, { waitUntil: "networkidle0" });
      const problems = await readSystem();
      assert(
        problems.rows.every((row) => row.startsWith("warn:") || row.startsWith("error:")) &&
          (problems.rows.length > 0 || problems.text.includes(siteTh["admin.sys.none"])),
        `the problems filter should hide plain events: ${JSON.stringify(problems.rows)}`,
      );
      await admin.goto(`${paid.base}/trackbatch-admin/system`, { waitUntil: "networkidle0" });
      await admin.setViewport(viewports.mobile);
      await admin.reload({ waitUntil: "networkidle0" });
      const systemMobile = await readSystem();
      assert(systemMobile.overflow <= 0 && systemMobile.eventsVisible, `the system log should fit a phone with each event readable: ${JSON.stringify({ overflow: systemMobile.overflow, visible: systemMobile.eventsVisible })}`);
      await admin.screenshot({ path: path.join(out, "backoffice-system-mobile.png"), fullPage: true });
      await admin.setViewport(viewports.desktop);

      const guide = await visitor.newPage();
      await guide.goto(`${paid.base}/guide`, { waitUntil: "networkidle0" });
      const guideText = await guide.evaluate(() => document.body.textContent.replace(/\s+/g, " "));
      assert(guideText.includes(format(siteTh["guide.step4_paid"], { days: 30 })) && !guideText.includes(siteTh["guide.carriers.service_note_credits"]), "the guide should describe credits for every carrier");
      await guide.goto(`${paid.base}/privacy`, { waitUntil: "networkidle0" });
      const privacyText = await guide.evaluate(() => document.body.textContent.replace(/\s+/g, " "));
      assert(privacyText.includes(format(siteTh["privacy.members.body_paid"], { days: 30 })), "the privacy page should say paid-number codes are kept for 30 days");

      assertPrivacy(requests, [...syntheticNumbers, ...extraNumbers]);
      assertAppRequests(requests, paid.base);
      const log = paid.log();
      assert(![...syntheticNumbers, ...extraNumbers].some((number) => log.includes(number)), "tracking numbers found in server log");
      assert(!log.includes(ownerPassword), "the owner password found in server log");
      assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
    } finally {
      await staff.close();
      await visitor.close();
      paid.stop();
    }
  });

  await scenario("custom pack: a member types an amount, sees the tier price, chooses it and reports the transfer", async () => {
    const shop = await startServer("custom", (base) => ({
      ...providerEnv,
      PUBLIC_BASE_URL: base,
      GOOGLE_CLIENT_ID: "e2e-client",
      GOOGLE_CLIENT_SECRET: "e2e-secret",
      GOOGLE_AUTH_URL: `${mockBase}/google/auth`,
      GOOGLE_TOKEN_URL: `${mockBase}/google/token`,
      GOOGLE_PICTURE_ORIGIN: mockBase,
    }));
    const ownerPassword = "e2e custom owner password";
    const staff = await browser.createBrowserContext();
    const visitor = await browser.createBrowserContext();
    try {
      execFileSync(adminBinary, ["add-user", "-username", "e2e-custom-owner", "-role", "owner"], {
        cwd: out,
        input: `${ownerPassword}\n`,
        env: { PATH: process.env.PATH, HOME: process.env.HOME, SYSTEMROOT: process.env.SYSTEMROOT, DATABASE_PATH: shop.dbPath },
      });
      const admin = await staff.newPage();
      await admin.setViewport(viewports.desktop);
      await admin.goto(`${shop.base}/trackbatch-admin/login`, { waitUntil: "networkidle0" });
      await admin.type("input[name=username]", "e2e-custom-owner");
      await admin.type("input[name=password]", ownerPassword);
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/login'] button[type=submit]")]);
      await admin.goto(`${shop.base}/trackbatch-admin/settings`, { waitUntil: "networkidle0" });
      assert((await admin.$eval("input[name=custom_min]", (input) => input.value)) === "50", "the custom pack minimum should start at 50");
      await admin.$eval("input[name=packages]", (input) => (input.value = "100:199, 500:890, 1000:1590"));
      await admin.$eval("input[name=credit_pool]", (input) => (input.value = "2000"));
      await admin.$eval("input[name=promptpay_account]", (input) => (input.value = "000-0-00000-0"));
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/settings'] button[type=submit]")]);
      assert((await admin.$eval(".flash", (node) => node.textContent)).includes(siteTh["admin.ok.saved"]), "settings were not saved");

      const guest = await visitor.newPage();
      const guestErrors = [];
      guest.on("pageerror", (error) => guestErrors.push(error.message));
      guest.on("console", (message) => message.type() === "error" && guestErrors.push(message.text()));
      const startLine = format(siteTh["home.hero.price"], { price: "100", n: "50" });
      const startNote = format(siteTh["account.start_custom"], { price: "100", n: "50" });
      for (const viewport of [viewports.mobile, viewports.desktop]) {
        await guest.setViewport(viewport);
        for (const [route, name, wanted] of [["/", "home", startLine], ["/account", "account", startNote]]) {
          await guest.goto(`${shop.base}${route}`, { waitUntil: "networkidle0" });
          const start = await guest.evaluate(() => ({
            text: document.querySelector("[data-start-price]")?.textContent.trim(),
            overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
          }));
          assert(start.text === wanted && start.overflow <= 0, `${route} at ${viewport.width}px should show the starting price: ${JSON.stringify(start)}`);
          await guest.$eval("[data-start-price]", (node) => node.scrollIntoView({ block: "center" }));
          await guest.screenshot({ path: path.join(out, `promo-${name}-${viewport.width}.png`) });
        }
      }
      for (const route of ["/", "/guide", "/account", "/track/"]) {
        await guest.goto(`${shop.base}${route}`, { waitUntil: "networkidle0" });
        const share = await guest.evaluate(() => ({
          url: document.querySelector('meta[property="og:url"]')?.content,
          canonical: document.querySelector("link[rel=canonical]")?.href,
          title: document.querySelector('meta[property="og:title"]')?.content,
          image: document.querySelector('meta[property="og:image"]')?.content,
        }));
        const picture = await fetch(share.image);
        assert(
          share.url === `${shop.base}${route}` && share.canonical === share.url && share.title.includes(siteTh["site.name"]) &&
            picture.ok && picture.headers.get("content-type") === "image/png",
          `${route} should carry share tags: ${JSON.stringify(share)}`,
        );
      }
      const robots = await (await fetch(`${shop.base}/robots.txt`)).text();
      assert(robots.includes(`Sitemap: ${shop.base}/sitemap.xml`) && !robots.includes("admin"), `robots.txt: ${robots}`);
      const sitemap = await (await fetch(`${shop.base}/sitemap.xml`)).text();
      const listed = [...sitemap.matchAll(/<loc>([^<]+)<\/loc>/g)].map((match) => match[1]);
      assert(
        listed.length === 11 && ["/account", "/articles", "/articles/delivery-failed", "/articles/cod-follow-up", "/articles/tracking-number-formats", "/track/"].every((route) => listed.includes(`${shop.base}${route}`)),
        `sitemap: ${listed.join()}`,
      );
      assert(guestErrors.length === 0, `console errors: ${guestErrors.join(" | ")}`);
      await guest.close();

      const account = await visitor.newPage();
      await account.setViewport(viewports.mobile);
      await account.setCookie({ name: "tb_lang", value: "th", domain: "127.0.0.1", path: "/" });
      await account.goto(`${shop.base}/account`, { waitUntil: "networkidle0" });
      await Promise.all([account.waitForNavigation({ waitUntil: "networkidle0" }), account.click("[data-signin]")]);
      const code = await account.$eval("[data-member-code]", (node) => node.textContent.trim());
      const range = format(siteTh["account.custom_range"], { min: "50", max: "1,000,000" });
      assert((await account.$eval("[data-custom-price]", (node) => node.textContent.trim())) === range, "the custom card should show its range before typing");

      await account.type("[data-custom-input]", "700");
      const live = await account.$eval("[data-custom-price]", (node) => node.textContent.trim());
      assert(live === format(siteTh["account.custom_price"], { price: "1,246", per: "1.78" }), `typing 700 should show the 500-pack rate: ${live}`);
      await account.$eval("[data-custom-input]", (input) => (input.value = "999"));
      await account.$eval("[data-custom-input]", (input) => input.dispatchEvent(new Event("input")));
      const capped = await account.$eval("[data-custom-price]", (node) => node.textContent.trim());
      assert(capped === format(siteTh["account.custom_price"], { price: "1,590", per: "1.59" }), `999 credits must not cost more than the 1,000 pack: ${capped}`);
      await account.$eval("[data-custom-input]", (input) => (input.value = "700"));
      await account.$eval("[data-custom-input]", (input) => input.dispatchEvent(new Event("input")));
      await account.$eval("[data-offer-custom]", (node) => node.scrollIntoView({ block: "center" }));
      await account.screenshot({ path: path.join(out, "account-custom-mobile.png") });

      await Promise.all([account.waitForNavigation({ waitUntil: "networkidle0" }), account.click("[data-offer-custom] button[type=submit]")]);
      assert(new URL(account.url()).search === "?package=700", `choosing a custom amount: ${account.url()}`);
      const chosen = await account.evaluate(() => ({
        amount: document.querySelector("[data-pay-amount]")?.dataset.payAmount,
        price: document.querySelector("[data-pay-amount] strong")?.textContent,
        checked: document.querySelector("[data-transfer-form] input[name=package]:checked")?.value,
        overflow: document.documentElement.scrollWidth - document.documentElement.clientWidth,
      }));
      assert(
        chosen.amount === "700" && chosen.price === format(siteTh["price.baht"], { n: "1,246" }) && chosen.checked === "700" && chosen.overflow <= 0,
        `the pay box and transfer form should follow the custom amount: ${JSON.stringify(chosen)}`,
      );
      await Promise.all([account.waitForNavigation({ waitUntil: "networkidle0" }), account.click("[data-transfer-form] button[type=submit]")]);
      assert(account.url().endsWith("/account?notice=transfer_sent#transfer"), `after reporting a custom transfer: ${account.url()}`);

      await admin.goto(`${shop.base}/trackbatch-admin/credits`, { waitUntil: "networkidle0" });
      const row = await admin.$eval("[data-transfer]", (node) => node.textContent.replace(/\s+/g, " "));
      assert(row.includes(code) && row.includes("700") && row.includes(format(siteTh["price.baht"], { n: "1,246" })), `staff should see 700 credits for 1,246 baht: ${row}`);
      await account.goto(`${shop.base}/account`, { waitUntil: "networkidle0" });
      const hasDelete = await account.evaluate(() => Boolean(document.querySelector("form[action*=delete]")) || document.body.innerText.includes("ลบบัญชี"));
      assert(!hasDelete, "customers must not find a delete button on the account page");
      const memberPage = `${shop.base}/trackbatch-admin/members/${code.replace("-", "")}`;
      for (const viewport of [viewports.mobile, viewports.desktop]) {
        await admin.setViewport(viewport);
        await admin.goto(memberPage, { waitUntil: "networkidle0" });
        assert(!(await admin.evaluate(() => document.documentElement.scrollWidth > window.innerWidth)), `member page overflows at ${viewport.width}px`);
        await (await admin.$("#delete")).screenshot({ path: path.join(out, `admin-delete-member-${viewport.width}.png`) });
      }
      const dialogs = [];
      const onDialog = (dialog) => {
        dialogs.push(dialog.message());
        return dialog.accept();
      };
      admin.on("dialog", onDialog);
      await admin.type("#delete input[name=confirm]", "WRONG234");
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("#delete button[type=submit]")]);
      assert((await admin.$eval(".flash", (node) => node.textContent)).includes(siteTh["admin.err.confirm_code"]), "a wrong code must not delete the member");
      await account.reload({ waitUntil: "networkidle0" });
      assert(await account.$("[data-member-code]"), "the member should still be signed in after a wrong code");
      await admin.type("#delete input[name=confirm]", code);
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("#delete button[type=submit]")]);
      admin.off("dialog", onDialog);
      assert((await admin.$eval(".flash", (node) => node.textContent)).includes(siteTh["admin.ok.member_deleted"]), "the owner should delete the member");
      assert(dialogs.length === 2 && dialogs.every((message) => message.includes(code)), `each deletion should ask once more: ${dialogs.join(" | ")}`);
      await account.reload({ waitUntil: "networkidle0" });
      assert(!(await account.$("[data-member-code]")) && (await account.$("[data-signin]")), "a deleted member should be signed out");
      assert(!shop.log().includes(ownerPassword), "the owner password found in server log");
    } finally {
      await staff.close();
      await visitor.close();
      shop.stop();
    }
  });

  await scenario("the app has the site header, footer, chat, cookie bar and sponsor box, and choices follow the visitor", async () => {
    const chrome = await startServer("chrome");
    const ownerPassword = "e2e chrome owner password";
    const staff = await browser.createBrowserContext();
    const first = await browser.createBrowserContext();
    const second = await browser.createBrowserContext();
    const chatText = "ทดสอบแชทจากหน้าเช็กพัสดุ";
    const replyText = "ทีมงานตอบจากหลังบ้านครับ";
    try {
      execFileSync(adminBinary, ["add-user", "-username", "e2e-chrome", "-role", "owner"], {
        cwd: out,
        input: `${ownerPassword}\n`,
        env: { PATH: process.env.PATH, HOME: process.env.HOME, SYSTEMROOT: process.env.SYSTEMROOT, DATABASE_PATH: chrome.dbPath },
      });
      const admin = await staff.newPage();
      await admin.setViewport(viewports.desktop);
      await admin.goto(`${chrome.base}/trackbatch-admin/login`, { waitUntil: "networkidle0" });
      await admin.type("input[name=username]", "e2e-chrome");
      await admin.type("input[name=password]", ownerPassword);
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/login'] button[type=submit]")]);
      const adImage = path.join(out, "sponsor-e2e.png");
      solidPng(adImage, 300, 250);
      await admin.goto(`${chrome.base}/trackbatch-admin/ads`, { waitUntil: "networkidle0" });
      await admin.type("form[action$='/ads'] input[name=title]", "E2E sponsor");
      await admin.type("form[action$='/ads'] input[name=link]", "https://sponsor.example.test/offer");
      await (await admin.$("form[action$='/ads'] input[name=image]")).uploadFile(adImage);
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/ads'] button[type=submit]")]);
      assert((await admin.$eval(".flash", (node) => node.textContent)).includes(siteTh["admin.ok.ad_created"]), "the sponsor ad was not saved");

      const { page, requests, errors } = await openTrack(browser, chrome.base, { context: first, consent: null });
      for (const text of [th.navHome, th.navGuide, th.navPrivacy, th.navStart, th.consentAccept, th.consentDecline, th.chatOpen]) {
        await waitForText(page, text);
      }
      await findText(page, th.footerSupport);
      await findText(page, "090-9966818");
      await findText(page, format(th.footerVersion, { version: builtAppVersion }));
      await findText(page, th.footerCookies);
      await findText(page, "E2E sponsor");
      assert(requests.some((request) => /^\/media\/sponsor\/\d+$/.test(new URL(request.url).pathname)), "the app should load the sponsor image from our server");
      await page.screenshot({ path: path.join(out, "track-site-parts-desktop.png") });

      await click(page, th.consentAccept, { exact: true });
      const deadline = Date.now() + 10000;
      while ((await semanticsText(page)).includes(th.consentDecline) && Date.now() < deadline) {
        await new Promise((resolve) => setTimeout(resolve, 200));
      }
      assert(!(await semanticsText(page)).includes(th.consentDecline), "the cookie bar should go away after accepting in the app");
      let cookies = Object.fromEntries((await first.cookies()).map((c) => [c.name, c]));
      assert(cookies.tb_consent?.value === "accepted" && !cookies.tb_consent.session, `accepting in the app should save consent: ${JSON.stringify(cookies.tb_consent)}`);
      assert(cookies.tb_lang?.value === "th" && !cookies.tb_lang.session, "accepting in the app should keep the language");

      await click(page, th.chatOpen, { exact: true });
      await waitForText(page, th.chatTitle);
      await typeInto(page, th.chatInputLabel, chatText);
      await click(page, th.chatSend, { exact: true });
      await waitForText(page, chatText, 10000);
      await admin.goto(`${chrome.base}/trackbatch-admin/chat`, { waitUntil: "networkidle0" });
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click(".threads a")]);
      assert((await admin.$eval("[data-thread-log]", (node) => node.textContent)).includes(chatText), "staff should see the message sent from /track/");
      await admin.type("#reply", replyText);
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click(".reply-form button[type=submit]")]);
      await waitForText(page, replyText, 20000);
      await page.screenshot({ path: path.join(out, "track-chat-desktop.png") });
      await click(page, th.chatClose, { exact: true });

      await findText(page, th.adClose);
      await click(page, th.adClose, { exact: true });
      await new Promise((resolve) => setTimeout(resolve, 500));
      assert(!(await semanticsText(page)).includes("E2E sponsor"), "the sponsor box should close in the app");
      cookies = Object.fromEntries((await first.cookies()).map((c) => [c.name, c]));
      assert(cookies.tb_ads_closed?.value.split(".").includes("sponsor") && cookies.tb_ads_closed.session, `closing should last for the session: ${JSON.stringify(cookies.tb_ads_closed)}`);
      assertPrivacy(requests, []);
      assertAppRequests(requests, chrome.base);
      assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);

      const site = await first.newPage();
      await site.setViewport({ width: 1600, height: 900, deviceScaleFactor: 1 });
      await site.goto(`${chrome.base}/`, { waitUntil: "networkidle0" });
      assert(!(await site.$("[data-consent-bar]")), "consent given in the app should hide the site cookie bar");
      assert(!(await site.$("[data-dismissible=sponsor]")), "a sponsor closed in the app should stay closed on site pages");
      await site.click("[data-chat-launcher]");
      await site.waitForSelector("[data-chat-panel]:not([hidden])");
      await site.waitForFunction((texts) => texts.every((text) => document.querySelector("[data-chat-log]")?.textContent.includes(text)), { timeout: 10000 }, [chatText, replyText]);

      const home = await second.newPage();
      await home.setViewport({ width: 1600, height: 900, deviceScaleFactor: 1 });
      await home.goto(`${chrome.base}/`, { waitUntil: "networkidle0" });
      assert(await home.$("[data-consent-bar]"), "a new visitor should see the site cookie bar");
      await Promise.all([home.waitForNavigation(), home.click('[data-consent-bar] button[value="declined"]')]);
      await home.waitForSelector("[data-dismissible=sponsor] [data-dismiss]", { visible: true });
      await home.click("[data-dismissible=sponsor] [data-dismiss]");
      const other = await openTrack(browser, chrome.base, { context: second, consent: null, viewport: "mobile" });
      await waitForText(other.page, th.navGuide);
      await findText(other.page, th.footerCookies);
      const seen = await semanticsText(other.page);
      assert(!seen.includes(th.consentDecline), "consent given on the site should hide the app cookie bar");
      assert(!seen.includes("E2E sponsor") && !seen.includes(th.adClose), "a sponsor closed on the site should stay closed in the app");
      assert(!other.requests.some((request) => new URL(request.url).pathname.startsWith("/media/sponsor/")), "a closed sponsor should not load its image");
      await other.page.screenshot({ path: path.join(out, "track-site-parts-mobile.png") });
      assertPrivacy(other.requests, []);
      assertAppRequests(other.requests, chrome.base);
      assert(other.errors.length === 0, `console errors: ${other.errors.join(" | ")}`);

      const log = chrome.log();
      assert(!log.includes(ownerPassword) && !log.includes(chatText) && !log.includes(replyText), "passwords or chat text found in server log");
    } finally {
      await staff.close();
      await first.close();
      await second.close();
      chrome.stop();
    }
  });

  await scenario("ad zones: staff drag banners and Google units onto the board; banners rotate on site pages and in the app; Google waits for consent and never reaches /track/", async () => {
    const zones = await startServer("zones", {
      ADS_ENABLED: "true",
      ADS_PROVIDER: "adsense",
      ADS_ADSENSE_CLIENT: "ca-pub-1234567890123456",
      ADS_ADSENSE_SCRIPT_URL: `${mockBase}/adsbygoogle.js`,
    });
    const ownerPassword = "e2e zones owner password";
    const staff = await browser.createBrowserContext();
    const visitor = await browser.createBrowserContext();
    const adsenseBefore = mock.calls.adsense.length;
    const host = new URL(zones.base).hostname;
    try {
      execFileSync(adminBinary, ["add-user", "-username", "e2e-zones", "-role", "owner"], {
        cwd: out,
        input: `${ownerPassword}\n`,
        env: { PATH: process.env.PATH, HOME: process.env.HOME, SYSTEMROOT: process.env.SYSTEMROOT, DATABASE_PATH: zones.dbPath },
      });
      const admin = await staff.newPage();
      await admin.setViewport({ width: 1440, height: 1800, deviceScaleFactor: 1 });
      await admin.goto(`${zones.base}/trackbatch-admin/login`, { waitUntil: "networkidle0" });
      await admin.type("input[name=username]", "e2e-zones");
      await admin.type("input[name=password]", ownerPassword);
      await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click("form[action$='/login'] button[type=submit]")]);
      const flash = () => admin.$eval(".flash", (node) => node.textContent);
      const submit = (form) => Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.click(`${form} button[type=submit]`)]);

      for (const name of ["A", "B"]) {
        const file = path.join(out, `zone-banner-${name}.png`);
        solidPng(file, 728, 90);
        await admin.goto(`${zones.base}/trackbatch-admin/ads`, { waitUntil: "networkidle0" });
        await admin.type("form[action$='/ads'] input[name=title]", `E2E banner ${name}`);
        await admin.type("form[action$='/ads'] input[name=link]", `https://sponsor.example.test/${name}`);
        await (await admin.$("form[action$='/ads'] input[name=image]")).uploadFile(file);
        await admin.select("form[action$='/ads'] select[name=zone]", "");
        await submit("form[action$='/ads']");
        assert((await flash()).includes(siteTh["admin.ok.ad_created"]), `banner ${name} was not saved`);
      }
      for (const [title, slot] of [["E2E corner unit", "1111111111"], ["E2E empty unit", "9999999999"]]) {
        await admin.type("form[action$='/ads/google'] input[name=title]", title);
        await admin.type("form[action$='/ads/google'] input[name=slot]", slot);
        await submit("form[action$='/ads/google']");
        assert((await flash()).includes(siteTh["admin.ok.google_created"]), `${title} was not saved`);
      }

      async function drag(title, zone, { placed = false } = {}) {
        await admin.$eval("#board", (node) => node.scrollIntoView());
        const handle = await admin.evaluateHandle(
          (text, fromBoard) => [...document.querySelectorAll(fromBoard ? "[data-placement]" : ".board-palette [data-drag]")].find((node) => node.textContent.includes(text)) ?? null,
          title,
          placed,
        );
        const item = handle.asElement();
        assert(item, `no ${placed ? "placed" : "palette"} chip for ${title}`);
        const from = await item.boundingBox();
        const to = await (await admin.$(`[data-zone="${zone}"]`)).boundingBox();
        const start = { x: from.x + 12, y: from.y + from.height / 2 };
        await admin.mouse.move(start.x, start.y);
        await admin.mouse.down();
        await admin.mouse.move(start.x + 12, start.y + 12, { steps: 3 });
        await admin.mouse.move(to.x + to.width / 2, to.y + to.height / 2, { steps: 12 });
        await Promise.all([admin.waitForNavigation({ waitUntil: "networkidle0" }), admin.mouse.up()]);
        return flash();
      }
      const zoneText = (zone) => admin.$eval(`[data-zone="${zone}"]`, (node) => node.textContent);

      await admin.goto(`${zones.base}/trackbatch-admin/ads#board`, { waitUntil: "networkidle0" });
      assert((await drag("E2E banner A", "left")).includes(siteTh["admin.ok.placed"]), "dropping a banner should place it");
      assert((await zoneText("left")).includes("E2E banner A"), "the banner should sit in the left zone");
      assert((await drag("E2E banner A", "top", { placed: true })).includes(siteTh["admin.ok.moved"]), "dragging a placed banner should move it");
      assert(!(await zoneText("left")).includes("E2E banner A") && (await zoneText("top")).includes("E2E banner A"), "the banner should have moved to the top");
      assert((await drag("E2E banner B", "top")).includes(siteTh["admin.ok.placed"]), "a second banner should join the top zone");
      assert((await drag("E2E corner unit", "corner")).includes(siteTh["admin.ok.placed"]), "a Google unit should take the corner");
      assert((await drag("E2E empty unit", "top")).includes(siteTh["admin.err.zone_google"]), "Google cannot share a zone with banners");
      assert(!(await zoneText("top")).includes("E2E empty unit"), "the refused unit should stay off the board");

      await admin.goto(`${zones.base}/trackbatch-admin/ads?page=track#board`, { waitUntil: "networkidle0" });
      assert(!(await admin.$(".board-palette [data-ad^='google:']")), "Google units cannot be dragged onto /track/");
      assert((await zoneText("corner")).includes(siteTh["admin.ads.not_here"]), "the corner unit should be marked as not shown on /track/");

      await admin.goto(`${zones.base}/trackbatch-admin/ads?page=home#board`, { waitUntil: "networkidle0" });
      assert((await drag("E2E empty unit", "middle")).includes(siteTh["admin.ok.placed"]), "a Google unit should fit the home middle zone");
      assert(admin.url().includes("page=home"), `the board should stay on the home tab: ${admin.url()}`);
      assert((await zoneText("top")).includes(siteTh["admin.ads.all_badge"]), "all-page banners should carry their badge on a page tab");
      await (await admin.$("#board")).screenshot({ path: path.join(out, "admin-ad-board.png") });

      const home = await visitor.newPage();
      await home.setViewport({ width: 1600, height: 900, deviceScaleFactor: 1 });
      await home.setCookie({ name: "tb_lang", value: "th", domain: host, path: "/" });
      let response = await home.goto(`${zones.base}/`, { waitUntil: "networkidle0" });
      assert(response.headers()["content-security-policy"]?.includes("script-src 'self';"), "without consent the page keeps its strict CSP");
      assert((await home.$$("[data-ad-zone=top] [data-ad-slide]")).length === 2, "both banners should share the top zone");
      assert((await home.$$("[data-ad-zone=top] [data-ad-dot]")).length === 2, "the top zone should offer one dot per banner");
      assert(!(await home.$("[data-ad-zone=corner]")) && !(await home.$("[data-ad-zone=middle]")) && !(await home.$("ins.adsbygoogle")), "Google zones should wait for consent");
      assert(await home.$("[data-ad-zone=right] .sponsor-empty"), "the empty right side should invite advertisers");
      const shown = () => home.$$eval("[data-ad-zone=top] [data-ad-slide]:not([hidden]) img", (nodes) => nodes.map((node) => node.alt));
      const first = await shown();
      assert(first.length === 1, `one banner at a time: ${first}`);
      const second = first[0] === "E2E banner A" ? "E2E banner B" : "E2E banner A";
      const secondDot = await home.$$eval("[data-ad-zone=top] [data-ad-slide]", (nodes, title) => nodes.findIndex((node) => node.querySelector("img").alt === title), second);
      await (await home.$$("[data-ad-zone=top] [data-ad-dot]"))[secondDot].click();
      assert((await shown()).join() === second, "a dot should show its banner");
      await home.evaluate(() => document.activeElement?.blur());
      await home.mouse.move(800, 880);
      await home.waitForFunction((title) => document.querySelector("[data-ad-zone=top] [data-ad-slide]:not([hidden]) img")?.alt === title, { timeout: 12000 }, first[0]);
      await home.screenshot({ path: path.join(out, "site-ad-zones-desktop.png") });
      assert(mock.calls.adsense.length === adsenseBefore, "AdSense must not load before consent");

      [response] = await Promise.all([home.waitForNavigation({ waitUntil: "networkidle0" }), home.click('[data-consent-bar] button[value="accepted"]')]);
      await home.waitForFunction(() => document.querySelector("[data-ad-zone=corner] ins.adsbygoogle")?.textContent.includes("E2E Google ad 1111111111"), { timeout: 10000 });
      assert(!response.headers()["content-security-policy"], "a page with Google ads drops the CSP that would block them");
      assert(await home.evaluate(() => window.e2eNonPersonalized === true), "AdSense should be asked for non-personalised ads");
      assert(await home.$eval("[data-ad-zone=corner]", (node) => node.textContent.includes("โฆษณา")), "the Google zone needs its label");
      await home.waitForFunction(() => document.querySelector("[data-ad-zone=middle]")?.hidden === true, { timeout: 10000 });
      assert(mock.calls.adsense.length > adsenseBefore, "AdSense should load after consent");
      await home.screenshot({ path: path.join(out, "site-ad-zones-google-desktop.png") });

      const app = await openTrack(browser, zones.base, { context: visitor, consent: "accepted" });
      await findText(app.page, "E2E banner A");
      await click(app.page, format(th.adShowSlide, { n: 2 }), { exact: true });
      await waitForText(app.page, "E2E banner B", 10000);
      assert(!(await semanticsText(app.page)).includes("E2E corner unit"), "Google units never reach the app");
      await app.page.screenshot({ path: path.join(out, "track-ad-zones-desktop.png") });
      assertPrivacy(app.requests, []);
      assertAppRequests(app.requests, zones.base);
      assert(app.errors.length === 0, `console errors: ${app.errors.join(" | ")}`);

      await home.bringToFront();
      await home.click("[data-ad-zone=corner] [data-dismiss]");
      await home.click("[data-ad-zone=top] [data-dismiss]");
      const cookies = Object.fromEntries((await visitor.cookies()).map((c) => [c.name, c]));
      const closed = cookies.tb_ads_closed?.value.split(".") ?? [];
      assert(closed.includes("ad") && closed.includes("top") && cookies.tb_ads_closed.session, `closing should last for the session: ${JSON.stringify(cookies.tb_ads_closed)}`);
      const afterClose = mock.calls.adsense.length;
      await home.goto(`${zones.base}/guide`, { waitUntil: "networkidle0" });
      assert(!(await home.$("[data-ad-zone=top]")) && !(await home.$("ins.adsbygoogle")), "closed zones should stay closed on other pages");
      assert(mock.calls.adsense.length === afterClose, "a page without open Google zones should not load AdSense");
      const again = await openTrack(browser, zones.base, { context: visitor, consent: "accepted" });
      await waitForText(again.page, th.navGuide);
      await findText(again.page, th.footerCookies);
      const seen = await semanticsText(again.page);
      assert(!seen.includes("E2E banner A") && !seen.includes("E2E banner B"), "a zone closed on the site should stay closed in the app");
      for (const call of mock.calls.adsense.slice(adsenseBefore)) {
        assert(!call.referer.includes("/track/"), `AdSense was loaded from the app: ${call.referer}`);
      }
      const log = zones.log();
      assert(!log.includes(ownerPassword), "password found in server log");
    } finally {
      await staff.close();
      await visitor.close();
      zones.stop();
    }
  });

  await scenario("typed numbers are looked up without a bill; recipient names show, search and export, and never leave the browser", async () => {
    const { page, requests, errors } = await openTrack(browser, live.base, { viewport: "mobile" });
    const paidBefore = mock.calls.seventeenRefs.length;
    const checked = () =>
      requests
        .filter((request) => request.url.endsWith("/api/tracking/check") && request.body)
        .flatMap((request) => JSON.parse(request.body).items.map((item) => `${item.carrier}:${item.trackingNumber}`));
    await typeInto(page, th.typedNumberTitle, "abc");
    await click(page, th.typedNumberButton, { exact: true });
    await waitForText(page, format(th.typedNumberInvalid, { numbers: "ABC" }));
    await typeInto(page, th.typedNumberTitle, "ef000000003th");
    await click(page, th.typedNumberButton, { exact: true });
    await waitForText(page, th.detailTimeline);
    await waitForText(page, th.sourceManualTitle);
    assert(checked().join() === "thailandpost:EF000000003TH", `typed lookups ${checked()}`);
    await page.screenshot({ path: path.join(out, "typed-detail-mobile.png") });
    await click(page, th.closeButton, { exact: true });

    await typeInto(page, th.typedNumberTitle, "KEXSYN000000009");
    await click(page, th.typedNumberButton, { exact: true });
    await waitForText(page, th.detailNotCheckedMetered);
    assert(checked().length === 1 && mock.calls.seventeenRefs.length === paidBefore, "a typed private number must wait for the in-site check button");
    await waitForText(page, th.carrierChoiceTitle);
    await page.screenshot({ path: path.join(out, "carrier-choice-mobile.png") });
    await click(page, th.carrierKex, { exact: true });
    await waitForText(page, format(th.carrierLinksDirectHint, { carrier: th.carrierKex }));
    assert(!(await semanticsText(page)).includes(th.carrierChoiceTitle), "the carrier choice should close once a carrier is picked");
    assert(checked().length === 1 && mock.calls.seventeenRefs.length === paidBefore, "picking a private carrier must still wait for the in-site check button");
    await page.screenshot({ path: path.join(out, "carrier-picked-mobile.png") });
    await click(page, th.closeButton, { exact: true });

    await upload(page, th.addMoreFilesButton, [path.join(fixtures, "synthetic_bill.pdf")]);
    await findText(page, "ลูกค้าทดสอบ 1");
    await typeInto(page, th.searchHint, "ลูกค้าทดสอบ 2");
    await findText(page, "TH10002SYN0002");
    const listed = await semanticsText(page);
    assert(!listed.includes("TH10001SYN0001") && !listed.includes("ลูกค้าทดสอบ 1"), "search by name should hide other rows");
    await page.screenshot({ path: path.join(out, "names-search-mobile.png") });
    await typeInto(page, th.searchHint, "");

    const dir = path.join(out, "download-typed");
    await downloadTo(page, dir);
    await click(page, th.downloadExcelButton);
    const book = inspectWorkbook(await waitForDownload(dir));
    const typed = book[th.sourceManualTitle];
    assert(typed && typed[1][1] === "EF000000003TH" && typed[2][1] === "KEXSYN000000009", `typed sheet ${JSON.stringify(typed)}`);
    const bill = book.synthetic_bill;
    assert(bill[0][2] === th.columnRecipient && bill[1][2] === "ลูกค้าทดสอบ 1", `bill sheet ${JSON.stringify(bill?.slice(0, 2))}`);

    for (const request of requests) {
      assert(!`${request.url} ${request.body || ""}`.includes("ลูกค้า"), `recipient name sent in ${request.url}`);
    }
    assertPrivacy(requests, [...syntheticNumbers, "EF000000003TH", "KEXSYN000000009"]);
    assertAppRequests(requests, live.base);
    assert(!live.log().includes("EF000000003TH") && !live.log().includes("KEXSYN000000009"), "typed numbers found in server log");
    assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
    await page.close();
  });

  await scenario("a bill with 100 names is split into pages of 25; checking, searching and Excel cover every page", async () => {
    const numbers = Array.from({ length: 100 }, (_, index) => {
      const padded = String(index + 1).padStart(4, "0");
      return [`TH2${padded}SYN${padded}`, `EF2000${padded}0TH`, `KEXSYN2${padded}`][index % 3];
    });
    const range = (from, to) => format(th.pageRange, { from, to, total: 100 });
    for (const viewport of Object.keys(viewports)) {
      const { page, requests, errors } = await openTrack(browser, live.base, { viewport });
      await upload(page, th.pickFilesButton, [path.join(fixtures, "long_bill.pdf")]);
      await waitForText(page, format(th.resultsCount, { count: 100 }));
      if (viewport === "mobile") {
        const postBefore = mock.calls.thailandpost.flat().length;
        await click(page, format(th.checkAllButton, { count: 33 }));
        await waitForText(page, format(th.checkFinished, { done: 33, total: 33 }), 60000);
        const sent = new Set(mock.calls.thailandpost.flat().slice(postBefore));
        assert(sent.size === 33 && numbers.filter((number) => number.startsWith("EF")).every((number) => sent.has(number)), `post lookups ${sent.size}`);
        await scrollDownTo(page, `${th.summaryDelivered} 33`);
        await click(page, `${th.summaryDelivered} 33`, { exact: true });
        await scrollDownTo(page, format(th.pageRange, { from: 1, to: 25, total: 33 }));
        await scrollDownTo(page, numbers[1]);
        assert(!(await semanticsText(page)).includes(numbers[0]), "the delivered tab should hide numbers that are not delivered");
        await click(page, `${th.summaryDelivered} 33`, { exact: true });
      }
      await scrollDownTo(page, range(1, 25));
      await scrollDownTo(page, numbers[0]);
      await scrollDownTo(page, numbers[24]);
      assert(!(await semanticsText(page)).includes(numbers[25]), "row 26 should wait on the next page");
      await waitForText(page, th.backToTop);
      await click(page, th.pageNext, { exact: true });
      await waitForText(page, range(26, 50));
      await new Promise((resolve) => setTimeout(resolve, 600));
      await scrollDownTo(page, numbers[25]);
      assert(!(await semanticsText(page)).includes(numbers[24]), "page 2 should not show row 25");
      await page.screenshot({ path: path.join(out, `long-bill-${viewport}.png`) });
      await scrollDownTo(page, numbers[49]);
      await click(page, format(th.pageNumber, { page: 4 }), { exact: true });
      await waitForText(page, range(76, 100));
      await scrollDownTo(page, numbers[99]);

      await waitForText(page, th.backToTop);
      await click(page, th.backToTop, { exact: true });
      await waitForText(page, th.dropZoneTitle);
      for (let attempt = 0; (await semanticsText(page)).includes(th.backToTop); attempt += 1) {
        assert(attempt < 25, "the button to the top should go away at the top");
        await new Promise((resolve) => setTimeout(resolve, 200));
      }

      await new Promise((resolve) => setTimeout(resolve, 600));
      await scrollDownTo(page, th.searchHint);
      await typeInto(page, th.searchHint, numbers[59]);
      await scrollDownTo(page, numbers[59]);
      const found = await semanticsText(page);
      assert(!found.includes(numbers[58]) && !found.includes(th.pageNext), "searching should look on every page and show one row");
      await typeInto(page, th.searchHint, "");

      const dir = path.join(out, `download-long-${viewport}`);
      await downloadTo(page, dir);
      await click(page, th.downloadExcelButton);
      const sheet = inspectWorkbook(await waitForDownload(dir)).long_bill;
      assert(sheet.length === 101 && numbers.every((number, index) => sheet[index + 1][1] === number), `long bill sheet has ${sheet.length} rows`);
      assertPrivacy(requests, numbers);
      assertAppRequests(requests, live.base);
      assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
      await page.close();
    }
  });

  await scenario("a dropped bill glides into view, the same bill is not added twice and several bills start as one list", async () => {
    const placesOf = (page, text) => page.evaluate(async (wanted) => {
      const seen = new Set();
      const until = performance.now() + 1500;
      while (performance.now() < until) {
        const node = [...document.querySelectorAll("flt-semantics")].filter((element) => (element.getAttribute("aria-label") ?? element.textContent).trim() === wanted).at(-1);
        if (node) {
          seen.add(Math.round(node.getBoundingClientRect().y));
        }
        await new Promise((resolve) => requestAnimationFrame(resolve));
      }
      return [...seen];
    }, text);
    for (const [viewport, reduced] of [["desktop", false], ["mobile", false], ["mobile", true]]) {
      const { page, requests, errors } = await openTrack(browser, live.base, { viewport });
      if (reduced) {
        await page.emulateMediaFeatures([{ name: "prefers-reduced-motion", value: "reduce" }]);
        await page.reload({ waitUntil: "networkidle0" });
        await page.waitForSelector("flt-semantics", { timeout: 30000 });
      }
      await upload(page, th.pickFilesButton, [path.join(fixtures, "synthetic_bill.pdf")]);
      const places = await placesOf(page, th.sectionBills);
      assert(places.at(-1) > 60 && places.at(-1) < 200, `the bill should end near the top, not at ${places.at(-1)}`);
      assert(reduced ? places.length <= 2 : places.length > 5, `${viewport} reduced=${reduced}: the list passed ${places.length} places`);

      await upload(page, th.addMoreFilesButton, [path.join(fixtures, "synthetic_bill.pdf"), path.join(fixtures, "orders_with_carrier.xlsx")]);
      await waitForText(page, format(th.billAlreadyAdded, { fileName: "synthetic_bill.pdf" }));
      await scrollDownTo(page, "orders_with_carrier.xlsx");
      await scrollDownTo(page, `${th.summaryTotal} 11`);
      const together = () => page.evaluate(() =>
        [...document.querySelectorAll("flt-semantics")]
          .map((element) => element.getAttribute("aria-label") ?? (element.querySelector("flt-semantics") ? "" : element.textContent))
          .some((label) => label.includes("TH10001SYN0001") && label.includes("synthetic_bill.pdf")));
      await scrollDownTo(page, "TH10001SYN0001");
      assert(await together(), "several bills should start as one list that names the bill of each row");
      await click(page, th.viewGroupedByBill, { exact: true });
      for (let attempt = 0; await together(); attempt += 1) {
        assert(attempt < 25, `${viewport}: the list by bill should not repeat the bill on each row`);
        await new Promise((resolve) => setTimeout(resolve, 200));
      }
      await scrollDownTo(page, "TH10001SYN0001");
      assertAppRequests(requests, live.base);
      assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
      await page.close();
    }
  });

  if (realBill) {
    await scenario("real bill: 26 Flash, 1 Thailand Post, 2 non-parcel rows skipped", async () => {
      const before = { flash: mock.calls.seventeen.flat().length, post: mock.calls.thailandpost.flat().length };
      const { page, errors } = await openTrack(browser, live.base);
      await upload(page, th.pickFilesButton, [realBill]);
      await waitForText(page, format(th.resultsCount, { count: 27 }));
      await waitForText(page, format(th.skippedRows, { count: 2 }));
      await click(page, format(th.checkAllButton, { count: 1 }));
      await waitForText(page, format(th.checkFinished, { done: 1, total: 1 }), 60000);
      await click(page, format(th.checkMeteredButton, { count: 26 }));
      await waitForText(page, format(th.checkFinished, { done: 26, total: 26 }), 60000);
      const flash = mock.calls.seventeen.flat().slice(before.flash);
      const post = mock.calls.thailandpost.flat().slice(before.post);
      assert(new Set(flash).size === 26, `flash numbers sent: ${new Set(flash).size}`);
      assert(new Set(post).size === 1, `thailand post numbers sent: ${new Set(post).size}`);
      assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
      await page.close();
    });
  } else {
    console.log("SKIP real bill (set TRACKBATCH_REAL_BILL to the PDF path)");
  }
} finally {
  await browser.close();
  plain.stop();
  live.stop();
  limited.stop();
  metered.stop();
  throttled.stop();
  await mock.close();
}

const failed = results.filter((result) => !result.ok);
console.log(`\n${results.length - failed.length}/${results.length} scenarios passed`);
process.exit(failed.length ? 1 : 0);
