import { When, Then } from "@cucumber/cucumber";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";
import { AccountPage } from "../pages/AccountPage";
import { CategoriesPage } from "../pages/CategoriesPage";

When("the user visits the categories page", async function (this: BloomWorld) {
  await new CategoriesPage(this.page).goto();
});

When("the user creates an {string} category named {string}", async function (this: BloomWorld, type: string, name: string) {
  await new CategoriesPage(this.page).create(type, name);
});

When(
  "the user renames the category {string} to {string} with the icon {string}",
  async function (this: BloomWorld, name: string, newName: string, icon: string) {
    await new CategoriesPage(this.page).edit(name, newName, icon);
  }
);

When("the user deletes the category {string}", async function (this: BloomWorld, name: string) {
  const categoriesPage = new CategoriesPage(this.page);
  await categoriesPage.startDeleting(name);
  await categoriesPage.confirmDialog.getByRole("button", { name: "Delete" }).click();
  await expect(categoriesPage.confirmDialog).not.toBeVisible();
});

When("the user starts deleting the category {string} but cancels", async function (this: BloomWorld, name: string) {
  const categoriesPage = new CategoriesPage(this.page);
  await categoriesPage.startDeleting(name);
  await categoriesPage.confirmDialog.getByRole("button", { name: "Cancel" }).click();
  await expect(categoriesPage.confirmDialog).not.toBeVisible();
});

When("the user searches the categories for {string}", async function (this: BloomWorld, text: string) {
  await new CategoriesPage(this.page).searchInput.fill(text);
});

When("the user hides the expense categories", async function (this: BloomWorld) {
  await this.page.getByRole("button", { name: "Hide expense categories" }).click();
});

When("the user goes to the next page of categories", async function (this: BloomWorld) {
  await this.page.getByRole("button", { name: "Next", exact: true }).click();
});

Then("the category {string} is listed as {string}", async function (this: BloomWorld, name: string, type: string) {
  await expect(new CategoriesPage(this.page).row(name).getByText(type, { exact: true })).toBeVisible();
});

Then("the category {string} is no longer listed", async function (this: BloomWorld, name: string) {
  await expect(new CategoriesPage(this.page).row(name)).toHaveCount(0);
});

Then("the category {string} shows the icon {string}", async function (this: BloomWorld, name: string, icon: string) {
  await expect(new CategoriesPage(this.page).row(name)).toContainText(icon);
});

Then("the category list shows {string}", async function (this: BloomWorld, text: string) {
  await expect(this.page.getByText(text, { exact: true })).toBeVisible();
});

/** Opens the form for a deposit or a withdrawal and returns the options of its category picker. */
async function openCategoryOptions(world: BloomWorld, operation: string) {
  const accountPage = new AccountPage(world.page);
  await accountPage.selectOperation(operation === "deposit" ? "deposit" : "withdraw");
  // Wait for a category of the right type, so a list that is still loading does not look like a missing one.
  const startingCategory = operation === "deposit" ? "Salary" : "Groceries";
  const options = accountPage.categorySelect.locator("option");
  await expect(options.filter({ hasText: startingCategory })).toHaveCount(1);
  return options;
}

Then(/^the category "([^"]+)" is offered for a (deposit|withdrawal)$/, async function (this: BloomWorld, name: string, operation: string) {
  const options = await openCategoryOptions(this, operation);
  await expect(options.filter({ hasText: name })).toHaveCount(1);
});

Then(/^the category "([^"]+)" is not offered for a (deposit|withdrawal)$/, async function (this: BloomWorld, name: string, operation: string) {
  const options = await openCategoryOptions(this, operation);
  await expect(options.filter({ hasText: name })).toHaveCount(0);
});
