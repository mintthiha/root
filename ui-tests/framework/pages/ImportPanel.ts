import { Locator, Page } from "@playwright/test";
import { expect } from "../support/expect";
import { AccountPage } from "./AccountPage";

/** The Import tab of the New Transaction form on an account's page. */
export class ImportPanel {
  readonly page: Page;
  readonly fileInput: Locator;
  readonly importButton: Locator;
  readonly importDuplicateButton: Locator;
  readonly recentImports: Locator;
  readonly undoDialog: Locator;

  constructor(page: Page) {
    this.page = page;
    this.fileInput = page.locator('input[type="file"][accept*=".csv"]');
    this.importButton = page.getByRole("button", { name: /^Import \d+ transactions?$/ });
    this.importDuplicateButton = page.getByRole("button", { name: /^Import duplicate row \d+ anyway$/ });
    this.recentImports = page.getByRole("region", { name: "Recent imports" });
    this.undoDialog = page.getByRole("alertdialog").or(page.getByRole("dialog"));
  }

  /** Opens the Import tab. Bloom goes back to the Deposit tab after each import. */
  async open() {
    await new AccountPage(this.page).selectOperation("import");
    await expect(this.page.getByText("Choose file")).toBeVisible();
  }

  async chooseFile(contents: string) {
    await this.fileInput.setInputFiles({
      name: "transactions.csv",
      mimeType: "text/csv",
      buffer: Buffer.from(contents),
    });
  }

  /** Imports the previewed rows and waits until Bloom has saved them. */
  async confirmImport() {
    await Promise.all([
      this.page.waitForResponse(
        (response) =>
          /\/api\/bloom\/accounts\/[^/]+\/import$/.test(response.url()) &&
          response.request().method() === "POST" &&
          response.ok()
      ),
      this.importButton.click(),
    ]);
  }

  async openUndoDialog() {
    await this.open();
    await this.recentImports.getByRole("button", { name: "Undo" }).click();
    await expect(this.undoDialog).toBeVisible();
  }
}
