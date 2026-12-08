import http from "node:http";

function readJson(request) {
  return new Promise((resolve, reject) => {
    let body = "";
    request.on("data", (chunk) => (body += chunk));
    request.on("end", () => {
      try {
        resolve(body ? JSON.parse(body) : null);
      } catch (error) {
        reject(error);
      }
    });
  });
}

function send(response, status, payload) {
  response.writeHead(status, { "Content-Type": "application/json" });
  response.end(JSON.stringify(payload));
}

export function startMockProviders({ port = 0 } = {}) {
  const calls = { thailandpost: [], seventeen: [], seventeenRefs: [] };
  const flashKey = 100235;
  const jtKey = 100271;
  const detect = (ref) => ref.carrier ?? (ref.number.startsWith("TH") ? flashKey : jtKey);
  const undetectable = (ref) => ref.carrier === undefined && ref.number.includes("0011");
  const rejectedOnce = new Set();
  const registered = new Set();

  const flashEvent = (number, delivered) => ({
    time_iso: delivered ? "2026-01-02T10:15:00+07:00" : "2026-01-01T18:30:00+07:00",
    description: delivered ? "พัสดุถูกเซ็นรับแล้ว" : "พัสดุออกจากศูนย์คัดแยก",
    location: delivered ? "ตราด" : "บางนา",
    stage: delivered ? "Delivered" : "InTransit",
    sub_status: "",
  });

  const server = http.createServer(async (request, response) => {
    const url = new URL(request.url, "http://localhost");
    const body = await readJson(request).catch(() => null);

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
      resolve({ port: server.address().port, calls, close: () => new Promise((done) => server.close(done)) });
    });
  });
}
