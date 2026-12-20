import { Page, Locator } from "@playwright/test";

/** The debt planner and rewards estimator on a credit card's page. Only one of them shows at a time. */
export class CreditCardPanels {
  readonly page: Page;
  readonly interestRateInput: Locator;
  readonly monthlyPaymentInput: Locator;
  readonly rewardsTab: Locator;
  readonly programSelect: Locator;
  readonly rewardsSummary: Locator;

  constructor(page: Page) {
    this.page = page;
    this.interestRateInput = page.getByLabel("Interest Rate (APR)");
    this.monthlyPaymentInput = page.getByLabel("Monthly Payment");
    this.rewardsTab = page.getByRole("button", { name: "Rewards Estimator", exact: true });
    this.programSelect = page.getByLabel("Card Program");
    this.rewardsSummary = page.getByText(/^Estimated total/).locator("..");
  }

  payoffPlan(label: string) {
    return this.page
      .locator("div")
      .filter({ has: this.page.getByText(label, { exact: true }) })
      .filter({ hasText: /Paid off in|less than monthly interest/ })
      .last();
  }

  async addPointsProgram(name: string, baseRate: number, category: string, categoryRate: number) {
    await this.page.getByRole("button", { name: "+ New template" }).click();
    const form = this.page.locator(".custom-program-form");
    await form.locator("#custom-program-name").fill(name);
    await form.locator("#custom-program-base-rate").fill(String(baseRate));
    await form.getByRole("button", { name: "+ Add category" }).click();
    await form.getByLabel("Reward category").fill(category);
    await form.getByLabel("Points multiplier").fill(String(categoryRate));
    await form.getByRole("button", { name: "Save Template" }).click();
  }

  async deleteProgram() {
    await this.page.getByRole("button", { name: "Delete template" }).click();
    const dialog = this.page.getByRole("alertdialog").or(this.page.getByRole("dialog"));
    await dialog.getByRole("button", { name: "Delete", exact: true }).click();
  }
}
