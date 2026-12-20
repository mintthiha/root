@Bloom @Notifications
Feature: Alerts

  @Smoke @Recurring
  Scenario: A bill is announced when it is due soon
    Given a chequing account exists for "Anna Berg"
    And the user has a profile
    And the notification preferences are changed to:
      | billRemindersEnabled | true |
      | billReminderLeadDays | 3    |
    And a recurring "WITHDRAWAL" rule named "Rent" is created for the account with amount 900.00, category "Rent", frequency "MONTHLY", due in 2 days
    When notifications are fetched
    Then the only "BILL_REMINDER" notification is titled "Rent" and says "Payment of $900.00 is due"

  @Recurring
  Scenario Outline: No bill is announced for <case>
    Given a chequing account exists for "Boris Klein"
    And the user has a profile
    And the notification preferences are changed to:
      | billRemindersEnabled | <enabled> |
      | billReminderLeadDays | 3         |
    And a recurring "<type>" rule named "Rent" is created for the account with amount 900.00, category "Rent", frequency "MONTHLY", due in <days> days
    When notifications are fetched
    Then the response status is 200
    And the notification list does not include kind "BILL_REMINDER"

    Examples:
      | case                       | enabled | type       | days |
      | a payment that is far away | true    | WITHDRAWAL | 10   |
      | money coming in            | true    | DEPOSIT    | 2    |
      | a user who turned them off | false   | WITHDRAWAL | 2    |

  @Recurring
  Scenario: A paused bill is not announced
    Given a chequing account exists for "Clara Voss"
    And the user has a profile
    And the notification preferences are changed to:
      | billRemindersEnabled | true |
    And a recurring "WITHDRAWAL" rule named "Gym" is created for the account with amount 40.00, category "Other", frequency "MONTHLY", due in 1 days
    When the recurring rule active state is set to false
    And notifications are fetched
    Then the notification list does not include kind "BILL_REMINDER"

  @Smoke @Budgets
  Scenario: Going over a budget raises one alert
    Given a chequing account exists for "Derek Hall"
    And the account has been funded with 500.00
    And a "Groceries" budget is saved with monthly limit 50.00
    And 80.00 is withdrawn from the account with category "Groceries"
    When notifications are fetched
    And notifications are fetched
    Then the only "BUDGET_OVERSPEND" notification is titled "Groceries" and says "Over budget by $30.00 this month"

  @Budgets
  Scenario: Spending a budget exactly does not raise an alert
    Given a chequing account exists for "Erin Walsh"
    And the account has been funded with 500.00
    And a "Groceries" budget is saved with monthly limit 50.00
    And 50.00 is withdrawn from the account with category "Groceries"
    When notifications are fetched
    Then the notification list does not include kind "BUDGET_OVERSPEND"

  @SavingsGoals
  Scenario: Only the highest milestone of a goal is announced
    Given a chequing account exists for "Femi Ade"
    And the account has been funded with 160.00
    And a savings goal named "Bike" exists for the account with target amount 200.00
    When notifications are fetched
    Then the only "GOAL_MILESTONE" notification is titled "Bike" and says "You're 75% of the way to this goal"

  @Smoke @SavingsGoals
  Scenario: Reaching a goal is announced
    Given a chequing account exists for "Grace Lim"
    And the account has been funded with 200.00
    And a savings goal named "Bike" exists for the account with target amount 200.00
    When notifications are fetched
    Then the only "GOAL_REACHED" notification is titled "Bike" and says "You reached your savings goal!"
    And the notification list does not include kind "GOAL_MILESTONE"

  @SavingsGoals
  Scenario: A milestone the user chose is announced
    Given a chequing account exists for "Henrik Dahl"
    And the user has a profile
    And the notification preferences are changed to:
      | goalMilestonePercentages | [20] |
    And the account has been funded with 160.00
    And a savings goal named "Bike" exists for the account with target amount 200.00
    When notifications are fetched
    Then the only "GOAL_MILESTONE" notification is titled "Bike" and says "You're 20% of the way to this goal"

  @Subscriptions
  Scenario: A subscription that gets more expensive raises an alert
    Given a chequing account exists for "Ines Prado"
    And "Streamly" has charged the account every 30 days:
      | 10.00 | 10.00 | 12.00 |
    When notifications are fetched
    Then the only "SUBSCRIPTION_PRICE" notification is titled "Streamly" and says "Price rose to $12.00 (+20%)"

  @Subscriptions
  Scenario: A subscription that gets cheaper does not raise an alert
    Given a chequing account exists for "Jonah Reed"
    And "Streamly" has charged the account every 30 days:
      | 12.00 | 12.00 | 10.00 |
    When notifications are fetched
    Then the notification list does not include kind "SUBSCRIPTION_PRICE"

  Scenario: The low balance alert follows the limit the user set
    Given a chequing account exists for "Kira Novak"
    And the account has been funded with 150.00
    And the user has a profile
    When notifications are fetched
    Then the notification list does not include kind "LOW_BALANCE"
    When the notification preferences are changed to:
      | lowBalanceThreshold | 200 |
    And notifications are fetched
    Then the only "LOW_BALANCE" notification is titled "Kira Novak" and says "Balance is low: $150.00"

  Scenario: Alerts that are turned off are not raised
    Given a chequing account exists for "Liam Osei"
    And the account has been funded with 90.00
    And a "Groceries" budget is saved with monthly limit 5.00
    And 10.00 is withdrawn from the account with category "Groceries"
    And a savings goal named "Bike" exists for the account with target amount 80.00
    And the user has a profile
    When the notification preferences are changed to:
      | lowBalanceAlertsEnabled      | false |
      | budgetOverspendAlertsEnabled | false |
      | goalMilestoneAlertsEnabled   | false |
    And notifications are fetched
    Then the response status is 200
    And the notifications unread count is 0
