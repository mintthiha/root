import { readFile } from "fs/promises";
import { When, Then } from "@cucumber/cucumber";
import { BloomWorld } from "../support/world";
import { expect } from "../support/expect";
import { AccountDataPanel } from "../pages/AccountDataPanel";
import { ImportPanel } from "../pages/ImportPanel";
import { LoginPage } from "../pages/LoginPage";

type ExportedData = {
  accounts: { ownerName: string; balance: number }[];
  transactions: { type: string; amount: number }[];
};

/** Returns the file this scenario downloaded, so a step used out of order fails clearly. */
function requireDownloadedFile(world: BloomWorld) {
  if (!world.downloadedFile) throw new Error("No downloaded file is available in the test world.");
  return world.downloadedFile;
}

When("the user downloads their data as {string}", async function (this: BloomWorld, buttonLabel: string) {
  const panel = new AccountDataPanel(this.page);
  await panel.expand();
  const download = await panel.download(buttonLabel);
  this.downloadedFile = {
    name: download.suggestedFilename(),
    contents: await readFile(await download.path(), "utf8"),
  };
});

When("the user chooses the downloaded file to import", async function (this: BloomWorld) {
  const panel = new ImportPanel(this.page);
  await panel.open();
  await panel.chooseFile(requireDownloadedFile(this).contents);
});

When("the user starts to delete their Bloom account but cancels", async function (this: BloomWorld) {
  const panel = new AccountDataPanel(this.page);
  await panel.expand();
  await panel.openDeleteDialog();
  await panel.deleteDialog.getByRole("button", { name: "Cancel" }).click();
  await expect(panel.deleteDialog).not.toBeVisible();
});

When("the user deletes their Bloom account", async function (this: BloomWorld) {
  const panel = new AccountDataPanel(this.page);
  await panel.expand();
  await panel.openDeleteDialog();
  await panel.deleteDialog.getByRole("button", { name: "Delete", exact: true }).click();
  await this.page.waitForURL(/\/login/);
});

When("the visitor tries to sign in with their old email and password", async function (this: BloomWorld) {
  if (!this.registeredUser) throw new Error("No registered user is available in the test world.");
  await new LoginPage(this.page).signIn(this.registeredUser.email, this.registeredUser.password);
});

/** "<date>" stands for any date, e.g. 2026-01-31. */
Then("the downloaded file is named like {string}", async function (this: BloomWorld, pattern: string) {
  const [prefix, suffix] = pattern.split("<date>");
  const { name } = requireDownloadedFile(this);
  expect(name.startsWith(prefix) && name.endsWith(suffix)).toBe(true);
  expect(name.slice(prefix.length, name.length - suffix.length)).toMatch(/^\d{4}-\d{2}-\d{2}$/);
});

Then(
  "the downloaded JSON has the account {string} with a balance of {int}",
  async function (this: BloomWorld, ownerName: string, balance: number) {
    const data: ExportedData = JSON.parse(requireDownloadedFile(this).contents);
    expect(data.accounts).toEqual([expect.objectContaining({ ownerName, balance })]);
  }
);

Then(
  "the downloaded JSON has a {string} of {int} and a {string} of {int}",
  async function (this: BloomWorld, firstType: string, firstAmount: number, secondType: string, secondAmount: number) {
    const data: ExportedData = JSON.parse(requireDownloadedFile(this).contents);
    expect(data.transactions.map(({ type, amount }) => ({ type, amount })).sort((a, b) => b.amount - a.amount)).toEqual([
      { type: firstType, amount: firstAmount },
      { type: secondType, amount: secondAmount },
    ]);
  }
);
