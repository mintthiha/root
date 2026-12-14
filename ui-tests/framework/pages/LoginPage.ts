import { Locator, Page } from "@playwright/test";
import { expect } from "../support/expect";

export class LoginPage {
  readonly page: Page;
  readonly emailInput: Locator;
  readonly passwordInput: Locator;
  readonly rememberMeCheckbox: Locator;
  readonly signInButton: Locator;
  readonly createAccountLink: Locator;
  readonly demoButton: Locator;
  readonly continueAsButton: Locator;
  readonly forgetAccountButton: Locator;

  constructor(page: Page) {
    this.page = page;
    this.emailInput = page.getByLabel("Email", { exact: true });
    this.passwordInput = page.getByLabel("Password", { exact: true });
    this.rememberMeCheckbox = page.getByLabel("Remember me for 30 days");
    this.signInButton = page.getByRole("button", { name: "Sign in with email" });
    this.createAccountLink = page.getByRole("link", { name: "Create one" });
    this.demoButton = page.getByRole("button", { name: "Try Bloom without signing in" });
    this.continueAsButton = page.getByRole("button", { name: /Continue as/ });
    this.forgetAccountButton = page.getByRole("button", { name: "Not you?" });
  }

  async goto() {
    await this.page.goto("/login");
    await expect(this.signInButton).toBeVisible();
  }

  async signIn(email: string, password: string, { rememberMe = false } = {}) {
    await this.emailInput.fill(email);
    await this.passwordInput.fill(password);
    if (rememberMe) await this.rememberMeCheckbox.check();
    await this.signInButton.click();
  }
}
