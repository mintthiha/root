import { DataTable, Given, When, Then } from "@cucumber/cucumber";
import { Page } from "@playwright/test";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";
import { AccountsPage } from "../pages/AccountsPage";

/** Adds accounts through Bloom's API, oldest first. A credit card's balance is what is owed on it. */
Given("these accounts exist:", async function (this: BloomWorld, table: DataTable) {
  for (const { type, name, balance } of table.hashes()) {
    const response = await this.page.request.post("/api/bloom/accounts", {
      data: { ownerName: name, accountType: type },
    });
    expect(response.ok()).toBe(true);
    this.accountIds[name] = (await response.json()).id;
    const deposit = await this.page.request.post(`/api/bloom/accounts/${this.accountIds[name]}/deposit`, {
      data: { amount: Number(balance) },
    });
    expect(deposit.ok()).toBe(true);
  }
});

When("the user visits the accounts page", async function (this: BloomWorld) {
  await new AccountsPage(this.page).goto();
});

When("the user filters the accounts by {string}", async function (this: BloomWorld, type: string) {
  await new AccountsPage(this.page).option(type).click();
});

When("the user sorts the accounts by {string}", async function (this: BloomWorld, sort: string) {
  await new AccountsPage(this.page).option(sort).click();
});

When("the user searches the accounts for {string}", async function (this: BloomWorld, text: string) {
  await new AccountsPage(this.page).searchInput.fill(text);
});

When("the user hides the account {string}", async function (this: BloomWorld, name: string) {
  await new AccountsPage(this.page).row(name).getByRole("button", { name: "Hide account" }).click();
});

When("the user unhides the account {string}", async function (this: BloomWorld, name: string) {
  await new AccountsPage(this.page).row(name).getByRole("button", { name: "Unhide account" }).click();
});

When("the user shows the {int} hidden account(s)", async function (this: BloomWorld, count: number) {
  await new AccountsPage(this.page).option(`Show hidden (${count})`).click();
});

When("the user pins the account {string}", async function (this: BloomWorld, name: string) {
  await new AccountsPage(this.page).row(name).getByRole("button", { name: "Pin to dashboard" }).click();
});

When("the user drags the account {string} onto {string}", async function (
  this: BloomWorld,
  name: string,
  targetName: string
) {
  await new AccountsPage(this.page).drag(name, targetName);
});

When("the user opens {string} from the balance map", async function (this: BloomWorld, name: string) {
  await new AccountsPage(this.page).mapTile(name).click();
});

/** Takes the names in the order they are listed, separated by commas. */
Then("the listed accounts are {string}", async function (this: BloomWorld, names: string) {
  await expect(new AccountsPage(this.page).accountLinks).toContainText(names.split(", "));
});

Then("the total of the listed accounts is {string}", async function (this: BloomWorld, total: string) {
  await expect(new AccountsPage(this.page).total.getByText(total, { exact: true })).toBeVisible();
});

/** Takes the names in the order they are shown, separated by commas. */
Then("the dashboard balances are {string}", async function (this: BloomWorld, names: string) {
  await expect(this.page.locator("button.balance-row")).toContainText(names.split(", "));
});

Then("the balance map only shows {string}", async function (this: BloomWorld, text: string) {
  await expect(new AccountsPage(this.page).mapTiles).toContainText([text]);
});

Then("the balance map shows {string} about {int} times as large as {string}", async function (
  this: BloomWorld,
  name: string,
  times: number,
  smallerName: string
) {
  const accountsPage = new AccountsPage(this.page);
  await expect(accountsPage.mapTile(name)).toBeVisible();
  const ratio = (await accountsPage.mapTileArea(name)) / (await accountsPage.mapTileArea(smallerName));
  // The gaps between tiles take a little from each of them.
  expect(Math.abs(ratio - times)).toBeLessThan(0.5);
});

/** Picks a colour or icon, which Bloom saves at once. */
async function pickAppearance(page: Page, label: string) {
  const [response] = await Promise.all([
    page.waitForResponse((response) => response.url().endsWith("/appearance")),
    page.getByRole("radio", { name: label, exact: true }).click(),
  ]);
  expect(response.ok()).toBe(true);
}

When("the user picks the account colour {string}", async function (this: BloomWorld, colour: string) {
  await pickAppearance(this.page, colour);
});

When("the user picks the account icon {string}", async function (this: BloomWorld, icon: string) {
  await pickAppearance(this.page, `Icon ${icon}`);
});

Then("the account colour is {string}", async function (this: BloomWorld, colour: string) {
  await expect(this.page.getByRole("radio", { name: colour, exact: true })).toBeChecked();
});

Then("the account row for {string} has the icon {string}", async function (
  this: BloomWorld,
  name: string,
  icon: string
) {
  const accountsPage = new AccountsPage(this.page);
  await accountsPage.goto();
  await expect(accountsPage.row(name)).toContainText(icon);
});
