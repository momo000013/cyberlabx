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

// Home page search (search.json is built by build.py)
const q = document.getElementById("q"), res = document.getElementById("res");
if (q && res) {
  let data = [];
  fetch("search.json").then(r => r.json()).then(j => (data = j)).catch(() => {});
  const esc = s => s.replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
  q.addEventListener("input", () => {
    const words = q.value.toLowerCase().split(/\s+/).filter(Boolean);
    if (!words.length) { res.style.display = "none"; return; }
    const hits = data.filter(p => {
      const hay = (p.t + " " + p.d + " " + p.s).toLowerCase();
      return words.every(w => hay.includes(w));
    }).slice(0, 12);
    res.innerHTML = hits.length
      ? hits.map(p => `<a href="${p.u}"${p.u.startsWith("http") ? " target=_blank rel=noopener" : ""}>${esc(p.t)}<small>${esc(p.s)} · ${esc(p.d)}</small></a>`).join("")
      : '<a>No result yet<small>The site is growing, try another word.</small></a>';
    res.style.display = "block";
  });
  document.addEventListener("click", e => { if (!e.target.closest(".search")) res.style.display = "none"; });
}

// Toolbox filters
const tl = document.getElementById("tl");
if (tl) {
  const st = { team: "", cat: "" }, tq = document.getElementById("tq");
  const apply = () => {
    const w = (tq.value || "").toLowerCase();
    tl.querySelectorAll(".tool").forEach(el => {
      const ok = (!st.team || el.dataset.team === st.team) && (!st.cat || el.dataset.cat === st.cat) && (!w || el.innerText.toLowerCase().includes(w));
      el.style.display = ok ? "" : "none";
    });
    document.querySelectorAll(".btn.f").forEach(b => b.classList.toggle("on", st[b.dataset.g] === b.dataset.v));
  };
  document.querySelectorAll(".btn.f").forEach(b => b.addEventListener("click", () => { st[b.dataset.g] = b.dataset.v; apply(); }));
  tq.addEventListener("input", apply);
  apply();
}
