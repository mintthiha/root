@UI @Notifications
Feature: Notifications

  @Smoke
  Scenario: Following a low balance alert opens the account and marks the alert as read
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Ada Moreau"
    When the user reloads the page
    Then the bell shows 1 unread notification
    When the user opens the notifications
    Then the notification "Ada Moreau" says "Balance is low: $0.00"
    When the user follows the notification "Ada Moreau"
    Then the account page of "Ada Moreau" is open
    And the bell shows 0 unread notifications

  @Smoke
  Scenario: A dismissed notification does not come back
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Bea Lund"
    When the user opens the notifications
    And the user dismisses the notification "Bea Lund"
    Then a confirmation toast "Reminder dismissed" is shown
    And there are no notifications
    When the user reloads the page
    And the user opens the notifications
    Then there are no notifications

  Scenario: All notifications are marked as read at once
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Cleo Marin"
    And a "SAVINGS" account exists for "Dana Marin"
    When the user reloads the page
    Then the bell shows 2 unread notifications
    When the user opens the notifications
    And the user marks all notifications as read
    Then a confirmation toast "All reminders marked read" is shown
    When the user reloads the page
    Then the bell shows 0 unread notifications

  # Bloom bug: the panel has no icon for this reminder, so opening it replaces the app with an error page.
  @Pending @Reviews
  Scenario: The reminder to review last month can be read
    Given the user is on the dashboard
    And Bloom reminds the user to review last month
    When the user opens the notifications
    Then the notification "Your October review is ready" says "A few minutes to see how the month went"

  @Profile
  Scenario: Notification settings are kept, and decide which alerts are raised
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Elio Grant"
    When the user visits the profile page
    And the user opens the notification settings
    And the user chooses the notification option "7 days"
    And the user sets the low balance limit to "250"
    And the user turns off "Budget overspend" alerts
    And the user reloads the page
    And the user opens the notification settings
    Then the notification option "7 days" is chosen
    And the low balance limit is "250"
    And "Budget overspend" alerts are off

  @Profile
  Scenario: No alert is raised for a kind that is turned off
    Given the user is on the dashboard
    When the user visits the profile page
    And the user opens the notification settings
    And the user turns off "Low balance" alerts
    And the user is on the dashboard
    And a "CHEQUING" account exists for "Fay Ortiz"
    And the user opens the notifications
    Then there are no notifications
