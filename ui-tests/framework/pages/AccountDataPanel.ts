import { Download, Locator, Page } from "@playwright/test";
import { expect } from "../support/expect";

/** The "Your data is yours" card on the profile page, with the data export and account deletion. */
export class AccountDataPanel {
  readonly page: Page;
  readonly card: Locator;
  readonly deleteButton: Locator;
  readonly deleteDialog: Locator;

  constructor(page: Page) {
    this.page = page;
    this.card = page
      .locator("div")
      .filter({ has: page.getByRole("heading", { name: "Your data is yours" }) })
      .filter({ has: page.getByRole("button", { name: /^(Expand|Collapse) section$/ }) })
      .last();
    this.deleteButton = page.getByRole("button", { name: "Delete account" });
    this.deleteDialog = page.getByRole("alertdialog").or(page.getByRole("dialog"));
  }

  /** The card starts out collapsed. */
  async expand() {
    const expandButton = this.card.getByRole("button", { name: "Expand section" });
    if (await expandButton.isVisible()) await expandButton.click();
    await expect(this.card.getByRole("button", { name: "Collapse section" })).toBeVisible();
  }

  async download(buttonLabel: string): Promise<Download> {
    const [download] = await Promise.all([
      this.page.waitForEvent("download"),
      this.page.getByRole("button", { name: buttonLabel }).click(),
    ]);
    return download;
  }

  async openDeleteDialog() {
    await this.deleteButton.click();
    await expect(this.deleteDialog).toContainText("there is no undo");
  }
}
