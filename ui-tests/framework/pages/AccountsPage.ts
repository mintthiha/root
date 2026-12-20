import { Page, Locator } from "@playwright/test";
import { expect } from "../support/expect";

/** The page that lists every account, at /accounts. */
export class AccountsPage {
  readonly page: Page;
  readonly accountLinks: Locator;
  readonly searchInput: Locator;
  readonly total: Locator;
  readonly mapTiles: Locator;

  constructor(page: Page) {
    this.page = page;
    this.accountLinks = page.locator('a[href^="/account/"]');
    this.searchInput = page.getByLabel("Search accounts");
    this.total = page.getByText("Net Shown", { exact: true }).locator("..");
    this.mapTiles = page.getByRole("img", { name: "Treemap of account balances" }).locator("g");
  }

  async goto() {
    await this.page.goto("/accounts");
    await expect(this.accountLinks.first()).toBeVisible();
  }

  /** The whole row of an account, with its pin, drag and hide controls around the link. */
  row(name: string) {
    return this.accountLinks.filter({ hasText: name }).locator("..");
  }

  /** A filter or sort button. */
  option(label: string) {
    return this.page.getByRole("button", { name: label, exact: true });
  }

  async drag(name: string, targetName: string) {
    await this.row(name).getByTitle("Drag to reorder").dragTo(this.row(targetName));
  }

  mapTile(name: string) {
    return this.mapTiles.filter({ hasText: name });
  }

  async mapTileArea(name: string) {
    const box = await this.mapTile(name).locator("rect").boundingBox();
    if (!box) throw new Error(`The balance map has no tile for ${name}`);
    return box.width * box.height;
  }
}
