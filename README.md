# pulse-demo-tests

Automated test suite for [Bloom](https://github.com/mintthiha/bloom) — a fictional banking application.

Two suites:
- **`api-tests/`** — Java + Cucumber + REST Assured. Tests all API endpoints and business rules.
- **`ui-tests/`** — Playwright + TypeScript. End-to-end browser tests against the Bloom frontend.

Feature files are grouped in a folder for each area of Bloom, with the same folder names in both suites. They are in
`api-tests/src/test/resources/features/` and `ui-tests/features/`. Put a new file in the folder of its area, and split a
file by topic when it gets long, as `import/` does.

---

## Prerequisites

| Tool | Version |
|------|---------|
| Java | 17+ |
| Maven | 3.8+ |
| Node.js | 20+ |
| Bloom backend | Running on port 3001 |
| Bloom frontend | Running on port 3000 (UI tests only) |

---

## Running API Tests

The backend requires an `INTERNAL_API_SECRET` on every `/api/*` request. Point the tests at whatever
secret your local backend was started with (defaults to `local-dev-secret` on both sides if you don't
override either):

```bash
cd api-tests
mvn test -Dbloom.api.secret=<same value as your backend's INTERNAL_API_SECRET>
```

Run only smoke tests:
```bash
mvn test -Dcucumber.filter.tags="@Smoke"
```

Reports generated at `api-tests/target/cucumber-reports/report.html`.

---

## Running UI Tests

```bash
cd ui-tests
npm install
npx playwright install chromium
npm test
```

Run smoke tests only:
```bash
npm run test:smoke
```

---

## Automation coverage

Shows how much of Bloom the two suites automate, as percentages per area and a list of what is missing:

```bash
node coverage/report.mjs
```

This prints a summary and writes the full report to `coverage/report.html`. It needs Bloom checked out next to this
repository, or `BLOOM_DIR` set to its folder.

- **Features** come from `coverage/features.json`, which names the scenarios that test each Bloom feature. Update it when
  you add a scenario or Bloom gets a feature. `null` means that the suite does not apply, and `{}` means that tests are
  missing. The report lists scenarios that no feature names, and fails if a named scenario no longer exists.
- **Endpoints** are read from Bloom's routes and the API step definitions, so they need no upkeep.

A feature counts as automated once one scenario that is not `@Pending` tests it, not when every case is tested.

---

## CI

Trigger via **Actions → Tests regression run → Run workflow**.
Choose branch and suite: `api`, `ui`, or `all`.