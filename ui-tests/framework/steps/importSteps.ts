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
