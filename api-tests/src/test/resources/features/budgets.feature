@Bloom @Budgets
Feature: Category Budgets

  @Smoke
  Scenario: Save, list, and delete a budget
    When a "Groceries" budget is saved with monthly limit 500.00
    Then the response status is 200
    And the budget category is "Groceries"
    And the budget monthly limit is 500.0
    When all budgets are listed
    Then the response status is 200
    And the budget list includes category "Groceries"
    When the saved budget is deleted
    Then the response status is 204
    When all budgets are listed
    Then the budget list has 0 budget

  @Smoke
  Scenario: Budget list includes current spending
    Given a chequing account exists for "Budget Api User"
    And the account has been funded with 600.00
    And 125.00 is withdrawn from the account with category "Dining"
    When a "Dining" budget is saved with monthly limit 300.00
    Then the response status is 200
    When all budgets are listed
    Then the response status is 200
    And the "Dining" budget current spending is 125.0

  Scenario: Budget monthly limit can be updated
    When a "Transport" budget is saved with monthly limit 200.00
    Then the response status is 200
    And the budget monthly limit is 200.0
    When a "Transport" budget is saved with monthly limit 350.00
    Then the response status is 200
    And the budget monthly limit is 350.0
    When all budgets are listed
    Then the budget list includes category "Transport"
    And the budget list has 1 budget

  Scenario: Multiple budgets can be created and listed together
    When a "Groceries" budget is saved with monthly limit 400.00
    And a "Utilities" budget is saved with monthly limit 150.00
    When all budgets are listed
    Then the response status is 200
    And the budget list has 2 budget
    And the budget list includes category "Groceries"
    And the budget list includes category "Utilities"

  @Validation
  Scenario: Budget with missing category is rejected
    When a budget is saved without a category
    Then the response status is 400
    And the error message is "category must be a string"

  @Validation
  Scenario: Budget with missing monthly limit is rejected
    When a budget is saved without a monthly limit
    Then the response status is 400
    And the error message is "monthlyLimit must be a number"

  Scenario: A budget counts a late evening purchase in the month it happened for the user
    Given a chequing account exists for "Budget Evening Owner"
    And there is a budget for "Dining"
    And these transactions are recorded:
      | type       | amount | category | merchant | date                 |
      | deposit    | 500.00 | Salary   | Employer | 2025-10-01T16:00:00Z |
      | withdrawal | 120.00 | Dining   | Bistro   | 2025-11-01T02:00:00Z |
    When the budgets of "2025-10" are listed from "America/Toronto"
    Then the "Dining" budget current spending is 120.0
    When the budgets of "2025-11" are listed from "America/Toronto"
    Then the "Dining" budget current spending is 0.0

  Scenario: A budget still counts by UTC months for someone in UTC
    Given a chequing account exists for "Budget Utc Owner"
    And there is a budget for "Dining"
    And these transactions are recorded:
      | type       | amount | category | merchant | date                 |
      | deposit    | 500.00 | Salary   | Employer | 2025-10-01T16:00:00Z |
      | withdrawal | 120.00 | Dining   | Bistro   | 2025-11-01T02:00:00Z |
    When the budgets of "2025-11" are listed from "UTC"
    Then the "Dining" budget current spending is 120.0

  Scenario: A budget's activity agrees with the budget list about a late evening purchase
    Given a chequing account exists for "Budget Activity Evening Owner"
    And there is a budget for "Dining"
    And these transactions are recorded:
      | type       | amount | category | merchant | date                 |
      | deposit    | 500.00 | Salary   | Employer | 2025-10-01T16:00:00Z |
      | withdrawal | 120.00 | Dining   | Bistro   | 2025-11-01T02:00:00Z |
    When the "Dining" budget activity of "2025-10" is opened from "America/Toronto"
    Then the budget activity shows:
      | month                  | 2025-10    |
      | currentSpending        | 120.0      |
      | activity.size()        | 1          |
      | dailySpending[0].day   | 2025-10-31 |
      | dailySpending[0].total | 120.0      |

  @Validation
  Scenario: Budgets reject a time zone that does not exist
    Given a chequing account exists for "Budget Bad Zone Owner"
    When the budgets are listed from "Mars/Olympus"
    Then the response status is 400

  @BudgetMove @Regression
  Scenario: Moving money between budgets changes what both have available
    When a "Dining" budget is saved with monthly limit 300.00
    And a "Groceries" budget is saved with monthly limit 500.00
    And 100.00 is moved from the "Dining" budget to the "Groceries" budget
    Then the response status is 200
    When all budgets are listed
    Then the "Dining" budget shows:
      | available    | 200.0  |
      | adjustment   | -100.0 |
      | monthlyLimit | 300.0  |
    And the "Groceries" budget shows:
      | available    | 600.0 |
      | adjustment   | 100.0 |
      | monthlyLimit | 500.0 |

  @BudgetMove
  Scenario: Money is moved in the chosen month only
    When a "Dining" budget is saved with monthly limit 300.00
    And a "Groceries" budget is saved with monthly limit 500.00
    And 100.00 is moved from the "Dining" budget to the "Groceries" budget in "2025-10"
    Then the response status is 200
    When the budgets of "2025-10" are listed from "UTC"
    Then the "Dining" budget shows:
      | available | 200.0 |
    And the "Groceries" budget shows:
      | available | 600.0 |
    When the budgets of "2025-11" are listed from "UTC"
    Then the "Dining" budget shows:
      | available | 300.0 |
    And the "Groceries" budget shows:
      | available | 500.0 |

  @BudgetMove @Validation
  Scenario: More than a budget has left cannot be moved
    When a "Dining" budget is saved with monthly limit 300.00
    And a "Groceries" budget is saved with monthly limit 500.00
    And 300.01 is moved from the "Dining" budget to the "Groceries" budget
    Then the response status is 400
    And the error message is "Only $300.00 is left to move in Dining"
    When all budgets are listed
    Then the "Dining" budget shows:
      | available | 300.0 |
    And the "Groceries" budget shows:
      | available | 500.0 |

  @BudgetMove @Regression
  Scenario: Money that is already spent cannot be moved
    Given a chequing account exists for "Budget Spent Owner"
    And the account has been funded with 1000.00
    And 249.90 is withdrawn from the account with category "Dining"
    And a "Dining" budget is saved with monthly limit 300.00
    And a "Groceries" budget is saved with monthly limit 500.00
    When 50.11 is moved from the "Dining" budget to the "Groceries" budget
    Then the response status is 400
    And the error message is "Only $50.10 is left to move in Dining"
    When 50.10 is moved from the "Dining" budget to the "Groceries" budget
    Then the response status is 200
    When all budgets are listed
    Then the "Dining" budget shows:
      | remaining    | 0.0   |
      | isOverBudget | false |
    And the "Groceries" budget shows:
      | available | 550.1 |

  @BudgetMove @Validation
  Scenario: An overspent budget has nothing to move
    Given a chequing account exists for "Budget Overspent Owner"
    And the account has been funded with 1000.00
    And 320.00 is withdrawn from the account with category "Dining"
    And a "Dining" budget is saved with monthly limit 300.00
    And a "Groceries" budget is saved with monthly limit 500.00
    When 1.00 is moved from the "Dining" budget to the "Groceries" budget
    Then the response status is 400
    And the error message is "Nothing is left to move in Dining"

  @BudgetMove @Regression
  Scenario: Moves made at the same time cannot move the same money twice
    When a "Dining" budget is saved with monthly limit 300.00
    And a "Groceries" budget is saved with monthly limit 500.00
    And 8 moves of 300.00 from the "Dining" budget to the "Groceries" budget are made at once
    Then only 1 of the moves succeeded
    When all budgets are listed
    Then the "Dining" budget shows:
      | available | 0.0 |
    And the "Groceries" budget shows:
      | available | 800.0 |

  @BudgetMove @Validation
  Scenario: Money cannot be moved from a budget to itself
    When a "Dining" budget is saved with monthly limit 300.00
    And 100.00 is moved from the "Dining" budget to the "Dining" budget
    Then the response status is 400
    And the error message is "Choose two different envelopes"

  @BudgetMove @Validation
  Scenario: Money cannot be moved in a month that does not exist
    When a "Dining" budget is saved with monthly limit 300.00
    And a "Groceries" budget is saved with monthly limit 500.00
    And 100.00 is moved from the "Dining" budget to the "Groceries" budget in "2025-13"
    Then the response status is 400

  @BudgetMove
  Scenario: Money cannot be moved to another user's budget
    When a "Dining" budget is saved with monthly limit 300.00
    And 100.00 is moved from the "Dining" budget to another user's budget
    Then the response status is 404
    When all budgets are listed
    Then the "Dining" budget shows:
      | available  | 300.0 |
      | adjustment | 0.0   |

  @BudgetRollover @Regression
  Scenario: Rollover carries what was left, or overspent, into the next month
    Given a chequing account exists for "Budget Rollover Owner"
    And these transactions are recorded:
      | type       | amount  | category  | merchant   | date                 |
      | deposit    | 2000.00 | Salary    | Employer   | 2025-10-01T16:00:00Z |
      | withdrawal | 120.00  | Dining    | Bistro     | 2025-10-10T16:00:00Z |
      | withdrawal | 550.00  | Groceries | Superstore | 2025-10-11T16:00:00Z |
    And a "Dining" budget is saved with monthly limit 300.00
    And a "Groceries" budget is saved with monthly limit 500.00
    When the budgets of "2025-11" are listed from "UTC"
    Then the "Dining" budget shows:
      | rolloverEnabled | false |
      | carryIn         | 0.0   |
      | available       | 300.0 |
    When rollover is turned on for the "Dining" budget
    And rollover is turned on for the "Groceries" budget
    And the budgets of "2025-11" are listed from "UTC"
    Then the "Dining" budget shows:
      | rolloverEnabled | true  |
      | carryIn         | 180.0 |
      | available       | 480.0 |
    And the "Groceries" budget shows:
      | carryIn   | -50.0 |
      | available | 450.0 |
    When rollover is turned off for the "Dining" budget
    And the budgets of "2025-11" are listed from "UTC"
    Then the "Dining" budget shows:
      | carryIn   | 0.0   |
      | available | 300.0 |

  @BudgetRollover @Validation
  Scenario: Rollover can only be on or off
    When a "Dining" budget is saved with monthly limit 300.00
    And rollover is set to "yes" for the "Dining" budget
    Then the response status is 400
    And the error message is "enabled must be a boolean"

  Scenario: A deleted budget can be restored
    When a "Groceries" budget is saved with monthly limit 500.00
    And the saved budget is deleted
    And the deleted budget is restored
    Then the response status is 200
    When all budgets are listed
    Then the budget list has 1 budget
    And the "Groceries" budget shows:
      | monthlyLimit | 500.0 |

  @Validation
  Scenario: A deleted budget cannot be restored over a newer one for the same category
    When a "Groceries" budget is saved with monthly limit 500.00
    And the saved budget is deleted
    And a "Groceries" budget is saved with monthly limit 350.00
    And the deleted budget is restored
    Then the response status is 409
    And the error message is "A budget for Groceries already exists"
    When all budgets are listed
    Then the budget list has 1 budget
    And the "Groceries" budget shows:
      | monthlyLimit | 350.0 |
