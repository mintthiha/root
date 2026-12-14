import { Locator, Page } from "@playwright/test";
import { expect } from "../support/expect";

export class ProfilePage {
  readonly page: Page;
  readonly detailsHeading: Locator;
  readonly firstNameInput: Locator;
  readonly lastNameInput: Locator;
  readonly usernameInput: Locator;
  readonly emailInput: Locator;
  readonly saveButton: Locator;
  readonly successMessage: Locator;

  constructor(page: Page) {
    this.page = page;
    // The page title is the person's own name, so the details card is the stable landmark.
    this.detailsHeading = page.getByRole("heading", { name: "Who you are" });
    this.firstNameInput = page.getByPlaceholder("Your first name");
    this.lastNameInput = page.getByPlaceholder("Your last name");
    this.usernameInput = page.getByPlaceholder("unique_username");
    this.emailInput = page.getByPlaceholder("you@example.com");
    this.saveButton = page.getByRole("button", { name: "Save profile" });
    this.successMessage = page.getByText("Profile saved");
  }

  async goto() {
    await this.page.goto("/profile");
    await expect(this.detailsHeading).toBeVisible();
    await expect(this.firstNameInput).toBeVisible();
  }

  async saveProfile(firstName: string, lastName: string, username: string, email: string) {
    await this.firstNameInput.fill(firstName);
    await this.lastNameInput.fill(lastName);
    await this.usernameInput.fill(username);
    await this.emailInput.fill(email);
    await this.saveButton.click();
    await expect(this.successMessage).toBeVisible();
  }
}
