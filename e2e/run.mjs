import { execFileSync, spawn } from "node:child_process";
import { existsSync } from "node:fs";
import { mkdir, readFile, readdir, rm, writeFile } from "node:fs/promises";
import net from "node:net";
import path from "node:path";
import { fileURLToPath } from "node:url";
import puppeteer from "puppeteer-core";
import { startMockProviders } from "./mock_providers.mjs";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "..");
const apiDir = path.resolve(process.env.TRACKBATCH_API_DIR || path.join(root, "../api-trackbatch"));
const webDir = path.join(root, "build/web");
const out = path.join(here, "output");
const fixtures = path.join(root, "test/fixtures");
const realBill = process.env.TRACKBATCH_REAL_BILL || "";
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
      ...env,
    },
  });
  let log = "";
  child.stdout.on("data", (chunk) => (log += chunk));
  child.stderr.on("data", (chunk) => (log += chunk));
  const base = `http://127.0.0.1:${port}`;
  for (let attempt = 0; attempt < 100; attempt++) {
    try {
      if ((await fetch(`${base}/healthz`)).ok) {
        break;
      }
    } catch {}
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  return { base, log: () => log, stop: () => child.kill() };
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
    [...document.querySelectorAll("flt-semantics, [role], input")]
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

async function findNode(page, text, { exact = false, selector = "flt-semantics, [role], input" } = {}) {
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

async function click(page, text, options) {
  const deadline = Date.now() + 20000;
  while (Date.now() < deadline) {
    const handle = await findNode(page, text, options);
    const element = handle.asElement();
    if (element) {
      await element.evaluate((node) => node.scrollIntoView({ block: "center" }));
      const box = await element.boundingBox();
      if (box && box.height > 0) {
        try {
          await element.click();
        } catch {
          await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
        }
        return;
      }
    }
    await scroll(page, 400);
  }
  const seen = await page.evaluate((wanted) => [...document.querySelectorAll("flt-semantics, [role], input")]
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
    const element = (await findNode(page, label, { selector: "input" })).asElement();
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
    const focused = await page.evaluate(() => document.activeElement?.tagName === "INPUT");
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
      (wanted) => [...document.querySelectorAll("input")].some((input) => input.value === wanted),
      value,
    );
    if (applied) {
      return;
    }
  }
  throw new Error(`could not type into "${label}"`);
}

async function openTrack(browser, base, { lang = "th", viewport = "desktop", path: route = "/track/" } = {}) {
  const page = await browser.newPage();
  await page.setViewport(viewports[viewport]);
  const host = new URL(base).hostname;
  await page.setCookie({ name: "tb_lang", value: lang, domain: host, path: "/" });
  const requests = [];
  const errors = [];
  page.on("request", (request) => requests.push({ url: request.url(), method: request.method(), body: request.postData() }));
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
        throw error;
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
    assert(!/doubleclick|googlesyndication|gpt\.js|\/static\/ads\.js/.test(request.url), `ad request on /track/: ${request.url}`);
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
execFileSync("go", ["build", "-o", path.join(out, process.platform === "win32" ? "server.exe" : "server"), "./cmd/server"], { cwd: apiDir, stdio: "inherit" });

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
    await page.screenshot({ path: path.join(out, "detail-desktop.png") });
    await click(page, th.openCarrierWebsite, { exact: true });
    const opened = await page.evaluate(() => window.__opened);
    assert(opened.at(-1) === "https://www.flashexpress.co.th/fle/tracking?se=TH10001SYN0001", `opened ${opened}`);
    assertPrivacy(requests, syntheticNumbers);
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
    await waitForText(page, th.errorCarrierNotDetected);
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
    await click(page, "TH10010SYN0010");
    await waitForText(page, th.detailTimeline);
    await waitForText(page, th.carrierFlash);
    await click(page, th.openCarrierWebsite, { exact: true });
    const opened = await page.evaluate(() => window.__opened);
    assert(opened.at(-1) === "https://www.flashexpress.co.th/fle/tracking?se=TH10010SYN0010", `opened ${opened}`);
    await page.screenshot({ path: path.join(out, "detected-desktop.png") });
    assertPrivacy(requests, syntheticNumbers);
    assert(!live.log().includes("TH10010SYN0010") && !live.log().includes("TH10011SYN0011"), "tracking numbers found in server log");
    assert(errors.length === 0, `console errors: ${errors.join(" | ")}`);
    await page.close();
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
    assertPrivacy(requests, ["EF000000014TH", "EF000000009TH", "TH10006SYN0006", "TH10005SYN0005"]);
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
      click(page, th.navGuide, { exact: true }),
    ]);
    assert(new URL(page.url()).pathname === "/guide", `menu went to ${page.url()}`);
    assert((await browser.pages()).length === tabs, "the guide should open in the same tab");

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
      await Promise.all([page.waitForNavigation(), page.select("[data-lang-select]", "en")]);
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

  await scenario("visitor counter: site pages and the app send empty heartbeats and the footer shows the counts", async () => {
    const counted = await startServer("visitors");
    try {
      const page = await browser.newPage();
      await page.setViewport(viewports.mobile);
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
      await page.close();
    } finally {
      counted.stop();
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
