@Bloom @Categories
Feature: Categories

  @Smoke
  Scenario: Renaming a category renames it everywhere it is used
    Given a chequing account exists for "Rename Owner"
    And the account has been funded with 1000.00
    And 100.00 is withdrawn from the account with category "Groceries"
    And the category "Groceries" has a budget, a recurring payment and an auto-categorize rule
    When the category "Groceries" is renamed to "Food"
    Then the response status is 200
    When the transaction history is fetched
    Then at least one transaction has category "Food"
    And the budget, recurring payment and auto-categorize rule use the category "Food"
    When the monthly summary is fetched
    Then the monthly summary includes category "Food" with spending 100.0

  Scenario: Renaming a category renames it inside split transactions
    Given a chequing account exists for "Rename Split Owner"
    And the account has been funded with 1000.00
    And 120.00 is withdrawn from the account with description "Superstore"
    When the transaction "Superstore" is split into:
      | Groceries | 80.00 |
      | Shopping  | 40.00 |
    And the category "Groceries" is renamed to "Food"
    And the monthly summary is fetched
    Then the monthly summary includes category "Food" with spending 80.0
    And the monthly summary includes category "Shopping" with spending 40.0

  Scenario: A transaction restored after a rename has the new name
    Given a chequing account exists for "Rename Undo Owner"
    And the account has been funded with 1000.00
    And 100.00 is withdrawn from the account with category "Groceries"
    When the withdrawal is deleted
    And the category "Groceries" is renamed to "Food"
    And the deleted transaction is restored
    And the transaction history is fetched
    Then at least one transaction has category "Food"

  @RiskManagement
  Scenario: Renaming a category leaves other users alone
    Given another user has a budget for "Groceries"
    And a chequing account exists for "Rename Neighbour"
    When the category "Groceries" is renamed to "Food"
    Then the response status is 200
    And the other user still has a budget for "Groceries"

  @Validation
  Scenario: A category cannot take the name of a category that has its own budget
    Given a chequing account exists for "Budget Clash Owner"
    And the account has been funded with 1000.00
    And 100.00 is withdrawn from the account with category "Groceries"
    And there is a budget for "Groceries"
    And there is a budget for "Food"
    When the category "Groceries" is renamed to "Food"
    Then the response status is 409
    And the error message is 'You already have a budget for "Food". Delete it before renaming this category'
    And the category "Groceries" still exists
    When the transaction history is fetched
    Then at least one transaction has category "Groceries"
