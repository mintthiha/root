import { Locator, Page } from "@playwright/test";
import { expect } from "../support/expect";

/** The monthly review (/review) and the year recap (/review/year), which share their building blocks. */
export class ReviewPage {
  readonly page: Page;
  readonly heading: Locator;
  readonly steps: Locator;
  readonly monthLinks: Locator;

  constructor(page: Page) {
    this.page = page;
    this.heading = page.getByRole("heading", { level: 1 });
    this.steps = page.getByRole("navigation", { name: "Review steps" });
    this.monthLinks = page.getByRole("navigation", { name: "Choose month" });
  }

  /** Opens a month's review, or the default one, and waits for its numbers. */
  async openMonth(month?: string) {
    await this.openAndWaitFor(month ? `/review?month=${month}` : "/review", "/api/bloom/reviews/monthly");
  }

  async openYear(year: number) {
    await this.openAndWaitFor(`/review/year?year=${year}`, "/api/bloom/reviews/year");
  }

  /** A total is a label with its amount right below it. */
  total(label: string) {
    return this.page.getByText(label, { exact: true }).locator("xpath=following-sibling::p[1]");
  }

  highlight(label: string) {
    return this.page
      .getByRole("region", { name: "Highlights" })
      .getByRole("listitem")
      .filter({ has: this.page.getByText(label, { exact: true }) });
  }

  async typeLimit(nextMonthName: string, limit: string) {
    await this.page.getByLabel(`${nextMonthName} limit`, { exact: true }).fill(limit);
    await this.page.getByRole("button", { name: "Save", exact: true }).click();
  }

  private async openAndWaitFor(path: string, request: string) {
    await Promise.all([
      this.page.waitForResponse((response) => response.url().includes(request) && response.ok()),
      this.page.goto(path),
    ]);
    await expect(this.page.locator(".skeleton")).toHaveCount(0);
  }
}
