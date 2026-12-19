import { readFile } from "node:fs/promises";
import { When, Then } from "@cucumber/cucumber";
import { BloomWorld } from "../support/world";
import { expect } from "../support/expect";
import { ImportPanel } from "../pages/ImportPanel";
import { transactionRow } from "./transactionsSteps";

/** Builds a CSV of $1 deposits on consecutive days. */
function buildCsv(rowCount: number) {
  const rows = Array.from({ length: rowCount }, (_, i) => {
    const date = new Date(Date.UTC(2024, 0, 1 + i)).toISOString().slice(0, 10);
    return `${date},deposit,1.00,Generated ${i + 1}`;
  });
  return ["date,type,amount,description", ...rows].join("\n");
}

When("the user chooses this CSV file to import:", async function (this: BloomWorld, contents: string) {
  const panel = new ImportPanel(this.page);
  await panel.open();
  await panel.chooseFile(contents);
});

When("the user chooses a CSV file with {int} rows to import", async function (this: BloomWorld, rowCount: number) {
  const panel = new ImportPanel(this.page);
  await panel.open();
  await panel.chooseFile(buildCsv(rowCount));
});

/**
 * Holds back history requests limited to a date range, which is how the page loads "This month".
 * Importing switches to "All time", so a held request then belongs to the view the user has left.
 */
When("the current month's history is slow to load", async function (this: BloomWorld) {
  const isMonthHistory = (url: URL) =>
    /\/accounts\/[^/]+\/transactions$/.test(url.pathname) && url.searchParams.has("start");
  let release!: () => void;
  const released = new Promise<void>((resolve) => (release = resolve));
  let heldRequestCount = 0;

  await this.page.route(isMonthHistory, async (route) => {
    heldRequestCount += 1;
    await released;
    await route.continue();
  });

  this.releaseHeldHistoryRequest = async () => {
    expect(heldRequestCount).toBeGreaterThan(0);
    const reply = this.page.waitForResponse((response) => isMonthHistory(new URL(response.url())));
    release();
    await (await reply).finished();
    // Nothing on the page shows that a reply was ignored, so give it time to have been drawn.
    await this.page.waitForTimeout(1000);
  };
});

When("the slow history request finally finishes", async function (this: BloomWorld) {
  if (!this.releaseHeldHistoryRequest) throw new Error("No history request is being held back.");
  await this.releaseHeldHistoryRequest();
});

When("the user confirms the import", async function (this: BloomWorld) {
  await new ImportPanel(this.page).confirmImport();
});

/** Clicks import without expecting it to succeed, for files Bloom should refuse. */
When("the user attempts the import", async function (this: BloomWorld) {
  await new ImportPanel(this.page).importButton.click();
});

When("the user chooses to import the duplicate anyway", async function (this: BloomWorld) {
  await new ImportPanel(this.page).importDuplicateButton.click();
});

When("the user chooses to skip the duplicate after all", async function (this: BloomWorld) {
  await new ImportPanel(this.page).skipDuplicateButton.click();
});

When("the duplicate check is unavailable", async function (this: BloomWorld) {
  await this.page.route("**/api/bloom/accounts/*/import/duplicates", (route) => route.fulfill({ status: 500 }));
});

When("the user downloads the import template", async function (this: BloomWorld) {
  const panel = new ImportPanel(this.page);
  await panel.open();
  const [download] = await Promise.all([
    this.page.waitForEvent("download"),
    this.page.getByRole("link", { name: "Download template" }).click(),
  ]);
  this.downloadedFile = {
    name: download.suggestedFilename(),
    contents: await readFile(await download.path(), "utf8"),
  };
});

When(
  /^the user changes the (category|merchant) of import row (\d+) to "([^"]*)"$/,
  async function (this: BloomWorld, column: "category" | "merchant", rowNumber: string, value: string) {
    const input = await new ImportPanel(this.page).typeInCell(Number(rowNumber), column, value);
    await input.press("Enter");
  }
);

