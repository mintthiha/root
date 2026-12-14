@Bloom @Categories
Feature: Categories

  Background:
    Given the user is on the dashboard

  @Smoke
  Scenario: A new user starts with Bloom's own categories
    When the user visits the categories page
    Then the category "Dining" is listed as "Expense"
    And the category list shows "Page 1 of 2"
    When the user goes to the next page of categories
    Then the category "Utilities" is listed as "Expense"

  @Smoke
  Scenario: A new expense category is offered for withdrawals only
    Given a "CHEQUING" account exists for "Category Owner"
    When the user visits the categories page
    And the user creates an "Expense" category named "Pets"
    Then a confirmation toast "Pets created" is shown
    When the user searches the categories for "Pets"
    Then the category "Pets" is listed as "Expense"
    When the user opens the account for "Category Owner"
    Then the category "Pets" is offered for a withdrawal
    And the category "Pets" is not offered for a deposit

  Scenario: A new income category is offered for deposits only
    Given a "CHEQUING" account exists for "Income Owner"
    When the user visits the categories page
    And the user creates an "Income" category named "Tutoring"
    Then a confirmation toast "Tutoring created" is shown
    When the user opens the account for "Income Owner"
    Then the category "Tutoring" is offered for a deposit
    And the category "Tutoring" is not offered for a withdrawal

  @Validation
  Scenario: A category name can only be used once, whatever its capitals
    When the user visits the categories page
    And the user creates an "Expense" category named "groceries"
    Then a confirmation toast 'A category named "groceries" already exists' is shown

  @Validation
  Scenario: A category needs a name
    When the user visits the categories page
    And the user creates an "Expense" category named ""
    Then a confirmation toast "Name is required" is shown

  Scenario: Renaming a category and changing its icon
    When the user visits the categories page
    And the user renames the category "Dining" to "Eating Out" with the icon "🍕"
    Then a confirmation toast "Eating Out updated" is shown
    And the category "Eating Out" is listed as "Expense"
    And the category "Eating Out" shows the icon "🍕"
    And the category "Dining" is no longer listed

  Scenario: Renaming a category renames it on past transactions
    Given a "CHEQUING" account exists for "Rename Owner"
    When the user opens the account for "Rename Owner"
    And the user deposits 500
    And the user withdraws 40 with category "Dining"
    And the user visits the categories page
    And the user renames the category "Dining" to "Eating Out" with the icon "🍕"
    Then a confirmation toast "Eating Out updated" is shown
    When the user opens the account for "Rename Owner"
    Then the transaction "Eating Out" is listed
    And the transaction "Dining" is no longer listed

  Scenario: Deleting a category leaves past transactions alone
    Given a "CHEQUING" account exists for "History Owner"
    When the user opens the account for "History Owner"
    And the user deposits 500
    And the user withdraws 40 with category "Dining"
    And the user visits the categories page
    And the user deletes the category "Dining"
    Then a confirmation toast "Dining deleted" is shown
    And the category "Dining" is no longer listed
    When the user opens the account for "History Owner"
    Then the transaction "Dining" is listed
    And the category "Dining" is not offered for a withdrawal

  Scenario: Cancelling a deletion keeps the category
    When the user visits the categories page
    And the user starts deleting the category "Dining" but cancels
    Then the category "Dining" is listed as "Expense"

  Scenario: Searching and filtering the list
    When the user visits the categories page
    And the user hides the expense categories
    Then the category "Salary" is listed as "Income"
    And the category "Dining" is no longer listed
    When the user searches the categories for "free"
    Then the category "Freelance" is listed as "Income"
    And the category "Salary" is no longer listed
    When the user searches the categories for "nothing like this"
    Then the category list shows "No categories match your filters."
