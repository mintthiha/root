import { When, Then } from "@cucumber/cucumber";
import { Page } from "@playwright/test";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";
import { transactionRow } from "./transactionsSteps";

/** Opens a transaction's edit form and types a new amount. Only one transaction can be edited at a time. */
async function typeNewAmount(page: Page, name: string, amount: string) {
  await transactionRow(page, name).getByRole("button", { name: "Edit", exact: true }).click();
  await page.getByLabel("Transaction amount").fill(amount);
}

function splitDialog(page: Page) {
  return page.getByRole("dialog").filter({ hasText: "Split transaction" });
}

When("the user changes the amount of {string} to {string}", async function (this: BloomWorld, name: string, amount: string) {
  await typeNewAmount(this.page, name, amount);
  await this.page.getByRole("button", { name: "Save", exact: true }).click();
});

When("the user types amount {string} for {string} but cancels", async function (this: BloomWorld, amount: string, name: string) {
  await typeNewAmount(this.page, name, amount);
  await this.page.getByRole("button", { name: "Cancel", exact: true }).click();
  await expect(this.page.getByLabel("Transaction amount")).not.toBeVisible();
});

/** Holds back the request that saves an edit, so the user can do something else meanwhile. */
When("saving an edit is slow", async function (this: BloomWorld) {
  const isTransaction = (url: URL) => /\/accounts\/[^/]+\/transactions\/[^/]+$/.test(url.pathname);
  let release!: () => void;
  const released = new Promise<void>((resolve) => (release = resolve));

  await this.page.route(isTransaction, async (route) => {
    if (route.request().method() === "PATCH") await released;
    await route.continue();
  });

  this.releaseHeldEdit = async () => {
    // The page reloads the history after a save; wait for that reply so its result has been drawn.
    const historyReply = this.page.waitForResponse((response) =>
      /\/accounts\/[^/]+\/transactions$/.test(new URL(response.url()).pathname)
    );
    release();
    await (await historyReply).finished();
    await this.page.waitForTimeout(1000);
  };
});

When("the slow edit finally finishes saving", async function (this: BloomWorld) {
  if (!this.releaseHeldEdit) throw new Error("No edit is being held back.");
  await this.releaseHeldEdit();
});

When("the user filters the history by type {string}", async function (this: BloomWorld, type: string) {
  await this.page.getByLabel("Transaction type filter").selectOption({ label: type });
});

When("the user clicks Undo on the {string} toast", async function (this: BloomWorld, message: string) {
  const toast = this.page.locator("[data-sonner-toast]").filter({ hasText: message });
  await toast.getByRole("button", { name: "Undo" }).click();
});

When(
  "the user splits {string} into {string} for {string} and {string} for {string}",
  async function (
    this: BloomWorld,
    name: string,
    firstCategory: string,
    firstAmount: string,
    secondCategory: string,
    secondAmount: string
  ) {
    await transactionRow(this.page, name).getByRole("button", { name: "Split", exact: true }).click();
    const dialog = splitDialog(this.page);
    await dialog.getByLabel("Split 1 category").selectOption(firstCategory);
    await dialog.getByLabel("Split 1 amount").fill(firstAmount);
    await dialog.getByLabel("Split 2 category").selectOption(secondCategory);
    await dialog.getByLabel("Split 2 amount").fill(secondAmount);
  }
);

When("the user fixes the split automatically", async function (this: BloomWorld) {
  await splitDialog(this.page).getByRole("button", { name: "Auto-fix" }).click();
});

When("the user saves the split", async function (this: BloomWorld) {
  await splitDialog(this.page).getByRole("button", { name: "Save split" }).click();
});

When("the user removes the split from {string}", async function (this: BloomWorld, name: string) {
  await transactionRow(this.page, name).getByRole("button", { name: "Edit split" }).click();
  await splitDialog(this.page).getByRole("button", { name: "Remove split" }).click();
});

Then("the split shows {string}", async function (this: BloomWorld, text: string) {
  await expect(splitDialog(this.page).getByText(text)).toBeVisible();
});
