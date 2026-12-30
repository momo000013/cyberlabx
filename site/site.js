// Copy buttons on code blocks
document.querySelectorAll(".code .copy").forEach(b => {
  b.addEventListener("click", () => {
    const code = b.closest(".code").querySelector("pre").innerText;
    navigator.clipboard.writeText(code).then(() => {
      b.textContent = "copied";
      setTimeout(() => (b.textContent = "copy"), 1500);
    });
  });
});

// Home page search (search.json is built by build.py). The list answers again by itself when the index arrives.
const q = document.getElementById("q"), res = document.getElementById("res");
if (q && res) {
  let data = null, busy = false, open = false;
  const esc = s => s.replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
  const say = (t, d) => `<a>${t}<small>${d}</small></a>`;
  const show = () => {
    const words = q.value.toLowerCase().split(/\s+/).filter(Boolean);
    if (!words.length || !open) { res.style.display = "none"; return; }
    const hits = (data || []).filter(p => {
      const hay = (p.t + " " + p.d + " " + p.s).toLowerCase();
      return words.every(w => hay.includes(w));
    }).slice(0, 12);
    res.innerHTML = hits.length
      ? hits.map(p => `<a href="${p.u}"${p.u.startsWith("http") ? " target=_blank rel=noopener" : ""}>${esc(p.t)}<small>${esc(p.s)} · ${esc(p.d)}</small></a>`).join("")
      : data ? say("No result yet", "The site is growing, try another word.")
      : busy ? say("Loading…", "The results appear by themselves.")
      : say("The search could not be loaded", "Check your connection, then type again.");
    res.style.display = "block";
  };
  const load = () => {
    if (data || busy) return;
    busy = true;
    fetch("search.json").then(r => { if (!r.ok) throw new Error(r.status); return r.json(); }).then(j => { data = j; }).catch(() => {})
      .finally(() => { busy = false; show(); });
  };
  load();
  q.addEventListener("input", () => { open = true; load(); show(); });
  document.addEventListener("click", e => { if (!e.target.closest(".search")) { open = false; res.style.display = "none"; } });
}

// Toolbox filters. Each category shows its first LIMIT tools and a "Show all" button,
// unless a filter or a search is active: then every match is shown.
const tl = document.getElementById("tl");
if (tl) {
  const LIMIT = 6;
  const st = { team: "", cat: "" }, tq = document.getElementById("tq"), cnt = document.getElementById("tcount");
  const open = new Set();
  const all = tl.querySelectorAll(".tool").length;
  tl.querySelectorAll(".tgroup").forEach(g => {
    const b = document.createElement("button");
    b.type = "button"; b.className = "btn tmore";
    b.addEventListener("click", () => { open.has(g.dataset.cat) ? open.delete(g.dataset.cat) : open.add(g.dataset.cat); apply(); });
    g.appendChild(b);
  });
  const apply = () => {
    const w = (tq.value || "").toLowerCase();
    const filtering = !!(w || st.team || st.cat);
    let shown = 0;
    tl.querySelectorAll(".tgroup").forEach(g => {
      const hits = [...g.querySelectorAll(".tool")].filter(el =>
        (!st.team || el.dataset.team === st.team) && (!st.cat || el.dataset.cat === st.cat) && (!w || el.innerText.toLowerCase().includes(w)));
      const full = filtering || open.has(g.dataset.cat);
      g.querySelectorAll(".tool").forEach(el => el.style.display = "none");
      hits.forEach((el, i) => { if (full || i < LIMIT) el.style.display = ""; });
      g.style.display = hits.length ? "" : "none";
      const more = g.querySelector(".tmore");
      more.style.display = !filtering && hits.length > LIMIT ? "" : "none";
      more.textContent = open.has(g.dataset.cat) ? "Show less" : "Show all " + hits.length + " →";
      shown += hits.length;
    });
    cnt.textContent = shown === all ? all + " tools" : shown + " of " + all;
    document.querySelectorAll(".btn.f").forEach(b => b.classList.toggle("on", st[b.dataset.g] === b.dataset.v));
  };
  document.querySelectorAll(".btn.f").forEach(b => b.addEventListener("click", () => { st[b.dataset.g] = b.dataset.v; apply(); }));
  tq.addEventListener("input", apply);
  apply();
}

