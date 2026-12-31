import crypto from "node:crypto";
import http from "node:http";

function readBody(request) {
  return new Promise((resolve, reject) => {
    let body = "";
    request.on("data", (chunk) => (body += chunk));
    request.on("end", () => resolve(body));
    request.on("error", reject);
  });
}

function parseJson(raw) {
  try {
    return raw ? JSON.parse(raw) : null;
  } catch {
    return null;
  }
}

function redirect(response, location) {
  response.writeHead(302, { Location: location });
  response.end();
}

function send(response, status, payload) {
  response.writeHead(status, { "Content-Type": "application/json" });
  response.end(JSON.stringify(payload));
}

export const stripeWebhookSecret = "whsec_e2e_mock";

const mockAdSense = `(function () {
  var queued = window.adsbygoogle || [];
  window.e2eNonPersonalized = queued.requestNonPersonalizedAds === 1;
  function fill() {
    Array.prototype.forEach.call(document.querySelectorAll("ins.adsbygoogle:not([data-adsbygoogle-status])"), function (ins) {
      ins.setAttribute("data-adsbygoogle-status", "done");
      var slot = ins.getAttribute("data-ad-slot");
      if (/^9+$/.test(slot)) {
        setTimeout(function () { ins.setAttribute("data-ad-status", "unfilled"); }, 50);
        return;
      }
      ins.textContent = "E2E Google ad " + slot;
      ins.style.background = "#fde68a";
      ins.setAttribute("data-ad-status", "filled");
    });
  }
  window.adsbygoogle = { push: fill, requestNonPersonalizedAds: queued.requestNonPersonalizedAds, loaded: true };
  fill();
})();
`;

const mockPicture = Buffer.from("iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAIAAADYYG7QAAAAeElEQVR42u3WwQ2AMAwEwRRAgfT/pImjAgQhZ2OZXaWAeUS2x7Fvpd4ABAgQIECAEkG67gOQ7koF6VlJIM0UDtJ8gAABAtQbVG5SV9xlFbd9xXuIExaQB+T90S3mUK3VobeFgLSWGSRHNpB8dQTJHaB/gRQToAXQCY0opvB8g2yWAAAAAElFTkSuQmCC", "base64");

export const googleName = "Somchai Tester";

