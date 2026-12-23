// SQL playground: runs the case-study queries in the browser with sql.js (SQLite on WebAssembly).
(async function () {
  const $ = (id) => document.getElementById(id);
  const state = { db: null, questions: [], current: null };

  function setStatus(text, error) { $("status").textContent = text; $("status").className = error ? "error" : ""; }

  function renderTable(res) {
    if (!res.length) return '<p style="padding:10px;margin:0">The query ran and returned no rows.</p>';
    const { columns, values } = res[res.length - 1];
    const esc = (v) => String(v).replace(/[&<>]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" })[c]);
    const head = "<tr>" + columns.map((c) => `<th>${esc(c)}</th>`).join("") + "</tr>";
    const body = values.map((row) => "<tr>" + row.map((v) =>
      v === null ? '<td class="null">NULL</td>'
      : typeof v === "number" ? `<td class="num">${Number.isInteger(v) ? v : (Math.round(v * 100) / 100).toLocaleString("en-US", { minimumFractionDigits: 2 })}</td>`
      : `<td>${esc(v)}</td>`).join("") + "</tr>").join("");
    return `<table><thead>${head}</thead><tbody>${body}</tbody></table>`;
  }

  function run() {
    const sql = $("sql").value;
    const t0 = performance.now();
    try {
      const res = state.db.exec(sql);
      const rows = res.length ? res[res.length - 1].values.length : 0;
      $("result").innerHTML = renderTable(res);
      setStatus(`${rows} row${rows === 1 ? "" : "s"} in ${(performance.now() - t0).toFixed(0)} ms`);
    } catch (e) {
      $("result").innerHTML = "";
      setStatus("SQL error: " + e.message, true);
    }
  }

  function select(i) {
    state.current = i;
    document.querySelectorAll("#questions button").forEach((b, j) => b.classList.toggle("active", j === i));
    const q = i === null ? null : state.questions[i];
    $("q-title").textContent = q ? `Q${q.n}. ${q.question}` : "Your own query";
    $("q-answer").innerHTML = q && q.answer ? `<strong>Answer:</strong> ${q.answer}` : "Tables: Invoice, InvoiceLine, Customer, Employee, Track, Album, Artist, Genre, MediaType, Playlist, PlaylistTrack.";
    $("q-tech").textContent = q && q.techniques ? "SQL: " + q.techniques : "";
    $("sql").value = q ? q.sql : "SELECT c.Country, COUNT(*) AS customers\nFROM Customer AS c\nGROUP BY c.Country\nORDER BY customers DESC;";
    $("reset").disabled = !q;
    run();
    history.replaceState(null, "", q ? `#q${q.n}` : "#free");
  }

  try {
    const [SQL, meta, dbBuf] = await Promise.all([
      initSqlJs({ locateFile: (f) => `https://cdn.jsdelivr.net/npm/sql.js@1.17.0/dist/${f}` }),
      fetch("queries.json").then((r) => r.json()),
      fetch("chinook.sqlite").then((r) => { if (!r.ok) throw new Error("database: HTTP " + r.status); return r.arrayBuffer(); }),
    ]);
    state.db = new SQL.Database(new Uint8Array(dbBuf));
    state.questions = meta.questions;
  } catch (e) {
    $("q-title").textContent = "The playground could not start";
    setStatus(String(e.message || e), true);
    return;
  }

  $("questions").innerHTML = state.questions.map((q) => `<li><button type="button">${q.short}</button></li>`).join("");
  document.querySelectorAll("#questions button").forEach((b, i) => b.addEventListener("click", () => select(i)));
  $("free").addEventListener("click", () => select(null));
  $("run").addEventListener("click", run);
  $("reset").addEventListener("click", () => select(state.current));
  $("sql").addEventListener("keydown", (e) => { if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) { e.preventDefault(); run(); } });
  $("run").disabled = false;

  const tables = state.db.exec("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name")[0].values.map((r) => r[0]);
  $("schema-body").innerHTML = tables.map((t) => {
    const cols = state.db.exec(`PRAGMA table_info("${t}")`)[0].values.map((r) => r[1]).join(", ");
    return `<p><b>${t}</b>: ${cols}</p>`;
  }).join("");

  const m = /^#q(\d+)$/.exec(location.hash);
  const start = m ? state.questions.findIndex((q) => q.n === Number(m[1])) : location.hash === "#free" ? null : 0;
  select(start === -1 ? 0 : start);
})();
