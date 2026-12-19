@Bloom @API_Recurring
Feature: Recurring Transactions API

  @Smoke @Recurring_Create
  Scenario: Create and list recurring rule with account metadata
    Given a chequing account exists for "Recurring API Owner"
    When a recurring "WITHDRAWAL" rule named "Monthly rent" is created for the account with amount 1200.00, category "Rent", frequency "MONTHLY", due in 30 days
    Then the response status is 201
    And the recurring rule name is "Monthly rent"
    And the recurring rule type is "WITHDRAWAL"
    And the recurring rule amount is 1200.0
    And the recurring rule category is "Rent"
    And the recurring rule frequency is "MONTHLY"
    And the recurring rule is active
    And the recurring rule next run matches the start date
    And the recurring rule includes account metadata for "Recurring API Owner"
    When recurring rules are listed
    Then the response status is 200
    And the recurring list includes rule "Monthly rent"

  @Validation
  Scenario: Recurring list requires authentication
    When recurring rules are listed without authentication
    Then the response status is 401
    And the error message is "Unauthorized"

  @Recurring_Create @Validation
  Scenario: Recurring rule validates required name
    Given a chequing account exists for "Recurring Validation Owner"
    When a recurring rule is created without a name
    Then the response status is 400
    And the error message is "name is required"

  @Recurring_Create @Validation
  Scenario: Recurring rule validates frequency
    Given a chequing account exists for "Recurring Frequency Owner"
    When a recurring rule is created with invalid frequency "YEARLY"
    Then the response status is 400
    And the error message is "frequency must be WEEKLY, BIWEEKLY, or MONTHLY"

  @Recurring_Create @Validation
  Scenario: Recurring rule validates end date
    Given a chequing account exists for "Recurring Date Owner"
    When a recurring rule is created with an end date before the start date
    Then the response status is 400
    And the error message is "endDate must be on or after startDate"

  @Recurring_Edit @Recurring_Pause_Resume @Recurring_Delete
  Scenario: Update, pause, resume, and delete recurring rule
    Given a chequing account exists for "Recurring Lifecycle Owner"
    And a due recurring "DEPOSIT" rule named "Lifecycle payroll" is created for the account with amount 500.00, category "Salary", and frequency "BIWEEKLY"
    When the recurring rule is updated to name "Updated payroll", amount 650.00, category "Salary", frequency "MONTHLY"
    Then the response status is 200
    And the recurring rule name is "Updated payroll"
    And the recurring rule amount is 650.0
    And the recurring rule frequency is "MONTHLY"
    When the recurring rule active state is set to false
    Then the response status is 200
    And the recurring rule is paused
    When the recurring rule active state is set to true
    Then the response status is 200
    And the recurring rule is active
    When the recurring rule active state is set to a non-boolean value
    Then the response status is 400
    And the error message is "active must be a boolean"
    When the recurring rule is deleted
    Then the response status is 204
    When recurring rules are listed
    Then the recurring list has 0 rule

  @Recurring_Apply_Due @Regression
  Scenario: Apply due recurring deposit creates a normal transaction
    Given a chequing account exists for "Recurring Due Deposit Owner"
    And a due recurring "DEPOSIT" rule named "Due salary" is created for the account with amount 900.00, category "Salary", and frequency "WEEKLY"
    When due recurring rules are applied
    Then the response status is 200
    And the recurring apply result has 1 applied and 0 failed
    When the transaction history is fetched
    Then the response status is 200
    And there are 1 transactions
    And at least one transaction has category "Salary"

  @Recurring_Apply_Due @Validation
  Scenario: Apply due recurring withdrawal reports insufficient funds
    Given a chequing account exists for "Recurring Due Withdrawal Owner"
    And a due recurring "WITHDRAWAL" rule named "Due rent" is created for the account with amount 900.00, category "Rent", and frequency "MONTHLY"
    When due recurring rules are applied
    Then the response status is 200
    And the recurring apply result has 0 applied and 1 failed
    And the recurring apply failure message is "Insufficient funds"
    When the transaction history is fetched
    Then the response status is 200
    And there are 0 transactions

  @Recurring_Skip @Regression
  Scenario: Skipping missed payments moves the rule on without touching the balance
    Given a chequing account exists for "Recurring Skip Owner"
    And the account has been funded with 1000.00
    And a weekly recurring "WITHDRAWAL" rule named "Gym" with amount 50.00 first came due 15 days ago
    When the recurring rule's missed payments are skipped
    Then 3 missed payments were skipped
    When recurring rules are listed
    Then the recurring list shows "Gym" next running 21 days after it first came due
    And the recurring list shows "Gym" as active
    When due recurring rules are applied
    Then the recurring apply result has 0 applied and 0 failed
    When the account is fetched by ID
    Then the account balance is 1000.0

  @Recurring_Skip @Validation
  Scenario: A rule with nothing missed has nothing to skip
    Given a chequing account exists for "Recurring Nothing Missed Owner"
    When a recurring "WITHDRAWAL" rule named "Rent" is created for the account with amount 900.00, category "Rent", frequency "MONTHLY", due in 5 days
    And the recurring rule's missed payments are skipped
    Then the response status is 400
    And the error message is '"Rent" has no missed payments to skip'

  @Recurring_Skip
  Scenario: Skipping past the end date stops the rule
    Given a chequing account exists for "Recurring Skip End Owner"
    And a weekly recurring "WITHDRAWAL" rule named "Course fee" with amount 50.00 first came due 15 days ago and ended 2 days ago
    When the recurring rule's missed payments are skipped
    Then 2 missed payments were skipped
    When recurring rules are listed
    Then the recurring list shows "Course fee" as paused

  @Recurring_Skip
  Scenario: Another user cannot skip the missed payments
    Given a chequing account exists for "Recurring Skip Private Owner"
    And a weekly recurring "WITHDRAWAL" rule named "Gym" with amount 50.00 first came due 15 days ago
    When another user skips the recurring rule's missed payments
    Then the response status is 404
    When the recurring rule's missed payments are skipped
    Then 3 missed payments were skipped

  @Recurring_Apply_Due @Regression
  Scenario: A monthly rule on the 31st runs on the last day of shorter months
    Given a chequing account exists for "Recurring Month End Owner"
    And a monthly recurring "DEPOSIT" rule named "Month end pay" with amount 100.00 runs from "2025-01-31T15:00:00Z" to "2025-03-31T23:00:00Z"
    When due recurring rules are applied
    Then the response status is 200
    When the transaction history is fetched
    Then the transactions are dated:
      | 2025-01-31 |
      | 2025-02-28 |
      | 2025-03-31 |

  @Recurring_Delete
  Scenario: A deleted rule stops running until it is restored
    Given a chequing account exists for "Recurring Restore Owner"
    And a due recurring "DEPOSIT" rule named "Restored salary" is created for the account with amount 900.00, category "Salary", and frequency "WEEKLY"
    When the recurring rule is deleted
    And due recurring rules are applied
    Then the recurring apply result has 0 applied and 0 failed
    When the deleted recurring rule is restored
    Then the response status is 200
    And the recurring rule name is "Restored salary"
    When due recurring rules are applied
    Then the recurring apply result has 1 applied and 0 failed

  @Recurring_Delete @Validation
  Scenario: A rule that is not deleted cannot be restored
    Given a chequing account exists for "Recurring Not Deleted Owner"
    And a due recurring "DEPOSIT" rule named "Live salary" is created for the account with amount 900.00, category "Salary", and frequency "WEEKLY"
    When the deleted recurring rule is restored
    Then the response status is 404