// Section pages: filter tiles, hide empty groups
const sq = document.getElementById("sq");
if (sq) {
  const total = document.querySelectorAll(".sgroup .tile").length, sc = document.getElementById("scount");
  const run = () => {
    const w = sq.value.toLowerCase().trim(); let n = 0;
    document.querySelectorAll(".sgroup").forEach(g => {
      let k = 0;
      g.querySelectorAll(".tile").forEach(t => { const ok = !w || t.innerText.toLowerCase().includes(w); t.style.display = ok ? "" : "none"; if (ok) k++; });
      g.style.display = k ? "" : "none"; n += k;
    });
    sc.textContent = n === total ? total + " items" : n + " of " + total;
  };
  sq.addEventListener("input", run); run();
}

// ---------- Subnet calculator ----------
(() => {
  const inp = document.getElementById("sn-in"), out = document.getElementById("sn-out");
  if (!inp) return;
  const toInt = s => s.split(".").reduce((a, o) => (a << 8) + (+o), 0) >>> 0;
  const toIp = n => [24, 16, 8, 0].map(s => (n >>> s) & 255).join(".");
  const validIp = s => /^(\d{1,3}\.){3}\d{1,3}$/.test(s) && s.split(".").every(o => +o <= 255);
  const calc = () => {
    const v = inp.value.trim().replace(/\s+/g, " ");
    let ip, pfx, m;
    if ((m = v.match(/^([\d.]+)\s*\/\s*(\d{1,2})$/))) { ip = m[1]; pfx = +m[2]; }
    else if ((m = v.match(/^([\d.]+) ([\d.]+)$/)) && validIp(m[2])) {
      ip = m[1]; const mk = toInt(m[2]); const bits = mk.toString(2).padStart(32, "0");
      if (!/^1*0*$/.test(bits)) { out.innerHTML = '<p class="bad">Invalid mask: ones must be contiguous.</p>'; return; }
      pfx = (bits.match(/1/g) || []).length;
    } else { out.innerHTML = '<p class="meta">Format: 10.10.1.77/27 or 10.10.1.77 255.255.255.224</p>'; return; }
    if (!validIp(ip) || pfx > 32) { out.innerHTML = '<p class="bad">Invalid address or prefix.</p>'; return; }
    const a = toInt(ip), mask = pfx === 0 ? 0 : (0xFFFFFFFF << (32 - pfx)) >>> 0;
    const net = (a & mask) >>> 0, bc = (net | (~mask >>> 0)) >>> 0, size = 2 ** (32 - pfx);
    let first, last, hosts;
    if (pfx === 32) { first = last = net; hosts = 1; }
    else if (pfx === 31) { first = net; last = bc; hosts = 2; }
    else { first = net + 1; last = bc - 1; hosts = size - 2; }
    const o1 = a >>> 24, o2 = (a >>> 16) & 255;
    const type = o1 === 10 || (o1 === 172 && o2 >= 16 && o2 <= 31) || (o1 === 192 && o2 === 168) ? "Private (RFC 1918)"
      : o1 === 127 ? "Loopback" : (o1 === 169 && o2 === 254) ? "Link-local (APIPA)" : (o1 === 100 && o2 >= 64 && o2 <= 127) ? "Shared / CGNAT (100.64/10)"
      : o1 >= 224 && o1 <= 239 ? "Multicast" : "Public";
    const rows = [["Network", `${toIp(net)}/${pfx}`], ["Mask", toIp(mask)], ["Wildcard", toIp(~mask >>> 0)], ["Broadcast", pfx >= 31 ? "none" : toIp(bc)],
      ["First host", toIp(first)], ["Last host", toIp(last)], ["Usable hosts", hosts.toLocaleString("en")], ["Total addresses", size.toLocaleString("en")], ["Address type", type]];
    out.innerHTML = '<div class="kv">' + rows.map(([k, v]) => `<div>${k}</div><div>${v}</div>`).join("") + "</div>";
  };
  inp.addEventListener("input", calc); calc();
})();

// ---------- Port lookup and Event ID decoder (data built from the site's tables) ----------
(() => {
  const esc = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
  const setup = (inId, outId, url, render) => {
    const inp = document.getElementById(inId), out = document.getElementById(outId);
    if (!inp) return;
    let data = [];
    fetch(url).then(r => r.json()).then(j => { data = j; show(); }).catch(() => (out.innerHTML = '<p class="bad">Data could not be loaded.</p>'));
    const show = () => {
      const q = inp.value.trim().toLowerCase();
      const hits = data.filter(r => !q || Object.values(r).join(" ").toLowerCase().includes(q)).slice(0, 40);
      out.innerHTML = hits.length ? hits.map(render).join("") : '<p class="meta">No match.</p>';
    };
    inp.addEventListener("input", show);
  };
  setup("pt-in", "pt-out", "../ports.json", r => `<div class="item"><b>${esc(r.Port)} ${esc(r.Proto)}</b> · ${esc(r.Service)}<p>${esc(r["Notes and risk if exposed"] || "")}</p></div>`);
  setup("ev-in", "ev-out", "../events.json", r => `<div class="item"><b>${esc(r.ID)}</b> ${r.Log ? "· " + esc(r.Log) : ""} · ${esc(r.Event)}<p>${esc(r["Watch for"] || "")}</p></div>`);
})();

