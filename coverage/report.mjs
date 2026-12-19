// Shows how much of Bloom the API and UI suites automate.
// Run with: node coverage/report.mjs
// Prints a summary and writes coverage/report.html. Exits with 1 if features.json names a missing scenario.

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { findBloomEndpoints, findCalledEndpoints } from "./endpoints.mjs";
import { renderHtml } from "./html.mjs";

const COVERAGE_DIR = path.dirname(fileURLToPath(import.meta.url));
const ROOT_DIR = path.dirname(COVERAGE_DIR);
const BLOOM_DIR = path.resolve(process.env.BLOOM_DIR ?? path.join(ROOT_DIR, "../bloom"));
const STEPS_DIR = path.join(ROOT_DIR, "api-tests/src/test/java");
const OUTPUT_FILE = path.join(COVERAGE_DIR, "report.html");

const SUITES = {
  api: {
    features: path.join(ROOT_DIR, "api-tests/src/test/resources/features"),
    results: path.join(ROOT_DIR, "api-tests/target/cucumber-reports/report.json"),
  },
  ui: {
    features: path.join(ROOT_DIR, "ui-tests/features"),
    results: path.join(ROOT_DIR, "ui-tests/cucumber-report/report.json"),
  },
};

/** Reads every scenario of a suite. Both suites skip @Pending scenarios, so those do not count as automated. */
function readScenarios(directory) {
  const scenarios = [];
  const files = fs.readdirSync(directory, { recursive: true }).filter((name) => name.endsWith(".feature"));
  for (const file of files.map((name) => name.replaceAll("\\", "/"))) {
    let featureTags = [];
    let tags = [];
    for (const line of fs.readFileSync(path.join(directory, file), "utf8").split(/\r?\n/)) {
      const text = line.trim();
      const scenario = /^(?:Scenario|Scenario Outline|Scenario Template|Example):\s*(.+)$/.exec(text);
      if (text.startsWith("@")) {
        tags.push(...text.split(/\s+/));
      } else if (text.startsWith("Feature:")) {
        featureTags = tags;
        tags = [];
      } else if (scenario) {
        scenarios.push({ file, name: scenario[1], isPending: [...featureTags, ...tags].includes("@Pending") });
        tags = [];
      } else if (text && !text.startsWith("#")) {
        tags = [];
      }
    }
  }
  return scenarios;
}

/** Reads the suite's last Cucumber report. Returns null if there is none, or if the run never finished. */
function readLastRun(file) {
  if (!fs.existsSync(file) || fs.statSync(file).size === 0) return null;
  const run = { date: fs.statSync(file).mtime, passed: 0, total: 0, failedKeys: new Set() };
  for (const feature of JSON.parse(fs.readFileSync(file, "utf8"))) {
    for (const element of feature.elements.filter(({ type }) => type === "scenario")) {
      const steps = [...(element.before ?? []), ...element.steps, ...(element.after ?? [])];
      const hasPassed = steps.every((step) => step.result.status === "passed");
      run.total += 1;
      if (hasPassed) run.passed += 1;
      else run.failedKeys.add(scenarioKey(feature.uri.replaceAll("\\", "/").split("features/").pop(), element.name));
    }
  }
  return run;
}

function scenarioKey(file, name) {
  return `${file} > ${name}`;
}

/** Floors, so that 100% always means everything. */
function ratio(covered, total) {
  return { covered, total, percent: total === 0 ? 0 : Math.floor((covered / total) * 100) };
}

/** Counts features in one suite ("api" or "ui"), leaving out those the suite does not apply to. */
function suiteRatio(features, suite) {
  const applicable = features.filter((feature) => feature[suite] !== null);
  return ratio(applicable.filter((feature) => feature[suite].scenarios.length > 0).length, applicable.length);
}

function summarize(features) {
  return {
    any: ratio(features.filter((feature) => feature.isAutomated).length, features.length),
    api: suiteRatio(features, "api"),
    ui: suiteRatio(features, "ui"),
  };
}

