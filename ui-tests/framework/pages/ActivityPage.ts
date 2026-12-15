import { Locator, Page } from "@playwright/test";
import { expect } from "../support/expect";

/** The log of everything the user has done. */
export class ActivityPage {
  readonly page: Page;
  readonly searchInput: Locator;
  readonly categoryFilter: Locator;
  readonly actionFilter: Locator;
  readonly sortSelect: Locator;
  readonly fromInput: Locator;
  readonly toInput: Locator;
  readonly summary: Locator;

  constructor(page: Page) {
    this.page = page;
    this.searchInput = page.getByLabel("Search activity");
    this.categoryFilter = page.getByLabel("Filter by category");
    this.actionFilter = page.getByLabel("Filter by action");
    this.sortSelect = page.getByLabel("Sort activity");
    this.fromInput = page.getByLabel("From date");
    this.toInput = page.getByLabel("To date");
    this.summary = page.getByText(/^(Loading activity…|No events|Showing \d+–\d+ of \d+ events?)$/);
  }

  async goto() {
    await this.page.goto("/activity");
    await expect(this.summary).not.toHaveText("Loading activity…");
  }

  /** The rows act as buttons, because clicking one shows its full text. */
  row(position: number) {
    return this.page.locator("tbody tr").nth(position - 1);
  }
}
