import { Page, Locator } from "@playwright/test";
import { expect } from "../support/expect";

/** The bell in the header and the panel that it opens. */
export class NotificationsPanel {
  readonly page: Page;
  readonly bell: Locator;
  readonly panel: Locator;

  constructor(page: Page) {
    this.page = page;
    this.bell = page.getByRole("button", { name: /^Notifications/ });
    this.panel = page.getByRole("dialog").filter({ has: page.getByRole("heading", { name: "Notifications" }) });
  }

  async open() {
    await this.bell.click();
    await expect(this.panel).toBeVisible();
  }

  async close() {
    await this.page.keyboard.press("Escape");
    await expect(this.panel).not.toBeVisible();
  }

  item(title: string) {
    return this.panel.locator(".notification-item").filter({ hasText: title });
  }
}
