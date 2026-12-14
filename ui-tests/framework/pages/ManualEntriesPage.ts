import { Locator, Page } from "@playwright/test";
import { expect } from "../support/expect";

/** The page for assets and liabilities that Bloom doesn't hold, such as a car or a student loan. */
export class ManualEntriesPage {
  readonly page: Page;
  readonly addButton: Locator;
  readonly confirmDialog: Locator;
  readonly selectedCount: Locator;

  constructor(page: Page) {
    this.page = page;
    this.addButton = page.getByRole("button", { name: "Add entry" });
    this.confirmDialog = page.getByRole("dialog").filter({ hasText: "net worth and health score calculations" });
    this.selectedCount = page.getByText(/^\d+ (entry|entries) selected$/);
  }

  async goto() {
    await this.page.goto("/manual-entries");
    await expect(this.addButton).toBeVisible();
    await expect(this.page.getByText("Loading…")).not.toBeVisible();
  }

  checkbox(name: string) {
    return this.page.getByRole("checkbox", { name: `Select ${name}`, exact: true });
  }

  row(name: string) {
    return this.page.locator("div").filter({ has: this.checkbox(name) }).last();
  }

  /** Fills in and submits the form without waiting for a result, so refused entries can be tested too. */
  async add(type: "Asset" | "Liability", name: string, amount: string) {
    await this.page.getByLabel("Name", { exact: true }).fill(name);
    await this.page.getByLabel("Amount", { exact: true }).fill(amount);
    await this.page.getByLabel("Type", { exact: true }).selectOption({ label: type });
    await this.addButton.click();
  }

  /** Types over an entry's name and amount. Its inputs have no labels, unlike those of the add form. */
  async typeChanges(name: string, newName: string, amount: string) {
    await this.row(name).getByRole("button", { name: "Edit" }).click();
    await this.page.locator('input[maxlength="100"]:not(#manual-entry-name)').fill(newName);
    await this.page.locator('input[type="number"]:not(#manual-entry-amount)').fill(amount);
  }

  async delete(name: string) {
    await this.row(name).getByRole("button", { name: "Delete" }).click();
    await this.confirmDeletion();
  }

  async confirmDeletion() {
    await this.confirmDialog.getByRole("button", { name: /^Delete/ }).click();
    await expect(this.confirmDialog).not.toBeVisible();
  }
}
