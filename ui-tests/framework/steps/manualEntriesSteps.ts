import { When, Then } from "@cucumber/cucumber";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";
import { ManualEntriesPage } from "../pages/ManualEntriesPage";

When("the user visits the manual entries page", async function (this: BloomWorld) {
  await new ManualEntriesPage(this.page).goto();
});

When("the user adds the asset {string} worth {string}", async function (this: BloomWorld, name: string, amount: string) {
  await addEntry(this, "Asset", name, amount);
});

When("the user adds the liability {string} worth {string}", async function (this: BloomWorld, name: string, amount: string) {
  await addEntry(this, "Liability", name, amount);
});

/** Adds an entry. Waits for the form to clear itself, which would otherwise wipe the next entry typed. */
async function addEntry(world: BloomWorld, type: "Asset" | "Liability", name: string, amount: string) {
  await new ManualEntriesPage(world.page).add(type, name, amount);
  if (amount) await expect(world.page.getByLabel("Name", { exact: true })).toHaveValue("");
}

When(
  "the user changes the manual entry {string} to {string} worth {string}",
  async function (this: BloomWorld, name: string, newName: string, amount: string) {
    await new ManualEntriesPage(this.page).typeChanges(name, newName, amount);
    await this.page.getByRole("button", { name: "Save", exact: true }).click();
  }
);

When(
  "the user types {string} worth {string} for the manual entry {string} but cancels",
  async function (this: BloomWorld, newName: string, amount: string, name: string) {
    await new ManualEntriesPage(this.page).typeChanges(name, newName, amount);
    await this.page.getByRole("button", { name: "Cancel", exact: true }).click();
  }
);

When("the user deletes the manual entry {string}", async function (this: BloomWorld, name: string) {
  await new ManualEntriesPage(this.page).delete(name);
});

When("the user selects the manual entry {string}", async function (this: BloomWorld, name: string) {
  await new ManualEntriesPage(this.page).checkbox(name).check();
});

When("the user selects all manual assets", async function (this: BloomWorld) {
  await this.page.getByRole("checkbox", { name: "Select all assets" }).check();
});

When("the user deletes the {int} selected manual entries", async function (this: BloomWorld, count: number) {
  await this.page.getByRole("button", { name: `Delete ${count}`, exact: true }).click();
  await new ManualEntriesPage(this.page).confirmDeletion();
});

Then("the manual entries page shows {string}", async function (this: BloomWorld, text: string) {
  await expect(this.page.getByText(text, { exact: true })).toBeVisible();
});

Then("the manual entry {string} shows {string}", async function (this: BloomWorld, name: string, amount: string) {
  await expect(new ManualEntriesPage(this.page).row(name)).toContainText(amount);
});

Then("the manual entry {string} is not listed", async function (this: BloomWorld, name: string) {
  await expect(new ManualEntriesPage(this.page).checkbox(name)).toHaveCount(0);
});

Then("no manual entries are selected", async function (this: BloomWorld) {
  await expect(new ManualEntriesPage(this.page).selectedCount).not.toBeVisible();
});

Then("the net of the manual entries is {string}", async function (this: BloomWorld, amount: string) {
  const netChip = this.page.getByText("Net", { exact: true }).locator("..");
  await expect(netChip).toContainText(amount);
});

Then("the dashboard net worth is {string}", async function (this: BloomWorld, amount: string) {
  await expect(this.page.getByRole("button", { name: /^Net Worth/ })).toContainText(amount);
});
