const SRC = [
  "https://svitlo-proxy.svitlo-proxy.workers.dev",
  "https://dtek-api.svitlo-proxy.workers.dev/"
];

const ALLOW = [
  "https://powertime.pages.dev",
  "https://powertime-ua.github.io",
  "https://power-time-ua.netlify.app"
];

const SEC = {
  "X-Content-Type-Options": "nosniff",
  "X-Frame-Options": "DENY",
  "Referrer-Policy": "no-referrer",
  "Permissions-Policy": "camera=(), microphone=(), geolocation=(self), payment=(), usb=()",
  "Strict-Transport-Security": "max-age=31536000; includeSubDomains",
  "Cross-Origin-Opener-Policy": "same-origin",
  "Content-Security-Policy": "default-src 'none'; script-src 'self' 'unsafe-inline' https://static.cloudflareinsights.com; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src https://fonts.gstatic.com; img-src 'self' data:; connect-src 'self' https://cloudflareinsights.com; base-uri 'none'; form-action 'none'; frame-ancestors 'none'"
};

async function source() {
  let last = new Error("no data");
  for (const u of SRC) {
    try {
      const r = await fetch(u, { cf: { cacheTtl: 30, cacheEverything: true } });
      if (!r.ok) throw new Error("http " + r.status);
      let j = await r.json();
      if (j && typeof j.body === "string") j = JSON.parse(j.body);
      const ok = (j.regions || []).filter(x => x.schedule && Object.keys(x.schedule).length);
      if (!ok.length) throw new Error("empty");
      return ok;
    } catch (e) { last = e; }
  }
  throw last;
}

function pack(r) {
  const s = {};
  for (const q of Object.keys(r.schedule)) {
    s[q] = {};
    const days = r.schedule[q] || {};
    for (const d of Object.keys(days)) {
      const a = new Array(48).fill("0");
      const day = days[d] || {};
      for (const k of Object.keys(day)) {
        const m = /^(\d{1,2}):(\d{2})/.exec(k);
        if (!m) continue;
        const x = Math.floor((+m[1] * 60 + +m[2]) / 30);
        if (x >= 0 && x < 48) {
          const v = Number(day[k]) || 0;
          a[x] = v >= 0 && v <= 3 ? String(v) : "0";
        }
      }
      s[q][d] = a.join("");
    }
  }
  return { e: r.emergency ? 1 : 0, s };
}

export default {
  async fetch(req, env) {
    const u = new URL(req.url);
    if (u.pathname === "/api/d") {
      const o = req.headers.get("origin");
      if (o && !ALLOW.includes(o)) return new Response("{}", { status: 403 });
      const h = {
        "content-type": "application/json",
        "cache-control": "public, max-age=20",
        "vary": "Origin",
        "x-content-type-options": "nosniff"
      };
      if (o) h["access-control-allow-origin"] = o;
      if (req.method === "OPTIONS") {
        return new Response(null, { status: 204, headers: { ...h, "access-control-allow-methods": "GET", "access-control-allow-headers": "content-type" } });
      }
      const c = u.searchParams.get("r") || "";
      try {
        const regs = await source();
        if (!c) return new Response(JSON.stringify(regs.map(x => [x.cpu, x.name_ua])), { headers: h });
        const r = regs.find(x => x.cpu === c);
        if (!r) return new Response("{}", { status: 404, headers: h });
        return new Response(JSON.stringify(pack(r)), { headers: h });
      } catch (e) {
        return new Response("{}", { status: 502, headers: h });
      }
    }
    const res = await env.ASSETS.fetch(req);
    const h = new Headers(res.headers);
    for (const k of Object.keys(SEC)) if (!h.has(k)) h.set(k, SEC[k]);
    return new Response(res.body, { status: res.status, statusText: res.statusText, headers: h });
  }
};
