import { DataTable, Given, When, Then } from "@cucumber/cucumber";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";
import { CreditCardPanels } from "../pages/CreditCardPanels";

/** Adds charges made today through Bloom's API. A card's charges are deposits, because they raise what is owed. */
Given("the card of {string} has these charges:", async function (
  this: BloomWorld,
  accountName: string,
  table: DataTable
) {
  for (const { amount, category } of table.hashes()) {
    const response = await this.page.request.post(`/api/bloom/accounts/${this.accountIds[accountName]}/deposit`, {
      data: { amount: Number(amount), category: category || undefined },
    });
    expect(response.ok()).toBe(true);
  }
});

Given("{int} has been paid to the card of {string}", async function (
  this: BloomWorld,
  amount: number,
  accountName: string
) {
  const response = await this.page.request.post(`/api/bloom/accounts/${this.accountIds[accountName]}/withdraw`, {
    data: { amount },
  });
  expect(response.ok()).toBe(true);
});

When("the user plans to pay {int} a month at {int}% interest", async function (
  this: BloomWorld,
  payment: number,
  interestRate: number
) {
  const panels = new CreditCardPanels(this.page);
  await panels.interestRateInput.fill(String(interestRate));
  await panels.monthlyPaymentInput.fill(String(payment));
});

When("the user opens the rewards estimator", async function (this: BloomWorld) {
  const panels = new CreditCardPanels(this.page);
  await panels.rewardsTab.click();
  await expect(panels.programSelect).toBeVisible();
});

When("the user chooses the card program {string}", async function (this: BloomWorld, name: string) {
  await new CreditCardPanels(this.page).programSelect.selectOption({ label: name });
});

When("the user adds the card program {string} with {int} point per dollar and {int} for {string}", async function (
  this: BloomWorld,
  name: string,
  baseRate: number,
  categoryRate: number,
  category: string
) {
  await new CreditCardPanels(this.page).addPointsProgram(name, baseRate, category, categoryRate);
});

When("the user deletes the card program", async function (this: BloomWorld) {
  await new CreditCardPanels(this.page).deleteProgram();
});

Then("the payoff plan {string} says {string}", async function (this: BloomWorld, label: string, text: string) {
  await expect(new CreditCardPanels(this.page).payoffPlan(label)).toContainText(text);
});

Then("the payoff planner shows {string}", async function (this: BloomWorld, text: string) {
  await expect(this.page.getByText(text)).toBeVisible();
});

Then("the estimated rewards are {string} for {string}", async function (
  this: BloomWorld,
  rewards: string,
  charges: string
) {
  const { rewardsSummary } = new CreditCardPanels(this.page);
  await expect(rewardsSummary.getByText(rewards, { exact: true })).toBeVisible();
  await expect(rewardsSummary).toContainText(charges);
});
