import { Given, When, Then } from "@cucumber/cucumber";
import { expect } from "../support/expect";
import { BloomWorld } from "../support/world";
import { NotificationsPanel } from "../pages/NotificationsPanel";
import { NotificationSettingsPanel } from "../pages/NotificationSettingsPanel";

/** Faked, because Bloom only sends this reminder in the first week of a month. */
Given("Bloom reminds the user to review last month", async function (this: BloomWorld) {
  const reminder = {
    id: "monthly-review",
    kind: "MONTHLY_REVIEW",
    recurringTransactionId: null,
    title: "Your October review is ready",
    body: "A few minutes to see how the month went and set up the next one.",
    dueDate: null,
    linkHref: "/review?month=2026-10",
    status: "UNREAD",
    createdAt: new Date().toISOString(),
    readAt: null,
  };
  await this.page.route("**/api/bloom/notifications", (route) =>
    route.fulfill({ json: { notifications: [reminder], unreadCount: 1 } })
  );
  await this.page.reload();
});

When("the user opens the notifications", async function (this: BloomWorld) {
  await new NotificationsPanel(this.page).open();
});

When("the user closes the notifications", async function (this: BloomWorld) {
  await new NotificationsPanel(this.page).close();
});

When("the user follows the notification {string}", async function (this: BloomWorld, title: string) {
  await new NotificationsPanel(this.page).item(title).click();
});

When("the user dismisses the notification {string}", async function (this: BloomWorld, title: string) {
  await this.page.getByRole("button", { name: `Dismiss ${title}`, exact: true }).click();
});

When("the user marks all notifications as read", async function (this: BloomWorld) {
  await this.page.getByRole("button", { name: "Mark all read" }).click();
});

When("the user reloads the page", async function (this: BloomWorld) {
  await this.page.reload();
});

Then("the notification {string} says {string}", async function (this: BloomWorld, title: string, body: string) {
  await expect(new NotificationsPanel(this.page).item(title)).toContainText(body);
});

Then("the bell shows {int} unread notification(s)", async function (this: BloomWorld, count: number) {
  const name = count === 0 ? "Notifications" : `Notifications, ${count} unread`;
  await expect(new NotificationsPanel(this.page).bell).toHaveAccessibleName(name);
});

Then("there are no notifications", async function (this: BloomWorld) {
  await expect(new NotificationsPanel(this.page).panel).toContainText("You're all caught up.");
});

Then("the account page of {string} is open", async function (this: BloomWorld, name: string) {
  await expect(this.page).toHaveURL(new RegExp(`/account/${this.accountIds[name]}$`));
});

When("the user opens the notification settings", async function (this: BloomWorld) {
  await new NotificationSettingsPanel(this.page).expand();
});

When("the user turns off {string} alerts", async function (this: BloomWorld, label: string) {
  const settings = new NotificationSettingsPanel(this.page);
  await settings.save(() => settings.alertSwitch(label).click());
});

When("the user sets the low balance limit to {string}", async function (this: BloomWorld, limit: string) {
  const settings = new NotificationSettingsPanel(this.page);
  await settings.lowBalanceThreshold.fill(limit);
  await settings.save(() => settings.lowBalanceThreshold.press("Enter"));
});

When("the user chooses the notification option {string}", async function (this: BloomWorld, label: string) {
  const settings = new NotificationSettingsPanel(this.page);
  await settings.save(() => settings.option(label).click());
});

Then("{string} alerts are off", async function (this: BloomWorld, label: string) {
  await expect(new NotificationSettingsPanel(this.page).alertSwitch(label)).not.toBeChecked();
});

Then("the low balance limit is {string}", async function (this: BloomWorld, limit: string) {
  await expect(new NotificationSettingsPanel(this.page).lowBalanceThreshold).toHaveValue(limit);
});

Then("the notification option {string} is chosen", async function (this: BloomWorld, label: string) {
  await expect(new NotificationSettingsPanel(this.page).option(label)).toHaveAttribute("aria-pressed", "true");
});
