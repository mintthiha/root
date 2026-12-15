import { Given, When, Then } from "@cucumber/cucumber";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";
import { ReviewPage } from "../pages/ReviewPage";

/** Two months of 2025: September keeps 2,600 of 3,000 and October keeps 1,500 of 2,000. */
const LAST_YEARS_TRANSACTIONS = [
  { type: "deposit", amount: 3000, category: "Salary", merchant: "Employer", date: "2025-09-01" },
  { type: "withdraw", amount: 400, category: "Groceries", merchant: "Superstore", date: "2025-09-10" },
  { type: "deposit", amount: 2000, category: "Salary", merchant: "Employer", date: "2025-10-01" },
  { type: "withdraw", amount: 150, category: "Groceries", merchant: "Superstore", date: "2025-10-05" },
  { type: "withdraw", amount: 350, category: "Dining", merchant: "Bistro", date: "2025-10-20" },
];

/** The month that is `monthsAgo` before now, as the browser of this test sees it. */
async function readMonth(world: BloomWorld, monthsAgo: number) {
  return world.page.evaluate((monthCount) => {
    const now = new Date();
    const month = new Date(now.getFullYear(), now.getMonth() - monthCount, 1);
    return {
      key: `${month.getFullYear()}-${String(month.getMonth() + 1).padStart(2, "0")}`,
      name: month.toLocaleDateString("en-CA", { month: "long", year: "numeric" }),
    };
  }, monthsAgo);
}

/** Saves the data straight through Bloom's API, because its forms cannot record a past date. */
Given(
  "the user has last year's transactions and a {string} budget of {int}",
  async function (this: BloomWorld, category: string, limit: number) {
    const account = await this.page.request.post("/api/bloom/accounts", {
      data: { ownerName: "Review Owner", accountType: "CHEQUING" },
    });
    expect(account.status()).toBe(201);
    const { id } = await account.json();
    for (const { type, date, ...details } of LAST_YEARS_TRANSACTIONS) {
      const saved = await this.page.request.post(`/api/bloom/accounts/${id}/${type}`, {
        data: { ...details, effectiveAt: `${date}T16:00:00.000Z` },
      });
      expect(saved.ok()).toBe(true);
    }
    const budget = await this.page.request.put("/api/bloom/budgets", { data: { category, monthlyLimit: limit } });
    expect(budget.ok()).toBe(true);
  }
);

When("the user opens the review of {string}", async function (this: BloomWorld, month: string) {
  await new ReviewPage(this.page).openMonth(month);
});

When("the user opens the review without choosing a month", async function (this: BloomWorld) {
  await new ReviewPage(this.page).openMonth();
});

When("the user opens the review of this month", async function (this: BloomWorld) {
  await new ReviewPage(this.page).openMonth((await readMonth(this, 0)).key);
});

When("the user opens the recap of {int}", async function (this: BloomWorld, year: number) {
  await new ReviewPage(this.page).openYear(year);
});

When("the user continues to the review step {string}", async function (this: BloomWorld, step: string) {
  await this.page.getByRole("button", { name: `Next: ${step} →`, exact: true }).click();
});

When("the user goes to the review step {string}", async function (this: BloomWorld, step: string) {
  await new ReviewPage(this.page).steps.getByRole("button", { name: step, exact: true }).click();
});

When("the user follows the review link {string}", async function (this: BloomWorld, name: string) {
  await new ReviewPage(this.page).monthLinks.getByRole("link", { name, exact: true }).click();
});

When("the user finishes the review", async function (this: BloomWorld) {
  await this.page.getByRole("button", { name: /^Finish .+ review$/ }).click();
});

When("the user turns on rollover in the review", async function (this: BloomWorld) {
  await this.page.getByRole("button", { name: "Rollover off", exact: true }).click();
});

When(
  "the user changes the {string} limit for {string} to {string}",
  async function (this: BloomWorld, category: string, nextMonthName: string, limit: string) {
    await this.page.getByRole("button", { name: `Change ${category} limit for ${nextMonthName}` }).click();
    await new ReviewPage(this.page).typeLimit(nextMonthName, limit);
  }
);

When(
  "the user types {string} as the limit for {string}",
  async function (this: BloomWorld, limit: string, nextMonthName: string) {
    await new ReviewPage(this.page).typeLimit(nextMonthName, limit);
  }
);

When("the user copies the recap", async function (this: BloomWorld) {
  await this.context.grantPermissions(["clipboard-read", "clipboard-write"]);
  await this.page.getByRole("button", { name: "Copy recap" }).click();
});

Then("the review heading is {string}", async function (this: BloomWorld, heading: string) {
  await expect(new ReviewPage(this.page).heading).toHaveText(heading);
});

Then("the review shows last month", async function (this: BloomWorld) {
  await expect(new ReviewPage(this.page).heading).toHaveText((await readMonth(this, 1)).name);
});

Then("there is no link to the next month", async function (this: BloomWorld) {
  const { monthLinks } = new ReviewPage(this.page);
  await expect(monthLinks.getByRole("link", { name: /^←/ })).toBeVisible();
  await expect(monthLinks.getByRole("link", { name: /→$/ })).toHaveCount(0);
});

Then("the review step shows {string}", async function (this: BloomWorld, text: string) {
  await expect(this.page.getByText(text, { exact: true })).toBeVisible();
});

Then("the review total {string} is {string}", async function (this: BloomWorld, label: string, amount: string) {
  await expect(new ReviewPage(this.page).total(label)).toHaveText(amount);
});

Then("the review offers to change {string}", async function (this: BloomWorld, limit: string) {
  await expect(this.page.getByRole("button").filter({ hasText: limit })).toBeVisible();
});

Then("the month is marked as reviewed with a {string}", async function (this: BloomWorld, streak: string) {
  await expect(this.page.getByText("✓ Reviewed", { exact: true })).toBeVisible();
  await expect(this.page.getByText(streak, { exact: true })).toBeVisible();
});

Then("the recap highlights {string} as {string}", async function (this: BloomWorld, label: string, value: string) {
  await expect(new ReviewPage(this.page).highlight(label).getByText(value, { exact: true })).toBeVisible();
});

Then("the recap has no highlight {string}", async function (this: BloomWorld, label: string) {
  await expect(new ReviewPage(this.page).highlight(label)).toHaveCount(0);
});

Then("the recap lists {string} with spending {string}", async function (this: BloomWorld, month: string, amount: string) {
  const row = this.page.getByRole("row").filter({ has: this.page.getByRole("rowheader", { name: month, exact: true }) });
  await expect(row.getByRole("cell").first()).toHaveText(amount);
});

Then("the copied recap contains {string}", async function (this: BloomWorld, text: string) {
  expect(await this.page.evaluate<string>("navigator.clipboard.readText()")).toContain(text);
});
