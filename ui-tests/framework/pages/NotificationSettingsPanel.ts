import { Page, Locator } from "@playwright/test";
import { expect } from "../support/expect";

/** The "Choose what Bloom tells you about" card on the profile page. */
export class NotificationSettingsPanel {
  readonly page: Page;
  readonly card: Locator;
  readonly lowBalanceThreshold: Locator;

  constructor(page: Page) {
    this.page = page;
    this.card = page
      .locator("div")
      .filter({ has: page.getByRole("heading", { name: "Choose what Bloom tells you about" }) })
      .filter({ has: page.getByRole("button", { name: /^(Expand|Collapse) section$/ }) })
      .last();
    this.lowBalanceThreshold = page.getByLabel("Low balance threshold");
  }

  async expand() {
    const expandButton = this.card.getByRole("button", { name: "Expand section" });
    if (await expandButton.isVisible()) await expandButton.click();
    await expect(this.lowBalanceThreshold).toBeVisible();
  }

  alertSwitch(label: string) {
    return this.page.getByRole("switch", { name: label });
  }

  option(label: string) {
    return this.page.getByRole("button", { name: label, exact: true });
  }

  /** Makes a change and waits until Bloom has saved it. */
  async save(change: () => Promise<void>) {
    const [response] = await Promise.all([
      this.page.waitForResponse((response) => response.url().includes("/api/bloom/profile/reminder-preferences")),
      change(),
    ]);
    expect(response.ok()).toBe(true);
  }
}
