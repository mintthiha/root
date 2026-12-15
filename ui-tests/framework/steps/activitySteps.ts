import { Given, When, Then } from "@cucumber/cucumber";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";
import { ActivityPage } from "../pages/ActivityPage";

/** Adds assets through Bloom's API, one at a time, and waits until each one is in the activity log. */
async function addAssets(world: BloomWorld, names: string[]) {
  for (const name of names) {
    const saved = await world.page.request.post("/api/bloom/manual-entries", {
      data: { name, type: "ASSET", amount: 100 },
    });
    expect(saved.status()).toBe(201);
    await expect
      .poll(async () => {
        const log = await world.page.request.get(`/api/bloom/activity?search=${encodeURIComponent(name)}`);
        return (await log.json()).total;
      })
      .toBeGreaterThan(0);
  }
}

Given("the user has added the assets {string}", async function (this: BloomWorld, names: string) {
  await addAssets(this, names.split(", "));
});

Given("the user has added {int} assets", async function (this: BloomWorld, count: number) {
  await addAssets(this, Array.from({ length: count }, (_, index) => `Asset number ${index + 1}.`));
});

When("the user visits the activity page", async function (this: BloomWorld) {
  await new ActivityPage(this.page).goto();
});

When("the user searches the activity for {string}", async function (this: BloomWorld, text: string) {
  await new ActivityPage(this.page).searchInput.fill(text);
});

When("the user filters the activity by the action {string}", async function (this: BloomWorld, action: string) {
  await new ActivityPage(this.page).actionFilter.selectOption({ label: action });
});

When("the user filters the activity by the category {string}", async function (this: BloomWorld, category: string) {
  await new ActivityPage(this.page).categoryFilter.selectOption({ label: category });
});

When("the user filters the activity from {string}", async function (this: BloomWorld, date: string) {
  await new ActivityPage(this.page).fromInput.fill(date);
});

When("the user filters the activity up to {string}", async function (this: BloomWorld, date: string) {
  await new ActivityPage(this.page).toInput.fill(date);
});

When("the user filters the activity from today to today", async function (this: BloomWorld) {
  const today = await this.page.evaluate(() => {
    const now = new Date();
    const twoDigits = (value: number) => String(value).padStart(2, "0");
    return `${now.getFullYear()}-${twoDigits(now.getMonth() + 1)}-${twoDigits(now.getDate())}`;
  });
  const activityPage = new ActivityPage(this.page);
  await activityPage.fromInput.fill(today);
  await activityPage.toInput.fill(today);
});

When("the user sorts the activity by {string}", async function (this: BloomWorld, order: string) {
  await new ActivityPage(this.page).sortSelect.selectOption({ label: order });
});

When("the user clears the activity filters", async function (this: BloomWorld) {
  await this.page.getByRole("button", { name: "Clear", exact: true }).click();
});

When("the user refreshes the activity", async function (this: BloomWorld) {
  await this.page.getByRole("button", { name: "Refresh activity" }).click();
});

When("the user goes to the next page of activity", async function (this: BloomWorld) {
  await this.page.getByRole("button", { name: "Next", exact: true }).click();
});

Then("the activity summary is {string}", async function (this: BloomWorld, summary: string) {
  await expect(new ActivityPage(this.page).summary).toHaveText(summary);
});

Then(
  "activity row {int} shows {string} and {string}",
  async function (this: BloomWorld, position: number, type: string, text: string) {
    const row = new ActivityPage(this.page).row(position);
    await expect(row.getByText(type, { exact: true })).toBeVisible();
    await expect(row).toContainText(text);
  }
);

Then("the activity page says {string}", async function (this: BloomWorld, text: string) {
  await expect(this.page.getByText(text, { exact: true })).toBeVisible();
});
