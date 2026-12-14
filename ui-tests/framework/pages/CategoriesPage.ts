import { Locator, Page } from "@playwright/test";
import { expect } from "../support/expect";

/** The page that lists the user's categories and lets them add, edit and delete them. */
export class CategoriesPage {
  readonly page: Page;
  readonly searchInput: Locator;
  readonly addButton: Locator;
  readonly confirmDialog: Locator;

  constructor(page: Page) {
    this.page = page;
    this.searchInput = page.getByLabel("Search categories");
    this.addButton = page.getByRole("button", { name: "Add category" });
    this.confirmDialog = page.getByRole("dialog").filter({ hasText: "This removes it from future category pickers" });
  }

  async goto() {
    await this.page.goto("/categories");
    await expect(this.page.getByRole("listitem").getByRole("button", { name: /^Edit / }).first()).toBeVisible();
  }

  row(name: string) {
    return this.page
      .getByRole("listitem")
      .filter({ has: this.page.getByRole("button", { name: `Edit ${name}`, exact: true }) });
  }

  async create(type: string, name: string) {
    await this.addButton.click();
    await this.page
      .getByRole("radiogroup", { name: "Category type" })
      .getByRole("radio", { name: type })
      .click();
    await this.page.getByLabel("New category name").fill(name);
    await this.page.getByRole("button", { name: "Create", exact: true }).click();
  }

  async edit(name: string, newName: string, icon: string) {
    await this.row(name).getByRole("button", { name: `Edit ${name}`, exact: true }).click();
    await this.page.getByLabel("Category name", { exact: true }).fill(newName);
    await this.page.getByLabel("Category icon").fill(icon);
    await this.page.getByRole("button", { name: "Save category" }).click();
  }

  async startDeleting(name: string) {
    await this.row(name).getByRole("button", { name: `Delete ${name}`, exact: true }).click();
    await expect(this.confirmDialog).toContainText(`Delete "${name}"?`);
  }
}
