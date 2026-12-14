import { Locator, Page } from "@playwright/test";
import { expect } from "../support/expect";

export class RegisterPage {
  readonly page: Page;
  readonly heading: Locator;
  readonly emailInput: Locator;
  readonly passwordInput: Locator;
  readonly confirmPasswordInput: Locator;
  readonly createAccountButton: Locator;

  constructor(page: Page) {
    this.page = page;
    this.heading = page.getByRole("heading", { name: "Create your account" });
    this.emailInput = page.getByLabel("Email");
    this.passwordInput = page.getByLabel("Password", { exact: true });
    this.confirmPasswordInput = page.getByLabel("Confirm password");
    this.createAccountButton = page.getByRole("button", { name: "Create account" });
  }

  async goto() {
    await this.page.goto("/register");
    await expect(this.heading).toBeVisible();
  }

  async register(email: string, password: string, confirmation = password) {
    await this.emailInput.fill(email);
    await this.passwordInput.fill(password);
    await this.confirmPasswordInput.fill(confirmation);
    await this.createAccountButton.click();
  }
}
