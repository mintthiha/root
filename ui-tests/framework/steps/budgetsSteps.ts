import { Given, When, Then } from "@cucumber/cucumber";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";
import { BudgetPage } from "../pages/BudgetPage";

/**
 * Saves the purchase straight through Bloom's API, because its forms cannot record a past time.
 * 1 a.m. on the first of this month, on the browser's clock, is in this month for the user even
 * where it is still last month in UTC.
 */
Given(
  "the user spent {int} on {string} at 1 a.m. on the first of this month, and has a budget of {int} for it",
  async function (this: BloomWorld, amount: number, category: string, limit: number) {
    const effectiveAt = await this.page.evaluate(() => {
      const now = new Date();
      return new Date(now.getFullYear(), now.getMonth(), 1, 1).toISOString();
    });
    const account = await this.page.request.post("/api/bloom/accounts", {
      data: { ownerName: "Budget Owner", accountType: "CHEQUING" },
    });
    expect(account.status()).toBe(201);
    const { id } = await account.json();
    const deposit = await this.page.request.post(`/api/bloom/accounts/${id}/deposit`, {
      data: { amount: 1000, category: "Salary", merchant: "Employer", effectiveAt },
    });
    expect(deposit.ok()).toBe(true);
    const purchase = await this.page.request.post(`/api/bloom/accounts/${id}/withdraw`, {
      data: { amount, category, merchant: "Bistro", effectiveAt },
    });
    expect(purchase.ok()).toBe(true);
    const budget = await this.page.request.put("/api/bloom/budgets", { data: { category, monthlyLimit: limit } });
    expect(budget.ok()).toBe(true);
    this.budgetIds[category] = (await budget.json()).id;
  }
);

When("the user visits the budgets page", async function (this: BloomWorld) {
  const budgets = new BudgetPage(this.page);
  await budgets.goto();
});

When(
  "the user creates a budget for category {string} with a monthly limit of {int}",
  async function (this: BloomWorld, category: string, monthlyLimit: number) {
    const budgets = new BudgetPage(this.page);
    this.budgetIds[category] = await budgets.createBudget(category, monthlyLimit);
  }
);

When("the user deletes the budget {string}", async function (this: BloomWorld, category: string) {
  const budgets = new BudgetPage(this.page);
  await budgets.deleteBudget(category);
});

When("the user opens the budget {string}", async function (this: BloomWorld, category: string) {
  const budgets = new BudgetPage(this.page);
  await budgets.openBudgetDetail(this.budgetIds[category]);
});

Then("the budgets empty state is visible", async function (this: BloomWorld) {
  const budgets = new BudgetPage(this.page);
  await expect(budgets.emptyState).toBeVisible();
});

Then("the budget {string} is visible", async function (this: BloomWorld, category: string) {
  const budgets = new BudgetPage(this.page);
  await expect(budgets.budgetRow(category)).toBeVisible();
});

Then("the budget {string} is not visible", async function (this: BloomWorld, category: string) {
  const budgets = new BudgetPage(this.page);
  await expect(budgets.budgetRow(category)).not.toBeVisible();
});

Then(
  "the budget {string} shows {string} spent",
  async function (this: BloomWorld, category: string, spent: string) {
    const budgets = new BudgetPage(this.page);
    await expect(budgets.budgetRow(category).getByText(`${spent} spent of`)).toBeVisible();
  }
);

Then("the budget detail shows {string} spent", async function (this: BloomWorld, spent: string) {
  const budgets = new BudgetPage(this.page);
  await expect(budgets.metricCard("Spent").getByText(spent, { exact: true })).toBeVisible();
});

Then(
  "the budget {string} shows a monthly limit of {string}",
  async function (this: BloomWorld, category: string, limit: string) {
    const budgets = new BudgetPage(this.page);
    await expect(budgets.budgetRow(category).getByText(`of ${limit} available`)).toBeVisible();
  }
);

When("the user opens the move money window of {string}", async function (this: BloomWorld, category: string) {
  await new BudgetPage(this.page).openMoveWindow(category);
});

When(
  "the user moves {string} to the budget {string}",
  async function (this: BloomWorld, amount: string, category: string) {
    await new BudgetPage(this.page).moveMoney(amount, category);
  }
);

Then("the move money window shows {string}", async function (this: BloomWorld, text: string) {
  await expect(new BudgetPage(this.page).moveWindow).toContainText(text);
});

Then("the move money window is closed", async function (this: BloomWorld) {
  await expect(new BudgetPage(this.page).moveWindow).not.toBeVisible();
});

Then("money cannot be moved", async function (this: BloomWorld) {
  const budgets = new BudgetPage(this.page);
  await expect(budgets.moveWindow.getByLabel("Amount to move")).toBeDisabled();
  await expect(budgets.moveWindow.getByRole("button", { name: "Move", exact: true })).toBeDisabled();
});
