// Turns the coverage numbers into one self-contained page.

const STYLES = `
  :root {
    color-scheme: light;
    --page: #f6f6f6; --surface: #ffffff; --border: #e2e2e2;
    --text: #191919; --text-muted: #666666;
    --fill: #257de0; --track: #cce3fd; --good: #008a17; --bad: #c02c2d;
  }
  @media (prefers-color-scheme: dark) {
    :root {
      color-scheme: dark;
      --page: #111111; --surface: #191919; --border: #333333;
      --text: #efefef; --text-muted: #9c9c9c;
      --fill: #338ced; --track: #17324f; --good: #0aac23; --bad: #eb6263;
    }
  }
  * { box-sizing: border-box; }
  body { margin: 0; background: var(--page); color: var(--text); font: 15px/1.5 system-ui, sans-serif; }
  main { max-width: 960px; margin: 0 auto; padding: 40px 20px 64px; }
  h1 { font-size: 22px; margin: 0; }
  h2 { font-size: 17px; margin: 40px 0 12px; }
  p { margin: 4px 0 0; }
  .muted { color: var(--text-muted); }
  .card { background: var(--surface); border: 1px solid var(--border); border-radius: 10px; }
  .totals { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 12px; margin-top: 24px; }
  .total { display: flex; flex-direction: column; padding: 16px 18px; }
  .total strong { display: block; font-size: 34px; line-height: 1.2; font-weight: 650; }
  .total:first-child strong { font-size: 52px; line-height: 1.05; }
  .total strong { margin-bottom: 10px; }
  .total .meter { margin: auto 0 8px; }
  .runs { margin-top: 14px; }
  .meter { height: 8px; border-radius: 4px; background: var(--track); overflow: hidden; }
  .meter span { display: block; height: 100%; border-radius: 0 4px 4px 0; background: var(--fill); }
  .legend { margin: -8px 0 12px; }
  .toolbar { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: baseline; gap: 8px; }
  details { border-top: 1px solid var(--border); }
  details:first-child { border-top: 0; }
  summary {
    display: grid; grid-template-columns: 14px minmax(0, 1.5fr) minmax(80px, 1fr) 44px 84px 84px;
    gap: 14px; align-items: center; padding: 12px 18px; cursor: pointer; list-style: none;
  }
  summary::-webkit-details-marker { display: none; }
  summary::before { content: "▸"; color: var(--text-muted); }
  details[open] > summary::before { content: "▾"; }
  summary:hover { background: color-mix(in srgb, var(--fill) 7%, transparent); }
  .number { text-align: right; font-variant-numeric: tabular-nums; }
  .scroll { overflow-x: auto; padding: 0 18px 14px 46px; }
  table { width: 100%; border-collapse: collapse; font-size: 14px; }
  th { text-align: left; font-weight: 500; color: var(--text-muted); }
  th, td { padding: 7px 12px 7px 0; border-top: 1px solid var(--border); vertical-align: top; }
  tr:first-child th { border-top: 0; }
  th:not(:first-child), td:not(:first-child) { width: 150px; }
  td small { display: block; color: var(--text-muted); }
  .covered { color: var(--good); cursor: help; }
  .missing { color: var(--bad); }
  .endpoints { columns: 320px; margin: 0; padding: 16px 18px 16px 36px; font: 13px/1.9 ui-monospace, monospace; }
  .problems { padding: 14px 18px 14px 36px; margin: 0; overflow-wrap: anywhere; }
  body.only-gaps .complete { display: none; }
  @media (max-width: 640px) {
    summary { grid-template-columns: 14px minmax(0, 1fr) 44px; }
    summary .meter { grid-column: 2 / -1; grid-row: 2; }
    summary .suite { display: none; }
    .scroll { padding-left: 18px; }
    th:not(:first-child), td:not(:first-child) { width: 105px; }
  }
`;

const SCRIPT = `
  const gapsOnly = document.getElementById("gaps-only");
  gapsOnly.addEventListener("change", () => {
    document.body.classList.toggle("only-gaps", gapsOnly.checked);
    document.querySelectorAll("details").forEach((area) => { area.open = gapsOnly.checked; });
  });
`;

