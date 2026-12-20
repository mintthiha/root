import { DataTable, Given, When, Then } from "@cucumber/cucumber";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";
import { AccountPage } from "../pages/AccountPage";
import { ProfilePage } from "../pages/ProfilePage";

/** Sets the date in the browser only. Bloom's server keeps the real one. */
Given("the date is {string}", async function (this: BloomWorld, date: string) {
  await this.page.clock.setFixedTime(new Date(`${date}T12:00:00`));
});

/** Takes the labels of the fields on the profile page. */
Given("the user's profile has these contribution details:", async function (this: BloomWorld, table: DataTable) {
  const profilePage = new ProfilePage(this.page);
  await profilePage.goto();
  for (const [label, value] of table.raw()) {
    await this.page.getByLabel(label).fill(value);
  }
  await profilePage.saveButton.click();
  await expect(profilePage.successMessage).toBeVisible();
});

Given("{string} contributed {int} last year", async function (this: BloomWorld, accountName: string, amount: number) {
  const date = `${new Date().getFullYear() - 1}-06-15`;
  const response = await this.page.request.post(`/api/bloom/accounts/${this.accountIds[accountName]}/import`, {
    data: { rows: [{ date, type: "deposit", amount }] },
  });
  expect(response.ok()).toBe(true);
});

When("the user types a deposit of {int}", async function (this: BloomWorld, amount: number) {
  const accountPage = new AccountPage(this.page);
  await accountPage.selectOperation("deposit");
  await accountPage.amountInput.fill(String(amount));
});

Then("the contribution room shows {string}", async function (this: BloomWorld, text: string) {
  await expect(this.page.getByText("Contribution Room", { exact: true })).toBeVisible();
  await expect(this.page.getByText(text)).toBeVisible();
});

Then("the contribution warning says {string}", async function (this: BloomWorld, warning: string) {
  await expect(this.page.getByText(warning, { exact: true })).toBeVisible();
});

Then("there is no contribution warning", async function (this: BloomWorld) {
  await expect(this.page.getByText(/^This contribution (may|would)/)).toHaveCount(0);
});

Then("the toast starts with {string}", async function (this: BloomWorld, message: string) {
  await expect(this.page.getByText(message)).toBeVisible();
});