export function startMockProviders({ port = 0, googleSubject = "e2e-member-1" } = {}) {
  const calls = { thailandpost: [], seventeen: [], seventeenRefs: [], googleTokens: 0, googlePictures: 0, googleScopes: [], stripeSessions: [], stripeWebhooks: [], adsense: [] };
  const googleCodes = new Map();
  const stripeSessions = new Map();
  const flashKey = 100235;
  const jtKey = 100271;
  const detect = (ref) => ref.carrier ?? (ref.number.startsWith("TH") ? flashKey : jtKey);
  const undetectable = (ref) => ref.carrier === undefined && ref.number.includes("0011");
  const rejectedOnce = new Set();
  const registered = new Set();
  const waiting = new Map();

  const flashEvent = (number, delivered) => ({
    time_iso: delivered ? "2026-01-02T10:15:00+07:00" : "2026-01-01T18:30:00+07:00",
    description: delivered ? "พัสดุถูกเซ็นรับแล้ว" : "พัสดุออกจากศูนย์คัดแยก",
    location: delivered ? "ตราด" : "บางนา",
    stage: delivered ? "Delivered" : "InTransit",
    sub_status: "",
  });

  const server = http.createServer(async (request, response) => {
    const url = new URL(request.url, "http://localhost");
    const raw = await readBody(request).catch(() => "");
    const body = parseJson(raw);
    const self = `http://127.0.0.1:${server.address().port}`;

    if (url.pathname === "/adsbygoogle.js") {
      calls.adsense.push({ url: request.url, referer: request.headers.referer ?? "" });
      response.writeHead(200, { "Content-Type": "text/javascript", "Access-Control-Allow-Origin": "*", "Cache-Control": "no-store" });
      return response.end(mockAdSense);
    }
    if (url.pathname === "/google/auth") {
      const q = url.searchParams;
      calls.googleScopes.push(q.get("scope"));
      const code = crypto.randomBytes(12).toString("hex");
      googleCodes.set(code, { nonce: q.get("nonce"), challenge: q.get("code_challenge"), clientId: q.get("client_id"), redirect: q.get("redirect_uri") });
      const target = new URL(q.get("redirect_uri"));
      target.searchParams.set("code", code);
      target.searchParams.set("state", q.get("state"));
      return redirect(response, target.toString());
    }
    if (url.pathname === "/google/picture") {
      calls.googlePictures++;
      response.writeHead(200, { "Content-Type": "image/png" });
      return response.end(mockPicture);
    }
    if (url.pathname === "/google/token" && request.method === "POST") {
      const form = new URLSearchParams(raw);
      const entry = googleCodes.get(form.get("code"));
      googleCodes.delete(form.get("code"));
      const challenge = crypto.createHash("sha256").update(form.get("code_verifier") ?? "").digest("base64url");
      if (!entry || challenge !== entry.challenge || form.get("redirect_uri") !== entry.redirect || form.get("client_id") !== entry.clientId) {
        return send(response, 400, { error: "invalid_grant" });
      }
      calls.googleTokens++;
      const part = (value) => Buffer.from(JSON.stringify(value)).toString("base64url");
      const claims = { iss: "https://accounts.google.com", aud: entry.clientId, sub: googleSubject, exp: Math.floor(Date.now() / 1000) + 3600, nonce: entry.nonce, name: googleName, picture: `${self}/google/picture` };
      return send(response, 200, { id_token: `${part({ alg: "RS256" })}.${part(claims)}.mock-signature`, token_type: "Bearer" });
    }
    if (url.pathname === "/stripe/v1/checkout/sessions" && request.method === "POST") {
      if (request.headers.authorization !== "Bearer sk_test_e2e") {
        return send(response, 401, { error: { message: "bad key" } });
      }
      const form = new URLSearchParams(raw);
      if (form.has("payment_method_types[0]")) {
        return send(response, 400, { error: { type: "invalid_request_error", param: "payment_method_types", message: "The `payment_method_types` parameter is no longer supported when creating a Checkout Session." } });
      }
      const id = `cs_e2e_${crypto.randomBytes(6).toString("hex")}`;
      const session = {
        ref: form.get("client_reference_id"),
        amount: Number(form.get("line_items[0][price_data][unit_amount]")),
        currency: form.get("line_items[0][price_data][currency]"),
        method: form.get("allowed_payment_method_types[0]"),
        version: request.headers["stripe-version"],
        success: form.get("success_url"),
      };
      stripeSessions.set(id, session);
      calls.stripeSessions.push(session);
      return send(response, 200, { id, url: `${self}/stripe/pay/${id}` });
    }
    if (url.pathname.startsWith("/stripe/pay/")) {
      const id = url.pathname.split("/").pop();
      const session = stripeSessions.get(id);
      if (!session) {
        return send(response, 404, { message: "unknown session" });
      }
      const payload = JSON.stringify({
        type: "checkout.session.completed",
        data: { object: { id, client_reference_id: session.ref, payment_status: "paid", amount_total: session.amount, currency: session.currency } },
      });
      const t = Math.floor(Date.now() / 1000);
      const signature = crypto.createHmac("sha256", stripeWebhookSecret).update(`${t}.${payload}`).digest("hex");
      const delivered = await fetch(`${new URL(session.success).origin}/webhooks/stripe`, {
        method: "POST",
        headers: { "Content-Type": "application/json", "Stripe-Signature": `t=${t},v1=${signature}` },
        body: payload,
      });
      calls.stripeWebhooks.push(delivered.status);
      return redirect(response, session.success);
    }

    if (url.pathname === "/post/api/v1/authenticate/token") {
      return send(response, 200, { expire: "2099-12-31 00:00:00+07:00", token: "mock-access-token" });
    }
    if (url.pathname === "/post/api/v1/track") {
      const barcodes = body?.barcode ?? [];
      calls.thailandpost.push(barcodes);
      const items = {};
      for (const barcode of barcodes) {
        if (barcode.endsWith("2TH")) {
          items[barcode] = [];
          continue;
        }
        items[barcode] = [
          { barcode, status: "103", status_description: "รับฝาก", status_date: "01/01/2569 09:00:00+07:00", statusDetail: "รับฝากผ่านตัวแทน", location: "ตราด", postcode: "23000" },
          { barcode, status: "501", status_description: "นำจ่ายสำเร็จ", status_date: "02/01/2569 11:20:00+07:00", statusDetail: "ผู้รับได้รับเรียบร้อย", location: "บางพลี", postcode: "10540" },
        ];
      }
      return send(response, 200, { response: { items }, message: "successful", status: true });
    }
    if (url.pathname === "/track/v2.4/getquota") {
      return send(response, 200, { code: 0, data: { quota_total: 200, quota_used: registered.size, quota_remain: 200 - registered.size, today_used: registered.size } });
    }
    if (url.pathname === "/track/v2.4/register") {
      const refs = body ?? [];
      for (const ref of refs) {
        if (!undetectable(ref)) {
          registered.add(ref.number);
        }
      }
      return send(response, 200, {
        code: 0,
        data: {
          accepted: refs.filter((ref) => !undetectable(ref)).map((ref) => ({ number: ref.number, carrier: detect(ref) })),
          rejected: refs.filter(undetectable).map((ref) => ({ number: ref.number, error: { code: -18019903, message: "mock carrier not detected" } })),
        },
      });
    }
    if (url.pathname === "/track/v2.4/gettrackinfo") {
      const refs = body ?? [];
      const answered = refs.filter((ref) => registered.has(ref.number));
      if (answered.length > 0) {
        calls.seventeen.push(answered.map((ref) => ref.number));
      }
      calls.seventeenRefs.push(...refs);
      const accepted = [];
      const rejected = [];
      for (const ref of refs) {
        if (!registered.has(ref.number)) {
          rejected.push({ number: ref.number, error: { code: -18019902, message: "mock not registered" } });
          continue;
        }
        if (ref.number.includes("0004") && !rejectedOnce.has(ref.number)) {
          rejectedOnce.add(ref.number);
          rejected.push({ number: ref.number, error: { code: -18019999, message: "mock rejection" } });
          continue;
        }
        if (waiting.has(ref.number)) {
          accepted.push({
            number: ref.number,
            carrier: detect(ref),
            track_info: {
              latest_status: { status: "NotFound", sub_status: "NotFound_Other" },
              tracking: { providers: [{ latest_sync_status: waiting.get(ref.number), events: [] }] },
            },
          });
          continue;
        }
        const delivered = !ref.number.includes("0002");
        accepted.push({
          number: ref.number,
          carrier: detect(ref),
          track_info: {
            latest_status: { status: delivered ? "Delivered" : "InTransit", sub_status: "" },
            latest_event: flashEvent(ref.number, delivered),
            tracking: {
              providers: [
                {
                  latest_sync_status: "Success",
                  events: delivered ? [flashEvent(ref.number, true), flashEvent(ref.number, false)] : [flashEvent(ref.number, false)],
                },
              ],
            },
          },
        });
      }
      return send(response, 200, { code: 0, data: { accepted, rejected } });
    }
    send(response, 404, { message: "not found" });
  });

  return new Promise((resolve) => {
    server.listen(port, "127.0.0.1", () => {
      resolve({ port: server.address().port, calls, registered, rejectedOnce, waiting, close: () => new Promise((done) => server.close(done)) });
    });
  });
}