// ---------- Email security checker (DNS over HTTPS, Cloudflare JSON API) ----------
(() => {
  const go = document.getElementById("mt-go");
  if (!go) return;
  const out = document.getElementById("mt-out"), dIn = document.getElementById("mt-domain"), sIn = document.getElementById("mt-sel");
  const esc = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
  const q = async (name, type) => {
    const r = await fetch(`https://cloudflare-dns.com/dns-query?name=${encodeURIComponent(name)}&type=${type}`, { headers: { accept: "application/dns-json" } });
    const j = await r.json();
    return (j.Answer || []).filter(a => a.type === { TXT: 16, MX: 15 }[type]).map(a => a.data.replace(/^"|"$/g, "").replace(/" "/g, ""));
  };
  const block = (title, cls, verdict, records) =>
    `<div class="res"><h4>${title} <span class="${cls}">${verdict}</span></h4>${records.map(r => `<pre>${esc(r)}</pre>`).join("")}</div>`;
  const run = async () => {
    const d = dIn.value.trim().toLowerCase().replace(/^https?:\/\//, "").replace(/\/.*$/, "");
    if (!/^[a-z0-9.-]+\.[a-z]{2,}$/.test(d)) { out.innerHTML = '<p class="bad">Enter a domain like example.com</p>'; return; }
    out.innerHTML = '<p class="meta">Checking…</p>';
    try {
      const [mx, txt, dmarc, sts] = await Promise.all([q(d, "MX"), q(d, "TXT"), q("_dmarc." + d, "TXT"), q("_mta-sts." + d, "TXT")]);
      let h = "";
      h += mx.length ? block("MX", "ok", "found", mx) : block("MX", "warn", "none: this domain does not receive mail", []);
      const spf = txt.filter(t => /^v=spf1/i.test(t));
      if (!spf.length) h += block("SPF", "bad", "missing", []);
      else if (spf.length > 1) h += block("SPF", "bad", "more than one SPF record = permanent error", spf);
      else {
        const s = spf[0], n = (s.match(/\b(include:|a\b|a:|mx\b|mx:|ptr|exists:|redirect=)/gi) || []).length;
        const end = (s.match(/[-~?+]all\b/) || ["(no all)"])[0];
        const cls = end === "-all" || end === "~all" ? (n > 10 ? "bad" : "ok") : "warn";
        h += block("SPF", cls, `ends with ${end}, ${n} top-level DNS lookup(s)${n > 10 ? " — over the limit of 10" : ""}`, spf);
      }
      const dm = dmarc.filter(t => /^v=DMARC1/i.test(t));
      if (!dm.length) h += block("DMARC", "bad", "missing", []);
      else {
        const p = ((dm[0].match(/\bp=(\w+)/i) || [])[1] || "?").toLowerCase(), rua = /\brua=/i.test(dm[0]);
        const cls = p === "reject" || p === "quarantine" ? "ok" : "warn";
        h += block("DMARC", cls, `policy p=${p}${rua ? ", reports enabled" : ", no rua reports"}`, dm);
      }
      const sel = sIn.value.trim();
      if (sel) {
        const dk = (await q(`${sel}._domainkey.${d}`, "TXT")).filter(t => /p=/.test(t));
        h += dk.length ? block(`DKIM (${esc(sel)})`, "ok", "key found", dk.map(k => k.length > 140 ? k.slice(0, 140) + "…" : k))
                       : block(`DKIM (${esc(sel)})`, "warn", "no key for this selector", []);
      } else h += block("DKIM", "meta", "enter a selector to check (common: selector1, selector2, google, s1, k1)", []);
      const st = sts.filter(t => /^v=STSv1/i.test(t));
      h += st.length ? block("MTA-STS", "ok", "record found", st) : block("MTA-STS", "meta", "not published (optional)", []);
      out.innerHTML = h;
    } catch (e) { out.innerHTML = '<p class="bad">DNS query failed. Check your connection and try again.</p>'; }
  };
  go.addEventListener("click", run);
  dIn.addEventListener("keydown", e => { if (e.key === "Enter") run(); });
})();

// ---------- Save the page as a PNG cheat sheet (html2canvas, bundled locally) ----------
(() => {
  const btn = document.querySelector("[data-png]");
  if (!btn) return;
  const root = (document.currentScript && document.currentScript.src.replace(/site\.js.*$/, "")) ||
               [...document.scripts].map(s => s.src).find(s => /site\.js/.test(s)).replace(/site\.js.*$/, "");
  const load = () => new Promise((ok, ko) => {
    if (window.html2canvas) return ok();
    const s = document.createElement("script"); s.src = root + "vendor/html2canvas.min.js"; s.onload = ok; s.onerror = ko;
    document.head.appendChild(s);
  });
  btn.addEventListener("click", async () => {
    const art = document.querySelector("article");
    btn.disabled = true; const label = btn.textContent; btn.textContent = "Rendering…";
    try {
      await load();
      art.classList.add("capture");
      const canvas = await html2canvas(art, { backgroundColor: "#0b1220", scale: 2, useCORS: true });
      art.classList.remove("capture");
      const a = document.createElement("a");
      a.download = "cyberlabx-" + location.pathname.split("/").pop().replace(/\.html$/, "") + ".png";
      a.href = canvas.toDataURL("image/png"); a.click();
    } catch (e) { alert("Image export failed. Use Print / save as PDF instead."); }
    art.classList.remove("capture"); btn.disabled = false; btn.textContent = label;
  });
})();

// Learning paths: one box per guide. Progress stays in this browser, nothing is sent.
(() => {
  const art = document.querySelector("article[data-path]");
  if (!art) return;
  const KEY = "clx-path";
  let done = {};
  try { done = JSON.parse(localStorage.getItem(KEY)) || {}; } catch { done = {}; }
  const groups = [];
  art.querySelectorAll("h2 + ul").forEach(ul => {
    const h = ul.previousElementSibling, links = [...ul.querySelectorAll("li > a")];
    if (ul.closest(".sources") || !links.length) return;
    const n = document.createElement("span");
    n.className = "meta"; h.append(" ", n);
    ul.style.listStyle = "none"; ul.style.paddingLeft = "0";
    const boxes = links.map(a => {
      const b = document.createElement("input"), id = a.getAttribute("href").replace("../", "");
      b.type = "checkbox"; b.dataset.id = id; b.checked = !!done[id];
      b.setAttribute("aria-label", "Done: " + a.textContent);
      b.style.cssText = "width:20px;height:20px;margin:4px 10px 4px 0;vertical-align:middle;accent-color:var(--accent)";
      a.before(b);
      b.addEventListener("change", () => {
        if (b.checked) done[id] = 1; else delete done[id];
        try { localStorage.setItem(KEY, JSON.stringify(done)); } catch { /* private window: this visit only */ }
        show();
      });
      return b;
    });
    groups.push([n, boxes]);
  });
  const show = () => groups.forEach(([n, bs]) => {
    bs.forEach(b => { b.checked = !!done[b.dataset.id]; });
    n.textContent = bs.filter(b => b.checked).length + " / " + bs.length;
  });
  const p = document.createElement("p"), r = document.createElement("button");
  p.className = "meta"; p.textContent = "Tick a guide when you have finished it. Your progress is kept only in this browser. ";
  r.type = "button"; r.className = "btn"; r.textContent = "Clear my progress";
  r.addEventListener("click", () => { done = {}; try { localStorage.removeItem(KEY); } catch { /* nothing stored */ } show(); });
  p.append(r); (art.querySelector(".tldr") || art.querySelector("h1")).after(p);
  show();
})();

document.querySelectorAll("[data-print]").forEach(b => b.addEventListener("click", () => window.print()));

// Quiz: click an answer, the explanation opens. Nothing is stored or sent.
document.querySelectorAll(".qz").forEach(q => {
  q.querySelectorAll("button").forEach(b => b.addEventListener("click", () => {
    q.querySelectorAll("button").forEach(x => { x.disabled = true; if (x.hasAttribute("data-ok")) x.textContent = "✓ " + x.textContent; });
    if (!b.hasAttribute("data-ok")) b.textContent = "✗ " + b.textContent;
    q.querySelector("details").open = true;
  }));
});