When(
  "the user starts to change the category of import row {int} to {string} but cancels",
  async function (this: BloomWorld, rowNumber: number, value: string) {
    const input = await new ImportPanel(this.page).typeInCell(rowNumber, "category", value);
    await input.press("Escape");
  }
);

When("the user goes to the next page of the import preview", async function (this: BloomWorld) {
  await this.page.getByRole("button", { name: "Next →" }).click();
});

When("the user turns on AI category suggestions", async function (this: BloomWorld) {
  const panel = new ImportPanel(this.page);
  await panel.open();
  await panel.aiSwitch.click();
  await expect(panel.aiSwitch).toBeChecked();
});

/** Replaces Bloom's stream of AI suggestions with a fixed reply. */
async function fakeAiReply(world: BloomWorld, body: string) {
  await world.page.route("**/api/bloom/auto-categorize/suggest-stream", (route) =>
    route.fulfill({ contentType: "text/event-stream", body })
  );
}

When(
  "the AI suggests the category {string} for {string}",
  async function (this: BloomWorld, category: string, merchant: string) {
    await fakeAiReply(this, `data: ${JSON.stringify({ merchant, category })}\n\nevent: done\ndata: {}\n\n`);
  }
);

When("the AI service is unavailable", async function (this: BloomWorld) {
  await fakeAiReply(this, 'event: error\ndata: {"message":"AI service unavailable"}\n\n');
});

When("the user undoes the import", async function (this: BloomWorld) {
  const panel = new ImportPanel(this.page);
  await panel.openUndoDialog();
  await panel.undoDialog.getByRole("button", { name: "Remove" }).click();
  await expect(panel.undoDialog).not.toBeVisible();
});

When("the user starts to undo the import but cancels", async function (this: BloomWorld) {
  const panel = new ImportPanel(this.page);
  await panel.openUndoDialog();
  await panel.undoDialog.getByRole("button", { name: "Cancel" }).click();
  await expect(panel.undoDialog).not.toBeVisible();
});

Then("the import preview shows {string}", async function (this: BloomWorld, text: string) {
  await expect(this.page.getByText(text, { exact: true })).toBeVisible();
});

Then("the import preview lists {int} rows", async function (this: BloomWorld, count: number) {
  await expect(new ImportPanel(this.page).previewRows).toHaveCount(count);
});

/** An empty merchant or category is shown as "—", and a category that the AI suggested starts with "✦". */
Then(
  "import row {int} has type {string}, merchant {string} and category {string}",
  async function (this: BloomWorld, rowNumber: number, type: string, merchant: string, category: string) {
    const panel = new ImportPanel(this.page);
    await expect(panel.previewCell(rowNumber, "type")).toHaveText(type);
    await expect(panel.previewCell(rowNumber, "merchant")).toHaveText(merchant);
    await expect(panel.previewCell(rowNumber, "category")).toHaveText(category);
  }
);

Then("the import button reads {string}", async function (this: BloomWorld, label: string) {
  await expect(new ImportPanel(this.page).importButton).toHaveText(label);
});

Then("there is nothing to import", async function (this: BloomWorld) {
  await expect(new ImportPanel(this.page).importButton).not.toBeVisible();
});

Then("the recent imports list shows {string}", async function (this: BloomWorld, text: string) {
  const panel = new ImportPanel(this.page);
  await panel.open();
  await expect(panel.recentImports).toContainText(text);
});

Then("the recent imports list is gone", async function (this: BloomWorld) {
  await expect(new ImportPanel(this.page).recentImports).not.toBeVisible();
});

/** The history names a transaction by its merchant, or by its description when it has no merchant. */
Then("the transaction {string} is listed", async function (this: BloomWorld, name: string) {
  await expect(transactionRow(this.page, name)).toBeVisible();
});

Then("the transaction {string} is no longer listed", async function (this: BloomWorld, name: string) {
  await expect(transactionRow(this.page, name)).toHaveCount(0);
});
