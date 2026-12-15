@Bloom @Activity
Feature: Activity Log

  # Every user starts with one event: setting up their profile.
  Background:
    Given the user is on the dashboard

  @Smoke
  Scenario: What the user does is listed, newest first
    Given the user has added the assets "Car, Boat"
    When the user visits the activity page
    Then the activity summary is "Showing 1–3 of 3 events"
    And activity row 1 shows "Entry added" and "Boat"
    And activity row 2 shows "Entry added" and "Car"
    And activity row 3 shows "Profile updated" and "Updated profile"
    When the user sorts the activity by "Oldest first"
    Then activity row 1 shows "Profile updated" and "Updated profile"

  Scenario: Searching and filtering narrow the list down until they are cleared
    Given the user has added the assets "Car, Boat"
    When the user visits the manual entries page
    And the user deletes the manual entry "Car"
    And the user visits the activity page
    Then the activity summary is "Showing 1–4 of 4 events"
    When the user searches the activity for "car"
    Then the activity summary is "Showing 1–2 of 2 events"
    When the user filters the activity by the action "Deleted"
    Then the activity summary is "Showing 1–1 of 1 event"
    And activity row 1 shows "Entry removed" and "Car"
    When the user filters the activity by the category "Budgets"
    Then the activity summary is "No events"
    And the activity page says "No events match the current filters. Try widening your search or clearing filters."
    When the user clears the activity filters
    Then the activity summary is "Showing 1–4 of 4 events"

  Scenario: A long log is split into pages, and a new filter starts at the first page
    Given the user has added 26 assets
    When the user visits the activity page
    Then the activity summary is "Showing 1–25 of 27 events"
    When the user goes to the next page of activity
    Then the activity summary is "Showing 26–27 of 27 events"
    And the activity page says "Page 2 of 2"
    When the user filters the activity by the action "Created"
    Then the activity summary is "Showing 1–25 of 26 events"

  Scenario: Refreshing shows what happened since the page was opened
    Given the user has added the assets "Car"
    When the user visits the activity page
    Then the activity summary is "Showing 1–2 of 2 events"
    Given the user has added the assets "Boat"
    When the user refreshes the activity
    Then the activity summary is "Showing 1–3 of 3 events"

  # Known Bloom bug: the page shows "CATEGORY_CREATED". Remove @Pending once it is fixed.
  @Pending
  Scenario: A category change is described in words
    When the user visits the categories page
    And the user creates an "Expense" category named "Pets"
    And the user visits the activity page
    Then activity row 1 shows "Category created" and "Pets"

  # Known Bloom bug: the dates are read as UTC days, but the list shows local times. Remove @Pending
  # once it is fixed.
  @Pending @FarFromUtc
  Scenario: The date filter uses the same days as the list
    Given the user has added the assets "Car"
    When the user visits the activity page
    And the user filters the activity from today to today
    Then the activity summary is "Showing 1–2 of 2 events"

  # Known Bloom bug: one date on its own is ignored without a word. Remove @Pending once it is fixed.
  @Pending
  Scenario: One date is enough to filter by
    Given the user has added the assets "Car"
    When the user visits the activity page
    And the user filters the activity from "2099-01-01"
    Then the activity summary is "No events"