const catalog = JSON.parse(fs.readFileSync(path.join(COVERAGE_DIR, "features.json"), "utf8"));
const errors = [];
const warnings = [];
const suites = {};
for (const [suite, { features, results }] of Object.entries(SUITES)) {
  const scenarios = new Map(readScenarios(features).map((item) => [scenarioKey(item.file, item.name), item]));
  suites[suite] = { scenarios, linkedKeys: new Set(), lastRun: readLastRun(results) };
}

/** Looks up the scenarios a feature names for one suite. A null entry means the suite does not apply. */
function resolveLinks(featureName, suite, links) {
  if (links === null) return null;
  const { scenarios, linkedKeys, lastRun } = suites[suite];
  const keys = Object.entries(links).flatMap(([file, names]) => names.map((name) => scenarioKey(file, name)));
  const found = keys.filter((key) => scenarios.has(key));
  for (const key of keys) {
    linkedKeys.add(key);
    if (!scenarios.has(key)) errors.push(`"${featureName}" names a missing ${suite} scenario: ${key}`);
  }
  return {
    scenarios: found.filter((key) => !scenarios.get(key).isPending),
    pending: found.filter((key) => scenarios.get(key).isPending),
    failed: found.filter((key) => lastRun?.failedKeys.has(key)),
  };
}

const areas = catalog.areas.map(({ name, features }) => {
  const resolved = features.map((feature) => {
    const api = resolveLinks(feature.name, "api", feature.api);
    const ui = resolveLinks(feature.name, "ui", feature.ui);
    const isAutomated = [api, ui].some((suite) => suite?.scenarios.length > 0);
    return { name: feature.name, note: feature.note, api, ui, isAutomated };
  });
  return { name, features: resolved, summary: summarize(resolved) };
});

for (const [suite, { scenarios, linkedKeys }] of Object.entries(suites)) {
  for (const key of scenarios.keys()) {
    if (!linkedKeys.has(key)) warnings.push(`No feature names this ${suite} scenario: ${key}`);
  }
}

let endpoints = null;
if (fs.existsSync(path.join(BLOOM_DIR, "backend/src/app.ts"))) {
  const all = findBloomEndpoints(BLOOM_DIR);
  const { called, unresolved } = findCalledEndpoints(STEPS_DIR, all);
  endpoints = { called, missing: all.filter((endpoint) => !called.includes(endpoint)), ...ratio(called.length, all.length) };
  warnings.push(...unresolved.map((call) => `Could not match this API call to a Bloom endpoint: ${call}`));
} else {
  warnings.push(`Bloom was not found in ${BLOOM_DIR}, so endpoints are left out. Set BLOOM_DIR to its folder.`);
}

const report = {
  areas,
  endpoints,
  warnings,
  errors,
  summary: summarize(areas.flatMap((area) => area.features)),
  lastRuns: { api: suites.api.lastRun, ui: suites.ui.lastRun },
};
fs.writeFileSync(OUTPUT_FILE, renderHtml(report));

const describe = ({ covered, total, percent }) => `${String(percent).padStart(3)}%  (${covered}/${total})`;
const bar = (percent) => "█".repeat(Math.floor(percent / 5)).padEnd(20, "░");
const nameWidth = Math.max(...areas.map((area) => area.name.length)) + 2;
console.log("\nBloom automation coverage\n");
console.log(`  Features with any test  ${describe(report.summary.any)}`);
console.log(`  Features with API tests ${describe(report.summary.api)}`);
console.log(`  Features with UI tests  ${describe(report.summary.ui)}`);
if (endpoints) console.log(`  Endpoints called        ${describe(endpoints)}`);
console.log();
for (const { name, summary } of areas) {
  console.log(`  ${name.padEnd(nameWidth)}${bar(summary.any.percent)} ${describe(summary.any)}`);
}
console.log(`\nFull report: ${OUTPUT_FILE}`);
for (const warning of warnings) console.warn(`Warning: ${warning}`);
for (const error of errors) console.error(`Error: ${error}`);
if (errors.length > 0) process.exitCode = 1;
