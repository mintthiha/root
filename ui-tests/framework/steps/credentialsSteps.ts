import { Given, When, Then } from "@cucumber/cucumber";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";
import { DashboardPage } from "../pages/DashboardPage";
import { LoginPage } from "../pages/LoginPage";
import { RegisterPage } from "../pages/RegisterPage";

const PASSWORD = "correct-horse-1";

/** Returns the user this scenario registered, so a step used out of order fails clearly. */
function requireRegisteredUser(world: BloomWorld) {
  if (!world.registeredUser) {
    throw new Error("No registered user is available in the test world.");
  }
  return world.registeredUser;
}

/** Signs in through the form and waits until Bloom has left the login page. */
async function signInAsRegisteredUser(world: BloomWorld, options?: { rememberMe: boolean }) {
  const { email, password } = requireRegisteredUser(world);
  await new LoginPage(world.page).signIn(email, password, options);
  await world.page.waitForURL("/");
}

Given("the visitor is on the login page", async function (this: BloomWorld) {
  await new LoginPage(this.page).goto();
});

Given("the visitor is on the registration page", async function (this: BloomWorld) {
  await new RegisterPage(this.page).goto();
});

/** Registers through the API, for scenarios that are about what happens afterwards. */
Given("a visitor has already registered", async function (this: BloomWorld) {
  const registeredUser = { email: this.testUser.email, password: PASSWORD };
  const response = await this.page.request.post("/api/register", { data: registeredUser });
  expect(response.status()).toBe(201);
  this.registeredUser = registeredUser;
});

When("the visitor follows the link to create an account", async function (this: BloomWorld) {
  await new LoginPage(this.page).createAccountLink.click();
  await this.page.waitForURL("/register");
  await expect(new RegisterPage(this.page).heading).toBeVisible();
});

When("the visitor registers with a new email", async function (this: BloomWorld) {
  this.registeredUser = { email: this.testUser.email, password: PASSWORD };
  await new RegisterPage(this.page).register(this.registeredUser.email, PASSWORD);
  await this.page.waitForURL("/");
});

When("the visitor registers again with the same email", async function (this: BloomWorld) {
  await new RegisterPage(this.page).register(requireRegisteredUser(this).email, "another-pass-2");
});

When(
  "the visitor submits a registration with password {string} and confirmation {string}",
  async function (this: BloomWorld, password: string, confirmation: string) {
    await new RegisterPage(this.page).register(this.testUser.email, password, confirmation);
  }
);

When("the visitor signs in with their email and password", async function (this: BloomWorld) {
  await signInAsRegisteredUser(this);
});

When("the visitor signs in and asks to be remembered", async function (this: BloomWorld) {
  await signInAsRegisteredUser(this, { rememberMe: true });
});

When("the visitor signs in with the wrong password", async function (this: BloomWorld) {
  await new LoginPage(this.page).signIn(requireRegisteredUser(this).email, "wrong-password");
});

When("the visitor signs in with an email that was never registered", async function (this: BloomWorld) {
  await new LoginPage(this.page).signIn(this.testUser.email, PASSWORD);
});

When("the user signs out", async function (this: BloomWorld) {
  await this.page.getByRole("button", { name: "Account menu" }).click();
  await this.page.getByRole("menuitem", { name: "Sign out" }).click();
  await this.page.waitForURL("/login");
});

When("the visitor continues as the remembered user", async function (this: BloomWorld) {
  const loginPage = new LoginPage(this.page);
  await expect(loginPage.continueAsButton).toContainText(requireRegisteredUser(this).email);
  await loginPage.continueAsButton.click();
  await this.page.waitForURL("/");
});

When("the visitor chooses to forget the remembered user", async function (this: BloomWorld) {
  await Promise.all([
    this.page.waitForResponse(
      (response) =>
        response.url().includes("/api/remember-revoke") &&
        response.request().method() === "DELETE" &&
        response.ok()
    ),
    new LoginPage(this.page).forgetAccountButton.click(),
  ]);
});

When("the visitor reloads the login page", async function (this: BloomWorld) {
  await new LoginPage(this.page).goto();
});

When("the user opens the login page", async function (this: BloomWorld) {
  await this.page.goto("/login");
});

When("the visitor starts the demo", async function (this: BloomWorld) {
  await new LoginPage(this.page).demoButton.click();
  await this.page.waitForURL("/", { timeout: 30000 });
});

Then("the onboarding email is the registered email", async function (this: BloomWorld) {
  const dashboard = new DashboardPage(this.page);
  await expect(dashboard.emailInput).toHaveValue(requireRegisteredUser(this).email);
});

Then("the registration error {string} is visible", async function (this: BloomWorld, message: string) {
  await expect(this.page.getByText(message, { exact: true })).toBeVisible();
});

Then("the login error {string} is visible", async function (this: BloomWorld, message: string) {
  await expect(this.page.getByText(message, { exact: true })).toBeVisible();
});

Then("the password is flagged as too short", async function (this: BloomWorld) {
  const isTooShort = await new RegisterPage(this.page).passwordInput.evaluate(
    (input) => (input as unknown as { validity: { tooShort: boolean } }).validity.tooShort
  );
  expect(isTooShort).toBe(true);
});

Then("the visitor is still on the registration page", async function (this: BloomWorld) {
  await expect(this.page).toHaveURL(/\/register$/);
  await expect(new RegisterPage(this.page).createAccountButton).toBeEnabled();
});

Then("the remembered user is not offered", async function (this: BloomWorld) {
  const loginPage = new LoginPage(this.page);
  await expect(loginPage.signInButton).toBeVisible();
  await expect(loginPage.continueAsButton).not.toBeVisible();
});

Then("the user is taken to the home page", async function (this: BloomWorld) {
  await expect(this.page).toHaveURL(/\/\/[^/]+\/$/);
});
