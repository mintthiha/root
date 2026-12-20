import { readFile } from "node:fs/promises";
import { DataTable, Given, When, Then } from "@cucumber/cucumber";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";

type ImportRow = Record<string, string | number>;

/** Adds the transactions through Bloom's API, because only an import can date them all at once. */
async function addTransactions(world: BloomWorld, accountName: string, rows: ImportRow[]) {
  const response = await world.page.request.post(`/api/bloom/accounts/${world.accountIds[accountName]}/import`, {
    data: { rows },
  });
  expect(response.ok()).toBe(true);
}

/** Returns the date some days ago as YYYY-MM-DD. */
function daysAgo(days: number) {
  return new Date(Date.now() - days * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
}

Given("the account of {string} has these transactions:", async function (
  this: BloomWorld,
  accountName: string,
  table: DataTable
) {
  await addTransactions(this, accountName, table.hashes());
});

Given("the account of {string} has {int} transactions", async function (
  this: BloomWorld,
  accountName: string,
  count: number
) {
  const rows = Array.from({ length: count }, (_, index) => ({
    date: daysAgo(index),
    type: "deposit",
    amount: 1,
    description: `Deposit ${index + 1}`,
  }));
  await addTransactions(this, accountName, rows);
});

/** The last charge is today's. The account is funded first, so that the charges are covered. */
Given("{string} has charged {string} every {int} days:", async function (
  this: BloomWorld,
  merchant: string,
  accountName: string,
  days: number,
  table: DataTable
) {
  const amounts = table.raw()[0];
  const charges = amounts.map((amount, index) => ({
    date: daysAgo(days * (amounts.length - 1 - index)),
    type: "withdrawal",
    amount,
    merchant,
  }));
  const funding = { date: daysAgo(days * amounts.length), type: "deposit", amount: 1000 };
  await addTransactions(this, accountName, [funding, ...charges]);
});

When("the user searches all transactions for {string}", async function (this: BloomWorld, text: string) {
  await this.page.getByRole("button", { name: "Search transactions" }).click();
  await this.page.getByRole("textbox", { name: "Search transactions" }).fill(text);
});

When("the user opens the search result {string}", async function (this: BloomWorld, text: string) {
  await this.page.locator("[data-result-index]").filter({ hasText: text }).click();
});

Then("the search results are:", async function (this: BloomWorld, table: DataTable) {
  const results = this.page.locator("[data-result-index]");
  await expect(results).toContainText(table.raw().map(([text]) => text));
});

Then("the search finds nothing for {string}", async function (this: BloomWorld, text: string) {
  await expect(this.page.getByText(`No transactions found for \u201c${text}\u201d`)).toBeVisible();
});

When("the user exports the listed transactions", async function (this: BloomWorld) {
  const [download] = await Promise.all([
    this.page.waitForEvent("download"),
    this.page.getByRole("button", { name: "Export CSV" }).click(),
  ]);
  this.downloadedFile = {
    name: download.suggestedFilename(),
    contents: await readFile(await download.path(), "utf8"),
  };
});

Then("the downloaded CSV is:", async function (this: BloomWorld, expected: string) {
  expect(this.downloadedFile?.contents.trim()).toBe(expected);
});

Then("the downloaded CSV has {int} transactions", async function (this: BloomWorld, count: number) {
  const [, ...rows] = (this.downloadedFile?.contents ?? "").trim().split("\n");
  expect(rows).toHaveLength(count);
});

Then("the subscription {string} shows {string}", async function (this: BloomWorld, merchant: string, text: string) {
  const card = this.page.locator("div").filter({ hasText: merchant }).filter({ hasText: text }).last();
  await expect(card).toBeVisible();
});