function escapeHtml(text) {
  const entities = { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" };
  return String(text).replace(/[&<>"]/g, (character) => entities[character]);
}

function renderMeter(percent) {
  return `<div class="meter" aria-hidden="true"><span style="width:${percent}%"></span></div>`;
}

function renderTotal(label, { covered, total, percent }, unit) {
  return `<div class="card total"><span>${label}</span><strong>${percent}%</strong>
    ${renderMeter(percent)}<span class="muted">${covered} of ${total} ${unit}</span></div>`;
}

function renderSuiteCell(suite) {
  if (suite === null) return `<td class="muted">Not applicable</td>`;
  const count = suite.scenarios.length;
  if (count === 0) return `<td class="missing">✕ ${suite.pending.length > 0 ? "Pending" : "Missing"}</td>`;
  const label = `${count} ${count === 1 ? "scenario" : "scenarios"}`;
  const failures = suite.failed.length > 0 ? `<small class="missing">✕ ${suite.failed.length} failed last run</small>` : "";
  return `<td><span class="covered" title="${escapeHtml(suite.scenarios.join("\n"))}">✓ ${label}</span>${failures}</td>`;
}

function isComplete({ api, ui }) {
  return [api, ui].every((suite) => suite === null || suite.scenarios.length > 0);
}

function renderFeature(feature) {
  const note = feature.note ? `<small>${escapeHtml(feature.note)}</small>` : "";
  return `<tr class="${isComplete(feature) ? "complete" : "gap"}"><td>${escapeHtml(feature.name)}${note}</td>
    ${renderSuiteCell(feature.api)}${renderSuiteCell(feature.ui)}</tr>`;
}

function renderSuiteFigure(label, { covered, total }) {
  return `<span class="number suite muted">${label} ${total === 0 ? "–" : `${covered}/${total}`}</span>`;
}

function renderArea({ name, features, summary }) {
  return `<details class="${features.every(isComplete) ? "complete" : "gap"}">
    <summary><span>${escapeHtml(name)}</span>${renderMeter(summary.any.percent)}
      <span class="number">${summary.any.percent}%</span>
      ${renderSuiteFigure("API", summary.api)}${renderSuiteFigure("UI", summary.ui)}</summary>
    <div class="scroll"><table><tr><th>Feature</th><th>API tests</th><th>UI tests</th></tr>
      ${features.map(renderFeature).join("")}</table></div></details>`;
}

function renderLastRun(label, run) {
  if (!run) return `${label}: no finished run found`;
  const date = run.date.toLocaleString("en-CA", { dateStyle: "medium", timeStyle: "short" });
  return `${label}: ${run.passed} of ${run.total} passed on ${date}`;
}

function renderEndpoints(endpoints) {
  if (!endpoints || endpoints.missing.length === 0) return "";
  return `<h2>Endpoints no API test calls (${endpoints.missing.length})</h2>
    <div class="card"><ul class="endpoints">${endpoints.missing.map((item) => `<li>${escapeHtml(item)}</li>`).join("")}</ul></div>`;
}

function renderProblems(problems) {
  if (problems.length === 0) return "";
  return `<h2>Needs attention (${problems.length})</h2>
    <div class="card"><ul class="problems">${problems.map((item) => `<li>${escapeHtml(item)}</li>`).join("")}</ul></div>`;
}

export function renderHtml({ areas, summary, endpoints, lastRuns, warnings, errors }) {
  return `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Bloom automation coverage</title>
<style>${STYLES}</style>
</head>
<body>
<main>
  <h1>Bloom automation coverage</h1>
  <p class="muted">A feature counts as automated once one scenario tests it. That does not mean every case is tested.</p>
  <div class="totals">
    ${renderTotal("Features with any test", summary.any, "features")}
    ${renderTotal("Features with API tests", summary.api, "that have an API")}
    ${renderTotal("Features with UI tests", summary.ui, "that have a UI")}
    ${endpoints ? renderTotal("Endpoints called", endpoints, "endpoints") : ""}
  </div>
  <p class="muted runs">${renderLastRun("Last API run", lastRuns.api)}<br>${renderLastRun("Last UI run", lastRuns.ui)}</p>
  <div class="toolbar"><h2>Coverage by area</h2>
    <label><input type="checkbox" id="gaps-only"> Show only gaps</label></div>
  <p class="muted legend">Bars show features with any test, from either suite. Open an area to see its features.</p>
  <div class="card">${areas.map(renderArea).join("")}</div>
  ${renderEndpoints(endpoints)}
  ${renderProblems([...errors, ...warnings])}
</main>
<script>${SCRIPT}</script>
</body>
</html>
`;
}
